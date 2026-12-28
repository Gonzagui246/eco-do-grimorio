"""Plano 4, "A mão desce": cena, luz, magia, câmera e render.  cena.py quadros=1-120 res=1920x854 am=48 saida=/tmp/w/cru parte=0/1"""
import sys,time,os,json; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from gente import *
op=dict(a.split('=',1) for a in sys.argv[1:] if '=' in a); T0=time.time(); diz=lambda *a:print(round(time.time()-T0,1),*a,flush=True)
SIM=os.path.join(op.get('sim',os.path.join(AQUI,'dados')),''); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; r0=np.random.default_rng(5)
def mat(n): m=bpy.data.materials.new(n); m.use_nodes=True; return m,m.node_tree.nodes,m.node_tree.links.new,m.node_tree.nodes['Principled BSDF']
def img(p,cor=False): i=bpy.data.images.load(DD+p,check_existing=True); i.colorspace_settings.name='sRGB' if cor else 'Non-Color'; return i
def caixa(n,L,arq,vec,esc,cor=False):
    mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(esc,)*3; L(vec,mp.inputs[0]); t=n.new('ShaderNodeTexImage'); t.image=img(arq,cor); t.projection='BOX'; t.projection_blend=.3; L(mp.outputs[0],t.inputs[0]); return t.outputs[0]
def mult(n,L,a,b,f=1.):
    m=n.new('ShaderNodeMix'); m.data_type='RGBA'; m.blend_type='MULTIPLY'; m.inputs[0].default_value=f; L(a,m.inputs[6]) if hasattr(a,'node') else setattr(m.inputs[6],'default_value',(*a,1)); L(b,m.inputs[7]) if hasattr(b,'node') else setattr(m.inputs[7],'default_value',(*b,1)); return m.outputs[2]
def ruido(n,L,vec,esc,a,b,det=5):
    z=n.new('ShaderNodeTexNoise'); z.inputs['Scale'].default_value=esc; z.inputs['Detail'].default_value=det; L(vec,z.inputs[0]); r=n.new('ShaderNodeMapRange'); L(z.outputs[0],r.inputs[0]); r.inputs[1].default_value=.32; r.inputs[2].default_value=.68; r.inputs[3].default_value=a; r.inputs[4].default_value=b; return r.outputs[0]
def bump(n,L,b,h,f,d):
    k=n.new('ShaderNodeBump'); k.inputs['Strength'].default_value=f; k.inputs['Distance'].default_value=d; L(h,k.inputs['Height'])
    if b.inputs['Normal'].links: L(b.inputs['Normal'].links[0].from_socket,k.inputs['Normal'])
    L(k.outputs[0],b.inputs['Normal'])
def la(nome,cor,suja):
    m,n,L,b=mat(nome); a=n.new('ShaderNodeAttribute'); a.attribute_name='rest'; v=a.outputs['Vector']; c=caixa(n,L,'hessian_230_1k_cor.jpg',v,5.); g=n.new('ShaderNodeRGBToBW'); L(c,g.inputs[0]); rr=n.new('ShaderNodeMapRange'); L(g.outputs[0],rr.inputs[0]); rr.inputs[1].default_value=.15; rr.inputs[2].default_value=.75; rr.inputs[3].default_value=.45; rr.inputs[4].default_value=1.25
    x=mult(n,L,cor,rr.outputs[0]) if op.get('trama','0')=='1' else mult(n,L,cor,(1,1,1)); x=mult(n,L,x,ruido(n,L,v,4.,.62,1.15)); sx=n.new('ShaderNodeSeparateXYZ'); L(v,sx.inputs[0]); mr=n.new('ShaderNodeMapRange'); L(sx.outputs[2],mr.inputs[0]); mr.inputs[1].default_value=0; mr.inputs[2].default_value=.7; mr.inputs[3].default_value=1; mr.inputs[4].default_value=0; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; L(mr.outputs[0],mx.inputs[0]); L(x,mx.inputs[6]); mx.inputs[7].default_value=(*suja,1); L(mx.outputs[2],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=.92; b.inputs['Sheen Weight'].default_value=.35; b.inputs['Sheen Roughness'].default_value=.4; b.inputs['Specular IOR Level'].default_value=.2; bump(n,L,b,ruido(n,L,v,16.,0,1,6),.5,.012); (bump(n,L,b,g.outputs[0],.55,.0022) if op.get('trama','0')=='1' else 0); return m
def pele(nome,cor,pl_=(.02,.013,.009)):
    m,n,L,b=mat(nome); a=n.new('ShaderNodeAttribute'); a.attribute_name='rest'; v=a.outputs['Vector']; x=mult(n,L,cor,ruido(n,L,v,14.,.72,1.12)); pa=n.new('ShaderNodeAttribute'); pa.attribute_name='pelo'; mp=n.new('ShaderNodeMix'); mp.data_type='RGBA'; L(pa.outputs['Fac'],mp.inputs[0]); L(x,mp.inputs[6]); mp.inputs[7].default_value=(*pl_,1); L(mp.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.5; b.inputs['Subsurface Weight'].default_value=.12; b.inputs['Subsurface Radius'].default_value=(1,.3,.15); b.inputs['Subsurface Scale'].default_value=.008; bump(n,L,b,ruido(n,L,v,170.,0,1,3),.25,.0012); bump(n,L,b,ruido(n,L,v,45.,0,1,4),.22,.003); return m
def olho():
    m,n,L,b=mat('Olho'); b.inputs['Base Color'].default_value=(.22,.20,.18,1); b.inputs['Roughness'].default_value=.12; return m
# ------------------------------------------------ gente
def liso(r,f,it=40):
    """tira os degraus da malha de voxel das coordenadas da textura"""
    a=np.concatenate([f[:,[0,1]],f[:,[1,2]],f[:,[2,3]],f[:,[3,0]]]); r=r.astype(float); g=np.maximum(np.bincount(np.r_[a[:,0],a[:,1]],minlength=len(r)),1)[:,None]
    for i in range(it):
        s=np.zeros_like(r); np.add.at(s,a[:,0],r[a[:,1]]); np.add.at(s,a[:,1],r[a[:,0]]); r=r+.6*(s/g-r)
    return r
P=[]; U=np.load(DD+'base_lio.npz'); ng=list(U['nomes_grupo']); us=np.unique(U['quads'][np.isin(U['grupo'],[ng.index(x) for x in('body','helper-l-eye','helper-r-eye','helper-upper-teeth','helper-lower-teeth')])]); Wb=U['pesos'][us]; osso=[str(x) for x in U['osso']]
for q,(cor,capa,suja,pl) in enumerate((((.40,.27,.13),(.30,.17,.075),(.10,.065,.035),(.48,.29,.19)),((.075,.065,.095),(.045,.036,.062),(.03,.027,.035),(.40,.27,.21)))):
    D=dict(np.load(SIM+f'sim{q}.npz')); D.update({k:D[k].astype(np.float32)/8000 for k in('co','tu','ca') if D[k].dtype==np.int16}); R=np.array(M.Rotation(math.radians(90 if q==0 else -90),3,'Z')); pos=np.array((GENTE[q]['x'],0,0)); obs=[]
    C0=D['r_co']; x0,y0,z0=C0.T; cab=np.clip((z0-1.56)/.05,0,1); ax=np.abs(x0); pelo=np.exp(-((z0-1.711)/.005)**2)*((ax>.012)&(ax<.056)&(y0<-.112)); dl=np.zeros_like(C0); fr=cab*np.clip((-.02-y0)/.08,0,1)      # sobrancelha e traços de cada um
    if q==1: na=np.exp(-((z0-1.645)/.016)**2)*(ax<.022)*np.clip((-.150-y0)/.012,0,1); dl[:,0]=-.075*x0*cab; dl[:,2]=-.007*na-.010*fr*np.clip((1.62-z0)/.05,0,1); dl[:,1]=-.004*na
    else: na=np.exp(-((z0-1.650)/.018)**2)*(ax<.022)*np.clip((-.146-y0)/.012,0,1); dl[:,0]=.02*x0*cab; dl[:,1]=.0045*na; dl[:,2]=.003*na
    cr=(z0>1.70); D=dict(D); G=D['co'].copy()
    for i in range(N): a=C0[cr]-C0[cr].mean(0); b=G[i][cr]-G[i][cr].mean(0); uu,_,vt=np.linalg.svd(a.T@b); G[i]+=(dl@(uu@np.diag([1,1,np.sign(np.linalg.det(uu@vt))])@vt)).astype(np.float32)
    D['co']=G
    for k,ma,sub in(('co',None,1),('tu',la(f'La{q}',cor,suja),1),('ca',la(f'Capa{q}',capa,suja),1)):
        X_=(D[k]@R.T+pos).astype(np.float32); o=malha(f'P{q}_{k}',X_[0],D['f_'+k]); me=o.data; me.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',(liso(D['r_'+k],D['f_'+k]) if k!='co' else D['r_'+k]).astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
        if k=='co': me.attributes.new('pelo','FLOAT','POINT').data.foreach_set('value',pelo.astype(np.float32)); me.materials.append(pele(f'Pele{q}',pl,(.42,.40,.37) if GENTE[q].get('grisalho') else (.02,.013,.009))); me.materials.append(olho()); me.polygons.foreach_set('material_index',D['olho'].astype(np.int32))
        else: me.materials.append(ma); m=o.modifiers.new('l','SMOOTH'); m.iterations=int(op.get('alisa',9)); m.factor=.5; m=o.modifiers.new('g','SOLIDIFY'); m.thickness=.005; m.offset=0
        m=o.modifiers.new('s','SUBSURF'); m.levels=m.render_levels=sub; o.shape_key_add(name='Basis'); kb=o.shape_key_add(name='prox'); kb.value=0; kb.keyframe_insert('value',frame=0); kb.value=1; kb.keyframe_insert('value',frame=1); obs.append((o,X_,kb)); o.hide_render=not GENTE[q].get('aparece',True)
    L_='Right' if q==0 else 'Left'; w=Wb[:,osso.index(L_+'Hand')]; iv=np.argsort(-w)[:150]; dedos=np.nonzero(Wb[:,[i for i,x in enumerate(osso) if x.startswith(L_+'Middle')]].sum(1)>.6)[0]; pun=np.nonzero(Wb[:,osso.index(L_+'LowerArmTwist')]>.6)[0]
    mao=obs[0][1][:,iv].mean(1); a_=obs[0][1][:,dedos].mean(1)-obs[0][1][:,pun].mean(1); a_/=np.linalg.norm(a_,axis=1)[:,None]; P.append(dict(obs=obs,mao=mao,eixo=a_))
diz('gente')
def curva_fc(kb,f):
    for k in kb.id_data.animation_data.action.layers[0].strips[0].channelbags[0].fcurves:
        for i,p in enumerate(k.keyframe_points): p.co=(f+i,i); p.interpolation='LINEAR'
        k.update()
def poe_gente(f):
    for p in P:
        for o,X_,kb in p['obs']: a=X_[f-1].ravel(); b=X_[min(f,N-1)].ravel(); o.data.vertices.foreach_set('co',a); o.data.shape_keys.key_blocks[0].data.foreach_set('co',a); kb.data.foreach_set('co',b); curva_fc(kb,f); o.data.update()
# ------------------------------------------------ roda de pedras, chão, água e margem
from mathutils import noise
def pedra(nome,h,w,d,sem):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); bmesh.ops.subdivide_edges(bm,edges=bm.edges,cuts=30,use_grid_fill=True); s=V((sem*7.3,sem*3.1,0))
    for v in bm.verts:
        c=v.co.copy(); t=c.z+.5; e=(abs(2*c.x)**5+abs(2*c.y)**5)**.2 if c.x or c.y else 1; k=1/max(1,e*.86+.0); p=V((c.x*k*w*(1.05-.28*t),c.y*k*d*(1.05-.25*t),t*h-.35)); p.z-=.35*h*.25*max(0,t-.75)*4*(c.x*math.cos(sem)+.5)**2
        nn=noise.fractal(p*1.3+s,1,2,5)*.13+noise.ridged_multi_fractal(p*2.2+s,1,2.1,4,.9,2)*.035+noise.fractal(p*7+s,1,2,3)*.018; dirr=V((c.x,c.y,c.z*.25)).normalized(); v.co=p+dirr*nn
    me=bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool)); return link(nome,me)
m,n,L,b=mat('Pedra'); g=n.new('ShaderNodeNewGeometry'); tc=n.new('ShaderNodeTexCoord'); v=tc.outputs['Object']; c=caixa(n,L,'old_stone_wall_2k_cor.jpg',v,.16,True); x=ruido(n,L,v,3.2,.35,1.1,8); hs=n.new('ShaderNodeMix'); hs.data_type='RGBA'; hs.inputs[0].default_value=.96; L(c,hs.inputs[6]); hs.inputs[7].default_value=(.13,.13,.135,1); y=mult(n,L,hs.outputs[2],x); y=mult(n,L,y,ruido(n,L,v,22.,.6,1.2,6))
sn=n.new('ShaderNodeSeparateXYZ'); L(g.outputs['Normal'],sn.inputs[0]); mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L(sn.outputs[2],mu.inputs[0]); L(ruido(n,L,v,2.6,0,1.3),mu.inputs[1]); mu.use_clamp=True; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; L(mu.outputs[0],mx.inputs[0]); L(y,mx.inputs[6]); mx.inputs[7].default_value=(.055,.058,.028,1); L(mx.outputs[2],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.88; bump(n,L,b,ruido(n,L,v,5.,0,1,10),.7,.09); bump(n,L,b,ruido(n,L,v,38.,0,1,6),.5,.014); MP=m
RAIO=6.6
for k in range(13):
    a=2*math.pi*(k+.5)/13; x,y=RAIO*math.sin(a),1.2+RAIO*math.cos(a)
    if y<-2.2: continue
    o=pedra(f'Menir{k}',r0.uniform(2.5,3.7),r0.uniform(.95,1.35),r0.uniform(.5,.7),k+1); o.location=(x,y,0); o.rotation_euler=(r0.normal(0,.045),r0.normal(0,.05),-a+r0.normal(0,.12)); o.data.materials.append(MP)
def alt(x,y): r=math.hypot(x,max(y-1.2,0)); return .07*noise.fractal(V((x*.6,y*.6,3)),1,2,4)-max(0,r-9.5)**1.4*.09
gx=np.linspace(-17,17,170); gy=np.linspace(-20,19,204); vs=[(x,y,alt(x,y)) for y in gy for x in gx]; nx=len(gx); ch=malha('Chao',vs,[(j*nx+i,j*nx+i+1,(j+1)*nx+i+1,(j+1)*nx+i) for j in range(len(gy)-1) for i in range(nx-1)]); ch.data.polygons.foreach_set('use_smooth',np.ones(len(ch.data.polygons),bool))
def lados(n,L,a,b_,larg=1.2):
    """cor da metade do Dia e da metade da Noite, pela posição no mundo"""
    g=n.new('ShaderNodeNewGeometry'); s=n.new('ShaderNodeSeparateXYZ'); L(g.outputs['Position'],s.inputs[0]); mr=n.new('ShaderNodeMapRange'); L(s.outputs[0],mr.inputs[0]); mr.inputs[1].default_value=-larg; mr.inputs[2].default_value=larg; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; L(mr.outputs[0],mx.inputs[0]); mx.inputs[6].default_value=(*a,1); mx.inputs[7].default_value=(*b_,1); return mx.outputs[2]
m,n,L,b=mat('Chao'); tc=n.new('ShaderNodeTexCoord'); v=tc.outputs['Object']; c=caixa(n,L,'forest_ground_04_1k_cor.jpg',v,.5,True); g=n.new('ShaderNodeRGBToBW'); L(c,g.inputs[0]); L(mult(n,L,mult(n,L,lados(n,L,(.62,.42,.20),(.42,.47,.62)),g.outputs[0]),ruido(n,L,v,1.4,.5,1.4)),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.95; bump(n,L,b,g.outputs[0],.8,.03); ch.data.materials.append(m)
def capim(sem):
    r=np.random.default_rng(sem); vs=[];fs=[]
    for _ in range(46):
        a=r.uniform(0,6.28); d=abs(r.normal(0,.11)); x,y=d*math.cos(a),d*math.sin(a); h=r.uniform(.10,.34); w=r.uniform(.0018,.0034); lx,ly=r.normal(.10,.10)*h*2,r.normal(0,.12)*h*2; px,py=math.cos(a+1.6)*w,math.sin(a+1.6)*w; b0=len(vs)
        for k in range(4): t=k/3; q=1-t*.92; cx,cy,cz=x+lx*t*t,y+ly*t*t,h*t*(1-.18*t); vs+=[(cx-px*q,cy-py*q,cz),(cx+px*q,cy+py*q,cz)]
        fs+=[(b0+2*k,b0+2*k+1,b0+2*k+3,b0+2*k+2) for k in range(3)]
    o=malha(f'Capim{sem}',vs,fs); me=o.data; bpy.data.objects.remove(o); return me
m,n,L,b=mat('Capim'); L(lados(n,L,(.24,.155,.055),(.10,.125,.165)),b.inputs['Base Color']); b.inputs['Roughness'].default_value=.7; b.inputs['Transmission Weight'].default_value=0; CP=[capim(k) for k in range(6)]; [c.materials.append(m) for c in CP]; col=bpy.data.collections.new('Capim'); S.collection.children.link(col)
for k in range(3400):
    x,y=r0.uniform(-9,9),1.2+r0.uniform(-3.4,8.6)
    if math.hypot(x,y-1.2)>9.3 or noise.noise(V((x*.8,y*.8,9)))<-.22: continue
    o=bpy.data.objects.new('c',CP[k%6]); col.objects.link(o); o.location=(x,y,alt(x,y)-.01); o.rotation_euler=(0,0,r0.uniform(0,6.28)); o.scale=(r0.uniform(.8,1.5),)*3
r1=np.random.default_rng(21); CAMI=[camera_em(f)[0] for f in range(1,N+1,6)]                      # capim da frente, longe do caminho da câmera
for k in range(4200):
    x,y=r1.uniform(-9,9),r1.uniform(-15,-2)
    if noise.noise(V((x*.8,y*.8,9)))<-.22 or min(math.hypot(x-c[0],y-c[1]) for c in CAMI)<1.3: continue
    o=bpy.data.objects.new('c',CP[k%6]); col.objects.link(o); o.location=(x,y,alt(x,y)-.01); o.rotation_euler=(0,0,r1.uniform(0,6.28)); o.scale=(r1.uniform(.6,1.2),)*3
ag=malha('Agua',[(-300,-300,-.55),(300,-300,-.55),(300,300,-.55),(-300,300,-.55)],[(0,1,2,3)]); m,n,L,b=mat('Agua'); b.inputs['Base Color'].default_value=(.01,.013,.018,1); b.inputs['Roughness'].default_value=.09; tc=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(.35,1.6,1); L(tc.outputs['Object'],mp.inputs[0]); bump(n,L,b,ruido(n,L,mp.outputs[0],2.2,0,1,4),.12,.08); ag.data.materials.append(m)
def serra(nome,y,amp,base,esc,sem,pin):
    xs=np.linspace(-170,170,1500); vs=[];z=[]
    for x in xs: h=base+amp*noise.fractal(V((x*esc,sem,0)),1,2,6)+pin*(abs(noise.noise(V((x*1.7,sem,4))))+.6*abs(noise.noise(V((x*4.1,sem,8))))); vs+=[(x,y,-2),(x,y+.02*h,max(h,.3))]
    o=malha(nome,vs,[(2*i,2*i+2,2*i+3,2*i+1) for i in range(len(xs)-1)]); m,n,L,b=mat(nome); b.inputs['Base Color'].default_value=(.012,.013,.015,1); b.inputs['Roughness'].default_value=1; o.data.materials.append(m)
serra('Margem',62,2.2,4.2,.05,3,3.2); serra('Serra1',120,9,13,.018,7,.8); serra('Serra2',165,17,24,.011,15,0)
# ------------------------------------------------ céu dividido: Dia à esquerda, Noite à direita
w=bpy.data.worlds.new('Ceu'); S.world=w; w.use_nodes=True; n=w.node_tree.nodes; L=w.node_tree.links.new; bg=n['Background']; tc=n.new('ShaderNodeTexCoord'); vd=tc.outputs['Generated']; sp=n.new('ShaderNodeSeparateXYZ'); L(vd,sp.inputs[0])
def rampa(e_,cs):
    r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position,e[0].color=cs[0][0],(*cs[0][1],1); e[1].position,e[1].color=cs[-1][0],(*cs[-1][1],1)
    for p,c in cs[1:-1]: x=e.new(p); x.color=(*c,1)
    L(e_,r.inputs[0]); return r.outputs[0]
dia=rampa(sp.outputs[2],[(0,(1.15,.60,.22)),(.07,(.98,.50,.19)),(.2,(.55,.34,.21)),(.5,(.22,.20,.21)),(1,(.10,.11,.14))]); noi=rampa(sp.outputs[2],[(0,(.085,.075,.17)),(.10,(.052,.048,.125)),(.35,(.018,.02,.058)),(1,(.006,.008,.022))])
mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1,1,3.4); L(vd,mp.inputs[0]); nu=ruido(n,L,mp.outputs[0],2.6,0,1,8); nu2=ruido(n,L,mp.outputs[0],5.5,.55,1.35,8)
vo=n.new('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value=150; L(vd,vo.inputs[0]); es=n.new('ShaderNodeMapRange'); L(vo.outputs[0],es.inputs[0]); es.inputs[1].default_value=.0; es.inputs[2].default_value=.075; es.inputs[3].default_value=1.6; es.inputs[4].default_value=0; vz=n.new('ShaderNodeMath'); vz.operation='MULTIPLY'; L(es.outputs[0],vz.inputs[0]); L(ruido(n,L,vd,60.,0,1),vz.inputs[1]); ad=n.new('ShaderNodeMix'); ad.data_type='RGBA'; ad.blend_type='ADD'; ad.inputs[0].default_value=1; L(noi,ad.inputs[6]); L(vz.outputs[0],ad.inputs[7])
lx=n.new('ShaderNodeMath'); lx.operation='MULTIPLY_ADD'; L(nu,lx.inputs[0]); lx.inputs[1].default_value=.16; L(sp.outputs[0],lx.inputs[2]); mr=n.new('ShaderNodeMapRange'); L(lx.outputs[0],mr.inputs[0]); mr.interpolation_type='SMOOTHERSTEP'; mr.inputs[1].default_value=-.10; mr.inputs[2].default_value=.27; mx=n.new('ShaderNodeMix'); mx.data_type='RGBA'; L(mr.outputs[0],mx.inputs[0]); L(mult(n,L,dia,nu2),mx.inputs[6]); L(mult(n,L,ad.outputs[2],nu2),mx.inputs[7]); L(mx.outputs[2],bg.inputs[0]); bg.inputs[1].default_value=.62
def luz(nome,p,alvo,cor,e,tam): l=bpy.data.lights.new(nome,'AREA' if tam>.2 else 'POINT'); l.color=cor; l.energy=e; o=link(nome,l); o.location=p; (setattr(l,'shape','DISK'),setattr(l,'size',tam)) if tam>.2 else setattr(l,'shadow_soft_size',tam); o.rotation_mode='QUATERNION'; o.rotation_quaternion=(V(alvo)-V(p)).to_track_quat('-Z','Y'); o.visible_camera=False; return o
luz('Sol',(-6.5,5.2,3.4),(-.3,0,1.3),(1.,.60,.27),620,1.3); luz('Lua',(6.2,5.0,4.4),(.3,0,1.3),(.50,.55,1.),380,1.3); luz('Frente',(-1.5,-6,3.2),(0,0,1.2),(.72,.76,1.),26,3.); luz('SolChao',(-9,14,4),(-2,3,0),(1.,.6,.28),900,2)
# ------------------------------------------------ as duas magias
LG=luz('MagiaLuz',(0,0,0),(0,0,1),(1.,.66,.26),1,.035); LS=luz('MagiaSombra',(0,0,0),(0,0,1),(.50,.16,1.),1,.05)
def emi(nome,cor,f):
    m,n,L,b=mat(nome); n.remove(b); e=n.new('ShaderNodeEmission'); e.inputs[0].default_value=(*cor,1); e.inputs[1].default_value=f; L(e.outputs[0],n['Material Output'].inputs[0]); return m,e
def fios(nome,m,k): c=bpy.data.curves.new(nome,'CURVE'); c.dimensions='3D'; c.bevel_depth=1; c.bevel_resolution=2; c.use_fill_caps=True; c.materials.append(m); o=link(nome,c); [c.splines.new('POLY').points.add(23) for _ in range(k)]; return o
MO,EO=emi('Ouro',(1.,.56,.16),15); MC,EC=emi('Nucleo',(1.,.78,.42),38); MR,ER=emi('Roxo',(.40,.10,1.),4.5); mk,n,L,b=mat('Breu'); b.inputs['Base Color'].default_value=(.004,.003,.006,1); b.inputs['Roughness'].default_value=.45; fr=n.new('ShaderNodeLayerWeight'); fr.inputs[0].default_value=.25; pw=n.new('ShaderNodeMath'); pw.operation='POWER'; L(fr.outputs[1],pw.inputs[0]); pw.inputs[1].default_value=3.; ms=n.new('ShaderNodeMath'); ms.operation='MULTIPLY'; L(pw.outputs[0],ms.inputs[0]); ms.inputs[1].default_value=1.3; b.inputs['Emission Color'].default_value=(.36,.08,1.,1); L(ms.outputs[0],b.inputs['Emission Strength'])
FO=fios('FiosOuro',MO,30); FS=fios('FiosBreu',mk,34); FR=fios('FiosRoxo',MR,12)
mf,n,L,b=mat('Fumaca'); n.remove(b); pv=n.new('ShaderNodeVolumePrincipled'); pv.inputs['Color'].default_value=(.05,.03,.09,1); pv.inputs['Anisotropy'].default_value=.2; tc=n.new('ShaderNodeTexCoord'); ln=n.new('ShaderNodeVectorMath'); ln.operation='LENGTH'; L(tc.outputs['Object'],ln.inputs[0]); mv=n.new('ShaderNodeMapping'); L(tc.outputs['Object'],mv.inputs[0]); nz=n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=2.3; nz.inputs['Detail'].default_value=4; nz.inputs['Distortion'].default_value=1.1; L(mv.outputs[0],nz.inputs[0])
a1=n.new('ShaderNodeMath'); a1.operation='MULTIPLY_ADD'; L(ln.outputs['Value'],a1.inputs[0]); a1.inputs[1].default_value=-.62; L(nz.outputs[0],a1.inputs[2]); a2=n.new('ShaderNodeMapRange'); L(a1.outputs[0],a2.inputs[0]); a2.inputs[1].default_value=.02; a2.inputs[2].default_value=.34; a2.inputs[3].default_value=0; DF=n.new('ShaderNodeMath'); DF.operation='MULTIPLY'; L(a2.outputs[0],DF.inputs[0]); L(DF.outputs[0],pv.inputs['Density']); L(pv.outputs[0],n['Material Output'].inputs['Volume'])
def bola(nome,m): bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=4,radius=1); me=bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool)); me.materials.append(m); return link(nome,me)
BO=bola('NucleoOuro',MC); BS=bola('NucleoBreu',mk); FU=bola('Fumaca',mf); FA=[bola('f',MO) for _ in range(100)]
rf=np.random.default_rng(11); fa=[(rf.uniform(ERGUE[1]-20,min(CAI[1]+1,N)),rf.uniform(22,60),rf.normal(0,1,3),rf.uniform(0,6.28),rf.uniform(.0009,.0024)) for _ in FA]
for q,L_ in((0,[FO,BO]+FA),(1,[FS,FR,BS])):
    for o in L_: o.hide_render=not MAGIA[q]
def forca(q,f): at=ATRASO[q]; s=f/24; return MAGIA[q]*smooth(ERGUE[1]-16+at*(ERGUE[0]>0),ERGUE[1]+6+at*(ERGUE[0]>0),f)*(1-smooth(CAI[0]-8+at,CAI[1]-5+at,f))*(1+.13*math.sin(s*31+q)+.09*math.sin(s*47+2*q)+.07*math.sin(s*13))
def centro(q,f): p=P[q]; f=int(min(max(f,1),N)); c=V(p['mao'][f-1]); e=V(p['eixo'][f-1]); s=1 if q==0 else -1; nrm=V((s,0,0)); nrm=(nrm-e*nrm.dot(e)); nrm=nrm.normalized() if nrm.length>.2 else V((s*.5,0,-.8)); return c+nrm*.085+e*.035,nrm,e
def magia(f):
    s=f/24
    for q,(o,rmin,rmax,gr) in((0,(FO,.014,.088,.00085)),(1,(FS,.012,.125,.0046)),(1,(FR,.02,.11,.0009))):
        c,nr,e=centro(q,f); k=max(forca(q,f),0); lado=nr.cross(e)
        for i,sp_ in enumerate(o.data.splines):
            r=np.random.default_rng(100*i+q+(7 if o is FR else 0)); an=i%3; ax=V(r.normal(0,1,3)).normalized(); ax=(ax+nr*1.1).normalized() if q or i>=21 else (Q(nr.orthogonal(),(.25,1.15,-.95)[an]+.25*math.sin(s*.9+an))@nr).normalized(); u=ax.orthogonal().normalized(); v=ax.cross(u); vel=r.uniform(2.2,4.4)*(1 if q==0 else -.62); fase=r.uniform(0,6.28); arco=r.uniform(1.3,3.2); R=r.uniform(rmin,rmax)*(.55+.45*k); per=r.uniform(.7,1.5); vida=(s/per+r.uniform(0,1))%1; esc=math.sin(math.pi*vida)**.7*min(k*1.3,1); anel=q==0 and i<21
            if anel: R=(.040,.062,.086)[an]*(1+.10*((i//3)%3-1))*(.6+.4*k); arco=r.uniform(1.6,4.6); vel=(2.6,-1.9,1.3)[an]*r.uniform(.9,1.1)
            for j,pt in enumerate(sp_.points):
                t=j/23; a=fase+vel*s+arco*t; rr=R if anel else R*(1+.5*(vida-.4)+(.55*t if q else .22*t)); p=c+u*math.cos(a)*rr+v*math.sin(a)*rr+ax*(t-.5)*R*(.05 if anel else .8); nn=noise.noise_vector(p*(13 if q==0 else 8)+V((0,0,-s*1.3 if q==0 else s*.9))); p+=nn*(.0025 if anel else .020 if q==0 else .055)*(.3+t)
                if q: p+=V((0,0,-.10*t*t*(1.3-.5*k)))                                         # a sombra escorre, a luz sobe
                elif not anel: p+=V((0,0,.075*t*t))
                pt.co=(*p,1); pt.radius=max(gr*esc*math.sin(math.pi*min(t*.96+.04,1))**.8*r.uniform(.6,1.3),1e-6)
    kg,ks=max(forca(0,f),0),max(forca(1,f),0); c,_,_=centro(0,f); BO.location=c; BO.scale=(.0165*kg**.6+1e-5,)*3; LG.location=c; LG.data.energy=2.3*kg; c,_,_=centro(1,f); BS.location=c; BS.scale=(.030*ks**.6+1e-5,)*3; LS.location=c+V((-.03,-.05,0)); LS.data.energy=3.*ks; FU.location=c+V((-.02,0,-.03)); FU.scale=(.20,.17,.21); mv.inputs['Location'].default_value=(.35*s,.1*s,.75*s); FU.hide_render=True
    for o,(t0,vi,d,fs,tm) in zip(FA,fa):
        t=(f-t0)/vi
        if not 0<t<1 or not MAGIA[0]: o.scale=(1e-5,)*3; continue
        c,nr,_=centro(0,t0); d=V(d); p=c+d*.035+V((.10*d.x*t+.05*math.sin(fs+t*7)*t+.10*t,.12*d.y*t,.05*t+.42*t*t)); o.location=p; o.scale=(tm*math.sin(math.pi*min(t*1.02,1))**.5*(max(forca(0,t0),.25))**.4+1e-6,)*3
# ------------------------------------------------ o cajado, inteiro (dois braços) até rachar
CJ=None
def faz_cajado():
    """o cajado do jogo, com o braço partido refeito: aqui ele ainda está inteiro. Com racha, a madeira entre as mãos ganha malha fina"""
    global CJ
    bpy.ops.import_scene.gltf(filepath=DD+'cajado.glb'); o=bpy.context.selected_objects[0]; o.name='Cajado'; o.rotation_mode='XYZ'; o.location=(0,0,ALT_CAJADO); me=o.data
    if 'custom_normal' in me.attributes: me.attributes.remove(me.attributes['custom_normal'])
    bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); vis=set(); eixo=V((.020,-.002,.56))
    for v in list(bm.verts):                                # tira as lascas soltas da quebra
        if v in vis: continue
        ilha=[v]; vis.add(v)
        for u in ilha:
            for e in u.link_edges:
                w=e.other_vert(u)
                if w not in vis: vis.add(w); ilha.append(w)
        if len(ilha)<400 and min(u.co.z for u in ilha)>.58: bmesh.ops.delete(bm,geom=ilha,context='VERTS')
    fs=[f for f in bm.faces if f.calc_center_median().z>.59 and (f.calc_center_median().x-eixo.x)>.15*(f.calc_center_median().z-.60)-.004]; toco=[f for f in bm.faces if f.calc_center_median().z>.615 and f.calc_center_median().x<eixo.x-.014]; d=bmesh.ops.duplicate(bm,geom=fs)['geom']
    for v in [x for x in d if isinstance(x,bmesh.types.BMVert)]: r=v.co-eixo; v.co=eixo+V((-r.x*1.06,-r.y*.8,r.z*.93-.004))
    from mathutils.bvhtree import BVHTree
    novo=[x for x in d if isinstance(x,bmesh.types.BMFace)]; iv={v:i for i,v in enumerate({v for f in novo for v in f.verts})}; T_=BVHTree.FromPolygons([v.co.copy() for v in iv],[[iv[v] for v in f.verts] for f in novo])
    for v in {v for f in toco for v in f.verts}:             # o toco some dentro do braço refeito
        c,nn,_,_=T_.find_nearest(v.co)
        if (v.co-c).dot(nn)>-.0015: v.co=v.co.lerp(c-nn*.0015,smooth(.605,.635,v.co.z))
    if RACHA:
        za,zb=altura_mao(0,0)-ALT_CAJADO-.035,max(altura_mao(1,0)-ALT_CAJADO+.035,.112); meio=lambda c:perfil(c.z)[0]
        for lim,larg in((.004,.03),(.002,.022),(.0011,.015),(.0007,.010)):
            E=[]
            for e in bm.edges:
                c=(e.verts[0].co+e.verts[1].co)/2
                if e.calc_length()>lim and zb-.02<c.z<za+.02:
                    m=meio(c)
                    if c.y<m[1] and abs(c.x-m[0]-desvio(c.z))<larg: E.append(e)
            bmesh.ops.subdivide_edges(bm,edges=E,cuts=1); bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>3])
    bm.to_mesh(me); bm.free(); me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool)); me.attributes.new('racha','FLOAT','POINT')
    m=me.materials[0]; n,L=m.node_tree.nodes,m.node_tree.links.new; b=n['Principled BSDF']; k=b.inputs['Base Color'].links[0].from_socket; a=n.new('ShaderNodeAttribute'); a.attribute_name='racha'; L(rampa_racha(n,L,k,a.outputs['Fac']),b.inputs['Base Color'])
    v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); CJ=dict(o=o,v=v.reshape(-1,3).copy())
    if RACHA:
        x,y,z=CJ['v'].T; i=np.nonzero((z>zb-.02)&(z<za+.02))[0]; c=np.array([perfil(t)[0] for t in np.linspace(zb-.02,za+.02,60)]); t=np.linspace(zb-.02,za+.02,60); cx,cy=np.interp(z[i],t,c[:,0]),np.interp(z[i],t,c[:,1]); i_=y[i]<cy; CJ.update(i=i[i_],cx=cx[i_],cy=cy[i_],za=za,zb=zb)
def desvio(z): return .0050*noise.noise(V((z*22,1.7,0)))+.0032*noise.noise(V((z*70,5.1,0)))+.0012*noise.noise(V((z*210,9.,0)))
def rampa_racha(n,L,cor,fac):
    """borda de madeira clara, fundo quase preto"""
    a=n.new('ShaderNodeMix'); a.data_type='RGBA'; e=n.new('ShaderNodeMapRange'); L(fac,e.inputs[0]); e.inputs[1].default_value=.02; e.inputs[2].default_value=.22; L(e.outputs[0],a.inputs[0]); L(cor,a.inputs[6]); a.inputs[7].default_value=(.36,.23,.12,1); b=n.new('ShaderNodeMix'); b.data_type='RGBA'; e=n.new('ShaderNodeMapRange'); L(fac,e.inputs[0]); e.inputs[1].default_value=.25; e.inputs[2].default_value=.55; L(e.outputs[0],b.inputs[0]); L(a.outputs[2],b.inputs[6]); b.inputs[7].default_value=(.004,.003,.002,1); return b.outputs[2]
def racha(f):
    """a linha desce da mão de Gaspar até a de Abel, aos trancos; no fim a madeira abre"""
    if not(CJ and RACHA): return
    u=min(max((f-RACHA[0])/(RACHA[1]-RACHA[0]),0),1); pr=sum(p*smooth(a,b,u) for a,b,p in((0,.16,.24),(.26,.42,.27),(.50,.78,.49))); abre=1+1.1*smooth(.80,.93,u); v=CJ['v'].copy(); fac=np.zeros(len(v),np.float32); i=CJ['i']; x,y,z=v[i].T; za,zb=CJ['za'],CJ['zb']; L_=za-zb; frente=za+.012-(L_+.024)*pr
    if pr>0:
        zs=np.linspace(zb-.03,za+.03,500); X_=x-CJ['cx']
        def corte(cam,w):
            q=np.abs(X_-cam)/np.maximum(w,1e-6); return np.where(w>1e-5,np.clip(1-q,0,1),0),np.where(w>1e-5,np.sign(X_-cam)*np.clip(2.2-q,0,1)*w*.35,0)
        w=.0021*abre*np.clip((z-frente)/.045,0,1)**.6*(.75+.45*np.interp(z,zs,[noise.noise(V((t*60,3,3))) for t in zs])); c0=np.interp(z,zs,[desvio(t) for t in zs]); pf,ab=corte(c0,w)
        for zr,sg,co in((za-.35*L_,1,.030),(za-.60*L_,-1,.036),(za-.80*L_,1,.024)):        # farpas que saem da linha
            t=(zr-z)/co; vivo=np.clip((zr-frente)/.05-.3,0,1); p2,_=corte(c0+sg*(zr-z)*.20,np.where((t>0)&(t<1),.0011*(1-t)*vivo*abre,0)); pf=np.maximum(pf,p2)
        v[i,1]+=(.0085*np.sqrt(pf)*min(1,.6+.4*abre)).astype(np.float32); v[i,0]+=ab.astype(np.float32); fac[i]=pf
    CJ['o'].data.vertices.foreach_set('co',v.ravel()); CJ['o'].data.attributes['racha'].data.foreach_set('value',fac); CJ['o'].data.update()
if CAJADO is not None: faz_cajado(); luz('LuzCajado',(-.55,-1.5,1.95),(0,0,1.25),(1.,.80,.58),14 if RACHA else 5.5,.4); diz('cajado',len(CJ['v']))
# ------------------------------------------------ câmera: abre das mãos para o vazio
cd=bpy.data.cameras.new('Cam'); C=link('Cam',cd); S.camera=C; cd.sensor_width=36; cd.clip_end=500; cd.dof.use_dof=True; cd.dof.aperture_fstop=2.; cd.dof.aperture_blades=7
def camera(f):
    s=f/24; de,al,le=camera_em(f); de,al=V(de),V(al); m=V((math.sin(s*1.3)+.4*math.sin(s*2.9),0,math.sin(s*1.7+1)+.4*math.sin(s*3.3)))*.0035; de+=m; al+=m*.6; C.location=de; C.rotation_mode='QUATERNION'; C.rotation_quaternion=(al-de).to_track_quat('-Z','Y'); cd.lens=le; cd.dof.focus_distance=(V((0,-.15,1.5))-de).length if CAJADO is None else (al-de).length*min(1,abs((de.y+.02)/((al-de).y or 1)))
def quadro(f):
    poe_gente(f); magia(f); racha(f); camera(f)
W,H=map(int,op.get('res','1920x854').split('x')); S.render.engine='CYCLES'; y=S.cycles; y.samples=int(op.get('am',48)); y.use_adaptive_sampling=True; y.adaptive_threshold=.03; y.use_denoising=True; y.denoiser='OPENIMAGEDENOISE'; y.max_bounces=5; y.volume_bounces=0; y.volume_step_rate=2. if hasattr(y,'volume_step_rate') else 0; y.diffuse_bounces=2; y.glossy_bounces=2; y.transmission_bounces=1; y.transparent_max_bounces=4; y.caustics_reflective=y.caustics_refractive=False; y.sample_clamp_indirect=2.; y.sample_clamp_direct=10; y.use_light_tree=True; S.render.resolution_x,S.render.resolution_y=W,H; S.render.fps=24; S.render.use_motion_blur=True; S.render.motion_blur_shutter=.5; S.render.motion_blur_position='START'; S.render.use_persistent_data=False
if op.get('gpu')=='1':
    pf=bpy.context.preferences.addons['cycles'].preferences; 
    for tipo in('OPTIX','CUDA'):
        try: pf.compute_device_type=tipo; pf.get_devices()
        except Exception: continue
        [setattr(d,'use',d.type==tipo) for d in pf.devices]
        if any(d.use for d in pf.devices): break
    else: sys.exit('Nenhuma placa NVIDIA encontrada pelo Blender. Atualize o driver da placa.')
    y.device='GPU'; y.denoising_use_gpu=True; diz('placa',[d.name for d in pf.devices if d.use])
if op.get('borda'): S.render.use_border=S.render.use_crop_to_border=True; S.render.border_min_x,S.render.border_min_y,S.render.border_max_x,S.render.border_max_y=map(float,op['borda'].split(','))
if op.get('fios'): S.render.threads_mode='FIXED'; S.render.threads=int(op['fios'])
S.view_settings.view_transform='AgX'; vl=S.view_layers[0]; vl.use_pass_mist=True; w.mist_settings.start=3.; w.mist_settings.depth=400.; w.mist_settings.falloff='LINEAR'
sai=op.get('saida',os.path.join(AQUI,'cru')); os.makedirs(sai,exist_ok=True); 
S.render.use_compositing=False; S.render.image_settings.media_type='MULTI_LAYER_IMAGE'; S.render.image_settings.file_format='OPEN_EXR_MULTILAYER'; S.render.image_settings.color_depth='16'; S.render.image_settings.exr_codec='ZIP'; diz('cena pronta')
q=op.get('quadros',f'1-{N}'); Fs=[f for p in q.split(',') for f in range(int(p.split('-')[0]),int(p.split('-')[-1])+1)]; a,b=map(int,op.get('parte','0/1').split('/')); Fs=Fs[a::b]; Fs=Fs[::int(op.get('passo',1))]+([Fs[-1]] if (len(Fs)-1)%int(op.get('passo',1)) else [])       # passo=2: um sim, outro não, e sempre o último
# camada=base: tudo menos os fios da magia (basta um quadro sim, outro não). camada=magia: só os fios, gente e pedras recortando (todos os quadros)
CM=op.get('camada','tudo'); MAG=[FO,FS,FR,BO,BS]+FA
if CM=='base':
    for o in MAG: o.visible_camera=False
if CM=='magia':
    for o in S.objects:
        if o in MAG or o.type in('CAMERA','LIGHT'): continue
        if o.name.startswith(('P0_','P1_','Cajado')): o.is_holdout=True
        else: o.hide_render=True
    S.render.film_transparent=True; bg.inputs[1].default_value=0; y.max_bounces=0; y.use_denoising=False; y.use_adaptive_sampling=False; y.samples=int(op.get('am',96))
for f in Fs:
    alvo=f'{sai}/q_{f:04d}.exr'
    if op.get('pula')=='1' and os.path.exists(alvo): continue
    S.frame_set(f); quadro(f); bpy.context.view_layer.update(); from bpy_extras.object_utils import world_to_camera_view as wc; json.dump(dict(c=list(wc(S,C,centro(1,f)[0])),k=max(forca(1,f),0),nasc=[ERGUE[1]-10+ATRASO[1],CAI[0]-3,CAI[1]],longe=LONJURA,esc=cd.lens/36/(centro(1,f)[0]-C.location).length),open(f'{sai}/q_{f:04d}.json','w')); tmp=f'{sai}/tmp_{f:04d}.exr'; S.render.filepath=tmp; bpy.ops.render.render(write_still=True); os.replace(tmp,alvo); diz('quadro',f)
