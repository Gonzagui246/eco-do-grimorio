# Franjas, borlas, costuras e penugem em fitas; cordas e argolas em malha com cor por ponto.   python fiapos.py   (lê pecas.npz e leve.npz; grava fios.npz e cordas.npz)
import numpy as np,time; from scipy.spatial import cKDTree
from malha_util import simplifica
T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True); Z=np.load('pecas.npz'); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); rg=np.random.default_rng(11)
def ondas(P,esc,sd):
    r=np.random.default_rng(sd); s=0
    for k in range(7): d=nor(r.normal(0,1,3)); s=s+np.sin((P@d)*esc*r.uniform(.5,2.1)*2*np.pi+r.uniform(0,6.28))
    return s/7**.5
# ---- fios: nome -> (lados, pontos, quais pontos ficam, quantos no jogo (None: todos), tipo)   tipo 0 franja, 1 costura, 2 penugem
PAI={'CapuzFios':'Capuz','TunicaFios':'Tunica','SaiaFrenteFios':'SaiaFrente','SaiaTrasFios':'SaiaTras','CurtaLeftFios':'CurtaLeft','CurtaRightFios':'CurtaRight','ForroFios':'Forro','CordasPelos':'Cordas','CordasBorlas':'Cordas','PingenteCordaoPelos':'PingenteCordao','BolsasCordoesPelos':'BolsasCordoes',
 **{a+l+'Fios':a+l for a in('FaixaBraco','FaixaPe','FaixaPerna','Pulso') for l in('Left','Right')},'CapuzCostura':'Capuz','CurtaLeftCostura':'CurtaLeft','CurtaRightCostura':'CurtaRight','AlcaCostura':'Alca','AlcaPontaCostura':'AlcaPonta','CintoCostura':'Cinto','TiraCostura':'TiraPonteira','CorreiaLeftCostura':'CorreiaLeft','CorreiaRightCostura':'CorreiaRight',
 'SolaLeftCostura':'SolaLeft','SolaRightCostura':'SolaRight','BolsaAlcaCostura':'BolsaAlcaAba','BolsaAlcaCosturaLado':'BolsaAlca','CaixaDireitaCostura':'CaixaDireitaAba','CaixaDireitaCosturaLado':'CaixaDireita'}
PEN={'CapuzFios':7000,'TunicaFios':4500,'SaiaTrasFios':3500,'SaiaFrenteFios':2000,'CurtaLeftFios':2400,'CurtaRightFios':2400,'FaixaBracoLeftFios':1200,'FaixaBracoRightFios':1200,'FaixaPernaLeftFios':1500,'FaixaPernaRightFios':1500,'CordasPelos':4500,'PingenteCordaoPelos':94,'BolsasCordoesPelos':100}
S={k:[] for k in('p','r','c','n','J','W','tipo','pai','v')}
def radial(q):
    """borla: cada fio olha para fora do feixe a que pertence"""
    m=q.mean(1); g=cc_grupo(q[:,0],.012); c=np.stack([np.bincount(g,m[:,k])/np.bincount(g) for k in range(3)],-1); e=np.stack([np.bincount(g,(q[:,-1]-q[:,0])[:,k]) for k in range(3)],-1); e=nor(e)[g]; d=m-c[g]; return nor(d-e*(d*e).sum(1,keepdims=True)).astype('f')
def cc_grupo(p,r):
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components; a=cKDTree(p).query_pairs(r,output_type='ndarray'); return connected_components(coo_matrix((np.ones(len(a)),(a[:,0],a[:,1])),shape=(len(p),len(p))),directed=False)[1]
def fio(n,sel,L,K,pega,tipo):
    co=Z[n+'.co']; P=co[sel].reshape(len(sel),K,L,3); c=P.mean(2); r=np.linalg.norm(P-c[:,:,None],axis=-1).mean(2); q=c[:,pega]; pai=PAI[n]; t=cKDTree(Z[pai+'.co']); _,i=t.query(q[:,0]); cor=Z[n+'.@Color'][sel[:,0]][:,:3]
    S['p'].append(q); S['r'].append(r[:,pega]); S['c'].append(cor); S['n'].append(Z[pai+'.no'][i] if n!='CordasBorlas' else radial(q)); S['J'].append(Z[n+'.J'][sel[:,0]]); S['W'].append(Z[n+'.W'][sel[:,0]]); S['tipo'].append(np.full(len(q),tipo)); S['pai'].append(np.full(len(q),pai,dtype='U24')); S['v'].append(i)
    diz(n,'fios',len(q),'raio mm',(r.mean()*1000).round(3),(r.max()*1000).round(3),'compr mm',(np.linalg.norm(np.diff(c,axis=1),axis=-1).sum(1).mean()*1000).round(1),'cor',cor.mean(0).round(3))
for n in PAI:
    lv,ls=Z[n+'.lv'],Z[n+'.ls']; f0=lv[ls]; nv=len(Z[n+'.co']); nf=len(ls); q=lv.reshape(-1,4)                            # quadriláteros; os pontos de cada fio são seguidos
    import scipy.sparse as sp; from scipy.sparse.csgraph import connected_components as cc
    _,l=cc(sp.coo_matrix((np.ones(nf*2,'i1'),(np.r_[q[:,0],q[:,0]],np.r_[q[:,1],q[:,2]])),shape=(nv,nv)),directed=False); ini=np.flatnonzero(np.r_[True,l[1:]!=l[:-1]]); tam=np.diff(np.r_[ini,nv])
    for T,L,K,pega,tipo in((24,3,8,[0,2,4,7],0),(28,4,7,[0,2,4,6],0),(35,5,7,[0,2,4,6],1),(15,3,5,[0,2,4],2)):
        m=ini[tam==T]
        if not len(m): continue
        if tipo==2: m=m[rg.permutation(len(m))[:PEN[n]]]
        fio(n,m[:,None]+np.arange(T)[None],L,K,pega,tipo)
fz={}
for nome,tipos in(('LioFiapos',(0,1)),('LioFiaposPerto',(2,))):
    P=[];
    for k in range(len(S['p'])):
        if S['tipo'][k][0] in tipos: P.append(k)
    G={x:[] for x in('p','n','t','uv','uv2','cor','J','W','i','pai','v')}; b0=0
    for k in P:
        q,r,c,nn=S['p'][k],S['r'][k],S['c'][k],S['n'][k]; N,A,_=q.shape; tp=S['tipo'][k][0]; dr=nor(np.gradient(q,axis=1)); n3=nor(nn[:,None]-dr*(nn[:,None]*dr).sum(-1,keepdims=True)); sd=np.cross(dr,n3); w=np.broadcast_to(r[:,:1]*2,(N,A))
        pos=np.stack([q-sd*w[...,None]*.5,q+sd*w[...,None]*.5],2); G['p'].append(pos.reshape(-1,3)); G['n'].append(np.repeat(n3[:,:,None],2,2).reshape(-1,3)); G['t'].append(np.c_[np.repeat(sd[:,:,None],2,2).reshape(-1,3),np.ones(N*A*2)]); t=np.linspace(0,1,A)[None,:,None].repeat(N,0).repeat(2,2); s=np.zeros_like(t); s[...,1]=1
        G['uv'].append(np.c_[s.ravel(),t.ravel()]); so=rg.random(N); G['uv2'].append(np.c_[np.repeat(w[...,None]/.002,2,2).ravel(),(tp+.02+.96*np.repeat(np.repeat(so[:,None],A,1)[...,None],2,2).ravel())/4]); G['cor'].append(np.repeat(np.clip(c,0,1),A*2,0)); G['J'].append(np.repeat(S['J'][k],A*2,0)); G['W'].append(np.repeat(S['W'][k],A*2,0)); G['pai'].append(np.repeat(S['pai'][k],A*2)); G['v'].append(np.repeat(S['v'][k],A*2))
        G['i'].append(((np.arange(N)[:,None]*A+np.arange(A-1)[None])[...,None]*2+np.array([0,1,3,0,3,2])).reshape(-1,3)+b0); b0+=N*A*2
    for x,y in G.items(): fz[nome+'.'+x]=np.concatenate(y)
    diz(nome,'triângulos',len(fz[nome+'.i']),'vértices',b0)
np.savez('fios.npz',**fz)
# ---- cordas: um ponto sim, outro não, em volta e ao longo; cor por ponto
C={k:[] for k in('p','n','t','uv','uv2','cor','J','W','i','quem','v')}; b0=0; nomes=[]
def poe(n,p,t,uv,uv2,cor,J,W,v0):
    global b0
    fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); vira=(fn*Z[n+'.no'][v0][t[:,0]]).sum(1); diz(n,'para dentro %.1f%%'%((vira<0).mean()*100))
    if (vira<0).mean()>.9: t=t[:,[0,2,1]]; fn=-fn
    _,so=np.unique(np.round(p*2e5).astype(np.int64),axis=0,return_inverse=True); so=so.ravel(); N=np.zeros((so.max()+1,3)); [np.add.at(N,so[t[:,k]],fn) for k in range(3)]; N=nor(N[so]); a=np.where(np.abs(N[:,2:])<.9,[[0,0,1.]],[[1.,0,0]]); T=nor(np.cross(a,N))
    for k,x in dict(p=p,n=N,t=np.c_[T,np.ones(len(p))],uv=uv,uv2=uv2,cor=cor,J=J,W=W,i=t+b0,quem=np.full(len(p),len(nomes)),v=v0).items(): C[k].append(x)
    b0+=len(p); nomes.append(n); diz(n,'triângulos',len(t),'vértices',len(p))
sm=lambda x,a,b:np.clip((x-a)/(b-a),0,1)
for n,cb,cc_,cf,pa in(('Cordas',(.215,.155,.098),(.45,.35,.235),(.03,.019,.011),2),('BolsasCordoes',(.07,.038,.022),(.135,.078,.045),(.012,.007,.004),2),('PingenteCordao',(.06,.04,.026),(.12,.085,.055),(.012,.008,.005),2)):
    co=Z[n+'.co']; an=Z[n+'.@ang']; s=Z[n+'.@s']; pf=Z[n+'.@prof']; re=Z[n+'.@rest']; nv=len(co); lv=Z[n+'.lv'].reshape(-1,4); _,l=cc(sp.coo_matrix((np.ones(len(lv)*2,'i1'),(np.r_[lv[:,0],lv[:,0]],np.r_[lv[:,1],lv[:,2]])),shape=(nv,nv)),directed=False); ini=np.flatnonzero(np.r_[True,l[1:]!=l[:-1]]); tam=np.diff(np.r_[ini,nv]); II=[];vv=[];aa=[];rai=[]; bb=0
    XT=[];feito=-1
    for ci,(a,k) in enumerate(zip(ini,tam)):
        if ci<=feito: continue
        L=int(np.argmax(an[a+1:a+40]<1e-6))+1; R=k//L; P=co[a:a+R*L].reshape(R,L,3).astype(float); ce=P.mean(1); raio=np.linalg.norm(P-ce[:,None],axis=-1).mean(); rai.append((round(float(raio)*1000,2),L,R))
        if raio<.0009 and L==6:                              # cordinha fina: as três pernas viram um tubo só
            feito=ci+2; ce=(ce+co[ini[ci+1]:ini[ci+1]+R*L].reshape(R,L,3).mean(1)+co[ini[ci+2]:ini[ci+2]+R*L].reshape(R,L,3).mean(1))/3; rr=np.unique(np.r_[np.arange(0,R,2),R-1]); q=ce[rr]; T=nor(np.gradient(q,axis=0)); n0=nor(np.cross(T[0],[.21,.93,.30])); m=6; X=np.zeros((len(rr),m,3)); th=np.linspace(0,2*np.pi,m)
            for i in range(len(rr)): n0=nor(n0-T[i]*(n0@T[i])); X[i]=q[i]+(n0[None]*np.cos(th)[:,None]+np.cross(T[i],n0)[None]*np.sin(th)[:,None])*raio*1.95
            g=np.repeat(a+rr[:,None]*L,m,1); XT.append(X.reshape(-1,3)); aa.append(np.tile(th,len(rr)))
        else:
            lad=np.arange(0,L,2); rr=np.unique(np.r_[np.arange(0,R,pa if raio>.0022 else 1),R-1]); g=np.zeros((len(rr),len(lad)),int); A_=np.zeros((len(rr),len(lad))); giro=0; ant=None
            for i,r in enumerate(rr):                        # cada anel começa no ponto mais perto do anel de cima: a perna gira, a malha não
                Q=P[r]-ce[r]
                if ant is not None:
                    d=[((Q[(lad+giro+x)%L]-ant)**2).sum() for x in range(-L//2,L-L//2)]; giro+=int(np.argmin(d))-L//2
                j=lad+giro; g[i]=a+r*L+j%L; A_[i]=2*np.pi*j/L; ant=Q[j%L]
            g=np.c_[g,g[:,:1]]; A_=np.c_[A_,A_[:,:1]+2*np.pi]; m=len(lad)+1; XT.append(co[g.ravel()].astype(float)); aa.append(A_.ravel())
        vv.append(g.ravel()); f=np.arange(len(rr)-1)[:,None]*m+np.arange(m-1)[None]; e=f+1; q=np.stack([f,e,e+m,f+m],-1).reshape(-1,4)+bb; II.append(np.r_[q[:,[0,1,2]],q[:,[0,2,3]]]); bb+=len(rr)*m
    v=np.concatenate(vv); t=np.concatenate(II); re=re[v]; c=np.array(cb)+(np.array(cc_)-np.array(cb))*sm(.5+.16*ondas(re,30*.5,5),.35,.68)[:,None]; c=c+(np.array(cf)-c)*(sm(-pf[v],-.62,-.05)*.92)[:,None]; c=c*(.86); c=c+(np.array([.05,.033,.02])-c)*(sm(.5+.16*ondas(re,7*.5,6),.55,.75)*.45)[:,None]
    poe(n,np.concatenate(XT),t,np.c_[np.concatenate(aa),s[v]],np.c_[np.full(len(v),.86),np.full(len(v),-1.)],c,Z[n+'.J'][v],Z[n+'.W'][v],v)
for n in('ArgolaD','FivelaLeft','FivelaRight','FivelaPinoLeft','FivelaPinoRight','CalcaBase'):
    co=Z[n+'.co'].astype(float); lv,ls,lt=Z[n+'.lv'],Z[n+'.ls'],Z[n+'.lt']; t=np.concatenate([np.c_[lv[ls[lt>k+2]],lv[ls[lt>k+2]+k+1],lv[ls[lt>k+2]+k+2]] for k in range(int(lt.max())-2)]); no=Z[n+'.no'].astype(float)
    if n!='CalcaBase': t,_=simplifica(t,co,no,[.2,.2,.2],max(120,len(t)//3))
    us=np.unique(t); mp=np.full(len(co),-1); mp[us]=np.arange(len(us)); t=mp[t]; p=co[us]
    if n=='CalcaBase': c=np.tile([.008,.007,.006],(len(us),1)); u2=np.tile([.95,0.],(len(us),1))
    else: x=.5+.16*ondas(p,60,7); k=sm(x,.3,.55)[:,None]; c=np.array([.03,.025,.02])*(1-k)+np.array([.23,.2,.17])*k; u2=np.c_[.294+.336*sm(x,.3,.7),.55+.45*sm(x,.0,.35)]
    poe(n,p,t,np.zeros((len(us),2)),u2,c,Z[n+'.J'][us],Z[n+'.W'][us],us)
np.savez('cordas.npz',nomes=np.array(nomes),**{k:np.concatenate(x) for k,x in C.items()}); diz('cordas',sum(len(x) for x in C['i']),'triângulos',b0,'vértices')
