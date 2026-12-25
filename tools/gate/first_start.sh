#!/usr/bin/env bash
# THE FIRST START AFTER AN UPDATE, in the shipped Linux build: tools/gate/first_start.sh <version>
# A clean copy of the base with the patch, no override.cfg. It has to save the startup settings beside itself,
# start again by itself, and come up with them (systems/boot_settings.gd). Goes through the one GPU slot.
set -uo pipefail
cd "$(dirname "$0")/../.."; R=$PWD; v=${1:?version}
G=$(mktemp -d "$R/scratchpad/first_XXXX"); base=$(python3 -c "import json;print(json.load(open('build/patches/$v/latest.json'))['base'])")
ln "$R/build/v$base/FillyRancher.x86_64" "$G/FillyRancher.x86_64"
n=first_start; d="$R/scratchpad/sb_run_$n/godot/app_userdata/Filly Rancher/updates"; mkdir -p "$d"; cp "build/patches/$v/patch-$v-linux.pck" "$d/patch_$v.pck"
python3 - "$d" "$v" "$base" <<'P'
import json,sys,hashlib
d,v,b=sys.argv[1:]; f=d+"/patch_%s.pck"%v
json.dump({"base":b,"version":v,"file":"user://updates/patch_%s.pck"%v,"sha256":hashlib.sha256(open(f,"rb").read()).hexdigest()},open(d+"/state.json","w"))
P
cat > "$G/run.sh" <<W
#!/usr/bin/env bash
shift; a=(); while [ \$# -gt 0 ]; do case "\$1" in --path|--log-file) shift 2;; *) a+=("\$1"); shift;; esac; done
"$G/FillyRancher.x86_64" "\${a[@]}"
for i in \$(seq 40); do grep -q "instance room 262144" "$R/scratchpad/run_$n.out" && break; sleep 1; done
sleep 12
pgrep -x FillyRancher.x8 | while read p; do [ "\$(readlink /proc/\$p/exe)" = "$G/FillyRancher.x86_64" ] && { echo "AGAIN_ALIVE \$p"; kill \$p; }; done
echo FIRST_OVER
W
chmod +x "$G/run.sh"
GPU_WRAP="$G/run.sh" GPU_DONE=FIRST_OVER GPU_STALL=90 timeout 250 bash scratchpad/gpu_run.sh $n "$R/scratchpad/run_$n.out" --resolution 1280x720 | tail -3
grep -aE "UPDATER|SETTINGS|AGAIN|SHADER|SCRIPT ERROR|global" scratchpad/run_$n.out; cat "$G/override.cfg"
