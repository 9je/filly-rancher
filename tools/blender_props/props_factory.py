"""The Rainbow Factory's models (docs/REVEAL.md step 1, world/rainbow_factory.gd). Run by
build_game_props.py, in its namespace. Two hands made this place: the sunny one that paints hearts,
and the one behind it that casts iron. Hearts turn up on the iron too."""


def _arc(cx, cy, r, a0, a1, n):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def _bolt(p, at, r=.07, rot=(90, 0, 0), key="steel"):
    p.lathe(key, [(r, 0), (r * .8, r * .8), (0, r * .9)], 6, at, rot)


def _stripes(p, x0, x1, y, z, h, d, n, rot=0):
    """A warning band along x: yellow, with slanted black bars on its face (+z)."""
    p.box("sun", (x1 - x0, h, d), ((x0 + x1) / 2, y, z), bevel=.02)
    w = (x1 - x0) / n
    for i in range(n):
        x = x0 + w * (i + .2)
        for s in (-1, 1):
            p.plate("black", [(x, -h * .46), (x + w * .45, -h * .46), (x + w * .75, h * .46), (x + w * .3, h * .46)], .012,
                    (0, y, z + s * (d / 2 + .005)), bevel=0)


# --- 1. the hallway that is only a front ------------------------------------------------------

@model("fac_front")
def _():
    """Sunny Acres' back hall, 3.6 wide, 3.3 high, 6 long, from z 0 (the outer door, shut) to z 6 (an
    arch, 2.1 by 2.9). Inside: striped paper, white wainscot, hearts. Outside: bare boards, studs and
    struts. Parts: In, Raw."""
    p, r = Part("In", sharp=40), Part("Raw", sharp=40)
    W, H, L = 1.8, 3.3, 6.0
    # Checked floor, ceiling.
    for i in range(6):
        for j in range(10):
            p.box("cream" if (i + j) % 2 else "sun", (.6, .06, .6), (-1.5 + .6 * i, -.02, .3 + .6 * j), bevel=.006)
    p.box("white", (3.6, .06, L), (0, H + .03, L / 2), bevel=0)
    for s in (-1, 1):
        x = s * W
        for k in range(20):
            p.box("sun_l" if k % 2 else "sun", (.06, H - 1.0, .3), (x, 1.0 + (H - 1.0) / 2, .15 + .3 * k), bevel=0)
        p.box("white", (.09, 1.0, L), (x - s * .01, .5, L / 2), bevel=0)
        for k in range(6):
            p.box("cream", (.03, .56, .72), (x - s * .06, .52, .5 + k), bevel=.012)
        p.box("white", (.14, .08, L), (x - s * .04, 1.02, L / 2), bevel=.02)
        p.box("white", (.13, .16, L), (x - s * .04, .08, L / 2), bevel=.02)
        p.box("white", (.16, .14, L), (x - s * .05, H - .07, L / 2), bevel=.03)
        for k in range(15):
            p.plate("pink_d" if k % 2 else "red", heart_pts(.075, 10), .02, (x - s * .042, 1.24, .2 + .4 * k), (0, -90 * s, 0), bevel=0)
        # Outside: planks across, studs, struts to the ground.
        for k in range(8):
            r.box(["wood", "wood_l", "wood_d"][(k * 5 + (s > 0)) % 3], (.05, .38, L + .1), (x + s * .07, .2 + .41 * k, L / 2), bevel=.01)
        for k in range(5):
            r.box("wood_d", (.12, H + .1, .1), (x + s * .15, H / 2, .1 + 1.45 * k), bevel=.01)
        for k in (1, 3):
            r.beam("wood_dd", (x + s * 1.35, 0, .1 + 1.45 * k), (x + s * .2, 2.5, .1 + 1.45 * k), .12)
            r.box("wood_d", (.3, .1, .4), (x + s * 1.35, .04, .1 + 1.45 * k), bevel=.02)
    r.box("wood_d", (3.9, .06, L), (0, H + .1, L / 2), bevel=0)
    # The near wall and the shut outer door in it.
    for k in range(12):
        p.box("sun_l" if k % 2 else "sun", (.3, H, .06), (-1.65 + .3 * k, H / 2, 0), bevel=0)
    p.plate("white", [(-.92, 0), (.92, 0)] + _arc(0, 1.95, .92, 0, 180, 12), .12, (0, 0, .05), bevel=.03)
    p.plate("pink", [(-.76, .02), (.76, .02)] + _arc(0, 1.95, .76, 0, 180, 12), .1, (0, 0, .1), bevel=.03)
    p.plate("lamp", heart_pts(.34, 16), .04, (0, 1.95, .16), bevel=.01)
    for y in (.45, 1.1):
        for s in (-1, 1):
            p.box("pink_l", (.52, .5, .04), (s * .33, y, .15), bevel=.015)
    p.ball("gold", .07, (.58, 1.2, .2), seg=10, rings=7)
    # The far end: a front 6.4 wide. The arch is a hole; painted this side, boards the other.
    A, AY, AH = 1.05, 1.85, 2.9
    arch = [(A * math.cos(math.radians(t)), AY + A * math.sin(math.radians(t))) for t in range(0, 181, 15)]
    for part, key, z, W2, H2 in ((p, "sun_l", L - .03, 1.8, H), (r, "wood_l", L + .05, 3.2, 3.9)):
        for s in (-1, 1):
            n = int((W2 - A) / .36)
            w = (W2 - A) / n
            for k in range(n):
                kk = key if part is p else ["wood", "wood_l", "wood_d"][(k * 2 + (s > 0)) % 3]
                part.box(kk, (w - (.0 if part is p else .02), H2, .06), (s * (A + w * (k + .5)), H2 / 2, z), bevel=0 if part is p else .01)
        for i in range(12):
            (x0, y0), (x1, y1) = arch[i], arch[i + 1]
            part.plate(key if part is p else ["wood", "wood_d"][i % 2], [(x1, y1), (x0, y0), (x0, H2), (x1, H2)], .06, (0, 0, z), bevel=0)
    fr = [(A + .05, 0, 0), (A + .05, 1.0, 0)] + [(1.05 * x, y, 0) for x, y in arch] + [(-A - .05, 1.0, 0), (-A - .05, 0, 0)]
    p.tube("white", [(x, y, L - .08) for x, y, _ in fr], .1, 7, 1)
    p.plate("red", heart_pts(.2, 14), .06, (0, 3.08, L - .1), bevel=.02)
    for s in (-1, 1):
        for x in (1.35, 2.7):
            r.beam("wood_dd", (s * x, 2.9, L + .12), (s * x, 0, L + 1.5), .13)
            r.box("wood_d", (.34, .12, .3), (s * x, .05, L + 1.5), bevel=.02)
            r.ball("cloud_g", (.3, .17, .24), (s * x, .22, L + 1.44), seg=9, rings=6)
        r.box("wood_d", (2.1, .14, .1), (s * 2.12, 2.9, L + .13), bevel=.015)
        r.box("wood_d", (2.1, .14, .1), (s * 2.12, .9, L + .13), bevel=.015)
    # A price in chalk, and THIS SIDE IN: an arrow through a heart, stenciled.
    r.plate("red_d", heart_pts(.42, 14), .012, (-2.1, 1.95, L + .1), bevel=0)
    r.plate("wood_l", [(-.5, -.05), (.26, -.05), (.26, -.15), (.5, 0), (.26, .15), (.26, .05), (-.5, .05)], .012, (-2.1, 1.98, L + .115), bevel=0)
    # Bunting along the ceiling.
    for j in range(3):
        z = 1.2 + 1.7 * j
        p.tube("white", [(-1.75, 3.1, z), (-.8, 2.86, z), (0, 2.8, z), (.8, 2.86, z), (1.75, 3.1, z)], .012, 5, 3)
        for k in range(9):
            x = -1.4 + .35 * k
            y = 2.8 + .098 * (x / .97) ** 2
            p.plate(["pink", "teal", "white", "red", "sky"][(k + j) % 5], [(-.12, 0), (.12, 0), (0, -.24)], .012, (x, y, z), bevel=0)
    # A runner rug.
    p.box("pink_d", (1.3, .03, 5.0), (0, .025, 3.0), bevel=.01)
    p.box("pink_l", (1.08, .034, 4.78), (0, .039, 3.0), bevel=.01)
    for k in range(6):
        p.plate("red", heart_pts(.16, 12), .012, (0, .066, .95 + .82 * k), (-90, 180, 0), bevel=0)
    return [p, r]


@model("fac_frame")
def _():
    """A gilt picture frame round a picture 1.0 wide and .75 high (the game hangs the picture at z .03)."""
    p = Part("Frame", sharp=50)
    for y in (-.42, .42):
        p.box("gold", (1.14, .1, .07), (0, y, .035), bevel=.025)
    for x in (-.55, .55):
        p.box("gold", (.1, .94, .07), (x, 0, .035), bevel=.025)
    for x in (-.55, .55):
        for y in (-.42, .42):
            p.ball("gold_l", (.09, .09, .05), (x, y, .05), seg=8, rings=5)
    p.plate("red", heart_pts(.1, 10), .05, (0, .47, .06), bevel=.015)
    p.box("cream", (1.02, .77, .02), (0, 0, .012), bevel=0)
    return [p]


# --- 2. the coat room --------------------------------------------------------------------------

@model("fac_hookwall")
def _():
    """2 m of the coat room's wall, 4.4 high, facing +z: tiles, and two rails at 1.75 and 3.35 with five
    brass hooks each (x -.8 to .8, .4 apart), over each a brass holder for a name card (.34 by .13)."""
    p = Part("Wall", sharp=40)
    p.box("tile_d", (2.0, 4.4, .1), (0, 2.2, -.07), bevel=0)
    for j in range(11):
        for i in range(5):
            k = "tile_l" if (i * 3 + j * 7) % 11 == 0 else "tile"
            p.box(k, (.385, .385, .04), (-.8 + .4 * i, .2 + .4 * j, -.01), bevel=.014)
    p.box("white", (2.0, .16, .1), (0, .08, .02), bevel=.02)
    for y in (1.75, 3.35):
        p.box("mahog", (2.0, .4, .06), (0, y + .06, .04), bevel=.015)
        p.box("mahog_d", (2.0, .05, .16), (0, y + .28, .08), bevel=.015)
        for i in range(5):
            x = -.8 + .4 * i
            p.box("gold_d", (.36, .15, .02), (x, y + .14, .08), bevel=.006)
            p.disc("gold", .05, .03, (x, y - .05, .07), (90, 0, 0), 10, .01)
            p.tube("gold", [(x, y - .05, .09), (x, y - .06, .17), (x, y - .1, .2), (x, y - .06, .25), (x, y - .01, .25)], .018, 6, 3)
            p.ball("gold_l", .03, (x, y, .25), seg=7, rings=5)
    return [p]


@model("fac_scarf")
def _():
    """A knitted scarf folded over a hook (the origin), hanging .8."""
    p = Part("Scarf", sharp=60)
    for s, L, z in ((-1, .8, .03), (1, .62, .07)):
        for k in range(6):
            y0, y1 = -L * k / 6, -L * (k + 1) / 6
            x = s * (.06 + .035 * k / 6)
            p.box("tint" if k % 2 else "tint_l", (.15, y0 - y1 + .004, .045), (x, (y0 + y1) / 2, z), (0, 0, s * 3), .012)
        for k in range(4):
            p.box("tint_d", (.02, .09, .02), (s * .1 - .055 + .036 * k, -L - .04, z), (0, 0, 0), .004)
    p.tube("tint", [(-.1, -.02, .03), (0, .05, .05), (.1, -.02, .07)], .06, 7, 3, .6)
    return [p]


@model("fac_bags")
def _():
    """A pair of small saddlebags hung by their strap from the origin."""
    p = Part("Bags", sharp=50)
    for s in (-1, 1):
        p.tube("wood_dd", [(0, .02, .04), (s * .08, -.1, .05), (s * .1, -.3, .05)], .018, 6, 3, .5)
        p.box("tint", (.22, .24, .13), (s * .115, -.42, .07), (0, 0, s * 4), .04, seg=2)
        p.box("tint_d", (.235, .13, .15), (s * .115, -.35, .075), (0, 0, s * 4), .03)
        p.plate("gold", heart_pts(.045, 8), .02, (s * .12, -.41, .155), bevel=.005)
    return [p]


@model("fac_hat")
def _():
    """A straw sun hat with a ribbon, hung flat by its brim. The hook is the origin."""
    p = Part("Hat", sharp=50)
    p.lathe("straw", [(0, .16), (.1, .155), (.13, .1), (.135, .02), (.27, .0), (.28, .015), (.13, .035)], 18, (0, -.2, .05), (82, 0, 0))
    p.ring("tint", .137, .022, (0, -.2, .075), (82, 0, 0), 18, 6)
    p.plate("tint", [(-.03, 0), (.03, 0), (.05, -.24), (0, -.2), (-.05, -.24)], .02, (.08, -.32, .1), (0, 0, 12), bevel=.005)
    return [p]


@model("fac_doll")
def _():
    """Somepony's rag bunny, hung by one ear."""
    p = Part("Doll", sharp=60)
    p.tube("tint_l", [(0, .02, .05), (.03, -.1, .06), (.02, -.2, .06)], [.02, .045, .03], 7, 3, .6)
    p.tube("tint_l", [(-.03, -.2, .06), (-.13, -.15, .07), (-.19, -.24, .08)], [.03, .042, .02], 7, 3, .6)
    p.ball("tint_l", (.095, .09, .08), (0, -.27, .07), seg=10, rings=7)
    p.ball("tint", (.085, .12, .07), (.01, -.43, .06), seg=10, rings=7)
    for s in (-1, 1):
        p.tube("tint_l", [(s * .06, -.38, .07), (s * .14, -.46, .09)], [.03, .034], 6, 1)
        p.tube("tint_l", [(s * .04, -.52, .07), (s * .07, -.64, .09)], [.035, .042], 6, 1)
        p.ball("black", .013, (s * .035, -.26, .145), seg=6, rings=4)
    p.plate("red", heart_pts(.035, 8), .015, (.01, -.42, .13), bevel=.003)
    return [p]


@model("fac_bench")
def _():
    """A long low bench, 2.4 by .5, seat at .5."""
    p = Part("Bench")
    for i in range(3):
        p.box("mahog", (2.4, .06, .15), (0, .5, -.17 + .17 * i), bevel=.02)
    for x in (-1.0, 0, 1.0):
        p.box("gun", (.08, .46, .42), (x, .23, 0), bevel=.02)
        p.box("gun_d", (.14, .05, .5), (x, .025, 0), bevel=.015)
    return [p]


@model("fac_pend")
def _():
    """A white enamel lamp on a rod: its rim at the origin, the rod 1.4 up."""
    p = Part("Lamp")
    p.lathe("tile_l", [(.4, 0), (.4, .03), (.32, .14), (.12, .24), (.07, .32), (.05, .32)], 18)
    p.lathe("white", [(.05, .3), (.1, .21), (.3, .12), (.385, .012), (.4, 0)], 18)
    p.lathe("lamp", [(0, -.03), (.1, .0), (.12, .08), (0, .14)], 12)
    p.lathe("iron_d", [(.018, .3), (.018, 1.4)], 6)
    return [p]


@model("fac_portal")
def _():
    """An iron doorway, 3.2 wide and 3.2 high clear, .7 deep, facing +z and -z: rounded corners, bolts, a
    warning band over it, a red lamp each side. Parts: Frame."""
    p = Part("Frame", sharp=40)
    for s in (-1, 1):
        p.box("gun", (.5, 3.4, .7), (s * 1.85, 1.7, 0), bevel=.06)
        p.box("gun_l", (.16, 3.3, .8), (s * 1.66, 1.65, 0), bevel=.04)
        p.box("gun_d", (.66, .35, .86), (s * 1.85, .17, 0), bevel=.05)
        for z in (-.36, .36):
            for y in (.7, 1.5, 2.3, 3.0):
                _bolt(p, (s * 1.95, y, z), .055, (90 if z > 0 else -90, 0, 0))
        for z in (-1, 1):
            p.disc("gun_d", .16, .08, (s * 1.85, 3.75, z * .36), (90 * z, 0, 0), 12, .02)
            p.ball("lamp_red", .12, (s * 1.85, 3.75, z * .44), seg=10, rings=7)
    p.box("gun", (4.2, .8, .7), (0, 3.75, 0), bevel=.08)
    _stripes(p, -1.5, 1.5, 3.75, 0, .42, .78, 8)
    p.box("gun_l", (3.4, .16, .8), (0, 3.28, 0), bevel=.04)
    return [p]


# --- 3. the hall of presses --------------------------------------------------------------------

@model("fac_press")
def _():
    """THE PRESS, 8 wide, 5.2 deep, 13 high, standing over a belt that runs along z with its top at 1.3.
    Parts: Frame, Ram (its face is its origin; the game moves it from 5.2 down to 1.42), Beacon."""
    p = Part("Frame", sharp=36)
    # Two frames, front and back, each a pair of swelling iron legs.
    leg = [(1.95, 0), (4.0, 0), (4.0, .5), (3.75, 1.2), (3.35, 3.4), (3.4, 6.0), (3.75, 7.5), (3.95, 8.4), (2.2, 8.4),
           (2.55, 7.3), (2.72, 6.0), (2.68, 3.4), (2.5, 1.6), (2.15, .8), (1.95, .5)]
    # They stand wide apart: from the walk beside it you look between them, straight at the bite.
    for z in (-2.2, 2.2):
        for s in (-1, 1):
            p.plate("gun", [(s * x, y) for x, y in leg], .5, (0, 0, z), bevel=.09)
            inner = [(2.95, 2.0), (3.25, 2.0), (3.12, 3.6), (3.15, 5.8), (3.3, 6.9), (2.95, 6.9), (2.9, 5.8), (2.88, 3.6)]
            for f in (-1, 1):
                p.plate("maroon", [(s * x, y) for x, y in inner], .05, (0, 0, z + f * .255), bevel=.015)
            p.box("gun_d", (2.3, .42, .8), (s * 2.98, .2, z), bevel=.06)
            for x in (2.15, 3.8):
                for f in (-1, 1):
                    _bolt(p, (s * x, .42, z + f * .26), .11, (0, 0, 0))
    for s in (-1, 1):
        p.box("gun_d", (.42, .5, 4.0), (s * 3.1, 7.0, 0), bevel=.05)
        # The bright guide columns the head rides on.
        for z in (-1.62, 1.62):
            p.lathe("steel", [(.2, .9), (.2, 8.3)], 14, (s * 2.05, 0, z))
            for y in (1.1, 7.9):
                p.lathe("gold_d", [(.2, 0), (.32, .03), (.32, .22), (.2, .25)], 14, (s * 2.05, y, z))
    # The anvil, and the lip it drains by.
    p.box("gun_d", (3.2, 1.0, 3.7), (0, .5, 0), bevel=.08, taper=.96)
    for x in (-1, 0, 1):
        for f in (-1, 1):
            _bolt(p, (x, .5, f * 1.84), .11, (90 * f, 0, 0))
    for z in (-.55, .55):
        p.beam("gun_l", (1.45, 1.02, z), (5.7, .22, z), .1, .34, .03)
    p.beam("gun_d", (1.45, .82, 0), (5.7, .04, 0), .08, 1.1, .02)
    # The crown: a great red casting with a brass belt, their smiling sun in the middle of it.
    p.box("maroon", (8.0, 2.1, 5.1), (0, 9.35, 0), bevel=.42, seg=3)
    p.box("gun_d", (8.16, .3, 5.26), (0, 8.42, 0), bevel=.1)
    p.box("gold_d", (8.1, .16, 5.2), (0, 10.0, 0), bevel=.06)
    for f in (-1, 1):
        p.disc("gun_d", .98, .14, (0, 9.25, f * 2.52), (90 * f, 0, 0), 26, .04)
        p.ring("gold", .95, .09, (0, 9.25, f * 2.66), (90, 0, 0), 26, 7)
        # Their sun, smiling down on it.
        sunface(p, (0, 9.25, f * 2.68), 1.12, (0, 0 if f > 0 else 180, 0))
        for s in (-1, 1):
            for k in range(3):
                _bolt(p, (s * (1.7 + .75 * k), 9.4, f * 2.56), .13, (90 * f, 0, 0), "gold")
    # The cylinder over it, its hoses.
    p.lathe("steel", [(1.25, 10.35), (1.25, 10.6), (1.05, 10.7), (1.05, 12.0), (1.2, 12.1), (1.2, 12.4), (.95, 12.75), (.4, 13.0), (0, 13.05)], 24)
    for y in (11.05, 11.6):
        p.ring("gun_d", 1.07, .08, (0, y, 0), seg=24, rs=6)
    for s in (-1, 1):
        p.tube("gold_d", [(s * .9, 11.9, .4), (s * 1.9, 12.3, .5), (s * 2.7, 11.6, .5), (s * 2.8, 10.2, .5)], .17, 9, 4)
        p.lathe("gun_d", [(.3, 10.3), (.3, 10.5), (.22, 10.6)], 12, (s * 2.8, 0, .5))
        # Accumulators: fat bottles on its shoulders.
        p.lathe("tint", [(0, 10.3), (.42, 10.35), (.46, 10.5), (.46, 11.5), (.3, 11.85), (.12, 11.95), (.12, 12.1), (0, 12.1)], 16, (s * 2.9, 0, -1.2))
        p.ring("gold", .47, .05, (s * 2.9, 10.9, -1.2), seg=16, rs=5)
    # A gauge at a pony's height each side, its needle far into the red.
    for f in (-1, 1):
        for s in (-1, 1):
            R = (90 * f, 0, 0)
            p.disc("gold_d", .34, .1, (s * 3.42, 2.55, f * 2.44), R, 20, .03)
            p.disc("paper", .28, .02, (s * 3.42, 2.55, f * 2.54), R, 20, .005)
            z = f * 2.575
            for k in range(7):
                a = math.radians(-120 + 40 * k)
                p.box("red" if k > 4 else "black", (.03, .07, .012), (s * 3.42 + .2 * math.sin(a), 2.55 + .2 * math.cos(a), z), (0, 0, -math.degrees(a)), .002)
            p.box("red_d", (.03, .24, .014), (s * 3.42 + .07, 2.6, z + f * .012), (0, 0, -52), .003)

    r = Part("Ram", sharp=36)
    r.lathe("steel", [(.82, 1.5), (.82, 7.2), (0, 7.2)], 22)
    r.lathe("gun_l", [(1.3, 1.6), (1.3, 1.85), (.95, 2.1), (.84, 2.12)], 22)
    r.box("gun_l", (3.3, 1.0, 3.6), (0, 1.15, 0), bevel=.14, taper=.9, seg=2)
    r.box("gun_d", (3.36, .52, 3.7), (0, .46, 0), bevel=.05)
    for f in (-1, 1):
        _stripes(r, -1.62, 1.62, 1.02, f * 1.72, .26, .12, 9)
    for s in (-1, 1):
        for z in (-1.62, 1.62):
            r.lathe("gun_d", [(.21, 1.0), (.36, 1.0), (.36, 1.7), (.21, 1.7)], 14, (s * 2.05, 0, z))
            r.box("gun_d", (.5, .42, .36), (s * 1.72, 1.35, z * .97), bevel=.05)
    # The face: rows of blunt teeth. Stained.
    for i in range(6):
        for j in range(7):
            k = "blood" if (i * 5 + j * 3) % 7 < 5 else "blood_d"
            r.box(k, (.44, .24, .42), (-1.3 + .52 * i, .1, -1.5 + .5 * j), (180, 0, 0), .03, taper=.55)
    r.box("blood_d", (3.3, .06, 3.62), (0, .22, 0), bevel=0)
    rng = random.Random(9)
    # Dried runs down its sides, drawn flat, as the show would.
    for f, w in (((0, 1.87), 1.6), ((0, -1.87), 1.6), ((1.7, 0), 1.75), ((-1.7, 0), 1.75)):
        top = []
        n = 11
        for i in range(n):
            x0, x1 = -w + 2 * w * i / n, -w + 2 * w * (i + 1) / n
            h = rng.uniform(.05, .42) if i % 2 else rng.uniform(.0, .12)
            top += _arc((x0 + x1) / 2, .22 + h, (x1 - x0) / 2, 180, 0, 5)[:-1]
        pts = [(-w, .2)] + top + [(w, .22 + .05), (w, .2)]
        ry = {(0, 1.87): 0, (0, -1.87): 180, (1.7, 0): 90, (-1.7, 0): -90}[f]
        r.plate("blood", pts, .03, (f[0], 0, f[1]), (0, ry, 0), bevel=0)
        for k in range(4):
            x = rng.uniform(-w * .9, w * .9)
            v = xf((f[0], 0, f[1]), (0, ry, 0)) @ Vector((x, -.02, 0))
            L = rng.uniform(.12, .34)
            r.lathe("blood", [(0, -L - .05), (.05, -L), (.045, -L + .06), (.018, -.02), (.03, .1)], 7, tuple(v))

    b = Part("Beacon")
    for s in (-1, 1):
        for f in (-1, 1):
            b.lathe("gun_d", [(.26, 0), (.26, .12), (.2, .14)], 12, (s * 3.3, 10.38, f * 1.7))
            b.lathe("lamp_red", [(.18, .14), (.18, .4), (.1, .52), (0, .54)], 12, (s * 3.3, 10.38, f * 1.7))
    return [p, r, b]


@model("fac_belt")
def _():
    """Seven metres of belt frame, along z, its rails at x 1.6; the game lays the belt itself at 1.3."""
    p = Part("Frame", sharp=36)
    for s in (-1, 1):
        p.box("gun", (.22, .5, 7.0), (s * 1.68, 1.16, 0), bevel=.05)
        p.box("sun_d", (.05, .16, 7.0), (s * 1.8, 1.22, 0), bevel=0)
        p.box("gun_l", (.3, .08, 7.0), (s * 1.68, 1.44, 0), bevel=.02)
        for k in range(14):
            p.disc("steel", .12, .06, (s * 1.8, 1.02, -3.25 + .5 * k), (0, 0, -90 * s), 8, .015)
        for z in (-2.6, 0, 2.6):
            p.box("gun_d", (.2, .95, .3), (s * 1.6, .47, z), bevel=.03)
            p.box("gun_d", (.5, .1, .6), (s * 1.6, .05, z), bevel=.02)
    for z in (-2.6, 0, 2.6):
        p.box("gun_d", (3.2, .16, .16), (0, .45, z), bevel=.03)
    p.box("gun_d", (3.2, .1, 7.0), (0, .95, 0), bevel=0)
    return [p]


@model("fac_hood")
def _():
    """Where the belt comes out of the wall and goes back in: an iron mouth 4.6 wide, 4.4 high, 1.6 deep,
    facing +z, a curtain of heavy rubber strips in it, stained at the hem."""
    p = Part("Hood", sharp=38)
    for s in (-1, 1):
        p.box("gun", (.6, 4.2, 1.6), (s * 2.1, 2.1, 0), bevel=.08)
        for y in (.6, 1.7, 2.8, 3.8):
            _bolt(p, (s * 2.1, y, .81), .09)
    p.box("maroon", (4.9, 1.1, 1.8), (0, 4.1, 0), bevel=.2, seg=2)
    _stripes(p, -1.7, 1.7, 3.42, .74, .3, .1, 9)
    p.box("black", (3.7, 2.4, .1), (0, 2.4, -.5), bevel=0)
    p.plate("sun", heart_pts(.4, 16), .1, (0, 4.12, .93), bevel=.03)
    for i in range(9):
        x = -1.52 + .38 * i
        L = 1.72 + .05 * (i % 3)
        p.box(["rubber", "black_l", "rubber"][i % 3], (.36, L, .05), (x, 3.3 - L / 2, .42 + .05 * (i % 2)), (2 * (i % 3 - 1), 0, 0), .015)
        p.box("blood_d" if i % 2 else "blood", (.355, .12 + .1 * (i % 4), .056), (x, 3.3 - L + .06 + .05 * (i % 4), .42 + .05 * (i % 2)), (2 * (i % 3 - 1), 0, 0), .01)
    return [p]


@model("fac_slide")
def _():
    """A children's slide, sunny yellow, big enough for a pony: a covered tube from the long window
    (-11, 7.7, 5.0) round and down into the side of the deck at (-3.5, 1.7, 0)."""
    p = Part("Slide", sharp=60)
    pts = [(-11.2, 7.9, 5.2), (-9.6, 7.5, 5.0), (-7.7, 6.6, 3.9), (-6.7, 5.2, 2.2), (-6.0, 3.7, .7), (-4.9, 2.2, .1), (-3.4, 1.65, 0)]
    p.tube("sun", pts, 1.1, 18, 5)
    P = [Vector(q) for q in pts]
    for i in range(1, 7):
        d = (P[min(i + 1, 6)] - P[i - 1]).normalized()
        M = Matrix.Translation(P[i]) @ d.to_track_quat("Y", "Z").to_matrix().to_4x4()
        ring = Part("t")
        ring.ring("red" if i % 2 else "white", 1.11, .1, seg=20, rs=6)
        p.add([M @ v for v in ring.v], ring.f, [ring.mats[k] for k in ring.m])
        if i < 6:
            for k in (-1, 1):
                h = Part("t")
                h.plate("red", heart_pts(.34, 12), .05, bevel=.01)
                q = (P[i] + P[i + 1]) / 2
                out = Vector((k * .25, .9, 1)).normalized()
                N = Matrix.Translation(q + out * 1.1) @ out.to_track_quat("Z", "Y").to_matrix().to_4x4()
                if k > 0:
                    p.add([N @ v for v in h.v], h.f, "red")
    for x, y, z in ((-7.7, 5.5, 3.9), (-6.2, 3.2, 1.0)):
        p.beam("gun", (x, 0, z), (x, y, z), .3)
        p.box("gun_d", (.8, .2, .8), (x, .1, z), bevel=.04)
    p.box("gun_d", (.5, 2.7, 2.8), (-3.6, 1.35, 0), bevel=.08)
    p.ring("sun_d", 1.15, .16, (-3.9, 1.7, 0), (0, 0, 90), 20, 7)
    return [p]


@model("fac_deck")
def _():
    """The balcony you come out on: x -3.5 to 11, z -2 to 2, its top at 2.8. Under it in front (+z) the
    belt comes out of an iron mouth 3.4 wide, through rubber strips stained at the hem."""
    p = Part("Deck", sharp=38)
    for i in range(29):
        p.box("gun_l" if i % 2 else "gun", (.47, .08, 3.8), (-3.25 + .5 * i, 2.76, -.05), bevel=.012)
    p.box("gun_d", (14.5, .3, .2), (3.75, 2.66, 1.9), bevel=.03)
    _stripes(p, -3.5, 11.0, 2.62, 2.02, .26, .05, 34)
    for i in range(6):
        x = 2.9 + 1.55 * i
        p.box("gun" if i % 2 else "gun_d", (1.5, 2.45, .2), (x, 1.24, 1.8), bevel=.04)
        for a in (-.6, .6):
            for y in (.3, 2.1):
                _bolt(p, (x + a, y, 1.9), .06)
    p.box("gun_d", (1.4, 2.45, .2), (-2.8, 1.24, 1.8), bevel=.04)
    for s in (-1, 1):
        p.box("gun", (.45, 2.5, .7), (s * 1.95, 1.25, 1.85), bevel=.06)
        for y in (.5, 1.3, 2.1):
            _bolt(p, (s * 1.95, y, 2.21), .08)
    p.box("maroon", (4.5, .5, .85), (0, 2.42, 1.9), bevel=.12, seg=2)
    p.plate("sun", heart_pts(.26, 14), .08, (0, 2.42, 2.36), bevel=.02)
    p.box("black", (3.6, 2.4, .1), (0, 1.2, .9), bevel=0)
    for i in range(8):
        x = -1.47 + .42 * i
        L = .78 + .04 * (i % 3)
        z = 1.95 + .05 * (i % 2)
        r = (3 * (i % 3 - 1), 0, 0)
        p.box(["rubber", "black_l", "rubber"][i % 3], (.4, L, .05), (x, 2.2 - L / 2, z), r, .015)
        p.box("blood_d" if i % 2 else "blood", (.395, .1 + .08 * (i % 4), .056), (x, 2.2 - L + .05 + .04 * (i % 4), z), r, .01)
    return [p]


@model("fac_steps")
def _():
    """Iron steps down from the deck: 14 of them, 2.6 wide, from (0, 2.8, 0) to (0, 0, 5) along +z."""
    p = Part("Steps", sharp=36)
    n = 14
    for i in range(n):
        z, y = 5.0 * (i + .5) / n, 2.8 * (n - i) / n - .2
        p.box("gun_l" if i % 2 else "gun", (2.5, .07, .38), (0, y - .035 + .2 - .2, z), bevel=.012)
        p.box("sun_d", (2.5, .075, .05), (0, y - .035, z + .17), bevel=0)
    for s in (-1, 1):
        p.beam("gun_d", (s * 1.28, 2.62, -.05), (s * 1.28, -.05, 4.9), .09, .34, .02)
        p.beam("sun_d", (s * 1.28, 3.85, 0), (s * 1.28, 1.05, 5.0), .09, .09, .02)
        for k in range(5):
            z = 1.25 * k
            p.lathe("sun_d", [(.045, 0), (.045, 1.1)], 8, (s * 1.28, 2.8 - 2.8 * z / 5.0, z))
    return [p]


def _bay(window):
    """7 m of the hall's wall, 16 high, facing +z: an iron rib at each side, riveted plates to 3.4, and over
    them the inside of a gray cloud, pushing out between the ribs."""
    p = Part("Bay", sharp=60)
    q = Part("t", sharp=36)
    for s in (-1, 1):
        q.box("gun", (.35, 16, .5), (s * 3.33, 8, .1), bevel=.05)
        q.box("gun_l", (.35, 16, .1), (s * 3.33, 8, .4), bevel=.03)
        q.beam("gun", (s * 3.3, 11.6, .5), (s * 3.3, 15.2, 2.6), .3)
        for y in range(1, 15, 2):
            _bolt(q, (s * 3.3, y, .45), .08)
    q.box("cloud_gd", (7, 16, .1), (0, 8, -.6), bevel=0)
    for i in range(3):
        q.box("gun_d" if i % 2 else "gun", (2.08, 3.2, .2), (-2.1 + 2.1 * i, 1.65, -.1), bevel=.04)
        for x in (-.85, .85):
            for y in (.35, 1.65, 2.95):
                _bolt(q, (-2.1 + 2.1 * i + x, y, 0), .055)
    q.box("sun_d", (6.4, .16, .24), (0, 3.36, -.06), bevel=.03)
    rng = random.Random(4 if window else 3)
    for j in range(8):
        for i in range(5):
            y = 4.2 + j * 1.55 + rng.uniform(-.3, .3)
            x = -2.7 + 1.35 * i + (.6 if j % 2 else 0) + rng.uniform(-.2, .2)
            if window and 5.6 < y < 10.7:
                continue
            ry = rng.uniform(.95, 1.35)
            p.puffs(rng.choice(["cloud_g", "cloud_g", "cloud_gd", "cloud_gl"]), [((min(2.6, max(-2.6, x)), y, -.5 + rng.uniform(-.12, .12)), (rng.uniform(1.0, 1.35), ry, rng.uniform(.55, .85)))], 14, 8)
    if window:
        for y in (6.3, 10.0):
            q.box("gun", (6.4, .4, .7), (0, y, -.05), bevel=.06)
            q.box("gold_d", (6.4, .1, .78), (0, y, -.05), bevel=.03)
        for x in (-1.6, 1.6):
            q.box("gun", (.16, 3.4, .3), (x, 8.15, -.1), bevel=.03)
    p.add(q.v, q.f, [q.mats[i] for i in q.m])
    return [p]


@model("fac_bay")
def _():
    return _bay(False)


@model("fac_bay_win")
def _():
    """The same, with a long window from 6.5 to 9.8 (the game puts the frosted glass at z -.2)."""
    return _bay(True)


@model("fac_floor")
def _():
    """4 by 4 m of iron floor, its top at 0."""
    p = Part("Floor", sharp=36)
    p.box("gun_d", (4, .1, 4), (0, -.1, 0), bevel=0)
    for i in range(2):
        for j in range(2):
            c = (-1 + 2 * i, -.05, -1 + 2 * j)
            p.box("stone_dd" if (i + j) % 2 else "gun_l", (1.95, .1, 1.95), c, bevel=.02)
            for a in (-.85, .85):
                for b in (-.85, .85):
                    p.lathe("gun_d", [(.05, 0), (0, .014)], 6, (c[0] + a, 0, c[2] + b))
    return [p]


@model("fac_gutter")
def _():
    """7 m of the color gutter along z: six lanes .4 apart between low iron walls, 2.6 across."""
    p = Part("Gutter", sharp=36)
    p.box("gun_d", (2.6, .08, 7), (0, .05, 0), bevel=0)
    for k in range(7):
        e = k in (0, 6)
        x = -1.2 + .4 * k
        p.box("gun_l" if e else "gun", (.16 if e else .07, .34 if e else .24, 7), (x + (0 if not e else (-.05 if k == 0 else .05)), .15, 0), bevel=.025)
    return [p]


@model("fac_vat")
def _():
    """A tank of color, 4.3 through and 6.3 high. Parts: Frame, Glass, Liquid (the game colors it)."""
    p, g, l = Part("Frame", sharp=38), Part("Glass"), Part("Liquid")
    p.lathe("gun", [(2.0, 0), (2.15, .1), (2.15, .6), (1.95, .8), (0, .8)], 28)
    p.ring("gold_d", 2.13, .07, (0, .4, 0), seg=28, rs=6)
    for k in range(8):
        a = math.tau * (k + .5) / 8
        x, z = math.sin(a) * 1.98, math.cos(a) * 1.98
        p.box("gun", (.2, 4.4, .14), (x, 2.9, z), (0, math.degrees(a), 0), .03)
        _bolt(p, (math.sin(a) * 2.13, .22, math.cos(a) * 2.13), .08, (90, math.degrees(a), 0))
    p.ring("gun_l", 1.98, .1, (0, 2.9, 0), seg=28, rs=6)
    p.lathe("maroon", [(1.9, 4.95), (2.15, 5.0), (2.15, 5.35), (1.95, 5.5), (1.3, 5.95), (.5, 6.15), (.42, 6.3), (.42, 6.6), (0, 6.6)], 28)
    p.ring("gold", 2.15, .08, (0, 5.18, 0), seg=28, rs=6)
    p.lathe("gun_l", [(.3, 6.5), (.3, 16.0)], 14)
    for y in (8.5, 11.5, 14.5):
        p.lathe("gun_d", [(.3, 0), (.44, .02), (.44, .2), (.3, .22)], 14, (0, y, 0))
    p.ring("red", .42, .05, (0, 5.8, 1.55), (60, 0, 0), 16, 6)
    g.lathe("glass", [(1.88, .8), (1.88, 5.0)], 28)
    l.lathe("tint", [(1.8, .8), (1.8, 4.5), (0, 4.5)], 28)
    return [p, g, l]


@model("fac_catwalk")
def _():
    """3.5 m of the workers' catwalk along x, 1.7 deep, its boards at 0, fixed to a wall at z -.85."""
    p = Part("Walk", sharp=36)
    for z in (-.8, .8):
        p.box("gun", (3.5, .24, .12), (0, -.12, z), bevel=.02)
    for k in range(14):
        p.box("gun_l", (.17, .05, 1.6), (-1.625 + .25 * k, -.02, 0), bevel=.01)
    for x in (-1.7, 0):
        p.lathe("sun_d", [(.045, -.1), (.045, 1.1)], 8, (x, 0, .8))
        p.beam("gun", (x, -.2, .7), (x, -1.4, -.8), .12)
    for y in (.55, 1.1):
        p.tube("sun_d", [(-1.75, y, .8), (1.75, y, .8)], .045, 8, 1)
    p.box("sun_d", (3.5, .14, .03), (0, .1, .82), bevel=0)
    return [p]


@model("fac_rail")
def _():
    """3.5 m of guard rail along z, 1.05 high."""
    p = Part("Rail", sharp=36)
    for z in (-1.7, 0):
        p.lathe("gun_d", [(.14, 0), (.14, .05), (.05, .08)], 10, (0, 0, z))
        p.lathe("sun_d", [(.05, .05), (.05, 1.05)], 8, (0, 0, z))
        p.ball("sun_d", .075, (0, 1.05, z), seg=8, rings=6)
    for y in (.55, 1.05):
        p.tube("sun_d", [(0, y, -1.75), (0, y, 1.75)], .045, 8, 1)
    return [p]


@model("fac_pipes")
def _():
    """7 m of pipework to hang on a wall that faces +z: three runs at 1 to 2.6, elbows, a wheel, a gauge."""
    p = Part("Pipes", sharp=45)
    for y, r, k in ((.7, .2, "gun_l"), (1.35, .15, "maroon"), (1.9, .12, "gold_d")):
        p.tube(k, [(-3.5, y, .3), (3.5, y, .3)], r, 12, 1)
        for x in (-3.0, -.6, 1.9):
            p.lathe("gun_d", [(r, -.07), (r + .09, -.06), (r + .09, .06), (r, .07)], 12, (x, y, .3), (0, 0, 90))
    p.tube("gold_d", [(-2.0, 1.9, .3), (-1.2, 1.9, .55), (-1.05, 2.4, .55), (-1.05, 4.6, .4), (-1.05, 5.4, .1)], .12, 12, 5)
    p.tube("maroon", [(1.0, 1.35, .3), (1.5, 1.35, .62), (1.65, .9, .62), (1.65, 0, .62)], .15, 12, 5)
    p.ring("red", .3, .045, (.4, 1.35, .62), (90, 0, 0), 18, 6)
    for a in (0, 60, 120):
        p.box("red", (.56, .05, .04), (.4, 1.35, .62), (0, 0, a), .01)
    p.lathe("gun_d", [(.05, 0), (.05, .34)], 8, (.4, 1.35, .3), (90, 0, 0))
    p.disc("gold_d", .24, .1, (-2.6, 2.35, .3), (90, 0, 0), 18, .03)
    p.disc("paper", .19, .02, (-2.6, 2.35, .4), (90, 0, 0), 18, .004)
    p.box("red", (.025, .16, .012), (-2.56, 2.39, .43), (0, 0, -45), .002)
    p.tube("gun_d", [(-2.6, 2.2, .3), (-2.6, 1.9, .3)], .05, 7, 1)
    return [p]


@model("fac_console")
def _():
    """A worker's desk, 2 wide, 1.35 high, facing +z: three dials, big buttons, a daisy in a mug."""
    p = Part("Desk", sharp=38)
    p.plate("maroon", [(-.4, 0), (.4, 0), (.4, .85), (-.1, 1.35), (-.4, 1.35)], 2.0, (0, 0, 0), (0, -90, 0), bevel=.05)
    for i in range(3):
        x = -.62 + .42 * i
        c = Vector((x, 1.2, .06))
        q = Part("t")
        q.disc("gold_d", .17, .05, (0, 0, 0), seg=16, bevel=.02)
        q.disc("paper", .13, .02, (0, .045, 0), seg=16, bevel=.004)
        q.box("red", (.02, .012, .12), (.03, .07, -.03), (0, 40 + 60 * i, 0), .002)
        T = xf(tuple(c), (45, 0, 0))
        p.add([T @ v for v in q.v], q.f, [q.mats[k] for k in q.m])
    for i in range(6):
        q = Part("t")
        q.disc("gun_d", .075, .03, seg=12, bevel=.01)
        q.disc(["red", "sun", "teal", "sky", "violet_l", "pink"][i], .055, .07, seg=12, bevel=.02)
        T = xf((-.7 + .19 * i, .97, .29), (45, 0, 0))
        p.add([T @ v for v in q.v], q.f, [q.mats[k] for k in q.m])
    p.lathe("white", [(0, 0), (.07, 0), (.07, .15), (.055, .15), (.055, .03)], 12, (.72, 1.35, -.22))
    p.tube("leaf", [(.72, 1.4, -.22), (.73, 1.6, -.22), (.76, 1.72, -.2)], .012, 5, 2)
    for k in range(8):
        p.leaf("white", .085, .05, (.76, 1.72, -.18), (90, 0, 45 * k), .1, .1, rows=3)
    p.ball("gold", .028, (.76, 1.72, -.17), seg=7, rings=5)
    return [p]


@model("fac_truss")
def _():
    """A roof truss across the hall: 22 along x, its foot at 0, 1.6 deep; two red lamps hang from it."""
    p = Part("Truss", sharp=36)
    for y in (0, 1.6):
        p.box("gun_d", (22, .24, .34), (0, y, 0), bevel=.03)
    for k in range(11):
        x = -10 + 2 * k
        p.beam("gun", (x - 1, 0, 0), (x, 1.6, 0), .15)
        p.beam("gun", (x + 1, 0, 0), (x, 1.6, 0), .15)
    for x in (-5.5, 7.5):
        p.lathe("iron_d", [(.03, -2.1), (.03, 0)], 6, (x, 0, 0))
        p.lathe("gun", [(.75, -2.75), (.72, -2.65), (.3, -2.25), (.16, -2.1), (0, -2.1)], 18, (x, 0, 0))
        p.lathe("lamp_red", [(0, -2.8), (.4, -2.72), (.66, -2.7), (0, -2.55)], 18, (x, 0, 0))
    return [p]


@model("fac_end")
def _():
    """THE FAR WALL, 22 by 16, facing -z at the origin: six pipes rise from the six lanes of the gutter
    (x 4.7 to 6.7), arch over the Mayor's window (6.8 wide, 8.9 to 11.6) and go down the other side. A
    door hole at x 9, 3.2 by 3.2. Parts: Wall, and Pipe0 to Pipe5 (the game lights them)."""
    p = Part("Wall", sharp=45)
    # Plates round the two holes.
    def pan(x0, y0, x1, y1):
        nx, ny = max(1, round((x1 - x0) / 2.2)), max(1, round((y1 - y0) / 2.4))
        w, h = (x1 - x0) / nx, (y1 - y0) / ny
        for i in range(nx):
            for j in range(ny):
                cx, cy = x0 + w * (i + .5), y0 + h * (j + .5)
                p.box("gun" if (i + j) % 2 else "gun_d", (w - .04, h - .04, .3), (cx, cy, 0), bevel=.03)
                for a in (-1, 1):
                    for b in (-1, 1):
                        _bolt(p, (cx + a * (w / 2 - .16), cy + b * (h / 2 - .16), -.15), .05, (-90, 0, 0))
    pan(-11, 0, 7.4, 3.2)
    pan(10.6, 0, 11, 3.2)
    pan(-11, 3.2, 11, 8.9)
    pan(-11, 8.9, -3.4, 11.6)
    pan(3.4, 8.9, 11, 11.6)
    pan(-11, 11.6, 11, 16)
    # The Mayor's window, from below: wood and brass in an iron wall, a flower box.
    for y in (8.8, 11.7):
        p.box("mahog", (7.3, .26, .5), (0, y, -.1), bevel=.05)
    for x in (-3.5, 3.5):
        p.box("mahog", (.26, 3.1, .5), (x, 10.25, -.1), bevel=.05)
    p.box("gold", (7.5, .1, .6), (0, 11.88, -.1), bevel=.03)
    p.box("wood_d", (6.6, .36, .5), (0, 8.5, -.42), bevel=.05)
    rng = random.Random(2)
    for k in range(26):
        x = -3.1 + 6.2 * k / 25
        p.leaf("leaf", .4, .2, (x, 8.6, -.45), (-30 + rng.uniform(-25, 25), rng.uniform(-30, 30), rng.uniform(-25, 25)), .3, rows=3)
        if k % 2:
            p.ball(["pink", "white", "sun", "red"][k // 2 % 4], (.11, .11, .09), (x, 8.92 + .06 * (k % 3), -.52), seg=8, rings=5)
    out = [p]
    for i in range(6):
        R = 6.7 - .4 * i
        q = Part("Pipe%d" % i, sharp=60)
        pts = [(R, .1, -.62), (R, 4.0, -.62), (R, 8.0, -.62)] + [(x, y, -.62) for x, y in _arc(0, 8.6, R, 0, 180, 18)] + [(-R, 8.0, -.62), (-R, 4.0, -.62), (-R, .1, -.62)]
        q.tube("tint", pts, .165, 10, 1)
        out.append(q)
        for y in (2.4, 5.2, 8.0):
            for s in (-1, 1):
                p.lathe("gun_l", [(.17, -.08), (.2, -.07), (.2, .07), (.17, .08)], 10, (s * R, y, -.62))
    for y in (2.4, 5.2, 8.0):
        for s in (-1, 1):
            p.box("gun_d", (2.6, .2, .2), (s * 5.7, y, -.36), bevel=.03)
    for t in (45, 90, 135):
        a = math.radians(t)
        p.box("gun_d", (2.6, .2, .2), (5.7 * math.cos(a), 8.6 + 5.7 * math.sin(a), -.36), (0, 0, t), .03)
    p.box("gun_l", (2.8, .5, .9), (-5.7, .25, -.6), bevel=.06)
    return out


# --- 4. the jar room ----------------------------------------------------------------------------

def _shelf(back, wood, top):
    p = Part("Shelf", sharp=40)
    p.box(back, (2.0, 6.7, .06), (0, 3.35, .03), bevel=0)
    for x in (-1, 1):
        p.box(wood, (.1, 6.7, .5), (x * .98, 3.35, .25), bevel=.02)
        p.box("gold_d", (.04, 6.5, .03), (x * .98, 3.35, .51), bevel=.008)
    for k in range(9):
        y = .32 + .7 * k
        p.box(wood, (1.9, .06, .46), (0, y - .03, .25), bevel=.012)
        p.box("gold", (1.9, .035, .02), (0, y - .03, .49), bevel=.005)
    p.box(wood, (2.0, .26, .54), (0, .13, .26), bevel=.02)
    p.box(top, (2.0, .22, .6), (0, 6.68, .3), bevel=.05)
    p.box("gold", (2.0, .05, .64), (0, 6.6, .3), bevel=.015)
    return [p]


@model("fac_shelf")
def _():
    """2 m of the jar room's shelves, 6.7 high, .5 deep, its back at z 0, facing +z. Nine boards, their
    tops at .32 + .7 k."""
    return _shelf("night_d", "night", "night_l")


@model("fac_case")
def _():
    """The same in walnut, for the Mayor's favorites."""
    return _shelf("mahog_d", "mahog", "mahog")


@model("fac_jar")
def _():
    """A light copy of color_jar for the shelves (hundreds): .46 high. The game colors what is in it.
    Parts: Lid, Glass, Liquid. The tag's card is .2 by .09 at (0, .15, .165)."""
    p, g, l = Part("Lid", sharp=60), Part("Glass"), Part("Liquid")
    p.lathe("cream", [(.12, .34), (.112, .41), (.085, .435), (0, .44)], 10)
    p.ring("gold_d", .112, .012, (0, .375, 0), seg=10, rs=4)
    p.box("paper", (.22, .1, .008), (0, .15, .168), bevel=0)
    g.lathe("glass", [(.13, 0), (.16, .03), (.162, .24), (.14, .31), (.1, .35)], 12)
    l.lathe("tint", [(0, .015), (.125, .02), (.15, .045), (.151, .22), (.13, .285), (0, .295)], 12)
    return [p, g, l]


@model("fac_vault")
def _():
    """4 m of the jar room's ceiling along z: a night-blue barrel vault from x -4.5 to 4.5, springing at
    6.6, 7.9 at its top, a gold rib at its near end, little stars that shine."""
    p, st = Part("Vault", sharp=60), Part("Stars")
    n = 14
    v, f = [], []
    for z in (-2, 2):
        for i in range(n + 1):
            a = math.pi * i / n
            v.append((math.cos(a) * 4.6, 6.6 + math.sin(a) * 1.35, z))
    for i in range(n):
        f.append([i, n + 1 + i, n + 2 + i, i + 1])
    p.add(v, [q[::-1] for q in f], "night_d")
    p.tube("gold", [(math.cos(math.pi * i / n) * 4.5, 6.6 + math.sin(math.pi * i / n) * 1.28, -2) for i in range(n + 1)], .07, 6, 1)
    rng = random.Random(6)
    for k in range(26):
        a = rng.uniform(.2, math.pi - .2)
        z = rng.uniform(-1.8, 1.8)
        c = (math.cos(a) * 4.5, 6.6 + math.sin(a) * 1.29, z)
        s = rng.uniform(.05, .12)
        nrm = Vector((-math.cos(a) / 4.5, -math.sin(a) / 1.3, 0)).normalized()
        M = Matrix.Translation(c) @ nrm.to_track_quat("Z", "Y").to_matrix().to_4x4()
        st.plate("lamp", star_pts(s, s * .42), .012, bevel=0, M=M)
    return [p, st]


@model("fac_plinth")
def _():
    """A white marble stand 1.1 high with a velvet cushion: for one jar."""
    p = Part("Stand", sharp=40)
    p.lathe("slab_l", [(.62, 0), (.62, .12), (.5, .18), (.36, .28), (.32, .5), (.32, .8), (.44, .92), (.5, .96), (.5, 1.04), (0, 1.04)], 24)
    p.ring("gold", .5, .03, (0, 1.0, 0), seg=24, rs=5)
    p.ball("maroon", (.36, .09, .36), (0, 1.08, 0), seg=16, rings=7)
    for k in range(4):
        a = math.tau * (k + .5) / 4
        p.ball("gold", .035, (.33 * math.sin(a), 1.07, .33 * math.cos(a)), seg=7, rings=5)
    return [p]


# --- 5. the Mayor's office -----------------------------------------------------------------------

@model("fac_panel")
def _():
    """2.2 m of the Mayor's wall, 4.2 high, facing +z: walnut to 1.3, green over it, gold lines."""
    p = Part("Panel", sharp=40)
    p.box("pine", (2.2, 4.2, .1), (0, 2.1, -.05), bevel=0)
    p.box("mahog", (2.2, 1.3, .06), (0, .65, .02), bevel=0)
    for x in (-.55, .55):
        p.box("mahog_d", (.86, .82, .03), (x, .68, .045), bevel=.012)
        p.box("mahog", (.7, .66, .03), (x, .68, .06), bevel=.012)
    p.box("gold_d", (2.2, .07, .12), (0, 1.33, .04), bevel=.02)
    p.box("mahog_d", (2.2, .2, .12), (0, .1, .03), bevel=.03)
    p.box("mahog", (2.2, .22, .2), (0, 4.09, .06), bevel=.05)
    p.box("gold", (2.2, .05, .22), (0, 3.95, .06), bevel=.015)
    for x in (-.95, .95):
        p.box("gold_d", (.03, 2.2, .02), (x, 2.65, .01), bevel=0)
    for y in (1.55, 3.75):
        p.box("gold_d", (1.9, .03, .02), (0, y, .01), bevel=0)
    return [p]


@model("fac_desk")
def _():
    """The Mayor's desk: 2.8 by 1.2, .95 high, its fine front toward +z. A blotter, a bell, a rubber
    stamp with a heart, a stack of forms."""
    p = Part("Desk", sharp=38)
    p.box("mahog", (2.9, .1, 1.3), (0, .92, 0), bevel=.03)
    p.box("gold_d", (2.94, .03, 1.34), (0, .885, 0), bevel=.01)
    for s in (-1, 1):
        p.box("mahog_d", (.8, .84, 1.1), (s * .95, .42, 0), bevel=.02)
        for y in (.2, .46, .72):
            p.box("mahog", (.66, .22, .04), (s * .95, y, -.56), bevel=.012)
            p.ball("gold", .03, (s * .95, y, -.6), seg=7, rings=5)
    p.box("mahog_d", (1.2, .8, .06), (0, .45, .48), bevel=.01)
    p.plate("gold", heart_pts(.2, 14), .04, (0, .5, .53), bevel=.012)
    for s in (-1, 1):
        p.box("mahog", (.6, .6, .04), (s * .95, .45, .56), bevel=.015)
    p.box("pine", (1.0, .012, .62), (0, .977, -.12), bevel=.003)
    for k in range(9):
        p.box("paper" if k % 2 else "white", (.36, .012, .46), (.02 + .01 * (k % 3), .985 + .013 * k, -.1), (0, 4 * (k % 3) - 4, 0), .001)
    p.plate("red", heart_pts(.09, 10), .004, (.02, 1.1, -.08), (-90, 180, 0), bevel=0)
    p.lathe("wood", [(.07, 0), (.07, .05), (.025, .07), (.03, .14), (.045, .19), (0, .22)], 12, (-.5, .97, .25))
    p.lathe("gold", [(.1, 0), (.1, .015), (.085, .05), (.04, .085), (.015, .09), (.015, .11), (0, .115)], 14, (.55, .97, .3))
    return [p]


@model("fac_throne")
def _():
    """The Mayor's chair, facing +z: a tall back, buttoned rose leather, seat at .62."""
    p = Part("Chair", sharp=42)
    p.lathe("mahog_d", [(.42, .05), (.4, .12), (.1, .18), (.08, .45)], 12)
    p.box("maroon", (.95, .2, .9), (0, .56, 0), bevel=.08, seg=2)
    back = [(-.5, 0), (.5, 0), (.56, 1.3)] + _arc(0, 1.3, .56, 0, 180, 10)[1:-1] + [(-.56, 1.3)]
    p.plate("mahog", back, .14, (0, .6, -.45), (-6, 0, 0), bevel=.04)
    p.plate("maroon", [(x * .86, y * .92 + .06) for x, y in back], .16, (0, .6, -.42), (-6, 0, 0), bevel=.06)
    for i in range(3):
        for j in range(4):
            p.ball("maroon_d", .03, (-.27 + .27 * i, .92 + .3 * j, -.35 - .031 * j), seg=6, rings=4)
    for s in (-1, 1):
        p.box("maroon", (.16, .16, .75), (s * .52, .86, .0), bevel=.06, seg=2)
        p.box("mahog", (.1, .26, .1), (s * .52, .68, .3), bevel=.02)
    p.plate("gold", heart_pts(.16, 12), .06, (0, 2.52, -.62), bevel=.02)
    return [p]


@model("fac_teaset")
def _():
    """A silver tray with a pot under a knitted cozy, two cups, sugar lumps, .9 across."""
    p = Part("Tea", sharp=50)
    p.lathe("steel", [(0, 0), (.42, 0), (.47, .04), (.45, .045), (.41, .02), (0, .02)], 28)
    p.lathe("white", [(0, .02), (.11, .02), (.16, .1), (.15, .2), (.08, .27), (0, .28)], 18, (-.08, 0, -.08))
    p.staves(["pink", "pink_l"], [(.13, .08), (.175, .12), (.165, .22), (.09, .3), (.02, .32)], 12, .015, .1, (-.08, 0, -.08))
    p.ball("red", .035, (-.08, .34, -.08), seg=8, rings=6)
    p.tube("white", [(.05, .12, -.08), (.13, .15, -.08), (.17, .23, -.08)], (.03, .016), 8, 3)
    p.tube("white", [(-.22, .2, -.08), (-.31, .2, -.08), (-.31, .1, -.08), (-.22, .09, -.08)], .015, 7, 3)
    for x, z in ((.1, .2), (-.2, .22)):
        p.lathe("white", [(0, .02), (.09, .025), (.1, .035), (0, .035)], 16, (x, 0, z))
        p.lathe("white", [(.03, .035), (.055, .06), (.07, .12), (.062, .12), (.045, .06)], 14, (x, 0, z))
        p.disc("blood", .06, .006, (x, .1, z), seg=14, bevel=.001)
        p.ring("gold", .068, .005, (x, .12, z), seg=14, rs=4)
    p.lathe("white", [(.05, .02), (.075, .09), (.065, .09), (.045, .04), (0, .04)], 14, (.27, 0, -.02))
    for k in range(4):
        p.box("white", (.03, .03, .03), (.25 + .035 * (k % 2), .1, -.04 + .035 * (k // 2)), (0, 20 * k, 0), .004)
    return [p]


@model("fac_plaque")
def _():
    """An award: a walnut shield .7 wide, a gold star over a brass plate (.44 by .14 at y -.2, z .06)."""
    p = Part("Plaque", sharp=45)
    sh = [(-.34, .4), (.34, .4), (.36, .05), (.25, -.28), (0, -.46), (-.25, -.28), (-.36, .05)]
    p.plate("mahog_d", sh, .05, (0, 0, .025), bevel=.015)
    p.plate("mahog", [(x * .88, y * .88) for x, y in sh], .06, (0, 0, .03), bevel=.012)
    p.plate("gold", star_pts(.2, .09), .05, (0, .14, .07), bevel=.015)
    p.box("gold_l", (.46, .15, .02), (0, -.17, .062), bevel=.006)
    return [p]


@model("fac_cup")
def _():
    """A gold cup .7 high on a black foot."""
    p = Part("Cup", sharp=50)
    p.disc("black_l", .16, .12, seg=16, bevel=.02)
    p.lathe("gold", [(.12, .12), (.1, .15), (.03, .22), (.03, .3), (.1, .36), (.2, .48), (.22, .66), (.24, .68), (.2, .67), (0, .5)], 20)
    for s in (-1, 1):
        p.tube("gold_d", [(s * .2, .62, 0), (s * .34, .62, 0), (s * .33, .46, 0), (s * .13, .42, 0)], .024, 7, 3)
    p.plate("red", heart_pts(.08, 10), .03, (0, .56, .215), (-10, 0, 0), bevel=.008)
    return [p]


@model("fac_rug")
def _():
    """A round rug 4.4 across with a heart in it."""
    p = Part("Rug", sharp=40)
    p.lathe("maroon", [(0, .02), (2.2, .02), (2.2, 0)], 40)
    p.lathe("gold_d", [(1.95, .02), (1.95, .032), (0, .032)], 40)
    p.lathe("maroon_d", [(1.86, .03), (1.86, .044), (0, .044)], 40)
    p.plate("pink_d", heart_pts(2.0, 30), .012, (0, .05, 0), (-90, 180, 0), bevel=0)
    p.plate("maroon", heart_pts(1.66, 30), .012, (0, .062, 0), (-90, 180, 0), bevel=0)
    return [p]


@model("fac_stairs")
def _():
    """A flight of 20 steps, 2.2 wide (z), going up toward +x: from (0, 0) to (6, 4.1). Walnut, a red
    runner, a rail on its +z side."""
    p = Part("Stairs", sharp=36)
    n = 20
    for i in range(n):
        x, y = 6.0 * (i + .5) / n, 4.1 * (i + 1) / n
        p.box("mahog", (.36, .06, 2.2), (x - .02, y - .03, 0), bevel=.015)
        p.box("mahog_d", (.04, .205, 2.2), (x - .15, y - .13, 0), bevel=0)
        p.box("maroon", (.39, .08, 1.2), (x - .026, y - .018, 0), bevel=.012)  # 22 mm proud: at 5 it flickered
        p.box("maroon_d", (.06, .2, 1.2), (x - .165, y - .13, 0), bevel=0)
        p.lathe("gold", [(.012, -.62), (.012, .62)], 5, (x - .19, y - .19, 0), (90, 0, 0))
        p.lathe("white", [(.03, 0), (.04, .15), (.02, .4), (.035, .7), (.03, .88)], 7, (x, y, 1.0))
    p.beam("mahog", (-.05, 1.0, 1.0), (6.1, 5.08, 1.0), .11, .13, .03)
    for z in (-1.1, 1.1):
        p.beam("mahog_d", (0, -.02, z), (6.0, 4.02, z), .34, .06, .01)
    p.beam("mahog_d", (.3, -.02, 0), (6.0, 3.86, 0), .08, 2.1, .01)
    for x, y in ((-.12, 0), (6.12, 4.1)):
        p.box("mahog_d", (.18, 1.2, .18), (x, y + .6, 1.0), bevel=.03)
        p.ball("gold", .12, (x, y + 1.3, 1.0), seg=10, rings=7)
    return [p]


@model("fac_chand")
def _():
    """The Mayor's chandelier: a gold wheel 1.8 across at the origin, eight candle bulbs, a chain 1.3 up."""
    p = Part("Chand", sharp=50)
    p.ring("gold", .82, .06, seg=24, rs=7)
    p.lathe("gold_d", [(0, -.32), (.09, -.28), (.05, -.18), (.16, -.06), (.16, .06), (.05, .16), (.05, 1.3), (.2, 1.3), (.2, 1.36)], 14)
    for k in range(8):
        a = math.tau * k / 8
        x, z = math.sin(a), math.cos(a)
        if k % 2:
            p.tube("gold", [(x * .1, 0, z * .1), (x * .45, -.1, z * .45), (x * .8, 0, z * .8)], .03, 7, 3)
        p.lathe("gold_d", [(.03, 0), (.1, .07), (.04, .08)], 10, (x * .82, .04, z * .82))
        p.lathe("lamp", [(.04, .1), (.06, .2), (.03, .3), (0, .36)], 9, (x * .82, .04, z * .82))
    return [p]


@model("fac_curtain")
def _():
    """Heavy rubber strips for a doorway 3.2 wide and 3.2 high: they hang from the origin, 3.15 long."""
    p = Part("Strips", sharp=36)
    p.box("gun_d", (3.2, .14, .16), (0, 0, 0), bevel=.03)
    for i in range(9):
        x = -1.42 + .355 * i
        p.box(["black_l", "rubber", "rubber_l"][i % 3], (.37, 3.1, .035), (x, -1.58, .03 * (i % 2) - .015), (0, 0, .4 * ((i % 3) - 1)), .012)
        for a in (-.1, .1):
            _bolt(p, (x + a, -.12, .03 * (i % 2) + .005), .025)
    return [p]


@model("fac_press_shade")
def _():
    """Only the shadows of fac_press see this: the Frame's outline in a few boxes, and the Ram's."""
    p, r = Part("Frame"), Part("Ram")
    for z in (-2.2, 2.2):
        for s in (-1, 1):
            p.box("gun", (.9, 8.4, .5), (s * 3.05, 4.2, z), bevel=0)
    p.box("gun", (3.2, 1.0, 3.7), (0, .5, 0), bevel=0)
    p.box("gun", (8.0, 2.0, 5.1), (0, 9.35, 0), bevel=0)
    p.lathe("gun", [(1.1, 10.3), (1.1, 12.6), (0, 12.6)], 8)
    r.box("gun", (3.3, 1.6, 3.6), (0, .8, 0), bevel=0)
    r.lathe("gun", [(.82, 1.5), (.82, 7.2)], 8)
    return [p, r]


@model("fac_jar_far")
def _():
    """fac_jar as it looks through a doorway, 10 m off and more. Parts: Lid, Liquid."""
    p, l = Part("Lid", sharp=60), Part("Liquid")
    p.lathe("cream", [(.13, .32), (.09, .43), (0, .44)], 6)
    l.lathe("tint", [(.125, .02), (.151, .13), (.13, .29)], 6)
    return [p, l]


# --- outside: Sunny Acres from behind (game/world/sunny_back.gd) ----------------------------------

BANDS = ["red", "carrot", "sun", "cactus", "water", "violet"]


def _pipe_mouth(p, x, y, z, rot, r=.3):
    """A collar where a pipe goes through something."""
    p.lathe("gun_d", [(r + .02, 0), (r + .2, 0), (r + .2, .1), (r + .02, .14)], 16, (x, y, z), rot)
    for k in range(6):
        a = math.tau * k / 6
        if rot[0]:
            _bolt(p, (x + math.cos(a) * (r + .11), y + math.sin(a) * (r + .11), z + .09), .04)
        else:
            _bolt(p, (x + math.cos(a) * (r + .11), y + .09, z + math.sin(a) * (r + .11)), .04, (0, 0, 0))


@model("sunny_back")
def _():
    """The back of Sunny Acres Homes, facing +z, 11.6 wide; the plate's face is z 0, the lawn y 0, the
    house's own wall about .5 behind. A loading door at x 1.7 (3.2 by 3.0), three pipes at the left that
    dive into the lawn 2.5 out, and the timbers that hold the front up. Parts: Wall, Door, Glow, Timber, Pipes, Valve."""
    w = Part("Wall", sharp=36)
    # Plates, a little crooked, lapped like shingles, between posts of the house's own brown timber.
    import random
    r = random.Random(4)
    cols = [-5.45, -4.1, -2.75, -1.4, -.1, 3.5, 4.55, 5.6]
    for i in range(len(cols) - 1):
        x0, x1 = cols[i], cols[i + 1]
        top = 4.95 if x1 <= 0 else 4.2
        rows = [0, 1.55, 3.05, top] if i != 4 else [3.9, top]
        for k in range(len(rows) - 1):
            y0, y1 = rows[k], rows[k + 1]
            if y1 - y0 < .1:
                continue
            key = ["gun_l", "cloud_g", "gun_l", "cloud_gd"][(i * 3 + k * 5 + (i == 2)) % 4]
            w.box(key, (x1 - x0 + .07, y1 - y0 + .07, .1), ((x0 + x1) / 2, (y0 + y1) / 2, .02 * ((i + k) % 2)), (0, 0, r.uniform(-.5, .5)), .025)
            z = .07 + .02 * ((i + k) % 2)
            n = max(2, round((x1 - x0) / .42))
            for a in range(n):
                for y in (y0 + .13, y1 - .13):
                    _bolt(w, (x0 + .13 + (x1 - x0 - .26) * a / (n - 1), y, z), .042)
    # A streak under some of the seams.
    for x, y, h, c in ((-4.5, 3.0, .7, "gun_d"), (-1.9, 1.5, .5, "gun_d"), (4.8, 3.0, .9, "gun_d"), (-3.1, 4.6, .8, "gun_d"), (4.05, 1.4, .6, "blood_d")):
        w.plate(c, [(-.09, 0), (.09, 0), (.05, -h * .7), (0, -h), (-.04, -h * .6)], .012, (x, y, .105), bevel=0)
    w.box("gun_d", (11.2, .26, .2), (.08, .1, .04), bevel=.05)
    w.box("gun_d", (5.5, .16, .22), (-2.75, 4.98, .03), bevel=.04)
    w.box("gun_d", (5.7, .16, .22), (2.8, 4.22, .03), bevel=.04)
    # The two ends, cut open: what the wall is made of. Paint, plaster, studs, plate.
    for s, x, h in ((-1, -5.5, 4.9), (1, 5.65, 4.15)):
        w.box("cream", (.06, h, .1), (x, h / 2, -.52), bevel=.01)
        w.box("mahog", (.16, h, .2), (x + s * .02, h / 2, -.36), bevel=.03)
        w.box("mahog", (.2, h + .04, .16), (x + s * .02, h / 2, .02), bevel=.03)
        for k in range(4):
            w.box("wood_d", (.12, .12, .5), (x, .3 + (h - .6) * k / 3, -.22), bevel=.015)

    # The loading door. The factory's own iron doorway, and a rolling shutter not quite down.
    d = Part("Door", sharp=38)
    # On their own: scenes fold away whatever part's box lies before the lens, and the door must not go with them.
    ruts = Part("Ruts", sharp=38)
    X = 1.7
    for s in (-1, 1):
        d.box("gun", (.46, 3.3, .56), (X + s * 1.8, 1.65, .2), bevel=.07)
        d.box("gun_d", (.62, .36, .74), (X + s * 1.8, .18, .22), bevel=.05)
        d.box("gun_l", (.12, 3.0, .64), (X + s * 1.6, 1.55, .2), bevel=.03)
        for y in (.75, 1.5, 2.25, 2.95):
            _bolt(d, (X + s * 1.88, y, .48), .055)
        d.disc("gun_d", .17, .1, (X + s * 1.8, 3.5, .46), (90, 0, 0), 12, .02)
        d.ball("lamp_red", .125, (X + s * 1.8, 3.5, .54), seg=10, rings=7)
    d.box("gun", (4.2, .66, .6), (X, 3.52, .16), bevel=.1)
    _stripes(d, X - 1.42, X + 1.42, 3.52, .2, .36, .6, 8)
    # The roll it winds up on.
    d.lathe("gun_l", [(.0, -1.5), (.24, -1.5), (.24, 1.5), (0, 1.5)], 14, (X, 3.05, .2), (0, 0, 90))
    for k in range(9):
        d.box("maroon" if k % 2 else "maroon_d", (3.1, .29, .1), (X, .5 + .285 * k, .12 + .02 * (k % 2)), bevel=.035)
    d.box("gun_d", (3.14, .14, .16), (X, .34, .13), bevel=.03)
    for s in (-1, 1):
        d.tube("steel", [(X + s * .5 - .12, .36, .2), (X + s * .5 - .1, .36, .3), (X + s * .5 + .1, .36, .3), (X + s * .5 + .12, .36, .2)], .022, 6, 3)
    # Their smiling sun, as over the front door, on the tags and on the freight. (It was a heart, and beside the sun
    # that is everywhere else it only looked like somepony else's mark: 2026-12-24.)
    sunface(d, (X, 1.80, .19), .78)
    # The step, its edge, and where the wheels go.
    d.box("gun", (4.6, .12, 2.1), (X, .02, 1.45), bevel=.03)
    for k in range(6):
        d.box("gun_l", (.6, .02, 1.7), (X - 1.8 + .72 * k, .085, 1.4), bevel=.008)
    _stripes(d, X - 2.2, X + 2.2, .05, 2.48, .1, .1, 11)
    for s in (-1, 1):
        # Two ruts in the lawn, the color of the valley's own paths, worn thin at the end.
        L, R = [], []
        for k in range(13):
            z, u = 2.5 + .42 * k, k / 12
            c = .10 * math.sin(k * .9 + s) + .5 * u * u
            w2 = (.19 + .035 * math.sin(k * 2.1 + 2 * s)) * (1 - .75 * u ** 3)
            L.append((s * .92 + c - w2, z))
            R.append((s * .92 + c + w2, z))
        ruts.plate("sand", [(X + x, z) for x, z in L + R[::-1]], .03, (0, .008, 0), (90, 0, 0), bevel=0)

    g = Part("Glow", sharp=30)
    g.box("lamp_red", (3.0, .3, .04), (X, .2, .02), bevel=0)

    # What holds the front up: raw boards and sandbags, as in the hallway.
    t = Part("Timber", sharp=40)
    for x, top in ((-5.05, 4.5), (-.72, 4.4), (5.0, 3.75)):
        t.beam("wood_dd", (x, 0, 2.15), (x, top, .12), .2)
        t.beam("wood_d", (x, .25, .1), (x, 1.75, 1.32), .13)
        t.box("wood_d", (.44, .1, .7), (x, .05, 2.1), bevel=.02)
        t.box("wood", (.5, .5, .1), (x, top - .06, .14), bevel=.02)
        for q in (-.13, .13):
            _bolt(t, (x + q, top + .06, .19), .035, (90, 0, 0), "gun_d")
        for q, y in ((-.24, .13), (.24, .13), (0, .34)):
            t.ball("sand_d" if q else "sand", (.31, .15, .22), (x + q, y - (.1 if not q else 0), 2.42), (0, 20 * (q > 0) - 10, 0), seg=10, rings=7)

    q = Part("Pipes", sharp=40)
    for k, (x, y, band) in enumerate(((-4.35, 2.75, "red"), (-3.35, 2.15, "sun"), (-2.35, 1.55, "water"))):
        z = 2.35 - .28 * k
        q.tube("gun" if k != 1 else "gun_l", [(x, y, .02), (x, y, z - .75), (x, y - .1, z - .3), (x, y - .4, z - .04), (x, y - .85, z), (x, -.1, z)], .3, 14, 3)
        _pipe_mouth(q, x, y, .05, (90, 0, 0))
        _pipe_mouth(q, x, .1, z, (0, 0, 0))
        q.box("stone", (1.0, .16, 1.0), (x, .03, z), bevel=.05)
        for at in (.62, 1.02):
            q.lathe("gold_d", [(.31, -.05), (.37, -.05), (.37, .05), (.31, .05)], 14, (x, y, at), (90, 0, 0))
        # A window in it: what goes by.
        q.lathe(band, [(.3, -.17), (.34, -.17), (.34, .17), (.3, .17)], 14, (x, y, .82), (90, 0, 0))
        # And one standing, where you see it from the lawn.
        for at in (.55, .95):
            q.lathe("gold_d", [(.31, -.05), (.37, -.05), (.37, .05), (.31, .05)], 14, (x, at, z))
        q.lathe(band, [(.3, -.16), (.34, -.16), (.34, .16), (.3, .16)], 14, (x, .75, z))
    # (Its wheel turns: world/pump.gd.)
    v = Part("Valve", (-3.35, 2.62, 1.32), sharp=40)
    v.ring("red", .24, .04, (-3.35, 2.62, 1.32), (0, 0, 0), 16, 6)
    q.lathe("gun_d", [(.04, 0), (.04, .42)], 8, (-3.35, 2.2, 1.32))
    for a in (0, 60, 120):
        v.beam("red", (-3.35 - .23 * math.cos(math.radians(a)), 2.62, 1.32 - .23 * math.sin(math.radians(a))), (-3.35 + .23 * math.cos(math.radians(a)), 2.62, 1.32 + .23 * math.sin(math.radians(a))), .035)
    return [w, d, g, t, q, v, ruts]


@model("sunny_stack")
def _():
    """The thin chimney behind Sunny Acres, 15.4 high, its foot at the origin, stays to the wall toward -z."""
    p = Part("Stack", sharp=36)
    p.box("stone", (1.1, .3, 1.1), (0, .1, 0), bevel=.06)
    p.lathe("gun_d", [(.46, .2), (.46, .9), (.3, 1.25), (.3, 1.3)], 14)
    for k in range(6):
        y0, y1 = 1.2 + 2.3 * k, 3.5 + 2.3 * k
        p.lathe(["gun_l", "cloud_g"][k % 2], [(.27 - .012 * k, y0), (.258 - .012 * k, y1)], 14)
        p.lathe("gun_d", [(.27 - .012 * k, y1 - .08), (.33 - .012 * k, y1 - .06), (.33 - .012 * k, y1 + .06), (.27 - .012 * k, y1 + .08)], 14)
    p.lathe("maroon", [(.205, 13.7), (.215, 13.7), (.215, 14.5), (.205, 14.5)], 14)
    p.lathe("gun_d", [(.2, 14.9), (.3, 15.0), (.3, 15.2), (.2, 15.25), (.0, 15.1)], 14)
    for y, x in ((3.4, 0), (8.0, 0)):
        p.lathe("gold_d", [(.27, y - .07), (.34, y - .07), (.34, y + .07), (.27, y + .07)], 14)
        for s in (-1, 1):
            p.beam("gun_d", (s * .2, y, -.15), (s * .55, y - .25, -1.5), .07)
    # Rungs nobody should climb, and a little door at the foot, its edge still warm.
    for k in range(9):
        p.tube("gun_d", [(-.13, 1.7 + .42 * k, .25), (-.13, 1.7 + .42 * k, .38), (.13, 1.7 + .42 * k, .38), (.13, 1.7 + .42 * k, .25)], .02, 5, 2)
    p.box("maroon_d", (.44, .42, .08), (0, .62, .45), bevel=.03)
    p.box("lamp_red", (.36, .05, .03), (0, .38, .47), bevel=0)
    return [p]


@model("sunny_hill")
def _():
    """Where the three pipes go: out of the lawn and into the hill. A mouth of iron 4.4 wide, facing +z; the
    pipes come up 3.2 in front of it. The hill covers what is behind z 0."""
    p = Part("Mouth", sharp=38)
    ring = [(-2.3, -1.5), (-2.3, 1.4), (-1.75, 2.35), (-.8, 2.75), (.8, 2.75), (1.75, 2.35), (2.3, 1.4), (2.3, -1.5)]
    p.plate("gun_d", ring, .5, (0, 0, -.1), bevel=.1)
    for i in range(len(ring) - 1):
        a, b = ring[i], ring[i + 1]
        p.beam("gun_l", (a[0], a[1], .1), (b[0], b[1], .1), .34, .5, .05)
        _bolt(p, (a[0], a[1], .36), .08)
    _stripes(p, -.9, .9, 2.42, .2, .26, .1, 6)
    for k, band in enumerate(("red", "sun", "water")):
        x = -1.25 + 1.25 * k
        p.tube("gun" if k != 1 else "gun_l", [(x, .95, .05), (x, .95, 2.3), (x, .8, 2.75), (x, .45, 2.98), (x, -.9, 3.0)], .3, 14, 3)
        _pipe_mouth(p, x, .95, .16, (90, 0, 0))
        q = .95
        for at in (1.2, 1.7):
            p.lathe("gold_d", [(.31, -.05), (.37, -.05), (.37, .05), (.31, .05)], 14, (x, q, at), (90, 0, 0))
        p.lathe(band, [(.318, -.19), (.33, -.19), (.33, .19), (.318, .19)], 14, (x, q, 1.45), (90, 0, 0))
    # The slope is a gentle one: rocks are heaped over the back of it.
    rng = random.Random(6)
    for x, y, z, r_ in ((-2.8, .1, .3, .8), (2.85, .0, .3, .9), (-2.4, -.1, 1.25, .42), (2.6, -.1, 1.3, .38), (-2.1, 1.5, -1.0, 1.25),
                        (.1, 1.9, -1.2, 1.35), (2.1, 1.4, -1.0, 1.3), (-3.0, .5, -1.6, 1.2), (3.1, .4, -1.7, 1.2), (-1.0, 1.0, -2.6, 1.4), (1.3, .9, -2.7, 1.5), (0, .3, -3.8, 1.2)):
        p.ball(["stone", "stone_l", "stone_d"][rng.randrange(3)], r_, (x, y, z), (rng.uniform(-20, 20), rng.uniform(0, 180), rng.uniform(-20, 20)), seg=8, rings=5)
    return [p]
