#!/usr/bin/env bash
# Put a generated voice take into the game: loudness matched to the others, silence trimmed.
#   tools/voice_take.sh <take.wav> <pony/line>      e.g. out/trixie/1_smug0_7.wav trixie/1
set -e
cd "$(dirname "$0")/.."
out=game/assets/audio/voice/proof/$2.wav
mkdir -p "$(dirname "$out")"
# One plain gain (two passes): the takes keep their own dynamics. Gain BEFORE the trim: on a quiet
# take the threshold sat 12 dB under the voice and ate the ends of words.
i=$(ffmpeg -hide_banner -nostats -i "$1" -af "apad=pad_dur=0.5,ebur128" -f null - 2>&1 | grep -oP "^\s+I:\s+\K-?[\d.]+" | tail -1)
g=$(python3 -c "print(round(max(-20,min(24,-18-($i))),1))")
trim="silenceremove=start_periods=1:start_threshold=-46dB:start_silence=0.05"
ffmpeg -v error -y -i "$1" -af "volume=${g}dB,$trim,areverse,$trim,areverse,alimiter=limit=0.84:level=false" -ac 1 -ar 32000 -c:a pcm_s16le "$out"
echo "TAKE $2 gain=${g} dB $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$out") s"
