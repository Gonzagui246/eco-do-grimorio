"""Cutscene da lenha: junta o Lio, o cenário, a atuação, as peças que voam, a luz e a câmera, e renderiza.
blender -b --python final.py -- lio=Lio.blend cen=cenario_lenha.blend repo=<pasta lio do jogo> saida=<pasta> quadros=1-120 res=1920x854 am=64"""
import sys,os; AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,AQUI)
from acao import *; import time; T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True)
TETA=math.radians(-50); LP=V((.7598,.5724,.004)); W0=M.Translation(LP)@M.Rotation(TETA,4,'Z'); CEPO_ALTO=.40
def cen(f):
    """câmera: um avanço só, com a mão de quem filma; o baque do machado treme a imagem"""
    s=(f-1)/24; a=smooth(4,112,f); a=.55*a+.45*smooth(44,116,f)
    de=V((-.11,-4.13,.78)).lerp(V((-.31,-1.50,1.10)),a); al=V((.41,.37,1.20)).lerp(V((.44,.27,1.30)),smooth(30,100,f)); al.z-=.20*smooth(33,42,f)*(1-smooth(50,84,f))
    m=V((math.sin(s*1.31)+.5*math.sin(s*2.9+1),math.sin(s*1.07+2),math.sin(s*1.53+4)+.5*math.sin(s*3.3)))*.0042; de+=m; al+=V((math.sin(s*1.9+1),0,math.sin(s*1.6+3)))*.0050
    k=f-BATE
    if k>=0: t=math.exp(-k*.38); al+=V((.010*math.sin(k*2.6),0,-.020*math.cos(k*2.1)))*t; de+=V((0,0,-.006*math.cos(k*1.9)))*t
    return de,al,30.+5.*a
def nova(nome,data): o=bpy.data.objects.new(nome,data); bpy.context.scene.collection.objects.link(o); return o
def luz(nome,tipo,p,alvo,cor,w,tam=1.):
    l=bpy.data.lights.new(nome,tipo); l.color=cor; l.energy=w; o=nova(nome,l); o.location=p
    if tipo=='AREA': l.shape='DISK'; l.size=tam
    elif tipo=='SUN': l.angle=tam
    else: l.shadow_soft_size=tam
    o.lightgroup=nome
    if alvo is not None: o.rotation_mode='QUATERNION'; o.rotation_quaternion=(V(alvo)-V(p)).to_track_quat('-Z','Y')
    return o
def chaves(o,L,f0=1):
    """grava posição e giro quadro a quadro (lista de matrizes)"""
    a=bpy.data.actions.new(o.name); o.rotation_mode='QUATERNION'; o.animation_data_create(); o.animation_data.action=a; sl=a.slots.new('OBJECT',o.name); o.animation_data.action_slot=sl; cb=a.layers.new('c').strips.new(type='KEYFRAME').channelbag(sl,ensure=True); ant=None; R=[]
    for m in L: l,q,s=m.decompose(); q=-q if ant is not None and q.dot(ant)<0 else q; ant=q; R.append((*l,*q,*s))
    for i,(p,j) in enumerate([('location',j) for j in range(3)]+[('rotation_quaternion',j) for j in range(4)]+[('scale',j) for j in range(3)]):
        fc=cb.fcurves.new(p,index=j); fc.keyframe_points.add(len(L)); fc.keyframe_points.foreach_set('co',[v for k,r in enumerate(R) for v in(k+f0,r[i])]); [setattr(kp,'interpolation','LINEAR') for kp in fc.keyframe_points]; fc.update()
def pecas(op,chao=.0):
    """as duas metades que se abrem e os cavacos que voam: física simples, igual em toda máquina"""
    r=np.random.default_rng(17); cx=W0@V((-.076,-.953,0)); base=M.Translation(V((cx.x,cx.y,0)))@M.Rotation(TETA,4,'Z'); L={'metade_a':[],'metade_b':[]}; t0=BATE-.7
    for nome,s,vx,vz,giro in(('metade_a',1,.66,1.55,1.),('metade_b',-1,.74,1.30,.94)):
        for f in range(1,N+1):
            t=max((f-t0)/24,0.); zc=CEPO_ALTO-.012; cai=(vz+math.sqrt(vz*vz+2*9.8*(zc-.075)))/9.8; x=vx*(1-math.exp(-t*3.0))/(1-math.exp(-3.0)); u=min(t/cai,1.); z=zc+vz*t-4.9*t*t if t<cai else .075
            if t>=cai: q=t-cai; z+=.055*abs(math.sin(q*13))*math.exp(-q*7.5)
            inc=math.radians(97*giro)*u**1.25+(math.radians(13)*math.exp(-(t-cai)*6)*math.sin((t-cai)*15) if t>=cai else 0); vira=.35*s*(1-math.exp(-t*2.2)); topo=.17*u                    # o miolo desce para perto do chão quando deita
            L[nome].append(base@M.Translation(V((s*(x+.0),-.10*(1-math.exp(-t*2)),z)))@M.Rotation(vira,4,'Z')@M.Rotation(s*inc,4,'Y'))
        chaves(bpy.data.objects[nome],L[nome])
    m=bpy.data.materials.get('claro')
    for k in range(44):
        c=r.uniform(.010,.034); w=r.uniform(.005,.016); h=r.uniform(.0015,.005); v=[(a*c*(1+.25*r.normal()),b*w*(1+.3*r.normal()),d*h) for a in(-1,1) for b in(-1,1) for d in(-1,1)]; me=bpy.data.meshes.new('Cavaco'); me.from_pydata(v,[],[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]); me.uv_layers.new(name='UV').data.foreach_set('uv',r.uniform(0,1,48)); me.attributes.new('tinta','FLOAT','POINT').data.foreach_set('value',np.full(8,r.uniform(.42,.6),np.float32)); me.materials.append(m); o=nova('Cavaco',me)
        a=r.uniform(0,6.283); lat=r.choice((-1,1))*abs(r.normal(.9,.5)); v0=(W0.to_3x3()@V((lat*1.25,-abs(r.normal(.5,.7))+.25*r.normal(),0))); vz=abs(r.normal(2.0,1.0))+.4; p0=V((cx.x,cx.y,r.uniform(.42,.76)))+V((r.normal(0,.03),r.normal(0,.03),0)); ex=V(r.normal(0,1,3)).normalized(); wv=r.uniform(8,34); Lm=[]; p=p0.copy(); v=v0+V((0,0,vz)); an=r.uniform(0,6.28); chao_=.012; parado=False
        for f in range(1,N+1):
            t=(f-t0)/24
            if t<=0: Lm.append(M.Translation(V((cx.x,cx.y,.2)))@M.Scale(.001,4)); continue
            if not parado:
                for _ in range(4):
                    dt=1/96; v.z-=9.8*dt; v*=1-1.1*dt; p+=v*dt; an+=wv*dt
                    if p.z<chao_ and v.z<0:
                        p.z=chao_; v=V((v.x*.35,v.y*.35,-v.z*.22)); wv*=.35
                        if abs(v.z)<.25: parado=True
            Lm.append(M.Translation(p)@M.Rotation(an,4,ex))
        chaves(o,Lm)
CASA=M.Translation(V((-5.1,7.3,0)))@M.Rotation(math.radians(25),4,'Z'); JAN=(2.02,2.74,.98,1.70)      # os mesmos números do cenario.py
def janela(op):
    """a janela com fogo aceso lá dentro: vidro velho iluminado por trás, um pouco de luz nas pedras e no chão, e o vão fechado atrás"""
    a,b,c,d=JAN; w=float(op.get('janela',1.)); m=bpy.data.materials.new('JanelaAcesa'); m.use_nodes=True; n=m.node_tree.nodes; L=m.node_tree.links.new; n.clear(); out=n.new('ShaderNodeOutputMaterial'); em=n.new('ShaderNodeEmission'); gl=n.new('ShaderNodeBsdfGlossy'); gl.inputs['Roughness'].default_value=.08; gl.inputs['Color'].default_value=(.05,.055,.07,1); ad=n.new('ShaderNodeAddShader'); L(em.outputs[0],ad.inputs[0]); L(gl.outputs[0],ad.inputs[1]); L(ad.outputs[0],out.inputs[0]); uv=n.new('ShaderNodeUVMap')
    def gota(cx,cy,ex,ey):                                                   # mancha de luz do fogo no vidro
        mp=n.new('ShaderNodeMapping'); mp.inputs['Location'].default_value=(-cx/ex,-cy/ey,0); mp.inputs['Scale'].default_value=(1/ex,1/ey,1); L(uv.outputs[0],mp.inputs[0]); g=n.new('ShaderNodeTexGradient'); g.gradient_type='SPHERICAL'; L(mp.outputs[0],g.inputs[0]); return g.outputs[1]
    def soma(x,kx,y,ky):
        z=n.new('ShaderNodeMath'); z.operation='MULTIPLY'; L(x,z.inputs[0]); z.inputs[1].default_value=kx; q=n.new('ShaderNodeMath'); q.operation='MULTIPLY_ADD'; L(y,q.inputs[0]); q.inputs[1].default_value=ky; L(z.outputs[0],q.inputs[2]); return q.outputs[0]
    nz=n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value=5.; nz.inputs['Detail'].default_value=4; L(uv.outputs[0],nz.inputs[0]); s1=soma(gota(.36,.22,.95,1.05),.85,gota(.40,.20,.20,.26),1.6); mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; L(s1,mu.inputs[0]); mr=n.new('ShaderNodeMapRange'); L(nz.outputs[0],mr.inputs[0]); mr.inputs[1].default_value=.3; mr.inputs[2].default_value=.7; mr.inputs[3].default_value=.45; mr.inputs[4].default_value=1.25; L(mr.outputs[0],mu.inputs[1]); r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=0; e[0].color=(.010,.004,.002,1); e[1].position=1; e[1].color=(1.,.62,.22,1); x=e.new(.35); x.color=(.42,.13,.028,1); L(mu.outputs[0],r.inputs[0]); L(r.outputs[0],em.inputs[0]); em.inputs[1].default_value=2.4*w
    me=bpy.data.meshes.new('Vidro'); Y=.082; me.from_pydata([(a-.01,Y,c-.01),(b+.01,Y,c-.01),(b+.01,Y,d+.01),(a-.01,Y,d+.01)],[],[(0,1,2,3)]); me.uv_layers.new(name='UVMap').data.foreach_set('uv',[0,0,1,0,1,1,0,1]); me.materials.append(m); o=nova('JanelaVidro',me); o.matrix_world=CASA; o.lightgroup='Janela'
    es=bpy.data.materials.new('Vao'); es.use_nodes=True; es.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.02,.018,.016,1); me=bpy.data.meshes.new('Vao'); Y=.13; me.from_pydata([(a-.5,Y,c-.45),(b+.5,Y,c-.45),(b+.5,Y,d+.5),(a-.5,Y,d+.5)],[],[(0,1,2,3)]); me.materials.append(es); o=nova('JanelaVao',me); o.matrix_world=CASA
    p=CASA@V(((a+b)/2,-.10,(c+d)/2)); l=luz('Janela','AREA',p,CASA@V(((a+b)/2,-2.2,.1)),(1.,.47,.16),18.*w,.55); l.lightgroup='Janela'
def monta(op):
    leve=op.get('leve')=='1'; bpy.ops.wm.open_mainfile(filepath=op['lio']); S=bpy.context.scene; A=bpy.data.objects['Esqueleto']
    for o in list(bpy.data.objects):
        if o.type in('LIGHT','CAMERA') or o.name=='Fundo' or o.name=='ColisorPernas' and False or (o.name.endswith('_tela') and o.type=='CURVES'): bpy.data.objects.remove(o)
    A.animation_data_clear(); [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]
    for o in bpy.data.objects:
        if o.parent is None and any(m.type=='ARMATURE' for m in o.modifiers): o.parent=A
        for m in o.modifiers:
            if m.type=='SUBSURF' and op.get('sub')!='1': m.render_levels=0
    D=np.load(op.get('acao',os.path.join(AQUI,'acao.npz'))); grava(A,{str(b):[(Q(q.tolist()),V(l.tolist())) for q,l in zip(D['q'][i],D['l'][i])] for i,b in enumerate(D['ossos'])}); A.rotation_mode='XYZ'; A.rotation_euler=(0,0,TETA); A.location=LP
    for pb in A.pose.bones: pb.rotation_mode='QUATERNION'
    m=bpy.data.materials['Cabelo']; n=m.node_tree.nodes; L=m.node_tree.links.new; h=next(x for x in n if x.type=='BSDF_HAIR_PRINCIPLED'); out=next(x for x in n if x.type=='OUTPUT_MATERIAL'); mu=n.new('ShaderNodeVectorMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=(.86,.78,.70); L(h.inputs['Color'].links[0].from_socket,mu.inputs[0]); L(mu.outputs[0],h.inputs['Color']); h.inputs['Roughness'].default_value=.27; es=n.new('ShaderNodeBsdfDiffuse'); es.inputs[0].default_value=(.012,.010,.009,1); mx=n.new('ShaderNodeMixShader'); mx.inputs[0].default_value=float(op.get('cabelo',.30)); L(h.outputs[0],mx.inputs[1]); L(es.outputs[0],mx.inputs[2]); L(mx.outputs[0],out.inputs[0])      # menos prata sob o céu aberto
    lio=set(bpy.data.objects); diz('lio no lugar')
    with bpy.data.libraries.load(op['cen']) as (de,pa): pa.objects=list(de.objects)
    mu=next(x for x in bpy.data.materials['casca2'].node_tree.nodes if x.type=='MIX'); next(i for i in mu.inputs if i.enabled and i.name=='B').default_value=(.030,.029,.013,1)          # o musgo das toras soltas ficava verde-água na luz fria
    col=bpy.data.collections.new('Cenario'); S.collection.children.link(col); [col.objects.link(o) for o in pa.objects]
    if op.get('repo'):                                                      # texturas do próprio jogo
        for i in bpy.data.images:
            p=i.filepath.replace('\\','/')
            if '/texturas/' in p and not i.packed_file: i.filepath=os.path.join(op['repo'],'assets','environments','texturas',*p.split('/texturas/')[1].split('/')); i.reload()
    import bmesh; pl=bpy.data.objects['Pilha'].data; bm=bmesh.new(); bm.from_mesh(pl); fora=[v for v in bm.verts if .32<v.co.x<.84 and -.79<v.co.y<-.03]; bmesh.ops.delete(bm,geom=fora,context='VERTS'); bm.to_mesh(pl); bm.free()          # duas achas soltas que ficavam no pé dele e onde a metade cai
    antes=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=os.path.join(op['repo'],'assets','environments','lenha','lenha.glb')); novos=[o for o in bpy.data.objects if o not in antes]; ma=next(o for o in novos if o.name.split('.')[0]=='machado'); la=next(o for o in novos if o.name.split('.')[0]=='lampiao'); ma.parent=la.parent=None; [bpy.data.objects.remove(o) for o in novos if o not in(ma,la)]
    import cena_lenha as CL
    P=op['repo']+'/assets/environments/texturas/'; CL.material(ma.data.materials[0],P+'ph_wooden_axe',(.85,.82,.80),1.,1.)
    for m in la.data.materials: CL.material(m,P+'ph_wooden_lantern_01',(.62,.58,.54),1.,0.)
    chaves(ma,[W0@M(m.tolist()) for m in D['machado']]); la.matrix_world=M.Translation(V((-.86,.30,.0)))@M.Rotation(.6,4,'Z'); pecas(op); diz('cenário e peças')
    # luz: fim de tarde frio, céu aberto do lado da trilha, um lampião fraco no chão
    w=bpy.data.worlds.new('Tarde'); S.world=w; w.use_nodes=True; n=w.node_tree.nodes; L=w.node_tree.links.new; n.clear(); out=n.new('ShaderNodeOutputWorld'); mx=n.new('ShaderNodeMixShader'); lp=n.new('ShaderNodeLightPath'); b1,b2=n.new('ShaderNodeBackground'),n.new('ShaderNodeBackground'); L(lp.outputs['Is Camera Ray'],mx.inputs[0]); L(b1.outputs[0],mx.inputs[1]); L(b2.outputs[0],mx.inputs[2]); L(mx.outputs[0],out.inputs[0]); w.lightgroup='Ceu'; tc=n.new('ShaderNodeTexCoord'); sp=n.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'],sp.inputs[0])
    def rampa(cs):
        r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position,e[0].color=cs[0][0],(*cs[0][1],1); e[1].position,e[1].color=cs[-1][0],(*cs[-1][1],1)
        for p,c in cs[1:-1]: x=e.new(p); x.color=(*c,1)
        return r
    cl=rampa([(0.,(.018,.022,.028)),(.44,(.027,.034,.042)),(.52,(.185,.21,.255)),(.62,(.24,.285,.335)),(1.,(.29,.35,.42))]); mm=n.new('ShaderNodeMath'); mm.operation='MULTIPLY_ADD'; mm.inputs[1].default_value=.5; mm.inputs[2].default_value=.5; L(sp.outputs[2],mm.inputs[0]); L(mm.outputs[0],cl.inputs[0]); L(cl.outputs[0],b1.inputs[0]); b1.inputs[1].default_value=float(op.get('amb',1.25))
    nz=n.new('ShaderNodeTexNoise'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=(1.2,1.2,4.2); L(tc.outputs['Generated'],mp.inputs[0]); L(mp.outputs[0],nz.inputs[0]); nz.inputs['Scale'].default_value=2.3; nz.inputs['Detail'].default_value=6; cc=rampa([(.30,(.115,.120,.155)),(.55,(.200,.190,.225)),(.72,(.340,.300,.325))]); L(nz.outputs[0],cc.inputs[0]); L(cc.outputs[0],b2.inputs[0]); b2.inputs[1].default_value=float(op.get('ceu',.62))
    e=float(op.get('luz',1.)); luz('Chave','AREA',(-3.6,-3.3,4.6),(.6,.4,1.3),(.80,.88,1.),340*e,2.8); luz('Contra','AREA',(4.6,4.4,4.6),(.6,.4,1.4),(.74,.83,1.),75*e,2.4); luz('Contra2','AREA',(-2.6,4.6,3.6),(.6,.4,1.3),(.72,.81,1.),48*e,1.6); luz('Lampiao','POINT',(-.86,.30,.20),None,(1.,.56,.24),float(op.get('lamp',30.)),.035)
    janela(op)
    c=bpy.data.cameras.new('Lenha'); co=nova('Lenha',c); S.camera=co; c.sensor_width=36; c.clip_end=400; c.dof.use_dof=True; c.dof.aperture_fstop=float(op.get('f',2.4)); c.dof.aperture_blades=7
    Lm=[]; 
    for f in range(1,N+1): de,al,le=cen(f); Lm.append(M.LocRotScale(de,(al-de).to_track_quat('-Z','Y'),None)); c.lens=le; c.keyframe_insert('lens',frame=f)
    chaves(co,Lm); W,H=map(int,op.get('res','1920x854').split('x')); am=int(op.get('am',64))
    S.render.engine='CYCLES'; y=S.cycles; y.samples=am; y.use_adaptive_sampling=True; y.adaptive_threshold=.02; y.use_denoising=True; y.denoiser='OPENIMAGEDENOISE'; y.max_bounces=6; y.diffuse_bounces=3; y.glossy_bounces=3; y.transmission_bounces=3; y.transparent_max_bounces=14; y.caustics_reflective=y.caustics_refractive=False; y.sample_clamp_indirect=3; y.sample_clamp_direct=12; y.use_light_tree=True; S.render.resolution_x,S.render.resolution_y,S.render.resolution_percentage=W,H,100; S.render.fps=24; S.frame_start,S.frame_end=1,N; S.render.use_persistent_data=op.get('persiste')=='1'; S.view_settings.view_transform='AgX'; S.view_settings.look='None'; S.render.use_motion_blur=op.get('borrao','1')=='1'; S.render.motion_blur_shutter=.5
    mexe=('machado','metade','Cavaco','Mao','Manga','Pulso','CurtaL','CurtaR','FaixaBraco','Cotovelo')
    for o in bpy.data.objects:
        if o.type in('MESH','CURVES'): o.cycles.use_motion_blur=o.name.startswith(mexe); o.cycles.use_deform_motion=o.name.startswith(mexe[3:])
    vl=S.view_layers[0]; vl.use_pass_mist=True; S.world.mist_settings.start=2.; S.world.mist_settings.depth=60.; S.world.mist_settings.falloff='LINEAR'
    return S,A
PISCA=[(1,0),(38.2,0),(40,.9),(42.5,1),(47,.15),(52,0),(83,0),(85.4,1),(86.4,1),(90,.12),(93,0),(120,0)]       # fecha os olhos no baque e pisca uma vez no rosto de perto
class Olhos:
    """abre e fecha as pálpebras quadro a quadro com as posições do piscar.npz"""
    def __init__(s,arq):
        D=np.load(arq); s.i,s.p,s.c=D['i'],D['p'],D['cil']; s.m=bpy.data.objects['Cabeca'].data; s.l=bpy.data.objects['Cilios'].data; s.v=np.empty(len(s.m.vertices)*3,np.float32); s.m.vertices.foreach_get('co',s.v); s.v=s.v.reshape(-1,3); s.q=np.empty(len(s.l.points)*3,np.float32); s.l.attributes['position'].data.foreach_get('vector',s.q); s.q=s.q.reshape(-1,3); s.b=0.
    def poe(s,b):
        b=float(min(max(b,0),1))
        if abs(b-s.b)<1e-4: return
        s.b=b; n=len(s.p); u=b*n; k=min(int(u),n-1); t=u-k; mix=lambda base,L:(L[k-1] if k else base)*(1-t)+L[k]*t; v=s.v.copy(); v[s.i]=mix(s.v[s.i],s.p); s.m.vertices.foreach_set('co',v.ravel()); s.m.update(); s.l.attributes['position'].data.foreach_set('vector',mix(s.q,s.c).ravel()); s.l.update_tag()
def foco(S,A,f):
    """o foco sai da tora e vai para o rosto"""
    ca=S.camera.matrix_world.translation; h=(A.matrix_world@A.pose.bones['Head'].matrix)@V((0,.06,.09)); d1=(V((0,0,.62))-ca).length; d2=(h-ca).length; w=smooth(44,72,f) if f>=33 else 1-smooth(26,33,f); return d1+(d2-d1)*max(w,.0) if f>26 else d2
def anota(S,A,f,pasta):
    """guarda câmera e boca do quadro, para a névoa e o bafo da finalização"""
    import json; c=S.camera; h=A.matrix_world@A.pose.bones['Head'].matrix@A.data.bones['Head'].matrix_local.inverted(); r=S.render
    json.dump(dict(f=f,cam=[list(x) for x in c.matrix_world],lente=c.data.lens,sensor=c.data.sensor_width,res=[r.resolution_x,r.resolution_y],boca=list(h@V((0,-.165,1.665))),rumo=list((h.to_3x3()@V((0,-1,-.12))).normalized()),foco=c.data.dof.focus_distance,abertura=c.data.dof.aperture_fstop,nevoa=[S.world.mist_settings.start,S.world.mist_settings.depth]),open(os.path.join(pasta,f'{f:04d}.json'),'w'))
def saidas(S,pasta,grupos=()):
    """cor e névoa em arquivos separados, para a finalização"""
    vl=S.view_layers[0]; vl.cycles.denoising_store_passes=bool(grupos); [vl.lightgroups.add(name=x) for x in grupos]
    g=bpy.data.node_groups.new('Saidas','CompositorNodeTree'); S.compositing_node_group=g; n=g.nodes; rl=n.new('CompositorNodeRLayers'); fo=n.new('CompositorNodeOutputFile'); fo.name='Saida'; fo.directory=pasta; fo.file_name=''; fo.format.media_type='IMAGE' if hasattr(fo.format,'media_type') else None; fo.format.file_format='OPEN_EXR'; fo.format.color_depth='16'; fo.format.exr_codec='ZIP'
    fo.file_output_items.clear()
    if grupos:                                                              # uma imagem por luz, para acertar a mistura sem renderizar de novo
        for x in grupos: fo.file_output_items.new('RGBA','luz_'+x); d=n.new('CompositorNodeDenoise'); g.links.new(rl.outputs['Combined_'+x],d.inputs['Image']); g.links.new(rl.outputs['Denoising Albedo'],d.inputs['Albedo']); g.links.new(rl.outputs['Denoising Normal'],d.inputs['Normal']); g.links.new(d.outputs[0],fo.inputs['luz_'+x])
    for s,k,t in(('Image','cor','RGBA'),('Mist','nevoa','FLOAT')): fo.file_output_items.new(t,k); g.links.new(rl.outputs[s],fo.inputs[k])
if __name__=='__main__':
    ar=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]; op=dict(a.split('=',1) for a in ar); S,A=monta(op); q=op.get('quadros','1-120'); Fs=[f for p in q.split(',') for f in(range(int(p.split('-')[0]),int(p.split('-')[-1])+1))]; os.makedirs(op['saida'],exist_ok=True)
    if op.get('gpu')=='1':
        p=bpy.context.preferences.addons['cycles'].preferences; p.compute_device_type='OPTIX'; p.get_devices(); [setattr(d,'use',d.type=='OPTIX') for d in p.devices]; S.cycles.device='GPU'; S.cycles.denoising_use_gpu=True
    if op.get('borda'): S.render.use_border=S.render.use_crop_to_border=True; S.render.border_min_x,S.render.border_min_y,S.render.border_max_x,S.render.border_max_y=map(float,op['borda'].split(','))
    S.render.image_settings.file_format='PNG'; saidas(S,op['saida'],('Chave','Contra','Contra2','Lampiao','Janela','Ceu') if op.get('grupos')=='1' else ())
    olhos=Olhos(os.path.join(AQUI,'piscar.npz')) if os.path.exists(os.path.join(AQUI,'piscar.npz')) else None
    diz('pronto',len(bpy.data.objects))
    for f in Fs:
        alvo=os.path.join(op['saida'],f'q_{f:04d}.png')
        if op.get('pula')=='1' and os.path.exists(alvo): continue
        S.frame_set(f); (olhos.poe(float(op['pisca']) if op.get('pisca') else pchip(PISCA,f)) if olhos else None); bpy.data.node_groups['Saidas'].nodes['Saida'].file_name=f'{f:04d}_'; S.camera.data.dof.focus_distance=foco(S,A,f); anota(S,A,f,op['saida']); S.render.filepath=alvo; bpy.ops.render.render(write_still=True); diz('quadro',f)
