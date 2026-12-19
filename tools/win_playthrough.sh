#!/usr/bin/env bash
# The friends build's Day 1-3 playthrough ON THE WINDOWS BUILD (2026-12-18): the exported .exe
# under Proton, drawn on the GPU through a private headless weston with Xwayland (xvfb would be
# software rendering), running scenes/test/playthrough_d13.gd with all toasts hidden (--no-text).
#   tools/win_playthrough.sh <FillyRancher.exe> <out_dir>
# Prints the D13_ lines from Godot's log and exits 0 only on D13_OK. Takes the shared GPU lock;
# every child closes fd 9 so nothing started here outlives the run holding it.
set -u
EXE=$(readlink -f "$1"); OUT=$(readlink -f "$2"); mkdir -p "$OUT"
S=/home/admin/Documents/filly-rancher/scratchpad
exec 9>"$S/gpu_run2.lock"
flock -w 1800 9 || { echo "WIN_D13 no GPU lock"; exit 1; }
R=$S/weston_root; L=$R/usr/lib/x86_64-linux-gnu
RUNDIR=/tmp/claude-1000/wlx; mkdir -p $RUNDIR; chmod 700 $RUNDIR
rm -f $RUNDIR/filly-wl-x $RUNDIR/filly-wl-x.lock
(
  export LD_LIBRARY_PATH=$L:$L/weston:$L/libweston-13 XDG_RUNTIME_DIR=$RUNDIR
  export WESTON_MODULE_MAP="headless-backend.so=$L/libweston-13/headless-backend.so;gl-renderer.so=$L/libweston-13/gl-renderer.so;kiosk-shell.so=$L/weston/kiosk-shell.so"
  exec $R/usr/bin/weston --backend=headless --renderer=gl --width=1600 --height=900 \
    --socket=filly-wl-x --shell=kiosk --no-config --idle-time=0 > "$OUT/weston.log" 2>&1 < /dev/null
) 9>&- &
WPID=$!
for i in $(seq 50); do [ -S $RUNDIR/filly-wl-x ] && break; sleep 0.1; done
[ -S $RUNDIR/filly-wl-x ] || { echo "WIN_D13 no weston"; tail -5 "$OUT/weston.log"; kill $WPID; exit 1; }
# A rootful Xwayland on that compositor: Wine draws to X, Xwayland hands it to the GPU.
DISP=:57
XDG_RUNTIME_DIR=$RUNDIR WAYLAND_DISPLAY=filly-wl-x Xwayland $DISP -geometry 1600x900 -noreset \
  > "$OUT/xwayland.log" 2>&1 9>&- &
XPID=$!
for i in $(seq 50); do [ -S /tmp/.X11-unix/X57 ] && break; sleep 0.1; done
[ -S /tmp/.X11-unix/X57 ] || { echo "WIN_D13 no Xwayland"; tail -5 "$OUT/xwayland.log"; kill $XPID $WPID; exit 1; }
PROTON=$HOME/.steam/root/compatibilitytools.d/GE-Proton11-5/proton
export STEAM_COMPAT_DATA_PATH="${FILLY_PROTON_PREFIX:-$HOME/.cache/filly-rancher-protonprefix}"
export STEAM_COMPAT_CLIENT_INSTALL_PATH="$HOME/.steam/steam" SteamGameId=0 SteamAppId=0
mkdir -p "$STEAM_COMPAT_DATA_PATH"
win() { printf 'Z:%s' "$1" | tr '/' '\\'; }
SB=$(mktemp -d)
LOG="$OUT/godot.log"; rm -f "$LOG"
# The Windows build's own user folder stays inside the Proton prefix (a test prefix, not the
# owner's): the save the run makes is thrown away with it below.
WAYLAND_DISPLAY= timeout --kill-after=15 3000 xvfb-run -a -s "-screen 0 960x540x24" "$PROTON" run "$EXE" \
  --rendering-driver vulkan --log-file "$(win "$LOG")" --audio-driver Dummy --fixed-fps 60 --resolution 960x540 \
  -s res://scenes/test/playthrough_d13.gd -- --shots="$(win "$OUT")" --no-text \
  > "$OUT/stdout.txt" 2>&1 9>&-
RC=$?
"$(dirname "$PROTON")/files/bin/wineserver" -k 2>/dev/null || true
kill $XPID $WPID 2>/dev/null
rm -rf "$SB"
grep -aE "D13_|PREVIEW_|SCRIPT ERROR" "$LOG" | head -60
echo "WIN_D13 rc=$RC display=$DISP out=$OUT"
grep -q "D13_OK" "$LOG"
