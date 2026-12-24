"""The Crystal Caves' models (docs/AREA_CAVES.md). Run by build_game_props.py, in its namespace.

Parts named Gem* are crystal: the game draws them with shaders/cave_gem.gdshader, which reads how
light a face's swatch is (blue: a face in shade, sky: a face, water_ll: the pale line of an edge).
Everything else wears the palette like any prop."""

GEM_KEYS = ("sky", "blue", "sky", "sky", "blue", "sky")


def crystal(p, base, tip, R, n=6, seed=1, point=.3, edge=.09, waist=.92):
    """A chunky six sided crystal from base to tip: worn edges in a paler color, a crooked point."""
    rng = random.Random(seed)
    a, b = Vector(base), Vector(tip)
    L = (b - a).length
    bm = bmesh.new()
    off = rng.uniform(0, 1)
    ang = [math.tau * (i + off + rng.uniform(-.13, .13)) / n for i in range(n)]
    rad = [R * rng.uniform(.88, 1.1) for i in range(n)]
    lo = [bm.verts.new((math.sin(t) * r * waist, 0, math.cos(t) * r * waist)) for t, r in zip(ang, rad)]
    hi = [bm.verts.new((math.sin(t) * r, L * (1 - point) + rng.uniform(-.09, .09) * L * point * 3, math.cos(t) * r)) for t, r in zip(ang, rad)]
    top = bm.verts.new((rng.uniform(-.3, .3) * R, L, rng.uniform(-.3, .3) * R))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([lo[i], lo[j], hi[j], hi[i]])
        bm.faces.new([hi[i], hi[j], top])
    bm.faces.new(lo[::-1])
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if min(v.co.y for v in e.verts) > .001 or abs(e.verts[0].co.y - e.verts[1].co.y) > .01],
                    offset=edge * R * 1.6, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    keys = []
    areas = sorted((f.calc_area() for f in bm.faces), reverse=True)
    cut = areas[min(len(areas) - 1, 2 * n)] * .999
    for f in bm.faces:
        if f.calc_area() < cut and len(f.verts) <= 4:
            keys.append("water_ll")
        else:
            t = math.atan2(f.normal.x, f.normal.z)
            keys.append("blue" if int((t + math.pi) / math.tau * n * 1.01) % 3 == 1 or f.normal.y < -.5 else "sky")
    return p.add_bm(bm, keys, aim(a, b))


def cluster(p, seed, count, H, R, spread, lean=.55, at=(0, 0, 0)):
    rng = random.Random(seed)
    at = Vector(at)
    crystal(p, at + Vector((0, -.3, 0)), at + Vector((rng.uniform(-.1, .1) * H, H, rng.uniform(-.1, .1) * H)), R, seed=seed)
    for k in range(count):
        a = math.tau * (k + rng.uniform(-.2, .2)) / count
        d = Vector((math.sin(a), 0, math.cos(a)))
        s = rng.uniform(.35, .8)
        b = at + d * spread * rng.uniform(.5, .8)
        crystal(p, b + Vector((0, -.3, 0)), b + d * H * s * lean + Vector((0, H * s, 0)), R * (.45 + .4 * s), seed=seed * 7 + k)


def _timber(p, rng, x0, x1, H, z, w=.34):
    """A pit prop: two posts and a cap, a little crooked."""
    for s, x in ((-1, x0), (1, x1)):
        p.beam(rng.choice(["wood_d", "wood"]), (x - s * .12, -.3, z + rng.uniform(-.1, .1)), (x + s * .04, H, z), w, w, .05)
        p.box("wood_dd", (w * 1.35, .12, w * 1.35), (x, H - .5, z), (0, rng.uniform(-8, 8), 0), .03)
    p.beam("wood_d", (x0 - .45, H + rng.uniform(-.06, .06), z), (x1 + .45, H + rng.uniform(-.06, .06), z), w * 1.1, w, .05)


@model("cv_tunnel")
def _():
    """The mine tunnel, on the same line as ef_tunnel (TUNNEL): In is the rock seen from inside, Out
    the hill over it, Floor what you walk on, Roots the props and the rails (nothing to bump into)."""
    fr = _tframes()
    rng = random.Random(15)
    shell, out, floor, wood = Part("In", sharp=24), Part("Out", sharp=40), Part("Floor", sharp=60), Part("Roots", sharp=40)
    N = 9
    vi, vo = [], []
    for i, (p, d, s) in enumerate(fr):
        for k in range(N):
            a = math.pi * k / (N - 1)
            r = 1.0 + .1 * math.sin(k * 2.7 + i * 1.7) + .05 * math.sin(k * 5.1 + i * 3.1)
            vi.append(p + s * (math.cos(a) * 2.15 * r) + Vector((0, math.sin(a) * 3.9 * r - .02, 0)) + d * .16 * math.sin(k * 4.3 + i))
            q = 1.0 + .12 * math.sin(k * 1.7 + i * .6)
            vo.append(p + s * (math.cos(a) * 3.6 * q) + Vector((0, math.sin(a) * 4.9 * q - .5, 0)))
    fi, fo, ki, ko = [], [], [], []
    for i in range(len(fr) - 1):
        for k in range(N - 1):
            a, b, c, e = i * N + k, i * N + k + 1, (i + 1) * N + k + 1, (i + 1) * N + k
            fi += [[a, e, b], [b, e, c]]
            t = ["stone_dd", "stone_d", "stone_dd", "black_l"]
            ki += [t[(i * 3 + k * 5) % 4], t[(i * 5 + k * 3 + 1) % 3]]
            fo.append([a, b, c, e])
            ko.append("leaf_d" if 1 < k < N - 3 else "stone_d")
    shell.add(vi, fi, ki)
    out.add(vo, fo, ko)
    for i in range(1, len(fr), 5):
        p, d, s = fr[i]
        M = Matrix.Translation(p) @ Matrix.Rotation(math.atan2(d.x, d.z), 4, "Y")
        q = Part("t")
        _timber(q, rng, -1.72, 1.72, 3.05, 0)
        for f, m in zip(q.f, q.m):
            pass
        wood.add([M @ v for v in q.v], q.f, [q.mats[m] for m in q.m])
    # Rails and sleepers down the middle.
    for u in (-.55, .55):
        wood.tube("iron", [p + s * u + Vector((0, .2, 0)) for p, d, s in fr[::2]], .05, 5, 1)
    L = [p for p, d, s in fr]
    for i in range(0, len(fr) - 1, 1):
        p, d, s = fr[i]
        wood.beam("wood_dd", p - s * .85 + Vector((0, .1, 0)), p + s * .85 + Vector((0, .1, 0)), .22, .1, .02)
    fl, ff, fk = [], [], []
    for i, (p, d, s) in enumerate(fr):
        for u in (-2.3, -1.3, 0, 1.3, 2.3):
            fl.append(p + s * u + Vector((0, .12 if abs(u) > 2 else .02 + .03 * math.sin(i * 1.3 + u * 2), 0)))
    for i in range(len(fr) - 1):
        for k in range(4):
            a = i * 5 + k
            ff.append([a, a + 1, a + 6, a + 5])
            fk.append("soil" if k in (1, 2) else "stone_d")
    floor.add(fl, ff, fk)
    # A few small ones, already growing through.
    gem = Part("Gem", sharp=12)
    for i, sd, u in ((6, 1, 3), (13, -1, 4), (19, 1, 5), (25, -1, 6), (31, 1, 7), (36, -1, 8)):
        p, d, s = fr[min(i, len(fr) - 1)]
        cluster(gem, 40 + u, 3, .75, .15, .3, at=p + s * sd * 1.75)
    return [shell, out, floor, wood, gem]


@model("cv_mouth")
def _():
    """The mine mouth: a timber door frame 3.7 wide and 3.5 high in an outcrop of the valley's rock with
    grass on its top, crystals pushing out of it. The hole faces -z at the origin."""
    p = Part("Rock", sharp=30)
    rng = random.Random(21)
    for (x, y, z, w, h, d, r) in ((-4.0, 1.6, .7, 3.8, 6.0, 4.4, 12), (4.1, 1.5, .8, 3.9, 5.6, 4.6, -10), (-2.4, 5.6, 1.2, 4.2, 3.2, 4.2, 8),
                                  (2.2, 5.5, 1.3, 4.6, 3.0, 4.4, -14), (0, 6.2, 2.2, 4.6, 3.2, 4.4, 30), (-6.8, .6, 1.8, 3.4, 3.8, 4.2, 40),
                                  (6.9, .5, 2.0, 3.4, 3.4, 4.0, -30), (-5.2, 4.4, 2.8, 4.0, 3.6, 4.6, 0), (5.2, 4.2, 2.8, 4.2, 3.4, 4.6, 20)):
        p.rock(rng.choice(["stone", "stone_d", "stone"]), (w, h, d), (x, y, z), (rng.uniform(-6, 6), r, rng.uniform(-6, 6)), int(x * 10) + 99, 18, top="leaf")
    for k in range(9):
        a = rng.uniform(-1, 1)
        p.rock("stone_d", (rng.uniform(.5, 1.1),) * 3, (math.copysign(3.0 + 3.5 * abs(a), a), .15, -1.6 - rng.uniform(0, 1.6)), (0, k * 50, 0), 70 + k, 11)
    w = Part("Wood")
    _timber(w, rng, -1.95, 1.95, 3.55, -1.35, .46)
    _timber(w, rng, -1.85, 1.85, 3.4, .3, .4)
    w.beam("wood", (-2.5, 4.05, -1.45), (2.5, 4.15, -1.45), .3, .5, .05)
    # Rails run out of it and stop.
    for u in (-.55, .55):
        w.tube("iron", [(u, .14, 1.0), (u, .13, -2.5), (u + .05, .12, -5.2)], .05, 5, 2)
    for k in range(6):
        w.beam("wood_dd", (-.85, .06, .6 - k * 1.05), (.85, .06, .55 - k * 1.05 + rng.uniform(-.1, .1)), .22, .1, .02)
    # A lantern on the post.
    w.beam("iron_d", (1.95, 3.0, -1.6), (1.95, 3.05, -2.25), .07, .07, .01)
    w.box("iron", (.3, .06, .3), (1.95, 2.84, -2.2), bevel=.02)
    w.box("lamp", (.2, .3, .2), (1.95, 2.64, -2.2), bevel=.04)
    w.box("iron", (.3, .06, .3), (1.95, 2.46, -2.2), bevel=.02)
    g = Part("Gem", sharp=12)
    cluster(g, 3, 4, 1.7, .32, .7, at=(-3.6, .1, -1.9))
    cluster(g, 5, 3, 1.2, .24, .5, at=(3.5, .1, -2.2))
    cluster(g, 9, 3, 1.3, .26, .5, at=(-1.4, 6.6, .2))
    cluster(g, 12, 3, .8, .17, .35, at=(-5.6, 0, -2.8))
    cluster(g, 14, 2, .55, .12, .3, at=(4.9, 0, -3.8))
    return [p, w, g]


@model("cv_plug")
def _():
    """What has grown shut in the mouth: eight fat crystals, one part each (Gem0 to Gem7, the ones Spike
    starts with first), 3.8 wide and 3.6 high, their feet at the origin."""
    out = []
    spots = [((.2, -.2, -.7), (.5, 1.9, -1.1), .5), ((-.8, -.2, -.5), (-1.0, 2.2, -.8), .52), ((1.2, -.2, -.4), (1.5, 2.5, -.5), .5), ((-.2, -.2, 0), (0, 3.4, -.3), .7),
             ((-1.5, -.2, 0), (-1.7, 3.2, .1), .6), ((1.0, -.2, .2), (.9, 3.5, .2), .62), ((1.75, .2, 0), (1.7, 3.3, .3), .4), ((-.9, 0, .4), (-.8, 3.6, .3), .6)]
    for k, (a, b, r) in enumerate(spots):
        g = Part("Gem%d" % k, a, sharp=12)
        crystal(g, a, b, r, seed=31 + k)
        out.append(g)
    return out


def _slab(name, seed, W, H, n=5):
    p = Part("Rock", sharp=28)
    rng = random.Random(seed)
    keys = ["stone_d", "stone_dd", "stone_d", "stone"]
    for k in range(n):
        x = (k - (n - 1) / 2) * W / n + rng.uniform(-.3, .3)
        h = H * rng.uniform(.72, 1.05)
        p.rock(rng.choice(keys), (W / n * 1.9, h, rng.uniform(2.0, 3.0)), (x, h * .42, rng.uniform(-.4, .3)), (rng.uniform(-7, 7), rng.uniform(-20, 20), rng.uniform(-7, 7)), seed * 10 + k, 17)
    for k in range(3):
        p.rock("stone_d", (1.5, 1.2, 1.4), (rng.uniform(-W / 2, W / 2), .2, 1.3), (0, k * 70, 0), seed * 20 + k, 12)
    return [p]


for _n, _s, _w, _h in (("cv_wall_a", 3, 5.0, 6.5), ("cv_wall_b", 8, 4.2, 8.5), ("cv_wall_c", 14, 6.0, 5.0)):
    BUILDERS[_n] = (lambda n=_n, s=_s, w=_w, h=_h: _slab(n, s, w, h))


@model("cv_tooth")
def _():
    """A stalagmite, 3 high: stacked worn rings. Upside down it hangs."""
    p = Part("Rock", sharp=34)
    p.lathe("stone_d", [(.95, -.4), (.8, .1), (.86, .35), (.6, .7), (.64, .95), (.42, 1.4), (.45, 1.6), (.26, 2.2), (.28, 2.35), (.1, 2.9), (0, 3.0)], 9, wave=.09, waves=4)
    p.lathe("stone_dd", [(.5, -.4), (.42, .2), (.45, .4), (.24, 1.0), (.1, 1.45), (0, 1.5)], 8, (.95, 0, .35), wave=.09, waves=3)
    return [p]


@model("cv_shard_a")
def _():
    g = Part("Gem", sharp=12)
    cluster(g, 101, 5, 1.5, .27, .6)
    return [g]


@model("cv_shard_b")
def _():
    g = Part("Gem", sharp=12)
    cluster(g, 113, 4, 2.7, .46, 1.0, .5)
    return [g]


@model("cv_shard_c")
def _():
    """Low and wide, for the feet of walls."""
    g = Part("Gem", sharp=12)
    cluster(g, 127, 6, .8, .2, .75, 1.0)
    return [g]


@model("cv_big")
def _():
    """One as big as a tree, 9 high, and two at its foot."""
    g = Part("Gem", sharp=12)
    crystal(g, (0, -.8, 0), (.7, 9, .4), 1.25, seed=5, point=.24, edge=.06)
    crystal(g, (1.1, -.6, .5), (2.7, 4.8, 1.3), .7, seed=6)
    crystal(g, (-1.0, -.6, .3), (-2.1, 3.4, .9), .6, seed=8)
    crystal(g, (.1, -.6, 1.2), (.4, 2.1, 2.5), .42, seed=9)
    return [g]


@model("cv_turner")
def _():
    """A cut gem in a stone cup, for leaning on: the cup is 1.1 high, the gem (its own part, turning about y)
    is centered 1.65 up, its bright face toward +z."""
    p = Part("Cup", sharp=36)
    p.lathe("stone_d", [(1.0, -.2), (1.0, .06), (.86, .16), (.5, .24), (.36, .5), (.36, .78), (.62, 1.0), (.66, 1.12), (.5, 1.14), (.3, 1.02), (0, 1.0)], 10)
    p.ring("gold", .64, .065, (0, 1.08, 0), seg=20)
    p.ring("gold_d", .4, .05, (0, .34, 0), seg=16)
    for k in range(5):
        a = math.tau * (k + .5) / 5
        p.rock("stone", (.42, .34, .36), (math.sin(a) * .95, .04, math.cos(a) * .95), (0, k * 60, 0), 50 + k, 11)
    g = Part("Gem", (0, 1.65, 0))
    # A brilliant: crown, girdle, pavilion, lying on its side so its table looks ahead.
    n = 8
    rings = [(.30, .50), (.52, .28), (.56, .12), (.50, -.02), (.0, -.56)]
    verts, faces, keys = [], [], []
    for r, z in rings[:-1]:
        for i in range(n):
            a = math.tau * (i + (.5 if r == .52 else 0)) / n
            verts.append((math.sin(a) * r, 1.65 + math.cos(a) * r, z))
    verts.append((0, 1.65, -.56))
    faces.append(list(range(n))[::-1])
    keys.append("water_ll")
    for j in range(3):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            c, d = b + n, a + n
            faces += [[a, b, c, d]]
            keys.append(["sky", "water_ll", "blue"][(j * 2 + i) % 3] if j != 1 else "water_ll")
    for i in range(n):
        faces.append([3 * n + i, 3 * n + (i + 1) % n, 4 * n])
        keys.append("sky" if i % 2 else "blue")
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    g.sharp = 8
    g.add_bm(bm, keys)
    # Two gold claws that hold it, and turn with it.
    h = Part("Claw", (0, 1.65, 0))
    for s in (-1, 1):
        h.tube("gold", [(s * .2, 1.06, 0), (s * .62, 1.2, -.02), (s * .72, 1.65, -.02), (s * .56, 1.86, -.02)], (.075, .045), 7, 3)
    return [p, g, h]


@model("cv_gate")
def _():
    """A gate of crystal: a stone arch 4.6 wide and 4.6 high, and seven blades shut across it (Gem0 to Gem6,
    each pivoting at its foot on the arch), round an eye (GemEye) 1.6 up. Faces -z."""
    p = Part("Arch", sharp=30)
    rng = random.Random(4)
    for k in range(11):
        a = math.pi * k / 10
        p.rock(rng.choice(["stone_d", "stone", "stone_d"]), (1.35, 1.35, 1.7), (math.cos(a) * 2.9, .1 + math.sin(a) * 4.5, 0), (0, 0, math.degrees(a) + rng.uniform(-12, 12)), 90 + k, 15)
    out = [p]
    c = Vector((0, 1.7, 0))
    for k in range(7):
        a = math.pi * (k * 1.16 - .08 * 6) / 6
        foot = Vector((math.cos(a) * 2.55, .3 + max(-.4, math.sin(a) * 4.1), .12 * (k % 2)))
        g = Part("Gem%d" % k, foot, sharp=12)
        crystal(g, foot, c + (c - foot) * .02 + Vector((0, 0, .12 * (k % 2))), .78, seed=61 + k, point=.45)
        out.append(g)
    e = Part("GemEye", (0, 1.7, -.35), sharp=10)
    e.lathe("sky", [(0, -.34), (.34, -.12), (.42, 0), (.34, .12), (0, .34)], 8, M=xf((0, 1.7, -.35), (90, 0, 0)), keys=["sky", "water_ll", "water_ll", "blue"])
    out.append(e)
    return out


@model("cv_step")
def _():
    """One stone of a bridge that grows under light: a flat six sided crystal 2.5 across, its top at y 0, a root below."""
    g = Part("Gem", sharp=12)
    g.lathe("sky", [(0, -1.5), (.45, -.9), (1.12, -.22), (1.25, -.1), (1.17, 0), (0, 0)], 6, keys=["blue", "sky", "blue", "water_ll", "sky"])
    return [g]


@model("cv_heart")
def _():
    """The heart of it: 17 high. A mass of fat crystals, two great shoulders and a point between, on roots of
    crystal that run out over the floor 16 each way and drink."""
    g = Part("Gem", sharp=12)
    for a, b, r, s in (((0, -1, 0), (0, 12.5, 0), 2.3, 1), ((-1.4, -1, .2), (-4.4, 15.5, .5), 2.0, 2), ((1.4, -1, .2), (4.2, 17, -.3), 2.1, 3), ((-1.2, -1, -1.0), (-2.2, 14, -2.4), 1.7, 4),
                       ((1.0, -1, -1.2), (1.9, 13.2, -2.8), 1.7, 5), ((-1.8, -1, 1.0), (-5.6, 8, 2.4), 1.25, 6), ((1.8, -1, 1.0), (5.8, 8.6, 2.2), 1.3, 7),
                       ((0, -1, 1.6), (.4, 6.4, 3.6), 1.15, 8), ((-.8, -1, -1.6), (-2.4, 7.2, -5.0), 1.2, 9), ((1.4, -1, 1.6), (2.8, 4.4, 4.6), .8, 10), ((-1.2, -1, 1.8), (-2.6, 4.0, 4.6), .75, 11)):
        crystal(g, a, b, r, seed=s, point=.26, edge=.055)
    r = Part("GemRoot", sharp=30)
    rng = random.Random(8)
    for k in range(11):
        a = math.tau * k / 11 + rng.uniform(-.12, .12)
        # Room to walk up to its face (toward -z).
        if abs(math.sin(a / 2 + math.pi / 2)) > .985:
            continue
        L = rng.uniform(11, 16)
        pts = []
        for i in range(7):
            t = i / 6
            w = a + .34 * math.sin(t * 5 + k) * t
            pts.append((math.sin(w) * (1.6 + L * t), .35 * (1 - t) - .1 + .06 * math.sin(i * 2.0), math.cos(w) * (1.6 + L * t)))
        r.tube("sky" if k % 2 else "blue", pts, (.62, .07), 6, 3)
        for i in (2, 4):
            x, y, z = pts[i]
            w = a + (.5 if i == 2 else -.55)
            r.tube("sky", [(x, y, z), (x + math.sin(w) * 1.8, y - .02, z + math.cos(w) * 1.8), (x + math.sin(w + .3) * 3.6, y - .1, z + math.cos(w + .3) * 3.6)], (.26, .05), 5, 2)
    return [g, r]


@model("cv_pane")
def _():
    """A standing frame for a glass 2.6 wide and 4.4 high (the game puts the glass in): a crystal pillar each side,
    small ones along the foot and over the top."""
    g = Part("Gem", sharp=12)
    crystal(g, (-1.65, -.5, 0), (-1.5, 5.4, 0), .42, seed=71)
    crystal(g, (1.65, -.5, 0), (1.5, 5.8, 0), .46, seed=72)
    crystal(g, (-1.8, 4.6, 0), (.5, 5.25, 0), .3, seed=73)
    crystal(g, (1.8, 4.7, .05), (-.4, 5.2, .05), .3, seed=74)
    for k in range(5):
        crystal(g, (-1.5 + k * .75, -.4, .2), (-1.6 + k * .8, .45 + .25 * (k % 2), .5), .2, seed=75 + k)
    return [g]


@model("cv_post")
def _():
    """One pillar of a long mirror's frame, 7 high."""
    g = Part("Gem", sharp=12)
    crystal(g, (0, -.8, 0), (.12, 7.2, 0), .5, seed=81, point=.18)
    crystal(g, (.2, -.5, .35), (.5, 2.0, .8), .3, seed=82)
    crystal(g, (-.1, -.5, -.4), (-.2, 3.2, -.8), .32, seed=83)
    return [g]


@model("cv_stump")
def _():
    """Where one was: a cup like the others, and a gem sawn off flat, clean and square."""
    p = Part("Cup", sharp=36)
    p.lathe("stone_d", [(1.0, -.2), (1.0, .06), (.86, .16), (.5, .24), (.36, .5), (.36, .78), (.62, 1.0), (.66, 1.12), (.5, 1.14), (.3, 1.02), (0, 1.0)], 10)
    p.ring("gold_d", .64, .065, (0, 1.08, 0), seg=20)
    g = Part("Gem", sharp=10)
    g.lathe("sky", [(.0, 1.0), (.3, 1.02), (.34, 1.2), (.34, 1.24), (0, 1.24)], 8, keys=["blue", "blue", "water_ll", "water_ll"])
    # Sawdust, and the saw.
    for k in range(5):
        p.ball("water_ll", (.16, .03, .13), (.5 + .2 * math.sin(k * 2.2), .27 - .02 * k, .55 + .25 * math.cos(k * 1.7)), seg=7, rings=4)
    p.plate("steel", [(-.75, 0), (.6, -.05), (.6, .2), (-.75, .12)], .025, (.75, .16, 1.0), (80, 20, 0), .005)
    p.ring("sun", .13, .045, (1.45, .16, .78), (0, 0, 0), 10, 5)
    return [p, g]


@model("cv_crate")
def _():
    """A long yellow box with straw in it and a gem's shape pressed into the straw. Empty."""
    p = Part("Crate")
    for x in (-.8, .8):
        p.box("sun", (.1, .62, 1.1), (x, .34, 0), bevel=.02)
    for z in (-.5, .5):
        p.box("sun", (1.6, .62, .1), (0, .34, z), bevel=.02)
        p.box("sun_d", (1.75, .1, .06), (0, .56, z * 1.12), bevel=.01)
    p.box("wood_d", (1.6, .08, 1.0), (0, .06, 0), bevel=0)
    p.box("straw", (1.5, .3, .95), (0, .3, 0), bevel=.1)
    p.lathe("straw_d", [(0, .455), (.34, .46), (.38, .47)], 8)
    # The house with the heart, on its long side.
    p.plate("maroon", [(-.2, 0), (.2, 0), (.2, .2), (.27, .2), (0, .42), (-.27, .2), (-.2, .2)], .02, (0, .12, -.565), bevel=.004)
    p.plate("sun_l", [(0, .06), (.08, .15), (.05, .2), (0, .17), (-.05, .2), (-.08, .15)], .02, (0, .12, -.578), bevel=.004)
    # Its lid, leaning.
    p.box("sun", (1.75, .07, 1.2), (.2, .42, .98), (62, 6, 0), bevel=.02)
    return [p]


@model("cv_cart")
def _():
    """A mine cart, 1.9 long, heaped with gray stones and one that is not."""
    p = Part("Cart")
    for x in (-.62, .62):
        p.plate("iron", [(-.85, .45), (.85, .45), (1.05, 1.35), (-1.05, 1.35)], .08, (x, 0, 0), (0, 90, 0), .02)
    for z in (-1, 1):
        p.box("iron_d", (1.2, .92, .08), (0, .9, z * .95), (z * 12, 0, 0), .02)
    p.box("iron_d", (1.2, .1, 1.7), (0, .46, 0), bevel=.02)
    for x in (-.55, .55):
        for z in (-.55, .55):
            p.disc("steel", .27, .1, (x + (.05 if x > 0 else -.15), .3, z), (0, 0, -90), 14)
            p.disc("iron_d", .1, .13, (x + (.05 if x > 0 else -.18), .3, z), (0, 0, -90), 10)
    for k in range(9):
        p.rock(["stone", "stone_d", "stone_l"][k % 3], (.62, .5, .55), (-.35 + .35 * (k % 3), 1.32 + .12 * ((k * 7) % 3), -.65 + .62 * (k // 3)), (k * 20, k * 47, 0), 120 + k, 12)
    g = Part("Gem", sharp=12)
    crystal(g, (.1, 1.4, .1), (.35, 2.05, -.1), .16, seed=91)
    return [p, g]


@model("cv_props")
def _():
    """Three pit props over a room's way: 5.4 wide, 4.2 high, 5 long, boards along the top."""
    p = Part("Wood")
    rng = random.Random(33)
    for z in (-2.5, 0, 2.5):
        _timber(p, rng, -2.7, 2.7, 4.2, z, .4)
    for k in range(5):
        x = -2.2 + k * 1.1
        p.beam(["wood_d", "wood", "wood_dd"][k % 3], (x, 4.5, -2.9), (x + rng.uniform(-.2, .2), 4.5, 2.9), .7, .1, .02)
    return [p]


@model("cv_track")
def _():
    """Four metres of rails, along z."""
    p = Part("Track")
    for u in (-.55, .55):
        p.box("iron", (.1, .1, 4.0), (u, .16, 0), bevel=.02)
    for k in range(4):
        p.box("wood_dd", (1.75, .1, .26), (0, .07, -1.5 + k), (0, (k * 37 % 9) - 4, 0), .02)
    return [p]


@model("cv_roots")
def _():
    """The valley's own roots, come down through a roof: 3 long, hanging from the origin."""
    p = Part("Root")
    rng = random.Random(77)
    for k in range(8):
        a = math.tau * k / 8
        r = rng.uniform(.1, .7)
        L = rng.uniform(1.4, 3.2)
        x, z = math.sin(a) * r, math.cos(a) * r
        p.tube(rng.choice(["bark", "bark_d", "wood_dd"]), [(x * .4, .4, z * .4), (x, -L * .3, z), (x * 1.7, -L * .65, z * 1.2 + .1), (x * 1.5, -L, z * 1.6)], (.13, .02), 6, 3)
    for k in range(5):
        p.leaf("leaf_d", .3, .2, (rng.uniform(-.5, .5), -.1, rng.uniform(-.5, .5)), (150, k * 72, 0), .2, .2, rows=3)
    return [p]


@model("cv_pebbles")
def _():
    """Nine pebbles in a very straight row, small to large, 2.1 long."""
    p = Part("Row")
    for k in range(9):
        s = .1 + .017 * k
        p.rock(["stone", "stone_l", "stone_d"][k % 3], (s * 1.3, s, s * 1.1), (-1.05 + .262 * k, s * .3, 0), (0, k * 40, 0), 200 + k, 12)
    return [p]


@model("cv_hollow")
def _():
    """A crystal as long as a foreleg, hollow, its end cut open: it can hold something. Stands on its foot."""
    g = Part("Gem", sharp=10)
    g.lathe("sky", [(0, .02), (.13, .0), (.2, .1), (.3, .34), (.32, .96), (.27, 1.0), (.23, .95), (.21, .4), (.1, .24), (0, .22)], 6,
            keys=["blue", "blue", "sky", "sky", "water_ll", "water_ll", "blue", "blue", "water_ll"])
    crystal(g, (.18, .0, .1), (.44, .46, .24), .1, seed=95)
    crystal(g, (-.2, .0, .06), (-.42, .34, .16), .08, seed=96)
    crystal(g, (0, .0, -.2), (-.08, .4, -.42), .09, seed=97)
    return [g]
