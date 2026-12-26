"""Eight things to come across that are scenes of the show (game/world/show_finds.gd; docs/SHOW_MOMENTS.md section 12). Run by
build_game_props.py, in its namespace. Only colors the palette has already. What each looks like is off the wiki's galleries."""


def sub(p, q, M):
    """q's shapes into p, moved by M."""
    p.add(q.v, q.f, [q.mats[m] for m in q.m], M)


def bat_wing(p, key, line, L, H, s, bones=3):
    """A leathery wing out along s*x from the origin, L long and H deep, its edge scalloped, bones over it. Seen from both sides."""
    tips = [(L, H * .28)] + [(L * (.92 - .3 * k), -H * (.42 + .16 * k)) for k in range(bones)]
    out = [(0, H * .1), (L * .42, H * .5)] + [tips[0]]
    for a, b in zip(tips, tips[1:] + [(0, -H * .3)]):
        out += [((a[0] + b[0]) / 2 - .03 * L, (a[1] + b[1]) / 2 + H * .2), b]
    p.plate(key, [(s * x, y) for x, y in out], .03, bevel=.008)
    for t in tips:
        p.tube(line, [(0, 0, 0), (s * L * .42, H * .46, 0), (s * t[0], t[1], 0)], (.03, .012), 6, 3)


@model("find_tank")
def _():
    """Tank, .95 long and .62 high, his nose at +z. "May the Best Pet Win!": dark green shell with pale yellow-green spots, teal
    skin, a hooked mouth, sleepy oval eyes. Head and four legs move; Rig is his flying machine: a pale dome strapped on, a yellow post, and
    Rotor; Goggles sit on Head."""
    b = Part("Body", sharp=60)
    b.lathe("leaf_d", [(0, .64), (.14, .62), (.27, .54), (.36, .4), (.4, .27), (.385, .235)][::-1], 22, (0, 0, -.05))
    b.lathe("pine_d", [(.36, .2), (.415, .215), (.425, .25), (.39, .28)], 22, (0, 0, -.05))
    b.lathe("leaf_l", [(0, .13), (.24, .14), (.36, .21)], 18, (0, 0, -.05))
    for a, up, r in ((0, 82, .13), (30, 40, .1), (95, 42, .115), (160, 38, .1), (220, 44, .11), (285, 38, .105)):
        n = Vector((math.sin(math.radians(a)) * math.cos(math.radians(up)), math.sin(math.radians(up)), math.cos(math.radians(a)) * math.cos(math.radians(up))))
        at = Vector((n.x * .395, .245 + n.y * .385, -.05 + n.z * .395))
        M = aim(at - n * .03, at + n)
        b.disc("leaf_l", r, .045, seg=14, bevel=.015, M=M @ xf((0, 0, 0), (0, 0, 0), (1, 1, .82)))
        b.disc("gold_l", r * .55, .05, seg=12, bevel=.01, M=M @ xf((0, 0, 0), (0, 0, 0), (1, 1, .82)))
    b.tube("mint_d", [(0, .24, -.4), (0, .2, -.5), (.02, .17, -.56)], (.05, .012), 7, 2)
    parts = [b]
    h = Part("Head", (0, .27, .26), sharp=60)
    h.tube("mint_d", [(0, .24, .22), (0, .25, .36), (0, .34, .45)], (.085, .075), 10, 3)
    h.tube("pine_d", [(-.07, .2, .33), (0, .17, .35), (.07, .2, .33)], .014, 5, 2)
    h.ball("mint_d", (.12, .115, .135), (0, .4, .5), seg=16, rings=10)
    h.ball("mint_d", (.09, .065, .08), (0, .365, .59), seg=12, rings=8)
    h.lathe("mint_d", [(0, -.05), (.035, -.02), (.05, .03), (0, .06)], 8, (0, .355, .655), (28, 0, 0))
    for s in (-1, 1):
        h.ball("black", (.021, .042, .026), (s * .105, .425, .545), (0, s * 24, 0), 9, 7)
        h.ball("white", .009, (s * .121, .443, .556), seg=6, rings=4)
        h.ball("pine", (.036, .018, .036), (s * .098, .474, .535), (0, 0, -s * 24), 9, 5)
        h.tube("pine_d", [(0, .335, .665), (s * .05, .327, .625), (s * .095, .35, .56)], .007, 5, 2)
    parts.append(h)
    for i, (x, z) in enumerate(((-.23, .16), (.23, .16), (-.23, -.25), (.23, -.25))):
        l = Part("Leg%d" % i, (x, .22, z), sharp=60)
        l.tube("mint_d", [(x * .8, .24, z), (x * 1.12, .13, z + .03), (x * 1.16, .03, z + .05)], (.09, .072), 10, 3)
        l.ball("mint_d", (.085, .042, .1), (x * 1.16, .04, z + .06), seg=11, rings=6)
        for k in (-1, 0, 1):
            l.ball("leaf_l", (.017, .015, .02), (x * 1.16 + k * .042, .025, z + .15), seg=6, rings=4)
        parts.append(l)
    r = Part("Rig", sharp=50)
    r.lathe("water_ll", [(.23, .59), (.2, .66), (.12, .72), (0, .74)], 16, (0, 0, -.05))
    r.lathe("gold_d", [(0, .73), (.07, .735), (.055, .8), (.075, .84), (.03, .9), (0, .9)], 12, (0, 0, -.05))
    for z in (-.05, .06):
        r.tube("wood_dd", [(.36, .22, z - .05), (.375, .42, z - .05), (.27, .585, z - .05), (0, .665, z - .05), (-.27, .585, z - .05), (-.375, .42, z - .05), (-.36, .22, z - .05)], .024, 6, 3, flat=.5)
    parts.append(r)
    o = Part("Rotor", (0, .93, -.05), sharp=50)
    o.ball("steel", .045, (0, .92, -.05), seg=9, rings=6)
    for k in range(4):
        q = Part("t")
        q.box("water_ll", (.46, .014, .12), (.27, 0, 0), (14, 0, 0), bevel=.005)
        sub(o, q, xf((0, .93, -.05), (0, 90 * k, 0)))
    parts.append(o)
    g = Part("Goggles", (0, .27, .26), sharp=50)
    for s in (-1, 1):
        g.ring("gold_d", .052, .015, seg=14, rs=6, rot=(90, s * 34, 0), at=(s * .108, .428, .562))
        g.ball("water_ll", (.045, .045, .02), (s * .108, .428, .562), (0, s * 34, 0), 10, 6)
    g.tube("wood_dd", [(-.13, .43, .53), (-.115, .44, .42), (0, .45, .375), (.115, .44, .42), (.13, .43, .53)], .015, 5, 3, flat=2.0)
    g.tube("wood_dd", [(-.07, .435, .61), (0, .445, .635), (.07, .435, .61)], .013, 5, 2)
    parts.append(g)
    return parts


@model("find_course")
def _():
    """A race for pets, 7 m of it along +z: a chalk line at the start, trodden ground, two dark posts and a string of pale flags at the end.
    Beside the line the others' things: a feather, a fan of prints."""
    p = Part("Course", sharp=50)
    p.box("chalk", (2.6, .02, .16), (0, .015, 0), bevel=.004)
    p.box("chalk", (2.6, .02, .16), (0, .015, 7.0), bevel=.004)
    for s in (-1, 1):
        p.tube("wood_dd", [(s * 1.5, -.2, 7.0), (s * 1.47, 1.1, 7.0), (s * 1.52, 2.25, 7.0)], (.07, .05), 8, 2)
        p.ball("wood_d", .08, (s * 1.52, 2.27, 7.0), seg=9, rings=6)
    rope = [(-1.5 + 3 * t / 12, 2.16 - .34 * (1 - (2 * t / 12 - 1) ** 2), 7.0) for t in range(13)]
    p.tube("wood_d", rope, .012, 5, 1)
    for i in range(1, 12):
        x, y, z = rope[i]
        p.plate(["cream", "steel", "gold_l"][i % 3], [(-.085, 0), (0, -.26), (.085, 0)], .014, (x, y, z), (0, 0, 4 * (i % 3 - 1)), bevel=.004)
    return [p]


@model("find_sick")
def _():
    """Philomena on a bad day ("A Bird in the Hoof"), .8 high on nothing, facing +z: a plucked salmon bird, a long bare neck, a big hooked
    beak, round blue bloodshot eyes, a last tuft. Neck and two bare wings move."""
    b = Part("Body", sharp=60)
    b.ball("rose", (.15, .13, .2), (0, .3, 0), (-18, 0, 0), 14, 9)
    for s in (-1, 1):
        b.tube("gold_d", [(s * .06, .2, .02), (s * .07, .1, .0), (s * .075, .02, .02)], .017, 6, 2)
        for a in (-28, 0, 28, 180):
            b.tube("gold_d", [(s * .075, .015, .02), (s * .075 + math.sin(math.radians(a)) * .08, .01, .02 + math.cos(math.radians(a)) * .08)], (.014, .007), 5, 1)
    for k, a in enumerate((-22, 4, 26)):
        b.leaf(["red", "rose", "red_d"][k], .3, .05, (math.sin(math.radians(a)) * .03, .3, -.16), (-105, a, 0), bend=.1, rows=3)
    rng = random.Random(3)
    for k in range(12):
        n = Vector((rng.uniform(-1, 1), rng.uniform(-.2, 1), rng.uniform(-1, .7))).normalized()
        q = Vector((n.x * .145, .3 + n.y * .125, n.z * .19))
        b.tube("red_d", [q, q + n * .035], (.006, .003), 4, 1)
    n = Part("Neck", (0, .36, .12), sharp=60)
    n.tube("rose", [(0, .33, .1), (0, .47, .2), (.015, .6, .17), (0, .72, .19)], (.055, .038), 9, 3)
    n.ball("rose", (.085, .1, .09), (0, .76, .2), seg=13, rings=9)
    for s in (-1, 1):
        n.ball("pink_l", (.056, .064, .05), (s * .045, .785, .262), seg=11, rings=8)
        n.ball("white", (.047, .054, .045), (s * .046, .785, .274), seg=11, rings=8)
        n.ball("water", (.024, .028, .014), (s * .047, .778, .312), seg=9, rings=6)
        n.ball("black", (.012, .017, .01), (s * .047, .778, .322), seg=8, rings=5)
        n.ball("rose", (.058, .028, .05), (s * .046, .83, .268), (12, 0, s * 14), 10, 6)
    n.tube("gold_d", [(0, .735, .27), (0, .73, .37), (0, .69, .43), (0, .64, .425)], (.056, .012), 9, 3, flat=.7)
    n.tube("orange", [(0, .7, .27), (0, .682, .34), (0, .665, .375)], (.036, .014), 8, 2, flat=.5)
    n.tube("red", [(0, .84, .17), (.01, .93, .14), (.05, .99, .1)], (.018, .006), 5, 2)
    n.tube("rose", [(0, .84, .19), (-.02, .9, .19), (-.06, .93, .17)], (.014, .005), 5, 2)
    parts = [b, n]
    for s, name in ((-1, "WingL"), (1, "WingR")):
        w = Part(name, (s * .12, .36, .02), sharp=60)
        w.tube("rose", [(s * .11, .36, .04), (s * .24, .33, .02), (s * .31, .22, -.03)], (.035, .016), 7, 3)
        for k in range(3):
            w.leaf(["rose", "red", "rose"][k], .17, .04, (s * (.24 + .03 * k), .3 - .04 * k, -.01 * k), (0, 0, s * (190 + 14 * k)), bend=.1, rows=3)
        parts.append(w)
    return parts


@model("find_phoenix")
def _():
    """And on a good one: red, long, its neck orange, wings of red over gold 1.5 from tip to tip, two gold plumes behind. Facing +z, its middle
    at the origin; the wings turn at the shoulder."""
    b = Part("Body", sharp=60)
    b.ball("red", (.13, .13, .27), (0, 0, 0), (14, 0, 0), 14, 9)
    b.tube("orange", [(0, .03, .16), (0, .14, .28), (0, .27, .32), (0, .34, .36)], (.1, .05), 10, 3)
    b.ball("orange", (.07, .075, .09), (0, .37, .38), seg=12, rings=8)
    b.tube("gold", [(0, .375, .44), (0, .37, .52), (0, .335, .565)], (.034, .007), 7, 3)
    for s in (-1, 1):
        b.ball("white", (.018, .026, .024), (s * .056, .39, .42), (0, s * 20, -s * 18), 8, 6)
        b.ball("black", (.011, .017, .015), (s * .066, .388, .43), seg=7, rings=5)
        b.tube("gold", [(s * .015, .43, .36), (s * .03, .53, .27), (s * .07, .56, .2)], (.013, .005), 5, 3)
        b.tube("gold", [(s * .04, 0, -.24), (s * .07, -.05, -.6), (s * .16, .02, -.95), (s * .13, .14, -1.2)], (.034, .008), 6, 4, flat=.4)
        b.tube("gold_d", [(s * .05, -.1, .02), (s * .055, -.2, -.08)], (.02, .012), 6, 2)
    b.leaf("red", .62, .17, (0, -.01, -.2), (-95, 0, 0), bend=-.12)
    b.leaf("orange", .5, .12, (0, -.03, -.2), (-95, 0, 0), bend=-.12)
    parts = [b]
    for s, name in ((-1, "WingL"), (1, "WingR")):
        w = Part(name, (s * .09, .06, .08), sharp=60)
        for k in range(7):
            a = 62 + k * 15
            L = (.78, .82, .78, .68, .56, .44, .34)[k]
            w.leaf("orange" if k % 2 else "gold", L * .96, .17, (s * (.1 + .015 * k), .05, .06 - .03 * k), (-90, s * -(a - 4), 0), bend=.05)
            w.leaf("red", L * .8, .17, (s * (.1 + .015 * k), .07, .08 - .03 * k), (-90, s * -a, 0), bend=.05)
        w.tube("red", [(s * .07, .06, .1), (s * .28, .09, .15), (s * .46, .08, .1)], (.06, .025), 8, 3)
        parts.append(w)
    return parts


@model("find_ash")
def _():
    """What is left of her for a while: a little gray heap, .24 high."""
    p = Part("Ash", sharp=60)
    p.lathe("stone_dd", [(0, .24), (.05, .19), (.13, .08), (.23, .02), (.28, 0)][::-1], 13, wave=.09, waves=5)
    p.lathe("stone_d", [(0, .245), (.035, .2), (.06, .14), (.07, .13)][::-1], 9, (.01, .004, .01))
    for k in range(7):
        a = k * 2.4
        p.ball("stone_dd", (.035, .018, .03), (math.sin(a) * (.27 + .03 * (k % 3)), .012, math.cos(a) * (.27 + .03 * (k % 3))), seg=7, rings=4)
    return [p]


@model("find_perch")
def _():
    """A brass birdcage stand without its cage: a foot, a post, a crossbar .95 up, and the cage's ring and door, open, on the ground by it."""
    p = Part("Perch", sharp=50)
    p.lathe("gold_d", [(0, 0), (.3, 0), (.31, .04), (.22, .07), (.05, .11), (.03, .2), (.03, .92), (.045, .95), (0, .98)], 16, keys=["gold_d", "gold_d", "gold", "gold", "gold_d", "gold", "gold", "gold_l"])
    p.tube("wood_d", [(-.36, .95, 0), (.36, .95, 0)], .03, 8, 1)
    for s in (-1, 1):
        p.ball("gold", .045, (s * .37, .95, 0), seg=9, rings=6)
    # The cage: lying on its side behind, its door open.
    M = xf((.62, .3, -.52), (78, 30, 0))
    q = Part("t")
    for y, r in ((-.28, .3), (0, .33), (.26, .25)):
        q.ring("gold", r, .016, (0, y, 0), seg=18, rs=5)
    q.lathe("gold_d", [(0, -.33), (.29, -.33), (.32, -.28), (.27, -.27), (0, -.28)], 16)
    for k in range(12):
        a = math.tau * k / 12
        if k in (0, 1):
            continue
        q.tube("gold", [(math.sin(a) * r, y, math.cos(a) * r) for r, y in ((.3, -.28), (.335, 0), (.25, .26), (.04, .42))], .01, 4, 3)
    q.ring("gold", .05, .014, (0, .47, 0), (90, 0, 0), 10, 5)
    sub(p, q, M)
    return [p]


@model("find_plume")
def _():
    """One salmon feather, .2 long, lying flat."""
    p = Part("Plume", sharp=60)
    p.leaf("rose", .2, .075, (0, .01, -.1), (90, 0, 0), bend=-.16, rows=5)
    p.tube("cream", [(0, .012, -.14), (0, .02, -.02), (0, .045, .1)], (.006, .003), 4, 2)
    return [p]


@model("find_night_rock")
def _():
    """What Nightmare Moon's statue rears on in the wood ("Luna Eclipsed"): a dark broken rock .9 high, moss on top, thorny stems up its side."""
    p = Part("Rock", sharp=34)
    p.rock("stone_dd", (2.1, 1.3, 1.9), (0, .3, 0), seed=5, n=22, top="stone_dd", bevel=.03)
    p.rock("rubber_l", (1.3, .8, 1.2), (-.75, .1, .55), (0, 40, 0), seed=9, n=16, bevel=.03)
    p.rock("rubber_l", (1.1, .7, 1.0), (.85, .1, -.35), (0, 10, 0), seed=13, n=16, bevel=.03)
    p.rock("stone_dd", (1.35, .34, 1.35), (0, .8, 0), (0, 20, 0), seed=21, n=20, bevel=.03)
    for s, a in ((1, 30), (-1, 200), (1, 120)):
        c, d = math.sin(math.radians(a)), math.cos(math.radians(a))
        pts = [(c * 1.25, -.05, d * 1.2), (c * 1.12 + .1, .35, d * 1.1), (c * .95 - .1, .66, d * .98), (c * .72, .93, d * .8), (c * .6 + .1, 1.12, d * .55)]
        p.tube("night_d", pts, (.04, .012), 6, 3)
        for k in range(1, 5):
            x, y, z = pts[k]
            p.lathe("night_d", [(0, .1), (.018, 0)][::-1], 5, (x, y, z), (30 * s, a, 40 * s))
    return [p]


@model("find_candy")
def _():
    """A heap of candy as they leave her, .5 across: S0..S5, one more each time."""
    out = []
    rng = random.Random(11)
    cols = ["red", "gold", "leaf_l", "water", "violet_l", "orange", "white", "pink"]
    for k in range(6):
        p = Part("S%d" % k, sharp=55)
        for i in range(7 + 3 * k):
            a, r = rng.uniform(0, math.tau), .5 * math.sqrt(rng.random()) * (.5 + .1 * k)
            y = .05 + max(0.0, .34 * (k / 5) * (1 - r / .55)) + .02
            c, d = cols[(i + k) % len(cols)], cols[(i + k + 3) % len(cols)]
            at, rot = (math.sin(a) * r, y, math.cos(a) * r), (rng.uniform(0, 70), rng.uniform(0, 360), rng.uniform(0, 70))
            if i % 3 == 0:
                # A lollipop with a swirl.
                M = xf(at, rot)
                p.disc(c, .085, .035, seg=14, bevel=.01, M=M)
                p.tube("cream" if c != "white" else "red", [M @ Vector((math.sin(t * 1.1) * .011 * t, .037, math.cos(t * 1.1) * .011 * t)) for t in range(6)], .009, 3, 1)
                p.tube("white", [M @ Vector((0, .017, .07)), M @ Vector((0, .017, .24))], .009, 5, 1)
            elif i % 3 == 1:
                M = xf(at, rot)
                p.ball(c, (.05, .04, .04), M.to_translation(), rot, 9, 6)
                for s in (-1, 1):
                    p.lathe(d, [(0, 0), (.012, .01), (.038, .05), (0, .045)], 7, M=M @ xf((s * .045, 0, 0), (0, 0, -s * 90)))
            else:
                p.ball(c, .042, at, seg=9, rings=6)
        out.append(p)
    return out


@model("find_sponges")
def _():
    """A pale blue tub 1.5 across and .5 high, full of yellow sponges with a hole in the middle for whoever is in it ("Green Isn't Your
    Color", the spa)."""
    p = Part("Tub", sharp=50)
    p.lathe("water", [(0, 0), (.56, 0), (.6, .05), (.7, .42), (.78, .46), (.78, .52), (.7, .53), (.65, .46), (.54, .1), (0, .08)], 26, keys=["water", "water", "water", "water_l", "water_l", "water_l", "water", "water", "water"])
    rng = random.Random(8)
    for i in range(46):
        a = i * 2.39996
        r = .3 + .36 * math.sqrt((i % 23) / 23)
        y = .4 + .13 * (1 - (r - .3) / .4) + (.05 if i > 22 else 0)
        rot = (rng.uniform(-35, 35), rng.uniform(0, 360), rng.uniform(-35, 35))
        s = rng.uniform(.13, .18)
        M = xf((math.sin(a) * r, y, math.cos(a) * r), rot)
        q = Part("t")
        q.box(["gold_l", "straw", "gold_l"][i % 3], (s * 1.35, s * .7, s), bevel=.03)
        for k in range(2):
            q.ball("straw_d", (.016, .006, .013), (rng.uniform(-.4, .4) * s, s * .345, rng.uniform(-.35, .35) * s), seg=6, rings=4)
        sub(p, q, M)
    for x, z, a in ((.95, .4, 20), (-.9, .55, 80), (.7, .85, 130)):
        q = Part("t")
        q.box("gold_l", (.2, .1, .15), bevel=.03)
        for k in range(4):
            q.ball("straw_d", (.017, .006, .013), (-.06 + .04 * k, .05, .03 * (-1) ** k), seg=6, rings=4)
        sub(p, q, xf((x, .05, z), (0, a, 0)))
    return [p]


@model("find_stall")
def _():
    """An apple stand: a planked bin 1.7 wide, high at the back, its front at +z, full of red apples but for a hole in the middle; a scale on a
    hook. Fruit is what you take."""
    p, f = Part("Bin", sharp=40), Part("Fruit", (.3, .8, .42))
    for x in (-.82, .82):
        p.plate("wood_d", [(-.62, 0), (.62, 0), (.62, .62), (-.62, 1.0)], .07, (x, 0, 0), (0, -90, 0), bevel=.012)
    for k in range(4):
        p.box(["wood", "wood_l"][k % 2], (1.6, .15, .05), (0, .1 + .155 * k, .6), bevel=.01)
    for k in range(6):
        p.box(["wood_l", "wood"][k % 2], (1.6, .155, .05), (0, .1 + .165 * k, -.6), bevel=.01)
    p.box("wood_d", (1.74, .07, .1), (0, .655, .62), bevel=.015)
    rng = random.Random(2)
    for row in range(5):
        for i in range(8):
            z = .5 - .24 * row + rng.uniform(-.02, .02)
            x = -.7 + .2 * i + (.1 if row % 2 else 0)
            if x > .74 or (abs(x) < .33 and abs(z + .02) < .36):
                continue
            apple(p, (x, .66 + .3 * (.55 - z) / 1.1 + rng.uniform(0, .03), z), .115, ["red", "red_d", "red"][i % 3], (rng.uniform(-25, 25), rng.uniform(0, 360), rng.uniform(-25, 25)), lod=1, leaf=i % 3 == 0)
    p.beam("wood_dd", (-.82, .9, -.6), (-.82, 2.15, -.6), .08, .08)
    p.beam("wood_dd", (-.82, 2.1, -.6), (-.82, 2.1, .15), .06, .07)
    p.tube("iron_d", [(-.82, 2.06, .08), (-.82, 1.86, .08)], .01, 4, 1)
    p.disc("steel", .15, .025, (-.82, 1.66, .08), seg=14, bevel=.008)
    for k in range(3):
        a = math.tau * k / 3
        p.tube("iron_d", [(-.82, 1.87, .08), (-.82 + math.sin(a) * .14, 1.68, .08 + math.cos(a) * .14)], .005, 4, 1)
    apple(f, (.3, .82, .42), .13, "red", (0, 40, 12))
    return [p, f]


@model("find_cockatrice")
def _():
    """Out of a bush ("Stare Master"): the head and comb of a white hen, red eyes, a serpent's teal body and tail with red spines, bat's wings,
    yellow talons. 1.0 high, facing +z. Head and wings move."""
    b = Part("Body", sharp=60)
    b.tube("teal_d", [(0, .62, .1), (0, .45, .1), (0, .3, .02), (.02, .22, -.18), (.1, .17, -.45), (.05, .12, -.78), (-.1, .16, -1.05)], (.105, .15, .155, .13, .09, .05, .012), 12, 4)
    b.tube("mint", [(0, .6, .175), (0, .45, .215), (0, .3, .145)], (.05, .085, .06), 8, 3, flat=.4)
    for k in range(6):
        t = k / 5
        b.lathe("red", [(0, .085), (.02, 0)][::-1], 6, (.1 * t * (1 - t) * 3, .37 - .22 * t, -.1 - .8 * t), (-32, 0, 0))
    for s in (-1, 1):
        b.tube("gold", [(s * .07, .24, .04), (s * .1, .12, .02), (s * .1, .03, .06)], .023, 7, 2)
        for a in (-32, 0, 32, 180):
            c, d = math.sin(math.radians(a)), math.cos(math.radians(a))
            b.tube("gold", [(s * .1, .03, .06), (s * .1 + c * .08, .025, .06 + d * .08), (s * .1 + c * .13, 0, .06 + d * .13)], (.02, .006), 6, 2)
    h = Part("Head", (0, .6, .1), sharp=60)
    h.tube("white", [(0, .56, .09), (0, .7, .11), (0, .82, .14)], (.13, .105), 13, 3)
    h.ball("white", (.12, .125, .125), (0, .87, .15), seg=15, rings=10)
    for k in range(8):
        a = math.tau * k / 8
        h.leaf("white", .13, .1, (math.sin(a) * .1, .62, .09 + math.cos(a) * .1), (180 - 16 * math.cos(a), 0, 16 * math.sin(a)), bend=0, rows=3)
    for y, z, r in ((1.0, .2, .045), (1.035, .13, .055), (1.0, .055, .05), (.94, .02, .035)):
        h.ball("red", (.025, r * 1.25, r), (0, y, z), seg=9, rings=7)
    h.lathe("gold", [(.058, 0), (.045, .05), (0, .14)], 9, (0, .85, .25), (98, 0, 0))
    h.ball("red", (.02, .045, .02), (0, .775, .275), seg=8, rings=6)
    for s in (-1, 1):
        h.ball("black", (.034, .044, .02), (s * .058, .895, .252), (0, s * 22, s * 14), 10, 7)
        h.ball("lamp_red", (.025, .034, .02), (s * .06, .893, .26), (0, s * 22, s * 14), 10, 7)
        h.box("white", (.09, .025, .03), (s * .058, .938, .262), (0, s * 22, s * 24), bevel=.008)
    parts = [b, h]
    for s, name in ((-1, "WingL"), (1, "WingR")):
        w = Part(name, (s * .1, .5, 0), sharp=45)
        q = Part("t", sharp=45)
        bat_wing(q, "teal_d", "pine", .72, .62, s)
        sub(w, q, xf((s * .1, .5, 0), (0, 0, 0)))
        w.ball("red", .025, (s * .82, .675, 0), seg=7, rings=5)
        parts.append(w)
    return parts


@model("find_dizzy")
def _():
    """The Dizzitron ("Wonderbolts Academy"), 5 m high, its face at +z, its foot at the origin: a gray-rimmed wheel with a green and violet
    spiral, on three dark legs; the gray gear you are strapped in (Cage) near the rim, a small gear at the hub and a belt between them, all of
    it on Wheel, which turns about (0, 2.85, 0). The red box with a lever is on the right: Lever."""
    R, Y = 2.05, 2.85
    b = Part("Stand", sharp=40)
    for x, z in ((-1.15, -.1), (1.15, -.1), (0, -1.1)):
        b.beam("wood_dd", (x * .35, Y * .72, -.32), (x, .1, z - .2), .34, .3, .03)
        b.box("stone_dd", (.62, .18, .5), (x, .07, z - .2), bevel=.04)
    b.lathe("iron_d", [(0, 0), (.3, 0), (.3, .5), (0, .5)], 14, (0, Y, -.6), (90, 0, 0))
    # The box: a gauge, lamps, a cable to the foot.
    b.box("maroon_d", (.72, 1.0, .5), (2.35, .5, .55), bevel=.05)
    b.box("gold_d", (.78, .08, .56), (2.35, 1.02, .55), bevel=.03)
    b.disc("cream", .17, .03, (2.27, .7, .8), (90, 0, 0), 14, .008)
    b.box("red", (.02, .15, .012), (2.31, .74, .838), (0, 0, -38), bevel=0)
    for k, c in enumerate(("lamp", "lamp_red", "lamp")):
        b.ball(c, .035, (2.2 + .1 * k, .36, .81), seg=8, rings=5)
    b.tube("teal_d", [(2.1, .12, .4), (1.8, .03, .5), (1.4, .03, 0), (1.15, .08, -.2)], .035, 6, 3)
    w = Part("Wheel", (0, Y, 0), sharp=40)
    M = xf((0, Y, 0), (90, 0, 0))
    w.lathe("stone_d", [(0, -.24), (R + .06, -.24), (R + .12, -.18), (R + .12, .05), (R + .05, .09), (R - .04, .09), (R - .06, .0), (0, .0)], 44, M=M)
    w.lathe("leaf_l", [(R - .05, .02), (0, .02)], 44, M=M)
    turns, wide = 4.5, (R - .06) / 4.5
    vs, fs = [], []
    n = int(turns * 40)
    for i in range(n + 1):
        a = math.tau * i / 40
        r = wide * i / 40
        for q in (max(.02, r - wide * .24), min(R - .05, r + wide * .24)):
            vs.append((math.sin(a) * q, Y + math.cos(a) * q, .034))
    for i in range(n):
        fs.append([2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1])
    w.add(vs, fs, "violet")
    w.add(vs, [f[::-1] for f in fs], "violet")

    def gear(p, at, r, teeth, depth):
        G = xf(at, (90, 0, 0))
        p.lathe("stone_d", [(r * .72, 0), (r, 0), (r, depth), (r * .72, depth), (r * .72, 0)], 26, M=G, keys=["stone_d", "stone_d", "stone", "stone_dd"])
        for k in range(teeth):
            a = math.tau * k / teeth
            p.box("stone_d", (r * .3, r * .24, depth * .9), (at[0] + math.sin(a) * r * 1.08, at[1] + math.cos(a) * r * 1.08, at[2] + depth * .5), (0, 0, -math.degrees(a)), bevel=.02)

    gear(w, (0, Y, .04), .24, 8, .14)
    w.disc("iron_d", .12, .2, (0, Y, .04), (90, 0, 0), 12)
    cy = Y + R * .74
    for s in (-1, 1):
        w.beam("black", (s * .24, Y, .13), (s * .62, cy, .13), .035, .05, .01)
    c = Part("Cage", (0, cy, .3), sharp=40)
    gear(c, (0, cy, .05), .72, 10, .5)
    c.disc("stone_dd", .54, .05, (0, cy, .06), (90, 0, 0), 24, .01)
    c.box("wood_dd", (1.0, .12, .06), (0, cy - .02, .56), bevel=.02)
    c.box("gold", (.16, .16, .03), (0, cy - .02, .6), bevel=.02)
    l = Part("Lever", (2.55, 1.04, .55), sharp=40)
    l.tube("steel", [(2.55, 1.04, .55), (2.55, 1.5, .55)], .03, 8, 1)
    l.ball("red", .085, (2.55, 1.55, .55), seg=11, rings=7)
    return [b, w, c, l]


@model("find_bat")
def _():
    """A vampire fruit bat ("Bats!", looked at again 2026-12-26), hanging from the origin by its feet, .56 long: brown-gray and shaggy, ears like
    two long feathers that droop outward, a dark tuft for brows, a gray leaf of a nose, two long white fangs. Asleep it is in its wings (Wrap) with
    its eyes shut (Lids); Red is its eyes open, big and red; WingL and WingR open at the shoulder, pale skin with dark ribs."""
    b = Part("Body", sharp=60)
    b.ball("rubber_l", (.1, .15, .09), (0, -.2, 0), seg=13, rings=9)
    for k in range(7):
        a = math.tau * k / 7
        b.leaf("cloud_gd", .13, .075, (math.sin(a) * .075, -.24 - .02 * (k % 2), math.cos(a) * .068), (180 - 20 * math.cos(a), 0, 20 * math.sin(a)), bend=0, rows=3)
    for s in (-1, 1):
        # Its feet: bent round the twig, three claws over it.
        b.tube("rubber", [(s * .045, -.1, 0), (s * .04, -.035, .02), (s * .04, .0, .028)], .013, 6, 2)
        for q in (-1, 0, 1):
            b.tube("rubber", [(s * .04 + q * .014, -.008, .03), (s * .04 + q * .016, .03, .012), (s * .04 + q * .016, .022, -.026)], (.009, .004), 5, 2)
    b.ball("rubber_l", (.115, .1, .1), (0, -.4, .02), seg=15, rings=10)
    for k in range(6):
        b.leaf("rubber_l", .1, .07, (-.08 + .032 * k, -.31, .055), (165, 0, -25 + 10 * k), bend=.25, rows=3)
    # The nose: a gray leaf, on edge; and the fangs, which on it point at the sky.
    b.leaf("stone_l", .085, .055, (0, -.345, .115), (170, 0, 0), bend=-.1, rows=5)
    b.ball("stone_l", (.034, .024, .022), (0, -.352, .112), seg=9, rings=6)
    for s in (-1, 1):
        b.lathe("white", [(.013, 0), (.011, .04), (0, .085)], 7, (s * .026, -.345, .108), (12, 0, -s * 4))
        # Ears: a dark quill, and the vane pale on both sides of it.
        for key, L, W, z in (("rubber", .3, .12, 0), ("stone_d", .27, .088, .012)):
            b.leaf(key, L, W, (s * .062, -.455, .0 + z), (172, 0, s * 38), bend=.14, fold=.1, rows=6)
        b.tube("rubber", [(s * .062, -.455, .02), (s * .135, -.55, .03), (s * .21, -.655, .062)], (.009, .004), 5, 2)
    for k in range(5):
        b.leaf("black", .1, .05, (-.05 + .025 * k, -.47, .07), (150 + 6 * abs(k - 2), 0, -44 + 22 * k), bend=.3, rows=3)
    r = Part("Red", sharp=60)
    l = Part("Lids", sharp=60)
    for s in (-1, 1):
        r.ball("red", (.046, .048, .026), (s * .05, -.412, .096), (0, s * 14, 0), 12, 8)
        r.ball("rose", (.032, .022, .02), (s * .05, -.39, .106), (0, s * 14, 0), 10, 6)
        r.ball("black", (.014, .018, .01), (s * .046, -.41, .124), seg=8, rings=5)
        r.box("black", (.085, .02, .03), (s * .052, -.452, .108), (0, s * 14, s * 22), bevel=.007)
        l.ball("cloud_gd", (.045, .042, .026), (s * .05, -.412, .092), (0, s * 14, 0), 12, 8)
        l.tube("black", [(s * .012, -.405, .117), (s * .05, -.392, .122), (s * .088, -.408, .106)], .006, 5, 3)
    # Shut in its own wings: two halves that meet in front, ribs down them, a scalloped hem above its face.
    w = Part("Wrap", sharp=60)
    n = 28
    prof = [(.045, -.055), (.085, -.09), (.125, -.16), (.14, -.235), (.128, -.3)]
    vs, fs = [], []
    for side in (1, .94):
        for x, y in prof:
            for i in range(n + 1):
                a = math.pi + math.tau * i / n
                e = abs(math.sin(a * 3.5))
                q = x * side * (1 - .05 * (1 - e)) * (1.06 if i == n else 1)
                vs.append((math.sin(a + math.pi) * q, y + (.045 * (1 - e) if y == prof[-1][1] else 0), math.cos(a + math.pi) * q * .92))
    m, rows = n + 1, len(prof)
    for side in (0, 1):
        for j in range(rows - 1):
            for i in range(n):
                a = side * rows * m + j * m + i
                f = [a, a + m, a + m + 1, a + 1]
                fs.append(f if side == 0 else f[::-1])
    for i in range(n):
        a, c = (rows - 1) * m + i, rows * m + (rows - 1) * m + i
        fs.append([a, c, c + 1, a + 1])
    w.add(vs, fs, "stone_d")
    for i in range(7):
        a = math.tau * (i + .5) / 7
        w.tube("rubber", [(math.sin(a) * x * 1.0, y, math.cos(a) * x * .92) for x, y in prof], (.009, .006), 5, 2)
    w.tube("rubber", [(.012, y, x * .95) for x, y in prof], (.011, .008), 5, 2)
    parts = [b, r, l, w]
    for s, name in ((-1, "WingL"), (1, "WingR")):
        w = Part(name, (s * .07, -.28, -.01), sharp=45)
        q = Part("t", sharp=45)
        bat_wing(q, "stone_d", "rubber", .52, .4, s)
        sub(w, q, xf((s * .07, -.28, -.01), (180, 0, 0)))
        parts.append(w)
    return parts


# Where on it she hangs, and the three bats (game/world/show_finds.gd has the same numbers).
BOUGH = [(0, 2.09, 0), (-.18, 2.41, .3), (-.62, 2.74, .95), (-.95, 3.25, 1.75), (-.98, 3.62, 2.5), (-.62, 3.76, 2.98), (0, 3.72, 3.2), (.62, 3.66, 3.28), (1.2, 3.74, 3.2), (1.72, 3.62, 3.3), (2.15, 3.68, 3.2), (2.45, 3.50, 3.24)]


@model("find_bough")
def _():
    """The bare, dark bough she hangs from: out of an apple tree's trunk (the tree's foot is the origin), up, out past the crown toward +z and
    then across it, crooked, with a few dead twigs and one leaf left on it."""
    p = Part("Bough", sharp=75)
    p.tube("mahog_d", BOUGH, [.2, .185, .16, .14, .118, .1, .085, .078, .066, .052, .036, .012], 11, 4)
    # Knots, and where twigs broke off.
    for x, y, z, r in ((-.72, 2.9, 1.18, .15), (-1.0, 3.48, 2.2, .125), (-.4, 3.76, 3.06, .095), (.95, 3.7, 3.25, .075)):
        p.ball("mahog_d", (r, r * .8, r), (x, y, z), (20, 40, 10), 10, 7)
    for pts, r in (([(-1.0, 3.58, 2.4), (-1.42, 3.80, 2.62), (-1.75, 3.72, 2.95), (-2.1, 3.82, 3.05), (-2.32, 3.66, 3.2)], (.062, .008)),
                   ([(-1.75, 3.73, 2.94), (-1.9, 3.96, 3.12), (-2.12, 4.08, 3.1)], (.026, .006)),
                   ([(-.8, 2.95, 1.4), (-1.25, 3.15, 1.5), (-1.5, 3.42, 1.4)], (.05, .008)),
                   ([(.66, 3.68, 3.28), (.84, 3.98, 3.42), (.78, 4.22, 3.5), (.95, 4.38, 3.5)], (.036, .006)),
                   ([(1.72, 3.63, 3.3), (1.98, 3.85, 3.45), (2.3, 3.92, 3.42)], (.028, .006)),
                   ([(1.2, 3.72, 3.2), (1.32, 3.90, 2.98), (1.6, 4.04, 2.86)], (.026, .006))):
        p.tube("mahog_d", pts, r, 7, 3)
    for at, rot, L in (((2.45, 3.50, 3.24), (168, 0, 16), .26), ((-2.32, 3.66, 3.2), (172, 40, -12), .22), ((2.3, 3.92, 3.42), (150, 0, 30), .17)):
        p.leaf("maroon_d", L, L * .62, at, rot, bend=.3, fold=.3, rows=6)
    return [p]


@model("find_chaos")
def _():
    """A round hillock 3.6 across and .5 high in violet and pink squares, one half of it blue ("The Return of Harmony"), and the way they
    curl up at the edge."""
    p = Part("Hill", sharp=50)
    N, S, R = 9, 40, 1.8

    def at(i, j):
        t = i / N
        a = math.tau * j / S
        return (math.sin(a) * R * t, .5 * (math.cos(math.pi * t) * .5 + .5) - (.06 if i == N else 0), math.cos(a) * R * t)

    vs = [at(i, j) for i in range(N + 1) for j in range(S)]
    fs, ks = [], []
    for i in range(N):
        for j in range(S):
            q = (j + 1) % S
            fs.append([i * S + j, (i + 1) * S + j, (i + 1) * S + q, i * S + q])
            on = (i // 2 + (j // 5)) % 2 == 0
            blue = 12 <= j < 25
            ks.append(("water" if on else "blue") if blue else ("violet_l" if on else "pink_l"))
    p.add(vs, fs, ks)
    return [p]


@model("find_throne")
def _():
    """His seat, 2.1 high, facing +z: a dark carved back with a scalloped top and curls on it, red cushions with darker diamonds, crooked."""
    p = Part("Throne", sharp=42)
    back = [(-.5, .3), (.5, .3), (.58, 1.3), (.78, 1.62), (.62, 1.95), (.3, 1.9), (0, 2.12), (-.3, 1.9), (-.62, 1.95), (-.78, 1.62), (-.58, 1.3)]
    p.plate("rubber", back, .16, (0, 0, -.36), (-4, 0, 0), bevel=.04)
    p.plate("red_d", [(-.36, .5), (.36, .5), (.4, 1.3), (.24, 1.62), (0, 1.74), (-.24, 1.62), (-.4, 1.3)], .1, (0, 0, -.27), (-4, 0, 0), bevel=.03)
    for y in (.95, 1.35):
        p.plate("maroon_d", [(0, -.17), (.12, 0), (0, .17), (-.12, 0)], .04, (0, y, -.21), (-4, 0, 0), bevel=.01)
    for s in (-1, 1):
        # Curls.
        p.tube("stone_d", [(s * (.62 + math.cos(t * .8) * .13 * (1 - t / 9)), 1.7 + math.sin(t * .8) * .13 * (1 - t / 9), -.27) for t in range(9)], .02, 6, 2)
        p.box("rubber", (.17, .5, .8), (s * .52, .42, .02), bevel=.05)
        p.lathe("stone_dd", [(0, 0), (.11, 0), (.13, .05), (.11, .1), (0, .1)], 12, (s * .52, .66, .34))
        p.tube("rubber", [(s * .48, .25, .34), (s * .56, .1, .42), (s * .6, -.12, .4)], (.08, .05), 8, 2)
        p.tube("rubber", [(s * .48, .25, -.34), (s * .56, .1, -.4), (s * .6, -.12, -.42)], (.08, .05), 8, 2)
    p.box("rubber", (.95, .2, .82), (0, .32, 0), bevel=.05)
    p.box("red", (.84, .14, .7), (0, .47, .03), bevel=.06)
    # One antler and one horn on top: he is only half there.
    p.tube("wood_d", [(-.2, 1.95, -.36), (-.34, 2.2, -.36), (-.3, 2.46, -.36)], (.035, .012), 6, 3)
    p.tube("wood_d", [(-.33, 2.18, -.36), (-.5, 2.32, -.36)], (.022, .009), 5, 1)
    p.tube("water_ll", [(.2, 1.95, -.36), (.36, 2.12, -.36), (.3, 2.32, -.36), (.42, 2.48, -.36)], (.045, .012), 7, 3)
    return [p]


@model("find_milk")
def _():
    """A glass of chocolate milk, .26 high. Two parts: Milk stands by itself when the Glass is gone."""
    g, m = Part("Glass", sharp=50), Part("Milk", sharp=50)
    g.lathe("glass", [(.075, 0), (.105, .26), (.098, .26), (.07, .02), (.0, .02), (0, 0), (.075, 0)], 18)
    m.lathe("wood", [(0, .021), (.068, .021), (.09, .2), (.085, .206), (0, .206)], 18, keys=["wood_d", "wood_d", "wood_l", "wood_l"])
    return [g, m]


@model("find_flame")
def _():
    """A lick of fire as the show draws one, .9 high: orange, yellow inside it, pale at the heart."""
    p = Part("Flame", sharp=60)
    for key, s, z in (("orange", 1.0, 0), ("gold", .7, .1), ("lamp", .42, .19)):
        pts = [(-.02, 0), (.2, .06), (.3, .26), (.24, .46), (.3, .62), (.16, .56), (.1, .72), (0, .95), (-.06, .7), (-.17, .54), (-.27, .66), (-.24, .44), (-.3, .24), (-.2, .06)]
        for ry in (0, 90):
            p.plate(key, [(x * s, y * s) for x, y in pts], .05, M=xf((0, 0, 0), (0, ry, 0)) @ xf((0, .02, z * .3)), bevel=.015)
            p.plate(key, [(x * s, y * s) for x, y in pts], .05, M=xf((0, 0, 0), (0, ry + 180, 0)) @ xf((0, .02, z * .3)), bevel=.015)
    return [p]


@model("find_burst")
def _():
    """The light she comes back in: a pale ball with rays out of it, 1 across."""
    p = Part("Burst", sharp=60)
    p.ball("lamp", .2, seg=16, rings=10)
    for i in range(22):
        y = 1 - 2 * (i + .5) / 22
        a = i * 2.39996
        r = math.sqrt(1 - y * y)
        d = Vector((math.cos(a) * r, y, math.sin(a) * r))
        p.lathe("lamp", [(.035, 0), (0, .5 if i % 2 else .38)], 5, M=aim(d * .1, d))
    return [p]


@model("find_mark")
def _():
    """A landing strip's stripe, 2 long across, with a little flag at each end."""
    p = Part("Mark", sharp=50)
    p.box("chalk", (.18, .02, 2.0), (0, .015, 0), bevel=.004)
    for s in (-1, 1):
        p.tube("steel", [(0, 0, s * 1.15), (0, .55, s * 1.15)], .014, 5, 1)
        p.plate("orange", [(0, .55), (.24, .47), (0, .39)], .014, (0, 0, s * 1.15), bevel=.003)
    return [p]
