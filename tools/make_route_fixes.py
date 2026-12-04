## Makes data/route_fixes.json (ramps, stairs and closing walls on the walking route)
## from data/site.json. Run from the project folder:  python3 tools/make_route_fixes.py
## KEEP must match KEEP_ROOMS in scripts/world.gd.
import json,math
s=json.load(open('data/site.json'))
KEEP=['185761307','185761307-1','185761309','185761312','185761315','185761321','villa_link','north_corridor','west_link','185761305']
STAIRS={('185761305','185761309'),('185761305','185761315')}
R=0.8
B={b['id']:b for b in s['buildings']}
def inside(p,P):
    x,z=p;r=False
    for i in range(len(P)):
        a=P[i];b=P[i-1]
        if (a[1]>z)!=(b[1]>z) and x<(b[0]-a[0])*(z-a[1])/(b[1]-a[1])+a[0]: r=not r
    return r
def segd(p,a,b):
    dx,dz=b[0]-a[0],b[1]-a[1];L=dx*dx+dz*dz
    t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dz)/L)) if L else 0
    return math.dist(p,(a[0]+dx*t,a[1]+dz*t))
polys={k:[(p[0],p[2]) for p in B[k]['floor']] for k in KEEP}
fys={k:[p[1] for p in B[k]['floor']] for k in KEEP}
V=s['villa'];polys['villa']=[tuple(p[:2]) for p in V['poly']];fys['villa']=[V['ground']]*4
LIFT={k:(0.03 if k in B and B[k]['kind']=='corridor' else 0.045) for k in polys};LIFT['villa']=0.04
def tri_floor(k,p):
    P=polys[k];F=fys[k]
    if max(F)-min(F)<0.01: return F[0]
    # nearest-edge interpolation (ramps are long strips; good to a few cm)
    best=None
    for i in range(len(P)):
        a,b=P[i],P[(i+1)%len(P)];L=math.dist(a,b)
        if L<1e-6: continue
        t=max(0,min(1,((p[0]-a[0])*(b[0]-a[0])+(p[1]-a[1])*(b[1]-a[1]))/(L*L)))
        d=segd(p,a,b);y=F[i]+(F[(i+1)%len(P)]-F[i])*t
        if best is None or d<best[0]: best=(d,y)
    return best[1]
def vis(k,p): return tri_floor(k,p)+LIFT[k]
def ceil(k,p):
    if k=='villa': return V['ground']+3.3
    b=B[k];return (tri_floor(k,p)+b['h'] if b['ramp'] else b['roof_y'])+R
walls=[((w[0],w[1]),(w[2],w[3])) for w in s['walls']]+[((w[0],w[1]),(w[2],w[3])) for w in V['walls']]
def area(P): return sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in range(len(P)))
runs=[]
for rid,P in polys.items():
    A=area(P)
    for i in range(len(P)):
        a,b=P[i],P[(i+1)%len(P)];L=math.dist(a,b)
        if L<0.05: continue
        u=((b[0]-a[0])/L,(b[1]-a[1])/L);n=(u[1],-u[0]) if A>0 else (-u[1],u[0])
        N=max(1,int(L/0.05));cur=[];prev=None
        for k in range(N+1):
            p=(a[0]+(b[0]-a[0])*k/N,a[1]+(b[1]-a[1])*k/N);key=None
            if not any(segd(p,x,y)<0.2 for x,y in walls):
                for d in (0.1,0.3,0.6):
                    q=(p[0]+n[0]*d,p[1]+n[1]*d)
                    hit=[o for o,Q in polys.items() if o!=rid and inside(q,Q)]
                    if hit: key=hit[0];break
            if key!=prev and cur: runs.append((rid,prev,cur,n));cur=[]
            if key is not None: cur.append(p)
            prev=key
        if cur: runs.append((rid,prev,cur,n))
ramps=[];stairs=[];closures=[];report=[]
longest={}
for rid,nb,pts,n in runs:
    if len(pts)>=5: longest[(nb,rid)]=max(longest.get((nb,rid),0),math.dist(pts[0],pts[-1]))
for rid,nb,pts,n in runs:
    if len(pts)<5: continue
    p0,p1=pts[0],pts[-1];mid=((p0[0]+p1[0])/2,(p0[1]+p1[1])/2)
    q=(mid[0]+n[0]*0.3,mid[1]+n[1]*0.3)
    lo=vis(rid,mid);hi=vis(nb,q);dy=hi-lo
    if dy<=0.06: continue          # handled from the other side, or level
    inn=(-n[0],-n[1]);Lr=math.dist(p0,p1)
    report.append((rid,nb,round(dy,2),round(Lr,1)))
    if dy<=0.7:
        run=max(0.9,dy/math.tan(math.radians(24)))
        ya=hi;yb=lo
        quad=[(p0[0]-inn[0]*0.05,p0[1]-inn[1]*0.05,ya),(p1[0]-inn[0]*0.05,p1[1]-inn[1]*0.05,ya),(p1[0]+inn[0]*run,p1[1]+inn[1]*run,yb),(p0[0]+inn[0]*run,p0[1]+inn[1]*run,yb)]
        ramps.append({"room":rid,"quad":[list(map(lambda v:round(v,3),c)) for c in quad]})
        continue
    top=max(ceil(rid,mid),ceil(nb,q))
    if (nb,rid) in STAIRS and Lr>=2.2 and abs(Lr-longest[(nb,rid)])<1e-6:
        w=min(2.4,Lr-0.6);t0=0.5-w/2/Lr;t1=0.5+w/2/Lr
        sa=(p0[0]+(p1[0]-p0[0])*t0,p0[1]+(p1[1]-p0[1])*t0);sb=(p0[0]+(p1[0]-p0[0])*t1,p0[1]+(p1[1]-p0[1])*t1)
        run=dy/math.tan(math.radians(33))
        stairs.append({"room":rid,"a":[round(v,3) for v in sa],"b":[round(v,3) for v in sb],"dir":[round(v,4) for v in inn],"top":round(hi,3),"bottom":round(lo,3),"run":round(run,3)})
        for x,y in ((p0,sa),(sb,p1)):
            if math.dist(x,y)>0.05: closures.append([round(x[0],3),round(x[1],3),round(y[0],3),round(y[1],3),round(lo-0.2,3),round(top,3),round(inn[0],4),round(inn[1],4)])
    else:
        closures.append([round(p0[0],3),round(p0[1],3),round(p1[0],3),round(p1[1],3),round(lo-0.2,3),round(top,3),round(inn[0],4),round(inn[1],4)])
for r in report: print(r)
json.dump({"keep":KEEP,"ramps":ramps,"stairs":stairs,"closures":closures},open('data/route_fixes.json','w'),separators=(',',':'))
print(len(ramps),'ramps',len(stairs),'stairs',len(closures),'closures')
