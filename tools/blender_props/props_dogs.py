"""The gem hunt (game/char_games/rarity.gd), from the pictures of "A Dog and Pony Show": the planked cart with its heap of
colored crystals, the holes in the ground with yellow eyes in them, a big gray paw in a studded cuff, the dark bush with the
amber stone in it. The Diamond Dogs themselves are never seen: eyes, and an arm. Run by build_game_props.py, in its
namespace."""

GEMS = ("red", "blue", "violet", "cactus", "orange", "gold", "blue", "red", "violet", "teal")


def shard(p, key, at, L, r, rot=(0, 0, 0), n=6):
    """A crystal as the show piles them: six sides, a point at the top."""
    q = Part("t")
    v, f = [], []
    rings = [(r * .72, 0), (r, L * .3), (r * .96, L * .72)]
    for (rr, y) in rings:
        for i in range(n):
            a = math.tau * i / n
            v.append((math.sin(a) * rr, y, math.cos(a) * rr))
    v.append((0, L, 0))
    ks = []
    light = {"red": "cherry", "blue": "blue_d", "violet": "violet_d", "cactus": "cactus_d", "orange": "orange_d", "gold": "gold_d", "teal": "teal_d"}[key]
    for j in range(2):
        for i in range(n):
            k = (i + 1) % n
            f.append([j * n + i, j * n + k, (j + 1) * n + k, (j + 1) * n + i])
            ks.append(key if i % 3 else light)
    for i in range(n):
        f.append([2 * n + i, 2 * n + (i + 1) % n, 3 * n])
        ks.append("white" if i == 1 else (key if i % 2 else light))
    q.add(v, f, ks)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(at, rot))


@model("dg_cart")
def _():
    """Their gem cart, 1.5 long and 1.15 high: planks leaning out from the foot, a frame nailed on, four small iron-shod wheels,
    two shafts out of its front (+z) and a cross pole. Empty: what is in it is dg_heap, at y 1.05."""
    p = Part("Cart", sharp=40)
    def wall(ax, half_lo, half_hi, off_lo, off_hi):
        for j in range(4):
            y0, y1 = .34 + j * .19, .34 + (j + 1) * .19 - .018
            k0, k1 = (y0 - .34) / .76, (y1 - .34) / .76
            for s in (-1, 1):
                o0, o1 = off_lo + (off_hi - off_lo) * k0, off_lo + (off_hi - off_lo) * k1
                h0, h1 = half_lo + (half_hi - half_lo) * k0, half_lo + (half_hi - half_lo) * k1
                v = []
                for (o, h, y) in ((o0, h0, y0), (o1, h1, y1)):
                    for t in (0, .05):
                        for e in (-1, 1):
                            v.append((e * h, y, s * (o - t)) if ax else (s * (o - t), y, e * h))
                q = [[0, 1, 5, 4], [2, 6, 7, 3], [4, 5, 7, 6], [0, 2, 3, 1], [0, 4, 6, 2], [1, 3, 7, 5]]
                flip = (s > 0) == bool(ax)
                p.add(v, q if flip else [list(reversed(x)) for x in q], ("wood", "wood_l", "wood", "wood_d")[(j + (s > 0) + ax) % 4])
    wall(0, .56, .76, .36, .54)
    wall(1, .36, .54, .56, .76)
    p.box("wood_dd", (.76, .06, 1.16), (0, .34, 0), bevel=.01)
    # The frame: corner posts, the rim, a brace across each side.
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.beam("wood_d", (sx * .37, .28, sz * .57), (sx * .56, 1.16, sz * .78), .085)
        p.beam("wood_d", (sx * .56, 1.12, -.8), (sx * .56, 1.12, .8), .075)
        p.beam("wood_d", (sx * .4, .42, -.5), (sx * .545, 1.05, .62), .06)
        p.beam("wood_d", (-.58, 1.12, sx * .775), (.58, 1.12, sx * .775), .075)
        p.beam("wood_dd", (-.46, .2, sx * .4), (.46, .2, sx * .4), .06)
        p.beam("wood_d", (sx * .3, .3, .5), (sx * .34, .46, 1.75), .06)
        for sz in (-1, 1):
            for y in (.42, 1.02):
                k = (y - .28) / .88
                p.ball("steel", .02, (sx * (.37 + .19 * k + .045), y, sz * (.57 + .21 * k)), seg=6, rings=4)
            p.disc("rubber", .19, .07, (sx * .5, .19, sz * .4), (0, 0, 90), 16, .012)
            p.disc("steel", .12, .085, (sx * .5 + .007, .19, sz * .4), (0, 0, 90), 12, .01)
            p.ball("iron_d", .035, (sx * .5 + (.02 if sx > 0 else -.09), .19, sz * .4), seg=7, rings=4)
    p.beam("wood_d", (-.4, .46, 1.7), (.4, .46, 1.7), .05)
    return [p]


@model("dg_heap")
def _():
    """What fills it: a hill of crystals 1 x 1.4 at its foot and .75 high, foot at y 0."""
    p = Part("Heap", sharp=12)
    p.rock("violet_d", (.96, .7, 1.36), (0, .12, 0), seed=5, n=16, bevel=.02)
    rng = random.Random(8)
    n = 62
    for i in range(n):
        q = math.sqrt((i + .5) / n)
        a = i * 2.39996
        y = .52 * (1 - q * q) - .06
        lean = 20 + 45 * q
        L = rng.uniform(.2, .36) * (1.2 - .35 * q)
        rot = Euler((0, 0, 0))
        key = GEMS[rng.randrange(len(GEMS))]
        x, z = math.sin(a) * .47 * q, math.cos(a) * .68 * q
        # (Leaning away from the middle, each a bit its own way.)
        tilt = (lean * math.cos(a) + rng.uniform(-16, 16), rng.uniform(0, 60), -lean * math.sin(a) + rng.uniform(-16, 16))
        shard(p, key, (x, y, z), L, rng.uniform(.045, .07), tilt)
    return [p]


@model("dg_armful")
def _():
    """What a dog holds out to be rid of it: a fistful of crystals and one great blue stone, .8 across, centred on its foot."""
    p = Part("Armful", sharp=12)
    rng = random.Random(3)
    for i in range(16):
        a, q = i * 2.39996, math.sqrt((i + .5) / 16)
        lean = 52 * q
        shard(p, GEMS[(i * 3) % len(GEMS)], (math.sin(a) * .2 * q, 0, math.cos(a) * .2 * q), rng.uniform(.34, .5), rng.uniform(.055, .08),
              (lean * math.cos(a), rng.uniform(0, 60), -lean * math.sin(a)))
    return [p]


@model("dg_hole")
def _():
    """A hole dug by a dog, 1.7 across its ring of dirt and 1.05 across the dark: clods thrown up round it, a stone or two."""
    p = Part("Hole", sharp=50)
    n = 26
    rng = random.Random(6)
    prof = [(.5, .06), (.55, .14), (.66, .2), (.78, .13), (.92, .0)]
    v, f, ks = [], [], []
    amp = [rng.uniform(.8, 1.25) for _ in range(n)]
    for i in range(n):
        a = math.tau * i / n
        for j, (r, y) in enumerate(prof):
            rr = r * (1 + (amp[i] - 1) * (.35 if j >= 3 else .1))
            v.append((math.sin(a) * rr, y * (amp[i] if j else 1), math.cos(a) * rr))
    m = len(prof)
    for i in range(n):
        k = (i + 1) % n
        for j in range(m - 1):
            f.append([i * m + j, i * m + j + 1, k * m + j + 1, k * m + j])
            ks.append(("soil_d", "soil", "soil_l", "soil")[j])
    p.add(v, f, ks)
    p.disc("black", .6, .075, (0, 0, 0), seg=26, bevel=.0)
    for i in range(20):
        a = i * 2.39996
        r = rng.uniform(.62, 1.04)
        s = rng.uniform(.07, .15)
        p.rock(("soil", "soil_d", "soil_l", "soil")[i % 4], (s, s * .8, s), (math.sin(a) * r, .13 if r < .8 else .03, math.cos(a) * r), (0, i * 40, 0), seed=i, n=9, bevel=.012)
    for a, s in ((40, .2), (200, .16), (295, .13)):
        A = math.radians(a)
        p.rock("lime", (s, s * .75, s * .9), (math.sin(A) * .86, .06, math.cos(A) * .86), (0, a, 0), seed=int(a), n=11, top="lime_l", bevel=.02)
    return [p]


@model("dg_mound")
def _():
    """The hump of something going along just under the grass: .95 across, .36 high, cracked, clods sliding off it."""
    p = Part("Mound", sharp=40)
    rng = random.Random(9)
    p.rock("soil", (.95, .62, .95), (0, .02, 0), seed=4, n=22, top="soil_l", bevel=.04)
    for i in range(18):
        a = i * 2.39996
        r = rng.uniform(.2, .56)
        s = rng.uniform(.1, .19)
        p.rock(("soil_d", "soil", "soil_l")[i % 3], (s, s * .8, s), (math.sin(a) * r, .34 * (1 - (r / .6) ** 2) + .02, math.cos(a) * r), (0, i * 50, 0), seed=i + 30, n=9, bevel=.014)
    for i in range(5):
        a = i * 1.3 + .3
        grass_tuft(p, (math.sin(a) * .34, .2, math.cos(a) * .34), .16, 3, i)
    return [p]


def dog_paw(p, spread=1.0):
    """The arm up out of a hole along +y, the hand hooked over toward +z, 1.35 high."""
    fur, dark = "stone_dd", "gun_d"
    p.tube(fur, [(0, -.5, -.12), (0, 0, -.1), (.02, .4, -.08), (0, .78, -.02), (0, .95, .02)], [.15, .14, .135, .17, .15], 12, 4)
    # A ruff of fur at the elbow, and the cuff with its studs.
    for i in range(7):
        a = i * math.tau / 7
        p.leaf(fur, .24, .15, (math.sin(a) * .13, .5, math.cos(a) * .13 - .07), (math.degrees(math.cos(a)) * -.35 + 0, 0, math.degrees(math.sin(a)) * .35), -.1, rows=3)
    p.disc("black", .19, .15, (0, .62, -.045), seg=16, bevel=.02)
    for i in range(8):
        a = i * math.tau / 8
        p.lathe("steel", [(.04, 0), (.03, .025), (0, .07)], 6, M=xf((math.sin(a) * .185, .695, math.cos(a) * .185 - .045), (0, 0, 0)) @ xf((0, 0, 0), (90, math.degrees(a), 0)))
    # The hand: a broad flat back, three fingers and a thumb, bent at the knuckle, black claws.
    p.ball(fur, (.25, .17, .2), (0, 1.02, .08), (24, 0, 0), 14, 8)
    p.ball("stone_d", (.15, .05, .11), (0, .9, .17), (24, 0, 0), 10, 6)
    for i, x in enumerate((-.17, 0, .17)):
        q = x * 1.45 * spread
        p.tube(fur, [(x * .8, 1.06, .14), (q, 1.16, .32), (q * 1.08, 1.06, .5), (q * 1.05, .88, .56)], [.085, .085, .078, .06], 9, 3)
        p.tube("black", [(q * 1.05, .9, .565), (q * 1.05, .8, .57), (q * 1.03, .7, .52)], [.045, .036, .006], 7, 3)
    p.tube(fur, [(.2, .98, .08), (.36, .96, .16), (.37, .83, .26)], [.08, .075, .055], 8, 3)
    p.tube("black", [(.37, .85, .25), (.36, .77, .29), (.33, .69, .28)], [.04, .03, .006], 7, 3)


@model("dg_paw")
def _():
    p = Part("Paw", sharp=60)
    dog_paw(p)
    return [p]


@model("dg_offer")
def _():
    """The same arm with its palm up: what is given back lies on it (y 1.12)."""
    p = Part("Paw", sharp=60)
    fur = "stone_dd"
    p.tube(fur, [(0, -.5, 0), (0, 0, 0), (.02, .4, 0), (0, .78, 0), (0, .92, 0)], [.15, .14, .135, .17, .15], 12, 4)
    p.disc("black", .19, .15, (0, .62, 0), seg=16, bevel=.02)
    for i in range(8):
        a = i * math.tau / 8
        p.lathe("steel", [(.04, 0), (.03, .025), (0, .07)], 6, M=xf((math.sin(a) * .185, .695, math.cos(a) * .185)) @ xf((0, 0, 0), (90, math.degrees(a), 0)))
    p.ball(fur, (.27, .12, .24), (0, .98, 0), seg=14, rings=8)
    p.ball("stone_d", (.19, .04, .16), (0, 1.075, 0), seg=12, rings=6)
    for a in (-38, 0, 38, 150):
        A = math.radians(a)
        s, c = math.sin(A), math.cos(A)
        p.tube(fur, [(s * .18, 1.0, c * .18), (s * .4, 1.02, c * .4), (s * .53, 1.12, c * .53), (s * .55, 1.24, c * .55)], [.085, .08, .07, .055], 9, 3)
        p.tube("black", [(s * .55, 1.22, c * .55), (s * .55, 1.32, c * .55), (s * .5, 1.4, c * .5)], [.042, .034, .006], 7, 3)
    return [p]


@model("dg_eyes")
def _():
    """Two yellow eyes in the dark, .62 across, facing +z: heavy lids, slit pupils. "Lids" slide down to shut them."""
    p = Part("Eyes", sharp=60)
    for s in (-1, 1):
        x = s * .17
        # Flat along the top, cut by the brow, as they glare.
        pts = [(x + s * .13, .09), (x - s * .115, .02), (x - s * .1, -.06), (x - s * .02, -.1), (x + s * .08, -.085), (x + s * .14, -.01)]
        if s > 0:
            pts = list(reversed(pts))
        p.plate("sun", pts, .03, (0, 0, 0), bevel=.008)
        p.tube("black", [(x + s * .135, .1, .01), (x, .062, .025), (x - s * .12, .02, .01)], .014, 5, 2)
        p.plate("black", [(x - s * .02 + .02, -.055), (x - s * .02 + .02, .035), (x - s * .02 - .02, .035), (x - s * .02 - .02, -.055)], .012, (0, -.005, .02), bevel=.003)
    return [p]


@model("dg_flag")
def _():
    """A white flag on a bent stick, 1.25 high: a torn cloth with a bone-shaped patch."""
    p = Part("Flag", sharp=50)
    p.tube("wood_d", [(0, -.4, 0), (.02, .2, 0), (-.02, .8, .01), (.01, 1.25, 0)], [.035, .032, .03, .022], 7, 3)
    v, f = [], []
    nx, ny = 8, 5
    for j in range(ny + 1):
        for i in range(nx + 1):
            x = i / nx * .72
            ragged = .05 * math.sin(j * 2.6) if i == nx else 0
            v.append((x + ragged + .01, 1.2 - j / ny * .46 - x * .06, .06 * math.sin(x * 8.5) * (x / .72)))
    m = nx + 1
    for j in range(ny):
        for i in range(nx):
            a = j * m + i
            f.append([a, a + m, a + m + 1, a + 1])
    p.add(v, f, "white")
    p.add(v, [list(reversed(x)) for x in f], "paper")
    for y in (1.17, .97, .77):
        p.ring("straw_d", .034, .012, (0, y, 0), seg=8, rs=4)
    return [p]


@model("dg_bush")
def _():
    """The bush at the foot of the tree, 1.5 across and 1.15 high: broad dark blue-green leaves lying over each other, and a black
    gap in the front of it (+z, y .62) for whatever is in there. "Feet" (pivot 0): what it runs away on."""
    p = Part("Bush", sharp=50)
    p.puffs("night_d", [((0, .55, -.1), (.52, .5, .4)), ((-.36, .4, -.02), .33), ((.36, .4, -.02), .33)], 12, 7)
    rng = random.Random(11)
    n = 120
    for i in range(n):
        y = 1 - 1.25 * (i + .5) / n
        a = i * 2.39996
        s = math.sqrt(max(0, 1 - y * y))
        x, yy, z = math.sin(a) * s * .6, .5 + y * .52, math.cos(a) * s * .5 - .05
        if z > .22 and abs(x) < .32 and .4 < yy < .86:
            continue
        M = aim((x, yy, z), (x * 1.8, yy + .1 - .45 * (1 - y), z * 1.8))
        p.leaf(("pine", "pine_d", "pine", "teal_d")[i % 4 if i % 9 else 3], rng.uniform(.34, .46), rng.uniform(.17, .22), M=M, bend=.3, rows=3)
    p.ball("black", (.33, .26, .1), (0, .63, .3), seg=16, rings=8)
    q = Part("Feet", sharp=60)
    for s in (-1, 1):
        q.tube("stone_dd", [(s * .2, .3, 0), (s * .21, .1, .02), (s * .21, .05, .1)], [.09, .075, .08], 9, 2)
        q.ball("stone_dd", (.13, .075, .2), (s * .21, .07, .13), seg=12, rings=6)
        for k in (-1, 0, 1):
            q.tube("black", [(s * .21 + k * .075, .06, .29), (s * .21 + k * .08, .06, .36), (s * .21 + k * .08, .02, .41)], [.03, .024, .005], 6, 2)
    return [p, q]


@model("dg_collar")
def _():
    """A studded black collar with the amber stone hanging from it, .5 across, lying round +y; the stone toward +z."""
    p = Part("Collar", sharp=40)
    p.ring("black", .21, .045, (0, 0, 0), seg=20, rs=6)
    for i in range(10):
        a = i * math.tau / 10
        p.lathe("steel", [(.03, 0), (.022, .02), (0, .055)], 6, M=xf((math.sin(a) * .245, 0, math.cos(a) * .245)) @ xf((0, 0, 0), (90, math.degrees(a), 0)))
    p.ring("steel", .035, .01, (0, -.06, .25), (90, 0, 0), seg=10, rs=4)
    p.plate("orange", [(0, .15), (-.13, .04), (-.13, -.04), (0, -.15), (.13, -.04), (.13, .04)], .08, (0, -.22, .26), bevel=.02)
    p.plate("gold", [(0, .1), (-.085, .03), (-.085, -.03), (0, -.1), (.085, -.03), (.085, .03)], .03, (0, -.22, .305), bevel=.01)
    return [p]


@model("dg_hat")
def _():
    """Spike's yellow hard hat, .46 across, its rim at y 0, the peak toward +z."""
    p = Part("Hat", sharp=50)
    p.lathe("sun", [(.232, 0), (.24, .02), (.225, .09), (.17, .17), (.09, .215), (0, .228)], 20)
    p.lathe("sun_d", [(0, .03), (.2, .015), (.228, 0)], 20)
    p.plate("sun", [(math.sin(a) * .25, math.cos(a) * .19 + .15) for a in [math.radians(x) for x in range(90, -91, -15)]] + [(-.2, .08), (.2, .08)], .03, (0, .012, 0), (90, 0, 0), .01)
    p.tube("sun_l", [(0, .06, .24), (0, .15, .2), (0, .225, .08), (0, .243, 0), (0, .225, -.08), (0, .15, -.2), (0, .04, -.24)], .02, 6, 3, flat=.6)
    return [p]
