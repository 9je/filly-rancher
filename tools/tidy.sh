#!/usr/bin/env bash
# KEEPS THIS PROJECT SMALL (2026-12-28: it was 275 GB, the game itself 5).   tools/tidy.sh        says what would go
#                                                                            tools/tidy.sh --do   and removes it
# Runs by itself once a day from tools/parse_sweep.sh (which goes before every commit), so nobody has to remember it.
# Goes: a working copy whose work is all in core-loop (or pushed), clean, and untouched for a day; anything in scratchpad older than
# 2 days that is not in KEEP; update packs older than the last 4 (small_update.py BACK) and every other old build -- they are on
# GitHub or tf2sex.com. Never: a copy with unsaved or unpushed work, save-backups, voice tools, a tracked file.
set -u
M=$(cd "$(git -C "$(dirname "$0")" rev-parse --path-format=absolute --git-common-dir)/.." && pwd) || exit 1
[ -f "$M/MISSION.md" ] && [ -d "$M/scratchpad" ] || { echo "tidy: not the project: $M"; exit 1; }
cd "$M" || exit 1
DO=${1:-}; LIMIT_GB=${TIDY_LIMIT_GB:-130}
KEEP=" save-backups weston_root gate installer_art owner_review_1223 owner_fix takes tmp "
KEEP_COPIES=" ground2 hurricane "   # (the one worked in, and the one the suite runs in)

gone() {  # what, path...
	echo "TIDY $1"; shift
	[ "$DO" = --do ] && rm -rf -- "$@"
}

for w in .worktrees/*/; do
	[ -e "$w/.git" ] || continue
	n=$(basename "$w"); [[ $KEEP_COPIES == *" $n "* ]] && continue
	h=$(git -C "$w" rev-parse HEAD) || continue
	why=""
	if [ -n "$(git --no-optional-locks -C "$w" status --porcelain 2>/dev/null | grep -v '\.uid$\|\.import$')" ]; then why="has unsaved work"
	elif [ -z "$(git branch -r --contains "$h" 2>/dev/null)" ] && ! git merge-base --is-ancestor "$h" core-loop; then why="has work that is not pushed"
	elif [ -n "$(find "$(git -C "$w" rev-parse --absolute-git-dir)" -maxdepth 1 \( -name index -o -name HEAD \) -mtime -1)" ]; then why="used today"
	elif readlink /proc/[0-9]*/cwd 2>/dev/null | grep -qE "^$M/.worktrees/$n(/|\$)"; then why="in use"
	fi
	if [ -n "$why" ]; then echo "TIDY keeps copy $n: $why"; continue; fi
	echo "TIDY copy $n"
	[ "$DO" = --do ] && git worktree remove --force "$w"
done
[ "$DO" = --do ] && git worktree prune

old=0
while IFS= read -r -d '' p; do
	n=$(basename "$p"); [[ $KEEP == *" $n "* ]] && continue
	# (A folder is as old as the newest thing in it.)
	[ -d "$p" ] && [ -n "$(find "$p" -xdev -type f -mtime -2 -print -quit)" ] && continue
	old=$((old + 1)); [ "$DO" = --do ] && rm -rf -- "$p"
done < <(find scratchpad -mindepth 1 -maxdepth 1 \( -type d -o -name '*.out' -o -name '*.log' -o -name '*.glog' \) -mtime +2 -print0; find scratchpad/look -mindepth 1 -maxdepth 1 -mtime +2 -print0 2>/dev/null)
echo "TIDY $old old things in scratchpad"

for v in $(ls build/patches 2>/dev/null | grep -E '^[0-9.]+$' | sort -V | head -n -4); do gone "update pack $v" "build/patches/$v"; done
# (Every update is laid on the base game, 0.1.3.)
for d in build/v*/ build/friends*/; do [ -d "$d" ] && [ "$d" != build/v0.1.3/ ] && gone "build $d" "$d"; done

gb=$(($(du -xsk . 2>/dev/null | cut -f1) / 1048576))
echo "TIDY $gb GB of $LIMIT_GB$([ "$DO" = --do ] || echo ', nothing removed: tools/tidy.sh --do')"
if [ "$gb" -gt "$LIMIT_GB" ]; then
	echo "TIDY_TOO_BIG: say so to the owner, and find what grew:"; du -xh --max-depth=2 . 2>/dev/null | sort -rh | sed -n 2,9p
	exit 2
fi
exit 0
