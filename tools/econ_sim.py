#!/usr/bin/env python3
"""Economy simulation for Filly Rancher (OVERHAUL.md section 4c).

Simulates thousands of 7-day runs under different player strategies and reports
when the quota is met, money curves, and how many ponies each strategy ends with.

Every number comes from the game's own GDScript (parsed at start-up), so the sim
cannot drift from the code. The player model (how long a catch takes, how long a
player stays awake) is the sim's own assumption, listed in ASSUMPTIONS below and
printed with every report.

    python3 tools/econ_sim.py                 # 2000 runs per strategy, text report
    python3 tools/econ_sim.py --runs 5000 --json build/econ_baseline.json
"""
from __future__ import annotations

import argparse
import json
import random
import re
import statistics
import sys
from dataclasses import dataclass, field
from pathlib import Path

GAME = Path(__file__).resolve().parent.parent / "game"


# --- constants read from the game ------------------------------------------------------

def _const(path: str, name: str) -> float:
    src = (GAME / path).read_text()
    m = re.search(rf"^const {name}\s*(?::\s*\w+)?\s*:?=\s*([-0-9.]+)", src, re.M)
    if not m:
        raise SystemExit(f"econ_sim: const {name} not found in {path}")
    return float(m.group(1))


def _dict_const(path: str, name: str) -> list[float]:
    src = (GAME / path).read_text()
    m = re.search(rf"^const {name}[^{{]*\{{(.*?)\}}", src, re.M | re.S)
    if not m:
        raise SystemExit(f"econ_sim: dict const {name} not found in {path}")
    return [float(v) for v in re.findall(r":\s*([-0-9.]+)", m.group(1))]


def _shop_cost(item: str) -> int:
    src = (GAME / "data/shop" / f"{item}.tres").read_text()
    return int(re.search(r"^cost = (\d+)", src, re.M).group(1))


def _plot(item: str) -> tuple[int, int]:
    src = (GAME / "data/plots" / f"{item}.tres").read_text()
    cost = int(re.search(r"^cost = (\d+)", src, re.M).group(1))
    cap = int(re.search(r"^capacity = (\d+)", src, re.M).group(1))
    return cost, cap


def load_game_numbers() -> dict:
    n = {
        "cycle_seconds": _const("systems/world_state.gd", "CYCLE_SECONDS"),
        "start_balance": _const("systems/ledger.gd", "STARTING_BALANCE"),
        "period_cycles": int(_const("systems/ledger.gd", "PERIOD_CYCLES")),
        "quota": int(_const("systems/ledger.gd", "STARTING_QUOTA")),
        "ceiling": _const("systems/ledger.gd", "CEILING"),
        "blank_fee": _const("systems/ledger.gd", "BLANK_INTAKE_FEE"),
        "upkeep_base": _const("systems/ledger.gd", "UPKEEP_BASE"),
        "upkeep_plot": _const("systems/ledger.gd", "UPKEEP_PER_PLOT"),
        "interest": _const("systems/ledger.gd", "INTEREST_RATE"),
        "min_charge": _const("systems/ledger.gd", "MIN_SERVICE_CHARGE"),
        "stock_credit": _const("systems/ledger.gd", "DELIVERY_CREDIT_STOCK"),
        "named_mult": _const("systems/ledger.gd", "DELIVERY_NAMED_MULTIPLIER"),
        "named_units": _dict_const("systems/ledger.gd", "DELIVERY_UNIT_BY_RARITY"),
        "handler_share": _const("systems/ledger.gd", "HANDLER_SHARE"),
        "collector_fee": _const("systems/ledger.gd", "COLLECTOR_FEE"),
        "gem_values": _dict_const("systems/economy.gd", "GEM_VALUE_BY_RARITY"),
        "gem_period": _const("systems/production.gd", "PRODUCTION_PERIOD_SECONDS"),
        "bloom_seconds": _const("systems/bloom.gd", "GOOD_CARE_SECONDS"),
        "hunger_full_to_starving": _const("systems/needs.gd", "HUNGER_FULL_TO_STARVING_SECONDS"),
        "hungry_at": _const("systems/needs.gd", "HUNGRY_THRESHOLD"),
        "respawn_seconds": _const("world/spawner.gd", "STOCK_RESPAWN_SECONDS"),
        "hay_cost": _shop_cost("hay"),
        "pen_small": _plot("pen_small"),
        "pen_large": _plot("pen_large"),
        "pen_grand": _plot("pen_grand"),
    }
    return n


# --- the player model (the sim's assumptions, not the game's) --------------------------

ASSUMPTIONS = {
    "catch_seconds": "35 s per Drifter caught (walk + aim + reel), from the input bots' catch times",
    "trip_seconds": "90 s per round trip to the pens and the Depot",
    "named_find_chance": "a named pony turns up once per ~6 min of roaming; 43 exist (16 common, 13 uncommon, 11 rare, 3 legendary)",
    "sleep": "sleeping at the farmhouse skips to dawn at any hour; pens tick through the night",
    "food": "hay at 1 bit a portion; a pony eats every (hungry_at * full_to_starving) s",
    "gems": "penned ponies make gems at the best rate when fed (Production), all rarities value as the pony's rarity, Drifters as common",
}
CATCH_S = 35.0
TRIP_S = 90.0
NAMED_EVERY_S = 360.0


@dataclass
class Pony:
    named: bool
    rarity: int = 0
    bloomed: bool = False
    level: int = 0          # days kept (the "leveled up" ponies)


@dataclass
class Run:
    strategy: str
    bits: float = 0.0
    balance: float = 0.0
    ponies: list = field(default_factory=list)
    pen_cap: int = 3
    plots: int = 1
    delivered_period: int = 0
    delivered_total: int = 0
    sacrificed_named: int = 0
    tier: int = 0
    quota_met_day: list = field(default_factory=list)   # day the quota was met, per period
    money_curve: list = field(default_factory=list)     # purse at each dawn
    balance_curve: list = field(default_factory=list)
    punished: int = 0
    closed: bool = False
    awake_s_total: float = 0.0


# strategy -> (awake seconds per day, deliver drifters?, deliver named?, keep favourites)
STRATEGIES = {
    "optimizer": dict(awake=480, deliver_drifters=True, deliver_named="low", buy_pens=True),
    "hoarder": dict(awake=900, deliver_drifters=True, deliver_named="never", buy_pens=True),
    "sacrifice_all": dict(awake=900, deliver_drifters=True, deliver_named="all", buy_pens=True),
    "save_everyone": dict(awake=900, deliver_drifters=False, deliver_named="never", buy_pens=True),
    "random": dict(awake=None, deliver_drifters=None, deliver_named="random", buy_pens=None),
}


def simulate(strategy: str, n: dict, rng: random.Random, days: int = 7) -> Run:
    cfg = dict(STRATEGIES[strategy])
    if strategy == "random":
        cfg["awake"] = rng.choice([240, 480, 900, 1200])
        cfg["deliver_drifters"] = rng.random() < 0.7
        cfg["buy_pens"] = rng.random() < 0.6
    r = Run(strategy, balance=n["start_balance"])
    r.pen_cap = n["pen_small"][1]
    eat_every = n["hungry_at"] * n["hunger_full_to_starving"]
    for day in range(1, days + 1):
        awake = float(cfg["awake"])
        r.awake_s_total += awake
        t = 0.0
        # Morning: deliver whoever is Bloomed (and named, by policy) before going out.
        def deliver_ready():
            for p in list(r.ponies):
                take = False
                if not p.named and p.bloomed and cfg["deliver_drifters"]:
                    take = True
                elif p.named:
                    pol = cfg["deliver_named"]
                    if pol == "all":
                        take = True
                    elif pol == "low" and p.rarity <= 1 and p.level == 0:
                        take = True
                    elif pol == "random" and rng.random() < 0.3:
                        take = True
                if not take:
                    continue
                r.ponies.remove(p)
                if p.named:
                    credit = n["named_units"][p.rarity] * n["named_mult"]
                    r.sacrificed_named += 1
                else:
                    credit = n["stock_credit"]
                applied = min(credit, max(0.0, r.balance))
                r.balance -= applied
                r.bits += round(credit * n["handler_share"]) + (credit - applied)
                r.delivered_period += 1
                r.delivered_total += 1
                if r.delivered_period == n["quota"]:
                    r.quota_met_day.append(day)
        deliver_ready()
        # Work: catch until the pens are full or the day's awake time is spent.
        while t + CATCH_S <= awake and len(r.ponies) < r.pen_cap:
            t += CATCH_S
            if rng.random() < CATCH_S / NAMED_EVERY_S:
                rar = rng.choices([0, 1, 2, 3], weights=[16, 13, 11, 3])[0]
                r.ponies.append(Pony(named=True, rarity=rar, bloomed=True))
            else:
                r.ponies.append(Pony(named=False))
        t += TRIP_S
        # Pens: buy more space when affordable.
        if cfg["buy_pens"]:
            for cost, cap in (n["pen_large"], n["pen_grand"]):
                if r.bits >= cost and r.plots < 6:
                    r.bits -= cost
                    r.plots += 1
                    r.pen_cap += cap
        deliver_ready()
        # Production while awake and asleep (sleep ticks the pens to dawn).
        live_s = n["cycle_seconds"]
        meals = len(r.ponies) * live_s / eat_every
        r.bits -= meals * n["hay_cost"] / 20.0 * 20.0 / 20.0  # one bit a portion
        for p in r.ponies:
            gems = live_s / n["gem_period"]
            r.bits += gems * n["gem_values"][p.rarity if p.named else 0]
            if not p.named and live_s - awake >= n["bloom_seconds"]:
                p.bloomed = True
            p.level += 1
        r.bits = max(0.0, r.bits)
        # Collection day at the end of every period.
        if day % n["period_cycles"] == 0:
            met = r.delivered_period >= n["quota"]
            if not r.closed and r.balance <= 0 and met:
                r.closed = True
            if not r.closed:
                r.balance += n["upkeep_base"] + (r.plots - 1) * n["upkeep_plot"]
                r.balance += max(n["min_charge"], round(r.balance * n["interest"]))
            if met and r.balance <= n["ceiling"]:
                r.tier = max(0, r.tier - 1)
            else:
                r.punished += 1
                if r.tier == 0:
                    r.bits = max(0.0, r.bits - n["collector_fee"])
                r.tier = min(r.tier + 1, 4)
            if len(r.quota_met_day) < day // n["period_cycles"]:
                r.quota_met_day.append(None)
            r.delivered_period = 0
        r.money_curve.append(round(r.bits))
        r.balance_curve.append(round(r.balance))
    return r


def summarise(runs: list[Run], n: dict) -> dict:
    first = [x.quota_met_day[0] for x in runs if x.quota_met_day and x.quota_met_day[0]]
    return {
        "runs": len(runs),
        "quota_met_period1_pct": round(100.0 * len(first) / len(runs), 1),
        "quota_met_day_median": statistics.median(first) if first else None,
        "quota_met_by_day_2_pct": round(100.0 * sum(1 for d in first if d <= 2) / len(runs), 1),
        "purse_by_day_median": [statistics.median(x.money_curve[i] for x in runs) for i in range(len(runs[0].money_curve))],
        "debt_by_day_median": [statistics.median(x.balance_curve[i] for x in runs) for i in range(len(runs[0].balance_curve))],
        "ponies_at_end_median": statistics.median(len(x.ponies) for x in runs),
        "named_kept_median": statistics.median(sum(1 for p in x.ponies if p.named) for x in runs),
        "named_sacrificed_median": statistics.median(x.sacrificed_named for x in runs),
        "punished_median": statistics.median(x.punished for x in runs),
        "account_closed_pct": round(100.0 * sum(1 for x in runs if x.closed) / len(runs), 1),
        "awake_minutes_week_median": round(statistics.median(x.awake_s_total for x in runs) / 60.0, 1),
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--runs", type=int, default=2000)
    ap.add_argument("--days", type=int, default=7)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--json")
    a = ap.parse_args()
    n = load_game_numbers()
    rng = random.Random(a.seed)
    report = {"game_numbers": n, "assumptions": ASSUMPTIONS, "strategies": {}}
    for s in STRATEGIES:
        runs = [simulate(s, n, rng, a.days) for _ in range(a.runs)]
        report["strategies"][s] = summarise(runs, n)
    print(f"ECON_SIM runs={a.runs} days={a.days}  quota {n['quota']} per {n['period_cycles']} days, debt {n['start_balance']:.0f}")
    for s, v in report["strategies"].items():
        print(f"  {s:14s} quota met in period 1: {v['quota_met_period1_pct']:5.1f}%  median day {v['quota_met_day_median']}  "
              f"by day 2: {v['quota_met_by_day_2_pct']:5.1f}%  purse d7 {v['purse_by_day_median'][-1]:>7}  "
              f"debt d7 {v['debt_by_day_median'][-1]:>7}  ponies {v['ponies_at_end_median']}  named kept {v['named_kept_median']}  "
              f"sacrificed {v['named_sacrificed_median']}  punished {v['punished_median']}  awake {v['awake_minutes_week_median']} min")
    if a.json:
        Path(a.json).parent.mkdir(parents=True, exist_ok=True)
        Path(a.json).write_text(json.dumps(report, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
