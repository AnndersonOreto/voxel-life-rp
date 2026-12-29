# Junta a malha reduzida (T/out.txt) num .glb para o importador 3D do Studio: uma malha por cor,
# com o nome da tinta. Uso: python -I exportar.py T saida.glb
import sys,struct,json,math
T,SAIDA=sys.argv[1:3]; h=open(T+'/out.txt').read().split('\n'); i=0
bin_=b''; views=[]; acc=[]; meshes=[]; nodes=[]; mats=[]
def bloco(dados,alvo):
    global bin_
    while len(bin_)%4: bin_+=b'\0'
    views.append({'buffer':0,'byteOffset':len(bin_),'byteLength':len(dados),'target':alvo}); bin_+=dados
    return len(views)-1
while i<len(h) and h[i]:
    _,t,_,n,m=h[i].split(); n=int(n); m=int(m)
    v=[tuple(map(float,l.split())) for l in h[i+1:i+1+n]]; f=[tuple(map(int,l.split())) for l in h[i+1+n:i+1+n+m]]; i+=1+n+m
    ns=[[0,0,0] for _ in v]
    for a,b,c in f:
        u=[v[b][k]-v[a][k] for k in range(3)]; w=[v[c][k]-v[a][k] for k in range(3)]
        x=(u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0])
        for q in (a,b,c):
            for k in range(3): ns[q][k]+=x[k]
    for k,x in enumerate(ns):
        l=math.sqrt(sum(q*q for q in x)); ns[k]=[q/l for q in x] if l>1e-12 else [0,1,0]
    p=bloco(b''.join(struct.pack('<3f',*x) for x in v),34962); q=bloco(b''.join(struct.pack('<3f',*x) for x in ns),34962)
    r=bloco(b''.join(struct.pack('<3H',*x) for x in f),34963); k=len(acc)
    acc+=[{'bufferView':p,'componentType':5126,'count':n,'type':'VEC3','min':[min(x[a] for x in v) for a in range(3)],'max':[max(x[a] for x in v) for a in range(3)]},
          {'bufferView':q,'componentType':5126,'count':n,'type':'VEC3'},{'bufferView':r,'componentType':5123,'count':m*3,'type':'SCALAR'}]
    mats.append({'name':t,'pbrMetallicRoughness':{'baseColorFactor':[.5,.5,.5,1],'metallicFactor':0,'roughnessFactor':.6}})
    meshes.append({'name':t,'primitives':[{'attributes':{'POSITION':k,'NORMAL':k+1},'indices':k+2,'material':len(mats)-1}]})
    nodes.append({'name':t,'mesh':len(meshes)-1})
    a=acc[k]; print(t,m,[round((a['min'][j]+a['max'][j])/2,4) for j in range(3)],[round(a['max'][j]-a['min'][j],4) for j in range(3)])
while len(bin_)%4: bin_+=b'\0'
g={'asset':{'version':'2.0','generator':'voxel-life-rp'},'scene':0,'scenes':[{'nodes':list(range(len(nodes)))}],'nodes':nodes,'meshes':meshes,'materials':mats,'accessors':acc,'bufferViews':views,'buffers':[{'byteLength':len(bin_)}]}
j=json.dumps(g,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(SAIDA,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(bin_))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(bin_),b'BIN\0')+bin_)
