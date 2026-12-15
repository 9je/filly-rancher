#!/usr/bin/env bash
# Rebuild the local voice bake-off stack under tools/voice/ (gitignored, about 30 GB).
# No sudo: glslang and ninja come from user-space downloads. See
# docs/research/voice_bakeoff.md for what each piece is and how the takes were made.
# Run from the repo root. Each step skips itself when its output already exists.
set -euo pipefail
ROOT=$(pwd)
V=$ROOT/tools/voice
S=$ROOT/tools/voice_setup
mkdir -p "$V/src" "$V/models"

# 1. Build tools: ninja (pip) and glslang (Khronos release binaries).
[ -x "$V/venv-build/bin/ninja" ] || { uv venv -q "$V/venv-build"; uv pip install -q -p "$V/venv-build" ninja; }
if [ ! -x "$V/glslang/bin/glslangValidator" ]; then
  mkdir -p "$V/glslang"; (cd "$V/glslang" && gh release download main-tot -R KhronosGroup/glslang \
    -p glslang-main-linux-x86_64-release.tar.gz && tar xzf glslang-main-linux-x86_64-release.tar.gz && rm ./*.tar.gz)
fi
export PATH=$V/glslang/bin:$V/venv-build/bin:$PATH

# 2. vulkan-tts at the tested commit, plus the AMD patch (dispatch budgets for RADV,
#    58-speaker MOSS checkpoints, a more useful dispatch-limit error).
if [ ! -d "$V/src/vulkan-tts" ]; then
  git clone https://github.com/ZDisket/vulkan-tts "$V/src/vulkan-tts"
  git -C "$V/src/vulkan-tts" checkout 7916c4911a7c3d43ee6ec8424106e865fcbcdc37
  git -C "$V/src/vulkan-tts" apply "$S/vulkan-tts-amd.patch"
fi
for d in qwen3_vulkan_tts vulkan_tts; do
  (cd "$V/src/vulkan-tts/$d" && cmake --preset release -DBUILD_TESTING=OFF >/dev/null && cmake --build --preset release -j8)
done

# 3. Weights (plain curl: the hf CLI's xet transfer stalled on this PC).
dl() { [ -s "$2" ] || curl -sL --fail -o "$2" "https://huggingface.co/$1"; }
mkdir -p "$V/models/chollima2"
for f in conditioning_config.json decoder.bin decoder.tsv qwen3-int8.bin qwen3-int8.tsv speaker_id_map_44.csv tokenizer.bin vocoder.bin vocoder.tsv; do
  dl "ZDisket/Chollima-2/resolve/main/$f" "$V/models/chollima2/$f"
done
mkdir -p "$V/models/mossvk"
for f in codec.bin codec.tsv vocoder.bin vocoder.tsv; do dl "ZDisket/moss-tts-pny-vulkan/resolve/main/$f" "$V/models/mossvk/$f"; done
P=$V/models/ponybook
mkdir -p "$P/moss_tts_local_clipper_checkpoint" "$P/moss_tts_torchopt_runner_bundle" "$P/voice_patch"
for f in pytorch_model-00001-of-00002.bin pytorch_model-00002-of-00002.bin pytorch_model.bin.index.json config.json tokenizer.json; do
  dl "ifuckinglovemares/ponybook-tts/resolve/main/moss_tts_local_clipper_checkpoint/$f" "$P/moss_tts_local_clipper_checkpoint/$f"
done
dl ifuckinglovemares/ponybook-tts/resolve/main/moss_tts_torchopt_runner_bundle/speaker_id_map.csv "$P/moss_tts_torchopt_runner_bundle/speaker_id_map.csv"
dl ifuckinglovemares/ponybook-tts/resolve/main/voice_patch/adapter_model.safetensors "$P/voice_patch/adapter_model.safetensors"

# 4. Export Ponybook (58 speakers, includes Derpy) to a vulkan-tts FP16 pack (CPU torch).
if [ ! -s "$V/models/pb_base/tts-f16.bin" ]; then
  [ -x "$V/venv-export/bin/python" ] || { uv venv -q "$V/venv-export"
    uv pip install -q -p "$V/venv-export" torch --index-url https://download.pytorch.org/whl/cpu
    uv pip install -q -p "$V/venv-export" numpy safetensors tokenizers regex; }
  "$V/venv-export/bin/python" -I "$S/export_ponybook.py" "$P/moss_tts_local_clipper_checkpoint" \
    "$P/moss_tts_torchopt_runner_bundle/speaker_id_map.csv" "$V/models/pb_base" 0 f16
  for f in codec.bin codec.tsv vocoder.bin vocoder.tsv; do ln -sf ../mossvk/$f "$V/models/pb_base/$f"; done
fi

# 5. Checker venv (faster-whisper on CPU) and the PPP Derpy clips for IndexTTS-2.
[ -x "$V/venv-data/bin/python" ] || { uv venv -q "$V/venv-data"
  uv pip install -q -p "$V/venv-data" pyarrow huggingface_hub fsspec soundfile numpy faster-whisper "av<16"; }
[ -s "$V/derpy_maud_index.tsv" ] || "$V/venv-data/bin/python" -I "$S/scan_ppp.py" "$V/derpy_maud_index.tsv"
[ -d "$V/refs/derpy" ] || "$V/venv-data/bin/python" -I "$S/extract_ppp.py" "$V/derpy_maud_index.tsv" Derpy "$V/refs/derpy"

# 6. IndexTTS-2 (CPU torch 2.8, Python 3.11) and its weights.
if [ ! -d "$V/src/index-tts" ]; then
  git clone https://github.com/index-tts/index-tts "$V/src/index-tts"
  git -C "$V/src/index-tts" checkout d9e41aac89fd00b3d71497fddb287b7f24613712
fi
if [ ! -x "$V/venv-index/bin/python" ]; then
  uv venv -q -p 3.11 "$V/venv-index"
  uv pip install -q -p "$V/venv-index" "torch==2.8.*" "torchaudio==2.8.*" --index-url https://download.pytorch.org/whl/cpu
  uv pip install -q -p "$V/venv-index" -e "$V/src/index-tts" --no-deps
  sed -n '/^dependencies/,/^\]/p' "$V/src/index-tts/pyproject.toml" | grep '^  "' \
    | grep -v -E '"torch|"torchaudio|wetext|keras|tensorboard|opencv|modelscope|matplotlib' | tr -d '",' | sed 's/^ *//' > /tmp/idx_reqs.txt
  echo WeTextProcessing >> /tmp/idx_reqs.txt
  uv pip install -q -p "$V/venv-index" -r /tmp/idx_reqs.txt modelscope==1.27.0 matplotlib
fi
I=$V/models/indextts2
mkdir -p "$I/hf_cache/w2v-bert-2.0" "$I/hf_cache/bigvgan"
for f in gpt.pth s2mel.pth bpe.model config.yaml feat1.pt feat2.pt wav2vec2bert_stats.pt; do dl "IndexTeam/IndexTTS-2/resolve/main/$f" "$I/$f"; done
for f in config.json preprocessor_config.json model.safetensors; do dl "facebook/w2v-bert-2.0/resolve/main/$f" "$I/hf_cache/w2v-bert-2.0/$f"; done
dl amphion/MaskGCT/resolve/main/semantic_codec/model.safetensors "$I/hf_cache/semantic_codec_model.safetensors"
dl funasr/campplus/resolve/main/campplus_cn_common.bin "$I/hf_cache/campplus_cn_common.bin"
for f in config.json bigvgan_generator.pt; do dl "nvidia/bigvgan_v2_22khz_80band_256x/resolve/main/$f" "$I/hf_cache/bigvgan/$f"; done
echo "voice stack ready"
