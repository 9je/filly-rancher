"""The places between the places (docs/VALLEY_PLACES.md), each looked at on the wiki first. Run by build_game_props.py, in its
namespace. Steven Magnet ("Friendship is Magic, part 2"); the walk up the hill, a picnic and a telescope ("Owl's Well That Ends
Well"); a jungle temple with a stone face ("Read It and Weep"); a green pavilion with two glasses ("Hearts and Hooves Day"); a
snowplow, a flag and what is left of the snow ("Winter Wrap Up"); a start and a finish ("Fall Weather Friends"); Tom ("The Return
of Harmony, part 2"); Rainbow Dash's mailbox."""
import json as _json


def v_loft_y(p, rows, seg, key, close=True):
    """rows: (y, z middle, half width, half depth front, half depth back) up the +y axis; key(j, k, angle), 0 is the front (+z)."""
    verts, faces, ks = [], [], []
    for y, z, w, f, b in rows:
        for k in range(seg):
            a = math.tau * k / seg
            verts.append((math.sin(a) * w, y, z + math.cos(a) * (f if math.cos(a) > 0 else b)))
    for j in range(len(rows) - 1):
        for k in range(seg):
            m = (k + 1) % seg
            faces.append([j * seg + k, j * seg + m, (j + 1) * seg + m, (j + 1) * seg + k])
            ks.append(key(j, k, math.tau * (k + .5) / seg))
    if close:
        faces.append(list(range(seg))[::-1])
        ks.append(key(0, 0, 0))
        faces.append([(len(rows) - 1) * seg + k for k in range(seg)])
        ks.append(key(len(rows) - 2, 0, 0))
    p.add(verts, faces, ks)


def v_merge(p, q, M):
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)


# --- Steven Magnet -------------------------------------------------------------------------------------------------

def v_lash(p, pts, r, keys=("orange", "gold", "orange"), spread=.45, flat=.8):
    """A lock of his hair: a fat orange one with yellow running along it."""
    n = len(pts)
    R = [r * (.55 + .9 * math.sin(math.pi * min(1, (i / (n - 1)) * .8 + .12))) for i in range(n)]
    R[-1] = .012
    p.tube(keys[0], pts, R, 9, 3, flat)
    for s in (-1, 1):
        q = [Vector(a) + Vector((0, 0, 0)) for a in pts]
        out = []
        for i, a in enumerate(q):
            d = (q[min(i + 1, n - 1)] - q[max(i - 1, 0)]).normalized()
            side = d.cross(Vector((1, 0, 0)))
            side = side.normalized() if side.length > .05 else Vector((0, 0, 1))
            out.append(a + side * s * R[i] * spread + Vector((0, 0, 0)))
        p.tube(keys[1], out, [max(.01, x * .55) for x in R], 7, 3, 1.25)


@model("vp_steven")
def _():
    """Steven Magnet, up out of the water: Body is a straight neck 9 long up +y from (0, -2.4, 0) (world/place_river.gd gives it bones
    by y); Head turns on (0, 6.6, 0) and looks to +z; Jaw, the two arms, the lids, and the three mustaches are parts of their own."""
    b = Part("Body", sharp=60)
    rows = [(-2.4, 0, .86, .80, .84), (-1.2, 0, .84, .78, .82), (0, 0, .80, .74, .80), (1.0, 0, .76, .70, .76), (2.0, 0, .71, .66, .72), (3.0, 0, .66, .61, .67), (4.0, 0, .60, .56, .61),
            (4.8, 0, .55, .52, .56), (5.6, 0, .49, .46, .50), (6.3, 0, .44, .42, .46), (6.7, 0, .40, .40, .42)]

    def bk(j, k, a):
        c = math.cos(a)
        return ("violet_l" if j % 2 else "night_l") if False else ("violet_l" if c > .52 else "violet")
    v_loft_y(b, rows, 18, bk)
    # The plates of his belly, and scales down his back.
    for i in range(19):
        y = -.6 + i * .37
        j = max(0, min(len(rows) - 2, next((n for n in range(len(rows) - 1) if rows[n + 1][0] >= y), 0)))
        t = (y - rows[j][0]) / (rows[j + 1][0] - rows[j][0])
        w, f = rows[j][2] + (rows[j + 1][2] - rows[j][2]) * t, rows[j][3] + (rows[j + 1][3] - rows[j][3]) * t
        b.tube("violet_d", [(math.sin(a) * w * 1.012, y - .05 * math.cos(a), math.cos(a) * f * 1.012) for a in [math.radians(q) for q in (-54, -36, -18, 0, 18, 36, 54)]], .018, 4, 1)
    rng = random.Random(5)
    for i in range(24):
        y = .3 + 5.6 * (i + .5) / 24
        a = math.radians(rng.uniform(85, 275))
        r = .80 - .055 * y
        n = Vector((math.sin(a), 0, math.cos(a)))
        c = Vector((0, y, 0)) + n * r * .99
        s = Vector((n.z, 0, -n.x))
        b.tube("violet_d", [c - s * .13 + Vector((0, .07, 0)), c - s * .08 - Vector((0, .05, 0)), c - Vector((0, .09, 0)), c + s * .08 - Vector((0, .05, 0)), c + s * .13 + Vector((0, .07, 0))], .017, 4, 2)

    h = Part("Head", (0, 6.6, 0), sharp=62)
    y0 = 6.6
    # The skull, and the long snout with a soft square end.
    h.ball("violet", (.60, .62, .66), (0, y0 + .42, .04), seg=18, rings=11)
    sn = [(.30, .20, .50, .34, .30), (.62, .16, .45, .30, .26), (.98, .13, .40, .26, .22), (1.34, .13, .38, .26, .20), (1.66, .16, .41, .29, .21), (1.92, .17, .38, .27, .20), (2.08, .16, .24, .18, .14)]
    e_loft(h, [(z, y0 + y, w, u, d) for z, y, w, u, d in sn], 16, lambda j, k, a: "violet")
    for s in (-1, 1):
        # Nostrils that curl.
        pts = []
        for i in range(12):
            a = i / 11 * math.tau * 1.25
            r = .165 - .010 * i
            pts.append((s * (.20 + math.cos(a) * r * .9), y0 + .50 + math.sin(a) * r, 1.80 + .05 * math.cos(a)))
        h.tube("violet", pts, [.105 - .004 * i for i in range(12)], 8, 2)
        h.tube("violet_d", [(x * 1.0, y, z + .085) for x, y, z in pts[2:]], .016, 4, 2)
        # Eyes: big, tall, close together; a pupil to say where he looks; brows of hair.
        at = Vector((s * .27, y0 + .70, .47))
        h.ball("white", (.235, .30, .17), at, (-14, s * 14, 0), 16, 10)
        h.ball("black", (.075, .10, .05), at + Vector((-s * .03, -.03, .165)), (-14, s * 6, 0), 10, 7)
        h.ball("white", .024, at + Vector((-s * .05, .03, .212)), seg=6, rings=4)
        v_lash(h, [(s * .10, y0 + 1.02, .58), (s * .30, y0 + 1.10, .60), (s * .52, y0 + 1.12, .46), (s * .70, y0 + 1.26, .28), (s * .66, y0 + 1.40, .24)], .075)
        # Ears like fins: three rays and the web between.
        root = Vector((s * .55, y0 + .42, -.10))
        tips = [Vector((s * 1.12, y0 + .98, -.34)), Vector((s * 1.30, y0 + .55, -.46)), Vector((s * 1.10, y0 + .12, -.46)), Vector((s * .78, y0 - .10, -.30))]
        for i in range(3):
            m = (tips[i] + tips[i + 1]) / 2 * .80 + root * .20
            for tri in ([root, tips[i], m], [root, m, tips[i + 1]]):
                q = [tuple(v) for v in tri]
                h.add(q, [[0, 1, 2]], "night_l")
                h.add(q, [[2, 1, 0]], "night_l")
        for t in tips:
            h.tube("violet", [root, root.lerp(t, .5) + Vector((0, .02, 0)), t], [.075, .05, .012], 6, 2)
    # Teeth: two that show.
    for x, z, L in ((-.30, 1.16, .17), (.30, 1.16, .17), (-.24, 1.78, .12), (.24, 1.78, .12)):
        h.tube("white", [(x, y0 - .02, z), (x, y0 - .02 - L, z + .02)], (.055, .008), 6, 1)
    # The hair: up in a great wave off his brow, over and down his neck.
    waves = [((0, 1.02, .36), (0, 1.52, .62), (.02, 2.06, .52), (.02, 2.34, .10), (0, 2.26, -.42), (0, 1.86, -.74)),
             ((-.20, 1.00, .28), (-.30, 1.46, .48), (-.36, 1.94, .34), (-.36, 2.12, -.06), (-.34, 1.92, -.54), (-.36, 1.44, -.84)),
             ((.20, 1.00, .28), (.30, 1.46, .48), (.38, 1.94, .34), (.38, 2.12, -.06), (.36, 1.92, -.54), (.38, 1.44, -.84)),
             ((-.40, .92, .06), (-.54, 1.28, .14), (-.60, 1.60, -.10), (-.56, 1.50, -.52), (-.52, 1.00, -.84), (-.62, .50, -.92)),
             ((.40, .92, .06), (.54, 1.28, .14), (.60, 1.60, -.10), (.56, 1.50, -.52), (.52, 1.00, -.84), (.62, .50, -.92)),
             ((0, 1.10, -.30), (0, 1.54, -.72), (0, 1.16, -1.04), (.06, .52, -1.02), (-.06, -.10, -.88), (.10, -.62, -1.08)),
             ((-.26, .90, -.40), (-.32, 1.00, -.86), (-.30, .36, -.98), (-.38, -.24, -.82), (-.24, -.78, -.92), (-.46, -1.20, -1.12)),
             ((.26, .90, -.40), (.32, 1.00, -.86), (.30, .36, -.98), (.38, -.24, -.82), (.24, -.78, -.92), (.46, -1.20, -1.12))]
    for k, w in enumerate(waves):
        v_lash(h, [(x, y0 + y, z) for x, y, z in w], .235 if k < 5 else .19, spread=.42, flat=.95)

    j = Part("Jaw", (0, y0 - .02, .34), sharp=62)
    jr = [(.30, -.14, .42, .12, .22), (.70, -.16, .38, .08, .18), (1.10, -.16, .34, .07, .16), (1.46, -.15, .33, .07, .16), (1.72, -.13, .27, .07, .14), (1.88, -.11, .14, .05, .08)]
    e_loft(j, [(z, y0 + y, w, u, d) for z, y, w, u, d in jr], 14, lambda q, k, a: "maroon" if math.cos(a) > .5 and q < 5 else "violet")
    j.ball("pink_d", (.20, .06, .46), (0, y0 - .09, 1.12), seg=10, rings=6)

    lids = Part("Lids", (0, y0 + .70, .47), sharp=62)
    for s in (-1, 1):
        lids.ball("violet", (.252, .318, .186), (s * .27, y0 + .70, .47), (-14, s * 14, 0), 16, 10)
        lids.tube("violet_d", [(s * .06, y0 + .60, .62), (s * .20, y0 + .52, .67), (s * .36, y0 + .54, .63), (s * .47, y0 + .64, .52)], .02, 5, 2)

    out = [b, h, j, lids]
    # The mustache: whole on his right, a burnt end on his left, and a new one the color of a tail.
    p = Part("MustR", (-.28, y0 + .16, 1.72), sharp=70)
    v_lash(p, [(-.24, y0 + .22, 1.80), (-.50, y0 + .30, 1.76), (-.74, y0 + .08, 1.66), (-.80, y0 - .40, 1.60), (-.72, y0 - .92, 1.58), (-.92, y0 - 1.22, 1.54), (-1.10, y0 - 1.12, 1.52)], .16)
    out.append(p)
    p = Part("Stub", (.28, y0 + .16, 1.72), sharp=70)
    p.tube("orange", [(.26, y0 + .20, 1.78), (.44, y0 + .24, 1.76), (.56, y0 + .20, 1.74)], [.10, .11, .08], 8, 2)
    for k, (dx, dy, dz) in enumerate(((.16, .16, .04), (.22, .04, .02), (.18, -.10, .06), (.12, .02, .16), (.10, .10, -.10))):
        p.tube("gold" if k % 2 else "orange", [(.52, y0 + .20, 1.74), (.52 + dx * .6, y0 + .20 + dy * .5, 1.74 + dz * .5), (.52 + dx, y0 + .20 + dy, 1.74 + dz)], [.06, .045, .006], 6, 1)
    out.append(p)
    p = Part("New", (.28, y0 + .16, 1.72), sharp=70)
    v_lash(p, [(.24, y0 + .22, 1.80), (.52, y0 + .32, 1.78), (.80, y0 + .10, 1.68), (.86, y0 - .36, 1.60), (.70, y0 - .78, 1.60), (.40, y0 - .72, 1.66), (.42, y0 - .46, 1.70), (.60, y0 - .48, 1.70)], .17, ("tint", "tint_d", "tint"))
    out.append(p)
    # Arms, thin, and hooks for hands: down along his belly at rest.
    for s, name in ((-1, "ArmR"), (1, "ArmL")):
        a = Part(name, (s * .46, 4.5, .12), sharp=62)
        a.ball("violet", (.17, .20, .17), (s * .48, 4.5, .12), seg=10, rings=7)
        a.tube("violet", [(s * .50, 4.5, .12), (s * .92, 4.02, .30), (s * 1.06, 3.56, .52), (s * .90, 3.70, .98), (s * .62, 4.02, 1.26)], [.14, .10, .095, .085, .085], 8, 3)
        for k in (-1, 0, 1):
            a.tube("violet", [(s * .62, 4.02, 1.26), (s * .56 + k * .09, 4.20, 1.36 + .03 * abs(k)), (s * .50 + k * .15, 4.42, 1.36), (s * .46 + k * .14, 4.50, 1.28)], [.075, .055, .045, .012], 6, 2)
        out.append(a)
    return out


@model("vp_hump")
def _():
    """A coil of him over the water, across x: 4.4 long, its back 1.1 up. Hit is what you walk on."""
    p = Part("Hump", sharp=60)
    n = 11
    pts = [(-2.5 + 5.0 * i / (n - 1), -1.5 + 1.95 * math.sin(math.pi * i / (n - 1)) ** .75, 0) for i in range(n)]
    p.tube("violet", pts, .66, 16, 2)
    for i in range(1, 20):
        t = i / 20
        x, y = -2.5 + 5.0 * t, -1.5 + 1.95 * math.sin(math.pi * t) ** .75
        if y < -.9:
            continue
        for s in (-1, 1):
            for k in range(2):
                a = math.radians(24 + 46 * k + (i % 2) * 20) * s
                c = Vector((x, y + math.cos(a) * .665, math.sin(a) * .665))
                p.tube("violet_d", [c + Vector((-.10, 0, .0)), c + Vector((0, -.03 * math.cos(a), .05 * s)), c + Vector((.10, 0, 0))], .015, 4, 1)
    h = Part("Hit")
    q = [(-2.05, -.55), (-1.6, .30), (-.9, .84), (0, 1.09), (.9, .84), (1.6, .30), (2.05, -.55)]
    vs = [(x, y, z) for x, y in q for z in (-.55, .55)]
    h.add(vs, [[2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2] for i in range(len(q) - 1)], "violet")
    return [p, h]


# --- the walk up the hill ------------------------------------------------------------------------------------------

V_WALK = _json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else ".", "valley_walk.json")))


def v_walk(name, i0, i1):
    """Boards on posts from point i0 to i1 of valley_walk.json, in the valley's own measure: its origin is point i0."""
    P = [Vector((q[0], q[1], q[2])) for q in V_WALK]
    O = P[i0]
    rng = random.Random(i0 + 7)
    p = Part("Walk", sharp=34)
    hit = Part("Hit")

    def frame(i):
        d = P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]
        d = Vector((d.x, 0, d.z)).normalized()
        return d, Vector((-d.z, 0, d.x))
    W = 1.12
    L, R = [], []
    for i in range(i0, i1 + 1):
        d, n = frame(i)
        L.append(P[i] - O + n * W)
        R.append(P[i] - O - n * W)
    for i in range(i1 - i0):
        hit.add([L[i], L[i + 1], R[i + 1], R[i]], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
        a, b = P[i0 + i] - O, P[i0 + i + 1] - O
        d, n = frame(i0 + i)
        steep = abs(b.y - a.y) / .5 > .34
        for k in range(2):
            m = a.lerp(b, .25 + .5 * k)
            # (On a steep piece the boards are steps, level; on a flat one they lie along it.)
            t = math.atan2(d.x, d.z)
            pitch = 0 if steep else -math.atan2(b.y - a.y, .5)
            M = Matrix.Translation(m + Vector((0, -.045 + rng.uniform(-.006, .006), 0))) @ Euler((0, t + rng.uniform(-.03, .03), 0)).to_matrix().to_4x4() @ Euler((pitch, 0, 0)).to_matrix().to_4x4()
            q = Part("t")
            q.box(rng.choice(["wood", "wood_l", "wood", "plank_d"]), (W * 2 + rng.uniform(-.02, .12), .075, .225 if not steep else .27), bevel=.018)
            v_merge(p, q, M)
    # Under the boards, two long timbers; then posts on both sides, and a rope on the side that falls away.
    for side in (L, R):
        for i in range(0, len(side) - 1, 2):
            a, b = side[i], side[min(i + 2, len(side) - 1)]
            c = (L[i] + R[i]) / 2
            inn = (c - a).normalized() * .16
            p.beam("wood_d", a + inn + Vector((0, -.17, 0)), b + inn + Vector((0, -.17, 0)), .10, .16)
    step = 5
    tops = {0: [], 1: []}
    for i in range(i0, i1 + 1, step):
        d, n = frame(i)
        for s, side in ((0, 1), (1, -1)):
            at = P[i] - O + n * W * side
            gy = V_WALK[i][3 if side == 1 else 4] - O.y
            drop = at.y - gy
            if drop < .16 and i > i0:
                continue
            up = 1.0 if drop > .55 else 0
            p.beam("wood_dd" if up else "wood_d", (at.x, gy - .5, at.z), (at.x + n.x * side * .02, at.y + up - .02, at.z + n.z * side * .02), .15)
            if up:
                p.ball("wood_l", (.10, .07, .10), (at.x, at.y + up + .02, at.z), seg=8, rings=5)
                tops[s].append((i, Vector((at.x, at.y + up - .14, at.z))))
    for s in (0, 1):
        for (i, a), (k, b) in zip(tops[s], tops[s][1:]):
            if k - i == step:
                m = (a + b) / 2 - Vector((0, .13, 0))
                p.tube("straw", [a, a.lerp(m, .55), m, b.lerp(m, .55), b], .035, 6, 2)
                hit.add([a - Vector((0, .9, 0)), b - Vector((0, .9, 0)), b + Vector((0, .3, 0)), a + Vector((0, .3, 0))], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
    return [p, hit]


_n = len(V_WALK) - 1
for _k, _a, _b in (("a", 0, 34), ("b", 34, 68), ("c", 68, 102), ("d", 102, _n)):
    BUILDERS["vp_walk_" + _k] = (lambda k=_k, a=_a, b=_b: v_walk(k, a, b))


@model("vp_scope")
def _():
    """Twilight's telescope: a white round top on three dark legs; Tube, blue with gold bands, turns on (0, 1.42, 0), its big end to +z."""
    s = Part("Stand")
    for k in range(3):
        a = math.tau * k / 3 + .5
        s.tube("grape_d", [(math.sin(a) * .10, 1.18, math.cos(a) * .10), (math.sin(a) * .30, .55, math.cos(a) * .30), (math.sin(a) * .46, 0, math.cos(a) * .46)], (.05, .04), 7, 2)
        s.disc("gold", .06, .04, (math.sin(a) * .46, 0, math.cos(a) * .46), seg=10)
    s.disc("water_ll", .28, .09, (0, 1.16, 0), seg=18, bevel=.03)
    s.disc("steel", .06, .16, (0, 1.22, 0), seg=10)
    t = Part("Tube", (0, 1.42, 0), sharp=50)
    M = xf((0, 1.42, 0), (90, 0, 0))
    t.lathe("blue_d", [(0, -.82), (.055, -.82), (.075, -.78), (.075, -.62), (.06, -.60), (.06, -.34), (.09, -.33), (.09, .06), (.125, .07), (.125, .46), (.20, .66), (.21, .70), (.17, .70), (.13, .56), (0, .55)], 16, M=M,
            keys=["gold", "gold", "gold", "blue_d", "blue_d", "gold", "blue_d", "gold", "blue_d", "gold", "gold", "gold_d", "gold_d", "water_ll"])
    for y, r in ((-.33, .10), (.07, .135), (.44, .137)):
        t.lathe("gold", [(r - .03, y - .035), (r, y - .03), (r, y + .03), (r - .03, y + .035)], 16, M=M)
    return [s, t]


def v_check(p, w, d, n, m, y=.03, a="red", b="white", wavy=.035, seed=3):
    """A checked cloth on the ground."""
    rng = random.Random(seed)
    H = [[y + rng.uniform(0, wavy) for _ in range(m + 1)] for _ in range(n + 1)]
    for i in range(n + 1):
        H[i][0] = H[i][m] = .012
    for k in range(m + 1):
        H[0][k] = H[n][k] = .012
    for i in range(n):
        for k in range(m):
            q = [(-w / 2 + w * (i + u) / n, H[i + u][k + v], -d / 2 + d * (k + v) / m) for u, v in ((0, 0), (0, 1), (1, 1), (1, 0))]
            p.add(q, [[0, 1, 2, 3]], a if (i + k) % 2 else b)


@model("vp_picnic")
def _():
    """The cloth on the hill, 3.4 x 2.6: a punch bowl somebody slept in, his bow tie, cookies, a basket."""
    p = Part("Cloth", sharp=30)
    v_check(p, 3.4, 2.6, 8, 6, wavy=.03)
    c = Part("Things", sharp=45)
    c.box("straw", (.72, .34, .46), (-1.05, .20, -.62), (0, 18, 0), .05, 1.1)
    c.box("straw_d", (.76, .07, .50), (-1.05, .40, -.62), (0, 18, 0), .03)
    c.tube("straw_d", [(-1.36, .38, -.52), (-1.28, .74, -.55), (-1.05, .86, -.62), (-.82, .74, -.69), (-.74, .38, -.72)], .035, 6, 2)
    c.disc("white", .26, .03, (.95, .04, -.55), seg=16, r2=.32)
    for k, (x, z, y) in enumerate(((.86, -.60, .09), (1.04, -.50, .09), (.96, -.68, .09), (.95, -.56, .14))):
        c.disc("crust", .10, .035, (x, y - .015, z), (k * 5, 0, k * 4), seg=12)
        for q in range(3):
            c.ball("wood_dd", .017, (x + math.sin(q * 2.1 + k) * .05, y + .025, z + math.cos(q * 2.1 + k) * .05), seg=5, rings=4)
    # His bow tie, red with every gem he owns on it.
    for s in (-1, 1):
        c.ball("red_d", (.17, .10, .13), (.42 + s * .16, .11, .70), (0, 0, s * 12), 10, 6)
        for k in range(6):
            c.ball(["gold_l", "sky", "leaf_l", "pink", "white", "orange"][k], .024, (.42 + s * (.10 + .045 * (k % 3)), .19 - .02 * (k % 3) * 1.2, .66 + .09 * (k // 3)), seg=6, rings=4)
    c.ball("red", .06, (.42, .12, .70), seg=8, rings=6)
    g = Part("Bowl", sharp=60)
    g.lathe("glass", [(.10, .03), (.16, .05), (.07, .12), (.09, .18), (.30, .26), (.42, .42), (.46, .60), (.43, .60), (.39, .44), (.27, .30), (0, .24)], 20, (-.10, 0, .10))
    w = Part("Punch", sharp=60)
    w.lathe("pink", [(0, .25), (.26, .31), (.37, .44), (.37, .45), (0, .45)], 18, (-.10, 0, .10))
    w.disc("gold_l", .07, .02, (-.02, .45, .16), seg=10)
    return [p, c, g, w]


# --- the temple ----------------------------------------------------------------------------------------------------

V_ST, V_ST_L, V_ST_D = "sand_d", "sand", "straw_d"


def v_block(p, key, size, at, rng, rot=0.0, wear=.06):
    p.box(key, [s * rng.uniform(.98, 1.02) for s in size], at, (rng.uniform(-1, 1), rot + rng.uniform(-1.2, 1.2), rng.uniform(-1, 1)), wear)


@model("vp_temple")
def _():
    """Daring Do's temple: steps of ocher stone, 9.6 square and 6.8 high, a red stone face at the front with its mouth open for a door
    (the way in is along -z from +z 5.2, 2.1 wide, 2.5 high), six steps up to it from 1.5 below. The room inside is 4.4 wide, z 1.25 to -2.7."""
    rng = random.Random(12)
    p = Part("Stone", sharp=30)
    hit = Part("Hit")
    # Four storeys, each a ring of blocks, so that it is hollow and the seams show.
    tiers = [(9.6, 0, 1.7), (7.9, 1.7, 1.6), (6.3, 3.3, 1.5), (4.6, 4.8, 1.2)]
    door = 1.35
    for t, (w, y, h) in enumerate(tiers):
        rows = 2
        for r in range(rows):
            hh = h / rows
            yy = y + hh * (r + .5)
            n = max(4, int(w / 1.5))
            for side in range(4):
                for i in range(n):
                    u = -w / 2 + w * (i + .5) / n + (.0 if r else .12)
                    if side == 0 and yy < 3.0 and abs(u) < door + .55:
                        continue
                    k = V_ST if rng.random() < .55 else (V_ST_L if rng.random() < .6 else V_ST_D)
                    th = 1.0
                    at = {0: (u, yy, w / 2 - th / 2), 1: (w / 2 - th / 2, yy, u), 2: (-u, yy, -w / 2 + th / 2), 3: (-w / 2 + th / 2, yy, -u)}[side]
                    v_block(p, k, (w / n * 1.0, hh * .99, th), at, rng, side * 90)
        # The ledge on top of each storey, a lighter lip.
        for side in range(4):
            a = side * math.pi / 2
            at = (math.sin(a) * (w / 2 - .5), y + h + .02, math.cos(a) * (w / 2 - .5))
            if side == 0 and y + h < 3.0:
                for s in (-1, 1):
                    L = w / 2 - door - .5
                    p.box(V_ST_L, (L, .16, 1.16), (s * (w / 2 - L / 2 + .04), y + h + .02, w / 2 - .5), bevel=.05)
            else:
                p.box(V_ST_L, (w + .14, .16, 1.16), at, (0, side * 90, 0), .05)
    # What it stands on, for the hill falls away under its door; and the steps.
    for side in range(4):
        a = side * math.pi / 2
        for i in range(7):
            u = -4.9 + 9.8 * (i + .5) / 7
            v_block(p, V_ST_D if i % 3 else V_ST, (1.40, 1.9, .9), (math.sin(a) * 4.5 + math.cos(a) * u, -.98, math.cos(a) * 4.5 - math.sin(a) * u), rng, side * 90)
    for i in range(6):
        y = -.02 - .25 * i
        p.box(V_ST_L if i % 2 else V_ST, (3.5 + .16 * i, 1.2, .46), (0, y - .6, 6.15 + .42 * i), (0, rng.uniform(-.8, .8), 0), .05)
    for s in (-1, 1):
        p.box(V_ST_D, (.62, 1.5, 1.5), (s * 2.3, -.75, 6.4), bevel=.07)
        p.ball(V_ST_L, (.32, .32, .32), (s * 2.3, .22, 6.6), seg=10, rings=7)
    p.box(V_ST_D, (3.0, .3, 3.0), (0, 6.0, 0), bevel=.06)
    p.box(V_ST_L, (2.0, .7, 2.0), (0, 6.4, 0), bevel=.10, taper=.8)
    # Moss and vines over the edges.
    for k in range(46):
        w, y, h = tiers[rng.choice([0, 0, 1, 1, 2, 3])]
        u = rng.uniform(-w / 2, w / 2)
        side = rng.choice([0, 1, 1, 3, 3, 2])
        a = side * math.pi / 2
        c = Vector((math.cos(a) * u + math.sin(a) * w / 2, y + h + .1, -math.sin(a) * u + math.cos(a) * w / 2))
        if side == 0 and abs(u) < 2.4:
            continue
        o = Vector((math.sin(a), 0, math.cos(a)))
        if k % 3 == 0:
            L = rng.uniform(.6, 1.5)
            p.tube("leaf_d", [c - o * .3, c + o * .08, c + o * .10 - Vector((0, L * .5, 0)), c + o * .06 - Vector((0, L, 0))], [.05, .05, .04, .012], 5, 2)
            for q in range(4):
                p.leaf(["leaf_d", "leaf"][q % 2], .34, .24, c + o * .12 - Vector((0, L * (q + .6) / 4.5, 0)), (rng.uniform(100, 150), math.degrees(a) + rng.uniform(-40, 40), 0), rows=3)
        else:
            p.leaf(["leaf_d", "leaf", "olive_d"][k % 3], rng.uniform(.5, .9), .34, c - o * .1, (rng.uniform(60, 120), math.degrees(a) + rng.uniform(-30, 30), 0), .3, rows=3)
    # Inside: walls, ceiling, a floor of tiles with animals nopony should step on, and a niche.
    ink = Part("Room", sharp=30)
    for x, z, w, d in ((-2.35, -.75, .3, 4.1), (2.35, -.75, .3, 4.1), (0, -2.85, 5.0, .3)):
        ink.box("lime_d", (w, 3.3, d), (x, 1.65, z), bevel=.03)
    ink.box("lime_d", (5.0, .25, 4.4), (0, 3.35, -.75), bevel=.03)
    for s in (-1, 1):
        ink.box("lime_d", (1.35, 3.3, .3), (s * 1.75, 1.65, 1.35), bevel=.03)
        ink.box("lime_d", (.3, 3.0, 3.3), (s * 1.25, 1.5, 2.9), bevel=.03)
    ink.box("lime_d", (2.8, .25, 3.4), (0, 2.75, 2.9), bevel=.03)
    for i in range(6):
        for k in range(12):
            x, z = -1.83 + .73 * i, -3.2 + .73 * k
            if (z > 1.4 and abs(x) > 1.15) or z < -2.75:
                continue
            ink.box("orange_d" if (i + k) % 2 else "maroon", (.70, .10, .70), (x, -.005, z), bevel=.02)
    for s in (-1, 1):
        # Teal totems, and torches.
        for z in (-2.3, .7):
            for q in range(3):
                ink.box("teal_d" if q % 2 else "pine", (.55, .9, .55), (s * 1.95, .45 + q * .92, z), (0, 0, 0), .07)
            ink.box("pine_d", (.40, .16, .1), (s * 1.95, 1.45, z + .29), bevel=.03)
            for e in (-1, 1):
                ink.ball("black", (.06, .06, .03), (s * 1.95 + e * .12, 1.62, z + .29), seg=7, rings=5)
        ink.tube("iron_d", [(s * 2.2, 1.5, -.8), (s * 1.95, 1.55, -.8), (s * 1.9, 1.75, -.8)], .04, 6, 2)
        ink.disc("iron_d", .10, .14, (s * 1.9, 1.75, -.8), seg=10, r2=.17)
    fl = Part("Fire", (0, 1.95, -.8), sharp=60)
    for s in (-1, 1):
        fl.lathe("lamp", [(0, 0), (.10, .06), (.13, .16), (.08, .32), (0, .52)], 8, (s * 1.9, 1.86, -.8))
    # The pedestal.
    ink.disc("lime", .72, .34, (0, 0, -1.7), seg=16, r2=.66, bevel=.05)
    ink.disc("lime_l", .52, .40, (0, .32, -1.7), seg=16, r2=.58, bevel=.05)
    # The face, red stone, eyes of nothing, teeth.
    f = Part("Face", sharp=44)
    fr = "mesa_d"
    f.box(fr, (3.9, 1.1, 1.2), (0, 3.25, 4.55), (8, 0, 0), .16)
    f.box(fr, (3.5, 1.0, 1.1), (0, 4.15, 4.25), (12, 0, 0), .18, .82)
    for s in (-1, 1):
        f.box(fr, (.75, 2.9, 1.1), (s * 1.62, 1.45, 4.62), (0, 0, s * -3), .14, 1.05)
        f.box("brick", (1.35, .34, .7), (s * .82, 3.92, 5.0), (14, 0, s * -20), .10)
        f.ball("gun_d", (.46, .30, .20), (s * .82, 3.48, 5.12), (8, 0, s * -10), 12, 7)
        f.tube(fr, [(s * 1.6, 4.5, 4.4), (s * 2.0, 5.0, 4.5), (s * 1.9, 5.5, 4.8)], [.28, .20, .03], 8, 2)
        f.ball("black", (.12, .12, .10), (s * .20, 2.98, 5.26), seg=8, rings=6)
        f.box("brick", (.30, 1.0, .20), (s * 1.52, 2.0, 5.22), (0, 0, s * 8), .06)
    f.box("brick", (.62, .60, .5), (0, 3.16, 5.12), (10, 0, 0), .12, .6)
    for k in range(6):
        x = -1.05 + .42 * k
        L = .52 if k in (0, 5) else .36
        f.box("cream", (.34, L, .30), (x, 2.68 - L / 2 + .04, 5.02), (0, 0, 0), .06, 1.25)
    j = Part("Jaw", (0, .30, 4.3), sharp=44)
    j.box("mesa_d", (3.1, .34, 1.9), (0, -.12, 5.0), bevel=.1)
    for k in range(6):
        x = -1.05 + .42 * k
        j.box("cream", (.34, .30, .26), (x, .16, 5.80), bevel=.06, taper=.75)
    # What stops you: the outside in one piece, the room's walls, the floor.
    def wall(x0, z0, x1, z1, y0, y1):
        hit.add([(x0, y0, z0), (x1, y0, z1), (x1, y1, z1), (x0, y1, z0)], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
    for w, y, h in tiers:
        a = w / 2
        for q in ((a, a, a, -a), (a, -a, -a, -a), (-a, -a, -a, a)):
            wall(q[0], q[1], q[2], q[3], y - .6, y + h)
        if y < 3.0:
            wall(-a, a, -1.12, a, y - .6, y + h)
            wall(1.12, a, a, a, y - .6, y + h)
        else:
            wall(-a, a, a, a, y, y + h)
        i = a - 1.1
        hit.add([(-a, y + h, a), (a, y + h, a), (a, y + h, a - 1.1), (-a, y + h, a - 1.1), (-a, y + h, -a), (a, y + h, -a), (a, y + h, -a + 1.1), (-a, y + h, -a + 1.1),
                 (-i, y + h, -i), (-i, y + h, i), (i, y + h, -i), (i, y + h, i)],
                [[0, 1, 2, 3], [7, 6, 5, 4], [4, 0, 9, 8], [10, 11, 1, 5]] if y > 2.0 else [[7, 6, 5, 4], [4, 0, 9, 8], [10, 11, 1, 5]], "wood")
    for s in (-1, 1):
        wall(s * 1.95, 5.6, s * 1.95, 7.2, -1.8, .3)
        wall(s * 1.95, 7.2, s * 2.7, 7.2, -1.8, .3)
        wall(s * 1.10, 5.2, s * 1.10, 1.25, -.5, 2.75)
        wall(s * 1.10, 1.25, s * 2.2, 1.25, -.5, 3.3)
        wall(s * 2.2, 1.25, s * 2.2, -2.7, -.5, 3.3)
        wall(s * 1.10, 5.2, s * 2.1, 5.1, -.5, 4.0)
    wall(-2.2, -2.7, 2.2, -2.7, -.5, 3.3)
    wall(-1.1, 5.2, 1.1, 5.2, 2.75, 5.0)
    hit.add([(-2.2, .045, -2.7), (-2.2, .045, 1.3), (2.2, .045, 1.3), (2.2, .045, -2.7), (-1.1, .045, 5.2), (1.1, .045, 5.2), (-1.1, .045, 1.3), (1.1, .045, 1.3), (1.75, -1.70, 9.0), (-1.75, -1.70, 9.0), (1.75, .045, 6.0), (-1.75, .045, 6.0)],
            [[0, 1, 2, 3], [6, 4, 5, 7], [4, 11, 10, 5], [11, 9, 8, 10]], "wood")
    hit.add([(-2.2, 3.2, -2.7), (-2.2, 3.2, 1.3), (2.2, 3.2, 1.3), (2.2, 3.2, -2.7)], [[3, 2, 1, 0]], "wood")
    for k in range(8):
        a, b = math.tau * k / 8, math.tau * (k + 1) / 8
        wall(math.sin(a) * .68, -1.7 + math.cos(a) * .68, math.sin(b) * .68, -1.7 + math.cos(b) * .68, 0, .74)
    return [p, ink, fl, f, j, hit]


@model("vp_idol")
def _():
    """The Sapphire Statue, .95 high: two blue hounds back to back, tall ears, a green stone between their feet, teal bands."""
    p = Part("Idol", sharp=40)
    for s in (-1, 1):
        p.tube("blue", [(s * .10, .10, 0), (s * .15, .30, 0), (s * .12, .50, 0), (s * .16, .62, 0)], [.13, .12, .085, .09], 10, 3)
        p.ball("blue", (.13, .10, .11), (s * .20, .12, .02), seg=10, rings=6)
        p.tube("blue", [(s * .14, .64, 0), (s * .28, .63, 0), (s * .41, .58, 0)], [.10, .075, .035], 9, 2)
        for z in (-1, 1):
            p.tube("sky", [(s * .13, .68, z * .045), (s * .12, .82, z * .07), (s * .15, .96, z * .08)], [.035, .035, .004], 6, 2)
            p.ball("gold_l", .016, (s * .25, .67, z * .062), seg=6, rings=4)
        for y, r in ((.24, .135), (.40, .112), (.54, .092)):
            p.ring("teal", r, .018, (s * (.15 if y < .5 else .13), y, 0), seg=12, rs=5)
    p.ball("teal_l", (.09, .09, .09), (0, .11, .11), seg=8, rings=5)
    p.ball("teal_l", (.09, .09, .09), (0, .11, -.11), seg=8, rings=5)
    p.disc("blue_d", .30, .05, (0, 0, 0), seg=16)
    u = Part("Under", (0, 0, 0))
    u.disc("paper", .24, .012, (0, -.012, 0), seg=16, bevel=.003)
    return [p, u]


@model("vp_nottrap")
def _():
    """A board on a stick, .95 wide, its lettering put on in the game."""
    p = Part("Board", sharp=34)
    p.beam("wood_d", (0, -.5, 0), (.04, 1.55, 0), .13)
    p.box("plank", (1.5, .42, .07), (0, 1.30, .09), (0, 0, 2.5), .03)
    p.box("plank_l", (1.36, .36, .07), (.03, .88, .09), (0, 0, -3.0), .03)
    for x, y in ((-.02, 1.36), (.05, 1.22), (.0, .94), (.05, .82)):
        p.ball("iron", .022, (x, y, .13), seg=6, rings=4)
    return [p]


# --- the pavilion --------------------------------------------------------------------------------------------------

@model("vp_gazebo")
def _():
    """Four thin black-brown trees holding two green roofs with white edges and hearts in them, 5.6 across, 6.2 high; a cloth with two
    places set. ("Hearts and Hooves Day": the picture is from above, and half of it is roof.)"""
    p = Part("Roof", sharp=30)
    rng = random.Random(8)
    legs = [(-1.75, -1.75), (1.75, -1.75), (1.75, 1.75), (-1.75, 1.75)]
    for i, (x, z) in enumerate(legs):
        p.tube("mahog_d", [(x * 1.10, -.4, z * 1.10), (x * 1.0, .5, z * 1.02), (x * .94, 1.7, z * 1.0), (x * 1.0, 2.9, z * .94), (x * .72, 4.1, z * .72), (x * .56, 5.2, z * .60), (x * .74, 5.9, z * .80)], [.30, .20, .16, .15, .13, .10, .02], 8, 3)
        for k in range(3):
            a = math.atan2(x, z) + (k - 1) * .9
            p.tube("mahog_d", [(x * 1.0, .28, z * 1.0), (x + math.sin(a) * .42, .08, z + math.cos(a) * .42), (x + math.sin(a) * .8, -.12, z + math.cos(a) * .8)], [.14, .09, .02], 6, 2)
        for k in range(4):
            y = 3.2 + k * .7
            s = 1 if k % 2 else -1
            b = Vector((x * (1.0 - .10 * k), y, z * (.94 - .08 * k)))
            o = Vector((x, 0, z)).normalized() * .5 + Vector((-z, 0, x)).normalized() * .35 * s
            p.tube("mahog_d", [b, b + o * .8 + Vector((0, .3, 0)), b + o * 1.3 + Vector((0, .75, 0))], [.07, .045, .01], 5, 2)
        # Purple leaves up at the top of two of them.
        if i in (1, 3):
            p.puffs("violet", [((x * .80, 6.0, z * .85), (.75, .55, .7)), ((x * .55, 6.35, z * .60), (.55, .45, .55))], 12, 7)

    def roof(y, r0, r1, h, lift, key, seg=4):
        """One storey: a square skirt whose corners sweep up."""
        n = 8
        for side in range(4):
            a = side * math.pi / 2
            f = Vector((math.sin(a), 0, math.cos(a)))
            s = Vector((math.cos(a), 0, -math.sin(a)))
            top, mid, low = [], [], []
            for i in range(n + 1):
                u = -1 + 2 * i / n
                c = abs(u) ** 2.4
                top.append(f * r0 + s * r0 * u + Vector((0, y + h, 0)))
                mid.append(f * (r0 + (r1 - r0) * .55) + s * (r0 + (r1 - r0) * .55) * u + Vector((0, y + h * .36 + lift * c * .35, 0)))
                low.append(f * r1 + s * r1 * u + Vector((0, y + lift * c, 0)))
            for A, B in ((top, mid), (mid, low)):
                for i in range(n):
                    q = [A[i], B[i], B[i + 1], A[i + 1]]
                    k = "leaf_l" if (i + (A is mid)) % 2 else "lime_l"
                    k = "leaf_l" if k == "leaf_l" else "leaf"
                    p.add(q, [[0, 1, 2, 3]], k)
                    p.add([v - Vector((0, .09, 0)) for v in q], [[3, 2, 1, 0]], "leaf_d")
            # The white rim, and a scalloped edge hung under it.
            p.tube("white", [v + Vector((0, -.03, 0)) for v in low], .075, 6, 1)
            p.tube("white", [top[0], mid[0], low[0]], .06, 6, 2)
            for i in range(n):
                m = (low[i] + low[i + 1]) / 2
                p.ball("white", (.20 if side % 2 == 0 else .07, .17, .07 if side % 2 == 0 else .20), m + Vector((0, -.12, 0)), seg=8, rings=5)
            # A heart in the middle of each side.
            hx = f * (r1 - .02) + Vector((0, y - .22, 0))
            v_heart(p, "red", .30, hx, a)
        return
    roof(3.05, 1.35, 2.85, 1.15, .62, "leaf")
    roof(4.75, .62, 1.75, .80, .46, "leaf")
    p.box("leaf", (1.2, .10, 1.2), (0, 5.55, 0), bevel=.04)
    p.tube("white", [(0, 5.5, 0), (0, 6.05, 0)], .05, 7, 1)
    v_heart(p, "red", .30, Vector((0, 6.35, 0)), 0)
    c = Part("Cloth", sharp=30)
    v_check(c, 2.5, 2.1, 7, 6, wavy=.02, seed=9)
    c.box("straw", (.5, .28, .36), (-.72, .17, -.55), (0, 20, 0), .05, 1.1)
    c.disc("white", .20, .025, (.05, .04, -.62), seg=14, r2=.24)
    c.box("crust", (.22, .10, .18), (.05, .11, -.62), (0, 30, 0), .04)
    h = Part("Hit")
    for x, z in legs:
        for k in range(6):
            a, b = math.tau * k / 6, math.tau * (k + 1) / 6
            h.add([(x + math.sin(a) * .26, -.4, z + math.cos(a) * .26), (x + math.sin(b) * .26, -.4, z + math.cos(b) * .26), (x + math.sin(b) * .26, 3.1, z + math.cos(b) * .26), (x + math.sin(a) * .26, 3.1, z + math.cos(a) * .26)], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
    return [p, c, h]


def v_heart(p, key, r, at, yaw):
    o = []
    for i in range(20):
        a = math.tau * i / 20
        o.append((.80 * math.sin(a) ** 3, .65 * math.cos(a) - .25 * math.cos(2 * a) - .10 * math.cos(3 * a) - .04 * math.cos(4 * a)))
    p.plate(key, o, .10 / 1.0, M=Matrix.Translation(at) @ Euler((0, yaw, 0)).to_matrix().to_4x4() @ Matrix.Diagonal((r / .8, r / .8, 1, 1)), bevel=.03)


@model("vp_cup")
def _():
    """One of the two glasses, .34 high; Drink is what is in it."""
    g = Part("Glass", sharp=60)
    g.lathe("glass", [(.10, 0), (.10, .015), (.025, .035), (.025, .07), (.09, .10), (.13, .18), (.145, .34), (.13, .34), (.115, .19), (0, .11)], 14)
    d = Part("Drink", sharp=60)
    d.lathe("neon_pink", [(0, .115), (.08, .13), (.112, .19), (.12, .27), (0, .27)], 14)
    v_heart(d, "pink", .045, Vector((.02, .33, 0)), .4)
    return [g, d]


@model("vp_hearttree")
def _():
    """A young apple tree somebody cut to a heart, 5.2 high. ("Could you tell us what that tree is, pretty please?")"""
    t = Part("Trunk", sharp=50)
    t.tube("mahog", [(0, -.5, 0), (.04, .6, 0), (-.05, 1.5, .02), (0, 2.6, 0)], [.34, .22, .19, .14], 9, 3)
    for k in range(5):
        a = math.tau * k / 5
        t.tube("mahog", [(math.sin(a) * .12, .28, math.cos(a) * .12), (math.sin(a) * .45, .06, math.cos(a) * .45), (math.sin(a) * .8, -.12, math.cos(a) * .8)], [.13, .09, .02], 6, 2)
    c = Part("Crown", sharp=24)
    o = []
    for i in range(22):
        a = math.tau * i / 22
        o.append((1.95 * math.sin(a) ** 3 * 1.02, 3.65 + 1.55 * (math.cos(a) - .385 * math.cos(2 * a) - .154 * math.cos(3 * a) - .06 * math.cos(4 * a))))
    n = len(o)
    cen = Vector((0, 3.55, 0))
    vs, fs, ks = [], [], []
    for z, s in ((-.95, .45), (-.72, .80), (0, 1.0), (.72, .80), (.95, .45)):
        for x, y in o:
            vs.append((cen.x + (x - cen.x) * s, cen.y + (y - cen.y) * s, z))
    for j in range(4):
        for i in range(n):
            m = (i + 1) % n
            fs.append([j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i])
            ks.append("leaf_l" if (o[i][1] > 3.6) else "leaf")
    fs.append([i for i in range(n)])
    ks.append("leaf")
    fs.append([4 * n + i for i in range(n)][::-1])
    ks.append("leaf_l")
    c.add(vs, [f[::-1] for f in fs[:-2]] + fs[-2:], ks)
    rng = random.Random(4)
    for k in range(14):
        x, y = rng.uniform(-1.2, 1.2), rng.uniform(2.9, 4.6)
        s = 1 if k % 2 else -1
        c.ball("red", (.13, .13, .13), (x, y, s * (.95 - .22 * abs(x))), seg=8, rings=6)
    return [t, c]


@model("vp_dear")
def _():
    """What you will love: a round gray stone, .8 high, with no idea."""
    p = Part("Stone", sharp=50)
    p.rock("stone", (.50, .46, .44), (0, .36, 0), seed=11)
    for a, y in ((.5, .30), (2.2, .44), (4.0, .26)):
        p.tube("stone_d", [(math.sin(a) * .45, y, math.cos(a) * .41), (math.sin(a + .15) * .46, y + .09, math.cos(a + .15) * .42), (math.sin(a + .3) * .45, y + .06, math.cos(a + .3) * .41)], .014, 4, 2)
    return [p]


# --- what is left of winter ----------------------------------------------------------------------------------------

def v_drift(p, rng, w, d, h, at=(0, 0, 0), yaw=0.0, n=20):
    """A bank of snow: a soft long heap, blue in its folds."""
    M = xf(at, (0, yaw, 0))
    rows = 7
    vs, fs, ks = [], [], []
    ph = [rng.uniform(0, 6) for _ in range(4)]
    for j in range(rows + 1):
        t = j / rows
        r = math.cos(t * math.pi / 2) ** .62
        y = math.sin(t * math.pi / 2)
        for i in range(n):
            a = math.tau * i / n
            k = 1 + .09 * math.sin(3 * a + ph[0]) + .06 * math.sin(5 * a + ph[1])
            x, z = math.sin(a) * w / 2 * r * k, math.cos(a) * d / 2 * r * k
            hh = h * (1 + .16 * math.sin(x * 2.2 + ph[2]) + .10 * math.sin(z * 3 + ph[3]))
            vs.append((x, y * hh - .10 * (1 - t), z))
    for j in range(rows):
        for i in range(n):
            m = (i + 1) % n
            fs.append([j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i])
            ks.append("water_ll" if j == 0 else "white")
    p.add(vs, fs, ks, M)
    for k in range(3):
        a = rng.uniform(0, 6.28)
        r = rng.uniform(.3, .6)
        c = Vector((math.sin(a) * w / 2 * r, h * math.sqrt(max(.05, 1 - r * r * 1.02)) * 1.0 + .01, math.cos(a) * d / 2 * r))
        p.tube("water_ll", [M @ (c + Vector((-.45, -.05, 0))), M @ (c + Vector((-.15, .02, .06))), M @ (c + Vector((.2, .0, .02))), M @ (c + Vector((.5, -.07, -.04)))], [.01, .035, .03, .006], 5, 2)


for _k, _w, _d, _h, _s in (("a", 7.0, 3.0, 1.35, 3), ("b", 5.2, 2.6, .95, 8), ("c", 3.0, 2.2, .7, 15)):
    def _f(w=_w, d=_d, h=_h, s=_s):
        p = Part("Snow", sharp=60)
        v_drift(p, random.Random(s), w, d, h)
        return [p]
    BUILDERS["vp_drift_" + _k] = _f


@model("vp_snowtree")
def _():
    """A tree nopony has got to yet, 4.6 high: a dark red trunk, a round teal crown, and a load of snow on it, blue underneath."""
    p = Part("Tree", sharp=60)
    p.tube("maroon_d", [(0, -.8, 0), (.04, .6, 0), (-.05, 1.5, .03), (.02, 2.6, 0)], [.34, .22, .18, .16], 9, 3)
    for a in (.4, 2.5, 4.6):
        p.tube("maroon_d", [(0, .3, 0), (math.sin(a) * .34, .05, math.cos(a) * .34), (math.sin(a) * .7, -.3, math.cos(a) * .7)], [.13, .10, .03], 6, 2)
        p.tube("maroon_d", [(0, 1.4, 0), (math.sin(a) * .5, 1.95, math.cos(a) * .5), (math.sin(a) * .9, 2.4, math.cos(a) * .9)], [.10, .08, .04], 6, 2)
    p.puffs("teal_d", [((0, 2.75, 0), (1.35, .75, 1.30)), ((-.85, 2.55, .25), (.70, .50, .70)), ((.80, 2.50, -.30), (.75, .50, .70))], 16, 9)
    p.puffs("water_l", [((0, 3.02, 0), (1.42, .72, 1.38)), ((-.90, 2.82, .30), (.76, .46, .76)), ((.88, 2.78, -.30), (.80, .46, .76)), ((.15, 2.80, .95), (.74, .42, .60))], 16, 9)
    p.puffs("white", [((0, 3.36, -.02), (1.30, .82, 1.26)), ((-.92, 3.02, .28), (.72, .46, .72)), ((.92, 2.98, -.30), (.76, .46, .72)), ((.18, 2.98, .95), (.70, .42, .56)), ((-.25, 3.92, .05), (.72, .46, .70))], 18, 10)
    h = Part("Hit")
    for k in range(6):
        a, b = math.tau * k / 6, math.tau * (k + 1) / 6
        h.add([(math.sin(a) * .26, -.4, math.cos(a) * .26), (math.sin(b) * .26, -.4, math.cos(b) * .26), (math.sin(b) * .26, 2.4, math.cos(b) * .26), (math.sin(a) * .26, 2.4, math.cos(a) * .26)], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
    return [p, h]


@model("vp_nests")
def _():
    """Rarity's bench ("Making nests, properly"): six nests in a heap, ribbon woven in, twigs for the next, and the one of
    Twilight's that ought to be condemned. 2.1 wide, 1.75 high."""
    p = Part("Bench", sharp=40)
    rng = random.Random(4)
    p.box("wood", (2.1, .10, .86), (0, .78, 0), bevel=.03)
    for x in (-.9, .9):
        for z in (-.3, .3):
            p.beam("wood_d", (x, -.3, z), (x, .76, z), .11)
    p.beam("wood_d", (-.9, .30, 0), (.9, .30, 0), .08)
    p.puffs("white", [((.78, .84, -.24), (.30, .07, .20)), ((-.96, .84, .22), (.16, .06, .22))], 10, 6)

    def nest(x, y, z, r, seed):
        q = Part("t")
        q.lathe("straw", [(0, .0), (.62, .02), (.86, .22), (1.0, .56), (.94, .62), (.80, .50), (.66, .26), (0, .16)], 16)
        for k in range(3):
            q.tube("wood_l", [(math.sin(a) * (.80 + .10 * k), .16 + .15 * k + .03 * math.sin(a * 3 + k), math.cos(a) * (.80 + .10 * k)) for a in [math.tau * i / 14 for i in range(15)]], .035, 5, 1)
        for k in range(7):
            a = math.tau * k / 7 + seed
            u = .20 + .13 * (k % 3)
            rr = .86 + .14 * u
            q.tube(["teal", "pink", "gold_l", "red"][(k + seed) % 4], [(math.sin(a + t) * (rr + .06), u + .1, math.cos(a + t) * (rr + .06)) for t in (0, .13, .26)], .05, 5, 1)
        v_merge(p, q, xf((x, y, z), (0, seed * 40, 0), r))
    for i, x in enumerate((-.62, -.10, .42)):
        nest(x, .83, -.05, .28, i)
    for i, x in enumerate((-.36, .16)):
        nest(x, 1.00, -.05, .28, i + 3)
    nest(-.10, 1.17, -.05, .28, 6)
    for k in range(9):
        a = rng.uniform(-.7, .7)
        c = Vector((.80 + rng.uniform(-.12, .12), .85 + .012 * k, .16 + rng.uniform(-.14, .14)))
        d = Vector((math.cos(a), 0, math.sin(a))) * .20
        p.tube("wood_dd", [c - d, c + Vector((0, .02, 0)), c + d], .016, 5, 1)
    # (Hers: on the snow, on its side, with half of it still sticks.)
    q = Part("t")
    q.lathe("straw_d", [(0, 0), (.5, .02), (.8, .2), (.7, .4), (.5, .2), (0, .14)], 9)
    for k in range(14):
        a = rng.uniform(0, 6.28)
        q.tube("wood_dd", [(math.sin(a) * .5, .1, math.cos(a) * .5), (math.sin(a) * rng.uniform(1.0, 1.5), rng.uniform(.1, .7), math.cos(a) * rng.uniform(1.0, 1.5))], .03, 4, 1)
    v_merge(p, q, xf((-.55, .12, .78), (62, 20, 0), .30))
    h = Part("Hit")
    v = [(x, y, z) for x in (-1.05, 1.05) for y in (-.3, 1.4) for z in (-.43, .43)]
    h.add(v, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], "wood")
    return [p, h]


@model("vp_plow")
def _():
    """The snowplow: green blade and roof, green wheels with yellow spokes, a yellow axle and bar. 3.4 long, blade to +z."""
    p = Part("Plow", sharp=40)
    rows = []
    for i in range(7):
        t = i / 6
        a = -.9 + 1.75 * t
        rows.append((1.30 + .45 * (1 - math.cos(a)), .12 + 1.02 * t))
    for i in range(6):
        for s in (-1, 1):
            z0, y0 = rows[i]
            z1, y1 = rows[i + 1]
            q = [(0, y0, z0 + .35), (s * 1.35, y0, z0 - .25), (s * 1.42, y1, z1 - .25), (0, y1, z1 + .35)]
            q = q if s > 0 else q[::-1]
            p.add(q, [[0, 1, 2, 3]], "leaf_l" if i in (2, 3) else "leaf")
            p.add([(x, y, z - .09) for x, y, z in q], [[3, 2, 1, 0]], "leaf_d")
    p.tube("leaf_d", [(-1.35, .12, 1.08), (0, .12, 1.70), (1.35, .12, 1.08)], .06, 6, 1)
    for s in (-1, 1):
        q = Part("t")
        cart_wheel(q, (0, 0, 0), .78, .16, "leaf", "gold", 10)
        for k in range(10):
            a = math.tau * k / 10
            q.beam("gold", (0, math.sin(a) * .1, math.cos(a) * .1), (0, math.sin(a) * .66, math.cos(a) * .66), .07, .07, .01)
        p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((s * .98, .78, -.72)))
        p.beam("iron_d", (s * .60, .8, -.70), (s * .72, 2.35, -.95), .09)
        p.beam("iron_d", (s * .60, .8, .10), (s * .72, 2.30, .35), .09)
        p.beam("gold", (s * .55, .80, -.85), (s * .55, .74, 1.45), .12)
    p.tube("gold", [(-1.0, .78, -.72), (1.0, .78, -.72)], .09, 9, 1)
    p.lathe("gold", [(.0, -.55), (.17, -.55), (.19, -.45), (.19, .45), (.17, .55), (0, .55)], 14, M=xf((0, .80, 1.05), (0, 0, 90)))
    p.box("wood", (1.0, .10, .62), (0, 1.0, -.45), bevel=.03)
    pts = [(-.95, 2.36, 0), (-.5, 2.56, 0), (0, 2.62, 0), (.5, 2.56, 0), (.95, 2.36, 0)]
    for (x0, y0, _), (x1, y1, _) in zip(pts, pts[1:]):
        for up, k in ((.0, "leaf"), (-.07, "leaf_d")):
            q = [(x0, y0 + up, -1.15), (x0, y0 + up, .60), (x1, y1 + up, .60), (x1, y1 + up, -1.15)]
            p.add(q, [[0, 1, 2, 3]] if up == 0 else [[3, 2, 1, 0]], k)
    for z in (-1.15, .60):
        p.tube("leaf_l", [(x, y - .03, z) for x, y, _ in pts], .055, 6, 1)
    # Snow it was left out in.
    p.puffs("white", [((-.35, 2.62, -.4), (.55, .16, .55)), ((.40, 2.62, -.1), (.50, .14, .50)), ((-.5, 1.10, 1.45), (.45, .16, .22)), ((.55, 1.06, 1.42), (.40, .13, .2))], 12, 6)
    h = Part("Hit")
    def bx(x0, x1, y0, y1, z0, z1):
        v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
        h.add(v, [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]], "wood")
    bx(-1.1, 1.1, -.4, 1.5, -1.5, .3)
    bx(-1.35, 1.35, -.4, 1.15, .3, 1.75)
    return [p, h]


@model("vp_flag")
def _():
    """The plow team's flag: a blue pole, 3.6 high; Cloth is yellow with a red apple, and turns on the pole."""
    p = Part("Pole")
    p.tube("steel", [(0, -.6, 0), (.02, 1.6, 0), (0, 3.6, 0)], (.05, .035), 8, 2)
    p.ball("gold", .07, (0, 3.64, 0), seg=8, rings=6)
    c = Part("Cloth", (0, 3.1, 0), sharp=50)
    n = 8
    top = [(.03 + 1.55 * i / n, 3.52 - .20 * i / n + .04 * math.sin(i * 1.1), .10 * math.sin(i * .9)) for i in range(n + 1)]
    low = [(.03 + 1.55 * i / n, 2.72 + .22 * i / n + .04 * math.sin(i * 1.1), .10 * math.sin(i * .9)) for i in range(n + 1)]
    for i in range(n):
        q = [low[i], low[i + 1], top[i + 1], top[i]]
        c.add(q, [[0, 1, 2, 3], [3, 2, 1, 0]], "gold")
    for s in (-1, 1):
        for dx in (-.10, .10):
            c.ball("red", (.15, .17, .03), (.62 + dx, 3.10, .10 * math.sin(3.2 * .9) + s * .035), seg=10, rings=6)
        c.tube("wood_dd", [(.62, 3.24, .03 + s * .04), (.66, 3.36, .03 + s * .04)], .02, 5, 1)
    return [p, c]


@model("vp_skates")
def _():
    """Four white skates for four hooves; one, .34 high, its blade down, the hoof's middle at the origin's height .1."""
    p = Part("Skate", sharp=44)
    p.lathe("white", [(.17, .06), (.19, .10), (.175, .28), (.185, .36), (.15, .36), (0, .34)], 12)
    p.box("white", (.26, .09, .44), (0, .075, .06), bevel=.04)
    p.box("steel", (.03, .07, .54), (0, .0, .06), bevel=.008)
    for k in range(3):
        p.tube("sky", [(-.10, .15 + .07 * k, .17), (0, .17 + .07 * k, .195), (.10, .15 + .07 * k, .17)], .014, 5, 2)
    return [p]


@model("vp_list")
def _():
    """Twilight's checklist on an easel, 1.7 high: nine ticks, and one box with nothing in it."""
    p = Part("Easel", sharp=34)
    for s in (-1, 1):
        p.beam("wood_d", (s * .56, -.4, .12), (s * .30, 1.8, 0), .09)
    p.beam("wood_d", (0, -.4, -.6), (0, 1.7, -.02), .09)
    M = xf((0, 1.10, .10), (-6, 0, 0))
    q = Part("t")
    q.box("wood", (1.24, 1.34, .06), bevel=.02)
    q.box("paper", (1.10, 1.20, .03), (0, 0, .04), bevel=.008)
    q.box("violet", (.62, .07, .012), (0, .50, .058), bevel=.004)
    for k in range(10):
        x, y = (-.42 if k < 5 else .10), .34 - .185 * (k % 5)
        q.box("violet_d", (.10, .10, .012), (x, y, .058), bevel=.003)
        q.box("paper", (.07, .07, .014), (x, y, .060), bevel=.002)
        q.box("paper_d", (.26 + .05 * (k % 3), .035, .010), (x + .23, y, .058), bevel=.003)
        if k != 9:
            q.tube("leaf_d", [(x - .035, y + .005, .072), (x - .008, y - .03, .072), (x + .055, y + .06, .072)], .012, 5, 1)
    v_merge(p, q, M)
    return [p]


# --- the running of the leaves -------------------------------------------------------------------------------------

@model("vp_start")
def _():
    """The start: two posts 7 apart, 4.2 high, a cream banner with leaves on it and a string of pennants above."""
    p = Part("Posts", sharp=40)
    for s in (-1, 1):
        p.tube("white", [(s * 3.5, -.5, 0), (s * 3.45, 2.0, 0), (s * 3.5, 4.2, 0)], (.13, .08), 9, 2)
        p.lathe("red", [(.135, .9), (.145, .95), (.14, 1.35), (.125, 1.4)], 9, (s * 3.475, 0, 0))
        p.ball("gold", .13, (s * 3.5, 4.28, 0), seg=10, rings=7)
    n = 14
    def sag(t, y, d):
        return y - d * math.sin(math.pi * t)
    for i in range(n):
        a, b = i / n, (i + 1) / n
        q = [(-3.4 + 6.8 * u, sag(u, y, d), .03 * math.sin(u * 14)) for u, y, d in ((a, 2.75, .34), (b, 2.75, .34), (b, 3.55, .30), (a, 3.55, .30))]
        p.add(q, [[0, 1, 2, 3], [3, 2, 1, 0]], "cream")
    p.tube("wood_d", [(-3.45 + 6.9 * i / n, sag(i / n, 3.57, .30), 0) for i in range(n + 1)], .025, 5, 1)
    p.tube("wood_d", [(-3.45 + 6.9 * i / n, sag(i / n, 2.74, .34), 0) for i in range(n + 1)], .025, 5, 1)
    rng = random.Random(6)
    for k in range(15):
        x = -3.0 + 6.0 * k / 14 + rng.uniform(-.1, .1)
        u = (x + 3.4) / 6.8
        y = sag(u, 3.15, .32) + rng.uniform(-.18, .18)
        for s in (-1, 1):
            q = Part("t")
            v_mapleleaf(q, ["orange", "red", "gold", "orange_d"][k % 4], .19)
            v_merge(p, q, xf((x, y, s * .05 + .03 * math.sin(u * 14)), (0, 0 if s > 0 else 180, rng.uniform(0, 360))))
    line = [(-3.5 + 7.0 * i / 16, sag(i / 16, 4.2, .42), 0) for i in range(17)]
    p.tube("wood_dd", line, .02, 5, 1)
    for i in range(16):
        a, b = Vector(line[i]), Vector(line[i + 1])
        m = (a + b) / 2
        q = [a.lerp(b, .12), a.lerp(b, .88), m + Vector((0, -.36, 0))]
        p.add(q, [[2, 1, 0], [0, 1, 2]], ["red", "leaf", "gold", "red", "white"][i % 5])
    h = Part("Hit")
    for s in (-1, 1):
        for k in range(6):
            a, b = math.tau * k / 6, math.tau * (k + 1) / 6
            h.add([(s * 3.48 + math.sin(a) * .14, -.5, math.cos(a) * .14), (s * 3.48 + math.sin(b) * .14, -.5, math.cos(b) * .14), (s * 3.48 + math.sin(b) * .14, 4, math.cos(b) * .14), (s * 3.48 + math.sin(a) * .14, 4, math.cos(a) * .14)], [[0, 1, 2, 3], [3, 2, 1, 0]], "wood")
    return [p, h]


def v_mapleleaf(p, key, r):
    o = [(0, -1.0), (.10, -.52), (.52, -.62), (.44, -.34), (.95, -.02), (.72, .08), (.80, .40), (.42, .26), (.30, .52), (.24, .46), (0, 1.0),
         (-.24, .46), (-.30, .52), (-.42, .26), (-.80, .40), (-.72, .08), (-.95, -.02), (-.44, -.34), (-.52, -.62), (-.10, -.52)]
    p.plate(key, o, .012, bevel=.004, scale=r)


@model("vp_leaf")
def _():
    """One fallen leaf, .22 across, lying flat (its face to +y), white: the game colors each one."""
    p = Part("Leaf", sharp=60)
    o = [(0, -1.0), (.12, -.5), (.6, -.5), (.95, 0), (.5, .3), (0, 1.0), (-.5, .3), (-.95, 0), (-.6, -.5), (-.12, -.5)]
    vs = [(x * .15, .05 * abs(x) * .5, -y * .15) for x, y in o] + [(0, 0, 0)]
    n = len(o)
    f = [[n, i, (i + 1) % n] for i in range(n)]
    p.add(vs, f + [q[::-1] for q in f], "tint")
    return [p]


@model("vp_numbers")
def _():
    """A red box of race numbers on a post, 1.25 high; Card is the one you take."""
    p = Part("Box", sharp=36)
    p.beam("wood_d", (0, -.5, 0), (0, .85, 0), .13)
    p.box("red", (.62, .34, .44), (0, .98, 0), bevel=.03)
    p.box("red_d", (.54, .06, .36), (0, 1.13, 0), bevel=.01)
    for k in range(4):
        p.box("paper", (.42, .34, .02), (0, 1.18, -.12 + .06 * k), (-10, 0, 0), .006)
    c = Part("Card", (0, 1.30, .10))
    c.box("paper", (.40, .34, .02), (0, 1.30, .10), (-10, 0, 0), .006)
    return [p, c]


@model("vp_board")
def _():
    """The board at the finish, 1.9 high, with a small roof; its lettering is put on in the game."""
    p = Part("Board", sharp=34)
    for s in (-1, 1):
        p.beam("wood_d", (s * .86, -.5, 0), (s * .84, 1.95, 0), .13)
        p.beam("wood_dd", (s * -.02, 2.22, 0), (s * 1.12, 1.90, 0), .10, .56)
    p.box("wood", (1.62, 1.12, .07), (0, 1.28, 0), bevel=.02)
    p.box("paper", (1.46, .98, .02), (0, 1.28, .045), bevel=.005)
    for x, y in ((-.68, 1.72), (.68, 1.72), (-.68, .84), (.68, .84)):
        p.ball("red", .03, (x, y, .065), seg=7, rings=5)
    return [p]


@model("vp_turnsign")
def _():
    """The arrow Rainbow Dash turned round: Board turns on (0, 1.25, 0)."""
    p = Part("Post", sharp=36)
    p.beam("mahog", (0, -.5, 0), (.02, 1.75, 0), .15)
    b = Part("Board", (0, 1.25, 0), sharp=36)
    b.box("wood", (1.25, .56, .08), (.05, 1.25, .12), (0, 0, 8), .03)
    b.plate("water_ll", [(-.42, -.10), (.12, -.10), (.12, -.21), (.50, 0), (.12, .21), (.12, .10), (-.42, .10)], .03, (.05, 1.25, .175), (0, 0, 8), .008)
    return [p, b]


# --- Tom, and her mailbox ------------------------------------------------------------------------------------------

def v_gem(p, key, light, dark, s=1.0):
    """Tom's cut: a tall egg of flats, a wide girdle, set down on one of them."""
    seg = 8
    rows = [(.62, 0), (1.12, .55), (1.22, 1.35), (.86, 2.10), (.30, 2.52)]
    vs, fs, ks = [], [], []
    rng = random.Random(3)
    for j, (r, y) in enumerate(rows):
        for i in range(seg):
            a = math.tau * (i + .5 * (j % 2)) / seg
            q = r * rng.uniform(.93, 1.05)
            vs.append((math.sin(a) * q * 1.10 * s + y * .10, (y + (rng.uniform(-.06, .06) if 0 < j < 4 else 0) + (.10 * math.sin(a) if j == 4 else 0)) * s, math.cos(a) * q * .95 * s))
    for j in range(len(rows) - 1):
        for i in range(seg):
            m = (i + 1) % seg
            a, b, c, d = j * seg + i, j * seg + m, (j + 1) * seg + i, (j + 1) * seg + m
            tri = ([a, b, c], [b, d, c]) if j % 2 == 0 else ([a, d, c], [a, b, d])
            for t in tri:
                n = (Vector(vs[t[1]]) - Vector(vs[t[0]])).cross(Vector(vs[t[2]]) - Vector(vs[t[0]])).normalized()
                k = light if n.y > .45 or n.x > .72 else (dark if n.y < -.05 or n.x < -.5 else key)
                fs.append(t)
                ks.append(k)
    fs.append([(len(rows) - 1) * seg + i for i in range(seg)])
    ks.append(light)
    fs.append([i for i in range(seg)][::-1])
    ks.append(dark)
    p.add(vs, fs, ks)


@model("vp_tom")
def _():
    """Tom. 2.5 high."""
    p = Part("Tom", sharp=5)
    v_gem(p, "cloud_g", "cloud_gl", "cloud_gd")
    p.rock("cloud_gd", (.5, .3, .4), (1.5, .08, .5), seed=4)
    p.rock("cloud_g", (.3, .2, .3), (-1.35, .06, .8), seed=9)
    return [p]


@model("vp_diamond")
def _():
    """Tom, as Rarity saw him."""
    p = Part("Tom", sharp=5)
    v_gem(p, "water_l", "white", "sky", 1.012)
    return [p]


@model("vp_tomsign")
def _():
    """A small easel card, 1.0 high, violet edge, lettered in the game."""
    p = Part("Card", sharp=34)
    p.beam("wood_d", (0, -.4, -.02), (0, .72, 0), .07)
    p.box("violet", (1.0, .56, .05), (0, .86, 0), (-8, 0, 0), .03)
    p.box("paper", (.90, .46, .03), (0, .862, .024), (-8, 0, 0), .01)
    for s in (-1, 1):
        p.ball("sky", (.05, .07, .03), (s * .50, 1.13, -.03), seg=6, rings=4)
    return [p]


@model("vp_mailbox")
def _():
    """Rainbow Dash's mailbox: a round-topped blue box on a brown post, a white cloud with a red, yellow and blue bolt for its flag. 1.7 high, its door to +z."""
    p = Part("Box", sharp=44)
    p.beam("mahog", (0, -.5, 0), (.03, 1.15, 0), .16)
    q = Part("t")
    o = [(-.24, 0), (.24, 0)] + [(.24 * math.cos(math.pi * i / 8), .30 + .24 * math.sin(math.pi * i / 8)) for i in range(9)]
    q.plate("sky", o, .72, bevel=.03)
    v_merge(p, q, xf((.02, 1.14, 0)))
    q = Part("t")
    q.plate("water_l", o, .04, bevel=.012, scale=.86)
    v_merge(p, q, xf((.02, 1.17, .37)))
    p.box("gold", (.10, .03, .04), (.02, 1.52, .41), bevel=.01)
    c = [(.02, 1.90, 0), (-.13, 1.86, 0), (.17, 1.86, 0), (.04, 1.99, 0)]
    p.tube("steel", [(.02, 1.62, 0), (.02, 1.86, 0)], .02, 6, 1)
    p.puffs("white", [(a, (.13, .10, .08)) for a in c], 10, 6)
    for k, col in enumerate(("red", "gold", "blue")):
        x = -.03 + .05 * k
        p.plate(col, [(x + .03, 1.84), (x - .01, 1.72), (x + .02, 1.72), (x - .03, 1.58), (x - .015, 1.575), (x + .055, 1.745), (x + .025, 1.745), (x + .07, 1.84)], .05, (0, 0, .02), bevel=.004)
    return [p]


@model("vp_tolet")
def _():
    """TO LET, on a stick, with their sun on it: lettered in the game. 1.5 high."""
    p = Part("Board", sharp=34)
    p.beam("wood_d", (0, -.4, 0), (0, 1.5, 0), .10)
    p.box("white", (.92, .62, .05), (0, 1.14, .05), bevel=.015)
    p.box("sun", (.92, .12, .055), (0, 1.42, .05), bevel=.012)
    p.disc("sun_d", .07, .02, (.34, .98, .075), (90, 0, 0), 12)
    return [p]


def v_finger(name, icon):
    @model(name)
    def _():
        """A finger post, 2.2 high, pointing along +x, a picture cut out on the board."""
        p = Part("Post", sharp=36)
        p.beam("wood_d", (0, -.5, 0), (0, 2.15, 0), .14)
        p.ball("wood_l", (.11, .08, .11), (0, 2.18, 0), seg=8, rings=5)
        p.plate("plank", [(-.28, -.24), (.92, -.24), (1.24, 0), (.92, .24), (-.28, .24)], .08, (0, 1.72, .10), (0, 0, rng_(name)), .02)
        q = Part("t")
        icon(q)
        for s in (1,):
            v_merge(p, q, xf((.42, 1.74, .155), (0, 0, rng_(name))))
        return [p]


def rng_(name):
    return {"vp_to_star": 4, "vp_to_leaf": -3, "vp_to_face": 3, "vp_to_cloud": -4, "vp_to_heart": 3, "vp_to_snow": -3}[name]


def _i_star(q):
    q.plate("gold", star_pts(.19, .085), .03, bevel=.006)


def _i_leaf(q):
    v_mapleleaf(q, "orange", .19)


def _i_face(q):
    q.box("brick", (.34, .30, .03), (0, .02, 0), bevel=.03)
    for s in (-1, 1):
        q.ball("black", (.05, .035, .02), (s * .08, .07, .02), (0, 0, s * -18), 7, 5)
    q.box("black", (.22, .09, .02), (0, -.07, .012), bevel=.01)
    for k in range(3):
        q.box("cream", (.045, .035, .02), (-.07 + .07 * k, -.045, .022), bevel=.005)


def _i_cloud(q):
    q.puffs("white", [((-.10, -.02, 0), (.11, .09, .03)), ((.02, .04, 0), (.13, .12, .035)), ((.14, -.02, 0), (.10, .08, .03))], 10, 6)
    for k, c in enumerate(("red", "gold", "sky")):
        q.box(c, (.03, .12, .02), (-.04 + .04 * k, -.15, 0), bevel=.004)


def _i_heart(q):
    v_heart(q, "red", .17, Vector((0, .01, 0)), 0)


def _i_snow(q):
    for k in range(3):
        q.box("white", (.38, .045, .025), (0, 0, 0), (0, 0, 60 * k), .008)
    for k in range(6):
        a = math.tau * k / 6 + math.pi / 6 * 0
        for s in (-1, 1):
            q.box("white", (.09, .03, .024), (math.cos(a) * .13 + math.cos(a + s * .9) * .035, math.sin(a) * .13 + math.sin(a + s * .9) * .035, 0), (0, 0, math.degrees(a + s * .9)), .005)


for _k, _i in (("star", _i_star), ("leaf", _i_leaf), ("face", _i_face), ("cloud", _i_cloud), ("heart", _i_heart), ("snow", _i_snow)):
    v_finger("vp_to_" + _k, _i)


@model("vp_stone")
def _():
    """A flat stone to step on, 1 across and .07 out of the grass: many of them make a way."""
    p = Part("Stone", sharp=40)
    rng = random.Random(1)
    o = [(math.cos(math.tau * i / 9) * .5 * rng.uniform(.85, 1.08), math.sin(math.tau * i / 9) * .42 * rng.uniform(.85, 1.08)) for i in range(9)]
    p.plate("lime_l", o, .16, (0, -.01, 0), (-90, 0, 0), .035)
    return [p]


def v_fall(name, seed, crown, light):
    """A tree of the Whitetail Wood: dark trunk, bare when its Crown is off. 6.6 high."""
    @model(name)
    def _():
        rng = random.Random(seed)
        t = Part("Trunk", sharp=50)
        t.tube("mahog_d", [(0, -.6, 0), (.10, .5, 0), (-.08, 1.6, .05), (.04, 2.8, 0), (0, 3.9, .05)], [.44, .30, .24, .20, .10], 10, 3)
        for k in range(5):
            a = math.tau * k / 5 + seed
            t.tube("mahog_d", [(math.sin(a) * .16, .40, math.cos(a) * .16), (math.sin(a) * .55, .08, math.cos(a) * .55), (math.sin(a) * 1.0, -.18, math.cos(a) * 1.0)], [.16, .11, .02], 6, 2)
        c = Part("Crown", sharp=60)
        blobs, blobs2 = [], []
        for k in range(7):
            a = math.tau * k / 7 * 2 + seed + rng.uniform(-.3, .3)
            y0 = 2.0 + .28 * k
            r = rng.uniform(1.3, 1.9) * (1 - .06 * k)
            e = Vector((math.sin(a) * r, y0 + rng.uniform(1.1, 1.7), math.cos(a) * r))
            t.tube("mahog_d", [(0, y0, 0), (e.x * .5, y0 + .45, e.z * .5), tuple(e)], [.12, .08, .02], 6, 2)
            f = e + Vector((e.x * .25, .55, -e.z * .1))
            t.tube("mahog_d", [tuple(e.lerp(Vector((0, y0, 0)), .4)), tuple(f)], [.05, .012], 5, 1)
            (blobs if k % 2 else blobs2).append((tuple(e + Vector((0, .15, 0))), (rng.uniform(1.0, 1.35), rng.uniform(.62, .85), rng.uniform(1.0, 1.3))))
        c.puffs(crown, blobs + [((0, 4.9, 0), (1.5, 1.1, 1.4))], 14, 8)
        c.puffs(light, blobs2 + [((.3, 5.7, .1), (1.0, .8, 1.0))], 14, 8)
        return [t, c]


for _k, _s, _a, _b in (("a", 1, "orange_d", "orange"), ("b", 2, "red_d", "red"), ("c", 5, "gold_d", "gold")):
    v_fall("vp_fall_" + _k, _s, _a, _b)


@model("vp_pool")
def _():
    """A pool of rainbow in a rim of cloud, 3 across, lying on her lawn; it moves in the game (Swirl turns)."""
    p = Part("Rim", sharp=60)
    p.puffs("white", [((math.sin(a) * 1.38, .02, math.cos(a) * 1.18), (.34, .17, .30)) for a in [math.tau * k / 14 for k in range(14)]], 11, 7)
    w = Part("Swirl", (0, .10, 0), sharp=30)
    keys = ["red", "orange", "gold", "leaf_l", "sky", "violet"]
    n = 36
    for j in range(6):
        r0, r1 = 1.28 * j / 6, 1.28 * (j + 1) / 6
        vs, fs = [], []
        for k in range(n):
            a = math.tau * k / n
            for r in (r0, r1):
                t = a + r * 1.5
                q = r * (1 + .10 * math.sin(3 * a))
                vs.append((math.sin(t) * q, .10, math.cos(t) * q * .88))
        for k in range(n):
            m = (k + 1) % n
            fs.append([2 * k, 2 * k + 1, 2 * m + 1, 2 * m])
        w.add(vs, fs, keys[5 - j])
    return [p, w]


def v_split(p):
    """A face drawn from both sides gets corners of its own for the second: Blender drops one of two on the same corners."""
    seen = set()
    for i, f in enumerate(p.f):
        k = tuple(sorted(f))
        if k in seen:
            n = len(p.v)
            p.v.extend(p.v[q].copy() for q in f)
            p.f[i] = list(range(n, n + len(f)))
        seen.add(k)
    return p


for _k in [k for k in BUILDERS if k.startswith("vp_")]:
    BUILDERS[_k] = (lambda fn=BUILDERS[_k]: [v_split(q) for q in fn()])


# --- Rambling Rock Ridge ("A Dog and Pony Show", S1E19, its gallery looked at 2026-12-30): leaning gray-green slabs that end in
# points, bare earth with holes in it, Spike's little red wagon; the dogs have gray fur and dark claws --------------------------

def v_crag(p, at, h, w, lean, turn, seed):
    """One slab of the ridge: a wedge that leans and ends in a point, its sunny side paler."""
    rng = random.Random(seed)
    M = xf(at, (0, turn, 0))
    rows = []
    for y, k in ((-.5, 1.0), (.0, 1.0), (.34, .86), (.68, .55), (.9, .24)):
        z = lean * max(0, y) ** 1.3 * h
        a, d = w * k * rng.uniform(.9, 1.1), w * .52 * k * rng.uniform(.85, 1.1)
        rows.append([(-a, y * h, z - d * .5), (-a * .35, y * h + .05 * h * rng.random(), z + d), (a * .55, y * h, z + d * .8), (a, y * h + .06 * h * rng.random(), z - d * .2), (a * .2, y * h, z - d)])
    v = [q for r in rows for q in r] + [(w * rng.uniform(-.15, .15), h, lean * h)]
    f, ks = [], []
    for j in range(len(rows) - 1):
        for i in range(5):
            m = (i + 1) % 5
            f.append([j * 5 + i, j * 5 + m, j * 5 + 5 + m, j * 5 + 5 + i])
            ks.append(["lime", "lime_l", "lime", "lime_d", "lime_d"][i])
    n = (len(rows) - 1) * 5
    for i in range(5):
        f.append([n + i, n + (i + 1) % 5, n + 5])
        ks.append(["lime", "lime_l", "lime", "lime_d", "lime_d"][i])
    p.add(v, f, ks, M)


@model("vp_ridge_a")
def _():
    """Three slabs, the tallest 4.6, leaning the one way; 5 across."""
    p = Part("Rock", sharp=22)
    v_crag(p, (0, 0, 0), 4.6, 1.35, .34, 8, 1)
    v_crag(p, (1.9, 0, .5), 2.9, 1.0, .38, 24, 2)
    v_crag(p, (-1.8, 0, .7), 2.1, .95, .30, -14, 3)
    p.rock("lime_l", (1.0, .6, .8), (.9, .1, 1.7), (0, 30, 0), 9, 12)
    return [p]


@model("vp_ridge_b")
def _():
    """Two slabs, 3.2 high; 3.6 across."""
    p = Part("Rock", sharp=22)
    v_crag(p, (.4, 0, 0), 3.2, 1.15, .40, -10, 12)
    v_crag(p, (-1.3, 0, .5), 1.8, .8, .34, 16, 13)
    p.rock("lime", (.7, .45, .6), (1.5, .08, 1.0), (0, 10, 0), 19, 12)
    return [p]


@model("vp_hole")
def _():
    """A dog's hole: earth thrown up round it, black in the middle; 1.9 across, .3 high."""
    p = Part("Hole", sharp=30)
    p.lathe("soil", [(.99, -.12), (.95, .06), (.78, .24), (.62, .27), (.50, .16), (.44, -.02)], 18, wave=.07, waves=5, keys=["soil", "soil_l", "soil_l", "soil", "soil_d"])
    p.disc("black", .56, .05, (0, 0, 0), seg=16, bevel=.01)
    rng = random.Random(6)
    for k in range(9):
        a = math.tau * k / 9 + rng.uniform(-.2, .2)
        r = rng.uniform(.75, 1.15)
        s = rng.uniform(.10, .22)
        p.rock(rng.choice(["soil_l", "soil", "lime"]), (s, s * .75, s), (math.sin(a) * r, .1 if r > 1 else .2, math.cos(a) * r), (0, k * 40, 0), 60 + k, 9)
    return [p]


@model("vp_molehill")
def _():
    """What runs along over somedog who digs: a hump of earth, 1.1 long toward +z, with clods riding on it."""
    p = Part("Hump", sharp=40)
    p.ball("soil", (.46, .30, .62), (0, 0, 0), seg=14, rings=8)
    rng = random.Random(3)
    for k in range(10):
        a = rng.uniform(0, math.tau)
        t = rng.uniform(.1, .9)
        s = rng.uniform(.10, .2)
        p.rock(["soil_l", "soil_d", "leaf_d"][k % 3], (s, s * .8, s), (math.sin(a) * .4 * t, .28 * math.sqrt(1 - t * t) + .02, math.cos(a) * .5 * t), (0, k * 50, 10), 80 + k, 8)
    return [p]


@model("vp_paw")
def _():
    """A diamond dog's arm out of a hole, 1.25 high, its palm to +z: gray fur, a leather cuff with a stud, four thick fingers and dark claws.
    Hand turns on the wrist (0, .72, 0)."""
    a = Part("Arm", sharp=60)
    a.tube("cloud_gd", [(0, -.3, 0), (.02, .25, .02), (0, .72, 0)], (.20, .17), 11, 3)
    a.tube("mahog", [(0, .44, .005), (0, .60, 0)], .20, 14, 1)
    for k in range(6):
        t = math.tau * k / 6
        a.ball("gold", .035, (math.sin(t) * .20, .52, math.cos(t) * .20), seg=8, rings=5)
    h = Part("Hand", (0, .72, 0), sharp=60)
    h.ball("cloud_gd", (.27, .24, .16), (0, .88, 0), seg=14, rings=9)
    h.ball("cloud_g", (.17, .14, .07), (0, .87, .12), seg=12, rings=7)
    for i, x in enumerate((-.19, -.065, .065, .19)):
        h.tube("cloud_gd", [(x, .98, 0), (x * 1.35, 1.14, .03), (x * 1.4, 1.21, .10)], (.078, .068), 8, 3)
        h.tube("black_l", [(x * 1.4, 1.20, .12), (x * 1.42, 1.25, .21), (x * 1.42, 1.21, .30)], (.045, .008), 7, 2)
    h.tube("cloud_gd", [(.2, .84, .04), (.34, .90, .10), (.34, .97, .18)], (.075, .06), 8, 3)
    h.tube("black_l", [(.34, .97, .18), (.33, .99, .28)], (.042, .008), 7, 1)
    return [a, h]


@model("vp_wagon")
def _():
    """The little red wagon, 1.5 long along z, its load; and what it has had put on in front since: two shafts and a collar, a pony's size."""
    p = Part("Wagon", sharp=36)
    p.box("red_d", (.94, .07, 1.44), (0, .40, 0), (0, 0, 0), .02)
    for s in (-1, 1):
        p.box("red", (.06, .32, 1.5), (s * .47, .56, 0), (0, 0, s * -5), .025)
        p.box("red", (.96, .32, .06), (0, .56, s * .74), (s * 5, 0, 0), .025)
        for z in (-.46, .46):
            M = xf((s * .56, .24, z), (0, 0, 90))
            p.lathe("rubber", [(.17, -.05), (.24, -.045), (.25, 0), (.24, .045), (.17, .05)], 18, M=M)
            p.lathe("cream", [(0, -.035), (.17, -.04), (.17, .04), (.05, .05), (0, .06)], 14, M=M)
        p.tube("wood_d", [(s * .40, .44, .74), (s * .46, .62, 1.5), (s * .42, .74, 2.25)], (.04, .032), 8, 3)
    p.ring("mahog", .33, .065, (0, .80, 2.05), (84, 0, 0), 18, 8, 1.15)
    p.tube("gold_d", [(-.1, 1.17, 2.02), (0, 1.22, 2.02), (.1, 1.17, 2.02)], .025, 6, 2)
    for s in (-1, 1):
        p.tube("mahog_d", [(s * .32, .8, 2.05), (s * .42, .74, 2.2)], .02, 5, 1)
    rng = random.Random(21)
    for k in range(17):
        a = k * 2.4
        r = .34 * math.sqrt((k + .5) / 17)
        key = ["red", "sky", "leaf_l", "violet_l", "gold", "pink", "teal"][k % 7]
        s = rng.uniform(.8, 1.25)
        M = xf((math.sin(a) * r, .60 + .20 * (1 - r / .34), math.cos(a) * r * 1.7), (rng.uniform(-50, 50), k * 50, rng.uniform(-40, 40)))
        p.lathe(key, [(0, -.13 * s), (.105 * s, .0), (.075 * s, .06 * s), (0, .065 * s)], 6, M=M)
    return [p]


@model("vp_notice")
def _():
    """A crooked board on a stick, 1.25 high, its words on +z (written in the game): (0, .93, .045), .82 by .5."""
    p = Part("Board", sharp=36)
    p.tube("wood_dd", [(0, -.3, 0), (.02, .5, 0), (-.01, 1.24, 0)], (.05, .04), 7, 2)
    p.plate("plank", [(-.45, -.25), (.43, -.28), (.46, .22), (.10, .27), (-.43, .23)], .05, (0, .93, .02), (0, 0, 3), .02)
    # (At the board's very edges: at .13 they sat on the letters.)
    for s in (-1, 1):
        p.ball("iron_d", .015, (s * .012, .93 + s * .215, .048), seg=6, rings=4)
    return [p]


# --- the frogs on their way to Froggy Bottom Bogg ("Feeling Pinkie Keen", S1E15, its gallery looked at 2026-12-30) -------------

@model("vp_frogcart")
def _():
    """Fluttershy's cart for frogs, 2.2 long along z, its bed .62 up and open: planks, two wheels, a green lining, a puddle in it."""
    p = Part("Cart", sharp=36)
    p.box("wood_d", (1.30, .09, 2.1), (0, .56, 0), (0, 0, 0), .02)
    for s in (-1, 1):
        for k in range(2):
            p.box(["wood", "wood_l"][k], (.06, .17, 2.14), (s * (.66 + .03 * k), .70 + .18 * k, 0), (0, 0, s * -7), .02)
            p.box(["wood_l", "wood"][k], (1.30, .17, .06), (0, .70 + .18 * k, s * 1.05), (s * 7, 0, 0), .02)
        for z in (-1.02, 1.02):
            p.beam("wood_dd", (s * .66, .5, z), (s * .72, 1.04, z * 1.02), .08)
        M = xf((s * .80, .44, -.1), (0, 0, 90))
        p.lathe("wood_dd", [(.37, -.05), (.45, -.05), (.46, 0), (.45, .05), (.37, .05), (.37, -.05)], 22, M=M)
        for k in range(6):
            a = math.tau * k / 6
            p.beam("wood", (s * .80, .44, -.1), (s * .80, .44 + math.sin(a) * .39, -.1 + math.cos(a) * .39), .05)
        p.lathe("iron", [(0, -.09), (.09, -.08), (.09, .08), (0, .09)], 10, M=M)
        p.tube("wood_d", [(s * .42, .56, 1.0), (s * .44, .60, 1.8), (s * .38, .70, 2.5)], (.045, .035), 8, 3)
    p.tube("wood", [(-.38, .70, 2.5), (.38, .70, 2.5)], .035, 8, 1)
    p.tube("wood_dd", [(0, .5, 1.5), (0, -.02, 1.55)], .04, 7, 1)
    p.box("leaf_d", (1.22, .03, 2.0), (0, .62, 0), (0, 0, 0), .01)
    p.disc("water", .44, .025, (.08, .63, -.2), seg=16, bevel=.01)
    p.disc("leaf_l", .16, .02, (.2, .655, -.34), seg=10, bevel=.006)
    # Her mark on the tailboard: three butterflies.
    for x, y, r in ((-.18, .80, 14), (.18, .82, -12), (0, .68, 0)):
        for s in (-1, 1):
            p.plate("pink", [(0, 0), (s * .10, .07), (s * .115, .01), (s * .05, -.02), (s * .075, -.08), (s * .02, -.07)][::s], .012, (x, y, -1.115), (-7, 180, r), .003)
        p.tube("teal", [(x, y - .06, -1.125), (x, y + .06, -1.135)], .011, 5, 1)
    return [p]
