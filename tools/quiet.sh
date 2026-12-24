#!/usr/bin/env bash
# WHILE THE OWNER IS PLAYING: two things at a time at most, whoever asks, both of them on the same two cores, and only
# with processor time nothing else wants. usage: tools/quiet.sh <command...>   (waits its turn; give long commands a
# long timeout)
d=/home/admin/Documents/filly-rancher/scratchpad
# (Only while scratchpad/OWNER_PLAYING is there. Else it just runs, politely.)
[ -e "$d/OWNER_PLAYING" ] || exec nice -n 10 "$@"
while true; do
	for slot in quiet quiet2; do
		exec 8>"$d/$slot.lock"
		if flock -n 8; then exec taskset -c 6,7 chrt --idle 0 ionice -c 3 nice -n 19 "$@"; fi
	done
	sleep 1
done
