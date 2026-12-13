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
    "quota": [0, 12, 30, 55, 90, 140, 220],   # Yield due by nightfall, days 1-7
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


def main():
    ap = argparse.ArgumentParser(); ap.add_argument("--runs", type=int, default=2000); a = ap.parse_args()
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
