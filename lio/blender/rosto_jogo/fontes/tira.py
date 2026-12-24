import bpy,numpy as np,time; T=time.time()
bpy.ops.wm.open_mainfile(filepath='/home/user/lio3d/v6_522/Lio_cutscene_v6b.blend')
out={}
for k in('Cabelo','Barba','Sobrancelha','Cilios'):
    o=bpy.data.objects[k]; c=o.data; n=len(c.points); s=np.empty(len(c.curves),np.int32); c.curves.foreach_get('points_length',s)
    def at(a,l):
        q=np.empty(n*l,np.float32); c.attributes[a].data.foreach_get('vector' if l==3 else 'value',q); return q.reshape(-1,l) if l==3 else q
    p=at('position',3); e=o.scale[0]; p=p*e+np.array(o.location,np.float32); out[k+'_p']=p.astype(np.float32); out[k+'_r']=at('radius',1)*e; out[k+'_m']=at('mel',1); out[k+'_n']=s; print('LN',k,p.min(0).round(4),p.max(0).round(4),round(time.time()-T,1))
np.savez('/home/user/jogo3d/fios/fios.npz',**out)
# malhas de apoio na pose de descanso
def malha(nome):
    o=bpy.data.objects[nome]; me=o.data; me.calc_loop_triangles(); v=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('co',v); t=np.empty(len(me.loop_triangles)*3,np.int32); me.loop_triangles.foreach_get('vertices',t); no=np.empty(len(me.vertices)*3,np.float32); me.vertices.foreach_get('normal',no); return v.reshape(-1,3),t.reshape(-1,3),no.reshape(-1,3)
d={}
for n in('Cabeca','Olho','Olho.001','Cornea','Cornea.001','Caruncula','Caruncula.001','Amarra','Capuz','Forro'):
    v,t,no=malha(n); d[n+'_v'],d[n+'_t'],d[n+'_n']=v,t,no; print('LN',n,v.shape,t.shape,v.min(0).round(3),v.max(0).round(3))
o=bpy.data.objects['Cabeca']; g={x.index:x.name for x in o.vertex_groups}; W=np.zeros((len(o.data.vertices),3),np.float32); nomes=['Head','Neck','UpperChest']
for i,vv in enumerate(o.data.vertices):
    for a in vv.groups: W[i,nomes.index(g[a.group])]=a.weight
d['Cabeca_w']=W; np.savez('/home/user/jogo3d/fios/malhas.npz',**d); print('LN fim',round(time.time()-T,1))
