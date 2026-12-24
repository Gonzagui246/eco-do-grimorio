# Oficina das roupas (v5): manequim na pose B, malhas em grade, simulação de pano, pesos e volta para a pose de repouso
import sys; _a=sys.argv; sys.argv=['x']
from cabeca import *
sys.argv=_a
from scipy.ndimage import gaussian_filter,gaussian_filter1d
from scipy.spatial import cKDTree
from scipy.interpolate import PchipInterpolator as PI, CubicSpline as CS
CB=np.load(RAIZ+'corpoB.npz'); OS=[str(x) for x in CB['N']]; DM=CB['D']; BW=CB['W']; CBv=CB['B']; IO={n:i for i,n in enumerate(OS)}; FC=[tuple(q) for q in CB['corpo']]
nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
sm=lambda v:np.clip(v,0,1)**2*(3-2*np.clip(v,0,1))
def rug(shape,s,sd,wrap=False):
    x=gaussian_filter(np.random.default_rng(sd).normal(0,1,shape),s,mode=('nearest','wrap') if wrap else 'nearest'); return x/x.std()
def volta(v,W):                                             # da pose B para o repouso, com os mesmos pesos do esqueleto
    M=np.einsum('vb,bij->vij',W,DM); return np.einsum('vij,vj->vi',np.linalg.inv(M),np.c_[v,np.ones(len(v))])[:,:3]
def pesos_corpo(v,k=8,fora=()):                                # pesos dos vértices mais próximos do corpo na pose B
    us=np.unique(np.array(FC)); d,i=cKDTree(CBv[us]).query(v,k=k); w=1/(d+.004)**2; w/=w.sum(1,keepdims=True); W=np.einsum('vk,vkb->vb',w,BW[us][i]); 
    for n in fora: W[:,IO[n]]=0
    return W/np.maximum(W.sum(1,keepdims=True),1e-6)
def alisa_pesos(W,E,n):
    nv=len(W); dg=np.maximum(np.bincount(E.ravel(),minlength=nv),1)[:,None]
    for _ in range(n):
        s=np.zeros_like(W); np.add.at(s,E[:,0],W[E[:,1]]); np.add.at(s,E[:,1],W[E[:,0]]); W=.5*W+.5*s/dg
    return W
def arestas(F):
    F=np.asarray(F); a=np.concatenate([F[:,[i,(i+1)%F.shape[1]]] for i in range(F.shape[1])]); a=np.sort(a,1); return np.unique(a,axis=0)
def grade(NS,NA,fecha):
    F=[(j*NA+i,j*NA+(i+1)%NA,(j+1)*NA+(i+1)%NA,(j+1)*NA+i) for j in range(NS-1) for i in range(NA if fecha else NA-1)]; return np.array(F)
def quads(o): return np.array([tuple(p.vertices) for p in o.data.polygons if len(p.vertices)==4])
def avaliada(o):
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get()); m=e.to_mesh(); c=cos_(m); e.to_mesh_clear(); return c
def colisor(o,fora=.004,atrito=15):
    o.modifiers.new('col','COLLISION'); c=o.collision; c.thickness_outer=fora; c.thickness_inner=.02; c.cloth_friction=atrito; c.damping=.6; c.use_culling=False; return o
def pano(o,massa=.3,tens=20,comp=20,cis=8,dob=6,q=6,dist=.004,auto=.004,pino=None,encolhe=0.,ar=1.,atr_auto=8,colq=3,peso=1.,press=None):
    m=o.modifiers.new('Cloth','CLOTH'); s=m.settings; s.quality=q; s.mass=massa; s.tension_stiffness=tens; s.compression_stiffness=comp; s.shear_stiffness=cis; s.bending_stiffness=dob; s.tension_damping=s.compression_damping=6; s.shear_damping=4; s.bending_damping=.8; s.air_damping=ar; s.shrink_min=encolhe; s.effector_weights.gravity=peso
    c=m.collision_settings; c.use_collision=True; c.distance_min=dist; c.collision_quality=colq; c.use_self_collision=auto>0; c.self_distance_min=max(auto,.001); c.self_friction=atr_auto
    if pino is not None:
        g=o.vertex_groups.new(name='pino'); pino=np.round(np.clip(pino,0,1),2)
        for x in np.unique(pino[pino>0]): g.add(np.where(pino==x)[0].tolist(),float(x),'REPLACE')
        s.vertex_group_mass='pino'; s.pin_stiffness=1.
    return m
def roda(S,o,n,passo=20,diz=''):
    import time; t=time.time(); m=next(x for x in o.modifiers if x.type=='CLOTH'); m.point_cache.frame_start=1; m.point_cache.frame_end=n; S.frame_end=n
    for i in range(1,n+1):
        S.frame_set(i)
        if i%passo==0 or i==n: w=avaliada(o); print(diz,i,round(time.time()-t,1),'s',w.min(0).round(3),w.max(0).round(3),flush=True)
    return w
def corpo_malha(S,nome='Corpo',f=None):
    f=FC if f is None else f; us=np.unique(np.concatenate([np.array(q) for q in f])); mp=np.full(len(CBv),-1); mp[us]=np.arange(len(us)); return malha(nome,CBv[us],[tuple(int(mp[i]) for i in q) for q in f],S)
def prova(S,obs,nome,vistas=(('a',-20,4),),alvo=(0,0,1.40),dist=2.4,lente=95,w=620,h=560,am=10):
    # render rápido de barro
    for x in S.objects: x.hide_render=x not in obs
    m=bpy.data.materials.get('barro')
    if not m: N=Nos('barro'); N.aj(Base_Color=(.20,.135,.095,1),Roughness=.9); m=N.m
    for o in obs:
        if not o.data.materials: o.data.materials.append(m)
    if not bpy.data.objects.get('La'):
        for n,p,e,t in (('La',(1.6,-2.2,2.6),130,.9),('Lb',(-2.2,-.8,1.9),26,1.),('Lc',(0,2.2,2.4),40,1.2)):
            l=bpy.data.lights.new(n,'AREA'); l.energy=e; l.size=t; k=bpy.data.objects.new(n,l); S.collection.objects.link(k); k.location=p; k.rotation_euler=(V(p)-V((0,0,1.2))).to_track_quat('Z','Y').to_euler()
        wd=bpy.data.worlds.new('w'); S.world=wd; wd.use_nodes=True; wd.node_tree.nodes['Background'].inputs[0].default_value=(.02,.022,.026,1)
    LZ=[bpy.data.objects[n] for n in('La','Lb','Lc')]
    for l in LZ: l.hide_render=False
    b=[l.matrix_world.copy() for l in LZ]; bpy.context.view_layer.update(); b=[l.matrix_world.copy() for l in LZ]
    S.render.engine='CYCLES'; S.cycles.samples=am; S.cycles.use_denoising=True; S.render.resolution_x=w; S.render.resolution_y=h; S.view_settings.view_transform='AgX'
    for t,az,el in vistas:
        c=bpy.data.cameras.new(t); k=bpy.data.objects.new(t,c); S.collection.objects.link(k); d=V((np.sin(np.radians(az)),-np.cos(np.radians(az)),np.tan(np.radians(el)))).normalized(); k.location=V(alvo)+d*dist; k.rotation_euler=d.to_track_quat('Z','Y').to_euler(); c.lens=lente; S.camera=k
        for l,m0 in zip(LZ,b): l.matrix_world=Matrix.Rotation(np.radians(az+20),4,'Z')@m0
        S.render.filepath=f'/tmp/p_{nome}_{t}.png'; bpy.ops.render.render(write_still=True); bpy.data.objects.remove(k)
    for l,m0 in zip(LZ,b): l.matrix_world=m0
# ---------------------------------------------------------------- acabamento
TX=RAIZ+'tex/'; DIM={'hessian_380':.2739,'hessian_230':.2688,'rough_linen':.2707,'denim_fabric_03':.2714,'denim_fabric_06':.2542,'caban':.274,'brown_leather':.40,'fabric_leather_02':.50,'leather_red_02':.60,'wool_boucle':.3148}
def poe_pesos(o,W,arm=None):
    o.vertex_groups.clear()
    for j in np.where(W.max(0)>.004)[0]:
        g=o.vertex_groups.new(name=OS[j]); w=np.round(W[:,j],2); i=np.argsort(w,kind='stable'); u,b=np.unique(w[i],return_index=True); b=np.r_[b,len(i)]
        for k,x in enumerate(u):
            if x>0: g.add(i[b[k]:b[k+1]].tolist(),float(x),'REPLACE')
    if arm: o.parent=arm; o.modifiers.new('Esqueleto','ARMATURE').object=arm
def quant(W):                                                     # os pesos que o arquivo guarda (arredondados), para a ida e a volta baterem
    q=np.round(W,2); q[q<=.004]=0; return q/np.maximum(q.sum(1,keepdims=True),1e-6)
def sobe_grade(w,NS,NA,fecha=True):
    from scipy.ndimage import map_coordinates as mc; NS0,NA0=w.shape[:2]; h=6; w=w.reshape(NS0,NA0,-1); P=np.concatenate([w[:,-h:],w,w[:,:h]],1) if fecha else w; x=np.arange(NA)*NA0/NA+h if fecha else np.linspace(0,NA0-1,NA)
    y,x=np.meshgrid(np.linspace(0,NS0-1,NS),x,indexing='ij'); return np.stack([mc(P[...,k],[y,x],order=3,mode='nearest') for k in range(w.shape[-1])],-1)
def amostra_grade(w,si,aj,fecha=True):                            # si: linha, aj: coluna, em índice real
    from scipy.ndimage import map_coordinates as mc; NS0,NA0=w.shape[:2]; h=6; w=w.reshape(NS0,NA0,-1); P=np.concatenate([w[:,-h:],w,w[:,:h]],1) if fecha else w; return np.stack([mc(P[...,k],[si,aj+(h if fecha else 0)],order=1,mode='nearest') for k in range(w.shape[-1])],-1)
def desdobra(S,v):
    # molde plano (UV em metros) de uma grade aberta NS x NA
    NS,NA=v.shape[:2]; o=malha('uv',v.reshape(-1,3),[tuple(x) for x in grade(NS,NA,False)],S); o.data.uv_layers.new(name='UV'); bpy.context.view_layer.objects.active=o; [x.select_set(x==o) for x in S.objects]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.unwrap(method='ANGLE_BASED',margin=0.); bpy.ops.object.mode_set(mode='OBJECT'); me=o.data; lv=np.zeros(len(me.loops),'i'); me.loops.foreach_get('vertex_index',lv); u=np.zeros(len(me.loops)*2,'f'); me.uv_layers['UV'].data.foreach_get('uv',u); r=np.zeros((NS*NA,2)); r[lv]=u.reshape(-1,2); r=r.reshape(NS,NA,2)
    e3=np.linalg.norm(np.diff(v,axis=0),axis=-1).sum()+np.linalg.norm(np.diff(v,axis=1),axis=-1).sum(); e2=np.linalg.norm(np.diff(r,axis=0),axis=-1).sum()+np.linalg.norm(np.diff(r,axis=1),axis=-1).sum(); r*=e3/e2; d=r[-1].mean(0)-r[0].mean(0); t=np.pi/2-np.arctan2(d[1],d[0]); c,s=np.cos(t),np.sin(t); r=r@np.array([[c,s],[-s,c]]); bpy.data.objects.remove(o); return r-r.reshape(-1,2).min(0)
def curvatura(v,E,n=6):                                            # positiva nas quinas (gasto), negativa nos vincos (sujeira)
    nv=len(v); dg=np.maximum(np.bincount(E.ravel(),minlength=nv),1)[:,None]; s=v.copy()
    for _ in range(n): t=np.zeros_like(s); np.add.at(t,E[:,0],s[E[:,1]]); np.add.at(t,E[:,1],s[E[:,0]]); s=.4*s+.6*t/dg
    return v-s
def malha_grade(S,nome,v,uv,fecha=True,at={}):
    NS,NA=v.shape[:2]; F=grade(NS,NA,fecha); o=malha(nome,v.reshape(-1,3),[tuple(x) for x in F],S); me=o.data; j=np.repeat(np.arange(NS-1),NA if fecha else NA-1); i=np.tile(np.arange(NA if fecha else NA-1),NS-1); u=np.stack([uv[j,i],uv[j,i+1],uv[j+1,i+1],uv[j+1,i]],1).reshape(-1,2); me.uv_layers.new(name='UV').data.foreach_set('uv',u.astype('f').ravel())
    n=nor_(me); E=arestas(F); k=(curvatura(v.reshape(-1,3),E,10)*n).sum(1); at=dict(at,quina=np.clip(k/.0022,-1,1))
    for a,x in at.items(): me.attributes.new(a,'FLOAT','POINT').data.foreach_set('value',np.asarray(x,'f').ravel())
    me.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',v.astype('f').ravel()); return o,F,E
class Fios:
    """fios em tubo de três ou mais lados, presos ao vértice de onde nascem"""
    def __init__(s,lados=3): s.v=[];s.f=[];s.c=[];s.w=[];s.n=0;s.L=lados
    def junta(s,P,raio,cor,dono,ponta=.3):
        n,k,_=P.shape; L=s.L; T=nor(np.gradient(P,axis=1)); a=nor(np.cross(T,np.array([.31,.52,.79]))); b=np.cross(T,a); raio=np.broadcast_to(np.asarray(raio,float),(n,)); af=np.linspace(1,ponta,k)[None,:,None,None]; an=np.arange(L)*2*np.pi/L
        R=P[:,:,None]+(a[:,:,None]*np.cos(an)[:,None]+b[:,:,None]*np.sin(an)[:,None])*raio[:,None,None,None]*af; s.v.append(R.reshape(-1,3)); i=np.arange(n)[:,None,None]*k*L+s.n; j=np.arange(k-1)[None,:,None]*L; l=np.arange(L); m=(l+1)%L
        s.f.append(np.stack([i+j+l,i+j+m,i+j+L+m,i+j+L+l],-1).reshape(-1,4)); s.n+=n*k*L; s.c.append(np.repeat(np.broadcast_to(cor,(n,3)),k*L,0)); s.w.append(np.repeat(np.asarray(dono),k*L))
    def objeto(s,S,nome,W,arm,mat,col=None):
        v=np.concatenate(s.v); f=np.concatenate(s.f); w=np.concatenate(s.w); Wf=W[w]; r=volta(v,Wf); me=bpy.data.meshes.new(nome); me.vertices.add(len(r)); me.vertices.foreach_set('co',r.astype('f').ravel()); me.loops.add(len(f)*4); me.loops.foreach_set('vertex_index',f.ravel().astype('i')); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start',np.arange(len(f),dtype='i')*4); me.update(calc_edges=True); me.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
        c=np.ones((len(v),4),'f'); c[:,:3]=np.concatenate(s.c); me.color_attributes.new('Color','FLOAT_COLOR','POINT').data.foreach_set('color',c.ravel()); o=bpy.data.objects.new(nome,me); (col or S.collection).objects.link(o); me.materials.append(mat); poe_pesos(o,Wf,arm); return o
def mat_fio(nome,brilho=.25):
    N=Nos(nome); c=N.at('Color','Color'); N.aj(Base_Color=c,Roughness=.82,Specular_IOR_Level=.15,Sheen_Weight=brilho,Sheen_Roughness=.5); return N.m
def bez3(p0,p1,p2,p3,k):
    t=np.linspace(0,1,k)[None,:,None]; return p0[:,None]*(1-t)**3+3*p1[:,None]*t*(1-t)**2+3*p2[:,None]*t*t*(1-t)+p3[:,None]*t**3
def mat_pano(nome,tex,esc,cores,rel=1.,mancha=1.,gasto=(.30,.215,.155),forca_gasto=.5,sujo=(.018,.013,.010),lustro=.22,rot=0.,franja=None,rug_=.93,ruga=1.,veio=0.,fundo=0.):
    """pano tecido: trama escaneada (Poly Haven, CC0) + cor em três tons, manchas, quinas gastas, vincos sujos e rugas miúdas"""
    N=Nos(nome); uv=N.n('UVMap',uv_map='UV').outputs[0]; mp=N.n('Mapping'); mp.inputs['Scale'].default_value=(esc/DIM[tex],)*3; mp.inputs['Rotation'].default_value=(0,0,rot); N.l(uv,mp.inputs[0]); co=N.at('rest')
    d=N.n('VectorMath',operation='ADD'); q=N.n('TexNoise'); q.inputs['Scale'].default_value=9.; q.inputs['Detail'].default_value=2; N.l(co,q.inputs['Vector']); e=N.n('VectorMath',operation='SCALE'); N.l(q.outputs['Color'],e.inputs[0]); e.inputs['Scale'].default_value=.05*esc/DIM[tex]*.27; N.l(mp.outputs[0],d.inputs[0]); N.l(e.outputs[0],d.inputs[1]); uvt=d.outputs[0]   # fio levemente torto
    import cv2; g=cv2.imread(TX+tex+'_cor.jpg',0).astype(float)/255; g=g**2.2; m0,s0=g.mean(),g.std()
    bw=N.n('RGBToBW'); N.l(N.tex(TX+tex+'_cor.jpg',uvt),bw.inputs[0]); k=N.faixa(bw.outputs[0],m0-2.2*s0,m0+2.2*s0,0,1,False); C=[(*c,1) for c in cores]
    a=N.mix(N.faixa(N.ruido(co,6.5,5,.65),.38,.66),C[0],C[1]); a=N.mix(N.faixa(N.ruido(co,17,6,.7),.55,.80,0,.75*mancha),a,C[2]); a=N.mix(N.faixa(N.ruido(co,3.1,3,.5),.52,.72,0,.45*mancha),a,(*sujo,1))
    a=N.mix(1.,a,N.mix(k,(.42,.42,.42,1),(1.55,1.55,1.55,1)),'MULTIPLY')
    if veio:                                                    # escorridos e desbotados que acompanham a queda do pano
        mv=N.n('Mapping'); mv.inputs['Scale'].default_value=(1,1,.20); N.l(co,mv.inputs[0]); vv=N.ruido(mv.outputs[0],26,6,.68); a=N.mix(1.,a,N.mix(N.faixa(vv,.32,.70),(1-.50*veio,)*3+(1,),(1+.42*veio,1+.40*veio,1+.38*veio,1)),'MULTIPLY'); vf=N.ruido(co,75,5,.7); a=N.mix(1.,a,N.mix(N.faixa(vf,.34,.66),(1-.30*veio,)*3+(1,),(1+.28*veio,)*3+(1,)),'MULTIPLY')
    qn=N.at('quina','Fac'); rd=N.ruido(co,55,5,.65); a=N.mix(N.mat('MULTIPLY',N.faixa(qn,.12,.75),N.mat('MULTIPLY',N.faixa(rd,.35,.62),forca_gasto)),a,(*gasto,1)); a=N.mix(N.faixa(qn,-.10,-.75,0,.62),a,(*sujo,1))
    if fundo: a=N.mix(1.,a,N.mix(N.faixa(N.at('fundo','Fac'),-1.,1.,0,1,False),(1-.80*fundo,1-.84*fundo,1-.86*fundo,1),(1+.62*fundo,1+.60*fundo,1+.56*fundo,1)),'MULTIPLY')      # vales das dobras escuros e dorsos gastos
    if franja: a=N.mix(N.faixa(N.at('barra','Fac'),franja[0],0.,0,franja[2]),a,(*franja[1],1))
    al=N.n('RGBToBW'); N.l(N.tex(TX+tex+'_alt.jpg',uvt,False),al.inputs[0]); nm=N.n('NormalMap',uv_map='UV'); nm.inputs['Strength'].default_value=1.15*rel; N.l(N.tex(TX+tex+'_normal.jpg',uvt,False),nm.inputs['Color'])
    N.aj(Base_Color=a,Roughness=rug_,Specular_IOR_Level=.12,Sheen_Weight=lustro,Sheen_Roughness=.45,Sheen_Tint=(.62,.50,.40,1))
    ant=nm.outputs[0]
    for h,dd,f in ((al.outputs[0],.0011*rel,.55),(N.ruido(co,42,4,.6),.0042,.34*ruga),(N.ruido(co,120,3,.6),.0014,.30*ruga)):
        x=N.n('Bump'); x.inputs['Distance'].default_value=dd; x.inputs['Strength'].default_value=f; N.l(h,x.inputs['Height']); N.l(ant,x.inputs['Normal']); ant=x.outputs[0]
    N.l(ant,N.b.inputs['Normal']); return N.m
def penugem(o_v,o_n,F,W,fios,n,comp,raio,cor,sd=1,deita=.75,evita=None):
    # fiapos curtos deitados no pano
    r=np.random.default_rng(sd); a,b,c=o_v[F[:,0]],o_v[F[:,1]],o_v[F[:,3]]; A=np.linalg.norm(np.cross(b-a,c-a),axis=1); 
    if evita is not None: A=A*evita[F[:,0]]
    i=r.choice(len(F),n,p=A/A.sum()); s,t=r.uniform(0,1,(2,n,1)); p=a[i]*(1-s-t+s*t)+b[i]*s*(1-t)+c[i]*t*(1-s)+o_v[F[i,2]]*s*t; nn=nor(o_n[F[i,0]]); d=r.normal(0,1,(n,3)); d=nor(d-(d*nn).sum(1,keepdims=True)*nn); L=comp*r.gamma(4,.25,n)[:,None]; h=(1-deita)*r.uniform(.3,1.7,(n,1))
    P=bez3(p-nn*.0004,p+nn*L*.25+d*L*.15,p+nn*L*h*.6+d*L*.6,p+nn*L*h+d*L*.9+np.array([0,0,-1])*L*.12,5); C=np.asarray(cor)*r.uniform(.6,1.5,(n,1)); fios.junta(P,raio*r.uniform(.6,1.4,n),C,F[i,0],.35)
def franja_fios(b,di,nn,dono,fios,por,comp,raio,cor,sd=2,cai=.6,tufo=7):
    # fios soltos que descem da beira rasgada. b: pontos da beira em ordem; di: direção para fora; nn: normal
    r=np.random.default_rng(sd); m=len(b); n=int(m*por); i=r.integers(0,m,n); f=r.uniform(0,1,(n,1)); p=b[i]*(1-f)+b[(i+1)%m]*f; g=i//tufo; ng=m//tufo+1; tam=r.gamma(2.6,.38,ng)[g]; tor=r.normal(0,.28,(ng,3))[g]; L=(comp*tam*r.uniform(.45,1.25,n))[:,None]; d=nor(di[i]+tor*.8+r.normal(0,.16,(n,3))); g0=np.array([0,0,-1.])*cai
    P=bez3(p-di[i]*.004,p+d*L*.35+nn[i]*L*.06,p+nor(d+g0*.6)*L*.7+r.normal(0,.10,(n,3))*L,p+nor(d*.7+g0)*L+r.normal(0,.20,(n,3))*L,8); fios.junta(P,raio*r.uniform(.55,1.35,n),np.asarray(cor)*r.uniform(.55,1.45,(n,1)),dono[i],.45)
def pontos_costura(P,nn,dono,fios,passo=.0085,ponto=.0055,raio=.00042,cor=(.36,.27,.20),alt=.0009,sd=4,fecha=False):
    # ponto corrido ao longo de uma linha P já sobre o pano
    r=np.random.default_rng(sd); q=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; c=np.arange(.003,q[-1]-ponto,passo); c=c+r.normal(0,passo*.10,len(c)); f=lambda x:np.stack([np.interp(x,q,P[:,k]) for k in range(3)],-1); m=lambda x:nor(np.stack([np.interp(x,q,nn[:,k]) for k in range(3)],-1)); t=np.linspace(0,1,7); pl=ponto*r.uniform(.8,1.2,len(c)); X=c[:,None]+t[None]*pl[:,None]; Q=f(X)+m(X)*(np.sin(np.pi*t)[None]*alt*1.6-.0004)[...,None]; vc=np.array(dono)[np.clip(np.searchsorted(q,c),0,len(P)-1)]; fios.junta(Q,raio,np.asarray(cor)*r.uniform(.75,1.2,(len(c),1)),vc,1.)
