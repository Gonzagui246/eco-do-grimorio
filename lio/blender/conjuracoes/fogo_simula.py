"""Fogo das conjurações, simulado no Blender (Mantaflow). Primeiro passo; o segundo é fogo_filma.py.

Uso:  blender -b --python fogo_simula.py -- <mao|voo|estouro|poeira> <pasta> [res]
Precisa do programa Blender: o bpy do pip (5.2 e 5.3) quebra ao simular fluido. Grava <pasta>/cache_<tipo>/ em OpenVDB.
"""
import math
import os
import sys

import bpy

sys.argv = [''] + sys.argv[sys.argv.index('--') + 1:]
TIPO, PASTA = sys.argv[1], os.path.abspath(sys.argv[2])
RES = int(sys.argv[3]) if len(sys.argv) > 3 else 128

# domínio (largura, altura), chão do domínio, quadros simulados
F = {
    'mao': dict(dom=(2.0, 3.2), base=-.45, fim=150, beta=2.9, alfa=.4, vort=.17, vf=.40, queima=.34, tempo=1.15),
    'voo': dict(dom=(2.4, 4.6), base=-.75, fim=140, beta=.6, alfa=.1, vort=.14, vf=.32, queima=.50, tempo=1.5),
    'estouro': dict(dom=(5.0, 5.0), base=-.9, fim=76, beta=2.3, alfa=.1, vort=.30, vf=.50, queima=.24, tempo=1.5),
    'poeira': dict(dom=(5.0, 2.9), base=-.04, fim=78, beta=.25, alfa=-.06, vort=.22, vf=.3, queima=.3, tempo=1.3),      # o que levanta do chão quando algo pesado cai
}[TIPO]


def monta():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.fps = 30
    sc.frame_start, sc.frame_end = 1, F['fim']


    def cubo(nome, dim, em):
        bpy.ops.mesh.primitive_cube_add(size=1, location=em)
        o = bpy.context.object
        o.name, o.scale = nome, dim
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return o


    def fonte(nome, raio, em, **k):
        bpy.ops.mesh.primitive_ico_sphere_add(radius=raio, location=em, subdivisions=4)
        o = bpy.context.object
        o.name = nome
        o.hide_render = True
        tex = bpy.data.textures.new(nome, 'CLOUDS')
        tex.noise_scale, tex.noise_depth = raio * k.pop('grao', .7), 3
        m = o.modifiers.new('f', 'FLUID')
        m.fluid_type = 'FLOW'
        s = m.flow_settings
        s.flow_type, s.flow_behavior = k.pop('tipo', 'BOTH'), 'INFLOW'
        s.use_texture, s.noise_texture, s.texture_size = True, tex, 1.0
        s.surface_distance = k.pop('casca', .5)
        for n, v in k.items():
            setattr(s, n, v)
        return o, s, tex


    L, H = F['dom']
    dom = cubo('Dominio', (L, L, H), (0, 0, F['base'] + H / 2))
    dm = dom.modifiers.new('f', 'FLUID')
    dm.fluid_type = 'DOMAIN'
    d = dm.domain_settings
    d.domain_type = 'GAS'
    d.cache_directory = os.path.join(PASTA, 'cache_' + TIPO)
    d.cache_type = 'ALL'
    d.cache_frame_start, d.cache_frame_end = 1, F['fim']
    d.resolution_max = RES
    d.use_adaptive_timesteps, d.cfl_condition = True, 3.0
    d.use_noise, d.noise_scale, d.noise_strength, d.noise_pos_scale = RES >= 96, 2, 1.1, 2.4
    d.alpha, d.beta, d.vorticity = F['alfa'], F['beta'], F['vort']
    d.burning_rate, d.flame_smoke, d.flame_vorticity = F['queima'], .7, F['vf']
    d.time_scale = F['tempo']
    d.flame_max_temp, d.flame_ignition = 2.6, 1.3
    d.use_dissolve_smoke, d.dissolve_speed, d.use_dissolve_smoke_log = True, {'estouro': 200, 'poeira': 90}.get(TIPO, 34), True
    for lado in ('front', 'back', 'left', 'right', 'top', 'bottom'):
        setattr(d, 'use_collision_border_' + lado, TIPO == 'poeira' and lado == 'bottom')

    if TIPO == 'mao':
        _, s, t = fonte('Palma', .20, (0, 0, 0), fuel_amount=1.15, density=.5, temperature=1.2, grao=.8)
        s.use_initial_velocity, s.velocity_coord = True, (0, 0, 1.0)
        for q in range(0, F['fim'] + 1, 5):                     # a chama respira: nunca sopra igual
            s.fuel_amount = 1.1 + .45 * math.sin(q * .23) * math.sin(q * .091 + 1)
            s.keyframe_insert('fuel_amount', frame=q)
            t.noise_scale = .16 + .05 * math.sin(q * .31)
            t.keyframe_insert('noise_scale', frame=q)
    elif TIPO == 'voo':                                         # a cabeça fica embaixo e o vento da viagem leva a cauda para cima
        _, s, t = fonte('Cabeca', .30, (0, 0, 0), fuel_amount=1.5, density=.6, temperature=1.3, grao=.6)
        s.use_initial_velocity, s.velocity_coord = True, (0, 0, 9.0)
        for q in range(0, F['fim'] + 1, 4):
            s.fuel_amount = 1.5 + .5 * math.sin(q * .37) * math.sin(q * .13)
            s.keyframe_insert('fuel_amount', frame=q)
            t.noise_scale = .17 + .06 * math.sin(q * .43)
            t.keyframe_insert('noise_scale', frame=q)
        bpy.ops.object.effector_add(type='TURBULENCE', location=(0, 0, 1))
        e = bpy.context.object.field
        e.strength, e.size, e.noise, e.flow = .35, .5, 1.0, 0
    elif TIPO == 'poeira':                                      # um anel que corre rente ao chão e se enrola na borda
        import random
        random.seed(11)
        for i in range(17):
            a = i * 2 * math.pi / 13 + random.uniform(-.22, .22) if i < 13 else random.uniform(0, 7)
            d_, v = (random.uniform(.55, .80), random.uniform(4.5, 9.0)) if i < 13 else (random.uniform(0, .35), 1.5)
            x, y = math.cos(a), math.sin(a)
            _, s, t = fonte('Po%d' % i, random.uniform(.16, .30), (x * d_, y * d_, .10), tipo='SMOKE', density=1.8, temperature=.6, grao=.8)
            s.use_initial_velocity = True
            s.velocity_coord = (x * v, y * v, random.uniform(1.2, 4.6) if i < 13 else random.uniform(5.0, 9.0))
            s.velocity_normal = .8
            s.use_inflow = True
            s.keyframe_insert('use_inflow', frame=1)
            s.use_inflow = False
            s.keyframe_insert('use_inflow', frame=6 + i % 3)
    else:
        import random
        random.seed(5)
        pontos = [(0, 0, .05, .42, 2.2)] + [(.52 * math.cos(a), .52 * math.sin(a), .02 + .12 * random.random(), random.uniform(.16, .27), random.uniform(3.2, 5.4)) for a in [i * 2 * math.pi / 9 + random.uniform(-.2, .2) for i in range(9)]]
        for i, (x, y, z, r, v) in enumerate(pontos):
            _, s, t = fonte('Bomba%d' % i, r, (x, y, z), fuel_amount=3.6, density=1.6, temperature=2.0, grao=.8)
            s.use_initial_velocity = True
            s.velocity_coord = (x * v * 3.2, y * v * 3.2, (9.0 if i == 0 else random.uniform(2.0, 7.0)))
            s.velocity_normal = 1.6
            fim = 4 if i else 6
            s.use_inflow = True
            s.keyframe_insert('use_inflow', frame=1)
            s.use_inflow = False
            s.keyframe_insert('use_inflow', frame=fim + i % 3)
    return dom


os.makedirs(PASTA, exist_ok=True)
dom = monta()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PASTA, TIPO + '.blend'))
bpy.context.view_layer.objects.active = dom
dom.select_set(True)
bpy.ops.fluid.bake_all()
