import os; HERE=os.path.dirname(os.path.abspath(__file__))+'/'; ROOT=HERE+'../../'
import json,sys
R=ROOT+'game/'
W=R+'world/data/valley_dressing.json'
fix=json.load(open(sys.argv[1])); rows=json.load(open(W)); p=json.load(open(R+'assets/converted/rnl/placements.json'))
lift=json.load(open(ROOT+'tools/valley_lift.json')) if len(sys.argv)>2 else {'lift':{},'backdrop':{}}
drop=set(); nl=nr=0
for id,v in fix.items():
    kind,key,i=id.split('/')
    if kind=='dressing':
        r=rows[int(i)]; a=p[r[0]]['aabb']; h=(a[1][2]-a[0][2])*r[5]*1.35
        if 'tree' not in r[0] and v>0: continue
        if v>h*.8: drop.add(int(i))
        else: r[3]=round(r[3]+v,3); nl+=v<0; nr+=v>0
    elif kind=='placed':
        if v<0 or ('tree' in key and 'stump' not in key and 'log' not in key and v<4): lift['lift'].setdefault(key,{})[i]=round(lift['lift'].get(key,{}).get(i,0)+v,2)
    elif v<0: lift['backdrop'][i]=round(lift['backdrop'].get(i,0)+v,2)
    else: print('backdrop sunk',i,v)
rows=[r for n,r in enumerate(rows) if n not in drop]
raw=open(W).read()
open(W,'w').write('['+',\n'.join(json.dumps(r,separators=(',',':')) for r in rows)+']\n' if '\n' in raw[:400] else json.dumps(rows,separators=(',',':')))
json.dump(lift,open(ROOT+'tools/valley_lift.json','w'))
print('lowered',nl,'raised',nr,'dropped (wholly inside a hill)',len(drop),'left',len(rows)); print(lift)
