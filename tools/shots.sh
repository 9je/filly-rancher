#!/usr/bin/env bash
# Bookmark shots (game/scenes/test/bookmark_shots.gd) on the GPU, the same frame every time:
#   tools/shots.sh [first_view,yard] [out_dir]
# Default out: playtest/<date>/shots/<name>.png (1600x900). Takes the shared GPU lock and the
# headless weston (scratchpad/gpu_run2.lock, weston_up.sh), sandboxes XDG_DATA_HOME, and gives up
# after 15 minutes. FR_ROOT=<checkout> shoots another checkout (a before tree) with this script.
set -uo pipefail
ROOT=${FR_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}
cd "$ROOT"
names=${1:-first_view,yard}
out=${2:-$ROOT/playtest/$(date +%F)/shots}
mkdir -p "$out"
S=/home/admin/Documents/filly-rancher/scratchpad
exec 9>"$S/gpu_run2.lock"
flock 9
source "$S/gpu_env.sh"
bash "$S/weston_up.sh" 9>&- || { echo "SHOTS_FAILED weston"; exit 1; }
sb=$(mktemp -d)
export XDG_DATA_HOME=$sb TMPDIR=$sb
timeout 900 tools/bin/godot --display-driver wayland --audio-driver Dummy --path game \
  --log-file "$sb/shots.log" -s res://scenes/test/bookmark_shots.gd -- --out="$out" --shots="$names" \
  > "$sb/shots.out" 2>&1 9>&- &
gp=$!
# Godot can hang on exit under weston: once it prints SHOTS_OK it is stopped.
while kill -0 $gp 2>/dev/null; do
  if grep -q "SHOTS_OK" "$sb/shots.out" 2>/dev/null; then sleep 3; kill $gp 2>/dev/null; break; fi
  sleep 2
done
wait $gp 2>/dev/null
grep "SHOT \|SHOTS_OK\|SCRIPT ERROR" "$sb/shots.out"
grep -q "SHOTS_OK" "$sb/shots.out" || { echo "SHOTS_FAILED see $sb/shots.out"; exit 1; }
rm -rf "$sb"
echo "wrote $out"
