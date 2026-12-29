# Vord Patroller: escolhe as pecas do modelo e a cor de cada uma. Numeros = nos do .glb.
import os
import sys; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from glb import *
S=sys.argv[1]; g=load(S+'/m.glb'); N=g.j['nodes']
PINT={0,8,44,47,84,91,144,96}
T={}
for i in PINT: T[i]='pintura'
T[30]='portas'; T[95]='teto'; T[53]='preto'
for i in (2,3,4,5,6,7,9,10,11,12,13,18,26,27,28,29,31,35,43,52,55,56,58,85,87,92,97,98,99,100,114,125,145,150,152,153): T[i]='preto'
for i in (1,14,17,46,83,86): T[i]='interior'
for i in (45,93,151): T[i]='vidro'
for i in (71,77,118,126,42): T[i]='lente'
for i in (24,25,32,57,59,64,75,115,119,124,15): T[i]='cromo'
for i in (61,63,117,127,54,116): T[i]='luz'
for i in (79,16): T[i]='lanterna'
pass
T[72]='pisca'
R={20:'sireneV',23:'sireneV',21:'sireneA',22:'sireneA'}
out=[]
for i,k,p,M,path in g.prims:
    m=p['material']; t=T.get(i) if path[-2]!=313 else R.get(m)
    if i==132: t='roda_aro' if k==0 else 'roda_preto'
    if i==136: t='roda_pneu'
    if m in(18,24) or not t: continue
    v=verts(g,p,M); f=tris(g,p)
    det=M[0][0]*(M[1][1]*M[2][2]-M[1][2]*M[2][1])-M[0][1]*(M[1][0]*M[2][2]-M[1][2]*M[2][0])+M[0][2]*(M[1][0]*M[2][1]-M[1][1]*M[2][0])
    # frente em -Z: gira 180 graus em Y
    v=[(-x,y,-z) for x,y,z in v]
    if det<0: f=[(a,c,b) for a,b,c in f]
    out.append((t,i,v,f))
# disco escuro atras do aro, no lugar do freio
import math
c=[(-0.70,0.35,-1.3915)]+[(-0.70,0.35+0.235*math.sin(2*math.pi*k/16),-1.3915+0.235*math.cos(2*math.pi*k/16)) for k in range(16)]
f=[(0,1+k,1+(k+1)%16) for k in range(16)]
a,b,d=(c[i] for i in f[0]); nx=(b[1]-a[1])*(d[2]-a[2])-(b[2]-a[2])*(d[1]-a[1])
if nx>0: f=[(x,z,y) for x,y,z in f]
out.append(('roda_preto',999,c,f))
# pneu liso, redondo, no lugar do original com sulcos
out=[o for o in out if o[0]!='roda_pneu']
perfil=[(.103,.235),(.112,.29),(.105,.33),(.085,.35),(-.085,.35),(-.105,.33),(-.112,.29),(-.103,.235)]; NS=30
v=[(-.753+x,.35+r*math.sin(2*math.pi*k/NS),-1.3915+r*math.cos(2*math.pi*k/NS)) for k in range(NS) for x,r in perfil]
m=len(perfil); f=[]
for k in range(NS):
    for i in range(m-1):
        a,b=k*m+i,k*m+i+1; c,d=((k+1)%NS)*m+i,((k+1)%NS)*m+i+1
        f+=[(a,b,c),(b,d,c)]
def nrm(v,t):
    a,b,c=(v[i] for i in t); u=[b[i]-a[i] for i in range(3)]; w=[c[i]-a[i] for i in range(3)]
    n=(u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]); l=math.sqrt(sum(q*q for q in n)) or 1; return [q/l for q in n]
t=f[3*2]; n=nrm(v,t); ce=[sum(v[i][q] for i in t)/3 for q in range(3)]
if n[1]*(ce[1]-.35)+n[2]*(ce[2]+1.3915)<0: f=[(a,c,b) for a,b,c in f]
out.append(('roda_pneu',998,v,f))
# a fresta entre as portas fica escura
novo=[]
for t,i,v,f in out:
    if t!='portas': novo.append((t,i,v,f)); continue
    zs=lambda q:all(abs(v[k][2]-.17)<.05 for k in q) and abs(nrm(v,q)[2])>.6
    novo+=[(t,i,v,[q for q in f if not zs(q)]),('preto',997,v,[q for q in f if zs(q)])]
    print('fresta',len(novo[-1][3]))
out=novo
with open(S+'/in.txt','w') as h:
    for t,i,v,f in out:
        h.write('g %s %d %d %d\n'%(t,i,len(v),len(f)))
        h.write('\n'.join('%.5f %.5f %.5f'%q for q in v)+'\n'); h.write('\n'.join('%d %d %d'%q for q in f)+'\n')
c={}
for t,i,v,f in out: c[t]=c.get(t,0)+len(f)
print(c,sum(c.values()))
