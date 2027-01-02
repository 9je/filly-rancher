#!/usr/bin/env bash
# TURNS AT THE GAME (owner 2026-12-31: many agents at once; and 12-23: "you crashed my pc!"). Every headless run of the game that
# boots the ranch goes through here, whoever starts it:   tools/slot.sh <command...>
# SLOTS at once (4), each started only with 4.5 GB free, one start at a time.   SLOT_ALONE=1: all of them, for measuring lag:
# waits till nobody else runs and lets nobody else begin. At the desk (scratchpad/OWNER_PLAYING) tools/quiet.sh takes over.
S=/home/admin/Documents/filly-rancher/scratchpad/slots; N=${SLOTS:-4}; mkdir -p "$S"
# THE NIGHT'S BOTS GO FIRST (tools/soak.sh): two places more than anybody else may ask for. In one draw with the tests and the helpers the
# Windows one stood 35 minutes waiting (2027-01-02). The 4.5 GB are asked of them too.
case "$*" in */soak/run.sh*) N=6;; esac
say() { echo "slot: $* ($(date +%T))" >&2; }
# A picture is waiting for its 12 GB (gpu_run.sh): nobody new begins till it runs, for ten minutes at most.
film_waits() {
	local l; l=$(tail -40 "$S/../away.log" 2>/dev/null | grep -E " (START|DONE|BACK) " | tail -1)
	case "$l" in *" START "*) ;; *) return 1;; esac
	ps -eo args= | grep -q "[-]-display-driver wayland" && return 1
	[ -n "$(find "$S/../away.log" -mmin -10)" ]
}
free() { awk '/^MemAvailable/{print int($2/1024)}' /proc/meminfo; }
exec 7>"$S/gate"
if [ -n "${SLOT_ALONE:-}" ]; then
	flock 7; say "alone: waiting for the others to end"
	for i in 1 2 3 4 5 6; do eval "exec 1$i>\"$S/$i\""; flock 1$i; done
	say "alone"; exec nice -n 5 "$@"
fi
while true; do
	while film_waits; do sleep 4; done
	flock -s 7
	for i in $(seq "$N"); do
		exec 9>"$S/$i"
		if flock -n 9; then
			flock -u 7
			exec 8>"$S/start"; flock 8
			while [ "$(free)" -lt "${SLOT_MB:-4500}" ]; do sleep 3; done
			( sleep 14 ) 9>&- 7>&- &
			exec 7>&-
			[ -e /home/admin/Documents/filly-rancher/scratchpad/OWNER_PLAYING ] && exec 8>&- "$(dirname "$(readlink -f "$0")")/quiet.sh" "$@"
			exec nice -n 10 "$@" 8>&-
		fi
	done
	flock -u 7; sleep 2
done
