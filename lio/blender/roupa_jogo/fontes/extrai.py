# Tira do modelo do Blender tudo o que a roupa do jogo precisa: malhas em repouso, UV em metros, pesos, atributos e fios.   python extrai.py <modelo.blend> <pasta>
import bpy,sys,os,numpy as np
MOD,SAI=sys.argv[-2:]; bpy.ops.wm.open_mainfile(filepath=MOD); arm=bpy.data.objects['Esqueleto']; OS=[b.name for b in arm.data.bones]; IO={n:i for i,n in enumerate(OS)}
FORA={'Cabeca','Fundo','Caruncula','Caruncula.001','Cornea','Cornea.001','Olho','Olho.001','Amarra','ColisorPernas'}; D={'ossos':np.array(OS)}; nomes=[]
def g(col,at,k,t='f'): x=np.zeros(len(col)*k,t); col.foreach_get(at,x); return x.reshape(-1,k) if k>1 else x
for o in sorted(bpy.data.objects,key=lambda o:o.name):
    if o.type!='MESH' or o.hide_render or o.name in FORA: continue
    me=o.data; n=o.name; nv=len(me.vertices); co=g(me.vertices,'co',3); mw=np.array(o.matrix_world,'f'); co=co@mw[:3,:3].T+mw[:3,3]; no=g(me.corner_normals,'vector',3); lv=g(me.loops,'vertex_index',1,'i'); ls=g(me.polygons,'loop_start',1,'i'); lt=g(me.polygons,'loop_total',1,'i')
    vg=[IO.get(x.name,-1) for x in o.vertex_groups]; J=np.zeros((nv,4),'u1'); W=np.zeros((nv,4),'f')
    for v in me.vertices:
        s=sorted(((x.weight,vg[x.group]) for x in v.groups if vg[x.group]>=0 and x.weight>0),reverse=True)[:4]
        for k,(w,j) in enumerate(s): J[v.index,k]=j; W[v.index,k]=w
    D[n+'.co']=co; D[n+'.lv']=lv; D[n+'.ls']=ls; D[n+'.lt']=lt; D[n+'.J']=J; D[n+'.W']=W/np.maximum(W.sum(1,keepdims=True),1e-9); vn=np.zeros((nv,3),'f'); np.add.at(vn,lv,no); D[n+'.no']=vn/np.maximum(np.linalg.norm(vn,axis=1,keepdims=True),1e-9)
    if me.uv_layers.get('UV'): D[n+'.uv']=g(me.uv_layers['UV'].data,'uv',2)
    for a in me.attributes:
        if a.name.startswith('.') or a.domain!='POINT' or a.name in('position',): continue
        if a.data_type=='FLOAT': D[f'{n}.@{a.name}']=g(a.data,'value',1)
        elif a.data_type=='FLOAT_VECTOR': D[f'{n}.@{a.name}']=g(a.data,'vector',3)
        elif a.data_type in('FLOAT_COLOR','BYTE_COLOR'): D[f'{n}.@{a.name}']=g(a.data,'color',4)
    mod=[(m.type,getattr(m,'thickness',0),getattr(m,'offset',0),getattr(m,'render_levels',0),getattr(m,'wrap_method','')) for m in o.modifiers]; nomes.append(n); print('LN',n,nv,len(ls),me.materials[0].name if me.materials else None,[tuple(round(y,4) if isinstance(y,float) else y for y in x) for x in mod if x[0]!='ARMATURE'],'pesos>4' if False else '',flush=True); D[n+'.mat']=np.array(me.materials[0].name if me.materials else '')
D['nomes']=np.array(nomes); np.savez(SAI+'/pecas.npz',**D); print('LN fim',len(nomes))
