#!/usr/bin/env python3
"""LAST: what stood side by side at half size and grew into itself (buckets, barrels, crates: they flickered where they
crossed), moved apart by hand. Writes world/data/valley_sizes.json. key: {number: (x, z, up or None, times or None)}"""
import json, os
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/")
MOVES = {
    "rnl_sweetapple_applebucket": {13: (-28.71, 32.44), 14: (-28.26, 31.86), 15: (-29.18, 31.76), 17: (-24.15, 27.45), 18: (-23.42, 27.28),
                                   21: (-79.6, 58.12), 22: (-80.12, 57.58)},
    "rnl_ponyville_barrel_small": {27: (18.72, -19.64), 29: (25.58, -13.55), 34: (23.70, -16.78)},
    # A crate in a barrel by the kiosk; three round (and through) a lamppost, the top one on the air; two in one spot.
    "rnl_ponyville_crate_small": {18: (22.60, -13.62), 12: (-18.02, 12.74), 14: (-17.96, 13.68), 13: (-17.98, 13.22, 1.99, 0.72),
                                  44: (-67.27, 46.82), 45: (-66.24, 45.80),
                                  # The same at Rarity's door: a big one hung over a gap between two small ones.
                                  31: (41.78, 27.10), 32: (42.67, 26.84), 33: (42.24, 26.96, 2.30, 0.66)},
    # Bales that kept the height of the heap they once lay on.
    "rnl_haybale": {70: (57.34, 41.82, 1.24), 71: (56.80, 40.89, 1.245), 72: (56.37, 40.36, 1.255), 73: (56.72, 40.60, 1.88),
                    50: (-60.69, 38.98, 3.0), 51: (-60.60, 39.00, 3.64), 53: (-61.60, 38.75, 2.99), 55: (-61.50, 39.98, 2.99)},
    # Jugs set over the bench, not the table; a pot on the slope.
    "applejuice": {1: (-52.78, 55.68), 3: (-51.08, 53.50)},
    "rnl_plantpot2": {7: (60.53, -51.195, 2.17)},
    # Out of the well.
    "rnl_sweetapple_barrel": {0: (-58.98, 51.12)},
}
# Sunk in the lawn (picnic tables to the seat, a chair at the umbrella): their height, where they stand.
UP = {"picnictable": {"6": 1.288, "5": 1.244},
      "rnl_pool_table_chair": {"17": 1.284, "18": 1.261},
      "rnl_sweetapple_applebucket": {"7": 1.65, "4": 1.497},
      "rnl_ponyville_crate_small": {"7": 1.215}}
# The hospital stood lower than Rarity's shop: [x, z, up, times, taller].
WHOLE = {"rnl_ponyville_general_hospital": {0: [49.814, -53.56, 2.458, 1.65, 1.25]}}
if __name__ == "__main__":
    P = json.load(open(ROOT + "assets/converted/rnl/placements.json"))
    f = ROOT + "world/data/valley_sizes.json"
    S = json.load(open(f))
    for key, of in MOVES.items():
        rows = S["rows"].setdefault(key, {})
        for i, to in of.items():
            m = P[key]["xf"][i]
            r = rows.setdefault(str(i), [m[0][3], -m[1][3], round(m[2][3], 3), 1.0])
            had = S.setdefault("spread", {}).setdefault(key, {}).setdefault(str(i), r[3])
            rows[str(i)] = [to[0], to[1], to[2] if len(to) > 2 else r[2], round(had * (to[3] if len(to) > 3 else 1.0), 4)]
    for key, of in UP.items():
        rows = S["rows"].setdefault(key, {})
        for i, y in of.items():
            m = P[key]["xf"][int(i)]
            rows.setdefault(str(i), [m[0][3], -m[1][3], 0.0, 1.0])[2] = y
    for key, of in WHOLE.items():
        for i, r in of.items():
            S["rows"][key][str(i)] = r
    json.dump(S, open(f, "w"), separators=(",", ":"))
