#!/usr/bin/env bash
# THE SOAK (owner, 2026-12-31): random players in the exported build, hour after hour, several at once, with the game watching itself.
#   tools/soak.sh <hours> [bots=3] [linux|wine|debug|mix]
# linux, wine: the release builds, as players get them. debug: the same packs under Godot's debug template. A RELEASE BUILD SAYS NOTHING OF A
# SCRIPT ERROR (a call on nothing gives nothing, a call on a freed node ends the game without a word); the debug one names file and line, and
# writes the script's own trace at a crash. mix: the last bot is wine, the one before it debug, the others linux.
# ONE BOT IN THREE JUMPS, every 4 to 8 minutes, to a story, a place of its own or a pony's game (SOAK_JUMP in the log); the two others play
# as a player must, and find what a player meets. SOAK_JUMPS=0|1 for all or none; SOAK_ARGS="--jump-to=place:Palace,game:rarity --jump-every=90" for more to the bot.
#   touch scratchpad/SOAK_STOP     ends it cleanly within a minute (take the file away before the next one)
# The bot is tools/gate/soak.gd, the build tools/soak_build.sh's; tools/soak_report.py reads what came of it.
# Each bot has a home of its own (never the owner's), and each run a new seed: a third begin a new game, a third on some day, a third
# go on from a save another bot left (scratchpad/soak/saves) or from an old one of the tests. A run is 20 to 60 minutes; when the bot
# quits by the menu it is started again and goes on, as a player would.
# Logs: scratchpad/soak/runs/<stamp>_<seed>.log; the save it began from lies beside it. To play one again:
#   SOAK_SEED=<seed> SOAK_FROM="<the RUN line's from>" SOAK_SECS=<its secs> tools/soak.sh 1 1 debug
# In the log, by this script: SOAK_RSS (memory, each minute), SOAK_END {how: ok | crash | freeze | killed, code, ...} for each start.
# Every run waits its turn in tools/slot.sh. At the desk (scratchpad/OWNER_PLAYING) the bots end and none begin.
set -uo pipefail
{ # (Read whole before it begins: an edit while it runs all night must not reach it.)
R=/home/admin/Documents/filly-rancher; T=$(cd "$(dirname "$0")/.." && pwd); S=$R/scratchpad/soak; B=$S/build; RUNS=$S/runs; SAVES=$S/saves
STOP=$R/scratchpad/SOAK_STOP; DESK=${SOAK_DESK:-$R/scratchpad/OWNER_PLAYING}
# Never more than this for one bot: the PC has crashed once for want of memory.
MAX_MB=${SOAK_MAX_MB:-4500}; STALL=${SOAK_STALL:-200}

# (A crash writes no memory image: 2.5 GB each.)
ulimit -c 0

now() { date +%s; }

# ---- one run, in its slot:  --one <platform> <bot> <seed> <secs> <from> <log>
if [ "${1:-}" = --one ]; then
	os=$2 bot=$3 seed=$4 secs=$5 from=$6 log=$7
	home=$S/home_${os}_$bot; stopf=$S/stop_${os}_$bot; rm -f "$stopf"
	base=$(sed -n 2p "$B/COMMIT"); commit=$(head -1 "$B/COMMIT" | cut -c1-8)
	if [ $os = wine ]; then
		# (GE-Proton, as tools/run_windows_build.sh: Ubuntu's own wine 9 dies on this program before its first line. And with a screen that is
		# nobody's (Xvfb): with none at all it never gets going. It says nothing to stdout there: its log file is read along.)
		PD=$HOME/.steam/debian-installation/compatibilitytools.d/GE-Proton11-5
		[ -x "$PD/proton" ] || { echo "SOAK_RUN no GE-Proton: tools/install_proton.sh" >> "$log"; exit 1; }
		export STEAM_COMPAT_DATA_PATH=$home/compat STEAM_COMPAT_CLIENT_INSTALL_PATH=$HOME/.steam/debian-installation SteamGameId=0 SteamAppId=0 WINEDEBUG=-all
		unset DISPLAY WAYLAND_DISPLAY; mkdir -p "$home/compat"
		wine_off() { WINEPREFIX=$home/compat/pfx "$PD/files/bin/wineserver" -k 2>/dev/null 9>&-; }
		user=$home/compat/pfx/drive_c/users/steamuser/AppData/Roaming/Godot/app_userdata/"Filly Rancher"
		# (Its first time: Proton makes its folders itself, before anything of ours lies in them.)
		[ -d "$user" ] || { timeout -k 5 200 xvfb-run -a -s "-screen 0 1280x720x24" "$PD/proton" run cmd /c exit >/dev/null 2>&1 < /dev/null 9>&-; wine_off; }
		eng=$home/engine.log
		bin=(xvfb-run -a -s "-screen 0 1280x720x24" "$PD/proton" run "$B/bin_wine/FillyRancher.exe" --log-file "Z:$(printf %s "$eng" | tr / '\\')"); stopa=Z:$stopf
	else
		export XDG_DATA_HOME=$home MALLOC_PERTURB_=165
		user=$home/godot/app_userdata/"Filly Rancher"
		bin=("$B/bin_$os/FillyRancher.x86_64"); stopa=$stopf
	fi
	rm -rf "$user/saves" "$user/watch" "$user/settings.cfg" "$user/logs" "$user/perf"; mkdir -p "$user/updates" "$user/saves"
	# The patch, mounted by the game's own updater, as at a player's.
	rm -f "$user"/updates/*; ln -f "$B/patch.pck" "$user/updates/patch_soak.pck"
	printf '{"base":"%s","version":"soak","file":"user://updates/patch_soak.pck","sha256":""}' "$base" > "$user/updates/state.json"
	args=(); extra=(${SOAK_ARGS:-}); [ "${SOAK_JUMPS:-0}" = 1 ] && extra+=(--jumps)
	case "$from" in
		new) ;;
		day*) args+=(--start="${from#day}");;
		*) cp "$from" "$user/saves/slot_0.json"; cp "$from" "${log%.log}.save.json"; args+=(--continue);;
	esac
	echo "SOAK_RUN $(date '+%F %T') $os bot $bot seed $seed secs $secs from $from build $commit jumps ${SOAK_JUMPS:-0}${SOAK_ARGS:+ args $SOAK_ARGS}" >> "$log"
	left=$secs; n=0
	while [ "$left" -gt 90 ]; do
		at=$(stat -c%s "$log"); t0=$(now)
		CAP=(systemd-run --user --scope --quiet --collect -p MemoryMax=${MAX_MB}M -p MemorySwapMax=0 choom -n 1000 --)
		tp=; [ $os = wine ] && { rm -f "$home"/engine*.log; tail -n +1 -s 1 -F "$eng" >> "$log" 2>/dev/null 9>&- & tp=$!; }
		out=$log; [ $os = wine ] && out=$home/stdout
		"${CAP[@]}" "${bin[@]}" --headless --audio-driver Dummy --max-fps 60 -- --watch --no-update-check --settings-saved --seed=$((seed + n * 100000)) --secs="$left" --stop="$stopa" "${args[@]}" "${extra[@]}" >> "$out" 2>&1 < /dev/null 9>&- &
		pid=$!; how=; size=$at; quiet=$(now); minute=0
		while kill -0 $pid 2>/dev/null; do
			sleep 5
			# (The game's own process: under wine and systemd-run it is not $pid.)
			if [ $os = wine ]; then game=$(for p in $(pgrep -f '^Z:.*FillyRancher.exe'); do grep -qz "^STEAM_COMPAT_DATA_PATH=$home/compat$" "/proc/$p/environ" 2>/dev/null && echo "$p"; done | head -1)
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
				for th in /proc/${game:-0}/task/*; do echo "SOAK_THREAD $(cat "$th/comm") $(sed 's/.*) \(.\).*/\1/' "$th/stat" 2>/dev/null) $(cat "$th/wchan" 2>/dev/null)"; done 2>/dev/null | sort | uniq -c >> "$log"
				[ -n "$game" ] && { kill -SEGV "$game"; sleep 15; kill -9 "$game"; } 2>/dev/null; sleep 1; kill -9 $pid 2>/dev/null
			fi
		done
		wait $pid; code=$?
		[ $os = wine ] && { sleep 3; kill $tp 2>/dev/null; wine_off; }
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
		[ "$how" = ok ] && [ "$part" = "SOAK_OK quit from the pause menu" ] && [ ! -e "$STOP" ] && [ ! -e "$DESK" ] || break
		left=$((left - spent)); n=$((n + 1)); args=(--continue)
	done
	# WHAT IT LEFT is where another one begins: the last twelve.
	# (Not a jumper's: it stands in stories nobody told it, and the others are to find what a real player meets.)
	if [ "$how" = ok ] && [ "${SOAK_JUMPS:-0}" != 1 ] && [ -s "$user/saves/slot_0.json" ]; then
		mkdir -p "$SAVES"; cp "$user/saves/slot_0.json" "$SAVES/$(date +%m%d_%H%M)_$seed.json"
		ls -1t "$SAVES"/*.json | tail -n +13 | xargs -r rm -f
	fi
	exit 0
fi

# ---- the whole night
hours=${1:?usage: soak.sh <hours> [bots] [linux|wine|debug|mix]}; bots=${2:-3}; kind=${3:-linux}
[ -s "$B/patch.pck" ] || "$T/tools/soak_build.sh" "$T" || exit 1
[ -e "$STOP" ] && { echo "$STOP is there: take it away first"; exit 1; }
mkdir -p "$RUNS" "$SAVES"
# (Two of these with bots of the same kind would share homes: one waits for nothing and says so. linux beside wine is fine.)
[ "$kind" = mix ] && kinds="linux debug wine" || kinds=$kind; fd=20
for o in $kinds; do eval "exec $fd>\"$S/lock_$o\""; flock -n $fd || { echo "a soak of $o bots runs already"; exit 1; }; fd=$((fd + 1)); done
# (The bot as it is now: an edit in the middle of the night must not reach the next start.)
cp "$T/tools/gate/soak.gd" "$S/soak.gd"; cp "$T/tools/soak.sh" "$S/run.sh.new"; mv -f "$S/run.sh.new" "$S/run.sh"
for o in linux debug wine; do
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
	local seed secs log bad=0 t left off=0 run=0 jumps from
	case $2 in wine) off=200;; debug) off=400;; esac
	while keep_on; do
		while [ -e "$DESK" ] && keep_on; do sleep 20; done
		keep_on || break
		# (Two of these scripts may run side by side, linux and wine: never the same seed.)
		seed=${SOAK_SEED:-$(( $(date +%s) % 90000 + $1 * 7 + off ))}
		secs=${SOAK_SECS:-$(( 1200 + seed * 37 % 2400 ))}; left=$((end - $(now)))
		[ $secs -gt $left ] && secs=$left
		[ $secs -lt 150 ] && break
		log=$RUNS/$(date +%m%d_%H%M)_$seed.log; t=$(now)
		# ONE BOT IN THREE JUMPS straight to stories, places and games (world/jumps.gd); each in its turn. It never begins at the very beginning.
		jumps=${SOAK_JUMPS:-$(( ($1 + run) % 3 == 0 ))}; run=$((run + 1)); from=$(start_from "$seed")
		[ "$jumps" = 1 ] && [ "$from" = new ] && from=day2
		SOAK_JUMPS=$jumps "$T/tools/slot.sh" "$S/run.sh" --one "$2" "$1" "$seed" "$secs" "$from" "$log" 2>/dev/null 20>&- 21>&- 22>&-
		# (Three runs in a row that are over at once: something is wrong with the build, not with the game.)
		if [ $(( $(now) - t )) -lt 60 ]; then bad=$((bad + 1)); else bad=0; fi
		[ $bad -ge 3 ] && { echo "SOAK bot $1: three runs over at once, see $log"; break; }
		[ -n "${SOAK_SEED:-}" ] && break
		sleep 1
	done
}
echo "SOAK $hours h, $bots bots ($kind), build $(sed -n 3p "$B/COMMIT")"
for i in $(seq "$bots"); do
	o=$kind; [ "$kind" = mix ] && case $((bots - i)) in 0) o=wine;; 1) o=debug;; *) o=linux;; esac
	one_bot "$i" "$o" & sleep 2
done
wait
"$T/tools/soak_report.py" --hours "$(python3 -c "print($hours+0.5)")" 2>/dev/null
echo "SOAK_DONE"
exit 0
}
