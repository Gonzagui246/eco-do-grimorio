"""Caminhante Sombrio: a primeira criatura do jogo (contexto/referencias/lio_criaturas_22-12.jpg).

Uso:   blender --background --python caminhante.py -- [--tipo caminhante|bruto|forjador] [--foto pasta]
Saída: ../assets/characters/criaturas/<tipo>.glb

O caminhante leva uma segunda malha, "Placas": a casca de pedra que só os encouraçados mostram e que as mãos quebram.
O bruto e o forjador saem do mesmo corpo com outras medidas; as animações se ajustam sozinhas.

O corpo seco vem do prepara_base.py (base_caminhante.npz); cada osso é esticado e afinado, a pele vira
fibra e costela, e a cabeça, os chifres, as garras e os espinhos são modelados aqui. Não há textura no
arquivo: o shader criatura.gdshader usa a posição de descanso (UV e UV2) e a cor dos vértices, que guarda
R = oclusão, G = onde a corrupção racha a pele, B = brilho da boca, A = altura da fibra.
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
os.environ['LIO_CORPO'] = 'caminhante'
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'criaturas')

import lio_modelo as L  # noqa: E402

rampa, ruido, OSSOS = L.rampa, L.ruido, L.OSSOS
rnd = random.Random(11)
TIPO = sys.argv[sys.argv.index('--tipo') + 1] if '--tipo' in sys.argv else 'caminhante'

# comprimento e grossura de cada osso em relação a uma pessoa
MEDIDA = {'Hips': (1., .80), 'Spine': (1.25, .56), 'Chest': (1.2, .70), 'UpperChest': (1.02, 1.14), 'Neck': (1.02, .78), 'Head': (1.1, 1.), 'Jaw': (1.1, 1.),
          'Shoulder': (1.22, 1.08), 'UpperArm': (1.10, 1.06), 'LowerArm': (1.32, 1.20), 'Hand': (1.38, 1.30), 'UpperLeg': (1.02, .98), 'LowerLeg': (1.06, 1.04), 'Foot': (1.22, 1.20), 'Toes': (1.7, 1.15)}
FALANGES = ('Thumb', 'Index', 'Middle', 'Ring', 'Little')
if TIPO == 'bruto':
    MEDIDA = {'Hips': (1.05, 1.30), 'Spine': (1.10, 1.34), 'Chest': (1.15, 1.42), 'UpperChest': (1.12, 1.78), 'Neck': (.70, 1.75), 'Head': (1.1, 1.2), 'Jaw': (1.1, 1.2),
              'Shoulder': (1.62, 1.62), 'UpperArm': (1.22, 1.85), 'LowerArm': (1.42, 2.15), 'Hand': (1.45, 2.05), 'UpperLeg': (.92, 1.50), 'LowerLeg': (.90, 1.62), 'Foot': (1.25, 1.75), 'Toes': (1.5, 1.6)}
elif TIPO == 'forjador':
    MEDIDA = {'Hips': (1.05, 1.16), 'Spine': (1.08, 1.12), 'Chest': (1.12, 1.18), 'UpperChest': (1.10, 1.42), 'Neck': (.86, 1.3), 'Head': (1.05, 1.1), 'Jaw': (1.05, 1.1),
              'Shoulder': (1.36, 1.34), 'UpperArm': (1.14, 1.42), 'LowerArm': (1.20, 1.52), 'Hand': (1.20, 1.45), 'UpperLeg': (1.04, 1.24), 'LowerLeg': (1.04, 1.28), 'Foot': (1.15, 1.35), 'Toes': (1.1, 1.2)}
GROSSO = {'caminhante': (1.80, 1.12), 'bruto': (1.62, 1.95), 'forjador': (1.15, 1.45)}[TIPO]
ESC_CAB = {'caminhante': 1., 'bruto': 1.45, 'forjador': 1.18}[TIPO]
SECO = {'caminhante': 1., 'bruto': .12, 'forjador': .0}[TIPO]          # costelas e barriga funda


def medida(o):
    n = o.replace('Left', '').replace('Right', '').replace('Twist', '')
    if any(d in n for d in FALANGES):
        return GROSSO
    return MEDIDA.get(n, (1., 1.))


def estica():
    """Troca o corpo-base do lio_modelo pelo da criatura, osso por osso, com os mesmos pesos."""
    S, na = {}, {}
    for o in OSSOS:
        c, r = medida(o)
        d = np.array((L.B[o] - L.A[o]).normalized())
        S[o] = np.eye(3) * r + np.outer(d, d) * (c - r)
        pai = L.PAI[o]
        a = np.array(L.A[o])
        na[o] = na[pai] + S[pai] @ (a - np.array(L.A[pai])) if pai else a
    novo = sum(L.PESOS[:, i:i + 1] * (na[o] + (L.VB - np.array(L.A[o])) @ S[o]) for i, o in enumerate(OSSOS))
    corpo = np.unique(L.Z['quads'][L.Z['grupo'] == 0])
    sobe = np.array((0, 0, -novo[corpo, 2].min()))
    nb = {o: V(na[o] + S[o] @ np.array(L.B[o] - L.A[o]) + sobe) for o in OSSOS}
    L.VB = novo + sobe
    for o in OSSOS:
        L.A[o] = V(na[o] + sobe)
        L.B[o] = nb[o]


estica()
L.MAOS_DE_GENTE = False                                      # garras: a mão dele não é a do Lio
import lio_animacao as G  # noqa: E402  (lê as medidas novas)

A, B = L.A, L.B
rot, ZZ, X, Y = G.rot, G.ZZ, G.X, G.Y
CAB = A['Head']
EIXO = np.array([(B[o] - A[o]).normalized() for o in OSSOS])
CLASSE = [o.replace('Left', '').replace('Right', '').replace('Twist', '') for o in OSSOS]


def indice(*nomes):
    return [i for i, c in enumerate(CLASSE) if any(c.startswith(n) for n in nomes)]


I_TRONCO = indice('Hips', 'Spine', 'Chest', 'UpperChest', 'Shoulder')
I_MAO = indice('Hand', *FALANGES)
I_PE = indice('Foot', 'Toes')
I_CAB = indice('Head', 'Jaw', 'Eye')
I_ANTE, I_BRACO = indice('LowerArm'), indice('UpperArm', 'Shoulder')
I_COXA, I_CANELA = indice('UpperLeg'), indice('LowerLeg')


def pesos(o):
    w = np.zeros((len(o.data.vertices), len(OSSOS)))
    nomes = [OSSOS.index(g.name) for g in o.vertex_groups]
    for v in o.data.vertices:
        for g in v.groups:
            w[v.index, nomes[g.group]] = g.weight
    return w / np.maximum(w.sum(1, keepdims=True), 1e-6)


# ---------------------------------------------------------------- corpo
def fibra(p, d):
    """Tendões que correm ao longo do osso: 1 na crista, 0 no sulco."""
    p, ao = V(p), V(d)
    lado = p - ao * p.dot(ao)
    desvia = L.noise.noise_vector(p * 7) * .012
    q = lado * 34 + ao * p.dot(ao) * 4.5 + desvia * 34
    a = 1 - min(1, abs(L.noise.noise(q)) * 2.6)
    b = 1 - min(1, abs(L.noise.noise(q * 2.3 + V((5, 1, 3)))) * 2.4)
    return .72 * a + .28 * b


def corpo(mat):
    o = L.da_base('Corpo', 'body', mat, lambda c, w: w[I_CAB].sum() < .75 and c[2] < CAB.z + .06)
    L.suaviza(o, 6, .5, lambda p: 1. if p[2] > A['LeftFoot'].z + .1 and abs(p[0]) < A['LeftHand'].x - .02 else .15)
    L.mod(o, 'SUBSURF', levels=1, render_levels=1)
    L.aplica(o)
    c, n, w = L.coords(o), L.normais(o), pesos(o)
    dirs = w @ EIXO
    dirs /= np.maximum(np.linalg.norm(dirs, axis=1, keepdims=True), 1e-6)
    tronco, mao, pe = w[:, I_TRONCO].sum(1), w[:, I_MAO].sum(1), w[:, I_PE].sum(1)
    zc, zp, zq = A['Chest'].z, A['Neck'].z, A['Hips'].z
    alt = np.zeros(len(c))
    novo = c.copy()
    for i, p in enumerate(c):
        f = fibra(p, dirs[i])
        amp = .030 * (1 - .75 * mao[i]) * (1 - .55 * pe[i]) * (1 - .45 * tronco[i])
        x = (f - .66) * amp
        # costelas: arcos que descem do esterno para os lados, com a pele chupada entre elas
        z, frente = p[2], -n[i][1]
        caixa = SECO * tronco[i] * rampa(z, zc - .05, zc + .04) * (1 - rampa(z, zp - .20, zp - .10)) * rampa(frente, -.75, -.1)
        if caixa > .01:
            fase = (z - zc + .55 * abs(p[0]) - .9 * p[0] * p[0]) / .047
            crista = abs(math.sin(math.pi * fase)) ** .7
            esterno = 1 - rampa(abs(p[0]), .010, .030)
            crista = max(crista, esterno * .9)
            x += caixa * (crista * .019 - .017)
            f = f * (1 - caixa) + caixa * crista
        # barriga funda e bacia saltada
        oco = SECO * tronco[i] * math.exp(-((z - (zq + .14)) / .075) ** 2) * rampa(frente, -.2, .8)
        x -= .030 * oco
        novo[i] = p + n[i] * x
        alt[i] = f
    L.grava(o, novo)
    L.suaviza(o, 1, .25)
    return o, alt


# ---------------------------------------------------------------- cabeça
def elipse(c, r, frente=0., lado=0.):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=1)
    o = bpy.context.object
    m = Matrix.Translation(CAB + V(c)) @ rot(ZZ, lado).to_matrix().to_4x4() @ rot(X, frente).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1))
    o.data.transform(m)
    return o


def junta_lisa(pecas, nome, mat, voxel, alisa):
    o = L.une(pecas, nome)
    o.data.materials.clear()
    o.data.materials.append(mat)
    m = o.modifiers.new('r', 'REMESH')
    m.mode, m.voxel_size = 'VOXEL', voxel
    L.aplica(o)
    L.suaviza(o, alisa)
    o.data.shade_smooth()
    return o


def cranio(mat):
    """Elmo de osso sem olhos: testa lisa, focinho em bico e bochechas em lâmina."""
    ps = [elipse((0, .000, .085), (.076, .112, .080)), elipse((0, -.088, .062), (.054, .092, .044), 22), elipse((0, -.150, .024), (.024, .045, .024), 38),
          elipse((0, .055, .03), (.056, .065, .065))]
    for s in (1, -1):
        ps += [elipse((.046 * s, -.082, .083), (.018, .072, .015), 20, 10 * s), elipse((.060 * s, -.030, .035), (.020, .072, .034), 14, 8 * s), elipse((.063 * s, .012, .010), (.017, .030, .045), 0)]
    o = junta_lisa(ps, 'Cranio', mat, .0038, 7)
    c, n = L.coords(o), L.normais(o)
    for i, p in enumerate(c):
        q = V(p) - CAB
        sulco = 1 - min(1, abs(L.noise.noise(V((q.x * 30, q.y * 9, q.z * 26)) + V((3, 0, 0)))) * 3.2)
        orbita = math.exp(-((abs(q.x) - .044) / .014) ** 2 - ((q.y + .098) / .034) ** 2 - ((q.z - .056) / .012) ** 2)
        c[i] = p + n[i] * ((sulco - .5) * .0045 * rampa(-q.z, -.12, .0) - .012 * orbita + .0015 * L.noise.noise(V(p) * 60))
    L.grava(o, c)
    L.pesa(o, [{'Head': 1.}] * len(c))
    return o


CHARN = V((0, .010, .010))                         # onde a mandíbula dobra


def mandibula(mat):
    ps = []
    for s in (1, -1):
        pts = [CAB + V(p) for p in ((.058 * s, .020, .020), (.058 * s, -.010, -.026), (.049 * s, -.062, -.050), (.030 * s, -.118, -.067), (.006 * s, -.152, -.078))]
        ps.append(L.tubo('m', pts, [.015, .019, .019, .017, .013], mat, 14, False, lambda i, a: 1 + .25 * abs(math.cos(a))))
    ps.append(elipse((0, -.090, -.066), (.036, .066, .011), 14))
    ps.append(L.tubo('q', [CAB + V(p) for p in ((0, -.140, -.066), (0, -.158, -.092), (0, -.160, -.124), (0, -.152, -.150))], [.020, .017, .010, .002], mat, 12))
    o = junta_lisa(ps, 'Mandibula', mat, .0036, 4)
    c, n = L.coords(o), L.normais(o)
    for i, p in enumerate(c):
        c[i] = p + n[i] * (.003 * L.noise.noise(V(p) * 48) + .002 * L.noise.noise(V(p) * 110))
    L.grava(o, c)
    L.pesa(o, [{'Jaw': 1.}] * len(c))
    return o


def dentes(mat):
    """Lascas desiguais nas duas arcadas, que se cruzam quando a boca fecha."""
    ps = []
    for osso, z0, vira, n in (('Head', .024, -1, 15), ('Jaw', -.040, 1, 13)):
        for k in range(n):
            t = (k + .5) / n * 2 - 1
            a = t * 1.25
            p = CAB + V((math.sin(a) * .047, -.045 - math.cos(a) * (.098 if osso == 'Head' else .085), z0 - .020 * math.cos(a) * (1 if osso == 'Head' else .9)))
            comp = rnd.uniform(.020, .040) * (1.15 - .3 * abs(t))
            d = V((math.sin(a) * .22 + rnd.uniform(-.15, .15), -.18, vira)).normalized()
            r = rnd.uniform(.0050, .0075)
            o = L.tubo('d', [p - d * .010, p + d * comp * .35, p + d * comp * .75 + V((0, .004, 0)), p + d * comp + V((0, .008, 0))], [r, r * .85, r * .42, .0004], mat, 6)
            L.pesa(o, [{osso: 1.}] * len(o.data.vertices))
            ps.append(o)
    return ps


def brasa(mat):
    """O fogo roxo por trás dos dentes."""
    o = elipse((0, -.050, -.012), (.041, .080, .030), 14)
    o.name = 'Brasa'
    o.data.materials.append(mat)
    L.pesa(o, [{'Head': .5, 'Jaw': .5}] * len(o.data.vertices))
    return o


def chifres(mat):
    out = []
    for s in (1, -1):
        torto = .012 * s
        # o bruto leva dois arcos pesados que descem ao lado da cara e apontam para a frente
        pts = [(.040, .000, .112), (.100, .030, .140), (.165, .050, .130), (.215, .030, .080), (.225, -.030, .026), (.196, -.105, .000), (.150, -.170, .014 + torto), (.108, -.215, .052 + torto * 2)] if TIPO == 'bruto' else [(.040, -.010, .118), (.082, .012, .158), (.126, .030, .190), (.163, .034, .236), (.178, .020, .292), (.168, -.004, .344), (.148, -.024, .390 + torto), (.136, -.030, .432 + torto * 2)]
        fino = np.linspace(0, len(pts) - 1, 60)
        cam = []
        for t in fino:
            i = min(int(t), len(pts) - 2)
            k = t - i
            a, b, c, d = (V(pts[max(0, i - 1)]), V(pts[i]), V(pts[i + 1]), V(pts[min(len(pts) - 1, i + 2)]))
            q = .5 * (2 * b + (c - a) * k + (2 * a - 5 * b + 4 * c - d) * k * k + (3 * b - a - 3 * c + d) * k ** 3)
            cam.append(CAB + V((q.x * s, q.y, q.z)))
        raio = [(.045 if TIPO == 'bruto' else .039) * (1 - i / 59) ** .75 + .0008 for i in range(60)]
        o = L.tubo('Chifre', cam, raio, mat, 20, False, lambda i, a, s=s: (1 + .10 * abs(math.sin(i * .62 + .3 * math.sin(a))) + .09 * abs(math.sin(a * 3 + i * .10))) * (.9 + .2 * abs(math.cos(a))))
        L.pesa(o, [{'Head': 1.}] * len(o.data.vertices))
        out.append(o)
        for i, comp in ((8, .030), (15, .036), (22, .026), (29, .020)):   # farpas do lado de fora
            d = (V((.8 * s, .55, .35)) + V((rnd.uniform(-.2, .2), 0, rnd.uniform(-.2, .2)))).normalized()
            out.append(ponta(cam[i], d, comp, raio[i] * .5, {'Head': 1.}, mat, .3))
    return out


# ---------------------------------------------------------------- garras e espinhos
def ponta(p, d, comp, r, w, mat, curva=.25, cai=V((0, 0, 1)), n=8, torto=0.):
    """Cone curvo que nasce um pouco enterrado em p e aponta para d."""
    d = V(d).normalized()
    lado = (V(cai) - d * V(cai).dot(d))
    lado = lado.normalized() if lado.length > .01 else d.orthogonal()
    pts, rs = [], []
    ld, desvio = d.cross(lado), rnd.uniform(-1, 1) * torto
    for k in range(8):
        t = k / 7
        pts.append(V(p) + d * (comp * t - r * .8 * (1 - t)) + (lado * curva * t * t + ld * desvio * math.sin(t * 4.5)) * comp)
        rs.append(r * (1 - t) ** .8 + .0004)
    o = L.tubo('Ponta', pts, rs, mat, n, False, lambda i, a: 1 + .22 * abs(math.sin(a * 2 + 1)))
    L.pesa(o, [w] * len(o.data.vertices))
    return o


def garras(mat):
    out = []
    for lado in ('Left', 'Right'):
        palma = (A[lado + 'MiddleProximal'] - A[lado + 'Hand']).normalized()
        baixo = (V((0, 0, -1)) - palma * -palma.z).normalized()
        for d in FALANGES:
            o = lado + d + 'Distal'
            e = (B[o] - A[o]).normalized()
            out.append(ponta(B[o] - e * .012, e + baixo * .10, .068 if d != 'Thumb' else .055, .0088, {o: 1.}, mat, .30, baixo - V((0, -.2, 0)), 9))
        for k in range(5):
            x = (k - 2) * .017 * (1 if lado == 'Left' else -1)
            p = B[lado + 'Toes'] + V((x, .012 + .010 * abs(k - 1.5), .012))
            out.append(ponta(p, (x * 4, -1, -.05), .046 - .004 * k, .0085, {lado + 'Toes': 1.}, mat, .22, V((0, 0, -1)), 8))
    return out


def espinhos(alvo, mat):
    """Farpas de osso: crista das costas, ombros, cotovelos, antebraços, bacia e joelhos."""
    arv = L.arvore(alvo)
    w = pesos(alvo)
    kd = L.BVHTree.FromPolygons([v.co for v in alvo.data.vertices], [p.vertices for p in alvo.data.polygons])
    out = []

    def crava(centro, fora, aponta, comp, r, curva=.45):
        f = V(fora).normalized()
        h, *_ = arv.ray_cast(V(centro) + f * .5, -f)
        if not h:
            return
        if TIPO != 'caminhante':
            comp, r = comp * 1.75, r * 1.7
        _, _, i, _ = kd.find_nearest(h)
        ww = w[alvo.data.polygons[i].vertices[0]]
        out.append(ponta(h, aponta, comp, r, {OSSOS[k]: float(ww[k]) for k in np.nonzero(ww > .03)[0]}, mat, curva, torto=.12))
    for k in range(9):                               # espinhaço
        t = k / 8
        c = V((rnd.uniform(-.008, .008), 0, A['Spine'].z + .04 + (A['Neck'].z - .02 - A['Spine'].z) * t))
        crava(c, (0, 1, 0), (rnd.uniform(-.15, .15), 1, .35), .045 + .055 * math.sin(math.pi * (.25 + .7 * t)), .013)
    for s, lado in ((1, 'Left'), (-1, 'Right')):
        sh, co, pu = A[lado + 'UpperArm'], A[lado + 'LowerArm'], A[lado + 'Hand']
        for t, comp in ((.15, .060), (.45, .085), (.75, .070)):
            c = A[lado + 'Shoulder'].lerp(sh, t)
            crava(c, (0, .35, 1), (s * (.2 + t * .5), .55, .75), comp * rnd.uniform(.85, 1.15), .014)
        crava(sh, (s * .4, .5, 1), (s * .7, .6, .5), .075, .016)
        for _ in range(16):                          # farpas miúdas, como fumaça endurecida
            c = A[lado + 'Shoulder'].lerp(sh, rnd.uniform(-.1, 1.15)) + V((0, 0, rnd.uniform(-.12, .0)))
            crava(c, (s * rnd.uniform(-.2, .5), 1, rnd.uniform(.1, 1)), (s * rnd.uniform(0, .6), 1, rnd.uniform(.2, 1.1)), rnd.uniform(.022, .050), rnd.uniform(.005, .008), .6)
        for _ in range(7):
            t = rnd.uniform(.05, .8)
            crava(co.lerp(pu, t), (s * rnd.uniform(.2, 1), rnd.uniform(.2, 1), rnd.uniform(0, .5)), (co - pu).normalized() * .9 + V((s * .3, .5, .3)), rnd.uniform(.018, .040), rnd.uniform(.005, .008), .5)
        for t, comp in ((.02, .110), (.18, .060), (.38, .045)):
            c = co.lerp(pu, t)
            e = (co - pu).normalized()
            crava(c, V((s * .35, .9, .35)), e * .75 + V((s * .2, .6, .35)), comp, .014 if comp < .1 else .018, .12)
        crava(sh.lerp(co, .55), (s * .5, .6, .4), V((s * .5, .5, .8)), .040, .010)
        q = A['Hips'] + V((.095 * s, 0, .060))
        crava(q, (s, -.35, .1), (s * .55, -.25, .85), .090, .021, .15)
        crava(q + V((0, .03, .0)), (s, .3, .1), (s * .75, .2, .65), .060, .017, .15)
        crava(q + V((0, 0, -.05)), (s, -.1, 0), (s * .9, -.1, .3), .045, .015, .15)
        j = A[lado + 'LowerLeg']
        crava(j + V((0, 0, .02)), (0, -1, 0), (s * .1, -.8, .7), .034, .016)
        crava(j.lerp(A[lado + 'Foot'], .35), (s * .4, 1, 0), (s * .2, .9, .6), .042, .012)
        crava(A[lado + 'Foot'] + V((0, 0, .02)), (0, 1, 0), (0, 1, .45), .050, .013)
    return out


# ---------------------------------------------------------------- casca
def lasca(centro, fora, ao_longo, larg, comp, grossa, w, mat, levanta=.25):
    """Placa de pedra irregular, deitada na pele como telha: a beira de baixo se afasta do corpo."""
    n = V(fora).normalized()
    d = (V(ao_longo) - n * V(ao_longo).dot(n)).normalized()
    lado = d.cross(n)
    n2 = (n + d * levanta).normalized()
    d2 = (d - n2 * d.dot(n2)).normalized()
    pts = []
    for k in range(15):
        a = k / 15 * math.tau + rnd.uniform(-.16, .16)
        r = rnd.uniform(.80, 1.08)
        q = V((math.copysign(abs(math.cos(a)) ** .75, math.cos(a)) * r, math.copysign(abs(math.sin(a)) ** .75, math.sin(a)) * r))
        pts.append((q.x, q.y, -.55))
        pts.append((q.x * rnd.uniform(.62, .84), q.y * rnd.uniform(.62, .86), rnd.uniform(.30, .75)))
    pts += [(rnd.uniform(-.35, .35), rnd.uniform(-.4, .4), rnd.uniform(.75, 1.05)) for _ in range(3)]
    import bmesh
    bm = bmesh.new()
    for x, y, z in pts:
        bm.verts.new(V(centro) + lado * (x * larg) + d2 * (y * comp) + n2 * (z * grossa + grossa * .35))
    r = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in r['geom_interior'] if isinstance(g, bmesh.types.BMVert)], context='VERTS')
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(larg, comp) * .055, segments=1, affect='EDGES')
    me = bpy.data.meshes.new('Lasca')
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('Lasca', me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    L.pesa(o, [w] * len(me.vertices))
    return o


def placas(alvo, mat):
    """A casca inteira: ombros, braços, peito, costas, coxas, canelas e testa."""
    arv = L.arvore(alvo)
    w = pesos(alvo)
    kd = L.BVHTree.FromPolygons([v.co for v in alvo.data.vertices], [p.vertices for p in alvo.data.polygons])
    K = {'caminhante': 1., 'bruto': 1.55, 'forjador': 1.3}[TIPO]
    out = []

    def poe(centro, fora, ao_longo, larg, comp, grossa=.026, levanta=.25):
        f = V(fora).normalized()
        h, nn, *_ = arv.ray_cast(V(centro) + f * .6, -f)
        if not h:
            return
        _, _, i, _ = kd.find_nearest(h)
        ww = w[alvo.data.polygons[i].vertices[0]]
        forte = int(np.argmax(ww))
        out.append(lasca(h, (nn + f).normalized(), ao_longo, larg * K * rnd.uniform(.88, 1.14), comp * K * rnd.uniform(.88, 1.14), grossa * K, {OSSOS[forte]: 1.}, mat, levanta))
    for s, lado in ((1, 'Left'), (-1, 'Right')):
        cl, sh, co, pu = A[lado + 'Shoulder'], A[lado + 'UpperArm'], A[lado + 'LowerArm'], A[lado + 'Hand']
        baixo = co - sh
        for k in range(3):                              # ombreira em três telhas
            poe(sh.lerp(co, .02 + .16 * k), (s, -.05, .75 - .40 * k), baixo, .070 - .006 * k, .078, .034, .42)
        poe(cl.lerp(sh, .55), (0, -.1, 1), V((s, 0, -.2)), .058, .072, .028, .3)
        for k in range(2):
            poe(sh.lerp(co, .58 + .24 * k), (s, .35 - .5 * k, .1), baixo, .046, .064, .024)
        ante = pu - co
        for k in range(4):                              # antebraço: quatro anéis de duas lascas
            for v in (-1, 1):
                poe(co.lerp(pu, .10 + .22 * k), (s * .9, .5 * v, .25), ante, .040 + .006 * (k % 2), .058, .024, .30)
        q, j, t = A[lado + 'UpperLeg'], A[lado + 'LowerLeg'], A[lado + 'Foot']
        for k in range(3):
            poe(q.lerp(j, .20 + .24 * k), (s * (.55 - .2 * k), -1, 0), j - q, .060, .078, .028)
            poe(q.lerp(j, .24 + .24 * k), (s, .15, 0), j - q, .054, .074, .026)
        poe(j + V((0, 0, .03)), (0, -1, .1), t - j, .046, .056, .034, .1)
        for k in range(3):
            poe(j.lerp(t, .16 + .26 * k), (s * .25, -1, 0), t - j, .044, .066, .026)
        for k in range(3):                              # peito em leque e flancos
            z = A['Chest'].z + (A['Neck'].z - A['Chest'].z) * (.28 + .26 * k)
            poe((s * (.052 + .016 * k), 0, z), (s * .18, -1, .05), V((s * .35, 0, -1)), .066, .072, .030, .22)
            poe((s * .10, 0, z - .05), (s, -.35, 0), V((0, 0, -1)), .056, .072, .026)
            poe((s * .060, 0, z - .02), (s * .3, 1, .1), V((s * .2, 0, -1)), .070, .080, .032, .3)
        poe((s * .075, 0, A['Hips'].z + .02), (s, -.5, .1), V((0, 0, -1)), .062, .080, .028, .35)
    for k in range(2):
        poe((0, 0, A['Spine'].z + .05 + .10 * k), (0, -1, 0), V((0, 0, -1)), .060, .062, .024)
        poe((0, 0, A['Spine'].z + .06 + .11 * k), (0, 1, 0), V((0, 0, -1)), .068, .070, .028)
    return out


def escala_cabeca(objs):
    if ESC_CAB != 1.:
        m = Matrix.Translation(CAB) @ Matrix.Scale(ESC_CAB, 4) @ Matrix.Translation(-CAB)
        for o in objs:
            o.data.transform(m)
    return objs


# ---------------------------------------------------------------- dados que o shader lê
def marca(o, alt, boca=0.):
    """Oclusão por raios e máscara da corrupção na cor dos vértices; descanso nas UVs."""
    me = o.data
    c, n, w = L.coords(o), L.normais(o), pesos(o)
    esp = [G.gira(X, ZZ, X, ZZ)]
    dirs = []
    for k in range(26):                              # espiral de Fibonacci na meia esfera, peso cosseno
        r, a = math.sqrt((k + .5) / 26), k * 2.399963
        dirs.append((r * math.cos(a), r * math.sin(a), math.sqrt(1 - r * r)))
    cor = np.zeros((len(c), 4), np.float32)
    ramo = w[:, I_ANTE].sum(1) + .8 * w[:, I_MAO].sum(1) + .55 * w[:, I_BRACO].sum(1) + .55 * w[:, I_CANELA].sum(1) + .45 * w[:, I_COXA].sum(1) + .40 * w[:, I_TRONCO].sum(1)
    for i, p in enumerate(c):
        nn = V(n[i])
        t = nn.orthogonal().normalized()
        b = nn.cross(t)
        aberto = 0
        for x, y, z in dirs:
            h, _, _, d = MUNDO.ray_cast(V(p) + nn * .003, t * x + b * y + nn * z, .30)
            aberto += 1 if h is None else min(1, d / .30) ** .6 * .8
        a = alt[i] if alt is not None else .7
        cor[i] = ((aberto / 26) ** 1.25 * (.45 + .55 * a), min(1, ramo[i]), boca, a)
    at = me.color_attributes.new('Cor', 'BYTE_COLOR', 'POINT') if False else me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT')
    at.data.foreach_set('color', cor.ravel())
    for uv in list(me.uv_layers):
        me.uv_layers.remove(uv)
    vi = np.empty(len(me.loops), np.int32)
    me.loops.foreach_get('vertex_index', vi)
    for nome, par in (('UVMap', c[:, :2]), ('UV2', np.c_[c[:, 2], np.zeros(len(c))])):
        me.uv_layers.new(name=nome).data.foreach_set('uv', par[vi].astype(np.float32).ravel())


# ---------------------------------------------------------------- poses
GARRA, ABERTA, FECHADA = (26, 34, 24), (6, 12, 10), (50, 58, 36)
CURVO = dict(q=(0, .07, -.21), h=(0, 18, 0), t=(38, 0, 0), c=(-42, 0, 0), e=(.07, -.18, 0, 0), d=(.04, .16, 0, 10), be=(34, 26, 44, 8), bd=(34, 26, 44, 8), g=0, m=0, oe=0, od=0)


def pose(k):
    """q quadril, h bacia (giro, frente, lado), t tronco, c cabeça, e/d pés, be/bd braços (frente, abre, cotovelo, giro), g garra (-1 aberta, 1 fechada), m boca aberta, oe/od ombros."""
    p = G.Pose()
    p.quadril = V(k['q'])
    p.poe('Hips', rot(ZZ, k['h'][0]) @ rot(Y, k['h'][2]) @ rot(X, k['h'][1]))
    p.tronco(*k['t'])
    p.cabeca(k['c'][0], k['c'][1], k['c'][2])
    p.poe('Jaw', rot(X, 5 + 26 * k['m']))
    g = max(-1, min(1, k['g']))
    mao = tuple(a + (b - a) * abs(g) for a, b in zip(GARRA, FECHADA if g > 0 else ABERTA))
    for lado, pe, br, om in (('Left', 'e', 'be', 'oe'), ('Right', 'd', 'bd', 'od')):
        sg = 1 if lado == 'Left' else -1
        x, y, z, a = k[pe]
        p.perna(lado, V((x * sg, y, max(0, z))), a, 14)
        p.poe(lado + 'Shoulder', rot(ZZ, -k[om] * sg))
        p.braco_solto(lado, *k[br])
        p.poe(lado + 'Hand', rot(X, -12 + 16 * g))
        p.mao(lado, mao, 14 + 20 * g)
    return p.fecha()


def anda(ciclo, apoio, altura, sai, bate, agacha, sobe, ginga, giro_q, giro_t, inclina, curva, braco, abre, cotovelo, olha, fecha=.02, coxo=0.):
    """Passo arrastado, com um lado mais pesado que o outro (coxo)."""
    def f_(f):
        k = dict(CURVO)
        c, c2 = math.cos(G.PI2 * f), math.cos(G.PI2 * 2 * (f - apoio / 2))
        s = math.sin(G.PI2 * (f - apoio / 2 + .25))
        k['q'] = (ginga * s, .04, -agacha + sobe * c2 - coxo * .035 * max(0, -s))
        k['h'] = (-giro_q * c, inclina * .45, 4 * s)
        k['t'] = (inclina * .55 + curva + 2 * c2, -4 * s + coxo * 4, giro_q + giro_t * c)
        k['c'] = (-(inclina + curva) * .85 + olha - 2 * c2, -giro_t * .8 * c, 3 * s + coxo * 6)
        for lado, ff, n in ((1, f, 'e'), (-1, f + .5, 'd')):
            pe, a = G.passada(ff, apoio, ciclo, altura * (1 - .5 * coxo * (n == 'd')), sai, bate)
            k[n] = (-fecha, pe.y, pe.z, a)
        b = math.cos(G.PI2 * (f + .46))
        k['be'] = (braco[0] + braco[1] * b, abre, cotovelo + 10 * b, 10)
        k['bd'] = (braco[0] - braco[1] * b, abre, cotovelo - 10 * b, 10)
        k['oe'], k['od'] = 6 * b, -6 * b
        k['m'] = .25 + .1 * c2
        return pose(k)
    return f_


def respira(extra=None, base=None):
    def f_(f):
        k = dict(CURVO, **(base or {}))
        r, l = G.onda(f), G.onda(f, .2)
        k['q'] = tuple(a + b for a, b in zip(k['q'], (.012 * l, 0, .008 * r)))
        k['t'] = (k['t'][0] + 3 * r, k['t'][1] + 1.5 * l, k['t'][2] + 3 * l)
        k['c'] = (k['c'][0] - 3 * r, k['c'][1] + 5 * G.onda(f, .55), k['c'][2] + 4 * G.onda(f, .1))
        k['be'] = (k['be'][0] + 2 * r, k['be'][1] + 2 * r, k['be'][2] + 3 * l, k['be'][3])
        k['bd'] = (k['bd'][0] + 2 * l, k['bd'][1] + 2 * r, k['bd'][2] - 3 * r, k['bd'][3])
        k['g'], k['m'] = .25 * l, .22 + .12 * r
        if extra:
            extra(k, f)
        return pose(k)
    return f_


def fareja(k, f):
    """Procura: a cabeça varre de um lado a outro, em trancos, e às vezes desce ao chão."""
    v = lambda *ps: G._catmull([(t, {'x': (x,)}) for t, x in ps], f)['x'][0]
    k['c'] = (k['c'][0] + v((0, 0), (.3, 4), (.5, 22), (.62, 24), (.75, 0), (1, 0)), v((0, 0), (.12, 42), (.30, 46), (.42, 0), (.62, -6), (.76, -44), (.92, -40), (1, 0)), k['c'][2] + v((0, 0), (.2, 14), (.45, 0), (.8, -14), (1, 0)))
    k['t'] = (k['t'][0] + v((0, 0), (.45, 0), (.55, 12), (.7, 0), (1, 0)), k['t'][1], v((0, 0), (.2, 16), (.45, 0), (.82, -16), (1, 0)))


def tonto(k, f):
    k['q'] = (.05 * G.onda(f), .05, -.26 + .02 * G.onda(2 * f))
    k['t'] = (44 + 4 * G.onda(f), 8 * G.onda(f, .1), 8 * G.onda(f, .3))
    k['c'] = (4 + 6 * G.onda(2 * f), 14 * G.onda(f, .2), 16 * G.onda(f, .4))
    k['be'] = k['bd'] = (22 + 6 * G.onda(f, .3), 12, 18, 0)


def golpe(*chaves):
    ks, k = [], dict(CURVO)
    for t, m in chaves:
        k = {**k, **{n: (v if isinstance(v, tuple) else float(v)) for n, v in m.items()}}
        ks.append((t, k))
    return lambda f: pose(G._catmull(ks, f))


# o corpo recua e o braço arma antes de cada golpe: é a deixa para o jogador esquivar
GARRA_1 = golpe(
    (0, {}),
    (.34, dict(q=(-.03, .13, -.20), h=(-22, 6, 0), t=(30, 4, -42), c=(-34, 48, 0), d=(.02, .26, 0, 12), bd=(20, 92, 96, -30), be=(34, 30, 60, 8), g=-1, m=.5, od=-14)),
    (.46, dict(q=(-.03, .14, -.22), h=(-26, 6, 0), t=(29, 5, -48), c=(-34, 56, 0), bd=(14, 98, 104, -34), m=.8)),
    (.56, dict(q=(.0, -.12, -.24), h=(4, 16, 0), t=(38, 0, 4), c=(-38, 0, 0), e=(.04, -.46, 0, 0), d=(.02, .24, 0, 34), bd=(74, 60, 34, 10), g=-.4, m=1., od=16)),
    (.64, dict(q=(.04, -.18, -.26), h=(26, 18, 0), t=(42, -6, 40), c=(-38, -34, 0), bd=(64, 2, 22, 60), be=(-10, 34, 60, 8), g=.6)),
    (.78, dict(h=(28, 18, 0), t=(42, -6, 44), c=(-36, -38, 0), bd=(42, -6, 34, 64), m=.5)),
    (1, CURVO))
GARRA_2 = golpe(
    (0, {}),
    (.28, dict(q=(.04, .06, -.20), h=(24, 6, 0), t=(32, -4, 40), c=(-34, -46, 0), be=(24, 88, 92, -30), g=-1, m=.5, oe=-14)),
    (.44, dict(q=(.0, -.12, -.24), h=(-4, 16, 0), t=(38, 0, -4), c=(-38, 0, 0), d=(.04, -.40, 0, 0), e=(.04, .16, 0, 30), be=(76, 58, 32, 10), g=-.4, m=1., oe=16)),
    (.54, dict(q=(-.04, -.18, -.26), h=(-26, 18, 0), t=(42, 6, -40), c=(-38, 34, 0), be=(64, 2, 22, 60), bd=(-10, 34, 60, 8), g=.6)),
    (.72, dict(h=(-28, 18, 0), t=(42, 6, -44), c=(-36, 38, 0), be=(42, -6, 34, 64), m=.5)),
    (1, CURVO))
ESMAGA = golpe(                                     # ergue os dois braços, segura, e desaba para a frente
    (0, {}),
    (.22, dict(q=(0, .06, -.34), h=(0, 26, 0), t=(40, 0, 0), c=(-20, 0, 0), be=(-20, 34, 60, 0), bd=(-20, 34, 60, 0), g=.6, m=.2)),
    (.40, dict(q=(0, .06, -.02), h=(0, -10, 0), t=(-18, 0, 0), c=(14, 0, 0), e=(.06, -.20, 0, 0), be=(158, 34, 50, 10), bd=(158, 34, 50, 10), g=-1, m=1., oe=0, od=0)),
    (.56, dict(q=(0, .09, -.03), h=(0, -13, 0), t=(-22, 0, 0), c=(16, 0, 0), be=(166, 32, 58, 10), bd=(166, 32, 58, 10))),
    (.66, dict(q=(0, -.22, -.32), h=(0, 30, 0), t=(48, 0, 0), c=(-44, 0, 0), e=(.06, -.54, 0, 0), d=(.02, .20, 0, 46), be=(78, 10, 10, 16), bd=(78, 10, 10, 16), g=.3)),
    (.76, dict(q=(0, -.24, -.38), h=(0, 34, 0), t=(54, 0, 0), c=(-48, 0, 0), be=(62, 8, 14, 16), bd=(62, 8, 14, 16), m=.6)),
    (.88, dict(q=(0, -.18, -.32), t=(44, 0, 0))),
    (1, CURVO))
RUGE = golpe(                                       # percebeu: encolhe e abre o peito
    (0, {}),
    (.20, dict(q=(0, .06, -.24), t=(40, 0, 0), c=(-6, 0, 0), be=(40, 10, 80, 20), bd=(40, 10, 80, 20), g=1, m=0.)),
    (.42, dict(q=(0, -.04, -.12), h=(0, 4, 0), t=(-6, 0, 0), c=(-22, 0, 4), e=(.08, -.26, 0, 0), be=(-16, 58, 50, -20), bd=(-16, 58, 50, -20), g=-1, m=1.)),
    (.72, dict(t=(-3, 0, 4), c=(-26, 0, -5), be=(-12, 62, 46, -20), bd=(-12, 62, 46, -20))),
    (1, CURVO))
DANO = golpe(
    (0, {}),
    (.22, dict(q=(-.03, .12, -.16), h=(12, 0, 0), t=(4, 6, 26), c=(10, 22, 10), d=(.04, .30, 0, 0), be=(40, 40, 60, 0), bd=(-14, 44, 50, 0), g=-1, m=1.)),
    (.50, dict(q=(-.02, .10, -.20), h=(8, 6, 0), t=(20, 4, 14), c=(-10, 10, 4), m=.5)),
    (1, CURVO))
MORTE = golpe(                                      # cai de joelhos e tomba, enquanto o corpo vira fumaça
    (0, {}),
    (.14, dict(q=(0, .12, -.10), h=(0, -4, 0), t=(-12, 0, 8), c=(20, 0, 8), be=(10, 60, 40, 0), bd=(-10, 66, 40, 0), g=-1, m=1.)),
    (.36, dict(q=(0, .06, -.52), h=(0, 10, 0), t=(20, 0, 4), c=(-10, 0, 12), e=(.05, .22, 0, 62), d=(.05, .30, 0, 62), be=(10, 30, 20, 0), bd=(4, 30, 20, 0), g=0)),
    (.58, dict(q=(0, .02, -.56), h=(0, 18, 0), t=(34, 4, 0), c=(14, 0, 16), be=(28, 18, 12, 0), bd=(22, 18, 12, 0), m=.5)),
    (1, dict(q=(.02, -.04, -.60), h=(0, 30, 4), t=(56, 8, 0), c=(30, 0, 20), be=(34, 14, 10, 0), bd=(30, 14, 10, 0), g=.3, m=.2)))

ACOES = {                                           # nome: (função, segundos, repete)
    'parado': (respira(), 3.6, True), 'fareja': (respira(fareja), 5.6, True), 'atordoado': (respira(tonto), 2.6, True),
    'andar': (anda(1.45, .62, .07, 40, 8, .19, .016, .035, 8, 7, 24, 14, (20, 14), 20, 40, 2, coxo=1.), 1., True),
    'correr': (anda(3.1, .36, .26, 60, 0, .24, -.050, .015, 13, 16, 40, 12, (16, 58), 22, 62, 0, fecha=.05), 1., True),
    'ruge': (RUGE, 1.9, False), 'garra_1': (GARRA_1, 1.25, False), 'garra_2': (GARRA_2, 1.05, False), 'esmaga': (ESMAGA, 1.9, False), 'dano': (DANO, .55, False), 'morte': (MORTE, 2.6, False),
}


# ---------------------------------------------------------------- monta
def _solido(pts, w, mat, chanfro=.006, gasta=.0):
    """Peça de ferro: o casco convexo dos pontos, com as quinas quebradas."""
    import bmesh
    bm = bmesh.new()
    for p in pts:
        bm.verts.new(V(p) + V([rnd.uniform(-gasta, gasta) for _ in range(3)]))
    k = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in k['geom_interior'] if isinstance(g, bmesh.types.BMVert)], context='VERTS')
    bmesh.ops.dissolve_limit(bm, angle_limit=.06, verts=bm.verts[:], edges=bm.edges[:])
    if chanfro:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chanfro, segments=2, affect='EDGES')
    me = bpy.data.meshes.new('Ferro')
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('Ferro', me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    L.pesa(o, [w] * len(me.vertices))
    return o


def _caixa(c, ex, ey, ez, tam):
    """Oito cantos de uma caixa com os eixos dados."""
    return [V(c) + V(ex) * (a * tam[0] / 2) + V(ey) * (b * tam[1] / 2) + V(ez) * (d * tam[2] / 2) for a in (-1, 1) for b in (-1, 1) for d in (-1, 1)]


def _anel(c, ex, ey, ez, raio, alto, n=14, r2=None):
    r2 = r2 or raio
    return [V(c) + V(ex) * (math.cos(k * math.tau / n) * q) + V(ey) * (math.sin(k * math.tau / n) * q) + V(ez) * h for k in range(n) for q, h in ((raio, -alto / 2), (r2, alto / 2))]


def ferragens(ferro, quente):
    """O que o forjador vestiu para o cerco: elmo de chapas com uma fresta, gola, e o martelo que o fogo soldou na mão."""
    X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
    cab = {'Head': 1.}
    c = A['Head'].lerp(B['Head'], .52) + V((0, -.030, .012))
    e = ESC_CAB * 1.02
    out, luz = [], []
    # calota em gomos, com crista
    for k in range(8):
        a0, a1 = k * math.tau / 8, (k + 1) * math.tau / 8
        pts = []
        for a in (a0 - .02, a1 + .02):
            for f, h in ((1.0, .035), (.96, .085), (.74, .135), (.36, .166)):
                for g in (1.0, .90):
                    pts.append(c + V((math.cos(a) * .118 * f * g, math.sin(a) * .142 * f * g, h * g + .01)) * e)
        out.append(_solido(pts, cab, ferro, .003 * e, .0015))
    out.append(_solido(_caixa(c + V((0, .005, .165)) * e, X, Y, Z, (.030 * e, .25 * e, .040 * e)), cab, ferro, .006))
    # aro da testa e chapas do rosto; entre elas fica a fresta dos olhos
    for s in (-1, 1):
        out.append(_solido([c + V((s * x, y, z)) * e for x, y, z in ((.002, -.158, .060), (.002, -.150, .026), (.075, -.138, .060), (.075, -.128, .024), (.124, -.060, .062), (.124, -.055, .020), (.002, -.140, .060), (.070, -.118, .060), (.110, -.055, .060), (.110, -.050, .024))], cab, ferro, .003))
        out.append(_solido([c + V((s * x, y, z)) * e for x, y, z in ((.012, -.162, -.006), (.014, -.150, -.120), (.070, -.140, -.004), (.060, -.128, -.128), (.122, -.060, -.002), (.106, -.050, -.118), (.012, -.142, -.010), (.014, -.130, -.118), (.105, -.050, -.010), (.092, -.040, -.112))], cab, ferro, .003))
        out.append(_solido([c + V((s * x, y, z)) * e for x, y, z in ((.120, -.066, .060), (.126, .040, .064), (.118, .110, .050), (.108, -.056, -.118), (.112, .040, -.110), (.100, .105, -.070), (.104, -.050, .056), (.108, .040, .060), (.100, .095, .046), (.092, -.040, -.112), (.096, .040, -.104))], cab, ferro, .003))
        for z in (.040, -.030, -.085):         # rebites
            p = c + V((s * .100, -.104, z)) * e
            out.append(_solido(_anel(p, Z, X, -Y, .009 * e, .010, 7, .005 * e), cab, ferro, 0))
        for k in range(3):                     # cortes por onde sai o calor
            luz.append(_solido(_caixa(c + V((s * (.036 + .016 * k), -.140 + .006 * k, -.075)) * e, X, Y, Z, (.006 * e, .030 * e, .055 * e)), cab, quente, 0))
    luz.append(_solido([c + V((x, y, z)) * e for x, y, z in ((-.105, -.070, .022), (.105, -.070, .022), (-.105, -.070, -.004), (.105, -.070, -.004), (-.06, -.126, .022), (.06, -.126, .022), (-.06, -.126, -.004), (.06, -.126, -.004))], cab, quente, 0))
    out.append(_solido(_caixa(c + V((0, -.158, .012)) * e, X, Y, Z, (.024 * e, .018 * e, .110 * e)), cab, ferro, .004))
    # gola de ferro
    g = A['Neck'].lerp(A['Head'], .25)
    for k in range(7):
        a = -math.pi / 2 + (k - 3) * .62
        d = V((math.cos(a), math.sin(a), 0))
        t = V((-d.y, d.x, 0))
        out.append(_solido(_caixa(g + d * .165 + V((0, 0, .015)), t, (d + Z * .45).normalized(), (Z - d * .45).normalized(), (.125, .020, .115)), {'UpperChest': 1.}, ferro, .005, .003))
    # cinto e saiote de chapas; ombreira grande do lado do escudo
    q = A['Hips'] + V((0, .01, .045))
    for k in range(9):
        a = k * math.tau / 9 + .35
        d = V((math.cos(a) * 1.0, math.sin(a) * .82, 0))
        t = V((-math.sin(a), math.cos(a), 0))
        out.append(_solido(_caixa(q + d * .205, t, d.normalized(), Z, (.155, .022, .060)), {'Hips': 1.}, ferro, .005, .002))
        b = (d.normalized() + Z * -.02).normalized()
        out.append(_solido(_caixa(q + d * .232 + V((0, 0, -.165)), t, (b + Z * .22).normalized(), (Z - b * .22).normalized(), (.140, .018, .270 + .03 * (k % 2))), {'Hips': 1.}, ferro, .006, .004))
    s0 = A['LeftUpperArm']
    for k in range(3):
        p = s0 + V((.030 + .050 * k, 0, .070 - .046 * k))
        for j in range(5):
            a = (j - 2) * .52
            f = V((.45 + .25 * k, math.sin(a), math.cos(a) * .9)).normalized()
            t = f.cross(X).normalized()
            out.append(_solido(_caixa(p + f * (.075 + .012 * k), t, f, f.cross(t).normalized(), (.085, .018, .100)), {'LeftUpperArm': 1.} if k else {'LeftShoulder': 1.}, ferro, .005, .003))
    # martelo: cabo ao longo da mão fechada, cabeça à frente
    w = {'RightHand': 1.}
    m = A['RightHand'].lerp(B['RightHand'], .62)
    fr, la = -Y, (B['RightHand'] - A['RightHand']).normalized()
    ci = fr.cross(la).normalized()
    for k in range(9):                         # cabo facetado, com voltas de couro
        out.append(_solido(_anel(m + fr * (-.42 + .155 * k), la, ci, fr, .027 + .004 * (k % 2), .158, 8), w, ferro, 0, .0012))
    h = m + fr * .98
    out.append(_solido(_caixa(h, la, ci, fr, (.46, .235, .215)), w, ferro, .022, .004))
    for s in (-1, 1):
        out.append(_solido(_caixa(h + la * (s * .25), la, ci, fr, (.075, .270, .250)), w, ferro, .016, .004))
        luz.append(_solido(_caixa(h + la * (s * .287), la, ci, fr, (.012, .185, .165)), w, quente, .003))
        for k in range(3):                     # a runa da chama, em três cortes, nas duas faces largas
            luz.append(_solido(_caixa(h + ci * (s * .117) + la * (.050 * (k - 1)) + fr * (.012 * (1 - abs(k - 1))), la, ci, (fr + la * .35 * (k - 1)).normalized(), (.014, .008, .115 + .040 * (k == 1))), w, quente, 0))
    out.append(_solido(_anel(h + fr * .135, la, ci, fr, .060, .060, 8, .030), w, ferro, .006))
    out.append(_solido(_anel(m - fr * .52, la, ci, fr, .034, .070, 8, .048), w, ferro, .005))
    # a escória que soldou a mão no cabo
    for k in range(11):
        a = k * math.tau / 11 + rnd.uniform(-.2, .2)
        d = la * math.cos(a) * .5 + ci * math.sin(a)
        p = m + d * rnd.uniform(.040, .062) + fr * rnd.uniform(-.075, .075) + la * rnd.uniform(-.03, .05)
        out.append(lasca(p, d, fr * rnd.choice([-1, 1]) + la * .3, rnd.uniform(.040, .062), rnd.uniform(.050, .085), rnd.uniform(.022, .036), w, ferro, .15))
    return out, luz


def simples(nome, cor, emite=0.):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = .6
    if emite:
        b.inputs['Emission Color'].default_value = (.55, .12, 1, 1)
        b.inputs['Emission Strength'].default_value = emite
    return m


def esqueleto():
    a = bpy.data.armatures.new('Esqueleto')
    arm = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail, r.use_deform = (0, 0, 0), (0, 0, .15), False
    for n in OSSOS:
        b = a.edit_bones.new(n)
        b.head, b.tail = A[n], B[n]
        b.parent = a.edit_bones[L.PAI[n] or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT')
    return arm


def main():
    global MUNDO
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pele, fogo = simples('Criatura', (.05, .045, .055)), simples('CriaturaBoca', (0, 0, 0), 12)
    c, alt = corpo(pele)
    luz = brasa(fogo)
    if TIPO == 'forjador':
        ferro, quente = simples('Ferro', (.08, .075, .07)), simples('FerroQuente', (.02, .01, .005), 8)
        ossos = escala_cabeca([cranio(pele), mandibula(pele), luz])[:-1]
        chapas, brasas_ = ferragens(ferro, quente)
    else:
        ossos = escala_cabeca([cranio(pele), mandibula(pele)] + dentes(pele) + chifres(pele) + [luz])[:-1] + garras(pele) + espinhos(c, pele)
        chapas, brasas_ = [], []
    casca = placas(c, pele)
    MUNDO = L.arvore(c, *ossos)
    marca(c, alt)
    for o in ossos:
        marca(o, None)
    marca(luz, None, 1.)
    tudo = L.une([c] + ossos, 'Caminhante')
    MUNDO = L.arvore(tudo, *casca)
    for o in casca:
        marca(o, None)
    casca = L.une(casca, 'Placas')
    extras = []
    if chapas:
        for o in chapas + brasas_:
            marca(o, None, 1. if o in brasas_ else 0.)
        extras = [L.une(chapas, 'Ferro'), L.une(brasas_, 'FerroQuente')]
    arm = esqueleto()
    for o in (tudo, luz, casca, *extras):
        if o is not casca and o not in extras:
            o.data.shade_smooth()
        else:
            o.data.shade_flat()
        o.parent = arm
        o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    bpy.context.scene.render.fps = G.QPS
    arm.animation_data_create()
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for nome, (fn, seg, repete) in ACOES.items():
        n = int(round(seg * G.QPS))
        G.grava_acao(arm, nome, [fn(k / n) for k in range(n if repete else n + 1)], [{}] * (n + 1), n, base)
    os.makedirs(SAIDA, exist_ok=True)
    arq = os.path.join(SAIDA, TIPO + '.glb')
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True,
                              export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_rest_position_armature=True)
    print(TIPO + '.glb %.1f MB, %d faces, altura %.2f m' % (os.path.getsize(arq) / 1e6, sum(len(o.data.polygons) for o in (tudo, luz)), max(v.co.z for v in tudo.data.vertices)))
    if '--foto' in sys.argv:
        foto(arm)
    if '--blend' in sys.argv:
        bpy.ops.wm.save_as_mainfile(filepath='/tmp/caminhante.blend')


def foto(arm):
    """Folha de contato rápida, só para conferir a forma."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples, sc.cycles.use_denoising = 12, False
    sc.render.resolution_x, sc.render.resolution_y = 560, 760
    m = bpy.data.materials['Criatura'].node_tree
    n = m.nodes.new('ShaderNodeVertexColor')
    n.layer_name = 'Cor'
    s = m.nodes.new('ShaderNodeSeparateColor')
    m.links.new(n.outputs[0], s.inputs[0])
    k = m.nodes.new('ShaderNodeMath')
    k.operation, k.inputs[1].default_value = 'MULTIPLY', .30
    m.links.new(s.outputs[0], k.inputs[0])
    m.links.new(k.outputs[0], m.nodes['Principled BSDF'].inputs['Base Color'])
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.20, .23, .27, 1)
    for pos, e, cor in (((2, -3, 4), 260, (1, 1, 1)), ((-3, 2, 3), 200, (.7, .8, 1))):
        l = bpy.data.lights.new('l', 'AREA')
        l.energy, l.size, l.color = e, 1.5, cor
        o = bpy.data.objects.new('l', l)
        o.location = pos
        o.rotation_euler = (V((0, 0, 1)) - V(pos)).to_track_quat('-Z', 'Y').to_euler()
        sc.collection.objects.link(o)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    for arq, acao, q, de, para, mm in FOTOS:
        if acao:
            arm.animation_data.action = bpy.data.actions[acao]
            arm.animation_data.action_slot = bpy.data.actions[acao].slots[0]
            arm.data.pose_position = 'POSE'
        else:
            arm.data.pose_position = 'REST'
        sc.frame_set(q)
        cam.data.lens = mm
        cam.location = de
        cam.rotation_euler = (V(para) - V(de)).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = os.path.join(sys.argv[sys.argv.index('--foto') + 1], TIPO + '_%s.png' % arq)
        bpy.ops.render.render(write_still=True)


FOTOS = [('a', 'parado', 0, (1.6, -3.6, 1.3), (0, -.1, .95), 45), ('b', 'parado', 0, (-1.8, 3.2, 1.7), (0, 0, 1), 45), ('c', 'parado', 0, (.55, -1.7, 1.75), (0, -.35, 1.65), 60),
         ('d', 'garra_1', 14, (1.6, -3.6, 1.3), (0, -.1, .95), 45), ('e', 'esmaga', 15, (3.4, -1.6, 1.3), (0, -.1, 1.05), 40), ('f', 'correr', 5, (3.6, -1.0, 1.1), (0, -.1, .9), 45)]

if __name__ == '__main__':
    main()
