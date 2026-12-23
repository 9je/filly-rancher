"""Trixie's evening shows, from behind (game/world/trixie_show.gd). Run by build_game_props.py, in its namespace."""


def _fancy(p, at_y=2.42):
    """The frame of one rope: two crooked legs, a painted beam, gold knobs."""
    p.beam("wood_d", (-.62, 0, 0), (-.54, at_y, .02), .12, .12)
    p.beam("wood_d", (.60, 0, .02), (.55, at_y, 0), .12, .12)
    p.box("violet_d", (1.5, .17, .17), (0, at_y, 0), (0, 0, 1.5), bevel=.03)
    p.box("gold", (1.36, .04, .185), (0, at_y - .03, 0), (0, 0, 1.5), bevel=.01)
    for x in (-.76, .76):
        p.ball("gold", .1, (x, at_y + (.02 if x > 0 else -.02), 0), seg=12, rings=8)
    for x in (-.61, .6):
        p.box("wood_dd", (.3, .1, .52), (x, .05, 0), bevel=.03)
    p.beam("wood", (-.56, .5, 0), (.56, .58, 0), .08, .08)


@model("cue_frame")
def _():
    """One rope to pull. The rope is its own piece, hung from its top: pull it down."""
    p = Part("Frame")
    _fancy(p)
    r = Part("Rope", (0, 2.36, 0))
    r.tube("straw", [(0, 2.36, 0), (.015, 1.9, .01), (-.012, 1.45, 0), (0, 1.08, 0)], .032, 8)
    r.ball("red", .075, (0, 1.06, 0), seg=12, rings=8)
    r.lathe("red", [(.03, 1.03), (.075, .95), (.1, .78), (.0, .78)], 12, wave=.012, waves=6)
    r.ring("gold", .07, .018, (0, .985, 0), seg=14)
    return [p, r]


def _plaque(name, back, draw):
    @model(name)
    def _():
        p = Part("Plaque")
        p.plate("gold_d", round_rect(.98, .8, .18), .05, (0, 0, .02), bevel=.02)
        p.plate(back, round_rect(.86, .68, .14), .06, (0, 0, -.015), bevel=.015)
        draw(p)
        return [p]


def _on(p, key, pts, z=-.055, d=.035):
    p.plate(key, pts, d, (0, 0, z), bevel=.008)


def _bolt(p):
    # Seen from behind the stage (-z): mirrored here, so it reads there.
    _on(p, "gold_l", [(-.04, .28), (.2, .28), (.07, .06), (.2, .06), (-.14, -.3), (-.03, -.04), (-.17, -.04)][::-1])


def _puff(p):
    for x, y, r in ((-.17, -.06, .13), (.0, .06, .18), (.18, -.05, .14), (.02, -.09, .14)):
        p.ball("white", (r, r, .05), (x, y, -.05), seg=16, rings=8)
    for x in (-.12, .06):
        p.tube("stone_l", [(x, -.2, -.06), (x + .05, -.25, -.06), (x, -.3, -.06)], .018, 6)


def _dove(p):
    p.ball("white", (.2, .1, .05), (.0, -.05, -.05), (0, 0, 14), seg=16, rings=8)
    p.ball("white", .085, (-.2, .04, -.055), seg=14, rings=8)
    p.plate("orange", [(0, .03), (0, -.03), (-.09, 0)], .03, (-.275, .04, -.06), bevel=.004)
    p.ball("black", .016, (-.225, .06, -.14), seg=8, rings=5)
    _on(p, "tile_l", [(-.06, -.02), (.12, .02), (.24, .27), (.09, .25)], -.085)
    _on(p, "white", [(.15, -.08), (.31, -.0), (.33, -.1), (.2, -.15)], -.05)


def _star(p):
    _on(p, "gold_l", star_pts(.27, .12))
    for x, y, s in ((-.31, .2, .07), (.3, -.18, .08), (.29, .22, .05)):
        p.plate("white", star_pts(s, s * .4, 4), .03, (x, y, -.05), bevel=.004)


_plaque("cue_thunder", "night", _bolt)
_plaque("cue_smoke", "violet", _puff)
_plaque("cue_doves", "blue", _dove)
_plaque("cue_stars", "pink_d", _star)


@model("thunder_sheet")
def _():
    """A bent sheet of tin on two strings: shake it."""
    p = Part("Sheet", (0, 1.5, 0))
    vs, fs = [], []
    for i in range(9):
        for k in range(5):
            y = 1.5 - i * .15
            vs.append((-.42 + k * .21, y, .05 * math.sin(i * 1.1 + k * .5)))
    for i in range(8):
        for k in range(4):
            a = i * 5 + k
            fs.append([a, a + 5, a + 6, a + 1])
            fs.append([a, a + 1, a + 6, a + 5])
    p.add(vs, fs, "steel")
    p.box("wood", (.96, .07, .07), (0, 1.52, 0), bevel=.015)
    for x in (-.3, .3):
        p.tube("straw", [(x, 1.53, 0), (x * .5, 1.95, 0)], .014, 6)
    return [p]


@model("dove_hat")
def _():
    """An upturned top hat, big enough for six."""
    p = Part("Hat")
    p.lathe("night_d", [(.0, .0), (.3, .0), (.33, .06), (.36, .5), (.36, .52), (.56, .55), (.58, .58), (.56, .61), (.34, .58), (.3, .1), (.0, .1)], 22)
    p.ring("pink_d", .355, .035, (0, .42, 0), seg=22, squash=2.0)
    return [p]


@model("smoke_pot")
def _():
    """A copper pot with a bellows on it."""
    p = Part("Pot")
    p.lathe("crust_d", [(.0, .02), (.2, .02), (.3, .16), (.31, .3), (.22, .42), (.26, .5), (.2, .5), (.17, .42), (.0, .3)], 18)
    p.ring("gold", .235, .025, (0, .43, 0), seg=18)
    for a in (0, 120, 240):
        x, z = math.cos(math.radians(a)) * .22, math.sin(math.radians(a)) * .22
        p.beam("iron_d", (x, .1, z), (x * 1.3, 0, z * 1.3), .05, .05)
    p.tube("iron", [(.26, .2, 0), (.42, .16, 0), (.52, .14, 0)], .035, 8)
    p.box("wood", (.42, .04, .3), (.72, .06, 0), bevel=.02)
    p.box("wood", (.42, .04, .3), (.72, .26, 0), (0, 0, 12), bevel=.02)
    p.box("red_d", (.36, .16, .24), (.73, .15, 0), bevel=.03)
    return [p]


@model("little_hoof")
def _():
    """A filly's foreleg, up out of a hat and hooked over its brim: the brim is at .0, she is at -z, the hoof hangs at +z."""
    p = Part("Hoof", sharp=80)
    p.tube("tint", [(0, -.42, -.13), (0, -.12, -.12), (0, .045, -.07), (0, .085, .03), (0, .05, .12)], [.062, .06, .062, .066, .076], 18, 4)
    p.tube("tint_d", [(0, .054, .112), (0, .018, .158), (0, .008, .17)], [.08, .092, .07], 18, 2)
    return [p]


@model("apple_bitten")
def _():
    """One small bite out of it."""
    p = Part("Apple")
    apple(p, (0, 0, 0), .13)
    p.ball("cream", (.06, .055, .03), (.035, .02, .108), (0, 18, 0), seg=14, rings=8)
    p.ball("cream", (.035, .035, .025), (.085, .045, .088), (0, 40, 0), seg=12, rings=7)
    return [p]
