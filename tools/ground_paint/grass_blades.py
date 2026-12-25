"""THE MEADOW'S BLADES (owner, 2026-12-25: "I liked the textured grass"). A tiling sheet of drawn blades, flat tones,
no photograph and no noise: toon.gdshader ground_near lays it on the grass near the lens.
  R  how light the blade is (0.5 is the meadow's own green)     G  how high it stands (0 root, 1 tip): it moves the shadow
  python3 tools/ground_paint/grass_blades.py     -> game/assets/ground/grass_blades.png"""
import math, random
from PIL import Image, ImageDraw
SIZE, SS, TILE = 1024, 2, 1.8          # pixels, supersampling, metres
N = SIZE * SS
PX = N / TILE
random.seed(25)
r = Image.new("L", (N, N), 118)
g = Image.new("L", (N, N), 40)
dr, dg = ImageDraw.Draw(r), ImageDraw.Draw(g)
TAU = math.tau


def lean(x, y):
    """Which way the blades lie here: slow swirls that meet at the sheet's edges."""
    u, v = x / N * TAU, y / N * TAU
    return 1.1 * math.sin(u + 0.7) + 0.9 * math.cos(v + 1.9) + 0.8 * math.sin(u + 2 * v) - math.pi / 2


def clump(x, y):
    u, v = x / N * TAU, y / N * TAU
    return 0.5 + 0.22 * math.sin(2 * u + 1.3 * math.sin(v)) + 0.2 * math.cos(3 * v + math.sin(2 * u)) \
        + 0.12 * math.sin(3 * u - 2 * v)


def blade(x, y, a, ln, w, tone, low, high):
    bend = random.uniform(-0.7, 0.7)
    left, right, mids = [], [], []
    for i in range(7):
        t = i / 6
        b = a + bend * t
        cx, cy = x + math.cos(b) * ln * t, y + math.sin(b) * ln * t
        half = w * (1 - t) ** 0.7 * (0.75 + 0.6 * t)
        nx, ny = -math.sin(b) * half, math.cos(b) * half
        left.append((cx + nx, cy + ny)); right.append((cx - nx, cy - ny)); mids.append((cx, cy))
    reach = ln + w
    for ox in (-N, 0, N):
        for oy in (-N, 0, N):
            if not (-reach < x + ox < N + reach and -reach < y + oy < N + reach):
                continue
            s = lambda p: (p[0] + ox, p[1] + oy)
            dr.polygon([s(p) for p in left + right[::-1]], fill=tone)
            for i in range(6):
                h = int(low + (high - low) * (i + 1) / 6)
                dg.polygon([s(left[i]), s(left[i + 1]), s(right[i + 1]), s(right[i])], fill=h)


# From the deep ones underneath to the sunlit ones on top.
LAYERS = [(5200, (0.10, 0.17), 0.0085, (84, 100), 20, 110), (4200, (0.10, 0.18), 0.0080, (112, 130), 40, 170),
          (2300, (0.11, 0.20), 0.0075, (138, 152), 60, 225), (700, (0.12, 0.21), 0.0070, (166, 184), 90, 255)]
for k, (count, lens, w, tones, low, high) in enumerate(LAYERS):
    for _ in range(count):
        x, y = random.uniform(0, N), random.uniform(0, N)
        # The light ones stand in drifts, not everywhere.
        if k >= 2 and random.random() > clump(x, y) * 1.25:
            continue
        blade(x, y, lean(x, y) + random.gauss(0, 0.45), random.uniform(*lens) * PX, w * PX * random.uniform(0.8, 1.25),
              random.randint(*tones), low, high)
out = Image.merge("RGB", (r, g, Image.new("L", (N, N), 0))).resize((SIZE, SIZE), Image.LANCZOS)
out.save("game/assets/ground/grass_blades.png")
mean = sum(i * c for i, c in enumerate(out.split()[0].histogram())) / SIZE ** 2
print("GRASS_BLADES mean %.3f" % (mean / 255))
