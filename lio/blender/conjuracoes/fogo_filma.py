"""Filma no Cycles o fogo simulado por fogo_simula.py, quadro a quadro, para virar folha de quadros (folha_de_quadros.py).

Uso (python com bpy):  python fogo_filma.py <mao|voo|estouro|poeira> <pasta> [lado_px] [quadros separados por vírgula | parte/partes]
Cada quadro sai com a informação separada por canal, para o Godot colorir como quiser:
R = calor da chama, G = fumaça iluminada de cima, B = fumaça iluminada por dentro (pelo próprio fogo), A = opacidade.
"""
import math
import os
import sys

import bpy

TIPO, PASTA = sys.argv[1], os.path.abspath(sys.argv[2])
LADO = int(sys.argv[3]) if len(sys.argv) > 3 else 384
QUAIS = sys.argv[4] if len(sys.argv) > 4 else '0/1'
# canto do domínio (metade da largura, chão), quadros, câmera (centro z, lado), densidade da fumaça, força da chama
F = {
    'mao': dict(canto=(1.0, -.45), filma=(66, 145), cam=(1.0, 2.9), fumo=3.0, chama=3.6),
    'voo': dict(canto=(1.2, -.75), filma=(56, 135), cam=(1.35, 4.0), fumo=4.0, chama=2.6),
    'estouro': dict(canto=(2.5, -.9), filma=(1, 64), cam=(1.5, 4.9), fumo=2.6, chama=9.0),
    'poeira': dict(canto=(2.5, -.04), filma=(1, 64), cam=(1.5, 4.9), fumo=5.0, chama=0.),
}[TIPO]


def materia(ruido):
    m = bpy.data.materials.new('Fogo')
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()

    def no(tipo, **k):
        x = n.new(tipo)
        for a, v in k.items():
            setattr(x, a, v)
        return x

    def conta(op, de, v):
        x = no('ShaderNodeMath', operation=op)
        x.inputs[1].default_value = v
        l.new(de, x.inputs[0])
        return x.outputs[0]
    vol = no('ShaderNodeVolumePrincipled')
    vol.inputs['Color'].default_value = (.86, .86, .86, 1)
    vol.inputs['Anisotropy'].default_value = .25
    vol.inputs['Density Attribute'].default_value = ''
    l.new(conta('MULTIPLY', no('ShaderNodeAttribute', attribute_name='density' + ruido).outputs['Fac'], F['fumo']), vol.inputs['Density'])
    em = no('ShaderNodeEmission')
    em.inputs['Color'].default_value = (1, 0, .25, 1)       # o azul leva a luz da chama para dentro da fumaça
    l.new(conta('MULTIPLY', conta('POWER', no('ShaderNodeAttribute', attribute_name='flame' + ruido).outputs['Fac'], 2.2), F['chama']), em.inputs['Strength'])
    soma, sai = no('ShaderNodeAddShader'), no('ShaderNodeOutputMaterial')
    l.new(vol.outputs[0], soma.inputs[0])
    l.new(em.outputs[0], soma.inputs[1])
    l.new(soma.outputs[0], sai.inputs['Volume'])
    return m


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sol = bpy.data.objects.new('Sol', bpy.data.lights.new('Sol', 'SUN'))
sol.data.color, sol.data.energy, sol.data.angle = (0, 1, 0), 5.0, .3
sol.rotation_euler = (math.radians(38), math.radians(24), 0)
zc, lado = F['cam']
cam = bpy.data.objects.new('Cam', bpy.data.cameras.new('Cam'))
cam.data.type, cam.data.ortho_scale = 'ORTHO', lado
cam.location, cam.rotation_euler = (0, -12, zc), (math.radians(90), 0, 0)
for o in (sol, cam):
    sc.collection.objects.link(o)
if TIPO == 'poeira':                                       # sem fogo, a luz de dentro é a da magia, no meio e rente ao chão
    meio = bpy.data.objects.new('Meio', bpy.data.lights.new('Meio', 'POINT'))
    meio.data.color, meio.data.energy, meio.data.shadow_soft_size = (0, 0, 1), 170.0, .4
    meio.location = (0, 0, .5)
    sc.collection.objects.link(meio)
sc.camera = cam
r = sc.render
r.engine = 'CYCLES'
r.resolution_x = r.resolution_y = LADO
r.film_transparent = True
sc.cycles.samples, sc.cycles.use_denoising = 16, True
sc.cycles.volume_step_rate = 1.5
sc.cycles.volume_bounces, sc.cycles.max_bounces = 1, 2
sc.view_settings.view_transform = 'Raw'
r.image_settings.file_format, r.image_settings.color_mode, r.image_settings.color_depth = 'OPEN_EXR', 'RGBA', '16'

cache = os.path.join(PASTA, 'cache_' + TIPO)
ruido = '_noise' if os.path.isdir(os.path.join(cache, 'noise')) and os.listdir(os.path.join(cache, 'noise')) else ''
mat = materia(ruido)
a, b = F['filma']
if '/' in QUAIS:
    parte, partes = map(int, QUAIS.split('/'))
    quais = [q for q in range(a, b + 1) if q % partes == parte]
else:
    quais = [int(x) for x in QUAIS.split(',')]
for q in quais:
    sai = os.path.join(PASTA, TIPO, '%03d.exr' % q)
    if os.path.exists(sai):
        continue
    arq = os.path.join(cache, 'noise' if ruido else 'data', ('fluid_noise_%04d.vdb' if ruido else 'fluid_data_%04d.vdb') % q)
    v = bpy.data.volumes.new('q')
    v.filepath = arq
    o = bpy.data.objects.new('q', v)
    o.location = (-F['canto'][0], -F['canto'][0], F['canto'][1])
    v.materials.append(mat)
    sc.collection.objects.link(o)
    r.filepath = sai
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(o)
    bpy.data.volumes.remove(v)
