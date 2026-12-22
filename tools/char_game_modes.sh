#!/usr/bin/env bash
# Every pony's game, played by its own bot, several at once (headless, physics as fast as the
# CPU goes): tools/char_game_modes.sh [modes] [ponies]   e.g. "recover idle" "bonbon lyra"
# Prints one line per game that fails, then CHAR_MODES_OK or the count. JOBS=4.
set -uo pipefail
cd "$(dirname "$0")/.."
modes="${1:-win recover idle}"
ponies="${2:-$(ls game/char_games/*.gd | xargs -n1 basename | sed 's/\.gd$//' | grep -vE '^(char_game|registry|tumble_helper|kerfuffle)$')}"
run() {
  local m=$1 p=$2 tmp out
  tmp=$(mktemp -d)
  out=$(XDG_DATA_HOME="$tmp" timeout 60 tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --log-file "$tmp/g.log" \
    --path game -s res://scenes/test/char_game_harness.gd -- --pony="$p" --mode="$m" --limit="${LIMIT:-75}" 2>&1)
  rm -rf "$tmp"
  local line err
  line=$(echo "$out" | grep -aE "^CHARGAME_(PASS|FAIL)" | head -1)
  err=$(echo "$out" | grep -aE "SCRIPT ERROR" | head -1)
  echo "$m $p ${line:-CHARGAME_FAIL no result (stuck or crashed)} $err"
}
export -f run
res=$(for m in $modes; do for p in $ponies; do echo "$m $p"; done; done | xargs -P "${JOBS:-4}" -L1 bash -c 'run "$1" "$2"' _)
[ -n "${VERBOSE:-}" ] && echo "$res" | sort
bad=$(echo "$res" | grep -E "CHARGAME_FAIL|SCRIPT ERROR" | sort)
[ -z "$bad" ] && { echo "CHAR_MODES_OK $(echo "$res" | wc -l) games"; exit 0; }
echo "$bad"; echo "CHAR_MODES_FAILED $(echo "$bad" | wc -l) of $(echo "$res" | wc -l)"; exit 1
