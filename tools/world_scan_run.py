#!/usr/bin/env python3
"""WHAT IS WRONG WITH THE WORLD, by measurement (owner, 2026-12-24). First write the world down, then ask:
  GPU_ROOT=$PWD GPU_DONE='^WORLD_DUMP_DONE' scratchpad/gpu_run.sh dump "/abs/d/world.json" -s res://scenes/test/world_dump.gd -- --out=/abs/d
  python3 tools/world_scan_run.py /abs/d flicker|ground|reach|cliffs|unseen|through|banks|edge|sizes|twins|hangs|glades|seat [place ...]
Not headless: there a MultiMesh has no copies. One line a finding; tools/world_scan/*.py say what each means."""
import importlib, os, sys
os.environ.setdefault("OMP_NUM_THREADS", "3")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from world_scan.world import World
ALL = ["valley", "palace", "factory", "deep_everfree", "crystal_caves", "tide_beach", "appleloosa", "cloudsdale"]
w = World(sys.argv[1])
what = importlib.import_module("world_scan." + sys.argv[2])
total = 0
for place in sys.argv[3:] or ALL:
    total += len(what.report(w, place))
print("%s_SCAN_DONE %d" % (sys.argv[2].upper(), total))
