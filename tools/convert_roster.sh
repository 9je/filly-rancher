#!/usr/bin/env bash
# Convert every character in tools/roster_manifest.txt that has no .glb yet (or all of
# them with --force), through the same two commands docs/pipeline.md documents by hand:
# tools/export_blend.py for the export, tools/validate_gltf.py --require-anims for the
# check. One character failing does not stop the others; the last line is the tally and
# the exit code is the verdict.
#
# usage: tools/convert_roster.sh [--manifest FILE] [--only id[,id...]] [--force] [--dry-run]
#
# FILLY_EXPORTER, FILLY_VALIDATOR and FILLY_OUT_DIR override the tools and the output
# directory so tools/test_convert_roster.sh can run this in seconds without Blender.
set -uo pipefail
cd "$(dirname "$0")/.."

MANIFEST="tools/roster_manifest.txt"
ONLY=""
FORCE=0
DRY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --manifest) MANIFEST="$2"; shift 2 ;;
    --only) ONLY="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY=1; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

OUT_DIR="${FILLY_OUT_DIR:-game/assets/converted/ponies}"
VALIDATOR="${FILLY_VALIDATOR:-python3 tools/validate_gltf.py}"
BLENDER="tools/bin/blender/blender"

selected() {
  [ -z "$ONLY" ] && return 0
  case ",$ONLY," in *",$1,"*) return 0 ;; esac
  return 1
}

export_one() {
  local id="$1" kind="$2" source="$3" rig="$4" out="$5" face="${6:-}" unhide="${7:-}"
  # Optional 5th manifest field (tier a): a --face-map, the pack's face keys kept as the
  # acting layer's flexes (tools/export_blend.py, docs/pipeline.md).
  local facearg=()
  [ -n "$face" ] && facearg=(--face-map "$face")
  # Optional 6th field: objects the .blend hides that the game wants (a pegasus's spread wings).
  [ -n "$unhide" ] && facearg+=(--unhide "$unhide")
  local src="assets_raw/$source"
  case "$kind" in
    sfm)
      # The ponies with cutscenes keep every face shape; the rest the ones the valley uses.
      local lite=(--morphs-lite)
      case "$id" in pinkiepie|pinkamena|maudpie|derpyhooves|trixie|octavia) lite=() ;; esac
      [ "$id" = trixie ] && lite+=(--cape)
      if [ -n "${FILLY_EXPORTER:-}" ]; then
        "$FILLY_EXPORTER" --mdl-in "$src" --out "$out" --anims --rotate-z 180 --scale 2.0
      else
        "$BLENDER" -b -P tools/export_blend.py -- --mdl-in "$src" --out "$out" --anims --rotate-z 180 --scale 2.0 --morphs "${lite[@]}" --spread-wings
      fi ;;
    blend)
      if [ -n "${FILLY_EXPORTER:-}" ]; then
        "$FILLY_EXPORTER" "$src" --out "$out" --object "$rig" --anims --rotate-z 180 --scale 0.5
      else
        "$BLENDER" -b "$src" -P tools/export_blend.py -- --out "$out" --object "$rig" --anims --rotate-z 180 --scale 0.5 "${facearg[@]}"
      fi ;;
    *) echo "unknown kind '$kind'" >&2; return 1 ;;
  esac
}

ok=0; failed=0; skipped=0
# Only when something might actually be written. --dry-run reports what it WOULD export
# and must not leave an output directory behind as a side effect of being asked.
[ "$DRY" -eq 1 ] || mkdir -p "$OUT_DIR"
while IFS='|' read -r id kind source rig face unhide; do
  case "$id" in ''|\#*) continue ;; esac
  selected "$id" || continue
  out="$OUT_DIR/$id.glb"
  if [ -f "$out" ] && [ "$FORCE" -eq 0 ]; then
    skipped=$((skipped + 1)); continue
  fi
  if [ "$DRY" -eq 1 ]; then
    echo "WOULD $id ($kind, $source)"; continue
  fi
  log="${TMPDIR:-/tmp}/convert_${id}.log"
  # < /dev/null on both tools below: this loop reads the manifest ON STDIN, so anything
  # they read from stdin is eaten out of the roster and the characters after it are
  # never converted at all. Blender reads stdin.
  if ! export_one "$id" "$kind" "$source" "$rig" "$out" "$face" "$unhide" > "$log" 2>&1 < /dev/null; then
    echo "FAILED $id: export failed, see $log"; failed=$((failed + 1)); rm -f "$out"; continue
  fi
  # Blender ends with 0 even after a Python error, and with --force an older file is still there.
  if [ -z "${FILLY_EXPORTER:-}" ] && ! grep -q "^EXPORT_OK" "$log"; then
    echo "FAILED $id: export stopped early, see $log"; failed=$((failed + 1)); continue
  fi
  if ! $VALIDATOR "$out" --require-anims >> "$log" 2>&1 < /dev/null; then
    echo "FAILED $id: validation failed, see $log"; failed=$((failed + 1)); rm -f "$out"; continue
  fi
  # The show's pupil (tools/show_pupils.py): a fresh export ships Source's all-pupil eyes.
  if [ -z "${FILLY_EXPORTER:-}" ]; then
    eyes=$(ls "$OUT_DIR/${id}"_pupil_[lr].png "$OUT_DIR/${id}"_Eye.png "$OUT_DIR/${id}"_Eye_R.png 2>/dev/null)
    [ -n "$eyes" ] && python3 tools/show_pupils.py $eyes >> "$log" 2>&1 < /dev/null
  fi
  echo "CONVERTED $id"; ok=$((ok + 1))
done < "$MANIFEST"

echo "ROSTER_CONVERT ok=$ok failed=$failed skipped=$skipped"
[ "$failed" -eq 0 ]
