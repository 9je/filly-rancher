"""Rarity's needlework and Maud's stage (game/world/rarity_thread.gd, maud_set.gd). Run by build_game_props.py, in its namespace."""


@model("rr_spool")
def _():
    """A wooden spool as tall as a pony's chest; tint is the thread."""
    p = Part("Spool", sharp=50)
    for y in (.0, .96):
        p.lathe("wood_l", [(.0, y), (.44, y), (.47, y + .04), (.47, y + .1), (.42, y + .15), (.0, y + .15)], 24)
        p.disc("wood_d", .1, .02, (0, y + .15 if y else y, 0), seg=14, bevel=.004)
    prof = [(.0, .13)]
    for k in range(13):
        y = .16 + .06 * k
        r = .335 + .02 * math.sin(math.pi * k / 12)
        prof += [(r, y), (r + .022, y + .03)]
    p.lathe("tint", prof + [(.34, .95), (.0, .95)], 24)
    return [p]


@model("rr_pins")
def _():
    """A tomato pincushion the size of a hassock, and some very long pins."""
    p = Part("Cushion", sharp=70)
    p.lathe("red", [(.0, .0), (.3, .0), (.46, .14), (.48, .28), (.36, .43), (.12, .46), (.0, .42)], 24, wave=.05, waves=8)
    for k in range(6):
        a = math.tau * k / 6
        p.leaf("pine", .24, .1, (0, .45, 0), (0, k * 60, 0), bend=.5)
    rng = random.Random(5)
    for k, c in enumerate(("sun", "violet", "sky", "pink", "white")):
        a = math.tau * k / 5 + .3
        x, z = .22 * math.cos(a), .22 * math.sin(a)
        p.tube("gun_l", [(x, .38, z), (x * 1.9, .86 + .1 * rng.random(), z * 1.9)], .012, 6, smooth=1)
        p.ball(c, .05, (x * 1.95, .9 + .05, z * 1.95), seg=12, rings=8)
    return [p]


@model("rr_line")
def _():
    """Two forked posts and a line, 5.4 apart along x, at 3.1; pegs on it."""
    p = Part("Line", sharp=45)
    for s in (-1, 1):
        p.beam("wood_d", (s * 2.7, -.3, 0), (s * 2.75, 3.2, 0), .13, .13, bevel=.03)
        p.beam("wood_d", (s * 2.74, 2.8, 0), (s * 3.05, 3.4, 0), .08, .08, bevel=.02)
    p.tube("cream", [(-2.75, 3.15, 0), (0, 3.06, 0), (2.75, 3.15, 0)], .02, 7, 4)
    for x in (-2.2, -.75, .75, 2.2):
        p.box("crust_l", (.06, .2, .07), (x, 3.06, 0), bevel=.012)
    return [p]


@model("md_stage")
def _():
    """Two crates and a rug: 2.2 wide, .32 high. The house is at +z."""
    p = Part("Stage", sharp=40)
    for s in (-1, 1):
        p.box("wood", (1.1, .3, 1.5), (s * .56, .15, 0), (0, s * 1.5, 0), bevel=.02)
        for z in (-.5, -.17, .17, .5):
            p.box("wood_l", (1.12, .03, .3), (s * .56, .305, z), (0, s * 1.5, 0), bevel=.01)
        p.box("wood_d", (.08, .3, .06), (s * .1, .15, .76), bevel=.01)
        p.box("wood_d", (.08, .3, .06), (s * 1.02, .15, .76), bevel=.01)
    p.disc("violet_d", .62, .02, (0, .325, .02), seg=26, bevel=.006)
    p.disc("violet", .5, .02, (0, .333, .02), seg=26, bevel=.006)
    return [p]


@model("md_mic")
def _():
    """A microphone on a stand, 1 m, bent toward -z. She does not touch it."""
    p = Part("Mic", sharp=55)
    p.lathe("gun_d", [(.0, .0), (.17, .0), (.17, .025), (.05, .05), (.0, .05)], 20)
    p.tube("gun_l", [(0, .04, 0), (0, .86, 0)], .016, 8, smooth=1)
    p.tube("gun_l", [(0, .84, 0), (0, .93, -.03), (0, .98, -.1)], .014, 8)
    p.ball("gun_l", (.05, .05, .06), (0, 1.0, -.15), (20, 0, 0), seg=14, rings=9)
    p.ring("gun_d", .05, .008, (0, 1.0, -.13), (70, 0, 0), seg=16)
    return [p]


def _book(p, col, x, y, z, ry, s=1.0):
    """A closed book lying flat, clasp and star."""
    p.box(col, (.42 * s, .03, .54 * s), (x, y + .015, z), (0, ry, 0), bevel=.008)
    p.box("cream", (.38 * s, .07, .5 * s), (x, y + .06, z), (0, ry, 0), bevel=.004)
    p.box(col, (.42 * s, .03, .54 * s), (x, y + .11, z), (0, ry, 0), bevel=.008)


@model("tw_diary")
def _():
    """Twilight's diary, lying in the grass."""
    p = Part("Diary", sharp=40)
    _book(p, "violet", 0, .02, 0, 0)
    p.plate("pink", star_pts(.11, .05), .02, (0, .147, 0), (-90, 0, 0))
    return [p]


@model("open_book")
def _():
    """A book open in the middle, lying on its back: 1.0 wide, .62 along z, whoever reads it at +z. Pages swell up from
    the fold and fall off to the edges; lines of writing on them; tint is the cover, a gold star on its back."""
    p = Part("Book", sharp=45)
    n = 9
    def rise(t):
        return .03 + .085 * math.sin(math.pi * min(1.0, t * 1.25 + .08)) * (1 - .45 * t)
    for s in (-1, 1):
        p.box("tint", (.5, .025, .66), (s * .255, .012, 0), (0, 0, s * 3), bevel=.008)
        verts, faces, keys = [], [], []
        for i in range(n + 1):
            t = i / n
            x = s * (.012 + .46 * t)
            for z in (-.29, .29):
                verts += [(x, .026, z), (x, rise(t), z)]
        for i in range(n):
            q, r = i * 4, (i + 1) * 4
            quads = [(q + 1, q + 3, r + 3, r + 1), (q, q + 1, r + 1, r), (q + 2, r + 2, r + 3, q + 3)]
            for k, f in enumerate(quads):
                faces.append(list(f) if s > 0 else list(f)[::-1])
                keys.append("paper" if k == 0 else "paper_d")
        e = n * 4
        faces.append([e, e + 1, e + 3, e + 2] if s > 0 else [e + 2, e + 3, e + 1, e])
        keys.append("paper_d")
        p.add(verts, faces, keys)
        for j in range(6):
            z = -.2 + .078 * j
            if s < 0 and j < 2:
                continue
            last = .62 if j in (3, 5) else .86
            p.tube("violet_d", [(s * (.012 + .46 * t), rise(t) + .002, z) for t in (.16, .32, .5, last)], .007, 4)
    p.plate("sun", star_pts(.1, .045), .012, (-.24, rise(.5) + .004, -.165), (-90, 0, 4))
    p.plate("sun", star_pts(.13, .055), .02, (.25, -.006, 0), (90, 0, 0))
    p.box("tint", (.05, .03, .66), (0, .012, 0), bevel=.008)
    return [p]


@model("tw_box")
def _():
    """A box somepony buried: ten of the same diary, stacked. .9 wide."""
    p = Part("Box", sharp=40)
    p.box("wood_d", (1.06, .05, .8), (0, .03, 0), bevel=.01)
    for s in (-1, 1):
        for y in (.13, .31):
            p.box("wood" if y < .2 else "wood_l", (1.06, .16, .05), (0, y, s * .39), (0, 0, s * .6), bevel=.012)
            p.box("wood_l" if y < .2 else "wood", (.05, .16, .74), (s * .505, y, 0), bevel=.012)
    for k in range(10):
        x = -.24 if k % 2 else .24
        _book(p, "violet" if k % 3 else "violet_d", x, .06 + .13 * (k // 2) * .8, .01 * (k % 3 - 1), (k * 37) % 13 - 6)
    p.plate("pink", star_pts(.1, .045), .02, (-.24, .06 + .52 * .8 + .128, 0), (-90, 0, 0))
    p.plate("pink", star_pts(.1, .045), .02, (.24, .06 + .52 * .8 + .128, 0), (-90, 0, 0))
    return [p]


@model("tw_mound")
def _():
    """Fresh earth over something, patted flat, with a hoofprint on it."""
    p = Part("Mound", sharp=80)
    p.lathe("mesa_d", [(.0, .2), (.3, .185), (.55, .11), (.74, .0), (.74, -.1)], 22, wave=.06, waves=5)
    rng = random.Random(4)
    for k in range(9):
        a = math.tau * k / 9
        r = .72 + .12 * rng.random()
        p.rock("mesa_d", (.1, .07, .09), (r * math.cos(a), .02, r * math.sin(a)), (0, k * 40, 0), seed=k)
    p.ring("crust_d", .13, .025, (0, .195, 0), seg=18)
    return [p]


@model("rr_cloth")
def _():
    """A cloth 12 by 8.4 lying flat, lace round it, two corners folded over; tint is the cloth, tint2 its running stitch."""
    p = Part("Cloth", sharp=30)

    def scallop(w, d, r, n):
        out = []
        for x0, z0, x1, z1 in ((-w, -d, w, -d), (w, -d, w, d), (w, d, -w, d), (-w, d, -w, -d)):
            L = math.hypot(x1 - x0, z1 - z0)
            k = max(3, round(L / n))
            ux, uz = (x1 - x0) / L, (z1 - z0) / L
            for i in range(k):
                for j in range(5):
                    a = math.pi * j / 5
                    m = L * (i + .5 - .5 * math.cos(a)) / k
                    o = r * math.sin(a)
                    out.append((x0 + ux * m + uz * o, z0 + uz * m - ux * o))
        return out

    p.plate("white", scallop(6.0, 4.2, .2, .5), .02, (0, .012, 0), (-90, 0, 0), bevel=.004)
    p.plate("tint", [(-6, -4.2), (6, -4.2), (6, 4.2), (-6, 4.2)], .02, (0, .026, 0), (-90, 0, 0), bevel=.004)
    for s in (-1, 1):
        for k in range(24):
            p.box("pink_l", (.28, .012, .05), (-5.75 + .5 * k, .038, s * 3.95), bevel=.004)
        for k in range(16):
            p.box("pink_l", (.05, .012, .28), (s * 5.75, .038, -3.75 + .5 * k), bevel=.004)
    # Creases where it was folded, each a low soft ridge.
    for x in (-3.0, 0, 3.0):
        p.box("tint", (.05, .016, 8.3), (x, .034, 0), bevel=.007)
    p.box("tint", (11.9, .016, .05), (0, .034, 0), bevel=.007)
    return [p]
