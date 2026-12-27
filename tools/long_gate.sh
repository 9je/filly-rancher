#!/usr/bin/env bash
# THE LONG GATE: the shipped build, day after day, for crashes, freezes, hitches and memory (tools/gate/long.gd).
#   tools/long_gate.sh <version> [from to]     days from 0; without them four at a time, one after another (gpu_run stops a run at 15 minutes)
# Owner, 2026-12-25: "Ensure to do crash and lag tests I don't wanna embarrass myself again".
# The files players get (base + patch), freed memory scrambled, on the test display, through the one GPU slot.
# PERTURB=0 for the speed alone (scrambling freed memory costs time). LONG_WHERE says what a frame is spent on.
# LIMITS: Linux and this PC's card. Windows is winvm's; the card's milliseconds are times about 7 for a GTX 1060.
set -uo pipefail
cd "$(dirname "$0")/.."; T=$PWD; R=/home/admin/Documents/filly-rancher; S=$R/scratchpad
v=${1:?version}; dir=$R/build/patches/$v; pck=$dir/patch-$v-linux.pck
base=$(python3 -c "import json;print(json.load(open('$dir/latest.json'))['base'])")
G=$S/gate_long; mkdir -p "$G/bin"
ln -f "$R/build/v$base/FillyRancher.x86_64" "$G/bin/FillyRancher.x86_64"
printf '[autoload]\n\nZzGate="*%s"\n\n[rendering]\n\nlimits/global_shader_variables/buffer_size=262144\n\n[display]\n\nwindow/vsync/vsync_mode=0\n' "$T/tools/gate/long.gd" > "$G/bin/override.cfg"
cat > "$G/run.sh" <<W
#!/usr/bin/env bash
shift; a=(); while [ \$# -gt 0 ]; do if [ "\$1" = --path ]; then shift 2; else a+=("\$1"); shift; fi; done
export MALLOC_PERTURB_=\${PERTURB:-165}
exec "$G/bin/FillyRancher.x86_64" "\${a[@]}"
W
chmod +x "$G/run.sh"
fail=0
leg() { # from to seed
  local n=long_${v//./_}_$1; local d="$S/sb_run_$n/godot/app_userdata/Filly Rancher/updates"; mkdir -p "$d"
  ln -f "$pck" "$d/patch_$v.pck"
  python3 - "$d" "$v" "$base" <<'P'
import json,sys,hashlib
d,v,b=sys.argv[1:]; f=d+"/patch_%s.pck"%v
json.dump({"base":b,"version":v,"file":"user://updates/patch_%s.pck"%v,"sha256":hashlib.sha256(open(f,"rb").read()).hexdigest()},open(d+"/state.json","w"))
P
  : > "$S/run_$n.out"
  # (A folder of its own: gpu_run looks through the one this file is in every two seconds, and scratchpad is huge.)
  mkdir -p "$G/e_$n"; ln -sfn "$S/run_$n.out" "$G/e_$n/out"
  GPU_WRAP=$G/run.sh GPU_DONE="^LONG_OK" GPU_SETTLE=6 GPU_STALL=200 GPU_MEM_WAIT=1500 bash "$S/gpu_run.sh" "$n" "$G/e_$n/out" --resolution 1920x1080 -- --from="$1" --to="$2" --seed="$3" | tail -3
  local o=$S/run_$n.out
  echo "== $n"; grep -aE "^LONG_(DAY|WHERE)" "$o"
  echo "hitches: $(grep -ac '^LONG_HITCH' "$o"); the worst:"; grep -a "^LONG_HITCH" "$o" | sort -k2 -rn | head -12
  grep -aE "^LONG_BAD|^LONG seen|SCRIPT ERROR|previously freed|corrupted|dumped core|never freed" "$o" | sort | uniq -c | sort -rn | head -12
  grep -aq "UPDATER running $v " "$o" && grep -aq "^LONG_OK" "$o" || { echo "FAIL $n: it did not get to the end"; tail -5 "$o"; fail=1; }
}
if [ $# -ge 3 ]; then leg "$2" "$3" 1; else leg 0 3 1; leg 4 7 2; leg 8 11 3; leg 12 15 4; leg 16 19 5; fi
[ $fail = 0 ] && echo "LONG_GATE through $v (read the numbers above, they do not pass by themselves)"
exit $fail
