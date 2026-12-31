#!/usr/bin/env bash
# THE BUILD THE SOAK BOTS PLAY:  tools/soak_build.sh [worktree] [--force]      (default: the one this file is in)
# As players have it: the shipped base (release template, build/v<base>) with a patch pack of this commit on it, mounted by the game's own
# updater. That is the cheapest right way: one pack of a few hundred MB, where two whole builds are 7.3 GB. The base's Windows and Linux
# packs are the same file byte for byte, so one pack does for both (checked here; if ever they differ, each gets its own).
# Goes to scratchpad/soak/build/: patch.pck, bin_linux/ and bin_wine/ (hard links to the base's programs), COMMIT. Only the last one is kept.
# All of it local: nothing is uploaded, build/ is only read, no file of the project is changed.
# LIMIT: what a patch cannot carry (project.godot, the engine, updater.gd) is the base's here, as it is for a player who updates.
set -euo pipefail
R=/home/admin/Documents/filly-rancher; HERE=$(cd "$(dirname "$0")/.." && pwd)
W=$HERE; FORCE=0
for a in "$@"; do case "$a" in --force) FORCE=1;; *) W=$(cd "$a" && pwd);; esac; done
S=$R/scratchpad/soak; D=$S/build; mkdir -p "$D/bin_linux" "$D/bin_wine" "$D/bin_debug"
exec 6>"$S/build.lock"; flock 6
base=$(python3 -c "import json;print(json.load(open('$W/game/build_info.json'))['base'])")
B=$R/build/bases/$base; V=$R/build/v$base
[ -s "$B-linux.pck" ] && [ -s "$V/FillyRancher.x86_64" ] && [ -s "$V/FillyRancher.exe" ] || { echo "no base $base in build/"; exit 1; }
tracked() { git -C "$W" status --porcelain --untracked-files=no; }
before=$(tracked)
at=$(git -C "$W" rev-parse HEAD); [ -z "$before" ] || at="$at+changes"
if [ $FORCE = 0 ] && [ -s "$D/patch.pck" ] && [ "$(head -1 "$D/COMMIT" 2>/dev/null)" = "$at" ] && [ "${at%+changes}" = "$at" ]; then
	echo "SOAK_BUILD already there: $at"; exit 0
fi
# (Room for the new one beside the old till it is whole.)
[ "$(df --output=avail -m "$S" | tail -1)" -gt 5000 ] || { echo "under 5 GB of disk free"; exit 1; }
# (A home of its own, with only the export templates of the real one in it: never the owner's save folder.)
export XDG_DATA_HOME=$S/build_home; mkdir -p "$XDG_DATA_HOME/godot"
ln -sfn "$HOME/.local/share/godot/export_templates" "$XDG_DATA_HOME/godot/export_templates"
G=("$HERE/tools/slot.sh" "$W/tools/bin/godot-4.7.2" --headless --audio-driver Dummy --path "$W/game")
"${G[@]}" --log-file "$S/import.log" --import >/dev/null 2>&1 || true
one() { # preset base-pack out
	rm -f "$3.new.pck"
	"${G[@]}" --log-file "$S/export.log" --export-patch "$1" "$3.new.pck" --patches "$2" >/dev/null 2>&1 || true
	if grep -qE 'ERROR:|Failed loading resource|Failed to load resource' "$S/export.log"; then
		grep -E 'ERROR:|Failed' "$S/export.log" | head -8; echo "SOAK_BUILD failed ($1)"; rm -f "$3.new.pck"; exit 1
	fi
	[ -s "$3.new.pck" ] || { echo "SOAK_BUILD: nothing came out ($1)"; tail -5 "$S/export.log"; exit 1; }
	mv -f "$3.new.pck" "$3"
}
one Linux "$B-linux.pck" "$D/patch.pck"
if cmp -s "$B-linux.pck" "$B-windows.pck"; then rm -f "$D/patch-windows.pck"; else one Windows "$B-windows.pck" "$D/patch-windows.pck"; fi
ln -f "$V/FillyRancher.x86_64" "$D/bin_linux/FillyRancher.x86_64"
ln -f "$V/FillyRancher.exe" "$D/bin_wine/FillyRancher.exe"
# The same packs under the debug template (74 MB): there a script error is said, with file and line (tools/soak.sh).
ln -f "$B-linux.pck" "$D/bin_debug/FillyRancher.pck"
cp -u "$HOME/.local/share/godot/export_templates/4.7.2.stable/linux_debug.x86_64" "$D/bin_debug/FillyRancher.x86_64"
printf '%s\n%s\n%s\n%s\n' "$at" "$base" "$(git -C "$W" log -1 --format='%h %s')" "$(date '+%F %T')" > "$D/COMMIT"
after=$(tracked)
[ "$before" = "$after" ] || { echo "SOAK_BUILD WARNING: the export changed files of the project:"; diff <(echo "$before") <(echo "$after"); }
echo "SOAK_BUILD $at on base $base, $(du -h "$D/patch.pck" | cut -f1) on disk (the programs are hard links to build/v$base)"
