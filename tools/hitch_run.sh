#!/usr/bin/env bash
# ONE HITCH RUN ON THE REAL RENDERER (scenes/test/frame_book.gd writes down every slow frame).
#   tools/hitch_run.sh <new|cold|warm> <tag> <probe> [probe args]    out in $HITCH_DIR/runs/<tag>.<how>
# new:  no shader cache at all, Godot's or the driver's (a first start: minutes of it). `new boot place_hitch --place=none`
#       once, and its caches are kept as the state in which play begins on a PC that has never played.
# cold: starts from those: everything the loading screen makes is there, everything first met in play is not.
# HITCH_GODOT=--verbose: Godot also names every shader it did not find ready ("Shader cache miss").
# warm: what the last run with this tag left.
R=$(cd "$(dirname "$0")/.." && pwd); SP=/home/admin/Documents/filly-rancher/scratchpad
D=${HITCH_DIR:?a scratch folder, absolute}; how=$1 tag=$2 probe=$3; shift 3
mkdir -p "$D/runs" "$D/done" "$D/mesa"; name=hh_$tag; f=$D/done/$tag.$how; rm -f "$f"
export MESA_SHADER_CACHE_DIR=$D/mesa/$tag
[ "$how" = warm ] || rm -rf "$SP/sb_run_$name" "$MESA_SHADER_CACHE_DIR"
[ "$how" = cold ] && { [ -d "$D/kept" ] || { echo "no kept caches: run 'new boot place_hitch --place=none' first"; exit 2; }
  cp -r "$D/kept/sb" "$SP/sb_run_$name"; cp -r "$D/kept/mesa" "$MESA_SHADER_CACHE_DIR"; }
mkdir -p "$MESA_SHADER_CACHE_DIR"
FILLY_BOOK_DONE=$f GPU_MEM_WAIT=1500 GPU_ROOT=$R GPU_DONE="^BOOK closes" GPU_STALL=${GPU_STALL:-240} \
  bash $SP/gpu_run.sh $name "$f" --resolution 1920x1080 ${HITCH_GODOT:-} -s res://scenes/test/$probe.gd -- --hitches "$@" 2>&1 | tail -4
cp "$SP/run_$name.out" "$D/runs/$tag.$how"
[ "$how" = new ] && [ -f "$f" ] && { rm -rf "$D/kept"; mkdir -p "$D/kept"; mv "$SP/sb_run_$name" "$D/kept/sb"; mv "$MESA_SHADER_CACHE_DIR" "$D/kept/mesa"; }
[ "$how" = warm ] && rm -rf "$SP/sb_run_$name" "$MESA_SHADER_CACHE_DIR"
echo "$(date +%T) $tag $how, load $(cut -d' ' -f1 /proc/loadavg): $(grep -a '^BOOK closes' "$D/runs/$tag.$how")"
