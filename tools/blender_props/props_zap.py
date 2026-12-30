"""Zap apples (game/world/everfree_zap.gd). Run by build_game_props.py, in its namespace.

"Family Appreciation Day" (mlp.fandom.com gallery, pictures 17 to 29, 108 to 111, 136 to 139, 165 to 168 and 216 to 251, looked
at 2026-12-29): a bare tree, plum and crooked, claws for twigs; then round heads of near black violet leaves; then pale teal
stars all over them; then teal lightning round the crown; then, under a rainbow, an apple a tree in bands of red, orange,
yellow, green, blue and violet, with a jagged black bolt for a stem. The pot is an iron one with a handle, on her head.
"""



@model("zp_apple")
def _():
    """One zap apple, .37 across: six bands, top to bottom, and a bolt for a stem."""
    p = Part("Apple")
    prof = [(0, -.13), (.06, -.155), (.115, -.145), (.150, -.10), (.172, -.05), (.185, .0), (.183, .05), (.168, .10), (.12, .145), (.055, .14), (0, .1)]
    keys = ["violet_d", "violet", "violet", "sky", "leaf_l", "sun", "orange", "red", "red", "red_d"]
    p.lathe("red", prof, 20, keys=keys)
    p.ball("tint_l", (.022, .05, .012), (-.095, .07, .135), (-26, -36, 0), 10, 5)
    p.plate("night_d", [(-.018, .10), (.03, .10), (.01, .20), (.06, .19), (.0, .36), (.012, .25), (-.045, .26)], .03, (0, 0, 0), bevel=.004)
    return [p]


def _zap_limbs(p, rng):
    """The bare tree: 5.2 high, a twisted plum trunk and six limbs that end in claws. Gives the limbs' ends."""
    p.tube("grape_d", [(0, -.4, 0), (.10, .5, .04), (-.16, 1.3, .10), (.10, 2.2, -.06), (-.02, 3.0, .02)], [.52, .36, .32, .27, .2], 9, 3)
    for a in (15, 130, 250):
        A = math.radians(a)
        x, z = math.sin(A), math.cos(A)
        p.tube("grape_d", [(x * .12, .5, z * .12), (x * .55, .12, z * .55), (x * 1.05, -.15, z * 1.05)], [.2, .16, .05], 7, 2)
    ends = []
    for k in range(6):
        A = math.tau * k / 6 + rng.uniform(-.2, .2)
        x, z = math.sin(A), math.cos(A)
        y = 1.9 + .28 * (k % 3)
        L = 1.35 + .25 * (k % 2)
        e = Vector((x * L, y + 1.15 + .3 * (k % 2), z * L))
        p.tube("grape_d", [(0, y, 0), (x * L * .5, y + .25, z * L * .5), (x * L * .72, y + .8, z * L * .72), e], [.17, .13, .09, .05], 7, 3)
        for s in (-1, 1):
            B = A + s * .7
            q = Vector((x * L * .72, y + .8, z * L * .72))
            p.tube("grape_d", [q, q + Vector((math.sin(B) * .4, .12, math.cos(B) * .4)), q + Vector((math.sin(B) * .55, .5, math.cos(B) * .55))], [.06, .045, .012], 5, 2)
        ends.append(e)
    # The grain, drawn on, paler.
    for k in range(4):
        A = math.tau * k / 4 + .5
        p.tube("grape", [(math.sin(A) * .37 + .06, .55, math.cos(A) * .37), (math.sin(A + .3) * .33 - .14, 1.3, math.cos(A + .3) * .33 + .1), (math.sin(A + .6) * .28 + .08, 2.1, math.cos(A + .6) * .28 - .06)], (.028, .012), 5, 2)
    return ends


@model("zp_tree")
def _():
    """A zap apple tree, 5.3 high, its crown from 2.2 up and 2.3 out. Tree: trunk and limbs. Leaves: the dark heads.
    Stars: what comes the day before the apples (a part of its own, so a game can put them out)."""
    rng = random.Random(41)
    t = Part("Tree", sharp=50)
    ends = _zap_limbs(t, rng)
    c = Part("Leaves", sharp=60)
    lumps = [(Vector((0, 4.35, 0)), 1.12)] + [(e + Vector((0, .1, 0)), .86) for e in ends]
    c.puffs("night_d", [(tuple(q), (r, r * .8, r)) for q, r in lumps], 14, 8)
    s = Part("Stars", sharp=30)
    for i, (q, r) in enumerate(lumps):
        for j in range(26):
            y = 1 - 2 * (j + .5) / 26
            a = j * 2.39996 + rng.uniform(-.2, .2)
            w = math.sqrt(1 - y * y)
            n = Vector((math.sin(a) * w, y, math.cos(a) * w))
            at = q + Vector((n.x * r, n.y * r * .8, n.z * r)) * .97
            if any(k != i and (at - d).length < e * .92 for k, (d, e) in enumerate(lumps)):
                continue
            tilt = math.degrees(math.acos(max(-1, min(1, y)))) + 60
            c.leaf(["night_d", "grape_d", "violet_d"][j % 3], .5, .3, at, (tilt, math.degrees(a), 0), .14, .25, rows=3)
            if j % 4 == 1 and y > -.55:
                s.plate("teal_l", star_pts(.12, .05), .03, tuple(q + Vector((n.x * r, n.y * r * .8, n.z * r)) * 1.09),
                        (-math.degrees(math.asin(max(-1, min(1, n.y)))), math.degrees(a), rng.uniform(0, 70)), .004)
    return [t, c, s]


@model("zp_pot")
def _():
    """An iron cooking pot turned over, to wear: .74 across, its rim at y 0, its foot .46 up, a wire handle fallen forward (-z)."""
    p = Part("Pot", sharp=44)
    p.lathe("iron", [(.33, .02), (.35, .10), (.36, .22), (.32, .36), (.2, .45), (0, .47)], 18)
    p.lathe("iron_d", [(.33, .02), (.40, .0), (.41, -.03), (.36, -.05), (.30, -.02), (.31, .1), (.28, .3), (0, .38)], 18)
    for s in (-1, 1):
        p.ring("iron_d", .06, .02, (s * .40, .05, 0), (0, 90, 0), 10, 5)
    p.tube("steel", [(-.41, .04, 0), (-.40, -.02, -.22), (-.22, -.06, -.42), (0, -.07, -.48), (.22, -.06, -.42), (.40, -.02, -.22), (.41, .04, 0)], .018, 6, 2)
    for k in range(3):
        a = math.tau * k / 3
        p.ball("iron_d", .045, (math.sin(a) * .22, .45, math.cos(a) * .22), seg=8, rings=5)
    return [p]
