import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import sys; N0=sys.argv[:]; sys.argv=['x','0']
sys_=__import__('sys'); sys_.path.insert(0,HERE); exec(open(HERE+'fit.py').read().split("random.seed(4)")[0])
W=ROOT+'game/world/data/valley_sizes.json'
F=json.load(open(HERE+'fit.json'))
rows={}; drop={}; houses=[]
def setrow(k,i,x,z,y,s): rows.setdefault(k,{})[str(i)]=[round(x,3),round(z,3),round(y,3),round(s,3)]
class House: pass
HS=[]
for f in F:
    d=f['door']; k=f['k']; s=f['s']; nd=(d[0]+s[0],d[1]+s[1]); g0=[tuple(a) for a in f['g']]
    n=[tuple(a) for g in G for a in [g['g'][0]]].index(g0[0])
    P2=polys(n,k,s); full=[box(*[idx[a][q] for q in (0,4,5)],1,shrink=.5)[0] for a in G[n]['g'] if 'b_bridge' not in a[0]]
    lo=min(H(*q)-H(*nd) for b in P2 for q in b)
    y0=idx[g0[0]][5][2][3]; dy=H(*nd)-H(*d)+min(0,max(lo,-.45))
    h=House(); h.d=d;h.k=k;h.nd=nd;h.full=full;h.new=P2;h.y0=y0;h.dy=dy;h.name=g0[0][0]
    HS.append(h)
    for a in g0:
        m=idx[a][5]; setrow(a[0],a[1],nd[0]+k*(m[0][3]-d[0]),nd[1]+k*(-m[1][3]-d[1]),y0+dy+k*(m[2][3]-y0),k)
    houses+=[[[round(v,2) for v in q] for q in b] for b in P2]
solid=[b for h in HS for b in h.new]+[b for f,b in fixed]
# a pony's room before every front door
for h in HS:
    k0=h.name; i0=[f for f in F if f['g'][0][0]==k0 and tuple(f['door'])==tuple(h.d)][0]['g'][0][1]; m=p[k0]['xf'][i0]; side,off=DOOR.get(k0,(0,0))
    v={0:(0,-1),2:(0,1),1:(1,0),3:(-1,0)}[side]; L=math.hypot(m[0][0],m[1][0]); o=((m[0][0]*v[0]+m[0][1]*v[1])/L,-(m[1][0]*v[0]+m[1][1]*v[1])/L); t=(-o[1],o[0])
    for dd in ([0,2.88] if 'wide' in k0 else [0]):
        c=(h.nd[0]+t[0]*dd*h.k*(1 if k0 else 1),h.nd[1]+t[1]*dd*h.k)
        solid.append([(c[0]+t[0]*a+o[0]*b,c[1]+t[1]*a+o[1]*b) for a,b in ((-.9,0),(.9,0),(.9,2.6),(-.9,2.6))])
def sd(q,poly):
    best=(1e9,None); s=1 if ((poly[1][0]-poly[0][0])*(poly[2][1]-poly[0][1])-(poly[1][1]-poly[0][1])*(poly[2][0]-poly[0][0]))>0 else -1
    for i in range(4):
        x1,y1=poly[i];x2,y2=poly[(i+1)%4];L=math.hypot(x2-x1,y2-y1)
        d=((x2-x1)*(q[1]-y1)-(y2-y1)*(q[0]-x1))/L*s
        if d<best[0]: best=(d,((y2-y1)/L*s,-(x2-x1)/L*s))
    return best   # depth inside (+) and outward normal
def push(q,r,mx):
    o=q
    for _ in range(12):
        hit=False
        for b in solid:
            d,nm=sd(q,b)
            if d>-r+1e-3: q=(q[0]+nm[0]*(d+r),q[1]+nm[1]*(d+r)); hit=True
        if not hit: break
    if hit or math.dist(o,q)>mx or D.get('%d,%d'%(math.floor(q[0]),math.floor(q[1])))=='w' and D.get('%d,%d'%(math.floor(o[0]),math.floor(o[1])))!='w': return None
    return q
# own size factor, clearance radius (after growth), farthest push
SOFT=('bush','flower','pebbles','hay_pile_small','boulder','rosecluster','plant')
GROW={'cloudsdale_hotdogstand':1.4,'rnl_lamppost':2.2,'lyrasbench':1.7,'rnl_sweetapple_applebucket':2.0,'rnl_sweetapple_well':1.9,'rnl_appleacres_wagon':2.0,'rnl_wirearch_v2':1.4,
 'rnl_ponyville_banner_green':1.7,'rnl_ponyville_banner_blue':1.7,'rnl_ponyville_banner_pink':1.7,'rnl_ponyville_banner_single_red':1.7,'rnl_ponyville_banner_single_blue':1.7,
 'School_Sign':2.0,'rnl_ponyville_general_hospital_sign':1.7,'partycannon_large':1.5,'rnl_ponyville_airballoon':2.0,'rnl_plantpot':1.3,'rnl_plantpot2':1.3,'ss_cloudsdale_pinkie_soda_case':2.0,'raritycouch':1.4,'rnl_henhouse':1.25}
CL=[('rnl_pool_table',['rnl_pool_table_chair'],1.55,1.8),('picnictable',['applejuice','applejackdaniels'],2.4,1.2),('teatherpoll',['teatherball'],1.25,1.5)]
BIG=set(k for k,_ in used)|{'rnl_castle_of_friendship_exterior','rnl_cloudominium_revamp','rnl_ponyville_catapult','parkinglot_canterlot_hill_farm','rnl_appleacres_outer_fence_L','rnl_appleacres_barn_revamped'}
BIG|={k for k in p if 'bridge' in k or 'tent' in k or 'dock' in k or 'boat' in k}
done=set(); log={}
def note(w,k): log[(w,k)]=log.get((w,k),0)+1
def world(m): return (m[0][3],-m[1][3],m[2][3])
def rad(k,s):
    a=p[k]['aabb']; return max(a[1][0]-a[0][0],a[1][1]-a[0][1])*.005*s
def dropit(k,i): drop.setdefault(k,[]).append(i); note('drop',k)
def live(x,z): return not cleared(x,z) and abs(x)<140 and abs(z)<140
# tables with what stands round or on them, bales in their stacks
clusters=[]
for par,kids,s,reach in CL:
    cs=[[(par,i),world(m),[]] for i,m in enumerate(p[par]['xf']) if live(m[0][3],-m[1][3])]
    for c in kids:
        for i,m in enumerate(p[c]['xf']):
            w=world(m); 
            if not cs: continue
            b=min(cs,key=lambda q:math.dist(q[1],w))
            if math.dist(b[1],w)<reach: b[2].append((c,i))
    clusters+=[(c,s,rad(par,s)+(.45 if 'pool' in par else 0)) for c in cs]
bales=[(i,world(m)) for i,m in enumerate(p['rnl_haybale']['xf']) if live(m[0][3],-m[1][3])]
left=dict(bales)
while left:
    i,w=left.popitem(); grp=[(i,w)]; 
    for a in grp:
        for j,v in list(left.items()):
            if math.dist(a[1],v)<1.25: grp.append((j,v)); del left[j]
    c=[sum(g[1][0] for g in grp)/len(grp),sum(g[1][1] for g in grp)/len(grp),min(g[1][2] for g in grp)]
    clusters.append((['',c,[('rnl_haybale',g[0]) for g in grp]],1.55,.4+1.55*max(math.dist(g[1][:2],c[:2]) for g in grp)))
kept=[]
for (par,c,kids),s,r in clusters:
    mem=([par] if par else [])+kids
    for a in mem: done.add(a)
    c0=c[:2]
    # moves with the house it stood against
    q=push(tuple(c0),r*.9,7)
    if q and any(math.dist(q,o)<(r+ro)*.88 for o,ro in kept) and par: q=None
    if q is None:
        for a in mem: dropit(*a)
        continue
    kept.append((q,r)); note('cluster',par[0] if par else 'bales')
    dy=H(*q)-H(*c0)
    for a in mem:
        w=world(p[a[0]]['xf'][a[1]]); setrow(a[0],a[1],q[0]+s*(w[0]-c0[0]),q[1]+s*(w[1]-c0[1]),c[2]+dy+s*(w[2]-c[2]),s)
trees={}
for k in p:
    kl=k.lower()
    if 'tree' in kl and 'stump' not in kl and 'log' not in kl:
        h=(p[k]['aabb'][1][2]-p[k]['aabb'][0][2])/100
        if 'appleacres' in kl: trees[k]=1.3
        elif h<3.6 and 'everfree' not in kl and 'zap' not in kl: trees[k]=1.35
lamps=[]
for k,e in p.items():
    if k in BIG: continue
    s=GROW.get(k,1.0); tree=k in trees or ('tree' in k.lower() and 'stump' not in k)
    for i,m in enumerate(e['xf']):
        x,z,y=world(m)
        if (k,i) in done or not live(x,z): continue
        if 'fountain' in k: continue
        q=(x,z); y2=y; ss=s
        h=next((h for h in HS if any(sd(q,b)[0]>-.35 for b in h.full)),None)
        if h and not tree and k!='rnl_lamppost':
            up=y-H(x,z)
            q=(h.nd[0]+h.k*(x-h.d[0]),h.nd[1]+h.k*(z-h.d[1]))
            if up>.45: setrow(k,i,q[0],q[1],h.y0+h.dy+h.k*(y-h.y0),h.k); note('rides',k); continue
            y2=y+H(*q)-H(x,z); note('with house',k)
        soft=any(w in k for w in SOFT)
        r=.15 if soft else 1.7*(1.35 if k in trees else 1) if tree else min(rad(k,s),1.2)*.9
        q2=push(q,r,3.5 if tree else 7)
        if q2 is None: dropit(k,i); continue
        if k=='rnl_lamppost':
            if any(math.dist(q2,o)<3 for o in lamps): dropit(k,i); continue
            lamps.append(q2)
        if q2!=(x,z) or ss!=1:
            y2=y+H(*q2)-H(x,z); note('moved' if q2!=(x,z) else 'grown',k); setrow(k,i,q2[0],q2[1],y2,ss)
for f,b in log.items(): print(f,b)
# --- strays: a crate alone on the grass, hay in the middle of the plaza ---
def now(k,i):
    r=rows.get(k,{}).get(str(i)); return (r[0],r[1]) if r else world(p[k]['xf'][i])[:2]
def alive(k): return [i for i in range(len(p[k]['xf'])) if i not in drop.get(k,[]) and live(*world(p[k]['xf'][i])[:2])]
def wall(q): return min(-sd(q,b)[0] for h in HS for b in h.new)
def gone(k,i,why):
    drop.setdefault(k,[]).append(i); rows.get(k,{}).pop(str(i),None); note('stray: '+why,k)
CR=[k for k in p if 'crate' in k or 'barrel' in k]
spots={(k,i):now(k,i) for k in CR for i in alive(k)}
for (k,i),q in spots.items():
    mates=sum(math.dist(q,o)<2.2 for a,o in spots.items() if a!=(k,i))
    if mates<1 or (mates<2 and wall(q)>2.0): gone(k,i,'alone')
HAY=[k for k in p if 'haypile' in k or 'hay_pile' in k or 'haybale' in k]
farm=[now(k,i) for k in p if 'windmill' in k or 'farm' in k or 'barn' in k for i in range(len(p[k]['xf']))]
for k in HAY:
    for i in alive(k):
        q=now(k,i)
        if -44<q[0]<62 and -66<q[1]<30 and min(math.dist(q,f) for f in farm)>9: gone(k,i,'hay in town')
for k in ('raritycouch','ss_cloudsdale_pinkie_soda_case','rnl_treestump'):
    for i in (alive(k) if k in p else []):
        q=now(k,i)
        if 'stump' not in k or D.get('%d,%d'%(math.floor(q[0]),math.floor(q[1])))=='p': gone(k,i,'out of place')
tt=[now(k,i) for k in trees for i in range(len(p[k]['xf']))]
for i in alive('rnl_sweetapple_applebucket'):
    if min(math.dist(now('rnl_sweetapple_applebucket',i),t) for t in tt)>4.5: gone('rnl_sweetapple_applebucket',i,'no tree')
tb=[now('picnictable',i) for i in alive('picnictable')]
for k in ('applejuice','applejackdaniels'):
    for i in alive(k):
        if min([math.dist(now(k,i),t) for t in tb]+[99])>1.6: gone(k,i,'no table')
for k in p:
    if 'boulder' in k or 'bigtree' in k and ('log' in k or 'stump' in k):
        for i in alive(k):
            q=now(k,i)
            if -44<q[0]<62 and -66<q[1]<40 and all(D.get('%d,%d'%(math.floor(q[0])+a,math.floor(q[1])+b))=='p' for a in(-1,0,1) for b in (-1,0,1)): gone(k,i,'rock in the street')
for (a,k),n in sorted(log.items()):
    if a.startswith('stray'): print(a,k,n)
# --- the little town of the old skybox, north: the same houses, the same size as the town's ---
back={}; bh=[]
for l in open(HERE+'back.txt'):
    if l.startswith('BACK Backdrop') and '_b_revamp' in l or l.startswith('BACK Backdrop') and 'ogb_' in l:
        import re
        nm=l.split()[2]; at=[float(v) for v in re.search(r'at=\((.*?)\)',l)[1].split(',')]; sz=[float(v) for v in re.search(r'size=\((.*?)\)',l)[1].split(',')]
        if at[0]<200: bh.append((nm,at,sz))
put=[]
def sq(at,sz,k): return [(at[0]+a*sz[0]*.42*k,at[2]+b*sz[2]*.42*k) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1))]
for nm,at,sz in sorted(bh,key=lambda b:-math.dist((b[1][0],b[1][2]),(20,-94))):
    zone=min(math.dist((at[0],at[2]),z) for z in ((-30,-96),(84,-86)))<15  # the ponies' pastures stay open
    for k in (() if zone else (1.6,1.5,1.4,1.3)):
        b=sq(at,sz,k)
        if all(pen(b,o)<-.8 for o in put+[c for h in HS for c in h.new]): put.append(b); back[nm]=k; houses.append([[round(v,2) for v in q] for q in b]); break
    else: back[nm]=0
print('backdrop houses',back)
L=dict(backdrop_houses=back); L.update(json.load(open(ROOT+'tools/valley_lift.json')))
json.dump(dict(rows=rows,drop=drop,trees=trees,houses=houses,**L),open(W,'w'),separators=(',',':'))
print('rows',sum(map(len,rows.values())),'drop',sum(map(len,drop.values())),trees)
