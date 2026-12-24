# Passa os materiais do modelo do Blender para as folhas de textura da roupa do jogo.   python coze.py <modelo> <pasta> <grupo> <lado> <passes separados por vírgula>
import bpy,sys,os,time,numpy as np; T=time.time(); diz=lambda *a:print('LN',round(time.time()-T,1),*a,flush=True)
MOD,PA,GRUPO,LADO,PASSES=sys.argv[-5:]; LADO=int(LADO); PASSES=PASSES.split(','); A=np.load(PA+'/alto_uv.npz'); bpy.ops.wm.open_mainfile(filepath=MOD); S=bpy.context.scene; D=bpy.data; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.use_denoising=False
nomes=[k[:-2] for k in A.files if k.endswith('.g') and str(A[k])==GRUPO]; corpo={k[:-2] for k in A.files if k.endswith('.g')}|{'Cabeca','MaoLeft','MaoRight','CalcaBase','Cordas','BolsasCordoes'}
for o in D.objects:
    fica=o.type=='MESH' and (o.name in nomes or ('ao' in PASSES and o.name in corpo)); o.hide_render=not fica
    if o.type=='MESH': o.modifiers.clear(); o.hide_viewport=False; o.hide_set(False) if o.name in bpy.context.view_layer.objects else None
    o.select_set(False)
D.objects['Esqueleto'].data.pose_position='REST'
mats=set()
for n in nomes:
    o=D.objects[n]; me=o.data; u=me.uv_layers.new(name='atlas'); u.data.foreach_set('uv',A[n].ravel()); me.uv_layers.active=me.uv_layers['atlas']; o.select_set(True); mats|={m.name for m in me.materials}
bpy.context.view_layer.objects.active=D.objects[nomes[0]]
IM={}
for q,l in(('cor',LADO),('normal',LADO),('rm',LADO),('ao',LADO//2)):
    if q in PASSES: i=D.images.new('coz_'+q,l,l,alpha=False,float_buffer=True); i.colorspace_settings.name='Non-Color'; IM[q]=i
NO={}
for m in mats:
    t=D.materials[m].node_tree; N=t.nodes; b=next(x for x in N if x.type=='BSDF_PRINCIPLED'); out=next(x for x in N if x.type=='OUTPUT_MATERIAL'); pano=False
    for x in list(N):                                     # tecido: a trama fica para o sombreador do jogo
        if x.type=='MIX' and x.data_type=='RGBA':
            a,c=[i for i in x.inputs if i.type=='RGBA'][:2]
            if not a.is_linked and not c.is_linked and abs(a.default_value[0]-.42)<1e-3 and abs(c.default_value[0]-1.55)<1e-3:
                f=next(i for i in x.inputs if i.type=='VALUE'); [t.links.remove(l) for l in list(f.links)]; f.default_value=.5; pano=True
    if pano:
        for x in N:
            if x.type=='NORMAL_MAP': x.inputs['Strength'].default_value=0
            if x.type=='BUMP' and x.inputs['Height'].is_linked and x.inputs['Height'].links[0].from_node.type=='RGBTOBW': x.inputs['Strength'].default_value=0
    def emi(q,b=b,t=t,N=N):
        e=N.new('ShaderNodeEmission')
        def liga(ent,alvo):
            if ent.is_linked: t.links.new(ent.links[0].from_socket,alvo)
            else: alvo.default_value=ent.default_value
        if q=='cor': liga(b.inputs['Base Color'],e.inputs['Color'])
        else: c=N.new('ShaderNodeCombineColor'); liga(b.inputs['Roughness'],c.inputs[0]); liga(b.inputs['Metallic'],c.inputs[1]); liga(b.inputs['Specular IOR Level'],c.inputs[2]); t.links.new(c.outputs[0],e.inputs['Color'])
        return e.outputs[0]
    NO[m]=dict(t=t,out=out.inputs['Surface'],b=b.outputs[0],cor=emi('cor'),rm=emi('rm'),img={}); diz('mat',m,'pano' if pano else '')
    for q,i in IM.items(): x=N.new('ShaderNodeTexImage'); x.image=i; NO[m]['img'][q]=x
bk=S.render.bake; bk.use_clear=False; bk.margin_type='EXTEND'; bk.use_selected_to_active=False; bk.target='IMAGE_TEXTURES'
for q in PASSES:
    for m,d in NO.items(): d['t'].links.new(d[{'cor':'cor','rm':'rm'}.get(q,'b')],d['out']); [setattr(x,'select',False) for x in d['t'].nodes]; d['img'][q].select=True; d['t'].nodes.active=d['img'][q]
    bk.margin=12 if q!='ao' else 6; S.cycles.samples={'cor':3,'normal':3,'rm':1,'ao':40}[q]
    if q=='normal': bpy.ops.object.bake(type='NORMAL',normal_space='OBJECT',normal_r='POS_X',normal_g='POS_Y',normal_b='POS_Z',uv_layer='atlas')
    elif q=='ao': S.world=S.world or D.worlds.new('w'); S.world.light_settings.distance=.09; bpy.ops.object.bake(type='AO',uv_layer='atlas')
    else: bpy.ops.object.bake(type='EMIT',uv_layer='atlas')
    i=IM[q]; l=i.size[0]; p=np.empty(l*l*4,np.float32); i.pixels.foreach_get(p); p=p.reshape(l,l,4)[::-1,:,:3]; np.save(f'{PA}/{GRUPO}_{q}.npy',p[...,:1].astype(np.float16) if q=='ao' else p.astype(np.float16)); diz(GRUPO,q,l,'média',p.reshape(-1,3).mean(0).round(3))
