# Põe a cabeça nova (pele, olhos, córnea e fios, tirados do modelo do Blender) num GLB do Lio que já tem esqueleto e animações.
# Uso: python rosto_jogo.py <base.glb> <saida.glb>      Só precisa do numpy; serve o Python que vem com o Blender:
#      blender --background --python rosto_jogo.py -- <base.glb> <saida.glb>
# Tira do corpo os triângulos presos à cabeça antiga, troca LioOlho e LioPelo e cria LioCabeca, LioCornea, LioAmarra, LioCilios e LioPeloPerto.
# LioCabeca e LioCilios levam duas formas (piscar_meio e piscar), feitas por fontes/piscar_jogo.py.
import sys,os,json,struct,numpy as np
AQUI=os.path.dirname(os.path.abspath(__file__)); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); Y=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
def fios(arq):
    """Fitas a partir dos fios guardados (fios.npz): UV = (lado, raiz → ponta); UV2 = (largura/2 mm, (tipo + cheio)/4); cor = (melanina, cor da mecha, exposição, normal)."""
    pecas={}
    F=np.load(arq); G={k:[] for k in('p','n','t','uv','uv2','cor','i')}; b0=0; rg=np.random.default_rng(3)
    for g in sorted(k[:-2] for k in F.files if k.endswith('_p')):
        gi=[g.startswith(x) for x in('Cabelo','Barba','Sobrancelha','Cilios')].index(True)
        p=F[g+'_p']/65535.*F['esc']+F['mn']; w=F[g+'_w']/65535.*.002; m=F[g+'_m']/255.; ao=F[g+'_ao']; nn=nor(F[g+'_n']/127.); b=F[g+'_b']; N,A=m.shape
        dr=nor(np.concatenate([p[:,1:2]-p[:,:1],p[:,2:]-p[:,:-2],p[:,-1:]-p[:,-2:-1]],1)); nn=nor(nn-dr*(nn*dr).sum(-1,keepdims=True)); sd=np.cross(dr,nn); r=F[g+'_c']/255.
        pos=np.stack([p-sd*w[...,None]*.5,p+sd*w[...,None]*.5],2); G['p'].append(Y(pos).reshape(-1,3)); G['n'].append(np.repeat(Y(nn)[:,:,None],2,2).reshape(-1,3)); G['t'].append(np.c_[np.repeat(Y(sd)[:,:,None],2,2).reshape(-1,3),np.ones(N*A*2)].astype(np.float32))
        t=np.linspace(0,1,A)[None,:,None].repeat(N,0).repeat(2,2); s=np.zeros_like(t); s[...,1]=1; G['uv'].append(np.c_[s.ravel(),t.ravel()]); G['uv2'].append(np.c_[np.repeat(w[...,None]/.002,2,2).ravel(),(gi+np.repeat(F[g+'_k'][...,None]/255.,2,2).ravel()*.96+.02)/4])
        G['cor'].append(np.c_[np.repeat(m[...,None],2,2).ravel(),np.repeat(r[...,None],2,2).ravel(),np.repeat(ao[...,None]/255.,2,2).ravel(),np.repeat(b[...,None]/254.+.5,2,2).ravel()])
        q=(np.arange(N)[:,None]*A+np.arange(A-1)[None])[...,None]*2+np.array([0,1,3,0,3,2]); G['i'].append(q.reshape(-1,3)+b0); b0+=N*A*2
    PL={k:np.concatenate(x) for k,x in G.items()}
    # dois punhados: um sempre à vista (4 de cada 10 fios) e outro só para a câmera de perto
    nf=np.zeros(len(PL['p']),np.int64); r0=(PL['uv'][:,1]<1e-6)&(PL['uv'][:,0]<.5); nf=np.cumsum(r0)-1; so=np.random.default_rng(5).random(nf[-1]+1)<.4; tipo=np.floor(PL['uv2'][:,1]*4).astype(int); so[nf[r0&(tipo>1)]]=True; cil=tipo==3
    for nome,q in(('LioPelo',so[nf]&~cil),('LioPeloPerto',~so[nf]),('LioCilios',cil)):
        j=np.cumsum(q)-1; ti=PL['i'][q[PL['i'][:,0]]]; pecas[nome]=dict({k:PL[k][q] for k in('p','n','t','uv','uv2','cor')},i=j[ti])
    return pecas
def formas(C,arq):
    """piscar: o quanto cada ponto da pele e dos cílios anda com o olho meio fechado e fechado"""
    Z=np.load(arq); n=len(C['LioCabeca.p']); p=np.zeros((2,n,3),np.float32); q=p.copy(); p[:,Z['i']]=Z['p']; q[:,Z['i']]=Z['n']; c=np.repeat(Z['cil'][:,:,:,None],2,3).reshape(2,-1,3)
    return {'LioCabeca':[dict(POSITION=p[k],NORMAL=q[k]) for k in(0,1)],'LioCilios':[dict(POSITION=c[k]) for k in(0,1)]}
TP={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32}; LD={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def abre(a): b=open(a,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; return json.loads(b[20:20+n]),bytearray(b[28+n:])
def le(J,B,i):
    a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); l=LD[a['type']]; t=TP[a['componentType']]; p=v.get('byteStride',0); n=a['count']
    if p and p!=l*t().nbytes: return np.stack([np.frombuffer(B,t,l,o+k*p) for k in range(n)])
    x=np.frombuffer(bytes(B[o:o+n*l*t().nbytes]),t).reshape(n,l); return x if l>1 else x[:,0]
def grava(J,B,saida):
    # joga fora o que ninguém mais usa
    us=set()
    for m in J['meshes']:
        for p in m['primitives']: us|=set(p['attributes'].values())|{p['indices']}
        for p in m['primitives']:
            for t in p.get('targets',[]): us|=set(t.values())
    for a in J.get('animations',[]):
        for s in a['samplers']: us|={s['input'],s['output']}
    for s in J.get('skins',[]):
        if 'inverseBindMatrices' in s: us.add(s['inverseBindMatrices'])
    vi={J['accessors'][i]['bufferView'] for i in us}|{i['bufferView'] for i in J.get('images',[]) if 'bufferView' in i}; nb=bytearray(); vm={}; nv=[]
    for k,v in enumerate(J['bufferViews']):
        if k not in vi: continue
        while len(nb)%4: nb.append(0)
        o=v.get('byteOffset',0); vm[k]=len(nv); nv.append(dict(v,byteOffset=len(nb))); nb+=B[o:o+v['byteLength']]
    am={k:i for i,k in enumerate(sorted(us))}; J['accessors']=[dict(J['accessors'][k],bufferView=vm[J['accessors'][k]['bufferView']]) for k in sorted(us)]; J['bufferViews']=nv
    for m in J['meshes']:
        for p in m['primitives']: p['attributes']={k:am[x] for k,x in p['attributes'].items()}; p['indices']=am[p['indices']]; p.update({'targets':[{k:am[x] for k,x in t.items()} for t in p['targets']]} if 'targets' in p else {})
    for a in J.get('animations',[]):
        for s in a['samplers']: s['input'],s['output']=am[s['input']],am[s['output']]
    for s in J.get('skins',[]):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices']=am[s['inverseBindMatrices']]
    for i in J.get('images',[]):
        if 'bufferView' in i: i['bufferView']=vm[i['bufferView']]
    nb+=b'\0'*(-len(nb)%4); J['buffers']=[dict(byteLength=len(nb))]; j=json.dumps(J,separators=(',',':'),ensure_ascii=False).encode(); j+=b' '*(-len(j)%4)
    open(saida,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(nb))+struct.pack('<I4s',len(j),b'JSON')+j+struct.pack('<I4s',len(nb),b'BIN\0')+bytes(nb)); print(saida,round((28+len(j)+len(nb))/1e6,1),'MB',len(J.get('animations',[])),'animações')
def enxerta(base,saida):
    J,B=abre(base); Z=np.load(os.path.join(AQUI,'cabeca.npz')); C={k:Z[k] for k in Z.files}; [C.update({f'{n}.{k}':x for k,x in d.items()}) for n,d in fios(os.path.join(AQUI,'fios.npz')).items()]; nomes=sorted({k.split('.')[0] for k in C}); FO=formas(C,os.path.join(AQUI,'piscar.npz'))
    pele=J['skins'][0]; juntas=[J['nodes'][k]['name'] for k in pele['joints']]; ho=[juntas.index(x) for x in('Head','Neck','UpperChest')]
    def ac(x,ct,tp,alvo=34962,norm=False):
        while len(B)%4: B.append(0)
        J['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=x.nbytes,target=alvo)); B.extend(x.tobytes()); e=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(x) if tp!='SCALAR' else x.size,type=tp)
        if norm: e['normalized']=True
        if tp=='VEC3' and ct==5126: e['min'],e['max']=x.min(0).tolist(),x.max(0).tolist()
        J['accessors'].append(e); return len(J['accessors'])-1
    pai=next(i for i,n in enumerate(J['nodes']) if 'mesh' in n and n['name']=='LioPele'); dono=next((n for n in J['nodes'] if pai in n.get('children',[])),None); raiz=J['scenes'][0]['nodes']
    # corpo: fora os triângulos da cabeça antiga (todos os cantos presos à cabeça e ao pescoço)
    pr=J['meshes'][J['nodes'][pai]['mesh']]['primitives'][0]; jt=le(J,B,pr['attributes']['JOINTS_0']); w=le(J,B,pr['attributes']['WEIGHTS_0']).astype(float); w/=np.maximum(w.sum(1,keepdims=True),1e-9); f=(w*np.isin(jt,ho)).sum(1); tr=le(J,B,pr['indices']).reshape(-1,3); fica=~(f[tr]>.5).all(1)
    print('corpo:',len(tr),'→',int(fica.sum()),'triângulos'); pr['indices']=ac(tr[fica].astype(np.uint32).reshape(-1),5125,'SCALAR',34963)
    for n in nomes:
        g=lambda k:C.get(f'{n}.{k}'); p=g('p'); N=len(p); at=dict(POSITION=ac(p.astype(np.float32),5126,'VEC3'),NORMAL=ac(g('n').astype(np.float32),5126,'VEC3'))
        if g('t') is not None: at['TANGENT']=ac(g('t').astype(np.float32),5126,'VEC4')
        q=lambda x,m,t:np.round(np.clip(x,0,1)*m).astype(t)
        if g('uv') is not None: at['TEXCOORD_0']=ac(q(g('uv'),65535,np.uint16),5123,'VEC2',norm=True)
        if g('uv2') is not None: at['TEXCOORD_1']=ac(q(g('uv2'),65535,np.uint16),5123,'VEC2',norm=True)
        if g('cor') is not None: at['COLOR_0']=ac(q(g('cor'),255,np.uint8),5121,'VEC4',norm=True)
        jo=np.zeros((N,4),np.uint8); pe=np.zeros((N,4),np.uint8); jo[:,0]=ho[0]; pe[:,0]=255
        if g('w') is not None: ww=g('w')/np.maximum(g('w').sum(1,keepdims=True),1e-9); r=np.floor(ww*255+.5).astype(int); r[np.arange(N),r.argmax(1)]+=255-r.sum(1); jo[:,:3]=ho; pe[:,:3]=r; jo[pe==0]=0
        at['JOINTS_0']=ac(jo,5121,'VEC4'); at['WEIGHTS_0']=ac(pe,5121,'VEC4',norm=True); J['materials'].append(dict(name=n,pbrMetallicRoughness=dict(baseColorFactor=[.10,.06,.04,1.] if n=='LioAmarra' else [1.,1.,1.,1.],metallicFactor=0.,roughnessFactor=.75))); m=dict(name=n,primitives=[dict(attributes=at,indices=ac(g('i').astype(np.uint32).reshape(-1),5125,'SCALAR',34963),material=len(J['materials'])-1)])
        if n in FO: m['primitives'][0]['targets']=[{k:ac(x,5126,'VEC3') for k,x in t.items()} for t in FO[n]]; m['weights']=[0.,0.]; m['extras']=dict(targetNames=['piscar_meio','piscar'])
        ja=next((x for x in J['nodes'] if x['name']==n and 'mesh' in x),None)
        if ja: J['meshes'][ja['mesh']]=m
        else:
            J['meshes'].append(m); J['nodes'].append(dict(name=n,mesh=len(J['meshes'])-1,skin=0)); (dono['children'] if dono else raiz).append(len(J['nodes'])-1)
        print(n,len(g('i')),'triângulos',N,'vértices')
    if 'SEM_ANIMACAO' in os.environ: J.pop('animations',None)
    grava(J,B,saida)
if __name__=='__main__': enxerta(*(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:])[:2])
