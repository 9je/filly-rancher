"""Octavia's listeners (game/char_games/octavia.gd). Run by build_game_props.py, in its namespace."""


@model("hanky")
def _():
    """A pocket square pinched in its middle and hanging in folds from the origin, .24 long to its corners:
    pink, a white hem (white, it was a ghost)."""
    p = Part("Hanky", sharp=60)
    seg, rows = 32, 7
    for skin, out in ((1, 0.0), (-1, -.006)):
        verts, faces, keys = [(0, .012 + out, 0)], [], []
        for j in range(1, rows + 1):
            t = j / rows
            for i in range(seg):
                a = math.tau * i / seg
                sq = 1 / max(abs(math.cos(a)), abs(math.sin(a)))
                fold = 1 + .3 * t * math.cos(8 * a)
                r = (.022 + .075 * t ** .8) * fold * (.8 + .25 * sq) + out
                verts.append((r * math.cos(a), .012 - .17 * t * (.55 + .45 * sq) * (1 + .05 * math.cos(8 * a)), r * math.sin(a)))
        for i in range(seg):
            n = (i + 1) % seg
            faces.append([0, 1 + n, 1 + i][::skin])
            keys.append("pink_d")
            for j in range(rows - 1):
                a, b = 1 + j * seg, 1 + (j + 1) * seg
                faces.append([a + i, a + n, b + n, b + i][::skin])
                keys.append("white" if j == rows - 2 else "pink_d")
        p.add(verts, faces, keys)
    # The bunch above whoever holds it.
    p.puffs("pink", [((0, .03, 0), .024), ((.018, .02, .01), .018), ((-.016, .022, -.008), .018)], seg=8, rings=5)
    return [p]
