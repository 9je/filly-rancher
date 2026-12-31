#!/usr/bin/env bash
# THE SOAK (owner, 2026-12-31): random players in the exported build, hour after hour, several at once, with the game watching itself.
#   tools/soak.sh <hours> [bots=3] [linux|wine|both]      (both: one of the bots is the Windows build)
#   touch scratchpad/SOAK_STOP     ends it cleanly within a minute (take the file away before the next one)
# The bot is tools/gate/soak.gd, the build tools/soak_build.sh's; tools/soak_report.py reads what came of it.
# Each bot has a home of its own (never the owner's), and each run a new seed: a third begin a new game, a third on some day, a third
# go on from a save another bot left (scratchpad/soak/saves) or from an old one of the tests. A run is 20 to 60 minutes; when the bot
# quits by the menu it is started again and goes on, as a player would.
# Logs: scratchpad/soak/runs/<stamp>_<seed>.log; the save it began from lies beside it. To play one again:
#   SOAK_SEED=<seed> SOAK_FROM="<the START line's from>" tools/soak.sh 0.5 1 linux
# In the log, by this script: SOAK_RSS (memory, each minute), SOAK_END {how: ok | crash | freeze | killed, code, ...} for each start.
# Every run waits its turn in tools/slot.sh. At the desk (scratchpad/OWNER_PLAYING) the bots end and none begin.
set -uo pipefail
R=/home/admin/Documents/filly-rancher; T=$(cd "$(dirname "$0")/.." && pwd); S=$R/scratchpad/soak; B=$S/build; RUNS=$S/runs; SAVES=$S/saves
STOP=$R/scratchpad/SOAK_STOP; DESK=$R/scratchpad/OWNER_PLAYING
# Never more than this for one bot: the PC has crashed once for want of memory.
MAX_MB=${SOAK_MAX_MB:-4500}; STALL=${SOAK_STALL:-200}

now() { date +%s; }

# ---- one run, in its slot:  --one <platform> <bot> <seed> <secs> <from> <log>
if [ "${1:-}" = --one ]; then
	os=$2 bot=$3 seed=$4 secs=$5 from=$6 log=$7
	home=$S/home_${os}_$bot; stopf=$S/stop_${os}_$bot; rm -f "$stopf"
	base=$(sed -n 2p "$B/COMMIT"); commit=$(head -1 "$B/COMMIT" | cut -c1-8)
	if [ $os = wine ]; then
		export WINEPREFIX=$home/prefix WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml,winemenubuilder.exe=" WINEARCH=win64
		unset DISPLAY WAYLAND_DISPLAY
		mkdir -p "$home"
		[ -e "$WINEPREFIX/system.reg" ] || { wineboot -i >/dev/null 2>&1 9>&-; wineserver -w 9>&-; }
		user=$WINEPREFIX/drive_c/users/$USER/AppData/Roaming/Godot/app_userdata/"Filly Rancher"
		bin=(wine "$B/bin_wine/FillyRancher.exe"); stopa=Z:$stopf
	else
		export XDG_DATA_HOME=$home MALLOC_PERTURB_=165
		user=$home/godot/app_userdata/"Filly Rancher"
		bin=("$B/bin_linux/FillyRancher.x86_64"); stopa=$stopf
	fi
	rm -rf "$user/saves" "$user/watch" "$user/settings.cfg" "$user/logs" "$user/perf"; mkdir -p "$user/updates" "$user/saves"
	# The patch, mounted by the game's own updater, as at a player's.
	rm -f "$user"/updates/*; ln -f "$B/patch.pck" "$user/updates/patch_soak.pck"
	printf '{"base":"%s","version":"soak","file":"user://updates/patch_soak.pck","sha256":""}' "$base" > "$user/updates/state.json"
	args=()
	case "$from" in
		new) ;;
		day*) args+=(--day="${from#day}");;
		*) cp "$from" "$user/saves/slot_0.json"; cp "$from" "${log%.log}.save.json"; args+=(--continue);;
	esac
	echo "SOAK_RUN $(date '+%F %T') $os bot $bot seed $seed secs $secs from $from build $commit" >> "$log"
	left=$secs; n=0
	while [ "$left" -gt 90 ]; do
		at=$(stat -c%s "$log"); t0=$(now)
		CAP=(systemd-run --user --scope --quiet --collect -p MemoryMax=${MAX_MB}M -p MemorySwapMax=0 choom -n 1000 --)
		"${CAP[@]}" "${bin[@]}" --headless --audio-driver Dummy --max-fps 60 -- --watch --no-update-check --settings-saved --seed=$((seed + n * 100000)) --secs="$left" --stop="$stopa" "${args[@]}" >> "$log" 2>&1 9>&- &
		pid=$!; how=; size=$at; quiet=$(now); minute=0
		while kill -0 $pid 2>/dev/null; do
			sleep 5
			# (The game's own process: under wine and systemd-run it is not $pid.)
			if [ $os = wine ]; then game=$(for p in /proc/[0-9]*; do [ "$(readlink "$p/exe" 2>/dev/null | grep -c wine)" = 1 ] && grep -qz "^WINEPREFIX=$WINEPREFIX$" "$p/environ" 2>/dev/null && tr '\0' ' ' < "$p/cmdline" | grep -q FillyRancher.exe && echo "$(awk '/^VmRSS/{print $2}' "$p/status") ${p#/proc/}"; done | sort -rn | head -1 | cut -d' ' -f2)
			else game=$pid; fi
			t=$(now); s=$(stat -c%s "$log")
			[ "$s" = "$size" ] || { size=$s; quiet=$t; }
			if [ $((t - t0)) -ge $((minute * 60 + 60)) ]; then
				minute=$(( (t - t0) / 60 ))
				echo "SOAK_RSS $minute $(awk '/^VmRSS/{print int($2/1024)}' "/proc/${game:-0}/status" 2>/dev/null)" >> "$log"
				size=$(stat -c%s "$log")
			fi
			{ [ -e "$STOP" ] || [ -e "$DESK" ]; } && [ ! -e "$stopf" ] && : > "$stopf"
			# NOTHING SAID FOR SO LONG (it says something every minute): it has frozen. SEGV first: the engine then writes down where it was.
			if [ $((t - quiet)) -gt "$STALL" ] || [ $((t - t0)) -gt $((left + 300)) ]; then
				how=freeze; echo "SOAK_FROZEN after $((t - t0)) s" >> "$log"
				for th in /proc/$game/task/*; do echo "SOAK_THREAD $(cat "$th/comm") $(awk '{print $3}' "$th/stat" 2>/dev/null) $(cat "$th/wchan" 2>/dev/null)"; done 2>/dev/null | sort | uniq -c >> "$log"
				kill -SEGV "$game" 2>/dev/null; sleep 15; kill -9 "$game" 2>/dev/null; sleep 1; kill -9 $pid 2>/dev/null
			fi
		done
		wait $pid; code=$?
		[ $os = wine ] && wineserver -k 2>/dev/null
		part=$(tail -c +$((at + 1)) "$log" | grep -a "^SOAK_OK" | tail -1)
		if [ -z "$how" ]; then
			if [ -n "$part" ] && [ $code = 0 ]; then how=ok
			elif [ -n "$part" ]; then how="crash on the way out"
			elif [ $code = 137 ]; then how="killed (over $MAX_MB MB?)"
			else how=crash; fi
		fi
		sig=; [ $code -gt 128 ] && sig=$(kill -l $((code - 128)) 2>/dev/null)
		spent=$(( $(now) - t0 ))
		printf 'SOAK_END {"how": "%s", "code": %d, "signal": "%s", "secs": %d, "why": "%s", "os": "%s", "seed": %d, "from": "%s", "build": "%s"}\n' "$how" $code "$sig" $spent "${part#SOAK_OK }" $os $((seed + n * 100000)) "$([ $n = 0 ] && basename "$from" || echo continued)" "$commit" >> "$log"
		# (Played on only where the player quit by the menu.)
		[ "$how" = ok ] && [ "$part" = "SOAK_OK quit from the pause menu" ] || break
		left=$((left - spent)); n=$((n + 1)); args=(--continue)
	done
	# WHAT IT LEFT is where another one begins: the last twelve.
	if [ "$how" = ok ] && [ -s "$user/saves/slot_0.json" ]; then
		mkdir -p "$SAVES"; cp "$user/saves/slot_0.json" "$SAVES/$(date +%m%d_%H%M)_$seed.json"
		ls -1t "$SAVES"/*.json | tail -n +13 | xargs -r rm -f
	fi
	exit 0
fi

# ---- the whole night
hours=${1:?usage: soak.sh <hours> [bots] [linux|wine|both]}; bots=${2:-3}; kind=${3:-linux}
[ -s "$B/patch.pck" ] || "$T/tools/soak_build.sh" "$T" || exit 1
[ -e "$STOP" ] && { echo "$STOP is there: take it away first"; exit 1; }
mkdir -p "$RUNS" "$SAVES"
# (The bot as it is now: an edit in the middle of the night must not reach the next start.)
cp "$T/tools/gate/soak.gd" "$S/soak.gd"
for o in linux wine; do
	p=$S/soak.gd; [ $o = wine ] && p=Z:$p
	printf '[application]\n\nrun/flush_stdout_on_print=true\n\n[autoload]\n\nZzGate="*%s"\n\n[debug]\n\nsettings/gdscript/always_track_call_stacks=true\n\n[rendering]\n\nlimits/global_shader_variables/buffer_size=262144\n' "$p" > "$B/bin_$o/override.cfg"
done
# Old logs go when there are over 150 of them, or 600 MB.
ls -1t "$RUNS"/*.log 2>/dev/null | tail -n +151 | while read -r f; do rm -f "$f" "${f%.log}.save.json"; done
while [ "$(du -sm "$RUNS" | cut -f1)" -gt 600 ]; do f=$(ls -1tr "$RUNS"/*.log | head -1); [ -n "$f" ] || break; rm -f "$f" "${f%.log}.save.json"; done
end=$(python3 -c "import time;print(int(time.time()+$hours*3600))")
start_from() { # seed
	[ -n "${SOAK_FROM:-}" ] && { echo "$SOAK_FROM"; return; }
	case $(($1 % 3)) in
		0) echo new;;
		1) echo "day$(( 2 + $1 / 3 % 14 ))";;
		2) ls -1 "$SAVES"/*.json "$T"/game/test/fixtures/playtest_1207/slot_0.json 2>/dev/null | shuf -n 1 --random-source=<(yes "$1");;
	esac
}
keep_on() { [ ! -e "$STOP" ] && [ "$(now)" -lt "$end" ]; }
one_bot() { # number platform
	local seed secs log bad=0 t
	while keep_on; do
		while [ -e "$DESK" ] && keep_on; do sleep 20; done
		keep_on || break
		seed=${SOAK_SEED:-$(( $(date +%s) % 90000 + $1 * 7 ))}
		secs=${SOAK_SECS:-$(( 1200 + seed * 37 % 2400 ))}; left=$((end - $(now)))
		[ $secs -gt $left ] && secs=$left
		[ $secs -lt 150 ] && break
		log=$RUNS/$(date +%m%d_%H%M)_$seed.log; t=$(now)
		"$T/tools/slot.sh" "$T/tools/soak.sh" --one "$2" "$1" "$seed" "$secs" "$(start_from "$seed")" "$log" 2>/dev/null
		# (Three runs in a row that are over at once: something is wrong with the build, not with the game.)
		if [ $(( $(now) - t )) -lt 60 ]; then bad=$((bad + 1)); else bad=0; fi
		[ $bad -ge 3 ] && { echo "SOAK bot $1: three runs over at once, see $log"; break; }
		[ -n "${SOAK_SEED:-}" ] && break
		sleep 1
	done
}
echo "SOAK $hours h, $bots bots ($kind), build $(sed -n 3p "$B/COMMIT")"
for i in $(seq "$bots"); do
	o=$kind; [ "$kind" = both ] && { [ "$i" = "$bots" ] && o=wine || o=linux; }
	one_bot "$i" "$o" & sleep 2
done
wait
"$T/tools/soak_report.py" --hours "$(python3 -c "print($hours+0.5)")" 2>/dev/null
echo "SOAK_DONE"
