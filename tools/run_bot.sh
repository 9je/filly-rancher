#!/usr/bin/env bash
# Run one playtest bot (OVERHAUL.md 4b) on the GPU through the headless weston, sandboxed
# (saves and settings in a temp dir, never the owner's folder), with the session log on and
# screenshots to playtest/<date>/<bot>_<seed>/.
#   tools/run_bot.sh <bot> <minutes> [seed] [extra bot args...]
#   bot: chaos | naive | skipper | optimizer | speedrunner
# Prints the bot's own result lines; the log is playtest/<date>/<bot>_<seed>/session.jsonl.
set -uo pipefail
cd "$(dirname "$0")/.."
BOT=$1; MIN=$2; SEED=${3:-1}; shift; shift; [ $# -gt 0 ] && shift
DATE=$(date +%F)
OUT="$(pwd)/playtest/$DATE/${BOT}_$SEED"
mkdir -p "$OUT/shots"
# Shares the one GPU with renders: take the same lock gpu_run.sh takes (fd 9 closed for children).
exec 9>"$(pwd)/scratchpad/gpu_run2.lock"
flock 9
source scratchpad/gpu_env.sh
bash scratchpad/weston_up.sh 9>&- || exit 1
SB=$(mktemp -d)
export XDG_DATA_HOME="$SB/data" XDG_CONFIG_HOME="$SB/config" FILLY_TEST_SAVE_DIR="$SB/saves"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$FILLY_TEST_SAVE_DIR"
case "$BOT" in
  chaos) SCRIPT=res://bots/chaos_bot.gd; ARGS=(--minutes="$MIN" --seed="$SEED" --shots="$OUT/shots") ;;
  naive|skipper) SCRIPT=res://bots/naive_bot.gd; ARGS=(--minutes="$MIN" --seed="$SEED" --shots="$OUT/shots" --mode="$BOT") ;;
  optimizer|speedrunner) SCRIPT=res://bots/informed_bot.gd; ARGS=(--minutes="$MIN" --seed="$SEED" --shots="$OUT/shots" --mode="$BOT") ;;
  *) echo "unknown bot $BOT"; exit 2 ;;
esac
LIMIT=$(( ${MIN%.*} * 60 + 900 ))
# MOVIE=<abs path.avi> records the run with sound (Godot movie maker, MJPEG + PCM) at
# MOVIE_FPS (30); it runs slower than real time, so the limit is doubled.
EXTRA=(); FPS=60
if [ -n "${MOVIE:-}" ]; then FPS=${MOVIE_FPS:-30}; EXTRA=(--write-movie "$MOVIE"); LIMIT=$(( LIMIT * 3 )); fi
timeout "$LIMIT" tools/bin/godot --display-driver wayland --audio-driver Dummy --resolution 1600x900 \
  "${EXTRA[@]}" --fixed-fps "$FPS" --log-file "$OUT/godot.log" --path game -s "$SCRIPT" -- "${ARGS[@]}" \
  --session-log="$OUT/session.jsonl" "$@" > "$OUT/stdout.txt" 2>&1 9>&-
RC=$?
rm -rf "$SB"
grep -E "_DONE|_BUG|_OK|_FAILED|SCRIPT ERROR|PLAYTHROUGH_STEP" "$OUT/stdout.txt" | tail -40
echo "RUN_BOT $BOT seed=$SEED rc=$RC out=$OUT"
