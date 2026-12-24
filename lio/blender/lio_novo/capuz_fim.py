# acabamento do capuz: grade fina, barra rasgada, bainha, costuras, franja e fiapos
from traje import *; import capuz5 as K5
def relevo_do_pano(v,n,s=(9,15),l=.0060):
    # quanto cada ponto está acima (dorso) ou abaixo (vale) do pano em volta, de -1 a 1
    m=('nearest','wrap'); b=gaussian_filter(v,(*s,0),mode=(*m,'nearest')); h=((v-b)*n).sum(-1); h=h-gaussian_filter(h,(s[0]*3,s[1]*3),mode=m); return np.tanh(gaussian_filter(h,(1.2,1.6),mode=m)/l)
def monta_capuz(S,arm,arq='j0',fino='k1',mist=.15,NA=600,NS=170,col=None,leve=1.):
    q=np.load(RAIZ+f'cap_{arq}.npz'); NA0,NS0=int(q['NA']),int(q['NS']); K5.VR=1; K5.SD=3; w=np.roll(q['v'].reshape(NS0,NA0,3),-NA0//2,1)      # emenda atrás
    p=np.load(RAIZ+f'cap_{fino}.npz'); na,ns=int(p['NA']),int(p['NS']); k=np.roll(p['v'].reshape(ns,na,3),-na//2,1); w=sobe_grade(w,ns,na)*(1-mist)+k*mist
    # franzido miúdo dos lados do pescoço: na arte o pano ali é largo e liso
    az=np.arange(na)*360/na-180; ma=np.exp(-((np.abs(az)-88)/34.)**2)[None]*sm((np.linspace(0,1,ns)-.40)/.12)[:,None]*sm((.985-np.linspace(0,1,ns))/.05)[:,None]; w=w+(gaussian_filter(w,(4.2,1.6,0),mode=('nearest','wrap','nearest'))-w)*(ma*.9)[...,None]
    m=np.roll(K5.forma(NA0,NS0)[0],-NA0//2,1); uv0=desdobra(S,np.concatenate([m,m[:,:1]],1))
    # barra rasgada
    r=np.random.default_rng(9); x=np.arange(NA); per=lambda n,s:rug((1,NA),(0,s),n,True)[0]; d=.004+.0055*np.abs(per(1,9))+.0030*np.abs(per(2,3))+.0016*np.abs(per(3,1.2))
    for c in r.integers(0,NA,15): d+=r.uniform(.006,.022)*np.clip(1-np.abs((x-c+NA/2)%NA-NA/2)/r.uniform(1.5,4),0,1)
    ca=np.abs(x*360./NA-180); d+=np.interp(ca,(0,35,70,100,140,180),(.046,.056,.074,.076,.064,.058))+.006*per(4,60)+.004*per(8,26)      # comprimento da arte: o capuz cobre só o ombro
    L=np.concatenate([np.zeros((1,na)),np.cumsum(np.linalg.norm(np.diff(w,axis=0),axis=-1),0)]); L0=L; s0=np.array([np.interp(d[j],np.interp(np.full(ns,j*na/NA),np.arange(na+1),np.zeros(na+1))*0+np.array([np.interp(j*na/NA,np.arange(na+1),np.r_[L[i],L[i,0]]) for i in range(ns)]),np.arange(ns)) for j in x])
    t=np.linspace(0,1,NS)[:,None]; si=s0[None]*(1-t)+t*(ns-1); aj=np.broadcast_to(x*na/NA,si.shape); from scipy.ndimage import map_coordinates as mc; P=np.concatenate([w[:,-6:],w,w[:,:6]],1); v=np.stack([mc(P[...,c],[si,aj+6],order=3,mode='nearest') for c in range(3)],-1)
    aj1=np.broadcast_to(np.arange(NA+1)*NA0/NA,(NS,NA+1)); si1=np.c_[si,si[:,:1]]*(NS0-1)/(ns-1); uv=np.stack([mc(uv0[...,c],[si1,aj1],order=1,mode='nearest') for c in range(2)],-1)
    # distância até a barra e até a beira de cima, em metros
    L=np.linalg.norm(np.diff(v,axis=0),axis=-1); ba=np.concatenate([np.zeros((1,NA)),np.cumsum(L,0)]); bc=np.concatenate([np.cumsum(L[::-1],0)[::-1],np.zeros((1,NA))])
    tmp=malha('t',v.reshape(-1,3),[tuple(f) for f in grade(NS,NA,True)],S); n=nor_(tmp.data).reshape(NS,NA,3); bpy.data.objects.remove(tmp)
    if (n[NS//6]*(v[NS//6]-np.array([0,-.03,1.3])))[...,:2].sum()<0: n=-n; print('normal invertida')
    # bainha da beira: pano dobrado, mais grosso, com sulco na costura
    e=.0018*(1-sm((bc-.0165)/.0035))+.0010*np.exp(-(bc/.003)**2)-.0011*np.exp(-((bc-.0185)/.0022)**2); v=v+n*(e*(1+.35*per(5,2.2)[None]))[...,None]
    W=quant(alisa_pesos(pesos_corpo(v.reshape(-1,3),12,fora=[x for x in OS if 'Arm' in x and 'Upper' not in x or 'Hand' in x or 'Leg' in x]),arestas(grade(NS,NA,True)),30))
    np.savez(RAIZ+'cam_Capuz.npz',v=v,fecha=True,n=n,W=W.astype('f2'))
    v1=v.reshape(-1,3); r_=volta(v1,W).reshape(NS,NA,3); o,F,E=malha_grade(S,'Capuz',v,uv,True,dict(barra=ba,bainha=bc,fundo=relevo_do_pano(v,n))); o.data.vertices.foreach_set('co',r_.astype('f').ravel()); o.data.update()
    o.data.materials.append(mat_pano('CapuzLio','hessian_380',1.25,((.050,.032,.0235),(.098,.062,.0445),(.178,.121,.088)),franja=(.010,(.185,.128,.090),.5),gasto=(.215,.152,.110),forca_gasto=.45,veio=.95,mancha=1.25,fundo=.50,rel=1.9,lustro=.08)); poe_pesos(o,W,arm); m=o.modifiers.new('sub','SUBSURF'); m.levels=0; m.render_levels=1; m=o.modifiers.new('Espessura','SOLIDIFY'); m.thickness=.0030; m.offset=-1
    n1=n.reshape(-1,3); A=Fios(3); lin=lambda dist,B:np.array([np.argmin(np.abs(B[:,j]-dist)) for j in range(NA)])*NA+np.arange(NA)
    bd=np.arange(NA); di=nor(v[0]-v[4]); franja_fios(v[0],di,n[0],bd,A,5.5*leve,.0115,.00027,(.20,.135,.092),2)
    franja_fios(v[0],di,n[0],bd,A,.42*leve,.020,.00028,(.23,.16,.11),6,.8,3)
    # fios da trama que se soltaram ao longo da barra
    for k in range(int(26*leve)):
        c=r.integers(0,NA); m_=r.integers(8,30); i=(c+np.arange(m_))%NA; z=v[0][i]+di[i]*(.002+.007*np.sin(np.linspace(0,np.pi,m_))[:,None]*r.uniform(.2,1.3))+n[0][i]*r.uniform(0,.004)+gaussian_filter1d(r.normal(0,.0016,(m_,3)),1.2,axis=0); A.junta(z[None],[.00034],np.array([.22,.15,.10])*r.uniform(.7,1.2),[i[m_//2]],1.)
    penugem(v1,n1,F,W,A,int(17000*leve),.0058,.000050,(.135,.092,.066),3,.74)
    f=A.objeto(S,'CapuzFios',W,arm,mat_fio('FioCapuz'),col)
    B=Fios(5); i=lin(.0185,bc); i=np.r_[i,i[:1]]; pontos_costura(v1[i],n1[i],i,B,.0092,.0060,.00046,(.30,.215,.155)); ac=np.array([np.interp(si[:,j],np.arange(ns),L0[:,int(j*na/NA)%na]) for j in range(NA)]).T; alvo=.0205+.0012*per(12,14); i=np.array([np.argmin(np.abs(ac[:,j]-alvo[j])) for j in range(NA)]); ok=ba[i,np.arange(NA)]>.0025; i=i*NA+np.arange(NA); g_=np.split(np.arange(NA),np.where(~ok)[0]); [pontos_costura(v1[i[t]],n1[i[t]],i[t],B,.0088,.0056,.00040,(.27,.195,.14),sd=8+c) for c,t in enumerate(g_) if len(t)>8]
    g=B.objeto(S,'CapuzCostura',W,arm,mat_fio('LinhaCostura',.1),col); print('capuz',len(v1),'fios',A.n,'costura',B.n); return o,f,g
