import bpy,numpy as np,time,heapq; T=time.time(); diz=lambda *a:print('LN',round(time.time()-T,1),*a,flush=True)
bpy.ops.wm.open_mainfile(filepath='/home/user/lio3d/v6_522/Lio_cutscene_v6b.blend'); S=bpy.context.scene
for o in list(bpy.data.objects):
    if o.name!='Cabeca' and o.type!='ARMATURE': bpy.data.objects.remove(o)
o=bpy.data.objects['Cabeca']; me=o.data; n=len(me.vertices); v=np.empty(n*3); me.vertices.foreach_get('co',v); v=v.reshape(-1,3); m=len(me.edges); ed=np.empty(m*2,int); me.edges.foreach_get('vertices',ed); ed=ed.reshape(-1,2)
# costura: caminho mais curto pela linha de trás, do pescoço até o alto da cabeça
cu=np.linalg.norm(v[ed[:,0]]-v[ed[:,1]],axis=1)*(1+400*np.abs(v[ed].mean(1)[:,0])); viz=[[] for _ in range(n)]
for k,(a,b) in enumerate(ed): viz[a].append((b,cu[k],k)); viz[b].append((a,cu[k],k))
def caminho(a,b):
    d={a:0.}; pr={}; h=[(0.,a)]
    while h:
        q,x=heapq.heappop(h)
        if x==b: break
        if q>d[x]: continue
        for y,c,k in viz[x]:
            if q+c<d.get(y,1e9): d[y]=q+c; pr[y]=(x,k); heapq.heappush(h,(q+c,y))
    r=[]
    while b!=a: b,k=pr[b]; r.append(k)
    return r
perto=lambda p:int(np.linalg.norm(v-np.array(p),axis=1).argmin())
tras=[i for i in range(n) if v[i,1]>.04 and abs(v[i,0])<.01]; base=min(tras,key=lambda i:v[i,2]); topo=perto((0,-.03,1.827)); s=np.zeros(m,bool); s[caminho(base,topo)]=True
me.attributes.new('uv_seam','BOOLEAN','EDGE') if 'uv_seam' not in me.attributes else None; me.edges.foreach_set('use_seam',s); diz('costura',s.sum(),v[base].round(3),v[topo].round(3))
# peso: o rosto ganha mais pontos por centímetro
fr=np.clip((-v[:,1]-.02)/.06,0,1)*np.clip((v[:,2]-1.55)/.03,0,1)*np.clip((1.80-v[:,2])/.03,0,1); cv=np.zeros(n)
for k in('narina','cavidade'): a=np.empty(n,np.float32); me.attributes[k].data.foreach_get('value',a); diz(k,a.min(),a.max(),(a>.5).sum())
g=o.vertex_groups.new(name='uvpeso')
q=np.round(.12+.88*fr,2)
for w in np.unique(q): g.add(np.flatnonzero(q==w).tolist(),float(w),'REPLACE')
u=me.uv_layers.new(name='jogo'); me.uv_layers.active=u; bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.unwrap(method='MINIMUM_STRETCH',fill_holes=False,no_flip=True,iterations=20,use_weights=True,weight_group='uvpeso',weight_factor=1.,margin=.002); diz('desdobrou')
bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(rotate=True,margin=.004); bpy.ops.object.mode_set(mode='OBJECT'); L=len(me.loops); uv=np.empty(L*2,np.float32); me.uv_layers['jogo'].uv.foreach_get('vector',uv); uv=uv.reshape(-1,2); lv=np.empty(L,int); me.loops.foreach_get('vertex_index',lv); lt=np.empty(len(me.loop_triangles)*3,int); me.calc_loop_triangles(); lt=np.empty(len(me.loop_triangles)*3,int); me.loop_triangles.foreach_get('loops',lt); lt=lt.reshape(-1,3); a=uv[lt]; A=.5*((a[:,1,0]-a[:,0,0])*(a[:,2,1]-a[:,0,1])-(a[:,2,0]-a[:,0,0])*(a[:,1,1]-a[:,0,1])); p=v[lv[lt]]; B=.5*np.linalg.norm(np.cross(p[:,1]-p[:,0],p[:,2]-p[:,0]),axis=1); diz('uv',uv.min(0),uv.max(0),'área usada',abs(A).sum().round(3),'viradas',(A<0).mean().round(4)); r=np.sqrt(np.abs(A)/B)*4096/1000; f=fr[lv[lt]].mean(1)>.8; diz('pontos por mm no rosto',np.percentile(r[f],[5,50,95]).round(2),'resto',np.percentile(r[~f],[5,50,95]).round(2))
bpy.ops.wm.save_as_mainfile(filepath='/home/user/jogo3d/cab_uv.blend'); np.save('uv.npy',a)
