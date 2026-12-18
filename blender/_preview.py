# Render rapido de um .glb em 3 angulos (frente, 3/4, costas) lado a lado, para conferir o modelo.
# Uso: blender --background --python _preview.py -- <arquivo.glb> <saida.png> [acao] [frame]
import bpy, sys, math, os
import numpy as np
a = sys.argv[sys.argv.index('--')+1:]
src, out = a[0], a[1]
action = a[2] if len(a) > 2 else None
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
sc = bpy.context.scene
for o in sc.objects:
    if o.type == 'ARMATURE':
        o.animation_data_create()
        o.animation_data.action = bpy.data.actions.get(action or 'idle') or o.animation_data.action
for n in (a[4].split(',') if len(a) > 4 else []):   # 5o argumento: objetos a esconder
    if bpy.data.objects.get(n): bpy.data.objects[n].hide_render = True
sc.frame_set(int(a[3]) if len(a) > 3 else 0)
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items]
sc.render.engine = 'BLENDER_EEVEE' if 'BLENDER_EEVEE' in eng else eng[0]
W, H = 520, 720
sc.render.resolution_x = W; sc.render.resolution_y = H; sc.render.film_transparent = False
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.42, .45, .5, 1); bg.inputs[1].default_value = .9
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 3.2; sun.rotation_euler = (math.radians(55), 0, math.radians(-35))
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 60
piv = bpy.data.objects.new('piv', None); sc.collection.objects.link(piv); cam.parent = piv
piv.location = (0, 0, 1.45); cam.location = (0, -7.2, .25); cam.rotation_euler = (math.radians(88), 0, 0)
imgs = []
for i, ang in enumerate((0, -35, 180)):
    piv.rotation_euler = (0, 0, math.radians(ang))
    p = os.path.join(os.path.dirname(out), f'_v{i}.png'); sc.render.filepath = p
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(p); px = np.array(im.pixels[:]).reshape(H, W, 4); imgs.append(px); os.remove(p)
big = np.concatenate(imgs, axis=1)
o = bpy.data.images.new('out', W*3, H); o.pixels = big.ravel().tolist(); o.filepath_raw = out; o.file_format = 'PNG'; o.save()
print('OK preview', out)
