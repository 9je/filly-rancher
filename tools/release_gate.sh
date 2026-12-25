#!/usr/bin/env bash
# THE SHIPPED BUILD, PLAYED BEFORE IT SHIPS (owner, 2026-12-24: "Stop only testing in dev version").
#   tools/release_gate.sh <version>
# Runs the exported base with patch <version> on it, the files players get: character screen (color drag,
# markings), confirm, the whole welcome, then a walk. Freed memory is scrambled (MALLOC_PERTURB_), so using a
# deleted node dies here instead of on somepony's PC: the editor build only prints an error for that.
# Rendered on the test display, through the one GPU slot. Leaves build/patches/<version>/GATE_OK (the packs'
# checksums), without which release_update.sh will not upload.
# Linux build only: Windows with Direct3D 12 still needs its own run (winvm, or a real PC).
set -uo pipefail
cd "$(dirname "$0")/.."; R=$PWD
v=${1:?version}; dir=$R/build/patches/$v; pck=$dir/patch-$v-linux.pck
base=$(python3 -c "import json;print(json.load(open('$dir/latest.json'))['base'])")
rm -f "$dir/GATE_OK"
G=$R/scratchpad/gate; mkdir -p "$G/bin"
ln -f "$R/build/v$base/FillyRancher.x86_64" "$G/bin/FillyRancher.x86_64"
# (With the setting the game would save there itself and start again for: systems/boot_settings.gd. That is
# tools/gate/first_start.sh's to check.)
printf '[autoload]\n\nZzGate="*%s"\n\n[rendering]\n\nlimits/global_shader_variables/buffer_size=262144\n' "$R/tools/gate/drive.gd" > "$G/bin/override.cfg"
cat > "$G/run.sh" <<W
#!/usr/bin/env bash
shift; a=(); while [ \$# -gt 0 ]; do if [ "\$1" = --path ]; then shift 2; else a+=("\$1"); shift; fi; done
export MALLOC_PERTURB_=165
exec "$G/bin/FillyRancher.x86_64" "\${a[@]}"
W
chmod +x "$G/run.sh"
# It has to close cleanly too: 0.1.3 to 0.1.7 crashed on the way out and passed here, because nothing read
# past GATE_OK. Something drawn and never freed breaks the heap when the renderer shuts down.
BAD_CLOSE="dumped core|corrupted|were never freed|Pages in use exist at exit in PagedAllocator: N33RendererScene"
fail=0
play() { # name, args
  local n=gate_$1; shift
  local d="$R/scratchpad/sb_run_$n/godot/app_userdata/Filly Rancher/updates"; mkdir -p "$d"
  cp "$pck" "$d/patch_$v.pck"
  python3 - "$d" "$v" "$base" <<'P'
import json,sys,hashlib
d,v,b=sys.argv[1:]
f=d+"/patch_%s.pck"%v
ref={"base":b,"version":v,"file":"user://updates/patch_%s.pck"%v,"sha256":hashlib.sha256(open(f,"rb").read()).hexdigest()}
json.dump(ref,open(d+"/state.json","w"))
P
  # (Last release's log must not be judged for this one: on 2026-12-24 a full queue ran out the clock and 0.1.8's
  # was read. gpu_run.sh stops a silent game by itself; the time here is for waiting in line.)
  : > "scratchpad/run_$n.out"; : > "scratchpad/run_$n.log"
  GPU_WRAP=$G/run.sh GPU_DONE=GATE_OK GPU_SETTLE=8 GPU_STALL=60 GPU_MEM_WAIT=900 timeout 1800 bash scratchpad/gpu_run.sh "$n" "$R/scratchpad/run_$n.log" --resolution 1280x720 -- "$@" | tail -2
  local out=scratchpad/run_$n.out
  grep -aq "UPDATER running" "$out" || echo "($n never ran: it did not get its turn or did not start)"
  if grep -aq "UPDATER running $v " "$out" && grep -aq GATE_OK "$out" && ! grep -aqE "LEAKING|DELETED but still in use: [1-9]|previously freed|freed (object|instance)|$BAD_CLOSE" "$out"; then echo "PASS $n"; else echo "FAIL $n"; grep -aE "GATE|LEAKING|UPDATER|freed|$BAD_CLOSE" "$out" | tail -5; fail=1; fi
}
play a --seed=1 --race=1 --secs=20
play b --seed=2 --race=2 --marks=4 --drags=5 --skip=1 --secs=20
[ $fail = 0 ] && (cd "$dir" && sha256sum patch-"$v"-*.pck > GATE_OK) && echo "GATE_OK $v"
exit $fail
