import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import sys,json,math,random,struct
sys.path.insert(0,HERE)
from town import *
R=ROOT+'game/assets/converted/rnl/'
hj=json.load(open(R+'height.json')); hb=np.frombuffer(open(R+'height.bin','rb').read(),dtype='<f4')
print(len(hb),hj['nx']*hj['ny'])
def H(x,z):
    i=int(round(x-hj['origin'][0])); j=int(round(-z-hj['origin'][1])); return float(hb[j*hj['nx']+i])
m=p['rnl_lamppost']['xf'][0]; print('h check',H(m[0][3],-m[1][3]),m[2][3])
T={'rnl_ogb_1_revamp':1.8,'rnl_ogb_2_revamp':1.6,'rnl_pink_b_revamp':1.6,'rnl_bridged_b_revamp':1.6,'rnl_balcony_b_revamp':1.8,'rnl_courtyard_b_revamp':1.7,'rnl_wide_b_revamp':1.7,'rnl_tower_b_revamp':1.5,
'rnl_sugarcube_corner':1.5,'rnl_spa':1.5,'rnl_rarityboutique':1.6,'rnl_schoolhouse':1.6,'rnl_goldenoaklibrary':1.55,'rnl_ponyville_burger_joint':1.4,'rnl_ponyville_general_hospital':1.5,'rnl_ponyville_townhall_revamped_sfm':1.15,'rnl_ponyville_trainstation':1.5,'rnl_vinyl_octavia_house':1.6,'snazzys_fluttershy_cottage':1.3,
'rnl_ponyville_kiosk_01':1.4,'rnl_ponyville_kiosk_02':1.4,'cloudsdale_hotdogstand':1.5,'rnl_sweetappleacres_carrot_farmhouse':1.4,'rnl_ponyville_windmill':1.4}
DOOR['rnl_sweetappleacres_carrot_farmhouse']=(0,.4); DOOR['rnl_ponyville_windmill']=(1,0)
FIX={}
idx={(i[0],i[1]):i for i in items}
def M(a): return a[5]
groups=[]; used=set()
for a in ([('rnl_courtyard_b_revamp',0),('rnl_bridged_b_revamp',1),('rnl_ponyville_b_bridge',1)],[('rnl_courtyard_b_revamp',1),('rnl_bridged_b_revamp',8),('rnl_ponyville_b_bridge',0)]):
    groups.append(a); used|=set(a)
for k,i,*_ in items:
    if (k,i) not in used and k in T: groups.append([(k,i)]); used.add((k,i))
fixed=[]
for k,i,x,z,e,m in items:
    if (k,i) in used or 'cloudom' in k or 'henhouse' in k: continue
    fixed.append((k+str(i),box(k,e,m,FIX.get(k,1),False,.5 if 'bridge' in k else .47)[0]))
for n_,a in (('pool',(-37,-2,-28.3,11.8)),('pool2',(39,-63.2,56,-57.2)),('green pool',(-116,-40,-56,30))):
    fixed.append((n_,[(a[0],a[1]),(a[2],a[1]),(a[2],a[3]),(a[0],a[3])]))
def scale_about(q,c,k,s): return (c[0]+(q[0]-c[0])*k+s[0],c[1]+(q[1]-c[1])*k+s[1])
G=[]
for g in groups:
    it=idx[g[0]]; 
    _,dp=box(it[0],it[4],it[5],1); base=[box(*[idx[a][n] for n in (0,4,5)],1,shrink=.43)[0] for a in g if 'b_bridge' not in a[0]]
    G.append(dict(g=g,door=dp,base=base,T=T[g[0][0]],h=it[5][2][3]))
RINGS=[((-52,44),25,150),((74,56),27,116),((64,-30),27,144),((20,-94),27,186)]
ringpts=[]; gates=[]
for c,r,b in RINGS:
    for a in range(0,360,3): ringpts.append((c[0]+r*math.sin(math.radians(a)),c[1]+r*math.cos(math.radians(a))))
pass
for (gx,gz),(cx,cz) in zip([(-73.1,30.9),(63.2,31.4),(42.9,-46.6),(-6.8,-92.2)],[r[0] for r in RINGS]):
    L=math.dist((gx,gz),(cx,cz))
    for o in (-7,-3.5,0,3.5,7): gates.append((gx+(gx-cx)/L*o,gz+(gz-cz)/L*o))
def inside(q,poly,mar=0):
    s=None
    for i in range(4):
        x1,y1=poly[i];x2,y2=poly[(i+1)%4];L=math.hypot(x2-x1,y2-y1)
        d=((x2-x1)*(q[1]-y1)-(y2-y1)*(q[0]-x1))/L
        if s is None: s=1 if ((x2-x1)*(poly[(i+2)%4][1]-y1)-(y2-y1)*(poly[(i+2)%4][0]-x1))>0 else -1
        if d*s<-mar: return False
    return True
def pen(a,b):
    best=1e9
    for P in (a,b):
        for i in range(4):
            x1,y1=P[i];x2,y2=P[(i+1)%4];L=math.hypot(x2-x1,y2-y1);nx,ny=(y2-y1)/L,(x1-x2)/L
            pa=[nx*x+ny*y for x,y in a];pb=[nx*x+ny*y for x,y in b]
            best=min(best,min(max(pa),max(pb))-max(min(pa),min(pb)))
    return best
def cells(poly):
    xs=[q[0] for q in poly];zs=[q[1] for q in poly]
    return {(x,z) for x in range(int(min(xs))-1,int(max(xs))+2) for z in range(int(min(zs))-1,int(max(zs))+2) if inside((x+.5,z+.5),poly)}
oldcells=[set().union(*[cells(b) for b in g['base']]) for g in G]
def polys(n,k,s): return [[scale_about(q,G[n]['door'],k,s) for q in b] for b in G[n]['base']]
GAP=.9
def own(n,k,s):
    P=polys(n,k,s); c=0
    ce=set().union(*[cells(b) for b in P]); new=ce-oldcells[n]
    c+=sum(6 if D.get('%d,%d'%q)=='w' else .13 if D.get('%d,%d'%q)=='p' else 0 for q in new)
    d=scale_about(G[n]['door'],G[n]['door'],k,s); h0=H(*d)
    hs=[H(*q) for b in P for q in b]; lo=min(hs)-h0; hi=max(hs)-h0
    c+=4*max(0,-lo-.35)+2*max(0,hi-1.0)
    for f,b in fixed:
        for q in P: c+=5*max(0,pen(q,b)+(GAP if 'bridge' not in f else 1.5))
    for q in P:
        pass
        c+=30*sum(inside(r,q,2.6) for r in gates)
    c+=(34 if any(w in G[n]['g'][0][0] for w in ('wide','courtyard','library','ogb_1','balcony')) else 16)*(G[n]['T']-k)+1.0*math.hypot(*s)
    return c
def pair(a,b): return sum(5*max(0,pen(x,y)+GAP) for x in a for y in b)
random.seed(4)
S=[(g['T'],(0,0)) for g in G]; PL=[polys(n,*S[n]) for n in range(len(G))]; O=[own(n,*S[n]) for n in range(len(G))]
near=[[b for b in range(len(G)) if b!=a and math.dist(G[a]['door'],G[b]['door'])<34] for a in range(len(G))]
N=int(sys.argv[1]) if len(sys.argv)>1 else 40000
for t in range(N):
    tem=2.0*(1-t/N)+.01; n=random.randrange(len(G)); k,s=S[n]
    big=random.random()<.2
    k2=min(G[n]['T'],max(1.25 if G[n]['T']>1.25 else 1,k+random.choice((-.1,-.05,0,0,.05,.1)))); w=2.5 if big else .7
    s2=(s[0]+random.gauss(0,w),s[1]+random.gauss(0,w))
    if math.hypot(*s2)>9: continue
    P2=polys(n,k2,s2); o2=own(n,k2,s2)
    d=o2-O[n]+sum(pair(P2,PL[b])-pair(PL[n],PL[b]) for b in near[n])
    if d<0 or random.random()<math.exp(-d/tem): S[n]=(k2,s2);PL[n]=P2;O[n]=o2
tot=0; out={}
for n,g in enumerate(G):
    pp=sum(pair(PL[n],PL[b]) for b in near[n]); tot+=O[n]+pp/2
    k,s=S[n]; d=(G[n]['door'][0]+s[0],G[n]['door'][1]+s[1]); hs=[H(*q)-H(*d) for b in PL[n] for q in b]
    print('%-34s k=%.2f/%.2f shift=%.1f own=%.1f pair=%.1f lo=%.1f hi=%.1f'%(g['g'][0][0][:28]+str(g['g'][0][1]),k,g['T'],math.hypot(*s),O[n],pp,min(hs),max(hs)))
json.dump([dict(g=G[n]['g'],door=G[n]['door'],k=round(S[n][0],2),s=[round(v,2) for v in S[n][1]]) for n in range(len(G))],open(HERE+'fit.json','w'))
print('TOTAL',tot)
P=Pic()
for n in range(len(G)):
    for b in G[n]['base']: P.poly(b,(90,90,90))
    for b in PL[n]: P.poly(b,(220,0,0),2)
    P.dot((G[n]['door'][0]+S[n][1][0],G[n]['door'][1]+S[n][1][1]),(230,0,230)); P.text(sum(q[0] for q in PL[n][0])/4,sum(q[1] for q in PL[n][0])/4,G[n]['g'][0][0].replace('rnl_','').replace('ponyville_','')[:7]+str(G[n]['g'][0][1]))
for f,b in fixed: P.poly(b,(0,0,0),2)
for r in ringpts: P.dot(r,(120,60,0),3)
for r in gates: P.dot(r,(0,120,0),12)
P.save(HERE+'fit.jpg')
