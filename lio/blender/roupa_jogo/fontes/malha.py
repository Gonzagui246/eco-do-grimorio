# Malha leve e lugar de cada peça nas folhas de textura.  python malha.py   (lê pecas.npz; grava leve.npz e alto_uv.npz)
import numpy as np,sys,time; import meshoptimizer as mo; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components as cc; from scipy.ndimage import binary_dilation,binary_closing
from scipy.signal import fftconvolve
import ctypes as C_; from meshoptimizer import simplifier as _s
_f=_s.lib.meshopt_simplifyWithAttributes; _f.restype=C_.c_size_t; _f.argtypes=[C_.c_void_p,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_void_p,C_.c_size_t,C_.c_float,C_.c_uint,C_.c_void_p]
def simplifica(tri,p,at,pe,alvo):
    i=np.ascontiguousarray(tri.astype(np.uint32).ravel()); p=np.ascontiguousarray(p.astype('f')); at=np.ascontiguousarray(at.astype('f')); pe=np.asarray(pe,'f'); d=np.zeros(i.size,np.uint32); e=C_.c_float(0)
    c=_f(d.ctypes.data,i.ctypes.data,i.size,p.ctypes.data,len(p),12,at.ctypes.data,at.shape[1]*4,pe.ctypes.data,len(pe),None,int(alvo)*3,1.,0,C_.byref(e)); return d[:c].reshape(-1,3).astype(int),e.value
T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True); Z=np.load('/home/user/roupa/pecas.npz'); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); L2=lambda n:[n+'Left',n+'Right']
G={'LioCachecol':{'Capuz':(38000,1.05),'Tunica':(24000,1.),'SaiaTras':(27000,.95),'SaiaFrente':(11000,1.),**{k:(10000,1.) for k in L2('Curta')},**{f'Galao{i}':(1300,1.) for i in range(4)}},
 'LioTecido':{'Forro':(14000,.72),**{k:(6500,.85) for k in L2('Calca')},'CamisaPeito':(5000,1.),**{k:(10500,1.) for k in L2('Manga')},'FaixaA':(9000,1.),'FaixaB':(9000,1.),**{k:(7000,1.) for k in L2('FaixaBraco')},**{k:(2800,1.) for k in L2('FaixaPe')},**{k:(10500,1.) for k in L2('FaixaPerna')},**{k:(3400,1.) for k in L2('Cotovelo')+L2('Pulso')},'SacoLinho':(5000,1.)},
 'LioCouro':{'Alca':(5200,1.),'AlcaPonta':(700,1.),'AlcaPassador0':(300,1.),'AlcaPassador1':(300,1.),'AlcaRebite0':(300,1.),'ArgolaPassante':(300,1.),'BolsaAlca':(5000,1.),'BolsaAlcaAba':(3000,1.),'BolsaAlcaBotao':(260,1.),'BolsaAlcaFecho':(300,1.),'BolsaAlcaPassador':(200,1.),'BolsaCordao':(6500,1.),
  'CaixaDireita':(5000,1.),'CaixaDireitaAba':(3000,1.),'CaixaDireitaBotao':(260,1.),'CaixaDireitaFecho':(300,1.),'CaixaDireitaLaco0':(300,1.),'CaixaDireitaLaco1':(300,1.),'CaixaDireitaPassador':(200,1.),**{k:(9000,1.) for k in L2('Bota')},'Cinto':(4200,1.),**{k:(1100,1.) for k in L2('Correia')},'Frasco':(2400,1.),'FrascoRolha':(500,1.),
  **{'FrascoTira'+k:(280,1.) for k in 'ABCDE'},'PingenteA':(600,1.),'PingenteB':(600,1.),'Ponteira':(300,1.),**{k:(2200,.6) for k in L2('Sola')},'TiraCurta':(500,1.),'TiraPonteira':(500,1.)}}
TR={'TunicaLio':(0,3.834,1.38),'CapuzLio':(0,4.564,2.185),'PunhoEscuro':(1,3.72,1.15),'CamisaLio':(2,3.694,1.553),'FaixaBraco':(2,2.771,1.438),'FaixaLio':(2,2.955,1.265),'FaixaPerna':(2,3.14,1.495),'SacoLio':(2,3.694,1.265),'CalcaLio':(3,4.422,1.15),'ForroLio':(4,5.507,1.15)}   # trama: camada, repetições por metro, força
def ondas(P,esc,sd):                              # ruído suave barato
    r=np.random.default_rng(sd); s=0
    for k in range(6): d=nor(r.normal(0,1,3)); s=s+np.sin((P@d)*esc*r.uniform(.6,1.9)*2*np.pi+r.uniform(0,6.28))/6**.5
    return s
def peca(n,compr=1.2):
    """triângulos com vértices separados nas costuras da UV e nos cortes das tiras compridas"""
    co,lv,ls,lt,uv=[Z[n+'.'+k] for k in('co','lv','ls','lt','uv')]; nf=len(ls); f=np.repeat(np.arange(nf),lt); um=np.bincount(f,uv[:,0])/lt; vm=np.bincount(f,uv[:,1])/lt; e=np.ptp(uv,0); ch=np.zeros(nf,int)
    if max(e)>compr: a=int(e[1]>e[0]); k=int(np.ceil(e[a]/compr)); m=(um,vm)[a]; ch=np.clip(((m-uv[:,a].min())/e[a]*k).astype(int),0,k-1)
    q=np.round(uv/1e-5).astype(np.int64); ks=np.c_[lv,q,ch[f]]; _,i1,inv=np.unique(ks,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); tri=[]; o=ls
    for k in range(int(lt.max())-2): m=lt>k+2; tri.append(np.c_[inv[o[m]],inv[o[m]+k+1],inv[o[m]+k+2]])
    tri=np.concatenate(tri); v0=lv[i1]; return dict(v0=v0,uv=uv[i1].astype(float),tri=tri,loop=inv,p=co[v0].astype(float),n=Z[n+'.no'][v0].astype(float))
def ilhas(d): nv=len(d['p']); t=d['tri']; return cc(coo_matrix((np.ones(len(t)*2,'i1'),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),shape=(nv,nv)),directed=False)
def area(p,t): return np.linalg.norm(np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]),axis=1).sum()/2
def auv(u,t): a,b=u[t[:,1]]-u[t[:,0]],u[t[:,2]]-u[t[:,0]]; return np.abs(a[:,0]*b[:,1]-a[:,1]*b[:,0]).sum()/2
GR=512
def mancha(u,t,cel):
    """células que a ilha ocupa, com folga"""
    k=np.concatenate([u[t].mean(1),u,(u[t[:,0]]+u[t[:,1]])/2,(u[t[:,1]]+u[t[:,2]])/2]); m0=u.min(0); q=np.floor((k-m0)/cel).astype(int)+3; h=q.max(0)+4; g=np.zeros((h[1],h[0]),bool); g[q[:,1],q[:,0]]=True; g=binary_closing(np.pad(g,4),np.ones((3,3)),iterations=2)[4:-4,4:-4]; g=binary_dilation(g,np.ones((3,3))); return g
def encaixa(I,esc):
    """I: lista (id, uv, tri). Coloca as maiores primeiro, embaixo e à esquerda; devolve o lugar ou None"""
    cel=1/GR/esc; oc=np.zeros((GR,GR),bool); oc[0]=oc[-1]=oc[:,0]=oc[:,-1]=True; lug={}; MM=[]
    for i,u,t in I: MM.append((mancha(u,t,cel),i,u))
    for g,i,u in sorted(MM,key=lambda x:-x[0].sum()):
        mel=None
        for r in range(4):
            h=np.rot90(g,r)
            if h.shape[0]>GR or h.shape[1]>GR: continue
            c=fftconvolve(oc.astype('f'),h[::-1,::-1].astype('f'),'valid'); ok=c<.5
            if not ok.any(): continue
            y,x=np.nonzero(ok); s=(y+h.shape[0])*3.+x*.4+h.shape[1]*.0; k=s.argmin(); nota=s[k]
            if mel is None or nota<mel[0]: mel=(nota,r,x[k],y[k],h)
        if mel is None: return None
        _,r,x,y,h=mel; oc[y:y+h.shape[0],x:x+h.shape[1]]|=h; ys,xs=np.nonzero(h); lug[i]=(r,x,y,g.shape)
    return lug,oc.mean()
def aplica(u,m0,lug,esc):
    """UV em metros -> folha. A mancha foi girada com rot90 (sentido anti-horário na matriz [linha=v, coluna=u])"""
    r,x,y,(H,W)=lug; cel=1/GR/esc; q=(u-m0)/cel+3; a,b=q[:,0],q[:,1]
    # rot90 na matriz: (lin,col)->(W-col,lin)
    for _ in range(r): a,b=b,W-a; H,W=W,H
    return np.c_[a+x,b+y]/GR
def gira(k): return [np.array([[1,0],[0,1]]),np.array([[0,1],[-1,0]]),np.array([[-1,0],[0,-1]]),np.array([[0,-1],[1,0]])][k]   # derivada de aplica: d(folha)/d(metro), sem a escala
SAI={}; ALTO={}; joelho=float(np.load('/home/user/roupa/joelho.npy')) if __import__('os').path.exists('/home/user/roupa/joelho.npy') else None
for g,pecas in G.items():
    D={n:peca(n) for n in pecas}; I=[]; info={}
    for n,(alvo,dens) in pecas.items():
        d=D[n]; k,l=ilhas(d); d['ilha']=l; s=np.sqrt(area(d['p'],d['tri'])/max(auv(d['uv'],d['tri']),1e-12))*dens; d['s']=s; d['u']=d['uv']*s; d['k']=k
        cob=0
        for j in range(k):
            m=l==j; t=d['tri'][m[d['tri'][:,0]]]; mp=np.cumsum(m)-1; I.append(((n,j),d['u'][m],mp[t])); info[n,j]=d['u'][m].min(0)
    tot=sum(auv(u,t) for _,u,t in I); esc=np.sqrt(.93/tot)
    while True:
        r=encaixa(I,esc)
        if r: break
        esc*=.975
    lug,oc=r; diz(g,'ilhas',len(I),'área',round(tot,3),'m2; escala',round(esc,4),'folha/m; uso %.0f%%'%(tot*esc**2*100),'ocupado %.0f%%'%(oc*100))
    P=dict(p=[],n=[],t=[],uv=[],uv2=[],giro=[],cam=[],forca=[],J=[],W=[],barra=[],i=[],quem=[],v0=[]); b0=0; nomes=[]
    for a,(n,(alvo,dens)) in enumerate(pecas.items()):
        d=D[n]; F=np.zeros_like(d['u']); K=np.zeros(len(F),int)
        for j in range(d['k']): m=d['ilha']==j; F[m]=aplica(d['u'][m],info[n,j],lug[n,j],esc); K[m]=lug[n,j][0]
        ALTO[n]=F[d['loop']].astype('f'); ALTO[n+'.g']=np.array(g)
        # malha leve: escolhe entre os pontos do original
        ex=np.ptp(d['p'],0).max(); at=(np.c_[d['n'],d['uv']/ex]).astype('f'); dst=np.zeros(d['tri'].size,np.uint32); alv=int(alvo*3)
        if alv<d['tri'].size:
            t,_=simplifica(d['tri'],d['p'],at,[.35,.35,.35,.6,.6],alvo)
        else: t=d['tri']
        us=np.unique(t); mp=np.full(len(d['p']),-1); mp[us]=np.arange(len(us)); t=mp[t]; v0=d['v0'][us]; p=d['p'][us]; uv=F[us]; u0=d['uv'][us]
        # normais da malha leve, soldadas pelos pontos do original
        fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); s=nor((fn*d['n'][us][t[:,0]]).sum(1,keepdims=True)); 
        if (s<0).mean()>.5: t=t[:,[0,2,1]]; fn=-fn
        ang=[]; 
        for k in range(3): a_,b_=nor(p[t[:,(k+1)%3]]-p[t[:,k]]),nor(p[t[:,(k+2)%3]]-p[t[:,k]]); ang.append(np.arccos(np.clip((a_*b_).sum(1),-1,1)))
        nv0=len(Z[n+'.co']); N0=np.zeros((nv0,3)); [np.add.at(N0,v0[t[:,k]],nor(fn)*ang[k][:,None]) for k in range(3)]; N=nor(N0[v0]); mau=np.linalg.norm(N0[v0],axis=1)<1e-6; N[mau]=d['n'][us][mau]
        # tangente pela UV da folha
        e1,e2=p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]; a1,a2=uv[t[:,1]]-uv[t[:,0]],uv[t[:,2]]-uv[t[:,0]]; det=a1[:,0]*a2[:,1]-a1[:,1]*a2[:,0]; sg=np.where(det<0,-1.,1.)[:,None]; ft=nor((e1*a2[:,1:2]-e2*a1[:,1:2])*sg); fb=nor((e2*a1[:,0:1]-e1*a2[:,0:1])*sg); Tg=np.zeros_like(p); Bt=np.zeros_like(p)
        for k in range(3): np.add.at(Tg,t[:,k],ft*ang[k][:,None]); np.add.at(Bt,t[:,k],fb*ang[k][:,None])
        Tg=nor(Tg-N*(Tg*N).sum(1,keepdims=True)); w=np.where((np.cross(N,Tg)*Bt).sum(1)<0,-1.,1.)
        mat=str(Z[n+'.mat']); cam,rep,fo=TR.get(mat,(15,1.,0.)); re=Z[n+'.@rest'][v0]; warp=np.stack([ondas(re,9*.45,1),ondas(re,9*.45,2)],-1)*.0518*.27*(cam<15)
        ba=Z[n+'.@barra'][v0] if n+'.@barra' in Z.files else np.full(len(us),9.)
        for k,x in dict(p=p,n=N,t=np.c_[Tg,w],uv=uv,uv2=u0*rep+warp,giro=K[us],cam=np.full(len(us),cam),forca=np.full(len(us),fo),J=Z[n+'.J'][v0],W=Z[n+'.W'][v0],barra=ba,i=t+b0,quem=np.full(len(us),a),v0=v0).items(): P[k].append(x)
        b0+=len(us); nomes.append(n); diz(' ',n,'ilhas',d['k'],d['tri'].shape[0],'->',len(t),'v',len(us),'barra',round(float(ba.min()),4),round(float(np.median(ba)),4))
    for k,x in P.items(): SAI[g+'.'+k]=np.concatenate(x)
    SAI[g+'.nomes']=np.array(nomes); SAI[g+'.esc']=np.array(esc); diz(g,'TOTAL',len(SAI[g+'.i']),'triângulos',b0,'vértices')
np.savez('/home/user/roupa/leve.npz',**SAI); np.savez('/home/user/roupa/alto_uv.npz',**ALTO); diz('pronto')
