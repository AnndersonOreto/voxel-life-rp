import sys,struct,base64
S,D,NOME=sys.argv[1:4]; P=[]; h=open(S+'/out.txt').read().split('\n'); i=0
while i<len(h) and h[i]:
    _,t,_,n,m=h[i].split(); n=int(n); m=int(m)
    v=[float(x) for l in h[i+1:i+1+n] for x in l.split()]; f=[int(x) for l in h[i+1+n:i+1+n+m] for x in l.split()]; i+=1+n+m
    P.append((t,n,m,base64.b64encode(struct.pack('<%dh'%len(v),*[round(x*10000) for x in v])).decode(),base64.b64encode(struct.pack('<%dH'%len(f),*f)).decode()))
P.sort(key=lambda p:-len(p[3])-len(p[4])); F=[[0,[]],[0,[]]]
for p in P:
    a=min(F,key=lambda x:x[0]); a[0]+=len(p[3])+len(p[4]); a[1].append(p)
for k,(z,ps) in enumerate(F):
    with open(D+'/%s%d.luau'%(NOME,k+1),'w',encoding='utf-8',newline='\n') as o:
        o.write('-- Gerado: malha reduzida do modelo de terceiros. Fora do git até a licença ser conferida.\nreturn {\n')
        for t,n,m,a,b in ps: o.write('\t{ nome = "%s", v = "%s", f = "%s" },\n'%(t,a,b))
        o.write('}\n')
    print(k,z)
