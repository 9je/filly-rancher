#!/usr/bin/env python3
"""Import settings for the RnL valley's extracted textures (core-loop).

Godot extracts the glbs' packed images into game/assets/converted/rnl/ and imports them
lossless at full size by default: 64 of them are 4096 px, which made the valley's prop
library take ~18 s to load and filled VRAM. This sets every one to VRAM-compressed (BC on
desktop) with a 2048 px cap, then the caller re-imports:

    python3 tools/rnl_import_settings.py && tools/bin/godot --headless --path game --import
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets",
                    "converted", "rnl")
SETTINGS = {"compress/mode": "2", "process/size_limit": "2048", "mipmaps/generate": "true"}
LIMITS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "texture_limits.json")))


def main() -> int:
    files = glob.glob(os.path.join(ROOT, "*.png.import")) + glob.glob(os.path.join(ROOT, "blend",
                                                                                     "*.png.import"))
    changed = 0
    for path in files:
        text = open(path).read()
        new = text
        # tools/texture_limits.json (fix_stale_imports.py) asks for less than the 2048 cap.
        name = os.path.relpath(path[: -len(".import")], os.path.dirname(ROOT)).replace(os.sep, "/")
        settings = dict(SETTINGS)
        if name in LIMITS:
            settings["process/size_limit"] = str(LIMITS[name])
        for key, value in settings.items():
            new = re.sub(r"(?m)^%s=.*$" % re.escape(key), "%s=%s" % (key, value), new)
        if new != text:
            open(path, "w").write(new)
            changed += 1
    print("RNL_IMPORT %d of %d texture imports changed" % (changed, len(files)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
