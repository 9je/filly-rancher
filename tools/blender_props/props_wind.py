"""Hurricane Fluttershy (game/world/hurricane.gd; docs/SHOW_MOMENTS.md 3). Run by build_game_props.py, in its namespace
(sunface() is props_apple.py's). +z is toward whoever looks."""


@model("hf_gauge")
def _():
    """The wing power gauge: a dial as big as a pony's head on a post, four cups over it in the wind. "Needle" (pivot on
    the dial's middle, points up at rest) and "Cups" (pivot on its shaft, turns about y)."""
    p = Part("Post", sharp=40)
    p.lathe("wood_d", [(0, 0), (.42, 0), (.42, .1), (.34, .16), (.12, .2)], 18)
    p.tube("white", [(0, .16, 0), (0, 1.5, 0)], .075, 10, 2)
    for k in range(4):
        y = .35 + .3 * k
        p.ring("sky", .08, .02, (0, y, 0), seg=14, rs=6)
    c = (0, 1.95, 0)
    p.disc("gold", .52, .2, c, (90, 0, 0), 36, .04)
    p.disc("cream", .45, .03, (0, 1.95, .19), (90, 0, 0), 36, .005)
    # Its scale: blue, green, gold, and the last bit red.
    for i in range(21):
        a = math.radians(-132 + 264 * i / 20)
        k = "sky" if i < 7 else "leaf" if i < 13 else "sun" if i < 19 else "red"
        big = i % 5 == 0
        p.box(k, (.035 if big else .022, .12 if big else .07, .02), (math.sin(a) * .35, 1.95 + math.cos(a) * .35, .225), (0, 0, -math.degrees(a)), .004)
    # Wings either side of it, and a bolt.
    for s in (-1, 1):
        for j in range(3):
            p.leaf("white" if j != 1 else "sky", .46 - .09 * j, .15, (s * .48, 2.0 - .1 * j, 0), (0, 0, -s * (52 + 20 * j)), bend=.06, fold=.14)
    p.tube("iron", [(0, 2.45, 0), (0, 2.78, 0)], .03, 8, 1)
    n = Part("Needle", pivot=c, sharp=50)
    n.plate("red_d", [(-.03, -.09), (.03, -.09), (.012, .33), (-.012, .33)], .02, (0, 1.95, .245), bevel=.004)
    n.disc("gold_d", .05, .05, (0, 1.95, .23), (90, 0, 0), 16, .008)
    q = Part("Cups", pivot=(0, 2.78, 0), sharp=46)
    q.ball("gold", (.06, .05, .06), (0, 2.8, 0), seg=12, rings=7)
    for k in range(4):
        a = math.tau * k / 4
        x, z = math.cos(a), math.sin(a)
        q.tube("iron", [(0, 2.78, 0), (x * .42, 2.78, z * .42)], .018, 7, 1)
        q.lathe(("red", "sun", "leaf", "violet")[k], [(0, 0), (.07, .02), (.12, .08), (.13, .14), (.115, .14), (.1, .09), (.05, .04), (0, .03)], 14,
                M=Matrix.Translation((x * .46, 2.78, z * .46)) @ Euler((0, -a, 0)).to_matrix().to_4x4() @ Euler((math.radians(90), 0, 0)).to_matrix().to_4x4() @ Matrix.Translation((0, -.07, 0)))
    return [p, n, q]


@model("hf_whistle")
def _():
    """Rainbow Dash's whistle on its cord, round her neck. Origin at her throat, +z out. The cord is .3 across."""
    p = Part("Whistle", sharp=44)
    ring = [(math.sin(a) * .27, .07 - .1 * math.cos(a) , -.24 + math.cos(a) * .27) for a in [math.tau * i / 20 for i in range(20)]]
    p.tube("red", ring, .016, 6, 2, close=True)
    p.lathe("red", [(0, -.035), (.055, -.035), (.06, -.025), (.06, .025), (.055, .035), (0, .035)], 18, M=xf((0, -.1, .05), (0, 0, 90)))
    p.box("red", (.05, .04, .1), (0, -.065, .1), bevel=.01)
    p.tube("red", [(0, -.03, .03), (0, -.055, .045)], .014, 6, 1)
    return [p]


@model("hf_pipe")
def _():
    """What the lake was standing on: Sunny Acres' own pipe, 3.9 high, up out of the water and over like a periscope, and
    round its mouth the smiling sun. The mouth is at (0, 3.2, 1.2) and looks along +z and a little down."""
    p = Part("Pipe", sharp=40)
    path = [(0, -2.6, 0), (0, 1.2, 0), (0, 2.4, 0), (0, 3.05, .12), (0, 3.38, .5), (0, 3.36, .85), (0, 3.24, 1.1)]
    p.tube("red", path, .46, 22, 5)
    for y, k in ((-.4, "gold_d"), (.95, "gold_d"), (2.3, "gold_d")):
        p.lathe(k, [(.45, -.13), (.58, -.12), (.6, 0), (.58, .12), (.45, .13)], 24, at=(0, y, 0))
        for i in range(10):
            a = math.tau * i / 10
            p.ball("gold_l", .05, (math.cos(a) * .6, y, math.sin(a) * .6), seg=8, rings=5)
    # Weed, and a duck's old nest of it.
    rng = random.Random(4)
    for i in range(12):
        a = rng.uniform(0, math.tau)
        y = rng.uniform(.1, 1.9)
        p.leaf("leaf_d" if i % 2 else "leaf", rng.uniform(.5, .9), .16, (math.cos(a) * .47, y, math.sin(a) * .47), (165, 90 - math.degrees(a), 0), bend=.1, fold=.2)
    M = Matrix.Translation((0, 3.22, 1.16)) @ Euler((math.radians(14), 0, 0)).to_matrix().to_4x4()
    ray = []
    for i in range(28):
        a = math.tau * i / 28
        q = 1.0 if i % 2 else .78
        ray.append((math.sin(a) * q, math.cos(a) * q))
    p.plate("sun_d", ray, .09, bevel=.02, M=M)
    p.disc("sun", .74, .1, M=M @ xf((0, 0, .04), (90, 0, 0)), seg=30)
    for s in (-1, 1):
        # Shut eyes, very pleased.
        p.tube("wood_dd", [M @ Vector((s * .3 + .13 * math.cos(t), .24 + .11 * math.sin(t), .15)) for t in [math.pi * k / 6 for k in range(7)]], .03, 6, 2)
        p.lathe("rose", [(0, 0), (.1, 0), (.1, .02), (0, .02)], 12, M=M @ xf((s * .5, .0, .135), (90, 0, 0)))
    # The smile is the mouth of the pipe: a half round, and black.
    lip = [(math.cos(t) * .42, -.06 + math.sin(t) * .46) for t in [-math.pi * k / 12 for k in range(13)]]
    p.plate("black", lip, .03, bevel=.004, M=M @ xf((0, 0, .15)))
    p.tube("gold_d", [M @ Vector((x, y, .165)) for x, y in lip] + [M @ Vector((lip[0][0], lip[0][1], .165))], .04, 7, 1)
    return [p]


@model("hf_cap")
def _():
    """Coach Dash's cap, from the show's pictures (Hurricane Fluttershy): a dark blue crown with a white front, a button,
    and a long white peak. Origin where it sits on the head, its peak toward +z. .5 across."""
    p = Part("Cap", sharp=50)
    p.lathe("night_d", [(0, .185), (.09, .175), (.17, .135), (.225, .06), (.24, -.02), (.232, -.03), (0, -.02)], 26)
    p.ball("white", (.03, .016, .03), (0, .19, 0), seg=10, rings=5)
    # The white of its front, a shell over the crown.
    p.ball("white", (.17, .125, .06), (0, .045, .185), seg=16, rings=9, rot=(-24, 0, 0))
    out = []
    for i in range(15):
        a = math.pi * i / 14
        out.append((math.cos(a) * .215, .10 + math.sin(a) * .25))
    p.plate("white", out, .018, (0, -.012, .06), (90, 0, 0), bevel=.005)
    return [p]
