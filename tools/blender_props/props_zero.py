"""Two days of the show's own (game/world/want_it.gd, "Lesson Zero"; game/world/see_saw.gd, "Applebuck Season"), from the
wiki's pictures. Run by build_game_props.py, in its namespace. Only colors the palette has already."""


@model("lz_frazzle")
def _():
    """What became of Twilight's mane: spikes and corkscrews that have come out of it. The crown of her head at the
    origin (her front is -z), her mane under it."""
    p = Part("Frazzle", sharp=70)
    def lock(key, a, b, c, r=.045):
        p.tube(key, [a, tuple((Vector(a) + Vector(b)) / 2 + Vector((0, .02, .02))), b, c], [r, r * .95, r * .6, .004], 6, 3, .7)
    def curl(key, at, way, n=1.4, r=.05, w=.011):
        A, d = Vector(at), Vector(way).normalized()
        s = d.cross(Vector((0, 0, 1)))
        s = s.normalized() if s.length > .1 else Vector((1, 0, 0))
        q, pts = d.cross(s), []
        L = Vector(way).length
        for k in range(13):
            u = k / 12
            t, g = u * n * math.tau, r * (.25 + .75 * u)
            pts.append(tuple(A + d * L * u + s * math.sin(t) * g + q * (1 - math.cos(t)) * g))
        p.tube(key, pts, [w] * 11 + [w * .8, .003], 5, 2)
    # Up off the crown, each its own way.
    lock("night_d", (.02, -.06, .02), (.07, .17, .02), (.19, .25, -.03), .055)
    lock("night_d", (-.05, -.07, .05), (-.11, .13, .07), (-.24, .19, .03), .05)
    lock("grape", (-.01, -.07, .0), (-.03, .15, -.05), (.02, .29, -.12), .038)
    lock("night_d", (.08, -.09, .12), (.17, .08, .17), (.31, .1, .14), .05)
    lock("pink_d", (.045, -.07, -.02), (.12, .1, -.06), (.2, .11, -.15), .032)
    lock("night_d", (-.08, -.12, .18), (-.17, .03, .27), (-.3, .07, .3), .05)
    lock("night_d", (.0, -.08, .22), (.03, .09, .34), (-.03, .15, .47), .05)
    # Over the brow.
    lock("night_d", (-.09, -.1, -.13), (-.15, .0, -.27), (-.25, -.03, -.33), .036)
    lock("night_d", (.1, -.1, -.12), (.17, -.01, -.24), (.26, .02, -.27), .036)
    # Out of the back of it, down her neck.
    lock("night_d", (.04, -.36, .3), (.14, -.31, .43), (.24, -.23, .47), .05)
    lock("night_d", (-.04, -.55, .36), (-.14, -.52, .49), (-.25, -.45, .53), .05)
    lock("grape", (.03, -.7, .38), (.12, -.69, .5), (.2, -.75, .58), .035)
    # And the corkscrews.
    curl("night_d", (.15, .02, .04), (.16, .16, .03))
    curl("night_d", (-.13, .0, .02), (-.17, .12, -.05), 1.6)
    curl("pink_d", (-.02, .1, .02), (-.08, .2, .06), 1.3, .04)
    curl("night_d", (.05, -.02, .3), (.13, .12, .16), 1.5)
    curl("night_d", (-.05, -.42, .4), (-.16, .06, .16), 1.5)
    return [p]


@model("lz_nest")
def _():
    """A bird's nest, the bird still in it. Her crown at the origin, front -z."""
    p = Part("Nest", sharp=60)
    rnd = random.Random(4)
    for k in range(4):
        p.ring(["straw_d", "wood", "straw", "straw_d"][k], .2 + .025 * k, .042, (0, .03 + .035 * k, 0), (rnd.uniform(-6, 6), 0, rnd.uniform(-6, 6)), 16, 6)
    p.disc("wood_d", .2, .05, (0, .0, 0), seg=14)
    for k in range(16):
        a = math.tau * k / 16 + rnd.uniform(-.2, .2)
        y = .04 + .11 * rnd.random()
        c = Vector((math.sin(a) * .25, y, math.cos(a) * .25))
        t = Vector((math.cos(a), rnd.uniform(-.4, .5), -math.sin(a))) * rnd.uniform(.08, .13)
        p.tube(["straw", "wood", "straw_d"][k % 3], [tuple(c - t), tuple(c + t)], .009, 4, 1)
    b = Part("Bird", pivot=(0, .16, 0), sharp=70)
    b.ball("orange", (.115, .1, .15), (0, .2, .02), seg=16, rings=10)
    b.ball("orange", (.08, .08, .08), (0, .31, -.09), seg=14, rings=9)
    b.ball("carrot", (.07, .055, .06), (0, .19, -.07), seg=12, rings=7)
    b.lathe("gold", [(.024, 0), (.016, .03), (0, .06)], 8, M=aim((0, .305, -.155), (0, .295, -.23)))
    b.tube("orange_d", [(0, .22, .14), (0, .27, .24), (0, .33, .3)], [.05, .045, .02], 7, 2, .4)
    for s in (-1, 1):
        b.ball("black", (.013, .018, .01), (s * .045, .33, -.152), seg=8, rings=5)
        b.ball("orange_d", (.03, .06, .1), (s * .105, .21, .03), (12, 0, s * -10), 10, 6)
    return [p, b]


@model("lz_ball")
def _():
    """The fillies' beach ball, .4 in the round: pink, gold, white. Origin at its middle."""
    p = Part("Ball", sharp=80)
    n, m = 24, 14
    cols = ["pink_d", "gold", "violet_l", "pink_d", "gold", "violet_l"]
    V = lambda i, j: tuple(.4 * c for c in (math.sin(math.pi * j / m) * math.sin(math.tau * i / n), math.cos(math.pi * j / m), math.sin(math.pi * j / m) * math.cos(math.tau * i / n)))
    for k in range(6):
        for i in range(4 * k, 4 * k + 4):
            for j in range(m):
                q = [V(i, j), V(i, j + 1), V(i + 1, j + 1), V(i + 1, j)]
                if j == 0:
                    q = q[:3]
                elif j == m - 1:
                    q = [q[0], q[1], q[3]]
                p.add(q, [list(range(len(q)))], cols[k])
    for y in (-1, 1):
        p.ball("white", (.07, .02, .07), (0, y * .392, 0), seg=12, rings=5)
    return [p]


# --- the see-saw --------------------------------------------------------------------------------------------

@model("ab_tower")
def _():
    """A tower to jump off, 5.6 to its boards, 2.3 by 2.3; brown timber, crossed all the way up. She goes off its +z side."""
    p = Part("Tower", sharp=35)
    H, B, T = 5.6, 1.15, .82
    at = lambda s, t, u: Vector((s * (B + (T - B) * u), H * u, t * (B + (T - B) * u)))
    for s in (-1, 1):
        for t in (-1, 1):
            p.beam("wood_d", at(s, t, -.01), at(s, t, 1), .2)
    n = 5
    for k in range(n):
        a, b = k / n, (k + 1) / n
        for (s0, t0), (s1, t1) in (((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1))):
            p.beam("wood_dd", at(s0, t0, a), at(s1, t1, b), .1, .07)
            p.beam("wood_d", at(s1, t1, a), at(s0, t0, b), .1, .07)
            p.beam("wood_dd", at(s0, t0, b), at(s1, t1, b), .13)
    for k in range(7):
        z = -1.05 + .35 * k
        p.box(("wood", "wood_d")[k % 2], (2.5, .12, .33), (0, H + .06, z), bevel=.02)
    for s in (-1, 1):
        p.beam("wood_dd", (s * 1.0, H - .07, -1.2), (s * 1.0, H - .07, 1.2), .16)
    # The ladder up the back of it.
    for s in (-1, 1):
        p.beam("wood", (s * .3, 0, -1.5), (s * .3, H + .5, -1.02), .1)
    for k in range(13):
        y = .4 + .42 * k
        p.beam("wood_l", (-.32, y, -1.5 + .48 * y / 6.1), (.32, y, -1.5 + .48 * y / 6.1), .07)
    return [p]


@model("ab_saw")
def _():
    """A see-saw on a stump, on runners so it can be shoved: "Base", and "Plank" which turns about (0, 1.15, 0), 5.4 long
    along x: the big red X is its -x end, the other end is where you stand to be thrown."""
    b = Part("Base", sharp=40)
    b.lathe("wood_dd", [(.62, .12), (.5, .2), (.42, .5), (.46, .84), (.5, .88), (0, .88)], 16)
    b.lathe("wood_l", [(.47, .882), (.44, .9), (0, .9)], 16)
    for s in (-1, 1):
        b.beam("wood_d", (s * .02 - .02, .8, s * .3), (0, 1.32, s * .3), .2, .12)
        b.tube("wood_d", [(-1.35, .2, s * .45), (-1.15, .07, s * .45), (0, .06, s * .45), (1.15, .07, s * .45), (1.35, .2, s * .45)], .075, 7, 2)
    for x in (-.55, .55):
        b.beam("wood_dd", (x, .12, -.52), (x, .12, .52), .12)
    b.tube("iron_d", [(0, 1.15, -.42), (0, 1.15, .42)], .05, 8, 1)
    p = Part("Plank", pivot=(0, 1.15, 0), sharp=40)
    p.box("wood_d", (4.3, .13, .34), (0, 1.22, 0), bevel=.03)
    p.box("wood_dd", (.5, .1, .4), (0, 1.13, 0), bevel=.03)
    for s in (-1, 1):
        p.box("orange_d" if s > 0 else "straw", (1.25, .1, 1.25), (s * 2.3, 1.27, 0), bevel=.03)
        p.box("wood_dd", (.12, .09, 1.1), (s * 1.95, 1.18, 0), bevel=.02)
        p.box("wood_dd", (.12, .09, 1.1), (s * 2.65, 1.18, 0), bevel=.02)
    for r in (45, -45):
        p.box("red", (1.25, .025, .2), (-2.3, 1.327 + .002 * (r > 0), 0), (0, r, 0), .008)
    return [b, p]


@model("ab_hole")
def _():
    """Where the sun's eye was: a hole knocked in it, and cracks. Flat on its face, front +z, its middle at the origin."""
    p = Part("Hole", sharp=30)
    rnd = random.Random(11)
    n = 13
    R = [.2 + .11 * rnd.random() * (1 if k % 2 else .3) for k in range(n)]
    P = [(math.sin(math.tau * k / n) * R[k], math.cos(math.tau * k / n) * R[k]) for k in range(n)]
    p.plate("sun_d", [(x * 1.17, y * 1.17) for x, y in P], .05, (0, 0, 0), bevel=.012)
    p.plate("black", P, .05, (0, 0, .012), bevel=.004)
    for a in (.4, 1.5, 2.7, 3.9, 5.2):
        pts, r, b = [], .22, a
        for k in range(5):
            pts.append((math.sin(b) * r, math.cos(b) * r, .02))
            r += .07
            b += rnd.uniform(-.22, .22)
        p.tube("wood_dd", pts, [.016, .014, .011, .007, .002], 4, 1)
    return [p]


@model("ab_plaster")
def _():
    """Two strips of plaster, crossed, and a pad. Flat on the sun's face, front +z, its middle at the origin."""
    p = Part("Plaster", sharp=40)
    for r, z in ((38, .0), (-42, .022)):
        p.plate("crust_l", round_rect(1.02, .27, .12, 5), .035, (0, 0, z), (0, 0, r), .012)
        for s in (-1, 1):
            for k in range(6):
                q = xf((0, 0, z + .018), (0, 0, r)) @ Vector((s * (.24 + .07 * (k // 2)), -.045 + .09 * (k % 2), 0))
                p.ball("crust_d", (.012, .012, .004), tuple(q), seg=6, rings=3)
    p.plate("paper", round_rect(.27, .27, .05, 3), .04, (0, 0, .045), (0, 0, -2), .012)
    return [p]
