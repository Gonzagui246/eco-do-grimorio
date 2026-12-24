# simulações da túnica, saias e mangas (v5) no manequim da pose B.  uso: pano5.py <parte> <nome> [semente]
from traje import *
PARTE,NOME=sys.argv[1],sys.argv[2]; SD=int(sys.argv[3]) if len(sys.argv)>3 else 1
S=limpa(); S.render.threads_mode='FIXED'; S.render.threads=2; r_=np.random.default_rng(SD)
bra=BW[:,[i for i,n in enumerate(OS) if 'Arm' in n or 'Hand' in n or any(k in n for k in('Index','Middle','Ring','Little','Thumb'))]].sum(1)
def incha(S,sel,d,nome='Col',it=6,fora=.003,at=20):
    c=corpo_malha(S,nome,[f for f in FC if sel(list(f))]); m=c.modifiers.new('d','DISPLACE'); m.strength=d; m.mid_level=0; m=c.modifiers.new('s','SMOOTH'); m.iterations=it; w=avaliada(c); c.modifiers.clear(); c.data.vertices.foreach_set('co',w.astype('f').ravel()); c.data.update(); return colisor(c,fora,at)
def elipse(al,ax,yf,yb):                                      # al em graus, 0 frente; semi-eixos: lado, frente, costas
    a=np.radians(al); s,c=np.sin(a),np.cos(a); b=np.where(c>0,yf,yb); return 1/np.sqrt((s/ax)**2+(c/b)**2)
def raio_corpo(c,al,z,cy,folga,su=(1.2,3.)):              # contorno do manequim (já inchado) visto de fora, em volta do eixo (0,cy)
    vc=cos_(c.data); bv=BVHTree.FromPolygons(vc.tolist(),[tuple(p.vertices) for p in c.data.polygons]); z=np.broadcast_to(z,(z.shape[0],al.shape[-1])); A=np.broadcast_to(np.radians(al),z.shape); cyb=np.broadcast_to(cy,z.shape); r=np.zeros(z.shape)
    for i in range(z.shape[0]):
        for j in range(z.shape[1]):
            d=V((np.sin(A[i,j]),-np.cos(A[i,j]),0)); o=V((0,cyb[i,j],z[i,j])); h=bv.ray_cast(o+d*.6,-d,.6)[0]; r[i,j]=(h-o).length if h else np.nan
    for i in range(z.shape[0]):                                # onde não há corpo (entre as pernas), liga os vizinhos
        n=np.isnan(r[i])
        if n.any() and not n.all(): r[i,n]=np.interp(np.where(n)[0],np.where(~n)[0],r[i,~n])
    for i in range(1,z.shape[0]): r[i]=np.where(np.isnan(r[i]),r[i-1],r[i])
    m=r.copy()
    for _ in range(3): m=np.maximum(gaussian_filter(m,su,mode='nearest'),r)
    return m+folga
def fim(o,v,F,**k):
    np.savez_compressed(RAIZ+f'pan_{NOME}.npz',v=v,F=np.array(F),**k)
if PARTE in('saia','forro'):
    # duas saias sobrepostas: a de fora (túnica) e a de baixo (forro azul-acinzentado), abertas na frente e com fenda no lado esquerdo dele
    fr=PARTE=='saia'; NA,NS=(150,58) if fr else (140,56); a0,a1=(17.,343.) if fr else (5.,355.); al=np.linspace(a0,a1,NA); t=np.linspace(0,1,NS)[:,None]; zt,zb=(1.055,.492) if fr else (1.050,.440); z=zt+(zb-zt)*t+0*al[None]; cy=-.045; q=np.clip(t/.22,0,1); q=q*q*(3-2*q)
    c=incha(S,lambda f:.38<CBv[f][:,2].min() and CBv[f][:,2].max()<1.2 and bra[f].max()<.3,.012 if fr else .007); ax=.186+(.022*q+.062*t**1.1); yf=.120+(.020*q+.078*t); yb=.116+(.052*q+.062*t); r=np.maximum(elipse(al[None],ax,yf,yb)-(0 if fr else .006),raio_corpo(c,al[None],z,cy,.005)); a=np.radians(al)[None]
    on=(rug((NS,NA),(14,3.6),SD)*.55+rug((NS,NA),(30,6.5),SD+1)*.75)*(.012 if fr else .014)*np.clip(t*1.8,0,1); r=r+on+.0; v=np.stack([r*np.sin(a),cy-r*np.cos(a),z+0*a],-1)
    F=grade(NS,NA,False)
    if fr:                                                       # fenda: abre a malha a partir de certa altura
        js=np.argmin(abs(al-80)); i0=int(NS*.52); n=NS*NA; dup={}; V_=v.reshape(-1,3).tolist()
        for i in range(i0+1,NS): dup[i*NA+js]=len(V_); V_.append((v[i,js]+np.array([.002,.006,0])).tolist())
        F=np.array([[dup.get(int(k),int(k)) if (f[0]%NA)==js else int(k) for k in f] for f in F]); v1=np.array(V_)
    else: v1=v.reshape(-1,3); js=i0=-1
    o=malha('Pano',v1,[tuple(x) for x in F],S); pin=np.zeros(len(v1)); pin[:NA]=1; pin[NA:2*NA]=.7
    pano(o,massa=.26,tens=25,comp=16,cis=6,dob=22 if fr else 9,q=5,colq=2,dist=.003,auto=.004,pino=pin,atr_auto=8); w=roda(S,o,45,45,NOME); fim(o,w,F,NA=NA,NS=NS,al=al,js=js,i0=i0,mold=v1)
if PARTE=='tronco':
    # frente cruzada em V, a esquerda dele por cima; sobra um pouco de pano que se apoia na faixa
    NA,NS=150,50; t=np.linspace(0,1,NS)[:,None]; z=1.47+(1.075-1.47)*t; e=np.interp(z[:,0],[1.10,1.36,1.50],[0,1,1.35]); aL=-9+42*e; aR=360-(-9+42*e); u=np.linspace(0,1,NA)[None]; al=aL[:,None]+(aR-aL)[:,None]*u; cy=np.interp(z,[1.05,1.2,1.35,1.5],[-.045,-.035,-.030,-.025])
    Z=[1.07,1.12,1.2,1.28,1.36,1.42,1.5]; P=lambda v:PI(Z,v)(z); ax=P([.180,.176,.178,.188,.196,.200,.190])+.004; yf=P([.120,.124,.132,.136,.128,.118,.092])+.004; yb=P([.106,.108,.118,.128,.132,.128,.112])+.004; c=incha(S,lambda f:1.0<CBv[f][:,2].min() and CBv[f][:,2].max()<1.60 and bra[f].max()<.42,.006); r=np.maximum(elipse(al,ax,yf,yb),raio_corpo(c,al,z,cy,.0065)); so=.0045*np.clip(1-u/.12,0,1)-.002*np.clip(1-(1-u)/.12,0,1)
    r=r+so+(rug((NS,NA),(9,3.4),SD)*.6+rug((NS,NA),(20,6),SD+1)*.6)*.0055*np.clip(np.sin(np.pi*np.clip(t,0,1)),0,1); a=np.radians(al); v=np.stack([r*np.sin(a),cy-r*np.cos(a),z+.010*np.sin(np.pi*t)*0+0*a],-1); v[...,2]+=.030*(1-t)*0
    F=grade(NS,NA,False); o=malha('Pano',v.reshape(-1,3),[tuple(x) for x in F],S); pin=np.zeros((NS,NA)); pin[-1]=1; pin[-2]=.8; pin[0]=1; pin[1]=.5; pin[:,:2]=1; pin[:,-2:]=1; pin[:,2]=.8; pin[:,-3]=.8
    # a barra de cima desce 2,2 cm: o pano sobra e assenta em dobras sobre a faixa
    o.shape_key_add(name='B'); k=o.shape_key_add(name='desce'); w=v.copy(); w[...,2]-=.024*(1-t)*(1-np.exp(-(u/.09)**2))*(1-np.exp(-((1-u)/.09)**2)); k.data.foreach_set('co',w.astype('f').ravel()); k.value=0; k.keyframe_insert('value',frame=2); k.value=1; k.keyframe_insert('value',frame=26)
    pano(o,massa=.24,tens=22,comp=14,cis=5,dob=12,q=5,colq=2,dist=.003,auto=.0035,pino=pin.ravel(),atr_auto=8); w=roda(S,o,42,42,NOME); fim(o,w,F,NA=NA,NS=NS,al=al,mold=v.reshape(-1,3))
if PARTE in('mangaE','mangaD','curtaE','curtaD'):
    s=1 if PARTE[-1]=='E' else -1; L='Left' if s>0 else 'Right'; J=lambda n:DM[IO[L+n]][:3,:3]@CB['R'][IO[L+n]][:3,3]+DM[IO[L+n]][:3,3]; A,B_,C_=J('UpperArm'),J('LowerArm'),J('Hand'); az=PARTE.startswith('manga'); NA,NS=(46,34) if az else (72,34)
    ei=nor(B_-A); t=np.linspace(0,1,NS); p0=A+ei*(.045 if az else .015); p1=B_+ei*(.012 if az else -.082); ce=p0[None]+(p1-p0)[None]*t[:,None]; x=nor(np.cross(ei,[0,1,0])); x=x*np.sign(x[0]); y=np.cross(ei,x); th=np.linspace(0,2*np.pi,NA,endpoint=False); R0=np.interp(t,[0,.35,.8,1],[.078,.074,.067,.058]) if az else np.interp(t,[0,.3,1],[.088,.090,.094])
    g=(rug((NS,NA),(2.2 if az else 5,7 if az else 4),SD,True)*.5+rug((NS,NA),(4,12),SD+3,True)*.5)*(.0045 if az else .005); r=R0[:,None]+g; q0=ce[:,None]+r[...,None]*(np.cos(th)[None,:,None]*x+np.sin(th)[None,:,None]*y)
    if az: alto=q0-ei*(.050*(1-t))[:,None,None]             # começa esticada; o punho de cima desce e o pano amassa acima da faixa do cotovelo
    else: alto=q0
    sel=lambda f:bra[f].min()>.15 and np.sign(CBv[f][:,0].mean())==s and CBv[f][:,2].min()>1.02 and CBv[f][:,2].max()<1.55
    incha(S,sel,.004 if az else .013,it=4); F=grade(NS,NA,True); o=malha('Pano',alto.reshape(-1,3),[tuple(k) for k in F],S); pin=np.zeros((NS,NA)); pin[0]=1; pin[1]=.8
    if az: pin[-1]=1; pin[-2]=.9
    if az: o.shape_key_add(name='B'); k=o.shape_key_add(name='desce'); k.data.foreach_set('co',q0.astype('f').ravel()); k.value=0; k.keyframe_insert('value',frame=1); k.value=1; k.keyframe_insert('value',frame=24)
    pano(o,massa=.12,tens=22,comp=14,cis=5,dob=22 if az else 16,q=5,colq=3,dist=.003,auto=.0035,pino=pin.ravel(),atr_auto=6); w=roda(S,o,38,38,NOME); fim(o,w,F,NA=NA,NS=NS,mold=alto.reshape(-1,3))
if len(sys.argv)>4: sys.exit()
o2=malha('V',w,[tuple(int(k) for k in x) for x in F],S); m=o2.modifiers.new('so','SOLIDIFY'); m.thickness=.0025; m.offset=0; o2.modifiers.new('su','SUBSURF').render_levels=1; b=corpo_malha(S,'Corpo'); b.modifiers.new('s','SUBSURF').render_levels=1
al_,di=((0,0,.78),2.9) if PARTE in('saia','forro') else ((0,0,1.25),2.2) if PARTE=='tronco' else ((s*.22,0,1.28),1.5)
prova(S,[o2,b],NOME,(('f',-17,3),('l',90 if PARTE in('saia','forro') or PARTE[-1]=='E' else -90,4),('c',160,6)),alvo=al_,dist=di,lente=85,w=420,h=520,am=7)
