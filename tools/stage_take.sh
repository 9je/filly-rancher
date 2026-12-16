#!/usr/bin/env bash
# Ask the running replay stage for one take and review it:
#   tools/stage_take.sh <tag> scene=<name> [bank=x,z water=x,z]    (or: tools/stage_take.sh quit)
# Writes frames to scratchpad/takes/<tag>/, prints the scene's report lines, timing and the
# per-shot flicker, and leaves review strips in scratchpad/takes/<tag>/review/.
R=/home/admin/Documents/filly-rancher
S=$R/scratchpad/stage
if [ "$1" = quit ]; then
  # Quit asks nicely, then stops the stage's own pid (its teardown can hang).
  echo quit > $S/req.txt; pid=$(cat $S/pid 2>/dev/null)
  for i in $(seq 30); do [ -n "$pid" ] && kill -0 $pid 2>/dev/null || break; sleep 1; done
  [ -n "$pid" ] && kill -0 $pid 2>/dev/null && kill $pid
  rm -f $S/ready.txt; exit 0
fi
[ -f $S/ready.txt ] || { echo "stage not ready (start scratchpad/gpu_stage.sh)"; exit 1; }
tag=$1; shift
O=$R/scratchpad/takes/$tag
rm -rf $O; mkdir -p $O
before=$(wc -l < $S/stage.out)
t0=$(date +%s)
echo "$* out=$O" > $S/req.txt
for i in $(seq 1800); do [ -f $O/done.txt ] && break; sleep 1; done
[ -f $O/done.txt ] || { echo "TAKE TIMEOUT"; exit 1; }
echo "TAKE $tag $(( $(date +%s) - t0 ))s wall"
tail -n +$((before + 1)) $S/stage.out | grep -E "STAGE_TAKE|STAGE_RELOAD|FACE_|PATH_|WALL_DEPTH|SIGHT_HIDE|SCRIPT ERROR|ERROR:.*\.gd|at: " | grep -v "Parameter" | head -30
python3 $R/tools/review_clip.py $O $O/run.out | sed 's/ worst.*//'
