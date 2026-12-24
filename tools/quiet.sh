#!/usr/bin/env bash
# WHILE THE OWNER IS PLAYING: run one heavy thing at a time, whoever asks, on two cores, and only with processor time
# nothing else wants. usage: tools/quiet.sh <command...>   (waits its turn; give long commands a long timeout)
lock=/home/admin/Documents/filly-rancher/scratchpad/quiet.lock
exec 9>"$lock"
flock 9
exec taskset -c 6,7 chrt --idle 0 ionice -c 3 nice -n 19 "$@" 9>&9
