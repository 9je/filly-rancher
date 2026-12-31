#!/usr/bin/env bash
# WHILE THE OWNER IS PLAYING: two things at a time at most, whoever asks, both of them on the same two cores, and only
# with processor time nothing else wants. usage: tools/quiet.sh <command...>   (waits its turn; give long commands a
# long timeout)
d=/home/admin/Documents/filly-rancher/scratchpad
# (Only while scratchpad/OWNER_PLAYING is there. Else it just runs, politely.)
# (It leaves its number in scratchpad/loud: tools/away.sh puts it on two cores when the owner comes back.)
[ -e "$d/OWNER_PLAYING" ] || { mkdir -p "$d/loud"; : > "$d/loud/$$"; exec nice -n 10 "$@"; }
while true; do
	# (Gone while we waited: no more slots.)
	[ -e "$d/OWNER_PLAYING" ] || exec "$0" "$@"
	for slot in quiet quiet2; do
		exec 8>"$d/$slot.lock"
		if flock -n 8; then exec taskset -c 6,7 chrt --idle 0 ionice -c 3 nice -n 19 "$@"; fi
	done
	sleep 1
done
