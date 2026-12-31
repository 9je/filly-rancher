"""The deep wood's hydra and organ, the caves' geode, the beach's turtles (game/world/everfree_hydra.gd, everfree_organ.gd,
caves_roll.gd, beach_turtles.gd). Run by build_game_props.py, in its namespace.

Looked at 2026-12-30 (mlp.fandom.com galleries, for looking only):
"Feeling Pinkie Keen" 115 to 139: a hydra the brown of old gold, four long plain necks as thick as trees out of one round body with
a yellow belly and orange spines on its tail; flat heads, a black scowl drawn across green eyes, two red frills like torn leaves
where ears would be, dark red mouths; the smallest head is always the last to roar. A mud colored bog, stones, reeds, frogs in a
cart. Then a cliff of slate blue rock, and grass topped columns to hop across.
"Castle Mane-ia" 190 to 197, 268 to 276: a hall as black as a cupboard, a purple carpet up steps, and at the end an organ of gold,
its pipes spread like a fan; two rows of keys, pale panels with brown flowers over them, blue knobs at the sides; somepony in a dark
hooded cloak on the stool. Wall lamps are pony's legs holding torches.
"Maud Pie (episode)": gray boulders come down a rock farm's hill, and Maud goes through one with her hooves.
"""


def _frill(p, at, side, s=1.0, key="red", dark="red_d"):
    """A red frill for an ear: a torn leaf of four points, out from the head and back."""
    pts = [(0, -.10), (.30, -.34), (.34, -.12), (.72, -.20), (.56, .02), (.96, .16), (.52, .20), (.60, .44), (.22, .26), (0, .14)]
    p.plate(key, [(x * s, y * s) for x, y in pts], .07 * s, at, (0, 28 if side > 0 else 152, 0), .02)
    p.plate(dark, [(x * s * .55 + .02, y * s * .5) for x, y in pts], .10 * s, at, (0, 28 if side > 0 else 152, 0), .02)


@model("hy_head")
def _():
    """One head of the hydra: 2.5 long, its face to +z, the neck goes in at the origin from below and behind. Parts: Head; Jaw (about
    y -.10, z .25); Lids (what shuts its eyes); Brow."""
    h = Part("Head", sharp=62)
    h.tube("crust_d", [(0, -.55, -.45), (0, -.1, -.22), (0, .18, .25), (0, .20, .85), (0, .10, 1.45), (0, .05, 1.78)], [.55, .60, .66, .66, .56, .34], 16, 4, .78)
    h.tube("crust", [(0, .42, .05), (0, .50, .7), (0, .36, 1.4)], [.30, .36, .24], 12, 3, .5)
    # The mouth's roof, dark red, and four teeth.
    h.ball("blood_d", (.50, .10, .78), (0, -.13, .98), (3, 0, 0), 16, 6)
    for s in (-1, 1):
        for z, r in ((1.50, .075), (1.12, .055)):
            h.tube("white", [(s * (.36 if z < 1.3 else .27), -.12, z), (s * (.37 if z < 1.3 else .28), -.40, z + .02)], (r, .008), 7, 2)
        h.ball("black", (.055, .04, .05), (s * .17, .25, 1.72), (0, 0, 0), 8, 5)
        # Eyes: lime, with a slit.
        h.ball("cactus_l" if "cactus_l" in PAL else "leaf_l", (.20, .19, .24), (s * .47, .44, .72), (0, s * 40, 0), 14, 9)
        h.ball("black", (.045, .13, .10), (s * .60, .44, .84), (0, s * 40, 0), 8, 6)
        h.ball("white", (.03, .035, .03), (s * .60, .52, .92), (0, s * 40, 0), 6, 4)
        _frill(h, (s * .52, .22, .10), s, 1.05)
        for k in range(3):
            h.ball("crust", (.09, .05, .11), (s * (.30 + .1 * k), .02 + .06 * k, 1.35 - .26 * k), (0, s * 30, 0), 8, 5)
    j = Part("Jaw", pivot=(0, -.10, .22), sharp=62)
    j.tube("crust_d", [(0, -.16, .12), (0, -.26, .7), (0, -.24, 1.25), (0, -.20, 1.58)], [.36, .50, .42, .24], 14, 3, .5)
    j.tube("sun_d", [(0, -.34, .2), (0, -.42, .7), (0, -.36, 1.3)], [.22, .34, .24], 12, 3, .4)
    j.ball("cherry", (.34, .06, .62), (0, -.10, .86), (2, 0, 0), 14, 5)
    j.ball("pink_d", (.15, .05, .46), (0, -.05, .92), (2, 0, 0), 10, 5)
    for s in (-1, 1):
        j.tube("white", [(s * .25, -.14, 1.34), (s * .25, .10, 1.36)], (.06, .008), 7, 2)
    b = Part("Brow", pivot=(0, .62, .8), sharp=50)
    for s in (-1, 1):
        # Down toward the nose: it is always cross.
        b.plate("black", [(-.28, .07), (.30, -.10), (.34, .02), (.02, .16), (-.26, .18)] if s < 0 else [(.28, .07), (-.30, -.10), (-.34, .02), (-.02, .16), (.26, .18)], .12, (s * .47, .60, .84), (-18, s * 38, 0), .03)
    l = Part("Lids", pivot=(0, .44, .72), sharp=62)
    for s in (-1, 1):
        l.ball("crust_d", (.225, .215, .265), (s * .47, .44, .72), (0, s * 40, 0), 14, 9)
        l.tube("mahog_d", [(s * .42, .40, .985), (s * .60, .36, .93), (s * .70, .40, .78)], .018, 5, 2)
    return [h, j, b, l]


@model("hy_neck")
def _():
    """A length of its neck, 1 high from the origin along y and 1 across: twelve to a neck, each a little into the next. The belly side,
    yellow, is to +z."""
    p = Part("Neck", sharp=80)
    p.lathe("crust_d", [(0, -.18), (.40, -.12), (.49, .12), (.50, .5), (.49, .88), (.40, 1.12), (0, 1.18)], 14)
    p.ball("sun_d", (.33, .40, .22), (0, .5, .33), (0, 0, 0), 12, 7)
    p.ball("crust", (.13, .10, .05), (.30, .62, -.38), (0, 218, 0), 8, 5)
    p.ball("crust", (.10, .08, .05), (-.38, .30, -.28), (0, 126, 0), 8, 5)
    return [p]


@model("hy_body")
def _():
    """What the four necks come out of: 5.6 high, 6 across, its front to +z, y 0 the ground. Parts: Body; Tail (about y 1.5, z -2.3);
    FootL and FootR (about y 2.2, x -+2.2)."""
    b = Part("Body", sharp=64)
    b.ball("crust_d", (2.75, 2.9, 2.6), (0, 2.75, 0), (0, 0, 0), 22, 14)
    b.ball("crust_d", (2.1, 1.3, 1.7), (0, 5.0, .15), (0, 0, 0), 18, 9)
    for i in range(6):
        y = 4.9 - .8 * i
        w = 1.75 - .16 * abs(i - 2.6)
        z = [1.55, 2.0, 2.32, 2.42, 2.28, 1.8][i]
        b.ball("sun_d" if i % 2 else "sun", (w, .52, .42), (0, y, z), (-22 + 13 * i, 0, 0), 16, 7)
    rng = random.Random(9)
    for k in range(16):
        a, y = rng.uniform(1.0, 5.3), rng.uniform(1.6, 5.0)
        r = 2.78 * math.sqrt(max(.05, 1 - ((y - 2.75) / 2.9) ** 2))
        b.ball("crust" if k % 3 else "mahog", (.34, .26, .10), (math.sin(a) * r, y, math.cos(a) * r * .94), (0, math.degrees(a), 0), 10, 5)
    t = Part("Tail", pivot=(0, 1.5, -2.3), sharp=64)
    t.tube("crust_d", [(0, 1.9, -1.9), (0, 1.1, -3.4), (.5, .6, -5.0), (.2, .7, -6.6), (-.6, 1.5, -7.8)], [1.5, 1.15, .82, .5, .08], 14, 4)
    for i in range(6):
        u = i / 5
        z = -2.6 - 4.6 * u
        y = [2.85, 2.25, 1.75, 1.5, 1.35, 1.6][i]
        t.plate("orange", [(-.34, 0), (.34, 0), (-.18, .85 - .1 * i)], .12, ((.0, .1, .3, .5, .35, .0)[i], y, z), (0, 90, 0), .03)
    out = [b, t]
    for s, nm in ((-1, "FootL"), (1, "FootR")):
        f = Part(nm, pivot=(s * 2.0, 2.2, .3), sharp=64)
        f.tube("crust_d", [(s * 1.9, 2.5, .2), (s * 2.35, 1.4, .5), (s * 2.35, .5, .7)], [1.15, .95, .82], 14, 3)
        f.ball("crust_d", (.98, .42, 1.25), (s * 2.38, .38, 1.15), (0, 0, 0), 16, 8)
        for k in (-1, 0, 1):
            f.ball("crust_d", (.34, .30, .46), (s * 2.38 + .58 * k, .26, 2.15 - .12 * abs(k)), (0, k * 14, 0), 11, 7)
            f.tube("tint_l", [(s * 2.38 + .62 * k, .28, 2.46 - .12 * abs(k)), (s * 2.38 + .70 * k, .10, 2.84 - .12 * abs(k))], (.15, .02), 8, 2)
        out.append(f)
    return out


@model("hy_pillar")
def _():
    """A column of slate with grass on it, to hop across: 1.35 round, its top at y 0 and 26 m of it below. "Cap" is the grass."""
    p = Part("Rock", sharp=34)
    rng = random.Random(23)
    n = 11
    rows = [(0, 1.32), (-.7, 1.22), (-2.2, 1.02), (-5, 1.10), (-9, .96), (-14, 1.15), (-20, 1.35), (-26, 2.0)]
    v, f, ks = [], [], []
    for y, r in rows:
        for i in range(n):
            a = math.tau * i / n
            q = r * (1 + rng.uniform(-.10, .10))
            v.append((math.sin(a) * q, y + (rng.uniform(-.3, .3) if y < -.1 else 0), math.cos(a) * q))
    for k in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            f.append([k * n + i, (k + 1) * n + i, (k + 1) * n + j, k * n + j])
            ks.append(("stone_d" if "stone_d" in PAL else "gun") if (i + k) % 3 else ("stone" if "stone" in PAL else "gun_l"))
    f.append([i for i in range(n)])
    ks.append("leaf_d")
    p.add(v, f, ks)
    c = Part("Cap", sharp=60)
    c.lathe("leaf_d", [(0, .10), (.9, .09), (1.30, .03), (1.42, -.14), (1.36, -.24)][::-1], 18, wave=.07, waves=9)
    for k in range(5):
        a = k * 1.9
        grass_tuft(c, (math.sin(a) * .95, .04, math.cos(a) * .95), .34, 5, k, "leaf")
    return [p, c]


@model("hy_frog")
def _():
    """A frog the size of a cabbage, .5 long, its face to +z, sitting."""
    p = Part("Frog", sharp=62)
    p.ball("cactus", (.20, .16, .25), (0, .17, 0), (-16, 0, 0), 14, 8)
    p.ball("mint", (.165, .11, .19), (0, .12, .07), (-10, 0, 0), 12, 7)
    p.ball("cactus", (.19, .11, .15), (0, .27, .17), (0, 0, 0), 14, 7)
    p.tube("cactus_d", [(-.15, .245, .25), (0, .225, .325), (.15, .245, .25)], .012, 5, 3)
    for s in (-1, 1):
        p.ball("cactus", .07, (s * .11, .36, .15), seg=9, rings=6)
        p.ball("white", .056, (s * .118, .372, .178), seg=9, rings=6)
        p.ball("black", (.026, .034, .02), (s * .122, .376, .226), seg=7, rings=5)
        p.ball("cactus_d", (.10, .09, .17), (s * .20, .10, -.07), (0, s * 18, 0), 10, 6)
        p.ball("cactus", (.055, .025, .11), (s * .24, .025, .08), (0, s * 24, 0), 9, 5)
        p.tube("cactus", [(s * .13, .16, .15), (s * .16, .03, .21)], (.04, .03), 7, 2)
        p.ball("cactus_l" if "cactus_l" in PAL else "leaf_l", (.05, .02, .06), (s * .07, .325, -.05), (20, 0, 0), 7, 4)
    return [p]


@model("hy_crate")
def _():
    """Fluttershy's box of frogs: 1.1 wide, open on top, a paper frog on the front, air holes, a rope handle each side."""
    p = Part("Crate", sharp=40)
    for y in (.13, .36, .59):
        for s in (-1, 1):
            p.box("plank" if y != .36 else "plank_l", (1.1, .20, .06), (0, y, s * .36), bevel=.02)
            p.box("plank" if y == .36 else "plank_d", (.06, .20, .70), (s * .52, y, 0), bevel=.02)
    p.box("plank_d", (1.0, .05, .66), (0, .03, 0), bevel=.01)
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.box("wood_d", (.08, .74, .08), (sx * .50, .37, sz * .34), bevel=.02)
        p.tube("yarn", [(sx * .56, .56, -.16), (sx * .68, .44, 0), (sx * .56, .56, .16)], .025, 6, 3)
    p.ball("cactus", (.17, .13, .02), (0, .36, .40), (0, 0, 0), 14, 7)
    for s in (-1, 1):
        p.ball("cactus", (.06, .06, .02), (s * .09, .48, .40), seg=9, rings=5)
        p.ball("black", (.02, .025, .015), (s * .09, .485, .42), seg=6, rings=4)
    return [p]


@model("or_organ")
def _():
    """The organ under the castle: 7 wide, 7.4 high, the keys to +z. Parts: Case; Pipes (gold, spread like a fan); Keys (the white and
    the black of both rows, about y 1.2, z 1.25); Glow (two candles)."""
    c = Part("Case", sharp=40)
    c.box("night_d", (4.6, .30, 1.7), (0, .15, .1), bevel=.05)
    c.box("mahog_d", (4.2, 1.9, .9), (0, 1.1, -.35), bevel=.06)
    c.box("mahog", (2.5, .16, .72), (0, 1.02, .42), bevel=.04)
    c.box("mahog", (2.3, .14, .50), (0, 1.30, .28), bevel=.04)
    # The front over the keys: a curled head of dark blue wood, pale panels with brown flowers.
    c.plate("night", [(-2.3, 0), (2.3, 0), (2.45, .5), (2.1, .95), (1.5, 1.0), (1.25, 1.45), (.7, 1.5), (.42, 1.95), (0, 2.15), (-.42, 1.95), (-.7, 1.5), (-1.25, 1.45), (-1.5, 1.0), (-2.1, .95), (-2.45, .5)], .35, (0, 1.9, -.25), (0, 0, 0), .06)
    for y, w in ((1.72, 1.05), (2.12, .92)):
        for s in (-1, 1):
            c.box("cream", (w, .30, .08), (s * (w * .5 + .04), y, .15), bevel=.03)
            for k in range(3):
                q = s * (w * .5 + .04) + (k - 1) * w * .28
                for a in range(4):
                    c.ball("wood_d", (.055, .03, .015), (q + .045 * math.cos(math.tau * a / 4), y + .045 * math.sin(math.tau * a / 4), .195), (0, 0, 90 * a), 7, 4)
    for s in (-1, 1):
        c.box("blue_d", (.42, .62, .5), (s * 1.62, 1.35, .28), bevel=.05)
        for i in range(2):
            for j in range(3):
                c.ball("sky", (.05, .05, .05), (s * 1.62 + (i - .5) * .18, 1.17 + .18 * j, .56), seg=8, rings=5)
        c.tube("gold", [(s * 1.95, .3, .5), (s * 2.05, 1.6, .35), (s * 1.8, 2.2, .3)], .06, 7, 3)
    # The stool.
    c.lathe("mahog", [(.28, 0), (.10, .10), (.08, .42), (.30, .50)], 14, at=(0, 0, 1.55))
    c.lathe("maroon", [(.38, .50), (.44, .56), (.40, .66), (0, .69)], 16, at=(0, 0, 1.55))
    pi = Part("Pipes", sharp=50)
    n = 15
    for i in range(n):
        u = (i / (n - 1)) * 2 - 1
        a = u * .62
        L = 5.2 - 2.3 * abs(u) ** 1.4 + (.35 if i % 2 else 0)
        r = .17 + .05 * (1 - abs(u))
        x0, y0, z0 = u * 1.75, 2.3, -.62 - .1 * (i % 2)
        M = xf((x0, y0, z0), (0, 0, -math.degrees(a)))
        pi.lathe("gold", [(r * .35, -.5), (r, 0), (r, L * .9), (r * 1.18, L * .93), (r * 1.18, L), (r * .8, L), (r * .75, L * .8)], 10, M=M,
                 keys=["gold_d", "gold" if i % 2 else "gold_l", "gold_l", "gold_l", "gold_d", "black"])
    for s in (-1, 1):
        pi.tube("gold_d", [(s * .1, 3.0, -.38), (s * 1.6, 3.15, -.38), (s * 2.6, 3.6, -.40)], .07, 7, 3)
    k = Part("Keys", pivot=(0, 1.2, 1.0), sharp=40)
    for row, (y, z, w) in enumerate(((1.13, .62, 2.2), (1.40, .42, 2.0))):
        m = 22
        for i in range(m):
            k.box("white", (w / m * .88, .05, .30), (-w * .5 + w * (i + .5) / m, y, z), bevel=.008)
        for i in range(m - 1):
            if i % 7 not in (2, 6):
                k.box("black", (w / m * .5, .06, .17), (-w * .5 + w * (i + 1) / m, y + .04, z - .07), bevel=.008)
    g = Part("Glow")
    for s in (-1, 1):
        c.tube("gold", [(s * 1.35, 2.0, .15), (s * 1.42, 2.12, .5), (s * 1.42, 2.3, .5)], .035, 6, 2)
        c.lathe("white", [(.06, 2.3), (.055, 2.62), (0, 2.64)], 9, at=(s * 1.42, 0, .5))
        g.ball("lamp", (.045, .10, .045), (s * 1.42, 2.75, .5), seg=8, rings=6)
    return [c, pi, k, g]


@model("or_cloak")
def _():
    """A dark hooded cloak as it sits over a pony on the stool, or over nopony: 1.75 high, open in front (+z). The hood is empty black."""
    p = Part("Cloak", sharp=66)
    p.lathe("night_d", [(.78, 0), (.70, .25), (.52, .75), (.40, 1.08), (.34, 1.2)], 20, wave=.06, waves=7)
    p.ball("night_d", (.44, .46, .50), (0, 1.38, .02), (-12, 0, 0), 18, 11)
    p.tube("night_d", [(0, 1.62, -.10), (0, 1.86, -.34), (0, 1.80, -.62)], [.30, .17, .03], 10, 3)
    p.ball("black", (.31, .34, .16), (0, 1.33, .40), (-8, 0, 0), 16, 9)
    p.ring("night", .335, .045, (0, 1.34, .42), (82, 0, 0), 20, 6)
    p.tube("night", [(-.05, 1.0, .36), (-.02, .8, .44), (-.1, .6, .5)], .03, 6, 2)
    p.tube("night", [(.05, 1.0, .36), (.05, .75, .45), (.12, .55, .52)], .03, 6, 2)
    return [p]


@model("or_sconce")
def _():
    """A wall lamp that is somepony's foreleg holding a torch: out of a wall at the origin toward +z, .9 long. "Leg" swings about the
    origin; "Fire" is on it."""
    p = Part("Plate", sharp=40)
    p.lathe("gun", [(.24, 0), (.26, .05), (.16, .10), (0, .11)], 14, rot=(90, 0, 0))
    l = Part("Leg", sharp=60)
    l.tube("gun_l", [(0, 0, .05), (0, -.03, .38), (0, .12, .66)], [.10, .085, .095], 11, 3)
    l.ball("gun", (.13, .10, .12), (0, .16, .70), (-30, 0, 0), 12, 7)
    l.tube("wood_d", [(0, -.18, .74), (0, .48, .74)], (.045, .075), 9, 1)
    l.lathe("gun_d", [(.08, .40), (.13, .46), (.12, .56)], 10, at=(0, 0, .74))
    f = Part("Fire", pivot=(0, .55, .74))
    f.ball("lamp", (.11, .22, .11), (0, .74, .74), seg=10, rings=8)
    return [p, l, f]


@model("or_hatch")
def _():
    """A trapdoor in a stone floor: 2.4 square, two leaves that drop. Parts: Rim; LeafL and LeafR (about x -+1.2)."""
    r = Part("Rim", sharp=30)
    for s in (-1, 1):
        r.box("gun", (2.8, .10, .20), (0, .05, s * 1.30), bevel=.03)
        r.box("gun", (.20, .10, 2.4), (s * 1.30, .05, 0), bevel=.03)
    out = [r]
    for s, nm in ((-1, "LeafL"), (1, "LeafR")):
        l = Part(nm, pivot=(s * 1.2, .05, 0), sharp=30)
        for k in range(3):
            l.box("mahog_d" if k % 2 else "mahog", (.38, .07, 2.36), (s * (1.0 - .39 * k), .05, 0), bevel=.02)
        for z in (-.7, .7):
            l.box("gun_d", (1.1, .04, .14), (s * .62, .095, z), bevel=.015)
        l.ring("gold_d", .12, .022, (s * .25, .11, 0), (0, 0, 0), 12, 5)
        out.append(l)
    return out


@model("cv_geode")
def _():
    """A round gray rock 1 across its half (2 in all), as Maud likes them: dimpled all over, one thin bright crack."""
    p = Part("Geode", sharp=48)
    rng = random.Random(77)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    dents = [Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized() for _ in range(22)]
    for v in bm.verts:
        d = v.co.normalized()
        k = max((d.dot(q) for q in dents))
        v.co = d * (1.0 - .16 * max(0, (k - .90) / .10) + rng.uniform(-.015, .015))
    vs = [tuple(v.co) for v in bm.verts]
    bm.verts.ensure_lookup_table()
    fs = [[v.index for v in f.verts] for f in bm.faces]
    ks = []
    for f in bm.faces:
        c = f.calc_center_median().normalized()
        k = max((c.dot(q) for q in dents))
        ks.append("cloud_gd" if k > .965 else ("cloud_g" if k > .90 or rng.random() < .3 else "cloud_gl"))
    bm.free()
    p.add(vs, fs, ks)
    pts = [(math.cos(a) * 1.0 * math.cos(.35 * math.sin(3 * a)), math.sin(.35 * math.sin(3 * a)) * 1.0, math.sin(a) * math.cos(.35 * math.sin(3 * a))) for a in [math.tau * i / 26 for i in range(17)]]
    # On the stone, down into the dents with it.
    pts = [tuple(Vector(q) * (.992 - .16 * max(0, (max(Vector(q).normalized().dot(e) for e in dents) - .90) / .10))) for q in pts]
    p.tube("neon", pts, .02, 5, 1)
    return [p]


@model("cv_geode_half")
def _():
    """Half of it, cut side up: a bowl 1 in radius, gray outside, and violet and teal teeth inside."""
    p = Part("Half", sharp=40)
    p.lathe("cloud_g", [(0, -1.0), (.5, -.88), (.86, -.5), (1.0, 0), (.90, .02), (.74, -.42), (.42, -.70), (0, -.78)], 20,
            keys=["cloud_gd", "cloud_g", "cloud_gl", "white", "violet_d", "violet", "violet_l"])
    rng = random.Random(4)
    for k in range(26):
        a = k * 2.4
        r = .84 * math.sqrt((k + .5) / 26)
        y = -math.sqrt(max(0, .80 - r * r)) * .92
        d = Vector((-math.sin(a) * r, .55 - y * .4, -math.cos(a) * r)).normalized()
        L = rng.uniform(.24, .46)
        q = Vector((math.sin(a) * r, y, math.cos(a) * r))
        p.tube(["violet", "teal", "violet_l", "pink", "violet"][k % 5], [tuple(q), tuple(q + d * L * .7), tuple(q + d * L)], [.075, .07, .008], 6, 1)
    return [p]


@model("tt_turtle")
def _():
    """A turtle just out of its egg, .62 long, its nose to +z, y 0 the sand. Parts: Shell (with the head); FinL, FinR (about x -+.17, z
    .13)."""
    p = Part("Shell", sharp=62)
    p.ball("teal", (.235, .15, .27), (0, .12, -.02), (0, 0, 0), 16, 9)
    p.ball("cream", (.21, .06, .24), (0, .055, -.02), (0, 0, 0), 14, 6)
    p.ring("teal_d", .225, .028, (0, .09, -.02), (0, 0, 0), 18, 6, 1.0)
    for x, z, r in ((0, -.02, .085), (0, .14, .06), (0, -.18, .06), (.12, .07, .055), (-.12, .07, .055), (.12, -.11, .055), (-.12, -.11, .055)):
        y = .12 + .15 * math.sqrt(max(0, 1 - (x / .235) ** 2 - ((z + .02) / .27) ** 2)) - .008
        p.ball("teal_d", (r, .022, r), (x, y, z), (math.degrees((z + .02) * 2.2), 0, math.degrees(-x * 2.6)), 6, 4)
    # A big head, bigger eyes.
    p.tube("cactus", [(0, .10, .20), (0, .15, .30)], (.07, .08), 9, 1)
    p.ball("cactus", (.125, .115, .12), (0, .20, .36), (0, 0, 0), 14, 9)
    p.tube("cactus_d", [(-.05, .165, .465), (0, .152, .48), (.05, .165, .465)], .007, 4, 2)
    for s in (-1, 1):
        p.ball("white", (.047, .06, .035), (s * .072, .225, .425), (0, s * 34, 0), 10, 7)
        p.ball("black", (.030, .042, .02), (s * .078, .225, .450), (0, s * 34, 0), 9, 6)
        p.ball("white", (.011, .014, .01), (s * .082, .245, .468), seg=6, rings=4)
        p.ball("cactus", (.075, .025, .05), (s * .17, .035, -.20), (0, s * -30, 0), 9, 5)
    p.tube("cactus", [(0, .06, -.26), (0, .04, -.35)], (.03, .004), 6, 1)
    out = [p]
    for s, nm in ((-1, "FinL"), (1, "FinR")):
        f = Part(nm, pivot=(s * .16, .07, .13), sharp=60)
        f.ball("cactus", (.15, .028, .062), (s * .27, .05, .11), (0, s * 24, s * -8), 12, 6)
        f.ball("cactus_d", (.05, .032, .03), (s * .27, .056, .11), (0, s * 24, s * -8), 7, 4)
        out.append(f)
    return out


@model("tt_egg")
def _():
    """An egg, .3 high, speckled. Parts: Low; Cap (the top, with the crack's teeth, about y .16)."""
    lo, hi = Part("Low", sharp=50), Part("Cap", pivot=(0, .16, 0), sharp=50)
    n = 14
    zig = lambda i: .16 + (.025 if i % 2 else -.025)
    v = [(math.sin(math.tau * i / n) * .12, zig(i), math.cos(math.tau * i / n) * .12) for i in range(n)]
    w = [(math.sin(math.tau * i / n) * .10, .05, math.cos(math.tau * i / n) * .10) for i in range(n)] + [(0, 0, 0)]
    lo.add(v + w, [[i, n + i, n + (i + 1) % n, (i + 1) % n] for i in range(n)] + [[n + i, 2 * n, n + (i + 1) % n] for i in range(n)], "pearl")
    u = [(math.sin(math.tau * i / n) * .085, .25, math.cos(math.tau * i / n) * .085) for i in range(n)] + [(0, .31, 0)]
    hi.add(v + u, [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)] + [[n + i, n + (i + 1) % n, 2 * n] for i in range(n)], "pearl")
    for k in range(4):
        a = k * 1.7
        lo.ball("mint_d", (.018, .018, .008), (math.sin(a) * .112, .09 + .012 * k, math.cos(a) * .112), (0, math.degrees(a), 0), 6, 4)
        hi.ball("mint_d", (.016, .016, .008), (math.sin(a + 1) * .10, .215, math.cos(a + 1) * .10), (0, math.degrees(a + 1), 0), 6, 4)
    return [lo, hi]


@model("tt_nest")
def _():
    """The hollow they lie in: a ring of dug sand 1.5 round, with a stick fence of driftwood round it and a drawn turtle on a board."""
    p = Part("Nest", sharp=60)
    p.lathe("crust_l", [(.0, .02), (.75, .0), (1.05, .20), (1.35, .16), (1.7, -.04)], 24, wave=.04, waves=7)
    for i in range(9):
        a = math.tau * (i + 1.5) / 11
        x, z = math.sin(a) * 1.75, math.cos(a) * 1.75
        p.tube("plank_d", [(x, -.2, z), (x + .05 * math.sin(i * 3), .55 + .1 * (i % 3), z + .05)], (.05, .035), 6, 1)
    a0, a1 = math.tau * 1.5 / 11, math.tau * 9.5 / 11
    p.tube("yarn", [(math.sin(a0 + (a1 - a0) * t / 16) * 1.76, .42 - .05 * abs(math.sin(math.pi * t / 2)), math.cos(a0 + (a1 - a0) * t / 16) * 1.76) for t in range(17)], .016, 5, 1)
    p.beam("plank_d", (1.7, -.2, 1.35), (1.7, 1.0, 1.35), .08)
    p.box("plank_l", (.8, .5, .05), (1.7, .95, 1.40), (0, 20, 3), bevel=.03)
    p.ball("teal", (.16, .10, .02), (1.70, .95, 1.44), (0, 20, 0), 12, 6)
    p.ball("cactus", (.06, .05, .02), (1.87, .97, 1.38), (0, 20, 0), 9, 5)
    return [p]


@model("or_hall")
def _():
    """The room under the castle: 14 wide (x), 31 long (z 0 to 31), 9.6 high; you come in at z 0. Dark violet stone, pointed arches
    down both sides, a purple carpet with a pale rim, three steps up to where the organ stands (z 22 on, y .9). One draw."""
    p = Part("Hall", sharp=30)
    rng = random.Random(12)
    # The floor: big flags, not two alike.
    for i in range(7):
        for j in range(15):
            p.box("night_d" if (i + j) % 2 else "gun_d", (1.96, .3, 2.02), (-6 + 2 * i, -.15 - .02 * rng.random(), 1 + 2.06 * j), bevel=.03)
    p.box("violet_d", (3.4, .05, 21.4), (0, .02, 10.9), bevel=.01)
    for s in (-1, 1):
        p.box("violet_l", (.14, .06, 21.4), (s * 1.62, .025, 10.9), bevel=.01)
        for k in range(12):
            p.plate("violet", [(-.16, 0), (0, -.16), (.16, 0), (0, .16)], .03, (s * 1.25, .05, 1.2 + 1.75 * k), (90, 0, 0), .004)
    for k in range(3):
        p.box("night", (9.0 - .2 * k, .3, 9.4 - .5 * k), (0, .15 + .3 * k, 21.4 + 4.7 + .25 * k), bevel=.04)
        p.box("violet_d", (3.4, .04, .52), (0, .315 + .3 * k, 21.65 + .5 * k), bevel=.01)
        p.box("violet_d", (3.4, .28, .04), (0, .16 + .3 * k, 21.38 + .5 * k), bevel=.01)
    # Walls and the ends.
    for s in (-1, 1):
        p.box("night_d", (.5, 9.8, 31.6), (s * 7.3, 4.75, 15.5), bevel=.04)
        for k in range(6):
            z = 2.6 + 5.2 * k
            p.lathe("night", [(.62, 0), (.62, .35), (.42, .55), (.40, 5.2), (.55, 5.5), (.62, 5.9)], 10, at=(s * 6.7, 0, z))
            # A rib over the hall, to a point.
            p.tube("night", [(s * 6.7, 5.7, z), (s * 5.6, 7.6, z), (s * 3.2, 8.9, z), (0, 9.5, z)], .30, 7, 4)
            if k < 5:
                zz = z + 2.6
                for y0, r, key in ((0, 1.55, "gun_d"), (.0, 1.25, "black")):
                    pts = [(-r, y0), (r, y0), (r, 3.0)] + [(r * math.cos(a), 3.0 + 1.6 * r / 1.55 * math.sin(a) ** .8) for a in (.4, .8, 1.2)] + [(0, 3.0 + 1.75 * r / 1.55)] + [(-r * math.cos(a), 3.0 + 1.6 * r / 1.55 * math.sin(a) ** .8) for a in (1.2, .8, .4)] + [(-r, 3.0)]
                    p.plate(key, pts, .12 if key == "gun_d" else .16, (s * 7.02, 0, zz), (0, 90, 0), .02)
    for z in (-.25, 31.25):
        p.box("night_d", (15, 9.8, .5), (0, 4.75, z), bevel=.04)
    p.ring("night", 1.9, .22, (0, 2.6, .05), (90, 0, 0), 18, 6)
    p.lathe("black", [(1.8, 0), (1.8, .05), (0, .06)], 18, at=(0, 2.6, .02), rot=(90, 0, 0))
    p.box("black", (15, .4, 31.6), (0, 9.95, 15.5), bevel=.02)
    # Banners between the ribs at the far end: the sun's and the moon's.
    for s, a, b in ((-1, "sun_d", "gold_l"), (1, "blue_d", "pearl")):
        p.plate(a, [(-1.0, 0), (1.0, 0), (1.0, -4.0), (0, -4.8), (-1.0, -4.0)], .06, (s * 5.2, 8.0, 30.9), (0, 180, 0), .01)
        if s < 0:
            p.plate(b, star_pts(.62, .36, 10), .05, (s * 5.2, 6.0, 30.84), (0, 180, 0), .01)
        else:
            p.plate(b, [(.55 * math.cos(t), .55 * math.sin(t)) for t in [math.radians(d) for d in range(60, 301, 20)]] + [(.42 * math.cos(t) + .20, .42 * math.sin(t)) for t in [math.radians(d) for d in range(290, 69, -20)]], .05, (s * 5.2, 6.0, 30.84), (0, 180, 0), .01)
    # Cushions, a heap of them, where whoever drops in lands.
    for k in range(7):
        a = k * 2.4
        p.box(["maroon", "violet", "blue_d", "gold_d", "maroon", "violet", "teal_d"][k], (1.15, .34, .9), (math.sin(a) * .85 * (k > 0), .18 + .14 * (k % 2), 3.2 + math.cos(a) * .8 * (k > 0)), (8 * math.sin(k * 2), k * 40, 7 * math.cos(k)), bevel=.15)
    return [p]


@model("or_key")
def _():
    """One key to stand on: 2 wide, 1.9 deep, .22 high, white with a tinted band and rim; it goes down as you do."""
    p = Part("Key", sharp=36)
    p.box("white", (2.0, .20, 1.9), (0, .10, 0), bevel=.05)
    p.box("tint", (1.72, .05, 1.1), (0, .20, .22), bevel=.02)
    p.box("tint_d", (1.72, .05, .28), (0, .20, -.62), bevel=.02)
    return [p]


@model("wd_scary")
def _():
    """A tree of "Friendship is Magic - Part 2": plum bark, bare arms with claws, and a face. 6 tall, face toward +z about y 2.2.
    Parts: Tree; Scary (lamp eyes, a jagged mouth); Happy (the same eyes, round, and a smile)."""
    t = Part("Tree", sharp=50)
    t.tube("maroon_d", [(0, -.4, 0), (.05, .8, .05), (-.05, 2.2, .1), (.10, 3.8, 0), (-.15, 5.2, -.2), (.1, 6.2, -.3)], [1.0, .78, .82, .62, .40, .16], 11, 3)
    for k in range(6):
        a = k * 1.05 + .3
        t.tube("maroon_d", [(math.cos(a) * .5, .55, math.sin(a) * .5), (math.cos(a) * 1.15, .10, math.sin(a) * 1.15), (math.cos(a) * 1.75, -.25, math.sin(a) * 1.75)], [.34, .24, .08], 7, 2)
    for s in (-1, 1):
        t.tube("maroon_d", [(s * .4, 3.5, 0), (s * 1.5, 4.3, .2), (s * 2.3, 4.0, .7), (s * 2.7, 3.3, 1.1)], [.30, .20, .14, .10], 8, 3)
        for k in range(3):
            t.tube("maroon_d", [(s * 2.7, 3.35, 1.1), (s * (2.6 + .22 * k), 2.95, 1.35 + .10 * (1 - k)), (s * (2.45 + .24 * k), 2.55, 1.4)], [.08, .05, .012], 6, 2)
        t.tube("maroon_d", [(s * .2, 4.8, -.2), (s * .9, 5.7, -.3), (s * 1.0, 6.5, -.1)], [.22, .13, .03], 7, 3)
        # A brow to each eye, and a nose between.
        t.tube("maroon", [(s * .78, 3.05, .62), (s * .45, 2.98, .92), (s * .12, 2.72, 1.02)], [.07, .11, .08], 7, 2)
    t.tube("maroon", [(0, 2.7, .88), (.02, 2.35, 1.16), (0, 2.1, .92)], [.08, .17, .10], 8, 3)
    sc = Part("Scary", sharp=40)
    hp = Part("Happy", sharp=40)
    for s in (-1, 1):
        sc.plate("lamp", [(-.24 * s, .02), (.22 * s, .20), (.20 * s, -.10), (-.10 * s, -.14)][::s], .05, (s * .40, 2.66, .90), (0, s * 18, 0), .01)
        sc.ball("black", (.045, .06, .03), (s * .39, 2.67, .955), seg=8, rings=5)
        hp.ball("lamp", (.19, .23, .06), (s * .38, 2.68, .90), (0, s * 18, 0), 14, 8)
        hp.ball("black", (.09, .12, .04), (s * .35, 2.66, .955), (0, s * 18, 0), 12, 7)
        hp.ball("white", (.035, .04, .02), (s * .35 + .03, 2.72, .995), seg=8, rings=5)
    top = [(-.62, 1.92), (-.46, 1.70), (-.32, 1.90), (-.16, 1.66), (0, 1.88), (.16, 1.66), (.32, 1.90), (.46, 1.70), (.62, 1.92)]
    low = [(.50, 1.46), (.38, 1.62), (.24, 1.36), (.08, 1.56), (-.08, 1.34), (-.24, 1.58), (-.38, 1.40), (-.50, 1.46)]
    sc.plate("lamp", (top + low)[::-1], .06, (0, 0, .88), (0, 0, 0), .01)
    smile = [(-.52, 1.86), (-.30, 1.70), (0, 1.63), (.30, 1.70), (.52, 1.86)]
    hp.plate("lamp", (smile + [(.36, 1.50), (.14, 1.36), (-.14, 1.36), (-.36, 1.50)])[::-1], .06, (0, 0, .88), (0, 0, 0), .01)
    return [t, sc, hp]
