#!/usr/bin/env python3
"""Drop Godot import caches older than their source asset, so the next import rebuilds them.

WHY (2026-10-23): Fluttershy, Twilight and Rainbow Dash were re-exported after their first
import, and Godot kept serving the old cached scene, which had the eyeballs hanging off the
back of the head. Every fresh checkout imported correctly, so the bug lived only in the
working copy the owner plays from. Run before launching or exporting (play.sh does).
Prints how many cache files it removed or found missing.
"""
import glob, json, os, re, sys

game = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
os.chdir(game)
removed = 0
for imp in glob.glob("assets/**/*.import", recursive=True):
    src = imp[: -len(".import")]
    if not os.path.exists(src):
        continue
    text = open(imp, errors="ignore").read()
    for m in re.finditer(r'"(res://\.godot/imported/[^"]+)"', text):
        cached = m.group(1).replace("res://", "")
        # (2026-12-31: a pull or a merge brings models that were never imported here; the game then died in its warm-up.)
        if not os.path.exists(cached):
            removed += 1
            continue
        if os.path.getmtime(src) > os.path.getmtime(cached) + 1:
            base = re.sub(r"\.(scn|ctex|res)$", "", cached)
            for f in glob.glob(base + "*"):
                os.remove(f)
                removed += 1

# WHY (playtest 2026-12-07): the friend's Windows build died every few minutes. Every 3D
# texture the conversion pipeline writes was imported lossless, so it sat in video memory
# uncompressed: about 3 GB of pony textures, 3.7 GB of video memory just after boot. A 6 GB
# card ran out mid-play, and Direct3D 12 lost the device (the Windows VM crashed the same way
# at its 4 GB budget and played on once given more). Godot flips a texture to compressed only
# when the editor GUI sees it used in 3D, which a headless pipeline never does, so this sets
# it: BC7 high quality, mipmaps on model textures, normal-map recompression off. UI art stays
# lossless. Changed settings drop the cached texture so the next import rebuilds it.
compressed = 0
for imp in (glob.glob("assets/converted/**/*.png.import", recursive=True)
            + glob.glob("assets/models/**/*.png.import", recursive=True)
            + glob.glob("assets/sky/**/*.png.import", recursive=True)):
    text = open(imp, errors="ignore").read()
    new = re.sub(r"^compress/mode=0$", "compress/mode=2", text, flags=re.M)
    if new == text and "compress/high_quality=true" in text:
        continue
    new = re.sub(r"^compress/high_quality=false$", "compress/high_quality=true", new, flags=re.M)
    new = re.sub(r"^compress/normal_map=0$", "compress/normal_map=2", new, flags=re.M)
    new = re.sub(r"^detect_3d/compress_to=1$", "detect_3d/compress_to=0", new, flags=re.M)
    if not imp.startswith("assets/sky"):
        new = re.sub(r"^mipmaps/generate=false$", "mipmaps/generate=true", new, flags=re.M)
    if new == text:
        continue
    open(imp, "w").write(new)
    for m in re.finditer(r'"(res://\.godot/imported/[^"]+)"', text):
        base = re.sub(r"\.(ctex)$", "", m.group(1).replace("res://", ""))
        for f in glob.glob(base + "*"):
            os.remove(f)
            removed += 1
    compressed += 1
print("COMPRESSED_3D_TEXTURES %d" % compressed, file=sys.stderr)

# WHY (owner playtest 2026-12-24): 3 GB of video memory at the start, twice what the 2026-12-08 cut
# left, most of it valley pictures at 2048 px and bump and shine maps that the toon shader never
# draws. tools/texture_limits.json holds the longest side for each; the folder is not in git, so
# the size is set here.
limited = 0
limits = os.path.join(os.path.dirname(os.path.abspath(__file__)), "texture_limits.json")
for name, side in json.load(open(limits)).items():
    imp = "assets/converted/%s.import" % name
    if not os.path.exists(imp):
        continue
    text = open(imp, errors="ignore").read()
    new = re.sub(r"^process/size_limit=.*$", "process/size_limit=%d" % side, text, flags=re.M)
    if new == text:
        continue
    open(imp, "w").write(new)
    for m in re.finditer(r'"(res://\.godot/imported/[^"]+)"', text):
        for f in glob.glob(glob.escape(re.sub(r"\.(ctex)$", "", m.group(1).replace("res://", ""))) + "*"):
            os.remove(f)
            removed += 1
    limited += 1
print("LIMITED_TEXTURES %d" % limited, file=sys.stderr)
print("STALE_IMPORTS_REMOVED %d" % removed)
sys.exit(0)
