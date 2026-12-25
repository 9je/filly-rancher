"""Canterlot's models (docs/AREA_CANTERLOT.md). Run by build_game_props.py, in its namespace.

Walls stand on z 0 with the room before them at +z; a bay is 6 wide and 12 high, middled on x 0.
What a pony wears is made on her: her own space, face toward -z, y up, and put on at 0.
A part named Hit is what you bump into: the game makes it solid and does not draw it."""

BAY, HIGH = 6.0, 12.0
SEVEN = ["red", "orange", "sun", "leaf", "sky", "night", "grape_l"]


def arch_pts(w, y0, y1, n=10):
    """A tall opening with a round head, w wide, from y0 to y1, counter-clockwise from its left foot."""
    r = w / 2
    return [(-r, y0), (r, y0)] + [(r * math.cos(math.pi * i / n), y1 - r + r * math.sin(math.pi * i / n)) for i in range(n + 1)]


def arch_frame(p, key, w, y0, y1, t, d, z, foot=False):
    """A moulding round an arch: t wide, d deep."""
    a, b = arch_pts(w, y0, y1), arch_pts(w + 2 * t, y0 - (0 if foot else t), y1 + t)
    a, b = a[1:] + a[:1], b[1:] + b[:1]
    n = len(a)
    v = [(x, y, z) for x, y in a] + [(x, y, z) for x, y in b] + [(x, y, z + d) for x, y in a] + [(x, y, z + d) for x, y in b]
    f = []
    for i in range(n - 1 if foot else n):
        j = (i + 1) % n
        f += [[2 * n + i, 3 * n + i, 3 * n + j, 2 * n + j], [i, j, n + j, n + i][::1], [i, 2 * n + i, 2 * n + j, j], [n + i, n + j, 3 * n + j, 3 * n + i]]
    p.add(v, f, key)


def wall_hole(p, key, w, h, hole, z):
    """A flat wall w by h with an arched hole in it, facing +z at z (and -z with rev)."""
    ow, y0, y1 = hole
    r, n = ow / 2, 10
    head = [(r * math.cos(math.pi * i / n), y1 - r + r * math.sin(math.pi * i / n)) for i in range(n + 1)]
    v, f = [], []

    def quad(a, b, c, d):
        k = len(v)
        v.extend([(x, y, z) for x, y in (a, b, c, d)])
        f.append([k, k + 1, k + 2, k + 3])
    quad((-w / 2, 0), (-r, 0), (-r, y1 - r), (-w / 2, y1 - r))
    quad((r, 0), (w / 2, 0), (w / 2, y1 - r), (r, y1 - r))
    if y0 > 0:
        quad((-r, 0), (r, 0), (r, y0), (-r, y0))
    for i in range(n):
        (x0, a0), (x1, a1) = head[i], head[i + 1]
        quad((x1, a1), (x0, a0), (x0, h), (x1, h))
    quad((r, y1 - r), (w / 2, y1 - r), (w / 2, h), (r, h))
    quad((-w / 2, y1 - r), (-r, y1 - r), (-r, h), (-w / 2, h))
    p.add(v, f, key)


def flip(p, M):
    """All of p so far, again, through M (for a wall's other face)."""
    v, f, m = [q.copy() for q in p.v], [list(q) for q in p.f], [p.mats[k] for k in p.m]
    p.add(v, f, m, M)


def merge(p, q, M=None):
    p.add(q.v, q.f, [q.mats[k] for k in q.m], M)


def sheet(p, key, fn, nu, nv, thick=.02, edge=None):
    """Cloth: fn(u, v) over 0..1, both sides, a row of `edge` color along v = 1."""
    v = [Vector(fn(i / nu, j / nv)) for j in range(nv + 1) for i in range(nu + 1)]
    W = nu + 1
    ns = []
    for j in range(nv + 1):
        for i in range(nu + 1):
            a, b = v[j * W + min(i + 1, nu)] - v[j * W + max(i - 1, 0)], v[min(j + 1, nv) * W + i] - v[max(j - 1, 0) * W + i]
            c = a.cross(b)
            ns.append(c.normalized() if c.length > 1e-9 else Vector((0, 1, 0)))
    f, ks = [], []
    N = len(v)
    for j in range(nv):
        for i in range(nu):
            a = j * W + i
            f.append([a, a + 1, a + W + 1, a + W])
            f.append([N + a, N + a + W, N + a + W + 1, N + a + 1])
            ks += [edge if edge and j == nv - 1 else key] * 2
    for i in range(nu):
        a = nv * W + i
        f.append([a, a + 1, N + a + 1, N + a])
        f.append([i, N + i, N + i + 1, i + 1])
        ks += [edge or key, key]
    for j in range(nv):
        for a in (j * W, j * W + nu):
            f.append([a, a + W, N + a + W, N + a])
            ks.append(key)
    p.add(v + [q - n * thick for q, n in zip(v, ns)], f, ks)


def sun_disc(p, at, r, rot=(0, 0, 0), rays=12, face="gold_l", ray="gold"):
    """The sun on everything here: a round face with rays, facing +z."""
    M = xf(at, rot)
    pts = []
    for i in range(rays * 2):
        a = math.pi * i / rays
        q = r * (1.0 if i % 2 == 0 else .68)
        pts.append((math.sin(a) * q, math.cos(a) * q))
    p.plate(ray, pts, r * .16, M=M, bevel=r * .04)
    p.lathe(face, [(0, 0), (r * .55, 0), (r * .5, r * .16), (r * .3, r * .24), (0, r * .27)], 18, M=M @ xf((0, 0, r * .06), (90, 0, 0)))


def pilaster(p, x, z=0, h=HIGH, d=.34, w=.62):
    p.box("pearl_d", (w + .22, .9, d + .16), (x, .45, z + d / 2), bevel=.05)
    p.box("gold", (w + .28, .1, d + .22), (x, .95, z + d / 2), bevel=.03)
    p.box("pearl", (w, h - 2.6, d), (x, 1.0 + (h - 2.6) / 2, z + d / 2), bevel=.05)
    for s in (-1, 1):
        p.box("pearl_d", (.08, h - 3.4, .05), (x + s * .15, 1.2 + (h - 3.4) / 2, z + d + .01), bevel=.02)
    y = h - 1.6
    p.box("gold", (w + .1, .12, d + .08), (x, y, z + d / 2), bevel=.03)
    for s in (-1, 1):
        p.lathe("gold", [(0, -.06), (.2, -.06), (.2, .06), (0, .06)], 12, (x + s * (w / 2 + .02), y + .3, z + d / 2 + .1), (90, 0, 0))
        p.ball("gold_l", .09, (x + s * (w / 2 + .02), y + .3, z + d / 2 + .2), seg=8, rings=5)
    p.box("pearl", (w + .3, .5, d + .16), (x, y + .34, z + d / 2), bevel=.05)
    p.box("gold_d", (w + .46, .14, d + .3), (x, y + .64, z + d / 2), bevel=.03)


def cornice(p, w, z=0, h=HIGH, s=1.0):
    for y, d, k, t in ((h - .85, .30, "gold", .10), (h - .60, .36, "pearl", .40), (h - .25, .52, "pearl_d", .30), (h - .04, .60, "gold", .12)):
        p.box(k, (w, t, d), (0, y, z + s * d / 2), bevel=0)


def swag(p, key, dark, w, y0, y1, z):
    """Drawn curtains either side of a window, and the looped piece over it."""
    for s in (-1, 1):
        def fn(u, v, s=s):
            pull = .62 * math.exp(-((v - .62) / .16) ** 2)
            x = s * (w / 2 + .42 - u * (.95 - pull * .8))
            return (x, y1 - v * (y1 - y0), z + .16 + .07 * math.cos(u * 15.0) * (1 - .5 * pull))
        sheet(p, key, fn, 12, 10, .02, "gold")
        p.ring("gold", .17, .05, (s * (w / 2 + .30), y1 - .62 * (y1 - y0), z + .18), seg=10, rs=5)
    for i in range(3):
        x0 = (i - 1.5) * (w + 1.0) / 3

        def fn2(u, v, x0=x0):
            return (x0 + u * (w + 1.0) / 3, y1 + .25 - v * (.25 + .85 * math.sin(math.pi * u)), z + .26 + .10 * math.sin(math.pi * v))
        sheet(p, dark, fn2, 8, 5, .02, "gold")
    p.tube("gold", [(-w / 2 - .7, y1 + .28, z + .24), (w / 2 + .7, y1 + .28, z + .24)], .07, 8, 1)
    for s in (-1, 1):
        p.ball("gold_l", .14, (s * (w / 2 + .74), y1 + .28, z + .24), seg=9, rings=6)


def panes(p, w, y0, y1, z, back=False):
    """Stained glass in an arch: long leaves of color round a sun, lit from behind."""
    o = arch_pts(w, y0, y1)
    p.add([(x, y, z) for x, y in o], [list(range(len(o)))[::-1] if back else list(range(len(o)))], "pane_v")
    s = -1 if back else 1
    zz = z + s * .02
    r = w / 2
    cy = y1 - r
    p.disc("pane", r * .5, .03, (0, cy, zz), (90 * s, 0, 0), seg=18, bevel=0)
    for i in range(3):
        x = (i - 1) * w / 3
        h = cy - r * .72 - y0 - .25
        key = ["pane", "pane_v", "pane"][i]
        p.box(key, (w / 3 - .16, h, .03), (x, y0 + .15 + h / 2, zz), bevel=0)
        p.plate("pane_v" if key == "pane" else "pane", [(0, -.42), (.24, 0), (0, .42), (-.24, 0)], .03, (x, y0 + .15 + h * .62, zz + s * .02), bevel=0)
    for i in range(4):
        x = (i - 1.5) * w / 3
        p.box("gold_d", (.07, cy - y0, .07), (x * .985, y0 + (cy - y0) / 2, zz + s * .02), bevel=0)
    for y in (y0 + (cy - y0) * .34, cy - r * .66):
        p.box("gold_d", (w, .07, .07), (0, y, zz + s * .02), bevel=0)
    p.ring("gold_d", r * .52, .04, (0, cy, zz + s * .02), (90, 0, 0), seg=18, rs=4)
    for i in range(7):
        a = math.pi * i / 6
        p.beam("gold_d", (math.cos(a) * r * .52, cy + math.sin(a) * r * .52, zz + s * .02), (math.cos(a) * r * .98, cy + math.sin(a) * r * .98, zz + s * .02), .05, .05, 0)


# --- walls -------------------------------------------------------------------------------------

@model("ga_bay")
def _():
    """A wall of the palace with a long window: curtains inside (+z), bare stone outside (-z -.5)."""
    p = Part("Wall")
    hole = (2.7, 1.5, 9.0)
    wall_hole(p, "pearl", BAY, HIGH, hole, 0)
    flip(p, xf((0, 0, -.5), (0, 180, 0)))
    arch_frame(p, "gold", 2.7, 1.5, 9.0, .16, .14, 0)
    arch_frame(p, "pearl_d", 2.7, 1.5, 9.0, .26, .2, -.7)
    panes(p, 2.7, 1.5, 9.0, -.18)
    panes(p, 2.7, 1.5, 9.0, -.32, True)
    p.box("pearl_d", (BAY, 1.0, .12), (0, .5, .06), bevel=.03)
    p.box("gold", (BAY, .1, .18), (0, 1.03, .09), bevel=.03)
    for s in (-1, 1):
        p.plate("pearl_d", round_rect(.9, 5.2, .12), .06, (s * 2.05, 5.4, .02), bevel=.03)
    swag(p, "grape_l", "grape", 2.7, 1.15, 9.15, .1)
    cornice(p, BAY)
    cornice(p, BAY, -.5, s=-1)
    pilaster(p, -BAY / 2)
    M = xf((0, 0, -.5), (0, 180, 0))
    q = Part("q")
    pilaster(q, BAY / 2)
    q.box("pearl_d", (BAY, 1.0, .2), (0, .5, .1), bevel=.03)
    merge(p, q, M)
    return [p]


@model("ga_bay_plain")
def _():
    """The same wall without a window: a tapestry inside, blank stone outside for other doors."""
    p = Part("Wall")
    for z, r in ((0, 0), (-.5, 180)):
        p.add([(-3, 0, 0), (3, 0, 0), (3, HIGH, 0), (-3, HIGH, 0)], [[0, 1, 2, 3]], "pearl", xf((0, 0, z), (0, r, 0)))
    p.box("pearl_d", (BAY, 1.0, .12), (0, .5, .06), bevel=.03)
    p.box("gold", (BAY, .1, .18), (0, 1.03, .09), bevel=.03)

    def hang(u, v):
        x = (u - .5) * 2.9
        return (x, 9.0 - v * (6.3 + .5 * (1 - abs(u - .5) * 2)), .16 + .04 * math.cos(u * 13))
    sheet(p, "grape", hang, 14, 8, .02, "gold")
    p.tube("gold", [(-1.75, 9.05, .18), (1.75, 9.05, .18)], .08, 8, 1)
    for s in (-1, 1):
        p.ball("gold_l", .16, (s * 1.8, 9.05, .18), seg=9, rings=6)
        p.plate("grape_l", [(s * 1.2, 8.6), (s * 1.28, 8.6), (s * 1.28, 3.3), (s * 1.2, 3.3)], .03, (0, 0, .24), bevel=0)
    sun_disc(p, (0, 6.6, .26), .95)
    for k, (y, w) in enumerate(((4.7, .8), (4.2, .55), (3.75, .3))):
        p.box("gold", (w * 1.6, .12, .05), (0, y, .24), bevel=.02)
    cornice(p, BAY)
    cornice(p, BAY, -.5, s=-1)
    pilaster(p, -BAY / 2)
    q = Part("q")
    q.box("pearl_d", (BAY, 1.0, .2), (0, .5, .1), bevel=.03)
    pilaster(q, BAY / 2)
    merge(p, q, xf((0, 0, -.5), (0, 180, 0)))
    return [p]


@model("ga_bay_door")
def _():
    """A great doorway, both faces the same; its two leaves are ga_leaf."""
    p = Part("Wall")
    wall_hole(p, "pearl", BAY, HIGH, (3.6, 0, 6.2), 0)
    arch_frame(p, "gold", 3.6, 0, 6.2, .24, .3, 0, True)
    arch_frame(p, "gold_l", 3.95, 0, 6.38, .07, .38, 0, True)
    for s in (-1, 1):
        p.box("pearl_d", (.75, 1.0, .12), (s * 2.6, .5, .06), bevel=.03)
        p.box("gold", (.75, .1, .18), (s * 2.6, 1.03, .09), bevel=.03)
    sun_disc(p, (0, 8.0, .1), 1.25, rays=16)
    for s in (-1, 1):
        p.tube("gold", [(s * 1.3, 7.7, .1), (s * 2.0, 8.3, .12), (s * 2.5, 7.8, .1), (s * 2.2, 7.4, .1), (s * 1.95, 7.7, .1)], (.1, .05), 7, 3)
    cornice(p, BAY)
    pilaster(p, -BAY / 2)
    flip(p, xf((0, 0, -.5), (0, 180, 0)))
    a = arch_pts(3.6, 0, 6.2)
    n = len(a)
    p.add([(x, y, 0) for x, y in a] + [(x, y, -.5) for x, y in a], [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(1, n)], "pearl_d")
    return [p]


@model("ga_leaf")
def _():
    """One leaf of the great door, hinged on the origin, opening's width 1.8 toward +x."""
    p = Part("Leaf")
    n = 8
    pts = [(.02, .03), (1.78, .03)] + [(1.8 - 1.8 * math.cos(math.pi / 2 * (1 + i / n)) - 1.8 * 1.0 + 1.78 - 1.78, 0) for i in range(0)]
    pts += [(1.8 + 1.78 * math.cos(math.pi / 2 + math.pi / 2 * i / n), 4.4 + 1.78 * math.sin(math.pi / 2 + math.pi / 2 * i / n)) for i in range(n + 1)]
    p.plate("violet", pts, .16, bevel=.03)
    for z in (.1, -.1):
        p.plate("gold", round_rect(1.25, 1.3, .1), .05, (.92, .95, z), bevel=.02)
        p.plate("violet_l", round_rect(1.05, 1.1, .08), .07, (.92, .95, z), bevel=.02)
        p.plate("gold", round_rect(1.25, 2.2, .1), .05, (.92, 3.0, z), bevel=.02)
        p.plate("violet_l", round_rect(1.05, 2.0, .08), .07, (.92, 3.0, z), bevel=.02)
        sun_disc(p, (.92, 3.1, z + (.03 if z > 0 else -.03)), .42, (0, 0 if z > 0 else 180, 0), 10)
        p.ring("gold_l", .13, .035, (1.6, 1.95, z * 1.3), (90, 0, 0), seg=12, rs=5)
    return [p]


@model("ga_front")
def _():
    """The palace front, 48 wide: the great doorway in a gate house, two long wings of lit windows,
    a balustrade along the top. Faces +z; the hall is behind it."""
    p = Part("Front")
    q = Part("q")
    wall_hole(q, "pearl", 9, 15, (4.4, 0, 7.4), 0)
    merge(p, q, xf((0, 0, 1.0)))
    for s in (-1, 1):
        p.box("pearl", (.1, 15, 1.2), (s * 4.45, 7.5, .5), bevel=0)
    a = arch_pts(4.4, 0, 7.4)
    n = len(a)
    p.add([(x, y, 1.0) for x, y in a] + [(x, y, -.5) for x, y in a], [[i, i + n, (i + 1) % n + n, (i + 1) % n] for i in range(1, n)], "pearl_d")
    arch_frame(p, "gold", 4.4, 0, 7.4, .34, .3, 1.0, True)
    arch_frame(p, "gold_l", 4.9, 0, 7.65, .08, .42, 1.0, True)
    sun_disc(p, (0, 10.4, 1.15), 1.9, rays=20)
    for s in (-1, 1):
        q = Part("q")
        pilaster(q, 0, 0, 14.4, .5, .9)
        merge(p, q, xf((s * 3.9, 0, 1.0)))
        p.tube("gold", [(s * 2.0, 9.6, 1.1), (s * 2.7, 10.7, 1.15), (s * 3.25, 10.0, 1.1), (s * 2.9, 9.4, 1.1), (s * 2.6, 9.8, 1.1)], (.14, .06), 7, 3)
    for y, d, k, t in ((13.6, .5, "gold", .14), (14.0, .6, "pearl", .6), (14.45, .9, "pearl_d", .4), (14.72, 1.0, "gold", .16)):
        p.box(k, (9.4 + d, t, d + .9), (0, y, .9), bevel=.03)
    p.plate("pearl", [(-4.9, 14.8), (4.9, 14.8), (0, 17.6)], 1.0, (0, 0, .8), bevel=.08)
    p.tube("gold", [(-5.1, 14.85, 1.35), (0, 17.75, 1.35), (5.1, 14.85, 1.35)], .16, 7, 1)
    sun_disc(p, (0, 15.8, 1.35), .75, rays=12)
    p.ball("gold_l", .4, (0, 18.0, .9), seg=12, rings=8)
    for s in (-1, 1):
        for i in range(3):
            q = Part("q")
            hole = (2.7, 1.5, 9.0)
            wall_hole(q, "pearl", 6.5, HIGH, hole, 0)
            arch_frame(q, "pearl_d", 2.7, 1.5, 9.0, .3, .22, 0)
            arch_frame(q, "gold", 2.75, 1.5, 9.02, .1, .28, 0)
            panes(q, 2.7, 1.5, 9.0, -.18)
            q.box("pearl_d", (6.5, 1.2, .3), (0, .6, .15), bevel=.04)
            q.box("pearl_d", (3.4, .22, .5), (0, 1.36, .22), bevel=.05)
            cornice(q, 6.5)
            pilaster(q, 3.25, d=.45, w=.8)
            for k in range(9):
                x = -3.25 + .36 + k * .72
                q.lathe("pearl", [(.1, 12.05), (.15, 12.3), (.07, 12.6), (.13, 12.8)], 6, (x, 0, .3))
            q.box("pearl_d", (6.5, .16, .42), (0, 12.88, .3), bevel=.04)
            merge(p, q, xf((s * (4.5 + 3.25 + i * 6.5), 0, 0)) if s > 0 else xf((s * (4.5 + 3.25 + i * 6.5), 0, 0)))
    p.box("pearl_d", (48, HIGH, .2), (0, HIGH / 2, -.5), bevel=0) if False else None
    return [p]


@model("ga_column")
def _():
    p = Part("Column")
    p.box("pearl_d", (1.3, .4, 1.3), (0, .2, 0), bevel=.06)
    p.lathe("pearl", [(.62, .4), (.66, .5), (.62, .64), (.5, .7), (.46, .9), (.44, 4), (.38, 9.3)], 16)
    p.lathe("gold", [(.5, .68), (.55, .74), (.5, .82)], 16)
    p.lathe("gold", [(.38, 9.2), (.46, 9.3), (.40, 9.42), (.44, 9.6), (.62, 10.1), (.7, 10.3)], 16)
    for i in range(8):
        a = 360 * i / 8
        p.leaf("gold_l", .8, .34, (.42 * math.sin(math.radians(a)), 9.5, .42 * math.cos(math.radians(a))), (16, a, 0), .5, rows=3)
    p.box("pearl_d", (1.5, .3, 1.5), (0, 10.4, 0), bevel=.05)
    p.box("pearl", (1.2, 1.5, 1.2), (0, 11.25, 0), bevel=.04)
    return [p]


def ceiling(p, w, l, nx, nz, ring):
    """Painted panels between gold ribs, facing down, y 0 at the underside."""
    dx, dz = w / nx, l / nz
    for i in range(nx):
        for j in range(nz):
            x, z = -w / 2 + (i + .5) * dx, -l / 2 + (j + .5) * dz
            k = "violet_l" if (i + j) % 2 else "sky"
            p.add([(x - dx / 2, 0, z - dz / 2), (x + dx / 2, 0, z - dz / 2), (x + dx / 2, 0, z + dz / 2), (x - dx / 2, 0, z + dz / 2)], [[0, 1, 2, 3]], "pearl_d", xf((0, .5, 0)))
            p.add([(-dx * .36, 0, -dz * .36), (dx * .36, 0, -dz * .36), (dx * .36, 0, dz * .36), (-dx * .36, 0, dz * .36)], [[0, 1, 2, 3]], k, xf((x, .46, z)))
            p.lathe("gold", [(0, 0), (.4, .06), (.3, .14), (0, .16)][::1], 10, (x, .3, z))
    for i in range(nx + 1):
        p.box("pearl", (.5, .5, l), (-w / 2 + i * dx, .25, 0), bevel=0)
        p.box("gold", (.18, .08, l), (-w / 2 + i * dx, -.03, 0), bevel=0)
    for j in range(nz + 1):
        p.box("pearl", (w, .5, .5), (0, .25, -l / 2 + j * dz), bevel=0)
        p.box("gold", (w, .08, .18), (0, -.03, -l / 2 + j * dz), bevel=0)


@model("ga_ceiling_hall")
def _():
    p = Part("Ceiling")
    ceiling(p, 18, 30, 3, 5, False)
    return [p]


@model("ga_ceiling_ball")
def _():
    p = Part("Ceiling")
    ceiling(p, 30, 36, 5, 6, True)
    return [p]


# --- floors ------------------------------------------------------------------------------------

def tiles(p, w, l, s, a, b, y=0.0, z0=0.0, skip=None):
    nx, nz = round(w / s), round(l / s)
    for i in range(nx):
        for j in range(nz):
            x, z = -w / 2 + i * s, z0 - l / 2 + j * s
            if skip and skip(x + s / 2, z + s / 2):
                continue
            p.add([(x, y, z), (x, y, z + s), (x + s, y, z + s), (x + s, y, z)], [[0, 1, 2, 3]], a if (i + j) % 2 else b)


def flat_ring(p, key, r0, r1, y, n=48, at=(0, 0), a0=0, a1=360):
    v, f = [], []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        v += [(at[0] + math.sin(a) * r0, y, at[1] + math.cos(a) * r0), (at[0] + math.sin(a) * r1, y, at[1] + math.cos(a) * r1)]
    for i in range(n):
        f.append([2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2])
    p.add(v, f, key)


def flat_poly(p, key, pts, y):
    area = sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))
    p.add([(x, y, z) for x, z in (pts if area < 0 else pts[::-1])], [list(range(len(pts)))], key)


@model("ga_floor_hall")
def _():
    """18 by 30: pale checks, and a violet runner with gold edges down the middle."""
    p = Part("Floor")
    tiles(p, 18, 30, 1.5, "pearl", "pearl_d")
    for w, k, y in ((4.2, "gold", .012), (3.9, "grape", .02), (3.1, "gold", .026), (3.0, "grape_l", .032)):
        p.add([(-w / 2, y, -15), (-w / 2, y, 15), (w / 2, y, 15), (w / 2, y, -15)], [[0, 1, 2, 3]], k)
    for i in range(10):
        flat_poly(p, "gold", [(x * .5, -13.5 + i * 3 + z * .5) for x, z in star_pts(1, .45, 6)], .038)
    return [p]


@model("ga_floor_ball")
def _():
    """30 by 36: checks round the walls, and the dancers' floor: a great sun nine out from its middle."""
    p = Part("Floor")
    tiles(p, 30, 36, 1.5, "pearl", "pearl_d", 0)
    flat_ring(p, "gold", 0, 11.6, .010, 64)
    flat_ring(p, "violet_l", 0, 11.35, .016, 64)
    flat_ring(p, "pearl", 0, 10.4, .022, 64)
    for i in range(24):
        flat_ring(p, "gold" if i % 2 else "violet", 10.6, 11.15, .024, 3, a0=i * 15 + 2, a1=i * 15 + 13)
    for i in range(16):
        a = math.tau * i / 16
        r = 10.0 if i % 2 == 0 else 8.2
        w = .20 if i % 2 == 0 else .15
        flat_poly(p, "sun_l" if i % 2 == 0 else "violet_l", [(math.sin(a - w) * 3.3, math.cos(a - w) * 3.3), (math.sin(a) * r, math.cos(a) * r), (math.sin(a + w) * 3.3, math.cos(a + w) * 3.3)], .028)
    flat_ring(p, "gold", 0, 3.6, .034, 40)
    flat_ring(p, "sun_l", 0, 3.3, .040, 40)
    flat_ring(p, "gold", 1.9, 2.1, .046, 40)
    return [p]


@model("ga_floor_court")
def _():
    """48 by 36 of forecourt: rings of paving round the fountain's place (0, 0), grass at its sides."""
    p = Part("Floor")
    p.add([(-24, 0, -18), (-24, 0, 18), (24, 0, 18), (24, 0, -18)], [[0, 1, 2, 3]], "leaf")
    p.add([(-5, .01, -18), (-5, .01, 18), (5, .01, 18), (5, .01, -18)], [[0, 1, 2, 3]], "pearl")
    p.add([(-24, .008, -18), (-24, .008, -12.6), (24, .008, -12.6), (24, .008, -18)], [[0, 1, 2, 3]], "pearl")
    flat_ring(p, "pearl_d", 0, 11.4, .014, 48)
    flat_ring(p, "pearl", 0, 11.0, .018, 48)
    for r0, r1, n, o in ((8.6, 10.6, 32, 0), (6.2, 8.2, 24, 1), (4.0, 5.8, 16, 0)):
        for i in range(n):
            if (i + o) % 2:
                flat_ring(p, "pearl_d", r0, r1, .022, 3, a0=360 * i / n + .8, a1=360 * (i + 1) / n - .8)
    for s in (-1, 1):
        for i in range(12):
            z = -17 + i * 3
            p.add([(s * 4.4 - .35, .02, z), (s * 4.4 - .35, .02, z + 2), (s * 4.4 + .35, .02, z + 2), (s * 4.4 + .35, .02, z)], [[0, 1, 2, 3]], "gold")
    return [p]


@model("ga_floor_garden")
def _():
    """52 by 50 of evening garden: a pale walk down the middle and across, lawns, beds of flowers."""
    p = Part("Floor")
    p.add([(-26, 0, -25), (-26, 0, 25), (26, 0, 25), (26, 0, -25)], [[0, 1, 2, 3]], "leaf")
    for i in range(13):
        if i % 2:
            p.add([(-26 + i * 4, .004, -25), (-26 + i * 4, .004, 25), (-22 + i * 4, .004, 25), (-22 + i * 4, .004, -25)], [[0, 1, 2, 3]], "leaf_l")

    def walk(x0, x1, z0, z1, y):
        p.add([(x0 - .25, y, z0 - .25), (x0 - .25, y, z1 + .25), (x1 + .25, y, z1 + .25), (x1 + .25, y, z0 - .25)], [[0, 1, 2, 3]], "gold_l")
        p.add([(x0, y + .006, z0), (x0, y + .006, z1), (x1, y + .006, z1), (x1, y + .006, z0)], [[0, 1, 2, 3]], "pearl")
        nx, nz = max(1, round((x1 - x0) / 1.6)), max(1, round((z1 - z0) / 1.6))
        for i in range(nx):
            for j in range(nz):
                if (i + j) % 2:
                    a, b = x0 + (x1 - x0) * i / nx, z0 + (z1 - z0) * j / nz
                    c, d = x0 + (x1 - x0) * (i + 1) / nx, z0 + (z1 - z0) * (j + 1) / nz
                    p.add([(a, y + .012, b), (a, y + .012, d), (c, y + .012, d), (c, y + .012, b)], [[0, 1, 2, 3]], "pearl_d")
    walk(-26, 26, -3, 3, .01)
    walk(-4.5, 4.5, -25, 25, .02)
    walk(-26, 26, 20, 25, .015)
    return [p]


# --- outside -----------------------------------------------------------------------------------

def roof_cone(p, key, dark, r, y, h, seg=16, at=(0, 0, 0)):
    p.lathe(key, [(r * 1.12, y - .1), (r * 1.16, y + .1), (r * .98, y + h * .12), (r * .72, y + h * .34), (r * .40, y + h * .62), (r * .14, y + h * .88), (0, y + h)], seg, at,
            keys=["gold", dark, key, dark, key, dark])
    p.lathe("gold", [(.16, y + h - .5), (.2, y + h), (.06, y + h + .3), (.18, y + h + .55), (.0, y + h + 1.5)], 8, at)


@model("ga_tower")
def _():
    """A round tower, 30 to its tip: white, gold bands, lit slits, a violet cap."""
    p = Part("Tower")
    p.lathe("pearl", [(3.4, -14), (3.1, -2), (2.8, 0), (2.6, 14), (2.6, 15.4), (3.5, 16.6), (3.5, 18.2), (3.1, 18.2)], 20)
    for y, r in ((-.1, 2.95), (7, 2.8), (14, 2.72), (18.2, 3.6)):
        p.lathe("gold", [(r - .15, y - .16), (r, y - .1), (r, y + .1), (r - .15, y + .16)], 20)
    for lvl, y in enumerate((2.6, 9.4)):
        for i in range(6):
            a = 360 * i / 6 + lvl * 30
            q = Part("q")
            o = arch_pts(.8, 0, 2.4, 6)
            q.plate("gold_d", [(x * 1.35, yy * 1.08 - .1) for x, yy in o], .1, bevel=.02)
            q.plate("pane", o, .16, bevel=.02)
            r = 2.78 - .014 * y
            merge(p, q, xf((math.sin(math.radians(a)) * r, y, math.cos(math.radians(a)) * r), (0, a, 0)))
    for i in range(12):
        a = math.tau * i / 12
        p.box("pearl_d", (.7, .8, .4), (math.sin(a) * 3.35, 18.6, math.cos(a) * 3.35), (0, math.degrees(a), 0), .06)
    p.lathe("pearl", [(2.4, 18), (2.3, 21.6)], 18)
    for i in range(6):
        a = 360 * i / 6
        q = Part("q")
        q.plate("pane", arch_pts(.9, 0, 2.2, 6), .12, bevel=.02)
        merge(p, q, xf((math.sin(math.radians(a)) * 2.36, 18.9, math.cos(math.radians(a)) * 2.36), (0, a, 0)))
    roof_cone(p, "violet", "violet_d", 2.5, 21.6, 9.0, 18)
    return [p]


@model("ga_spire")
def _():
    """A slim one that hangs off a bigger: 20 to its tip."""
    p = Part("Spire")
    p.lathe("pearl", [(0, -7), (.5, -5.6), (1.6, -3.2), (1.7, -2.6), (1.5, -2.4), (1.42, 8.0), (1.9, 9.0), (1.9, 9.9), (1.6, 9.9)], 14)
    for y, r in ((-2.6, 1.8), (3.2, 1.55), (9.9, 2.0)):
        p.lathe("gold", [(r - .12, y - .12), (r, y - .08), (r, y + .08), (r - .12, y + .12)], 14)
    for i in range(4):
        q = Part("q")
        q.plate("pane", arch_pts(.7, 0, 2.1, 6), .14, bevel=.02)
        for y in (-.6, 5.0):
            a = 90 * i + (45 if y > 0 else 0)
            merge(p, q, xf((math.sin(math.radians(a)) * 1.46, y, math.cos(math.radians(a)) * 1.46), (0, a, 0)))
    roof_cone(p, "gold", "gold_d", 1.62, 9.9, 7.0, 14)
    return [p]


@model("ga_dome")
def _():
    """The great dome over the ballroom, foot at y 0, 9 out."""
    p = Part("Dome")
    p.lathe("pearl", [(9, 0), (9, 2.6), (8.4, 2.6)], 32)
    p.lathe("gold", [(9.0, 2.4), (9.4, 2.5), (9.4, 2.8), (8.6, 2.9)], 32)
    prof = [(8.6 * math.cos(math.pi / 2 * i / 9) + .2, 2.8 + 7.6 * math.sin(math.pi / 2 * i / 9)) for i in range(9)]
    p.staves(["violet", "violet_l"], prof, 16, .16, .05)
    for i in range(12):
        a = 360 * i / 12
        q = Part("q")
        q.plate("pane", arch_pts(1.5, .3, 2.1, 6), .12, bevel=.02)
        merge(p, q, xf((math.sin(math.radians(a)) * 9.0, 0, math.cos(math.radians(a)) * 9.0), (0, a, 0)))
    p.lathe("pearl", [(1.9, 9.8), (1.7, 12.4)], 14)
    for i in range(6):
        a = 360 * i / 6
        q = Part("q")
        q.plate("pane", arch_pts(.8, 0, 1.7, 6), .1, bevel=.02)
        merge(p, q, xf((math.sin(math.radians(a)) * 1.78, 10.5, math.cos(math.radians(a)) * 1.78), (0, a, 0)))
    roof_cone(p, "gold", "gold_d", 1.9, 12.4, 4.6, 14)
    return [p]


@model("ga_cliff")
def _():
    """The mountain it stands on: a lavender crag, flat on top (y 0), 26 across and 34 deep down."""
    p = Part("Cliff", sharp=22)
    rng = random.Random(5)
    n = 22
    levels = [(0, 1.0), (-1.2, 1.06), (-5, .98), (-6, 1.05), (-13, .84), (-14.4, .92), (-22, .62), (-34, .30)]
    jag = [rng.uniform(.82, 1.12) for _ in range(n)]
    v, f, ks = [], [], []
    for y, k in levels:
        for i in range(n):
            a = math.tau * i / n
            r = 13 * k * (jag[i] if y < 0 else (jag[i] * .5 + .5)) * rng.uniform(.96, 1.04)
            v.append((math.sin(a) * r, y + (rng.uniform(-.8, .8) if y < -2 else 0), math.cos(a) * r))
    for j in range(len(levels) - 1):
        for i in range(n):
            b = (i + 1) % n
            f.append([j * n + i, (j + 1) * n + i, (j + 1) * n + b, j * n + b])
            ks.append(["leaf", "pearl_s", "night_l", "pearl_s", "violet_l", "pearl_s", "night_l"][j] if (i * 7 + j) % 5 else "violet_l")
    f.append([i for i in range(n)])
    ks.append("leaf")
    p.add(v, f, ks)
    return [p]


@model("ga_fall")
def _():
    """A long waterfall, 5 wide and 40 down from the origin, bowed out toward +z."""
    p = Part("Fall", sharp=60)
    rng = random.Random(3)
    x = -2.5
    i = 0
    while x < 2.4:
        w = rng.uniform(.35, .8)
        k = ["water_l", "water_ll", "white", "water_l", "water"][i % 5]
        d = rng.uniform(0, .5)
        L = rng.uniform(34, 40)

        def fn(u, v, x=x, w=w, d=d, L=L):
            y = -L * v ** 1.6
            return (x + (u - .5) * w * (1 + .5 * v) + .25 * math.sin(v * 7 + x), y, .4 + d + 2.6 * min(1, v * 5) ** .5 + .5 * v)
        sheet(p, k, fn, 2, 12, .06)
        x += w * .72
        i += 1
    p.puffs("white", [((rng.uniform(-3, 3), -37 + rng.uniform(-1, 1.6), 3.4 + rng.uniform(-1.4, 1.4)), rng.uniform(1.2, 2.2)) for _ in range(9)], 10, 7)
    return [p]


@model("ga_cloud")
def _():
    """A bank of the cloud below, 24 across."""
    p = Part("Cloud", sharp=80)
    rng = random.Random(8)
    p.puffs("pink_l", [((rng.uniform(-9, 9), rng.uniform(-1.6, -.4), rng.uniform(-5, 5)), (rng.uniform(3, 4.6), rng.uniform(1.6, 2.3), rng.uniform(3, 4))) for _ in range(5)], 12, 7)
    p.puffs("white", [((rng.uniform(-9, 9), rng.uniform(-.4, .9), rng.uniform(-5, 5)), (rng.uniform(2.4, 4.4), rng.uniform(1.4, 2.2), rng.uniform(2.4, 3.6))) for _ in range(9)], 12, 7)
    return [p]


@model("ga_bridge")
def _():
    """12 of bridge along z, 9 wide, its road at y 0, an arch under it."""
    p = Part("Bridge")
    tiles(p, 9, 12, 1.5, "pearl", "pearl_d")
    for s in (-1, 1):
        p.box("gold", (.3, .03, 12), (s * 3.4, .01, 0), bevel=0)
        o = [(-6, .0), (-6, -5.0)] + [(-4.6 * math.cos(math.pi * i / 10), -5.0 + 3.8 * math.sin(math.pi * i / 10)) for i in range(11)] + [(6, -5.0), (6, .0)]
        p.plate("pearl", o, .5, (s * 4.4, -.02, 0), (0, 90, 0), bevel=.04)
        # (Its top a little over the road's: in one plane, and one palette, they took turns as she walked.)
        p.box("pearl_d", (.8, .32, 12), (s * 4.45, -.14, 0), bevel=.05)
        p.box("gold", (.86, .1, 12), (s * 4.45, -.36, 0), bevel=0)
        p.box("pearl_d", (.42, .16, 12), (s * 4.4, 1.12, 0), bevel=.04)
        for i in range(16):
            p.lathe("pearl", [(.13, .0), (.17, .3), (.08, .65), (.15, 1.05)], 6, (s * 4.4, 0, -5.62 + i * .75))
        p.box("pearl", (.8, 1.5, .8), (s * 4.4, .75, -6 + .4), bevel=.05)
        p.ball("gold", .34, (s * 4.4, 1.75, -6 + .4), seg=12, rings=8)
    for i in range(10):
        a0, a1 = math.pi * i / 10, math.pi * (i + 1) / 10
        p.add([(sx * 4.4, -5.0 + 3.8 * math.sin(a), -4.6 * math.cos(a)) for a in (a0, a1) for sx in (-1, 1)], [[0, 1, 3, 2]], "pearl_s")
    for z in (-5.3, 5.3):
        p.box("pearl", (9, 16, 1.4), (0, -13, z), bevel=.06)
        p.box("pearl_d", (9.5, .5, 1.9), (0, -5.2, z), bevel=.06)
    return [p]


@model("ga_rail")
def _():
    """3 of stone balustrade along x, a post at its -x end."""
    p = Part("Rail")
    p.box("pearl_d", (3, .2, .5), (0, .1, 0), bevel=.04)
    p.box("pearl_d", (3, .16, .44), (0, 1.16, 0), bevel=.05)
    for i in range(4):
        p.lathe("pearl", [(.13, .2), (.18, .42), (.08, .74), (.16, 1.08)], 8, (-1.0 + i * .7, 0, 0))
    p.box("pearl", (.56, 1.36, .56), (-1.5, .68, 0), bevel=.05)
    p.box("gold", (.64, .08, .64), (-1.5, 1.38, 0), bevel=.03)
    p.ball("pearl", .24, (-1.5, 1.62, 0), seg=10, rings=7)
    return [p]


@model("ga_lantern")
def _():
    """A gold lamp post, its globe at 3.3."""
    p = Part("Post")
    p.lathe("gold_d", [(.34, 0), (.36, .1), (.24, .22), (.14, .34)], 12)
    p.lathe("gold", [(.09, .3), (.07, 2.6), (.12, 2.7), (.06, 2.8), (.1, 2.92), (.2, 3.0)], 10)
    p.ball("lamp", .30, (0, 3.26, 0), seg=14, rings=9)
    p.lathe("gold", [(.22, 3.44), (.14, 3.62), (.05, 3.72), (.08, 3.8), (0, 3.95)], 10)
    for s in (-1, 1):
        p.tube("gold", [(0, 2.3, 0), (s * .28, 2.36, 0), (s * .34, 2.62, 0), (s * .2, 2.66, 0)], (.045, .025), 6, 3)
    return [p]


@model("ga_fountain")
def _():
    """Three basins, and seven jets from the top one, a color each: seven streams down into the pool."""
    p = Part("Stone")
    p.lathe("pearl", [(3.5, 0), (3.6, .1), (3.6, .62), (3.72, .7), (3.72, .86), (3.3, .86), (3.25, .5), (0, .45)], 32, keys=["pearl_d", "pearl", "gold", "pearl_d", "pearl", "pearl", "water_l"])
    p.lathe("pearl", [(.8, .4), (.5, .9), (.42, 1.9), (.7, 2.1), (1.9, 2.55), (2.0, 2.7), (1.8, 2.72), (.3, 2.5)], 24, keys=["pearl_d", "pearl", "gold", "pearl", "gold", "pearl_d", "water_l"])
    p.lathe("pearl", [(.34, 2.5), (.26, 3.5), (.4, 3.7), (.95, 3.95), (1.0, 4.08), (.86, 4.08), (.2, 3.95)], 18, keys=["pearl", "gold", "pearl", "gold", "pearl_d", "water_l"])
    p.lathe("gold", [(.16, 3.9), (.12, 4.5), (.22, 4.6), (0, 4.66)], 12)
    sun_disc(p, (0, 5.0, 0), .42, rays=12)
    sun_disc(p, (0, 5.0, 0), .42, (0, 180, 0), 12)
    out = [p]
    w = Part("Water", sharp=70)
    for i, k in enumerate(SEVEN):
        a = math.tau * i / 7
        s, c = math.sin(a), math.cos(a)
        w.tube(k, [(s * .7, 4.05, c * .7), (s * 1.0, 4.2, c * 1.0), (s * 1.35, 3.7, c * 1.35), (s * 1.6, 2.7, c * 1.6)], (.10, .16), 7, 4)
        w.tube(k, [(s * 1.75, 2.72, c * 1.75), (s * 2.1, 2.85, c * 2.1), (s * 2.5, 2.1, c * 2.5), (s * 2.8, .55, c * 2.8)], (.16, .26), 7, 4)
        w.lathe(k, [(0, .56), (.62, .53), (.7, .47)], 12, (s * 2.75, 0, c * 2.75))
        w.ring("white", .42, .05, (s * 2.8, .57, c * 2.8), seg=12, rs=4)
    out.append(w)
    return out


@model("ga_hedge")
def _():
    """3 of clipped hedge along x, 1.5 high, a few white roses in it."""
    p = Part("Hedge")
    p.box("pine", (3.04, 1.4, 1.0), (0, .7, 0), bevel=.16, seg=2)
    rng = random.Random(2)
    for i in range(46):
        x, y = rng.uniform(-1.45, 1.45), rng.uniform(.15, 1.4)
        s = rng.choice((-1, 1))
        top = i % 3 == 0
        at = (x, 1.40, rng.uniform(-.42, .42)) if top else (x, y, s * .5)
        p.leaf(["leaf_d", "leaf", "pine"][i % 3], .3, .2, at, (rng.uniform(-30, 30) if top else 60 * s, rng.uniform(0, 360) if top else 0, rng.uniform(-40, 40)), .2, rows=3)
    for i in range(6):
        s = 1 if i % 2 else -1
        p.ball("white" if i % 3 else "pink_l", (.13, .13, .10), (-1.2 + i * .48, .5 + .45 * (i * 3 % 5) / 4, s * .54), seg=7, rings=5)
    return [p]


@model("ga_topiary")
def _():
    """A spiral cone of leaf in a white tub."""
    p = Part("Topiary")
    p.lathe("pearl", [(.42, 0), (.5, .1), (.56, .72), (.66, .78), (.66, .92), (.5, .92), (0, .86)], 16, keys=["pearl_d", "pearl", "gold", "pearl", "pearl", "soil"])
    sun_disc(p, (0, .42, .56), .2, rays=10)
    p.lathe("pine", [(.5, .95), (.56, 1.1), (.05, 3.5), (0, 3.55)], 14)
    n = 44
    pts = []
    for i in range(n):
        t = i / (n - 1)
        a = t * math.tau * 4
        r = .56 * (1 - t) + .03
        pts.append((math.sin(a) * r, 1.05 + t * 2.5, math.cos(a) * r))
    p.tube("leaf_d", pts, (.24, .05), 7, 1)
    p.ball("gold", .1, (0, 3.68, 0), seg=8, rings=6)
    return [p]


@model("ga_swan")
def _():
    """A hedge cut into a rearing pony, on a stone foot; she has been cut a little fat."""
    p = Part("Topiary", sharp=70)
    p.box("pearl", (1.5, .5, 2.2), (0, .25, 0), bevel=.06)
    p.box("gold", (1.56, .08, 2.26), (0, .5, 0), bevel=.03)
    p.puffs("leaf_d", [((0, 1.7, -.35), (.52, .6, .62)), ((0, 2.3, .1), (.48, .62, .5)), ((0, 2.95, .5), (.3, .52, .32)), ((0, 3.45, .78), (.36, .36, .42)), ((0, 3.36, 1.12), (.22, .2, .24))], 12, 8)
    for s in (-1, 1):
        p.tube("leaf_d", [(s * .24, 1.7, -.6), (s * .3, 1.1, -.45), (s * .27, .5, -.62)], (.24, .15), 8, 3)
        p.tube("leaf_d", [(s * .22, 2.3, .45), (s * .26, 2.2, .95), (s * .24, 1.85, 1.05)], (.19, .13), 8, 3)
        p.plate("leaf", [(-.1, 0), (.1, 0), (0, .34)], .1, (s * .2, 3.72, .7), (0, 0, -s * 12), bevel=.03)
        p.ball("white", .05, (s * .3, 3.52, 1.02), seg=6, rings=4)
    p.tube("leaf", [(0, 3.8, .75), (0, 3.55, .38), (0, 3.0, .12), (0, 2.5, -.3)], (.14, .22), 7, 3)
    p.tube("leaf", [(0, 1.9, -.85), (0, 2.1, -1.2), (.05, 1.5, -1.45), (0, .8, -1.35)], (.14, .26), 7, 3)
    return [p]


# --- furniture ---------------------------------------------------------------------------------

@model("ga_chandelier")
def _():
    """Three rings of lamps on gold, hung from the origin down 5."""
    p = Part("Chandelier")
    p.tube("gold_d", [(0, 0, 0), (0, -2.0, 0)], .05, 6, 1)
    p.lathe("gold", [(0, -2.0), (.3, -2.1), (.12, -2.5), (.22, -3.0), (.1, -3.6), (.34, -4.3), (.2, -4.7), (0, -4.95)], 12)
    p.ball("gold_l", .2, (0, -5.0, 0), seg=10, rings=7)
    for r, y, n in ((2.6, -4.2, 14), (1.8, -3.3, 10), (1.0, -2.5, 6)):
        p.ring("gold", r, .07, (0, y, 0), seg=28, rs=6)
        for i in range(n):
            a = math.tau * i / n
            x, z = math.sin(a) * r, math.cos(a) * r
            p.lathe("gold_l", [(.05, 0), (.15, .08), (.12, .14)], 7, (x, y, z))
            p.ball("lamp", (.11, .2, .11), (x, y + .32, z), seg=7, rings=6)
            if i % 2 == 0:
                p.tube("gold", [(0, y - .25, 0), (x * .5, y - .5, z * .5), (x, y, z)], .035, 5, 3)
            b = a + math.pi / n
            p.lathe("water_ll", [(0, -.44), (.09, -.24), (0, 0)], 5, (math.sin(b) * r, y - .06, math.cos(b) * r))
    return [p]


def tablecloth(p, w, d, h, top="white", side="white", edge="gold"):
    p.box(top, (w, .08, d), (0, h, 0), bevel=.03)
    n = 40
    per = []
    for i in range(n):
        t = i / n * 4
        k, u = int(t), t % 1
        x, z = [(-w / 2 + u * w, d / 2), (w / 2, d / 2 - u * d), (w / 2 - u * w, -d / 2), (-w / 2, -d / 2 + u * d)][k]
        per.append((x, z, i))
    v, f, ks = [], [], []
    for r in range(4):
        t = [0, .5, .92, 1][r]
        for x, z, i in per:
            k = 1 + (.10 * t if i % 2 else .02 * t)
            v.append((x * k, h - t * (h - .06), z * k))
    for r in range(3):
        for i in range(n):
            j = (i + 1) % n
            f.append([r * n + i, (r + 1) * n + i, (r + 1) * n + j, r * n + j])
            ks.append(edge if r == 2 else side)
    p.add(v, f, ks)


@model("ga_table")
def _():
    """The buffet, 4.5 long: a white cloth, a jelly, little cakes on stands, a punch bowl."""
    p = Part("Table")
    tablecloth(p, 4.5, 1.3, 1.02)
    p.lathe("water_ll", [(.1, 1.06), (.14, 1.16), (.42, 1.3), (.48, 1.56), (.42, 1.56), (.36, 1.44), (0, 1.42)], 16, (1.5, 0, 0), keys=["gold", "gold", "water_ll", "water_ll", "water_ll", "pink"])
    for x, k in ((-1.6, "pink"), (0.1, "sun_l")):
        p.lathe("gold", [(.22, 1.05), (.05, 1.12), (.05, 1.34), (.46, 1.4), (.46, 1.44), (0, 1.44)], 14, (x, 0, 0))
        for i in range(6):
            a = math.tau * i / 6
            q = (x + math.sin(a) * .3, 1.44, math.cos(a) * .3)
            p.lathe("crust_l", [(.07, 0), (.1, .1)], 8, q)
            p.ball(k, (.11, .1, .11), (q[0], 1.57, q[2]), seg=8, rings=5)
            p.ball("cherry", .03, (q[0], 1.68, q[2]), seg=6, rings=4)
        p.ball("red", .08, (x, 1.52, 0), seg=8, rings=5)
    p.lathe("teal_l", [(.34, 1.06), (.36, 1.2), (.26, 1.24), (.28, 1.4), (.16, 1.44), (.17, 1.56), (0, 1.58)], 12, (-.75, 0, .1), wave=.10, waves=6)
    for i in range(4):
        x = .75 + (i % 2) * .22
        p.lathe("water_ll", [(.08, 1.06), (.02, 1.08), (.02, 1.22), (.08, 1.28), (.08, 1.44)], 8, (x, 0, -.3 + i * .18), keys=["gold", "gold", "water_ll", "pink"])
    return [p]


@model("ga_tier")
def _():
    """One cake of the tower: .5 out, .34 high, its icing tinted; piped round top and foot."""
    p = Part("Tier", sharp=50)
    p.lathe("cream", [(0, 0), (.5, 0), (.52, .04), (.52, .28), (.47, .34), (0, .34)], 20, keys=["cream", "cream", "tint", "tint", "tint_l"])
    for i in range(12):
        a = math.tau * i / 12
        p.ball("white", (.075, .06, .075), (math.sin(a) * .5, .03, math.cos(a) * .5), seg=7, rings=5)
        p.tube("tint_d", [(math.sin(a) * .53, .29, math.cos(a) * .53), (math.sin(a + .26) * .545, .2, math.cos(a + .26) * .545), (math.sin(a + .52) * .53, .29, math.cos(a + .52) * .53)], .022, 5, 2)
    p.lathe("gold", [(.56, -.03), (.58, 0), (.5, .012)], 20)
    return [p]


@model("ga_tray")
def _():
    """A gold tray that rides on your back."""
    p = Part("Tray")
    p.lathe("gold", [(0, 0), (.62, 0), (.7, .06), (.66, .07), (.6, .03), (0, .03)], 24)
    for s in (-1, 1):
        p.tube("gold_d", [(s * .62, .04, -.16), (s * .78, .1, 0), (s * .62, .04, .16)], .03, 6, 3)
    return [p]


def jar(p, k, at, s=1.0):
    M = xf(at, (0, 0, 0), s)
    p.lathe("water_ll", [(0, 0), (.13, 0), (.16, .04), (.16, .22), (.11, .27), (.11, .3)], 14, M=M, keys=["water_ll", "water_ll", k, "water_ll", "water_ll"])
    p.lathe("gold", [(.135, .29), (.14, .3), (.14, .36), (.12, .385), (0, .39)], 14, M=M)
    sun_disc(p, (0, .39, 0), .1, (-90, 0, 0), 10) if at == (0, 0, 0) and s == 1.0 else None
    if not (at == (0, 0, 0) and s == 1.0):
        q = Part("q")
        sun_disc(q, (0, 0, 0), .1, (0, 0, 0), 10)
        merge(p, q, M @ xf((0, .39, 0), (-90, 0, 0)))


@model("ga_jar")
def _():
    """One little jar of color, a sun on its lid; "Lid" lifts off."""
    p = Part("Jar", sharp=50)
    p.lathe("tint", [(0, 0), (.13, 0), (.16, .04), (.16, .22), (.11, .27), (.11, .3), (0, .295)], 16, keys=["tint_d", "tint_d", "tint", "tint_d", "white", "tint_l"])
    p.plate("cream", round_rect(.16, .11, .02), .012, (0, .13, .162), bevel=.004)
    q = Part("Lid", pivot=(0, .29, 0), sharp=50)
    q.lathe("gold", [(.135, .29), (.14, .3), (.14, .36), (.12, .385), (0, .39)], 16)
    sun_disc(q, (0, .39, 0), .1, (-90, 0, 0), 10)
    return [p, q]


@model("ga_jar_moon")
def _():
    """Luna's: dark glass, empty, a moon on the lid."""
    p = Part("Jar", sharp=50)
    p.lathe("night", [(0, 0), (.13, 0), (.16, .04), (.16, .22), (.11, .27), (.11, .3), (.09, .3), (.09, .06), (0, .05)], 16, keys=["night_d", "night_d", "night_l", "night", "night_l", "night_l", "night_d", "black"])
    q = Part("Lid", pivot=(0, .29, 0), sharp=50)
    q.lathe("steel", [(.135, .29), (.14, .3), (.14, .36), (.12, .385), (0, .39)], 16)
    n = 9
    pts = [(math.sin(a) * .085, math.cos(a) * .085) for a in [math.radians(-150 + 300 * i / n) for i in range(n + 1)]]
    pts += [(math.sin(a) * .062 + .034, math.cos(a) * .062) for a in [math.radians(138 - 276 * i / n) for i in range(n + 1)]]
    q.plate("white", pts, .02, (0, .395, 0), (-90, 0, 0), bevel=.004)
    return [p, q]


@model("ga_bar")
def _():
    """The color bar: a shell of mirrors, a marble counter, seven jars, seven brushes."""
    p = Part("Bar")
    p.box("pearl", (3.6, .95, .8), (0, .5, 0), bevel=.06)
    p.box("pearl_d", (3.8, .12, .98), (0, .06, 0), bevel=.03)
    p.box("gold", (3.9, .12, 1.0), (0, 1.0, .02), bevel=.04)
    for i in range(5):
        p.plate("pink_l", round_rect(.56, .6, .08), .04, (-1.4 + i * .7, .52, .41), bevel=.015)
        p.ball("gold", .05, (-1.4 + i * .7, .52, .45), seg=7, rings=5)
    n = 9
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        am = (a0 + a1) / 2
        c = (0, 1.5)
        r = 1.75
        P = [(c[0] + .35 * math.cos(a0), c[1] + .35 * math.sin(a0)), (c[0] + r * math.cos(a0), c[1] + r * math.sin(a0)),
             (c[0] + r * 1.1 * math.cos(am), c[1] + r * 1.1 * math.sin(am)), (c[0] + r * math.cos(a1), c[1] + r * math.sin(a1)), (c[0] + .35 * math.cos(a1), c[1] + .35 * math.sin(a1))]
        p.plate("water_ll" if i % 2 else "water_l", P, .08, (0, 0, -.34), bevel=.02)
        p.tube("gold", [(c[0] + .3 * math.cos(a0), c[1] + .3 * math.sin(a0), -.28), (c[0] + r * math.cos(a0), c[1] + r * math.sin(a0), -.28), (c[0] + r * 1.12 * math.cos(am), c[1] + r * 1.12 * math.sin(am), -.28)], .05, 6, 1)
    p.tube("gold", [(c[0] - .3, c[1], -.28), (-1.75, 1.5, -.28)], .05, 6, 1)
    p.box("gold", (3.6, .5, .12), (0, 1.28, -.34), bevel=.04)
    sun_disc(p, (0, 1.62, -.2), .4, rays=14)
    for i, k in enumerate(SEVEN):
        x = -1.38 + i * .46
        jar(p, k, (x, 1.06, .14), 1.12)
        p.tube("gold_d", [(x + .19, 1.08, .34), (x + .1, 1.09, .42)], .02, 5, 1)
        p.ball(k, (.04, .03, .05), (x + .06, 1.09, .45), seg=6, rings=4)
    for s in (-1, 1):
        p.lathe("gold", [(.16, 1.06), (.05, 1.12), (.05, 1.7), (.12, 1.76)], 9, (s * 1.8, 0, .1))
        p.ball("lamp", .17, (s * 1.8, 1.92, .1), seg=10, rings=7)
    return [p]


@model("ga_dais")
def _():
    """The musicians' step: a half round, .5 high, 4.4 out toward +z."""
    p = Part("Dais")
    for r, y0, y1 in ((4.4, 0, .25), (3.9, .25, .5)):
        n = 20
        o = [(math.cos(math.pi * i / n) * r, -math.sin(math.pi * i / n) * r) for i in range(n + 1)]
        v = [(x, y0, -z) for x, z in o] + [(x, y1, -z) for x, z in o]
        N = n + 1
        p.add(v, [[i, i + 1, N + i + 1, N + i][::-1] for i in range(n)], "gold")
        p.add([(x, y1 + .001, -z) for x, z in o], [list(range(N))[::-1]], "grape_l" if y1 > .3 else "pearl")
    return [p]


@model("ga_stand")
def _():
    """A gold music stand with a page on it."""
    p = Part("Stand")
    for i in range(3):
        a = math.tau * i / 3
        p.tube("gold_d", [(0, .3, 0), (math.sin(a) * .3, .02, math.cos(a) * .3)], .025, 5, 1)
    p.tube("gold", [(0, .25, 0), (0, 1.15, 0)], .028, 6, 1)
    p.box("gold", (.6, .42, .03), (0, 1.3, .02), (-22, 0, 0), .02)
    p.box("paper", (.5, .34, .02), (0, 1.315, .05), (-22, 0, 0), 0)
    return [p]


@model("ga_plant")
def _():
    """A palm in a pot: big enough to hide a bookish pony behind."""
    p = Part("Plant")
    p.lathe("night_l", [(.36, 0), (.42, .08), (.52, .7), (.6, .76), (.6, .9), (.48, .9), (0, .84)], 16, keys=["night", "night_l", "gold", "night_l", "night_l", "soil"])
    rng = random.Random(4)
    p.tube("bark", [(0, .8, 0), (.04, 1.3, .02), (0, 1.7, 0)], (.1, .07), 7, 3)
    for i in range(15):
        a = 360 * i / 15 * 2.4
        t = i / 15
        p.leaf(["leaf_d", "leaf", "leaf_l"][i % 3], 1.25 - .3 * t, .42, (0, 1.0 + .7 * t, 0), (62 - 46 * t + rng.uniform(-6, 6), a, 0), .55, rows=5)
    return [p]


# --- the royal box, the balcony ------------------------------------------------------------------

@model("ga_box")
def _():
    """Where they sit: steps up to a round floor 1.6 high, a shell of white arches and seven long
    banners, two thrones: a great gold one, and a dark one beside it that nopony is in."""
    p = Part("Box")
    for i in range(4):
        r = 8.4 - i * .75
        p.lathe("pearl", [(r, i * .4), (r, i * .4 + .32), (r + .06, i * .4 + .34), (r + .06, i * .4 + .4), (0, i * .4 + .4)], 40, keys=["pearl_d", "gold", "gold", "pearl"])
    flat_ring(p, "grape_l", 0, 4.4, 1.61, 40)
    flat_ring(p, "gold", 4.4, 4.6, 1.612, 40)
    flat_poly(p, "sun_l", [(math.sin(math.pi * i / 12) * (3.4 if i % 2 == 0 else 1.7), math.cos(math.pi * i / 12) * (3.4 if i % 2 == 0 else 1.7)) for i in range(24)], 1.618)
    R = 5.6
    for i in range(8):
        a = math.radians(90 + 180 * i / 7)
        x, z = math.sin(a) * R, math.cos(a) * R
        q = Part("q")
        q.box("pearl_d", (.9, .3, .9), (0, .15, 0), bevel=.05)
        q.lathe("pearl", [(.36, .3), (.32, .5), (.27, 5.2)], 12)
        q.lathe("gold", [(.27, 5.1), (.36, 5.2), (.3, 5.35), (.5, 5.8)], 12)
        q.box("pearl_d", (.95, .2, .95), (0, 5.9, 0), bevel=.04)
        merge(p, q, xf((x, 1.6, z), (0, math.degrees(a), 0)))
        if i < 7:
            b = math.radians(90 + 180 * (i + .5) / 7)
            w = 2 * R * math.sin(math.pi / 14)
            q = Part("q")
            k = SEVEN[i]

            def fn(u, v, w=w):
                return ((u - .5) * (w - .75), 5.7 - v * (4.6 + .3 * math.cos((u - .5) * math.pi)), .05 * math.cos(u * 18))
            sheet(q, k, fn, 10, 6, .02, "gold")
            q.box("pearl", (w + .1, .9, .5), (0, 6.4, 0), bevel=.04)
            q.box("gold", (w + .16, .14, .62), (0, 6.9, 0), bevel=.03)
            q.box("gold", (w + .12, .1, .56), (0, 5.98, 0), bevel=.02)
            merge(p, q, xf((math.sin(b) * R * .975, 1.6, math.cos(b) * R * .975), (0, math.degrees(b) + 180, 0)))
    n = 10
    for i in range(n):
        a0, a1 = math.radians(90 + 180 * i / n), math.radians(90 + 180 * (i + 1) / n)
        for j in range(4):
            t0, t1 = math.pi / 2 * j / 4, math.pi / 2 * (j + 1) / 4
            f = lambda a, t: (math.sin(a) * R * math.cos(t), 8.5 + 3.4 * math.sin(t), math.cos(a) * R * math.cos(t))
            k = "violet" if (i + j) % 2 else "violet_l"
            p.add([f(a0, t0), f(a1, t0), f(a1, t1), f(a0, t1)], [[0, 3, 2, 1]], "pearl_d" if j < 0 else "violet_l")
            f2 = lambda a, t: tuple(Vector(f(a, t)) * 1.0 + Vector((math.sin(a) * .2, .18, math.cos(a) * .2)))
            p.add([f2(a0, t0), f2(a1, t0), f2(a1, t1), f2(a0, t1)], [[0, 1, 2, 3]], k)
    p.tube("gold", [(math.sin(math.radians(90 + 180 * i / 12)) * 0 + math.cos(math.pi * i / 12) * (R + .1), 8.5 + 3.5 * math.sin(math.pi * i / 12), 0) for i in range(13)], .22, 8, 1)
    sun_disc(p, (0, 12.1, .2), 1.3, rays=18)
    for x, s, a, b, c in ((-1.5, 1.25, "gold", "pink", "gold_l"), (2.1, 1.0, "night", "night_l", "steel")):
        q = Part("q")
        q.box(a, (1.5, .5, 1.3), (0, .25, 0), bevel=.08)
        q.ball(b, (.68, .16, .58), (0, .52, .02), seg=14, rings=6)
        q.plate(a, arch_pts(1.6, 0, 3.1, 8), .24, (0, .1, -.6), bevel=.05)
        q.plate(b, arch_pts(1.15, .5, 2.6, 8), .1, (0, .12, -.46), bevel=.03)
        for ss in (-1, 1):
            q.box(a, (.18, .6, 1.1), (ss * .74, .72, .05), bevel=.05)
            q.ball(c, .14, (ss * .74, 1.08, .56), seg=9, rings=6)
        if a == "gold":
            sun_disc(q, (0, 3.3, -.5), .46, rays=12)
        else:
            q.lathe(c, [(0, -.05), (.34, -.04), (.34, .04), (0, .05)], 16, (0, 3.3, -.52), (90, 0, 0))
            q.lathe(a, [(0, -.07), (.28, -.06), (.28, .06), (0, .07)], 16, (.14, 3.38, -.5), (90, 0, 0))
        merge(p, q, xf((x, 1.6, -2.6), (0, -8 if x > 0 else 8, 0), s))
    return [p]


@model("ga_balcony")
def _():
    """A round balcony out over nothing: floor at y 0, 4.2 out toward +x, a stone rail, dark blue stars."""
    p = Part("Balcony")
    n = 18
    o = [(math.cos(-math.pi / 2 + math.pi * i / n) * 4.2, math.sin(-math.pi / 2 + math.pi * i / n) * 4.2) for i in range(n + 1)]
    flat_poly(p, "night_l", o, .02)
    flat_poly(p, "night", [(x * .86 + .1, z * .86) for x, z in o], .026)
    for i in range(14):
        a, r = i * 2.4, 1.0 + (i * 37 % 26) / 10
        x, z = .4 + abs(math.cos(a)) * r * .85, math.sin(a) * r * .8
        flat_poly(p, "white", [(x + sx * .12, z + sz * .12) for sx, sz in star_pts(1, .4)], .032)
    N = n + 1
    p.add([(x * 1.03, .02, z * 1.03) for x, z in o] + [(x * 1.03, -.5, z * 1.03) for x, z in o] + [(x * .5, -2.4, z * .5) for x, z in o] + [(0, -4.2, 0)],
          [[i, i + 1, N + i + 1, N + i][::-1] for i in range(n)] + [[N + i, N + i + 1, 2 * N + i + 1, 2 * N + i][::-1] for i in range(n)] + [[2 * N + i, 2 * N + i + 1, 3 * N][::-1] for i in range(n)], "pearl_d")
    p.tube("pearl_d", [(x * .97, 1.14, z * .97) for x, z in o], .16, 6, 1)
    for i, (x, z) in enumerate(o):
        if i % 6 == 0:
            p.box("pearl", (.5, 1.35, .5), (x * .97, .68, z * .97), (0, math.degrees(math.atan2(x, z)), 0), .05)
            p.ball("steel", .2, (x * .97, 1.5, z * .97), seg=10, rings=7)
        else:
            p.lathe("pearl", [(.12, .02), (.16, .32), (.08, .66), (.14, 1.05)], 7, (x * .97, 0, z * .97))
    return [p]


# --- the ways out --------------------------------------------------------------------------------

@model("ga_chute")
def _():
    """A laundry chute's hatch high on a wall, and its brass lip; "Flap" lifts."""
    p = Part("Frame")
    p.box("gold", (1.9, 1.7, .2), (0, 3.6, .1), bevel=.05)
    p.box("black", (1.5, 1.3, .22), (0, 3.6, .1), bevel=0)
    p.lathe("gold", [(.72, 0), (.82, .5), (.9, .55), (.86, .6), (.76, .55), (.66, .1)], 14, (0, 3.35, .1), (62, 0, 0))
    q = Part("Flap", pivot=(0, 4.28, .24))
    q.box("violet", (1.5, 1.3, .08), (0, 3.62, .26), bevel=.03)
    q.box("white", (.7, .42, .04), (0, 3.66, .32), (0, 0, -6), .02)
    q.ring("gold", .12, .03, (0, 3.2, .34), (90, 0, 0), seg=10, rs=5)
    return [p, q]


@model("ga_catflap")
def _():
    """A proper door, and at the foot of it a very small one: "Flap"."""
    p = Part("Frame")
    p.plate("violet", arch_pts(2.0, 0, 3.4, 8), .16, (0, 0, .08), bevel=.03)
    arch_frame(p, "gold", 2.0, 0, 3.4, .2, .24, 0, True)
    p.ball("gold_l", .1, (.7, 1.5, .2), seg=9, rings=6)
    p.box("gold", (1.25, 1.1, .2), (0, .56, .1), bevel=.04)
    p.box("black", (1.0, .9, .22), (0, .5, .1), bevel=0)
    q = Part("Flap", pivot=(0, .94, .22))
    q.box("grape_l", (1.0, .9, .06), (0, .5, .22), bevel=.02)
    for x, y, r in ((0, .42, .13), (-.18, .6, .07), (-.06, .68, .07), (.08, .68, .07), (.2, .6, .07)):
        q.lathe("gold_l", [(0, 0), (r, 0), (r * .8, .03), (0, .035)], 10, (x, y, .25), (90, 0, 0))
    return [p, q]


@model("ga_cuckoo")
def _():
    """A great cuckoo clock high on the wall; "Left" and "Right" its little doors."""
    p = Part("Clock")
    p.plate("wood", [(-1.3, 0), (1.3, 0), (1.3, 2.0), (0, 3.3), (-1.3, 2.0)], .7, (0, 3.6, .35), bevel=.06)
    for s in (-1, 1):
        p.box("wood_dd", (2.2, .2, 1.0), (s * .82, 6.3, .42), (0, 0, -s * 45), .05)
    p.lathe("cream", [(0, 0), (.62, 0), (.62, .06), (0, .08)], 20, (0, 4.3, .7), (90, 0, 0))
    p.ring("gold", .66, .07, (0, 4.3, .74), (90, 0, 0), seg=20, rs=6)
    p.box("black", (.07, .46, .04), (0, 4.5, .8), (0, 0, 0), .01)
    p.box("black", (.07, .34, .04), (.13, 4.22, .8), (0, 0, 118), .01)
    p.box("black", (1.1, 1.05, .1), (0, 5.55, .68), bevel=0)
    p.ball("gold_l", .2, (0, 7.0, .4), seg=9, rings=6)
    for s in (-1, 1):
        p.tube("gold_d", [(s * .4, 3.6, .4), (s * .4, 2.4 + s * .3, .4)], .025, 5, 1)
        p.lathe("bark", [(.05, 0), (.14, .12), (.16, .34), (.05, .56)], 8, (s * .4, 1.9 + s * .3, .4))
        p.leaf("leaf", .6, .3, (s * 1.1, 3.7, .74), (0, 0, s * 70), .1, rows=3)
    out = [p]
    for s, nm in ((-1, "Left"), (1, "Right")):
        q = Part(nm, pivot=(s * .56, 5.55, .76))
        q.box("red", (.54, 1.02, .07), (s * .28, 5.55, .76), bevel=.02)
        q.plate("gold_l", heart_pts(.26), .04, (s * .28, 5.6, .8), bevel=.01)
        out.append(q)
    return out


@model("ga_portrait")
def _():
    """A great gold frame down to the ground, a very important stallion in it; "Canvas" swings."""
    p = Part("Frame")
    for x, y, w, h in ((0, 3.95, 2.9, .34), (0, .2, 2.9, .34), (-1.3, 2.1, .34, 4.1), (1.3, 2.1, .34, 4.1)):
        p.box("gold", (w, h, .3), (x, y, .15), bevel=.08)
    for x in (-1.3, 1.3):
        for y in (.2, 3.95):
            p.ball("gold_l", .24, (x, y, .28), seg=10, rings=6)
    p.box("black", (2.3, 3.5, .06), (0, 2.08, .02), bevel=0)
    q = Part("Canvas", pivot=(-1.14, 2.08, .12))
    q.box("pine_d", (2.28, 3.45, .06), (0, 2.08, .12), bevel=0)
    q.plate("pearl", [(-.8, .4), (.8, .4), (.55, 1.5), (.2, 1.9), (-.2, 1.9), (-.55, 1.5)], .05, (0, 0, .16), bevel=.01)
    q.lathe("pearl", [(0, 0), (.42, 0), (.36, .08), (0, .1)], 16, (0, 2.45, .15), (90, 0, 0))
    q.lathe("pearl", [(0, 0), (.24, 0), (.2, .08), (0, .1)], 14, (.28, 2.2, .18), (90, 0, 0))
    q.tube("sun", [(-.1, 2.95, .2), (-.45, 2.75, .2), (-.5, 2.2, .2), (-.7, 1.7, .2)], (.16, .10), 7, 3)
    q.tube("sun", [(-.05, 2.95, .22), (.25, 2.92, .22), (.42, 2.72, .22)], (.14, .06), 7, 3)
    q.box("black", (.14, .05, .03), (.18, 2.52, .27), (0, 0, 14), .01)
    q.tube("sun_d", [(.1, 2.1, .28), (.3, 2.16, .3), (.5, 2.08, .28)], .035, 6, 3)
    q.plate("grape", [(-.6, .4), (.6, .4), (.4, 1.35), (0, 1.0), (-.4, 1.35)], .05, (0, 0, .2), bevel=.01)
    sun_disc(q, (.3, .8, .24), .14, rays=8)
    return [p, q]


@model("ga_basket")
def _():
    """The palace's laundry: a cart of wicker, 2.6 across, heaped with sheets."""
    p = Part("Basket", sharp=60)
    p.weave("straw", "straw_d", 1.15, 1.4, 1.0, 5, 26, .03, (0, .22, 0))
    p.ring("wood_d", 1.42, .08, (0, 1.22, 0), seg=26, rs=6)
    rng = random.Random(6)
    p.puffs("white", [((math.sin(i * 2.4) * .75 * (i % 3) / 2, 1.05 + rng.uniform(-.1, .25), math.cos(i * 2.4) * .75 * (i % 3) / 2), (rng.uniform(.5, .7), rng.uniform(.26, .4), rng.uniform(.5, .7))) for i in range(9)], 10, 7)
    p.puffs("pink_l", [((.5, 1.3, .4), (.42, .22, .36))], 10, 7)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        p.lathe("iron", [(0, -.06), (.15, -.06), (.15, .06), (0, .06)], 10, (math.sin(a) * .95, .15, math.cos(a) * .95), (0, 0, 90))
    return [p]


@model("ga_wash")
def _():
    """A washing line 6 long between two gold posts, bare: what hangs on it is ga_sheet."""
    p = Part("Line")
    for s in (-1, 1):
        p.lathe("gold_d", [(.16, 0), (.18, .08), (.07, .2), (.06, 3.0), (.1, 3.05), (0, 3.2)], 9, (s * 3, 0, 0))
        p.beam("gold_d", (s * 3, 2.86, -.4), (s * 3, 2.86, .4), .07)
    p.tube("cream", [(-3, 2.86, 0), (0, 2.6, 0), (3, 2.86, 0)], .02, 5, 6)
    return [p]


@model("ga_sheet")
def _():
    """A curtain on the line, 2 wide, hung from the origin; tinted, gold at its foot."""
    p = Part("Sheet")

    def fn(u, v):
        return ((u - .5) * 2.0 * (1 - .06 * v), .04 - v * 1.9, .09 * math.sin(u * 14) * v)
    sheet(p, "tint", fn, 16, 6, .02, "gold")
    for i in range(4):
        p.box("wood_l", (.05, .16, .07), (-.8 + i * .53, .05, 0), bevel=.01)
    return [p]


@model("ga_tassel")
def _():
    """A gold cord and tassel, 1 long, hung from the origin."""
    p = Part("Tassel", sharp=60)
    p.tube("gold", [(0, 0, 0), (.02, -.3, 0), (0, -.55, 0)], .035, 6, 2)
    p.ball("gold_l", .11, (0, -.6, 0), seg=10, rings=7)
    p.lathe("gold", [(.09, -.66), (.06, -.7), (.16, -1.05), (.12, -1.08), (0, -1.04)], 12, wave=.12, waves=6)
    return [p]


@model("ga_shade")
def _():
    """A lampshade: pink, pleated, fringed. It is also a hat."""
    p = Part("Shade", sharp=30)
    p.lathe("pink", [(.40, 0), (.20, .42)], 24, wave=.05, waves=12)
    p.lathe("pink_d", [(.38, .01), (.18, .42)][::-1], 24, wave=.05, waves=12)
    p.lathe("gold", [(.17, .41), (.215, .42), (.215, .46), (.17, .47), (0, .45)], 18)
    for i in range(24):
        a = math.tau * i / 24
        p.lathe("gold", [(0, -.09), (.03, -.07), (.015, 0)], 5, (math.sin(a) * .40, .01, math.cos(a) * .40))
    return [p]


# --- what one wears (made on her: her face toward -z) ------------------------------------------------

def over_back(z0, z1, top, reach, flare, wave=0.0, waves=8, drop=0.0):
    """Cloth over a pony's back: u along her from z0 to z1, v from the ridge of her back outward down."""
    def side(s):
        def fn(u, v):
            z = z0 + (z1 - z0) * u
            a = v * 1.65
            r = .36 + .03 * math.sin(math.pi * u)
            x = r * math.sin(min(a, 1.5)) + max(0, v - .5) * flare
            y = top - (1 - math.cos(min(a, 1.5))) * r - max(0, v - .5) * 2 * reach
            k = max(0.0, v - .35)
            x += wave * k * math.cos(u * math.tau * waves / 2)
            return (s * x, y - drop * u * v, z)
        return fn
    return side


@model("ga_gown")
def _():
    """A gown's skirt: over her back and rump to the knee, scalloped, a sash and a great bow behind."""
    p = Part("Skirt", sharp=70)
    for s in (-1, 1):
        fn = over_back(.02, .66, 1.19, .32, .26, .10, 7)(s)
        sheet(p, "tint", (lambda f, s: (lambda u, v: f(u if s > 0 else 1 - u, v)))(fn, s), 20, 10, .02, "gold")
        fn = over_back(.0, .60, 1.215, .15, .16, .06, 7)(s)
        sheet(p, "tint_l", (lambda f, s: (lambda u, v: f(u if s > 0 else 1 - u, v)))(fn, s), 20, 7, .015, "tint_d")
    for s in (-1, 1):
        p.puffs("tint_d", [((s * .17, 1.27, .60), (.17, .11, .08))], 12, 8)
        p.tube("tint_d", [(s * .04, 1.24, .64), (s * .12, 1.06, .74), (s * .16, .82, .76)], (.05, .085), 6, 3, .4)
    p.ball("gold", .07, (0, 1.27, .63), seg=9, rings=6)
    return [p]


@model("ga_bodice")
def _():
    """And its front: a ruff round the neck's foot, a brooch with a sun."""
    p = Part("Bodice", sharp=70)
    M = xf((0, 1.15, -.36), (-38, 0, 0))
    n = 30
    for k, (r0, r1, y, key) in enumerate(((.24, .40, 0, "tint"), (.22, .33, .06, "tint_l"))):
        v, f = [], []
        for i in range(n):
            a = math.tau * i / n
            w = .035 * math.cos(a * 10)
            for r, dy in ((r0, 0), (r1, w - .03), (r1, w - .05), (r0, -.03)):
                v.append((math.sin(a) * r, y + dy, math.cos(a) * r * 1.05))
        for i in range(n):
            j = (i + 1) % n
            for q in range(4):
                f.append([i * 4 + q, i * 4 + (q + 1) % 4, j * 4 + (q + 1) % 4, j * 4 + q][::-1])
        p.add(v, f, key, M)
    sun_disc(p, (0, .98, -.66), .09, (-20, 180, 0), 10)
    return [p]


@model("ga_tiara")
def _():
    p = Part("Tiara", sharp=60)
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        h = .10 + .10 * math.cos(a * 1.4)
        p.plate("gold", [(-.045, 0), (.045, 0), (0, h)], .03, (math.sin(a) * .24, .02, -math.cos(a) * .24), (0, -math.degrees(a), 0), bevel=.008)
        p.ball("gold_l" if i % 2 else "pink", .026, (math.sin(a) * .24, .03 + h, -math.cos(a) * .24), seg=7, rings=5)
    p.tube("gold", [(math.sin(math.radians(-75 + 15 * i)) * .24, .01, -math.cos(math.radians(-75 + 15 * i)) * .24) for i in range(11)], .022, 6, 1)
    return [p]


@model("ga_feather")
def _():
    """Three tall plumes for a mane, from the origin up; tinted."""
    p = Part("Plume", sharp=60)
    for i, (r, l, k) in enumerate(((-24, .5, "tint_d"), (0, .66, "tint"), (22, .52, "tint_l"))):
        p.leaf(k, l, .22, (0, 0, 0), (8, 0, r), .35)
    p.ball("gold", .06, (0, .02, -.02), seg=8, rings=6)
    return [p]


@model("ga_monocle")
def _():
    p = Part("Monocle", sharp=60)
    p.ring("gold", .13, .016, (0, 0, 0), (90, 0, 0), seg=18, rs=6)
    p.tube("gold_d", [(.13, -.02, 0), (.2, -.2, .06), (.17, -.42, .2)], .009, 5, 4)
    return [p]


@model("ga_mustache")
def _():
    """Very large, very black, curled at both ends, and not hers."""
    p = Part("Mustache", sharp=60)
    for s in (-1, 1):
        p.tube("black", [(0, 0, 0), (s * .10, .025, -.015), (s * .22, -.03, .0), (s * .33, .02, .03), (s * .34, .10, .035), (s * .28, .115, .03)], [.045, .062, .05, .032, .02, .012], 8, 4)
    return [p]


@model("ga_boa")
def _():
    """A boa of pink feather round the neck, both ends down."""
    p = Part("Boa", sharp=60)
    rng = random.Random(9)
    pts = []
    for i in range(22):
        a = math.tau * i / 22
        pts.append(((math.sin(a) * .30), 1.18 + .10 * math.cos(a) - .02, -.38 + math.cos(a) * .27))
    for s in (-1, 1):
        for k in range(5):
            pts.append((s * (.22 + .02 * k), 1.0 - k * .11, -.62 + .02 * k))
    p.puffs("pink", [(q, rng.uniform(.085, .115)) for q in pts], 8, 6)
    p.puffs("pink_l", [((q[0] * 1.06, q[1] + .05, q[2]), .06) for q in pts[::2]], 7, 5)
    return [p]


@model("ga_glasses")
def _():
    """Moondancer's: round, thick, black, a white tape on the bridge. Middle of the bridge at the origin."""
    p = Part("Glasses", sharp=60)
    for s in (-1, 1):
        p.ring("black", .150, .024, (s * .185, 0, .012), (90, -s * 14, 0), seg=20, rs=6)
        p.tube("black", [(s * .335, .02, .05), (s * .40, .05, .26)], .018, 5, 1)
    p.tube("black", [(-.05, .03, 0), (0, .055, -.012), (.05, .03, 0)], .022, 6, 3)
    p.box("white", (.055, .06, .055), (0, .05, -.01), bevel=.012)
    return [p]


@model("ga_sweater")
def _():
    """Her old black sweater: a roll neck and a body of ribs."""
    p = Part("Sweater", sharp=60)
    M = xf((0, 1.17, -.38), (-34, 0, 0))
    p.lathe("black_l", [(.27, -.09), (.31, -.03), (.30, .05), (.24, .09), (.22, .05)], 18, M=M)
    for s in (-1, 1):
        fn = over_back(-.36, .20, 1.165, .02, .0)(s)
        sheet(p, "black_l", (lambda f, s: (lambda u, v: f(u if s > 0 else 1 - u, v)))(fn, s), 8, 10, .015, "black")
    return [p]


@model("ga_helm")
def _():
    """A palace guard's helm: gold, a blue crest. The crown of her head at the origin."""
    p = Part("Helm", sharp=50)
    p.lathe("gold", [(.30, -.16), (.32, -.1), (.29, .06), (.2, .18), (0, .23)], 18)
    p.lathe("gold_d", [(.30, -.17), (.345, -.15), (.345, -.10), (.30, -.09)], 18)
    p.plate("gold_l", [(-.07, -.1), (.07, -.1), (.04, .14), (-.04, .14)], .04, (0, 0, -.30), (-14, 0, 0), bevel=.01)
    pts = [(0, .16 + .16 * math.sin(math.pi * i / 8), -.26 + i * .085) for i in range(9)]
    for i in range(len(pts) - 1):
        p.box("blue" if i % 2 else "blue_d", (.09, .20, .10), (0, pts[i][1] + .08, pts[i][2]), (0, 0, 0), .025)
    return [p]


@model("ga_armor")
def _():
    """And his gold back and breast."""
    p = Part("Armor", sharp=50)
    for s in (-1, 1):
        fn = over_back(-.34, .22, 1.20, .02, .0)(s)
        sheet(p, "gold", (lambda f, s: (lambda u, v: f(u if s > 0 else 1 - u, v)))(fn, s), 6, 8, .03, "gold_d")
    M = xf((0, 1.12, -.40), (-38, 0, 0))
    p.lathe("gold_l", [(.26, -.05), (.33, -.03), (.33, .03), (.25, .06)], 18, M=M)
    p.plate("blue", star_pts(.10, .045), .04, (0, .92, -.67), (-20, 180, 0), bevel=.01)
    return [p]


# --- the two of them --------------------------------------------------------------------------------

def flow(name, keys, root, path, r0, r1, spread, seg=6):
    """Hair like slow water: ribbons side by side, one part each (it sways from its root)."""
    out = []
    n = len(keys)
    for i, k in enumerate(keys):
        q = Part("%s_%d" % (name, i), pivot=root, sharp=80)
        f = (i - (n - 1) / 2)
        pts = []
        for j, (x, y, z) in enumerate(path):
            t = j / (len(path) - 1)
            up = f * spread * (1 - .15 * t)
            pts.append((x + .03 * f * math.sin(j * 1.3), y - up * (.55 + .45 * t), z + up * .22))
        m = len(pts)
        rr = [r0 + (r1 - r0) * math.sin(math.pi * min(1.0, (j / (m - 1)) * .82 + .10)) for j in range(m)]
        rr[-1] = .012
        q.tube(k, pts, rr, 8, 4, .45)
        out.append(q)
    return out


def royal_hair(pre, keys, stars=None):
    @model(pre + "_mane")
    def _():
        # From the brow back over the crest and away behind her, on the off side of her face.
        root = (.02, 1.86, -.60)
        path = [(.02, 1.80, -.78), (.10, 2.02, -.62), (.20, 2.02, -.34), (.30, 1.82, -.06), (.36, 1.62, .22), (.36, 1.54, .52), (.30, 1.60, .84), (.24, 1.74, 1.14)]
        out = flow("Mane", keys, root, path, .09, .20, .185)
        if stars:
            for q in out:
                for a in range(3):
                    v = q.v[(a * 37 + 60) % len(q.v)]
                    q.ball(stars, .018, tuple(v), seg=5, rings=4)
        lock = Part("Lock", pivot=(-.02, 1.90, -.66), sharp=80)
        lock.tube(keys[0], [(0, 1.92, -.62), (-.14, 1.98, -.72), (-.27, 1.84, -.76), (-.33, 1.60, -.66), (-.30, 1.36, -.58)], [.07, .10, .09, .06, .015], 8, 4, .5)
        lock.tube(keys[1], [(0, 1.94, -.56), (-.17, 1.99, -.62), (-.31, 1.80, -.62), (-.37, 1.50, -.52), (-.33, 1.22, -.46)], [.07, .11, .10, .07, .015], 8, 4, .5)
        return out + [lock]

    @model(pre + "_tail")
    def _():
        root = (0, 1.02, .52)
        path = [(0, 1.02, .50), (.03, 1.16, .72), (.05, 1.10, 1.02), (.04, .86, 1.28), (0, .66, 1.56), (-.04, .62, 1.88), (-.06, .72, 2.18)]
        return flow("Tail", keys, root, path, .08, .19, .165)


royal_hair("ga_cel", ["teal_l", "sky", "violet_l", "pink"])
royal_hair("ga_luna", ["night_l", "night", "night_l", "night_d"], "white")


def regalia(pre, a, b, gem, moon):
    @model(pre + "_crown")
    def _():
        p = Part("Crown", sharp=60)
        for i in range(5):
            t = math.radians(-56 + 28 * i)
            h = [.12, .17, .30, .17, .12][i]
            p.plate(a, [(-.06, 0), (.06, 0), (.03, h * .6), (0, h), (-.03, h * .6)], .035, (math.sin(t) * .235, 0, -math.cos(t) * .235), (0, -math.degrees(t), 0), bevel=.01)
        p.tube(a, [(math.sin(math.radians(-80 + 16 * i)) * .24, 0, -math.cos(math.radians(-80 + 16 * i)) * .24) for i in range(11)], .03, 7, 1)
        p.ball(gem, (.035, .05, .02), (0, .13, -.262), seg=8, rings=6)
        return [p]

    @model(pre + "_collar")
    def _():
        p = Part("Collar", sharp=60)
        M = xf((0, 1.10, -.42), (-40, 0, 0))
        p.lathe(a, [(.25, -.07), (.33, -.06), (.345, 0), (.30, .06), (.24, .07)], 24, M=M)
        p.lathe(b, [(.335, -.035), (.36, 0), (.335, .03)], 24, M=M)
        p.plate(a, [(-.2, .1), (.2, .1), (.12, -.12), (0, -.2), (-.12, -.12)], .06, (0, .98, -.69), (-22, 180, 0), bevel=.02)
        if moon:
            p.lathe("white", [(0, 0), (.075, 0), (.06, .02), (0, .025)], 14, (0, .97, -.725), (-112, 0, 0))
            p.lathe(a, [(0, 0), (.062, 0), (.05, .03), (0, .035)], 14, (-.03, .99, -.73), (-112, 0, 0))
        else:
            p.ball(gem, (.06, .08, .04), (0, .97, -.73), seg=10, rings=7)
        return [p]


regalia("ga_cel", "gold", "gold_l", "grape_l", False)
regalia("ga_luna", "black", "black_l", "water_l", True)


@model("ga_shoe")
def _():
    """A royal shoe, its sole at the origin; tinted."""
    p = Part("Shoe", sharp=60)
    p.lathe("tint", [(.15, 0), (.16, .03), (.135, .2), (.15, .25), (.12, .26)], 14)
    p.plate("tint_l", [(-.06, .16), (.06, .16), (0, .36)], .03, (0, 0, -.14), (-8, 0, 0), bevel=.01)
    return [p]


# --- the coach ----------------------------------------------------------------------------------------

def coach_wheel(name, r, at):
    q = Part(name, pivot=at, sharp=50)
    M = xf(at, (0, 0, 90))
    n = 10
    q.lathe("gold", [(r - .1, -.06), (r, -.06), (r, .06), (r - .1, .06), (r - .1, -.06)], 28, M=M)
    q.lathe("gold_l", [(0, -.12), (.14, -.1), (.14, .1), (0, .12)], 12, M=M)
    for i in range(n):
        a = math.tau * i / n
        q.beam("violet_l", at, (at[0], at[1] + math.cos(a) * (r - .06), at[2] + math.sin(a) * (r - .06)), .07, .07)
    return q


@model("ga_coach")
def _():
    """An open coach, running toward -z: a shell of violet and gold, two benches facing, a shaft."""
    p = Part("Coach", sharp=50)

    def hull(u, v):
        # u round from one side under to the other; v along.
        t = v * 2 - 1
        a = (u - .5) * math.pi * 1.06
        w = 1.02 * (1 - .16 * t * t)
        d = .95 * (1 - .28 * t * t)
        rise = .55 * abs(t) ** 2.4
        return (math.sin(a) * w, 1.75 + rise * .9 - math.cos(a) * d * (1.0), t * 1.75)
    sheet(p, "violet", hull, 16, 14, .06, "gold")
    rim = []
    for s in (-1, 1):
        rim = [tuple(Vector(hull(0 if s < 0 else 1, j / 14)) + Vector((0, .03, 0))) for j in range(15)]
        p.tube("gold", rim, .07, 7, 1)
    for t in (0.0, 1.0):
        p.tube("gold", [tuple(Vector(hull(i / 16, t))) for i in range(17)], .07, 7, 1)
    for s in (-1, 1):
        sun_disc(p, (s * 1.05, 1.46, 0), .36, (0, s * 90, 0), 12)
        for z in (-1.0, 1.0):
            p.tube("gold_l", [(s * .96, 1.75, z * .5), (s * 1.0, 1.42, z * .95), (s * .9, 1.7, z * 1.3), (s * .93, 1.9, z * 1.05)], (.05, .03), 6, 3)
        p.lathe("gold", [(.05, 0), (.04, .4), (.16, .46)], 8, (s * 1.02, 2.0, -1.45))
        p.ball("lamp", .17, (s * 1.02, 2.6, -1.45), seg=10, rings=7)
        p.lathe("gold", [(.13, 2.72), (.03, 2.86), (0, 3.0)], 8, (s * 1.02, 0, -1.45))
    p.box("grape_d", (1.5, .12, 2.7), (0, 1.12, 0), bevel=.03)
    for z, s in ((-1.05, 1), (1.05, -1)):
        p.box("pink", (1.46, .28, .7), (0, 1.36, z), bevel=.1, seg=2)
        p.box("pink_d", (1.42, .85, .2), (0, 1.86, z - s * .38), (s * -10, 0, 0), .08, seg=2)
        for i in range(3):
            p.ball("gold", .035, (-.42 + i * .42, 1.95, z - s * .26), seg=6, rings=4)
    for z in (-1.35, 1.35):
        p.tube("gold_d", [(-1.25, .72 if z < 0 else .85, z), (1.25, .72 if z < 0 else .85, z)], .06, 7, 1)
        for s in (-1, 1):
            p.tube("gold", [(s * .8, .75, z), (s * .95, 1.0, z * 1.15), (s * .85, 1.35, z * 1.05)], .06, 7, 3)
    for s in (-1, 1):
        p.tube("gold", [(s * .5, .8, -1.4), (s * .95, .85, -2.4), (s * .95, .9, -4.6)], .05, 7, 3)
    p.tube("gold", [(-.95, .9, -4.4), (.95, .9, -4.4)], .05, 7, 1)
    out = [p]
    for s, nm in ((-1, "L"), (1, "R")):
        out.append(coach_wheel("WheelF" + nm, .72, (s * 1.22, .72, -1.35)))
        out.append(coach_wheel("WheelB" + nm, .92, (s * 1.22, .92, 1.35)))
    return out


# --- paper ----------------------------------------------------------------------------------------------

@model("ga_letter")
def _():
    """The invitation: a thick folded card, violet ribbon, a gold seal with the sun. Faces +z."""
    p = Part("Letter", sharp=50)
    p.box("paper", (.62, .42, .03), (0, 0, 0), bevel=.01)
    p.box("gold", (.58, .38, .034), (0, 0, 0), bevel=0)
    p.box("cream", (.55, .35, .038), (0, 0, 0), bevel=0)
    p.plate("paper_d", [(-.30, .20), (0, -.03), (.30, .20)], .012, (0, 0, .024), bevel=.003)
    p.box("grape_l", (.05, .43, .045), (-.2, 0, 0), bevel=0)
    p.lathe("gold", [(0, 0), (.085, 0), (.09, .012), (.075, .024), (0, .026)], 16, (0, -.02, .028), (90, 0, 0))
    sun_disc(p, (0, -.02, .05), .055, rays=10)
    return [p]


@model("ga_list")
def _():
    """The doorkeeper's list: a scroll as long as he is tall, on a gold roll."""
    p = Part("List", sharp=50)
    for y in (.52, -.62):
        p.tube("gold", [(-.34, y, 0), (.34, y, 0)], .05, 8, 1)
        for s in (-1, 1):
            p.ball("gold_l", .07, (s * .36, y, 0), seg=8, rings=5)
    sheet(p, "paper", lambda u, v: ((u - .5) * .56, .5 - v * 1.1, .03 * math.sin(v * 6)), 2, 10, .01)
    for i in range(11):
        w = .2 + .22 * ((i * 7) % 5) / 5
        y = .4 - i * .085
        p.box("wood_dd", (w, .018, .01), (-.24 + w / 2, y, .03 * math.sin((.5 - y) / 1.1 * 6) + .012), bevel=0)
    return [p]


@model("ga_glass")
def _():
    """A tall glass of something pink."""
    p = Part("Glass", sharp=50)
    p.lathe("water_ll", [(.09, 0), (.015, .02), (.015, .16), (.07, .24), (.085, .4), (.075, .4), (0, .36)], 10, keys=["gold", "gold", "water_ll", "pink", "water_ll", "pink"])
    return [p]


@model("ga_step")
def _():
    """Where the next step of the dance falls: a flat gold petal ring, .75 out, that lights."""
    p = Part("Step", sharp=60)
    for i in range(8):
        a = math.tau * i / 8
        flat_poly(p, "tint", [(math.sin(a) * .34, math.cos(a) * .34), (math.sin(a + .26) * .60, math.cos(a + .26) * .60), (math.sin(a) * .84, math.cos(a) * .84), (math.sin(a - .26) * .60, math.cos(a - .26) * .60)], .0)
    flat_ring(p, "tint_l", 0, .26, .0, 20)
    return [p]


@model("ga_trumpet")
def _():
    """A herald's long horn along -z, a violet flag with a sun under it."""
    p = Part("Horn", sharp=50)
    p.lathe("gold", [(.05, 0), (.028, .05), (.03, 1.1), (.07, 1.4), (.17, 1.6), (.15, 1.6), (.05, 1.4)], 12, (0, 0, 0), (-90, 0, 0))

    def fn(u, v):
        return (.02 * math.sin(u * 9) * v, -.03 - v * .55, -.35 - u * .65)
    sheet(p, "grape_l", fn, 6, 4, .012, "gold")
    return [p]


# --- the jar, the dark and the sitting (docs/AREA_DEPTH.md 6) ------------------------------------------

@model("ga_cushion")
def _():
    """What a jar is brought in on: a gold stand to the chest, a plum cushion with tassels."""
    p = Part("Stand")
    p.lathe("gold_d", [(.30, 0), (.32, .06), (.14, .16), (.06, .24)], 14)
    p.lathe("gold", [(.055, .22), (.05, .62), (.11, .70), (.07, .76), (.24, .86), (.26, .90), (0, .90)], 14)
    p.puffs("grape", [((0, .96, 0), (.30, .10, .30))], 16, 9)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        x, z = math.sin(a) * .27, math.cos(a) * .27
        p.ball("gold_l", .035, (x, .95, z), seg=7, rings=5)
        p.lathe("gold", [(.012, 0), (.04, -.14), (0, -.13)], 7, (x, .94, z))
    return [p]


@model("ga_lampstand")
def _():
    """A turned table lamp's foot, .55 high, a ring on it to stand a jar in: with a shade over it, a lamp again."""
    p = Part("Foot")
    p.lathe("wood_d", [(.42, 0), (.44, .06), (.30, .12), (.12, .18)], 18)
    p.lathe("wood", [(.11, .16), (.08, .22), (.16, .32), (.09, .42), (.20, .50), (.24, .52), (.24, .56), (0, .55)], 18)
    p.ring("gold", .20, .025, (0, .56, 0), seg=20, rs=6)
    for s in (-1, 1):
        p.tube("gold", [(s * .20, .54, 0), (s * .30, .75, 0), (s * .25, 1.0, 0), (0, 1.10, 0)], (.018, .018), 6, 5)
    return [p]


@model("ga_taper")
def _():
    """The lamplighter's pole, 2.2 long, along -z from the origin and up: "Flame" is its own part."""
    p = Part("Pole")
    p.beam("wood_d", (0, 0, .5), (0, .9, -1.4), .045)
    p.lathe("gold", [(.05, 0), (.07, .06), (.05, .14), (0, .14)], 9, (0, .88, -1.40), (0, 0, 0))
    q = Part("Flame", pivot=(0, 1.04, -1.42))
    q.lathe("lamp", [(0, 1.02), (.07, 1.09), (.05, 1.18), (0, 1.32)], 9, (0, 0, -1.42))
    return [p, q]


@model("ga_frame")
def _():
    """A gold frame for a wall, 1.5 by 1.9, back at z 0, its hook at the top; "Canvas" is a plain sheet to paint."""
    p = Part("Frame")
    for x, y, w, h in ((0, .95, 1.62, .16), (0, -.95, 1.62, .16), (-.75, 0, .16, 1.9), (.75, 0, .16, 1.9)):
        p.box("gold", (w, h, .14), (x, y, .07), bevel=.05)
    for x in (-.75, .75):
        for y in (-.95, .95):
            p.ball("gold_l", .12, (x, y, .13), seg=9, rings=6)
    sun_disc(p, (0, 1.08, .10), .17, rays=10)
    p.box("gold_d", (.74, .17, .05), (0, -1.16, .04), bevel=.02)
    p.box("cream", (.62, .09, .02), (0, -1.16, .07), bevel=.005)
    p.box("grape_d", (1.36, 1.76, .04), (0, 0, .02), bevel=0)
    return [p]


@model("ga_easel")
def _():
    """Three legs and a ledge, its back to you as you sit: the picture is on the far side."""
    p = Part("Easel")
    for s in (-1, 1):
        p.beam("wood", (s * .62, 0, .0), (s * .10, 2.3, .0), .055)
    p.beam("wood_d", (0, 0, .85), (0, 2.2, .06), .05)
    p.beam("wood_d", (-.7, .82, -.02), (.7, .82, -.02), .07)
    p.beam("wood_d", (-.34, 1.55, 0), (.34, 1.55, 0), .04)
    return [p]


@model("ga_stool")
def _():
    """A round velvet stool to sit for a picture on, .42 high."""
    p = Part("Stool")
    p.lathe("gold", [(.52, 0), (.54, .05), (.40, .10), (.36, .26), (.50, .30), (.50, .34)], 20)
    p.puffs("grape", [((0, .36, 0), (.52, .08, .52))], 20, 8)
    return [p]


# --- the evening it all comes down (world/gala_crash.gd) --------------------------------------------

@model("ga_drum")
def _():
    """What the statue stands on: a black and gold checkered drum, 1.1 high (The Best Night Ever, on the wiki)."""
    p = Part("Drum")
    n, r = 16, 1.05
    p.lathe("gold", [(r + .1, 0), (r + .1, .1), (r, .14)], 32)
    for j in range(2):
        y0, y1 = .14 + j * .41, .14 + (j + 1) * .41
        for i in range(n):
            a0, a1 = math.tau * i / n, math.tau * (i + 1) / n
            v = [(math.sin(a) * r, y, math.cos(a) * r) for a, y in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))]
            p.add(v, [[0, 1, 2, 3]], "night" if (i + j) % 2 else "gold_l")
    p.lathe("gold", [(r, .96), (r + .1, 1.0), (r + .1, 1.1), (0, 1.1)], 32, keys=["gold", "gold", "pearl"])
    return [p]


@model("ga_colseg")
def _():
    """A length of a broken column, lying along x, 2.2 long; its ends are rough."""
    p = Part("Seg")
    rng = random.Random(7)
    n = 14
    rings = []
    for x, jag in ((-1.1, .22), (-.9, 0), (.9, 0), (1.1, .22)):
        rings.append([(x + rng.uniform(-jag, jag), .44 + .44 * math.cos(math.tau * i / n), .44 * math.sin(math.tau * i / n)) for i in range(n)])
    v = [q for r in rings for q in r]
    for k in range(3):
        p.add(v, [[k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i] for i in range(n)], "pearl" if k == 1 else "pearl_d")
    for x, r, flip in ((-1.0, rings[0], False), (1.0, rings[3], True)):
        w = [(x, .44, 0)] + r
        f = [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)]
        p.add(w, [g[::-1] for g in f] if flip else f, "stone_l")
    return [p]


@model("ga_rubble")
def _():
    """A flat scatter of chips, nothing over .2 high: hooves go through it."""
    p = Part("Rubble")
    rng = random.Random(11)
    for i in range(22):
        a, d = rng.uniform(0, math.tau), 1.5 * math.sqrt(rng.random())
        s = rng.uniform(.10, .30)
        p.box(["pearl", "pearl_d", "stone_l", "gold"][0 if i % 7 else 3] if i % 3 else "pearl_d", (s, s * .55, s * .8), (math.cos(a) * d, s * .22, math.sin(a) * d), (rng.uniform(-14, 14), rng.uniform(0, 90), rng.uniform(-14, 14)), .02)
    return [p]


@model("ga_chunk")
def _():
    """A piece of the ceiling with a gold rose on it, 1.8 across, its face down."""
    p = Part("Chunk")
    rng = random.Random(3)
    n = 9
    o = [(math.cos(math.tau * i / n) * .9 * rng.uniform(.75, 1.1), math.sin(math.tau * i / n) * .9 * rng.uniform(.75, 1.1)) for i in range(n)]
    v = [(x, 0, z) for x, z in o] + [(x * .82, .42, z * .82) for x, z in o]
    p.add(v, [[i, i + 1 if i < n - 1 else 0, n + (i + 1) % n, n + i][::-1] for i in range(n)], "pearl_d")
    p.add([(x, 0, z) for x, z in o], [list(range(n))], "pearl")
    p.add([(x * .82, .42, z * .82) for x, z in o], [list(range(n))[::-1]], "stone_l")
    p.lathe("gold", [(0, -.08), (.3, -.06), (.36, 0)], 14)
    return [p]
