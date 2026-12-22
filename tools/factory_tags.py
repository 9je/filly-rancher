"""The name cards of the Rainbow Factory: game/assets/textures/factory/tags.png, 16 by 16 cells of 192 by
72. The same card hangs over a hook in the coat room and on a jar in the jar room. Cell 0 is blank: it
is for whoever comes next. The last row is the Mayor's brass plates.   python3 tools/factory_tags.py"""
import os
import subprocess
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(ROOT, "game/assets/fonts/Fredoka.ttf")
OUT = os.path.join(ROOT, "game/assets/textures/factory/tags.png")
NAMES = ["", "Lemon Hearts", "Twinkleshine", "Cherry Berry", "Daisy", "Lily", "Roseluck", "Amethyst Star",
         "Noteworthy", "Cloud Kicker", "Blossomforth", "Merry May", "Thunderlane", "Comet Tail", "Parasol", "Sassaflash",
         "Rainbowshine", "Shoeshine", "Cherry Fizzy", "Lucky Clover", "Written Script", "Meadow Song", "Royal Riff", "Toe-Tapper",
         "Sea Swirl", "Goldengrape", "Junebug", "Sunshower", "Raindrops", "Medley", "Orange Swirl", "Mr. Breezy",
         "Berry Punch", "Caramel", "Carrot Top", "Minuette", "Milky Way", "Pokey Pierce", "Flitter", "Cloudchaser",
         "Lotus", "Aloe", "Braeburn", "Coco Pommel", "Night Light", "Soarin", "Lyra", "Bon Bon",
         "Star Hunter", "Dizzy Twister", "Rivet", "Silverspeed", "Tealove", "Wild Fire", "Crescent Pony", "Mjolna"]
# The rest of the shelves: told from two short lists, so no two cards are the same.
A = ["Apple", "Sugar", "Cloud", "Berry", "Silver", "Honey", "Star", "Misty", "Cherry", "Lucky", "Sunny", "Velvet", "Minty", "Ginger", "Snow", "Clover"]
B = ["Hoof", "Dash", "Whisper", "Tart", "Skip", "Bloom", "Glint", "Drop", "Song", "Puff", "Feather", "Dream"]
i = 0
while len(NAMES) < 240:
    NAMES.append(A[(i * 5) % 16] + " " + B[(i * 7 + i // 16) % 12])
    i += 1
PLATES = ["Mayor of the Year", "Happiest Valley", "Zero Complaints", "Most Colorful", "Every Pony Placed", "Best Rainbow", "Perfect Record", "Mayor Mare"]
parts = ["color=c=0xfdf5de:s=3072x1152,drawbox=x=0:y=1080:w=3072:h=72:color=0xf7cf5a:t=fill"]
for i, n in enumerate(NAMES + PLATES):
    if n:
        size = min(36, int(178 / (0.54 * len(n))))
        cx, cy = (i % 16) * 192 + 96, (i // 16) * 72 + 36
        parts.append("drawtext=fontfile=%s:text='%s':fontsize=%d:fontcolor=0x3a2430:borderw=1:bordercolor=0x3a2430:x=%d-tw/2:y=%d-th/2" % (FONT, n, size, cx, cy))
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", ",".join(parts), "-frames:v", "1", OUT], check=True)
print("TAGS_OK", len(NAMES), len(PLATES))
assert len(set(NAMES)) == len(NAMES) == 240
