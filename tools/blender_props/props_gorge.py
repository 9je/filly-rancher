"""Ghastly Gorge's models (docs/AREA_GORGE.md; "May the Best Pet Win!", S2E7, looked at on the wiki). Run by build_game_props.py,
in its namespace. Slate in tall chipped columns with grass hanging over the top; thorns as thick as a leg; the quarray eels:
crimson, a purple sail and belly, pink spots in a row, a hooked snout over a longer jaw with a barb under it."""

SLATE = ["gun", "cloud_gd", "gun", "iron", "gun_l", "cloud_gd"]


def g_column(p, rng, at, w, d, h, n=5, lean=.05, cap=None, keys=None, crack=True):
    """One pillar of slate: a crooked prism, its top cut aslant, its edges chipped, a crack or two down it."""
    keys = keys or SLATE
    bm = bmesh.new()
    off = rng.uniform(0, 1)
    ang = [math.tau * (i + off + rng.uniform(-.16, .16)) / n for i in range(n)]
    lx, lz = rng.uniform(-lean, lean) * h, rng.uniform(-lean, lean * .5) * h
    tilt = (rng.uniform(-.22, .22), rng.uniform(-.1, .3))
    rows = [(0.0, 1.06), (rng.uniform(.3, .45), 1.0), (rng.uniform(.62, .8), rng.uniform(.9, 1.0)), (1.0, rng.uniform(.78, .94))]
    rings = []
    for t, s in rows:
        r = []
        for a in ang:
            x, z = math.sin(a) * w / 2 * s * rng.uniform(.95, 1.05), math.cos(a) * d / 2 * s * rng.uniform(.95, 1.05)
            y = t * h
            if t == 1.0:
                y += (x * tilt[0] - z * tilt[1])
            r.append(bm.verts.new((x + lx * t, y, z + lz * t)))
        rings.append(r)
    side = []
    base = rng.randrange(len(keys))
    for j in range(3):
        for i in range(n):
            k = (i + 1) % n
            f = bm.faces.new([rings[j][i], rings[j][k], rings[j + 1][k], rings[j + 1][i]])
            side.append(f)
    bm.faces.new(rings[3])
    bm.faces.new(rings[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bmesh.ops.bevel(bm, geom=[e for e in bm.edges if min(v.co.y for v in e.verts) > .02], offset=.035 * min(w, d) + .03, segments=1, affect="EDGES", clamp_overlap=True)
    bm.normal_update()
    out = []
    big = .02 * w * h
    for f in bm.faces:
        if f.normal.y > .55 and f.calc_center_median().y > h * .8:
            out.append(cap or "gun_l")
        elif f.calc_area() < big:
            out.append("gun_l")
        else:
            a = int((math.atan2(f.normal.x, f.normal.z) + math.pi) / math.tau * n + .5)
            out.append(keys[(base + a) % len(keys)])
    p.add_bm(bm, out, xf(at))
    if crack:
        for k in range(2 if w > 2.0 else 1):
            i = rng.randrange(n)
            a, b = Vector((math.sin(ang[i]) * w / 2, 0, math.cos(ang[i]) * d / 2)), Vector((math.sin(ang[(i + 1) % n]) * w / 2, 0, math.cos(ang[(i + 1) % n]) * d / 2))
            m = a.lerp(b, rng.uniform(.3, .7))
            out_ = m.normalized()
            y0, y1 = h * rng.uniform(.1, .5), h * rng.uniform(.6, .94)
            pts = []
            for q in range(5):
                t = q / 4
                y = y0 + (y1 - y0) * t
                pts.append(Vector(at) + m * (1.0 - .06 * y / h) + Vector((lx, 0, lz)) * (y / h) + Vector((-out_.z, 0, out_.x)) * rng.uniform(-.12, .12) + Vector((0, y, 0)))
            p.tube("gun_d", pts, (.07, .025), 4, 1)


def g_tufts(p, rng, x0, x1, y, z, n, s=1.0):
    """Grass that hangs over an edge toward +z."""
    for k in range(n):
        x = x0 + (x1 - x0) * (k + rng.uniform(.1, .9)) / n
        p.leaf(["leaf_d", "leaf", "olive_d"][k % 3], rng.uniform(.7, 1.5) * s, .42 * s, (x, y, z + rng.uniform(-.2, .2)), (rng.uniform(70, 130), rng.uniform(-25, 25), 0), .35, rows=3)


def g_wall(name, seed, W, H, n):
    p = Part("Rock", sharp=24)
    rng = random.Random(seed)
    # Behind, tall and dark; before them the ones you see; at their feet what fell off.
    for k in range(n - 1):
        x = (k - (n - 2) / 2) * W / (n - 1)
        g_column(p, rng, (x, -1.0, -2.0), W / n * 1.7, 3.4, H * rng.uniform(.96, 1.06), 5, .015, "leaf_d", ["gun_d", "gun", "iron_d"], False)
    tops = []
    for k in range(n):
        x = (k - (n - 1) / 2) * W / n + rng.uniform(-.25, .25)
        h = H * rng.choice([rng.uniform(.93, 1.03), rng.uniform(.68, .9), rng.uniform(.93, 1.0)])
        g_column(p, rng, (x, -1.0, rng.uniform(-.3, .5)), W / n * rng.uniform(1.15, 1.5), rng.uniform(2.4, 3.6), h, rng.choice([4, 5, 5, 6]), .03, "leaf_d" if h > H * .9 else "olive_d")
        tops.append((x, h - 1.0))
    for k in range(3):
        x = rng.uniform(-W * .42, W * .42)
        g_column(p, rng, (x, -.8, rng.uniform(1.3, 2.0)), rng.uniform(1.2, 2.2), rng.uniform(1.0, 1.7), H * rng.uniform(.1, .38), 5, .05, "olive_d", crack=False)
    for x, y in tops:
        if y > H * .6:
            g_tufts(p, rng, x - W / n * .55, x + W / n * .55, y + .1, 1.5, 4)
    return [p]


for _n, _s, _w, _h, _c in (("gg_wall_a", 3, 9.0, 27.0, 5), ("gg_wall_b", 11, 8.0, 29.0, 4), ("gg_wall_c", 23, 10.0, 25.5, 6)):
    BUILDERS[_n] = (lambda n=_n, s=_s, w=_w, h=_h, c=_c: g_wall(n, s, w, h, c))


@model("gg_crag")
def _():
    """Dark blocks for the front of a view and the feet of walls, 5 wide, 3.6 high."""
    p = Part("Rock", sharp=24)
    rng = random.Random(6)
    for x, z, w, h in ((-1.5, 0, 2.6, 3.6), (.9, -.3, 2.8, 2.7), (2.2, .7, 1.7, 1.5), (-.4, 1.1, 1.8, 1.3), (-2.7, .8, 1.5, 1.9)):
        g_column(p, rng, (x, -.5, z), w, w * .9, h, 5, .05, "olive_d", ["gun_d", "iron_d", "gun"])
    return [p]


@model("gg_shelf")
def _():
    """A flat stone that sticks out of a wall, 4 wide and 3 out along +z, its top at y 0."""
    p = Part("Rock", sharp=24)
    p.rock("gun", (4.6, 1.4, 4.6), (0, -.66, .8), (0, 20, 0), 5, 20, top="olive_d")
    p.rock("cloud_gd", (2.4, 1.8, 2.6), (-1.2, -1.5, .1), (0, 50, 0), 6, 15)
    return [p]


@model("gg_boulder")
def _():
    """What comes down: 2.4 across, middle at the origin."""
    p = Part("Rock", sharp=24)
    p.rock("gun_l", (2.5, 2.1, 2.3), (0, 0, 0), (0, 0, 0), 14, 9, top="cloud_g", bevel=.045)
    p.rock("cloud_gd", (1.9, 2.3, 1.8), (.25, -.05, -.2), (12, 40, 9), 23, 8, top="gun_l", bevel=.045)
    return [p]


@model("gg_slabrock")
def _():
    """A long one, 3.4 by 1.6."""
    p = Part("Rock", sharp=24)
    p.rock("cloud_gd", (3.4, 1.7, 1.8), (0, 0, 0), (0, 0, 8), 31, 17, top="gun_l", bevel=.05)
    return [p]


@model("gg_rubble")
def _():
    """A slope of it, 9 wide, 4 high at the back (-z), its foot toward +z."""
    p = Part("Rock", sharp=24)
    rng = random.Random(9)
    for k in range(34):
        t = rng.random()
        s = rng.uniform(.9, 2.0) * (1.25 - .5 * t)
        p.rock(rng.choice(["gun_l", "cloud_gd", "cloud_g", "gun", "gun_l"]), (s * rng.uniform(1, 1.4), s, s), (rng.uniform(-4.4, 4.4), 3.7 * (1 - t) * rng.uniform(.75, 1.05), -2.6 + 5.2 * t), (rng.uniform(-25, 25), rng.uniform(0, 90), rng.uniform(-25, 25)), 200 + k, 12)
    return [p]


# --- the way in ---------------------------------------------------------------------------

@model("gg_tunnel")
def _():
    """A cleft in the hill on ef_tunnel's line (TUNNEL), high and narrow, slabs leaning together over it. In, Out, Floor, Roots as there."""
    fr = _tframes()
    rng = random.Random(27)
    shell, out, floor, roots = Part("In", sharp=20), Part("Out", sharp=40), Part("Floor", sharp=60), Part("Roots", sharp=26)
    prof = [(2.15, -.05), (2.3, 1.4), (1.95, 2.9), (1.1, 4.3), (.25, 5.1), (-.7, 4.6), (-1.7, 3.2), (-2.25, 1.6), (-2.1, -.05)]
    N = len(prof)
    vi, vo = [], []
    for i, (q, d, s) in enumerate(fr):
        for k, (x, y) in enumerate(prof):
            r = 1.0 + .07 * math.sin(k * 2.7 + i * 1.7) + .05 * math.sin(k * 5.1 + i * 3.1)
            vi.append(q + s * x * r + Vector((0, y * (1.0 if y < 0 else r), 0)) + d * .2 * math.sin(k * 4.3 + i))
            a = math.pi * k / (N - 1)
            o = 1.0 + .1 * math.sin(k * 1.7 + i * .6)
            vo.append(q + s * (math.cos(a) * 3.8 * o) + Vector((0, math.sin(a) * 6.3 * o - .5, 0)))
    fi, fo, ki, ko = [], [], [], []
    t = ["gun_d", "gun", "iron_d", "gun", "cloud_gd"]
    for i in range(len(fr) - 1):
        for k in range(N - 1):
            a, b, c, e = i * N + k, i * N + k + 1, (i + 1) * N + k + 1, (i + 1) * N + k
            fi += [[a, e, b], [b, e, c]]
            ki += [t[(i * 3 + k * 5) % 5], t[(i * 2 + k * 3 + 1) % 5]]
            fo.append([a, b, c, e])
            ko.append("leaf_d" if 1 < k < N - 3 else "gun")
    shell.add(vi, fi, ki)
    out.add(vo, fo, ko)
    for i in range(2, len(fr) - 1, 4):
        q, d, s = fr[i]
        for sd in (-1, 1):
            if rng.random() < .75:
                h = rng.uniform(.5, 1.3)
                roots.rock(rng.choice(["gun", "cloud_gd", "gun_l"]), (h, h * 1.1, h), q + s * sd * 1.95 + Vector((0, h * .25, 0)), (0, rng.uniform(0, 90), rng.uniform(-14, 14)), 300 + i + sd, 12)
    # Feathers and a few pale bones, going in.
    for i, sd in ((7, 1), (17, -1), (29, 1)):
        q, d, s = fr[i]
        at = q + s * sd * 1.2 + Vector((0, .07, 0))
        roots.tube("cream", [at, at + d * .3 + Vector((0, .02, 0)), at + d * .62], (.035, .03), 5, 2)
        for e in (0, .62):
            for u in (-.05, .05):
                roots.ball("cream", .055, at + d * e + s * u, seg=7, rings=5)
    fl, ff, fk = [], [], []
    for i, (q, d, s) in enumerate(fr):
        for u in (-2.3, -1.3, 0, 1.3, 2.3):
            fl.append(q + s * u + Vector((0, .12 if abs(u) > 2 else .02 + .03 * math.sin(i * 1.3 + u * 2), 0)))
    for i in range(len(fr) - 1):
        for k in range(4):
            a = i * 5 + k
            ff.append([a, a + 1, a + 6, a + 5])
            fk.append("lime_d" if k in (1, 2) else "gun")
    floor.add(fl, ff, fk)
    return [shell, out, floor, roots]


@model("gg_mouth")
def _():
    """The cleft from outside: slate columns leaning over a gap 3.8 wide and 5 high that faces -z at the origin."""
    p = Part("Rock", sharp=24)
    rng = random.Random(33)
    for x, z, w, d, h in ((-3.5, .2, 3.0, 3.2, 7.4), (3.6, .2, 3.1, 3.2, 6.4), (-5.8, 1.0, 2.8, 3.0, 5.0), (6.0, 1.2, 2.9, 3.0, 4.2), (-7.8, 1.8, 2.4, 2.6, 2.8), (8.0, 2.0, 2.4, 2.6, 2.2),
                          (-3.2, 3.2, 3.4, 3.4, 8.8), (3.4, 3.2, 3.4, 3.4, 8.0), (-5.0, 5.8, 3.2, 3.2, 7.4), (5.2, 5.8, 3.2, 3.2, 6.6)):
        g_column(p, rng, (x, -.6, z), w, d, h, 5, .02, "leaf_d")
    # The two that fell together over the gap.
    p.rock("gun", (6.4, 2.2, 3.2), (.2, 6.2, .5), (0, 6, -9), 41, 18, top="leaf_d", bevel=.03)
    p.rock("cloud_gd", (4.6, 1.8, 3.4), (-.8, 7.7, 2.2), (0, -14, 7), 42, 17, top="leaf_d", bevel=.03)
    p.rock("gun_l", (1.6, 1.4, 1.5), (2.4, 7.4, .4), (0, 30, 12), 43, 13, bevel=.05)
    for k in range(7):
        s = rng.choice([-1, 1])
        p.rock(rng.choice(["gun_l", "cloud_gd"]), (rng.uniform(.5, 1.2),) * 3, (s * rng.uniform(2.5, 6.0), .15, -1.9 - rng.uniform(0, 1.4)), (0, k * 50, 0), 70 + k, 11)
    g_tufts(p, rng, -2.6, 3.0, 7.2, -.9, 8)
    return [p]


@model("gg_sign")
def _():
    """A yellow sign on a post, 2.5 high, facing -z: a pony at a run, and an eel that has noticed. No words."""
    p = Part("Post", sharp=40)
    p.tube("wood_dd", [(0, -.4, 0), (.04, 1.0, 0), (.0, 2.35, 0)], (.09, .075), 8, 2)
    M = xf((0, 1.85, -.1), (0, 180, 3))
    p.plate("black", [(0, -.80), (.80, 0), (0, .80), (-.80, 0)], .05, M=M, bevel=.015)
    p.plate("gold", [(0, -.73), (.73, 0), (0, .73), (-.73, 0)], .05, M=M @ xf((0, 0, .02)), bevel=.012)
    I = M @ xf((0, 0, .052))
    # The pony: body, neck, head, four legs flying, tail.
    p.plate("black", [(-.02, -.1), (.24, -.1), (.27, .02), (.22, .07), (.0, .06)], .02, M=I, bevel=.004)
    p.plate("black", [(.0, .0), (.07, .06), (.0, .2), (-.12, .22), (-.16, .15), (-.08, .12), (-.05, .02)], .02, M=I, bevel=.004)
    p.plate("black", [(-.05, .2), (-.02, .3), (.02, .2)], .02, M=I, bevel=.004)
    for a, b in (((.02, -.08), (-.12, -.2)), ((.05, -.08), (-.03, -.24)), ((.2, -.08), (.3, -.22)), ((.24, -.05), (.38, -.14)), ((.25, .03), (.40, .1))):
        p.tube("black", [I @ Vector((*a, 0)), I @ Vector((*b, 0))], .026, 5, 1)
    # The eel, coming in from the side of the board.
    p.plate("black", [(.60, .02), (.56, .22), (.40, .33), (.28, .30), (.40, .24), (.30, .17), (.44, .17), (.50, .06)], .02, M=I, bevel=.004)
    p.ball("gold", .02, I @ Vector((.45, .275, .012)), seg=6, rings=4)
    # Something has had a corner of it.
    for k in range(3):
        p.ball("black", (.07, .07, .05), I @ Vector((-.30 - .08 * k, .40 - .09 * k, -.01)), seg=8, rings=5)
    return [p]


# --- the eels ------------------------------------------------------------------------------

def e_loft(p, rows, seg, key):
    """rows: (z, y middle, half width, half height up, half height down); key(j, k, angle) a color for each face."""
    verts, faces, ks = [], [], []
    for z, y, w, u, d in rows:
        for k in range(seg):
            a = math.tau * k / seg
            verts.append((math.sin(a) * w, y + math.cos(a) * (u if math.cos(a) > 0 else d), z))
    for j in range(len(rows) - 1):
        for k in range(seg):
            m = (k + 1) % seg
            faces.append([j * seg + k, (j + 1) * seg + k, (j + 1) * seg + m, j * seg + m])
            ks.append(key(j, k, math.tau * (k + .5) / seg))
    faces.append(list(range(seg)))
    ks.append(key(0, 0, 0))
    faces.append([(len(rows) - 1) * seg + k for k in range(seg)][::-1])
    ks.append(key(len(rows) - 2, 0, 0))
    p.add(verts, faces, ks)


@model("gg_eel")
def _():
    """A quarray eel, 12 long: its tail end at the origin, its snout at +z 11.6. Body bends in the game (world/gorge_eel.gd gives it
    bones by z); Jaw turns on (0, -.12, 8.7); Eyes sit on the head. Hook of the snout, crest, sail, belly, spots: the wiki's pictures."""
    b = Part("Body", sharp=52)
    rows = [(-.6, 0, .42, .46, .46), (0, 0, .5, .55, .55), (1.2, 0, .58, .64, .64), (2.4, 0, .66, .74, .72), (3.6, 0, .74, .84, .84), (4.8, 0, .84, .96, 1.0), (5.8, .02, .92, 1.06, 1.18), (6.8, .04, .96, 1.1, 1.26), (7.7, .06, .95, 1.04, 1.12),
            (8.4, .08, .92, .98, .74), (8.9, .10, .86, .94, .34), (9.4, .12, .78, .84, .24), (9.9, .13, .66, .66, .22), (10.4, .13, .54, .5, .2), (10.8, .12, .46, .46, .2), (11.1, .10, .4, .44, .2), (11.35, .05, .3, .34, .22), (11.52, -.03, .16, .2, .24)]

    def key(j, k, a):
        z = (rows[j][0] + rows[j + 1][0]) / 2
        c = math.cos(a)
        if z > 8.4 and c < -.35:
            return "pink_d"
        if 4.0 < z < 8.4 and c < -.30:
            return "grape_d" if (j + k) % 2 else "grape"
        return "red_d"
    e_loft(b, rows, 18, key)
    # The line along the belly, as the show inks it.
    for s in (-1, 1):
        b.tube("cherry", [(s * .60, -.16, 3.8), (s * .84, -.28, 4.8), (s * .92, -.33, 5.8), (s * .95, -.36, 6.8), (s * .93, -.30, 7.7), (s * .9, -.12, 8.4), (s * .84, .0, 8.9), (s * .76, .04, 9.4), (s * .52, .05, 10.4), (s * .38, .02, 11.1), (s * .14, -.18, 11.55)], .035, 5, 2)
        # Spots, biggest behind the head.
        for z, y, r in ((8.15, .42, .15), (7.45, .48, .2), (6.6, .46, .25), (5.7, .42, .22), (4.85, .36, .18), (4.1, .32, .15), (3.4, .28, .12), (2.75, .25, .1)):
            i = 0
            while i < len(rows) - 2 and rows[i + 1][0] < z:
                i += 1
            t = (z - rows[i][0]) / (rows[i + 1][0] - rows[i][0])
            w = rows[i][2] + (rows[i + 1][2] - rows[i][2]) * t
            u = rows[i][3] + (rows[i + 1][3] - rows[i][3]) * t
            a = math.asin(min(.95, y / u))
            n = Vector((s * math.cos(a) / w, math.sin(a) / u, 0)).normalized()
            at = Vector((s * w * math.cos(a), y + rows[i][1], z))
            b.disc("pink_l", r * 1.0, .035, seg=14, bevel=.012, M=aim(at - n * .015, at + n) @ xf((0, 0, 0), (0, 0, 0), (1.0, 1, 1.0)))
        # Nostril, and the bump under it.
        b.ball("red_d", (.13, .12, .2), (s * .2, .52, 11.0), seg=9, rings=6)
        b.ball("black", (.05, .035, .07), (s * .29, .56, 11.05), seg=7, rings=5)
        # The brow: a heavy lid that makes it cross.
        b.tube("red_d", [(s * .60, .92, 9.0), (s * .74, .74, 9.42), (s * .68, .54, 9.86)], (.15, .06), 8, 3)
        for k, (z, y, l) in enumerate(((8.95, .98, .42), (9.25, .96, .34), (8.62, 1.0, .34))):
            b.tube("red_d", [(s * .34, y, z), (s * .42, y + l * .7, z - .06), (s * .46, y + l, z - .24)], [.13, .09, .015], 7, 3)
    # The sail: purple, its rays darker, its edge in scallops; and the low fins behind it.
    def sail(z0, z1, top, lift, rays):
        n = rays * 2
        lo, hi = [], []
        for i in range(n + 1):
            t = i / n
            z = z0 + (z1 - z0) * t
            y = .9 + .18 * math.sin(math.pi * min(1, (z - 2) / 8)) - (.12 if z < 4 else 0)
            hh = top * (math.sin(math.pi * min(1.0, t * .62 + .02)) ** .8) * (1 if i % 2 == 0 else .9) * (1 - max(0, t - .86) * 5.0)
            lo.append((z, y - .2))
            hi.append((z - lift * hh, y + max(.02, hh)))
        for i in range(n):
            q = [lo[i], lo[i + 1], hi[i + 1], hi[i]]
            for s in (-1, 1):
                vs = [(s * .03, y, z) for z, y in q]
                b.add(vs, [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]], "grape" if i % 2 else "grape_l")
        for i in range(0, n + 1, 2):
            b.tube("grape_d", [(0, lo[i][1], lo[i][0]), (0, hi[i][1] + .03, hi[i][0])], (.05, .02), 5, 1)
        b.tube("grape_d", [(0, y, z) for z, y in hi], .025, 5, 1)
    sail(4.6, 8.3, 1.35, .35, 6)
    sail(2.6, 4.3, .5, .3, 3)
    # Teeth, top row.
    rng = random.Random(4)
    for s in (-1, 1):
        for k in range(8):
            t = k / 7
            z = 9.0 + 2.35 * t
            x = s * (.74 * (1 - t) + .20 * t)
            L = rng.uniform(.26, .42)
            b.tube("white", [(x, .02, z), (x * .98, -.02 - L * .6, z + .03), (x * .9, -.02 - L, z - .05)], [.075, .05, .008], 6, 2)
    j = Part("Jaw", (0, -.12, 8.7), sharp=52)
    jr = [(8.35, -.42, .80, .30, .52), (8.9, -.36, .82, .16, .52), (9.5, -.36, .76, .10, .46), (10.1, -.36, .64, .08, .40), (10.7, -.33, .52, .08, .35), (11.2, -.25, .42, .08, .32), (11.6, -.10, .32, .08, .30), (11.95, .16, .18, .10, .26), (12.12, .38, .05, .06, .12)]

    def jk(a, k, ang):
        return "pink_d" if math.cos(ang) > .55 and a < 7 else "red_d"
    e_loft(j, jr, 16, jk)
    j.ball("pink", (.34, .09, 1.0), (0, -.25, 9.9), seg=12, rings=6)
    j.tube("red_d", [(0, -.52, 11.35), (0, -.80, 11.35), (0, -.94, 11.12)], [.16, .09, .012], 7, 3)
    for s in (-1, 1):
        j.tube("cherry", [(s * .82, -.26, 8.9), (s * .76, -.28, 9.5), (s * .52, -.26, 10.7), (s * .33, -.04, 11.6), (s * .1, .32, 12.0)], .032, 5, 2)
        for k in range(8):
            t = k / 7
            z = 9.15 + 2.5 * t
            i = 0
            while i < len(jr) - 2 and jr[i + 1][0] < z:
                i += 1
            u = (z - jr[i][0]) / (jr[i + 1][0] - jr[i][0])
            x = s * (jr[i][2] + (jr[i + 1][2] - jr[i][2]) * u - .06)
            y = jr[i][1] + (jr[i + 1][1] - jr[i][1]) * u + .04
            L = rng.uniform(.30, .50)
            j.tube("white", [(x, y, z), (x * 1.02, y + L * .6, z + .02), (x * .94, y + L, z - .08)], [.08, .055, .008], 6, 2)
    e = Part("Eyes", (0, 0, 8.7), sharp=60)
    for s in (-1, 1):
        n = Vector((s * .82, .38, .42)).normalized()
        at = Vector((s * .70, .56, 9.38))
        M = aim(at, at + n) @ xf((0, 0, 0), (0, 0, 0), (1, 1, 1))
        e.ball("white", (.2, .1, .26), at - n * .02, (0, s * 26, s * -18), 12, 7)
        e.ball("orange", (.135, .07, .17), at + n * .05, (0, s * 26, s * -18), 12, 7)
        e.ball("black", (.035, .05, .11), at + n * .098, (0, s * 26, s * -18), 8, 6)
        e.ball("white", .028, at + n * .12 + Vector((0, .06, .03)), seg=6, rings=4)
    return [b, j, e]


@model("gg_eelet")
def _():
    """One just out of the egg, .9 long, standing up out of what it sits in: big head, bigger eyes, one tooth. Its foot at the origin, looking +z."""
    b = Part("Body", sharp=60)
    b.tube("red_d", [(0, -.1, -.05), (.02, .18, -.1), (-.02, .4, -.06), (0, .56, .04)], [.1, .115, .125, .12], 12, 4)
    b.ball("red_d", (.19, .165, .2), (0, .66, .06), seg=16, rings=10)
    b.ball("red_d", (.13, .085, .15), (0, .63, .23), seg=14, rings=8)
    b.tube("grape", [(0, .1, .06), (.0, .3, .06), (0, .48, .12)], [.07, .08, .06], 9, 3)
    for s in (-1, 1):
        b.ball("white", (.075, .092, .05), (s * .105, .725, .2), (0, s * 26, 0), 12, 8)
        b.ball("orange", (.052, .068, .035), (s * .115, .725, .235), (0, s * 26, 0), 11, 7)
        b.ball("black", (.03, .05, .025), (s * .119, .725, .262), (0, s * 26, 0), 9, 6)
        b.ball("white", .014, (s * .108, .755, .285), seg=6, rings=4)
        b.tube("red_d", [(s * .06, .8, .0), (s * .085, .9, -.03)], (.035, .008), 6, 2)
        for y, r in ((.5, .03), (.38, .026), (.27, .02)):
            b.ball("pink_l", (.014, r, r), (s * .118, y, -.04), seg=8, rings=5)
    b.tube("white", [(.05, .59, .35), (.052, .535, .36)], (.018, .003), 6, 1)
    for k in range(3):
        b.leaf("grape_l", .2 - .03 * k, .11, (0, .74 - .14 * k, -.1 - .03 * k), (-50 - 14 * k, 0, 0), .1, rows=3)
    b.tube("cherry", [(-.1, .6, .31), (0, .578, .385), (.1, .6, .31)], .009, 5, 3)
    return [b]


@model("gg_egg")
def _():
    """.62 high: plum, with the pink spots already on it."""
    p = Part("Egg", sharp=60)
    p.lathe("maroon", [(0, 0), (.12, .015), (.2, .1), (.235, .22), (.215, .37), (.15, .51), (.07, .59), (0, .615)], 18)
    for k, (a, y, r) in enumerate(((10, .3, .05), (55, .42, .038), (100, .24, .045), (150, .36, .05), (205, .2, .04), (240, .44, .036), (290, .3, .05), (330, .15, .035))):
        w = .235 if y < .35 else .19
        d = Vector((math.sin(math.radians(a)), .12, math.cos(math.radians(a)))).normalized()
        b = Vector((d.x * w, y, d.z * w))
        p.disc("pink_l", r, .016, seg=10, bevel=.005, M=aim(b - d * .008, b + d))
    return [p]


@model("gg_shells")
def _():
    """What is left of one: the lower half with a broken rim, two bits beside it."""
    p = Part("Egg", sharp=40)
    p.lathe("maroon", [(0, 0), (.12, .015), (.2, .1), (.235, .22), (.232, .27)], 18)
    for k in range(9):
        a = math.tau * k / 9
        p.plate("maroon", [(-.085, 0), (.085, 0), (.01, .07 + .05 * (k % 3))], .02, (math.sin(a) * .228, .255, math.cos(a) * .228), (0, math.degrees(a), 0), bevel=.004)
    p.lathe("cream", [(.19, .1), (.215, .22), (.212, .26)][::-1], 18)
    for x, z, r in ((.36, .12, 20), (-.3, .26, 130)):
        p.plate("maroon", [(-.1, -.06), (.09, -.08), (.12, .05), (-.02, .1)], .025, (x, .03, z), (80, r, 0), bevel=.006)
    return [p]


@model("gg_nest")
def _():
    """The nest, 4 across: thorn wood wound round and round, and in it whatever she has picked up: ribbons, a bell, a party hat, collars.
    A good many sunny cards, their cords wound in with the rest."""
    p = Part("Nest", sharp=44)
    rng = random.Random(17)
    for k in range(26):
        a0 = rng.uniform(0, math.tau)
        R = rng.uniform(1.35, 1.95)
        y = .06 + .62 * (R - 1.3)
        pts = []
        for i in range(8):
            a = a0 + i * .34
            pts.append((math.sin(a) * (R + .1 * math.sin(i * 2 + k)), y + rng.uniform(-.06, .16), math.cos(a) * (R + .1 * math.cos(i * 2 + k))))
        p.tube(rng.choice(["yarn", "wood_dd", "mahog_d", "bark_d"]), pts, (rng.uniform(.09, .15), .03), 6, 2)
    p.lathe("bark_d", [(1.5, .3), (1.1, .1), (0, .04)][::-1], 16)
    for k in range(9):
        a = rng.uniform(0, math.tau)
        R = rng.uniform(.9, 1.7)
        q = xf((math.sin(a) * R, .2 + .5 * max(0, R - 1.1), math.cos(a) * R), (rng.uniform(-60, -30) if R > 1.2 else -80, math.degrees(a) + 180, rng.uniform(-30, 30)))
        p.plate("paper", round_rect(.3, .4, .05), .02, M=q, bevel=.005)
        p.disc("sun", .085, .014, seg=14, bevel=.003, M=q @ xf((0, .03, .012), (90, 0, 0)))
        p.tube("red", [q @ Vector((0, .2, 0)), q @ Vector((.05, .34, .05)), q @ Vector((.16, .4, .02)), q @ Vector((.26, .3, -.02))], .011, 4, 2)
    for k, (key, a, R) in enumerate((("sky", .4, 1.5), ("pink", 2.2, 1.6), ("teal", 3.7, 1.45), ("gold", 5.1, 1.62))):
        c = Vector((math.sin(a) * R, .52, math.cos(a) * R))
        p.ring(key, .17, .03, c, (rng.uniform(20, 70), k * 60, 0), 16, 6)
        p.ball("gold_l", .045, c + Vector((0, -.12, .1)), seg=8, rings=6)
    p.lathe("grape_l", [(.16, 0), (0, .4)], 14, (1.0, .42, 1.15), (24, 0, -28))
    p.ball("white", .05, (1.17, .8, 1.3), seg=8, rings=6)
    return [p]


@model("gg_hole")
def _():
    """A burrow, 3.6 across, facing +z, its middle at the origin: a broken lip of slate round the dark."""
    p = Part("Rim", sharp=26)
    rng = random.Random(12)
    n = 13
    for k in range(n):
        a = math.tau * k / n
        r = 1.95 + rng.uniform(-.12, .2)
        s = rng.uniform(.8, 1.25)
        p.rock(rng.choice(["gun", "cloud_gd", "gun_l", "iron"]), (s, s * 1.15, 1.5), (math.sin(a) * r, math.cos(a) * r, -.25), (rng.uniform(-14, 14), 0, -math.degrees(a)), 400 + k, 12, bevel=.05)
    # Behind it a boss of slate: it stands out of any wall, however broken.
    for k in range(9):
        a = math.tau * (k + .5) / 9
        r = 2.15 + rng.uniform(-.1, .2)
        s = rng.uniform(1.3, 1.7)
        p.rock(rng.choice(["gun", "gun_d", "gun_l"]), (s, s * 1.1, 2.6), (math.sin(a) * r, math.cos(a) * r, -1.7), (0, 0, -math.degrees(a)), 430 + k, 12, bevel=.05)
    d = Part("Dark", sharp=60)
    d.lathe("black", [(1.75, 0), (0, 0)], 18, M=xf((0, 0, -.12), (90, 0, 0)))
    v = d.v
    c = (Vector(v[d.f[0][1]]) - Vector(v[d.f[0][0]])).cross(Vector(v[d.f[0][2]]) - Vector(v[d.f[0][0]]))
    if c.z < 0:
        d.f = [f[::-1] for f in d.f]
    return [p, d]


@model("gg_eyes")
def _():
    """What is to be seen of an eel before it comes: two cross eyes in the dark, 1.5 apart, facing +z."""
    p = Part("Eyes", sharp=60)
    for s in (-1, 1):
        p.ball("gold", (.40, .21, .05), (s * .52, 0, .02), (0, 0, s * 22), 16, 8)
        p.ball("black", (.055, .19, .05), (s * .50, -.01, .045), (0, 0, s * 8), 10, 7)
        p.tube("red_d", [(s * .06, .03, .06), (s * .45, .20, .07), (s * .95, .42, .05)], (.13, .07), 8, 3)
    return [p]


# --- thorns and trees -------------------------------------------------------------------------

def g_vine(p, rng, pts, r, thorns, key="yarn"):
    p.tube(key, pts, r, 8, 4)
    P = [Vector(q) for q in pts]
    R = [r[0] + (r[1] - r[0]) * i / (len(P) - 1) for i in range(len(P))] if isinstance(r, tuple) else [r] * len(P)
    for k in range(thorns):
        t = (k + rng.uniform(.2, .8)) / thorns * (len(P) - 1)
        i = min(int(t), len(P) - 2)
        a, b = P[i], P[i + 1]
        c = a.lerp(b, t - i)
        d = (b - a).normalized()
        o = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
        o = (o - d * o.dot(d)).normalized()
        L = rng.uniform(.32, .6) * (.6 + 1.6 * R[i])
        p.tube("paper_d", [c + o * R[i] * .7, c + o * (R[i] + L * .55) + d * .05, c + o * (R[i] + L) + d * .16], [.1 * (.5 + 1.6 * R[i]), .055, .006], 6, 2)


@model("gg_thorn_a")
def _():
    """A knot of brambles, 4 wide, 3.4 high: as thick as a leg, thorns the color of old bone."""
    p = Part("Thorn", sharp=50)
    rng = random.Random(5)
    g_vine(p, rng, [(-2.0, -.3, .1), (-1.7, 1.6, -.1), (-.5, 3.0, .1), (.9, 2.6, .3), (1.4, 1.2, .1), (.6, .4, -.2)], (.34, .14), 13)
    g_vine(p, rng, [(1.9, -.3, -.2), (2.0, 1.4, .1), (1.2, 2.5, -.3), (-.3, 2.1, -.2), (-1.1, 1.0, .3), (-.2, .3, .4)], (.3, .1), 12, "mahog_d")
    g_vine(p, rng, [(-.4, -.3, -.6), (.1, 1.0, -.5), (1.3, 1.7, -.6), (2.2, 2.7, -.4)], (.22, .04), 8)
    return [p]


@model("gg_thorn_b")
def _():
    """A low one, 3 wide, 1.5 high."""
    p = Part("Thorn", sharp=50)
    rng = random.Random(15)
    g_vine(p, rng, [(-1.6, -.3, 0), (-1.0, .9, .2), (.1, 1.3, 0), (1.0, .7, -.2), (1.5, -.3, .1)], (.26, .16), 11)
    g_vine(p, rng, [(-.5, -.3, .5), (.2, .6, .5), (1.2, 1.2, .2)], (.18, .03), 6, "mahog_d")
    return [p]


@model("gg_thorn_arch")
def _():
    """Brambles over the way: a gap 3.4 wide and 2.6 high to run under, 7 wide and 5 high in all."""
    p = Part("Thorn", sharp=50)
    rng = random.Random(25)
    g_vine(p, rng, [(-3.1, -.4, .1), (-2.7, 1.6, -.2), (-1.6, 3.3, .1), (.2, 4.0, .2), (1.9, 3.3, 0), (2.7, 1.5, .2), (3.0, -.4, 0)], (.42, .3), 20)
    g_vine(p, rng, [(-3.6, -.4, .6), (-3.0, 2.6, .5), (-.9, 4.7, .3), (1.8, 4.4, -.2), (3.5, 2.9, .1), (3.4, .9, .5)], (.36, .12), 18, "mahog_d")
    g_vine(p, rng, [(-1.9, 3.1, -.3), (-.5, 3.5, -.6), (1.2, 4.9, -.3), (2.6, 5.2, .1)], (.2, .04), 9)
    return [p]


@model("gg_cactus")
def _():
    """The gorge's own, 2.6 high: ribbed, olive, one arm up, needles in rows."""
    p = Part("Cactus", sharp=46)
    prof = [(.0, -.2), (.3, -.1), (.34, .6), (.33, 1.5), (.28, 2.2), (.14, 2.55), (0, 2.62)]
    p.staves(["cactus_d", "olive_d"], prof, 9, groove=.06, gap=.14)
    p.tube("cactus_d", [(.2, 1.0, 0), (.75, 1.05, .05), (.86, 1.5, .05), (.84, 1.95, 0)], [.17, .19, .19, .1], 9, 3)
    rng = random.Random(2)
    for k in range(16):
        a, y = rng.uniform(0, math.tau), rng.uniform(.3, 2.2)
        p.tube("paper", [(math.sin(a) * .32, y, math.cos(a) * .32), (math.sin(a) * .5, y + .05, math.cos(a) * .5)], (.018, .003), 4, 1)
    return [p]


@model("gg_spruce")
def _():
    """A black spruce, 9 high, as the one at the rim in the show: ragged, leaning, bare at the foot."""
    p = Part("Tree", sharp=34)
    rng = random.Random(8)
    p.tube("wood_dd", [(0, -.4, 0), (.08, 3, 0), (.0, 6, .05), (.05, 8.6, 0)], (.26, .05), 7, 2)
    for k in range(8):
        y = 1.7 + k * .92
        R = 2.2 * (1 - k / 9.2)
        n = 9
        verts, faces = [(0, y + 1.25, 0)], []
        for i in range(n * 2):
            a = math.tau * i / (n * 2) + k * .6
            r = R * (1.0 if i % 2 == 0 else .55) * rng.uniform(.84, 1.12)
            verts.append((math.sin(a) * r, y - (.42 if i % 2 == 0 else -.1) * rng.uniform(.7, 1.3), math.cos(a) * r))
        for i in range(n * 2):
            faces.append([0, 1 + i, 1 + (i + 1) % (n * 2)])
        faces.append([1 + i for i in range(n * 2)][::-1])
        p.add(verts, faces, "pine_d" if k % 2 else "pine")
    return [p]


def g_fall(name, seed, a, b, c):
    p = Part("Tree", sharp=60)
    rng = random.Random(seed)
    p.tube("bark_d", [(0, -.4, 0), (.05, 1.3, .02), (-.04, 2.6, 0)], (.24, .16), 8, 2)
    p.tube("bark_d", [(0, 1.6, 0), (.6, 2.4, .1)], (.11, .06), 6, 1)
    p.puffs(a, [((0, 3.5, 0), (1.55, 1.25, 1.5)), ((-1.0, 3.0, .3), (1.0, .85, 1.0)), ((1.05, 2.95, -.1), (1.05, .85, 1.0))], 12, 8)
    p.puffs(b, [((.35, 4.1, .35), (1.05, .8, 1.0)), ((-.75, 3.55, .7), (.72, .58, .7))], 11, 7)
    p.puffs(c, [((.1, 2.75, -.6), (1.3, .6, 1.0))], 11, 6)
    return [p]


BUILDERS["gg_tree_a"] = lambda: g_fall("a", 1, "olive", "gold", "leaf_d")
BUILDERS["gg_tree_b"] = lambda: g_fall("b", 2, "gold_d", "gold", "wood_d")
BUILDERS["gg_tree_c"] = lambda: g_fall("c", 3, "leaf", "olive", "leaf_d")


@model("gg_far")
def _():
    """What the gorge runs off to: three rows of teal hills and the white mountains behind them, on a ring 300 out, open toward -z."""
    p = Part("Far", sharp=60)
    rng = random.Random(2)
    def ring(R, h0, h1, key, n, peak=None, sharp_=1.0):
        verts, faces, ks = [], [], []
        hs = []
        for i in range(n + 1):
            u = i / n
            hs.append(h0 + (h1 - h0) * (abs(math.sin(u * 17.3 + R)) ** sharp_ * .6 + .4 * abs(math.sin(u * 41.7 + R * 2)) ** sharp_))
        for i in range(n + 1):
            a = math.radians(-128 + 256 * i / n)
            x, z = math.sin(a) * R, math.cos(a) * R
            verts += [(x, -40, z), (x, hs[i], z), (x, hs[i] * .72, z)]
        for i in range(n):
            a = i * 3
            faces.append([a, a + 1, a + 4, a + 3])
            ks.append(key)
            if peak and hs[i] + hs[i + 1] > (h0 + h1) * 1.0:
                verts2 = len(verts)
                m = 1.5
                A, B = Vector(verts[a + 1]), Vector(verts[a + 4])
                C, D = A * .995 - Vector((0, hs[i] * .22, 0)), B * .995 - Vector((0, hs[i + 1] * .22, 0))
                verts += [A * .995, B * .995, D, C]
                faces.append([verts2 + 3, verts2, verts2 + 1, verts2 + 2])
                ks.append(peak)
        p.add(verts, faces, ks)
    ring(330, 45, 118, "tile_d", 64, "white", 1.6)
    ring(285, 26, 52, "teal_d", 60)
    ring(240, 14, 28, "pine", 64)
    return [p]


# --- the race -----------------------------------------------------------------------------------

@model("gg_stake")
def _():
    """A place on the line: a stake with a white card for a number, 1.05 high, the card facing -z."""
    p = Part("Stake", sharp=40)
    p.tube("wood_d", [(0, -.2, 0), (.01, .55, 0), (0, .8, 0)], (.035, .03), 7, 1)
    p.plate("paper", round_rect(.44, .4, .05), .035, (0, .84, -.03), (0, 180, 2), bevel=.01)
    p.tube("gold", [(-.17, .985, -.052), (.17, .995, -.052)], .012, 5, 1)
    return [p]


@model("gg_line")
def _():
    """The start: a chalk line 9 wide along x, two dark posts, a string of pale flags sagging between them at 4 m."""
    p = Part("Line", sharp=50)
    p.box("chalk", (9.0, .03, .22), (0, .02, 0), bevel=.005)
    for s in (-1, 1):
        p.tube("wood_dd", [(s * 4.7, -.4, 0), (s * 4.62, 2.2, 0), (s * 4.72, 4.5, 0)], (.13, .09), 9, 2)
        p.ball("wood_d", .14, (s * 4.72, 4.55, 0), seg=10, rings=7)
    n = 23
    rope = [(-4.7 + 9.4 * t / n, 4.4 - .7 * (1 - (2 * t / n - 1) ** 2), 0) for t in range(n + 1)]
    p.tube("wood_d", rope, .022, 5, 1)
    for i in range(1, n):
        x, y, z = rope[i]
        p.plate(["cream", "steel", "gold_l"][i % 3], [(-.16, 0), (0, -.5), (.16, 0)], .02, (x, y, z), (0, 0, 5 * (i % 3 - 1)), bevel=.004)
    return [p]


@model("gg_podium")
def _():
    """One step, for one winner: 1.7 across, .5 high, a paw on its front (-z)."""
    p = Part("Step", sharp=40)
    p.disc("red", .92, .42, seg=20, bevel=.05)
    p.disc("gold", .98, .1, (0, .4, 0), seg=20, bevel=.04)
    M = xf((0, .22, -.915), (0, 180, 0))
    p.ball("gold_l", (.1, .085, .03), M @ Vector((0, -.05, 0)), seg=10, rings=6)
    for x, y in ((-.13, .03), (-.05, .09), (.05, .09), (.13, .03)):
        p.ball("gold_l", (.036, .045, .025), M @ Vector((x, y, 0)), seg=8, rings=5)
    return [p]


def g_carrier(p, w, h, d, at, yaw, bow):
    """A cheerful box for taking somepony home in: yellow, a round lid, a little barred window, a bow."""
    M = xf(at, (0, yaw, 0))
    q = Part("t")
    q.box("sun", (w, h * .74, d), (0, h * .37, 0), bevel=.04 * w)
    q.box("sun_l", (w * 1.08, h * .1, d * 1.08), (0, h * .77, 0), bevel=.03 * w)
    q.box("sun_d", (w * 1.06, h * .08, d * 1.06), (0, h * .04, 0), bevel=.03 * w)
    q.plate("black", round_rect(w * .5, h * .4, w * .16), .03, (0, h * .42, -d / 2 - .005), (0, 180, 0), bevel=.005)
    for k in (-1, 0, 1):
        q.tube("white", [(k * w * .13, h * .23, -d / 2 - .03), (k * w * .13, h * .61, -d / 2 - .03)], .018 * (w + .3), 6, 1)
    q.tube("white", [(-w * .27, h * .22, -d / 2 - .025), (w * .27, h * .22, -d / 2 - .025), (w * .27, h * .62, -d / 2 - .025), (-w * .27, h * .62, -d / 2 - .025)], .022 * (w + .3), 6, 1, close=True)
    q.tube("wood_d", [(-w * .2, h * .82, 0), (-w * .15, h * .99, 0), (w * .15, h * .99, 0), (w * .2, h * .82, 0)], .03 * (w + .2), 7, 3)
    for s in (-1, 1):
        q.leaf(bow, w * .3, w * .2, (0, h * .84, -d * .3), (20, 0, s * -72), .1, rows=3)
    q.ball(bow, .045 * (w + .3), (0, h * .85, -d * .3), seg=8, rings=6)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)


@model("gg_carriers")
def _():
    """Six of them in a row by size, along x, their windows toward -z: owl, bat, falcon, butterfly, tortoise. The sixth is as big as a pony."""
    p = Part("Boxes", sharp=40)
    x = -3.0
    for k, (w, h, d, bow) in enumerate(((.26, .3, .26, "pink"), (.4, .44, .38, "sky"), (.5, .58, .46, "teal"), (.62, .74, .56, "pink"), (.92, .72, .9, "leaf"), (1.2, 1.62, 1.9, "red"))):
        x += w / 2
        g_carrier(p, w, h, d, (x, 0, d / 2 - .5 + (.12 if k % 2 else 0)), [3, -4, 2, -2, 3, 0][k], bow)
        x += w / 2 + .22
    return [p]


@model("gg_falcon")
def _():
    """A falcon, .62 high, facing +z: slate back, cream breast with bars, a dark hood with a moustache, a yellow eye ring. WingL and WingR turn on the shoulders."""
    b = Part("Body", sharp=60)
    b.ball("gun", (.15, .23, .16), (0, .3, -.02), (14, 0, 0), 14, 9)
    b.ball("cream", (.125, .2, .12), (0, .29, .05), (14, 0, 0), 14, 9)
    for y in (.2, .27, .34):
        b.tube("wood_dd", [(-.075, y, .155 - abs(y - .29) * .3), (0, y - .015, .175 - abs(y - .29) * .3), (.075, y, .155 - abs(y - .29) * .3)], .009, 5, 2)
    b.ball("gun_d", (.115, .108, .12), (0, .545, .03), seg=14, rings=9)
    b.ball("cream", (.08, .06, .07), (0, .5, .085), seg=12, rings=7)
    b.lathe("gold", [(.036, 0), (.03, .03), (.012, .075), (0, .085)], 9, M=xf((0, .53, .13), (112, 0, 0)))
    b.ball("black", (.012, .02, .012), (0, .49, .205), seg=6, rings=4)
    for s in (-1, 1):
        b.tube("gun_d", [(s * .07, .55, .1), (s * .078, .49, .095), (s * .07, .45, .07)], (.03, .01), 6, 2)
        b.ball("gold_l", (.03, .034, .02), (s * .074, .572, .1), (0, s * 36, 0), 10, 6)
        b.ball("black", (.02, .024, .018), (s * .081, .572, .109), (0, s * 36, 0), 9, 6)
        b.tube("gold", [(s * .055, .12, .02), (s * .06, .03, .03)], .02, 6, 1)
        for a in (-24, 0, 24, 180):
            b.tube("gold", [(s * .06, .02, .03), (s * .06 + math.sin(math.radians(a)) * .07, .012, .03 + math.cos(math.radians(a)) * .07)], (.014, .006), 5, 1)
    for a in (-10, 0, 10):
        b.leaf("gun_d" if a else "gun", .32, .1, (0, .17, -.12), (-118, a, 0), .05, rows=3)
    out = [b]
    for s, n in ((-1, "WingR"), (1, "WingL")):
        w = Part(n, (s * .13, .42, -.02), sharp=50)
        for k in range(6):
            L = .52 - .035 * k
            w.leaf("gun_d" if k % 2 == 0 else "gun", L, .13, (s * (.13 + .015 * k), .42 - .012 * k, -.03 - .028 * k), (-6 - k * 9, 0, s * -(80 - 4 * k)), .05, rows=4)
        w.ball("gun", (.12, .05, .07), (s * .2, .425, -.03), seg=10, rings=6)
        out.append(w)
    return out


@model("gg_blowhole")
def _():
    """Where the wind comes out: a ring of slate 3 across with a dark middle, grass round it all lying outward."""
    p = Part("Ring", sharp=26)
    rng = random.Random(44)
    for k in range(11):
        a = math.tau * k / 11
        s = rng.uniform(.5, .85)
        p.rock(rng.choice(["gun", "gun_l", "cloud_gd"]), (s * 1.3, s * .7, s), (math.sin(a) * 1.5, .06, math.cos(a) * 1.5), (0, math.degrees(a), 0), 500 + k, 12)
    p.lathe("black", [(1.35, .1), (1.1, -.1), (0, -.5)][::-1], 18)
    for k in range(18):
        a = math.tau * (k + .5) / 18
        p.leaf(["leaf", "leaf_d", "olive"][k % 3], rng.uniform(.5, .9), .16, (math.sin(a) * 1.9, .02, math.cos(a) * 1.9), (72, math.degrees(a), 0), .15, rows=3)
    return [p]


@model("gg_span")
def _():
    """The stone bridge over the gap: 13 long along z, 2.8 wide, its walk at y 0, as nature left it. Three pieces: Span0, Span1, Span2, the middle one goes."""
    out = []
    for k, (z0, z1) in enumerate(((-6.8, -2.3), (-2.4, 2.4), (2.3, 6.8))):
        p = Part("Span%d" % k, (0, 0, (z0 + z1) / 2), sharp=24)
        rng = random.Random(80 + k)
        n = 3
        for i in range(n):
            z = z0 + (z1 - z0) * (i + .5) / n
            t = abs(z) / 6.8
            p.rock(["gun", "cloud_gd", "gun"][i], (3.5, 1.5 + 2.4 * t * t, (z1 - z0) / n * 1.7), (rng.uniform(-.12, .12), -.72 - 1.2 * t * t, z), (0, rng.uniform(-9, 9), rng.uniform(-3, 3)), 600 + k * 10 + i, 20, top="lime_d", bevel=.03)
        out.append(p)
    return out


@model("gg_perch")
def _():
    """A dead snag with a flat top for a bird, 2.2 high."""
    p = Part("Snag", sharp=40)
    p.tube("wood_dd", [(0, -.3, 0), (.1, .8, .05), (-.05, 1.7, 0), (.05, 2.2, 0)], (.17, .09), 8, 3)
    p.tube("wood_dd", [(.0, 1.3, 0), (.45, 1.75, .05), (.6, 2.1, 0)], (.08, .03), 6, 2)
    p.tube("wood_dd", [(-.35, 2.2, 0), (.4, 2.22, 0)], .05, 7, 1)
    return [p]


# --- Maud at her rocks ("Rock Solid Friendship", S7E4, its gallery looked at 2026-12-30): a lean-to of green cloth, a kettle over a
# fire between forked sticks, a table with a heap of chips on it, a pick; and emerald jasper: sandy, round at one end, green bands ---

@model("gg_jasper")
def _():
    """Emerald jasper, .46 high, lying a little on its side: sand with green bands round it. The shape is an egg's."""
    p = Part("Stone", sharp=60)
    prof = [(0, 0), (.10, .012), (.165, .07), (.19, .14), (.193, .19), (.18, .25), (.155, .31), (.115, .375), (.065, .43), (0, .455)]
    keys = ["sand_d", "sand", "leaf_d", "sand", "leaf", "sand", "leaf_d", "sand", "leaf"]
    p.lathe("sand", prof, 20, wave=.035, waves=3, keys=keys)
    return [p]


@model("gg_dig")
def _():
    """Where Maud works: the lean-to at the back, the table of chips on its right (+x), the fire and its kettle on its left. Six across, front +z."""
    p = Part("Camp", sharp=34)
    rng = random.Random(77)
    # The lean-to: one ridge pole on two forked sticks, the cloth down to the ground behind.
    for x in (-1.25, 1.25):
        p.tube("wood_d", [(x, -.1, .15), (x + .03, .9, .12), (x, 1.62, .1)], (.055, .04), 7, 3)
        p.tube("wood_d", [(x, 1.45, .1), (x - .09, 1.68, .1)], (.03, .02), 6, 1)
        p.tube("wood_d", [(x, 1.45, .1), (x + .10, 1.70, .1)], (.03, .02), 6, 1)
    p.tube("wood", [(-1.5, 1.6, .1), (0, 1.55, .1), (1.5, 1.6, .1)], .04, 7, 3)
    n, m = 8, 6
    top, low = [], []
    for i in range(n + 1):
        for j in range(m + 1):
            u, v = i / n, j / m
            sag = .10 * math.sin(math.pi * u) * (1 - v * .4) + .13 * math.sin(math.pi * v)
            top.append((-1.32 + 2.64 * u + .05 * math.sin(v * 9 + u * 4), 1.64 - 1.58 * v - sag, .12 - 1.75 * v + .05 * math.sin(u * 14) * v))
    f, ks = [], []
    for i in range(n):
        for j in range(m):
            a = i * (m + 1) + j
            f.append([a, a + 1, a + m + 2, a + m + 1])
            ks.append("leaf_d" if (i in (2, 5)) else "olive")
    p.add(top, f, ks)
    p.add([(x, y - .025, z + .01) for x, y, z in top], [q[::-1] for q in f], "olive_d")
    p.box("denim", (1.6, .14, .7), (0, .08, -.45), (0, 4, 0), .05)
    p.box("violet_l", (.42, .13, .3), (-.62, .2, -.45), (0, 10, 4), .05)
    # The table, and the heap on it.
    for x in (-.36, .36):
        for z in (-.24, .24):
            p.beam("wood_d", (2.35 + x * 1.12, 0, .35 + z * 1.12), (2.35 + x, .62, .35 + z), .07)
    p.box("mahog", (.98, .09, .72), (2.35, .66, .35), (0, 0, 0), .02)
    for k in range(26):
        t = k / 26
        r = .34 * (1 - t) ** .7
        a = k * 2.4
        s = rng.uniform(.12, .19)
        p.rock(rng.choice(["gun", "gun_l", "cloud_g", "olive_d", "cloud_gl"]), (s, s * .8, s), (2.35 + math.cos(a) * r, .74 + .42 * t, .35 + math.sin(a) * r * .75), (rng.uniform(-30, 30), rng.uniform(0, 90), 0), 700 + k, 9)
    # The fire, and the kettle that is never quite warm.
    for k in range(8):
        a = math.tau * k / 8
        p.rock("gun_l", (.24, .18, .2), (-2.35 + math.sin(a) * .42, .05, .45 + math.cos(a) * .42), (0, math.degrees(a), 0), 740 + k, 10)
    for k in range(4):
        a = math.pi * k / 4
        p.tube("wood_dd", [(-2.35 - math.sin(a) * .3, .06, .45 - math.cos(a) * .3), (-2.35 + math.sin(a) * .3, .14, .45 + math.cos(a) * .3)], .05, 6, 1)
    for k in range(5):
        a = math.tau * k / 5
        p.leaf(["orange", "gold", "orange"][k % 3], rng.uniform(.3, .46), .18, (-2.35 + math.sin(a) * .12, .12, .45 + math.cos(a) * .12), (rng.uniform(-12, 12), math.degrees(a), rng.uniform(-10, 10)), .08, rows=4)
    for z in (-.18, 1.08):
        p.tube("wood_d", [(-2.6, -.05, z), (-2.35, .98, z)], .035, 6, 1)
        p.tube("wood_d", [(-2.1, -.05, z), (-2.35, .98, z)], .035, 6, 1)
    p.tube("wood", [(-2.35, .94, -.32), (-2.35, .92, 1.22)], .03, 6, 1)
    p.tube("iron_d", [(-2.35, .92, .45), (-2.35, .78, .45)], .012, 5, 1)
    p.lathe("night_d", [(0, .48), (.14, .49), (.18, .56), (.16, .66), (.08, .71), (.03, .72), (0, .75)], 14, (-2.35, 0, .45))
    p.tube("night_d", [(-2.2, .58, .45), (-2.08, .62, .45), (-2.03, .69, .45)], (.035, .02), 7, 2)
    p.ring("iron_d", .13, .012, (-2.35, .72, .45), (90, 0, 0), 14, 5)
    # The pick leans where she left it.
    p.tube("wood_d", [(1.72, .02, .72), (1.62, .78, .42)], .03, 7, 1)
    p.tube("steel", [(1.36, .70, .42), (1.60, .82, .40), (1.90, .74, .42)], (.012, .035, .012), 6, 3)
    return [p]
