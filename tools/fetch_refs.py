#!/usr/bin/env python3
"""Fetch show screencaps (stills + GIFs) from Derpibooru as animation/cinema reference.
Local study material only: playtest/refs/<moment>/ is never committed or shipped.
Run: python3 tools/fetch_refs.py   (edit MOMENTS to add more)
"""
import json, os, sys, time, urllib.parse, urllib.request

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "playtest", "refs")
UA = "filly-rancher-refs/1.0"
BASE = "screencap,safe,-edit,-edited screencap,-animated screencap edit"
MOMENTS = {
    "derpy_flying": ("derpy hooves,solo,flying,animated", 14),
    "derpy_crash": ("derpy hooves,solo,crash", 8),
    "derpy_smile": ("derpy hooves,solo,smiling,animated", 10),
    "derpy_face": ("derpy hooves,solo,cute", 12),
    "derpy_muffin": ("derpy hooves,muffin", 10),
    "derpy_mail": ("derpy hooves,mail", 8),
    "maud_deadpan": ("maud pie,solo", 12),
    "maud_boulder": ("maud pie,boulder (pet)", 8),
    "maud_pinkie": ("maud pie,pinkie pie", 8),
    "rarity_faint": ("rarity,fainting couch", 8),
    "applejack_buck": ("applejack,applebucking", 8),
    "pinkie_pop": ("pinkie pie,pinkie being pinkie", 10),
    "trixie_stage": ("trixie,cape,hat", 10),
    "fluttershy_shy": ("fluttershy,shy", 10),
    "rainbow_flying": ("rainbow dash,flying", 10),
    "twilight_magic": ("twilight sparkle,magic", 10),
    "octavia_cello": ("octavia melody,cello", 8),
}


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read()


def main(only=None):
    for name, (q, n) in MOMENTS.items():
        if only and name not in only:
            continue
        d = os.path.join(OUT, name)
        os.makedirs(d, exist_ok=True)
        url = "https://derpibooru.org/api/v1/json/search/images?" + urllib.parse.urlencode(
            {"q": BASE + "," + q, "sf": "score", "per_page": n})
        imgs = json.loads(get(url))["images"]
        index = []
        for im in imgs:
            src = im["representations"]["large"] if im["format"] != "gif" else im["view_url"]
            ext = os.path.splitext(urllib.parse.urlparse(src).path)[1] or ".png"
            path = os.path.join(d, "%d%s" % (im["id"], ext))
            if not os.path.exists(path) and im.get("size", 0) < 25_000_000:
                try:
                    open(path, "wb").write(get(src))
                except Exception as e:
                    print("skip", im["id"], e)
                    continue
                time.sleep(0.4)
            eps = [t for t in im["tags"] if t.startswith("episode:") or t.startswith("season ")]
            index.append({"id": im["id"], "file": os.path.basename(path), "score": im["score"],
                          "tags": eps, "src": "https://derpibooru.org/images/%d" % im["id"]})
        json.dump(index, open(os.path.join(d, "index.json"), "w"), indent=1)
        print(name, len(index))
        time.sleep(1)


if __name__ == "__main__":
    main(sys.argv[1:] or None)
