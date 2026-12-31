"""Seven more ponies' games made over (2026-12-30). Run by build_game_props.py, in its namespace. Only colors the palette has.
sf_: Spitfire's pin ("Wonderbolts Academy": gold for a lead pony). sa_: the pram ("The Crystalling"). ss_: Twilight's crown, as Sunset
took it ("Equestria Girls"). bb_: the red ball of "Buckball Season". ld_: the rocket of "The Washouts"."""


@model("sf_pin")
def _():
    """A Wonderbolt's pin, .5 wide, its face at +z: a bolt between two gold wings."""
    p = Part("Pin", sharp=40)
    for s in (-1, 1):
        for k, (l, a) in enumerate(((.27, 24), (.23, 4), (.17, -18))):
            r = math.radians(a)
            o = [(s * (.03 + x * math.cos(r) - y * math.sin(r)), .02 - .035 * k + x * math.sin(r) + y * math.cos(r))
                 for x, y in ((0, -.03), (l * .6, -.035), (l, .02), (l * .6, .035), (0, .03))]
            p.plate("gold_l" if k == 1 else "gold", o if s > 0 else o[::-1], .03, bevel=.006)
    p.plate("gold_d", [(.02, .17), (-.075, -.02), (-.01, -.02), (-.03, -.17), (.075, .035), (.01, .035)], .05, (0, 0, .015), bevel=.008)
    return [p]


@model("sa_pram")
def _():
    """The baby carriage of the Crystal Empire, 1.25 high to the hood, its open end at +z: "Pram" on four wheels, "Hood" turning about its
    back, "Quilt" (what is under it stirs)."""
    p = Part("Pram", sharp=45)
    M = Matrix.Translation((0, .78, 0)) @ Matrix.Diagonal((.78, 1, 1.18, 1))
    p.lathe("violet_l", [(0, -.42), (.24, -.39), (.42, -.24), (.5, .0), (.53, .02), (.46, .03), (.38, -.12), (0, -.2)], 24, M=M,
            keys=["violet", "violet_l", "pink_l", "gold", "gold_l", "violet_d", "violet_d"])
    p.plate("pink", heart_pts(.17), .03, (.375, .62, .06), (0, 90, -18), .008)
    p.plate("pink", heart_pts(.17), .03, (-.375, .62, .06), (0, -90, 18), .008)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.ring("gold", .2, .025, (.4 * sx, .21, .36 * sz), (0, 0, 90), 20, 6)
            for k in range(6):
                a = math.tau * k / 6
                p.tube("gold_d", [(.4 * sx, .21, .36 * sz), (.4 * sx, .21 + .2 * math.cos(a), .36 * sz + .2 * math.sin(a))], .01, 4, 1)
            p.ball("teal", .045, (.4 * sx, .21, .36 * sz), seg=8, rings=5)
            p.tube("gold", [(.4 * sx, .21, .36 * sz), (.33 * sx, .36, .2 * sz), (.24 * sx, .45, .12 * sz)], .018, 6, 2)
        p.tube("gold_d", [(.4 * sx, .21, -.36), (.4 * sx, .21, .36)], .014, 5, 1)
        p.tube("gold", [(.3 * sx, .74, -.46), (.3 * sx, .98, -.78), (.3 * sx, 1.04, -.86)], .02, 6, 3)
    p.tube("teal_d", [(-.33, 1.04, -.86), (.33, 1.04, -.86)], .032, 8, 1)
    h = Part("Hood", pivot=(0, .82, -.1), sharp=50)
    n = 7
    for i in range(n):
        v = []
        for a0 in (i, i + 1):
            t = math.radians(-6 + 98 * a0 / n)
            for j in range(13):
                b = math.pi * j / 12
                r = Vector((math.cos(b) * .42, math.sin(b) * .5 * math.cos(t), -math.sin(b) * .5 * math.sin(t)))
                v.append((r.x, .82 + r.y, -.1 + r.z))
        f = [[j, j + 1, 13 + j + 1, 13 + j] for j in range(12)]
        h.add(v, f, "violet_l" if i % 2 else "teal_l")
        h.add(v, [q[::-1] for q in f], "violet_d")
    h.tube("gold", [(math.cos(math.pi * j / 12) * .42, .82 + math.sin(math.pi * j / 12) * .5, -.1 + .05) for j in range(13)], .02, 6, 1)
    q = Part("Quilt", pivot=(0, .78, .1), sharp=60)
    q.ball("pink_l", (.33, .13, .46), (0, .78, .08), seg=16, rings=8)
    q.ball("white", (.24, .1, .14), (0, .84, -.26), seg=12, rings=6)
    return [p, h, q]


@model("ss_crown")
def _():
    """The crown with the element of magic in it, .52 across, its front at +z."""
    p = Part("Crown", sharp=45)
    p.lathe("gold", [(.24, 0), (.262, .03), (.25, .09), (.225, .09), (.23, .03), (.22, 0), (.24, 0)], 24)
    for k in range(9):
        a = math.radians(-120 + 30 * k)
        h = .2 if k == 4 else .11 + .012 * (4 - abs(k - 4))
        c = (math.sin(a) * .245, .09, math.cos(a) * .245)
        p.tube("gold_l", [c, (c[0] * 1.08, .09 + h * .6, c[2] * 1.08), (c[0] * 1.02, .09 + h, c[2] * 1.02)], .016, 6, 2)
        if k != 4:
            p.ball("teal" if k % 2 else "sky", .024, (c[0] * 1.02, .1 + h, c[2] * 1.02), seg=8, rings=5)
    p.plate("neon_pink", star_pts(.13, .062, 6), .05, (0, .27, .27), (-6, 0, 0), .012)
    return [p]


@model("bb_ball")
def _():
    """A buckball, .52 across, its middle at the origin: red, stitched in cream."""
    p = Part("Ball", sharp=60)
    p.ball("red", .26, seg=20, rings=12)
    for r in ((0, 0, 0), (90, 0, 0), (0, 0, 90)):
        p.ring("red_d", .258, .012, rot=r, seg=32, rs=5)
    for r in ((45, 0, 0), (-45, 0, 0)):
        p.ring("cream", .2585, .008, rot=r, seg=32, rs=4)
    return [p]


@model("ld_rocket")
def _():
    """The Washouts' rocket, 2.7 long, nose along +z, lying on a trolley of four little wheels, its back at .98: teal and red stripes, a
    strap, handles. "Rocket" and nothing else."""
    p = Part("Rocket", sharp=45)
    M = xf((0, .62, 0), (90, 0, 0))
    p.lathe("teal", [(0, -1.25), (.2, -1.25), (.27, -1.34), (.3, -1.3), (.24, -1.12), (.33, -1.06), (.36, -.7), (.37, -.35), (.37, 0), (.36, .35), (.34, .62), (.27, .92), (.14, 1.2), (0, 1.32)], 24, M=M,
            keys=["black", "black", "iron", "iron_d", "steel", "red", "teal_l", "red", "teal_l", "red", "gold", "red", "red_d"])
    for a in (90, 210, 330):
        o = [(.3, 0), (.66, -.42), (.66, -.62), (.3, -.5)]
        b = math.radians(a)
        N = Matrix.Translation((0, .62, -.72)) @ Matrix(((math.cos(b), 0, -math.sin(b), 0), (math.sin(b), 0, math.cos(b), 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        p.plate("red", o[::-1], .06, M=N, bevel=.015)
    p.box("black", (.46, .07, .62), (0, .985, -.1), bevel=.03)
    p.ring("black", .378, .03, (0, .62, .12), (90, 0, 0), 24, 6)
    for s in (-1, 1):
        p.tube("steel", [(.12 * s, .93, .42), (.16 * s, 1.12, .44), (.2 * s, 1.2, .38)], .025, 6, 3)
        p.beam("iron_d", (.2 * s, .3, -.75), (.2 * s, .3, .65), .07, .1)
        for z in (-.6, .5):
            p.disc("rubber", .13, .1, (.29 * s - .05, .13, z), (0, 0, -90), 14)
            p.disc("lamp", .05, .11, (.29 * s - .055, .13, z), (0, 0, -90), 10)
            p.beam("iron", (.2 * s, .3, z), (.2 * s, .13, z), .05)
    for k in range(3):
        p.ball("lamp_red", .035, (0, .975 - .05 * k, .62 + .13 * k), seg=8, rings=5)
    return [p]


@model("sf_shades")
def _():
    """Spitfire's own, as she drills the cadets ("Wonderbolts Academy"): a pale steel bar over big violet lenses, dark above. Round the
    whole eye, sides too. 0 is between her eyes, -z ahead of her (gala_folk.WEAR "eyes"); measured on her: the ball stands .117 out."""
    p = Part("Shades", sharp=70)
    # x, how far out, top and bottom of the lens there.
    cols = [(.035, -.165, .10, -.02), (.09, -.165, .135, -.105), (.16, -.152, .15, -.14), (.23, -.105, .15, -.145),
            (.30, -.030, .14, -.115), (.36, .085, .12, -.05)]
    keys = ["night_d", "violet_d", "violet", "violet_l"]
    for s in (-1, 1):
        v, f, m = [], [], []
        for back in (0, .022):
            for x, z, t, b in cols:
                for r in range(5):
                    k = r / 4
                    v.append((s * x, t + (b - t) * k, z + back + .02 * k * k))
        n = len(cols) * 5
        for i in range(len(cols) - 1):
            for r in range(4):
                a, b, c, d = i * 5 + r, i * 5 + r + 1, i * 5 + r + 6, i * 5 + r + 5
                q = [a, b, c, d] if s > 0 else [d, c, b, a]
                f.append(q); m.append(keys[r])
                f.append([n + e for e in q[::-1]]); m.append("night_d")
        edge = [i * 5 for i in range(len(cols))] + [(len(cols) - 1) * 5 + r for r in range(1, 5)] + [i * 5 + 4 for i in range(len(cols) - 2, -1, -1)] + [3, 2, 1]
        for a, b in zip(edge, edge[1:] + edge[:1]):
            q = [a, n + a, n + b, b]
            f.append(q[::-1] if s > 0 else q); m.append("steel")
        p.add(v, f, m)
        p.tube("steel", [(s * x, t + .008, z - .004) for x, z, t, b in cols], .024, 6, 2)
        p.beam("steel", (s * .36, .12, .08), (s * .385, .13, .40), .035, .03)
    p.tube("steel", [(-.05, .10, -.172), (-.025, .115, -.225), (.025, .115, -.225), (.05, .10, -.172)], .020, 6, 2)
    return [p]


@model("sf_whistle")
def _():
    """And her whistle on its red cord, round a neck, in her own space (Neck), as du_amulet."""
    p = Part("Whistle", sharp=50)
    p.tube("red", [(math.sin(math.tau * i / 24) * .225, 1.06 + (.06 if math.cos(math.tau * i / 24) > 0 else .15) * math.cos(math.tau * i / 24),
                    -.42 + math.cos(math.tau * i / 24) * (.25 if math.cos(math.tau * i / 24) > 0 else .235)) for i in range(25)], .017, 6, 1)
    c = Vector((0, .865, -.68))
    p.ring("steel", .028, .010, tuple(c + Vector((0, .055, .015))), (0, 90, 0), 10, 5)
    p.disc("steel", .055, .06, tuple(c + Vector((0, -.01, 0))), (0, 0, 90), 16, .01)
    p.box("steel", (.05, .045, .11), tuple(c + Vector((0, .02, -.06))), (0, 0, 0), .01)
    p.box("iron_d", (.052, .012, .03), tuple(c + Vector((0, .043, -.03))), (0, 0, 0), .002)
    return [p]
