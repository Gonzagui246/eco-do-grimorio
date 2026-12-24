# Sombra dos cantos, com o Lio inteiro à volta: três folhas e as cordas (por ponto).   python coze_ao.py <modelo> <pasta> <lado> <amostras>
import bpy,sys,time,numpy as np; T=time.time(); diz=lambda *a:print('LN',round(time.time()-T,1),*a,flush=True)
MOD,PA,LADO,AM=sys.argv[-4:]; LADO=int(LADO); A=np.load(PA+'/alto_uv.npz'); bpy.ops.wm.open_mainfile(filepath=MOD); S=bpy.context.scene; D=bpy.data; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.use_denoising=False
gr={}; [gr.setdefault(str(A[k]),[]).append(k[:-2]) for k in A.files if k.endswith('.g')]; TR=['Cordas','BolsasCordoes','PingenteCordao','ArgolaD','FivelaLeft','FivelaRight','FivelaPinoLeft','FivelaPinoRight']; corpo=sum(gr.values(),[])+TR+['Cabeca','MaoLeft','MaoRight','CalcaBase']
D.objects['Esqueleto'].data.pose_position='REST'; mb=D.materials.new('ao'); mb.use_nodes=True
for o in list(D.objects):
    if o.name in corpo: o.modifiers.clear(); o.hide_render=False; o.hide_viewport=False; o.hide_set(False)
    elif o.type!='ARMATURE': D.objects.remove(o)
for n in corpo: o=D.objects[n]; o.data.materials.clear(); o.data.materials.append(mb); o.data.polygons.foreach_set('material_index',np.zeros(len(o.data.polygons),'i'))
S.world=S.world or D.worlds.new('w'); S.world.light_settings.distance=.09; S.cycles.samples=int(AM); bk=S.render.bake; bk.use_clear=False; bk.margin=6; bk.margin_type='EXTEND'; bk.use_selected_to_active=False; N=mb.node_tree.nodes
for g,ns in gr.items():
    i=D.images.new('ao_'+g,LADO,LADO,alpha=False,float_buffer=True); i.colorspace_settings.name='Non-Color'; x=N.new('ShaderNodeTexImage'); x.image=i; N.active=x; [o.select_set(False) for o in S.objects]
    for n in ns: o=D.objects[n]; me=o.data; u=me.uv_layers.new(name='atlas'); u.data.foreach_set('uv',A[n].ravel()); me.uv_layers.active=me.uv_layers['atlas']; o.select_set(True)
    bpy.context.view_layer.objects.active=D.objects[ns[0]]; bk.target='IMAGE_TEXTURES'; bpy.ops.object.bake(type='AO',uv_layer='atlas'); p=np.empty(LADO*LADO*4,np.float32); i.pixels.foreach_get(p); np.save(f'{PA}/{g}_ao.npy',p.reshape(LADO,LADO,4)[::-1,:,:1].astype(np.float16)); diz(g,'média',p.reshape(-1,4)[:,0].mean().round(3))
V={}; bk.target='VERTEX_COLORS'
for n in TR:
    [o.select_set(False) for o in S.objects]; o=D.objects[n]; me=o.data; c=me.color_attributes.new('sombra','FLOAT_COLOR','POINT'); me.color_attributes.active_color=c; o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS'); q=np.zeros(len(me.vertices)*4,'f'); me.color_attributes['sombra'].data.foreach_get('color',q); V[n]=q.reshape(-1,4)[:,0]; diz(n,V[n].mean().round(3))
np.savez(PA+'/ao_traje.npz',**V); diz('pronto')
