# acabamento da túnica, saias, forro, camisa e mangas (v5)
from traje import *
from scipy.ndimage import map_coordinates as mc
def le(n): q=np.load(RAIZ+f'pan_{n}.npz'); return q,int(q['NA']),int(q['NS'])
def rasgo(L,n,sd,base=.006,arco=.030,dente=.022,cada=(.05,.15),fecha=False):
    """quanto falta de pano em cada ponto da barra: arcos com pontas, dentes e fio puxado"""
    r=np.random.default_rng(sd); x=np.linspace(0,L,n); d=np.full(n,base); p=[-r.uniform(0,.05)]
    while p[-1]<L: p.append(p[-1]+r.uniform(*cada))
    p=np.array(p); pf=arco*r.uniform(.15,1.,len(p)); k=np.clip(np.searchsorted(p,x)-1,0,len(p)-2); u=(x-p[k])/(p[k+1]-p[k]); d+=pf[k]*np.sin(np.pi*u)**.75*(1+.35*np.sin(u*9+k))
    for _ in range(int(L/.045)): c=r.uniform(0,L); w=r.uniform(.004,.016); d+=dente*r.uniform(.25,1.)*np.clip(1-abs(x-c)/w,0,1)**.8
    d+=.0022*np.abs(gaussian_filter1d(r.normal(0,1,n),1.1))*1.6+.0032*np.abs(gaussian_filter1d(r.normal(0,1,n),4))*2.; return np.maximum(d,.001)
def folha(S,w,mold,NS,NA,hem=None,e0=None,e1=None,fecha=False):
    """recorta e afina uma folha simulada. linha 0 = barra. hem(L)->falta por coluna; e0/e1: falta nas bordas laterais por linha (m)"""
    ns,na=w.shape[:2]; u=np.linspace(0,1,NA) if not fecha else np.arange(NA)/NA; lc=np.linalg.norm(np.diff(w,axis=0),axis=-1); Lc=np.concatenate([np.zeros((1,na)),np.cumsum(lc,0)]); ll=np.linalg.norm(np.diff(w,axis=1),axis=-1); Ll=np.concatenate([np.zeros((ns,1)),np.cumsum(ll,1)],1)
    cj=u*(na-1) if not fecha else u*na; s0=np.zeros(NA); t=np.linspace(0,1,NS)[:,None]; md='wrap' if fecha else 'nearest'; dL=float(Ll[0,-1])/NA; dH=float(Lc[-1].mean())
    if hem is not None:
        d=hem(float(Ll[0,-1]),NA)
        for j in range(NA): k=cj[j]%na; a=int(k)%na; b=(a+1)%na; f=k-int(k); s0[j]=np.interp(d[j],Lc[:,a]*(1-f)+Lc[:,b]*f,np.arange(ns))
    # o rasgo fino só mexe na malha perto da borda; o contorno largo se espalha pelo pano todo
    lo=gaussian_filter1d(s0,.030/dL,mode=md); hi=s0-lo; si=lo[None]*(1-t)+(ns-1)*t+hi[None]*np.exp(-t*dH/.036); si=np.maximum.accumulate(si,0)
    aj=np.broadcast_to(cj[None],(NS,NA)).copy(); h=6; Lm=float(Ll[:,-1].mean())
    for e,ini in((e0,True),(e1,False)):
        if e is None: continue
        J=np.zeros(NS)
        for i in range(NS):
            k=t[i,0]*(ns-1); a=min(int(k),ns-2); f=k-a; L=Ll[a]*(1-f)+Ll[a+1]*f; x=e(t[i,0]); J[i]=np.interp(x,L,np.arange(na)) if ini else na-1-np.interp(L[-1]-x,L,np.arange(na))
        lo=gaussian_filter1d(J,.028/(dH/NS),mode='nearest'); hi=J-lo; ud=(u if ini else 1-u)[None]*Lm; q=lo[:,None]*np.exp(-ud/.10)+hi[:,None]*np.exp(-ud/.034); aj=aj+q if ini else aj-q
    aj=np.maximum.accumulate(aj,1); P=np.concatenate([w[:,-h:],w,w[:,:h]],1) if fecha else w; o=h if fecha else 0; v=np.stack([mc(P[...,c],[si,aj+o],order=3,mode='nearest') for c in range(3)],-1)
    uv0=desdobra(S,np.concatenate([mold,mold[:,:1]],1) if fecha else mold); a2=np.concatenate([aj,np.full((NS,1),float(na))],1) if fecha else aj; s2=np.c_[si,si[:,:1]] if fecha else si; uv=np.stack([mc(uv0[...,c],[s2,a2],order=1,mode='nearest') for c in range(2)],-1)
    L=np.linalg.norm(np.diff(v,axis=0),axis=-1); ba=np.concatenate([np.zeros((1,NA)),np.cumsum(L,0)]); M=np.linalg.norm(np.diff(v,axis=1),axis=-1); l0=np.concatenate([np.zeros((NS,1)),np.cumsum(M,1)],1); l1=l0[:,-1:]-l0
    return v,uv,ba,l0,l1,si,aj
def eixo_z(x=0.,y=-.045): return lambda P:np.c_[np.full(len(P),x),np.full(len(P),y),P[:,2]]
def eixo_ab(A,B):                                              # ponto mais próximo no eixo do braço ou da perna
    ei=nor(B-A); return lambda P:A+ei*((P-A)@ei)[:,None]
def alcance(P,O,alvos,lim=.6):
    d=nor(P-O); r=np.linalg.norm(P-O,axis=1); h=np.full(len(P),np.inf)
    for Q,F in alvos:
        b=BVHTree.FromPolygons(np.asarray(Q).reshape(-1,3).tolist(),[tuple(int(x) for x in f) for f in F])
        for i in range(len(P)):
            k=b.ray_cast(V(O[i]),V(d[i]),lim)
            if k[0] is not None: h[i]=min(h[i],k[3])
    return d,r,h
def dentro(v,alvos,folga,eixo,sig=4,fecha=False,desce=False):              # empurra o pano de baixo para dentro da camada de cima
    from scipy.ndimage import minimum_filter
    NS,NA=v.shape[:2]; P=v.reshape(-1,3); d,r,h=alcance(P,eixo(P),alvos); D=np.minimum(h-r-folga,0).reshape(NS,NA); H=np.isfinite(h).reshape(NS,NA)
    if desce:                                                  # abaixo da barra de cima, continua a mesma linha
        for i in range(NS-2,-1,-1): D[i]=np.where(H[i],D[i],np.minimum(D[i+1],D[i])); H[i]|=H[i+1]
    m=('nearest','wrap' if fecha else 'nearest'); g=gaussian_filter(minimum_filter(D,2*sig+1,mode=m),sig*.8,mode=m); D=np.minimum(g,D); return v+(d.reshape(NS,NA,3)*D[...,None])
def fundo_capuz(v,base,fundo,ini=.025,vao=.055):
    # folga que cresce para dentro do capuz: distância até a barra dele, por ângulo
    b=gaussian_filter1d(np.load(RAIZ+'cam_Capuz.npz')['v'][0],6,axis=0,mode='wrap'); a=np.arctan2(b[:,0],-(b[:,1]+.03)); k=np.argsort(a); a,z=a[k],b[k,2]; P=v.reshape(-1,3); zh=np.interp(np.arctan2(P[:,0],-(P[:,1]+.03)),np.r_[a-2*np.pi,a,a+2*np.pi],np.tile(z,3)); return base+(fundo-base)*sm((P[:,2]-zh-ini)/vao)
def uv_tubo(v,s=3.):
    # trama do mesmo tamanho em volta da manga toda; a emenda fica na axila
    w=np.concatenate([v,v[:,:1]],1); u=np.c_[np.zeros(len(w)),np.cumsum(np.linalg.norm(np.diff(w,axis=1),axis=-1),1)]; u=u-u[:,w.shape[1]//2][:,None]; a=np.concatenate([np.zeros((1,w.shape[1])),np.cumsum(np.linalg.norm(np.diff(w,axis=0),axis=-1),0)]); return np.stack([gaussian_filter(u,s,mode='nearest'),gaussian_filter(a,s,mode='nearest')],-1)
def segue_capuz(v,W,ini=-.012,vao=.050):
    # embaixo do capuz, a roupa se move junto com ele (mesmos pesos), para nunca atravessar
    q=np.load(RAIZ+'cam_Capuz.npz'); C=q['v']; Wc=q['W'].astype(float); b=C[0]; a=np.arctan2(b[:,0],-(b[:,1]+.03)); k=np.argsort(a); a,z=a[k],b[k,2]; P=v.reshape(-1,3); zh=np.interp(np.arctan2(P[:,0],-(P[:,1]+.03)),np.r_[a-2*np.pi,a,a+2*np.pi],np.tile(z,3)); f=sm((P[:,2]-zh-ini)/vao)[:,None]; d,i=cKDTree(C.reshape(-1,3)).query(P,k=8); w=1/(d+.006)**2; w/=w.sum(1,keepdims=True); return quant(W*(1-f)+np.einsum('vk,vkb->vb',w,Wc[i])*f)
def fora(v,alvos,folga,eixo,sig=3,fecha=False):                # e o de cima (ou qualquer um) para fora do corpo
    from scipy.ndimage import maximum_filter
    NS,NA=v.shape[:2]; P=v.reshape(-1,3); d,r,h=alcance(P,eixo(P),alvos); h=np.where(np.isfinite(h),h,0); D=np.maximum(h+folga-r,0).reshape(NS,NA); m=('nearest','wrap' if fecha else 'nearest'); g=gaussian_filter(maximum_filter(D,2*sig+1,mode=m),sig*.8,mode=m); D=np.maximum(g,D); return v+(d.reshape(NS,NA,3)*D[...,None])
def molda_saia(q,forro=False):
    # dá à saia simulada o corte da arte: mais aberta na frente e em forma de sino, sem mexer nas dobras
    NA,NS=int(q['NA']),int(q['NS']); v=q['v'].copy(); al=np.degrees(q['al']) if np.abs(q['al']).max()<7 else q['al']; js,i0=int(q['js']),int(q['i0']); cy=-.045; col=np.tile(np.arange(NA),NS); 
    if len(v)>NS*NA: col=np.r_[col,np.full(len(v)-NS*NA,js)]
    a=np.arctan2(v[:,0],-(v[:,1]-cy)); r=np.hypot(v[:,0],v[:,1]-cy); z=v[:,2]; nom=np.radians(al[col]); a=nom+(a-nom+np.pi)%(2*np.pi)-np.pi; zt,zb=1.055,.49; t=np.clip((zt-z)/(zt-zb),0,1.12); G=lambda c:gaussian_filter1d(c,3,mode='nearest'); zz=np.linspace(0,1.12,60)
    alvo=(lambda t:np.interp(t,[0,.2,1,1.12],[7,8,8.5,9])) if forro else (lambda t:np.interp(t,[0,.12,.4,1,1.12],[17,19,17.5,17.5,17.5]))
    for lado in(0,1):
        k=np.arange(NS)*NA+(NA-1 if lado else 0); o=np.argsort(t[k]); ed=np.interp(zz,t[k][o],(2*np.pi-a[k] if lado else a[k])[o]); d=np.radians(alvo(zz))-G(ed); f=np.cos(np.clip((al[col]-al[0] if not lado else al[-1]-al[col])/85.,0,1)*np.pi/2)**2; a=a+(-1 if lado else 1)*np.interp(t,zz,d)*f
    from scipy.interpolate import RegularGridInterpolator as RG
    nb,nz=90,26; ib=((a%(2*np.pi))/(2*np.pi)*nb).astype(int)%nb; iz=np.clip((t/1.12*nz).astype(int),0,nz-1); s=np.zeros((nb,nz)); n=np.zeros((nb,nz)); np.add.at(s,(ib,iz),r); np.add.at(n,(ib,iz),1); g=lambda m:gaussian_filter(m,(4.5,2.2),mode=('wrap','nearest')); L=g(s)/np.maximum(g(n),1e-6); th=np.arange(-1,nb+1); L=L[th%nb]; lo=RG(((th+.5)*360/nb,(np.arange(nz)+.5)/nz*1.12),L,bounds_error=False,fill_value=None)(np.c_[np.degrees(a%(2*np.pi)),t])
    A=[0,45,90,135,180,225,270,315,360]; cint=np.array([.121,.150,.176,.150,.117,.150,.176,.150,.121]); barra=np.array([.205,.228,.243,.220,.198,.220,.243,.228,.205]); per=lambda y:CS(A,y,bc_type='periodic')(np.degrees(a%(2*np.pi))); alvo_r=per(cint)+(per(barra)-per(cint))*(t**.92)-(.010 if forro else 0); f=1+(alvo_r/lo-1)*np.clip(t/.10,0,1)*.92; r=np.maximum(r*f,lo*f*.80); return np.stack([r*np.sin(a),cy-r*np.cos(a),z],1)
def passa_beira(g,col=16):                                     # alisa a beira da abertura, onde o pano embolava perto do cinto
    NA=g.shape[1]; j=np.arange(NA); m=1-sm((np.minimum(j,NA-1-j)-col*.35)/(col*.65)); a=gaussian_filter1d(gaussian_filter1d(g,5,axis=0,mode='nearest'),3,axis=1,mode='nearest'); a[:,0]=gaussian_filter1d(g[:,0],5,axis=0,mode='nearest'); a[:,-1]=gaussian_filter1d(g[:,-1],5,axis=0,mode='nearest'); return g*(1-m[None,:,None])+a*m[None,:,None]
def normais(S,v,fecha,cen=(0,-.045)):
    NS,NA=v.shape[:2]; o=malha('t',v.reshape(-1,3),[tuple(f) for f in grade(NS,NA,fecha)],S); n=nor_(o.data).reshape(NS,NA,3); bpy.data.objects.remove(o); d=v-np.array([*cen,0]); return -n if (n*d*[1,1,0]).sum()<0 else n
def pesos_saia(v):
    # saia: cadeias de ossos em volta do quadril, por ângulo e por altura
    cx=[('Saia%d_'%k) for k in range(9)]; Rm=CB['R']; A=np.array([np.degrees(np.arctan2(Rm[IO[c+'0']][0,3],-(Rm[IO[c+'0']][1,3]+.02))) for c in cx]); a=np.degrees(np.arctan2(v[:,0],-(v[:,1]+.02))); d=np.abs((a[:,None]-A[None]+180)%360-180); k=np.exp(-(d/24.)**2); k/=k.sum(1,keepdims=True); W=np.zeros((len(v),len(OS))); z=v[:,2]; q=np.clip((1.035-z)/.10,0,1); q=q*q*(3-2*q); f1=sm((.86-z)/.14); f2=sm((.68-z)/.14)
    for i,c in enumerate(cx): W[:,IO[c+'0']]+=k[:,i]*q*(1-f1); W[:,IO[c+'1']]+=k[:,i]*q*f1*(1-f2); W[:,IO[c+'2']]+=k[:,i]*q*f1*f2
    W[:,IO['Hips']]+=1-q; return W
FORA=[x for x in OS if any(k in x for k in('Hand','Index','Middle','Ring','Little','Thumb','Cajado'))]
def poe(S,arm,nome,v,uv,n,W,mat,fecha=False,at={},esp=.0026,sub=1,off=-1,peq=False):
    NS,NA=v.shape[:2]; np.savez(RAIZ+f'cam_{nome}.npz',v=v,fecha=fecha,n=n,W=W.astype('f2')); o,F,E=malha_grade(S,nome,v,uv,fecha,at); 
    p=F[0]; 
    if (np.cross(v.reshape(-1,3)[F[:,1]]-v.reshape(-1,3)[F[:,0]],v.reshape(-1,3)[F[:,3]]-v.reshape(-1,3)[F[:,0]])*n.reshape(-1,3)[F[:,0]]).sum()<0: o.data.flip_normals()
    k=(curvatura(v.reshape(-1,3),E,10)*n.reshape(-1,3)).sum(1); kq=(k-np.median(k))/max(2.2*k.std(),1e-7) if peq else k/.0022; o.data.attributes['quina'].data.foreach_set('value',np.clip(kq,-1,1).astype('f')); o.data.vertices.foreach_set('co',volta(v.reshape(-1,3),W).astype('f').ravel()); o.data.update(); o.data.materials.append(mat); poe_pesos(o,W,arm); m=o.modifiers.new('sub','SUBSURF'); m.levels=0; m.render_levels=sub; m=o.modifiers.new('Espessura','SOLIDIFY'); m.thickness=esp; m.offset=off; return o,F
def tira(S,arm,nome,P,N_,dono,W,mat,larg,esp,uvk=1.,perfil=None,bordo=.0012,col=None,relevo=None):
    """tira (couro, galão, cinto): caminho P com normal N_; largura, espessura e cantos arredondados"""
    T=nor(np.gradient(P,axis=0)); B=nor(np.cross(N_,T)); N_=nor(np.cross(T,B)); s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; larg=np.broadcast_to(larg,(len(P),)); x=np.array([-.5,-.5,-.485,-.44,-.36,-.2,0,.2,.36,.44,.485,.5,.5]); y=np.array([0,.55,.86,1.,1.02,1.03,1.03,1.03,1.02,1.,.86,.55,0]); q=P[:,None]+B[:,None]*(larg[:,None]*x[None])[...,None]+N_[:,None]*(esp*y)[None,:,None]
    if relevo is not None: q=q+N_[:,None]*relevo(s[:,None],x[None]*larg[:,None])[...,None]
    q=np.concatenate([q[:1]*.0+P[:1,None]+B[:1,None]*(larg[0]*x*.98)[None,:,None],q,P[-1:,None]+B[-1:,None]*(larg[-1]*x*.98)[None,:,None]]); uv=np.stack(np.broadcast_arrays(np.r_[s[0],s,s[-1]][:,None]*uvk,(x*larg.mean()+y*esp*.0)[None]*uvk),-1); d=np.r_[dono[0],dono,dono[-1]]; Wt=W[np.repeat(d,len(x))]; n=normais(S,q,False)
    n=n if (n[1:-1,6]*N_).sum()>0 else -n; o,F=poe(S,arm,nome,q,uv,n,Wt,mat,False,dict(s=np.broadcast_to(np.r_[s[0],s,s[-1]][:,None],q.shape[:2]),l=np.broadcast_to(x[None],q.shape[:2])),.0002,1); o.modifiers.remove(o.modifiers['Espessura']); return o,q,n,Wt
def mat_galao(nome,base=(.046,.028,.020),alto=(.185,.122,.083)):
    # galão bordado: cordão nas bordas e losangos em relevo no meio
    N=Nos(nome); s=N.at('s','Fac'); l=N.at('l','Fac'); co=N.at('rest'); p=N.mat('MULTIPLY',s,1/.021); tri=N.mat('SUBTRACT',N.mat('ABSOLUTE',N.mat('SUBTRACT',N.mat('FRACT',p),.5)),.25); w=N.mat('MULTIPLY',tri,1.10)
    a1=N.faixa(N.mat('ABSOLUTE',N.mat('SUBTRACT',l,w)),.075,.02); a2=N.faixa(N.mat('ABSOLUTE',N.mat('ADD',l,w)),.075,.02); z=N.mat('MAXIMUM',a1,a2); al=N.mat('ABSOLUTE',l); bo=N.mat('MULTIPLY',N.faixa(al,.36,.40),N.faixa(al,.475,.44)); nb=N.ruido(co,260,3,.6); h=N.mat('MAXIMUM',N.mat('MULTIPLY',z,N.faixa(al,.36,.33)),bo); h=N.mat('MULTIPLY',h,N.faixa(nb,.2,.55,.55,1.)); tr=N.mat('MULTIPLY',N.mat('SINE',N.mat('MULTIPLY',s,5200.)),.10)
    g=N.ruido(co,34,5,.65); c=N.mix(N.faixa(h,.25,.95),(*base,1),(*alto,1)); c=N.mix(N.faixa(g,.45,.72,0,.55),c,(.030,.020,.015,1)); c=N.mix(N.mat('MULTIPLY',N.faixa(h,.6,1.),N.faixa(g,.55,.35,0,.35)),c,(.24,.17,.12,1)); N.aj(Base_Color=c,Roughness=N.faixa(g,.3,.7,.55,.8),Specular_IOR_Level=.3,Sheen_Weight=.08); N.relevo([(N.mat('ADD',h,tr),.0016,.9),(N.ruido(co,420,3),.0005,.35)]); return N.m
def rugf_(NS,NA,sd): return rug((NS,NA),(6,14),sd,True)
def per_(d):                                                    # emenda as pontas de um rasgo que dá a volta
    n=len(d); k=np.clip(np.arange(n)/(n*.08),0,1); return d*k+np.roll(d,n//2)*(1-k)*0+d[::-1]*(1-k)*0+(1-k)*(d*.5+d[::-1]*.5)
import time as _t
def monta_tunica(S,arm,partes=('saia','forro','tronco','camisa','mangas','curtas','galao')):
    T00=_t.time(); T=mat_pano('TunicaLio','hessian_380',1.05,((.060,.046,.035),(.112,.086,.065),(.178,.139,.105)),franja=(.009,(.235,.182,.132),.6),gasto=(.27,.212,.158),forca_gasto=.60,mancha=1.30,veio=1.,rel=1.2); FT=mat_fio('FioTunica'); cT=(.215,.165,.120); out={}; qc=np.load(RAIZ+'cap_j0.npz'); CAP=[(qc['v'],qc['F'])]; CORPO=[(CBv,FC)]; TRONCO=[(CBv,[f for f,k in zip(FC,(BW[np.array([list(f)[:3] for f in FC])][:,:,[i for i,n in enumerate(OS) if any(x in n for x in('Arm','Hand','Index','Middle','Ring','Little','Thumb'))]].sum(-1).max(1)<.15)) if k])]
    AZ=mat_pano('CamisaLio','rough_linen',1.0,((.028,.034,.044),(.062,.072,.089),(.118,.133,.156)),gasto=(.215,.24,.265),forca_gasto=.62,veio=.9,ruga=1.5,sujo=(.014,.017,.024),lustro=.10,rel=1.35,franja=(.008,(.16,.17,.18),.5),mancha=1.2)
    if 'saia' in partes:
        q,NA0,NS0=le('sa2'); js,i0=int(q['js']),int(q['i0'])
        q=dict(q); q['v']=molda_saia(q); g_=q['v'][:NS0*NA0].reshape(NS0,NA0,3); g_[:]=passa_beira(g_)
        def lados(V_): g=V_[:NS0*NA0].reshape(NS0,NA0,3); b=g[:,js:].copy(); b[i0+1:,0]=V_[NS0*NA0:]; return g[:,:js+1][::-1],b[::-1]
        (wa,wb),(ma,mb)=lados(q['v']),lados(q['mold']); tf=1-i0/(NS0-1); r1=lambda sd,am:(lambda f:(lambda t:float(np.interp(t,np.linspace(0,1,200),f)) if t<tf-.02 else 0.))(np.maximum(rasgo(.56,200,sd,.002,am,.012,(.04,.10)),.0015)*np.clip((tf-np.linspace(0,1,200))/.06,0,1))
        for nome,w,mo,NA,sd,e0,e1,ar in(('SaiaFrente',wa,ma,190,21,None,r1(5,.020),.060),('SaiaTras',wb,mb,500,34,r1(6,.026),None,.034)):
            v,uv,ba,l0,l1,si,aj=folha(S,w,mo,230,NA,lambda L,n:rasgo(L,n,sd,.007,ar,.030,(.07,.19)),e0,e1); v=fora(v,TRONCO,.0170,eixo_z(),7); n=normais(S,v,False); NS=v.shape[0]; fe=l1 if e1 else l0; rasg=np.where(np.linspace(0,1,NS)[:,None]<tf-.03,fe,9.); bb=np.minimum(ba,rasg); fr=l0 if e1 else l1
            # bainha da abertura da frente e uma costura de reforço
            v=v+n*(.0011*(1-sm((fr-.030)/.004)))[...,None]; W=quant(alisa_pesos(pesos_saia(v.reshape(-1,3)),arestas(grade(NS,NA,False)),8)); o,F=poe(S,arm,nome,v,uv,n,W,T,False,dict(barra=bb,frente=fr)); v1,n1=v.reshape(-1,3),n.reshape(-1,3); A=Fios(3)
            i=np.arange(NA); franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,2.6,.0085,.00024,cT,sd,.7); franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,.30,.022,.00026,cT,sd+1,.8,3)
            k=int(NS*(tf-.05)); c=(NA-1) if e1 else 0; d=c-4 if e1 else c+4; franja_fios(v[:k,c],nor(v[:k,c]-v[:k,d]),n[:k,c],np.arange(k)*NA+c,A,2.2,.009,.00024,cT,sd+2,.8)
            penugem(v1,n1,F,W,A,int(15000*NA/500)+4000,.0056,.00005,(.138,.104,.076),sd+3,.74); A.objeto(S,nome+'Fios',W,arm,FT); out[nome]=(v,n,W,l0,l1,ba)
    print('forro',round(_t.time()-T00,1),flush=True)
    if 'forro' in partes:
        q,NA0,NS0=le('fo1'); w=passa_beira(molda_saia(q,True).reshape(NS0,NA0,3))[::-1]; mo=q['mold'].reshape(NS0,NA0,3)[::-1]; fb=lambda sd:(lambda f:(lambda t:float(np.interp(t,np.linspace(0,1,260),f))))(rasgo(.6,260,sd,.003,.005,.005,(.05,.12))*np.clip((1.02-np.linspace(0,1,260))/.35,.1,1)); NA=560
        v,uv,ba,l0,l1,si,aj=folha(S,w,mo,210,NA,lambda L,n:rasgo(L,n,71,.004,.032,.024,(.04,.11)),fb(3),fb(4)); NS=v.shape[0]; v=dentro(v,[(out[k][0],grade(*out[k][0].shape[:2],False)) for k in('SaiaFrente','SaiaTras')],.0065,eixo_z(),6,desce=True); v=fora(v,TRONCO,.0085,eixo_z(),5); n=normais(S,v,False); bb=np.minimum(ba,np.minimum(l0,l1)); W=quant(alisa_pesos(pesos_saia(v.reshape(-1,3)),arestas(grade(NS,NA,False)),8))
        M=mat_pano('ForroLio','denim_fabric_06',1.4,((.040,.033,.027),(.070,.058,.048),(.115,.097,.081)),gasto=(.19,.165,.14),forca_gasto=.5,sujo=(.012,.010,.009),lustro=.05,veio=1.,franja=(.008,(.165,.142,.120),.55)); tr=M.node_tree; bs_=next(k for k in tr.nodes if k.type=='BSDF_PRINCIPLED'); of=bs_.inputs['Base Color'].links[0].from_socket; at_=tr.nodes.new('ShaderNodeAttribute'); at_.attribute_name='frente'; mr=tr.nodes.new('ShaderNodeMapRange'); mr.interpolation_type='SMOOTHSTEP'; [setattr(mr.inputs[k+1],'default_value',x) for k,x in enumerate((.055,.13,1.,0.))]; mx=tr.nodes.new('ShaderNodeMix'); mx.data_type='RGBA'; mx.blend_type='MULTIPLY'; mx.inputs[7].default_value=(.80,1.00,1.30,1); tr.links.new(at_.outputs['Fac'],mr.inputs[0]); tr.links.new(mr.outputs[0],mx.inputs[0]); tr.links.new(of,mx.inputs[6]); tr.links.new(mx.outputs[2],bs_.inputs['Base Color']); o,F=poe(S,arm,'Forro',v,uv,n,W,M,False,dict(barra=bb,frente=np.minimum(l0,l1)),.0018); A=Fios(3); i=np.arange(NA); c=(.15,.128,.108)
        franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,2.4,.010,.00022,c,11,.7); franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,.10,.018,.00024,c,12,.8,3)
        for cc,dd in((0,4),(NA-1,NA-5)): k=int(NS*.8); franja_fios(v[:k,cc],nor(v[:k,cc]-v[:k,dd]),n[:k,cc],np.arange(k)*NA+cc,A,2.,.008,.00022,c,13+cc%7,.8)
        A.objeto(S,'ForroFios',W,arm,mat_fio('FioForro',.1))
    print('tronco',round(_t.time()-T00,1),flush=True)
    if 'tronco' in partes:
        q,NA0,NS0=le('tr3'); w=q['v'].reshape(NS0,NA0,3)[::-1]; mo=q['mold'].reshape(NS0,NA0,3)[::-1]; NA=470; v,uv,ba,l0,l1,si,aj=folha(S,w,mo,170,NA); v=dentro(fora(dentro(v,CAP,.0065,eixo_z(0,-.03),6),CORPO,.0035,eixo_z(0,-.03),3),CAP,fundo_capuz(v,.0065,.024),eixo_z(0,-.03),6); n=normais(S,v,False); NS=v.shape[0]; W=quant(alisa_pesos(pesos_corpo(v.reshape(-1,3),10,FORA+[x for x in OS if 'Arm' in x or 'Leg' in x]),arestas(grade(NS,NA,False)),20)); W=segue_capuz(v,W); o,F=poe(S,arm,'Tunica',v,uv,n,W,T,False,dict(barra=ba*0+1.)); A=Fios(3); penugem(v.reshape(-1,3),n.reshape(-1,3),F,W,A,14000,.0056,.00005,(.138,.104,.076),41,.74); A.objeto(S,'TunicaFios',W,arm,FT); out['Tunica']=(v,n,W,l0,l1,ba)
    print('camisa',round(_t.time()-T00,1),flush=True)
    if 'camisa' in partes:
        NS,NA=120,150; z=np.linspace(1.03,1.475,NS)[:,None]; al=np.linspace(-58,58,NA)[None]; bv=BVHTree.FromPolygons(CBv.tolist(),FC); cy=-.03; r=np.zeros((NS,NA)); a=np.radians(al)
        for i in range(NS):
            for j in range(NA): d=V((np.sin(a[0,j]),-np.cos(a[0,j]),0)); o_=V((0,cy,z[i,0])); r[i,j]=(bv.ray_cast(o_+d*.5,-d,.5)[0]-o_).length
        r=gaussian_filter(r,(5,8))+.0052; g=np.random.default_rng(5); f=0
        for c,k,am,wd in((-6,.9,.0032,3.6),(3,-.6,.0026,2.8),(12,-1.4,.0030,3.2),(-16,1.6,.0028,3.),(-1,.1,.0018,2.)): f=f+am*np.exp(-((al-c-k*(z-1.25)*60-2.*np.sin(z*31+c))/wd)**2)
        r=r+f+rug((NS,NA),(6,5),3)*.0008; v=np.stack([r*np.sin(a),cy-r*np.cos(a),z+0*a],-1); v=dentro(v,CAP+([(out['Tunica'][0],grade(*out['Tunica'][0].shape[:2],False))] if 'Tunica' in out else []),.0045,eixo_z(0,cy),4); n=normais(S,v,False,(0,cy)); uv=np.stack([a*.135+0*z,z+0*a],-1); W=quant(alisa_pesos(pesos_corpo(v.reshape(-1,3),10,FORA+[x for x in OS if 'Arm' in x or 'Leg' in x]),arestas(grade(NS,NA,False)),14)); W=segue_capuz(v,W); poe(S,arm,'CamisaPeito',v,uv,n,W,AZ,False,dict(barra=v[...,2]*0+1.),.0015)
    BR=lambda L,s:(lambda ok:[f for f,k in zip(FC,ok) if k])((BW[np.array([list(f)[:3] for f in FC])][:,:,[IO[L+'UpperArm'],IO[L+'LowerArm'],IO[L+'Shoulder']]].sum(-1).max(1)>.3)&((CBv[np.array([list(f)[:3] for f in FC])][:,:,0]*s).min(1)>.125))
    AZUL={}; J=lambda L,n:DM[IO[L+n]][:3,:3]@CB['R'][IO[L+n]][:3,3]+DM[IO[L+n]][:3,3]
    print('mangas',round(_t.time()-T00,1),flush=True)
    if 'mangas' in partes:
        from membros import Membro,faces_de
        for L,arq,s in(('Left','me2',1),('Right','md2',-1)):
            # parte de cima vem da simulação; do cotovelo para baixo o pano se acumula em pregas e entra no punho
            q,NA0,NS0=le(arq); w=q['v'].reshape(NS0,NA0,3); w=sobe_grade(w,90,150); Sh,El,Wr=J(L,'UpperArm'),J(L,'LowerArm'),J(L,'Hand'); FB=faces_de((L+'UpperArm',L+'LowerArm',L+'Hand'),.35); pts=[Sh,Sh+(El-Sh)*.5,El,El+(Wr-El)*.30,El+(Wr-El)*.55]; lu=np.linalg.norm(El-Sh); m=Membro(pts,[(CBv,FB)],.0,lu+.115,130,150,.12,(3,5),(2.4,3.)); mw=Membro(pts,[(w,grade(90,150,True))],.0,lu+.115,130,150,.14,(1,1),(.6,.6)); tz=lambda z:float(np.interp(-z,-m.Pc[:,2],m.t)); NS,NA=250,270; t=np.linspace(.150,tz(1.128),NS)[:,None]; f=np.arange(NA)[None]*2*np.pi/NA; zz=np.interp(t[:,0],m.t,m.Pc[:,2])[:,None]; te=tz(1.222); rs=mw.r(np.minimum(t,te),f); g=np.random.default_rng(700+s); w_=0
            for k in range(15): z0=g.uniform(1.150,1.262); f0=g.uniform(-1.3,1.3)*(1 if k%3 else 2.2); inc=g.uniform(-.022,.022); w_=w_+g.uniform(.0025,.0062)*np.exp(-((zz-z0-inc*np.sin(f-f0))/g.uniform(.0042,.0085))**2)*np.exp(-(((f-f0+np.pi)%(2*np.pi)-np.pi)/g.uniform(.5,1.2))**2)
            for k in range(15): z0=g.uniform(1.215,1.340); f0=g.uniform(-3.1,3.1); inc=g.uniform(-.055,.055); w_=w_+g.uniform(.0030,.0068)*np.exp(-((zz-z0-inc*np.sin(f-f0))/g.uniform(.006,.011))**2)*np.exp(-(((f-f0+np.pi)%(2*np.pi)-np.pi)/g.uniform(.4,.8))**2)
            k=sm((t-te+.010)/.075); rb=m.r(t,f)+.0060+.0085*np.exp(-((zz-1.185)/.028)**2); r=rs*(1-k)+rb*k; r=np.maximum(r,m.r(t,f)+.0018)+w_*sm((t-.185)/.045)*sm((zz-1.135)/.02)+.0006*rugf_(NS,NA,71+s); fi=sm((t-.165)/.055); r=r*fi+(m.r(t,f)+.0022)*(1-fi); v=m.p(t,f,r)[::-1]; v=dentro(v,CAP,fundo_capuz(v,.0115,.034),eixo_ab(Sh,El),6,True); v=fora(v,[(CBv,FB)],.0014,eixo_ab(Sh,El),3,True) if False else v; AZUL[L]=(v,grade(NS,NA,True)); c=v.mean((0,1)); n=normais(S,v,True,(c[0],c[1])); Lv=np.linalg.norm(np.diff(v,axis=0),axis=-1); vv=np.concatenate([np.zeros((1,NA)),np.cumsum(Lv,0)]); uu=np.linspace(0,1,NA+1)[None]*2*np.pi*float(r.mean()); uv=np.stack(np.broadcast_arrays(uu,np.c_[vv,vv[:,:1]]),-1)
            from membros import pesos_parte
            W=quant(alisa_pesos(pesos_parte(FB+[x for x in BR(L,s)],(L+'UpperArm',L+'LowerArm',L+'Shoulder'))(v.reshape(-1,3)),arestas(grade(NS,NA,True)),14)); W=segue_capuz(v,W); poe(S,arm,'Manga'+L,v,uv,n,W,AZ,True,dict(barra=np.ones((NS,NA))),.0016)
    print('curtas',round(_t.time()-T00,1),flush=True)
    if 'curtas' in partes:
        for L,s in(('Left',1),('Right',-1)):
            A_,B_=J(L,'UpperArm'),J(L,'LowerArm'); ei=nor(B_-A_); x=nor(np.cross(ei,[0,1,0])); x=x*s*np.sign(x[0]); y=np.cross(ei,x); NS,NA=128,330; f0=BR(L,s); bv=BVHTree.FromPolygons(CBv.tolist(),f0); t=np.linspace(.232,.024,NS)[:,None]; th=np.pi+np.linspace(0,2*np.pi,NA,endpoint=False)[None]; r=np.zeros((NS,NA)); az_=BVHTree.FromPolygons(AZUL[L][0].reshape(-1,3).tolist(),[tuple(int(x) for x in f) for f in AZUL[L][1]])
            for i in range(NS):
                for j in range(NA): d=V(np.cos(th[0,j])*x+np.sin(th[0,j])*y); o_=V(A_+ei*t[i,0]); h=bv.ray_cast(o_+d*.3,-d,.3)[0]; r[i,j]=(h-o_).length if h else np.nan; h=az_.ray_cast(o_+d*.3,-d,.3)[0]; r[i,j]=np.nanmax([r[i,j],(h-o_).length-.0095]) if h else r[i,j]
            r[np.isnan(r)]=np.nanmedian(r); r=np.minimum(r,.098); m=r.copy()
            for _ in range(3): m=np.maximum(gaussian_filter(m,(5,9),mode=('nearest','wrap')),r)
            q=np.clip((t+.01)/.24,0,1); g=np.random.default_rng(31 if s>0 else 47); f=0
            for k in range(9): c=g.uniform(0,6.28); f=f+g.uniform(.0025,.0065)*np.exp(-(((th-c-g.uniform(-.9,.9)*(q-.5)+np.pi)%(2*np.pi)-np.pi)/g.uniform(.13,.24))**2)*sm(q*g.uniform(1.,1.8))
            r=m+.0145+.010*q**1.6+f+rugf_(NS,NA,71 if s>0 else 83)*.0011+.006*np.sin(th+1.)*q; w=(A_+ei*t[...,None])+r[...,None]*(np.cos(th)[...,None]*x+np.sin(th)[...,None]*y); w[...,2]+=(.010*np.cos(th)*q)
            v,uv,ba,l0,l1,si,aj=folha(S,w,w,NS,NA,lambda L_,n:np.roll(per_(rasgo(L_,n,91 if s>0 else 95,.004,.028,.020,(.05,.12))),0),fecha=True); v=dentro(v,CAP,fundo_capuz(v,.0060,.020),eixo_ab(A_,B_),6,True); v=fora(v,[(AZUL[L][0].reshape(-1,3),AZUL[L][1])],.0040,eixo_ab(A_,B_),5,True); uv=uv_tubo(v); c=v.mean((0,1)); n=normais(S,v,True,(c[0],c[1])); e=.0014*(1-sm((ba-.013)/.003))*0; W=quant(alisa_pesos(pesos_corpo(v.reshape(-1,3),10,FORA+['Hips','Spine']),arestas(grade(NS,NA,True)),16)); W=segue_capuz(v,W); o,F=poe(S,arm,'Curta'+L,v,uv,n,W,T,True,dict(barra=ba)); A=Fios(3); i=np.arange(NA); franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,2.8,.0080,.00025,cT,51+s,.75); franja_fios(v[0],nor(v[0]-v[4]),n[0],i,A,.16,.020,.00027,cT,55+s,.8,3); penugem(v.reshape(-1,3),n.reshape(-1,3),F,W,A,6000,.0056,.00005,(.138,.104,.076),57+s,.74)
            A.objeto(S,f'Curta{L}Fios',W,arm,FT); B=Fios(5); si_=si[:,:NA]*(.170/(si.max())); k=np.array([np.argmin(abs(si_[:,j]-max(.040,si_[0,j]+.007))) for j in range(NA)]); k=k*NA+np.arange(NA); k=np.r_[k,k[:1]]; pontos_costura(v.reshape(-1,3)[k],n.reshape(-1,3)[k],k,B,.0085,.0055,.0004,(.24,.185,.13),sd=60+s); B.objeto(S,f'Curta{L}Costura',W,arm,mat_fio('LinhaCostura',.1) if not bpy.data.materials.get('LinhaCostura') else bpy.data.materials['LinhaCostura'])
    print('galao',round(_t.time()-T00,1),flush=True)
    if 'galao' in partes:
        G=mat_galao('GalaoLio'); li=Fios(5)
        for k,(nome,cc) in enumerate((('Tunica',0),('Tunica',1),('SaiaFrente',0),('SaiaTras',1))):
            if nome not in out: continue
            v,n,W,l0,l1,ba=out[nome]; l=l1 if cc else l0; NS,NA=v.shape[:2]; j=np.array([np.argmin(abs(l[i]-.0165)) for i in range(NS)]); ii=np.arange(NS); j=gaussian_filter1d(j.astype(float),2).round().astype(int); P=gaussian_filter1d(v[ii,j],2.2,axis=0,mode='nearest'); Nn=nor(gaussian_filter1d(n[ii,j],3,axis=0,mode='nearest')); s_=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; ini=.006 if nome.startswith('Saia') else 0; x=np.arange(ini,s_[-1],.0032); I=lambda a:np.stack([np.interp(x,s_,a[:,c]) for c in range(3)],-1); do=(ii*NA+j)[np.clip(np.searchsorted(s_,x),0,NS-1)]
            o,q_,nq,Wt=tira(S,arm,f'Galao{k}',I(P)+I(Nn)*.0008,nor(I(Nn)),do,W,G,.027,.0022)
