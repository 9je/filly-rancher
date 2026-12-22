import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import sys; A=sys.argv[1:]; sys.argv=['x','0']
__import__('sys').path.insert(0,HERE); exec(open(HERE+'props.py').read().split("rows={}")[0].split("W='")[0])
F=json.load(open(HERE+'fit.json'))
DOOR['rnl_ponyville_tent_friagram_red']=(1,0)
out=[]
want=A[0].split(',')
back=float(A[1]) if len(A)>1 else 3.4
for w in want:
    k,_,i=w.partition(':'); i=int(i or 0)
    f=next((f for f in F if [k,i] in f['g']),None)
    m=p[k]['xf'][i]; side,off=DOOR.get(k,(0,0))
    if f: d=(f['door'][0]+f['s'][0],f['door'][1]+f['s'][1])
    else: d=box(k,p[k],m,1)[1]
    v={0:(0,-1),2:(0,1),1:(1,0),3:(-1,0)}[side]  # blender local outward
    L=math.hypot(m[0][0],m[1][0]); o=((m[0][0]*v[0]+m[0][1]*v[1])/L,-(m[1][0]*v[0]+m[1][1]*v[1])/L)
    q=(d[0]+o[0]*back-o[1]*1.3,d[1]+o[1]*back+o[0]*1.3)
    yaw=math.degrees(math.atan2(o[0],o[1]))
    out.append('%.1f,%.1f,%.0f'%(q[0],q[1],yaw%360))
print(';'.join(out))
