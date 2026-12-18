#!/usr/bin/env bash
# One character's catching game, alone, sped up: win run + fail run. 2 min hard limit each.
#   tools/char_game_test.sh <pony_id> [win|fail|both]   (default both)
# Shot (needs the GPU, runs under scratchpad/gpu_run.sh conventions):
#   SHOT=/abs/out.png SHOT_T=6 tools/char_game_test.sh <pony_id> shot
set -uo pipefail
cd "$(dirname "$0")/.."
P="${1:?pony id}"; M="${2:-both}"
SB="$(mktemp -d)"; export XDG_DATA_HOME="$SB"
run() {
  timeout 120 tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --log-file "$SB/l.log" \
    --path game -s res://scenes/test/char_game_harness.gd -- --pony="$P" --mode="$1" 2>&1 \
    | grep -E "CHARGAME_|SCRIPT ERROR|ERROR:|HINT|SAY|BOT E" | head -40
}
rc=0
if [ "$M" = shot ]; then
  source scratchpad/gpu_env.sh 2>/dev/null || true
  timeout 120 tools/bin/godot --audio-driver Dummy --fixed-fps 60 --log-file "$SB/l.log" --path game \
    -s res://scenes/test/char_game_harness.gd -- --pony="$P" --mode=win --shot="${SHOT:?}" --shot-t="${SHOT_T:-6}" 2>&1 \
    | grep -E "CHARGAME_|SCRIPT ERROR" | head
  rm -rf "$SB"; exit 0
fi
for m in win fail; do
  [ "$M" = both ] || [ "$M" = "$m" ] || continue
  out="$(run $m)"; echo "[$m] $out" | grep -E "CHARGAME_(PASS|FAIL)|SCRIPT ERROR|ERROR" | head -5
  echo "$out" | grep -q "CHARGAME_PASS" || rc=1
  echo "$out" | grep -q "SCRIPT ERROR" && rc=1
done
rm -rf "$SB"
[ $rc = 0 ] && echo "CHAR_GAME_OK $P" || echo "CHAR_GAME_FAILED $P"
exit $rc
