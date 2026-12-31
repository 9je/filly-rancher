#!/usr/bin/env bash
# IS THE OWNER AWAY? (2026-12-30: "optimize GPU heavy work while im away while still staying productive while i game")
#   tools/away.sh            prints "away" or "here: why"; exit 0 when away
#   tools/away.sh watch      keeps scratchpad/OWNER_PLAYING true to it, and works through scratchpad/gpu_queue/*.job (bash files,
#                            in name order) while away. Back at the desk, the film under way is stopped within seconds and goes
#                            back in the queue, and what quiet.sh had started at full speed is put on two cores.
# scratchpad/STAY_QUIET: here, whatever the clock says. scratchpad/AWAY_STOP: the watcher ends.
R=/home/admin/Documents/filly-rancher; S=$R/scratchpad; Q=$S/gpu_queue
AFTER=${AWAY_AFTER:-420}   # seconds with no key and no mouse

idle_s() {
	local ms; ms=$(timeout 5 gdbus call --session --dest org.gnome.Mutter.IdleMonitor --object-path /org/gnome/Mutter/IdleMonitor/Core \
		--method org.gnome.Mutter.IdleMonitor.GetIdletime 2>/dev/null | grep -oE '[0-9]+,' | tr -d ,)
	echo $(( ${ms:-0} / 1000 ))   # (No answer counts as here.)
}

mouse() { DISPLAY=${DISPLAY:-:1} timeout 3 xdotool getmouselocation 2>/dev/null | cut -d' ' -f1,2; }
# Said good night, and the mouse lies where it lay when it was last away: half a minute is enough (a film's start and end set the clock back).
untouched() { [ -n "$(find "$S/GOOD_NIGHT" -mmin -600 2>/dev/null)" ] && [ -s "$S/away_mouse" ] && [ "$(mouse)" = "$(cat "$S/away_mouse")" ]; }

why_here() {   # empty when away
	[ -e "$S/STAY_QUIET" ] && { echo "STAY_QUIET"; return; }
	local i; i=$(idle_s); local after=$AFTER; [ "$i" -lt "$AFTER" ] && untouched && after=30; [ "$i" -lt "$after" ] && { echo "a key or the mouse ${i} s ago"; return; }
	# (Three hours of nothing: whatever is still open was left open. And when the owner has said good night: scratchpad/GOOD_NIGHT,
	# good for ten hours. A video left open in a chat had the screen kept awake, 2026-12-31.)
	[ "$i" -gt 10800 ] && return
	[ -n "$(find "$S/GOOD_NIGHT" -mmin -600 2>/dev/null)" ] && return
	# A game with a gamepad touches neither.
	ps -eo comm= | grep -qiE '^(sober|roblox|gamescope)' && { echo "Roblox is open"; return; }
	# (431960 is Wallpaper Engine: the desktop's own picture, up for days.)
	ps -eo args= | grep '[S]teamLaunch AppId' | grep -qv 'AppId=431960 ' && { echo "a Steam game is open"; return; }
	# A film or a call that keeps the screen awake.
	timeout 5 gdbus call --session --dest org.gnome.SessionManager --object-path /org/gnome/SessionManager \
		--method org.gnome.SessionManager.IsInhibited 8 2>/dev/null | grep -q true && { echo "something keeps the screen awake"; return; }
}

family() { local c; echo "$1"; for c in $(pgrep -P "$1"); do family "$c"; done; }

if [ "$1" != watch ]; then
	w=$(why_here); [ -z "$w" ] && { echo away; exit 0; }; echo "here: $w"; exit 1
fi

exec 7>"$S/away.lock"; flock -n 7 || { echo "a watcher is already up"; exit 1; }
mkdir -p "$Q/done" "$Q/failed" "$S/loud"
job=; name=; was=; before=0; touches=0; since=0; quiet=; ended=-99
# A FILM'S END SETS THE IDLE CLOCK BACK (2026-12-31: that was the "touch" after each film). So when STAY_QUIET is lifted and the last
# touch is only the end of the film that it stopped, nobody came: on at once.
only_our_end() { local at=$(( SECONDS - $(idle_s) )); [ -n "$quiet" ] && [ $at -ge $(( ended - 3 )) ] && [ $at -le $(( ended + 4 )) ]; }
# ONE TOUCH IS NOBODY (2026-12-31): the idle clock went back to 0 a second or two after three films had ended, the mouse where it was,
# and every film after it waited seven minutes. Somebody at the desk touches things again and again: three times in 30 s.
still_away() {
	local i; i=$(idle_s)
	if [ "$i" -lt "$before" ] || [ "$i" -lt 3 ]; then
		[ $(( SECONDS - since )) -gt 30 ] && { touches=0; since=$SECONDS; }
		touches=$(( touches + 1 )); [ $touches = 1 ] && say "one touch (mouse $(DISPLAY=${DISPLAY:-:1} xdotool getmouselocation 2>/dev/null | cut -d' ' -f1,2))"
	fi
	before=$i
	# (A mouse that has not moved: three quick starts of films did that, 2026-12-31. Somebody typing makes nearly every look a touch.)
	local many=3; [ "$(mouse)" = "$(cat "$S/away_mouse" 2>/dev/null)" ] && many=8
	[ $touches -lt $many ] || [ $(( SECONDS - since )) -gt 30 ]
}
say() { echo "$(date '+%m-%d %T') $*" | tee -a "$S/away.log"; }
halt() {   # the film under way, and all it started
	[ -n "$job" ] || return
	local all; all=$(family "$job"); kill $all 2>/dev/null; sleep 1; kill -9 $all 2>/dev/null; wait "$job" 2>/dev/null
	say "STOPPED $name, back in the queue"; job=; ended=$SECONDS
}
trap 'halt; touch "$S/OWNER_PLAYING"; exit 0' TERM INT
while [ ! -e "$S/AWAY_STOP" ]; do
	w=$(why_here)
	[ "$was" = away ] && [[ "$w" == "a key"* ]] && still_away && w=
	[ "$was" = here ] && [[ "$w" == "a key"* ]] && only_our_end && w=
	[ "$was" = away ] && [ "$w" = STAY_QUIET ] && quiet=1
	[[ "$w" == "a key"* ]] && quiet=
	if [ -n "$w" ]; then
		if [ "$was" != here ]; then
			touch "$S/OWNER_PLAYING"; halt; was=here; say "HERE: $w"
			for f in "$S"/loud/*; do
				[ -e "$f" ] || continue
				p=${f##*/}
				[ "$(stat -c %Y "/proc/$p" 2>/dev/null || echo 0)" != 0 ] && for c in $(family "$p"); do taskset -apc 6,7 "$c"; chrt -i -a -p 0 "$c"; done >/dev/null 2>&1
				rm -f "$f"
			done
		fi
	else
		[ "$was" != away ] && { rm -f "$S/OWNER_PLAYING"; was=away; quiet=; before=$(idle_s); touches=0; since=-99; mouse > "$S/away_mouse"; say "AWAY"; }
		if [ -n "$job" ] && ! kill -0 "$job" 2>/dev/null; then
			wait "$job"; c=$?; [ $c = 0 ] && mv "$Q/$name" "$Q/done/" || mv "$Q/$name" "$Q/failed/"
			say "DONE $name exit $c"; job=
		fi
		if [ -z "$job" ]; then
			next=$(ls "$Q" | grep '\.job$' | head -1)
			if [ -n "$next" ]; then name=$next; bash "$Q/$name" > "$Q/$name.log" 2>&1 7>&- & job=$!; say "START $name"; fi
		fi
	fi
	sleep 3
done
halt; touch "$S/OWNER_PLAYING"; rm -f "$S/AWAY_STOP"; say "ended"
