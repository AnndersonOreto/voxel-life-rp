import json,struct,math,array,sys
def mul(a,b): return [[sum(a[i][k]*b[k][j] for k in range(4)) for j in range(4)] for i in range(4)]
def loc(n):
    if 'matrix' in n:
        m=n['matrix']; return [[m[c*4+r] for c in range(4)] for r in range(4)]
    t=n.get('translation',[0,0,0]); x,y,z,w=n.get('rotation',[0,0,0,1]); s=n.get('scale',[1,1,1])
    R=[[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]
    return [[R[i][j]*s[j] for j in range(3)]+[t[i]] for i in range(3)]+[[0,0,0,1]]
CT={5120:'b',5121:'B',5122:'h',5123:'H',5125:'I',5126:'f'}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
class G: pass
def load(p):
    b=open(p,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; g=G(); g.j=j=json.loads(b[20:20+n]); g.b=b[28+n:]
    def acc(i):
        a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; c=NC[a['type']]; f='<'+CT[a['componentType']]*c; z=struct.calcsize(f)
        st=v.get('byteStride',z); o=v.get('byteOffset',0)+a.get('byteOffset',0)
        r=[struct.unpack_from(f,g.b,o+k*st) for k in range(a['count'])]
        if a.get('normalized'):
            d={5120:127,5121:255,5122:32767,5123:65535}[a['componentType']]; r=[tuple(q/d for q in t) for t in r]
        return r
    g.acc=acc; g.prims=[]
    def walk(i,M,path):
        nd=j['nodes'][i]; M=mul(M,loc(nd)); path=path+[i]
        if 'mesh' in nd:
            for k,p in enumerate(j['meshes'][nd['mesh']]['primitives']):
                g.prims.append((i,k,p,M,path))
        for c in nd.get('children',[]): walk(c,M,path)
    I=[[float(r==c) for c in range(4)] for r in range(4)]
    for r in j['scenes'][0]['nodes']: walk(r,I,[])
    return g
def verts(g,p,M):
    return [tuple(M[r][0]*x+M[r][1]*y+M[r][2]*z+M[r][3] for r in range(3)) for x,y,z in g.acc(p['attributes']['POSITION'])]
def tris(g,p):
    f=[t[0] for t in g.acc(p['indices'])]; return [tuple(f[k:k+3]) for k in range(0,len(f),3)]
