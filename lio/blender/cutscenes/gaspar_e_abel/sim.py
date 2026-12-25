"""simula o pano de um personagem e guarda as malhas de cada quadro. sim.py <0|1> <saida.npz>"""
import sys,time,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from gente import *
q=int(sys.argv[1]); bpy.ops.wm.read_factory_settings(use_empty=True); S=bpy.context.scene; S.render.fps=24; t=time.time(); S.frame_start=1-PRE; S.frame_end=N
co,A,D=corpo('P'); atua(A,q); S.frame_set(1-PRE); ro=roupa('P',co,A,D); print([len(o.data.vertices) for o in ro],round(time.time()-t),flush=True)
wd=link('Vento',None); wd.empty_display_type='SINGLE_ARROW'; bpy.context.view_layer.objects.active=wd; wd.select_set(True); bpy.ops.object.forcefield_toggle(); wd.field.type='WIND'; wd.field.strength=28; wd.field.noise=2.5; wd.field.flow=.4; s=1 if q==0 else -1; wd.rotation_mode='QUATERNION'; wd.rotation_quaternion=V((s*-.9,.35,.12)).to_track_quat('Z','Y')      # o mesmo vento do mundo, no espaço de cada um
ro[1].modifiers['Pano'].collision_settings.distance_min=.012
T={k:[] for k in('co','tu','ca')}; F=[]
for f in range(1-PRE,N+1):
    S.frame_set(f)
    if f>=1:
        dg=bpy.context.evaluated_depsgraph_get()
        for k,o in zip(T,(co,)+ro): e=o.evaluated_get(dg); m=e.data; v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); T[k].append(v.reshape(-1,3).copy())
    if f%20==0: print(f,round(time.time()-t),flush=True)
E=dict(f_co=np.array([p.vertices[:] for p in co.data.polygons]),olho=np.array([p.material_index for p in co.data.polygons]))
for k,o in zip(('tu','ca'),ro):
    me=o.data; r=np.empty(len(me.vertices)*3,np.float32); me.attributes['rest'].data.foreach_get('vector',r); E['r_'+k]=r.reshape(-1,3); E['f_'+k]=np.array([p.vertices[:] for p in me.polygons if len(p.vertices)==4])
r=np.empty(len(co.data.vertices)*3,np.float32); co.data.vertices.foreach_get('co',r); E['r_co']=r.reshape(-1,3)
np.savez(sys.argv[2],**{k:np.round(np.array(v)*8000).astype(np.int16) for k,v in T.items()},**E); print('fim',time.time()-t)
