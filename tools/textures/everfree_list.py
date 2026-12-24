"""Fluttershy's list (docs/AREA_DEPTH.md 1): every animal in the valley, drawn very small in colored pencil,
each with a tick, and at the bottom three with none. Writes game/assets/ui/everfree/: page.png (what is on the
sheet, 0.9 x 1.1), kit_0..2.png (the three by themselves, for the screen), tick.png, you.png (a pony with a
white coat, tinted in the game), foal.png.      python3 tools/textures/everfree_list.py"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "ui", "everfree")
os.makedirs(OUT, exist_ok=True)
SS = 3
INK = (74, 52, 66)
rng = random.Random(4)


class Pen:
    """Draws in a unit square, y down, on a canvas of its own."""

    def __init__(self, px):
        self.px = px * SS
        self.im = Image.new("RGBA", (self.px, self.px), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def pts(self, P, close=True, n=10):
        out = []
        m = len(P)
        for i in range(m if close else m - 1):
            g = (lambda k: P[k % m]) if close else (lambda k: P[max(0, min(m - 1, k))])
            a, b, c, e = g(i - 1), g(i), g(i + 1), g(i + 2)
            for s in range(n):
                t = s / n
                out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - e[j]) * t * t
                                       + (3 * b[j] - a[j] - 3 * c[j] + e[j]) * t ** 3) * self.px for j in (0, 1)))
        return out if close else out + [(P[-1][0] * self.px, P[-1][1] * self.px)]

    def line(self, P, w=.028, col=INK, close=False):
        q = self.pts(P, close)
        q = q + [q[0]] if close else q
        w *= self.px
        for i in range(len(q) - 1):
            a, b = q[i], q[i + 1]
            n = max(1, int(math.dist(a, b) / (w * .25)))
            for k in range(n):
                t = k / n
                x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
                r = w * .5 * (.85 + .3 * rng.random())
                self.d.ellipse((x - r, y - r, x + r, y + r), fill=col)

    def shape(self, P, fill, w=.028):
        """Filled the way a pencil fills: a little outside the line here, short of it there, in strokes."""
        q = self.pts(P)
        m = Image.new("L", self.im.size, 0)
        ImageDraw.Draw(m).polygon(q, fill=255)
        strokes = Image.new("L", self.im.size, 205)
        sd = ImageDraw.Draw(strokes)
        for k in range(-60, 120):
            x = k * self.px / 46 + rng.uniform(-3, 3)
            sd.line((x, 0, x + self.px * .7, self.px), fill=rng.choice((255, 240, 165)), width=max(2, self.px // 90))
        a = Image.composite(strokes, Image.new("L", self.im.size, 0), m)
        self.im.paste(Image.new("RGBA", self.im.size, fill + (255,)), (rng.randint(-3, 3), rng.randint(-3, 3)), a)
        self.d = ImageDraw.Draw(self.im)
        if w > 0:
            self.line(P, w, close=True)

    def dot(self, x, y, r, col=INK):
        s = self.px
        self.d.ellipse(((x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s), fill=col)

    def done(self, px):
        return self.im.resize((px, px), Image.LANCZOS)


def oval(x, y, rx, ry, n=10, a0=0.0):
    return [(x + rx * math.cos(a0 + math.tau * i / n), y + ry * math.sin(a0 + math.tau * i / n)) for i in range(n)]


def bunny(p, c, lop=False):
    p.shape(oval(.72, .78, .07, .07), (250, 246, 240))
    p.shape(oval(.5, .72, .24, .2), c)
    if lop:
        p.shape([(.4, .3), (.28, .2), (.14, .3), (.12, .5), (.2, .52), (.28, .4), (.36, .38)], c)
    else:
        p.shape([(.38, .34), (.28, .16), (.3, .03), (.4, .08), (.46, .3)], c)
    p.shape([(.56, .32), (.58, .1), (.68, .02), (.74, .12), (.66, .34)], c)
    p.shape(oval(.5, .43, .21, .175), c)
    p.dot(.42, .41, .026), p.dot(.58, .41, .026)
    p.dot(.5, .475, .022, (226, 120, 140))
    p.line([(.44, .52), (.47, .54), (.5, .51), (.53, .54), (.56, .52)], .016)


def hen(p, c):
    p.shape([(.76, .44), (.92, .24), (.94, .5), (.84, .66)], c)
    p.shape([(.3, .4), (.26, .62), (.42, .82), (.68, .82), (.86, .6), (.7, .5), (.54, .5), (.47, .36)], c)
    p.shape([(.3, .2), (.28, .08), (.36, .13), (.4, .04), (.45, .13), (.52, .1), (.48, .24)], (214, 60, 58), .02)
    p.shape(oval(.39, .32, .125, .13), c)
    p.shape([(.27, .3), (.14, .36), (.28, .4)], (242, 166, 56), .02)
    p.dot(.37, .3, .025)
    p.line([(.52, .6), (.6, .7), (.72, .62)], .022)
    p.line([(.48, .83), (.47, .95), (.41, .96)], .022, (214, 136, 40))
    p.line([(.62, .83), (.62, .95), (.56, .96)], .022, (214, 136, 40))


def bird(p, c):
    p.shape([(.7, .6), (.93, .72), (.9, .56)], c)
    p.shape(oval(.5, .56, .26, .23), c)
    p.shape(oval(.42, .64, .13, .12), (252, 240, 214), 0)
    p.shape([(.25, .5), (.1, .56), (.26, .6)], (242, 166, 56), .02)
    p.dot(.36, .48, .028)
    p.shape([(.5, .52), (.72, .5), (.74, .66), (.58, .68)], tuple(int(v * .75) for v in c), .022)
    p.line([(.46, .79), (.45, .9)], .02), p.line([(.56, .79), (.57, .9)], .02)


def pig(p, c):
    p.shape(oval(.55, .58, .31, .2), c)
    p.shape([(.18, .34), (.16, .2), (.3, .28)], c)
    p.shape(oval(.27, .48, .15, .16), c)
    p.shape(oval(.17, .52, .06, .05), (232, 140, 150), .018)
    p.dot(.27, .44, .024)
    p.line([(.86, .5), (.94, .44), (.9, .4), (.88, .47), (.97, .5)], .018)
    for x in (.38, .5, .64, .76):
        p.line([(x, .75), (x, .88)], .036)


def mouse(p, c):
    p.line([(.74, .74), (.92, .7), (.9, .5), (.97, .42)], .02, (220, 130, 150))
    p.shape([(.14, .7), (.3, .48), (.56, .42), (.78, .6), (.78, .78), (.4, .82)], c)
    p.shape(oval(.42, .42, .1, .11), c), p.shape(oval(.42, .43, .05, .06), (244, 180, 190), 0)
    p.dot(.29, .61, .024), p.dot(.13, .7, .026, (214, 90, 110))


def frog(p, c):
    p.shape([(.16, .82), (.12, .62), (.3, .5), (.5, .46), (.7, .5), (.88, .62), (.84, .82)], c)
    for x in (.34, .66):
        p.shape(oval(x, .42, .1, .1), c), p.dot(x, .41, .035)
    p.line([(.3, .64), (.42, .71), (.58, .71), (.7, .64)], .022)


def hedgehog(p, c):
    P = []
    for i in range(15):
        a = math.pi * (1.02 + .98 * i / 14)
        r = .4 if i % 2 else .31
        P.append((.56 + math.cos(a) * r, .78 + math.sin(a) * r * 1.15))
    q = [(x * p.px, y * p.px) for x, y in P + [(.86, .84), (.26, .84)]]
    p.d.polygon(q, fill=c + (255,)), p.line(P, .022)
    p.shape([(.34, .58), (.1, .74), (.2, .84), (.4, .84)], (240, 212, 176))
    p.dot(.27, .7, .024), p.dot(.1, .74, .028)


def duck(p, c):
    p.shape([(.4, .5), (.44, .74), (.62, .84), (.88, .72), (.92, .5), (.74, .58), (.52, .52)], c)
    p.shape(oval(.36, .36, .15, .15), c)
    p.shape([(.23, .34), (.06, .4), (.23, .45)], (242, 150, 46), .02)
    p.dot(.33, .32, .026), p.line([(.56, .64), (.66, .7), (.78, .62)], .02)


def turtle(p, c):
    p.shape(oval(.16, .56, .1, .09), (176, 206, 120)), p.dot(.13, .54, .022)
    for x in (.34, .68):
        p.shape(oval(x, .78, .08, .07), (176, 206, 120))
    p.shape([(.22, .7), (.28, .46), (.5, .34), (.74, .46), (.82, .7), (.5, .74)], c)
    p.line([(.5, .35), (.44, .54), (.5, .73)], .018), p.line([(.28, .56), (.44, .54), (.76, .56)], .018)


def squirrel(p, c):
    p.shape([(.6, .84), (.86, .72), (.94, .4), (.78, .16), (.6, .24), (.72, .42), (.62, .6)], c)
    p.shape([(.34, .84), (.34, .62), (.46, .5), (.6, .62), (.62, .84)], c)
    p.shape([(.32, .3), (.3, .16), (.42, .26)], c)
    p.shape(oval(.36, .41, .15, .13), c), p.dot(.33, .39, .025), p.dot(.21, .43, .022)
    p.shape(oval(.27, .64, .06, .07), (150, 96, 50), .016)


def pony(p, coat, mane, small=False):
    for x in (.36, .46, .66, .75):
        p.shape([(x - .035, .66), (x + .035, .66), (x + .045, .93), (x - .045, .93)], coat, .02)
    p.shape([(.8, .48), (.93, .5), (.96, .7), (.88, .82), (.84, .66)], mane)
    p.shape(oval(.57, .58, .25, .15), coat)
    p.shape([(.34, .36), (.48, .36), (.5, .6), (.36, .62)], coat, 0)
    p.shape(oval(.35, .33, .18, .17), coat)
    p.shape([(.42, .18), (.48, .06), (.53, .22)], coat)
    p.shape([(.24, .2), (.36, .1), (.5, .18), (.58, .36), (.56, .56), (.48, .5), (.46, .32), (.36, .24)], mane)
    p.dot(.27, .34, .034), p.dot(.26, .328, .011, (255, 255, 255))
    p.line([(.19, .41), (.23, .43), (.28, .42)], .017)


def draw(f, *a, px=256, **k):
    p = Pen(px)
    f(p, *a, **k)
    return p.done(px)


def tick(px=256, col=(230, 96, 140)):
    p = Pen(px)
    p.line([(.14, .52), (.28, .66), (.38, .86), (.5, .55), (.7, .26), (.92, .08)], .085, col)
    return p.done(px)


COCOA, SLATE, CREAM, WHITE = (186, 122, 72), (138, 142, 166), (244, 222, 180), (250, 248, 244)
ALL = [(bunny, WHITE), (hen, (250, 246, 238)), (bird, (104, 164, 240)), (mouse, (190, 186, 196)), (duck, (250, 214, 96)),
       (squirrel, (206, 112, 58)), (bunny, SLATE), (frog, (130, 190, 90)), (bird, (250, 208, 80)), (pig, (246, 176, 186)),
       (hedgehog, (128, 92, 76)), (bird, (240, 120, 130)), (turtle, (110, 160, 90)), (bunny, (206, 172, 140)), (hen, (170, 100, 60)),
       (duck, WHITE), (mouse, (160, 116, 84)), (bunny, WHITE), (bird, (130, 200, 130)), (squirrel, (150, 144, 156))]
KITS = [(bunny, COCOA), (hen, (232, 176, 96)), (bunny, CREAM, True)]


def main():
    W, H = 900, 1100
    page = Image.new("RGBA", (W, H), (253, 245, 222, 255))
    d = ImageDraw.Draw(page)
    for y in range(0, H, 5):
        g = rng.randint(-4, 3)
        d.line((0, y, W, y), fill=(253 + min(g, 0), 245 + min(g, 0), 222 + g, 255), width=5)
    for i, a in enumerate(ALL):
        x, y = 34 + (i % 5) * 168, 16 + (i // 5) * 164
        im = draw(a[0], *a[1:], px=132).rotate(rng.uniform(-6, 6), Image.BICUBIC)
        page.alpha_composite(im, (x + rng.randint(-5, 5), y + rng.randint(-5, 5)))
        page.alpha_composite(tick(64), (x + 104 + rng.randint(-5, 5), y + 84 + rng.randint(-5, 5)))
    for i, k in enumerate(KITS):
        # (Drawn on it by the game, so that each can jump: everfree_list.gd.)
        draw(k[0], *k[1:], px=256).save(os.path.join(OUT, "kit_%d.png" % i))
        # The box beside it, empty.
        p = Pen(80)
        p.line([(.12, .14), (.88, .1), (.9, .86), (.1, .9)], .06, close=False), p.line([(.12, .9), (.12, .14)], .06)
        page.alpha_composite(p.done(66), (60 + i * 285 + 168, 664 + 156))
    page.convert("RGB").save(os.path.join(OUT, "page.png"))
    tick(256).save(os.path.join(OUT, "tick.png"))
    draw(pony, (255, 255, 255), (120, 100, 130), px=256).save(os.path.join(OUT, "you.png"))
    draw(pony, (238, 224, 196), (232, 150, 90), px=256).save(os.path.join(OUT, "foal.png"))


main()
