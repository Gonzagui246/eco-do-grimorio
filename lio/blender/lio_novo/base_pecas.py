# arquivo de base para construir as peças: só o esqueleto na pose B
from traje import *
bpy.ops.wm.open_mainfile(filepath=RAIZ+'Lio_cutscene_v4.blend'); S=bpy.context.scene; arm=bpy.data.objects['Esqueleto']
for o in list(bpy.data.objects):
    if o is not arm: bpy.data.objects.remove(o)
if arm.animation_data: arm.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
for n,m in zip(OS,CB['BS']): arm.pose.bones[n].matrix_basis=Matrix(m)
bpy.data.orphans_purge(do_recursive=True); bpy.ops.wm.save_as_mainfile(filepath=RAIZ+'base_pecas.blend',compress=False); print('base',len(bpy.data.objects))
