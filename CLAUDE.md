Read MISSION.md before doing anything. It is the full brief. Keep PROGRESS.md, PLAN.md, and DECISIONS.md current and re-read them after any context reset. Never ask the user questions; make the call and log it in DECISIONS.md.

No size cap (owner, 2026-12-31): keep the project efficient and leave no lingering files behind. `tools/tidy.sh` clears leftovers, run once a day by `tools/parse_sweep.sh`; whoever makes a temporary file or folder removes it when done. Remove a worktree as soon as its work is merged; push unfinished work to a `kept/<name>` branch rather than keeping a copy.
