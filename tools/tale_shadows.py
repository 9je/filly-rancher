#!/usr/bin/env python3
"""The shadows the Crusaders' tales throw on their tent (game/world/camp_tales.gd, shaders/camp_canvas.gdshader), and on the
cards you pick from: one gray picture of 8 by 7 cells, white where the shadow is. Most are the game's own props and ponies,
seen from one side and filled in; the rest are drawn here.
usage: python3 tools/tale_shadows.py   -> game/assets/textures/tale_shadows.png and the list of cells"""
import json
import math
import os
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GAMES = os.path.join(ROOT, "game/assets/models/games/%s.glb")
PONY = os.path.join(ROOT, "game/assets/converted/ponies/%s.glb")
N, CELL, COLS, ROWS = 1024, 256, 8, 7
TYPES = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def glb(path):
    d = open(path, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    b = d[20 + n + 8:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = np.dtype(TYPES[a["componentType"]])
        w = WIDTH[a["type"]]
        off = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        step = v.get("byteStride", t.itemsize * w)
        raw = np.frombuffer(b, np.uint8, count=step * (a["count"] - 1) + t.itemsize * w, offset=off)
        idx = np.arange(a["count"])[:, None] * step + np.arange(t.itemsize * w)[None]
        return raw[idx].copy().view(t).reshape(a["count"], w)

    def local(nd):
        if "matrix" in nd:
            return np.array(nd["matrix"], float).reshape(4, 4).T
        m = np.eye(4)
        x, y, z, w = nd.get("rotation", (0, 0, 0, 1))
        m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                              [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                              [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(nd.get("scale", (1, 1, 1)))
        m[:3, 3] = nd.get("translation", (0, 0, 0))
        return m
    tris = []
    world = {}

    def walk(i, m):
        nd = j["nodes"][i]
        m = m @ local(nd)
        world[i] = m
        for c in nd.get("children", []):
            walk(c, m)
    for r in j["scenes"][j.get("scene", 0)]["nodes"]:
        walk(r, np.eye(4))
    for i, m in world.items():
        nd = j["nodes"][i]
        if "mesh" not in nd:
            continue
        for p in j["meshes"][nd["mesh"]]["primitives"]:
            v = acc(p["attributes"]["POSITION"]).astype(float)
            h = np.c_[v, np.ones(len(v))]
            if "skin" in nd:
                sk = j["skins"][nd["skin"]]
                ib = acc(sk["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
                js = np.array([world[q] for q in sk["joints"]]) @ ib
                ji = acc(p["attributes"]["JOINTS_0"]).astype(int)
                wi = acc(p["attributes"]["WEIGHTS_0"]).astype(float)
                if j["accessors"][p["attributes"]["WEIGHTS_0"]]["componentType"] != 5126:
                    wi /= wi.sum(1, keepdims=True)
                w = np.einsum("nk,nkab,nb->na", wi, js[ji], h)[:, :3]
            else:
                w = (h @ m.T)[:, :3]
            f = acc(p["indices"]).reshape(-1) if "indices" in p else np.arange(len(v))
            tris.append(w[f].reshape(-1, 3, 3))
    return np.concatenate(tris)


def fill(tris, yaw=0.0, pitch=0.0, box=None, pad=.06):
    """`tris` seen along -z after a turn, as large as the cell allows."""
    a, p = math.radians(yaw), math.radians(pitch)
    r = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    q = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]]) @ r
    t = (tris @ q.T)[:, :, :2]
    lo, hi = (t.reshape(-1, 2).min(0), t.reshape(-1, 2).max(0)) if box is None else box
    s = N * (1 - 2 * pad) / max(hi - lo)
    mid = (lo + hi) / 2
    im = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(im)
    for k in t:
        pts = [(N / 2 + (x - mid[0]) * s, N * (1 - pad) - (y - lo[1]) * s) for x, y in k]
        d.polygon(pts, fill=255)
    return im


def prop(name, yaw=0, pitch=0):
    return fill(glb(GAMES % name), yaw, pitch)


def pony(name, yaw=90, **k):
    return fill(glb(PONY % name), yaw, **k)


def draw(f):
    im = Image.new("L", (N, N), 0)
    f(ImageDraw.Draw(im), im)
    return im


def line(d, pts, w):
    d.line(pts, fill=255, width=w, joint="curve")
    for x, y in (pts[0], pts[-1]):
        d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=255)


def curve(cx, cy, rx, ry, a, b, n=40):
    return [(cx + rx * math.cos(math.radians(a + (b - a) * k / n)), cy + ry * math.sin(math.radians(a + (b - a) * k / n))) for k in range(n + 1)]


def word(text, size=700):
    def f(d, im):
        ft = None
        for p in ("game/assets/fonts/Baloo2-Bold.ttf", "game/ui/theme/fonts/Baloo2-Bold.ttf"):
            if os.path.exists(os.path.join(ROOT, p)):
                ft = ImageFont.truetype(os.path.join(ROOT, p), size)
        ft = ft or ImageFont.load_default(size)
        d.text((N / 2, N / 2), text, font=ft, fill=255, anchor="mm")
    return draw(f)


def teeth(d, im):
    for up in (1, -1):
        y = 512 + up * 40
        d.pieslice((150, 512 - 330 if up < 0 else 512 - 190, 874, 512 + 190 if up < 0 else 512 + 330), 0 if up > 0 else 180, 180 if up > 0 else 360, fill=255)
    d.rectangle((100, 470, 924, 554), fill=0)
    for k in range(7):
        x = 190 + k * 93
        d.rounded_rectangle((x, 380, x + 76, 490), 22, fill=255)
        d.rounded_rectangle((x, 534, x + 76, 644), 22, fill=255)
        d.line((x + 85, 330, x + 85, 480), fill=0, width=12)
        d.line((x + 85, 544, x + 85, 700), fill=0, width=12)


def shod(d, im):
    # One leg, down on the ground, and what it stands on.
    d.polygon([(380, 60), (650, 60), (620, 560), (660, 640), (730, 830), (300, 830), (370, 640), (410, 560)], fill=255)
    d.line((360, 650, 670, 650), fill=0, width=20)
    d.rounded_rectangle((250, 862, 780, 940), 30, fill=255)
    for x in (340, 515, 690):
        d.ellipse((x - 13, 888, x + 13, 914), fill=0)


def house(d, im):
    # It smiles.
    d.polygon([(110, 440), (512, 110), (914, 440)], fill=255)
    d.rectangle((180, 430, 844, 930), fill=255)
    d.rectangle((700, 130, 780, 380), fill=255)
    for x in (340, 684):
        d.rounded_rectangle((x - 62, 470, x + 62, 610), 20, fill=0)
    d.pieslice((330, 560, 694, 860), 10, 170, fill=0)


def spa(d, im):
    d.pieslice((120, 260, 904, 940), 0, 180, fill=255)
    d.rounded_rectangle((70, 560, 954, 640), 40, fill=255)
    for x in (250, 774):
        d.rectangle((x - 40, 860, x + 40, 950), fill=255)
    for x, y, r in ((300, 480, 90), (440, 420, 120), (600, 470, 100), (730, 490, 70), (560, 260, 50), (680, 200, 34), (380, 230, 38)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=255)


def hill(d, im):
    d.pieslice((-60, 480, 1084, 1500), 180, 360, fill=255)
    d.polygon([(420, 500), (420, 330), (512, 250), (604, 330), (604, 500)], fill=255)
    pts = [(512 + 150 * math.sin(k * .5) * (k / 20), 500 + k * 22) for k in range(21)]
    d.line(pts, fill=0, width=34, joint="curve")


def soup(d, im):
    d.pieslice((120, 160, 904, 900), 0, 180, fill=255)
    d.rounded_rectangle((80, 480, 944, 550), 34, fill=255)
    d.rectangle((400, 880, 624, 930), fill=255)
    for x in (330, 512, 694):
        line(d, [(x + 34 * math.sin(k * .5), 420 - k * 16) for k in range(20)], 36)


def pie(d, im):
    d.pieslice((130, 230, 894, 830), 180, 360, fill=255)
    d.polygon([(80, 540), (944, 540), (800, 800), (224, 800)], fill=255)
    d.line((90, 548, 934, 548), fill=0, width=18)
    for x in (380, 512, 644):
        d.line((x, 330, x - 20, 440), fill=0, width=24)
        line(d, [(x + 26 * math.sin(k * .5), 190 - k * 8) for k in range(16)], 28)


def ear(d, im):
    d.polygon([(250, 940), (210, 520), (330, 180), (430, 80), (560, 330), (620, 620), (600, 940)], fill=255)
    d.polygon([(330, 800), (310, 520), (410, 260), (490, 460), (510, 800)], fill=0)
    for r in (150, 270, 390):
        d.line(curve(600, 420, r, r, -48, 48), fill=255, width=44, joint="curve")


def burst(d, im):
    pts = []
    for k in range(22):
        r = 440 if k % 2 == 0 else (230 if k % 4 == 1 else 270)
        a = math.tau * k / 22
        pts.append((512 + r * math.cos(a), 512 + r * math.sin(a) * .85))
    d.polygon(pts, fill=255)


def bubble(text):
    def f(d, im):
        d.ellipse((90, 130, 934, 730), fill=255)
        d.polygon([(260, 640), (180, 930), (470, 700)], fill=255)
        im.paste(0, (0, 0), word(text, 520).point(lambda v: v).transform((N, N), Image.AFFINE, (1, 0, 0, 0, 1, 75)))
    return draw(f)


def sleep(d, im):
    d.ellipse((90, 250, 730, 890), fill=255)
    d.ellipse((270, 170, 850, 750), fill=0)
    for x, y, s in ((560, 470, 150), (700, 270, 200), (850, 60, 110)):
        line(d, [(x, y), (x + s * .8, y), (x, y + s), (x + s * .8, y + s)], max(24, int(s * .2)))


def smile(d, im):
    d.ellipse((92, 92, 932, 932), fill=255)
    for x in (360, 664):
        d.ellipse((x - 52, 310, x + 52, 450), fill=0)
    d.line(curve(512, 520, 260, 230, 15, 165), fill=0, width=48, joint="curve")


def dots(d, im):
    for x in (190, 512, 834):
        d.ellipse((x - 100, 500, x + 100, 700), fill=255)


def claw(d, im):
    for k in range(4):
        x = 170 + k * 200
        d.polygon([(x + 130, 90 + 40 * abs(k - 1.5)), (x + 90, 520), (x - 60, 940 - 60 * abs(k - 1.5)), (x + 10, 480)], fill=255)


def fork(d, im):
    line(d, [(512, 940), (512, 470)], 90)
    d.pieslice((330, 250, 694, 620), 0, 180, fill=255)
    for x in (360, 512, 664):
        line(d, [(x, 440), (x, 110)], 58)


def mouse(d, im):
    d.ellipse((230, 430, 800, 860), fill=255)
    d.polygon([(330, 480), (60, 740), (330, 850)], fill=255)
    d.ellipse((250, 300, 480, 540), fill=255)
    line(d, curve(860, 700, 110, 150, 120, -80), 34)
    d.ellipse((200, 600, 244, 644), fill=0)


def kite(d, im):
    d.polygon([(600, 60), (890, 330), (560, 720), (330, 280)], fill=255)
    d.line([(600, 60), (560, 720)], fill=0, width=16)
    d.line([(890, 330), (330, 280)], fill=0, width=16)
    pts = [(560 - k * 11, 720 + 5.6 * k + 46 * math.sin(k * .36)) for k in range(40)]
    line(d, pts, 18)
    for k in (9, 20, 31):
        x, y = pts[k]
        d.polygon([(x, y), (x - 60, y - 44), (x - 60, y + 44)], fill=255)
        d.polygon([(x, y), (x + 60, y - 44), (x + 60, y + 44)], fill=255)


def writes(d, im):
    d.rounded_rectangle((190, 160, 720, 900), 40, fill=255)
    for y in (300, 420, 540, 660):
        d.line((270, y, 640 - (y % 7) * 22, y), fill=0, width=30)
    d.polygon([(560, 830), (600, 700), (880, 330), (960, 400), (680, 770)], fill=255)
    d.line([(560, 850), (600, 690), (890, 310)], fill=0, width=18)


def book(d, im):
    for s in (1, -1):
        d.polygon([(512, 330), (512 + s * 200, 250), (512 + s * 430, 280), (512 + s * 430, 770), (512 + s * 200, 740), (512, 820)], fill=255)
    d.line([(512, 330), (512, 820)], fill=0, width=18)
    for y in (400, 490, 580):
        for s in (1, -1):
            d.line([(512 + s * 90, y + 20), (512 + s * 340, y - 26)], fill=0, width=20)


def stick(d, im):
    line(d, [(960, 900), (330, 400)], 34)
    r = Image.new("L", (N, N), 0)
    ImageDraw.Draw(r).rounded_rectangle((130, 210, 430, 520), 80, fill=255)
    im.paste(255, (0, 0), r.rotate(-38, center=(290, 370)))


def loaf(d, im):
    d.rounded_rectangle((110, 380, 914, 820), 170, fill=255)
    for x in (330, 512, 694):
        d.line([(x + 60, 400), (x - 40, 560)], fill=0, width=30)


def loop(d, im):
    d.line(curve(512, 512, 330, 330, -60, 230, 60), fill=255, width=90, joint="curve")
    d.polygon([(560, 60), (860, 230), (560, 400)], fill=255)


def knee(d, im):
    d.polygon([(330, 60), (640, 60), (600, 430), (680, 520), (610, 640), (620, 800), (720, 940), (380, 940), (400, 780), (350, 620), (330, 500), (380, 420)], fill=255)
    d.line(curve(500, 530, 90, 70, 0, 360), fill=0, width=20)
    d.line(curve(500, 530, 45, 30, 20, 300), fill=0, width=18)


def over(a, b, box):
    """`b`, made small, in `box` of `a`."""
    x0, y0, x1, y1 = box
    s = b.resize((x1 - x0, y1 - y0), Image.LANCZOS)
    a = a.copy()
    a.paste(255, (x0, y0), s)
    return a


def olden():
    im = pony("granny_smith" if os.path.exists(PONY % "granny_smith") else "applejack")
    d = ImageDraw.Draw(im)
    a = np.array(im)
    ys, xs = np.nonzero(a[:420] > 128)
    left = xs.mean() < 512
    if left:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
        d = ImageDraw.Draw(im)
    # A hood, and a cloak to the knees, in rags.
    d.polygon([(560, 250), (700, 90), (840, 130), (880, 330), (800, 470), (780, 640), (720, 760), (640, 700), (560, 800), (470, 710), (380, 800), (290, 700), (200, 770), (170, 560), (260, 430), (420, 400)], fill=255)
    line(d, [(930, 240), (930, 950)], 26)
    return im


def headless():
    im = pony("bigmacintosh" if os.path.exists(PONY % "bigmacintosh") else "applejack")
    a = np.array(im)
    ys, xs = np.nonzero(a[:360] > 128)
    if xs.mean() < 512:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, N, 400), fill=0)
    d.rectangle((690, 0, N, 545), fill=0)
    d.rectangle((300, 0, 560, 505), fill=0)
    d.polygon([(545, 560), (575, 270), (690, 285), (735, 590)], fill=255)
    return im


def bow():
    """Up on her hind legs."""
    return pony("rarity").rotate(-38, center=(620, 940), translate=(-60, 40))


def crowd():
    im = Image.new("L", (N, N), 0)
    a = pony("applejack")
    b = pony("fluttershy")
    c = pony("rarity")
    for p, box in ((a, (0, 330, 560, 890)), (b, (270, 230, 860, 820)), (c, (500, 380, 1024, 904)), (a, (150, 480, 620, 950))):
        im = over(im, p, box)
    return im


CELLS = [
    ("olden", olden), ("shoe", lambda: fill(glb(os.path.join(ROOT, "game/assets/models/prize_horseshoe.glb")))), ("teeth", lambda: draw(teeth)), ("hat", lambda: prop("aj_hat", 90)),
    ("you", lambda: bubble("!")), ("owl", lambda: prop("imp_owl")), ("wears", lambda: draw(shod)), ("headless", headless),
    ("jar", lambda: prop("ga_jar")), ("knee", lambda: draw(knee)), ("huh", lambda: word("?", 1000)), ("ear", lambda: draw(ear)),
    ("asks", lambda: bubble("?")), ("bump", lambda: draw(burst)), ("house", lambda: draw(house)), ("note", lambda: prop("note")),
    ("kettle", lambda: prop("tw_teapot")), ("sleep", lambda: draw(sleep)), ("chair", lambda: prop("tea_chair", 65)), ("crowd", crowd),
    ("cupcake", lambda: prop("cupcake")), ("pony", lambda: pony("fluttershy")), ("spa", lambda: draw(spa)), ("hill", lambda: draw(hill)),
    ("prize", lambda: prop("sight_rosette")), ("smile", lambda: draw(smile)), ("dots", lambda: draw(dots)), ("train", lambda: prop("ap_engine", 180)),
    ("tophat", lambda: fill(glb(os.path.join(ROOT, "game/assets/models/top_hat.glb")))), ("soup", lambda: draw(soup)), ("coach", lambda: prop("ap_coach", 0)), ("round", lambda: draw(loop)),
    ("pie", lambda: draw(pie)), ("claw", lambda: draw(claw)), ("fork", lambda: draw(fork)), ("mouse", lambda: draw(mouse)),
    ("bed", lambda: prop("sick_bed", 90)), ("behind", lambda: bubble("!!")), ("duck", lambda: prop("imp_duck", 90)), ("writes", lambda: draw(writes)),
    ("bread", lambda: draw(loaf)), ("cake", lambda: prop("cake")), ("kite", lambda: draw(kite)), ("book", lambda: draw(book)),
    ("stick", lambda: draw(stick)), ("rarity", lambda: pony("rarity")), ("applejack", lambda: pony("applejack")), ("broom", lambda: prop("ef_broom")),
    ("applebloom", lambda: pony("applebloom")), ("sweetiebelle", lambda: pony("sweetiebelle")), ("scootaloo", lambda: pony("scootaloo")), ("bow", bow),
]


def main():
    sheet = Image.new("L", (COLS * CELL, ROWS * CELL), 0)
    for i, (name, make) in enumerate(CELLS):
        im = make().filter(ImageFilter.GaussianBlur(3)).resize((CELL - 16, CELL - 16), Image.LANCZOS)
        sheet.paste(im, ((i % COLS) * CELL + 8, (i // COLS) * CELL + 8))
    out = os.path.join(ROOT, "game/assets/textures/tale_shadows.png")
    sheet.save(out, optimize=True)
    print(out, sheet.size, os.path.getsize(out))
    print(", ".join('"%s"' % n for n, _ in CELLS))


main()
