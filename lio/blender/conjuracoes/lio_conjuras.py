"""As conjurações: o corpo, a mão e os dedos do Lio. Grava só as animações, no esqueleto do lio.glb; o Godot toca cada uma na hora do ataque.

Uso (python com bpy):  python lio_conjuras.py <um .blend com o Esqueleto do Lio> [saida.glb]
Uma ficha por conjuração, com duas animações: a inteira (cenas) e a de luta, mais curta. Dali em diante quem anda é o efeito.
"""
import math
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

# as chaves são as de lio_animacao.gesto; a mão esquerda tem ainda lf = para onde vão os dedos e lp = para onde olha a palma
# luta = a mesma conjuração no combate: começa com a mão já subindo, corre mais e corta o fim (de, até, ritmo; os mesmos números estão em scripts/magic/)
# treme = (começa, chega ao máximo, larga, acaba, quanto em metros): a força que ele faz. abre = a palma mais aberta que o clipe: (de, a, de, a, quanto)
VOLTA = dict(GUARDA, l=(.25, -.22, 1.00), lf=(-.15, -.85, -.35), lp=(-.9, .0, -.35), e=(-.02, -.42, 0, 0), d=(-.05, .16, 0, 14))
INICIO = dict(l=(.25, -.22, 1.00), lf=(-.15, -.85, -.35), lp=(-.9, .0, -.35))
FICHAS = {}
# o fogo nasce na palma (0,80 s), as runas se abrem, ele recolhe tudo ao ombro e empurra (2,06)
FICHAS['chama'] = dict(dura=3.8, luta=(.55, 3.4, 1.5), treme=[(1.0, 1.5, 1.7, 1.8, .0045), (2.05, 2.10, 2.8, 3.2, .005)], abre=(.70, 1.15, 1.45, 1.65, .55), chaves=[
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
    (3.8, dict(GUARDA, l=(.25, -.22, 1.00), lf=(-.15, -.85, -.35), lp=(-.9, .0, -.35), e=(-.02, -.42, 0, 0), d=(-.05, .16, 0, 14))),
],
    dedos=[(0, None), (.40, ('Cup', .45)), (.92, ('Cup', 1.45)), (1.42, ('Cup', 2.30)), (1.62, ('Gather', .90)), (1.86, ('Gather', 1.45)), (2.03, ('Halt', .55)), (2.70, ('Halt', 1.60)), (3.20, ('Flinch', 1.70)), (3.8, None)])
# a mão desce ao chão, agarra o que segura as coisas nele e ergue como quem levanta uma mó (0,75 a 1,95); vira a palma e derruba tudo (2,14)
FICHAS['peso'] = dict(dura=3.7, luta=(.42, 3.35, 1.5), treme=[(.75, 1.1, 1.85, 1.95, .008), (2.14, 2.17, 2.4, 2.8, .006)], abre=(.10, .40, .70, .85, .8), chaves=[
    (0, INICIO),
    (.40, dict(q=(-.01, .04, -.23), h=(-10, 3, 0), t=(20, 0, 2), c=(10, 10), l=(.21, -.44, .80), lf=(-.12, -.95, -.10), lp=(0, .05, -1), m=(-.45, -.18, 1.02), u=(-.10, -.10, 1))),
    (.74, dict(q=(-.01, .03, -.27), t=(25, 1, 3), c=(12, 8), l=(.20, -.48, .70), lf=(-.22, -.95, -.05), lp=(-.1, .15, 1))),
    (1.05, dict(q=(-.01, .05, -.22), t=(16, -1, 2), c=(4, 7), l=(.20, -.46, .86), lf=(-.25, -.95, .06))),
    (1.50, dict(q=(-.01, .06, -.12), h=(-4, 0, 0), t=(3, -2, 4), c=(-6, 4), l=(.22, -.45, 1.26), m=(-.45, -.22, 1.12))),
    (1.86, dict(q=(0, .06, -.05), h=(4, -3, 0), t=(-9, -3, 9), c=(-15, 0), l=(.27, -.33, 1.63), lf=(-.18, -.72, .66), lp=(-.05, .30, .90), e=(-.02, -.34, 0, 0), m=(-.45, -.24, 1.22), u=(-.12, -.08, 1))),
    (1.99, dict(q=(0, .04, -.05), t=(-7, -2, 7), c=(-10, 2), l=(.25, -.40, 1.68), lf=(-.15, -.92, .30), lp=(-.10, -.45, -.90))),
    (2.14, dict(q=(-.01, -.06, -.37), h=(-14, 6, 0), t=(30, 3, -10), c=(-6, 14), l=(.15, -.54, .60), lf=(-.10, -.95, -.05), lp=(0, -.05, -1), e=(-.02, -.50, 0, 0), d=(0, .26, 0, 42), m=(-.49, -.20, .92), u=(-.18, .08, .96))),
    (2.24, dict(q=(-.01, -.07, -.39), t=(32, 3, -11), l=(.15, -.54, .57))),
    (2.75, dict(q=(-.01, -.05, -.33), t=(25, 2, -9), c=(-12, 16), l=(.17, -.52, .68))),
    (3.25, dict(q=(0, .0, -.18), h=(-17, 6, 0), t=(12, 1, -13), c=(-5, 26), l=(.22, -.38, .92), lf=(-.14, -.90, -.20), lp=(-.60, .0, -.60), d=(-.02, .22, 0, 24), m=(-.44, -.14, 1.04), u=(.02, -.30, .92))),
    (3.7, VOLTA)],
    dedos=[(0, None), (.38, ('Halt', .75)), (.74, ('Cup', .60)), (1.05, ('Cup', 1.45)), (1.86, ('Cup', 2.30)), (1.99, ('Gather', 1.0)), (2.14, ('Halt', .55)), (2.75, ('Halt', 1.60)), (3.25, ('Flinch', 1.70)), (3.7, None)])
# a mão roda para trás como um remo, junta a água que não existe, e a joga para a frente por cima (1,66)
FICHAS['cheia'] = dict(dura=3.5, luta=(.42, 3.2, 1.5), treme=[(1.70, 1.76, 2.2, 2.6, .006)], abre=(.25, .55, 2.2, 2.6, .55), chaves=[
    (0, INICIO),
    (.42, dict(q=(-.02, .10, -.20), h=(8, 2, 0), t=(12, -2, 20), c=(6, -12), l=(.44, .06, .82), lf=(.18, -.40, -.90), lp=(-.20, -1, .30), d=(0, .26, 0, 6), m=(-.43, -.26, 1.06), u=(-.05, -.22, 1))),
    (.72, dict(q=(-.01, .11, -.15), t=(2, -4, 26), c=(2, -24), l=(.50, .02, 1.24), lf=(.35, -.35, .85), lp=(-.35, -1, .05))),
    (.98, dict(q=(-.01, .05, -.10), h=(0, 0, 0), t=(-3, -2, 8), c=(-3, -4), l=(.26, -.44, 1.52), lf=(-.20, -.75, .62), lp=(-.20, -.60, -.75))),
    (1.18, dict(q=(-.01, .05, -.17), h=(6, 1, 0), t=(10, 0, 12), c=(2, -8), l=(.28, -.46, .98), lf=(-.05, -.90, -.42), lp=(-.30, .50, -.60))),
    (1.40, dict(q=(-.01, .11, -.25), h=(16, 0, 0), t=(15, -3, 26), c=(2, -30), l=(.42, .04, .72), lf=(.15, -.45, -.88), lp=(-.10, -1, .35), e=(-.02, -.36, .03, 0))),
    (1.66, dict(q=(-.01, -.13, -.16), h=(-16, 8, 0), t=(8, 3, -24), c=(-14, 28), l=(.10, -.86, 1.34), lf=(-.10, -.62, .78), lp=(0, -.80, .55), e=(-.02, -.54, 0, 0), d=(0, .22, 0, 40), m=(-.54, .00, 1.10), u=(-.30, .28, .92))),
    (1.84, dict(q=(-.01, -.16, -.20), t=(16, 4, -28), l=(.06, -.88, 1.42), lf=(-.12, -.96, .10), lp=(0, -.30, -.95))),
    (2.30, dict(q=(-.01, -.13, -.20), t=(15, 3, -24), c=(-7, 25), l=(.06, -.84, 1.18), lf=(-.14, -.98, -.10))),
    (2.90, dict(q=(0, -.05, -.14), h=(-17, 7, 0), t=(9, 1, -17), c=(-3, 28), l=(.17, -.50, 1.06), lf=(-.12, -.90, .0), lp=(-.55, -.10, -.60), d=(-.02, .22, 0, 24), m=(-.46, -.12, 1.08), u=(-.05, -.20, .96))),
    (3.5, VOLTA)],
    dedos=[(0, None), (.42, ('Halt', .60)), (.98, ('Halt', 1.30)), (1.40, ('Halt', 1.55)), (1.66, ('Halt', .55)), (1.90, ('Press', .72)), (2.90, ('Flinch', 1.70)), (3.5, None)])
# os dedos vão à garganta, ele enche o peito, dobra-se sobre a voz e a solta com o corpo inteiro, de braços abertos (1,48)
FICHAS['voz'] = dict(dura=3.4, luta=(.38, 3.05, 1.45), treme=[(1.10, 1.35, 1.40, 1.46, .003), (1.48, 1.52, 2.2, 2.6, .009)], abre=(1.38, 1.52, 2.4, 2.8, .7), chaves=[
    (0, INICIO),
    (.45, dict(q=(-.01, .07, -.08), h=(-6, 1, 0), t=(0, 0, 0), c=(8, 8), l=(.10, -.27, 1.34), lf=(-.72, .20, .60), lp=(-.30, 1, .10), m=(-.44, -.20, 1.08), u=(-.10, -.14, 1))),
    (.98, dict(q=(0, .10, -.02), h=(-2, -3, 0), t=(-11, 0, 0), c=(-15, 2), l=(.075, -.245, 1.415), lf=(-.70, .22, .62))),
    (1.32, dict(q=(-.01, .09, -.22), h=(-6, 4, 0), t=(20, 0, 2), c=(20, 6), l=(.07, -.33, 1.24), lf=(-.72, .15, .60), m=(-.42, -.28, 1.04))),
    (1.48, dict(q=(-.01, -.12, -.17), h=(-12, 6, 0), t=(4, 0, -8), c=(-16, 18), l=(.52, -.46, 1.20), lf=(.55, -.72, .30), lp=(-.45, -.55, .75), e=(-.02, -.52, 0, 0), d=(0, .24, 0, 38), m=(-.62, -.22, 1.14), u=(-.42, .10, .90))),
    (1.70, dict(q=(-.01, -.14, -.18), t=(6, 0, -8), c=(-19, 18), l=(.60, -.36, 1.24), lf=(.72, -.55, .30), m=(-.64, -.16, 1.16))),
    (2.30, dict(q=(-.01, -.11, -.18), t=(12, 0, -10), c=(-10, 21), l=(.52, -.38, 1.12), lf=(.50, -.75, .10))),
    (2.85, dict(q=(0, -.03, -.16), h=(-17, 6, 0), t=(14, 0, -13), c=(2, 24), l=(.32, -.34, .96), lf=(.0, -.90, -.25), lp=(-.80, -.10, .20), d=(-.02, .22, 0, 24), m=(-.46, -.14, 1.06), u=(-.05, -.24, .95))),
    (3.4, VOLTA)],
    dedos=[(0, None), (.45, ('Gather', .90)), (.98, ('Pinch', .66)), (1.32, ('Gather', 1.45)), (1.48, ('Halt', .55)), (2.30, ('Halt', 1.60)), (2.85, ('Flinch', 1.70)), (3.4, None)])
# baixa a cabeça com a mão no peito, dobra os joelhos enquanto a luz o cobre, e se ergue de braços abertos (1,62)
FICHAS['mago'] = dict(dura=3.6, luta=(.36, 3.6, 1.35), treme=[(.9, 1.3, 1.45, 1.55, .004), (1.62, 1.70, 2.6, 3.0, .004)], abre=(1.45, 1.65, 3.0, 3.4, .8), chaves=[
    (0, INICIO),
    (.50, dict(q=(-.01, .05, -.10), h=(-4, 1, 0), t=(8, 0, 0), c=(18, 4), l=(.06, -.25, 1.24), lf=(-.92, .05, .38), lp=(-.10, 1, .10), m=(-.36, -.34, 1.12), u=(-.02, -.04, 1))),
    (1.02, dict(q=(-.01, .05, -.22), t=(17, 0, 0), c=(23, 0), l=(.05, -.29, 1.18), m=(-.32, -.38, 1.08))),
    (1.36, dict(q=(-.01, .05, -.34), h=(0, 3, 0), t=(27, 0, 0), c=(24, 0), l=(.06, -.36, 1.02), m=(-.32, -.42, 1.00))),
    (1.62, dict(q=(0, -.02, -.02), h=(0, -5, 0), t=(-10, 0, 0), c=(-18, 0), l=(.56, -.34, 1.56), lf=(.62, -.35, .70), lp=(-.30, -.55, .80), e=(.02, -.26, 0, 8), d=(-.02, .20, 0, 26), m=(-.56, -.30, 1.42), u=(-.22, -.05, 1))),
    (1.90, dict(q=(0, -.01, .0), t=(-13, 0, 0), c=(-23, 0), l=(.64, -.20, 1.66), lf=(.72, -.15, .68), lp=(-.25, -.40, .90), m=(-.62, -.22, 1.50), u=(-.28, .02, 1))),
    (2.70, dict(q=(0, .0, -.02), t=(-10, 0, 0), c=(-14, 0), l=(.62, -.22, 1.56), m=(-.60, -.22, 1.44))),
    (3.15, dict(q=(0, .02, -.10), h=(-14, 4, 0), t=(3, 0, -9), c=(-5, 22), l=(.38, -.30, 1.20), lf=(.20, -.85, .25), lp=(-.70, -.30, .30), d=(-.03, .22, 0, 18), m=(-.48, -.18, 1.16), u=(-.05, -.30, .95))),
    (3.6, VOLTA)],
    dedos=[(0, None), (.50, ('Press', .72)), (1.36, ('Gather', 1.35)), (1.62, ('Halt', .55)), (2.70, ('Halt', 1.60)), (3.15, ('Flinch', 1.70)), (3.6, None)])
# cada parte sai um pouco antes ou depois do tronco (segundos): o quadril puxa, o braço chega por último
ATRASO = {**dict.fromkeys('qhed', -.035), 't': 0., 'c': .02, **dict.fromkeys(('l', 'lf', 'lp'), .02), **dict.fromkeys('muP', .03)}


def _linhas(chaves):
    ks, k = [], dict(GUARDA)
    for t, m in chaves:
        k = {**k, **m}
        ks.append((t, {n: v for n, v in k.items() if isinstance(v, tuple)}))
    return ks


def _janela(t, a, b, c, d):
    return G.suave((t - a) / (b - a)) * (1 - G.suave((t - c) / (d - c)))


def pose(ficha, t):
    DURA = ficha['dura']
    if 'ks' not in ficha:
        ficha['ks'] = _linhas(ficha['chaves'])
    KS = ficha['ks']
    k = {}
    por = {}
    for n in KS[0][1]:
        por.setdefault(ATRASO.get(n, 0.), []).append(n)
    for a, nomes in por.items():
        r = G._catmull(KS, max(0, min(DURA, t - a)))
        k.update({n: r[n] for n in nomes})
    treme = sum(j[4] * _janela(t, *j[:4]) for j in ficha['treme'])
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
    ang = 2 * math.atan2(V((q.x, q.y, q.z)).dot(eixo), q.w)
    p.poe('LeftLowerArmTwist', G.Quaternion(eixo, ((ang + math.pi) % G.PI2 - math.pi) * .6))
    return p.fecha()


def grava(arm):
    desc = G._saia_descanso(arm)
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    arm.animation_data_create()
    bpy.context.scene.render.fps = G.QPS
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    aberta = lio_maos.fixa('Left', lio_maos.ABERTA)
    for nome, ficha in FICHAS.items():
        dura = ficha['dura']
        lio_maos.GESTOS[nome] = {'Left': [(t / dura, d) for t, d in ficha['dedos']]}
        fn = lio_maos.com_maos(nome, lambda f: pose(ficha, f * dura), dura, False)
        for acao, (de, ate, ritmo) in ((nome, (0., dura, 1.)), (nome + '_luta', ficha['luta'])):
            n = round((ate - de) / ritmo * G.QPS)
            poses = []
            for i in range(n + 1):
                t = min(ate, de + i / G.QPS * ritmo)
                p = fn(t / dura)
                abre = ficha['abre'][4] * _janela(t, *ficha['abre'][:4])
                p.r.update({o: p.r[o].slerp(aberta[o], abre) for o in aberta})
                poses.append(p)
            G.grava_acao(arm, acao, poses, G.pano(poses, False, V(), desc, 1 / G.QPS), n, base)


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
    sai = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes', 'conjuras_lio.glb'))
    os.makedirs(os.path.dirname(sai), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=sai, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
                              export_def_bones=False, export_optimize_animation_size=False)
    print('gravado', sai, os.path.getsize(sai) // 1024, 'KB')
