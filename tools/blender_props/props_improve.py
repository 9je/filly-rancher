"""The Steward's improvements (game/world/improve*.gd; docs/IMPROVEMENTS.md). Run by build_game_props.py, in
its namespace.

A building that comes down is a model of many parts, every part's origin in its own middle: the game takes the
ones the ball meets, and the ones nothing holds up any more. A part whose name ends in _n3 wants three others
under it."""


def _sunny(p, r, z0=0.0, mood=1, M=None, ground="sun"):
    """A smiling face on a ball of radius r, on its +z side. mood 1 smiles, 0 is polite, -1 is a little sad."""
    def on(x, y, up):
        x, y = x * r, y * r
        return Vector((x, y, math.sqrt(max(0, (r + up) ** 2 - x * x - y * y)) + z0))

    def q(v):
        return M @ v if M is not None else v
    for s in (-1, 1):
        c = on(s * .3, .2, .0)
        p.ball("wood_dd", (r * .085, r * .15, r * .06), q(c), (-14, s * 17, 0), 10, 7)
        p.ball("white", (r * .03, r * .045, r * .03), q(on(s * .3 + .035, .27, .05 * r)), seg=6, rings=4)
        p.ball("pink", (r * .13, r * .09, r * .03), q(on(s * .56, -.08, -.005 * r)), (5, s * 34, 0), 10, 6)
    pts = []
    for k in range(9):
        u = k / 4 - 1
        pts.append(q(on(u * .42, {1: -.42 + .2 * u * u, 0: -.32 + .03 * u * u, -1: -.24 - .13 * u * u}[mood], .012 * r)))
    p.tube("wood_dd", pts, [r * .02] + [r * .042] * 7 + [r * .02], 6, 2)


@model("imp_ball")
def _():
    """The wrecking ball: the smiling sun, 1.05 in the round, on an iron collar. Origin at its middle, face +z."""
    p = Part("Ball", sharp=50)
    p.ball("sun", 1.05, seg=26, rings=16)
    for k in range(13):
        a = math.tau * k / 13 + .24
        if abs(math.sin(a)) < .2 and math.cos(a) > 0:
            continue
        d = Vector((math.sin(a), math.cos(a), 0))
        p.lathe("sun_d", [(.24, 0), (.17, .16), (0, .46)], 8, M=aim(d * 1.0, d * 2.0))
    _sunny(p, 1.05)
    p.lathe("gun_d", [(.34, .96), (.36, 1.02), (.3, 1.14), (.12, 1.2), (.12, 1.3), (0, 1.32)], 14)
    p.ring("gun", .15, .045, (0, 1.4, 0), (90, 0, 0), 14, 6)
    # It has done this before.
    for x, y in ((-.62, .42), (.5, -.62), (.12, .8)):
        z = math.sqrt(max(0, 1.05 ** 2 - x * x - y * y))
        p.ball("sun_d", (.11, .08, .02), (x, y, z), (-y * 50, x * 60, 20), 8, 5)
    return [p]


@model("imp_link")
def _():
    """One link of its chain, .5 long, along y."""
    p = Part("Link", sharp=60)
    p.tube("gun", [(.09, -.17, 0), (.09, .17, 0), (0, .26, 0), (-.09, .17, 0), (-.09, -.17, 0), (0, -.26, 0)], .042, 6, 3, close=True)
    return [p]


@model("imp_crane")
def _():
    """The crane: tracks 3.6 long under a round cab, its boom up to (6.6, 10.6), toward +x. Foot at the origin."""
    p = Part("Crane", sharp=38)
    for s in (-1, 1):
        o = []
        for k in range(9):
            a = math.radians(90 + 180 * k / 8)
            o.append((-1.45 + math.cos(a) * .48, .5 + math.sin(a) * .48))
        for k in range(9):
            a = math.radians(-90 + 180 * k / 8)
            o.append((1.45 + math.cos(a) * .48, .5 + math.sin(a) * .48))
        p.plate("rubber", o, .52, (0, 0, s * 1.05), bevel=.05)
        for k in range(-3, 4):
            for y in (.03, .97):
                p.box("rubber_l", (.2, .09, .56), (k * .42, y, s * 1.05), bevel=.02)
        for x in (-1.4, -.47, .47, 1.4):
            p.disc("gold", .3 if abs(x) > 1 else .2, .06, (x, .5 if abs(x) > 1 else .34, s * 1.31), (90 * s, 0, 0), 14)
            p.disc("red", .11, .1, (x, .5 if abs(x) > 1 else .34, s * 1.31), (90 * s, 0, 0), 10)
    p.box("gun_d", (2.4, .3, 1.8), (0, 1.0, 0), bevel=.05)
    p.disc("gun", .95, .2, (0, 1.14, 0), seg=20)
    # The house: candy stripes and a thatched hat, like everything of hers.
    p.box("cream", (2.5, 1.5, 2.0), (-.35, 2.1, 0), bevel=.12, seg=2)
    for k in range(5):
        p.box("red" if k % 2 == 0 else "cream", (.5, .34, 2.06), (-1.35 + .5 * k, 1.62, 0), bevel=.03)
    p.box("pink", (1.1, .8, .06), (.2, 2.42, 1.0), bevel=.02)
    p.box("sky", (.94, .64, .08), (.2, 2.42, 1.0), bevel=.02)
    p.beam("pink", (.2, 2.1, 1.04), (.2, 2.74, 1.04), .05)
    p.box("sky", (.06, .7, 1.3), (.91, 2.4, 0), bevel=.02)
    p.plate("red", heart_pts(.55), .08, (-.95, 2.4, 1.02), bevel=.02)
    p.lathe("straw", [(1.75, 2.74), (1.72, 2.92), (1.2, 3.3), (.5, 3.62), (.0, 3.7)], 18, M=xf((-.35, 0, 0), scale=(1, 1, .82)))
    p.lathe("gold_d", [(1.62, 2.72), (1.77, 2.76), (1.75, 2.86), (1.6, 2.84)], 18, M=xf((-.35, 0, 0), scale=(1, 1, .82)))
    p.box("gun_d", (.7, 1.1, 1.7), (-1.85, 1.8, 0), bevel=.1)
    p.lathe("gun", [(.09, 0), (.09, .9), (.15, .92), (.15, 1.02), (.0, 1.02)], 10, (-1.5, 3.0, -.5))
    # The boom: two rails each side, and laces between.
    a, b = Vector((.7, 1.7, 0)), Vector((6.4, 10.3, 0))
    n = Vector((-(b - a).y, (b - a).x, 0)).normalized()
    m = 9
    rail = lambda t, up, s: a + (b - a) * t + n * (up * (.42 * (1 - abs(t - .4) * .9))) + Vector((0, 0, s * (.4 - .22 * t)))
    for up in (-1, 1):
        for s in (-1, 1):
            p.tube("gold", [rail(t / 4, up, s) for t in range(5)], .075, 7, 2)
    for k in range(m):
        t0, t1 = k / m, (k + 1) / m
        for s in (-1, 1):
            p.beam("red" if k % 2 else "cream", rail(t0, -1, s), rail(t1, 1, s), .07)
        p.beam("cream" if k % 2 else "red", rail(t1, 1, -1), rail(t1, 1, 1), .06)
        p.beam("cream", rail(t1, -1, -1), rail(t1, -1, 1), .06)
    p.disc("gun_d", .42, .3, (6.45, 10.35, -.15), (90, 0, 0), 18)
    p.ring("gold", .42, .07, (6.45, 10.35, 0), (90, 0, 0), 20, 6)
    p.tube("gun_d", [(-1.6, 3.0, 0), (2.4, 8.6, 0), (6.45, 10.75, 0)], .035, 5, 3)
    # Bunting, and a lamp at the very top.
    for k in range(8):
        t = (k + .5) / 8
        q = Vector((-1.6 + 8 * t, 3.0 + 7.7 * t + 1.35 * math.sin(math.pi * t), 0))
        p.plate(("pink", "sky", "sun", "teal")[k % 4], [(-.17, 0), (.17, 0), (0, -.36)], .03, q, bevel=.004)
    p.ball("lamp_red", .13, (6.45, 11.0, 0), seg=10, rings=6)
    return [p]


# --- buildings in pieces -------------------------------------------------------------------------------------

class _Bits:
    """Each piece is a Part whose pivot is its own middle."""

    def __init__(self):
        self.parts = []

    def piece(self, build, need=0):
        q = Part("t", sharp=36)
        build(q)
        lo = [min(v[i] for v in q.v) for i in range(3)]
        hi = [max(v[i] for v in q.v) for i in range(3)]
        q.name = "B%02d%s" % (len(self.parts), "_n%d" % need if need else "")
        q.pivot = Vector([(lo[i] + hi[i]) / 2 for i in range(3)])
        self.parts.append(q)
        return q


def _boards(q, M, w, h, keys, rng, d=.09, n=None, jag=.05):
    """Upright boards, w by h, its foot in the middle of the origin, facing +z."""
    n = n or max(2, round(w / .3))
    for i in range(n):
        bw = w / n
        x = -w / 2 + bw * (i + .5)
        a, b = rng.uniform(0, jag), rng.uniform(0, jag)
        q.box(keys[i % len(keys)], (bw - .012, h - a - b, d), M @ Vector((x, (h + a - b) / 2, rng.uniform(-.01, .01))),
              [math.degrees(e) for e in M.to_euler("XYZ")], bevel=.012)


def _shed(bits, W, D, H, PK, keys, trim, roof, rng, cols=4):
    """A gabled shed with its ridge along x."""
    r2 = H / 2
    for side in (1, -1):
        for c in range(cols):
            x = -W / 2 + W / cols * (c + .5)
            M = xf((x, 0, side * D / 2), (0, 0 if side > 0 else 180, 0))
            if side > 0 and c == 1:
                def door(q, M=M):
                    w = W / cols
                    _boards(q, M, w - .06, H - .25, ("cream", "white"), rng, .1, 4, .01)
                    for y in (.3, H - .55):
                        q.box(trim, (w - .06, .14, .14), M @ Vector((0, y, .03)), bevel=.02)
                    q.beam(trim, M @ Vector((-w / 2 + .1, .35, .05)), M @ Vector((w / 2 - .1, H - .6, .05)), .12, .1)
                    q.ball("iron_d", .06, M @ Vector((w / 2 - .16, 1.05, .13)), seg=8, rings=5)
                    q.box(trim, (w, .24, .14), M @ Vector((0, H - .13, 0)), bevel=.02)
                bits.piece(door)
                continue
            for r in (0, 1):
                def wall(q, M=M, r=r, c=c, side=side):
                    w = W / cols
                    _boards(q, M @ xf((0, r * r2, 0)), w - .01, r2 - .01, keys, rng)
                    if r == 1 and side > 0 and c == cols - 1:
                        q.box(trim, (.8, .74, .12), M @ Vector((0, r2 + .5, .04)), bevel=.02)
                        q.box("night_l", (.62, .56, .14), M @ Vector((0, r2 + .5, .04)), bevel=.01)
                        q.box(trim, (.06, .6, .17), M @ Vector((0, r2 + .5, .04)), bevel=.0)
                        q.box(trim, (.66, .06, .17), M @ Vector((0, r2 + .5, .04)), bevel=.0)
                    elif r == 0:
                        q.box(trim, (w - .01, .16, .13), M @ Vector((0, .1, 0)), bevel=.02)
                bits.piece(wall)
    for s in (-1, 1):
        for c in (-1, 1):
            for r in (0, 1):
                bits.piece(lambda q, s=s, c=c, r=r: _boards(q, xf((s * W / 2, r * r2, c * D / 4), (0, 90 * s, 0)), D / 2 - .01, r2 - .01, keys, rng))
            bits.piece(lambda q, s=s, c=c: q.box(trim, (.2, H + .04, .2), (s * W / 2, H / 2, c * D / 2), bevel=.03))
        bits.piece(lambda q, s=s: (q.plate(keys[0], [(-D / 2, 0), (D / 2, 0), (0, PK - H)], .1, (s * W / 2, H, 0), (0, 90, 0), .01),
                                   q.box(trim, (.14, .1, D * .5), (s * W / 2 + s * .02, H + (PK - H) * .45, 0), bevel=.02)))
    over = .35
    L = math.hypot(D / 2 + over, (PK - H) * (1 + over / (D / 2)))
    tilt = math.degrees(math.atan2(PK - H, D / 2))
    for side in (1, -1):
        for c in range(cols):
            for r in (0, 1):
                def slab(q, side=side, c=c, r=r):
                    w = (W + .6) / cols
                    x = -(W + .6) / 2 + w * (c + .5)
                    t = (r + .5) / 2
                    y = PK + .1 - t * L * math.sin(math.radians(tilt))
                    z = side * t * L * math.cos(math.radians(tilt))
                    for k in range(3):
                        u = (k - 1) * L / 6
                        q.box(roof[(k + c + r) % len(roof)], (w - .015, .13, L / 6 + .1), (x, y - side * 0 - u * math.sin(math.radians(tilt)) + .02 * k, z + side * u * math.cos(math.radians(tilt))),
                              (side * tilt, 0, 0), bevel=.03)
                bits.piece(slab)


@model("imp_shed")
def _():
    """The tool shed, 4.6 by 3.2, 4 to the ridge, in pieces."""
    b = _Bits()
    _shed(b, 4.6, 3.2, 2.5, 3.9, ("red", "red_d", "red"), "white", ("straw", "straw_d", "gold_d"), random.Random(3))
    return b.parts


@model("imp_tower")
def _():
    """The old water tower, 7.4 high: legs, braces, a floor, a coopered tank, a hat. In pieces."""
    b = _Bits()
    R = 1.25
    for sx in (-1, 1):
        for sz in (-1, 1):
            for r in (0, 1):
                f = lambda t: Vector((sx * (1.45 - .38 * t), 3.7 * t, sz * (1.25 - .3 * t)))
                b.piece(lambda q, r=r, f=f: (q.beam("wood", f(r / 2), f((r + 1) / 2 - .004), .24),
                                             q.box("iron_d", (.3, .1, .3), f(.5) + Vector((0, (-.06 if r == 0 else .06), 0)), bevel=.02)))
    for sz in (-1, 1):
        b.piece(lambda q, sz=sz: (q.beam("wood_d", (-1.4, .4, sz * 1.2), (1.2, 1.75, sz * 1.1), .11), q.beam("wood_d", (1.4, .4, sz * 1.2), (-1.2, 1.75, sz * 1.1), .11)))
        b.piece(lambda q, sz=sz: (q.beam("wood_d", (-1.2, 2.0, sz * 1.1), (1.05, 3.4, sz), .11), q.beam("wood_d", (1.2, 2.0, sz * 1.1), (-1.05, 3.4, sz), .11)))

    def floor(q):
        for k in range(9):
            q.box("wood_l" if k % 2 else "wood", (.31, .14, 2.9), (-1.28 + .32 * k, 3.78, 0), bevel=.02)
        for s in (-1, 1):
            q.box("wood_d", (3.0, .18, .2), (0, 3.68, s * 1.0), bevel=.03)
    b.piece(floor, 3)
    n = 10
    for i in range(n):
        for r in (0, 1):
            def stave(q, i=i, r=r):
                for k in range(2):
                    a = math.tau * (i + .25 + .5 * k) / n
                    y = 3.87 + r * 1.12 + .56
                    q.box(("tint", "teal", "teal_d")[(i + k) % 3] if False else ("teal" if (i * 2 + k) % 3 else "teal_l"), (R * math.tau / n / 2 + .02, 1.11, .11),
                          (math.sin(a) * R, y, math.cos(a) * R), (0, math.degrees(a), 0), bevel=.02)
                a = math.tau * (i + .5) / n
                q.box("iron_d", (R * math.tau / n + .05, .1, .05), (math.sin(a) * (R + .05), 4.2 + r * 1.3, math.cos(a) * (R + .05)), (0, math.degrees(a), 0), bevel=.01)
            b.piece(stave)
    for k in range(4):
        def hat(q, k=k):
            m = 5
            vs = [(0, 7.35, 0)]
            for j in range(m):
                a = math.tau * (k + j / (m - 1)) / 4
                vs.append((math.sin(a) * 1.62, 6.12, math.cos(a) * 1.62))
            vs += [(v[0], v[1] - .14, v[2]) for v in vs]
            f = [[0, j, j + 1] for j in range(1, m)] + [[m + 1, m + 2 + j, m + 1 + j] for j in range(1, m)]
            f += [[j, m + 1 + j, m + 2 + j, j + 1] for j in range(1, m)] + [[0, m + 1, m + 2, 1], [m, 2 * m + 1, m + 1, 0]]
            q.add(vs, f, "red" if k % 2 else "cream")
        b.piece(hat)
    b.piece(lambda q: (q.beam("iron_d", (0, 7.2, 0), (0, 7.95, 0), .06), q.plate("gold", [(-.5, 0), (.25, .16), (.25, .06), (.5, .06), (.5, -.06), (.25, -.06), (.25, -.16)], .04, (0, 7.8, 0), bevel=.008)))
    return b.parts


@model("imp_home")
def _():
    """The front of the little cottage (home_front), stood up once more, in pieces. Where the windows are, there
    are holes: somebunny lives in them. Foot at the origin, face +z."""
    b = _Bits()
    W, H, PK, DW = 3.5, 3.9, 6.15, 1.05
    T = "wood_dd"
    rng = random.Random(5)

    def panel(x0, x1, y0, y1, more=None):
        def f(q):
            q.box("cream", (x1 - x0 - .01, y1 - y0 - .01, .1), ((x0 + x1) / 2, (y0 + y1) / 2, 0), bevel=.008)
            n = max(1, round((x1 - x0) / .35))
            for i in range(n):
                w = (x1 - x0) / n
                q.box("wood_l" if (i + int(y0)) % 2 else "straw", (w - .02, y1 - y0 - .03, .04), (x0 + w * (i + .5), (y0 + y1) / 2, -.07), bevel=.005)
            if more:
                more(q)
        b.piece(f)
    for s in (-1, 1):
        g = lambda a, c: (a, c) if s > 0 else (-c, -a)
        x0, x1 = g(1.5, W)
        panel(x0, x1, 0, 1.3, lambda q, s=s: [q.disc(k, r, .06, (s * x, .26, .1 + .03 * (j % 2)), (90, 0, 0), 12, 0.0) for j, (x, r, k) in enumerate(((1.85, .33, "leaf"), (2.35, .4, "leaf_d"), (2.9, .36, "leaf"), (3.25, .24, "leaf_d")))]
              + [q.box(T, (.2, 1.3, .1), (s * 3.4, .65, .07), bevel=0.0)])
        # Round its window: four strips of wall, the frame, the shutters.

        def win(q, s=s):
            cx = s * 2.32
            for bx in ((1.5, 1.78), (2.86, 3.5)):
                q.box("cream", (bx[1] - bx[0], 1.29, .1), (s * (bx[0] + bx[1]) / 2, 1.95, 0), bevel=.005)
            q.box(T, (.2, 1.3, .1), (s * 3.4, 1.95, .07), bevel=0.0)
            for t in (-1, 1):
                q.box("grape_l", (.24, 1.3, .07), (cx + t * .68, 1.95, .1), bevel=.01)
                q.plate("grape", heart_pts(.13, 10), .02, (cx + t * .68, 2.1, .145), bevel=0.0)
                q.box(T, (.1, 1.3, .14), (cx + t * .55, 1.95, .05), bevel=0.0)
                q.box(T, (1.2, .1, .14), (cx, 1.95 + t * .62, .06), bevel=0.0)
            q.box("wood_d", (1.25, .24, .26), (cx, 1.44, .2), bevel=.03)
            for k in range(7):
                q.leaf("leaf" if k % 2 else "leaf_l", .3, .16, (cx - .5 + .17 * k, 1.5, .24), (30, rng.uniform(-40, 40), rng.uniform(-30, 30)), .4, rows=3)
        b.piece(win)
        panel(x0, x1, 2.6, H, lambda q, s=s: [q.beam(T, (s * 1.6, 2.9, .07), (s * 3.4, 3.72, .07), .13, .08), q.box(T, (.2, 1.29, .1), (s * 3.4, 3.25, .07), bevel=0.0)])
        x0, x1 = g(DW, 1.5)
        for y0, y1 in ((0, 1.95), (1.95, H)):
            panel(x0, x1, y0, y1, lambda q, s=s, y0=y0, y1=y1: q.box(T, (.17, y1 - y0, .1), (s * 1.33, (y0 + y1) / 2, .07), bevel=0.0))
        x0, x1 = g(.0, 2.2)

        def gable(q, s=s):
            q.plate("cream", [(s * .55, H), (s * 3.45, H), (s * 2.2, 4.75), (s * .55, 5.8)], .1, bevel=.008)
            q.plate("wood_l", [(s * .6, H + .05), (s * 3.3, H + .05), (s * 2.15, 4.7), (s * .6, 5.7)], .04, (0, 0, -.07), bevel=.004)
            q.beam(T, (s * .6, 4.05, .07), (s * 1.75, 4.95, .07), .13, .08)
            q.box(T, (2.9, .2, .13), (s * 2.0, H, .08), bevel=.025)
        b.piece(gable)
    panel(-DW, DW, 3.0, H, lambda q: [q.box(T, (2.1, .2, .13), (0, H - .05, .08), bevel=.02), q.box(T, (2.1, .14, .13), (0, 3.06, .06), bevel=.02),
                                      q.plate("gold", round_rect(1.0, .62, .14), .08, (0, 3.45, .12), bevel=0.0), q.plate("paper", round_rect(.88, .5, .1), .1, (0, 3.45, .12), bevel=0.0),
                                      q.plate("red", heart_pts(.36), .05, (0, 3.45, .19), bevel=0.0)])

    def door(q):
        _boards(q, xf((0, 0, .02)), 2.06, 2.98, ("grape_l", "grape", "grape_l"), rng, .1, 6, .01)
        for y in (.5, 2.4):
            q.box("gold_d", (1.7, .13, .14), (-.1, y, .04), bevel=.02)
        q.plate("grape_d", heart_pts(.6), .05, (0, 1.6, .1), bevel=.01)
        q.ball("gold", .09, (.8, 1.4, .15), seg=9, rings=6)
    b.piece(door)

    def crown(q):
        q.plate("cream", [(-.55, H), (.55, H), (.55, 5.8), (0, PK), (-.55, 5.8)], .1, bevel=.008)
        q.disc("sky", .4, .05, (0, 4.85, .08), (90, 0, 0), 18, 0.0)
        q.ring(T, .42, .065, (0, 4.85, .13), (90, 0, 0), 22, 6)
        q.box(T, (.055, .8, .04), (0, 4.85, .15), bevel=0.0)
        q.box(T, (.8, .055, .04), (0, 4.85, .15), bevel=0.0)
        q.box(T, (1.1, .2, .13), (0, H, .08), bevel=.02)
    b.piece(crown)
    line = [(-4.2, 3.62), (-3.3, 4.02), (-2.2, 4.86), (-1.1, 5.72), (0, 6.32), (1.1, 5.72), (2.2, 4.86), (3.3, 4.02), (4.2, 3.62)]
    for i in range(0, 8, 2):
        def thatch(q, i=i):
            seg = line[i:i + 3]
            q.tube("gold_d", [(x, y, .05) for x, y in seg], [.26, .3, .28], 7, 2)
            q.tube("straw", [(x, y + .1, .07) for x, y in seg], [.24, .29, .26], 8, 2)
            for k in range(5):
                t = k / 5 * 2
                j = int(t)
                u = t - j
                x, y = seg[j][0] + (seg[j + 1][0] - seg[j][0]) * u, seg[j][1] + (seg[j + 1][1] - seg[j][1]) * u
                q.ball("straw_d" if k % 2 else "gold_d", (.25, .16, .1), (x, y - .2, .22), seg=8, rings=4)
        b.piece(thatch)
    return b.parts


for n, (keys, seed) in {"red": (("red", "red_d", "white", "straw"), 4), "teal": (("teal", "teal_l", "wood", "iron_d"), 9), "home": (("cream", "grape_l", "wood_dd", "straw"), 15)}.items():
    def heap(keys=keys, seed=seed):
        """What is left of one: boards every way on a low mound of dust, 4 across, .8 high."""
        rng = random.Random(seed)
        p = Part("Heap", sharp=36)
        p.lathe("soil_l", [(2.1, -.12), (1.7, .06), (1.0, .2), (0, .27)], 16, wave=.07, waves=5)
        for k in range(26):
            a, r = rng.uniform(0, math.tau), rng.uniform(.1, 1.6)
            L = rng.uniform(.6, 1.7)
            p.box(keys[k % len(keys)], (L, .09, .27), (math.cos(a) * r, .2 + (1.6 - r) * .22 + rng.uniform(0, .12), math.sin(a) * r),
                  (rng.uniform(-14, 14), rng.uniform(0, 180), rng.uniform(-24, 24)), bevel=.014)
        for k in range(3):
            a = rng.uniform(0, math.tau)
            p.beam(keys[2], (math.cos(a) * .7, .1, math.sin(a) * .7), (math.cos(a + .4) * 1.3, rng.uniform(.8, 1.15), math.sin(a + .4) * 1.3), .13)
        for k in range(8):
            a, r = rng.uniform(0, math.tau), rng.uniform(1.2, 2.2)
            p.ball(keys[3] if keys[3] == "straw" else "straw_d", (.3, .08, .2), (math.cos(a) * r, .08, math.sin(a) * r), (0, k * 40, 0), 8, 4)
        return [p]
    model("imp_heap_" + n)(heap)


# --- what flies ----------------------------------------------------------------------------------------------

@model("imp_bit_plank")
def _():
    p = Part("Bit", sharp=40)
    p.plate("tint", [(-.3, -.06), (.24, -.07), (.31, -.02), (.25, .02), (.29, .07), (-.27, .065), (-.33, .02), (-.28, -.01)], .05, bevel=.01)
    return [p]


@model("imp_bit_chunk")
def _():
    p = Part("Bit", sharp=28)
    p.rock("tint", (.3, .24, .26), (0, 0, 0), (0, 0, 0), 5, 9, "tint_l")
    return [p]


@model("imp_bit_straw")
def _():
    p = Part("Bit", sharp=50)
    for k in range(5):
        p.beam("tint" if k % 2 else "tint_d", (-.22, .02 * k - .04, -.05 + .02 * k), (.22 + .02 * k, .05 - .02 * k, .06 - .03 * k), .022, bevel=.004)
    return [p]


# --- the easel -----------------------------------------------------------------------------------------------

@model("imp_easel")
def _():
    """The Mayor's easel, 3.3 across, 3.9 to the tip of the sun. The board is 3.0 by 1.9, its middle at (0, 1.95, .12)
    and leaning back 6 degrees about x. Suns "Sun1", "Sun0", "Sun-1": smiling, polite, a little sad."""
    p = Part("Easel", sharp=40)
    for s in (-1, 1):
        p.beam("wood_l", (s * 1.45, 0, .42), (s * .95, 3.15, -.05), .12)
        p.ball("gold", .1, (s * .95, 3.2, -.05), seg=10, rings=6)
    p.beam("wood_d", (0, 0, -1.1), (0, 3.0, -.1), .11)
    p.box("wood_l", (3.3, .14, .34), (0, .9, .34), bevel=.03)
    M = xf((0, 1.95, .12), (-6, 0, 0))

    def on(key, pts, z, d=.04, q=p):
        t = Part("t")
        t.plate(key, pts, d, (0, 0, z), bevel=.012)
        q.add(t.v, t.f, key, M)
    on("sun", round_rect(3.16, 2.06, .14), 0, .1)
    on("cream", round_rect(2.98, 1.88, .08), .035)
    for k in range(11):
        x = -1.4 + .28 * k
        t = Part("t")
        t.plate(("pink", "sky", "sun_d", "teal", "violet_l")[k % 5], [(-.12, 0), (.12, 0), (0, -.22)], .02, (x, 1.12 - .05 * math.sin(math.pi * k / 10), .09), bevel=.004)
        p.add(t.v, t.f, ("pink", "sky", "sun_d", "teal", "violet_l")[k % 5], M)
    # Her paints, on the tray.
    for x, k in ((-1.2, "red"), (-.98, "sky"), (-.76, "leaf")):
        p.lathe("glass", [(0, 0), (.08, 0), (.085, .18), (.08, .2)], 12, (x, .97, .38))
        p.lathe(k, [(0, .01), (.07, .01), (.074, .12), (0, .13)], 10, (x, .97, .38))
    for k in range(3):
        p.beam("wood_l", (-1.2 + .02 * k, 1.0, .38), (-1.3 + .12 * k, 1.42, .3), .025)
        p.ball("wood_dd", (.03, .06, .03), (-1.31 + .125 * k, 1.46, .29), seg=6, rings=4)
    out = [p]
    for mood in (1, 0, -1):
        s = Part("Sun%d" % mood, (0, 3.42, 0), sharp=45)
        s.ball("sun", (.42, .42, .2), (0, 3.42, 0), seg=20, rings=12)
        for k in range(12):
            a = math.tau * k / 12
            d = Vector((math.sin(a), math.cos(a), 0))
            s.lathe("sun_d", [(.11, 0), (.075, .08), (0, .22 if mood > 0 else .15 if mood == 0 else .1)], 6, M=aim(Vector((0, 3.42, 0)) + d * .38, Vector((0, 3.42, 0)) + d))
        f = Part("t")
        _sunny(f, .42, 0, mood)
        s.add([(v[0], v[1] + 3.42, v[2] * .5 + .012) for v in f.v], f.f, [f.mats[i] for i in f.m])
        out.append(s)
    return out


@model("imp_flap")
def _():
    """A sheet of paper that hides a picture, .84 by .76, hinged along its top (the origin), a dog's ear at one foot."""
    p = Part("Flap", sharp=60)
    p.plate("paper", [(-.42, 0), (-.42, -.76), (.3, -.76), (.42, -.64), (.42, 0)], .012, bevel=.003)
    p.plate("paper_d", [(.3, -.76), (.42, -.64), (.3, -.63)], .014, (0, 0, .008), bevel=.002)
    for x in (-.3, .3):
        p.ball("red", .025, (x, -.03, .012), seg=8, rings=5)
    return [p]


# --- the shift ------------------------------------------------------------------------------------------------

@model("imp_screen")
def _():
    """A folding paper screen, 8.4 long, 2.5 high: the frames only, and her sun on each foot. Foot at the origin,
    front +z; the paper goes at z 0, x -4.2 to 4.2, y .2 to 2.4."""
    p = Part("Frame", sharp=40)
    for k in range(5):
        x = -4.2 + 2.1 * k
        p.box("mahog", (.1, 2.6, .12), (x, 1.3, 0), bevel=.02)
        p.box("mahog_d", (.12, .1, .8), (x, .05, 0), bevel=.02)
        p.ball("gold", .07, (x, 2.66, 0), seg=10, rings=6)
    for y in (.2, 2.4):
        p.box("mahog", (8.4, .09, .1), (0, y, 0), bevel=.02)
    for k in range(4):
        q = Part("t")
        q.disc("sun", .2, .03, (0, 0, 0), (90, 0, 0), 14)
        for j in range(10):
            a = math.tau * j / 10
            q.plate("sun_d", [(-.05, .19), (.05, .19), (0, .3)], .02, (0, 0, .01), (0, 0, math.degrees(a)), .003)
        p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((-3.15 + 2.1 * k, 2.7, .02)))
    return [p]


@model("imp_cart")
def _():
    """The stall on the lawn: three steps of shelf 2.4 long (tops at .75, 1.1, 1.45; z .42, .1, -.22) under a striped
    awning, on wheels, a coin slot in the shape of a heart. 2.9 high, front +z."""
    p = Part("Cart", sharp=40)
    for y, z in ((.72, .42), (1.07, .1), (1.42, -.22)):
        p.box("white", (2.5, .07, .36), (0, y, z), bevel=.015)
        p.box("pink", (2.52, .3, .05), (0, y - .18, z + .16), bevel=.01)
    p.box("pink_d", (2.4, .5, .9), (0, .42, .05), bevel=.03)
    for s in (-1, 1):
        q = Part("t")
        cart_wheel(q, (0, 0, 0), .4, .09, "red", "gold", 8)
        for z in (.45, -.35):
            p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((1.3 * s, .4, z), (0, 90, 0)))
        for z in (.6, -.42):
            p.beam("white", (s * 1.2, .5, z), (s * 1.2, 2.45 + (.25 if z < 0 else 0), z), .07)
        p.beam("wood_l", (s * .7, .5, -.5), (s * .7, .62, -1.35), .07)
    n = 9
    for k in range(n):
        x = -1.35 + 2.7 / n * (k + .5)
        key = "red" if k % 2 else "white"
        p.box(key, (2.7 / n, .05, 1.45), (x, 2.6, .12), (12, 0, 0), bevel=.01)
        p.disc(key, 2.7 / n / 2, .04, (x, 2.42, .84), (90, 0, 0), 10, .01)
    q = Part("t")
    q.ball("sun", (.34, .34, .12), (0, 0, 0), seg=18, rings=10)
    for j in range(12):
        a = math.tau * j / 12
        q.lathe("sun_d", [(.08, 0), (0, .18)], 6, M=aim(Vector((math.sin(a) * .32, math.cos(a) * .32, 0)), Vector((math.sin(a), math.cos(a), 0))))
    f = Part("t")
    _sunny(f, .34)
    q.add([(v[0], v[1], v[2] * .36 + .01) for v in f.v], f.f, [f.mats[i] for i in f.m])
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((0, 2.95, .5)))
    p.box("gold", (.3, .34, .1), (.95, .45, .62), bevel=.02)
    p.plate("black", heart_pts(.16), .02, (.95, .47, .68), bevel=.003)
    return [p]


@model("imp_shelf")
def _():
    """A shelf 8.4 long for the jars, at the foot of the paper: its top at the origin, front +z."""
    p = Part("Shelf", sharp=40)
    p.box("white", (8.5, .08, .46), (0, -.04, 0), bevel=.02)
    n = 28
    for k in range(n):
        key = "pink" if k % 2 else "white"
        p.disc(key, 8.4 / n / 2, .04, (-4.2 + 8.4 / n * (k + .5), -.1, .24), (90, 0, 0), 10, .01)
    p.box("pink_d", (8.4, .1, .05), (0, -.06, .235), bevel=.01)
    for k in range(5):
        p.beam("mahog", (-4 + 2 * k, -.08, .1), (-4 + 2 * k, -.8, -.12), .09)
    return [p]


@model("imp_podium")
def _():
    """What the Mayor stands on: a box 1.3 by 1.5, 1.4 high, its top at the origin."""
    p = Part("Podium", sharp=40)
    p.box("grape", (1.5, 1.3, 1.3), (0, -.72, 0), bevel=.05)
    p.box("gold", (1.6, .1, 1.4), (0, -.05, 0), bevel=.03)
    p.box("gold", (1.6, .12, 1.4), (0, -1.36, 0), bevel=.03)
    for f, r in ((.66, (0, 0, 0)), ):
        q = Part("t")
        sunface(q, (0, 0, 0), .42)
        p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((0, -.72, f), r))
    return [p]


@model("imp_broom")
def _():
    p = Part("Broom", sharp=50)
    p.beam("wood_l", (0, 0, 0), (0, 1.35, 0), .055)
    p.lathe("straw", [(.05, 1.3), (.14, 1.42), (.24, 1.8), (.2, 1.86), (0, 1.84)], 12)
    p.ring("red", .1, .025, (0, 1.38, 0), seg=14, rs=5)
    return [p]


@model("imp_hat")
def _():
    """A hard hat, yellow, KEVIN's; its brim at the origin."""
    p = Part("Hat", sharp=50)
    p.lathe("sun", [(.3, 0), (.33, .02), (.24, .05), (.22, .16), (.13, .25), (0, .27)], 20)
    p.box("sun_d", (.05, .06, .42), (0, .25, 0), bevel=.02)
    p.plate("white", round_rect(.2, .09, .02), .02, (0, .1, .225), (-10, 0, 0), .004)
    return [p]


# --- more light: the Super Speedy Cider Squeezy 6000 --------------------------------------------------------------

def _wheel(name, x_out, y, z, r, keys=("cream", "red_d", "red", "gold", "gold"), n=8):
    """A pair of spoked wheels on one axle, turning about x at (0, y, z)."""
    p = Part(name, (0, y, z), sharp=40)
    for s in (-1, 1):
        x = s * x_out
        p.ring(keys[0], r - .06, .062, (x, y, z), (0, 0, 90), 22, 6)
        p.ring(keys[1], r - .005, .03, (x, y, z), (0, 0, 90), 22, 5)
        p.disc(keys[2], .15, .2, (x - .1, y, z), (0, 0, -90), 12)
        p.ball(keys[3], .09, (x + s * .1, y, z), seg=10, rings=6)
        for k in range(n):
            a = math.tau * k / n
            p.beam(keys[4], (x, y + math.cos(a) * .1, z + math.sin(a) * .1), (x, y + math.cos(a) * (r - .08), z + math.sin(a) * (r - .08)), .055, .055, .01)
    p.beam("iron_d", (-x_out, y, z), (x_out, y, z), .09)
    return p


def _six_thousand(p, at, turn, h=.3):
    """"6000", in gold, on a plate facing the way `turn` turns +z."""
    M = xf(at, (0, turn, 0))
    for k in range(4):
        x = (-.36 + .24 * k)
        pts = [(math.sin(a) * h * .31, math.cos(a) * h * .5, 0) for a in [math.tau * i / 12 for i in range(12)]]
        if k == 0:
            pts = [(.07, .15, 0), (-.03, .13, 0), (-.085, .03, 0), (-.08, -.09, 0), (0, -.15, 0), (.08, -.09, 0), (.06, .0, 0), (-.06, -.01, 0)]
            pts = [(q[0] * h / .3, q[1] * h / .3, 0) for q in pts]
        p.tube("gold_d", [M @ Vector((x + q[0], q[1], .03)) for q in pts], .026, 6, 2, close=k > 0)


@model("imp_squeezy")
def _():
    """The Flim Flam brothers' Super Speedy Cider Squeezy 6000, as the show draws it (season 2; the wiki's
    pictures of the episode): a red carriage whose back is the hull of a boat, wider at the top, with a dark wooden
    rail; ribbed stacks, glass domes, a coil and a barrel on it; a yellow-framed screen, clocks and bulbs on its
    side; black mudguards that sweep over two big wooden wheels, brass lamps on them; a red buttoned couch to drive
    from; a red and white skirt and a gray plow; and a yellow-green cone on a thin gray hose. 4 long, facing -z,
    foot at the origin. Parts: Body; Hose (hinge (0, 1.6, -1.3), nods about x); Fly (a gear on each side of the hull),
    WheelF, WheelB, which turn about x."""
    p = Part("Body", sharp=40)
    # Outline (z, y) to the world, thick across x.
    side = lambda x: Matrix(((0, 0, -1, x), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))
    # The bed and its striped skirt, the plow.
    p.box("mahog_d", (1.56, .16, 3.3), (0, .82, .05), bevel=.04)
    for s in (-1, 1):
        for k in range(9):
            p.box("red" if k % 2 == 0 else "white", (.05, .3, .25), (s * .78, .62, -1.4 + .25 * k), bevel=.01)
    for k in range(6):
        p.box("red" if k % 2 else "white", (.25, .3, .05), (-.625 + .25 * k, .62, -1.56), bevel=.01)
    for k in range(9):
        x = -.8 + .2 * k
        p.beam("stone_d" if k % 2 else "stone", (x, .84, -1.5), (x * 1.18, .16, -2.05), .19, .06, .015)
    # The hull.
    def ring(y, z0, z1, w0, w1):
        return [(-w0, y[0], z0), (w0, y[0], z0), (w1, y[1], z1), (-w1, y[1], z1)]
    R = [ring((.88, .88), .92, 1.72, .6, .52), ring((1.5, 1.52), .84, 1.95, .78, .68), ring((2.14, 2.34), .74, 2.24, .98, .84)]
    v = [q for r in R for q in r]
    f, ks = [[0, 1, 2, 3], [11, 10, 9, 8]], ["red_d", "mahog"]
    for a in (0, 4):
        for k in range(4):
            m = (k + 1) % 4
            f.append([a + k, a + 4 + k, a + 4 + m, a + m])
            ks.append("red")
    p.add(v, f, ks)
    # Its rail, dark wood, and one lower down.
    for r, g, w in ((R[2], .2, .1), (R[1], .1, .05)):
        for k in range(4):
            p.beam("mahog_d", r[k], r[(k + 1) % 4], g, w, .02)
        for k in range(4):
            p.ball("mahog_d", (g * .52, g * .52, g * .52), r[k], seg=8, rings=6)
    for k in range(4):
        p.beam("mahog", R[0][k], R[1][k], .08, .08, .015)
        p.beam("mahog", R[1][k], R[2][k], .08, .08, .015)
    # What is on its sides: laid on the slope, x along it, y up it.
    for s in (-1, 1):
        for lo, hi, at in ((R[1], R[2], "top"), (R[0], R[1], "low")):
            a, b = Vector((s * lo[1][0], lo[1][1], 0)), Vector((s * hi[1][0], hi[1][1], 0))
            up = (b - a).normalized()
            out = Vector((s * up.y, -s * up.x, 0)) if s > 0 else Vector((-up.y, up.x, 0))
            u = up.cross(out)
            c = (a + b) / 2 + Vector((0, .03, 1.42))
            c.x -= s * .035
            def on(x, y, o=0.0, turn=0.0):
                q = c + u * x + up * y + out * o
                return Matrix(((u.x, up.x, out.x, q.x), (u.y, up.y, out.y, q.y), (u.z, up.z, out.z, q.z), (0, 0, 0, 1)))
            if at == "top":
                p.plate("gold", round_rect(.6, .36, .03), .05, bevel=.015, M=on(0, -.06, .03))
                p.plate("teal_l", round_rect(.46, .23, .02), .05, bevel=.01, M=on(0, -.06, .042))
                p.plate("white", [(-.16, -.09), (-.1, -.09), (.0, .09), (-.06, .09)], .02, bevel=.004, M=on(0, -.06, .07))
                p.plate("gold", round_rect(.15, .36, .03), .05, bevel=.015, M=on(.42 * s, -.06, .03))
                for y, k in ((.05, "red"), (-.06, "leaf_l"), (-.17, "red")):
                    p.disc(k, .04, .03, M=on(.42 * s, y - .0, .06) @ xf(rot=(90, 0, 0)), seg=10)
                for x, y, r in ((-.43 * s, .13, .085), (-.43 * s, -.12, .1)):
                    p.disc("gold", r + .02, .05, M=on(x, y, .03) @ xf(rot=(90, 0, 0)), seg=16)
                    p.disc("cream", r - .01, .02, M=on(x, y, .06) @ xf(rot=(90, 0, 0)), seg=16)
                    M = on(x, y, .075)
                    p.beam("black", M @ Vector((0, 0, 0)), M @ Vector((0, r * .7, 0)), .016, .01, .002)
                    p.beam("black", M @ Vector((0, 0, 0)), M @ Vector((r * .5, -r * .2, 0)), .016, .01, .002)
                for x in (-.12, .12):
                    p.disc("gold", .05, .04, M=on(x, .2, .03) @ xf(rot=(90, 0, 0)), seg=10)
                    p.ball("lamp", (.065, .065, .065), on(x, .2, .08) @ Vector((0, 0, 0)), seg=10, rings=7)
            else:
                for k in range(5):
                    p.ball("gun_l", (.022, .022, .022), on(-.3 + .15 * k, .24, .01) @ Vector((0, 0, 0)), seg=6, rings=4)
        # The two pipes that run along it to the barrel.
        for y in (0, .1):
            p.tube("steel", [(s * .97, 2.02 + y, 1.9), (s * 1.02, 2.0 + y, 1.3), (s * .98, 1.96 + y, .74), (s * .62, 1.9 + y, .62)], .03, 6, 3)
    # The back of it, which is what you see: its name, the smiling sun stuck on, and the chute the cups come out of.
    a, b = Vector(R[1][2]), Vector(R[2][2])
    up = Vector((0, b.y - a.y, b.z - a.z)).normalized()
    out = Vector((0, -up.z, up.y))
    B = lambda x, y, o: Matrix(((1, 0, 0, x), (0, up.y, out.y, 1.93 + up.y * y + out.y * o), (0, up.z, out.z, 2.095 + up.z * y + out.z * o), (0, 0, 0, 1)))
    for x in (-.5, .5):
        p.disc("gold", .15, .05, M=B(x, 0, .02) @ xf(rot=(90, 0, 0)), seg=16)
        p.disc("sky", .11, .03, M=B(x, 0, .045) @ xf(rot=(90, 0, 0)), seg=16)
    p.plate("cream", round_rect(1.0, .3, .06), .05, bevel=.012, M=xf((0, 1.2, 1.87), (0, 0, 0)))
    _six_thousand(p, (0, 1.2, 1.9), 0, .24)
    sunface(p, (0, 1.93, 2.15), .24)
    # On deck: two ribbed stacks, a glass dome with a coil in it, a jar in a steel cap.
    def stack(x, z, y0, y1, r):
        p.lathe("gun_l", [(r, y0), (r, y1)], 14, (x, 0, z))
        n = int((y1 - y0) / .2)
        for k in range(n):
            y = y0 + (k + .5) * (y1 - y0) / n
            p.lathe("steel", [(r, y - .035), (r + .035, y - .02), (r + .035, y + .02), (r, y + .035)], 14, (x, 0, z))
        p.lathe("gun_d", [(r + .02, y1 - .12), (r + .05, y1 - .1), (r + .05, y1), (r - .02, y1), (r - .03, y1 - .1), (0, y1 - .1)], 14, (x, 0, z))
    stack(-.6, 1.25, 2.2, 3.72, .1)
    stack(-.32, 1.75, 2.24, 3.3, .085)
    p.lathe("gun_l", [(.1, 2.2), (.1, 3.08), (.2, 3.12), (.2, 3.18), (0, 3.18)], 14, (.66, 0, 1.5))
    p.lathe("gun_d", [(.25, 2.2), (.25, 2.34), (.2, 2.36)], 18, (.02, 0, 1.28))
    p.lathe("water_ll", [(.2, 2.34), (.21, 2.95), (.17, 3.14), (.09, 3.25), (0, 3.28)], 18, (.02, 0, 1.28))
    p.ball("steel", .05, (.02, 3.32, 1.28), seg=10, rings=6)
    pts = []
    for k in range(25):
        a = math.tau * k / 8
        pts.append((.02 + .09 * math.cos(a) + .012 * k, 3.36 + .045 * math.sin(k * .26) * 6 * (1 - k / 40) - .002 * k * k, 1.28 + .09 * math.sin(a) + .012 * k))
    p.tube("gun_d", pts, .014, 5, 2)
    p.lathe("crust", [(.0, 2.22), (.19, 2.22), (.19, 2.58)], 16, (.34, 0, 1.78))
    p.lathe("water_ll", [(.19, 2.58), (.19, 2.82)], 16, (.34, 0, 1.78))
    p.lathe("steel", [(.22, 2.8), (.22, 2.9), (.12, 3.02), (.05, 3.04), (.05, 3.14), (0, 3.14)], 16, (.34, 0, 1.78))
    # The barrel, on its side between the hull and the couch, its steel end showing.
    M = aim((0, 1.66, .98), (0, 1.66, .3))
    p.lathe("wood", [(0, -.06), (.36, -.04), (.42, .22), (.36, .5), (0, .5)], 16, M=M)
    for y in (.04, .22, .42):
        p.lathe("mahog_d", [(.4, y - .035), (.435, y - .02), (.435, y + .02), (.4, y + .035)], 16, M=M)
    # The couch: buttoned, its arms rolled, facing the way it goes.
    p.box("red_d", (1.3, .5, .72), (0, 1.12, -.02), bevel=.05)
    p.box("red", (1.16, .2, .66), (0, 1.42, -.08), bevel=.09, seg=2)
    p.plate("red", [(-.66, 0), (.66, 0), (.68, .62), (.4, .82), (0, .88), (-.4, .82), (-.68, .62)], .2, (0, 1.36, .32), (6, 0, 0), .07)
    p.tube("mahog", [(-.68, 1.98, .38), (-.4, 2.19, .4), (0, 2.26, .41), (.4, 2.19, .4), (.68, 1.98, .38)], .04, 7, 3)
    for y, xs in ((1.66, (-.42, -.14, .14, .42)), (1.88, (-.28, 0, .28))):
        for x in xs:
            p.ball("red_d", (.035, .035, .025), (x, y, .24 + (y - 1.66) * .1), seg=8, rings=5)
            p.ball("red_d", (.035, .035, .025), (x, y, .445 + (y - 1.66) * .1), seg=8, rings=5)
    for s in (-1, 1):
        p.lathe("red", [(0, 0), (.13, .02), (.13, .62), (0, .64)], 12, M=aim((s * .64, 1.6, .26), (s * .64, 1.56, -.4)))
        p.lathe("gold", [(.05, 0), (.05, .02), (0, .02)], 10, M=aim((s * .64, 1.56, -.38), (s * .64, 1.56, -.6)))
        # The mudguard: over the wheel, and away behind in one long sweep.
        outer = [(-1.62, .5), (-1.58, .86), (-1.36, 1.24), (-1.0, 1.46), (-.6, 1.46), (-.2, 1.24), (.2, .94), (.7, .76), (1.15, .74)]
        inner = [(1.15, .66), (.7, .64), (.2, .74), (-.24, 1.0), (-.62, 1.24), (-.98, 1.26), (-1.28, 1.1), (-1.46, .8), (-1.5, .5)]
        p.plate("black", outer + inner, .4, bevel=.03, M=side(s * 1.0))
        # A lamp on each.
        p.lathe("steel", [(0, -.3), (.07, -.26), (.19, .08), (.21, .1)], 16, M=aim((s * 1.0, 1.62, -1.02), (s * 1.0, 1.6, -1.7)))
        p.lathe("gold", [(.12, -.12), (.2, .06), (.23, .12), (.19, .13)], 16, M=aim((s * 1.0, 1.62, -1.02), (s * 1.0, 1.6, -1.7)))
        p.ball("lamp", (.18, .18, .07), (s * 1.0, 1.62, -1.14), seg=14, rings=8)
        p.beam("gun_d", (s * 1.0, 1.4, -.95), (s * 1.0, 1.58, -.98), .06)
    # The tiller.
    p.tube("gold_d", [(.0, .9, -1.0), (0, 1.5, -.78), (0, 1.74, -.7)], .035, 6, 2)
    p.ring("gold", .2, .03, (0, 1.76, -.69), (62, 0, 0), 18, 6)
    # THE HOSE, thin and gray, up out of the bed and over, and the cone on the end of it.
    j = Part("Hose", (0, 1.6, -1.3), sharp=40)
    j.tube("stone_dd", [(0, .9, -1.34), (0, 1.5, -1.42), (0, 2.02, -1.62), (0, 2.12, -1.95), (0, 1.86, -2.16)], .085, 10, 4)
    H = aim((0, 1.95, -2.1), (0, 1.12, -2.5))
    j.lathe("olive", [(.09, 0), (.13, .04), (.16, .2), (.27, .4), (.5, .72), (.62, .82), (.62, .87), (.56, .87)], 22, M=H)
    j.lathe("olive_d", [(.155, .16), (.2, .17), (.255, .31), (.23, .35)], 22, M=H)
    j.lathe("black", [(.57, .86), (.4, .62), (.2, .4), (0, .34)], 22, M=H)
    # A gear on each side of the hull, with one red tooth to see it turn by.
    d = Part("Fly", (0, 1.24, 1.3), sharp=40)
    for s in (-1, 1):
        d.disc("gold", .17, .07, (s * .8, 1.24, 1.3), (0, 0, -90 * s), 16)
        d.disc("gold_d", .06, .12, (s * .8, 1.24, 1.3), (0, 0, -90 * s), 10)
        for k in range(9):
            a = math.tau * k / 9
            d.box("red" if k == 0 else "gold", (.06, .08, .06), (s * .8, 1.24 + math.cos(a) * .19, 1.3 + math.sin(a) * .19), (math.degrees(a), 0, 0), bevel=.01)
    big = _wheel("WheelF", 1.0, .6, -.82, .6, ("crust", "crust_d", "wood_dd", "crust_l", "crust"), 12)
    small = _wheel("WheelB", .84, .34, 1.5, .34, ("black", "gun_d", "gun_l", "steel", "gun_d"), 8)
    return [p, j, d, big, small]


@model("imp_stump")
def _():
    """What it leaves, .42 high, .8 across the roots, rings on top."""
    p = Part("Stump", sharp=40)
    n = 15
    p.lathe("bark", [(.62, -.12), (.47, .05), (.4, .2), (.39, .4), (.36, .42)], n, wave=.09, waves=5)
    p.lathe("wood_l", [(.365, .418), (.0, .43)], n, wave=.09, waves=5)
    for r in (.29, .2, .1):
        p.ring("wood", r, .012, (0, .432, 0), seg=20, rs=4)
    p.box("wood_l", (.09, .2, .05), (.24, .5, .1), (8, 20, 14), bevel=.01)
    p.box("wood", (.07, .15, .05), (.3, .48, -.02), (-8, 50, 20), bevel=.01)
    return [p]


@model("imp_stump_tag")
def _():
    """A sunny tag on a nail, .34 across, hanging against a stump's side; the nail is the origin, front +z."""
    p = Part("Tag", sharp=50)
    p.ball("iron", .03, (0, 0, .02), seg=8, rings=5)
    p.tube("straw_d", [(0, 0, .02), (-.03, -.08, .03), (0, -.13, .035), (.03, -.08, .03), (0, 0, .02)], .008, 5, 2)
    q = Part("t")
    q.plate("cream", [(-.14, -.1), (-.09, -.04), (.09, -.04), (.14, -.1), (.14, -.36), (-.14, -.36)], .016, (0, -.07, .035), bevel=.004)
    sunface(q, (0, -.29, .045), .12)
    p.add(q.v, q.f, [q.mats[i] for i in q.m])
    return [p]


@model("imp_planks")
def _():
    """A neat pile of new planks, 2 by 1 by .8, a ribbon round it."""
    p = Part("Planks", sharp=40)
    rng = random.Random(8)
    for y in range(4):
        for k in range(4):
            if y % 2 == 0 or True:
                p.box("wood_l" if (k + y) % 2 else "straw", (2.0 + rng.uniform(-.08, .08), .16, .23), (rng.uniform(-.05, .05), .1 + .19 * y, -.38 + .25 * k), bevel=.015)
    for x in (-.55, .55):
        p.box("pink", (.12, .82, 1.04), (x, .4, 0), bevel=.01)
    return [p]


@model("imp_swing")
def _():
    """A filly's swing, by itself: a seat .7 wide and its two ropes, 1.9 up to the branch (the origin)."""
    p = Part("Swing", sharp=40)
    for s in (-1, 1):
        p.tube("straw_d", [(s * .28, 0, 0), (s * .28, -1.86, 0)], .02, 6, 3)
        p.ball("straw", .04, (s * .28, -1.93, 0), seg=8, rings=5)
    p.box("red", (.74, .06, .26), (0, -1.88, 0), bevel=.02)
    p.plate("cream", heart_pts(.13), .01, (0, -1.845, 0), (-90, 0, 0), bevel=.002)
    return [p]


# --- Real Sky Water -------------------------------------------------------------------------------------------

@model("imp_pump")
def _():
    """The pump: a fat brass boiler on feet, 2.6 high, a glass dome, a spout at (1.05, 1.5, 0) that points down, a hose
    from its back. Parts: Body, Beam (its pin at (0, 2.35, 0), it rocks about z; hoof bars at x +-1.3)."""
    p = Part("Body", sharp=40)
    for s in (-1, 1):
        for z in (-.5, .5):
            p.lathe("gold_d", [(.13, 0), (.1, .08), (.07, .3), (.1, .5)], 10, (s * .5, 0, z))
    p.lathe("sky", [(.0, .4), (.7, .42), (.8, .6), (.8, 1.45), (.72, 1.62), (.3, 1.75), (.3, 1.9), (0, 1.9)], 24)
    for y in (.62, 1.44):
        p.ring("gold", .81, .05, (0, y, 0), seg=24, rs=6)
    q = Part("t")
    sunface(q, (0, 0, 0), .5)
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((0, 1.03, .8)))
    p.tube("gold", [(.72, 1.2, 0), (.95, 1.25, 0), (1.05, 1.7, 0), (1.25, 1.72, 0), (1.3, 1.5, 0)], .1, 10, 4)
    p.ring("gold_d", .12, .035, (1.3, 1.5, 0), seg=14, rs=5)
    for s in (-1, 1):
        p.beam("wood", (0, 1.8, s * .22), (0, 2.42, s * .22), .12)
    p.lathe("glass", [(.3, 1.88), (.34, 2.0), (.0, 2.02)], 14)
    b = Part("Beam", (0, 2.35, 0), sharp=40)
    b.box("red", (2.7, .13, .16), (0, 2.35, 0), bevel=.03)
    b.ball("gold", .1, (0, 2.35, .1), seg=10, rings=6)
    for s in (-1, 1):
        b.beam("wood_l", (s * 1.3, 2.38, -.35), (s * 1.3, 2.38, .35), .09)
        b.beam("steel", (s * .28, 2.3, 0), (s * .28, 1.75, 0), .06)
    return [p, b]


@model("imp_bottle")
def _():
    """REAL SKY WATER, .9 high, .4 across. Parts: Glass (with its label, turned away from what is in it: the label is on +z,
    low), Water (scaled up its own y from the foot), Cork."""
    p = Part("Glass", sharp=60)
    p.lathe("glass", [(0, 0), (.19, 0), (.21, .04), (.21, .56), (.16, .68), (.075, .76), (.075, .9), (.095, .9)], 22)
    p.ring("sky", .088, .018, (0, .89, 0), seg=16, rs=5)
    q = Part("t")
    q.plate("cream", round_rect(.24, .2, .03), .008, (0, .17, .212), bevel=.002)
    q.disc("sun", .06, .012, (0, .17, .218), (90, 0, 0), 14)
    for s in (-1, 1):
        q.ball("white", (.05, .03, .012), (s * .06, .13, .222), seg=8, rings=5)
    p.add(q.v, q.f, [q.mats[i] for i in q.m])
    w = Part("Water", (0, .02, 0), sharp=70)
    w.lathe("tint", [(0, .02), (.185, .02), (.198, .05), (.198, .6), (0, .6)], 22)
    c = Part("Cork", (0, .84, 0), sharp=60)
    c.lathe("wood_l", [(0, .82), (.062, .82), (.075, .96), (0, .97)], 14)
    return [p, w, c]


@model("imp_line")
def _():
    """The bottles' little belt, 6 long, .8 high, .5 across, along x; its top is y .8."""
    p = Part("Line", sharp=40)
    p.box("gun_d", (6, .1, .5), (0, .75, 0), bevel=.02)
    for k in range(20):
        p.beam("steel", (-2.85 + .3 * k, .79, -.22), (-2.85 + .3 * k, .79, .22), .05)
    for s in (-1, 1):
        p.box("sky", (6.1, .16, .05), (0, .77, s * .27), bevel=.01)
        for x in (-2.7, 0, 2.7):
            p.beam("white", (x, 0, s * .2), (x, .72, s * .2), .08)
    return [p]


@model("imp_dam")
def _():
    """A little dam, 6.4 wide, 1.9 high, painted with clouds; the middle of its foot at the origin."""
    p = Part("Dam", sharp=40)
    rng = random.Random(4)
    for k in range(16):
        p.box("sky" if k % 2 else "teal_l", (.39, 1.8 + rng.uniform(-.08, .08), .16), (-3 + .4 * k, .9, 0), bevel=.02)
    for y in (.4, 1.4):
        p.box("white", (6.5, .18, .28), (0, y, 0), bevel=.03)
    for x, y in ((-1.9, .95), (.4, 1.0), (2.2, .85)):
        for dx, r in ((-.3, .2), (0, .28), (.3, .18)):
            p.disc("white", r, .06, (x + dx, y, .1), (90, 0, 0), 14)
    for s in (-1, 1):
        p.beam("wood", (s * 2.2, 1.3, .1), (s * 2.2, 0, 1.0), .16)
    return [p]


# --- rainbow by the yard ----------------------------------------------------------------------------------------

@model("imp_bow_big")
def _():
    """The bow round the roll: a band 1.0 across (radius .5) and a bow on top of it; the axle is x."""
    p = Part("Bow", sharp=50)
    p.lathe("pink", [(.5, -.16), (.53, -.16), (.53, .16), (.5, .16)], 26, (0, 0, 0), (0, 0, 90))
    q = Part("t")
    bow_shape(q)
    lo = min(v[1] for v in q.v)
    wide = max(v[0] for v in q.v) - min(v[0] for v in q.v)
    k = 1.1 / wide
    p.add([(v[2] * k, (v[1] - lo) * k + .5, v[0] * k) for v in q.v], [list(reversed(f)) for f in q.f], "pink")
    return [p]


@model("imp_price")
def _():
    """A price on a stick, 1.1 high, a sun on it."""
    p = Part("Price", sharp=40)
    p.beam("wood_l", (0, 0, 0), (0, .7, 0), .07)
    q = Part("t")
    q.plate("cream", round_rect(.8, .55, .08), .05, (0, .85, .02), bevel=.01)
    sunface(q, (-.18, .85, .055), .2)
    for k in range(3):
        q.box("wood_dd", (.22 - .05 * k, .04, .012), (.2, .98 - .12 * k, .05), bevel=.003)
    p.add(q.v, q.f, [q.mats[i] for i in q.m])
    return [p]


# --- a friend for the chimney -----------------------------------------------------------------------------------

@model("imp_ring")
def _():
    """One ring of the chimney, 1.15 high, 2.2 across at its foot (the origin), brick, a gold band."""
    p = Part("Ring", sharp=36)
    n = 14
    for r in range(3):
        for k in range(n):
            a = math.tau * (k + (r % 2) * .5) / n
            p.box(("rose", "red_d", "red")[(k * 5 + r * 3) % 3], (.475, .35, .3), (math.sin(a) * .98, .19 + .37 * r, math.cos(a) * .98), (0, math.degrees(a), 0), bevel=.03)
    p.lathe("night_d", [(.86, .0), (.86, 1.1)], 20)
    p.lathe("gold", [(1.13, 1.03), (1.17, 1.05), (1.17, 1.13), (1.1, 1.15), (.86, 1.15), (.86, 1.1)], 24)
    return [p]


@model("imp_ring_top")
def _():
    """The last: a crown, 1.3 high, a smiling sun on +z."""
    p = Part("Ring", sharp=36)
    p.lathe("gold", [(1.05, 0), (1.12, .1), (1.05, .3), (1.3, .9), (1.38, 1.0), (1.38, 1.2), (1.2, 1.3), (.95, 1.3), (.86, .9), (.86, 0)], 26)
    p.ring("red", 1.15, .07, (0, .38, 0), seg=26, rs=6)
    q = Part("t")
    sunface(q, (0, 0, 0), .5)
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((0, .68, 1.22), (12, 0, 0)))
    return [p]


@model("imp_base")
def _():
    """What it stands on, 3 across, .8 high."""
    p = Part("Base", sharp=36)
    p.lathe("gun_l", [(1.6, 0), (1.6, .2), (1.35, .3), (1.3, .7), (1.4, .72), (1.4, .8), (0, .8)], 26)
    for k in range(10):
        a = math.tau * k / 10
        p.ball("gold", .07, (math.sin(a) * 1.5, .24, math.cos(a) * 1.5), seg=8, rings=5)
    return [p]


@model("imp_hook")
def _():
    """The crane's hook and its three slings, 2.0 from its eye (the origin) down to a ring's rim."""
    p = Part("Hook", sharp=40)
    p.box("sun", (.34, .4, .26), (0, -.2, 0), bevel=.05)
    p.tube("gun", [(0, -.4, 0), (.0, -.55, 0), (.16, -.66, 0), (.12, -.82, 0), (-.06, -.82, 0), (-.13, -.7, 0)], .05, 7, 3)
    for k in range(3):
        a = math.tau * k / 3
        p.tube("straw_d", [(0, -.78, 0), (math.sin(a) * .98, -1.95, math.cos(a) * .98)], .03, 6, 1)
        p.ball("iron", .07, (math.sin(a) * .98, -1.98, math.cos(a) * .98), seg=8, rings=5)
    return [p]


@model("imp_duck")
def _():
    """A duck, .42 long, sitting: on water or not. Faces -z, foot at the origin; tinted."""
    p = Part("Duck", sharp=60)
    p.ball("tint", (.15, .12, .2), (0, .12, .02), seg=16, rings=10)
    p.lathe("tint", [(.07, 0), (.04, .1), (0, .14)], 10, M=aim((0, .15, .17), (0, .26, .32)))
    p.ball("tint", (.095, .095, .1), (0, .3, -.12), seg=14, rings=9)
    p.ball("tint", (.06, .1, .06), (0, .21, -.1), seg=10, rings=7)
    p.ball("orange", (.05, .018, .06), (0, .285, -.225), seg=10, rings=6)
    for s in (-1, 1):
        p.ball("tint_l", (.04, .075, .13), (s * .14, .14, .04), (10, 0, 0), 10, 7)
        p.ball("black", (.014, .02, .012), (s * .06, .325, -.195), seg=8, rings=5)
    return [p]


@model("imp_frog")
def _():
    """A small green frog, sitting up, .3 high; faces -z."""
    p = Part("Frog", sharp=60)
    p.ball("leaf_l", (.13, .12, .12), (0, .13, .02), seg=16, rings=10)
    p.ball("cream", (.1, .09, .06), (0, .11, -.07), seg=12, rings=8)
    p.ball("leaf_l", (.12, .075, .1), (0, .23, -.03), seg=16, rings=9)
    for s in (-1, 1):
        p.ball("leaf_l", (.045, .045, .045), (s * .065, .295, -.03), seg=10, rings=7)
        p.ball("white", (.036, .038, .02), (s * .067, .3, -.062), seg=10, rings=7)
        p.ball("black", (.02, .026, .012), (s * .066, .298, -.079), seg=8, rings=6)
        p.ball("leaf", (.05, .04, .1), (s * .13, .04, 0), (0, s * 20, 0), 10, 6)
        p.ball("leaf_l", (.02, .06, .02), (s * .07, .06, -.11), seg=8, rings=5)
    p.tube("wood_dd", [(-.05, .215, -.122), (0, .205, -.13), (.05, .215, -.122)], .006, 5, 2)
    return [p]


@model("imp_sill")
def _():
    """REAL SKY WATER, the stall: a counter 2.4 long, top at .95, a cloud on two posts over it, 2.9 high; front +z."""
    p = Part("Stall", sharp=40)
    for k in range(8):
        p.box("sky" if k % 2 else "white", (.3, .9, .7), (-1.05 + .3 * k, .45, 0), bevel=.02)
    p.box("white", (2.6, .09, .9), (0, .95, 0), bevel=.03)
    for s in (-1, 1):
        p.beam("white", (s * 1.15, .9, -.25), (s * 1.15, 2.3, -.25), .09)
    for x, y, r in ((-1.0, 2.45, .36), (-.5, 2.62, .46), (.1, 2.7, .5), (.65, 2.6, .43), (1.1, 2.42, .33)):
        p.ball("cloud_g" if False else "white", (r, r * .72, .3), (x, y, -.2), seg=14, rings=9)
    q = Part("t")
    sunface(q, (0, 0, 0), .36)
    p.add(q.v, q.f, [q.mats[i] for i in q.m], xf((.05, 2.6, .14)))
    return [p]


@model("imp_owl")
def _():
    """A round brown owl, .62 high, on its feet at the origin, facing +z (it looks behind the machine: at you)."""
    p = Part("Owl", sharp=60)
    p.ball("bark", (.2, .27, .19), (0, .28, 0), seg=18, rings=12)
    p.ball("cream", (.14, .19, .1), (0, .23, .11), seg=14, rings=9)
    for r in range(3):
        for k in range(3 - r % 2):
            p.ball("wood_l", (.025, .018, .012), ((k - (2 - r % 2) / 2) * .075, .14 + .07 * r, .2 - .006 * r), seg=6, rings=4)
    p.ball("bark", (.2, .16, .17), (0, .5, 0), seg=18, rings=10)
    for s in (-1, 1):
        p.disc("cream", .1, .03, (s * .085, .5, .15), (80, 0, s * -10), 16, .01)
        p.ball("sun", (.066, .066, .02), (s * .085, .5, .172), seg=14, rings=8)
        p.ball("black", (.036, .036, .014), (s * .08, .5, .188), seg=12, rings=7)
        p.ball("white", (.012, .012, .006), (s * .08 + .014, .516, .2), seg=6, rings=4)
        p.lathe("bark", [(.05, 0), (0, .14)], 6, M=aim((s * .12, .6, .02), (s * .19, .74, .0)))
        p.ball("wood_dd", (.05, .19, .12), (s * .19, .28, -.02), (0, 0, s * 8), 10, 8)
        p.ball("gold_d", (.05, .025, .07), (s * .07, .015, .06), seg=8, rings=5)
    p.lathe("gold_d", [(.03, 0), (0, .07)], 6, M=aim((0, .46, .165), (0, .4, .23)))
    return [p]
