#!/usr/bin/env python3
"""The M3 economy draft (docs/ECONOMY.md), simulated before any game code changes.

Same strategies as tools/econ_sim.py, new rules: a daily Yield requisition that grows,
levels and bond that make kept ponies worth more alive and to the Factory, Collectors
who take the highest-Yield ponies when a day is missed, scarce food, sleep only from dusk.
Every rule constant is at the top (RULES), so tuning is editing one dict.

    python3 tools/econ_sim_v2.py [--runs 2000]
"""
import argparse, random, statistics, sys
from dataclasses import dataclass, field

RULES = {
    "quota": [0, 0, 30, 55, 90, 140, 220],   # Yield due by nightfall, days 1-7
    "yield_base": {"drifter": 4, 0: 6, 1: 10, 2: 18, 3: 40},
    "yield_blank": 1,
    "level_mult": 0.6,          # Yield x (1 + level_mult * level)
    "bond_max": 2.0,            # bond grows 0.15 a day kept and fed, to this
    "gem_bits_day": {"drifter": 90, 0: 120, 1: 170, 2: 260, 3: 450},  # bits a day at level 0
    "gem_level_mult": 0.5,      # gems x (1 + 0.5 * level)
    "food_bits_day": 20,        # per pony
    "pen_upkeep_day": 40,       # per pen beyond the first
    "rent_day": 100,
    "start_bits": 1500,
    "daylight_s": 660,          # dawn + day: sleep opens at dusk
    "night_s": 540,
    "catch_s": 35.0,
    "trip_s": 90.0,
    "pen_caps": [3, 6, 8],
    "pen_costs": [0, 175, 550],
    "collector_misses_to_placement": 99,  # misses never end the week early; Placement is judged on day 7
}
NAMED_EVERY_S = 360.0


@dataclass
class P:
    kind: object            # "drifter" or rarity 0-3 for named
    bloomed: bool = False
    level: int = 0
    bond: float = 1.0
    days: int = 0
    loved: bool = False

    def yld(self, r):
        if self.kind == "drifter" and not self.bloomed:
            return r["yield_blank"]
        return r["yield_base"][self.kind] * (1 + r["level_mult"] * self.level) * self.bond

    def gems(self, r):
        return r["gem_bits_day"][self.kind] * (1 + r["gem_level_mult"] * self.level)


STRATS = {
    "optimizer": dict(awake_frac=1.0, keep_named=False, give_loved=True),
    "hoarder": dict(awake_frac=1.0, keep_named=True, give_loved=False),
    "sacrifice_all": dict(awake_frac=1.0, keep_named=False, give_loved=True, give_everything=True),
    "save_everyone": dict(awake_frac=1.0, keep_named=True, give_loved=False, give_nothing=True),
    "random": dict(awake_frac=None),
}


def run(strategy, r, rng):
    cfg = dict(STRATS[strategy])
    if strategy == "random":
        cfg = dict(awake_frac=rng.choice([0.5, 0.8, 1.0]), keep_named=rng.random() < 0.5,
                   give_loved=rng.random() < 0.5, give_nothing=rng.random() < 0.15)
    bits = r["start_bits"]; herd = []; pens = 1; cap = r["pen_caps"][0]
    met = []; missed = 0; taken_by_collectors = 0; given_loved = 0; placed = False
    for day in range(1, 8):
        t = 0.0; awake = r["daylight_s"] * cfg["awake_frac"]
        # Catch to fill space.
        while t + r["catch_s"] <= awake * 0.6 and len(herd) < cap:
            t += r["catch_s"]
            if rng.random() < r["catch_s"] / NAMED_EVERY_S:
                herd.append(P(kind=rng.choices([0, 1, 2, 3], weights=[16, 13, 11, 3])[0], bloomed=True))
            else:
                herd.append(P(kind="drifter"))
        # Buy a pen if it pays.
        if pens < 3 and bits >= r["pen_costs"][pens] + 200:
            bits -= r["pen_costs"][pens]; cap += r["pen_caps"][pens]; pens += 1
        # Meet the requisition: cheapest Yield first unless the strategy gives everything.
        need = r["quota"][day - 1]
        if day == 7:
            need = r["quota"][6]
        given = 0.0
        if not cfg.get("give_nothing") and need > 0:
            # Fewest ponies for the Yield: the biggest allowed first (Bloomed before blanks).
            order = sorted(herd, key=lambda p: -p.yld(r))
            for p in order:
                if given >= need and not cfg.get("give_everything"):
                    break
                if p.kind != "drifter" and cfg.get("keep_named"):
                    continue
                if p.loved and not cfg.get("give_loved"):
                    continue
                given += p.yld(r); herd.remove(p)
                if p.loved:
                    given_loved += 1
        if need > 0:
            if given >= need:
                met.append(day)
            else:
                missed += 1
                # Collectors take the highest-Yield ponies until the debt is covered.
                owed = need - given
                for p in sorted(herd, key=lambda p: -p.yld(r)):
                    if owed <= 0:
                        break
                    owed -= p.yld(r); herd.remove(p); taken_by_collectors += 1
                if missed >= r["collector_misses_to_placement"]:
                    placed = True
                    break
        # Money: gems minus food, upkeep and rent.
        bits += sum(p.gems(r) for p in herd) - len(herd) * r["food_bits_day"] \
            - (pens - 1) * r["pen_upkeep_day"] - r["rent_day"]
        if bits < 0:
            # Starving ponies: the weakest wander off.
            while bits < 0 and herd:
                herd.remove(min(herd, key=lambda p: p.yld(r))); bits += r["food_bits_day"]
            bits = max(bits, 0)
        # Overnight: Bloom, levels, bond.
        for p in herd:
            p.bloomed = True; p.days += 1; p.level += 1
            p.bond = min(r["bond_max"], p.bond + 0.15)
            p.loved = p.days >= 3
    return dict(met=met, missed=missed, placed=placed, taken=taken_by_collectors,
                given_loved=given_loved, herd=len(herd), named=sum(1 for p in herd if p.kind != "drifter"), bits=bits)


# --- THE WHOLE GAME, 2026-12-30 (docs/ECONOMY.md) ------------------------------------------------------------------
# Three players by minutes of play, Days 1 to 15:  python3 tools/econ_sim_v2.py --players
# Bits, days and limits are from the code. MINUTES, ponies won a day and how well a game goes are GUESSES.
GEM = (2, 3, 4, 7)                    # economy.gd GEM_VALUE_BY_RARITY
RATE, HAPPY, FOOD = 30, 0.9, 10       # gems a day at level 0; mean happiness; bits of food a pony a day
POOL = (0, 1, 2, 0, 1, 2, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 2, 0, 1, 2, 3, 0, 2, 1, 0, 2, 0, 1, 2, 0, 1, 2, 0, 3, 1, 2, 0, 1, 2, 3, 0, 2)
SHOW_TOPS_OUT = 9                     # pony_show.gd RIVALS_PEAK
# name, bits, minutes, first day, every n days (0: once)
STORIES = [("first favours", 150, 1, 1, 0), ("strays", 60, 4, 2, 0), ("want it", 150, 4, 4, 0), ("gorge race", 150, 5, 3, 0),
    ("recital", 80, 3, 4, 0), ("mail", 90, 3, 5, 0), ("dash", 120, 4, 5, 0), ("caves", 120, 6, 5, 0), ("spike", 90, 3, 6, 0),
    ("see-saw", 80, 3, 7, 0), ("lost foal", 150, 3, 3, 0), ("tea", 250, 4, 9, 0), ("swarm", 140, 4, 11, 0), ("hurricane", 160, 3, 12, 0),
    ("gala", 400, 12, 12, 0), ("rainboom", 210, 4, 13, 0), ("pinkie", 200, 4, 14, 0), ("cider", 170, 5, 15, 0), ("vegas", 460, 12, 8, 0),
    ("appleloosa", 730, 12, 4, 0)] + [("kept pony story", 100, 2.5, d, 0) for d in range(3, 16)] \
    + [("crusader job", 68, 2, d, 0) for d in range(2, 11)]
DAILY = [("leaves", 45, 1, 1, 1), ("clouds shift", 150, 4, 7, 1), ("rematch", 50, 2, 3, 1), ("rematch 2", 50, 2, 3, 1), ("cart", 80, 2, 6, 1),
    ("zap apples", 75, 2.5, 5, 1), ("boat", 75, 3, 4, 1), ("gorge clock", 60, 2, 4, 1), ("balloon", 100, 3, 3, 1), ("temple", 40, 1.5, 1, 1),
    ("catapult", 25, 1, 1, 1), ("beach finds", 50, 2, 2, 1), ("ice", 25, 1, 1, 1), ("late shift", 70, 4, 8, 1), ("night small", 37, 2, 2, 1),
    ("gala again", 400, 10, 15, 3), ("a new secret", 25, 1.5, 1, 1)]
USEFUL = [("orchard", 175), ("big pen", 175), ("saddlebag", 140), ("shoes", 160), ("plot 3", 115), ("big pen", 175), ("plot 4", 290),
    ("lake", 345), ("whistle", 205), ("beam", 230), ("ticket", 600), ("big pen", 175), ("big pen", 175), ("grand", 375), ("nightmeadow", 805),
    ("gem chute", 345), ("grand", 375), ("grand", 375), ("grand", 375), ("scoop", 275), ("cart", 370), ("monocle", 125)]
ROOM = {"big pen": 3, "plot 3": 3, "plot 4": 3, "grand": 2}
NICE = sorted([230, 345, 520, 920, 1380, 1725, 2875, 4025, 6900, 10350, 13800, 23000, 300, 800, 1500, 2500, 4000, 6500, 20000])
# minutes awake, minutes on ponies, new ponies a day, what the rest goes on
PLAYERS = {"only ponies": (15, 15, 5, "none"), "a bit of all": (15, 7, 3, "stories first"), "hunts bits": (19, 7, 3.5, "best per minute")}


def players():
    for who, (awake, pony_min, a_day, taste) in PLAYERS.items():
        herd, bits, won, room, todo, nice = [], 0.0, 0.0, 6, list(USEFUL), list(NICE)
        left, ready, spent = list(STORIES), None, 0
        print(f"{who}\n  day  ponies   gems  other | in hand  bought so far")
        for day in range(1, 16):
            won = min(len(POOL), won + a_day)
            while len(herd) < min(int(won), room):
                herd.append([POOL[len(herd)], 0])
            gems = sum(RATE * HAPPY * (1 + 0.2 * lv) * GEM[r] - FOOD for r, lv in herd) * (0.5 if day == 1 else 1)
            other, t = 0.0, awake - pony_min - 1.0           # (a minute for the Market)
            if taste != "none":
                # The show: she wins when one of hers is good enough (coat 40 + 10 a level is the hardest).
                other += 40 + 20 * min(day, SHOW_TOPS_OUT) if day <= 2 or max(lv for _, lv in herd) >= min(5, day // 2) else 0
                t -= 1
                offer = [x for x in left if x[3] <= day]
                again = [x for x in DAILY if x[3] <= day and (day - x[3]) % x[4] == 0]
                best = sorted(offer + again, key=lambda x: -x[1] / x[2]) if taste == "best per minute" else \
                    offer + sorted(again, key=lambda x: (hash_of(x[0]) + day * 7) % 17)
                for x in best:
                    if x[2] <= t and not (x[0] == "appleloosa" and ("ticket", 600) in todo):
                        t -= x[2]; other += x[1]
                        if x[4] == 0:
                            left.remove(x)
            bits += gems + other
            while todo and bits >= todo[0][1]:
                name, cost = todo.pop(0); bits -= cost; spent += cost; room += ROOM.get(name, 0)
            if not todo:
                ready = ready or day
                while nice and bits >= nice[0]:
                    spent += nice[0]; bits -= nice.pop(0)
            for p in herd:
                p[1] = min(5, p[1] + 1)
            print(f"  {day:3d}  {len(herd):6d}  {gems:5.0f}  {other:5.0f} | {bits:7.0f}  {spent:7d}  "
                  f"useful {len(USEFUL) - len(todo)}/{len(USEFUL)}, nice {len(NICE) - len(nice)}/{len(NICE)}")
        print(f"  everything useful by day {ready}")
    print(f"all useful {sum(c for _, c in USEFUL)}, all nice {sum(NICE)}")


def hash_of(s):
    return sum(ord(c) * (i + 1) for i, c in enumerate(s))


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--runs", type=int, default=2000); ap.add_argument("--players", action="store_true"); a = ap.parse_args()
    if a.players:
        players(); return 0
    rng = random.Random(1)
    print(f"ECON_V2 quota {RULES['quota']}")
    for s in STRATS:
        rs = [run(s, RULES, rng) for _ in range(a.runs)]
        all7 = sum(1 for x in rs if not x["placed"]) / len(rs) * 100
        print(f"  {s:14s} reach day 7 {all7:5.1f}%  days met {statistics.mean(len(x['met']) for x in rs):.1f}/6  "
              f"missed {statistics.mean(x['missed'] for x in rs):.1f}  placed {sum(x['placed'] for x in rs)/len(rs)*100:4.1f}%  "
              f"collectors took {statistics.mean(x['taken'] for x in rs):.1f}  loved given {statistics.mean(x['given_loved'] for x in rs):.1f}  "
              f"herd {statistics.median(x['herd'] for x in rs)}  named {statistics.median(x['named'] for x in rs)}  bits {statistics.median(x['bits'] for x in rs):.0f}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
