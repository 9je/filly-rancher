# Run by build_game_props.py. The big pony games (2026-12-25): Rainbow Dash's Iron Pony contest, and Fluttershy's cockatrice.
# What the pictures show: mlp.fandom.com, Fall Weather Friends/Gallery (a red barrel with teal bands and daisies on top; a tall
# cream tower with a target at its foot; the board with a heart of horseshoes on it; pointed tents in stripes; a brown
# pit; her wings tied down with rope; a paper number; a gold medal on a ribbon).


def _daisy(p, at, r, tip=(0, 0, 0), stem=.0):
    M = xf(at, tip)
    if stem:
        p.tube("leaf", [M @ Vector((0, -stem, 0)), M @ Vector((.01, -stem * .5, .012)), M @ Vector((0, 0, 0))], .012, 5, 2)
    for k in range(9):
        a = math.tau * k / 9
        q = M @ xf((math.sin(a) * r * .62, .01 + .01 * (k % 2), math.cos(a) * r * .62), (12, math.degrees(a), 0))
        p.lathe("white", [(0, -1), (.7, -.5), (1, .1), (.6, .8), (0, 1)], 7, M=q @ xf((0, 0, 0), (90, 0, 0), (r * .24, r * .46, .016)))
    p.ball("gold", (r * .26, r * .16, r * .26), M @ Vector((0, .02, 0)), seg=9, rings=5)


@model("ip_barrel")
def _():
    """The weave's barrel, 1.15 high: red staves, teal bands, a heap of earth in it with daisies."""
    p = Part("Barrel")
    p.staves(["red", "red_d", "red", "red"], [(.42, 0), (.51, .28), (.545, .56), (.51, .84), (.43, 1.1), (.37, 1.1), (.37, 1.0)], 14, .024, .07)
    for y, r in ((.13, .468), (.94, .492)):
        t = .014 if y < .5 else -.014
        p.lathe("teal", [(r - .03, y - .07), (r + .045 - t, y - .06), (r + .045 + t, y + .06), (r - .03, y + .07)], 22)
        for k in range(7):
            a = math.tau * k / 7 + .2
            p.ball("teal_l", (.022, .022, .014), (math.sin(a) * (r + .045), y, math.cos(a) * (r + .045)), (0, math.degrees(a), 0), 7, 4)
    p.lathe("soil", [(.375, 1.02), (.3, 1.09), (.16, 1.13), (0, 1.14)], 14, wave=.03, waves=5)
    p.lathe("wood_dd", [(0, .02), (.42, 0)], 14)
    for x, z, r, h, tip in ((0, 0, .17, .3, (8, 0, 0)), (.21, .1, .15, .2, (24, 60, 0)), (-.2, .13, .16, .22, (26, -50, 0)), (.05, -.22, .14, .24, (22, 170, 0)), (-.17, -.16, .13, .16, (30, 230, 0))):
        _daisy(p, (x, 1.12 + h, z), r, tip, h)
    for x, z, a in ((.12, .24, 20), (-.05, .26, -20), (.27, -.08, 100), (-.28, -.02, -90), (.0, -.3, 180)):
        p.leaf("leaf", .2, .1, (x, 1.08, z), (58, a, 0), rows=4)
    return [p]


def _bolt(p, key, M, s=1.0, d=.05):
    p.plate(key, [(-.02 * s, .2 * s), (.13 * s, .2 * s), (.05 * s, .05 * s), (.13 * s, .05 * s), (-.07 * s, -.22 * s), (-.01 * s, -.03 * s), (-.1 * s, -.03 * s)], d, M=M, bevel=.012)


def _shoe(p, key, M, R=.16, r=.04):
    pts = []
    for k in range(11):
        a = math.radians(38 + 284 * k / 10)
        pts.append(M @ Vector((math.sin(a) * R * .88, -math.cos(a) * R, 0)))
    p.tube(key, pts, r, 7, 2, .7)


@model("ip_tok_bolt")
def _():
    """A point of hers, .5 high, its face +z, hung by its top."""
    p = Part("Tok", sharp=50)
    p.disc("night_l", .25, .05, (0, 0, -.03), (90, 0, 0), 20)
    p.ring("gold", .25, .025, (0, 0, 0), (90, 0, 0), 22, 6)
    for k, c in ((-1, "red"), (0, "gold_l"), (1, "sky")):
        _bolt(p, c, xf((.035 * k + .0, -.0, .035 + .006 * k)), .82, .03)
    return [p]


@model("ip_tok_shoe")
def _():
    """A point of yours: a gold horseshoe on red."""
    p = Part("Tok", sharp=50)
    p.disc("red", .25, .05, (0, 0, -.03), (90, 0, 0), 20)
    p.ring("gold", .25, .025, (0, 0, 0), (90, 0, 0), 22, 6)
    _shoe(p, "gold_l", xf((0, -.01, .035)), .13, .036)
    return [p]


@model("ip_board")
def _():
    """The score: a wavy board 2.5 wide on two posts, face +z; a heart full of horseshoes over it. Two rows of three
    pegs, at x .0, .45, .9 and y 1.98 (hers) and 1.4 (yours), z .12."""
    p = Part("Board", sharp=45)
    for x in (-.95, .95):
        p.box("wood_dd", (.16, 2.3, .16), (x, 1.05, -.06), (0, 0, 1.5 if x > 0 else -1), .03)
        p.rock("stone", (.34, .22, .34), (x, .05, -.04), seed=3)
    o = []
    n = 30
    for k in range(n):
        a = math.tau * k / n
        c, s = math.cos(a), math.sin(a)
        x = 1.32 * math.copysign(abs(c) ** .42, c)
        y = .74 * math.copysign(abs(s) ** .42, s)
        w = .035 * math.sin(a * 11)
        o.append((x * (1 + w * .7), y * (1 + w) + 1.7))
    p.plate("wood_d", o, .14, (0, 0, 0), bevel=.04)
    p.plate("wood_l", [(x * .9, (y - 1.7) * .86 + 1.7) for x, y in o], .06, (0, 0, .07), bevel=.02)
    for y, key in ((1.98, "night_d"), (1.4, "pine_d")):
        p.box(key, (.5, .48, .05), (-.78, y, .105), bevel=.03)
        for x in (0, .45, .9):
            p.box("wood", (.41, .5, .03), (x, y, .1), bevel=.02)
            p.disc("gold_d", .03, .07, (x, y + .16, .11), (90, 0, 0), 8)
    p.box("wood_d", (2.2, .035, .03), (0, 1.69, .11), bevel=.01)
    _bolt(p, "red", xf((-.81, 1.98, .15)), .9, .03)
    _bolt(p, "gold_l", xf((-.77, 1.98, .158)), .9, .03)
    _bolt(p, "sky", xf((-.73, 1.98, .166)), .9, .03)
    _shoe(p, "gold", xf((-.78, 1.39, .15)), .15, .04)
    h = []
    for k in range(28):
        a = math.tau * k / 28
        h.append((.47 * math.sin(a) ** 3, .4 * (.8125 * math.cos(a) - .3125 * math.cos(2 * a) - .125 * math.cos(3 * a) - .0625 * math.cos(4 * a)) + 2.72))
    p.plate("wood_dd", h, .16, bevel=.04)
    p.plate("wood_l", [(x * .84, (y - 2.7) * .84 + 2.7) for x, y in h], .06, (0, 0, .08), bevel=.02)
    for x, r in ((-.2, 14), (0, 0), (.2, -14)):
        _shoe(p, "steel", xf((x, 2.76 - abs(x) * .1, .13), (0, 0, r)), .1, .028)
    return [p]


@model("ip_tower")
def _():
    """The bell to ring, 4.9 high, its face +z. Parts: Tower; Target (a padded ring to be kicked, at y .78); Puck (starts at
    y 1.25, goes up to y 4.1, +z); Bell (hangs at y 4.62)."""
    t = Part("Tower", sharp=45)
    t.box("wood_d", (1.7, .22, 1.5), (0, .11, 0), bevel=.05)
    t.box("wood", (1.5, .12, 1.3), (0, .28, 0), bevel=.04)
    t.box("cream", (.82, 3.8, .3), (0, 2.25, -.16), bevel=.04)
    t.box("red", (.14, 3.95, .36), (-.47, 2.28, -.16), bevel=.04)
    t.box("red", (.14, 3.95, .36), (.47, 2.28, -.16), bevel=.04)
    t.box("wood_dd", (.12, 3.1, .02), (0, 2.65, .0), bevel=.005)
    cols = ["sky", "teal", "leaf_l", "gold", "orange", "red"]
    for k in range(18):
        y = 1.3 + k * .162
        w = .24 if k % 3 == 0 else .13
        for s in (-1, 1):
            t.box(cols[k // 3], (w, .045, .02), (s * (.39 - w / 2), y, .0), bevel=.008)
    for k, c in enumerate(cols):
        t.disc(c, .06, .03, (.47, 1.54 + k * .486, .02), (90, 0, 0), 10)
        t.disc(c, .06, .03, (-.47, 1.54 + k * .486, .02), (90, 0, 0), 10)
    t.box("wood_d", (1.25, .16, .42), (0, 4.24, -.14), bevel=.04)
    for s in (-1, 1):
        t.box("wood_d", (.1, .75, .12), (s * .5, 4.65, -.1), bevel=.03)
        t.beam("wood", (s * .62, .3, .45), (s * .5, 1.5, -.05), .1, .1, .02)
    t.box("red", (1.3, .13, .34), (0, 5.05, -.1), bevel=.04)
    o = [(-.7, 5.1), (.7, 5.1), (.4, 5.42), (0, 5.56), (-.4, 5.42)]
    t.plate("cream", o, .16, (0, 0, -.1), bevel=.03)
    _shoe(t, "gold", xf((0, 5.29, .0)), .11, .028)
    for s in (-1, 1):
        t.ball("gold", .09, (s * .66, 5.16, -.1), seg=9, rings=6)
    g = Part("Target", (0, .78, .1), 50)
    g.box("wood_d", (.18, .5, .18), (0, .55, -.02), bevel=.03)
    for r, c, z in ((.42, "blue_d", 0), (.42, "blue", .05), (.3, "white", .09), (.18, "red", .13)):
        g.disc(c, r, .1, (0, .78, .1 + z), (90, 0, 0), 22, .03)
    for k in range(8):
        a = math.tau * k / 8
        g.ball("gold", .028, (math.sin(a) * .36, .78 + math.cos(a) * .36, .255), seg=7, rings=4)
    k_ = Part("Puck", (0, 1.25, .06), 50)
    k_.box("red", (.34, .2, .1), (0, 1.25, .06), bevel=.035)
    k_.box("gold", (.36, .05, .12), (0, 1.25, .06), bevel=.015)
    k_.plate("white", [(0, .06), (.05, -.03), (-.05, -.03)], .03, (0, 1.33, .1), bevel=.006)
    b = Part("Bell", (0, 4.98, -.1), 50)
    b.lathe("gold", [(0, 4.98), (.07, 4.97), (.13, 4.92), (.18, 4.8), (.21, 4.66), (.29, 4.52), (.33, 4.46), (.3, 4.44), (.24, 4.5), (.16, 4.7), (0, 4.8)], 20, (0, 0, -.1),
            keys=["gold_d", "gold_l", "gold_l", "gold", "gold", "gold_d", "gold_d", "wood_dd", "wood_dd", "wood_dd"])
    b.ball("iron", .065, (0, 4.47, -.1), seg=9, rings=6)
    b.ring("gold_d", .05, .016, (0, 5.0, -.1), (90, 0, 0), 10, 5)
    return [t, g, k_, b]


@model("ip_mud")
def _():
    """The pit of the tug of war: 5.2 by 3.2 along x, a rim of turned earth, wet brown mud a little below it, bubbles."""
    p = Part("Mud", sharp=55)
    rng = random.Random(5)
    n = 34
    rings = []
    prof = [(1.16, -.25), (1.1, .06), (1.0, .16), (.92, .07), (.86, .035)]
    verts, faces, ks = [], [], []
    wob = [1 + .05 * math.sin(3 * math.tau * k / n + 1) + .035 * math.sin(7 * math.tau * k / n) for k in range(n)]
    for r, y in prof:
        ring = []
        for k in range(n):
            a = math.tau * k / n
            q = r * wob[k]
            ring.append(len(verts))
            verts.append((math.sin(a) * 2.45 * q, y + (.03 * math.sin(k * 2.1) if y > .05 else 0), math.cos(a) * 1.5 * q))
        rings.append(ring)
    for j in range(len(rings) - 1):
        for k in range(n):
            m = (k + 1) % n
            faces.append([rings[j][k], rings[j][m], rings[j + 1][m], rings[j + 1][k]])
            ks.append(["tint_d", "tint", "tint_d", "tint_d"][j])
    faces.append(rings[-1][:])
    ks.append("tint_d")
    p.add(verts, faces, ks)
    for k in range(15):
        a = math.tau * k / 15 + rng.uniform(-.1, .1)
        s = rng.uniform(.18, .34)
        p.rock(["tint_d", "tint", "tint"][k % 3], (s * 1.4, s * .7, s), (math.sin(a) * 2.55, .08, math.cos(a) * 1.58), (0, math.degrees(a), 0), seed=k, n=11)
    # Wet light on it, and it blubs.
    for x, z, w, h, r in ((-.9, .35, .55, .12, 12), (.7, -.45, .7, .13, -8), (.2, .55, .36, .08, 20), (-.4, -.6, .4, .08, 5), (1.4, .3, .3, .07, -20)):
        p.lathe("tint", [(1, 0), (.8, .5), (0, 1)], 12, M=xf((x, .034, z), (0, r, 0), (w, .012, h)))
        p.lathe("tint_l", [(1, 0), (.8, .5), (0, 1)], 10, M=xf((x - w * .2, .045, z), (0, r, 0), (w * .45, .008, h * .4)))
    for x, z, r in ((-.2, .1, .13), (1.0, .4, .1), (-1.5, -.2, .11), (.6, .1, .07), (-.8, -.35, .08)):
        p.ball("tint", (r, r * .7, r), (x, .04, z), seg=10, rings=6)
        p.ball("tint_l", (r * .22, r * .14, r * .16), (x - r * .3, .04 + r * .55, z + r * .3), seg=6, rings=4)
    return [p]


def _tent(name, a, b, trim):
    @model(name)
    def _():
        """A pointed tent 3.2 across and 4.6 high, its door toward +z."""
        p = Part("Tent", sharp=45)
        N = 12
        for k in range(N):
            a0, a1 = math.tau * (k - .5) / N, math.tau * (k + .5) / N
            key = a if k % 2 else b
            def at(r, y, t):
                q = a0 + (a1 - a0) * t
                return (math.sin(q) * r, y, math.cos(q) * r)
            prof = [(1.42, 0), (1.5, 1.0), (1.5, 1.95)]
            if k == 0:
                prof = [(1.5, 1.62), (1.5, 1.95)]
            v, f = [], []
            for r, y in prof:
                for t in (0, .5, 1):
                    v.append(at(r, y, t))
            for j in range(len(prof) - 1):
                for i in range(2):
                    f.append([j * 3 + i, j * 3 + i + 1, j * 3 + i + 4, j * 3 + i + 3])
            p.add(v, f, key)
            v, f = [], []
            roof = [(1.72, 1.86), (1.22, 2.38), (.72, 3.05), (.32, 3.75), (.05, 4.3)]
            for r, y in roof:
                for t in (0, .5, 1):
                    v.append(at(r, y, t))
            for j in range(len(roof) - 1):
                for i in range(2):
                    f.append([j * 3 + i, j * 3 + i + 1, j * 3 + i + 4, j * 3 + i + 3])
            p.add(v, f, key)
            # The scallop under the eave.
            v = [at(1.72, 1.86, t / 6) for t in range(7)] + [at(1.735, 1.86 - .27 * math.sin(math.pi * t / 6) - .03, t / 6) for t in range(7)]
            p.add(v, [[i, i + 7, i + 8, i + 1] for i in range(6)], b if k % 2 else a)
        p.ring(trim, 1.72, .035, (0, 1.87, 0), seg=30, rs=5)
        p.lathe("wood_dd", [(0, .02), (1.35, .02)], 20)
        p.plate("black", [(-.36, 0), (.36, 0), (.36, 1.62), (-.36, 1.62)], .02, (0, 0, 1.2), bevel=.003)
        for s in (-1, 1):
            p.tube(a, [(s * .39, 1.62, 1.47), (s * .4, 1.0, 1.5), (s * .5, .5, 1.44), (s * .46, 0, 1.5)], [.05, .1, .12, .15], 8, 3)
            p.ring(trim, .1, .025, (s * .45, .78, 1.48), seg=10, rs=5)
        p.lathe("wood", [(.035, 4.2), (.03, 5.0), (0, 5.0)], 8)
        p.ball(trim, .09, (0, 5.02, 0), seg=9, rings=6)
        v = []
        for i in range(6):
            t = i / 5
            for dz in (.012, -.012):
                v += [(.03 + .75 * t, 4.8 + .2 * (1 - t) + .01, math.sin(t * 5) * .09 * t + dz), (.03 + .75 * t, 4.8 - .2 * (1 - t) - .01, math.sin(t * 5) * .09 * t + dz)]
        f = []
        for i in range(5):
            q, w = i * 4, i * 4 + 4
            f += [[q, q + 1, w + 1, w], [q + 2, w + 2, w + 3, q + 3]]
        p.add(v, f, trim)
        return [p]


_tent("ip_tent_a", "blue", "white", "gold")
_tent("ip_tent_b", "violet_d", "violet_l", "gold")
_tent("ip_tent_c", "red_d", "cream", "gold")


@model("ip_medal")
def _():
    """A gold medal on a ribbon, to go round a neck .16 thick; the coin hangs toward +z."""
    p = Part("Medal", sharp=50)
    for c, r, y in (("red", .165, .0), ("white", .168, .018), ("blue", .165, .036)):
        p.ring(c, r, .014, (0, y, 0), (14, 0, 0), 18, 5)
    for s in (-1, 1):
        p.tube("red", [(s * .08, -.02, .15), (s * .03, -.1, .19)], .02, 6, 1, .5)
    p.disc("gold", .1, .03, (0, -.17, .19), (90, 0, 0), 18, .01)
    p.disc("gold_l", .075, .012, (0, -.17, .22), (90, 0, 0), 18, .004)
    _shoe(p, "gold_d", xf((0, -.17, .24)), .04, .012)
    return [p]


def _bib(name, text):
    G = {"1": [((0, .5), (0, -.5))], "4": [((.22, .5), (-.28, -.12), (.32, -.12)), ((.14, .1), (.14, -.5))],
         "2": [((-.26, .28), (-.1, .5), (.16, .48), (.26, .25), (.1, -.05), (-.28, -.5), (.3, -.5))]}
    @model(name)
    def _():
        """A paper number .34 wide, its face +z, a pin in each corner."""
        p = Part("Bib", sharp=50)
        p.plate("paper", [(-.17, -.13), (-.02, -.142), (.17, -.128), (.176, .02), (.17, .13), (.0, .122), (-.17, .134)], .012, bevel=.003)
        for i, ch in enumerate(text):
            for s in G[ch]:
                p.tube("black", [((i - (len(text) - 1) / 2) * .13 + x * .15, y * .16, .009) for x, y in s], .017, 5, 1, .5)
        for x, y in ((-.145, .105), (.145, .102), (-.145, -.105), (.145, -.103)):
            p.ball("steel", (.012, .012, .008), (x, y, .008), seg=6, rings=4)
        return [p]


_bib("ip_bib42", "42")


@model("ip_wrap")
def _():
    """Rope wound four times about a barrel of a chest (1 wide, 1 high, round z), knotted on top."""
    p = Part("Wrap", sharp=70)
    rng = random.Random(3)
    for k in range(4):
        pts = []
        for i in range(16):
            a = math.tau * i / 16
            pts.append((math.sin(a) * .5 * (1 + rng.uniform(-.02, .03)), math.cos(a) * .5 * (1 + rng.uniform(-.02, .03)), (k - 1.5) * .085 + .03 * math.sin(a + k)))
        p.tube("straw" if k % 2 else "straw_d", pts, .045, 7, 2, close=True)
    p.ball("straw", (.09, .07, .1), (.02, .55, 0), seg=9, rings=6)
    p.tube("straw", [(.0, .54, .02), (.12, .68, .08), (.22, .6, .14), (.26, .46, .1)], [.04, .038, .036, .03], 6, 3)
    p.tube("straw_d", [(.0, .54, -.02), (-.13, .66, -.06), (-.2, .56, -.12)], [.04, .038, .03], 6, 3)
    return [p]


@model("ip_splat")
def _():
    """A gob of mud where it hit, .4 across, flat side at z 0."""
    p = Part("Splat", sharp=60)
    for x, y, r in ((0, 0, .15), (.14, .05, .08), (-.13, .07, .09), (.05, -.15, .08), (-.09, -.12, .06), (.09, .16, .05), (.05, -.27, .035)):
        p.ball("tint_d" if r > .07 else "tint", (r, r, r * .45), (x, y, 0), seg=10, rings=6)
    p.ball("tint_l", (.03, .014, .01), (-.04, .06, .068), (0, 0, 20), 6, 4)
    return [p]


@model("cockatrice")
def _():
    """Fluttershy's (Stare Master/Gallery: a white hen's head with red eyes on a teal dragon's body, bat's wings with
    orange tips, yellow legs, a long tail with orange spikes). 1.55 to the comb, its face +z, the tail 2.3 behind it.
    Parts: Body, LegL, LegR, Head (turns at the neck), Lids (its eyes shut), WingL, WingR."""
    b = Part("Body", sharp=60)
    spine = [(0, .98, .13), (0, .82, .13), (0, .62, .07), (0, .48, -.12), (.03, .33, -.42), (.12, .17, -.78), (.3, .1, -1.12), (.34, .08, -1.46), (.14, .07, -1.74), (-.14, .08, -1.96), (-.24, .14, -2.2), (-.16, .27, -2.4)]
    b.tube("teal_d", spine, [.13, .17, .25, .26, .21, .16, .125, .1, .08, .06, .042, .016], 12, 3)
    # Its breast, plate under plate.
    for k in range(6):
        y = .86 - k * .085
        z = [.255, .285, .3, .285, .235, .15][k]
        b.lathe("teal_l", [(0, -1), (.8, -.6), (1, 0), (.7, .7), (0, 1)], 12, M=xf((0, y, z), (62 + k * 9, 0, 0), (.1 + .02 * min(k, 3), .034, .062)))
    for k, (x, y, z, t) in enumerate(((0, .75, -.21, -40), (.01, .6, -.35, -55), (.05, .43, -.58, -60), (.13, .31, -.85, -70), (.27, .23, -1.1, -75), (.35, .19, -1.4, -80), (.21, .155, -1.67, -80), (-.06, .15, -1.9, -80))):
        s = 1 - k * .07
        b.lathe("orange_d", [(.055 * s, 0), (.03 * s, .07 * s), (0, .15 * s)], 7, M=xf((x, y - .03, z), (t, 0, 0)))
    b.plate("orange_d", [(0, -.02), (.11, .06), (.05, .09), (.06, .2), (0, .13), (-.06, .2), (-.05, .09), (-.11, .06)], .03, (-.14, .29, -2.42), (-40, 0, 0), bevel=.01)
    out = [b]
    for s, n in ((1, "LegL"), (-1, "LegR")):
        g = Part(n, (s * .16, .42, 0), 60)
        g.ball("teal_d", (.12, .16, .15), (s * .17, .42, .0))
        g.tube("gold", [(s * .18, .33, .02), (s * .19, .2, -.03), (s * .18, .05, .03)], [.045, .036, .04], 7, 2)
        for a in (-32, 0, 32, 180):
            r = math.radians(a)
            L = .19 if a != 180 else .1
            g.tube("gold", [(s * .18, .05, .03), (s * .18 + math.sin(r) * L * .6, .06, .03 + math.cos(r) * L * .6), (s * .18 + math.sin(r) * L, .025, .03 + math.cos(r) * L)], [.036, .034, .026], 6, 2)
            g.lathe("gold_d", [(.024, 0), (0, .07)], 6, M=xf((s * .18 + math.sin(r) * L, .025, .03 + math.cos(r) * L), (100, a, 0)))
        out.append(g)
    h = Part("Head", (0, .95, .13), 60)
    h.lathe("white", [(.2, .86), (.215, .93), (.18, 1.05), (.165, 1.15), (.19, 1.25), (.18, 1.36), (.11, 1.44), (0, 1.465)], 18, (0, 0, .13))
    for k in range(13):
        a = math.tau * k / 13
        h.leaf("white", .2, .13, (math.sin(a) * .185, .94, .13 + math.cos(a) * .185), (168, math.degrees(a), 0), rows=4)
    for y, z, r, tip in ((1.45, .2, .075, 14), (1.52, .12, .09, -2), (1.49, .02, .08, -24), (1.41, -.05, .055, -48)):
        h.lathe("red", [(0, -.6), (.8, -.35), (1, .2), (.6, .8), (0, 1.05)], 10, M=xf((0, y, z), (tip, 0, 0), (r * .5, r * 1.35, r)))
    h.lathe("gold", [(0, -.02), (.085, 0), (.06, .09), (.03, .17), (0, .2)], 10, M=xf((0, 1.225, .28), (103, 0, 0), (1, 1, .75)))
    h.lathe("gold_d", [(0, -.02), (.065, 0), (.045, .07), (0, .12)], 10, M=xf((0, 1.172, .28), (100, 0, 0), (1, 1, .6)))
    for s in (-1, 1):
        h.ball("red", (.035, .07, .035), (s * .028, 1.1, .32), (0, 0, s * 8), 9, 6)
        h.ball("cream", (.066, .074, .036), (s * .088, 1.315, .288), (-6, s * 26, 0), 14, 8)
        h.ball("red", (.05, .056, .028), (s * .082, 1.31, .306), (-6, s * 26, 0), 12, 7)
        h.ball("black", (.02, .034, .016), (s * .078, 1.308, .328), (-6, s * 26, 0), 9, 6)
        h.ball("white", (.012, .014, .008), (s * .078 + .014, 1.33, .34), seg=7, rings=4)
        h.box("black", (.13, .03, .035), (s * .088, 1.385, .3), (-8, s * 24, s * 24), .01)
    out.append(h)
    l = Part("Lids", (0, .95, .13), 60)
    for s in (-1, 1):
        l.ball("cream", (.074, .08, .046), (s * .088, 1.315, .292), (-6, s * 26, 0), 14, 8)
        l.tube("black", [(s * .035, 1.31, .342), (s * .088, 1.285, .34), (s * .14, 1.305, .31)], .009, 5, 3)
    out.append(l)
    for s, n in ((1, "WingL"), (-1, "WingR")):
        w = Part(n, (s * .14, .74, -.04), 60)
        o = [(.0, .06), (.3, .42), (.52, .5), (.98, .42), (.86, .26), (.84, .1), (.66, .12), (.58, -.1), (.42, .0), (.3, -.18), (.16, -.04), (.02, -.14)]
        w.plate("teal", [(s * (x + .14), y + .74) for x, y in o], .024, (0, 0, -.04), bevel=.008)
        root = (s * .16, .74, -.04)
        el = (s * .66, 1.24, -.03)
        w.tube("teal_d", [root, (s * .4, 1.08, -.03), el, (s * 1.12, 1.16, -.03)], [.06, .05, .04, .018], 8, 2)
        for x, y in ((.84, .1), (.58, -.1), (.3, -.18)):
            w.tube("teal_d", [el, (s * (.14 + x) * .5 + el[0] * .5, .74 + y * .5 + .28, -.025), (s * (.14 + x), .74 + y, -.035)], [.03, .024, .012], 6, 2)
        for x, y, r in ((.98, .42, -70), (.84, .1, -120), (.58, -.1, -150), (.3, -.18, -165), (.52, .5, -10)):
            w.lathe("orange_d", [(.035, 0), (0, .11)], 7, M=xf((s * (.14 + x), .74 + y, -.035), (0, 0, s * r)))
        out.append(w)
    return out


# Starlight Glimmer (The Cutie Re-Mark/Gallery: a teal disc of light overhead with a white dial round a star; The Cutie
# Map/Gallery: two slate bars where a mark should be; Rock Solid Friendship/Gallery: a kite of three pale blue boxes in a
# row on dark sticks, four strings to one knot; the spool in her teal glow).

@model("sg_kite")
def _():
    """Three cloth cells in a row along x, 2.3 wide, open before and behind (+z the front), sticks at the corners, strings to a knot."""
    p = Part("Kite", sharp=40)
    for i in range(3):
        x = (i - 1) * .76
        for z0, z1, dy in ((-.34, -.08, 0), (.1, .36, 0)):
            # A cell: four bellied cloths, each with an inside and an outside of its own.
            for a, b, k in (((-.34, .26), (.34, .26), "sky"), ((-.34, -.26), (.34, -.26), "water_l"), ((-.34, -.26), (-.34, .26), "water_ll"), ((.34, -.26), (.34, .26), "blue")):
                n = 6
                out = [Vector((a[0] + (b[0] - a[0]) * t / n, a[1] + (b[1] - a[1]) * t / n, 0)) for t in range(n + 1)]
                nx, ny = (b[1] - a[1]), -(b[0] - a[0])
                L = math.hypot(nx, ny)
                nx, ny = nx / L, ny / L
                if nx * (a[0] + b[0]) + ny * (a[1] + b[1]) < 0:
                    nx, ny = -nx, -ny
                verts, faces = [], []
                for d in (.0, .014):
                    for z in (z0, z1):
                        for t, q in enumerate(out):
                            be = .035 * math.sin(math.pi * t / n) + d
                            verts.append((x + q.x + nx * be, q.y + ny * be, z))
                m = n + 1
                for t in range(n):
                    faces.append([t, t + 1, m + t + 1, m + t])
                    faces.append([2 * m + t, 3 * m + t, 3 * m + t + 1, 2 * m + t + 1])
                for e in (0, 1):
                    for t in range(n):
                        faces.append([e * m + t, 2 * m + e * m + t, 2 * m + e * m + t + 1, e * m + t + 1][::(1 if e == 0 else -1)])
                p.add(verts, faces, k)
            for z in (z0 + .012, z1 - .012):
                p.tube("violet_l", [Vector((x - .36, .275, z)), Vector((x + .36, .275, z))], .01, 5, 1)
        for sx in (-1, 1):
            for sy in (-1, 1):
                p.tube("wood_dd", [Vector((x + sx * .35, sy * .27, -.4)), Vector((x + sx * .35, sy * .27, .42))], .017, 6, 1)
        for z in (-.21, .23):
            p.tube("wood_dd", [Vector((x - .35, -.27, z)), Vector((x + .35, .27, z))], .011, 5, 1)
            p.tube("wood_dd", [Vector((x + .35, -.27, z)), Vector((x - .35, .27, z))], .011, 5, 1)
    for x, z in ((-1.1, .3), (1.1, .3), (-.4, -.3), (.4, -.3)):
        p.tube("white", [Vector((x, -.27, z)), Vector((0, -1.05, .1))], .008, 4, 1)
    p.ball("violet", (.035, .035, .035), (0, -1.05, .1), seg=8, rings=5)
    return [p]


@model("sg_spool")
def _():
    p = Part("Spool")
    for x in (-.1, .1):
        p.disc("wood_d", .13, .035, (x, 0, 0), (0, 0, 90), 16, .01)
    p.lathe("white", [(.075, -.09), (.1, -.05), (.105, 0), (.1, .05), (.075, .09)], 14, rot=(0, 0, 90), wave=.004, waves=9)
    p.tube("wood_dd", [Vector((-.19, 0, 0)), Vector((.19, 0, 0))], .025, 7, 1)
    return [p]


@model("sg_equal")
def _():
    """Her mark for everypony: two bars, slate, leaning, .9 wide, standing at y 0 .. .72, a pale edge behind them."""
    p = Part("Equal")
    for y in (.18, .54):
        out = [(-.45, -.1), (.35, -.1), (.45, .1), (-.35, .1)]
        p.plate("white", [(a * 1.12, b * 1.42) for a, b in out], .07, (0, y, -.03), (0, 0, 9), .02)
        p.plate("stone_dd", out, .13, (0, y, 0), (0, 0, 9), .025)
        p.plate("stone_d", [(a * .84, b * .56) for a, b in out], .02, (0, y, .07), (0, 0, 9), .006)
    return [p]


@model("sg_dial")
def _():
    """The dial of the time spell, 2 m from the middle to the edge, lying flat, seen from below: a star, a ring of blocks, thin rings."""
    p = Part("Dial")
    star = []
    for k in range(10):
        a = math.tau * k / 10
        r = .74 if k % 2 == 0 else .3
        star.append((math.sin(a) * r, math.cos(a) * r))
    p.disc("tint_d", 1.98, .02, (0, .06, 0), seg=48, bevel=.004)
    p.plate("tint_l", star, .05, rot=(90, 0, 0), bevel=.012)
    for R, r in ((.92, .03), (1.42, .03), (1.98, .022)):
        p.ring("tint_l", R, r, seg=48, rs=6, squash=.7)
    for k in range(24):
        a = math.tau * k / 24
        p.box("tint" if k % 2 else "tint_l", (.15, .045, .3), (math.sin(a) * 1.17, 0, math.cos(a) * 1.17), (0, math.degrees(a), 0), .012)
    for k in range(12):
        a = math.tau * k / 12
        p.box("tint_l", (.045, .04, .26 if k % 3 == 0 else .14), (math.sin(a) * 1.7, 0, math.cos(a) * 1.7), (0, math.degrees(a), 0), .008)
    return [p]
