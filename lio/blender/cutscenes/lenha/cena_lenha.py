# Cutscene "A lenha" (5 s): cenário do jogo + Lio detalhado, no Blender.  Partes: cenário, lenha e machado, atuação, luz, câmera.
import bpy,sys,os,json,math,time,numpy as np
from mathutils import Vector as V, Matrix as M, Quaternion as Q
T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True)
g=lambda x,y,z:V((x,-z,y))                                             # Godot -> Blender
CEPO=g(-4.6,-.122+.44,-4.9)                                            # topo do cepo
def importa(f):
    antes=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); return [o for o in bpy.data.objects if o not in antes]
def imagem(p,cor):
    i=bpy.data.images.load(p,check_existing=True); i.colorspace_settings.name='sRGB' if cor else 'Non-Color'; return i
def material(m,pasta,cor,asp=1.,met=0.,arq='cor',umido=0.):
    """material do jogo (cor x tinta x luz por vértice, orm, normal, recorte)"""
    m.use_nodes=True; t=m.node_tree; n=t.nodes; n.clear(); L=t.links.new; out=n.new('ShaderNodeOutputMaterial'); b=n.new('ShaderNodeBsdfPrincipled'); L(b.outputs[0],out.inputs[0]); b.inputs['Specular IOR Level'].default_value=.38
    f=lambda k: next((pasta+'/'+k+e for e in('.jpg','.png') if pasta and os.path.exists(pasta+'/'+k+e)),None)
    def mat(op,a,c):
        x=n.new('ShaderNodeMath'); x.operation=op
        for i,v in enumerate((a,c)): (L(v,x.inputs[i]) if hasattr(v,'is_linked') else setattr(x.inputs[i],'default_value',v))
        return x.outputs[0]
    if f(arq):
        x=n.new('ShaderNodeTexImage'); x.image=imagem(f(arq),True); y=n.new('ShaderNodeVectorMath'); y.operation='MULTIPLY'; y.inputs[1].default_value=cor[:3]; L(x.outputs[0],y.inputs[0]); L(y.outputs[0],b.inputs['Base Color'])
    else: b.inputs['Base Color'].default_value=(*cor[:3],1)
    if f('orm'):
        x=n.new('ShaderNodeTexImage'); x.image=imagem(f('orm'),False); s=n.new('ShaderNodeSeparateColor'); L(x.outputs[0],s.inputs[0]); L(mat('MULTIPLY',s.outputs[1],asp*(1-umido)),b.inputs['Roughness']); (L(s.outputs[2],b.inputs['Metallic']) if met else None)
    else: b.inputs['Roughness'].default_value=asp
    if f('normal'): x=n.new('ShaderNodeTexImage'); x.image=imagem(f('normal'),False); y=n.new('ShaderNodeNormalMap'); L(x.outputs[0],y.inputs[1]); L(y.outputs[0],b.inputs['Normal'])
    if f('alfa'): x=n.new('ShaderNodeTexImage'); x.image=imagem(f('alfa'),False); L(x.outputs[0],b.inputs['Alpha'])
    return b
def cenario(R,centro,raio=26.,plantas=9.,olho=None):
    """R = pasta lio/ do jogo; só o que fica a menos de `raio` do cepo"""
    A=R+'/assets/environments/'; D=json.load(open(A+'arredores/arredores.json',encoding='utf8')); col=bpy.data.collections.new('Cenário'); bpy.context.scene.collection.children.link(col); novos=importa(A+'arredores/arredores.glb'); moldes={}
    for o in novos:
        n=o.name.split('.')[0]
        if o.type!='MESH': continue
        if n.startswith(('arvore','planta')): moldes[n]=o.data; bpy.data.objects.remove(o); continue
        q=np.array([list(o.matrix_world@V(c)) for c in o.bound_box]); lo,hi=q.min(0),q.max(0); p=np.clip(np.array(centro),lo,hi); longe=np.linalg.norm((p-np.array(centro))[:2])
        if longe>raio or n.startswith('boneco'): bpy.data.objects.remove(o); continue
        [c.objects.unlink(o) for c in list(o.users_collection)]; col.objects.link(o)
    for o in novos:
        try:
            if o.type!='MESH': bpy.data.objects.remove(o)
        except ReferenceError: pass
    for m in {m for o in col.objects for m in o.data.materials if m}|{m for d in moldes.values() for m in d.materials if m}:
        d=D['materiais'].get(m.name.split('.')[0])
        if d: material(m,(A+'texturas/'+d['tex']) if d['tex'] else '',d['cor'],d['aspereza'],d['metal'])
        else: diz('sem dados',m.name)
    t=np.fromfile(A+'arredores/arvores.dat','<f4').reshape(-1,6); k=0
    for x,y,z,e,yaw,tp in t:
        p=g(x,y,z)
        if (p-centro).xy.length<raio*1.35: o=bpy.data.objects.new('mata',moldes[f'arvore_{int(tp)}']); o.location=p; o.scale=(e,)*3; o.rotation_euler=(0,0,yaw); col.objects.link(o); k+=1
    t=np.fromfile(A+'arredores/plantas.dat','<f4').reshape(-1,7); j=0
    for x,y,z,e,yaw,tp,_ in t:
        p=g(x,y,z)
        if (p-centro).xy.length<plantas: o=bpy.data.objects.new('mato',moldes[f'planta_{int(tp)}']); o.location=p; o.scale=(e,)*3; o.rotation_euler=(0,0,yaw); col.objects.link(o); j+=1
    diz('cenário',len(col.objects),'árvores',k,'plantas',j,'faces',sum(len(o.data.polygons) for o in col.objects)); return col,D
def ceu(S,forca=1.):
    w=bpy.data.worlds.new('Tarde'); S.world=w; w.use_nodes=True; n=w.node_tree.nodes; L=w.node_tree.links.new; b=n['Background']; tc=n.new('ShaderNodeTexCoord'); sp=n.new('ShaderNodeSeparateXYZ'); L(tc.outputs['Generated'],sp.inputs[0]); r=n.new('ShaderNodeValToRGB'); e=r.color_ramp.elements; e[0].position=.46; e[0].color=(.030,.038,.050,1); e[1].position=1.; e[1].color=(.10,.135,.20,1)
    for p,c in((.52,(.30,.27,.32,1)),(.60,(.20,.23,.31,1)),(.75,(.13,.17,.25,1))): x=e.new(p); x.color=c
    m=n.new('ShaderNodeMath'); m.operation='MULTIPLY_ADD'; m.inputs[1].default_value=.5; m.inputs[2].default_value=.5; L(sp.outputs[2],m.inputs[0]); L(m.outputs[0],r.inputs[0]); L(r.outputs[0],b.inputs[0]); b.inputs[1].default_value=forca
def luz(nome,tipo,p,alvo,cor,w,tam=1.):
    l=bpy.data.lights.new(nome,tipo); l.color=cor; l.energy=w; o=bpy.data.objects.new(nome,l); bpy.context.scene.collection.objects.link(o); o.location=p
    if tipo=='AREA': l.size=tam
    elif tipo=='SUN': l.angle=tam
    else: l.shadow_soft_size=tam
    if alvo is not None: o.rotation_euler=(V(alvo)-V(p)).to_track_quat('-Z','Y').to_euler()
    return o
def ciclos(S,w,h,am,prof=5):
    S.render.engine='CYCLES'; c=S.cycles; c.samples=am; c.use_adaptive_sampling=True; c.adaptive_threshold=.03; c.use_denoising=True; c.denoiser='OPENIMAGEDENOISE'; c.max_bounces=prof; c.diffuse_bounces=2; c.glossy_bounces=2; c.transmission_bounces=2; c.transparent_max_bounces=16; c.caustics_reflective=c.caustics_refractive=False; c.sample_clamp_indirect=3; S.render.resolution_x,S.render.resolution_y,S.render.resolution_percentage=w,h,100; S.render.use_persistent_data=True; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.render.fps=24
def camera(S,de,alvo,lente,f=None):
    c=bpy.data.cameras.new('Lenha'); c.lens=lente; c.clip_end=300; o=bpy.data.objects.new('Lenha',c); S.collection.objects.link(o); S.camera=o; aponta(o,de,alvo)
    if f: c.dof.use_dof=True; c.dof.aperture_fstop=f; c.dof.focus_distance=(V(alvo)-V(de)).length
    return o
def aponta(o,de,alvo): o.location=V(de); o.rotation_mode='QUATERNION'; o.rotation_quaternion=(V(alvo)-V(de)).to_track_quat('-Z','Y')
