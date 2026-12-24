# confere a roupa nas animações: anima.py <arquivo> <acao@quadro%,...> <saida>
import bpy,sys,numpy as np
from mathutils import Vector as V, Matrix as Mx
bpy.ops.wm.open_mainfile(filepath='/home/user/lio3d/'+sys.argv[1]); S=bpy.context.scene; S.cycles.samples=5; S.render.resolution_x,S.render.resolution_y=330,430; ZO=float(sys.argv[4]) if len(sys.argv)>4 else 1.; ALV=sys.argv[5] if len(sys.argv)>5 else ''; arm=bpy.data.objects['Esqueleto']
if sys.argv[2]=='lista': print([ (a.name,[int(x) for x in a.frame_range]) for a in bpy.data.actions]); sys.exit()
for o in bpy.data.objects:                                       # sem fiapos, só a forma
    if 'Fios' in o.name or 'Pelos' in o.name or 'Costura' in o.name: o.hide_render=True
    for m in o.modifiers:
        if m.type=='SUBSURF': m.render_levels=0
bpy.data.objects['Brilho do olho'].hide_render=True; c=bpy.data.cameras.new('an'); k=bpy.data.objects.new('an',c); S.collection.objects.link(k); S.camera=k; c.lens=50; F=bpy.data.objects.get('Fundo')
if not arm.animation_data: arm.animation_data_create()
for i,x in enumerate(sys.argv[2].split(',')):
    n,q,*az=x.split('@'); a=bpy.data.actions[n]; arm.animation_data.action=a
    try: arm.animation_data.action_slot=a.slots[0]
    except Exception as e: pass
    f=a.frame_range[0]+(a.frame_range[1]-a.frame_range[0])*float(q); S.frame_set(int(f)); h=arm.pose.bones['Hips'].matrix.translation; z=float(az[0]) if az else -25; al=V((h.x,h.y,h.z-.12)); d=V((np.sin(np.radians(z)),-np.cos(np.radians(z)),.10)).normalized(); c.lens=50*ZO; al=V(arm.pose.bones[ALV].matrix.translation) if ALV else al; k.location=al+d*4.3; k.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); S.render.filepath=f'{sys.argv[3]}{i}.png'; bpy.ops.render.render(write_still=True)
