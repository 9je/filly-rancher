#!/usr/bin/env python3
"""Every line a voiced pony says that has no take yet.  voice_missing.py [game dir]
Prints: pony <tab> key <tab> text <tab> where"""
import os, re, sys
G = sys.argv[1] if len(sys.argv) > 1 else "game"
P = "game/assets/audio/voice/proof"
V = ["applejack", "derpyhooves", "fluttershy", "maudpie", "octavia", "pinkiepie", "rainbowdash", "rarity", "trixie", "twilight"]
seen = set()
def out(p, k, t, w):
    if (p, k) in seen or any(os.path.exists(f"{P}/{p}/{k}{e}") for e in (".wav", ".ogg", ".mp3")): return
    seen.add((p, k)); print(f"{p}\t{k}\t{t}\t{w}")
words = lambda t: "say_" + re.sub(r"[^a-z0-9]+", "_", t.lower()).strip("_")
for d, _, fs in os.walk(G):
    if "/test" in d or "/assets" in d: continue
    for f in fs:
        if not f.endswith(".gd"): continue
        s = open(f"{d}/{f}", errors="ignore").read()
        for m in re.finditer(r'"([a-z]+)/(\w+)",\s*"((?:[^"\\]|\\.)+)"', s):
            if m[1] in V: out(m[1], m[2], m[3], f)
        if d.endswith("char_games") and f[:-3] in V:
            for m in re.finditer(r'\bsay\(([^\n]*)', s):
                for t in re.findall(r'"((?:[^"\\]|\\.)+)"', m[1]): out(f[:-3], words(t), t, f)
