"""O Lio à mesa: corta, mexe, prova e come com a mão de gente, a colher presa entre o polegar e o indicador.

Grava só animações, no esqueleto do lio.glb (como conjuracoes/lio_conjuras.py). Aqui se diz onde a ponta da colher está e para onde ela aponta;
a mão sai daí, com o punho acompanhando o antebraço. Na boca, a ponta segue a boca, por mais que o tronco mexa.

Uso (python com bpy):  python mesa.py <lio.glb> [saida.glb]
Com FOTOS=/pasta, em vez de gravar, desenha uns instantes de cada gesto (FOTOS_DE="comer_colher:.05,.16").
"""
import math
import os
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(AQUI, '..'), os.path.join(AQUI, '..', 'conjuracoes')]
import bpy                                                   # noqa: E402
from mathutils import Matrix, Quaternion, Vector as V        # noqa: E402

import lio_animacao as G                                     # noqa: E402
import lio_historia as H                                     # noqa: E402
import lio_maos                                              # noqa: E402
from lio_animacao import A, Pose, rot, X, Y, ZZ              # noqa: E402

BOCA = V((0, -.160, 1.618)) - A['Head']                      # a boca, a partir do osso da cabeça
PEGA_FINA = ('Stylus', 1.9)
PINCA, FORQUILHA = (.1235, .037, .060), (.070, .050, .012)   # onde a colher passa na mão (dedos, polegar, palma): entre as pontas dos dedos e na dobra do polegar
PONTA, NA_PINCA = .215, .045                                 # na peça: o fundo da colher e onde os dedos pegam, ao longo do cabo


def _na_mao(v):
    return G.F0 * v[0] + G.U0 * v[1] + G.N0 * v[2]


EIXO = (_na_mao(PINCA) - _na_mao(FORQUILHA)).normalized()    # para onde a colher aponta, com a mão em descanso
LONGE = _na_mao(PINCA) + EIXO * (PONTA - NA_PINCA)           # do punho ao fundo da colher


def colher(p, ponta, s, polo):
    """A ponta da colher em `ponta`, apontando para `s`; a mão fica no lado do cone mais perto da linha do antebraço."""
    s = V(s).normalized()
    f0, n0 = G.F0, (EIXO - G.F0 * EIXO.dot(G.F0)).normalized()
    c = EIXO.dot(f0)
    f = V((.4, -.6, -.1))
    for _ in range(6):
        lado = (f - s * f.dot(s)).normalized()
        f = s * c + lado * math.sqrt(1 - c * c)
        g = G.gira(f0, n0, f, (s - f * s.dot(f)).normalized())
        pulso = ponta - g @ LONGE
        for o in ('RightUpperArm', 'RightLowerArm', 'RightHand'):
            p.r.pop(o, None)
        p.g.clear()
        p.p.clear()
        p.braco('Right', pulso, polo)
        p.fk('RightLowerArm')
        f = (pulso - p.p['RightLowerArm']).normalized()
    p.fixa('RightHand', g)
    return g


def antebraco(p, lado):
    """A torção do punho passa em parte para o antebraço."""
    p.fk(lado + 'Hand')
    eixo = (A[lado + 'Hand'] - A[lado + 'LowerArm']).normalized()
    q = p.r[lado + 'Hand']
    ang = 2 * math.atan2(V((q.x, q.y, q.z)).dot(eixo), q.w)
    p.poe(lado + 'LowerArmTwist', Quaternion(eixo, ((ang + math.pi) % G.PI2 - math.pi) * .6))


def corpo(k):
    p = Pose()
    p.quadril = V(k['q'])
    p.poe('Hips', rot(ZZ, k['h'][0]) @ rot(Y, k['h'][2]) @ rot(X, k['h'][1]))
    p.tronco(*k['t'])
    p.cabeca(*k['c'])
    for lado, n in (('Left', 'e'), ('Right', 'd')):
        x, y, z, a = k[n]
        p.perna(lado, V((x, y, max(0, z))), a, 10 if lado == 'Left' else 16)
    return p


def linha(*chaves):
    ks, k = [], {}
    for t, m in chaves:
        k = {**k, **m}
        ks.append((t, k))
    return ks


def pose(ks, f):
    k = G._catmull(ks, f)
    p = corpo(k)
    p.fk('Head')
    boca = p.p['Head'] + p.g['Head'] @ BOCA
    b = max(0., min(1., k['w']))
    ponta = V(k['b']).lerp(boca + V(k['o']), b)
    p.r.update(lio_maos.fixa('Right', PEGA_FINA))
    colher(p, ponta, k['s'], V(k['P']))
    antebraco(p, 'Right')
    H.mao(p, 'Left', V(k['l']), k['lf'], k['lp'], k['lc'])
    antebraco(p, 'Left')
    return p.fecha()


# ---- comer: sentado, a tigela (borda a 8,5 cm da mesa) a uns 47 cm à frente dele, 4 cm à direita
SENTADO = dict(q=(0, .02, -.425), h=(0, 2, 0), t=(14, 0, 0), c=(16, 0), e=(-.03, -.40, 0, 0), d=(.03, -.34, 0, 0), P=(-.75, .35, -.55),
               w=0, o=(0, -.004, 0), b=(-.05, -.455, .835), s=(.30, -.42, -.80),
               l=(.115, -.375, .815), lf=(-.35, -.93, .10), lp=(-.92, .30, -.10), lc=.30)
CHEIA = dict(b=(-.05, -.46, .905), s=(.62, -.45, -.12))
NA_BOCA = dict(w=1, s=(.62, .72, .06), t=(19, 0, 0), c=(4, 0))
COMER = linha(
    (0, SENTADO),
    (.045, dict(b=(-.035, -.50, .828), s=(.30, -.50, -.72))), (.085, CHEIA),
    (.125, dict(w=.55, s=(.72, .25, .02), t=(18, 0, 0), c=(8, 0))), (.155, NA_BOCA), (.185, dict(c=(1, 0))),
    (.215, dict(w=.45, s=(.70, .15, -.10), t=(14, 0, 0), c=(10, 0))), (.265, dict(w=0, b=(-.06, -.46, .90), s=(.40, -.50, -.45), c=(12, 0))),
    (.36, dict(b=(-.055, -.455, .85), s=(.32, -.45, -.72), c=(10, 26), t=(12, 0, 5))),
    (.43, dict(c=(12, 34), l=(.17, -.36, .88), lf=(-.05, -.98, .05), lp=(-.55, .1, -.80), lc=.12)),
    (.54, dict(l=(.38, -.42, .92), t=(16, -3, 12), c=(12, 30), lf=(.25, -.95, -.05), lp=(-.15, .0, -1), lc=.05)),
    (.61, dict(l=(.40, -.43, .912))), (.66, dict(l=(.385, -.41, .915), c=(14, 28), lc=.22)),
    (.77, dict(l=(.17, -.34, .87), t=(16, 0, 2), c=(20, 8), lf=(-.25, -.95, .0), lp=(-.75, .2, -.55))),
    (.86, dict(l=SENTADO['l'], lf=SENTADO['lf'], lp=SENTADO['lp'], lc=.30, c=(24, 0), t=(20, 0, 0))),
    (1, dict(b=SENTADO['b'], s=SENTADO['s'])))

# ---- mexer: ajoelhado diante do caldeirão, a boca dele a 62 cm do chão e 65 cm à frente
PANELA = dict(q=(0, .06, -.46), h=(0, 14, 0), t=(26, 0, 4), c=(12, 0), e=(-.02, -.26, 0, 0), d=(.02, .22, 0, 56), P=(-.75, .35, -.45),
              w=0, o=(0, -.004, 0), b=(-.03, -.65, .63), s=(.12, -.46, -.84),
              l=(.16, -.30, .585), lf=(-.10, -.92, -.35), lp=(-.10, .30, -.95), lc=.20)
_voltas = [(.024 * i, dict(PANELA if i == 0 else {}, b=(-.03 + .055 * math.sin(i / 8 * G.PI2), -.65 + .050 * math.cos(i / 8 * G.PI2), .63),
                           s=(.12 + .08 * math.sin(i / 8 * G.PI2), -.46 + .08 * math.cos(i / 8 * G.PI2), -.84))) for i in range(19)]
MEXER = linha(*_voltas,
    (.50, dict(b=(-.02, -.62, .80), s=(.55, -.50, -.15), c=(8, 0))),
    (.565, dict(w=.62, s=(.70, .35, .02), t=(24, 0, 2), c=(2, -2))),                                    # sopra
    (.60, dict(w=.70)), (.64, dict(w=1, s=(.62, .72, .06), c=(-2, -2))), (.68, dict(c=(-6, -2))),        # prova
    (.72, dict(w=.40, s=(.70, .30, .0), t=(16, 0, 2), c=(-12, 10))),                                     # e não gosta
    (.755, dict(c=(-6, -14), t=(18, 2, -2))), (.79, dict(c=(0, 9))), (.825, dict(w=.25, c=(6, -3), s=(.60, -.20, -.10))),
    (.92, dict(w=0, b=(-.03, -.62, .74), s=(.25, -.50, -.60), t=(24, 0, 3), c=(14, 0))),
    (1, dict(b=(-.03, -.62, .63), s=(.12, -.44, -.84), t=(26, 0, 4))))

def cortar(f):
    """A faca é a do gesto antigo (lio_animacao.CORTAR); muda a esquerda, que agora segura a raiz de cima, com os dedos juntos e dobrados."""
    p = lio_maos.com_maos('cortar', G.CORTAR, 3.6, False)(f)
    for o in list(p.r):
        if o.startswith('Left') and any(n in o for n in ('Arm', 'Hand', 'Index', 'Middle', 'Ring', 'Little', 'Thumb')):
            del p.r[o]
    p.g.clear()
    p.p.clear()
    H.mao(p, 'Left', V((.115 - .018 * f, -.405, .868)), (-.62, -.70, -.34), (-.10, .35, -.93), .42)
    antebraco(p, 'Left')
    return p.fecha()


GESTOS = {'comer_colher': (COMER, 13.0), 'mexer_colher': (MEXER, 9.0), 'cortar_raiz': (cortar, 3.6)}


def fotos(pasta, modelo):
    """Uns instantes de perto, com o corpo, a colher e a tigela no lugar, para conferir a mão."""
    import bpy
    cena = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(AQUI, '..', '..', 'assets', 'environments', 'comida', 'comida.glb'))
    col, tig = bpy.data.objects['colher'], bpy.data.objects['tigela']
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and (o.name in ('caldeirao', 'raizes', 'tabua', 'tigela_cheia', 'faca', 'Icosphere')):
            bpy.data.objects.remove(o)
    arm = bpy.data.objects['Esqueleto']
    luz = bpy.data.objects.new('L', bpy.data.lights.new('L', 'SUN'))
    luz.data.energy, luz.rotation_euler = 3, (math.radians(50), 0, math.radians(-30))
    cena.collection.objects.link(luz)
    cena.world = bpy.data.worlds.new('M')
    cena.world.color = (.5, .5, .5)
    cena.render.engine, cena.cycles.samples, cena.cycles.max_bounces = 'CYCLES', 6, 2
    cena.cycles.use_denoising = False
    cena.render.resolution_x, cena.render.resolution_y = 560, 420
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C'))
    cam.data.lens = 46
    cena.collection.objects.link(cam)
    cena.camera = cam
    tig.matrix_world = Matrix.Translation((-.04, -.47, .772 if 'comer' in os.environ.get('FOTOS_DE', 'comer') else -9))
    for item in os.environ.get('FOTOS_DE', 'comer_colher:0,.085,.155,.54').split(';'):
        nome, ts = item.split(':')
        ks, dura = GESTOS[nome]
        for t in ts.split(','):
            p = ks(float(t)) if callable(ks) else pose(ks, float(t))
            for pb in arm.pose.bones:
                pb.rotation_mode = 'QUATERNION'
                b0 = pb.bone.matrix_local.to_quaternion()
                pb.rotation_quaternion = b0.inverted() @ p.r.get(pb.name, Quaternion()) @ b0
            arm.pose.bones['Hips'].location = arm.data.bones['Hips'].matrix_local.to_quaternion().inverted() @ p.quadril
            caj = arm.data.bones['Cajado'].matrix_local
            giro = p.g['RightHand']
            m = Matrix.Translation(p.p['RightHand']) @ giro.to_matrix().to_4x4() @ Matrix.Translation(-A['RightHand']) @ caj
            col.matrix_world = m @ PRESA @ Matrix.Rotation(-math.pi / 2, 4, 'X')
            for i, (de, para) in enumerate((((-.75, -.95, 1.25), (-.02, -.33, 1.05)), ((.35, -1.05, 1.15), (-.03, -.33, 1.02)))):
                cam.location = de
                cam.rotation_euler = (V(para) - V(de)).to_track_quat('-Z', 'Y').to_euler()
                cena.render.filepath = os.path.join(pasta, '%s_%s_%d.png' % (nome, t, i))
                bpy.ops.render.render(write_still=True)


def presa():
    """Onde a colher fica no osso do cajado (eixos do Godot, que são os da peça): cabo na pinça, concavidade para cima quando está na boca."""
    ks = GESTOS['comer_colher'][0]
    p = pose(ks, .16)
    g = p.g['RightHand']
    cima = g.inverted() @ V((0, 0, 1))
    y = EIXO
    z = (cima - y * cima.dot(y)).normalized() * LADO_DA_CONCHA
    x = y.cross(z)
    r = Matrix((x, y, z)).transposed()
    o = A['RightHand'] + _na_mao(PINCA) - r @ V((0, NA_PINCA, 0))
    m = r.to_4x4()
    m.translation = o
    return bpy.data.objects['Esqueleto'].data.bones['Cajado'].matrix_local.inverted() @ m


LADO_DA_CONCHA = 1

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.abspath(sys.argv[1]), bone_heuristic='BLENDER')
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    arm.name = 'Esqueleto'
    arm.animation_data_clear()
    PRESA = presa()
    q = PRESA.to_quaternion()
    print('colher no osso do cajado: Transform3D(Basis(Quaternion(%.4f, %.4f, %.4f, %.4f)), Vector3(%.4f, %.4f, %.4f))' % (q.x, q.y, q.z, q.w, *PRESA.translation))
    if os.environ.get('FOTOS'):
        fotos(os.environ['FOTOS'], arm)
        sys.exit()
    import lio_conjuras
    lio_conjuras.so_esqueleto(arm)
    desc = G._saia_descanso(arm)
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    arm.animation_data_create()
    bpy.context.scene.render.fps = G.QPS
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for nome, (ks, dura) in GESTOS.items():
        n = round(dura * G.QPS)
        poses = [ks(i / n) if callable(ks) else pose(ks, i / n) for i in range(n + 1)]
        G.grava_acao(arm, nome, poses, G.pano(poses, False, V(), desc, 1 / G.QPS), n, base)
    sai = os.path.abspath(sys.argv[2] if len(sys.argv) > 2 else os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes', 'mesa_lio.glb'))
    bpy.ops.export_scene.gltf(filepath=sai, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
                              export_def_bones=False, export_optimize_animation_size=False)
    print('gravado', sai, os.path.getsize(sai) // 1024, 'KB')
