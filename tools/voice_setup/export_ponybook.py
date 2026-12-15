"""Export the Ponybook TTS checkpoint to vulkan-tts MOSS packs, optionally merging
the voice_patch LoRA at a given blend (0 = off, 1 = full alpha/r)."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "voice/src/vulkan-tts/vulkan_tts/tools"))
import export_assets as ea  # noqa: E402
import torch  # noqa: E402
from safetensors.torch import load_file  # noqa: E402

ckpt, speakers, out, blend = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3]), float(sys.argv[4])
lora = {}
if blend > 0:
    raw = load_file(str(ckpt.parent / "voice_patch/adapter_model.safetensors"))
    for k, a in raw.items():
        if k.endswith(".lora_A.weight"):
            mod = k[len("base_model.model."):-len(".lora_A.weight")]
            b = raw[k.replace("lora_A", "lora_B")]
            lora[mod + ".weight"] = (a.float(), b.float())
    print("lora modules", len(lora), "scale", 2.0 * blend, flush=True)

merged = 0


def patched():
    global merged
    for name, t in ea.shard_tensors(ckpt):
        if name in lora:
            a, b = lora[name]
            t = (t.float() + (2.0 * blend) * (b @ a)).to(t.dtype)
            merged += 1
        yield name, t


ea.export_tokenizer(ckpt, speakers, out)
torch.set_num_threads(8)
prec = sys.argv[5] if len(sys.argv) > 5 else "int8"
ea.write_tensors(out / f"tts-{prec}", patched(), quantize=prec == "int8")
print("merged", merged, "of", len(lora), flush=True)
