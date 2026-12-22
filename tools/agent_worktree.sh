#!/usr/bin/env bash
# A ready worktree for a helper: tools/agent_worktree.sh <name> -> .worktrees/<name> (inside the repo, ignored by git) on branch wt-<name>
# from core-loop, sharing the untracked tools, test addon and converted models, with its own import cache.
set -e
M=/home/admin/Documents/filly-rancher; W=$M/.worktrees/$1
cd "$M"; git worktree add -b "wt-$1" "$W" core-loop > /dev/null
ln -sfn "$M/tools/bin" "$W/tools/bin"
mkdir -p "$W/game/addons"; ln -sfn "$M/game/addons/gut" "$W/game/addons/gut"
[ -e "$W/game/assets/converted" ] || ln -s "$M/game/assets/converted" "$W/game/assets/converted"
cp -a --reflink=auto "$M/game/.godot" "$W/game/.godot"
ln -sfn "$M/scratchpad" "$W/scratchpad"
echo "READY $W"
