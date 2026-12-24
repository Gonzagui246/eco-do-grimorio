# cintura (v5): faixa de pano, cinto, cordas torcidas com nós e borlas, bolsas, frasco, alça a tiracolo
from tunica_fim import *
CY=-.045; TC=[f for f,k in zip(FC,(BW[np.array([list(f)[:3] for f in FC])][:,:,[i for i,n in enumerate(OS) if any(x in n for x in('Arm','Hand','Index','Middle','Ring','Little','Thumb'))]].sum(-1).max(1)<.15)) if k]
def cam(n): q=np.load(RAIZ+f'cam_{n}.npz'); return q['v'],grade(*q['v'].shape[:2],bool(q['fecha'])),q['W'].astype(float)
def bv_(v,F): return BVHTree.FromPolygons(np.asarray(v).reshape(-1,3).tolist(),[tuple(int(x) for x in f) for f in F])
def pos(al,z,r,cy=CY): al,z,r=np.broadcast_arrays(np.asarray(al,float),z,r); a=np.radians(al); return np.stack([r*np.sin(a),cy-r*np.cos(a),z],-1)
dirr=lambda al:np.stack([np.sin(np.radians(al)),-np.cos(np.radians(al)),0*np.radians(al)],-1)
class Apoio:
    """raio de fora das roupas em volta do quadril, por ângulo e altura"""
    def __init__(s,nomes,z0=.45,z1=1.17,nz=145,na=300,incha=(3,4),liso=(1.6,2.2),corpo=True):
        from scipy.ndimage import maximum_filter
        bs=[bv_(*cam(n)[:2]) for n in nomes]+([bv_(CBv,TC)] if corpo else []); s.a=np.arange(na)*360/na; s.z=np.linspace(z0,z1,nz); R=np.zeros((nz,na))
        for i,z in enumerate(s.z):
            for j,a in enumerate(s.a):
                d=V(dirr(a)); o=V((0,CY,z))+d*.5
                for b in bs:
                    h=b.ray_cast(o,-d,.49)
                    if h[0] is not None: R[i,j]=max(R[i,j],.5-h[3])
        for i in range(nz-2,-1,-1): R[i]=np.where(R[i]>.02,R[i],R[i+1])
        for i in range(1,nz): R[i]=np.where(R[i]>.02,R[i],R[i-1])
        s.R=gaussian_filter(maximum_filter(R,incha,mode=('nearest','wrap')),liso,mode=('nearest','wrap')); s.R0=R
    def __call__(s,al,z):
        al,z=np.broadcast_arrays(np.asarray(al,float),np.asarray(z,float)); return mc(s.R,[(z-s.z[0])/(s.z[1]-s.z[0]),(al%360)/360*len(s.a)],order=1,mode='nearest') if False else _bil(s.R,(z-s.z[0])/(s.z[1]-s.z[0]),(al%360)/360*len(s.a))
def _bil(R,y,x):
    nz,na=R.shape; y=np.clip(y,0,nz-1.001); i=y.astype(int); f=y-i; j=np.floor(x).astype(int); g=x-j; a,b=j%na,(j+1)%na; return (R[i,a]*(1-g)+R[i,b]*g)*(1-f)+(R[i+1,a]*(1-g)+R[i+1,b]*g)*f
_KD={}
def pesos_roupa(v,nomes=('Tunica','SaiaFrente','SaiaTras'),k=8):   # segue a roupa que está embaixo
    if nomes not in _KD: c=[cam(n) for n in nomes]; P=np.concatenate([x[0].reshape(-1,3) for x in c]); W=np.concatenate([x[2] for x in c]); _KD[nomes]=(cKDTree(P),W)
    t,W=_KD[nomes]; d,i=t.query(v,k=k); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); return np.einsum('vk,vkb->vb',w,W[i])
def rigido(p,n): return np.repeat(quant(pesos_saia(np.asarray(p,float)[None])),n,0)   # objeto inteiro preso ao mesmo ponto da saia
ruido1=lambda n,s,sd,wrap=True:(lambda x:x/x.std())(gaussian_filter1d(np.random.default_rng(sd).normal(0,1,n),s,mode='wrap' if wrap else 'nearest'))
def mat_couro(nome,cores,tex='brown_leather',esc=1.,gasto=(.30,.19,.12),fg=.55,sujo=(.012,.008,.006),rug_=(.42,.72),risco=.5,esp=.42):
    """couro usado: grão escaneado, manchas de uso, cantos gastos, riscos e vincos escuros"""
    N=Nos(nome); uv=N.n('UVMap',uv_map='UV').outputs[0]; mp=N.n('Mapping'); mp.inputs['Scale'].default_value=(esc/DIM[tex],)*3; N.l(uv,mp.inputs[0]); u=mp.outputs[0]; co=N.at('rest'); import cv2; g=(cv2.imread(TX+tex+'_cor.jpg',0)/255.)**2.2; m0,s0=g.mean(),g.std(); bw=N.n('RGBToBW'); N.l(N.tex(TX+tex+'_cor.jpg',u),bw.inputs[0]); k=N.faixa(bw.outputs[0],m0-2.4*s0,m0+2.4*s0,0,1,False)
    a=N.mix(N.faixa(N.ruido(co,14,5,.62),.36,.66),(*cores[0],1),(*cores[1],1)); a=N.mix(N.faixa(N.ruido(co,38,6,.7),.56,.80,0,.8),a,(*cores[2],1)); a=N.mix(1.,a,N.mix(k,(.55,.55,.55,1),(1.40,1.40,1.40,1)),'MULTIPLY'); qn=N.at('quina','Fac'); rd=N.ruido(co,90,5,.68)
    a=N.mix(N.mat('MULTIPLY',N.faixa(qn,.10,.80),N.mat('MULTIPLY',N.faixa(rd,.34,.60),fg)),a,(*gasto,1)); a=N.mix(N.faixa(qn,-.10,-.80,0,.75),a,(*sujo,1)); st=N.n('Mapping'); st.inputs['Scale'].default_value=(1,1,.16); st.inputs['Rotation'].default_value=(.5,.3,.2); N.l(co,st.inputs[0]); ri=N.faixa(N.ruido(st.outputs[0],420,3,.6),.66,.74); a=N.mix(N.mat('MULTIPLY',ri,.45*risco),a,(*gasto,1))
    nm=N.n('NormalMap',uv_map='UV'); nm.inputs['Strength'].default_value=.55; N.l(N.tex(TX+tex+'_normal.jpg',u,False),nm.inputs['Color']); N.aj(Base_Color=a,Roughness=N.mat('ADD',N.faixa(N.ruido(co,26,5,.6),.3,.7,rug_[1],rug_[0]),N.mat('MULTIPLY',ri,.12*risco)),Specular_IOR_Level=esp); ant=nm.outputs[0]
    for h,dd,f in((N.ruido(co,44,5,.6),.0018,.22),(N.ruido(co,520,3,.6),.00025,.30),(ri,.0002,.25*risco)): x=N.n('Bump'); x.inputs['Distance'].default_value=dd; x.inputs['Strength'].default_value=f; N.l(h,x.inputs['Height']); N.l(ant,x.inputs['Normal']); ant=x.outputs[0]
    N.l(ant,N.b.inputs['Normal']); return N.m
def mat_metal(nome,cor=(.50,.36,.17),rug_=.38,escuro=(.05,.035,.02)):
    N=Nos(nome); co=N.at('rest'); g=N.faixa(N.ruido(co,70,5,.6),.22,.44); N.aj(Base_Color=N.mix(g,(*escuro,1),(*cor,1)),Metallic=N.faixa(g,0,.35,.55,1.),Roughness=N.faixa(N.ruido(co,220,4),.3,.7,rug_*.7,rug_*1.5)); N.relevo([(N.ruido(co,300,4),.0006,.35)]); return N.m
def mat_corda(nome='CordaLio',base=(.215,.155,.098),clara=(.450,.350,.235),funda=(.030,.019,.011)):
    # fibras torcidas dentro de cada perna da corda
    N=Nos(nome); co=N.at('rest'); s=N.at('s','Fac'); an=N.at('ang','Fac'); p=N.at('prof','Fac'); w=N.ruido(co,160,3,.6); f=N.mat('SINE',N.mat('ADD',N.mat('ADD',N.mat('MULTIPLY',an,15.),N.mat('MULTIPLY',s,1150.)),N.mat('MULTIPLY',w,9.))); f2=N.mat('SINE',N.mat('ADD',N.mat('ADD',N.mat('MULTIPLY',an,37.),N.mat('MULTIPLY',s,2650.)),N.mat('MULTIPLY',w,16.)))
    a=N.mix(N.faixa(N.ruido(co,30,5,.65),.35,.68),(*base,1),(*clara,1)); a=N.mix(N.faixa(p,.62,.05,0,.92),a,(*funda,1)); a=N.mix(N.faixa(f,-.2,-1.,0,.50),a,(*funda,1)); a=N.mix(N.faixa(f2,.3,1.,0,.30),a,(.44,.34,.22,1)); a=N.mix(N.faixa(N.ruido(co,7,3),.55,.75,0,.45),a,(.050,.033,.020,1)); N.aj(Base_Color=a,Roughness=.86,Specular_IOR_Level=.16,Sheen_Weight=.15); N.relevo([(f,.0008,.75),(f2,.0004,.5),(N.ruido(co,500,3),.0004,.4)]); return N.m
class Cordas:
    """cordas de três pernas torcidas, com fiapos; todas numa malha só"""
    def __init__(s): s.v=[];s.f=[];s.a=[];s.W=[];s.n=0;s.fv=[];s.fd=[];s.fr=[];s.fc=[]
    def corda(s,P,raio,W=None,pesos=None,passo=None,sd=0,lados=10,pelo=1.,folga=.0024,cor=(.33,.255,.165)):
        P=np.asarray(P,float); q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; n=max(int(q[-1]/folga),8); x=np.linspace(0,q[-1],n); P=np.stack([CS(q,P[:,c])(x) for c in range(3)],-1); T=nor(np.gradient(P,axis=0)); N_=np.zeros_like(P); a=np.array([.21,.93,.30]); N_[0]=nor(np.cross(T[0],a))
        for i in range(1,n): k=N_[i-1]-T[i]*(N_[i-1]@T[i]); N_[i]=k/np.linalg.norm(k)
        B=np.cross(T,N_); passo=passo or raio*7.2; r=np.random.default_rng(sd); f0=2*np.pi*x/passo+ruido1(n,60,sd+1,False)*.12; rp=raio*.535; rc=raio*.50; an=np.arange(lados)*2*np.pi/lados; Wp=quant(pesos(P)) if W is None else (np.broadcast_to(W,(n,W.shape[-1])))
        for k in range(3):
            f=f0+k*2*np.pi/3; C=P+(N_*np.cos(f)[:,None]+B*np.sin(f)[:,None])*rc; t=nor(np.gradient(C,axis=0)); u=nor(P-C); u=nor(u-t*(u*t).sum(1,keepdims=True)); w=np.cross(t,u); rr=rp*(1+.05*ruido1(n,8,sd*7+k,False))[:,None]*(1+.0*an); an0=np.arctan2(1,0)
            v=C[:,None]+(u[:,None]*np.cos(an)[None,:,None]+w[:,None]*np.sin(an)[None,:,None])*rr[...,None]; pf=(np.linalg.norm(v-P[:,None],axis=-1)-raio*.35)/(raio*.68); m=n*lados; s.v.append(v.reshape(-1,3)); s.f.append(grade(n,lados,True)+s.n); ei=np.broadcast_to(x[:,None],(n,lados)); s.a.append(np.stack([ei,np.broadcast_to(an[None],(n,lados)),np.clip(pf,0,1)],-1).reshape(-1,3)); s.W.append(np.repeat(Wp,lados,0)); s.n+=m
        m=int(q[-1]*2100*pelo); i=r.integers(1,n-1,m); f=r.uniform(0,2*np.pi,m); o=nor(N_[i]*np.cos(f)[:,None]+B[i]*np.sin(f)[:,None]); p=P[i]+o*raio*.86; d=nor(T[i]*r.choice([-1,1],m)[:,None]*r.uniform(.4,1.3,(m,1))+o*r.uniform(.15,1.,(m,1))+r.normal(0,.35,(m,3))); L=.0075*r.gamma(3,.33,m)[:,None]; s.fv.append(bez3(p,p+d*L*.4,p+d*L*.7+r.normal(0,.22,(m,3))*L,p+d*L+r.normal(0,.35,(m,3))*L-np.array([0,0,1.])*L*.25,5)); s.fd.append(Wp[i]); s.fr.append(r.uniform(.00005,.00011,m)); s.fc.append(np.asarray(cor)*r.uniform(.5,1.5,(m,1)))
        return P,T,Wp
    def borla(s,p,d,w,comp=.066,sd=0,raio=.0065):
        """arremate enrolado e borla na ponta p, direção d"""
        r=np.random.default_rng(sd); d=nor(d); a=nor(np.cross(d,[.3,1,.2])); b=np.cross(d,a); t=np.linspace(0,2*np.pi*5.2,110); s.corda(p[None]+(a*np.cos(t)[:,None]+b*np.sin(t)[:,None])*(raio*1.10)+d*(t/t[-1]*.0085-.003)[:,None],.0012,W=w[None],sd=sd+3,lados=6,pelo=.15,folga=.0012); n=430; f=r.uniform(0,2*np.pi,n); q=np.sqrt(r.uniform(0,1,n)); o=a*np.cos(f)[:,None]+b*np.sin(f)[:,None]; p0=p+o*(q*raio*.80)[:,None]+d*.002; L=(comp*r.uniform(.72,1.06,n))[:,None]; g=np.array([0,0,-1.]); e=nor(d*.45+g*.55); on=r.normal(0,.0016,(n,3)); s.fv.append(bez3(p0,p0+d*L*.30+o*(q*.0052)[:,None],p0+e*L*.68+o*(q*.0085)[:,None]+on,p0+e*L+o*(q*.0075)[:,None]+on*2.2+r.normal(0,.0012,(n,3)),7)[:, :]); s.fd.append(np.repeat(w[None],n,0)); s.fr.append(r.uniform(.00035,.00075,n)); s.fc.append(np.asarray((.38,.285,.180))*r.uniform(.45,1.45,(n,1)))
    def objeto(s,S,arm,nome,mat,matf):
        v=np.concatenate(s.v); F=np.concatenate(s.f); A=np.concatenate(s.a); W=np.concatenate(s.W); o=malha(nome,volta(v,W),[tuple(f) for f in F],S); me=o.data
        for k,x in(('s',A[:,0]),('ang',A[:,1]),('prof',A[:,2])): me.attributes.new(k,'FLOAT','POINT').data.foreach_set('value',x.astype('f'))
        me.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',v.astype('f').ravel()); me.materials.append(mat); poe_pesos(o,W,arm); [setattr(p,'use_smooth',True) for p in ()]; me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
        k=set(x.shape[1] for x in s.fv)
        for c in sorted(k):
            i=[j for j,x in enumerate(s.fv) if x.shape[1]==c]; Fi=Fios(3 if c==5 else 4); D=np.concatenate([s.fd[j] for j in i]); Fi.junta(np.concatenate([s.fv[j] for j in i]),np.concatenate([s.fr[j] for j in i]),np.concatenate([s.fc[j] for j in i]),np.arange(len(D)),.45); Fi.objeto(S,nome+('Pelos' if c==5 else 'Borlas'),D,arm,matf)
        return o
def folha_livre(S,arm,nome,v,mat,W,fecha=False,cen=None,esp=.0022,sub=1,uv=None,at={},peq=False):
    NS,NA=v.shape[:2]; L=np.linalg.norm(np.diff(v,axis=0),axis=-1); vv=np.concatenate([np.zeros((1,NA)),np.cumsum(L,0)]); u=np.concatenate([v,v[:,:1]],1) if fecha else v; M=np.linalg.norm(np.diff(u,axis=1),axis=-1); m=M.mean(0); uu=np.r_[0,np.cumsum(m)][None]; vv=np.c_[vv,vv[:,:1]] if fecha else vv; uv=np.stack(np.broadcast_arrays(uu,vv),-1) if uv is None else uv
    c=v.reshape(-1,3).mean(0) if cen is None else cen; n=normais(S,v,fecha,(c[0],c[1])); o,F=poe(S,arm,nome,v,uv,n,quant(W),mat,fecha,dict(barra=np.minimum(vv[:,:NA],vv[-1:,:NA]-vv[:,:NA]),**at),esp,sub,peq=peq); return o,n
# ---------------------------------------------------------------- faixa de pano
def monta_faixa(S,arm):
    ap=Apoio(('Tunica','SaiaFrente','SaiaTras','Galao0','Galao1'),1.0,1.17,36); T=mat_pano('FaixaLio','rough_linen',.8,((.078,.058,.042),(.150,.113,.082),(.240,.188,.139)),gasto=(.35,.28,.205),forca_gasto=.5,mancha=1.2,rel=1.1,veio=.7); g=lambda x:np.clip(x,0,1)**2*(3-2*np.clip(x,0,1))
    def camada(nome,a0,a1,zc,alt,lift,kf,sd,am=.0052,NS=70,fecha=False):
        NA=int((a1-a0)*2.9); al=np.linspace(a0,a1,NA,endpoint=not fecha); s=np.linspace(0,1,NS)[:,None]; w=fecha; n1=ruido1(NA,46,sd,w)*.42; n2=rug((NS,NA),(9,30),sd+1,w)*.16; n3=ruido1(NA,34,sd+2,w); n4=rug((NS,NA),(3.2,11),sd+3,w); Z=zc(al)+alt(al)*(s-.5)+ruido1(NA,24,sd+5,w)*.0011*(2*s-1); B=ap(al[None],Z); env=(np.clip(4*s*(1-s),0,1))**.33; x=s*kf+n1+n2; f=(np.abs(np.sin(np.pi*x)))**.72; r=B+.0012+lift(al)*env+(.0030+am*np.clip(.75+.32*n3,.35,1.4)*f+.0007*n4)*env; v=pos(al[None],Z,r); W=alisa_pesos(pesos_roupa(v.reshape(-1,3)),arestas(grade(NS,NA,fecha)),12); return folha_livre(S,arm,nome,v,T,W,fecha,(0,CY),.0020)
    camada('FaixaA',0,360,lambda a:1.076+.004*np.sin(np.radians(a*2+40)),lambda a:.066+0*a,lambda a:.0008+0*a,3.2,3,fecha=True)
    camada('FaixaB',-24,392,lambda a:np.interp(a,[-24,20,90,180,270,335,392],[1.108,1.121,1.119,1.122,1.119,1.103,1.098]),lambda a:.006+.043*g((a+25)/26)**.7*(1-.55*g((a-372)/20)),lambda a:.0046+.0070*(1-g((a-30)/70)),2.35,11,.0060)
# ---------------------------------------------------------------- cinto, argola, tira com ponteira, tiras de couro
def anel_tira(S,arm,nome,al,z,r,mat,larg,esp,uvk=1.,pesos=None,incl=0.,relevo=None):
    """tira de couro em volta do corpo"""
    P=pos(al,z,r); Nn=nor(dirr(al)+np.array([0,0,1.])*np.asarray(incl)[...,None] if np.ndim(incl) else dirr(al)+np.array([0,0,incl])); W=quant((pesos or pesos_roupa)(P)); return tira(S,arm,nome,P,Nn,np.arange(len(P)),W,mat,larg,esp,uvk,relevo=relevo)
def costura_tira(q,n,W,dono,fi,lado,rec=.06,cor=(.20,.15,.10),sd=0,passo=.0072,ponto=.0046,raio=.00042):
    # pespontos perto da borda de uma tira (q: grade da tira com 13 perfis)
    NA=q.shape[1]; j=3 if lado<0 else NA-4; P=q[1:-1,j]; nn=n[1:-1,6]; pontos_costura(P+nn*.0002,nn,(np.arange(1,len(q)-1)*NA+j),fi,passo,ponto,raio,cor,alt=.0007,sd=sd)
def monta_cinto(S,arm):
    ap=Apoio(('Tunica','SaiaFrente','SaiaTras','FaixaA','Galao2','Galao3'),.80,1.17,75); C=mat_couro('CintoLio',((.044,.025,.017),(.078,.045,.028),(.125,.074,.045)),gasto=(.24,.155,.10)); M=mat_metal('LataoLio'); F_=mat_metal('FerroLio',(.23,.20,.17),.42,(.03,.025,.02)); fi=Fios(5); out={}
    al=np.linspace(-172,190,700); r=ap(al,1.037)*.6+ap(al,1.028)*.4+.0028+np.clip((al-176)/8,0,1)*.0045; z=1.037+.004*np.sin(np.radians(al*1.+70))-.010*np.clip((abs(al)-110)/70,0,1); o,q,n,W=anel_tira(S,arm,'Cinto',al,z,r,C,.036,.0040,1.,None,.05); [costura_tira(q,n,W,None,fi,s,sd=3+s) for s in(-1,1)]; fi.objeto(S,'CintoCostura',W,arm,mat_fio('LinhaCouro',.05))
    # argola em D pendurada no cinto
    def arame(nome,P,raio,W,mat,fecha=False):
        n=len(P); T=nor(np.gradient(P,axis=0)); a=nor(np.cross(T,np.array([.1,.95,.2]))); b=np.cross(T,a); t=np.linspace(0,2*np.pi,14,endpoint=False); v=P[:,None]+(a[:,None]*np.cos(t)[None,:,None]+b[:,None]*np.sin(t)[None,:,None])*np.broadcast_to(raio,(n,))[:,None,None]; o=malha(nome,volta(v.reshape(-1,3),np.repeat(W[None],n*14,0)),[tuple(f) for f in grade(n,14,True)],S); o.data.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',v.reshape(-1,3).astype('f').ravel()); o.data.materials.append(mat); poe_pesos(o,np.repeat(W[None],n*14,0),arm); o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),bool)); return o
    def local(a0,z0,r0,P,inc=0.): d=dirr(a0); t=np.array([np.cos(np.radians(a0)),np.sin(np.radians(a0)),0]); c=pos(a0,z0,r0); return c+P[...,:1]*t+P[...,1:2]*nor(d+np.array([0,0,inc]))+P[...,2:3]*np.array([0,0,1.])
    a0=-19.; r0=float(ap(a0,1.02))+.0095; w0=rigido(pos(a0,1.02,r0),1)[0]; t=np.linspace(-np.pi*1.02,.02*np.pi,46); D=np.stack([.0215*np.cos(t),.004-.010*np.sin(t)*np.sin(t)*0+.0035*np.sin(t),.0225*np.sin(t)*1.05-.002],-1); D=np.concatenate([D,np.stack([np.linspace(.0215,-.0215,14)[1:],0*np.linspace(0,1,13)+.004,0*np.linspace(0,1,13)-.002],-1)]); arame('ArgolaD',local(a0,1.022,r0,D),.0021,w0,F_)
    tt=np.linspace(-1.9,1.9,40); L=np.stack([0*tt,.0042*np.cos(tt)-.0015,.0255*np.sin(tt)/np.sin(1.9)*.80+.012],-1); P=local(a0,1.022,r0,L); tira(S,arm,'ArgolaPassante',P,nor(np.gradient(np.gradient(P,axis=0),axis=0)*-1+dirr(a0)*1e-6),np.zeros(40,int),w0[None],C,.017,.0022,1.)
    # tira de couro caindo do cinto, com ponteira de latão
    def pende(nome,a0,z0,z1,larg,mat,esp=.0030,giro=0.,ponta=False,da=0.,sd=0):
        z=np.linspace(z0,z1,70); a=a0+da*(z0-z)/(z0-z1); r=np.maximum.accumulate(ap(a,z))*.75+ap(a,z)*.25+.0045; P=pos(a,z,r)+dirr(a)*(.0016*np.sin((z-z0)*60+sd))[:,None]; Wp=quant(pesos_saia(P)); lg=np.full(70,larg)
        if ponta: k=np.clip((z-z1)/.030,0,1); lg=larg*np.minimum(1.,(.12+.88*k**.62)); 
        T=nor(dirr(a)+np.cross(dirr(a),[0,0,1.])*giro); return tira(S,arm,nome,P,T,np.arange(70),Wp,mat,lg,esp,1.),P,Wp,T
    (o,q,n,W),P,Wp,T=pende('TiraPonteira',24.,1.050,.892,.0350,C,sd=1); f2=Fios(5); [costura_tira(q,n,W,None,f2,s,sd=13+s) for s in(-1,1)]; f2.objeto(S,'TiraCostura',W,arm,bpy.data.materials['LinhaCouro'])
    z=np.linspace(.897,.848,40); r=float(np.max(ap(24.,np.linspace(.85,.90,9))))+.0062; k=np.clip((z-.848)/.026,0,1); tira(S,arm,'Ponteira',pos(24.,z,r+0*z),np.repeat(dirr(24.)[None],40,0),np.zeros(40,int),rigido(pos(24.,.89,r),1),M,.0375*np.minimum(1.,.10+.90*k**.60),.0040,1.,relevo=lambda s,x:-.0010*np.exp(-((np.abs(x)-.0135)/.0012)**2)*np.clip((s-.004)/.003,0,1))
    (o,q,n,W),P,Wp,T=pende('TiraCurta',-31.,1.050,.955,.030,C,.0028,sd=4)
    # pingente de osso no cordão
    a0=-33.; z0=.953; r0=float(ap(a0,.93))+.0075; w0=rigido(pos(a0,z0,r0),1)[0]; O=mat_osso()
    def lasca(nome,zc,xc,lx,lz,esp,giro,bico):
        ns,na=26,28; u=np.linspace(-1,1,ns)[:,None]; th=np.arange(na)*2*np.pi/na; e=np.sqrt(np.clip(1-np.abs(u)**(2.6 if bico else 2.1),0,1)); lar=lx*(1-.35*u*bico)*e; X=lar*np.cos(th)[None]; Y=esp*e**.6*np.sin(th)[None]+.0012*np.sin(u*3); Z=lz*u+0*X; c,s_=np.cos(giro),np.sin(giro); Q=np.stack([xc+X*c-Z*s_,Y,zc-z0+X*s_+Z*c],-1); v=local(a0,z0,r0,Q); folha_livre(S,arm,nome,v,O,np.repeat(w0[None],ns*na,0),True,v.reshape(-1,3).mean(0),.0001,1)
    lasca('PingenteA',.915,-.002,.0085,.0125,.0030,.08,0.); lasca('PingenteB',.878,.003,.0078,.0235,.0026,.20,1.); k=np.linspace(0,1,24); P=local(a0,z0,r0,np.stack([-.004+.006*k,.002+0*k,.085-.150*k],-1)); K=Cordas(); K.corda(P,.0011,W=w0[None],sd=5,lados=6,pelo=.3,folga=.0016,cor=(.08,.055,.035)); K.objeto(S,arm,'PingenteCordao',mat_corda('CordaoLio',(.060,.040,.026),(.12,.085,.055),(.012,.008,.005)),mat_fio('FioCordao',.05))
def mat_osso():
    N=Nos('OssoLio'); co=N.at('rest'); a=N.mix(N.faixa(N.ruido(co,70,5,.65),.35,.68),(.42,.33,.21,1),(.60,.51,.36,1)); a=N.mix(N.faixa(N.ruido(co,190,4,.7),.60,.74,0,.7),a,(.16,.10,.055,1)); a=N.mix(N.faixa(N.at('quina','Fac'),-.1,-.8,0,.6),a,(.10,.065,.035,1)); N.aj(Base_Color=a,Roughness=.42,Specular_IOR_Level=.45,Subsurface_Weight=.08); N.relevo([(N.ruido(co,150,5),.0006,.4)]); return N.m
# ---------------------------------------------------------------- cordas da cintura, nós da frente e das costas
def suave(P,n=400,s=2.):
    P=np.asarray(P,float); q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; x=np.linspace(0,q[-1],n); return gaussian_filter1d(np.stack([PI(q,P[:,c])(x) for c in range(3)],-1),s,axis=0,mode='nearest')
def monta_cordas(S,arm):
    ap=Apoio(('Tunica','SaiaFrente','SaiaTras','FaixaA','FaixaB','Cinto','Galao2','Galao3'),.60,1.17,115); K=Cordas(); R=.0070; al=np.linspace(-180,180,721); ang=lambda a:np.radians(a)
    def volta_(zf,sobe,rr,sd,w=.0012): z=np.interp(al,[-180,-120,-60,0,60,120,180],zf)+ruido1(721,30,sd)*w; r=gaussian_filter1d(np.maximum(ap(al,z),gaussian_filter1d(ap(al,z),9,mode='wrap')),5,mode='wrap')+rr*.86+sobe; return pos(al,z,r),r,z
    L1,r1,z1=volta_([1.100,1.099,1.097,1.094,1.097,1.100,1.100],0,R,2); L2,r2,z2=volta_([1.047,1.052,1.060,1.061,1.064,1.056,1.047],0,R,5)
    L3,r3,z3=volta_([.958,.985,1.012,.968,.955,.972,.958],0,R*.93,8,.0022); [K.corda(P,x,pesos=f,sd=s) for P,x,f,s in((L1,R,pesos_roupa,11),(L2,R,pesos_roupa,12),(L3,R*.93,lambda p:pesos_saia(p),13))]
    # segunda perna da volta de cima, só na frente: cruza por cima da faixa
    a=np.linspace(-34,22,120); z=np.interp(a,[-34,-22,-8,6,22],[1.092,1.101,1.109,1.104,1.095]); K.corda(pos(a,z,ap(a,z)+R*.9+.010*np.sin(np.clip((a+34)/56,0,1)*np.pi)**.7),R*.97,pesos=pesos_roupa,sd=14)
    def no(a0,zc,meio,pontas,sd,turco=False):
        """nó: voltas que abraçam as duas cordas e duas pontas pendentes com borla"""
        r0=float(np.max(ap(a0,np.linspace(zc-.03,zc+.03,9)))); w=quant(pesos_roupa(pos(np.array([a0]),zc,r0)))[0]; d=dirr(a0); t_=np.array([np.cos(ang(a0)),np.sin(ang(a0)),0]); U=np.array([0,0,1.]); c=pos(a0,zc,r0); loc=lambda x,y,z:c+np.asarray(x)[...,None]*t_+np.asarray(y)[...,None]*d+np.asarray(z)[...,None]*U
        for k,(x0,inc,h) in enumerate(((-.0075,.30,meio),(.0070,.16,meio*.95))):   # duas voltas inclinadas
            f=np.linspace(-.6*np.pi,1.6*np.pi,90); K.corda(loc(x0+inc*h*np.sin(f)+.001*np.cos(2*f),.0075+.0150*np.cos(f)*1.+.002*k,h*np.sin(f)),R*.93,W=w[None],sd=sd+k,folga=.0018)
        if turco: f=np.linspace(0,2*np.pi*1.9,150); K.corda(loc(.0185*np.cos(f),.021+.0035*np.sin(3*f),.0150*np.sin(f)+.003),R*.90,W=w[None],sd=sd+5,folga=.0018)
        else: f=np.linspace(-.35*np.pi,1.15*np.pi,80); K.corda(loc(.0185*np.cos(f)+.001,.0225+.002*np.sin(2*f),.0135*np.sin(f)+.004),R*.92,W=w[None],sd=sd+5,folga=.0018)
        for j,(xs,zs,comp) in enumerate(pontas):
            zs=np.asarray(zs); xs=np.asarray(xs); zz=np.linspace(zs[0],zs[-1],80); xx=PI(-zs,xs)(-zz); aa=a0+np.degrees(xx/.17); lim=ap(aa,np.maximum(zz,.62)); lim=gaussian_filter1d(np.maximum(lim,gaussian_filter1d(lim,6,mode='nearest')),4,mode='nearest'); rr=np.maximum.accumulate(np.maximum(lim*0+r0*.985,np.minimum(lim,r0+.05)))+R*.9+.006*np.exp(-(zc-zz)/.03)+.0020*np.sin(zz*46+j*2)+(.0125 if j else 0)*np.exp(-((zz-.955)/.05)**2); C=c*[1,1,0]-d*r0; P=C+d*rr[:,None]+t_*xx[:,None]+U*zz[:,None]; P=suave(P,160,2.); pw=quant(pesos_saia(np.c_[pos(np.full(160,a0),P[:,2],.17)])); mt=np.clip((zc-.02-P[:,2])/.10,0,1)[:,None]; W=quant(w[None]*(1-mt)+pw*mt); Q,T,_=K.corda(P,R*.97,W=None,pesos=lambda p,W=W,P=P:W[cKDTree(P).query(p)[1]],sd=sd+20+j); K.borla(Q[-1],T[-1],W[-1],comp,sd+30+j,R)
    no(-2.,1.078,.0265,(((-.004,-.016,-.024,-.034,-.040),(1.066,.985,.91,.82,.757),.068),((.008,-.002,-.010,.000,.010),(1.066,1.0,.955,.90,.858),.082)),40)
    no(174.,1.062,.0250,(((-.002,-.004,-.003,.002,.004),(1.05,.99,.95,.90,.850),.066),((.006,.010,.016,.026,.030),(1.05,.97,.92,.84,.782),.070)),60,True)
    # corda fina que desce da volta de cima e segura a de baixo (lado direito dele)
    a0=-40.; z=np.linspace(1.112,.985,90); r=ap(np.full(90,a0),z); r=np.maximum(gaussian_filter1d(r,4,mode='nearest'),r)+.0085+.0085*np.exp(-((z-1.095)/.010)**2)+.0075*np.exp(-((z-1.060)/.010)**2)+.010*np.exp(-((z-1.004)/.013)**2); P=pos(a0+2.5*np.sin((1.11-z)*22),z,r); K.corda(P,.0046,pesos=lambda p:pesos_roupa(p),sd=81,pelo=.7)
    f=np.linspace(0,2*np.pi*2.1,130); c=pos(a0,1.003,float(ap(a0,1.0))+.0085); d=dirr(a0); K.corda(c+np.outer(np.cos(f)*.0118,d)+np.outer(np.sin(f)*.0118,[0,0,1.])+np.outer((f/f[-1]-.5)*.015,[np.cos(ang(a0)),np.sin(ang(a0)),0]),.0044,W=quant(pesos_saia(c[None])),sd=82,pelo=.6,folga=.0016)
    K.objeto(S,arm,'Cordas',mat_corda(),mat_fio('FioCorda',.15))
# ---------------------------------------------------------------- bolsas, saco, frasco e alça a tiracolo
def base_local(a0,z0,r0,giro=0.):
    a=np.radians(a0+giro); d=np.array([np.sin(a),-np.cos(a),0]); t=np.array([np.cos(a),np.sin(a),0]); c=pos(a0,z0,r0); return lambda Q:c+Q[...,:1]*t+Q[...,1:2]*d+Q[...,2:3]*np.array([0,0,1.])
def bolsinha(S,arm,nome,a0,zt,r0,R,H,mat,perfil,w,sd=0,prof=.74,np_=11,franz=.34,caido=0.,col=.30,NA=300,NS=190,esp=.0018,torto=0.):
    """saquinho de cordão: corpo cheio, pregas que saem do gargalo e boca franzida. zt: altura do gargalo"""
    s=np.linspace(0,1,NS)[:,None]; th=np.arange(NA)[None]*2*np.pi/NA; hs,rs=zip(*perfil); rs=[x*R/max(rs) for x in rs]; L=np.r_[0,np.cumsum(np.hypot(np.diff(hs),np.diff(rs)))]; L/=L[-1]; h=PI(L,hs)(s); r=PI(L,rs)(s); g=np.random.default_rng(sd); f0=ruido1(NA,9,sd+1)*.35; g1=ruido1(NA,NA/np_/3.2,sd+7); pre=np.clip(.5+.38*g1[None]*1.2,0,1)**.8*np.ones((NS,1)); k=np.exp(-((h+.0)/.028)**2)*np.where(h<0,1,1.); boca=np.clip(h/.018,0,1); q=r*(1-.44*(1-pre)*np.exp(np.minimum(h,0)/.20)*np.clip(1-h/.05,0,1)+boca*franz*(pre-.45)); q=q*(1+(.050*rug((NS,NA),(15,24),sd+2,True)+.018*rug((NS,NA),(5,9),sd+4,True))*np.clip(-h/.25,0,1)); x=q*np.cos(th); y=q*np.sin(th)*prof; y=np.where(y<0,y*.55,y); z=h*H+0*th; z=z+caido*np.clip(-h,0,1)*0-.006*np.cos(th)*np.clip(-h-.6,0,1); x=x+torto*np.clip(-h,0,1)**1.4+.004*np.sin(h*4)
    B=base_local(a0,zt,r0); v=B(np.stack([x,y,z],-1)); W=np.repeat(w[None],NS*NA,0); o,n=folha_livre(S,arm,nome,v,mat,W,True,v.reshape(-1,3).mean(0),esp,1,peq=True); return v,n,B
def caixa(S,arm,nome,a0,zc,r0,lx,ly,lz,mat,mab,fi,w,giro=0.,sd=0,aba=.62,e=5.,metal=None,NA=260):
    """bolsa de couro em caixa com aba, pespontos, passador e botão"""
    B=base_local(a0,zc,r0,giro); th=np.arange(NA)*2*np.pi/NA; sg=lambda c,p:np.sign(c)*np.abs(c)**p; cx,cy=sg(np.cos(th),2/e),sg(np.sin(th),2/e); ry=.0105; k=np.linspace(0,np.pi/2,9); alt=np.r_[-lz+ry*(1-np.cos(k))*1. if False else -lz+ry*(1-np.sin(np.pi/2-k)),np.linspace(-lz+ry,lz-ry,60)[1:-1],lz-ry*(1-np.sin(np.pi/2-k[::-1]))]; ins=np.r_[ry*(1-np.sin(k)),np.zeros(58),ry*(1-np.sin(k[::-1]))]; al_=[];
    fr=np.r_[np.linspace(.02,1,10)[:-1]]; NS=len(alt); X=(lx-ins)[:,None]*cx[None]; Y=(ly-ins)[:,None]*cy[None]; Z=np.repeat(alt[:,None],NA,1); g0=np.stack([X,Y,Z],-1); bx=np.stack([g0[0]*[f,f,1] for f in fr]); tx=np.stack([g0[-1]*[f,f,1] for f in fr[::-1]]); Q=np.concatenate([bx,g0,tx]); u=Q[...,2]/lz; bj=(1-np.clip(np.abs(u),0,1)**2.2); Q[...,1]*=1+.10*bj; Q[...,0]*=1+.035*bj; Q[...,1]+=.0016*rug(Q.shape[:2],(12,16),sd,True)*.6; Q[...,0]+=.0010*rug(Q.shape[:2],(12,16),sd+1,True)*.6; Q[...,2]+=-.0035*np.cos(np.pi*np.clip(Q[...,0]/lx,-1,1)/2)*(u<-.5)
    v=B(Q); W=np.repeat(w[None],len(v)*NA,0); folha_livre(S,arm,nome,v,mat,W,True,v.reshape(-1,3).mean(0),.0004,1,peq=True)
    n0=normais(S,v,True,tuple(v.reshape(-1,3).mean(0)[:2])); F1=Fios(5); jj=[int(np.argmin(np.abs((th-a+np.pi)%(2*np.pi)-np.pi))) for a in(np.radians(47),np.radians(133))]; nl=np.arange(12,len(v)-14)
    for j_ in jj: ii=nl*NA+j_; pontos_costura(v.reshape(-1,3)[ii]+n0.reshape(-1,3)[ii]*.0006,n0.reshape(-1,3)[ii],ii,F1,.0068,.0046,.00042,(.32,.235,.15),alt=.0008,sd=sd+11+j_)
    F1.objeto(S,nome+'CosturaLado',W,arm,bpy.data.materials.get('LinhaCouro') or mat_fio('LinhaCouro',.05))
    # aba: sai de trás, passa por cima e desce na frente com cantos redondos
    frente=lambda xx,zz:ly*(1-np.abs(np.clip(xx/lx,-1,1))**e)**(1/e)*(1+.10*(1-np.clip(np.abs(zz/lz),0,1)**2.2)); L1=2*ly*.96; L2=2*lz*aba; tot=L1+L2; ns,na=110,80; s=np.linspace(0,1,ns)[:,None]*tot; m=np.linspace(-1,1,na)[None]; cai=np.clip((s-L1)/L2,0,1); lg=(lx+.0022)*np.where(cai>.55,(1-np.clip((cai-.55)/.45,0,1)**2.6*.62),1.); x=m*lg; ro=.010; yt=-ly*.96+s; zt=lz+.0024+.0016*np.cos(m*np.pi/2); topo=s<L1-ro; arc=np.clip((s-(L1-ro))/(ro*np.pi/2),0,1)*np.pi/2; de=np.clip(s-(L1-ro)-ro*np.pi/2,0,None); z=np.where(topo,zt,zt-ro+ro*np.cos(arc)-de); yf=frente(x,z)+.0030+.0016*np.sin(np.pi*cai)*np.cos(m*np.pi/2); y=np.where(topo,yt,(ly-ro+ro*np.sin(arc))*(1-np.clip(de/.012,0,1))+yf*np.clip(de/.012,0,1)); y=np.maximum(y,np.where(topo,-9,np.where(de>0,yf,-9))); z=np.where(de>0,z+.003*np.cos(m*np.pi)*cai,z); A=np.stack(np.broadcast_arrays(x,y,z),-1); A=gaussian_filter1d(A,1.6,axis=0,mode='nearest'); va=B(A)
    Wa=np.repeat(w[None],ns*na,0); o,n=folha_livre(S,arm,nome+'Aba',va,mab,Wa,False,B(np.array([[0.,0,-.02]]))[0],.0030,1); o.modifiers['Espessura'].offset=0.
    # pespontos: beira da aba e contorno do corpo
    F0=Fios(5); j=4; kz=int(np.argmin(abs(s[:,0]-(L1+.004)))); cam_=[(i,j) for i in range(kz,ns-4)]+[(ns-5,q) for q in range(j,na-j)]+[(i,na-1-j) for i in range(ns-5,kz,-1)]; ii=np.array([a*na+b for a,b in cam_]); nn=n.reshape(-1,3)[ii]; nn=nn*np.sign((nn*(B(np.array([[0.,1,0]]))[0]-B(np.array([[0.,0,0]]))[0])).sum(1).mean()); pontos_costura(va.reshape(-1,3)[ii]+nn*.0017,nn,ii,F0,.0062,.0040,.00040,(.34,.25,.16),alt=.0007,sd=sd+3); F0.objeto(S,nome+'Costura',Wa,arm,bpy.data.materials['LinhaCouro'] if bpy.data.materials.get('LinhaCouro') else mat_fio('LinhaCouro',.05))
    # passador do meio e botão
    zz=np.linspace(.30*lz,lz*(1-2*aba)-.020,40); P=B(np.stack([0*zz,frente(0*zz,zz)+.0062-.0010*np.linspace(0,1,40),zz],-1)); D=B(np.array([[0.,1,0]]))[0]-B(np.array([[0.,0,0]]))[0]; kk=np.clip((zz-zz[-1])/.012,0,1); tira(S,arm,nome+'Fecho',P,np.repeat(D[None],40,0),np.zeros(40,int),w[None],mab,.0165*np.minimum(1.,.25+.75*kk**.6),.0030,1.); pz=np.linspace(-.0135,.0135,30); zc_=lz*(1-2*aba)-.004; P=B(np.stack([pz,frente(0*pz,0*pz+zc_)+.0040+.0062*np.sqrt(np.clip(1-(pz/.0137)**4,0,1)),0*pz+zc_],-1)); tira(S,arm,nome+'Passador',P,nor(np.gradient(np.gradient(P,axis=0),axis=0)*-1+D*2e-5),np.zeros(30,int),w[None],mab,.0075,.0020,1.)
    if metal:
        ns_,na_=12,24; f=np.linspace(0,np.pi/2,ns_)[:,None]; t=np.arange(na_)*2*np.pi/na_; q=np.stack(np.broadcast_arrays(.0042*np.cos(f)*np.cos(t)[None],.0026*np.sin(f),.0042*np.cos(f)*np.sin(t)[None]),-1); q=q+np.array([0,float(frente(np.array(0.),np.array(zz[-1]+.012)))+.0082,zz[-1]+.012]); folha_livre(S,arm,nome+'Botao',B(q),metal,np.repeat(w[None],ns_*na_,0),True,B(np.array([[0.,-.01,zz[-1]+.012]]))[0],.0001,1)
    return B,frente
def monta_bolsas(S,arm):
    ap=Apoio(('Tunica','SaiaFrente','SaiaTras','FaixaA','FaixaB','Cinto'),.70,1.17,95); mat_fio('LinhaCouro',.05); M=mat_metal('LataoLio')
    Cv=mat_couro('CouroVermelho',((.058,.031,.020),(.108,.059,.037),(.172,.101,.064)),'brown_leather',.8,(.30,.195,.130),.65,rug_=(.52,.84),risco=0.,esp=.36); Ce=mat_couro('CouroEscuro',((.034,.018,.013),(.062,.034,.022),(.105,.060,.038)),gasto=(.26,.155,.095),fg=.65,risco=.15); Sc=mat_pano('SacoLio','rough_linen',1.,((.140,.104,.066),(.232,.179,.116),(.345,.278,.192)),gasto=(.44,.365,.265),forca_gasto=.4,sujo=(.085,.055,.030),rel=1.1); K=Cordas(); f2=Fios(5)
    # bolsinha de couro (frente esquerda dele)
    a0=55.; zt=1.040; r0=float(np.max(ap(np.linspace(a0-9,a0+9,7),1.0)))+.022; w=rigido(pos(a0,1.0,r0),1)[0]; PF=[(-1.,.004),(-.985,.022),(-.90,.038),(-.70,.0470),(-.48,.0470),(-.26,.0375),(-.09,.0215),(0,.0140),(.07,.0165),(.18,.0245),(.27,.0290)]
    v,n,B=bolsinha(S,arm,'BolsaCordao',a0,zt,r0+.006,.056,.112,Cv,PF,w,3,.80,12); f=np.linspace(0,2*np.pi*2.4,150); K.corda(B(np.stack([.0188*np.cos(f),.0188*np.sin(f)*.80,.0038*(f/f[-1]-.5)*2],-1)),.0023,W=w[None],sd=91,lados=8,pelo=0,folga=.0014)
    for x0,x1,sd in((-.010,-.026,1),(.011,.030,2)): q=np.linspace(0,1,50); P=B(np.stack([x0+(x1-x0)*q**.8,.016*(1-q)+.004-.018*q+.010*np.sin(q*np.pi),.002+.052*q+.004*np.sin(q*9+sd)],-1)); K.corda(P,.0018,W=w[None],sd=92+sd,lados=8,pelo=0,folga=.0014)
    q=np.linspace(0,1,50); K.corda(B(np.stack([.004+.022*q,.0165+.020*np.sin(q*2.4),-.002-.046*q],-1)),.0017,W=w[None],sd=96,lados=8,pelo=0,folga=.0014)
    # saco de linho cru (frente direita dele)
    a0=-66.; zt=.985; r0=float(np.max(ap(np.linspace(a0-9,a0+9,7),.95)))+.026; w=rigido(pos(a0,.94,r0),1)[0]; PF=[(-1.,.004),(-.99,.018),(-.92,.032),(-.74,.0425),(-.52,.0430),(-.28,.0340),(-.10,.0200),(0,.0132),(.06,.0150),(.14,.0205),(.19,.0235)]
    v,n,B=bolsinha(S,arm,'SacoLinho',a0,zt,r0+.007,.056,.122,Sc,PF,w,17,.86,14,.40,torto=-.010); f=np.linspace(0,2*np.pi*3.2,190); K.corda(B(np.stack([.0174*np.cos(f),.0174*np.sin(f)*.86,.0062*(f/f[-1]-.5)*2],-1)),.0021,W=w[None],sd=101,lados=8,pelo=.1,folga=.0014)
    for x0,sd in((-.010,1),(.010,2)): q=np.linspace(0,1,50); K.corda(B(np.stack([x0+.006*q*sd,.010-.022*q+.012*np.sin(q*np.pi),.004+.072*q],-1)),.0019,W=w[None],sd=102+sd,lados=8,pelo=.1,folga=.0014)
    # frasco de vidro verde preso por tiras
    a0=-47.; zc=.925; Rv=.0275; r0=float(np.max(ap(np.linspace(a0-7,a0+7,5),zc)))+Rv*.86; w=rigido(pos(a0,zc,r0),1)[0]; B=base_local(a0,zc,r0); h,r=zip(*[(-.0262,.001),(-.0262,.010),(-.0235,.0165),(-.014,.0250),(0,.0280),(.013,.0248),(.021,.0170),(.0255,.0112),(.031,.0098),(.040,.0098),(.0425,.0120),(.0455,.0122),(.0470,.0100),(.0470,.0070)]); L=np.r_[0,np.cumsum(np.hypot(np.diff(h),np.diff(r)))]; s=np.linspace(0,L[-1],110); th=np.arange(72)*2*np.pi/72; hh,rr=PI(L,h)(s),PI(L,r)(s); v=B(np.stack([rr[:,None]*np.cos(th),rr[:,None]*np.sin(th),np.repeat(hh[:,None],72,1)],-1))
    N=Nos('VidroVerde'); co=N.at('rest'); g=N.ruido(co,60,4); N.aj(Base_Color=N.mix(N.faixa(g,.35,.7),(.010,.030,.016,1),(.030,.070,.036,1)),Roughness=N.faixa(N.ruido(co,140,4),.4,.75,.05,.28),Specular_IOR_Level=.6,Transmission_Weight=.35,Coat_Weight=.6,Coat_Roughness=.04); N.relevo([(N.ruido(co,45,2),.0010,.25)]); folha_livre(S,arm,'Frasco',v,N.m,np.repeat(w[None],110*72,0),True,B(np.zeros((1,3)))[0],.0001,1)
    N=Nos('Rolha'); co=N.at('rest'); N.aj(Base_Color=N.mix(N.faixa(N.voro(co,420),.2,.6),(.10,.055,.028,1),(.30,.185,.100,1)),Roughness=.85); hh,rr=np.array([.044,.056,.0575,.0578]),np.array([.0080,.0088,.0070,.0005]); hh=np.interp(np.linspace(0,3,24),range(4),hh); rr=np.interp(np.linspace(0,3,24),range(4),rr); v=B(np.stack([rr[:,None]*np.cos(th),rr[:,None]*np.sin(th),np.repeat(hh[:,None],72,1)],-1)); folha_livre(S,arm,'FrascoRolha',v,N.m,np.repeat(w[None],24*72,0),True,B(np.zeros((1,3)))[0],.0001,1)
    f=np.linspace(0,2*np.pi,90); D=lambda P:nor(P-B(np.zeros((1,3)))); P=B(np.stack([.0292*np.cos(f),.0292*np.sin(f),.0015*np.sin(f*2)-.002],-1)); tira(S,arm,'FrascoTiraA',P,D(P),np.zeros(90,int),w[None],Ce,.0090,.0018,1.)
    for sg_,nm in((1,'B'),(-1,'C')): f=np.linspace(-.62*np.pi,.36*np.pi,70); P=B(np.stack([sg_*.0080+.0*f,.0293*np.cos(f),.0293*np.sin(f)],-1)); P[-14:]=P[-14:]; tira(S,arm,'FrascoTira'+nm,P,D(P),np.zeros(70,int),w[None],Ce,.0080,.0018,1.)
    f=np.linspace(0,2*np.pi,60); P=B(np.stack([.0125*np.cos(f),.0125*np.sin(f),0*f+.0305],-1)); tira(S,arm,'FrascoTiraD',P,nor(P-B(np.array([[0,0,.0305]]))),np.zeros(60,int),w[None],Ce,.0085,.0020,1.); q=np.linspace(0,1,60); P=B(np.stack([.004+.008*np.sin(q*3),.0155-.030*q+.016*np.sin(q*np.pi),.030+.092*q],-1)); tira(S,arm,'FrascoTiraE',P,nor(np.repeat((B(np.array([[0,1.,0]]))-B(np.zeros((1,3)))),60,0)+np.array([0,0,.2])),np.zeros(60,int),w[None],Ce,.0110,.0022,1.)
    # caixa do quadril direito e bolsa grande atrás do quadril esquerdo
    a0=-93.; r0=float(np.max(ap(np.linspace(a0-9,a0+9,7),1.0)))+.0265; w=rigido(pos(a0,1.0,r0),1)[0]; caixa(S,arm,'CaixaDireita',a0,1.000,r0,.0390,.0245,.0600,Cv,Ce,f2,w,0.,31,.50,metal=M); BD=base_local(a0,1.0,r0)
    for sx in(-1,1): z=np.linspace(-.02,.058,40); P=BD(np.stack([0*z+sx*.022,-.0245-.0035+0*z+.0,z],-1)); tira(S,arm,'CaixaDireitaLaco%d'%(sx>0),P,np.repeat((BD(np.array([[0,1.,0]]))-BD(np.zeros((1,3)))),40,0),np.zeros(40,int),w[None],Ce,.016,.0026,1.)
    a0=122.; r0=float(np.max(ap(np.linspace(a0-14,a0+14,9),.965)))+.0330; w=rigido(pos(a0,.965,r0),1)[0]; caixa(S,arm,'BolsaAlca',a0,.9650,r0,.0620,.0300,.0610,Cv,Ce,f2,w,-6.,41,.42,metal=M)
    K.objeto(S,arm,'BolsasCordoes',mat_corda('CordaoCouro',(.070,.038,.022),(.135,.078,.045),(.012,.007,.004)),mat_fio('FioCordao',.05))
# ---------------------------------------------------------------- alça a tiracolo
def monta_alca(S,arm):
    # laço de couro num plano só: ombro direito -> peito -> bolsa atrás do quadril esquerdo -> costas -> ombro direito
    C=mat_couro('AlcaLio',((.050,.028,.019),(.088,.050,.032),(.140,.082,.051)),gasto=(.27,.17,.11)); M=mat_metal('LataoLio'); bs=[bv_(*cam(n)[:2]) for n in('Tunica','SaiaFrente','SaiaTras','FaixaA','FaixaB','Galao0','Galao1','Cinto')]+[bv_(CBv,TC)]; cp=np.load(RAIZ+'cap_j0.npz')
    O=np.array([-.092,-.030,1.492]); Q=np.array([.172,-.012,1.055]); e=nor(Q-O); yv=np.array([0,1.,0]); c=O+(Q-O)*.5; lad=np.linalg.norm(Q-O)/2; th=np.radians(np.arange(0,360,1.)); R=np.zeros(360)
    for i,t in enumerate(th):
        d=V(e*np.cos(t)-yv*np.sin(t)); o=V(c)+d*.6                      # 0 = quadril esquerdo, 90 = frente, 180 = ombro direito, 270 = costas
        for b in bs:
            h=b.ray_cast(o,-d,.62)
            if h[0] is not None: R[i]=max(R[i],.6-h[3])
    X=np.stack([R*np.cos(th),R*np.sin(th)],1); from scipy.spatial import ConvexHull; H=X[ConvexHull(X).vertices]; a=np.arctan2(H[:,1],H[:,0])%(2*np.pi); k=np.argsort(a); H=H[k]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[H,H[:1]],axis=0),axis=1))]; n=900; s=np.linspace(0,q[-1],n,endpoint=False); P=np.stack([np.interp(s,q,np.r_[H[:,j],H[0,j]]) for j in(0,1)],1); P=gaussian_filter1d(P,10,axis=0,mode='wrap'); T=nor(np.roll(P,-1,0)-np.roll(P,1,0)); N2=np.stack([T[:,1],-T[:,0]],1); N2*=np.sign((N2*P).sum(1).mean()); P=P+N2*.0042; A3=lambda p:c+p[:,:1]*e-p[:,1:]*yv; N3=nor(N2[:,:1]*e-N2[:,1:]*yv); P3=A3(P); an=np.degrees(np.arctan2(P[:,1],P[:,0]))%360
    o0=int(np.argmin(abs(an-30))); o1=int(np.argmin(abs(an-326))); P3,N3,an=[np.roll(x,-o0,0) for x in(P3,N3,an)]; m=(o1-o0)%n; P3,N3,an=P3[:m],N3[:m],an[:m]
    # embaixo do capuz a alça afunda o que for preciso para não marcar o pano
    from scipy.ndimage import maximum_filter1d
    q=np.load(RAIZ+'cam_Capuz.npz')['v']; bc=bv_(q.reshape(-1,3),grade(q.shape[0],q.shape[1],True)); Bn=nor(np.cross(nor(np.gradient(P3,axis=0)),N3)); nd=np.zeros(len(P3))
    for i in range(len(P3)):
        for w_ in(-.023,-.012,0,.012,.023):
            h=bc.ray_cast(V(P3[i]+Bn[i]*w_-N3[i]*.05),V(N3[i]),.13)
            if h[0] is not None: nd[i]=max(nd[i],.0125-(h[3]-.05))
    nd=gaussian_filter1d(maximum_filter1d(np.clip(nd,0,.030),31,mode='nearest'),9,mode='nearest'); P3=P3-N3*nd[:,None]; print('alca afunda',round(float(nd.max()),4))
    # as pontas saem do plano e descem até os cantos de cima da bolsa
    ap=Apoio(('Tunica','SaiaFrente','SaiaTras','FaixaA','FaixaB','Cinto'),.95,1.17,45); al_=lambda p:np.degrees(np.arctan2(p[0],-(p[1]-CY)))
    def ponta(p0,alv,zs,k=46):
        a0=al_(p0); r0=np.hypot(p0[0],p0[1]-CY); q=np.linspace(0,1,k+1)[1:]; a=PI([0,.55,1],[a0,alv[0],alv[1]])(q); z=PI([0,.55,1],[p0[2],zs[0],zs[1]])(q); r=ap(a,z)+.0050; r=np.maximum(r,r0*(1-q)+r*q-.002); return pos(a,z,r),dirr(a)
    Pa,Na=ponta(P3[0],(102.,113.),(1.040,.985)); Pb,Nb=ponta(P3[-1],(131.,126.),(1.080,.990)); P3=np.concatenate([Pa[::-1],P3,Pb]); N3=np.concatenate([Na[::-1],N3,Nb]); an=np.r_[np.full(len(Pa),-99.),an,np.full(len(Pb),999.)]; P3=gaussian_filter1d(P3,7,axis=0,mode='nearest'); N3=nor(gaussian_filter1d(N3,9,axis=0,mode='nearest')); m=len(P3)
    # pontas descem até a bolsa
    pw=pesos_corpo(P3,10,[x for x in OS if any(k in x for k in('Arm','Hand','Index','Middle','Ring','Little','Thumb','Head','Neck','Leg'))]); kz=sm((1.075-P3[:,2])/.06)[:,None]; w=quant(alisa_pesos(pw*(1-kz)+pesos_saia(P3)*kz,np.stack([np.arange(m-1),np.arange(1,m)],1),40)); fi=Fios(5); o,q_,n_,Wt=tira(S,arm,'Alca',P3,N3,np.arange(m),w,C,.043,.0040,1.); [costura_tira(q_,n_,Wt,None,fi,s_,sd=70+s_) for s_ in(-1,1)]; fi.objeto(S,'AlcaCostura',Wt,arm,mat_fio('LinhaCouro',.05))
    # ponta sobreposta com passador e rebites no peito
    i0=int(np.argmin(abs(an-78))); i1=int(np.argmin(abs(an-128))); P2,N_=P3[i0:i1],N3[i0:i1]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P2,axis=0),axis=1))]; lg=.036*np.minimum(1.,.18+.82*np.clip(q/.030,0,1)**.6); P2=P2+N_*(.0040+.0*q)[:,None]; f2=Fios(5); o,q_,n_,W2=tira(S,arm,'AlcaPonta',P2,N_,np.arange(i0,i1),w,C,lg,.0036,1.); [costura_tira(q_,n_,W2,None,f2,s_,sd=80+s_) for s_ in(-1,1)]; f2.objeto(S,'AlcaPontaCostura',W2,arm,bpy.data.materials['LinhaCouro'])
    for k,g in enumerate((86,121)):
        i=int(np.argmin(abs(an-g))); p,nn=P3[i],N3[i]; tt=nor(P3[i+3]-P3[i-3]); b=np.cross(nn,tt); f=np.linspace(-.62*np.pi,.62*np.pi,60); L=p+np.outer(np.sin(f)/np.sin(.62*np.pi)*.0232,b)+np.outer(.0085*np.clip((np.cos(f)+.32)/1.32,0,1)**.35-.0004,nn); tira(S,arm,f'AlcaPassador{k}',L,nor(nn[None]*.6+np.outer(np.sin(f),b)),np.full(60,i),w,C,.0150,.0026,1.)
    for k,g in enumerate((93,)):
        i=int(np.argmin(abs(an-g))); p,nn=P3[i]+N3[i]*.0072,N3[i]; tt=nor(P3[i+3]-P3[i-3]); b=np.cross(nn,tt); f=np.linspace(0,np.pi/2,12)[:,None]; t=np.arange(24)*2*np.pi/24; v=p+(.0046*np.cos(f)*np.cos(t))[...,None]*tt+(.0046*np.cos(f)*np.sin(t))[...,None]*b+(.0028*np.sin(f)+0*t)[...,None]*nn; folha_livre(S,arm,f'AlcaRebite{k}',v,M,np.repeat(w[i][None],12*24,0),True,p,.0001,1)
    print('alca',P3[0].round(3),P3[-1].round(3),'frente meio',P3[int(np.argmin(abs(an-90)))].round(3))
