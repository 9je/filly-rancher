"""Four more ponies' games made over (2026-12-27). Run by build_game_props.py, in its namespace. Only colors the palette has.
vs_: Vinyl Scratch's record, and the station on wheels of "Slice of Life". ly_: Lyra's bench, her strings, her hands.
cc_: the cloud machines of "Wonderbolts Academy". lb_: the pipes of "Applejack's Day Off" and the steam room."""


# --- Vinyl Scratch -----------------------------------------------------------------------

@model("vs_platter")
def _():
    """What the record lies on: 10.8 across at the grass, 9.2 at y .3 (a slope you walk up), a skirt .7 down for uneven ground."""
    p = Part("Platter", sharp=30)
    p.lathe("black_l", [(5.0, -.7), (5.4, -.02), (5.36, .04), (4.72, .285), (4.6, .3), (0, .3)], 72, keys=["black_l", "violet_d", "violet_d", "neon", "black"])
    for k in range(36):
        a = math.tau * k / 36
        M = Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0, .16, 5.06)) @ Matrix.Rotation(math.radians(21), 4, "X")
        p.add([(-.1, 0, -.12), (.1, 0, -.12), (.1, 0, .12), (-.1, 0, .12), (-.1, .03, -.12), (.1, .03, -.12), (.1, .03, .12), (-.1, .03, .12)],
              [[4, 7, 6, 5], [0, 1, 5, 4][::-1], [1, 2, 6, 5][::-1], [2, 3, 7, 6][::-1], [3, 0, 4, 7][::-1]], "neon_pink" if k % 2 else "neon", M)
    return [p]


@model("vs_record")
def _():
    """A record nine meters across, .05 thick, its middle at the origin: grooves, a violet label with her mark on it."""
    p = Part("Record", sharp=20)
    prof, keys = [(4.52, 0), (4.5, .05)], ["black_l"]
    r = 4.5
    i = 0
    while r > 1.32:
        step = .16 if i % 4 else .05
        r = max(1.3, r - step)
        prof.append((r, .05 if i % 4 else .043))
        keys.append(["night_d", "black", "black_l", "black"][i % 4])
        i += 1
    prof += [(1.24, .056), (.0, .058)]
    keys += ["steel", "violet"]
    p.lathe("black", prof, 72, keys=keys)
    p.ring("neon_pink", 1.02, .02, (0, .058, 0), seg=40, rs=4, squash=.4)
    p.disc("steel", .07, .16, (0, .05, 0), seg=12)
    # Two notes under one beam.
    for x in (-.3, .3):
        p.ball("black", (.15, .02, .115), (x - .08, .068, .28), (0, 20, 0), seg=14, rings=5)
        p.box("black", (.055, .02, .7), (x + .04, .07, -.05), bevel=0)
    p.box("black", (.67, .02, .13), (.04, .071, -.36), (0, 6, 0), bevel=0)
    # A shine across it, as a drawn record has.
    for a0 in (.5, .5 + math.pi):
        for w, k in ((.09, "night"), (.03, "night_l")):
            v, f = [], []
            for j in range(2):
                rr = 1.5 if j == 0 else 4.3
                for s in (-1, 1):
                    v.append((math.sin(a0 + s * w) * rr, .054 + (.002 if k == "night_l" else 0), math.cos(a0 + s * w) * rr))
            p.add(v, [[2, 3, 1, 0]], k)
    return [p]


@model("vs_pad")
def _():
    """One of eight on the record: a wedge from 2.05 to 4.1 out along +z, .07 high. "Pad" takes a tint; "Rim" is its dark edge."""
    def wedge(p, key, r0, r1, half, y0, y1):
        n = 9
        v, f = [], []
        for y in (y0, y1):
            for r in (r0, r1):
                for i in range(n):
                    a = -half + 2 * half * i / (n - 1)
                    v.append((math.sin(a) * r, y, math.cos(a) * r))
        for i in range(n - 1):
            f.append([2 * n + i, 3 * n + i, 3 * n + i + 1, 2 * n + i + 1])          # top
            f.append([n + i, n + i + 1, 3 * n + i + 1, 3 * n + i])                  # outside
            f.append([i, 2 * n + i, 2 * n + i + 1, i + 1])                          # inside
        f.append([0, n, 3 * n, 2 * n])
        f.append([n - 1, 2 * n + n - 1, 3 * n + n - 1, n + n - 1])
        p.add(v, f, key)
    r = Part("Rim", sharp=30)
    wedge(r, "steel", 1.98, 4.17, .355, 0, .045)
    p = Part("Pad", sharp=30)
    wedge(p, "tint", 2.06, 4.09, .335, .0, .075)
    return [r, p]


@model("vs_arm")
def _():
    """The tone arm: a post at the origin, the arm 3.0 along +z to the cartridge, .62 up, the needle down to .3. "Arm" turns
    about the post; "Post" stands."""
    q = Part("Post", sharp=40)
    q.disc("black_l", .46, .5, (0, -.3, 0), seg=20)
    q.disc("steel", .34, .3, (0, .2, 0), seg=18)
    q.disc("violet", .2, .2, (0, .5, 0), seg=16)
    p = Part("Arm", sharp=50)
    p.disc("steel", .17, .24, (0, .58, 0), seg=16)
    p.tube("steel", [(0, .74, -.7), (0, .74, 0), (0, .73, 1.4), (.06, .7, 2.2), (.02, .64, 2.72)], .075, 10, 4)
    p.disc("black_l", .24, .34, (0, .74, -.95), (90, 0, 0), 18)
    p.box("black", (.4, .2, .72), (0, .58, 2.95), (6, 0, 0), bevel=.05)
    p.box("neon_pink", (.3, .02, .5), (0, .69, 2.95), (6, 0, 0), bevel=.005)
    p.tube("steel", [(0, .5, 3.1), (0, .32, 3.2)], (.05, .015), 7, 1)
    p.tube("gold", [(.18, .62, 3.2), (.34, .66, 3.3), (.4, .78, 3.3)], .025, 6, 3)
    return [q, p]


@model("vs_rig")
def _():
    """Her station on wheels, 4.4 wide, its front along +z: a deck .5 up, the console with the round speaker, two black towers
    (tops at 2.6: somepony can stand on one) with cyan rings. "Wheels" turn about their own axle. Cones are the game's, at (+-1.55, .98 and 1.95, .66)."""
    p = Part("Rig", sharp=35)
    p.box("black_l", (4.5, .2, 2.3), (0, .4, 0), bevel=.06)
    p.box("neon", (4.4, .05, .04), (0, .42, 1.15), bevel=0)
    p.box("neon", (.04, .05, 2.2), (2.25, .42, 0), bevel=0)
    p.box("neon", (.04, .05, 2.2), (-2.25, .42, 0), bevel=0)
    for s in (-1, 1):
        x = 1.55 * s
        p.box("black", (1.24, 2.1, 1.24), (x, 1.55, 0), bevel=.08)
        p.box("black_l", (1.32, .1, 1.32), (x, 2.56, 0), bevel=.03)
        for y, r in ((.98, .38), (1.95, .46)):
            p.ring("neon", r + .06, .035, (x, y, .63), (90, 0, 0), 30, 6)
            p.ring("steel", r + .01, .03, (x, y, .64), (90, 0, 0), 26, 5)
            p.disc("black_l", r, .03, (x, y, .60), (90, 0, 0), 26)
        for dx in (-.5, .5):
            for y in (.62, 2.44):
                p.ball("steel", .035, (x + dx, y, .625), seg=6, rings=4)
    # The console, striped sky and blue, a round speaker in its middle.
    p.box("blue_d", (1.72, .82, .8), (0, .9, .5), bevel=.06)
    for i in range(7):
        p.box("neon" if i % 2 == 0 else "blue", (.17, .7, .03), (-.72 + .24 * i, .9, .905), bevel=.006)
    p.disc("black", .34, .05, (0, .92, .91), (90, 0, 0), 26)
    p.ring("neon_pink", .33, .035, (0, .92, .955), (90, 0, 0), 26, 6)
    p.ball("black_l", (.15, .15, .07), (0, .92, .95), seg=14, rings=6)
    p.box("violet_d", (1.86, .09, .94), (0, 1.33, .5), bevel=.03)
    for x in (-.5, .5):
        p.disc("steel", .33, .04, (x, 1.37, .5), seg=22)
        p.disc("black", .3, .05, (x, 1.375, .5), seg=22)
        p.disc("neon", .1, .056, (x, 1.375, .5), seg=14)
    for i in range(4):
        p.box("steel", (.05, .05, .1), (-.09 + .06 * i, 1.4, .4 + .06 * (i % 3)), bevel=.008)
    w = []
    for i, (x, z) in enumerate(((-1.7, .8), (1.7, .8), (-1.7, -.8), (1.7, -.8))):
        q = Part("Wheel%d" % i, pivot=(x, .3, z), sharp=40)
        q.disc("black", .3, .2, (x - .1, .3, z), (0, 0, -90), 20)
        q.disc("neon_pink", .13, .22, (x - .11, .3, z), (0, 0, -90), 14)
        for k in range(5):
            a = math.tau * k / 5
            q.box("steel", (.215, .05, .05), (x, .3 + .2 * math.cos(a), z + .2 * math.sin(a)), bevel=0)
        w.append(q)
    return [p] + w


@model("vs_glasses")
def _():
    """Her glasses: two violet-pink lenses in white frames, .6 across, looking along -z as she does, the bridge at the origin."""
    p = Part("Glasses", sharp=50)
    for s in (-1, 1):
        x = .165 * s
        p.ring("white", .145, .03, (x, 0, .02), (90, 0, 14 * s), 24, 6)
        p.ball("grape_l", (.135, .135, .025), (x, 0, .02), (0, -14 * s, 0), seg=18, rings=6)
        p.box("pink_l", (.05, .02, .01), (x - .04, .06, -.012), (0, 0, -35), bevel=0)
        p.beam("white", (.3 * s, .03, .03), (.33 * s, .05, .4), .035, .045)
    p.beam("white", (-.05, .02, .0), (.05, .02, .0), .04)
    return [p]


# --- Lyra ----------------------------------------------------------------------------------

@model("ly_bench")
def _():
    """The white iron bench of the wedding, 1.9 wide, hearts in its back; its seat .56 up, front along +z."""
    p = Part("Bench", sharp=50)
    for i in range(5):
        p.box("white", (1.86, .04, .1), (0, .56, -.24 + .12 * i), bevel=.015)
    for s in (-1, 1):
        x = .88 * s
        p.tube("white", [(x, 0, .34), (x, .3, .27), (x, .55, .3), (x, .8, .32), (x, .84, .16), (x, .8, -.24)], .035, 8, 3)
        p.tube("white", [(x, 0, -.38), (x, .3, -.3), (x, .56, -.29), (x, .95, -.36), (x, 1.3, -.42)], .038, 8, 3)
        p.ring("white", .075, .018, (x, .7, .2), (0, 0, 90), 14, 5)
    p.tube("white", [(-.88, 1.28, -.42), (-.5, 1.4, -.43), (0, 1.48, -.44), (.5, 1.4, -.43), (.88, 1.28, -.42)], .036, 8, 4)
    p.tube("white", [(-.88, .7, -.32), (.88, .7, -.32)], .025, 7, 1)
    for k in range(3):
        x = -.56 + .56 * k
        s = .28 if k == 1 else .23
        h = heart_pts(s, 26)
        p.tube("white", [(x + a, 1.02 + b, -.375 - .1 * (b + .1)) for a, b in h], .022, 6, 1, close=True)
        if k < 2:
            p.tube("white", [(x + .28, .7, -.32), (x + .25, .95, -.37), (x + .31, 1.15, -.4), (x + .28, 1.42, -.43)], .018, 6, 3)
    return [p]


@model("ly_horn")
def _():
    """One arm of a lyre as big as a gate, gold: from the ground at the origin up to 2.5, curling out along +x."""
    p = Part("Horn", sharp=60)
    p.disc("gold_d", .34, .14, (0, -.04, 0), seg=18)
    p.disc("gold", .25, .1, (0, .08, 0), seg=18)
    p.tube("gold", [(0, .1, 0), (-.16, .5, 0), (-.1, 1.0, 0), (.14, 1.5, 0), (.2, 1.95, 0), (.02, 2.32, 0), (-.28, 2.3, 0), (-.34, 2.04, 0), (-.18, 1.94, 0)],
           [.13, .15, .13, .11, .1, .09, .08, .065, .05], 12, 4)
    p.ball("gold_l", .1, (-.18, 1.94, 0), seg=12, rings=8)
    p.ring("gold_l", .15, .035, (-.15, .62, 0), (0, 0, -8), 18, 6)
    p.ring("gold_l", .125, .03, (.13, 1.45, 0), (0, 0, -24), 18, 6)
    return [p]


@model("ly_peg")
def _():
    """What a string is tied to: a gold peg .62 high, its string's place at y .5."""
    p = Part("Peg", sharp=50)
    p.disc("gold_d", .15, .08, (0, -.03, 0), seg=14)
    p.lathe("gold", [(.1, .03), (.055, .14), (.05, .36), (.075, .44), (.05, .5), (.075, .56), (.05, .62), (0, .64)], 14)
    return [p]


@model("ly_string")
def _():
    """One meter of string along +z; takes a tint and a glow."""
    p = Part("String", sharp=60)
    p.tube("tint", [(0, 0, 0), (0, 0, 1)], .034, 7, 1)
    return [p]


@model("ly_hand")
def _():
    """A HAND, a right one, of nothing but light: 1.1 from its wrist (the origin) to the tip of its longest finger, along +y, its palm
    along +z. "Palm", and four fingers and a thumb each hung at its own knuckle ("F0" the pointing one ... "F3", "Thumb"), slightly
    bent as they are. A white cuff with a button, as a cartoon's hand has."""
    p = Part("Palm", sharp=70)
    p.puffs("tint", [((0, .3, 0), (.27, .29, .13)), ((-.13, .46, 0), (.15, .15, .11)), ((.13, .44, 0), (.15, .15, .11)), ((0, .12, 0), (.17, .16, .11))], 16, 10)
    p.tube("tint_l", [(-.12, .3, .125), (0, .23, .14), (.1, .24, .13)], (.012, .01), 5, 3)
    p.lathe("white", [(.15, -.06), (.21, -.05), (.22, .0), (.21, .05), (.15, .06)], 18, wave=.05, waves=8)
    p.ball("gold", (.035, .035, .02), (0, 0, .22), seg=9, rings=5)
    out = [p]
    for i, (x, y, L, r) in enumerate(((-.2, .52, .4, .072), (-.068, .57, .46, .075), (.066, .56, .42, .072), (.19, .49, .33, .064))):
        f = Part("F%d" % i, pivot=(x, y, 0), sharp=70)
        s = x * .22
        f.tube("tint", [(x, y - .06, 0), (x + s * .4, y + L * .38, .01), (x + s * .8, y + L * .72, .035), (x + s, y + L * .94, .075)], [r, r * 1.02, r * .95, r * .8], 11, 4)
        f.ball("tint", (r * .8, r * .8, r * .8), (x + s, y + L * .94, .075), seg=11, rings=7)
        out.append(f)
    h = Part("Thumb", pivot=(-.2, .24, .03), sharp=70)
    h.tube("tint", [(-.14, .2, .02), (-.3, .32, .05), (-.4, .45, .08), (-.43, .56, .1)], [.085, .085, .078, .066], 11, 4)
    h.ball("tint", .066, (-.43, .56, .1), seg=11, rings=7)
    out.append(h)
    return out


@model("ly_case")
def _():
    """The silver case that was never candy, .8 wide, standing; its front along +z. "Case" and "Lid" (hinge at the bottom of the back
    half), a gold emblem on it; "Inside" is what it holds: a grappling hook, a listening horn, a false mustache."""
    p = Part("Case", sharp=35)
    p.box("steel", (.82, .56, .13), (0, .3, -.065), bevel=.03)
    p.box("iron_d", (.72, .46, .02), (0, .3, .002), bevel=0)
    for s in (-1, 1):
        p.box("iron", (.1, .1, .15), (.37 * s, .06, -.06), bevel=.02)
        p.box("iron", (.1, .1, .15), (.37 * s, .54, -.06), bevel=.02)
    p.tube("iron_d", [(-.13, .58, -.06), (-.11, .69, -.06), (.11, .69, -.06), (.13, .58, -.06)], .025, 7, 3)
    q = Part("Lid", pivot=(0, .02, 0), sharp=35)
    q.box("steel", (.82, .56, .1), (0, .3, .055), bevel=.03)
    q.disc("gold", .13, .02, (0, .31, .1), (90, 0, 0), 22, .005)
    q.plate("maroon", [(-.06, .09), (-.075, -.0), (0, -.09), (.075, -.0), (.06, .09), (0, .06)][::-1], .012, (0, .31, .125), bevel=.002)
    for s in (-1, 1):
        q.box("gold", (.07, .05, .03), (.24 * s, .55, .1), bevel=.008)
    r = Part("Inside", sharp=50)
    r.tube("steel", [(-.26, .14, .03), (-.26, .4, .03)], .02, 6, 1)
    for a in (-1, 0, 1):
        r.tube("steel", [(-.26, .4, .03), (-.26 + .07 * a, .47, .03), (-.26 + .1 * a, .4, .03)], .016, 6, 3)
    r.lathe("gold", [(.02, 0), (.03, .12), (.1, .2), (.085, .2), (.02, .12)], 14, (0, .2, .04))
    r.tube("mahog_d", [(.14, .3, .03), (.2, .36, .04), (.26, .31, .045), (.32, .36, .04), (.38, .3, .03)], [.008, .032, .022, .032, .008], 7, 4)
    return [p, q, r]


@model("ly_oats")
def _():
    """Those expensive imported oats: a round tin .5 high, violet and gold, sealed with a bow."""
    p = Part("Tin", sharp=40)
    p.disc("grape", .2, .42, (0, 0, 0), seg=22)
    p.disc("gold", .215, .07, (0, .4, 0), seg=22)
    p.ring("gold", .202, .012, (0, .05, 0), seg=22, rs=5)
    p.plate("cream", [(.12 * math.cos(math.tau * k / 20), .1 * math.sin(math.tau * k / 20)) for k in range(20)], .02, (0, .22, .197), bevel=.003)
    p.tube("straw_d", [(0, .16, .212), (0, .27, .212)], .008, 5, 1)
    for k in range(4):
        for s in (-1, 1):
            p.ball("straw", (.018, .012, .008), (.02 * s, .2 + .022 * k, .212), (0, 0, 40 * s), seg=7, rings=4)
    return [p]


# --- Cloudchaser ---------------------------------------------------------------------------

@model("cc_machine")
def _():
    """A cloud machine from the Academy, 1.7 high: a scalloped violet cup on a stem, a wind-up handle ("Crank", its axle at (.5, .62, 0))."""
    p = Part("Machine", sharp=40)
    p.lathe("violet", [(.62, -.1), (.62, .06), (.5, .14), (.24, .26), (.2, .55), (.3, .72), (.46, .95), (.58, 1.3), (.64, 1.5)], 28,
            keys=["violet_d", "violet_d", "violet", "violet", "grape_l", "violet", "violet_l", "violet"])
    p.lathe("violet_l", [(.62, 1.46), (.72, 1.5), (.74, 1.62), (.66, 1.66), (.56, 1.5), (.3, 1.2), (0, 1.15)], 40, wave=.045, waves=12, keys=["pink_l", "violet_l", "pink_l", "violet_d", "night", "night"])
    for k in range(8):
        a = math.tau * k / 8
        p.leaf("violet_l", .42, .2, bend=.12, fold=.1, rows=4, M=Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0, .82, .34)) @ Matrix.Rotation(math.radians(24), 4, "X"))
    p.tube("gold", [(.2, .62, 0), (.52, .62, 0)], .045, 9, 1)
    c = Part("Crank", pivot=(.5, .62, 0), sharp=50)
    c.disc("gold", .1, .06, (.5, .62, 0), (0, 0, -90), 14)
    c.beam("gold", (.55, .62, 0), (.55, .92, 0), .05)
    c.tube("mahog", [(.55, .9, 0), (.76, .9, 0)], .045, 9, 1)
    return [p, c]


@model("cc_puff")
def _():
    """A pink cloud as the machines blow them, .9 across, drawn curls on it; takes a tint."""
    p = Part("Puff", sharp=80)
    p.puffs("tint", [((0, 0, 0), .3), ((.26, -.04, .04), .22), ((-.27, -.03, 0), .23), ((.1, .17, -.02), .22), ((-.12, .16, .05), .2), ((.02, -.08, .2), .2), ((0, -.06, -.2), .2)], 13, 8)
    for x, y, z, r, s in ((.02, .02, .4, .1, 1), (-.28, .0, .235, .07, -1), (.29, -.03, .265, .065, 1)):
        p.tube("tint_d", [(x + s * r * (1 - .13 * i) * math.cos(.75 * i), y + r * (1 - .13 * i) * math.sin(.75 * i), z - .01 * (i == 0)) for i in range(7)], .013, 5, 2)
    return [p]


@model("cc_ball")
def _():
    """A packed cloud, a ball of puffs of radius 1 about its middle, curls all round; takes a tint."""
    p = Part("Ball", sharp=80)
    n = 26
    p.ball("tint", .86, seg=22, rings=14)
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        r = math.sqrt(1 - y * y)
        p.puffs("tint", [((math.cos(a) * r * .7, y * .7, math.sin(a) * r * .7), .34 + .05 * (i % 3))], 13, 8)
    for i in range(0, n, 2):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        r = math.sqrt(1 - y * y)
        d = Vector((math.cos(a) * r, y, math.sin(a) * r))
        q = d.to_track_quat("Z", "Y").to_matrix().to_4x4()
        R = .7 + .34 + .05 * (i % 3)
        M = q @ Matrix.Translation((0, 0, R - .012))
        s = 1 if i % 4 else -1
        pts = [M @ Vector((s * .17 * (1 - .13 * k) * math.cos(.75 * k), .17 * (1 - .13 * k) * math.sin(.75 * k), -.1 * (.17 * (1 - .13 * k)) ** 2 * 14)) for k in range(7)]
        p.tube("tint_d", pts, .017, 5, 2)
    return [p]


@model("cc_basket")
def _():
    """The basket they were in, .9 across, with a scrap of violet balloon still on its ropes; its floor at the origin."""
    p = Part("Basket", sharp=40)
    p.weave("wood_l", "wood", .42, .5, .55, 6, 20)
    p.ring("wood_d", .5, .045, (0, .56, 0), seg=22, rs=6)
    for k in range(4):
        a = math.tau * k / 4 + .4
        p.tube("straw", [(math.sin(a) * .5, .56, math.cos(a) * .5), (math.sin(a) * .36, 1.05, math.cos(a) * .36)], .016, 5, 1)
    p.ring("gold", .36, .03, (0, 1.06, 0), seg=18, rs=6)
    p.lathe("grape_l", [(.36, 1.06), (.52, 1.3), (.5, 1.46), (.38, 1.42), (.3, 1.2)], 20, wave=.14, waves=5)
    return [p]


# --- Lotus Blossom -------------------------------------------------------------------------

@model("lb_pipe")
def _():
    """One meter of the spa's pipe along +z, .22 round, its axis at the origin; stretch it."""
    p = Part("Pipe", sharp=40)
    p.disc("teal_d", .22, 1.0, (0, 0, 0), (90, 0, 0), 20, 0)
    return [p]


@model("lb_joint")
def _():
    """Where two of them meet, at any corner: a ball in a collar."""
    p = Part("Joint", sharp=40)
    p.ball("teal", .3, seg=18, rings=11)
    p.ring("teal_l", .3, .045, seg=22, rs=6)
    for k in range(6):
        a = math.tau * k / 6
        p.ball("steel", .035, (math.sin(a) * .33, .04, math.cos(a) * .33), seg=6, rings=4)
    return [p]


@model("lb_flange")
def _():
    """A bolted band round the pipe, across +z."""
    p = Part("Flange", sharp=40)
    p.disc("teal", .29, .13, (0, 0, -.065), (90, 0, 0), 20, .02)
    for k in range(6):
        a = math.tau * k / 6
        p.disc("steel", .035, .17, (math.sin(a) * .245, math.cos(a) * .245, -.085), (90, 0, 0), 6, .008)
    return [p]


@model("lb_hole")
def _():
    """A split in the top of the pipe, for the leak: jagged lips bent up, dark within; the top of the pipe at y 0."""
    p = Part("Hole", sharp=30)
    p.disc("black", .17, .012, (0, .0, 0), seg=14, bevel=0)
    for k in range(9):
        a = math.tau * k / 9
        M = Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0, -.01, .15)) @ Matrix.Rotation(math.radians(28 + 14 * (k % 3)), 4, "X")
        p.leaf("teal_l" if k % 2 else "teal", .13 + .04 * (k % 2), .13, bend=.3, fold=.1, rows=4, M=M)
    return [p]


@model("lb_wad")
def _():
    """A towel stuffed in a hole: a knot of it, two ears, .4 high from y 0."""
    p = Part("Wad", sharp=70)
    p.lathe("white", [(.15, -.05), (.2, .04), (.13, .13), (.1, .17)], 16, wave=.09, waves=7)
    for s in (-1, 1):
        p.tube("white", [(0, .14, 0), (.13 * s, .27, .02), (.25 * s, .25, .06), (.3 * s, .12, .08)], [.07, .1, .1, .05], 9, 4, .6)
    p.ball("white", (.1, .08, .1), (0, .17, 0), seg=12, rings=7)
    p.ring("pink", .172, .013, (0, .06, 0), seg=18, rs=5)
    return [p]


@model("lb_lump")
def _():
    """What is in the pipe, on its way: the pipe's own metal swelled round it, 1.0 long, .42 round; its axis along z through the origin."""
    p = Part("Lump", sharp=80)
    n = 14
    prof = []
    for i in range(n + 1):
        t = i / n
        prof.append((.215 + .22 * math.sin(math.pi * t) ** 1.5, t - .5))
    p.lathe("teal_l", prof, 24, rot=(90, 0, 0))
    for s in (-1, 1):
        p.tube("white", [(.2 * s, .30, -.12), (.26 * s, .30, .1)], (.02, .012), 6, 2)
    return [p]


@model("lb_boiler")
def _():
    """The boiler, 1.9 high, copper-banded teal, a round green window with fire in it, a chimney; its pipe leaves at y .3 along +z."""
    p = Part("Boiler", sharp=35)
    p.disc("stone_d", .8, .16, (0, -.08, 0), seg=26)
    p.lathe("teal", [(.68, .08), (.72, .2), (.72, 1.2), (.62, 1.5), (.3, 1.68), (0, 1.72)], 30)
    for y in (.32, .75, 1.18):
        p.ring("crust_d", .725, .035, (0, y, 0), seg=30, rs=6)
    p.disc("crust_d", .27, .12, (0, .74, .66), (90, 0, 0), 22)
    p.disc("lamp", .19, .13, (0, .74, .66), (90, 0, 0), 20)
    for k in range(3):
        p.beam("iron_d", (-.09 + .09 * k, .57, .795), (-.09 + .09 * k, .91, .795), .02)
    p.disc("teal_d", .3, .3, (0, .3, .6), (90, 0, 0), 20)
    p.disc("iron", .16, .5, (-.25, 1.55, -.15), seg=16)
    p.lathe("iron_d", [(.16, 2.0), (.25, 2.05), (.25, 2.12), (.1, 2.14)], 16, (-.25, 0, -.15))
    return [p]


@model("lb_gauge")
def _():
    """The steam gauge, 2.5 high on its pipe, its face along +z, 1.1 across: yellow, green, red; two dots and a mouth. "Gauge",
    "Needle" (turns about (0, 1.9, .16)), "Smile" and "Frown"."""
    c = (0, 1.9)
    p = Part("Gauge", sharp=40)
    p.disc("teal_d", .3, .1, (0, -.04, 0), seg=18)
    p.disc("teal", .1, 1.35, (0, .05, 0), seg=14)
    p.lathe("teal", [(0, -.16), (.55, -.15), (.6, -.06), (.6, .1), (.53, .14), (.51, .09)], 36, (0, 1.9, 0), (90, 0, 0))
    p.disc("white", .52, .03, (0, 1.9, .07), (90, 0, 0), 36, 0)
    def arc(key, a0, a1, r0, r1, z):
        n = max(3, int(abs(a1 - a0) / 7))
        v, f = [], []
        for i in range(n + 1):
            a = math.radians(a0 + (a1 - a0) * i / n)
            for r in (r0, r1):
                v.append((math.sin(a) * r, c[1] + math.cos(a) * r, z))
        for i in range(n):
            f.append([2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1][::-1])
        p.add(v, f, key)
    arc("sun", -130, -22, .27, .44, .104)
    arc("leaf_l", -22, 22, .27, .44, .104)
    arc("red", 22, 130, .27, .44, .104)
    for k in range(14):
        a = math.radians(-130 + 20 * k)
        q = Vector((math.sin(a), math.cos(a), 0))
        p.beam("black", (q.x * .4, c[1] + q.y * .4, .106), (q.x * .49, c[1] + q.y * .49, .106), .014, .006, 0)
    for s in (-1, 1):
        p.disc("black", .035, .012, (.13 * s, 1.72, .1), (90, 0, 0), 12, 0)
    g = Part("Needle", pivot=(0, 1.9, .14), sharp=40)
    g.plate("black", [(-.03, -.08), (.03, -.08), (.008, .4), (-.008, .4)], .015, (0, 1.9, .14), bevel=.002)
    g.disc("black", .05, .03, (0, 1.9, .13), (90, 0, 0), 14, .005)
    out = [p, g]
    for name, s in (("Smile", 1), ("Frown", -1)):
        m = Part(name, sharp=60)
        m.tube("black", [(-.12, 1.56 + .035 * s, .115), (-.06, 1.56 - .02 * s, .115), (0, 1.56 - .04 * s, .115), (.06, 1.56 - .02 * s, .115), (.12, 1.56 + .035 * s, .115)], .014, 5, 3)
        out.append(m)
    return out


def _bulk(s=1.0):
    """Somepony very large, seen from the front with both forelegs up and two very small wings: his outline and no more."""
    half = [(0, 2.12), (.1, 2.2), (.2, 2.13), (.23, 1.98), (.34, 2.06), (.37, 1.92), (.27, 1.8), (.27, 1.66), (.42, 1.6), (.62, 1.72), (.72, 1.98), (.78, 2.22), (.98, 2.26), (1.1, 2.1),
            (1.04, 1.78), (.98, 1.5), (1.14, 1.56), (1.3, 1.44), (1.2, 1.34), (1.27, 1.24), (1.12, 1.18), (.92, 1.22), (.86, 1.0), (.74, .74), (.62, .6), (.64, .34), (.66, .02), (.3, .02), (.29, .3), (.2, .44), (0, .42)]
    pts = half + [(-x, y) for x, y in half[1:-1][::-1]]
    return [(x * s, y * s) for x, y in pts]


@model("lb_room")
def _():
    """The steam room: a round-cornered hut 3.4 wide, 3.2 deep, 2.9 to its eaves, cream panels in gold frames, a violet door at its front (+z)
    ("Door", hinge at (-.62, 0, 1.62)), a violet onion roof ("Roof", which can jump) with a chimney pot, the pipe goes in at its left (-x) at y .3."""
    p = Part("Room", sharp=35)
    W, D, H = 1.7, 1.6, 2.7
    p.box("pearl_s", (3.7, .8, 3.5), (0, -.32, 0), bevel=.06)
    for s in (-1, 1):
        p.box("cream", (.12, H, 2 * D - .1), (W * s, H / 2, 0), bevel=0)
        for z in (-1.0, 0, 1.0):
            p.beam("gold_d", (W * s, .1, z), (W * s, H, z), .2, .1)
        for z in (-.5, .5):
            p.plate("orange", [(0, -.32), (.1, 0), (0, .32), (-.1, 0)], .16, (W * s, 1.5, z), (0, 90, 0), .01)
        p.box("cream", (1.0, H, .12), (1.17 * s, H / 2, D), bevel=0)
        p.beam("gold_d", (1.2 * s, .1, D), (1.2 * s, H, D), .1, .2)
        p.plate("orange", [(0, -.26), (.08, 0), (0, .26), (-.08, 0)], .16, (.94 * s, 1.5, D), bevel=.01)
    p.box("cream", (3.3, H, .12), (0, H / 2, -D), bevel=0)
    for x in (-1.1, 0, 1.1):
        p.beam("gold_d", (x, .1, -D), (x, H, -D), .1, .2)
    for x in (-W, W):
        for z in (-D, D):
            p.disc("violet", .14, H, (x, 0, z), seg=12)
    p.box("black", (1.36, 2.2, .06), (0, 1.1, D - .12), bevel=0)
    p.box("violet_d", (1.6, .18, .24), (0, 2.28, D), bevel=.03)
    for s in (-1, 1):
        p.box("violet_d", (.14, 2.2, .24), (.72 * s, 1.1, D), bevel=.02)
    p.box("cream", (1.4, .4, .12), (0, 2.52, D), bevel=0)
    p.disc("teal", .3, .16, (-W - .1, .3, 0), (0, 0, -90), 18)
    d = Part("Door", pivot=(-.62, 0, 1.62), sharp=35)
    d.box("violet", (1.26, 2.16, .1), (0, 1.09, 1.62), bevel=.03)
    d.box("violet_l", (.98, 1.84, .03), (0, 1.1, 1.675), bevel=.02)
    d.tube("violet_d", [(-.3, .3, 1.7), (-.1, .8, 1.7), (.18, 1.15, 1.7), (.0, 1.55, 1.7), (-.2, 1.45, 1.7), (-.12, 1.28, 1.7)], .025, 6, 4)
    d.tube("violet_d", [(-.1, .8, 1.7), (-.32, 1.0, 1.7), (-.3, 1.15, 1.7)], .02, 6, 4)
    d.disc("neon", .07, .05, (.44, 1.1, 1.67), (90, 0, 0), 14)
    r = Part("Roof", pivot=(0, 2.7, 0), sharp=40)
    M = Matrix.Translation((0, 2.7, 0)) @ Matrix.Diagonal((1.12, 1, 1.06, 1))
    r.lathe("grape", [(1.6, -.05), (2.15, -.08), (2.2, .02), (1.75, .2), (1.2, .55), (.75, 1.05), (.35, 1.4), (.1, 1.95), (.0, 2.0)], 24, M=M, wave=.03, waves=8,
            keys=["grape_d", "gold", "gold", "grape", "violet_d", "grape", "violet_d", "gold"])
    r.ball("gold_l", .11, (0, 4.74, 0), seg=12, rings=8)
    return [p, d, r]


@model("lb_bulk")
def _():
    """The way he left: a hole the shape of him in a wall, 2.3 high, the wall's face at z 0, splinters round it. "Hole", and "Bits" on the grass."""
    p = Part("Hole", sharp=30)
    o = _bulk(1.0)
    rng = random.Random(5)
    jag = []
    for i, (x, y) in enumerate(o):
        nx, ny = o[(i + 1) % len(o)]
        for t in (0, .5):
            qx, qy = x + (nx - x) * t, y + (ny - y) * t
            d = Vector((qx, qy - 1.2)).normalized() * (rng.uniform(.03, .13) if t else rng.uniform(.02, .07))
            jag.append((qx + d.x, max(.0, qy + d.y)))
    p.plate("wood_dd", jag, .03, (0, 0, .02), bevel=0)
    p.plate("black", o, .03, (0, 0, .035), bevel=0)
    b = Part("Bits", sharp=30)
    for k in range(16):
        a = rng.uniform(-1.2, 1.2)
        r = rng.uniform(.5, 2.3)
        b.box(["cream", "gold_d", "wood_l", "cream"][k % 4], (rng.uniform(.12, .5), .06, rng.uniform(.08, .2)), (math.sin(a) * r, .04, math.cos(a) * r), (rng.uniform(-14, 14), rng.uniform(0, 180), rng.uniform(-14, 14)), .01)
    return [p, b]


@model("lb_heap")
def _():
    """A cart of towels, folded, eight high: 1.5 to the top one."""
    p = Part("Cart", sharp=40)
    p.box("night", (1.0, .06, .7), (0, .42, 0), bevel=.02)
    for s in (-1, 1):
        p.tube("steel", [(.5 * s, .42, .3), (.62 * s, .62, .32), (.52 * s, .74, .34)], .022, 6, 3)
        for z in (-.24, .24):
            p.disc("night_d", .13, .05, (.42 * s - .025, .13, z), (0, 0, -90), 14)
            p.beam("steel", (.42 * s, .13, z), (.42 * s, .42, z), .03)
    p.tube("teal_d", [(0, .45, -.35), (0, .85, -.62), (0, .95, -.7)], .03, 7, 3)
    for k in range(8):
        w = .012 * ((k * 7) % 5 - 2)
        p.box("white" if k % 2 else "pearl", (.74, .115, .52), (w, .51 + .12 * k, w), bevel=.05, seg=2)
        p.box("pink_l", (.1, .118, .525), (.2 + w, .51 + .12 * k, w), bevel=0)
    return [p]
