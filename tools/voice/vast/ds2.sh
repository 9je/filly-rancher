# After ds.sh: Derpy's barks and Spike's story, when Spike's training has ended (at most 90 min).
cd /home/admin/Documents/filly-rancher
D=$1
for i in $(seq 540); do grep -q DS_DONE "$D" && break; sleep 10; done
grep -q DS_DONE "$D" || { echo DS2_TIMEOUT; exit 1; }
for j in "derpyhooves derpybarks" "spike spike"; do set -- $j
  tools/voice/venv-sovits/bin/python tools/voice_say.py $1 tools/voice/vast/$2.tsv > tools/voice/vast/say_$2.log 2>&1 || tail -n 2 tools/voice/vast/say_$2.log
  python3 tools/voice_pick.py tools/voice/vast/local/$1_$2 $1 2>&1 | grep "TAKE\|MISSING"
done; echo DS2_DONE
