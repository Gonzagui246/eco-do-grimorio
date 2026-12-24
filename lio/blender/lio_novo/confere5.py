# confere o arquivo final: reabre, conta animações, objetos, polígonos e imagens guardadas
import bpy,sys,numpy as np
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); S=bpy.context.scene; arm=bpy.data.objects['Esqueleto']
print('acoes',len(bpy.data.actions),'objetos',len(bpy.data.objects),'camera',S.camera.name if S.camera else None,'motor',S.render.engine,S.cycles.samples)
v=sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH' and not o.hide_viewport); r=sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH' and not o.hide_render); print('faces na tela',v,'no render',r)
print('fora do arquivo',[i.name for i in bpy.data.images if i.source=='FILE' and not i.packed_file]); print('imagens',len(bpy.data.images),'materiais',len(bpy.data.materials))
print('nan',[o.name for o in bpy.data.objects if o.type=='MESH' and len(o.data.vertices) and not np.isfinite((lambda a:(o.data.vertices.foreach_get('co',a),a)[1])(np.zeros(len(o.data.vertices)*3,'f'))).all()])
print('sem esqueleto',[o.name for o in bpy.data.objects if o.type=='MESH' and any(m.type=='ARMATURE' and m.object is not arm for m in o.modifiers)])
print('escondidos na tela',[o.name for o in bpy.data.objects if o.hide_viewport][:60])
print('camadas',[(o.name) for o in bpy.data.objects if o.type in('CAMERA','LIGHT')])
