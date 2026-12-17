#!/bin/bash
# encode_clip.sh <frames dir> <out.mp4> <start frame> <end frame>: movie-writer frames to H.264.
set -e
D=$1; OUT=$2; S=$3; E=$4
ffmpeg -y -loglevel error -framerate 30 -start_number $S -i "$D/f%08d.png" -frames:v $((E - S)) \
  -vf "scale=${CLIP_W:-1280}:-2" -c:v libx264 -pix_fmt yuv420p -crf ${CLIP_CRF:-22} -movflags +faststart "$OUT"
