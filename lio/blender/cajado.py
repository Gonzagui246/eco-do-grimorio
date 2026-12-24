"""Cajado do Lio: galho torto e gasto, com a ponta de cima partida. Gera ../assets/characters/lio/cajado.glb.

Origem = ponto da pegada; +Z do Blender (+Y no Godot) aponta para a ponta de cima.
Uso: blender --background --python cajado.py   (opção depois de "--": --rascunho)
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import lio_modelo as L  # noqa: E402
import lio_textura as T  # noqa: E402

BASE, TOPO = -1.08, .70
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'lio', 'cajado.glb')


def eixo(z):
    """Curva do galho: reta na pegada, torta nas pontas."""
    k = min(1, abs(z) / .30)
    return V((.030 * math.sin(z * 4.1 + .3) + .010 * math.sin(z * 11), .024 * math.sin(z * 3.3 + 1.9) + .008 * math.sin(z * 13 + 1), 0)) * k * k + V((0, 0, z))


def galho(nome, pts, raios, mat, semente, n=14):
    def sec(i, a):
        z = pts[i].z
        return 1 + .10 * math.sin(3 * a + z * 9 + semente) + .07 * math.sin(5 * a - z * 14) + .16 * L.ruido((math.cos(a), math.sin(a), z * 7), 1.6, semente)
    return L.tubo(nome, pts, raios, mat, n, False, sec)


def modela(M):
    rnd = random.Random(12)
    n = 110
    zs = [BASE + (TOPO - .12 - BASE) * i / (n - 1) for i in range(n)]
    nos = [(-.78, .006), (-.45, .005), (.20, .006), (.36, .010), (.50, .013)]
    raio = lambda z: .0150 + .0045 * L.rampa(z, -.9, .3) + .007 * L.rampa(z, .30, .55) + sum(h * math.exp(-((z - a) / .022) ** 2) for a, h in nos) - .004 * L.rampa(z, -1.0, -1.08)
    pc = [galho('Tronco', [eixo(z) for z in zs], [raio(z) for z in zs], M['Madeira'], 1, 18)]
    a = eixo(zs[-1])
    # braço inteiro: curva para fora e volta, como um gancho gasto
    pc.append(galho('Braco', [a + V((.004 + .070 * math.sin(t * 2.3), -.012 * t, -.030 + .185 * t + .02 * t * t)) for t in [i / 15 for i in range(16)]],
                    [.0215 * (1 - .52 * t) + .004 * math.sin(t * 9) for t in [i / 15 for i in range(16)]], M['Madeira'], 3))
    # braço partido: toco curto com lascas
    d = V((-.55, .18, .80)).normalized()
    fim = a + V((-.004, 0, -.025)) + d * .085
    pc.append(galho('Toco', [a + V((-.004, 0, -.025)) + d * .085 * t for t in (0, .25, .5, .75, 1)], [.021, .020, .019, .019, .0175], M['Madeira'], 5))
    # tocos de ramos cortados
    for z, g, c in ((-.45, 2.2, .030), (.20, 4.9, .026), (.37, 1.1, .045)):
        o = V((math.cos(g), math.sin(g), .7)).normalized()
        pc.append(galho('Ramo', [eixo(z) + o * (c + raio(z)) * t for t in (0, .4, .7, 1)], [.011, .009, .0075, .006], M['Madeira'], z))
    corpo = L.une(pc, 'Cajado')
    L.mod(corpo, 'REMESH', mode='VOXEL', voxel_size=.0032)
    L.aplica(corpo)
    L.suaviza(corpo, 2)
    L.mod(corpo, 'DECIMATE', ratio=.16)
    L.aplica(corpo)
    out = [corpo]
    for i in range(15):                                     # lascas claras na quebra
        q = fim - d * .012 + V((rnd.gauss(0, .0065), rnd.gauss(0, .0065), 0))
        e = (d + V((rnd.gauss(0, .13), rnd.gauss(0, .13), rnd.gauss(0, .1)))).normalized()
        out.append(L.tubo('Lasca', [q, q + e * .012, q + e * rnd.uniform(.022, .060)], [rnd.uniform(.0028, .0050), .0034, .0004], M['Lasca'], 5))
    # tira de couro na pegada
    alvo = L.arvore(corpo)
    for i in range(8):
        z = -.092 + .0245 * i
        c = L.cinta('Pegada', eixo(z), V((.10 * (-1) ** i, .22, 1)), .029, .0016, alvo, M['CouroEscuro'], .0008 + .0008 * (i % 2), 20, .06, .0008)
        out.append(c)
    for z in (-.108, .098):
        p = [eixo(z + .0045 * t / 6.28) + V((math.cos(t), math.sin(t), 0)) * (raio(z) + .0045) for t in [i * .45 for i in range(42)]]
        out.append(L.tubo('Cordao', p, .0022, M['Corda'], 6))
    p0 = eixo(-.10) + V((0, -.022, 0))
    out.append(L.tubo('PontaCordao', [p0, p0 + V((.004, -.004, -.03)), p0 + V((.001, -.003, -.075))], .0021, M['Corda'], 6))
    return out


def principal():
    rasc = '--rascunho' in sys.argv
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rec = {k: v for k, v in T.receitas().items() if k in ('CouroEscuro', 'Corda')}
    rec['Madeira'] = T.madeira()
    rec['Lasca'] = T.madeira('Lasca', clara=(.36, .26, .16), escura=(.17, .11, .065), velha=.1)
    pecas = modela({k: r.m for k, r in rec.items()})
    T.desdobra(pecas, escala=lambda o: 1.)
    mat = T.assa('Cajado', pecas, rec, 512 if rasc else 1024, T.TEX, amostras=4)
    for o in pecas:
        for uv in [u for u in o.data.uv_layers if u.name != 'Atlas']:
            o.data.uv_layers.remove(uv)
        o.data.uv_layers[0].name = 'UVMap'
        o.data.materials.clear()
        o.data.materials.append(mat)
    o = L.une(pecas, 'Cajado')
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_yup=True, export_tangents=True, export_image_format='AUTO', use_selection=False)
    print('pronto cajado.glb %.1f MB, %d triângulos' % (os.path.getsize(SAIDA) / 1e6, sum(len(p.vertices) - 2 for p in o.data.polygons)))


if __name__ == '__main__':
    principal()
