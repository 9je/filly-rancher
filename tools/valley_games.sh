#!/usr/bin/env bash
# Every pony's game botted at her real spawn spots, in 3 processes: tools/valley_games.sh [spots]
set -uo pipefail
cd "$(dirname "$0")/.."
for k in 0 1 2; do
  ( export XDG_DATA_HOME=$(mktemp -d)
    timeout "${LIMIT_S:-420}" tools/bin/godot --headless --audio-driver Dummy --fixed-fps 60 --log-file "$XDG_DATA_HOME/g.log" --path game \
      -s res://scenes/test/valley_games.gd -- --part=$k/3 --spots="${1:-2}" ${PONIES:+--ponies=$PONIES} 2>&1 \
      | grep -aE "^VALLEY (.*(WON|LOST)|.*no zone)|^VALLEY_DONE|SCRIPT ERROR" ) &
done | sort
