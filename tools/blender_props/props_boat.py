"""The boat trip (game/world/beach_boat.gd). Run by build_game_props.py, in its namespace.

"P.P.O.V. (Pony Point of View)" (mlp.fandom.com gallery, pictures 110 to 149, 270 to 309, 430 to 469 and 520 to 609, looked at
2026-12-29): the little boat of the end of it is wine red with a gold rail and a gold curl at its bow, one mast, one cream sail;
the tea is on a stand of three plates; the pinata is a lime green fish with an orange eye on a string from the boom; Applejack
wears a red knitted cap, Rarity a white captain's cap with a black peak and gold on it; the chest is wood and iron, heaped with
gold. The tri-horned bunyip: dark wine red, a neck like a swan's, the nose of a moose, three tall horns the color of old roses,
frills for ears, two small tusks, and very kind eyes.
"""


def _hull(u):
    """Half width, keel, rail at u (0 stern, 1 bow)."""
    a = max(0.0, (u - .40) / .60)
    w = 1.36 * (1 - a ** 2.5) * (.74 + .26 * math.sin(math.pi * .5 * min(1.0, u / .4))) + .03
    keel = -.62 + .75 * max(0.0, (u - .72) / .28) ** 2
    rail = .92 + .30 * (2 * u - .8) ** 2 + .18 * u
    return w, keel, rail


@model("bt_boat")
def _():
    """A little sailing boat, 6.6 long, 2.7 wide, its bow to +z, y 0 its waterline, its boards at y .36. Parts: Boat; Sail (the boom
    and what hangs on it, about the mast at z 1.0, y 2.5: over their heads); Tiller (about z -2.7)."""
    p = Part("Boat", sharp=44)
    n, rows = 16, 7
    out, inn = [], []
    for i in range(n + 1):
        u = i / n
        w, keel, rail = _hull(u)
        z = -3.1 + 6.4 * u
        for k in range(rows + 1):
            t = k / rows * math.pi * .5
            x, y = w * math.sin(t) ** .75, keel + (rail - keel) * (1 - math.cos(t)) ** .8
            out.append((x, y, z + .35 * u ** 3 * (y - keel)))
            inn.append((max(0.0, x - .09), y + (.07 if k < rows else 0.0), z + .35 * u ** 3 * (y - keel) - (.05 if u > .9 else 0)))
    R = rows + 1
    for s in (-1, 1):
        F, K, G, H = [], [], [], []
        for i in range(n):
            for k in range(rows):
                a, b, c, d = i * R + k, i * R + k + 1, (i + 1) * R + k + 1, (i + 1) * R + k
                F.append([a, b, c, d] if s > 0 else [a, d, c, b])
                K.append(["maroon_d", "maroon_d", "maroon_d", "maroon", "maroon", "maroon", "gold_d"][k])
                G.append([a, d, c, b] if s > 0 else [a, b, c, d])
                H.append("wood_d" if k % 2 else "wood")
        p.add([(x * s, y, z) for x, y, z in out], F, K)
        p.add([(x * s, y, z) for x, y, z in inn], G, H)
        rail = [(out[i * R + rows][0] * s, out[i * R + rows][1] + .02, out[i * R + rows][2]) for i in range(0, n + 1, 2)]
        p.tube("gold", rail, .075, 6, 2)
        # The curl at the bow.
    top = out[n * R + rows]
    p.tube("gold", [(0, top[1] - .45, top[2] - .12), (0, top[1] + .02, top[2] + .05), (0, top[1] + .32, top[2] + .22), (0, top[1] + .44, top[2] + .02), (0, top[1] + .27, top[2] - .05), (0, top[1] + .24, top[2] + .08)], [.10, .11, .09, .07, .05, .03], 7, 4)
    # The stern's own board.
    w, keel, rail = _hull(0)
    M = []
    for k in range(R):
        M.append((out[k][0], out[k][1]))
    ring = M[::-1] + [(-x, y) for x, y in M[1:]]
    p.plate("maroon", ring, .12, (0, 0, -3.1), (0, 0, 0), .02)
    p.beam("gold", (-w - .03, rail + .02, -3.1), (w + .03, rail + .02, -3.1), .14, .14)
    p.plate("gold", star_pts(.30, .13), .05, (0, .55, -3.18), (0, 180, 0), .01)
    # Boards to stand on, three benches.
    for i in range(9):
        x = -1.0 + .25 * i
        if abs(x) > .9:
            continue
        z1 = 2.15 - 1.6 * abs(x) ** 1.3
        p.box(["wood_l", "wood", "wood_l", "plank"][i % 4], (.235, .07, z1 + 2.95), (x, .33, (z1 - 2.95) * .5), (0, 0, 0), .015)
    for z, w in ((-2.55, 1.9), (1.75, 1.5)):
        p.box("wood_d", (w, .10, .42), (0, .72, z), (0, 0, 0), .03)
    # The mast, its rope, a flag.
    p.tube("wood_d", [(0, .2, 1.0), (0, 3.2, .98), (0, 6.1, .92)], [.13, .11, .07], 9, 2)
    p.ball("gold", .12, (0, 6.16, .92), seg=9, rings=6)
    p.ring("cream", .14, .035, (0, 1.05, 1.0), (0, 0, 0), 12, 5)
    p.ring("cream", .14, .035, (0, 1.13, 1.0), (4, 0, 0), 12, 5)
    p.tube("cream", [(0, 5.9, .95), (0, 1.55, 3.45)], .022, 5, 1)
    for s in (-1, 1):
        p.tube("cream", [(0, 5.4, .95), (s * 1.28, 1.05, .2)], .022, 5, 1)
    p.plate("red", [(0, .16), (0, -.16), (-.62, .02)], .03, (-.05, 5.92, .9), (0, 0, 0), .005)
    q = Part("Sail", pivot=(0, 2.5, 1.0), sharp=60)
    q.tube("wood_d", [(0, 2.5, .95), (0, 2.6, -2.2)], (.075, .055), 8, 1)
    # Cream cloth with a belly, thick enough to be seen from both sides, its hem gold.
    m, l = 8, 8
    V, F, K = [], [], []
    for side in (0, 1):
        for i in range(m + 1):
            v = i / m
            for k in range(l + 1):
                h = k / l
                long = 3.0 * (1 - v) + .12
                z = .88 - long * h
                belly = .55 * math.sin(math.pi * h ** .8) * math.sin(math.pi * min(1, v + .12)) ** .8
                V.append((belly + (.03 if side else -.03), 2.67 + 3.1 * v + .10 * h, z))
    W = (m + 1) * (l + 1)
    for side in (0, 1):
        for i in range(m):
            for k in range(l):
                a = side * W + i * (l + 1) + k
                f = [a, a + 1, a + l + 2, a + l + 1]
                F.append(f if side else f[::-1])
                K.append("gold" if i == 0 else ("cream" if (i // 2) % 2 else "paper"))
    q.add(V, F, K)
    # An apple on it, as on the big one.
    for s in (-1, 1):
        q.ball("red", (.03, .34, .34), (.50 + s * .055, 3.62, -.30), (0, 0, 0), 14, 8)
        q.ball("leaf", (.02, .09, .17), (.44 + s * .055, 4.04, -.40), (28, 0, 0), 8, 5)
    r = Part("Tiller", pivot=(0, 1.1, -3.05), sharp=50)
    r.tube("wood_l", [(0, 1.18, -3.3), (0, 1.22, -2.9), (0, 1.34, -2.0)], (.07, .05), 8, 2)
    r.ball("gold", .075, (0, 1.35, -1.97), seg=9, rings=6)
    r.box("maroon_d", (.09, 1.5, .5), (0, .45, -3.45), (0, 0, 0), .03)
    return [p, q, r]


@model("bt_bunyip")
def _():
    """The tri-horned bunyip, as much of him as is ever out of the water: 5 high, y 0 the waterline, his face to +z. Parts: Neck, Jaw
    (about y 3.62 z .95)."""
    p = Part("Neck", sharp=60)
    p.tube("maroon_d", [(0, -2.6, -1.6), (0, -.8, -1.5), (0, .8, -.95), (0, 2.2, -.75), (0, 3.4, -.45), (0, 4.15, .15)], [1.0, .95, .74, .56, .5, .56], 14, 4)
    # Paler down the front of it, in rings.
    for i in range(9):
        t = i / 8
        y = -.2 + 3.2 * t
        z = [-.42, -.24, -.14, -.12, -.14, -.12, -.08, -.02, .05][i]
        p.ball("rose", (.36 - .10 * t, .15, .12), (0, y, z), (-8, 0, 0), 12, 6)
    # The head: a moose's.
    p.ball("maroon_d", (.60, .56, .66), (0, 4.15, .28), (0, 0, 0), 18, 11)
    p.tube("maroon_d", [(0, 4.2, .5), (0, 4.02, 1.05), (0, 3.86, 1.55), (0, 3.76, 1.95)], [.50, .44, .47, .42], 14, 3)
    p.ball("mahog_d", (.46, .34, .34), (0, 3.86, 2.02), (14, 0, 0), 16, 9)
    for s in (-1, 1):
        p.ball("black", (.09, .07, .06), (s * .20, 3.96, 2.30), (0, s * 20, 0), 9, 6)
        # Very kind eyes, half shut.
        p.ball("white", (.17, .22, .12), (s * .44, 4.36, .72), (0, s * 38, 0), 14, 9)
        p.ball("black", (.085, .13, .06), (s * .49, 4.33, .81), (0, s * 38, 0), 12, 8)
        p.ball("white", (.03, .04, .03), (s * .50, 4.40, .87), (0, s * 38, 0), 7, 5)
        p.ball("maroon", (.20, .13, .15), (s * .43, 4.51, .70), (-14, s * 38, s * -16), 12, 7)
        # Frills for ears.
        p.plate("rose", [(0, -.16), (.42, -.42), (.36, -.12), (.86, -.18), (.58, .10), (.98, .28), (.44, .28), (0, .22)], .07, (s * .50, 4.25, .02), (0, 24 if s > 0 else 156, 0), .02)
        # Tusks.
        p.tube("white", [(s * .27, 3.60, 1.62), (s * .29, 3.42, 1.66), (s * .27, 3.24, 1.75)], (.075, .015), 7, 2)
    for x, h, b in ((-.34, .95, -.24), (0, 1.35, 0), (.34, .95, .24)):
        p.tube("rose", [(x, 4.55, .18), (x + b * .6, 4.55 + h * .55, .06), (x + b * .7, 4.55 + h, .30)], [.15, .11, .025], 9, 4)
        for k in range(3):
            t = .16 + .2 * k
            p.ring("brick", .145 - .035 * k, .022, (x + b * .6 * min(1, t * 1.8), 4.55 + h * t, .18 - .12 * min(1, t * 1.8)), (0, 0, 0), 10, 4)
    # A crest down the back of him.
    for i in range(6):
        t = i / 5
        y = 3.9 - 3.6 * t
        z = [-.25, -.68, -1.08, -1.28, -1.45, -1.78][i]
        p.plate("rose", [(-.10, -.26), (.0, .26), (.62, .30 + .1 * t)], .08, (0, y, z), (0, 90, 0), .02)
    j = Part("Jaw", pivot=(0, 3.62, .85), sharp=60)
    j.tube("maroon", [(0, 3.66, .7), (0, 3.52, 1.2), (0, 3.48, 1.78)], [.30, .32, .24], 12, 3, .6)
    j.ball("pink_d", (.20, .06, .42), (0, 3.66, 1.40), (8, 0, 0), 12, 6)
    return [p, j]


@model("bt_hump")
def _():
    """One coil of him going over: 5.4 from water to water along z, 1.9 high, y 0 the waterline. Frills along its top."""
    p = Part("Hump", sharp=60)
    pts = [(0, -1.2, -3.0), (0, .2, -2.25), (0, 1.15, -1.1), (0, 1.35, 0), (0, 1.15, 1.1), (0, .2, 2.25), (0, -1.2, 3.0)]
    p.tube("maroon_d", pts, [.5, .62, .70, .74, .70, .62, .5], 14, 4)
    for i in range(7):
        a = -1.15 + 2.3 * i / 6
        y, z = 1.95 * math.cos(a * .92) + .02, 2.15 * math.sin(a)
        p.plate("rose", [(-.28, -.1), (.28, -.1), (.12, .42), (-.05, .50)], .08, (0, y, z), (0, 90, 0), .02)
    for s in (-1, 1):
        for i in range(5):
            a = -1.0 + 2.0 * i / 4
            p.ball("maroon", (.10, .20, .24), (s * .64, 1.28 * math.cos(a), 1.95 * math.sin(a)), (0, 0, 0), 9, 6)
    return [p]


@model("bt_fish")
def _():
    """The pinata: a lime green paper fish 1.5 long, his nose to +x, an orange eye, on a string 1.0 long. Origin where it is tied."""
    p = Part("Fish", sharp=50)
    p.tube("cream", [(0, 0, 0), (0, -.72, 0)], .02, 5, 1)
    Y = -1.12
    p.ball("lime_y" if "lime_y" in PAL else "leaf_l", (.62, .42, .26), (0, Y, 0), (0, 0, 0), 18, 10)
    # Fringes, one row over the next.
    for k in range(6):
        x = .34 - .17 * k
        r = math.sqrt(max(.02, 1 - (x / .66) ** 2))
        p.lathe("olive" if k % 2 else "leaf_l", [(.44 * r, 0), (.50 * r + .02, -.07), (.40 * r, -.05)], 18, M=xf((x, Y, 0), (0, 0, -90), (.62, 1, 1.0)))
    for s, h in ((1, .30), (-1, .24)):
        p.plate("leaf_l", [(-.20, 0), (.22, 0), (.02, h), (-.12, h * .7), (-.24, h * 1.05)], .06, (-.02, Y + s * .36, 0), (0 if s > 0 else 180, 0, 0), .015)
    p.plate("leaf_l", [(0, -.09), (0, .09), (-.42, .38), (-.30, .06), (-.44, -.34)], .07, (-.52, Y, 0), (0, 0, 0), .015)
    for s in (-1, 1):
        p.ball("orange", (.13, .13, .05), (.36, Y + .10, s * .20), (0, s * 18, 0), 14, 8)
        p.ball("black", (.055, .055, .03), (.38, Y + .10, s * .245), (0, s * 18, 0), 10, 6)
    p.ball("pink_d", (.06, .09, .11), (.61, Y - .03, 0), (0, 0, 0), 10, 6)
    return [p]


def _sandwich(p, at, turn=0.0, s=1.0):
    M = xf(at, (0, turn, 0), (s, s, s))
    tri = [(-.26, -.17), (.26, -.17), (-.26, .24)]
    flat = xf((0, 0, 0), (-90, 0, 0))
    p.plate("white", tri, .07, M=M @ xf((0, .035, 0)) @ flat, bevel=.015)
    for x, z in ((-.13, -.02), (.06, .10), (-.14, .10)):
        p.disc("leaf_l", .105, .03, seg=12, bevel=.008, M=M @ xf((x, .07, z)))
        p.disc("mint", .075, .034, seg=12, bevel=.008, M=M @ xf((x, .07, z)))
    p.plate("white", tri, .07, M=M @ xf((0, .135, 0), (3, 0, 0)) @ flat, bevel=.015)


@model("bt_sandwich")
def _():
    """One cucumber sandwich, .55 long, the crusts cut off. Origin its foot."""
    p = Part("Sandwich", sharp=45)
    _sandwich(p, (0, 0, 0))
    return [p]


@model("bt_tea")
def _():
    """A stand of three plates: sandwiches below, more of them, cupcakes on top. 1.25 high, y 0 its foot."""
    p = Part("Tea", sharp=45)
    p.lathe("gold", [(0, 0), (.20, 0), (.18, .04), (.04, .07), (.035, 1.15), (0, 1.16)], 12)
    p.ring("gold", .08, .02, (0, 1.25, 0), (90, 0, 0), 12, 5)
    for y, r in ((.12, .58), (.50, .44), (.86, .31)):
        p.lathe("white", [(0, y), (r - .06, y), (r, y + .05), (r - .03, y + .06), (r - .08, y + .025), (0, y + .025)], 22)
        p.ring("sky", r - .01, .013, (0, y + .055, 0), (0, 0, 0), 22, 4)
    for k in range(5):
        a = math.tau * k / 5
        _sandwich(p, (math.sin(a) * .34, .145, math.cos(a) * .34), math.degrees(a), .72)
    for k in range(4):
        a = math.tau * k / 4 + .4
        _sandwich(p, (math.sin(a) * .24, .525, math.cos(a) * .24), math.degrees(a), .60)
    for k in range(3):
        a = math.tau * k / 3
        x, z = math.sin(a) * .16, math.cos(a) * .16
        p.lathe("violet_l", [(.06, .885), (.085, .97), (0, .97)], 10, (x, 0, z))
        p.ball("pink_l", (.095, .07, .095), (x, .985, z), seg=10, rings=6)
        p.ball("cherry", .03, (x, 1.06, z), seg=7, rings=5)
    return [p]


@model("bt_chest")
def _():
    """A sea chest that did not quite shut: wood, iron bands, gold heaped in it, weed over a corner. 1.3 wide, y 0 its foot, front +z."""
    p = Part("Chest", sharp=40)
    for k in range(4):
        p.box(["bark", "wood_d"][k % 2], (1.26, .155, .84), (0, .08 + .155 * k, 0), (0, 0, 0), .02)
    for x in (-.5, 0, .5):
        p.box("iron", (.11, .66, .89), (x, .32, 0), (0, 0, 0), .02)
    # The gold.
    p.ball("gold", (.56, .22, .36), (0, .64, .02), seg=16, rings=7)
    rng = random.Random(6)
    for k in range(20):
        a, r = rng.uniform(0, math.tau), rng.uniform(.05, .95)
        x, z = math.sin(a) * r * .5, math.cos(a) * r * .32
        p.disc("gold_l" if k % 3 else "gold_d", .085, .025, (x, .64 + .20 * math.sqrt(max(0, 1 - r * r)), z), (rng.uniform(-35, 35), 0, rng.uniform(-35, 35)), 10, .006)
    for x, c in ((-.28, "teal"), (.22, "red"), (.05, "violet")):
        p.rock(c, (.16, .16, .16), (x, .86, .10), (20, 40, 10), 5, 10, flat=True)
    # The lid, up on its hinge.
    L = xf((0, .66, -.42), (-52, 0, 0))
    lid = []
    for k in range(7):
        a = math.pi * k / 6
        lid.append((.42 - .42 * math.cos(a), .30 * math.sin(a)))
    for k in range(6):
        a, b = Vector((0, lid[k][1], lid[k][0])), Vector((0, lid[k + 1][1], lid[k + 1][0]))
        mid = (a + b) * .5
        t = math.degrees(math.atan2(-(b.y - a.y), b.z - a.z))
        p.box(["wood_d", "bark"][k % 2], (1.26, .06, (b - a).length + .02), rot=(0, 0, 0), at=(0, 0, 0), bevel=.012) if False else None
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * 1.26, v.co.y * .06, v.co.z * ((b - a).length + .03)))
        p.add_bm(bm, ["wood_d", "bark"][k % 2], L @ xf(tuple(mid), (t, 0, 0)))
        for x in (-.5, 0, .5):
            bm = bmesh.new()
            bmesh.ops.create_cube(bm, size=1.0)
            for v in bm.verts:
                v.co = Vector((v.co.x * .11, v.co.y * .09, v.co.z * ((b - a).length + .04)))
            p.add_bm(bm, "iron", L @ xf((x, mid.y, mid.z), (t, 0, 0)))
    p.box("gold", (.20, .22, .06), (0, .50, .45), (0, 0, 0), .02)
    p.tube("pine", [(-.62, .02, .30), (-.66, .40, .38), (-.50, .68, .42), (-.30, .74, .30)], (.07, .03), 6, 3, .4)
    return [p]


@model("bt_ring")
def _():
    """What keeps her up: an orange and white ring, 1.7 across, lying on the water (y 0)."""
    p = Part("Ring", sharp=60)
    n = 24
    for i in range(8):
        a0, a1 = math.tau * i / 8, math.tau * (i + 1) / 8
        P = [(math.sin(a0 + (a1 - a0) * k / 4) * .68, .06, math.cos(a0 + (a1 - a0) * k / 4) * .68) for k in range(5)]
        p.tube("orange" if i % 2 else "white", P, .185, 10, 1)
    p.tube("cream", [(math.sin(math.tau * k / n) * .87, .10 + .05 * math.cos(math.tau * k / 6), math.cos(math.tau * k / n) * .87) for k in range(n)], .02, 5, 1, close=True)
    return [p]


@model("bt_knit")
def _():
    """Applejack's red knitted cap, worn as ap_hat is: a fold round the brow, a bobble. Front -z."""
    p = Part("Hat", sharp=60)
    p.lathe("red", [(.30, .08), (.31, .16), (.29, .30), (.21, .43), (.09, .50), (0, .51)], 20)
    p.lathe("red_d", [(.29, -.02), (.345, .0), (.35, .12), (.30, .14)], 20)
    for k in range(20):
        a = math.tau * k / 20
        p.beam("red", (math.sin(a) * .342, .01, math.cos(a) * .342), (math.sin(a) * .346, .115, math.cos(a) * .346), .045, .03, .01)
    p.ball("red_d", .085, (0, .55, 0), seg=11, rings=7)
    return [p]


@model("bt_captain")
def _():
    """A captain's white cap, worn as ap_hat is: a wide soft crown, a dark band, a black peak, gold on the front. Front -z."""
    p = Part("Hat", sharp=50)
    p.lathe("night_d", [(.27, -.01), (.285, .0), (.29, .13), (.27, .14)], 22)
    p.lathe("white", [(.285, .12), (.42, .27), (.43, .32), (.36, .36), (0, .33)], 24)
    p.lathe("gold", [(.292, .105), (.302, .115), (.302, .14), (.292, .15)], 22)
    v, f = [], []
    m = 9
    for i in range(m):
        a = -1.05 + 2.1 * i / (m - 1)
        k = math.cos(a * 1.35)
        for r, y in ((.27, .035), (.27 + .20 * max(0, k), -.03), (.27 + .19 * max(0, k), -.055), (.27, .0)):
            v.append((math.sin(a) * r, y, -math.cos(a) * r))
    for i in range(m - 1):
        for k in range(4):
            a, b = i * 4 + k, i * 4 + (k + 1) % 4
            f.append([a, a + 4, b + 4, b])
    p.add(v, f, "black")
    p.plate("gold", star_pts(.10, .045), .03, (0, .235, -.405), (30, 180, 0), .006)
    return [p]
