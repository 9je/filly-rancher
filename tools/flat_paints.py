#!/usr/bin/env python3
"""THE MAP'S PICTURES THAT ARE ONE COLOR (lag 1A, 2026-12-25). Half the map's paints are a picture file with nothing in it but a
single color, and every one of them is a surface, and a draw, of its own (systems/flat_paint.gd puts those of one model on
one little palette). This finds them: no hole, no spread to speak of (standard deviation under 1.5 of 255 in every channel, and
98 of 100 pixels within 8: a faint speckle in the plaster is a drawing, and stays), and writes {file: color} to game/world/data/flat_paints.json.   usage: flat_paints.py"""
import glob, json, os
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/game/"
got = {}
files = sorted(glob.glob(HERE + "assets/converted/rnl/props_lib_*.png") + glob.glob(HERE + "assets/converted/rnl/backdrop_*.png"))
for f in files:
    im = Image.open(f)
    im.draft("RGB", (256, 256))
    a = np.asarray(im.convert("RGBA")).reshape(-1, 4)
    if a[:, 3].min() < 250: continue
    a = a[:, :3].astype(np.float64)
    if a.std(0).max() < 1.5 and (np.percentile(a, 99, axis=0) - np.percentile(a, 1, axis=0)).max() <= 8:
        got[os.path.basename(f)] = "%02x%02x%02x" % tuple(int(round(x)) for x in a.mean(0))
json.dump(got, open(HERE + "world/data/flat_paints.json", "w"), indent=0, sort_keys=True)
print("%d of %d pictures are one color" % (len(got), len(files)))
