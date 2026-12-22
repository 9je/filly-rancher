import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import sys,json,math
d=json.load(open(ROOT+'game/world/data/valley_sizes.json')); p=json.load(open(ROOT+'game/assets/converted/rnl/placements.json'))
import gaps
out=[]
for w in sys.argv[1].split(','):
    k,b,a=(w.split(':')+['5','0'])[:3]; b=float(b);a=float(a)
    for i,m in enumerate(p[k]['xf']):
        if i in d['drop'].get(k,[]): continue
        r=d['rows'].get(k,{}).get(str(i)); x,z=(r[0],r[1]) if r else (m[0][3],-m[1][3])
        if gaps.cleared(x,z) or abs(x)>120 or abs(z)>115: continue
        yaw=math.radians(a); q=(x+math.sin(yaw)*b+math.cos(yaw)*1.2,z+math.cos(yaw)*b-math.sin(yaw)*1.2)
        out.append('%.1f,%.1f,%.0f'%(q[0],q[1],a)); break
    else: print('none',k,file=sys.stderr)
print(';'.join(out))
