"""A lebre da caçada do Capítulo 1.

Uso:   python lebre.py          (--foto grava /tmp/lebre_*.png)
Saída: ../assets/characters/criaturas/lebre.glb

Corpo de elipsoides fundidos por voxel, esqueleto próprio e poses por ângulo (graus no eixo do mundo, em cada osso).
A cor vem nos vértices (RGB = pelo, A = comprimento do pelo) e a posição de descanso nas UVs: lebre.gdshader
faz os fios em camadas. Olha para -Y no Blender, que é +Z no Godot, como o Lio.
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector as V, noise

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'criaturas', 'lebre.glb')
QPS = 30

# osso: (pai, começo, fim, raio de influência)
OSSOS = {
    'Quadril': (None, (0, .17, .20), (0, .06, .205), .090), 'Lombo': ('Quadril', (0, .06, .205), (0, -.05, .20), .075), 'Peito': ('Lombo', (0, -.05, .20), (0, -.155, .205), .068),
    'Pescoco': ('Peito', (0, -.155, .205), (0, -.215, .250), .042), 'Cabeca': ('Pescoco', (0, -.215, .250), (0, -.315, .248), .042), 'Rabo': ('Quadril', (0, .215, .215), (0, .265, .235), .026)}
for s, l in ((1, 'E'), (-1, 'D')):
    OSSOS.update({
        'Orelha' + l: ('Cabeca', (.018 * s, -.218, .292), (.029 * s, -.192, .356), .022), 'OrelhaP' + l: ('Orelha' + l, (.029 * s, -.192, .356), (.040 * s, -.170, .430), .022),
        'Braco' + l: ('Peito', (.036 * s, -.125, .175), (.040 * s, -.095, .105), .026), 'Antebraco' + l: ('Braco' + l, (.040 * s, -.095, .105), (.038 * s, -.122, .034), .017),
        'Mao' + l: ('Antebraco' + l, (.038 * s, -.122, .034), (.038 * s, -.165, .010), .016),
        'Coxa' + l: ('Quadril', (.050 * s, .155, .185), (.064 * s, .050, .110), .050), 'Canela' + l: ('Coxa' + l, (.064 * s, .050, .110), (.060 * s, .178, .056), .024),
        'Pe' + l: ('Canela' + l, (.060 * s, .178, .056), (.060 * s, .030, .010), .018)})
NOMES = list(OSSOS)


def material(nome, cor, aspero=.8):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = aspero
    return m


def elipse(c, r, gira=0., lado=0.):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=1)
    o = bpy.context.object
    o.data.transform(Matrix.Translation(V(c)) @ Matrix.Rotation(math.radians(lado), 4, 'Z') @ Matrix.Rotation(math.radians(gira), 4, 'X') @ Matrix.Diagonal((*r, 1)))
    return o


def membro(pts, raios):
    """Cápsulas em fila, bem sobrepostas, para o voxel fundir."""
    ps = []
    for (a, ra), (b, rb) in zip(zip(pts, raios), zip(pts[1:], raios[1:])):
        n = max(2, int((V(b) - V(a)).length / (min(ra, rb) * .55)))
        for k in range(n + 1):
            t = k / n
            bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=ra + (rb - ra) * t, location=V(a).lerp(V(b), t))
            ps.append(bpy.context.object)
    return ps


def orelha(s):
    """Concha comprida e fina: a pele dobra para a frente nas bordas."""
    a, m, b = V((.018 * s, -.218, .288)), V((.029 * s, -.192, .356)), V((.040 * s, -.170, .430))
    vs, fs, n, k = [], [], 15, 9
    for i in range(n):
        t = i / (n - 1)
        c = (1 - t) ** 2 * a + 2 * t * (1 - t) * (2 * m - (a + b) / 2) + t * t * b
        larga = .0235 * math.sin(math.pi * min(1, .15 + .85 * t) ** .74) ** .75 + .0012
        for j in range(k):
            u = j / (k - 1) * 2 - 1
            vs.append(c + V((larga * u, -.013 * u * u * (1 - .55 * t) - .001, 0)))
    for i in range(n - 1):
        for j in range(k - 1):
            q = i * k + j
            fs.append((q, q + 1, q + k + 1, q + k))
    me = bpy.data.meshes.new('orelha')
    me.from_pydata(vs, [], fs)
    o = bpy.data.objects.new('orelha', me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    d = o.modifiers.new('g', 'SOLIDIFY')
    d.thickness, d.offset = .0034, 0
    bpy.ops.object.modifier_apply(modifier='g')
    d = o.modifiers.new('s', 'SUBSURF')
    d.levels = 1
    bpy.ops.object.modifier_apply(modifier='s')
    return o


def une(obs, nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = nome
    return o


def corpo():
    ps = [elipse((0, .130, .195), (.068, .098, .088), 8), elipse((0, .020, .200), (.060, .125, .070), -3), elipse((0, -.095, .195), (.053, .085, .067), 6),
          elipse((0, -.178, .224), (.037, .058, .047), -32), elipse((0, -.236, .266), (.0345, .049, .0405), 12), elipse((0, -.284, .250), (.0235, .033, .0265), 18), elipse((0, -.240, .240), (.029, .040, .026), 4),
          elipse((0, .238, .226), (.019, .032, .021), 26)]
    for s in (1, -1):
        ps += [elipse((.040 * s, .128, .165), (.032, .076, .070), 24), elipse((.052 * s, .080, .130), (.021, .048, .034), 40), elipse((.030 * s, -.115, .160), (.021, .040, .046), 10),
               elipse((.0240 * s, -.256, .252), (.0145, .026, .020), 10), elipse((.0085 * s, -.308, .243), (.0110, .0125, .0125), 0)]
        ps += membro([(.036 * s, -.120, .150), (.040 * s, -.097, .102), (.038 * s, -.122, .036)], [.018, .0125, .0088])
        ps += membro([(.038 * s, -.122, .034), (.038 * s, -.158, .0125)], [.0095, .0115])
        ps += membro([(.062 * s, .056, .112), (.061 * s, .120, .080), (.060 * s, .176, .054)], [.024, .0135, .0095])
        ps += membro([(.060 * s, .176, .050), (.060 * s, .110, .022), (.060 * s, .036, .0135)], [.0105, .0110, .0128])
    o = une(ps, 'Corpo')
    m = o.modifiers.new('r', 'REMESH')
    m.mode, m.voxel_size = 'VOXEL', .0052
    bpy.ops.object.modifier_apply(modifier='r')
    m = o.modifiers.new('s', 'SMOOTH')
    m.factor, m.iterations = .5, 4
    bpy.ops.object.modifier_apply(modifier='s')
    return o


def pesa(o, extra=None):
    """Peso pela distância a cada osso, em raios do osso, alisado pela malha."""
    me = o.data
    c = np.array([v.co for v in me.vertices])
    w = np.zeros((len(c), len(NOMES)))
    for i, n in enumerate(NOMES):
        pai, a, b, r = OSSOS[n]
        a, b = np.array(a), np.array(b)
        d = b - a
        t = np.clip(((c - a) @ d) / (d @ d), 0, 1)
        dist = np.linalg.norm(c - a - t[:, None] * d, axis=1) / r
        w[:, i] = 1 / (dist ** 5 + .02)
        lado = {'E': 1, 'D': -1}.get(n[-1] if n not in ('Quadril',) else '', 0)      # nada de um lado puxa o outro
        if lado:
            w[:, i] *= c[:, 0] * lado > -.004
        if n.startswith('Orelha'):
            w[:, i] *= c[:, 2] > .294
    if extra:
        for i, n in enumerate(NOMES):
            w[:, i] *= extra(n)
    w /= w.sum(1, keepdims=True)
    e = np.array([x.vertices for x in me.edges])
    for _ in range(5):
        s, k = w.copy(), np.ones(len(c))
        np.add.at(s, e[:, 0], w[e[:, 1]])
        np.add.at(s, e[:, 1], w[e[:, 0]])
        np.add.at(k, e[:, 0], 1)
        np.add.at(k, e[:, 1], 1)
        w = s / k[:, None]
    corte = np.sort(w, 1)[:, -4][:, None]
    w = np.where(w >= corte, w, 0)
    w /= w.sum(1, keepdims=True)
    for i, n in enumerate(NOMES):
        g = o.vertex_groups.new(name=n)
        for v in np.nonzero(w[:, i] > .01)[0]:
            g.add([int(v)], float(w[v, i]), 'REPLACE')


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pinta(o):
    """Pelagem parda: dorso riscado de escuro, flanco ruivo, barriga clara, ponta da orelha preta e rabo branco por baixo."""
    me = o.data
    c = np.array([v.co for v in me.vertices])
    n = np.array([v.normal for v in me.vertices])
    x, y, z = c.T
    dorso, flanco, claro, preto, pata = (np.array(k) for k in ((.120, .082, .050), (.235, .150, .082), (.500, .440, .360), (.018, .014, .012), (.240, .165, .100)))
    k = lambda m: m[:, None]
    ru = np.array([noise.noise(V(p) * 26) * .5 + noise.noise(V(p) * 70 + V((3, 1, 2))) * .5 for p in c])
    cor = dorso + (flanco - dorso) * k(1 - suave(-.1, .75, n[:, 2] + ru * .35))
    cor = cor + (pata - cor) * k(1 - suave(.070, .120, z))
    baixo = suave(.35, .85, -n[:, 2]) * suave(.10, .14, z) * (y > -.20)
    cor = cor + (claro - cor) * k(baixo)
    # cara: contorno claro do olho e do queixo, focinho escuro
    for s in (1, -1):
        d = np.linalg.norm((c - [.034 * s, -.258, .2765]) * [1, .8, 1.2], axis=1)
        cor = cor + (claro * .85 - cor) * k(1 - suave(.013, .022, d))
    queixo = (y < -.22) * suave(.248, .232, z) if False else (y < -.22) * (1 - suave(.230, .246, z))
    cor = cor + (claro - cor) * k(queixo.astype(float))
    nariz = 1 - suave(.006, .013, np.linalg.norm(c - [0, -.319, .254], axis=1))
    cor = cor + (preto * 2 - cor) * k(nariz)
    # orelha e rabo
    ore = suave(.302, .316, z) * (y > -.245)
    cor = cor + (flanco * .9 - cor) * k(ore * .8)
    cor = cor + (np.array((.30, .20, .16)) - cor) * k(ore * suave(.2, .7, -n[:, 1]) * .7)
    cor = cor + (preto - cor) * k(suave(.404, .416, z + ru * .006))
    rabo = suave(.222, .236, y) * (z > .19)
    cor = cor + (np.where(k(n[:, 2] > .15), preto, claro * 1.25) - cor) * k(rabo)
    cor *= k(1 + ru * .45)
    pelo = np.full(len(c), .72)
    pelo = np.where(ore > .5, .16, pelo)
    pelo = np.where(z < .10, .30, pelo)
    pelo = np.where((y < -.21) & (z < .312), .26, pelo)
    pelo = np.where(rabo > .5, 1., pelo) * (1 - .9 * nariz)
    a = me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT')
    a.data.foreach_set('color', np.c_[np.clip(cor, 0, 1), pelo].astype(np.float32).ravel())
    vi = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get('vertex_index', vi)
    for u in list(me.uv_layers):
        me.uv_layers.remove(u)
    for nome, par in (('UVMap', c[:, :2]), ('UV2', np.c_[c[:, 2], np.zeros(len(c))])):
        me.uv_layers.new(name=nome).data.foreach_set('uv', par[vi].astype(np.float32).ravel())


# ---------------------------------------------------------------- poses
PI2 = 2 * math.pi
EIXO = {'x': V((1, 0, 0)), 'y': V((0, 1, 0)), 'z': V((0, 0, 1))}


def junta(*ds):
    r = {}
    for d in ds:
        for k, v in d.items():
            r[k] = tuple(a + b for a, b in zip(r.get(k, (0, 0, 0)), v))
    return r


def par(nome, x, y=0, z=0):
    """O mesmo ângulo dos dois lados, espelhado."""
    return {nome + 'E': (x, y, z), nome + 'D': (x, -y, -z)}


# cada pose: osso -> (x, y, z) em graus no eixo do mundo, somados aos do pai; 'pos' desloca o corpo em metros
AGACHADA = junta({'pos': (0, .01, -.035), 'Quadril': (4, 0, 0), 'Lombo': (-6, 0, 0), 'Pescoco': (10, 0, 0), 'Cabeca': (2, 0, 0)}, par('Coxa', -16), par('Canela', 22), par('Pe', -10), par('Braco', -14), par('Antebraco', 26), par('Mao', -16), par('Orelha', 26, 0, 0))
SENTADA = junta({'pos': (0, -.005, -.090), 'Quadril': (-30, 0, 0), 'Lombo': (-22, 0, 0), 'Peito': (-14, 0, 0), 'Pescoco': (22, 0, 0), 'Cabeca': (36, 0, 0), 'Rabo': (24, 0, 0)}, par('Coxa', 2), par('Canela', 36), par('Pe', -8),
                par('Braco', 30), par('Antebraco', 66), par('Mao', -22), par('Orelha', 8, 4, 0))
COMENDO = junta({'pos': (0, .012, -.040), 'Quadril': (2, 0, 0), 'Lombo': (2, 0, 0), 'Peito': (6, 0, 0), 'Pescoco': (48, 0, 0), 'Cabeca': (-14, 0, 0)}, par('Coxa', -24), par('Canela', 20), par('Pe', -6), par('Braco', -46), par('Antebraco', 58), par('Mao', -24), par('Orelha', 34, 6, 0))


def onda(f, a=0.):
    return math.sin(PI2 * (f + a))


def bate(f, quando, dura=.06):
    """Um tique: sobe e desce em torno de um instante."""
    d = abs((f - quando + .5) % 1 - .5) / dura
    return max(0, 1 - d * d)


def comer(f):
    m = .5 + .5 * onda(f * 12)                                            # mastiga
    r = {'Cabeca': (3 * m, 0, 2 * onda(f)), 'Pescoco': (2 * onda(f * 2), 0, 5 * onda(f)), 'OrelhaE': (-34 * bate(f, .30), 0, 22 * bate(f, .30)), 'OrelhaD': (-30 * bate(f, .72), 0, -24 * bate(f, .72)), 'Rabo': (10 * bate(f, .5), 0, 0), 'pos': (0, 0, .002 * onda(f * 3))}
    return junta(COMENDO, r)


def alerta(f):
    r = {'Cabeca': (2 * onda(f * 2), 0, 16 * (bate(f, .25, .16) - bate(f, .7, .2))), 'Peito': (1.4 * onda(f * 5), 0, 0), 'OrelhaE': (-10, 6, 26 * bate(f, .18, .1) - 14 * bate(f, .62, .1)), 'OrelhaD': (-10, -6, -26 * bate(f, .55, .1)), 'Lombo': (.8 * onda(f * 5), 0, 0)}
    return junta(SENTADA, r)


def salto(alto, dobra, estica, orelha, olha=0.):
    """Galope aos pulos: a traseira empurra, o corpo estica no ar, as mãos tocam e as pernas passam por fora delas."""
    def f_(f):
        c, s = math.cos(PI2 * f), math.sin(PI2 * f)                       # c = 1 recolhida, -1 esticada
        ar = max(0, math.sin(PI2 * (f - .08))) ** .8
        tr = math.cos(PI2 * (f - .06))                                    # traseira: 1 lá na frente, -1 empurrou
        fr = math.cos(PI2 * (f - .54))
        r = {'pos': (0, 0, -.030 + alto * ar + .012 * c), 'Quadril': (-dobra * .55 * c - 9 * s, 0, 0), 'Lombo': (dobra * .75 * c, 0, 0), 'Peito': (dobra * .45 * c + 5 * s, 0, 0), 'Pescoco': (-6 * c - 8 * s + olha, 0, 0), 'Cabeca': (4 * c + 6 * s - olha, 0, 0), 'Rabo': (18 * c, 0, 0)}
        pernas = junta(par('Coxa', 14 - estica * tr), par('Canela', -4 + 34 * max(0, tr) - 30 * max(0, -tr)), par('Pe', 6 - 22 * max(0, tr) + 56 * max(0, -tr)),
                       par('Braco', -8 - estica * .9 * fr), par('Antebraco', 18 + 30 * max(0, s) - 14 * fr), par('Mao', -14 + 34 * max(0, -fr)), par('Orelha', orelha + 8 * s, 0, 0), par('OrelhaP', 6 * math.sin(PI2 * (f - .12)), 0, 0))
        # uma mão pousa pouco antes da outra
        pernas['BracoE'] = (pernas['BracoE'][0] - 9, 0, 0)
        pernas['BracoD'] = (pernas['BracoD'][0] + 9, 0, 0)
        return junta(r, pernas)
    return f_


def chaves(*ks):
    def f_(f):
        for (a, p), (b, q) in zip(ks, ks[1:]):
            if f <= b:
                t = (f - a) / (b - a)
                t = t * t * (3 - 2 * t)
                return {o: tuple(x + (y - x) * t for x, y in zip(p.get(o, (0, 0, 0)), q.get(o, (0, 0, 0)))) for o in set(p) | set(q)}
        return ks[-1][1]
    return f_


MOLE = junta({'pos': (0, 0, -.115), 'Quadril': (0, 78, 0), 'Lombo': (6, 6, 0), 'Peito': (4, 4, 0), 'Pescoco': (-16, 0, 14), 'Cabeca': (10, 4, 10), 'Rabo': (-20, 0, 0)}, par('Coxa', 34), par('Canela', -36), par('Pe', 34), par('Braco', -44), par('Antebraco', 24), par('Mao', 26), par('Orelha', 62, 0, 0))
PENDURADA = junta({'Lombo': (4, 0, 0), 'Peito': (6, 0, 0), 'Pescoco': (14, 0, 0), 'Cabeca': (16, 0, 0)}, par('Coxa', 52), par('Canela', -58), par('Pe', 62), par('Braco', -62), par('Antebraco', 30), par('Mao', 38), par('Orelha', 20, 8, 0))
PULO = junta({'pos': (0, 0, .10), 'Quadril': (-18, 10, 8), 'Lombo': (-14, 0, 0), 'Peito': (-10, 0, 0)}, par('Coxa', 40), par('Canela', -30), par('Pe', 40), par('Braco', -30), par('Orelha', 40, 0, 0))

ACOES = {                                                                 # nome: (função, segundos, repete)
    'comer': (comer, 4., True), 'alerta': (alerta, 3.6, True), 'saltitar': (salto(.050, 14, 34, 24, 8), .62, True), 'correr': (salto(.110, 30, 58, 66), .36, True),
    'levanta': (chaves((0, COMENDO), (.35, AGACHADA), (1, SENTADA)), .5, False), 'morre': (chaves((0, AGACHADA), (.22, PULO), (.62, MOLE), (1, MOLE)), .8, False), 'pendurada': (lambda f: PENDURADA, 1., True)}


def grava(arm, nome, quadros):
    a = bpy.data.actions.new(nome)
    a.use_fake_user = True
    arm.animation_data.action = a
    ant = {}
    for q, pose in enumerate(quadros):
        for pb in arm.pose.bones:
            if pb.name == 'Root':
                continue
            x, y, z = pose.get(pb.name, (0, 0, 0))
            r = Quaternion(EIXO['z'], math.radians(z)) @ Quaternion(EIXO['y'], math.radians(y)) @ Quaternion(EIXO['x'], math.radians(x))
            b = pb.bone.matrix_local.to_quaternion()
            v = b.inverted() @ r @ b
            if pb.name in ant and ant[pb.name].dot(v) < 0:
                v.negate()
            ant[pb.name] = v
            pb.rotation_quaternion = v
            pb.keyframe_insert('rotation_quaternion', frame=q)
            if pb.name == 'Quadril':
                pb.location = b.inverted() @ V(pose.get('pos', (0, 0, 0)))
                pb.keyframe_insert('location', frame=q)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pelo, olho = material('Pelo', (.25, .17, .10)), material('Olho', (.012, .007, .004), .06)
    c = une([corpo(), orelha(1), orelha(-1)], 'Lebre')
    c.data.materials.clear()
    c.data.materials.append(pelo)
    pinta(c)
    pesa(c)
    olhos = une([elipse((.0312 * s, -.2600, .2765), (.0075, .0095, .0095)) for s in (1, -1)], 'Olhos')
    olhos.data.materials.append(olho)
    pesa(olhos, lambda n: 1. if n == 'Cabeca' else 0.)
    a = bpy.data.armatures.new('Esqueleto')
    arm = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail, r.use_deform = (0, 0, 0), (0, 0, .08), False
    for n, (pai, h, t, _) in OSSOS.items():
        b = a.edit_bones.new(n)
        b.head, b.tail = h, t
        b.parent = a.edit_bones[pai or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in (c, olhos):
        o.data.shade_smooth()
        o.parent = arm
        o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    bpy.context.scene.render.fps = QPS
    arm.animation_data_create()
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for nome, (fn, seg, repete) in ACOES.items():
        n = max(2, int(round(seg * QPS)))
        grava(arm, nome, [fn(k / n) for k in range(n + 1)])
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_rest_position_armature=True)
    print('lebre.glb %.2f MB, %d faces' % (os.path.getsize(SAIDA) / 1e6, len(c.data.polygons)))
    if '--foto' in sys.argv:
        foto(arm)


def foto(arm):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples, sc.cycles.use_denoising = 10, False
    sc.render.resolution_x, sc.render.resolution_y = 480, 400
    m = bpy.data.materials['Pelo'].node_tree
    n = m.nodes.new('ShaderNodeVertexColor')
    n.layer_name = 'Cor'
    m.links.new(n.outputs[0], m.nodes['Principled BSDF'].inputs['Base Color'])
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.45, .5, .6, 1)
    bpy.ops.mesh.primitive_plane_add(size=6)
    l = bpy.data.lights.new('l', 'AREA')
    l.energy, l.size = 30, .8
    o = bpy.data.objects.new('l', l)
    o.location = (1.2, -1.2, 1.6)
    o.rotation_euler = (V((0, 0, .15)) - o.location).to_track_quat('-Z', 'Y').to_euler()
    sc.collection.objects.link(o)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.lens = 50
    for nome, acao, q, de, para in (('a', 'comer', 0, (.95, -.55, .35), (0, -.03, .16)), ('b', 'alerta', 0, (.9, -.7, .35), (0, 0, .2)), ('c', 'correr', 0, (1.1, 0, .25), (0, 0, .18)), ('d', 'correr', 3, (1.1, 0, .25), (0, 0, .18)),
                                    ('e', 'correr', 6, (1.1, 0, .25), (0, 0, .18)), ('f', 'correr', 9, (1.1, 0, .25), (0, 0, .18)), ('g', 'morre', 24, (.75, -.65, .55), (0, 0, .05)), ('h', 'pendurada', 0, (1.1, 0, .25), (0, 0, .18)), ('i', 'alerta', 0, (.32, -.62, .42), (0, -.12, .34))):
        arm.animation_data.action = bpy.data.actions[acao]
        arm.animation_data.action_slot = bpy.data.actions[acao].slots[0]
        sc.frame_set(q)
        cam.location = de
        cam.rotation_euler = (V(para) - V(de)).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = '/tmp/lebre_%s.png' % nome
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
