"""The Magic Duel (game/world/magic_duel.gd, duel_play.gd), from the wiki's pictures of "Magic Duel" (season 3). Run by
build_game_props.py, in its namespace, after props_gala.py (sheet, over_back). Only colors the palette has already.
What is worn is in a pony's own space: her front is -z."""


def _side(fn, s):
    return lambda u, v: fn(u if s > 0 else 1 - u, v)


@model("du_cloak")
def _():
    """Black, down to the grass, a stiff collar standing up behind her neck. In her own space (Chest1)."""
    p = Part("Cloak", sharp=70)
    for s in (-1, 1):
        def fn(u, v, s=s):
            # Over her back, and then straight down to the grass in folds; open before her forelegs.
            t = min(1, v / .34)
            d = max(0, v - .34) / .66
            a = t * math.pi * .5
            fold = .035 * d * math.cos(u * 31) + .02 * d * math.sin(u * 13)
            x = (.35 + .03 * math.sin(math.pi * u)) * math.sin(a) + .13 * d ** 1.2 + fold
            y = 1.25 - .34 * (1 - math.cos(a)) - .78 * d + .035 * d * math.cos(u * 19)
            return (s * x, y, -.42 + 1.18 * u + .22 * d * u + .10 * d * (1 - u))
        sheet(p, "black_l", _side(fn, s), 34, 14, .02, "black")
    # What trails behind.
    def tail(u, v):
        a = (u - .5) * 2
        return (a * (.40 + .14 * v), 1.17 - 1.13 * v ** .8 - .16 * a * a * (1 - v), .72 + .62 * v ** 1.7 + .05 * math.cos(a * 7) * v)
    sheet(p, "black_l", tail, 14, 10, .02, "black")
    def collar(u, v):
        a = (u - .5) * 2 * 2.35
        r = .33 + .13 * v
        return (math.sin(a) * r, 1.17 + (.20 + .10 * math.cos(a)) * v - .20 * (1 - math.cos(a)) * .5, -.36 + math.cos(a) * r)
    sheet(p, "black", collar, 22, 4, .025, "black_l")
    return [p]


def _hood(wide, high):
    """The hood, up. The crown of her head at the origin, her front -z: deep, a peak before and behind."""
    p = Part("Hood", sharp=75)
    def shell(u, v):
        # v from the rim round her face, back and then down into the collar; u round it, from one side of her throat to the other.
        a = (u - .5) * 2 * 2.3
        # (Wide in the middle: her ears and the top of her mane are in there.)
        k = v ** 2
        m = math.sin(math.pi * min(1, v * 1.1))
        t = math.radians(88) * k
        cy, cz = -.33 - .53 * v ** 2.8, -.40 + .36 * math.sin(math.pi * .5 * v)
        rx, ry = .47 - .10 * k + wide * m, .48 - .13 * k + high * m
        r = ry * math.cos(a) + .10 * math.exp(-(a / .5) ** 2) * (1 - v)
        return (math.sin(a) * rx, cy + math.cos(t) * r, cz + math.sin(t) * r - .12 * math.cos(a) * (1 - v))
    sheet(p, "black_l", shell, 26, 16, .03, "black")
    def rim(k):
        x, y, z = shell(k, 0)
        return (x, y, z)
    p.tube("black", [rim(i / 18) for i in range(19)], .028, 6, 1)
    return [p]


@model("du_hood")
def _():
    return _hood(.07, .13)


@model("du_hood_back")
def _():
    """The same, wider, for when she is seen from behind: her ears and her mane are all in it."""
    return _hood(.19, .27)


def _bird(p, s=1.0):
    """The Alicorn Amulet: a silver point, two red feathers and a black alicorn over it. Its face is -z."""
    def at(x, y, z=0.0):
        return (x * s, y * s, z * s)
    p.plate("steel", [at(-.145, .055)[:2], at(.145, .055)[:2], at(.085, -.055)[:2], at(0, -.17)[:2], at(-.085, -.055)[:2]], .05 * s, bevel=.012 * s)
    p.plate("iron_d", [at(-.10, .035)[:2], at(.10, .035)[:2], at(0, -.125)[:2]], .02 * s, (0, 0, -.026 * s), bevel=.004 * s)
    for d in (-1, 1):
        for k, (w, h) in enumerate(((.24, .16), (.20, .10), (.155, .055))):
            p.tube(["red_d", "red", "iron_d"][k], [at(d * .05, .045, -.005), at(d * (.05 + w * .5), .05 + h * .35, -.012), at(d * w, .05 + h, 0)], [.026 * s, .024 * s, .004 * s], 6, 3, .5)
    p.ball("black", (.035 * s, .055 * s, .028 * s), at(0, .085, -.02), seg=10, rings=7)
    p.ball("black", (.028 * s, .022 * s, .04 * s), at(0, .13, -.045), (18, 0, 0), 10, 6)
    p.lathe("black", [(.010 * s, 0), (0, .075 * s)], 6, M=aim(at(0, .145, -.03), at(0, .21, -.05)))


@model("du_amulet")
def _():
    """On its collar, round a neck, in her own space (Neck). "Gem" is by itself: it is not always red."""
    p = Part("Amulet", sharp=50)
    c = Vector((0, 1.00, -.715))
    g = Part("Gem", pivot=tuple(c), sharp=20)
    band = []
    for i in range(25):
        a = math.tau * i / 24
        band.append((math.sin(a) * .315, 1.12 + .075 * math.cos(a) - .02, -.41 + math.cos(a) * .285))
    p.tube("iron_d", band, .022, 6, 1, .6)
    for d in (-1, 1):
        for k, (w, h) in enumerate(((.27, .17), (.22, .10), (.17, .05))):
            p.tube(["red_d", "red", "iron_d"][k], [(d * .05, c.y + .045, c.z - .0), (d * (.05 + w * .5), c.y + .05 + h * .35, c.z + .0), (d * w, c.y + .05 + h, c.z + .07)], [.030, .028, .005], 6, 3, .5)
    p.plate("steel", [(-.165, .06), (.165, .06), (.095, -.06), (0, -.195), (-.095, -.06)], .05, tuple(c), (14, 0, 0), .012)
    p.ball("black", (.036, .056, .03), tuple(c + Vector((0, .095, -.015))), seg=10, rings=7)
    p.ball("black", (.028, .024, .045), tuple(c + Vector((0, .145, -.045))), (18, 0, 0), 10, 6)
    p.lathe("black", [(.011, 0), (0, .085)], 6, M=aim(tuple(c + Vector((0, .16, -.03))), tuple(c + Vector((0, .24, -.05)))))
    g.plate("tint", [(0, .062), (.062, -.015), (0, -.135), (-.062, -.015)], .06, tuple(c + Vector((0, .008, -.035))), (14, 0, 0), .018)
    return [p, g]


@model("du_amulet_off")
def _():
    """In your hoof, twice as large as worn, .8 wide. Its face is -z; behind there is a cap to fill it by, a little
    window that says how full, and a sun."""
    p = Part("Amulet", sharp=50)
    _bird(p, 1.9)
    p.plate("steel", [(-.24, .09), (.24, .09), (.14, -.10), (0, -.29), (-.14, -.10)], .03, (0, 0, .045), bevel=.01)
    p.disc("sun", .062, .016, (0, .0, .064), (90, 0, 0), 20, .004)
    for k in range(10):
        a = math.tau * k / 10
        p.box("sun_d", (.012, .030, .01), (math.sin(a) * .082, math.cos(a) * .082, .062), (0, 0, -math.degrees(a)), .002)
    p.disc("gold", .032, .05, (.15, .045, .075), (90, 0, 0), 12, .006)
    p.box("gold_d", (.012, .055, .012), (.15, .045, .105), (0, 0, 30), .003)
    p.plate("black", round_rect(.10, .038, .012), .012, (-.14, .05, .062), bevel=.003)
    p.plate("red", round_rect(.012, .03, .004), .012, (-.18, .05, .067), bevel=.002)
    g = Part("Gem", sharp=20)
    g.plate("tint", [(0, .10), (.085, -.02), (0, -.20), (-.085, -.02)], .08, (0, 0, -.05), bevel=.026)
    return [p, g]


@model("du_doorstop")
def _():
    """Gold, and a green stone with a curl in it: one of a zebra's doorstops, round a neck, in her own space (Neck)."""
    p = Part("Doorstop", sharp=55)
    n = 22
    for i in range(n):
        a, b = math.tau * i / n, math.tau * (i + .8) / n
        def at(t):
            return (math.sin(t) * .325, 1.10 + .08 * math.cos(t), -.41 + math.cos(t) * .295)
        p.tube("gold" if i % 2 else "gold_l", [at(a), at((a + b) / 2), at(b)], .045, 7, 1, .7)
    c = (0, 1.005, -.725)
    p.plate("leaf_d", [(math.sin(math.tau * k / 8 + .39) * .135, math.cos(math.tau * k / 8 + .39) * .15) for k in range(8)], .09, c, (12, 0, 0), .03)
    pts = []
    for k in range(12):
        t = k / 11
        pts.append((c[0] + math.sin(t * 8) * .085 * (1 - t * .8), c[1] + math.cos(t * 8) * .085 * (1 - t * .8), c[2] - .056))
    p.tube("leaf_l", pts, .012, 5, 1)
    return [p]


@model("du_beard")
def _():
    """A very long white one, and brows to go with it. The middle of her eyes at the origin, front -z."""
    p = Part("Beard", sharp=75)
    for s in (-1, 0, 1):
        for k in range(2):
            x = s * (.075 - .03 * k)
            p.tube("white" if k else "slab_l", [(x * .8, -.36, -.17), (x * 1.3, -.58, -.19 + .02 * k), (x * 1.0, -.86, -.13), (x * .3, -1.10 + abs(s) * .12, -.10)], [.055, .085, .06, .006], 8, 4, .8)
    for s in (-1, 1):
        p.tube("white", [(s * .03, -.215, -.33), (s * .11, -.23, -.31), (s * .19, -.31, -.22)], [.025, .034, .006], 7, 3)
        p.tube("white", [(s * .07, .17, -.17), (s * .17, .22, -.15), (s * .27, .17, -.08)], [.02, .034, .006], 7, 3)
    return [p]


@model("du_chariot")
def _():
    """She does not trust wheels. A wooden chariot with a wing down each side, the two stubs of its axle, and the runners it
    has worn itself. Front -z, 2.7 long; she sits at the origin."""
    p = Part("Chariot", sharp=45)
    out = [(-.62, .95), (.62, .95), (.72, .25), (.66, -.55), (.34, -1.05), (0, -1.2), (-.34, -1.05), (-.66, -.55), (-.72, .25)]
    p.plate("wood", out, .10, (0, .20, 0), (90, 0, 0), .02)
    for s in (-1, 1):
        # The runner.
        p.tube("wood_dd", [(s * .52, .10, 1.0), (s * .54, .06, .2), (s * .46, .07, -.8), (s * .26, .22, -1.22), (s * .20, .46, -1.34)], [.05, .06, .06, .055, .04], 7, 3)
        def wall(u, v, s=s):
            t = u
            x = .70 * math.cos(t * 1.45) ** .6 if t < .98 else .0
            z = .95 - 2.2 * t
            h = .34 + .42 * t ** 1.5 + .10 * math.sin(t * 3.1)
            return (s * (x + .10 * v), .22 + h * v, z - .10 * v * t)
        sheet(p, "wood", _side(wall, -s), 16, 6, .05, "wood_l")
        # Its wing: five long feathers back from the shoulder.
        for k in range(6):
            y = .34 + .13 * k
            L = 1.25 + .16 * k
            p.tube(["wood_d", "wood_l"][k % 2], [(s * (.74 + .01 * k), y, -.55 + .05 * k), (s * (.86 + .02 * k), y + .05 + .02 * k, .1), (s * (.90 + .03 * k), y + .14 + .055 * k, -.55 + L + .05 * k)], [.07, .10, .015], 7, 4, .35)
        p.disc("gold_d", .20, .05, (s * .80, .56, -.46), (0, 0, 90), 16, .015)
        p.disc("wood_l", .13, .06, (s * .82, .56, -.46), (0, 0, 90), 12, .012)
        # An axle with nothing on it.
        p.disc("wood_dd", .055, .34, (s * .80, .26, .30), (0, 0, 90), 9, .01)
        # The shafts.
        p.tube("wood_l", [(s * .52, .52, -.55), (s * .60, .62, -1.3), (s * .56, .74, -2.3)], [.05, .05, .04], 7, 2)
    p.tube("wood_dd", [(-.57, .74, -2.25), (0, .78, -2.32), (.57, .74, -2.25)], .04, 7, 2)
    p.puffs("grape", [((0, .34, .42), (.46, .14, .38)), ((0, .62, .78), (.44, .28, .14))], 14, 8)
    return [p]


@model("du_screen")
def _():
    """A folding screen, three leaves, night and gold stars: what is behind it is nopony's business. 3 wide, 2.7 high."""
    p = Part("Screen", sharp=40)
    for k, (x, z, r) in enumerate(((-1.0, .14, 16), (0, 0, -12), (1.0, .14, 14))):
        M = xf((x, 0, z), (0, r, 0))
        def pt(v):
            return tuple(M @ Vector(v))
        p.box("night", (.94, 2.35, .05), pt((0, 1.35, 0)), (0, r, 0), .01)
        for s in (-1, 1):
            p.box("gold_d", (.07, 2.6, .09), pt((s * .48, 1.30, 0)), (0, r, 0), .015)
            p.ball("gold", .065, pt((s * .48, 2.65, 0)), seg=10, rings=7)
        for y in (.20, 2.52):
            p.box("gold_d", (.94, .08, .08), pt((0, y, 0)), (0, r, 0), .015)
        rnd = random.Random(k + 3)
        for i in range(5):
            y = .5 + .42 * i + rnd.uniform(-.1, .1)
            x_ = rnd.uniform(-.28, .28)
            R = rnd.uniform(.06, .14)
            for f in (-1, 1):
                p.plate(["gold_l", "sky", "gold"][i % 3], star_pts(R, R * .45), .015, pt((x_, y, f * .032)), (0, r, rnd.uniform(-20, 20)), .003)
    return [p]


@model("du_crack")
def _():
    """A star of cracks in glass, 3 m across, flat, its face +z."""
    p = Part("Crack", sharp=30)
    rnd = random.Random(12)
    for k in range(9):
        b = math.tau * k / 9 + rnd.uniform(-.25, .25)
        r, pts = .06, []
        n = 5
        L = rnd.uniform(.9, 1.55)
        for i in range(n):
            pts.append((math.cos(b) * r, math.sin(b) * r, 0))
            r += L / n
            b += rnd.uniform(-.28, .28)
        p.tube("white", pts, [.045, .04, .03, .018, .004], 4, 1, .4)
        if k % 2:
            x, y, _z = pts[2]
            q = b + rnd.choice((-.8, .8))
            p.tube("white", [(x, y, 0), (x + math.cos(q) * .3, y + math.sin(q) * .3, 0), (x + math.cos(q + .3) * .55, y + math.sin(q + .3) * .55, 0)], [.026, .018, .003], 4, 1, .4)
    return [p]


@model("du_refill")
def _():
    """A white post with a sun, a hook, and a picture of how it works: an empty one, an arrow, a full one. 1.9 high,
    front +z. The hook is at (0, 1.02, .16)."""
    p = Part("Post", sharp=40)
    p.box("white", (.16, 1.75, .12), (0, .87, 0), bevel=.02)
    p.box("cream", (.44, .10, .36), (0, .05, 0), bevel=.03)
    p.plate("sun", round_rect(1.0, .52, .09), .07, (0, 1.56, .03), bevel=.015)
    p.plate("white", round_rect(.90, .42, .06), .02, (0, 1.56, .068), bevel=.005)
    gem = [(0, .12), (.075, .02), (0, -.14), (-.075, .02)]
    p.plate("steel", [(x * 1.35, y * 1.3) for x, y in gem], .015, (-.29, 1.56, .082), bevel=.004)
    p.plate("white", gem, .015, (-.29, 1.56, .092), bevel=.004)
    p.plate("steel", [(x * 1.35, y * 1.3) for x, y in gem], .015, (.29, 1.56, .082), bevel=.004)
    p.plate("red", gem, .015, (.29, 1.56, .092), bevel=.004)
    p.box("sun_d", (.17, .04, .015), (-.03, 1.56, .084), bevel=.003)
    p.plate("sun_d", [(-.05, .07), (.06, 0), (-.05, -.07)], .015, (.09, 1.56, .084), bevel=.003)
    p.disc("sun", .13, .05, (0, 1.95, .01), (90, 0, 0), 20, .012)
    for k in range(10):
        a = math.tau * k / 10
        p.box("sun_d", (.03, .08, .03), (math.sin(a) * .185, 1.95 + math.cos(a) * .185, .01), (0, 0, -math.degrees(a)), .006)
    p.tube("gold_d", [(0, 1.12, .06), (0, 1.12, .17), (0, 1.03, .20), (0, 1.0, .17)], .018, 6, 3)
    return [p]


@model("du_hush")
def _():
    """Where her mouth was. The middle of her eyes at the origin, front -z; the game gives it her coat's color."""
    p = Part("Hush", sharp=80)
    p.ball("tint", (.118, .066, .085), (0, -.222, -.285), (14, 0, 0), 26, 16)
    return [p]
