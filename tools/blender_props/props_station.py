"""Best Kept Station (docs/AREA_DEPTH.md, 3): what Appleloosa's second story stands on. Run by
build_game_props.py after props_apple.py, in its namespace (word, boards, sunface, case)."""


def hoofprint(p, key, at, r, rot=(0, 0, 0)):
    """A stamp: a horseshoe and its nail holes, facing +z."""
    M = xf(at, rot)
    q = Part("t")
    pts = [(math.sin(a) * r, math.cos(a) * r * 1.08, .02) for a in [math.radians(x) for x in range(-140, 141, 28)]]
    q.tube(key, pts, r * .26, 7, 2, .5)
    p.add(q.v, q.f, key, M)


@model("ap_lever")
def _():
    """The points lever: a ground frame with a stripe, 2 m of iron with a weight on it ("Arm", its pivot
    at (0,.42,0), standing straight; it swings about z), and a disc on a pole ("Target", turns about y)."""
    p = Part("Frame", sharp=32)
    for z in (-.42, .42):
        p.box("wood_dd", (3.0, .18, .3), (0, .09, z), bevel=.03)
    for x in (-1.2, 1.2):
        p.box("wood_d", (.3, .16, 1.3), (x, .1, 0), bevel=.03)
    for z in (-.13, .13):
        pts = [(math.sin(a) * .78, .32 + math.cos(a) * .78, z) for a in [math.radians(x) for x in range(-62, 63, 14)]]
        p.tube("iron_d", pts, .045, 6, 2)
        p.beam("iron_d", (-.7, .16, z), (-.68, .7, z), .1)
        p.beam("iron_d", (.7, .16, z), (.68, .7, z), .1)
    for a in (-40, -13, 13, 40):
        r = math.radians(a)
        p.box("red", (.12, .1, .34), (math.sin(r) * .8, .32 + math.cos(r) * .8, 0), (0, 0, -a), bevel=.02)
    p.lathe("iron", [(0, -.2), (.13, -.2), (.13, .2), (0, .2)], 14, M=xf((0, .42, 0), (90, 0, 0)))
    # The rod that goes off to the points.
    p.tube("iron", [(0, .24, -.3), (-.5, .16, -1.0), (-1.6, .14, -1.7), (-3.4, .14, -2.0)], .05, 6, 3)
    a = Part("Arm", pivot=(0, .42, 0), sharp=34)
    a.beam("iron_d", (0, .1, 0), (0, 1.5, 0), .13, .1, .02)
    for i in range(5):
        a.lathe("red" if i % 2 else "white", [(.075, 0), (.08, .01), (.08, .14), (.075, .15)], 12, (0, 1.45 + i * .15, 0))
    a.ball("red_d", .13, (0, 2.24, 0), seg=12, rings=7)
    a.ball("iron", (.24, .2, .24), (0, .98, 0), seg=14, rings=8)
    t = Part("Target", pivot=(1.55, 0, .1), sharp=36)
    t.lathe("wood_d", [(.05, 0), (.05, 2.1), (0, 2.12)], 8, (1.55, 0, .1))
    t.disc("sun", .34, .05, (1.55, 2.3, .1), (90, 0, 0), 22)
    t.box("red", (.05, .5, .95), (1.55, 2.3, .1), bevel=.02)
    hit = Part("Hit")
    hit.box("wood", (2.6, .9, .9), (0, .45, 0), bevel=0)
    return [p, a, t, hit]


@model("ap_pop")
def _():
    """APPLELOOSA, POPULATION, and the number on two hooks: parts T1 (a one in front), and D0 to D9."""
    p = Part("Board", sharp=32)
    for s in (-1, 1):
        p.beam("wood_d", (s * 1.12, -.1, -.08), (s * 1.12, 2.5, -.08), .16, bevel=.03)
    for i in range(5):
        p.box("plank_l" if i % 2 else "plank", (2.6, .37, .09), (0, .72 + i * .38, 0), (0, 0, (-.7, .5, -.3, .6, -.4)[i]), bevel=.02)
    word(p, "red_d", "APPLELOOSA", .36, (0, 2.2, .07), wide=2.3)
    word(p, "wood_dd", "POPULATION", .24, (0, 1.82, .07), wide=1.7)
    for x in (-.27, .27):
        p.ball("iron_d", .035, (x, 1.6, .08), seg=8, rings=5)
    hit = Part("Hit")
    hit.box("wood", (2.5, 2.4, .3), (0, 1.2, 0), bevel=0)
    out = [p, hit]
    for i in range(11):
        nm = "T1" if i == 10 else "D%d" % i
        q = Part(nm)
        x = -.27 if i == 10 else .27
        q.box("white", (.48, .72, .05), (x, 1.16, .09), (0, 0, 2 if i == 10 else -2.5), bevel=.02)
        word(q, "red", "1" if i == 10 else str(i), .62, (x, 1.15, .125), (0, 0, 2 if i == 10 else -2.5), depth=.03)
        out.append(q)
    return out


def ribbon_tail(p, key, at, w, h):
    x, y, z = at
    p.plate(key, [(x - w / 2, y), (x + w / 2, y), (x + w / 2, y - h), (x, y - h + w * .4), (x - w / 2, y - h)], .02, (0, 0, z), bevel=.003)


@model("ap_card")
def _():
    """The judge's card by the station's steps: BEST KEPT STATION, three pictures (a cactus in a hat, a
    tumbleweed behind bars, a camera), and a stamp over each: parts Done_0, Done_1, Done_2."""
    p = Part("Card", sharp=32)
    for s in (-1, 1):
        p.beam("wood_d", (s * 1.2, -.1, -.1), (s * 1.12, 2.45, -.1), .14, bevel=.03)
    p.box("wood_d", (2.7, 1.9, .09), (0, 1.5, -.02), bevel=.03)
    p.box("paper", (2.5, 1.7, .03), (0, 1.5, .04), bevel=0)
    word(p, "red", "BEST KEPT STATION", .3, (0, 2.1, .06), wide=2.25, depth=.02)
    z = .062
    for i in range(3):
        x = -.78 + i * .78
        p.box("paper_d", (.68, .86, .014), (x, 1.34, z), bevel=0)
    # A cactus in a hat.
    x, y = -.78, 1.0
    p.plate("cactus", [(x - .08, y), (x + .08, y), (x + .08, y + .48), (x, y + .54), (x - .08, y + .48)], .02, (0, 0, z + .01), bevel=.004)
    for s, h in ((-1, .16), (1, .24)):
        p.plate("cactus_d", [(x + s * .08, y + h), (x + s * .2, y + h), (x + s * .2, y + h + .2), (x + s * .14, y + h + .2), (x + s * .14, y + h + .07), (x + s * .08, y + h + .07)][::s], .018, (0, 0, z + .01), bevel=.002)
    p.plate("wood_d", [(x - .2, y + .5), (x + .2, y + .5), (x + .18, y + .55), (x + .1, y + .55), (x + .08, y + .7), (x - .08, y + .7), (x - .1, y + .55), (x - .18, y + .55)], .025, (0, 0, z + .02), bevel=.003)
    # A tumbleweed, inside.
    q = Part("t")
    rng = random.Random(4)
    for k in range(7):
        a, cx, cy = rng.uniform(0, 6.28), rng.uniform(-.09, .09), rng.uniform(-.09, .09)
        q.tube("straw_d", [(cx + math.cos(a + t) * .1, 1.32 + cy + math.sin(a + t) * .1, z + .02) for t in (0, 1, 2, 3, 4)], .013, 5, 2)
    p.add(q.v, q.f, "straw_d")
    for k in range(5):
        p.box("iron_d", (.03, .66, .02), (-.24 + k * .12, 1.33, z + .045), bevel=0)
    for yy in (1.0, 1.66):
        p.box("iron_d", (.54, .04, .025), (0, yy, z + .045), bevel=0)
    # A camera on its legs.
    x = .78
    p.box("wood_dd", (.36, .28, .03), (x, 1.5, z + .012), bevel=.005)
    p.disc("water_l", .1, .03, (x, 1.5, z + .02), (90, 0, 0), 16)
    p.disc("night_d", .05, .01, (x, 1.5, z + .05), (90, 0, 0), 12)
    for s in (-1, 0, 1):
        p.beam("wood_d", (x, 1.38, z + .012), (x + s * .17, 1.0, z + .012), .03, .015, 0)
    out = [p]
    for i in range(3):
        d = Part("Done_%d" % i)
        hoofprint(d, "red", (-.78 + i * .78, 1.34, z + .09), .25, (0, 0, (-14, 9, -6)[i]))
        out.append(d)
    hit = Part("Hit")
    hit.box("wood", (2.6, 2.4, .3), (0, 1.2, 0), bevel=0)
    return out + [hit]


@model("ap_seconds")
def _():
    """What the station has won so far: nine blue ribbons for second, and an empty nail."""
    p = Part("Row", sharp=34)
    p.box("wood_d", (3.9, .7, .07), (0, 0, 0), bevel=.03)
    for i in range(10):
        x = -1.7 + i * .378
        if i == 9:
            p.ball("gold", .03, (x, .12, .06), seg=8, rings=5)
            continue
        c = "denim" if i % 2 else "blue_d"
        for s in (-1, 1):
            ribbon_tail(p, c, (x + s * .05, .08, .04), .08, .32)
        p.disc(c, .145, .03, (x, .1, .05), (90, 0, 0), 14)
        p.disc("white", .105, .02, (x, .1, .07), (90, 0, 0), 14)
        word(p, "blue_d", "2", .17, (x, .1, .095), depth=.01)
    return [p]


@model("ap_prize")
def _():
    """FIRST: Sunny Acres' own sun, 2.2 across, on a white board that says so."""
    p = Part("Prize", sharp=36)
    p.box("white", (4.4, .82, .1), (0, -1.05, 0), bevel=.03)
    for s in (-1, 1):
        p.box("gold", (4.5, .07, .13), (0, -1.05 + s * .42, 0), bevel=.02)
        for k in (0, 1):
            ribbon_tail(p, "red" if k else "red_d", (s * (2.0 + .22 * k), -1.42, .07), .24, .85 - .16 * k)
    word(p, "red", "BEST KEPT STATION", .52, (0, -1.05, .07), wide=4.0)
    sunface(p, (0, .28, .06), 1.12)
    return [p]


@model("ap_tin")
def _():
    """The other first prize: a pie tin on a plank. BEST KEPT, and the last word painted out."""
    p = Part("Tin", sharp=36)
    for i in range(2):
        p.box("plank" if i else "plank_l", (4.2, .4, .08), (0, -.95 - .42 * i, 0), (0, 0, (.8, -.6)[i]), bevel=.03)
    word(p, "red_d", "BEST KEPT", .42, (0, -.94, .06), wide=2.5)
    word(p, "wood_dd", "STATION", .3, (0, -1.37, .06), wide=1.6)
    p.plate("dirt_d", [(-1.05, -.05), (-.4, -.11), (.3, -.06), (1.08, -.12), (1.12, .08), (.4, .13), (-.3, .07), (-1.0, .12)], .03, (0, -1.36, .085), bevel=.006)
    p.lathe("steel", [(.62, 0), (.66, .02), (.82, .15), (.9, .17), (.9, .19), (.8, .18), (.62, .04), (0, .04)], 28, M=xf((0, .02, .04), (90, 0, 0)))
    p.lathe("crust", [(.6, .04), (.64, .09), (.56, .12), (.5, .08)], 20, M=xf((0, .02, .04), (90, 0, 0)))
    for k in range(4):
        a = math.radians(20 + k * 26)
        p.ball("crust_l", .05, (math.cos(a) * .42, .02 + math.sin(a) * .42, .1), seg=7, rings=5)
    for s in (-1, 1):
        ribbon_tail(p, "denim", (s * .34, -.66, .05), .2, .5)
    return [p]


@model("ap_camera")
def _():
    """A box camera on three legs, its lens toward +z, a black cloth down its back. 1.75 tall."""
    p = Part("Camera", sharp=36)
    for x, z in ((-.42, .32), (.42, .32), (0, -.55)):
        p.beam("wood_d", (x, 0, z), (x * .25, 1.2, z * .25), .07, bevel=.012)
    p.box("wood", (.56, .5, .4), (0, 1.45, -.06), bevel=.03)
    for k in range(4):
        p.box("night_d" if k % 2 else "black_l", (.44 - k * .03, .4 - k * .03, .06), (0, 1.45, .17 + k * .055), bevel=.02)
    p.lathe("gold", [(.13, 0), (.15, .02), (.15, .14), (.12, .15), (.11, .07), (0, .07)], 16, M=xf((0, 1.45, .36), (90, 0, 0)))
    p.disc("water_l", .1, .015, (0, 1.45, .43), (90, 0, 0), 14)
    q = Part("t", sharp=60)
    q.box("black", (.66, .5, .34), (0, 1.5, -.3), bevel=.1, taper=.86)
    p.add(q.v, q.f, "black")
    p.box("black", (.62, .42, .05), (0, 1.16, -.46), (-8, 0, 0), bevel=.02)
    p.beam("iron", (.36, 1.3, 0), (.42, 1.95, 0), .04)
    p.box("steel", (.34, .05, .16), (.42, 1.97, 0), bevel=.015)
    hit = Part("Hit")
    hit.box("wood", (.7, 1.5, .7), (0, .75, -.05), bevel=0)
    return [p, hit]


@model("ap_photo")
def _():
    """A frame 1.7 x 1.1 for what the camera took: the part Print is its picture, uv corner to corner."""
    p = Part("Frame", sharp=32)
    for s in (-1, 1):
        p.box("mahog", (1.86, .12, .08), (0, s * .55, 0), bevel=.025)
        p.box("mahog", (.12, 1.2, .08), (s * .87, 0, 0), bevel=.025)
    p.box("paper", (1.7, 1.06, .02), (0, 0, -.015), bevel=0)
    return [p]


@model("ap_cell")
def _():
    """The town jail: a cage 2.6 wide, 1.8 deep and 1.9 high, its front (+z) wide open, straw in it."""
    p = Part("Cell", sharp=32)
    p.box("wood_d", (2.7, .12, 1.9), (0, .06, 0), bevel=.03)
    p.box("wood_dd", (2.8, .16, 2.0), (0, 1.98, 0), bevel=.03)
    for x in (-1.3, 1.3):
        for z in (-.88, .88):
            p.beam("iron_d", (x, .1, z), (x, 1.95, z), .1)
    for k in range(1, 9):
        p.beam("iron", (-1.3 + k * .289, .1, -.88), (-1.3 + k * .289, 1.95, -.88), .045, bevel=.008)
    for s in (-1, 1):
        for k in range(1, 6):
            p.beam("iron", (s * 1.3, .1, -.88 + k * .293), (s * 1.3, 1.95, -.88 + k * .293), .045, bevel=.008)
    p.box("plank_l", (1.5, .42, .06), (0, 2.28, .9), (0, 0, -1.5), bevel=.02)
    word(p, "red_d", "JAIL", .36, (0, 2.28, .945), (0, 0, -1.5))
    rng = random.Random(3)
    for k in range(22):
        x, z = rng.uniform(-1.1, 1.1), rng.uniform(-.7, .7)
        a = rng.uniform(0, 3.1)
        p.beam("straw", (x, .14, z), (x + math.cos(a) * .3, .17, z + math.sin(a) * .3), .025, bevel=0)
    hit = Part("Hit")
    hit.box("iron", (2.7, 2, .1), (0, 1, -.9), bevel=0)
    for s in (-1, 1):
        hit.box("iron", (.1, 2, 1.8), (s * 1.32, 1, 0), bevel=0)
    return [p, hit]


@model("ap_wanted")
def _():
    """WANTED: a tumbleweed. FOR DRIFTING. A bill .8 x 1.1 for a wall."""
    p = Part("Bill", sharp=40)
    p.box("paper_d", (.84, 1.14, .02), (0, 0, 0), (0, 0, 2), bevel=0)
    word(p, "wood_dd", "WANTED", .2, (0, .4, .02), (0, 0, 2), wide=.68, depth=.015)
    word(p, "wood_dd", "FOR DRIFTING", .12, (0, -.42, .02), (0, 0, 2), wide=.68, depth=.015)
    q = Part("t")
    rng = random.Random(9)
    for k in range(11):
        a, r, cx, cy = rng.uniform(0, 6.28), rng.uniform(.1, .17), rng.uniform(-.12, .12), rng.uniform(-.12, .12)
        q.tube("straw_d", [(cx + math.cos(a + t * .9) * r, cy + math.sin(a + t * .9) * r, .02) for t in range(6)], .011, 5, 2)
    p.add(q.v, q.f, "bark_d")
    return [p]


@model("ap_drift")
def _():
    """Sand blown up against a wall: 4 wide, its high side (.95) on z 0, running out 2.2 toward +z."""
    p = Part("Drift", sharp=80)
    n, m = 16, 8
    verts, faces, ks = [], [], []
    for i in range(n + 1):
        x = -2 + 4 * i / n
        side = max(0.0, 1 - abs(x / 2.0) ** 2.4)
        for j in range(m + 1):
            t = j / m
            z = 2.2 * t * (.55 + .45 * side) * (1 + .1 * math.sin(i * 1.3))
            y = .95 * side * (1 - t) ** 1.7 * (1 + .12 * math.sin(i * .9 + j)) - .03
            verts.append((x, y, z))
    for i in range(n):
        for j in range(m):
            a = i * (m + 1) + j
            faces.append([a, a + 1, a + m + 2, a + m + 1])
            ks.append("dirt" if (j + (i // 3)) % 4 else "mesa_l")
    p.add(verts, faces, ks)
    return [p]


@model("ap_bunting")
def _():
    """A string of flags 12 long across the street, sagging .7 in the middle, its ends at the origin's height:
    red, white, and now and then a small sun."""
    p = Part("Bunting", sharp=40)
    y = lambda x: -.7 * (1 - (x / 6.0) ** 2)
    p.tube("wood_dd", [(-6 + i, y(-6 + i), 0) for i in range(13)], .02, 5, 2)
    for i in range(19):
        x = -5.6 + i * .622
        if i % 6 == 3:
            sunface(p, (x, y(x) - .34, -.02), .32)
            continue
        c = "red" if i % 2 else "white"
        p.plate(c, [(x - .24, y(x) - .02), (x + .24, y(x) - .02), (x, y(x) - .56)], .02, bevel=.003)
    return [p]


@model("ap_planks")
def _():
    """A shop that is shut: three old boards nailed across, 2.6 wide, 1.5 high, the middle one bent."""
    p = Part("Planks", sharp=36)
    for k, (y, r, w) in enumerate(((.5, 6, 2.6), (.02, -5, 2.4), (-.48, 3, 2.65))):
        p.box("plank_d" if k % 2 else "wood_d", (w, .26, .06), (0, y, .05 + .03 * k), (0, 0, r), .02)
        for s in (-1, 1):
            p.ball("iron_d", .03, (s * (w / 2 - .18), y + s * math.sin(math.radians(r)) * (w / 2 - .18), .09 + .03 * k), seg=7, rings=5)
    return [p]


@model("ap_boater")
def _():
    """The judge's hat, worn as ap_hat is: a straw boater, a red band, and a small sun pinned on the front."""
    p = Part("Hat", sharp=42)
    p.lathe("sun_l", [(0, .0), (.44, .0), (.46, .02), (.44, .045), (.27, .05), (.27, .25), (.24, .28), (0, .29)], 24)
    p.lathe("red", [(.272, .06), (.285, .07), (.285, .14), (.272, .15)], 24)
    sunface(p, (0, .16, -.3), .13, (0, 180, 0))
    return [p]
