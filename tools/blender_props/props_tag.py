# Run by build_game_props.py. Tumble's own tag (world/tumble_paper.gd).


@model("paper_tag")
def _():
    """The tag Tumble made for herself: a torn bit of paper on a blue thread, and on it, in crayon, the smiling
    sun of Sunny Acres as a foal draws it. The size and the place of home_tag; its face +z, its middle the origin."""
    p = Part("Card", sharp=50)
    rng = random.Random(7)
    edge = []
    for x0, y0, x1, y1, n in ((-.19, -.2, .17, -.24, 6), (.17, -.24, .2, .2, 6), (.2, .2, -.16, .235, 6), (-.16, .235, -.19, -.2, 6)):
        for k in range(n):
            u = k / n
            edge.append((x0 + (x1 - x0) * u + rng.uniform(-.012, .012), y0 + (y1 - y0) * u + rng.uniform(-.012, .012)))
    p.plate("paper", edge, .016, bevel=.003)
    z = .012

    def crayon(key, pts, r=.011):
        p.tube(key, [(x + rng.uniform(-.004, .004), y + rng.uniform(-.004, .004), z) for x, y in pts], r, 5, 2)

    cx, cy, R = .0, -.03, .088
    # Round and nearly round again: it does not quite meet.
    crayon("sun_d", [(cx + math.sin(a) * R * (1 + .05 * math.sin(a * 2.3)), cy + math.cos(a) * R) for a in [math.radians(18 * k) for k in range(23)]], .013)
    p.plate("sun", [(cx + math.sin(a) * R * .93, cy + math.cos(a) * R * .93) for a in [math.tau * k / 18 for k in range(18)]], .006, (0, 0, .010), bevel=.001)
    for k in range(9):
        a = math.tau * k / 9 + rng.uniform(-.1, .1)
        n = rng.uniform(.035, .062)
        crayon("orange" if k % 3 == 0 else "sun_d", [(cx + math.sin(a) * (R + .022), cy + math.cos(a) * (R + .022)), (cx + math.sin(a + .05) * (R + .022 + n), cy + math.cos(a + .05) * (R + .022 + n))])
    z = .02
    for s in (-1, 1):
        crayon("blue_d", [(cx + s * .034, cy + .036), (cx + s * .032, cy + .012)], .009)
    # The smile is too big for the face.
    crayon("red", [(cx + math.sin(a) * .066, cy + .012 - math.cos(a) * .062) for a in [math.radians(x) for x in (-82, -55, -28, 0, 28, 55, 70)]], .009)
    for sx in (-1, 1):
        p.tube("blue", [(0, .19, .02), (sx * .05, .28, .02), (sx * .14, .44, -.05), (sx * .2, .56, -.16)], .009, 6, 3)
    p.ball("blue", (.022, .018, .014), (0, .19, .02), seg=8, rings=5)
    return [p]


@model("sun_badge")
def _():
    """Sunny Acres' smiling sun by itself, 1 in the round, to hang on whatever is theirs. Flat, its face +z, its back at z 0."""
    p = Part("Badge", sharp=50)
    sunface(p, (0, 0, .02), 1.0)
    return [p]


@model("heist_cover_slip")
def _():
    """heist_cover when its two middle nails have come out: it hangs from the outer two like a hammock, and over
    the edge of it you see the top of what he drew (the house, and nothing of what is under it). What is left to
    read on it is NOT A. Origin as heist_cover."""
    p = Part("Cover", sharp=70)
    nx, ny = 46, 14
    v, f = [], []
    for j in range(ny + 1):
        t = j / ny
        for i in range(nx + 1):
            x = -2.4 + 4.8 * i / nx
            k = max(0.0, 1.0 - (x / 2.26) ** 2)
            top = 2.78 - 1.17 * k - .16 * max(0.0, abs(x) - 2.26)
            low = .3 + .05 * math.sin(x * 2.3 + .6) - .26 * k
            # The slack of it lies in folds across the middle.
            fold = math.sin(x * 9.0 + .7 * math.sin(x * 2.1)) * (.012 + .022 * t) + .022 * k * math.sin(t * 15.0 + abs(x) * 2.2) * (1 - t)
            v.append(Vector((x * (1 - .02 * t), top + (low - top) * t, .2 + .07 * t + .05 * k + fold)))
    for j in range(ny):
        for i in range(nx):
            a = j * (nx + 1) + i
            f.append([a, a + nx + 1, a + nx + 2, a + 1])
    p.add(v, f, "cream")
    for x in (-2.25, 2.28):
        p.ball("gun", (.045, .045, .03), (x, 2.76, .24))
    word = Part("Word", sharp=60)
    for row, (text, x0, y0, h) in enumerate((("NOT", -.95, .72, .5), ("A", .75, .7, .46))):
        for k, c in enumerate(text):
            for line in SCRAWL[c]:
                pts = [(x0 + k * .52 + a * .4, y0 + b * h + .03 * math.sin(k * 5 + row)) for a, b in line]
                word.tube("red", [(x, y, .36) for x, y in pts], .03, 6, 2)
    return [p, word]
