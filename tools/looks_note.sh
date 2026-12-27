#!/usr/bin/env bash
# WHICH LOOKS THE WARM-UP DOES NOT KNOW YET (systems/std_looks.gd): plays places, scenes and games headless, and notes every kind of
# material, puff and shader-on-mesh in them that is not in game/data/std_looks.json. No graphics card needed.
#   tools/looks_note.sh <empty abs dir> ["<name>|<FILLY_OPEN>|<probe>|<args>" ...]     (none given: what came in after 0.1.12)
#   then: tools/looks_note.py <dir>   adds what they found to the book
set -u
cd "$(dirname "$0")/.."; out=$1; shift; mkdir -p "$out"
V=scenes/test
[ $# -gt 0 ] || set -- \
 "vegas1|las_pegasus|vegas_probe|--do=look,ride,hello,cups,show --sent=twilight" "vegas2|las_pegasus|vegas_probe|--do=yonder,con,office,back,home,again" \
 "vegas3|las_pegasus|vegas_probe|--do=contest" \
 "gorge|ghastly_gorge|gorge_play|--out=$out/g" "balloon||balloon_film|" "habits||habits_film|" "rematch||rematch_probe|--only=lyra" \
 "passing||passing_film|--out=$out/p" "passnight||passing_film|--night --kinds=star,gems,sprite --out=$out/p" \
 "games0||human_games|--part=0/3 --spots=1 --skills=usual --all=1" "games1||human_games|--part=1/3 --spots=1 --skills=usual --all=1" "games2||human_games|--part=2/3 --spots=1 --skills=usual --all=1"
one() {
  IFS='|' read -r n open probe args <<<"$1"; d=$out/$n; mkdir -p "$d/sb"; cp game/data/std_looks.json "$d/looks.json"
  FILLY_OPEN=$open XDG_DATA_HOME=$d/sb nice -n 10 timeout 1200 tools/bin/godot-4.7.2 --headless --audio-driver Dummy --fixed-fps 30 --path game \
    -s res://scenes/test/$probe.gd -- --people $args --hitches=100000 --looks-noted=$d/looks.json >"$d/out.txt" 2>&1
  echo "$n exit $? new $(grep -ac '^LOOK_NOTED' "$d/out.txt") $(grep -aoE '[A-Z_]+DONE.*' "$d/out.txt" | tail -1)"; rm -rf "$d/sb"
}
export -f one; export out
printf '%s\0' "$@" | xargs -0 -P"${JOBS:-1}" -I{} bash -c 'one "$1"' _ {}
