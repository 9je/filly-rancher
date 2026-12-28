#!/usr/bin/env bash
# The test runner's parse sweep on its own, four at a time (P8: a signal named `ready` broke
# ranch.gd while every focused test passed). Prints each file the engine refuses; exits 1 if any.
# Runs Godot sandboxed: XDG_DATA_HOME points at a temp dir, so nothing reaches the owner's folder.
# One engine loads every script (scenes/test/parse_all.gd): half a minute, where one engine per
# script took five to ten. Checked 2026-12-22 against five kinds of broken script: both ways
# caught all five. --each still runs the old way.
set -uo pipefail
cd "$(dirname "$0")/.."
# Uses of a node something else may have freed: only the shipped game dies of those (two seconds).
if ! freed=$(python3 tools/freed_check.py); then echo "$freed"; exit 1; fi
TMP="$(mktemp -d)"
export XDG_DATA_HOME="$TMP"
if [ "${1:-}" != "--each" ]; then
  find game -name '*.gd' -not -path 'game/addons/*' | sort | sed 's#^game/#res://#' > "$TMP/list.txt"
  timeout 300 tools/bin/godot --headless --audio-driver Dummy --path game \
    -s res://scenes/test/parse_all.gd -- --list="$TMP/list.txt" > "$TMP/out.txt" 2>&1
  fails=$(grep -a "^PARSE_FAIL" "$TMP/out.txt"; grep -a -A1 "Parse Error\|Compile Error" "$TMP/out.txt")
  # No total means the engine died part way: never a pass.
  if [ -z "$fails" ] && ! grep -aq "^PARSED $(wc -l < "$TMP/list.txt")$" "$TMP/out.txt"; then
    fails="PARSE_FAIL the sweep did not finish: $(tail -2 "$TMP/out.txt")"
  fi
  rm -rf "$TMP"
  if [ -n "$fails" ]; then echo "$fails"; exit 1; fi
  # Once a day the project is tidied (tools/tidy.sh); its last word is shown until it is under its size again.
  stamp="$(git rev-parse --path-format=absolute --git-common-dir)/tidy_$(date +%F)"
  if [ ! -e "$stamp" ]; then
    rm -f "${stamp%_*}"_*
    nice -n 19 ionice -c 3 tools/tidy.sh --do > "$stamp" 2>&1
  fi
  grep -A9 "TIDY_TOO_BIG" "$stamp"
  echo "PARSE_OK"
  exit 0
fi
check() {
  if ! tools/bin/godot --headless --audio-driver Dummy --log-file "$XDG_DATA_HOME/c_$$_$RANDOM.log" \
      --path game --check-only --script "res://${1#game/}" >/dev/null 2>&1; then
    echo "PARSE_FAIL res://${1#game/}"
  fi
}
export -f check
fails=$(find game -name '*.gd' -not -path 'game/addons/*' | sort | xargs -P 4 -I{} bash -c 'check "$@"' _ {})
rm -rf "$TMP"
if [ -n "$fails" ]; then
  echo "$fails"
  exit 1
fi
echo "PARSE_OK"
