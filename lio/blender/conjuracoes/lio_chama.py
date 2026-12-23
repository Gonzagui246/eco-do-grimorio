"""A Chama: o corpo, a mão e os dedos do Lio. Grava só a animação, no esqueleto do lio.glb; o Godot a toca na hora do ataque.

Uso (python com bpy):  python lio_chama.py <um .blend com o Esqueleto do Lio> [saida.glb]
O fogo nasce na palma (0,80 s), as runas se abrem, ele recolhe tudo ao ombro e empurra (SOLTA). Dali em diante quem anda é o fogo.
"""
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..'))
import bpy                                                   # noqa: E402
from mathutils import Matrix, Vector as V                            # noqa: E402

import lio_animacao as G                                     # noqa: E402
import lio_historia as H                                     # noqa: E402
import lio_maos                                              # noqa: E402
from lio_animacao import GUARDA, PUNHO, Pose, rot, X, Y, ZZ  # noqa: E402

DURA, SOLTA = 3.8, 2.06
# a mesma conjuração na luta: entra com a mão já subindo e corre mais (COMECO e RITMO de scripts/magic/feiticos/chama.gd)
COMECO, RITMO, ATE = .55, 1.5, 3.4
# as chaves são as de lio_animacao.gesto; a mão esquerda tem ainda lf = para onde vão os dedos e lp = para onde olha a palma
CHAVES = [
    (0, dict(l=(.25, -.22, 1.00), lf=(-.15, -.85, -.35), lp=(-.9, .0, -.35))),
    (.42, dict(q=(-.02, .06, -.13), h=(-6, 2, 0), t=(9, 1, 4), c=(12, 12), l=(.29, -.24, .97), lf=(-.05, -1, -.18), lp=(-.45, .10, .85),
               m=(-.45, -.17, 1.06), u=(-.12, -.16, 1))),
    (.92, dict(q=(-.01, .05, -.08), h=(-4, 0, 0), t=(1, -1, -2), c=(9, 9), l=(.17, -.42, 1.22), lf=(-.28, -.95, .12), lp=(0, .10, 1))),
    (1.42, dict(q=(-.01, .06, -.07), t=(-3, -1, -2), c=(1, 8), l=(.155, -.44, 1.30), lf=(-.30, -.93, .20))),
    (1.60, dict(q=(-.01, .07, -.10), h=(4, 0, 0), t=(1, -2, 8), c=(3, -4), l=(.19, -.33, 1.31), lf=(-.22, -.80, .55), lp=(-.25, -.45, .85))),
    (1.86, dict(q=(.0, .11, -.15), h=(18, -3, 0), t=(-3, -4, 26), c=(1, -36), l=(.32, .00, 1.38), lf=(.05, -.30, .95), lp=(-.10, -1, .15), d=(0, .24, 0, 6), e=(-.02, -.34, .05, 0),
                m=(-.44, -.26, 1.10), u=(-.10, -.24, 1))),
    (2.03, dict(q=(-.01, -.13, -.17), h=(-14, 9, 0), t=(13, 3, -23), c=(-14, 27), l=(.05, -.90, 1.27), lf=(-.06, -.22, 1), lp=(0, -1, .05), e=(-.02, -.54, 0, 0), d=(0, .22, 0, 40),
                m=(-.53, -.01, 1.10), u=(-.30, .28, .92))),
    (2.16, dict(q=(-.01, -.15, -.18), t=(15, 3, -26), l=(.04, -.90, 1.31))),
    (2.70, dict(q=(-.01, -.12, -.16), t=(12, 2, -21), c=(-6, 24), l=(.06, -.84, 1.29), lf=(-.08, -.30, 1))),
    (3.20, dict(q=(0, -.05, -.13), h=(-16, 7, 0), t=(9, 1, -16), c=(-3, 27), l=(.17, -.48, 1.16), lf=(-.12, -.75, .45), lp=(-.45, -.60, .35), d=(-.02, .22, 0, 24), m=(-.46, -.12, 1.08), u=(-.05, -.20, .96))),
    (DURA, dict(GUARDA, l=(.25, -.22, 1.00), lf=(-.15, -.85, -.35), lp=(-.9, .0, -.35), e=(-.02, -.42, 0, 0), d=(-.05, .16, 0, 14))),
]
DEDOS = [(0, None), (.40, ('Cup', .45)), (.92, ('Cup', 1.45)), (1.42, ('Cup', 2.30)), (1.62, ('Gather', .90)), (1.86, ('Gather', 1.45)), (2.03, ('Halt', .55)), (2.70, ('Halt', 1.60)), (3.20, ('Flinch', 1.70)), (DURA, None)]
# cada parte sai um pouco antes ou depois do tronco (segundos): o quadril puxa, o braço chega por último
ATRASO = {**dict.fromkeys('qhed', -.035), 't': 0., 'c': .02, **dict.fromkeys(('l', 'lf', 'lp'), .02), **dict.fromkeys('muP', .03)}


def _linhas():
    ks, k = [], dict(GUARDA)
    for t, m in CHAVES:
        k = {**k, **m}
        ks.append((t, {n: v for n, v in k.items() if isinstance(v, tuple)}))
    return ks


KS = _linhas()


def pose(f):
    t = f * DURA
    k = {}
    por = {}
    for n in KS[0][1]:
        por.setdefault(ATRASO.get(n, 0.), []).append(n)
    for a, nomes in por.items():
        r = G._catmull(KS, max(0, min(DURA, t - a)))
        k.update({n: r[n] for n in nomes})
    # a força treme na mão enquanto ele segura o fogo, e outra vez depois do empurrão
    treme = .0045 * G.suave((t - 1.0) / .5) * (1 - G.suave((t - 1.7) / .1)) + .005 * G.suave((t - 2.05) / .05) * (1 - G.suave((t - 2.8) / .4))
    p = Pose()
    p.quadril = V(k['q'])
    p.poe('Hips', rot(ZZ, k['h'][0]) @ rot(Y, k['h'][2]) @ rot(X, k['h'][1]))
    p.tronco(*k['t'])
    p.cabeca(*k['c'])
    for lado, n in (('Left', 'e'), ('Right', 'd')):
        x, y, z, a = k[n]
        p.perna(lado, V((x, y, max(0, z))), max(0, a), 10 if lado == 'Left' else 16)
    m, u = V(k['m']), V(k['u']).normalized()
    f_ = (m - V((-.30, .06, 1.16))).normalized() + V((0, 0, -.30))
    f_ = f_ - u * f_.dot(u)
    if f_.length < .25:
        f_ += V((.2, -.3, -1)) - u * V((.2, -.3, -1)).dot(u)
    p.poe('RightShoulder', rot(ZZ, -8 * max(-1, min(1, (m.y + .2) * 2))))
    p.cajado(m, u, f_, V(k['P']))
    p.mao('Right', PUNHO, 34)
    alvo = V(k['l']) + V((G.onda(t * 9.1), G.onda(t * 7.3, .3), G.onda(t * 8.3, .6))) * treme
    p.poe('LeftShoulder', rot(ZZ, -16 * G.suave((-alvo.y - .40) / .28)) @ rot(Y, -7 * G.suave((alvo.z - 1.15) / .25)))      # o ombro acompanha o empurrão
    H.mao(p, 'Left', alvo, k['lf'], k['lp'], .2)
    eixo = (G.A['LeftHand'] - G.A['LeftLowerArm']).normalized()       # a torção do punho passa em parte para o antebraço
    q = p.r['LeftHand']
    import math
    ang = 2 * math.atan2(V((q.x, q.y, q.z)).dot(eixo), q.w)
    p.poe('LeftLowerArmTwist', G.Quaternion(eixo, ((ang + math.pi) % G.PI2 - math.pi) * .6))
    return p.fecha()


def grava(arm):
    desc = G._saia_descanso(arm)
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    arm.animation_data_create()
    bpy.context.scene.render.fps = G.QPS
    lio_maos.GESTOS['chama'] = {'Left': [(t / DURA, d) for t, d in DEDOS]}
    fn = lio_maos.com_maos('chama', pose, DURA, False)
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    aberta = lio_maos.fixa('Left', lio_maos.ABERTA)
    for nome, de, ate, ritmo in (('chama', 0., DURA, 1.), ('chama_luta', COMECO, ATE, RITMO)):
        n = round((ate - de) / ritmo * G.QPS)
        poses = []
        for i in range(n + 1):
            t = min(ate, de + i / G.QPS * ritmo)
            p = fn(t / DURA)
            abre = .55 * G.suave((t - .70) / .45) * (1 - G.suave((t - 1.45) / .2))      # a palma se oferece ao fogo, mais aberta que a concha
            p.r.update({o: p.r[o].slerp(aberta[o], abre) for o in aberta})
            poses.append(p)
        G.grava_acao(arm, nome, poses, G.pano(poses, False, V(), desc, 1 / G.QPS), n, base)


def so_esqueleto(arm):
    """Tira tudo menos o esqueleto; um triângulo preso a todos os ossos basta para o Godot reconhecê-lo."""
    for o in list(bpy.data.objects):
        if o is not arm:
            bpy.data.objects.remove(o)
    me = bpy.data.meshes.new('Vazio')
    me.from_pydata([(0, 0, 0), (0, 1e-4, 0), (1e-4, 0, 0)], [], [(0, 1, 2)])
    o = bpy.data.objects.new('Vazio', me)
    bpy.context.scene.collection.objects.link(o)
    o.parent = arm
    o.modifiers.new('a', 'ARMATURE').object = arm
    for b in arm.data.bones:
        o.vertex_groups.new(name=b.name).add([0], .01, 'REPLACE')


if __name__ == '__main__':
    bpy.ops.wm.open_mainfile(filepath=os.path.abspath(sys.argv[1]))
    arm = bpy.data.objects['Esqueleto']
    arm.matrix_world = Matrix()
    so_esqueleto(arm)
    grava(arm)
    sai = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes', 'chama_lio.glb'))
    os.makedirs(os.path.dirname(sai), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=sai, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
                              export_def_bones=False, export_optimize_animation_size=False)
    print('gravado', sai, os.path.getsize(sai) // 1024, 'KB')
