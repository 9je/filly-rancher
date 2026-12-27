#!/usr/bin/env bash
# In-game updates (game/systems/updater.gd). Two steps:
#
#   tools/release_update.sh base <version>
#       At a FULL release (a new installer). Stamps game/build_info.json as its own base and
#       keeps the whole-game packs in build/bases/<version>-{windows,linux}.pck: every later
#       patch is diffed against them. Export and ship the full build from the same commit.
#
#   tools/release_update.sh patch <version> [--notes "text"] [--upload]
#       Any later release of the same base. Exports only the files that changed since the base
#       (cumulative: players on any older patch take just this one), writes latest.json, and
#       with --upload copies both to tf2sex.com/fillyrancher/ (packs first, manifest last, so
#       nobody is offered a patch that isn't there yet). Players see "Version X is here!" on
#       the title, click Update, and the game restarts patched.
#
# A change to game/systems/updater.gd itself, the engine version or export settings needs a
# full release (base), not a patch.
set -euo pipefail
cd "$(dirname "$0")/.."

SITE="https://tf2sex.com/fillyrancher"
DEST="dev:/srv/tf2sex/data/site/fillyrancher/"
# (Players get the installer on GitHub, not from a page of ours (owner, 2026-12-27); tools/github_release.sh puts it on every release.)
INSTALLER_URL="https://github.com/9je/filly-rancher/releases/latest"
G=(tools/bin/godot --headless --path game)
LOG_DIR="$(mktemp -d)"

mode="${1:?usage: release_update.sh base|patch <version> [--notes text] [--upload]}"
ver="${2:?version required, e.g. 0.1.4}"
shift 2
NOTES=""; UPLOAD=0
while [ $# -gt 0 ]; do
  case "$1" in
    --notes) NOTES="${2:?}"; shift 2 ;;
    --upload) UPLOAD=1; shift ;;
    --upload-only) UPLOAD=2; shift ;;
    *) echo "unknown option $1" >&2; exit 1 ;;
  esac
done

export_or_die() { # kind preset out [extra...]
  local kind="$1" preset="$2" out="$3"; shift 3
  local log="$LOG_DIR/$preset.log"
  "${G[@]}" --log-file "$log" "--export-$kind" "$preset" "$out" "$@" >/dev/null 2>&1 || true
  if grep -qE 'ERROR:|Failed loading resource|Failed to load resource' "$log"; then
    grep -E 'ERROR:|Failed' "$log" | head -5 >&2
    echo "export $kind $preset failed" >&2; exit 1
  fi
  [ -s "$out" ] || { echo "no output: $out" >&2; exit 1; }
}

# Packs first, the manifest last. Also each whole patch packed: where the site hands that out (nginx gzip_static),
# the updater of every version unpacks it by itself, and the card then says the smaller size.
send_up() {
  local d="$1" p z f
  for f in "$d"/patch-"$ver"-*.pck; do [ "$f.gz" -nt "$f" ] || nice gzip -9 -k -f "$f"; done
  scp -q "$d"/patch-"$ver"-*.pck "$d"/patch-"$ver"-*.pck.gz "$DEST"
  if compgen -G "$d/small-*.frd" > /dev/null; then scp -q "$d"/small-*.frd "$DEST"; fi
  cp "$d/latest.json" "$d/latest.up.json"
  for p in windows linux; do
    if curl -fsSI -H "Accept-Encoding: gzip" "$SITE/patch-$ver-$p.pck" | grep -qi "^content-encoding: *gzip"; then
      z=$(stat -c%s "$d/patch-$ver-$p.pck.gz")
      python3 - "$d/latest.up.json" "patch_size_$p" "$z" <<'EOF'
import json, sys
f, k, n = sys.argv[1:]
d = json.load(open(f)); d[k] = int(n); json.dump(d, open(f, "w"), indent=1)
EOF
    fi
  done
  scp -q "$d/latest.up.json" "${DEST}latest.json"
  curl -fsS "$SITE/latest.json" | grep -q "\"$ver\"" && echo "LIVE: $SITE/latest.json says $ver"
}

case "$mode" in
base)
  printf '{"version": "%s", "base": "%s"}\n' "$ver" "$ver" > game/build_info.json
  mkdir -p build/bases
  for p in Windows Linux; do
    out="$PWD/build/bases/$ver-${p,,}.pck"
    echo "-- base pack $p"
    export_or_die pack "$p" "$out"
    ls -la "$out"
  done
  echo "Base $ver ready. Commit game/build_info.json and export the full build from this commit."
  ;;
patch)
  base=$(python3 -c "import json;print(json.load(open('game/build_info.json'))['base'])")
  if [ "$UPLOAD" = 2 ]; then
    outdir="build/patches/$ver"
    (cd "$outdir" && sha256sum -c GATE_OK) || { echo "not uploaded: run tools/release_gate.sh $ver first" >&2; exit 1; }
    send_up "$outdir"
    exit
  fi
  [ "$base" != "$ver" ] || { echo "version $ver equals the base; pick a newer one" >&2; exit 1; }
  for p in windows linux; do
    [ -s "build/bases/$base-$p.pck" ] || { echo "missing build/bases/$base-$p.pck (run: base $base at that release)" >&2; exit 1; }
  done
  printf '{"version": "%s", "base": "%s"}\n' "$ver" "$base" > game/build_info.json
  outdir="build/patches/$ver"; mkdir -p "$outdir"
  declare -A SHA SIZE
  for p in Windows Linux; do
    lp="${p,,}"
    out="$PWD/$outdir/patch-$ver-$lp.pck"
    echo "-- patch $p against base $base"
    export_or_die patch "$p" "$out" --patches "$PWD/build/bases/$base-$lp.pck"
    SHA[$lp]=$(sha256sum "$out" | cut -d' ' -f1)
    SIZE[$lp]=$(stat -c%s "$out")
    echo "   $(numfmt --to=iec "${SIZE[$lp]}") $out"
  done
  python3 - "$outdir/latest.json" "$ver" "$base" "$SITE" "$INSTALLER_URL" "$NOTES" \
      "${SHA[windows]}" "${SIZE[windows]}" "${SHA[linux]}" "${SIZE[linux]}" <<'EOF'
import json, sys
p, ver, base, site, inst, notes, sw, zw, sl, zl = sys.argv[1:]
json.dump({"version": ver, "base": base, "notes": notes, "installer_url": inst,
    "patch_url_windows": f"{site}/patch-{ver}-windows.pck", "patch_sha256_windows": sw, "patch_size_windows": int(zw),
    "patch_url_linux": f"{site}/patch-{ver}-linux.pck", "patch_sha256_linux": sl, "patch_size_linux": int(zl)},
    open(p, "w"), indent=1)
EOF
  # What each of the last versions needs to become this one, and nothing else (tools/small_update.py).
  python3 tools/small_update.py --release build/patches "$ver" "$SITE"
  cat "$outdir/latest.json"
  if [ "$UPLOAD" = 1 ]; then
    # Exporting again makes new packs: only ones the shipped build was played with go out.
    (cd "$outdir" && sha256sum -c GATE_OK >/dev/null 2>&1) || {
      echo "not uploaded: run tools/release_gate.sh $ver, then upload with --upload-only" >&2; exit 1; }
    send_up "$outdir"
  else
    echo "Not uploaded. Re-run with --upload to publish."
  fi
  echo "Commit game/build_info.json ($ver on base $base)."
  ;;
*) echo "mode must be base or patch" >&2; exit 1 ;;
esac
