"""Fotografa a palma da mão esquerda do Lio em barro cinza, para o desenho do manual (escritos.py).

Uso: blender --background --python foto_mao.py -- saida.png largura altura
"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

AQUI = os.path.dirname(os.path.abspath(__file__))
para, w, h = sys.argv[sys.argv.index("--") + 1:][:3]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(AQUI, "..", "assets", "characters", "lio", "lio.glb"))
a = next(o for o in bpy.data.objects if o.type == "ARMATURE")
a.data.pose_position = "REST"
osso = {n.name: a.matrix_world @ n.head_local for n in a.data.bones}
esq = [k for k in osso if k.lower().endswith(("_l", ".l", "_e", ".e", "left")) or "left" in k.lower()]
print("OSSOS", [k for k in osso if any(x in k.lower() for x in ("hand", "mao", "index", "indic", "pinky", "min", "ded"))])


def acha(*t):
    return next(osso[k] for x in t for k in esq if x in k.lower())


pulso, ind, mim = acha("hand", "mao"), acha("index", "indic"), acha("pinky", "min", "little")
dedo = ((ind + mim) / 2 - pulso).normalized()
n = (ind - pulso).cross(mim - pulso).normalized()
palma = n if n.z < 0 else -n
alvo = pulso + dedo * .075
barro = bpy.data.materials.new("barro")
barro.use_nodes = True
p = barro.node_tree.nodes["Principled BSDF"]
p.inputs["Base Color"].default_value = (.55, .55, .55, 1)
p.inputs["Roughness"].default_value = 1
for o in bpy.data.objects:
    if o.type == "MESH":
        o.data.materials.clear()
        o.data.materials.append(barro)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 32
sc.cycles.use_denoising = False
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = int(w), int(h)
sc.world = bpy.data.worlds.new("w")
sc.world.use_nodes = True
sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.30, .30, .30, 1)
olho = alvo + palma * .9
z = (olho - alvo).normalized()
x = dedo.cross(z).normalized()
y = z.cross(x)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.lens = 118
cam.data.clip_start, cam.data.clip_end = .74, 1.02
cam.matrix_world = Matrix.LocRotScale(olho, Matrix((x, y, z)).transposed(), None)
luz = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
luz.data.energy, luz.data.angle = 3.4, .1
luz.rotation_euler = (z * .55 + y * .55 - x * .65).to_track_quat("Z", "Y").to_euler()
for o in (cam, luz):
    sc.collection.objects.link(o)
sc.camera = cam
sc.render.filepath = para
bpy.ops.render.render(write_still=True)
