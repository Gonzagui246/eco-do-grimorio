import bpy,numpy as np,time; T=time.time(); P='/home/user/jogo3d/'; diz=lambda *a:print('LN',round(time.time()-T,1),*a,flush=True)
bpy.ops.wm.open_mainfile(filepath='/home/user/lio3d/v6_522/Lio_cutscene_v6b.blend'); S=bpy.context.scene
for o in S.objects:
    if o.type=='LIGHT' and (o.light_linking.receiver_collection is None or 'so a' in o.light_linking.receiver_collection.name): l=o.data; diz('luz',o.name,l.type,'W',round(l.energy,2),'cor',[round(c,3) for c in l.color],'tam',getattr(l,'size',0),'pos',[round(x,3) for x in o.matrix_world.translation],'dir',[round(-x,3) for x in o.matrix_world.col[2][:3]],'oculta',o.hide_render)
v=S.view_settings; diz('vista',v.view_transform,v.look,v.exposure,v.gamma,'mundo',S.world and S.world.node_tree and [(n.type,[round(x,4) for x in n.inputs[0].default_value],n.inputs[1].default_value) for n in S.world.node_tree.nodes if n.type=='BACKGROUND'])
def P3(me): v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); return v.reshape(-1,3)
S.render.engine='CYCLES'; S.cycles.samples=16; S.cycles.use_denoising=False; S.cycles.device='CPU'
for o in bpy.data.objects:
    if o.name.split('.')[0] not in('Olho',): o.hide_render=True
i=bpy.data.images.new('olho',2048,1024,alpha=False,float_buffer=True); i.colorspace_settings.name='Non-Color'
out={}
for j,nome in enumerate(('Olho','Olho.001')):
    o=bpy.data.objects[nome]; me=o.data; p=P3(me); c=(p.max(0)+p.min(0))/2; a=np.empty(len(p)*3,np.float32); me.attributes['olho'].data.foreach_get('vector',a); a=a.reshape(-1,3)
    ir=p[np.argsort(-p[:,1])[-40:]].mean(0); g=ir-c; g[0]=0; g/=np.linalg.norm(g); r=np.array([1.,0,0]); u=np.cross(r,g); u=u if u[2]>0 else -u; q=np.c_[(p-c)@r,(p-c)@u,(p-c)@g]; Ra=np.abs(q[:,:2]).max()*1.02; diz(nome,'centro',c.round(4),'raio',Ra.round(4),'olhar',g.round(3),'atributo',a.min(0).round(2),a.max(0).round(2),np.percentile(a[:,0],[5,50,95]).round(2))
    li=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',li); fr=q[:,2]>-.15*Ra; uv=np.c_[(q[:,0]/Ra*.5+.5+j)/2,q[:,1]/Ra*.5+.5]
    # faces de trás: encolhidas num canto, para não escreverem por cima
    npl=len(me.polygons); tot=np.empty(npl,np.int32); me.polygons.foreach_get('loop_total',tot); fi=np.repeat(np.arange(npl),tot); tr=np.zeros(npl,bool); np.logical_or.at(tr,fi,~fr[li]); w=uv[li]; w[tr[fi]]=np.array([(.02+j)/2,.02])
    lay=me.uv_layers.new(name='jogo'); lay.uv.foreach_set('vector',w.astype(np.float32).ravel()); me.uv_layers.active=lay; lay.active_render=True; [setattr(m,'show_render',False) for m in o.modifiers]
    out[nome+'_uv']=np.where(fr[:,None],uv,np.array([(.02+j)/2,.02])).astype(np.float32); out[nome+'_c']=c; out[nome+'_g']=g; out[nome+'_R']=Ra
    m=o.data.materials[0]; n=m.node_tree.nodes; b=next(x for x in n if x.type=='BSDF_PRINCIPLED'); ou=next(x for x in n if x.type=='OUTPUT_MATERIAL')
    if j==0:
        t=n.new('ShaderNodeTexImage'); t.image=i; e=n.new('ShaderNodeEmission'); m.node_tree.links.new(b.inputs['Base Color'].links[0].from_socket,e.inputs[0]); m.node_tree.links.new(e.outputs[0],ou.inputs[0]); diz('olho: aspereza',b.inputs['Roughness'].default_value,b.inputs['Roughness'].is_linked,'spec',b.inputs['Specular IOR Level'].default_value,'sss',b.inputs['Subsurface Weight'].default_value)
    [setattr(x,'select',False) for x in n]; t.select=True; n.active=t; [k.select_set(k is o) for k in S.objects]; bpy.context.view_layer.objects.active=o; bk=S.render.bake; bk.margin=12; bk.use_clear=j==0; diz(bpy.ops.object.bake(type='EMIT'))
px=np.empty(2048*1024*4,np.float32); i.pixels.foreach_get(px); px=px.reshape(1024,2048,4)[::-1,:,:3]
k=bpy.data.materials['Caruncula']; kb=next(x for x in k.node_tree.nodes if x.type=='BSDF_PRINCIPLED'); cc=kb.inputs['Base Color']; cor=np.array(cc.default_value[:3]); diz('carúncula',cor.round(3),cc.is_linked,'aspereza',kb.inputs['Roughness'].default_value)
np.savez_compressed(P+'kit/olho_cor.npz',px=px.astype(np.float16),car=cor); np.savez(P+'kit/olhos.npz',**out); diz('media',px.mean((0,1)).round(3),px.max())
# cabeça: cantos únicos (vértice+uv), normal e tangente
bpy.ops.wm.open_mainfile(filepath=P+'cab_uv.blend'); o=bpy.data.objects['Cabeca']; me=o.data; u=me.uv_layers['jogo']; L=len(me.loops); a=np.empty(L*2,np.float32); u.uv.foreach_get('vector',a); a=a.reshape(-1,2); a[:,1]/=.5859375; u.uv.foreach_set('vector',a.ravel()); me.uv_layers.active=u; me.calc_tangents(uvmap='jogo'); me.calc_loop_triangles()
li=np.empty(L,np.int32); me.loops.foreach_get('vertex_index',li); tg=np.empty(L*3,np.float32); me.loops.foreach_get('tangent',tg); sg=np.empty(L,np.float32); me.loops.foreach_get('bitangent_sign',sg); no=np.empty(L*3,np.float32); me.corner_normals.foreach_get('vector',no); tr=np.empty(len(me.loop_triangles)*3,np.int32); me.loop_triangles.foreach_get('loops',tr)
ch=np.c_[li,np.round(a*32768).astype(np.int64)]; _,f,inv=np.unique(ch[:,0]*(1<<36)+ch[:,1]*(1<<18)+ch[:,2],return_index=True,return_inverse=True); inv=inv.ravel(); tg=tg.reshape(-1,3); ts=np.zeros((len(f),3)); np.add.at(ts,inv,tg); ts/=np.maximum(np.linalg.norm(ts,axis=1,keepdims=True),1e-9)
W=np.load(P+'fios/malhas.npz')['Cabeca_w']; v=P3(me); np.savez(P+'kit/cabeca.npz',v=v[li[f]],n=no.reshape(-1,3)[f],t=np.c_[ts,sg[f]].astype(np.float32),uv=a[f],w=W[li[f]],i=inv[tr].reshape(-1,3).astype(np.uint32)); diz('cabeça',len(v),'→',len(f),'cantos',len(tr)//3,'tri')
