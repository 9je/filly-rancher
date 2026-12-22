import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import json,math,sys
sys.path.insert(0,HERE)
from gaps import *
import numpy as np, subprocess
import gzip; _g=json.load(gzip.open(HERE+'ground.json.gz','rt')); D={'%d,%d'%(_g['x0']+i,_g['z0']+j):c for j,r in enumerate(_g['rows']) for i,c in enumerate(r) if c!=' '}
cmap={'w':(0.4,0.6,1),'p':(0.93,0.87,0.7),'g':(0.7,0.88,0.5)}
x0,x1,z0,z1=-85,115,-72,72
img=np.ones((z1-z0,x1-x0,3))*0.5
for z in range(z0,z1):
    for x in range(x0,x1):
        c=D.get(f'{x},{z}'); 
        if c in cmap: img[z-z0,x-x0]=cmap[c]
print(set(D.values()))
# door side per model: (side, offset along screen-right in m) sides: 0:+z 1:+x 2:-z 3:-x  (Godot local)
DOOR={'rnl_ogb_1_revamp':(2,-.70),'rnl_ogb_2_revamp':(0,2.38),'rnl_pink_b_revamp':(0,-.14),'rnl_bridged_b_revamp':(2,-1.10),'rnl_balcony_b_revamp':(0,.82),'rnl_courtyard_b_revamp':(2,0),'rnl_wide_b_revamp':(0,-1.44),'rnl_tower_b_revamp':(0,0),
'rnl_sugarcube_corner':(0,.1),'rnl_spa':(0,-.05),'rnl_rarityboutique':(2,0),'rnl_schoolhouse':(0,0),'rnl_goldenoaklibrary':(0,.7),'rnl_ponyville_burger_joint':(2,0),'rnl_ponyville_general_hospital':(0,0),'rnl_ponyville_townhall_revamped_sfm':(0,0),'rnl_ponyville_trainstation':(2,-.9),'rnl_vinyl_octavia_house':(3,0),'snazzys_fluttershy_cottage':(2,0)}
def box(k,e,m,s,anchor=True,shrink=0.44):
    """corners in world of the wall box scaled s about the door's foot"""
    lo,hi=e['aabb']; # blender local, y=-gz
    cx,cy=(lo[0]+hi[0])/2,(lo[1]+hi[1])/2; hx,hy=(hi[0]-lo[0])*shrink,(hi[1]-lo[1])*shrink
    ax,ay=cx,cy
    if anchor and k in DOOR:
        side,off=DOOR[k]; off*=100
        ax,ay={0:(cx+off,cy-hy),2:(cx-off,cy+hy),1:(cx+hx,cy+off),3:(cx-hx,cy-off)}[side]
    r=[]
    for X_,Y_ in ((cx-hx,cy-hy),(cx+hx,cy-hy),(cx+hx,cy+hy),(cx-hx,cy+hy)):
        X2,Y2=ax+(X_-ax)*s,ay+(Y_-ay)*s
        r.append((m[0][0]*X2+m[0][1]*Y2+m[0][3],-(m[1][0]*X2+m[1][1]*Y2+m[1][3])))
    dp=(m[0][0]*ax+m[0][1]*ay+m[0][3],-(m[1][0]*ax+m[1][1]*ay+m[1][3]))
    return r,dp

PX=10
class Pic:
    def __init__(s):
        s.a=(np.kron(img,np.ones((PX,PX,1)))*255).astype(np.uint8); s.t=[]
    def line(s,a,b,c,w=1):
        n=int(max(abs(a[0]-b[0]),abs(a[1]-b[1]))*PX)+2
        for t in np.linspace(0,1,n):
            x=int((a[0]+(b[0]-a[0])*t-x0)*PX); z=int((a[1]+(b[1]-a[1])*t-z0)*PX)
            if 0<=x<s.a.shape[1]-w and 0<=z<s.a.shape[0]-w and x>=0: s.a[max(z,0):z+w,max(x,0):x+w]=c
    def poly(s,r,c,w=1):
        for i in range(4): s.line(r[i],r[(i+1)%4],c,w)
    def dot(s,q,c,w=6): s.line((q[0]-w/2/PX,q[1]),(q[0]+w/2/PX,q[1]),c,w)
    def text(s,x,z,t): s.t.append((int((x-x0)*PX),int((z-z0)*PX),t))
    def save(s,f):
        h,w,_=s.a.shape
        vf=','.join("drawtext=text='%s':fontsize=15:fontcolor=black:x=%d-tw/2:y=%d"%(t,x,y) for x,y,t in s.t)
        subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{w}x{h}','-i','-','-vf',vf,'-frames:v','1','-q:v','3',f],input=s.a.tobytes(),check=True)
if __name__=='__main__':
    P=Pic()
    for k,i,x,z,e,m in items:
        r,dp=box(k,e,m,1); P.poly(r,(0,0,0),2)
        if k in DOOR:
            r2,_=box(k,e,m,1.7); P.poly(r2,(230,0,0)); P.dot(dp,(230,0,230))
        P.text(sum(q[0] for q in r)/4,sum(q[1] for q in r)/4,k.replace('rnl_','').replace('ponyville_','')[:7]+str(i))
    for m in p['rnl_lamppost']['xf']: P.dot((m[0][3],-m[1][3]),(120,60,0),5)
    P.save('town.jpg')
