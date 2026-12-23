import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import json,math,sys
p=json.load(open(ROOT+'game/assets/converted/rnl/placements.json'))
B=['_b_revamp','ogb_','burger','spa','sugarcube','library','schoolhouse','farmhouse','hospital','boutique','townhall','trainstation','octavia','kiosk','hotdog','friagram','windmill','barn','cottage','henhouse','castle','cloudominium','ponyville_bridge','b_bridge','minibridge','fountain','shed','catapult']
cl=[(-116,-40,60,70),(0,50,56,56)]
def cleared(x,z): return any(a<=x<a+c and b<=z<b+d for a,b,c,d in cl)
def corners(e,m,s=1):
    lo,hi=e['aabb']; r=[]
    for X in (lo[0],hi[0]):
        for Y in (lo[1],hi[1]):
            z=lo[2]
            r.append((s*(m[0][0]*X+m[0][1]*Y+m[0][2]*z)+m[0][3], -(s*(m[1][0]*X+m[1][1]*Y+m[1][2]*z)+m[1][3])))
    return [r[0],r[1],r[3],r[2]]
items=[]
for k,e in p.items():
    if any(b in k for b in B) and 'sign' not in k:
        for i,m in enumerate(e['xf']):
            x,z=m[0][3],-m[1][3]
            if cleared(x,z) or abs(x)>140 or abs(z)>140: continue
            items.append((k,i,x,z,e,m))
def sat(a,b):
    for P in (a,b):
        for i in range(4):
            x1,y1=P[i];x2,y2=P[(i+1)%4];nx,ny=y2-y1,x1-x2
            pa=[nx*x+ny*y for x,y in a];pb=[nx*x+ny*y for x,y in b]
            if max(pa)<=min(pb) or max(pb)<=min(pa): return False
    return True
if __name__=='__main__':
    for s in (1,1.2,1.4,1.6,1.8,2.0):
        q=[corners(i[4],i[5],s) for i in items]
        n=[(items[a][0][:26]+str(items[a][1]),items[b][0][:26]+str(items[b][1])) for a in range(len(q)) for b in range(a) if sat(q[a],q[b])]
        print(s,len(items),len(n), n if s<1.5 else '')
