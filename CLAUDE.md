Read MISSION.md before doing anything. It is the full brief. Keep PROGRESS.md, PLAN.md, and DECISIONS.md current and re-read them after any context reset. Never ask the user questions; make the call and log it in DECISIONS.md.

Keep the project under 130 GB (`tools/tidy.sh`, run once a day by `tools/parse_sweep.sh`). Remove a worktree as soon as its work is merged; push unfinished work to a `kept/<name>` branch rather than keeping a copy. If the sweep prints TIDY_TOO_BIG, find what grew and tell the owner.
