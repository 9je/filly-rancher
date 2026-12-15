"""Ear-free timbre proxy: CAM++ speaker-embedding cosine similarity of each proof take
to real show clips of the same pony (clips NOT used as cloning references).
Run: tools/voice/venv-index/bin/python tools/voice_setup/speaker_sim.py"""
import sys, glob
from pathlib import Path
import torch, torchaudio, librosa
ROOT = Path(__file__).resolve().parents[2]
V = ROOT / "tools/voice"
sys.path.insert(0, str(V / "src/index-tts"))
from indextts.s2mel.modules.campplus.DTDNN import CAMPPlus
m = CAMPPlus(feat_dim=80, embedding_size=192)
m.load_state_dict(torch.load(V / "models/indextts2/hf_cache/campplus_cn_common.bin", map_location="cpu"))
m.eval()

def emb(path):
    a, _ = librosa.load(path, sr=16000)
    a = torch.tensor(a).unsqueeze(0)
    feat = torchaudio.compliance.kaldi.fbank(a, num_mel_bins=80, dither=0, sample_frequency=16000)
    feat = feat - feat.mean(dim=0, keepdim=True)
    with torch.no_grad():
        e = m(feat.unsqueeze(0))[0]
    return e / e.norm()

used = {"25_1827_Happy_clean.wav", "26_505_Neutral_clean.wav", "26_523_Neutral_clean.wav",
        "26_516_Happy_clean.wav", "26_501_Happy+Shouting_clean.wav", "25_1820_Happy_clean.wav"}


def centroid_of(folder):
    clips = [p for p in sorted(glob.glob(str(V / "refs" / folder / "*_clean.wav")))
             if Path(p).name not in used and librosa.get_duration(path=p) >= 1.0]
    real = torch.stack([emb(p) for p in clips])
    tot = real.sum(0)
    loo = [float(real[i] @ ((tot - real[i]) / (tot - real[i]).norm())) for i in range(len(real))]
    c = tot / tot.norm()
    print(f"real {folder} clips vs the rest of {folder}: mean {sum(loo)/len(loo):.3f} (n={len(clips)})")
    return c


proof = ROOT / "game/assets/audio/voice/proof"
cents = {"derpy": centroid_of("derpy"), "maud": centroid_of("maud")}
for folder in ("derpy", "derpy_idx", "maudpie"):
    es = [emb(p) for p in sorted(glob.glob(str(proof / folder / "*.wav")))]
    for name, c in cents.items():
        sims = [float(e @ c) for e in es]
        print(f"{folder:10} vs real {name:6}: mean {sum(sims)/len(sims):.3f} "
              f"min {min(sims):.3f} max {max(sims):.3f} n={len(sims)}")
