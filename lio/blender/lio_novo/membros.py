# braços e pernas (v5): punhos e faixas enroladas, calça, botas
from cintura import *
from cintura import _bil
JB=lambda n:DM[IO[n]][:3,:3]@CB['R'][IO[n]][:3,3]+DM[IO[n]][:3,3]
def faces_de(ch,lim=.35): i=[k for k,n in enumerate(OS) if any(c in n for c in ch)]; m=BW[np.array([list(f)[:3] for f in FC])][:,:,i].sum(-1).max(1)>lim; return [f for f,k in zip(FC,m) if k]
def pesos_parte(faces,ossos):
    # pesos só a partir daquela parte do corpo (a mão encosta na coxa e não pode puxar a calça)
    us=np.unique(np.concatenate([np.array(f) for f in faces])); m=np.array([any(o in n for o in ossos) for n in OS]); W0=BW[us]*m; ok=W0.sum(1)>.2; us=us[ok]; W0=W0[ok]/W0[ok].sum(1,keepdims=True); t=cKDTree(CBv[us])
    def f(v,k=10): d,i=t.query(v,k=k); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); return np.einsum('vk,vkb->vb',w,W0[i])
    return f
class Membro:
    """eixo do braço ou da perna + raio de fora do que já existe em volta dele"""
    def __init__(s,pts,malhas,t0,t1,nt=120,na=120,lim=.13,incha=(3,5),liso=(1.6,2.4),frente=(0,-1.,0)):
        from scipy.ndimage import maximum_filter
        pts=np.asarray(pts,float); q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; s.q=q; s.C=CS(q,pts) if len(pts)>2 else (lambda x:pts[0]+(pts[1]-pts[0])*(np.asarray(x)[...,None]/q[-1])); s.t=np.linspace(t0,t1,nt); s.na=na; R=np.zeros((nt,na)); bs=[bv_(v,f) for v,f in malhas]; s.fr=np.asarray(frente,float); s.quadro_()
        for i in range(nt):
            for j in range(na):
                d=s.dire(s.t[i],j*2*np.pi/na); o=V(s.Pc[i])+V(d)*lim
                for b in bs:
                    h=b.ray_cast(o,V(-d),lim-.004)
                    if h[0] is not None: R[i,j]=max(R[i,j],lim-h[3])
        R[R<.008]=np.nan
        for i in range(nt):
            if np.isnan(R[i]).all(): R[i]=np.nan if i==0 else R[i-1]
            elif np.isnan(R[i]).any(): k=np.where(~np.isnan(R[i]))[0]; R[i]=np.interp(np.arange(na),np.r_[k-na,k,k+na],np.tile(R[i][k],3))
        for i in range(nt-2,-1,-1):
            if np.isnan(R[i]).any(): R[i]=R[i+1]
        s.R0=R; s.R=gaussian_filter(maximum_filter(R,incha,mode=('nearest','wrap')),liso,mode=('nearest','wrap'))
    def quadro_(s):
        s.Pc=np.stack([s.C(x) for x in s.t]); s.T=nor(np.gradient(s.Pc,axis=0)); s.X=nor(s.fr-s.T*(s.T@s.fr)[:,None]); s.Y=np.cross(s.T,s.X)
    def _i(s,A,t): return np.stack([np.interp(t,s.t,A[:,k]) for k in range(3)],-1)
    def dire(s,t,f): X,Y=s._i(s.X,t),s._i(s.Y,t); return X*np.cos(f)[...,None]+Y*np.sin(f)[...,None] if np.ndim(f) else X*np.cos(f)+Y*np.sin(f)
    def r(s,t,f): t,f=np.broadcast_arrays(np.asarray(t,float),np.asarray(f,float)); return _bil(s.R,(t-s.t[0])/(s.t[1]-s.t[0]),(f%(2*np.pi))/(2*np.pi)*s.na)
    def p(s,t,f,r): t,f,r=np.broadcast_arrays(np.asarray(t,float),np.asarray(f,float),r); return s._i(s.Pc,t)+s.dire(t,f)*r[...,None]
def atadura(S,arm,nome,m,t0,passo,voltas,larg,base,mat,cor,pesos,sd,esp=.0030,alto=.0046,sobe=1,NS=26,por=110,ini=None,fiapo=1.,tor=1.):
    """faixa comprida enrolada em hélice; cada volta cobre a de baixo, com beira dobrada, rugas e fiapos"""
    n=int(voltas*por); f=np.linspace(0,2*np.pi*voltas,n)+(ini or 0.); w=np.linspace(-1,1,NS)[:,None]; g=np.random.default_rng(sd); irr=ruido1(n,por*.22,sd,False)*passo*.13*tor+passo*.16*tor*np.sin(f*1.+sd)+passo*(.10*tor+.07*(tor-1))*np.sin(f*.37+sd*2)+passo*.06*(tor-1)*np.sin(f*1.31+sd*1.7); tc=t0+passo*(f-f[0])/(2*np.pi)+irr*np.clip(np.minimum(np.arange(n),n-1-np.arange(n))/30,0,1); hw=larg/2*(1+(.10+.07*(tor-1))*ruido1(n,por*.15,sd+1,False)); hw=hw*np.clip(np.minimum(np.arange(n),n-1-np.arange(n))/26+.45,0,1); t=tc+w*hw
    cobre=(sobe*w+1)/2; r=m.r(t,f[None])+base+alto*cobre**.85+.0010*(1-w**2)-.0020*np.abs(w)**14; x=rug((NS,n),(3.2,26),sd+2)*.0009+rug((NS,n),(1.6,9),sd+3)*.0003; r=r+x*(1-w**6)
    # rugas compridas em diagonal, como pano esticado
    k=np.sin((w*2.3+ruido1(n,26,sd+4,False)[None]*.8+.35*np.sin(f*2.+sd))*np.pi); r=r+.0007*np.abs(k)**.6*np.clip(.5+.5*rug((1,n),(0,30),sd+5)[0],0,1.2)[None]*(1-w**4); v=m.p(t,f[None],r); W=quant(alisa_pesos(pesos(v.reshape(-1,3)),arestas(grade(NS,n,False)),10)); s_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v[NS//2],axis=0),axis=1))]; uv=np.stack(np.broadcast_arrays(s_[None],w*larg/2),-1)
    nn=nor(m.dire(np.broadcast_to(t,v.shape[:2]),np.broadcast_to(f[None],v.shape[:2]))); n_=normais(S,v,False); n_=n_*np.sign((n_*nn).sum()); o,F=poe(S,arm,nome,v,uv,n_,W,mat,False,dict(barra=np.broadcast_to((1-np.abs(w))*larg/2,v.shape[:2]),fundo=np.broadcast_to(np.clip(-1.25*np.exp(-((sobe*w-(1-2*abs(passo)/larg)-.04)/.17)**2)+.75*sm((sobe*w-.45)/.45),-1,1),v.shape[:2])),esp,1); A=Fios(3); c=np.asarray(cor)
    for i0,i1 in((0,2),(NS-1,NS-3)): franja_fios(v[i0],nor(v[i0]-v[i1]),n_[i0],i0*n+np.arange(n),A,.85*fiapo,.0050,.00020,c,sd+7+i0,.55); franja_fios(v[i0],nor(v[i0]-v[i1]),n_[i0],i0*n+np.arange(n),A,.05*fiapo,.016,.00022,c,sd+9+i0,.8,3)
    penugem(v.reshape(-1,3),n_.reshape(-1,3),F,W,A,int(n*7),.0050,.000055,c*.9,sd+11,.70); A.objeto(S,nome+'Fios',W,arm,bpy.data.materials.get('FioFaixa') or mat_fio('FioFaixa',.12)); return v,n_
def punho(S,arm,nome,m,t0,t1,base,mat,cor,pesos,sd,dob=2.2,am=.0042,NS=80,NA=260,barra=None,abre=0.,franja=2.2):
    """manguito fechado de pano com dobras; barra: lado rasgado ('fim' ou 'ini')"""
    s=np.linspace(0,1,NS)[:,None]; f=np.arange(NA)*2*np.pi/NA; n1=ruido1(NA,24,sd)*.40; n2=rug((NS,NA),(9,18),sd+1,True)*.18; env=np.clip(4*s*(1-s),0,1)**.30
    if barra: env=np.where(s>.5,1.,env) if barra=='fim' else np.where(s<.5,1.,env)
    x=s*dob+n1[None]+n2; g=np.abs(np.sin(np.pi*x))**.72; t=t0+(t1-t0)*s+.0035*np.sin(f+sd)[None]; r=m.r(t,f[None])+base*env+am*g*env*(.7+.3*ruido1(NA,20,sd+2)[None])+.0009*rug((NS,NA),(3,8),sd+3,True)*env+abre*(s if barra!='ini' else 1-s)**2; v=m.p(t,f[None],r); L=np.linalg.norm(np.diff(v,axis=0),axis=-1).sum(0).mean()
    if barra: q=v[::-1] if barra=='fim' else v; v,uv,ba,l0,l1,si,aj=folha(S,q,q,NS,NA,lambda L_,n:per_(rasgo(L_,n,sd+5,.002,.007,.008,(.02,.06))),fecha=True); at=dict(barra=ba)
    else: uv=None; at={}
    W=quant(alisa_pesos(pesos(v.reshape(-1,3)),arestas(grade(NS,NA,True)),10)); o,n=folha_livre(S,arm,nome,v,mat,W,True,m._i(m.Pc,(t0+t1)/2),.0024,1,uv,{}); 
    if barra:
        o.data.attributes['barra'].data.foreach_set('value',ba.astype('f').ravel()); A=Fios(3); i=np.arange(NA); franja_fios(v[0],nor(v[0]-v[3]),n[0],i,A,franja,.0065,.00022,cor,sd+8,.6); franja_fios(v[0],nor(v[0]-v[3]),n[0],i,A,.12,.016,.00023,cor,sd+9,.8,3); A.objeto(S,nome+'Fios',W,arm,bpy.data.materials.get('FioFaixa') or mat_fio('FioFaixa',.12))
    return v,n
FAIXA_CORES=((.088,.063,.045),(.180,.135,.098),(.290,.228,.170))
def pele_maos():
    # mãos e antebraços do modelo atual, na pose B
    q=RAIZ+'cam_Pele.npz'
    import os
    if not os.path.exists(q):
        import subprocess; subprocess.run([sys.executable,'-c',f"""
import sys; sys.argv=['x']; sys.path.insert(0,'{RAIZ}')
from traje import *
bpy.ops.wm.open_mainfile(filepath='{RAIZ}t5v.blend'); o=bpy.data.objects['LioPele']; e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); m.calc_loop_triangles(); np.savez('{q}',v=cos_(m),f=np.array([t.vertices[:] for t in m.loop_triangles]))
"""],check=True,env=dict(os.environ,PYTHONPATH=RAIZ))
    z=np.load(q); return z['v'],z['f']
def monta_bracos(S,arm):
    T=mat_pano('FaixaBraco','rough_linen',.75,FAIXA_CORES,gasto=(.36,.285,.205),forca_gasto=.6,mancha=1.25,rel=1.25,veio=.7,fundo=.65,franja=(.004,(.36,.285,.215),.5)); E=mat_pano('PunhoEscuro','hessian_230',1.,((.058,.046,.036),(.118,.093,.073),(.188,.150,.118)),gasto=(.27,.215,.17),forca_gasto=.45,mancha=1.2,franja=(.006,(.15,.115,.09),.5)); pv=np.concatenate([np.load(RAIZ+f'cam_Mao{k}.npz')['v'] for k in('Left','Right')]); f0=np.load(RAIZ+'cam_MaoLeft.npz'); pf=np.concatenate([f0['f'],np.load(RAIZ+'cam_MaoRight.npz')['f']+len(f0['v'])])[::3]
    for L,s in(('Left',1),('Right',-1)):
        El,Wr,Md=JB(L+'LowerArm'),JB(L+'Hand'),JB(L+'MiddleProximal') if L+'MiddleProximal' in IO else JB(L+'Hand')+(JB(L+'Hand')-JB(L+'LowerArm'))*.3; pts=[El,El+(Wr-El)*.5,Wr,Wr+nor(Md-Wr)*.055]; c=(pv[pf].mean(1)[:,0]*s)>0; mg=cam('Manga'+L); FB=[f for f in faces_de((L+'LowerArm',L+'UpperArm',L+'Hand'),.35)]; q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]; m=Membro(pts,[(CBv,FB),(pv,pf[c])],-.0,q[-1],110,120,.10); mm=Membro(pts,[(CBv,FB),(mg[0],mg[1])],-.0,.12,50,120,.12,(3,5),(1.4,2.)); comp=q[2]
        tz=lambda z:float(np.interp(-z,-m.Pc[:,2],m.t)); nd=[x for x in OS if any(k in x for k in('Index','Middle','Ring','Little','Thumb'))]+['Hips','Spine','Chest']; p0_=pesos_parte(FB,(L+'UpperArm',L+'LowerArm'))
        def ps(v,ff=p0_,El=El,Wr=Wr): return ff(v)
        def pmao(v,ff=p0_,El=El,Wr=Wr):
            q=((v-Wr)@nor(Wr-El)); k=sm((q+.004)/.050)[:,None]*.62; W=ff(v)*(1-k); W[:,IO[L+'Hand']]+=k[:,0]; return W
        R=m.R.copy(); k=np.clip((m.t-.060)/.03,0,1)[:,None]; f_=np.arange(120)*2*np.pi/120; R=np.maximum(R,0); m.R=R; print(L,'z->t',[(z,round(tz(z),3)) for z in(1.16,1.09,.97,.93)],'raio',m.R[::25].mean(1).round(3))
        m2=Membro.__new__(Membro); m2.__dict__.update(m.__dict__); m2.R=m.R.copy(); u=m.t<.12; m2.R[u]=np.maximum(m.R[u],np.stack([mm.r(t,f_) for t in m.t[u]])); m2.R=gaussian_filter(m2.R,(2,1.5),mode=('nearest','wrap'))
        punho(S,arm,'Cotovelo'+L,m2,tz(1.166),tz(1.082),.0052,E,(.13,.10,.078),ps,301+s,2.4,.0050)
        a,b=tz(1.098),tz(.966); vt=4.9; pa=(b-a-.018)/vt; atadura(S,arm,'FaixaBraco'+L,m,b-.010,-pa,vt,pa*1.88,.0042,T,(.24,.185,.13),ps,321+s*3,.0036,.0098,ini=s*1.1,sobe=1,tor=1.5)
        punho(S,arm,'Pulso'+L,m,tz(.978),tz(.930),.0042,E,(.13,.10,.078),pmao,341+s,1.6,.0030,barra='fim',abre=.0035)
# ---------------------------------------------------------------- botas
class Pe:
    """medidas do pé em coordenadas próprias: u para a ponta, w para o lado de fora, z para cima (metros)"""
    def __init__(s,L):
        s.s=1 if L=='Left' else -1; A=JB(L+'Foot'); D=JB(L+'Toes')-A; f=nor(np.array([D[0],D[1],0.])); s.f=f; s.o=nor(np.array([-f[1],f[0],0])); s.o=s.o*np.sign(s.o[0]*s.s); s.O=np.array([A[0],A[1],0.]); s.u0=-.070; s.comp=.292
        x=[0,.03,.08,.18,.32,.45,.58,.72,.84,.92,.965,1.]; s.fo=PI(x,[.0,.019,.0290,.0345,.0345,.0360,.0420,.0465,.0425,.0320,.0205,0]); s.dn=PI(x,[.0,.019,.0290,.0340,.0315,.0310,.0365,.0435,.0440,.0355,.0230,0]); s.alt=PI([0,.10,.36,.45,.56,.68,.80,.90,.96,1.],[.100,.125,.128,.112,.090,.0725,.0610,.0530,.0440,.028])
    def mundo(s,Q): return s.O+Q[...,:1]*s.f+Q[...,1:2]*s.o+Q[...,2:3]*np.array([0,0,1.])
    def local(s,P): d=P-s.O; return np.stack([d@s.f,d@s.o,d[...,2]],-1)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def ruido3(P,esc,sd):                                            # ruído 3D barato: soma de senos em direções sorteadas
    r=np.random.default_rng(sd); q=np.zeros(P.shape[:-1])
    for _ in range(9): d=nor(r.normal(0,1,3))*esc*r.uniform(.6,1.7); q=q+np.sin(P@d*2*np.pi+r.uniform(0,6.28))
    return q/3.
def bota(S,arm,L,C,Cs,F_,sd):
    from skimage.measure import marching_cubes
    p=Pe(L); g=.0021; U=np.arange(-.095,.245,g); Wc=np.arange(-.075,.075,g); Z=np.arange(.004,.186,g); u,w,z=np.meshgrid(U,Wc,Z,indexing='ij'); x=np.clip((u-p.u0)/p.comp,0,1); zb=.0165; hw=np.where(w>=0,p.fo(x),p.dn(x)); H=p.alt(x); zc=zb+.014; n=2.55
    # forma do pé: laterais cheias, peito arredondado, sola plana
    ex=np.maximum(np.maximum(p.u0+.004-u,u-(p.u0+p.comp-.004)),0); hz=np.where(z>zc,(z-zc)/np.maximum(H-zc,.004),(zc-z)/.030); q=(np.abs(w)/np.maximum(hw+.0015,.003))**n+np.abs(hz)**n; pe=(q**(1/n)-1)*np.minimum(np.maximum(hw,.004),.030)+ex*1.
    uc=np.interp(z,[.0,.05,.10,.14,.19],[-.012,-.011,-.006,-.005,-.010]); ru=np.interp(z,[0,.03,.07,.11,.15,.19],[.050,.0545,.0500,.0465,.0500,.0540]); rw=np.interp(z,[0,.03,.07,.11,.15,.19],[.030,.0345,.0345,.0355,.0410,.0470]); cano=(np.sqrt(((u-uc)/ru)**2+(w/rw)**2)-1)*rw
    f=smin(pe,cano,.030); f=np.maximum(f,zb-.003-z); f=gaussian_filter(f,1.1); v,F,_,_=marching_cubes(f,0.,spacing=(g,g,g)); v=v+np.array([U[0],Wc[0],Z[0]]); F=F[:,::-1]
    top=.172; k=v[:,2]<top; F=F[k[F].all(1)]; us=np.unique(F); mp=np.full(len(v),-1); mp[us]=np.arange(len(us)); v=v[us]; F=mp[F]; E=arestas(F); v=v-curvatura(v,E,4)
    o=malha('t',v,[tuple(q) for q in F],S); nn=nor_(o.data); bpy.data.objects.remove(o); nn=nn*np.sign((nn*(v-np.array([.03,0,.06]))).sum()); X=(v[:,0]-p.u0)/p.comp; wn=v[:,1]; zz=v[:,2]; d=.0010*ruido3(v,9.,sd)+.0004*ruido3(v,30.,sd+1); r=np.random.default_rng(sd); cima=sm((zz-.034)/.030)
    for c,am,la in((.565,.0024,.0032),(.605,.0019,.0028),(.645,.0024,.0034),(.695,.0014,.0028),(.52,.0016,.0030)):       # vincos onde o pé dobra
        cc=c+.35*wn**2/.0016*.02+.012*np.sin(wn*90+c*40)+.006*np.sin(wn*210+c*90); d-=.62*am*np.exp(-((X-cc)*p.comp/la)**2)*cima*sm(1.25-abs(wn)/.050)-.62*am*.55*np.exp(-((X-cc-.018)*p.comp/(la*1.3))**2)*cima
    for zc_,am,sl in((.104,.0030,.55),(.121,.0026,.35),(.138,.0022,.20),(.088,.0018,.80)):                                       # rugas do tornozelo
        q=zz-(zc_-sl*np.clip(v[:,0]-.01,0,.06)+.004*np.sin(wn*70+zc_*300)); m=sm((v[:,0]+.035)/.03); d-=.60*am*np.exp(-(q/.0034)**2)*m-.60*am*.6*np.exp(-((q-.006)/.0045)**2)*m
    # contraforte do calcanhar e gáspea: camadas de couro sobrepostas
    ct=(.012-.020*np.clip((zz-.03)/.08,0,1)**1.2)-v[:,0]; ct=np.minimum(ct,.108-zz); d+=.0013*sm(ct/.0014); gs=(.088-.42*np.clip(zz-.02,0,.09))-v[:,0]; d+=.0013*sm(gs/.0014); v=v+nn*d[:,None]; v[:,2]=np.maximum(v[:,2],.0125)
    o=malha('t',v,[tuple(q) for q in F],S); nn=nor_(o.data); bpy.data.objects.remove(o); nn=nn*np.sign((nn*(v-np.array([.03,0,.06]))).sum()); P=p.mundo(v); N_=nn[:,:1]*p.f+nn[:,1:2]*p.o+nn[:,2:]*np.array([0,0,1.]); nd=[a for a in OS if 'Foot' not in a and 'Toes' not in a and 'LowerLeg' not in a]
    def pes(P): return pesos_corpo(P,14,nd)
    W=quant(alisa_pesos(pes(P),E,16)); FF=F if ((np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])*N_[F[:,0]]).sum()>0) else F[:,::-1]; o=malha('Bota'+L,volta(P,W),[tuple(q) for q in FF],S); me=o.data; kq=(curvatura(P,E,6)*N_).sum(1); kq=(kq-np.median(kq))/(2.2*kq.std()); bico=sm((X-.86)/.12)*sm((ruido3(v,24.,sd+5)+1.1)/1.6); lado=np.exp(-((zz-.026)/.010)**2)*.35*sm((ruido3(v,28.,sd+6)+.6)/1.4)
    for a,x_ in(('quina',np.clip(kq*.8+.75*bico+lado,-1,1)),): me.attributes.new(a,'FLOAT','POINT').data.foreach_set('value',x_.astype('f'))
    me.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',P.astype('f').ravel()); lv=FF.ravel(); fn=np.abs(np.cross(v[FF[:,1]]-v[FF[:,0]],v[FF[:,2]]-v[FF[:,0]])); ax=np.repeat(fn.argmax(1),3); q=v[lv]; uv=np.where((ax==0)[:,None],q[:,[1,2]],np.where((ax==1)[:,None],q[:,[0,2]],q[:,[0,1]])); me.uv_layers.new(name='UV').data.foreach_set('uv',uv.astype('f').ravel()); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool)); me.materials.append(C); poe_pesos(o,W,arm); m=o.modifiers.new('Espessura','SOLIDIFY'); m.thickness=.0026; m.offset=-1
    np.savez(RAIZ+f'cam_Bota{L}.npz',v=P,f=FF); bv=BVHTree.FromPolygons(v.tolist(),[tuple(int(a) for a in q) for q in FF])
    # sola: vira, entressola, enfranque e salto
    na=420; t=np.linspace(0,np.pi,na//2); xs=np.r_[(1-np.cos(t))/2,(1-np.cos(t[::-1]))/2][:]; la=np.r_[np.ones(na//2),-np.ones(na//2)]; hx=np.where(la>0,p.fo(xs),p.dn(xs)); cont=np.stack([p.u0+xs*p.comp,la*hx],1); cont=gaussian_filter1d(cont,2.5,axis=0,mode='wrap'); q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(np.r_[cont,cont[:1]],axis=0),axis=1))]; s_=np.linspace(0,q[-1],na,endpoint=False); cont=np.stack([np.interp(s_,q,np.r_[cont[:,k],cont[:1,k]]) for k in(0,1)],1); T=nor(np.roll(cont,-1,0)-np.roll(cont,1,0)); No=np.stack([T[:,1],-T[:,0]],1); No*=np.sign((No*(cont-cont.mean(0))).sum(1).mean()); xx=(cont[:,0]-p.u0)/p.comp
    zf=lambda x_: np.interp(x_,[0,.285,.30,.42,.56,.80,1.],[0,0,.0085,.0080,.0005,0,.0050]); off=[-.012,-.0010,.0040,.0050,.0052,.0045,.0034,.0036,.0036,.0028,-.004,-.020]; zt=np.interp(xx,[0,.8,1],[.0165,.0165,.0185]); zs=[zt+.0006,zt+.0006,zt+.0002,zt-.0008,zt-.0022,zt-.0036,zt-.0046,zt-.0056]; zb_=zf(xx); rows=[np.c_[cont+No*of,h] for of,h in zip(off[:8],zs)]+[np.c_[cont+No*of,zb_+a] for of,a in((.0036,.0016),(.0026,.0002),(-.004,0.),(-.020,0.))]; cen=cont.mean(0); r1=np.stack(rows); lin=np.stack([np.c_[cont*(1-k)+np.c_[cont[:,0],0*cont[:,0]]*k,zf(xx)] for k in(.75,.98)]); G=np.concatenate([r1,lin]); G=np.repeat(G,1,0); sj=np.linspace(0,1,na)
    G[2:9]+=(np.concatenate([No,0*No[:,:1]],1)*(.0006*ruido1(na,5,sd+8))[:,None])[None]; Pw=p.mundo(G); Ws=quant(pes(Pw.reshape(-1,3))); oS,nS=folha_livre(S,arm,'Sola'+L,Pw,Cs,Ws,True,p.mundo(np.array([[cen[0],cen[1],0]]))[0],.0002,2,peq=True); A=Fios(5); q=p.mundo(np.c_[cont+No*.0018,zt+.0008]); d3=quant(pes(q)); pontos_costura(np.r_[q,q[:1]],np.repeat(np.array([[0,0,1.]]),na+1,0),np.r_[np.arange(na),0],A,.0062,.0042,.00048,(.30,.22,.14),alt=.0008,sd=sd+9); A.objeto(S,f'Sola{L}Costura',d3,arm,bpy.data.materials.get('LinhaCouro') or mat_fio('LinhaCouro',.05))
    # correia com fivela
    a=np.array([-.004,.0,.034]); b=np.array([.058,.0,.118]); e=nor(b-a); c=a*.45+b*.55; f_=np.linspace(-.58*np.pi,.58*np.pi,150); Q=[];NN=[]
    for q in f_:
        d_=e*np.cos(q)+np.array([0,1.,0])*np.sin(q); h=bv.ray_cast(V(c)+V(d_)*.12,V(-d_),.119); Q.append(np.array(h[0]) if h[0] is not None else Q[-1]); NN.append(d_)
    Q=gaussian_filter1d(np.array(Q),4,axis=0,mode='nearest'); NN=nor(np.array(NN)); vira=lambda A_:A_[:,:1]*p.f+A_[:,1:2]*p.o+A_[:,2:]*np.array([0,0,1.]); Pc=p.mundo(Q+NN*.0012); wc=quant(alisa_pesos(pes(Pc),np.stack([np.arange(149),np.arange(1,150)],1),10)); oc,qc,ncc,Wc_=tira(S,arm,'Correia'+L,Pc,vira(NN),np.arange(150),wc,C,.0185,.0030,1.); A=Fios(5); [costura_tira(qc,ncc,Wc_,None,A,k,sd=sd+20+k,passo=.0058,ponto=.0038) for k in(-1,1)]; A.objeto(S,f'Correia{L}Costura',Wc_,arm,bpy.data.materials['LinhaCouro'])
    i=104; P0,N0=Pc[i],vira(NN[i:i+1])[0]; tt=nor(Pc[i+3]-Pc[i-3]); bb=np.cross(N0,tt); al=np.linspace(0,2*np.pi,72); sg=lambda c_,e_:np.sign(c_)*np.abs(c_)**e_; Pz=P0+N0*.0040+np.outer(sg(np.cos(al),.45)*.0105,tt)+np.outer(sg(np.sin(al),.45)*.0128,bb)+np.outer(-.0012*np.cos(al)**2*0,N0); K=len(al); T3=nor(np.roll(Pz[:-1],-1,0)-np.roll(Pz[:-1],1,0)); th=np.arange(10)*2*np.pi/10; Bn=np.cross(T3,np.repeat(N0[None],K-1,0)); vv=Pz[:-1][:,None]+(np.repeat(N0[None],K-1,0)[:,None]*np.cos(th)[None,:,None]*.0014+Bn[:,None]*np.sin(th)[None,:,None]*.0017); ff=[((a_)*10+b_,(a_)*10+(b_+1)%10,((a_+1)%(K-1))*10+(b_+1)%10,((a_+1)%(K-1))*10+b_) for a_ in range(K-1) for b_ in range(10)]
    def solto(nome,vv,ff):
        W1=np.repeat(wc[i][None],len(vv),0); ob=malha(nome,volta(vv,W1),ff,S); ob.data.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',vv.astype('f').ravel()); ob.data.materials.append(F_); poe_pesos(ob,W1,arm); ob.data.polygons.foreach_set('use_smooth',np.ones(len(ob.data.polygons),bool)); return ob
    solto('Fivela'+L,vv.reshape(-1,3),ff); pi_=P0+N0*.0050+np.outer(np.linspace(-.0095,.0110,20),tt)+np.outer(.0012*np.sin(np.linspace(0,np.pi,20)),N0); vv=pi_[:,None]+(bb[None,None]*np.cos(th)[None,:,None]+N0[None,None]*np.sin(th)[None,:,None])*.0011; solto('FivelaPino'+L,vv.reshape(-1,3),[tuple(int(x) for x in f) for f in grade(20,10,True)])
def monta_botas(S,arm):
    C=mat_couro('BotaLio',((.019,.0140,.0115),(.038,.0275,.0220),(.066,.049,.040)),'brown_leather',.9,(.180,.132,.103),.60,(.006,.0045,.004),(.46,.78),.6,.38); Cs=mat_couro('SolaLio',((.022,.015,.011),(.042,.029,.021),(.075,.053,.039)),'brown_leather',.8,(.17,.125,.090),.55,(.006,.005,.004),(.6,.85),.8,.25); F_=mat_metal('FerroLio',(.26,.22,.17),.42,(.035,.028,.02)); mat_fio('LinhaCouro',.05); [bota(S,arm,L,C,Cs,F_,sd) for L,sd in(('Left',501),('Right',541))]
def conserta(W): W=np.nan_to_num(W); W[W.sum(1)<.05,IO['Hips']]=1.; return quant(W)
# ---------------------------------------------------------------- calça e faixas das pernas
def monta_pernas(S,arm):
    P_=mat_pano('CalcaLio','denim_fabric_03',1.2,((.0085,.0072,.0062),(.0165,.0138,.0115),(.032,.027,.022)),gasto=(.060,.050,.041),forca_gasto=.45,sujo=(.004,.0034,.003),lustro=.10); T=mat_pano('FaixaPerna','rough_linen',.85,((.036,.028,.021),(.078,.062,.046),(.146,.117,.089)),gasto=(.25,.205,.157),forca_gasto=.6,mancha=1.3,rel=1.3,veio=.8,fundo=.80,franja=(.004,(.27,.215,.165),.5))
    FORRO=[cam('Forro')[:2],cam('SaiaFrente')[:2],cam('SaiaTras')[:2]]
    for L,s,zt,sd in(('Left',1,.392,601),('Right',-1,.424,641)):
        Q,K,A=JB(L+'UpperLeg'),JB(L+'LowerLeg'),JB(L+'Foot'); pts=[Q,K,A,A+np.array([0,0,-.06])]; FB=faces_de((L+'UpperLeg',L+'LowerLeg',L+'Foot'),.40); bt=np.load(RAIZ+f'cam_Bota{L}.npz'); sel=(bt['v'][bt['f']][:,:,2].min(1)>.10); mc_=Membro(pts,[(CBv,FB)],.02,.94,150,120,.125); tz=lambda z:float(np.interp(-z,-mc_.Pc[:,2],mc_.t)); nd=[x for x in OS if any(k in x for k in('Hand','Arm','Index','Middle','Ring','Little','Thumb','Saia'))]; ps=pesos_parte(FB,('Hips',L+'UpperLeg',L+'LowerLeg',L+'Foot'))
        # calça: cai solta, com pregas no joelho e pano acumulado em cima das faixas
        NS,NA=230,300; t=np.linspace(tz(.340),tz(.955),NS)[:,None]; f=np.arange(NA)[None]*2*np.pi/NA; zz=np.interp(t[:,0],mc_.t,mc_.Pc[:,2])[:,None]; r=mc_.r(t,f); folga=.0035+.0125*sm((zz-zt)/.10)*(1-sm((zz-.50)/.09))-.0095*sm((zz-.74)/.08); bl=np.exp(-((zz-zt-.040)/.030)**2); g=np.random.default_rng(sd); w=0
        for k in range(16): z0=zt+.012+g.uniform(0,.11); f0=g.uniform(0,6.28); lf=g.uniform(.45,1.1); inc=g.uniform(-.030,.030); w=w+g.uniform(.003,.0075)*np.exp(-((zz-z0-inc*np.sin(f-f0))/g.uniform(.0045,.0085))**2)*np.exp(-(((f-f0+np.pi)%(2*np.pi)-np.pi)/lf)**2)
        for k in range(12): z0=g.uniform(.48,.80); f0=g.uniform(0,6.28); inc=g.uniform(-.10,.10); w=w+g.uniform(.002,.005)*np.exp(-((zz-z0-inc*np.sin(f-f0))/g.uniform(.008,.016))**2)*np.exp(-(((f-f0+np.pi)%(2*np.pi)-np.pi)/g.uniform(.4,.9))**2)
        r=r+folga+.010*bl+w*sm((zz-zt+.004)/.016)*(1-.8*sm((zz-.52)/.08))+.0010*rug((NS,NA),(5,8),sd+1,True)*sm((zz-zt)/.02); v=mc_.p(t,f,r); v=dentro(v,FORRO,.0040,eixo_z(),5,True); W=quant(alisa_pesos(ps(v.reshape(-1,3)),arestas(grade(NS,NA,True)),14)); folha_livre(S,arm,'Calca'+L,v,P_,W,True,mc_._i(mc_.Pc,.45),.0020,1)
        m=Membro(pts,[(CBv,FB),(v.reshape(-1,3),grade(NS,NA,True)[:40*NA]),(bt['v'],bt['f'][sel])],tz(.47),tz(.118),110,120,.125,(3,5),(2.2,2.8)); m.R=m.R+.0035*np.exp(-((np.interp(m.t,m.t,m.Pc[:,2])-.30)/.07)**2)[:,None]; a,b=tz(zt+.004),tz(.150); vt=7.6 if s>0 else 8.4; pa=(b-a-.022)/vt; atadura(S,arm,'FaixaPerna'+L,m,b-.014,-pa,vt,pa*1.84,.0050,T,(.20,.158,.116),ps,sd+10,.0042,.0128,por=150,NS=30,ini=s*.8,tor=1.9)
        punho(S,arm,'FaixaPe'+L,m,tz(.186),tz(.140),.0070,T,(.20,.158,.116),ps,sd+31,1.3,.0030,NA=320,barra='fim',abre=.0010,franja=1.8)
    # malha escura por baixo de tudo, para não haver vão na abertura da saia
    tg=[tuple(int(x) for x in q) for q in CB['tights']]; us=np.unique(np.concatenate([np.array(q) for q in tg])); bq=BVHTree.FromPolygons(CBv.tolist(),[tuple(int(x) for x in f) for f in faces_de(('Hips','UpperLeg','LowerLeg'),.6)]); ok=(CBv[us][:,2]>.42)&(CBv[us][:,2]<.985)&(np.array([bq.find_nearest(V(x))[3] for x in CBv[us]])<.014); print('base',int(ok.sum()),'x max',round(float(np.abs(CBv[us][ok][:,0]).max()),3)); us=us[ok]; mp=np.full(len(CBv),-1); mp[us]=np.arange(len(us)); F=[tuple(int(mp[i]) for i in q) for q in tg if all(mp[i]>=0 for i in q)]; W=conserta(alisa_pesos(pesos_parte(faces_de(('Hips','UpperLeg','LowerLeg'),.6),('Hips','LeftUpperLeg','RightUpperLeg','LeftLowerLeg','RightLowerLeg'))(CBv[us],6),arestas(np.array([f for f in F if len(f)==4])),4)); N=Nos('MalhaEscura'); N.aj(Base_Color=(.008,.007,.006,1),Roughness=.95,Specular_IOR_Level=.05); vb=CBv[us].copy(); d_,r_,h_=alcance(vb,eixo_z()(vb),FORRO); vb=vb+d_*np.minimum(np.where(np.isfinite(h_),h_,9.)-r_-.0045,0)[:,None]; o=malha('CalcaBase',volta(vb,W),F,S); o.data.materials.append(N.m); poe_pesos(o,W,arm); o.data.polygons.foreach_set('use_smooth',np.ones(len(o.data.polygons),bool))
