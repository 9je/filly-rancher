#!/usr/bin/env python3
"""Build the cutscene sound kit: game/assets/audio/scenes/{derpy,maud}/.

usage: python3 tools/make_scene_sounds.py [--only name,name]

Played by game/encounters/scene_sound.gd (class SceneSound); cue sheet with sources,
licences and the scene beat each cue belongs to: docs/research/scene_audio.md.

SOURCES. Recorded material is Freesound CC0 (Creative Commons 0, public domain dedication),
taken as Freesound's HQ preview (ogg, no account needed; the preview is the same CC0 work)
and cached in tools/sound_cache/scenes/ (gitignored). Everything else is synthesised here
or in tools/scene_synth.py (numpy/scipy, no samples). Nothing in this kit comes from the
BBC archive.

LEVELS. One shots are peak normalised to -6 dBFS (a few softer, noted per cue). Beds and
music are normalised to an integrated loudness (ffmpeg ebur128) with the peak kept under
-3 dBFS. The proof voice takes sit around -13 to -16 LUFS on Master, so beds at -27 to -32
LUFS stay well under the lines.
"""
import argparse
import os
import subprocess
import sys
import tempfile

import numpy as np
from scipy.io import wavfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import scene_synth as S  # noqa: E402

SR = S.SR
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, "tools", "sound_cache", "scenes")
OUT = os.path.join(ROOT, "game", "assets", "audio", "scenes")
UA = "Mozilla/5.0 (X11; Linux x86_64)"

# Freesound id -> (HQ preview url, author, title). All CC0; licence checked on each sound's
# page (creativecommons.org/publicdomain/zero/1.0/) on 2026-12-15.
FREESOUND = {
    "71417": ("https://cdn.freesound.org/previews/71/71417_835438-hq.ogg", "philberts", "wingflap_fast.wav"),
    "169867": ("https://cdn.freesound.org/previews/169/169867_2834921-hq.ogg", "Halgrimm", "swoosh"),
    "683101": ("https://cdn.freesound.org/previews/683/683101_6253486-hq.ogg", "florianreichelt", "quick woosh"),
    "882289": ("https://cdn.freesound.org/previews/882/882289_19512113-hq.ogg", "Qvantor", "Cartoon Bonk Head Hit"),
    "161122": ("https://cdn.freesound.org/previews/161/161122_2750714-hq.ogg", "reelworldstudio", "Cartoon Boing.wav"),
    "418634": ("https://cdn.freesound.org/previews/418/418634_5632532-hq.ogg", "Mikes-MultiMedia", "throwing a pile of paper series"),
    "382654": ("https://cdn.freesound.org/previews/382/382654_4297074-hq.ogg", "bbrocer", "Paper Fluttering.wav"),
    "51047": ("https://cdn.freesound.org/previews/51/51047_179538-hq.ogg", "RutgerMuller", "Window Opening Squeaks Slide.wav"),
    "339114": ("https://cdn.freesound.org/previews/339/339114_5981814-hq.ogg", "xggw", "thud.wav"),
    "383240": ("https://cdn.freesound.org/previews/383/383240_6512973-hq.ogg", "Jofae", "Bounce"),
    "578405": ("https://cdn.freesound.org/previews/578/578405_10522382-hq.ogg", "nomiqbomi", "Cartoon Shake"),
    "511485": ("https://cdn.freesound.org/previews/511/511485_6890478-hq.ogg", "MLaudio", "cartoon_wink_magic_sparkle.wav"),
    "562249": ("https://cdn.freesound.org/previews/562/562249_11335579-hq.ogg", "HighPeakEmma", "Morning song birds.m4a"),
    "440807": ("https://cdn.freesound.org/previews/440/440807_8523759-hq.ogg", "PuzzleAudio", "Meadow.wav"),
    "446019": ("https://cdn.freesound.org/previews/446/446019_7241289-hq.ogg", "BurghRecords", "Gentle Stream Natural Stream Sound"),
    "325268": ("https://cdn.freesound.org/previews/325/325268_2104797-hq.ogg", "(deleted user 2104797)", "Brick on soil.wav"),
}


# --- io --------------------------------------------------------------------------------------

def fetch(fid):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, "fs_%s.ogg" % fid)
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        url = FREESOUND[fid][0]
        print("fetch", fid, url)
        subprocess.run(["curl", "-sSL", "--max-time", "600", "-A", UA, "-o", path, url], check=True)
    return path


def load(fid, stereo=False):
    path = fetch(fid)
    ch = 2 if stereo else 1
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", str(ch), "-ar", str(SR),
                          "-f", "f32le", "-"], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, np.float32).astype(np.float64)
    return x.reshape(-1, 2) if stereo else x


def cut(x, a, b):
    return x[int(a * SR):int(b * SR)].copy()


def fades(x, fin, fout):
    n = len(x)
    i = min(n, int(fin * SR))
    o = min(n, int(fout * SR))
    shape = (slice(None),) + (None,) * (x.ndim - 1)
    if i > 0:
        x[:i] *= np.linspace(0, 1, i)[shape]
    if o > 0:
        x[n - o:] *= (np.linspace(1, 0, o) ** 2)[shape]
    return x


def speed(x, f):
    """Tape speed: pitch and length together (f > 1 is higher and shorter)."""
    n = int(len(x) / f)
    src = np.arange(n) * f
    if x.ndim == 1:
        return np.interp(src, np.arange(len(x)), x)
    return np.stack([np.interp(src, np.arange(len(x)), x[:, c]) for c in range(x.shape[1])], 1)


def mix(*parts):
    """parts: (signal, at_seconds, gain). Mono."""
    n = max(int(at * SR) + len(sig) for sig, at, g in parts)
    out = np.zeros(n)
    for sig, at, g in parts:
        i = int(at * SR)
        out[i:i + len(sig)] += sig * g
    return out


def peak(x, dbfs):
    p = np.max(np.abs(x))
    return x if p == 0 else x * (10 ** (dbfs / 20.0) / p)


def lufs(x):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        wavfile.write(f.name, SR, x.astype(np.float32))
        r = subprocess.run(["ffmpeg", "-nostats", "-hide_banner", "-i", f.name, "-af", "ebur128",
                            "-f", "null", "-"], capture_output=True, text=True).stderr
    val = None
    for line in r.splitlines():
        line = line.strip()
        if line.startswith("I:"):
            val = float(line.split()[1])
    return val


def momentary_max(x):
    """Loudest 400 ms (EBU momentary), measured on the file padded with a second of silence,
    the same honest loudness the game's own sound pipeline uses for one shots."""
    pad = np.concatenate([x, np.zeros(SR)])
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        wavfile.write(f.name, SR, pad.astype(np.float32))
        r = subprocess.run(["ffmpeg", "-nostats", "-hide_banner", "-i", f.name, "-af",
                            "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    best = -120.0
    for line in r.splitlines():
        if " M:" in line:
            try:
                best = max(best, float(line.split(" M:")[1].split()[0]))
            except ValueError:
                pass
    return best


def limit(x, ceiling_db, release=0.06):
    """A plain look-ahead peak limiter: transients (the knock of a bonk, the click of a
    stone) are held at the ceiling so the body of the sound can come up to its loudness."""
    c = 10 ** (ceiling_db / 20.0)
    need = np.minimum(1.0, c / np.maximum(np.abs(x), 1e-9))
    look = int(0.002 * SR)
    # look ahead: each sample takes the smallest gain needed in the next 2 ms
    from scipy.ndimage import minimum_filter1d
    g = minimum_filter1d(need, size=2 * look + 1, origin=0)
    # release: gain recovers exponentially, never faster than `release`
    a = np.exp(-1.0 / (release * SR))
    out = np.empty_like(g)
    cur = 1.0
    for i, v in enumerate(g):
        cur = v if v < cur else v + (cur - v) * a
        out[i] = cur
    return x * out


def mloud(x, target, ceiling=-3.0):
    """One shot: loudest 400 ms to `target` LUFS, sample peak held under `ceiling` (by a
    limiter for up to 6 dB of overshoot, by plain gain past that)."""
    y = x * 10 ** ((target - momentary_max(x)) / 20.0)
    over = 20 * np.log10(np.max(np.abs(y)) + 1e-12) - ceiling
    if over > 0:
        y = y * 10 ** (-max(0.0, over - 6.0) / 20.0)
        y = limit(y, ceiling - 0.3)
    p = 20 * np.log10(np.max(np.abs(y)) + 1e-12)
    if p > ceiling:
        y = y * 10 ** ((ceiling - p) / 20.0)
    return y


def loud(x, target, ceiling=-3.0):
    """Integrated loudness to `target` LUFS, then hold the sample peak under `ceiling`."""
    cur = lufs(x)
    y = x * 10 ** ((target - cur) / 20.0)
    p = 20 * np.log10(np.max(np.abs(y)) + 1e-12)
    if p > ceiling:
        y = y * 10 ** ((ceiling - p) / 20.0)
    return y


def loop_xfade(x, seconds, xf=1.5):
    """Seamless loop of `seconds`: the tail past the loop point crossfades into the head."""
    n = int(seconds * SR)
    k = int(xf * SR)
    body = x[:n].copy()
    tail = x[n:n + k]
    shape = (slice(None),) + (None,) * (x.ndim - 1)
    ramp = np.linspace(0, 1, k)
    body[:k] = body[:k] * np.sqrt(ramp)[shape] + tail * np.sqrt(1 - ramp)[shape]
    return body


def write(rel, x):
    path = os.path.join(OUT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    x = np.clip(x, -1.0, 1.0).astype(np.float32)
    if rel.endswith(".wav"):
        wavfile.write(path, SR, (x * 32767).astype(np.int16))
    else:
        with tempfile.NamedTemporaryFile(suffix=".wav") as f:
            wavfile.write(f.name, SR, x)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-c:a", "libvorbis", "-q:a", "6",
                            path], check=True)
    dur = len(x) / SR
    pk = 20 * np.log10(np.max(np.abs(x)) + 1e-12)
    ch = 1 if x.ndim == 1 else x.shape[1]
    m = momentary_max(x) if x.ndim == 1 else float("nan")
    print("%-28s %6.2fs  ch=%d  peak=%6.1f dBFS  I=%s LUFS  Mmax=%.1f" % (rel, dur, ch, pk, lufs(x), m))


# --- Derpy ------------------------------------------------------------------------------------

def homestead_day():
    # Birds in a village centre on a quiet Sunday morning (the "distant town" is the
    # recording's own space), thickened with a meadow's birds an octave of distance lower.
    a = load("562249", stereo=True)
    b = load("440807", stereo=True)
    a = cut(a, 4.0, 40.0)
    b = cut(b, 10.0, 46.0)
    b = np.stack([S.lowpass(b[:, c], 6000) for c in range(2)], 1)
    x = a + 0.5 * b
    x = np.stack([S.highpass(x[:, c], 120) for c in range(2)], 1)
    x = loop_xfade(x, 34.0, 2.0)
    return loud(x, -27.0)


def wing_flaps():
    # A towel waved and sped up (the author's own description): soft, airy, not a real
    # bird. Lighter still: a touch faster and the low end cut.
    x = load("71417")
    x = cut(x, 2.0, 8.5)
    x = speed(x, 1.18)
    x = S.highpass(x, 450, 4)
    x = loop_xfade(x, 4.5, 0.6)
    return mloud(x, -24.0)


def whoosh_by():
    # Swells in and peaks 1.05 s after the call (shot 3 starts 1.25 s before the impact),
    # so the rush crests just before the bonk, then dies.
    x = load("169867")
    x = S.highpass(speed(x, 1.5), 300, 4)
    i = int(np.argmax(np.abs(x)))
    lead = int(1.05 * SR)
    if i < lead:  # the source swells for less than 1.05 s: start in silence
        x = np.concatenate([np.zeros(lead - i), x])
        i = lead
    x = x[i - lead:i - lead + int(1.35 * SR)]
    return mloud(fades(x, 0.15, 0.2), -18.0)


def bonk():
    # A hollow wooden cartoon knock with a little boing after it (Qvantor's bonk), with a
    # jaw harp boing under it for the stuck-to-the-wall wobble.
    k = load("882289")
    k = fades(cut(k, 0.0, 0.62), 0.0, 0.1)
    j = load("161122")
    i = int(np.argmax(np.abs(j) > 0.3 * np.max(np.abs(j))))
    j = fades(j[max(0, i - 200):i + int(0.85 * SR)], 0.005, 0.25)
    x = mix((k, 0.0, 1.0), (peak(j, -1.0), 0.05, 0.35))
    return mloud(x, -13.0)


def letters_burst():
    # Papers thrown into the air: the busiest throw in the take, plus a puff of air.
    p = load("418634")
    seg = cut(p, 1.45, 3.0)
    seg = fades(seg, 0.01, 0.4)
    rng = np.random.default_rng(12)
    n = int(0.25 * SR)
    puff = S.bandpass(rng.standard_normal(n), 300, 2500) * S.env_ad(n, 0.005, 0.06)
    x = mix((peak(seg, -1.0), 0.0, 1.0), (peak(puff, -1.0), 0.0, 0.3))
    return mloud(x, -18.0)


def letters_flutter():
    # Loose pages flipping and fluttering as forty letters come down: 6 s, thinning out.
    p = load("382654")
    x = cut(p, 0.0, 7.0)
    x = S.highpass(x, 400)
    t = np.arange(len(x)) / SR
    x *= np.exp(-t / 3.5)
    return mloud(fades(x, 0.05, 1.5), -26.0)


def wall_slide():
    # An attic window squeaking open: a short rubbery squeak, the slide down the wall.
    x = load("51047")
    x = cut(x, 0.0, 0.5)
    return mloud(fades(S.highpass(x, 200), 0.01, 0.12), -21.0)


def fall_whistle():
    return mloud(S.slide_whistle(0.55, 1900.0, 520.0), -21.0)


def spin_swish():
    # Two quick swishes 0.22 s apart: she turns round as she drops (0.5 s).
    w = load("683101")
    i = int(np.argmax(np.abs(w)))
    w = fades(w[max(0, i - int(0.1 * SR)):i + int(0.2 * SR)], 0.02, 0.1)
    x = mix((w, 0.0, 0.8), (speed(w, 1.12), 0.22, 1.0))
    return mloud(x, -22.0)


def rump_thud():
    # A little cartoon thud with Jofae's bounce on top: lands, bounces, still.
    t = load("339114")
    t = cut(t, 0.15, 1.1)
    b = load("383240")
    b = cut(b, 0.0, 0.45)
    x = mix((peak(fades(t, 0.002, 0.2), -1.0), 0.0, 1.0), (peak(fades(b, 0.002, 0.1), -1.0), 0.02, 0.45))
    return mloud(x, -18.0)


def dazed_stars():
    return mloud(S.tweets(1.8), -24.0)


def head_shake():
    x = load("578405")
    x = cut(x, 0.0, 0.7)
    return mloud(fades(x, 0.003, 0.15), -20.0)


def okay_sparkle():
    s = load("511485")
    s = cut(s, 0.0, 0.9)
    x = mix((peak(S.sparkle(), -1.0), 0.0, 1.0), (peak(fades(s, 0.002, 0.2), -1.0), 0.0, 0.4))
    return mloud(x, -20.0)


def derpy_theme():
    return loud(S.derpy_theme(), -18.0)


def derpy_tag():
    return loud(S.derpy_tag(), -19.0)


# --- Maud -------------------------------------------------------------------------------------

def river():
    x = load("446019", stereo=True)
    x = cut(x, 6.0, 40.0)
    x = np.stack([S.lowpass(S.highpass(x[:, c], 90), 9000) for c in range(2)], 1)
    x = loop_xfade(x, 32.0, 2.0)
    return loud(x, -27.0)


def breeze():
    # Synthesised (tools/scene_synth.py breeze): the CC0 field recordings tried were mostly
    # low mic-wind rumble, wrong for a still riverbank; this is a soft airy breath that loops.
    x = S.breeze(40.0)
    st = np.stack([x, np.roll(x, int(0.37 * SR))], 1)  # a little width: the same air, offset
    return loud(st, -32.0)


def _plonk(pitch, low_gain, tap):
    b = load("325268")
    i = int(np.argmax(np.abs(b) > 0.4 * np.max(np.abs(b))))
    hit = fades(b[max(0, i - 100):i + int(0.45 * SR)], 0.001, 0.2)
    hit = speed(hit, pitch)
    # the cartoon "plonk" body: a short low, hollow modal tone under the real hit
    body = S.modal(240.0 * pitch, 0.35, [1.0, 2.32, 4.1], [1.0, 0.3, 0.1], [0.07, 0.03, 0.015],
                   attack=0.001)
    first = mix((peak(hit, -1.0), 0.0, 1.0), (peak(body, -1.0), 0.0, low_gain))
    # the tween bounces the rock 3 cm and sets it down again 0.12 s later: a small second tap
    return mix((first, 0.0, 1.0), (first, 0.12, tap))


def rock_plonk():
    return mloud(_plonk(1.08, 0.45, 0.18), -19.0)


def boulder_plonk():
    return mloud(_plonk(0.86, 0.65, 0.22), -16.0)


def maud_open():
    return loud(S.maud_open(), -22.0)


def maud_end():
    return loud(S.maud_end(), -23.0)


# --- Pinkie Pie (all synthesised) -------------------------------------------------------------

def party_horn():
    # A paper party blowout: a buzzy reed (a narrow pulse wave, the kazoo-like membrane) that
    # starts flat and slides up as the paper unrolls, a wobble from the blowing, a breathy
    # edge, and a little droop at the end as it curls back.
    sec = 1.0
    t = S.t_axis(sec)
    f = 300.0 * (1 + 0.12 * (1 - np.exp(-t / 0.08))) * (1 - 0.06 * np.clip((t - 0.78) / 0.2, 0, 1))
    f = f * (1 + 0.025 * np.sin(2 * np.pi * 7.5 * t))
    ph = np.cumsum(f) / SR
    pulse = ((ph % 1.0) < 0.18).astype(float) - 0.18
    rng = np.random.default_rng(21)
    breath = S.bandpass(rng.standard_normal(len(t)), 1800, 5200) * 0.12
    buzz = S.bandpass(pulse, 250, 4200) + breath
    env = np.clip(t / 0.03, 0, 1) * np.clip((sec - t) / 0.12, 0, 1)
    return mloud(buzz * env, -16.0)


def party_pop():
    # A balloon-ish cartoon pop: a sharp noise crack, a low thump, a pitch-dropping blip.
    sec = 0.3
    t = S.t_axis(sec)
    rng = np.random.default_rng(22)
    crack = S.highpass(rng.standard_normal(len(t)), 1200) * np.exp(-t / 0.012)
    thump = np.sin(2 * np.pi * 95 * t) * np.exp(-t / 0.05)
    f = 1400 * np.exp(-t / 0.03) + 300
    blip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06) * 0.5
    return mloud(crack + thump * 0.8 + blip, -14.0)


def pop_up():
    # Her pop-up out of somewhere too small: a quick rising spring.
    t = S.t_axis(0.35)
    f = 220 * (1 + 2.2 * np.clip(t / 0.12, 0, 1)) * (1 + 0.2 * np.exp(-t / 0.1) * np.sin(2 * np.pi * 16 * t))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * S.env_ad(len(t), 0.003, 0.11)
    return mloud(y, -17.0)


def pinkie_tag():
    # A bouncy little xylophone tag, C major up and a hop at the top, a pinch of reverb.
    notes = [(72, 0.0), (76, 0.12), (79, 0.24), (84, 0.36), (83, 0.5), (84, 0.58), (88, 0.72)]
    tr = np.zeros(int(1.6 * SR))
    for m, at in notes:
        S.place(tr, S.xylo(S.midi_hz(m), 0.4), at, 0.8)
    S.place(tr, S.woodblock(1300.0), 0.72, 0.4)
    return loud(S.reverb(tr, 0.9, 0.15), -20.0)


CUES = {
    "derpy/homestead_day.ogg": homestead_day,
    "derpy/wing_flaps.ogg": wing_flaps,
    "derpy/whoosh_by.wav": whoosh_by,
    "derpy/bonk.wav": bonk,
    "derpy/letters_burst.wav": letters_burst,
    "derpy/letters_flutter.ogg": letters_flutter,
    "derpy/wall_slide.wav": wall_slide,
    "derpy/fall_whistle.wav": fall_whistle,
    "derpy/spin_swish.wav": spin_swish,
    "derpy/rump_thud.wav": rump_thud,
    "derpy/dazed_stars.ogg": dazed_stars,
    "derpy/head_shake.wav": head_shake,
    "derpy/okay_sparkle.wav": okay_sparkle,
    "derpy/derpy_theme.ogg": derpy_theme,
    "derpy/derpy_tag.ogg": derpy_tag,
    "maud/river.ogg": river,
    "maud/breeze.ogg": breeze,
    "maud/rock_plonk.wav": rock_plonk,
    "maud/boulder_plonk.wav": boulder_plonk,
    "maud/maud_open.ogg": maud_open,
    "maud/maud_end.ogg": maud_end,
    "pinkie/party_horn.wav": party_horn,
    "pinkie/party_pop.wav": party_pop,
    "pinkie/pop_up.wav": pop_up,
    "pinkie/pinkie_tag.ogg": pinkie_tag,
}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", default="")
    args = ap.parse_args()
    want = [w for w in args.only.split(",") if w]
    for rel, fn in CUES.items():
        name = os.path.splitext(os.path.basename(rel))[0]
        if want and name not in want:
            continue
        write(rel, fn())


if __name__ == "__main__":
    main()
