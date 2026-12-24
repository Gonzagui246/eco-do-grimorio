# Junta tudo: texturas da roupa (cor, relevo, mapa) e malhas prontas para o GLB.   python monta.py <grupo> | mapa <grupo> | malhas | instala <pasta> [grupos]
import numpy as np,sys,time,os; from PIL import Image; from scipy.ndimage import distance_transform_edt; from scipy.spatial import cKDTree
T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); L=np.load('leve.npz'); SAI='saida/'; os.makedirs(SAI,exist_ok=True)
srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-8)**(1/2.4)-.055)
def varre(uv,t,W,vals):
    """valores dos vértices interpolados em cada ponto da folha"""
    out=[np.zeros((W,W,v.shape[1]),np.float32) for v in vals]; cob=np.zeros((W,W),bool); q=np.c_[uv[:,0]*W-.5,(1-uv[:,1])*W-.5]; a,b,c=q[t[:,0]],q[t[:,1]],q[t[:,2]]; mn=np.floor(np.minimum(np.minimum(a,b),c)).astype(int); mx=np.ceil(np.maximum(np.maximum(a,b),c)).astype(int); tam=mx-mn+1; det=(b[:,0]-a[:,0])*(c[:,1]-a[:,1])-(b[:,1]-a[:,1])*(c[:,0]-a[:,0]); vale=np.abs(det)>1e-9; k=np.maximum(np.ceil(np.log2(np.maximum(tam.max(1),1))),1).astype(int)
    for e in np.unique(k[vale]):
        ids=np.flatnonzero(vale&(k==e)); s=2**e; g=np.stack(np.meshgrid(np.arange(s),np.arange(s)),-1).reshape(-1,2)
        for p in range(0,len(ids),max(1,3000000//(s*s))):
            i=ids[p:p+max(1,3000000//(s*s))]; P=mn[i][:,None]+g[None]; x,y=P[...,0],P[...,1]; A,B_,C=a[i][:,None],b[i][:,None],c[i][:,None]; d=det[i][:,None]; w1=((x-A[...,0])*(C[...,1]-A[...,1])-(y-A[...,1])*(C[...,0]-A[...,0]))/d; w2=((B_[...,0]-A[...,0])*(y-A[...,1])-(B_[...,1]-A[...,1])*(x-A[...,0]))/d; w0=1-w1-w2
            m=(w0>-.002)&(w1>-.002)&(w2>-.002)&(x>=0)&(y>=0)&(x<W)&(y<W); r,_=np.nonzero(m); X,Y_=x[m],y[m]; cob[Y_,X]=True; tt=t[i][r]
            for o,v in zip(out,vals): o[Y_,X]=v[tt[:,0]]*w0[m][:,None]+v[tt[:,1]]*w1[m][:,None]+v[tt[:,2]]*w2[m][:,None]
    return out,cob
def enche(im,cob,alem=40):
    d,(y,x)=distance_transform_edt(~cob,return_indices=True); f=(d>0)&(d<alem); im[f]=im[y[f],x[f]]; return im
def folhas(g,so_mapa=False):
    p=lambda k:L[f'{g}.{k}']; W=4096
    if so_mapa: _,cob=varre(p('uv'),p('i'),W,[]); return mapa(g,p,W,cob)
    (N,T,S),cob=varre(p('uv'),p('i'),W,[p('n').astype('f'),p('t')[:,:3].astype('f'),p('t')[:,3:].astype('f')]); diz(g,'varrido, coberto %.0f%%'%(cob.mean()*100)); H=np.load(f'{g}_normal.npy').astype(np.float32)*2-1; N=nor(N); T=nor(T-N*(T*N).sum(-1,keepdims=True)); B=np.cross(N,T)*np.where(S<0,-1,1); H=nor(H)
    n=np.stack([(H*T).sum(-1),(H*B).sum(-1),(H*N).sum(-1)],-1); diz('relevo: virado para dentro %.2f%%'%((n[cob][:,2]<0).mean()*100),'inclinação média',np.abs(n[cob][:,:2]).mean(0).round(3)); n[...,2]=np.maximum(n[...,2],.05); n=nor(n); n[~cob]=(0,0,1); n=enche(n,cob); Image.fromarray(np.clip(n*127.5+127.5,0,255).round().astype(np.uint8)).save(SAI+f'{g}_normal.png'); del n,H,N,T,B
    c=np.load(f'{g}_cor.npy').astype(np.float32); c=enche(c,cob); Image.fromarray((np.clip(srgb(c),0,1)*255).round().astype(np.uint8)).save(SAI+f'{g}_cor.png'); diz('cor'); mapa(g,p,W,cob)
def mapa(g,p,W,cob):
    cb=cob[::2,::2]|cob[1::2,::2]|cob[::2,1::2]|cob[1::2,1::2]
    ao=np.load(f'{g}_ao.npy').astype(np.float32)[...,0] if os.path.exists(f'{g}_ao.npy') else np.ones((W//2,W//2),'f'); ao=enche(ao,cb); m=np.zeros((W//2,W//2,4),np.float32); m[...,0]=ao; m[...,1]=.93; m[...,3]=.12
    if os.path.exists(f'{g}_rm.npy'): r=np.load(f'{g}_rm.npy').astype(np.float32); r=enche(r,cob); m[...,1:]=r.reshape(W//2,2,W//2,2,3).mean((1,3))
    if g=='LioCachecol':                                  # os galões são bordados em couro: menos ásperos
        ga=[i for i,x in enumerate(p('nomes')) if str(x).startswith('Galao')]; t=p('i'); t=t[np.isin(p('quem')[t[:,0]],ga)]; _,cg=varre(p('uv'),t,W//2,[p('n').astype('f')]); from scipy.ndimage import binary_dilation as bd; cg=bd(cg,iterations=4); m[cg,1]=.68; m[cg,3]=.30
    piso=np.full((W//2,W//2),.08,np.float32)              # nunca preto de todo: a peça se mexe e aparece
    if g=='LioTecido': ga=[i for i,x in enumerate(p('nomes')) if str(x).startswith('Calca')]; t=p('i'); t=t[np.isin(p('quem')[t[:,0]],ga)]; _,cg=varre(p('uv'),t,W//2,[]); piso[cg]=.35
    if g=='LioTecido': ga=[i for i,x in enumerate(p('nomes')) if str(x).startswith('Camisa')]; t=p('i'); t=t[np.isin(p('quem')[t[:,0]],ga)]; _,cg=varre(p('uv'),t,W//2,[]); m[cg,0]**=1.7        # por dentro da túnica e do capuz
    m[...,0]=piso+(1-piso)*m[...,0]
    Image.fromarray((np.clip(m,0,1)*255).round().astype(np.uint8)).save(SAI+f'{g}_mapa.png'); diz('mapa', {k:os.path.getsize(SAI+f'{g}_{k}.png')//1000 for k in('cor','normal','mapa')})
def instala(dest,so=()):
    # nomes do jogo e versões de 1024 para a qualidade Baixa
    for g,n in(('LioCachecol','cachecol'),('LioTecido','tecido'),('LioCouro','couro')):
        if so and n not in so: continue
        for k in('cor','normal','mapa'):
            i=Image.open(SAI+f'{g}_{k}.png'); i.save(f'{dest}/{n}_{k}.png'); f=np.asarray(i).astype(np.float32); q=f.shape[0]//1024; f=f.reshape(1024,q,1024,q,-1).mean((1,3)); f=f if k!='normal' else nor(f/127.5-1)*127.5+127.5; Image.fromarray(f.clip(0,255).round().astype(np.uint8)).save(f'{dest}/{n}_{k}_leve.png')
        diz(n)
def ao_de(g,uv):
    f=f'{g}_mapa.png'; a=np.asarray(Image.open(SAI+f))[...,0]/255.; W=a.shape[0]; return a[np.clip(((1-uv[:,1])*W).astype(int),0,W-1),np.clip((uv[:,0]*W).astype(int),0,W-1)]
def encolhe(z): return .010*np.clip((z-.46)/.09,0,1)+.013*np.clip((z-.5724)/.14,0,1)+.032*np.clip((z-.70)/.22,0,1)      # quanto a perna recua por baixo da saia (o joelho fica em .55)
def malhas():
    Z=np.load('pecas.npz'); F=np.load('fios.npz'); C=np.load('cordas.npz'); AT=np.load('ao_traje.npz') if os.path.exists('ao_traje.npz') else {}; S={'ossos':Z['ossos']}; nomes=[]; arv={}
    i16=lambda x:np.clip(np.round(x*32767),-32767,32767).astype(np.int16)
    def pw(w): w=w/np.maximum(w.sum(1,keepdims=True),1e-9); r=np.floor(w*255+.5).astype(int); r[np.arange(len(r)),r.argmax(1)]+=255-r.sum(1); return r.astype(np.uint8)
    for g in('LioCachecol','LioTecido','LioCouro'):
        q=lambda k:L[f'{g}.{k}']; ns=[str(x) for x in q('nomes')]; p=q('p').copy(); n=q('n'); quem=q('quem'); ao=ao_de(g,q('uv'))
        for i,nome in enumerate(ns):
            m=quem==i; arv[nome]=(cKDTree(p[m]),ao[m])
            if nome.startswith('Calca'): z=p[m][:,2]; p[m]-=n[m]*encolhe(z)[:,None]        # a coxa encolhe por baixo da saia
        cor=np.c_[q('cam')*16,np.round(q('forca')/3*255),q('giro')*64,np.round(np.clip(q('barra')/.02,0,1)*255)].astype(np.uint8)
        for k,x in dict(p=p.astype(np.float32),n=i16(n),t=i16(q('t')),uv=q('uv').astype(np.float32),uv2=q('uv2').astype(np.float32),cor=cor,J=q('J'),W=pw(q('W')),i=q('i').astype(np.uint32)).items(): S[f'{g}.{k}']=x
        nomes.append(g); diz(g,len(q('i')))
    ao=np.ones(len(C['p']))
    for i,nome in enumerate(C['nomes']):
        m=C['quem']==i; nome=str(nome)
        if nome in AT:
            v=C['v'][m]; a=AT[nome][v].copy(); ig=v[1:]==v[:-1]; fino=np.r_[ig,False]|np.r_[False,ig]
            if fino.any(): q=cKDTree(Z[nome+'.co']).query_ball_point(C['p'][m][fino],.0028); a[fino]=[.85*AT[nome][x].max() if len(x) else .6 for x in q]; diz(nome,'cordinhas finas: sombra média',a[fino].mean().round(2))
            ao[m]=.08+.92*a
        elif nome=='CalcaBase': ao[m]=.5
        arv[nome]=(cKDTree(C['p'][m]),ao[m])
    # o enchimento (malha simples) fica por dentro da calça já encolhida; entre as pernas, onde não há calça, só recua um pouco
    Cp=C['p'].copy(); m=np.flatnonzero(C['quem']==[str(x) for x in C['nomes']].index('CalcaBase')); q=lambda k:L[f'LioTecido.{k}']; k=np.isin(q('quem'),[i for i,x in enumerate(q('nomes')) if str(x).startswith('Calca')]); cp=S['LioTecido.p'][k]; cn=q('n')[k]
    Cp[m]-=C['n'][m]*.006
    for _ in range(3): d,j=cKDTree(cp).query(Cp[m]); f=((Cp[m]-cp[j])*cn[j]).sum(1); Cp[m]+=cn[j]*np.where(d<.08,np.minimum(-.010-f,0),0)[:,None]
    diz('enchimento: por fora da calça',(((Cp[m]-cp[j])*cn[j]).sum(1)>-.003).mean().round(3))
    cor=np.round(np.c_[srgb(np.clip(C['cor'],0,1)),ao]*255).clip(0,255).astype(np.uint8); g='LioTraje'; nomes.append(g)
    for k,x in dict(p=Cp.astype(np.float32),n=i16(C['n']),t=i16(C['t']),uv=C['uv'].astype(np.float32),uv2=C['uv2'].astype(np.float32),cor=cor,J=C['J'],W=pw(C['W']),i=C['i'].astype(np.uint32)).items(): S[f'{g}.{k}']=x
    for g in('LioFiapos','LioFiaposPerto'):
        q=lambda k:F[f'{g}.{k}']; p=q('p'); pai=q('pai'); ao=np.ones(len(p))
        for nome in np.unique(pai): m=pai==nome; t,a=arv[str(nome)]; ao[m]=a[t.query(p[m])[1]]
        cor=np.round(np.c_[srgb(np.clip(q('cor'),0,1)),ao]*255).clip(0,255).astype(np.uint8); nomes.append(g)
        for k,x in dict(p=p.astype(np.float32),n=i16(q('n')),t=i16(q('t')),uv=q('uv').astype(np.float32),uv2=q('uv2').astype(np.float32),cor=cor,J=q('J'),W=pw(q('W')),i=q('i').astype(np.uint32)).items(): S[f'{g}.{k}']=x
        diz(g,len(q('i')))
    S['nomes']=np.array(nomes); np.savez_compressed(SAI+'roupa.npz',**S); diz('roupa.npz',os.path.getsize(SAI+'roupa.npz')//1000,'kB')
if __name__=='__main__': malhas() if sys.argv[1]=='malhas' else instala(sys.argv[2],sys.argv[3:]) if sys.argv[1]=='instala' else folhas(sys.argv[2],True) if sys.argv[1]=='mapa' else folhas(sys.argv[1])
