"""Takes of each cutscene line per pony: up to 2 show references per mood x 4 seeds, checked with Whisper; the best 6 are kept.
   ON THIS PC: tools/voice/venv-sovits/bin/python tools/voice_say.py <pony> <lines.tsv>
   lines.tsv: pony, key, text, moods (comma-separated), by tabs. Takes land in tools/voice/vast/local/<pony>_<file's name>
   (a run replaces only that folder); install the best with tools/voice_pick.py <folder> <pony>."""
import difflib,glob,os,re,shutil,sys,random
import numpy as np,soundfile as sf
name,LINES=sys.argv[1],os.path.abspath(sys.argv[2]); os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),"voice")); ROOT=os.path.abspath("src/GPT-SoVITS")
W0={"rainbowdash":"rainbowdash2"}.get(name,name); OUT=os.path.abspath(f"vast/local/{name}_{os.path.basename(LINES).split('.')[0]}"); shutil.rmtree(OUT,ignore_errors=True); os.makedirs(OUT)
D="data" if os.path.exists(f"data/{W0}.list") else "vast/data"
new=lambda p:sorted(glob.glob(p),key=os.path.getmtime)[-1]
s,g=new(f"{ROOT}/SoVITS_weights_v2Pro/{W0}_e*.pth"),new(f"{ROOT}/GPT_weights_v2Pro/{W0}-e*.ckpt"); print("WEIGHTS",s,g,flush=True)
J=[l.rstrip("\n").split("\t") for l in open(LINES) if l.strip()]; J=[j[1:] for j in J if j[0]==name]
R={}
for l in open(f"{D}/{W0}.list"):
    p,_,_,t=l.rstrip("\n").split("|",3); p=os.path.abspath(D+"/"+W0+"/"+os.path.basename(p))
    if not os.path.exists(p): continue
    d=sf.info(p).duration
    if 3.2<=d<=8 and len(t.split())>=6: R.setdefault(os.path.basename(p).split("_")[2].split("+")[0],[]).append((p,t))
random.seed(3)
for m in R: R[m]=random.sample(R[m],min(2,len(R[m])))
print("MOODS",{m:len(v) for m,v in R.items()},flush=True)
os.chdir(ROOT); sys.path[:0]=[ROOT,ROOT+"/GPT_SoVITS"]; sys.argv=sys.argv[:1]
from TTS_infer_pack.TTS import TTS,TTS_Config
PM="GPT_SoVITS/pretrained_models"
tts=TTS(TTS_Config({"custom":{"device":"cuda","is_half":True,"version":"v2Pro","t2s_weights_path":g,"vits_weights_path":s,"bert_base_path":f"{PM}/chinese-roberta-wwm-ext-large","cnhuhbert_base_path":f"{PM}/chinese-hubert-base"}}))
from faster_whisper import WhisperModel
W=WhisperModel("small.en",device="cpu",compute_type="int8",cpu_threads=6)
norm=lambda t:re.sub(r"[^a-z ]","",t.lower().replace("-"," ")).split()
rep=open(OUT+"/scores.tsv","w")
for key,text,moods in J:
    C=[]; have=[m for m in moods.split(",") if R.get(m)] or ["Neutral"]  # Octavia is never Happy in the show
    for m in have:
        for ri,(rp,rt) in enumerate(R.get(m,[])):
            for seed in (7,21,33,48):
                a=[]
                for sr,c in tts.run({"text":text,"text_lang":"en","ref_audio_path":rp,"prompt_text":rt,"prompt_lang":"en","top_k":15,"top_p":1,"temperature":0.9,"text_split_method":"cut0","batch_size":1,"speed_factor":1.0,"seed":seed,"parallel_infer":False,"return_fragment":False}): a.append(c)
                a=np.concatenate(a).astype(np.float32); a=a/32768 if np.abs(a).max()>2 else a
                f=f"{OUT}/{key}_{m.lower()}{ri}_{seed}.wav"; sf.write(f,a,sr)
                h=" ".join(x.text for x in W.transcribe(f,language="en")[0]); q=difflib.SequenceMatcher(None,norm(text),norm(h)).ratio()
                C.append((q,m,f,len(a)/sr,h.strip()))
    C.sort(key=lambda c:-c[0]); keep=[]; per={}
    for c in C:
        if len(keep)<6 and per.get(c[1],0)<3: keep.append(c); per[c[1]]=per.get(c[1],0)+1
    for c in C:
        if c not in keep: os.remove(c[2])
    for q,m,f,d,h in keep: rep.write(f"{key}\t{os.path.basename(f)}\t{q:.2f}\t{d:.2f}\t{h}\n")
    rep.flush(); print("LINE",name,key,len(C),"best",round(C[0][0],2) if C else "NONE",flush=True)
print("GEN_DONE",name,flush=True)
