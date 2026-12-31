"""What can be smashed (game/world/barrels.gd). Run by build_game_props.py, in its namespace. From the show's pictures (mlp.fandom.com,
looked at 2026-12-31): "The Super Speedy Cider Squeezy 6000", the wall of cider barrels behind Big Mac: mustard staves, three dark
bands, a fat belly; "Applebuck Season", the box Applejack's cart runs into: the same yellow boards, two teal bands right round it.
Nothing else in the valley is that yellow: yellow boards, a split in them and straw looking out is a thing that breaks."""

STAVES = 9
BELLY = [(.43, 0), (.52, .27), (.56, .6), (.52, .93), (.44, 1.2)]
BANDS = ((.17, .497), (.6, .566), (1.03, .497))


def hoop_of(p, y, r, seg=22):
    p.lathe("wood_dd", [(r - .03, y - .062), (r + .02, y - .055), (r + .026, y + .055), (r - .024, y + .062), (r - .03, y - .062)], seg)


def straw_of(p, at, n, seed, long=.3, wide=.16):
    rng = random.Random(seed)
    for i in range(n):
        a = rng.uniform(0, math.tau)
        w = rng.uniform(.3, 1) * wide
        x, z = math.cos(a) * w, math.sin(a) * w
        L = long * rng.uniform(.6, 1.1)
        p.tube("straw" if i % 3 else "gold_l", [(at[0] + x * .4, at[1] - .05, at[2] + z * .4), (at[0] + x, at[1] + L * .6, at[2] + z), (at[0] + x * 1.9, at[1] + L, at[2] + z * 1.9)], .013, 5, 1)


@model("sm_barrel")
def _():
    """A barrel 1.2 high that has seen things: a split down its front (+z), its lid askew, straw looking out."""
    p = Part("Barrel", sharp=42)
    keys = ["sun_d", "gold_d", "sun_d", "straw", "sun_d", "gold_d", "straw", "sun_d", "gold_d"]
    p.staves(keys, BELLY + [(.385, 1.2), (.39, 1.08)], STAVES, .03, .05, rot=(0, 20, 0))
    for y, r in BANDS:
        hoop_of(p, y, r)
    p.lathe("wood_dd", [(0, .02), (.44, 0)], 18)
    p.lathe("wood_dd", [(.4, 1.04), (0, 1.04)], 18)
    # The split: a dark crooked wedge over the front, wide at the top.
    p.plate("wood_dd", [(-.012, .24), (.05, .34), (.012, .5), (.085, .7), (.05, .84), (.12, .985), (-.055, .985), (-.035, .84), (-.06, .7), (-.02, .5), (-.035, .34)], .05,
            (0, 0, .55), bevel=.004)
    # The lid lies across its mouth, up at one side.
    q = Part("t")
    lid_of(q)
    p.add(q.v, q.f, [q.mats[m] for m in q.m], xf((.05, 1.215, -.03), (8, 30, -7)))
    straw_of(p, (-.2, 1.16, .22), 11, 5)
    return [p]


def lid_of(p, half=0):
    """Round, .41 across its half, of boards; half: 1 or -1 for one side of the break."""
    w = .164
    for k in range(5):
        x = -.328 + w * k
        if half and (k - 2) * half < 0:
            continue
        z = math.sqrt(max(0, .425 ** 2 - (abs(x) + (.05 if k != 2 else .06)) ** 2))
        p.box("gold_d" if k % 2 else "sun_d", (w - .012, .055, z * 2), (x, 0, 0), bevel=.012)
    p.box("wood_d", (.72 if not half else .4, .035, .1), (0 if not half else .19 * half, .04, 0), bevel=.01)


@model("sm_lid")
def _():
    """The lid of the barrel, flat round the origin, .85 across. "Half" of it, as it comes apart, is sm_lid_half."""
    p = Part("Lid", sharp=42)
    lid_of(p)
    return [p]


@model("sm_lid_half")
def _():
    p = Part("Lid", sharp=42)
    lid_of(p, 1)
    return [p]


@model("sm_hoop")
def _():
    """A band off the barrel, 1.06 across, round y, in the middle of it."""
    p = Part("Hoop", sharp=42)
    hoop_of(p, 0, .53, 24)
    return [p]


def torn(key, w, h, d, bow, seed, ends=(True, False)):
    """A board h long up y with a torn end or two, bowed by `bow` along it; its middle at the origin."""
    rng = random.Random(seed)
    p = Part("Board", sharp=42)
    n = 5
    top = [(-w / 2 + w * i / n, h / 2 + (rng.uniform(-.09, .11) if i % 2 else rng.uniform(.0, .02)) * (1 if ends[0] else 0)) for i in range(n + 1)]
    low = [(-w / 2 + w * i / n, -h / 2 - (rng.uniform(-.09, .11) if i % 2 else rng.uniform(.0, .02)) * (1 if ends[1] else 0)) for i in range(n + 1)]
    rows = 5
    verts, faces, ks = [], [], []
    for side in (d / 2, -d / 2):
        for j in range(rows):
            t = j / (rows - 1)
            for i in range(n + 1):
                x = low[i][0] + (top[i][0] - low[i][0]) * t
                y = low[i][1] + (top[i][1] - low[i][1]) * t
                verts.append((x, y, side + bow * (1 - (2 * t - 1) ** 2)))
    m = n + 1
    N = rows * m
    for j in range(rows - 1):
        for i in range(n):
            a = j * m + i
            faces.append([a, a + 1, a + m + 1, a + m])
            ks.append(key)
            b = a + N
            faces.append([b, b + m, b + m + 1, b + 1])
            ks.append("wood")
        for i, flip in ((0, False), (n, True)):
            a = j * m + i
            f = [a, a + m, a + m + N, a + N]
            faces.append(f[::-1] if flip else f)
            ks.append("wood_d")
    for j, flip in ((0, True), (rows - 1, False)):
        for i in range(n):
            a = j * m + i
            f = [a, a + 1, a + 1 + N, a + N]
            faces.append(f[::-1] if flip else f)
            # (Fresh wood where it tore.)
            ks.append("cream" if ends[0 if j else 1] else "wood_d")
    p.add(verts, faces, ks)
    return p


@model("sm_stave_a")
def _():
    """A whole stave, 1.1 long up y, bowed out to +z; its middle at the origin."""
    return [torn("sun_d", .27, 1.08, .055, .1, 3, (False, True))]


@model("sm_stave_b")
def _():
    """Half of one."""
    return [torn("gold_d", .25, .56, .055, .04, 8, (True, False))]


@model("sm_crate")
def _():
    """A box 1.16 wide, .92 high, .84 deep, its foot at y 0: four yellow boards a side, two teal bands right round it, one board
    split at the front (+z), its lid up at one end and straw under it."""
    p = Part("Crate", sharp=42)
    W, H, D = 1.16, .86, .84
    p.box("wood_dd", (W - .1, H - .06, D - .1), (0, H / 2, 0), bevel=0)
    keys = ["sun_d", "gold_d", "straw", "sun_d"]
    for s in range(4):
        wide, deep = (W, D) if s % 2 == 0 else (D, W)
        for k in range(4):
            y = .11 + .213 * k
            rot = (0, 0, 0)
            if s == 0 and k == 2:
                # The split one: two halves that no longer meet.
                for x, w, r in ((-.33, .5, 3), (.27, .6, -4)):
                    p.add(*boxed(keys[k], (w, .19, .055), (x, y, deep / 2 - .02), (0, 0, r)))
                continue
            p.add(*boxed(keys[(k + s) % 4], (wide - .02, .2, .055), (0, y, deep / 2 - .02), rot), M=xf(rot=(0, 90 * s, 0)))
        for y in (.2, .66):
            p.add(*boxed("teal_d", (wide + .035, .095, .04), (0, y, deep / 2 + .012), (0, 0, 0)), M=xf(rot=(0, 90 * s, 0)))
            for x in (-wide / 2 + .09, wide / 2 - .09):
                q = Part("t")
                q.ball("black_l", (.02, .02, .014), (x, y, deep / 2 + .034), seg=7, rings=4)
                p.add(q.v, q.f, [q.mats[m] for m in q.m], xf(rot=(0, 90 * s, 0)))
    T = xf((0, .9, 0), (0, 3, 4))
    for k in range(4):
        p.add(*boxed(keys[(k + 1) % 4], (W + .05, .05, .205), (0, 0, -.32 + .213 * k), (0, 0, 0)), M=T)
    for x in (-.42, .42):
        p.add(*boxed("wood_d", (.1, .035, .8), (x, .04, 0), (0, 0, 0)), M=T)
    straw_of(p, (.4, .84, .38), 9, 2, .16, .2)
    return [p]


def boxed(key, size, at, rot):
    q = Part("t")
    q.box(key, size, at, rot, bevel=.014)
    return q.v, q.f, [q.mats[m] for m in q.m]


@model("sm_board_a")
def _():
    """A board off the crate, 1.1 long up y, torn at one end."""
    return [torn("sun_d", .2, 1.02, .055, .0, 5, (True, False))]


@model("sm_board_b")
def _():
    """Half of one."""
    return [torn("gold_d", .2, .52, .055, .0, 12, (True, False))]


@model("sm_band")
def _():
    """A piece of teal band, bent out of true: .74 long up y."""
    return [torn("teal_d", .095, .74, .035, .12, 6, (False, False))]


@model("sm_bit")
def _():
    """One bit, .24 across, standing, its face to +z: a plain gold coin with a raised rim and a horseshoe's worth of dots."""
    p = Part("Bit", sharp=42)
    p.disc("gold", .12, .045, (0, 0, -.022), (90, 0, 0), 20, .012)
    for z in (-.026, .026):
        p.ring("gold_l", .098, .012, (0, 0, z), (90, 0, 0), seg=20, rs=5)
        p.ball("gold_d", (.036, .046, .012), (0, 0, z), seg=10, rings=6)
    return [p]
