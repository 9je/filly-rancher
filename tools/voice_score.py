"""Numbers for voice takes, on the GPU (VOICE_DEV=cpu for the CPU): UTMOS (naturalness, 1 to 5) and likeness to the pony's own
show clips (cosine of speaker embeddings, to compare with the 'show' row, which is
real clips held out from the average). Library for voice_make.py; alone it prints a table:

    venv-sovits/bin/python -I <this file> <tools/voice dir> <pony> <wav> [wav ...]
"""
import glob, os, random, sys
import numpy as np, soundfile as sf, torch, torchaudio

V = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 and os.path.isdir(sys.argv[1]) else os.getcwd()
G = V + "/src/GPT-SoVITS/GPT_SoVITS"
sys.path[:0] = [V + "/models/utmos/code", G + "/eres2net", G]
from speechmos.utmos22.strong.model import UTMOS22Strong
import kaldi
from ERes2NetV2 import ERes2NetV2

torch.set_num_threads(int(os.environ.get("VOICE_THREADS", 4)))
torch.backends.cudnn.enabled = False  # MIOpen compiles a kernel for every new clip length: minutes
_mos = UTMOS22Strong()
_mos.load_state_dict(torch.load(V + "/models/utmos/utmos22.pt", map_location="cpu", weights_only=True))
D = os.environ.get("VOICE_DEV", "cuda")
_mos.eval().to(D)
_sv = ERes2NetV2(baseWidth=24, scale=4, expansion=4)
_sv.load_state_dict(torch.load(G + "/pretrained_models/sv/pretrained_eres2netv2w24s4ep4.ckpt", map_location="cpu", weights_only=True))
_sv.eval().to(D)


def load(path):
    a, sr = sf.read(path, dtype="float32", always_2d=True)
    return torchaudio.functional.resample(torch.from_numpy(a.mean(1)), sr, 16000)


@torch.no_grad()
def mos(w):
    # one loudness for all: UTMOS likes louder takes
    w = w / (w.pow(2).mean().sqrt() + 1e-6) * 0.06
    return float(_mos(w[None].to(D), 16000))


@torch.no_grad()
def emb(w):
    if len(w) < 16000: w = w.repeat(int(16000 // len(w)) + 1)
    f = kaldi.fbank(w[None], num_mel_bins=80, sample_frequency=16000, dither=0)
    e = _sv.forward3(f[None].to(D))[0].cpu()
    return e / e.norm()


def bank(pony, n=40):
    """(average of n clips, likeness of 12 held-out clips, UTMOS of those)"""
    d = {"rainbowdash": "rainbowdash2"}.get(pony, pony)
    c = sorted(glob.glob(f"{V}/data/{d}/*.wav") or glob.glob(f"{V}/vast/data/{d}/*.wav"))
    c = [x for x in c if 1.5 <= sf.info(x).duration <= 8]
    random.Random(5).shuffle(c)
    held = c[:min(12, len(c) // 3)]; rest = c[len(held):][:n]
    m = torch.stack([emb(load(x)) for x in rest]).mean(0); m = m / m.norm()
    hw = [load(x) for x in held]
    return m, [float(m @ emb(w)) for w in hw], [mos(w) for w in hw]


if __name__ == "__main__":
    m, s, u = bank(sys.argv[2])
    print(f"{sys.argv[2]}\tSHOW\tmos {np.mean(u):.2f} sd {np.std(u):.2f}\tlike {np.mean(s):.3f} min {min(s):.3f}")
    r = []
    for p in sys.argv[3:]:
        w = load(p); r.append((mos(w), float(m @ emb(w))))
        if os.environ.get("EACH"): print(f"  {os.path.basename(p)}\t{r[-1][0]:.2f}\t{r[-1][1]:.3f}")
    r = np.array(r); print(f"{sys.argv[2]}\tTAKES {len(r)}\tmos {r[:,0].mean():.2f} min {r[:,0].min():.2f}\tlike {r[:,1].mean():.3f} min {r[:,1].min():.3f}")
