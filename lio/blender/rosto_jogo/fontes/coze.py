import bpy,numpy as np,sys,time; T=time.time(); diz=lambda *a:print('LN',round(time.time()-T,1),*a,flush=True)
tipo,W,am=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]); H=int(W*.5859375)//4*4
bpy.ops.wm.open_mainfile(filepath='/home/user/jogo3d/cab_uv.blend'); S=bpy.context.scene; o=bpy.data.objects['Cabeca']; me=o.data
u=me.uv_layers['jogo']; L=len(me.loops); a=np.empty(L*2,np.float32); u.uv.foreach_get('vector',a); a=a.reshape(-1,2); a[:,1]/=.5859375; u.uv.foreach_set('vector',a.ravel()); me.uv_layers.active=u; u.active_render=True
for m in o.modifiers: m.show_render=False
for p in S.objects: p.select_set(p is o)
bpy.context.view_layer.objects.active=o; S.render.engine='CYCLES'; S.cycles.samples=am; S.cycles.use_denoising=False; S.cycles.device='CPU'
m=o.data.materials[0]; n=m.node_tree.nodes; b=next(x for x in n if x.type=='BSDF_PRINCIPLED'); out=next(x for x in n if x.type=='OUTPUT_MATERIAL'); LK=m.node_tree.links
# as texturas do próprio material precisam ler a UV 'arte' e 'espelho' pelos nós de UV Map; quem estiver sem UV ligada usa a ativa
for x in n:
    if x.type=='TEX_IMAGE' and not x.inputs[0].is_linked: diz('atenção: imagem sem UV',x.name)
    if x.type=='UVMAP': diz('uvmap',x.uv_map)
i=bpy.data.images.new('coz',W,H,alpha=False,float_buffer=True); i.colorspace_settings.name='Non-Color'; t=n.new('ShaderNodeTexImage'); t.image=i; [setattr(x,'select',False) for x in n]; t.select=True; n.active=t
bk=S.render.bake; bk.margin=16; bk.margin_type='EXTEND'; bk.use_clear=True
def emite(s):
    e=n.new('ShaderNodeEmission'); LK.new(s,e.inputs[0]); LK.new(e.outputs[0],out.inputs[0])
if tipo in('cor','rug','esp','sss'):
    k={'cor':'Base Color','rug':'Roughness','esp':'Specular IOR Level','sss':'Subsurface Weight'}[tipo]; emite(b.inputs[k].links[0].from_socket); diz(bpy.ops.object.bake(type='EMIT'),o.hide_render,o.visible_get(),S.render.bake.target,[c.name for c in o.users_collection])
elif tipo=='normal': bpy.ops.object.bake(type='NORMAL',normal_space='TANGENT',normal_r='POS_X',normal_g='POS_Y',normal_b='POS_Z')
elif tipo=='ao': S.world=S.world or bpy.data.worlds.new('w'); S.world.light_settings.distance=.03; bpy.ops.object.bake(type='AO')
p=np.empty(W*H*4,np.float32); i.pixels.foreach_get(p); np.save(f'/home/user/jogo3d/coz_{tipo}.npy',p.reshape(H,W,4)[::-1,:,:3].astype(np.float16)); diz(tipo,W,H,'média',p.reshape(-1,4)[:,:3].mean(0).round(3))
