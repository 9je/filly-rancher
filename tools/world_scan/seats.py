"""TREES SUNK IN THE HILLS: crowns that come out of the hill round the valley with no trunk. For each tree whose foot is under
the hill she sees, how far to lift it (metres), or null where the hill is too steep to stand on.
  python3 -m world_scan.seats <dump dir> <out.json>      (in tools/)    writes game/world/data/valley_seats.json's kind, which
  rnl_world.gd (_load_seats) and valley_frame.gd (_plant_ridges) read. The dump is world.py's, taken with NO seats in place."""
import collections, json, re, sys
import numpy as np
from scipy.spatial import cKDTree
from . import reach
from .world import World, Rays, normals, mat34

def main(dump, dest):
    w=World(dump); P=reach.stand(reach.walk(w,'valley')); rng=np.random.default_rng(1)
    V=(np.array([-200,-40,-200.]),np.array([215.,110,200]))
    def istree(t):
        s=' '.join(w.mats[m]['name'].lower() for m in t['mats']); return 'tree' in s or 'leave_purple' in s or 'tree' in t['path'].lower()
    SK=lambda t:any('skybox_mountain' in w.mats[m]['name'] for m in t['mats'])
    def cover(t):
        p=t['path']; return 'Rim/valley' in p or ('/Rnl/Backdrop' in p and SK(t)) or 'terraformed' in p
    T,W,C,M,K=w.drawn('valley',cover,V); n,_=normals(T); R=Rays(T)
    names=[t['path'].split('/')[-1] for t in w.things]
    E_=P+[0,1.9,0]; E_=E_[rng.permutation(len(E_))[:6000]]; kd=cKDTree(E_)
    rows=[];hid=0
    for t in w.things:
        if t['place']!='valley' or not istree(t) or not('Rnl/Props' in t['path'] or 'Backdrop' in t['path'] or 'Ridge' in t['path']) or 'static_25040' in t['path']: continue
        G=np.concatenate([w.raw(a,k*3).reshape(-1,3) for a,k,_ in w.meshes[t['mesh']]['parts'] if k]).astype(float)
        for c,x in enumerate(t['xf']):
            b,o=mat34(x)
            if abs(o[0])>190 or abs(o[2])>190: continue
            p=G@b+o; y0=p[:,1].min(); h=np.ptp(p[:,1])
            if h<1.5 or h>40: continue
            f=p[p[:,1]<y0+h*.12].mean(0); f[1]=y0
            q=np.array([f+[a,h+40,e] for a,e in ((0,0),(.3,0),(-.3,0),(0,.3),(0,-.3))])
            hh,tt=R.hits(q,np.array([0,-(h+40.),0]),32); up=(hh>=0)&(n[hh.clip(0),1]>0)
            m=np.where(up,h+40-tt*(h+40),-9).max(1).min()
            hh0,up0=hh,up
            if m<max(.5,.12*h): continue
            S=p[rng.integers(0,len(p),60)]
            d,i=kd.query(f,40); e=E_[i[np.isfinite(d)]][::4]
            see_=0
            for v in e:
                hh,_=R.hits(np.repeat(v[None],60,0),(S-v)*.995,8); fr=((hh>=0)&((n[hh.clip(0)]*(S-v)[:,None]).sum(-1)<0)).any(1); see_=max(see_,(~fr).mean())
            if see_<.03: hid+=1; continue
            rows.append(dict(up=float(m),steep=float(min(n[hh0[j][up0[j]],1].max() if up0[j].any() else 0 for j in range(1))),h=float(h),foot=f.round(2).tolist(),o=[float(v) for v in o],thing=t['path'],name=t['path'].split('/')[-1],c=c,seen=float(see_),d=float(d[0])))
    print('wholly hidden',hid,'poking',len(rows)); print(collections.Counter(re.sub(r'[@\d_-]+$','',r['name'])[:28] for r in rows))
    out={"props":[],"ridge":{}}
    for r in rows:
        dy=round(r['up'],2) if r['steep']>=.55 else None
        if 'Ridge' in r['name']: out['ridge'].setdefault(r['name'],{})[str(r['c'])]=dy
        elif 'Backdrop' not in r['thing']: out['props'].append([round(r['o'][0],3),round(r['o'][2],3),dy])
    json.dump(out,open(dest,'w'))


if __name__ == "__main__":
    main(*sys.argv[1:3])
