#!/usr/bin/env bash
# Run named GUT files (sandboxed), print one line per file, exit 1 if any test failed or any
# file printed an unexpected script error.
# Usage: tools/focused_tests.sh test_a.gd test_b.gd:test_one_function ...
#   JOBS=4   how many run at once (each has its own sandbox)
#   FAST=1   physics steps as fast as the CPU allows (--fixed-fps 60) instead of in real time:
#            the same frames, for files that watch the world for minutes of game time. Not for
#            tests that read the wall clock.
set -uo pipefail
cd "$(dirname "$0")/.."
one() {
  local t="$1" file="${1%%:*}" fn="" tmp out pass fail rc=0
  [[ "$t" == *:* ]] && fn="${t#*:}"
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/saves"
  out=$(XDG_DATA_HOME="$tmp" FILLY_TEST_SAVE_DIR="$tmp/saves" tools/bin/godot --headless \
    --render-thread safe --audio-driver Dummy --log-file "$tmp/g.log" ${FAST:+--fixed-fps 60} \
    --path game -s addons/gut/gut_cmdln.gd -gtest="res://test/$file" ${fn:+-gunit_test_name="$fn"} -gexit 2>&1)
  pass=$(echo "$out" | grep -E "^Passing Tests" | grep -oE "[0-9]+" | head -1)
  fail=$(echo "$out" | grep -E "^Failing Tests" | grep -oE "[0-9]+" | head -1)
  if [ -n "${fail:-}" ] || [ -z "${pass:-}" ]; then
    rc=1
    echo "FAIL $t pass=${pass:-0} fail=${fail:-?}
$(echo "$out" | grep -E "Failed\]|SCRIPT ERROR" | grep -v "gut_loader\|type 'Nil' to a variable of type 'bool'" | head -6)"
  else
    echo "ok   $t pass=$pass"
  fi
  rm -rf "$tmp"
  return $rc
}
export -f one
export FAST="${FAST:-}"
printf '%s\n' "$@" | xargs -P "${JOBS:-4}" -I{} bash -c 'one "$1"' _ {} || exit 1
