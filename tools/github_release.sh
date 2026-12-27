#!/usr/bin/env bash
# The GitHub release of an update that is out: its notes and the installer (3 MB; it fetches the game itself from tf2sex.com).
# The installer is on EVERY release under the same name, so this link always works and the game can send people to it:
#   https://github.com/9je/filly-rancher/releases/latest/download/FillyRancher-Setup.exe
# The installer itself: build/installer/FillyRancher-Setup.exe (a new full release needs a new one, tools/installer/).
# usage: tools/github_release.sh <version> "<title>" <notes.md>
set -euo pipefail
cd /home/admin/Documents/filly-rancher
ver="${1:?version}"; title="${2:?title}"; notes="${3:?notes file}"
tmp=$(mktemp -d); trap 'rm -r "$tmp"' EXIT
cp build/installer/FillyRancher-Setup.exe "$tmp/FillyRancher-Setup.exe"
gh release create "v$ver" "$tmp/FillyRancher-Setup.exe" --target master --title "$title" --notes-file "$notes"
curl -fsSIL https://github.com/9je/filly-rancher/releases/latest/download/FillyRancher-Setup.exe >/dev/null && echo "INSTALLER_OK v$ver"
