#!/usr/bin/env bash
# tools/test_small_update.sh <from> <to>: a player on patch <from> takes the small way to <to>, for real; then once
# with a damaged difference, and once with somepony else's patch on disk: both must end in the whole patch.
set -uo pipefail
cd "$(dirname "$0")/.."; T=$PWD; P=/home/admin/Documents/filly-rancher/build/patches; a=$1; b=$2
W=$(mktemp -d "${CLAUDE_JOB_DIR:-/tmp}/tmp/small_XXXX"); trap 'kill $SP 2>/dev/null; rm -rf "$W"' EXIT
python3 tools/small_update.py "$P/$a/patch-$a-linux.pck" "$P/$b/patch-$b-linux.pck" "$W/good.frd" || exit 1
python3 - "$W" "$P" "$a" "$b" <<'Q'
import sys,json,hashlib
W,P,a,b=sys.argv[1:]
sha=lambda f:hashlib.sha256(open(f,'rb').read()).hexdigest()
x=bytearray(open(W+'/good.frd','rb').read()); n=len(x)
old=sha(f'{P}/{a}/patch-{a}-linux.pck')
x[n//2]^=255; open(W+'/bad.frd','wb').write(x)
d=json.load(open(f'{P}/{b}/latest.json')); d['patch_url_linux']='http://127.0.0.1:8766/whole.pck'
for k,f,of,s in (('good','good',old,sha(W+'/good.frd')),('bad','bad',old,sha(W+'/good.frd')),('sumok','bad',old,sha(W+'/bad.frd')),('other','good','0'*64,sha(W+'/good.frd'))):
    d['small_linux']={a:{'url':f'http://127.0.0.1:8766/{f}.frd','size':n,'sha256':s,'of':of}}
    json.dump(d,open(f'{W}/{k}.json','w'))
Q
ln -s "$P/$b/patch-$b-linux.pck" "$W/whole.pck"
(cd "$W" && exec python3 -m http.server 8766 --bind 127.0.0.1 > "$W/http.log" 2>&1) & SP=$!; sleep 1
want=$(sha256sum "$P/$b/patch-$b-linux.pck" | cut -d' ' -f1); fail=0
for k in good bad sumok other; do
  U="$W/h_$k/godot/app_userdata/Filly Rancher/updates"; mkdir -p "$U"; cp "$P/$a/patch-$a-linux.pck" "$U/patch_$a.pck"
  printf '{"base":"0.1.3","version":"%s","file":"user://updates/patch_%s.pck"}' "$a" "$a" > "$U/state.json"
  : > "$W/http.log"
  XDG_DATA_HOME="$W/h_$k" timeout 100 tools/bin/godot-4.7.2 --headless --audio-driver Dummy --path game --log-file "$W/$k.log" -s res://scenes/test/small_update_e2e.gd -- --no-patch --from="$a" --update-url="http://127.0.0.1:8766/$k.json" 2>&1 | grep -E "^E2E (took|card|files|TIME|fin)|SMALL_UPDATE|SCRIPT ERROR" | cut -c1-230
  got=$(sha256sum "$U/patch_$b.pck" 2>/dev/null | cut -d' ' -f1); whole=$(grep -c "GET /whole" "$W/http.log")
  [ "$k" = good ] && w=0 || w=1
  if [ "$got" = "$want" ] && [ "$whole" = $w ]; then echo "PASS $k (whole patch fetched: $whole)"; else echo "FAIL $k got=$got whole=$whole"; fail=1; fi
  rm -rf "$W/h_$k"
done
[ $fail = 0 ] && echo SMALL_UPDATE_OK; exit $fail
