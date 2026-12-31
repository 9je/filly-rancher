#!/usr/bin/env python3
"""WHAT EACH PONY'S GAME READS FROM DISK, from what its own file names: game/world/games_need.gd (lag 1A).
  python3 tools/games_need.py           writes it
  python3 tools/games_need.py --check   says so (exit 1) if it is not what the games say now
test/test_games_need.gd asks the same without Python. Any &"name" in a game's file that is a model of
assets/models/games or a cue of encounters/scene_sound.gd counts: one too many costs a worker a moment, one missing
costs the player a frame."""
import glob, os, re, sys
here = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + "/game/"
skip = {"char_game", "registry", "tumble_helper"}
props = {os.path.basename(f)[:-4] for f in glob.glob(here + "assets/models/games/*.glb")}
cues = set(re.findall(r'^\t&"(\w+)": \{"path"', open(here + "encounters/scene_sound.gd").read(), re.M))

def row(names):
    return "[" + ", ".join('&"%s"' % n for n in sorted(names)) + "]"

out = ['extends RefCounted', '## WHAT EACH GAME READS FROM DISK (lag 1A). Made by tools/games_need.py, held by test/test_games_need.gd: do not edit.',
       '## CharGame.survey() has it all read on workers before her game runs.']
for name, all_ in (("PROPS", props), ("CUES", cues)):
    out += ["const %s := {" % name]
    for f in sorted(glob.glob(here + "char_games/*.gd")):
        who = os.path.basename(f)[:-3]
        if who in skip:
            continue
        code = "\n".join(re.sub(r'(^|\s)#.*', '', l) for l in open(f).read().split("\n"))
        mine = {n for n in re.findall(r'&"(\w+)"', code) if n in all_}
        # A name with a number in it ("ly_%d"): all of them.
        for stem in re.findall(r'"(\w+_)%d"', code):
            mine |= {n for n in all_ if re.fullmatch(stem + r"\d+", n)}
        # And the things made by a script of the world that the game loads (world/lyra_hand.gd).
        for by in re.findall(r'load\("res://(world/\w+\.gd)"\)', code):
            if by != "world/game_props.gd" and os.path.exists(here + by):
                mine |= {n for n in re.findall(r'GameProps\.make\(&"(\w+)"', open(here + by).read()) if n in all_}
        if mine:
            out.append('\t&"%s": %s,' % (who, row(mine)))
    out.append("}")
text = "\n".join(out) + "\n"
to = here + "world/games_need.gd"
if "--check" in sys.argv:
    same = os.path.exists(to) and open(to).read() == text
    print("GAMES_NEED_OK" if same else "GAMES_NEED_OLD: run tools/games_need.py")
    sys.exit(0 if same else 1)
open(to, "w").write(text)
