#!/usr/bin/env bash
# Put a generated voice take into the game: silence trimmed, loudness matched to the others.
#   tools/voice_take.sh <take.wav> <pony/line>      e.g. out/trixie/1_smug0_7.wav trixie/1
set -e
cd "$(dirname "$0")/.."
out=game/assets/audio/voice/proof/$2.wav
mkdir -p "$(dirname "$out")"
trim="silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.04"
pre="$trim,areverse,$trim,areverse"
# One plain gain (two passes): the takes keep their own dynamics.
i=$(ffmpeg -hide_banner -nostats -i "$1" -af "$pre,ebur128" -f null - 2>&1 | grep -oP "^\s+I:\s+\K-?[\d.]+" | tail -1)
g=$(python3 -c "print(max(-20,min(24,-18-($i))))")
ffmpeg -v error -y -i "$1" -af "$pre,volume=${g}dB,alimiter=limit=0.89:level=false" -ac 1 -ar 32000 -c:a pcm_s16le "$out"
echo "TAKE $2 gain=${g} dB $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out") s"
