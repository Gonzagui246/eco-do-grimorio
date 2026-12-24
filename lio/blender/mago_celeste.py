"""O Mago de Luz em que o Lio se transforma (contexto/referencias/mago_de_luz_niveis_24-12.png).

Uso:   python mago_celeste.py          (--foto grava /tmp/celeste_*.png)
Saída: ../assets/characters/luz/mago_celeste.glb   corpo com o esqueleto do Lio
       ../assets/characters/luz/pecas_celestes.glb  cajado de estrela, lança, coroa e pena

Manto creme com barras de ouro, couraça, ombreiras em ponta, capuz sem rosto e uma capa que se abre em línguas.
Quem pinta é o mago_celeste.gdshader, pela cor do vértice:
R = ouro aceso (barras, frisos), G = 0 pano, 0.5 metal, 1 sombra do capuz (com R = 1, luz pura: olhos e gemas),
B = altura no corpo (0 no chão), A = quanto o pano voa (0 = preso).
UV: x = fundo (0) ou crista (1) da dobra; y = metros até a barra, onde corre a escrita bordada.
"""
import math
import os
import sys


import bpy
import bmesh  # noqa: E402  (só existe depois do bpy)
import numpy as np
from mathutils import Vector as V

os.environ['LIO_CORPO'] = 'lio'
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import familia as F     # noqa: E402
import mago_luz as M    # noqa: E402

L, A, OSSOS = F.L, F.A, F.OSSOS
rampa, ruido = L.rampa, L.ruido
PASTA = os.path.join(AQUI, '..', 'assets', 'characters', 'luz')
PANO, METAL, VAZIO = 0., .5, 1.
QUADRIL, PEITO, ALTO_PEITO, PESCOCO, OLHO = A['Hips'].z, A['Chest'].z, A['UpperChest'].z, A['Neck'].z, A['LeftEye'].z


def cheio(x):
    return float(np.clip(x, 0, 1))


def pinta(o, r=0., g=PANO, a=0.):
    """r, g e a: número, vetor por vértice ou função do ponto."""
    c = L.coords(o)
    cor = np.ones((len(c), 4), np.float32)
    cor[:, 2] = np.clip(c[:, 2] / F.ALTO, 0, 1)
    for k, x in ((0, r), (1, g), (3, a)):
        cor[:, k] = [x(p) for p in c] if callable(x) else x
    for q in list(o.data.color_attributes):
        o.data.color_attributes.remove(q)
    if 'Dobra' not in o.data.uv_layers:
        for q in list(o.data.uv_layers):
            o.data.uv_layers.remove(q)
        dobra(o, np.full(len(c), .75), np.full(len(c), 1.))
    o.data.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', cor.ravel())
    return o


def dobra(o, crista, barra):
    uv = np.stack([crista, 1 - np.clip(barra, 0, 1)], 1).astype(np.float32)      # o glTF vira o y
    i = np.empty(len(o.data.loops), np.int32)
    o.data.loops.foreach_get('vertex_index', i)
    o.data.uv_layers.new(name='Dobra').data.foreach_set('uv', uv[i].ravel())


def grade(nome, f, nu, nv, mat, friso=.016, lados='ebc', crista=None):
    """Folha de nu por nv; f(u, v) dá o ponto. O friso de ouro corre a `friso` metros das bordas pedidas:
    e = laterais, b = barra, c = começo. Devolve o objeto, o ouro e o v de cada vértice."""
    P = np.array([[f(i / (nu - 1), j / (nv - 1)) for i in range(nu)] for j in range(nv)])
    du = np.linalg.norm(np.diff(P, axis=1), axis=2)
    dv = np.linalg.norm(np.diff(P, axis=0), axis=2)
    su = np.concatenate([np.zeros((nv, 1)), np.cumsum(du, 1)], 1)
    sv = np.concatenate([np.zeros((1, nu)), np.cumsum(dv, 0)], 0)
    d = np.full((nv, nu), 9.)
    if 'e' in lados:
        d = np.minimum(d, np.minimum(su, su[:, -1:] - su))
    if 'b' in lados:
        d = np.minimum(d, sv[-1:] - sv)
    if 'c' in lados:
        d = np.minimum(d, sv)
    ouro = np.clip(1.6 - d / friso, 0, 1)
    fs = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu - 1)]
    o = L.objeto(nome, P.reshape(-1, 3), fs, mat)
    if crista:
        dobra(o, np.array([crista(i / (nu - 1), j / (nv - 1)) for j in range(nv) for i in range(nu)]), (sv[-1:] - sv).ravel())
    return o, ouro.ravel(), np.repeat(np.linspace(0, 1, nv), nu)


def engrossa(o, e, centro):
    """Dá espessura para dentro: a face pintada continua do lado de fora."""
    n = sum((p.normal.dot(p.center - V(centro)) * p.area for p in o.data.polygons))
    if n < 0:
        o.data.flip_normals()
    return L.espessura(o, e) or o


def raio_em(arv, z, g):
    d = V((math.sin(g), -math.cos(g), 0))
    c = F.eixo(z)
    h = arv.ray_cast(c + d * .9, -d)[0]
    return max(.05, (h - c).dot(d)) if h else .12


def em_volta(z, g, r):
    c = F.eixo(min(z, 1.9))
    return V((c.x + math.sin(g) * r, c.y - math.cos(g) * r, z))


def painel(nome, arv, g0, g1, z0, comp, bico, abre, sem, mat, nu=22, nv=34, dobra=.016, vira=0.):
    """Aba da túnica: nasce na cintura, desce em ponta e se afasta do corpo. bico = quanto as beiradas ficam mais curtas."""
    g0, g1 = math.radians(g0), math.radians(g1)
    rs = [max(raio_em(arv, z0 + dz, g0 + (g1 - g0) * i / 8) for dz in (-.04, -.12, .0)) for i in range(9)]

    def f(u, v):
        k = u * 8
        i = min(7, int(k))
        r0 = rs[i] + (rs[i + 1] - rs[i]) * (k - i) + .016
        x = 2 * u - 1
        c = comp * (1 - bico * abs(x) ** 1.4)
        g = g0 + (g1 - g0) * (.5 + x * .5 * (1 + .16 * v))
        r = r0 + abre * v ** 1.45 + dobra * rampa(v, .05, .6) * math.sin(x * 7.5 + sem + 1.3 * v) + .008 * ruido((x * 2, v * 3, sem), 1.5, sem)
        r += .05 * max(0, v - .75) ** 1.0 * abre * 6
        z = z0 - c * v + .10 * abre * max(0, v - .7) + .012 * math.sin(g * 3 + sem)
        q = em_volta(z, g, r)
        q.x += vira * v * v
        return q
    o, ouro, v = grade(nome, f, nu, nv, mat, .013, 'eb', lambda u, v: .5 + .5 * rampa(v, .05, .5) * math.sin((2 * u - 1) * 7.5 + sem + 1.3 * v) + .25 * (1 - rampa(v, .0, .3)))
    o.data.flip_normals()               # o lado de fora é o da frente
    F.pesa_queda(o, .55)
    return pinta(o, ouro, PANO, .75 * np.clip(v, 0, 1) ** 1.6)


def capa(arv, mat):
    """Presa nos ombros, cai pelas costas e se abre em línguas de pano, mais altas nas beiradas."""
    z0 = PESCOCO - .055
    nu, nv = 120, 60
    g0, g1 = math.radians(66), math.radians(294)
    rs = [raio_em(arv, z0 - .02, g0 + (g1 - g0) * i / 30) for i in range(31)]
    linguas = ((.0, .15), (.10, .55), (.22, .30), (.36, .75), (.50, .45), (.64, .75), (.78, .30), (.90, .55), (1.0, .15))

    def corte(u):                       # entre duas pontas o pano sobe
        m = 0.
        for c, p in linguas:
            m = max(m, (1 - abs(u - c) / .085) * (.4 + .6 * p))
        return max(0, m)

    def f(u, v):
        k = u * 30
        i = min(29, int(k))
        r0 = rs[i] + (rs[i + 1] - rs[i]) * (k - i) + .030
        x = 2 * u - 1
        beira = rampa(abs(x), .45, 1.)
        g = g0 + (g1 - g0) * u + .10 * x * v
        comp = 1.10 - .20 * beira + .24 * corte(u)
        ombro = .105 * rampa(abs(math.sin(g)), .3, 1.) * rampa(v, .0, .16)          # passa por fora dos ombros
        r = r0 + ombro + (.40 + .30 * beira) * v ** 1.5
        r += (.016 + .050 * v) * rampa(v, .03, .4) * (math.sin(g * 13 + .8 * math.sin(v * 3)) + .45 * math.sin(g * 23 + 1.7))
        z = z0 - comp * v + (.12 + .30 * beira) * v ** 2.6 + .03 * math.sin(g * 5) * v
        return em_volta(z, g, r)
    def crista(u, v):
        g = g0 + (g1 - g0) * u + .10 * (2 * u - 1) * v
        return .5 + .36 * rampa(v, .02, .3) * (math.sin(g * 13 + .8 * math.sin(v * 3)) + .45 * math.sin(g * 23 + 1.7))
    o, ouro, v = grade('Capa', f, nu, nv, mat, .017, 'eb', crista)
    o.data.flip_normals()
    w = []
    for p, vv in zip(o.data.vertices, v):
        k = rampa(vv, .05, .8)
        s = 'LeftShoulder' if p.co.x > 0 else 'RightShoulder'
        b = .45 * rampa(abs(p.co.x), .06, .16) * (1 - rampa(vv, .05, .3))
        w.append({'UpperChest': (1 - .55 * k) * (1 - b), 'Hips': .55 * k * (1 - b), s: b})
    L.pesa(o, w)
    return pinta(o, ouro, PANO, np.clip(v, 0, 1) ** 1.3)


def ombreira(lado, mat):
    s = 1 if lado == 'Left' else -1
    c = A[lado + 'UpperArm'] + V((s * -.045, .0, .030))
    out = []
    for k, (sai, larg, ergue, desce) in enumerate(((.330, .125, .235, .0), (.285, .132, .105, .035), (.240, .128, -.005, .075))):
        def f(u, v, k=k):
            a = math.radians(-104 + 208 * u)
            w = larg * (1 - v) ** .58 * (.80 + .30 * math.sin(math.pi * min(1, v * 1.5 + .12)))
            quina = 1 + .20 * math.exp(-(a / .15) ** 2)
            return c + V((s * (-.055 + sai * v), math.sin(a) * w * 1.05, math.cos(a) * w * quina * .95 - desce + ergue * v ** 1.9 - .03 * math.sin(math.pi * v)))
        o, ouro, v = grade('Ombreira', f, 33, 20, mat, .013, 'eb')
        u = np.tile(np.linspace(-1, 1, 33), 20)
        ouro = np.maximum(ouro, np.clip(1.3 - np.abs(np.abs(u) - .42 + .30 * v) / .035, 0, 1) * (v > .12) * (v < .80))
        L.pesa(o, [{lado + 'Shoulder': .55, lado + 'UpperArm': .45}] * len(o.data.vertices))
        o = engrossa(o, .006, c + V((s * .05, 0, -.12)))
        cor = np.zeros(len(o.data.vertices), np.float32)
        n = len(ouro)
        cor[:n] = ouro
        cor[n:] = 1
        out.append(pinta(o, cor, METAL))
    return out


def couraca(arv, mat):
    z0, z1 = PESCOCO - .085, A['Spine'].z + .02

    def f(u, v):
        x = 2 * u - 1
        g = math.radians(78 * x * (1 - .30 * v))
        z = z0 + (z1 - z0) * v - (.075 * (1 - abs(x)) * v) + .025 * abs(x) * (1 - v)
        r = max(raio_em(arv, z + d, g) for d in (-.03, 0, .03)) + .030 + .016 * math.exp(-(x / .16) ** 2) + .010 * math.sin(math.pi * v)
        return em_volta(z, g, r)
    o, ouro, v = grade('Couraca', f, 41, 30, mat, .011)
    x = np.tile(np.linspace(-1, 1, 41), 30)
    for meio, larg in ((.30 + .34 * (1 - v) ** 2, .045), (.62 - .25 * v, .040)):         # volutas do peito
        ouro = np.maximum(ouro, np.clip(1.4 - np.abs(np.abs(x) - meio) / larg, 0, 1) * (v > .08) * (v < .93))
    for k in range(3):                                                                  # lâminas da barriga
        ouro = np.maximum(ouro, np.clip(1.3 - np.abs(v - .60 - .12 * k - .10 * (1 - np.abs(x))) / .016, 0, 1) * (np.abs(x) < .40 - .12 * v))
    L.pesa(o, [{'UpperChest': 1 - k, 'Chest': k * (1 - k2), 'Spine': k * k2} for k, k2 in ((rampa(p.co.z, ALTO_PEITO, PEITO), rampa(p.co.z, PEITO, A['Spine'].z)) for p in o.data.vertices)])
    n = len(ouro)
    o = engrossa(o, .008, (0, .05, PEITO))
    cor = np.ones(len(o.data.vertices), np.float32)
    cor[:n] = ouro
    return pinta(o, cor, METAL)


def losango(nome, c, larg, alto, fundo, osso, mat, r=1., g=VAZIO):
    c = V(c)
    vs = [c + V(p) for p in ((larg, 0, 0), (0, 0, alto), (-larg, 0, 0), (0, 0, -alto * 1.25), (0, -fundo, 0), (0, fundo, 0))]
    o = L.objeto(nome, vs, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], mat)
    o.data.shade_flat()
    L.pesa(o, [{osso: 1.}] * 6)
    return pinta(o, r, g)


def bota(lado, mat):
    s = 1 if lado == 'Left' else -1
    ie = [i for i, n in enumerate(OSSOS) if n in (lado + 'Foot', lado + 'Toes', lado + 'LowerLeg')]
    o = L.da_base('Bota', 'body', mat, lambda c, w: w[ie].sum() > .5 and c[2] < .50)
    L.infla(o, lambda p: .014 + .010 * rampa(p[2], .30, .48))
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bm.to_mesh(o.data)
    bm.free()
    L.mod(o, 'REMESH', mode='VOXEL', voxel_size=.009)
    L.aplica(o)
    L.suaviza(o, 12)
    L.mod(o, 'DECIMATE', ratio=.28)
    L.aplica(o)
    q = L.coords(o)
    bico = q[:, 1].min()
    for t in q:                         # a ponta do pé afina e sobe um pouco
        k = rampa(-t[1], -bico - .075, -bico)
        meio = s * .195
        t[0] = meio + (t[0] - meio) * (1 - .62 * k)
        t[1] -= .050 * k
        t[2] = t[2] * (1 - .25 * k) + .012 * k
    L.grava(o, q)
    w = []
    for v in o.data.vertices:
        d, k = rampa(v.co.y, -.125, -.165), rampa(v.co.z, .115, .075)
        w.append({lado + 'Toes': d * k, lado + 'Foot': (1 - d) * k, lado + 'LowerLeg': 1 - k})
    L.pesa(o, w)
    out = [pinta(o, lambda p: max(cheio(1.5 - abs(p[2] - .135) / .012), cheio(1.5 - abs(p[2] - .045) / .008)), PANO)]
    ax = A[lado + 'LowerLeg'].lerp(A[lado + 'Foot'], .0), A[lado + 'Foot']
    arv = L.arvore(o)

    def folha(nome, za, zb, meia, ponta, sobra):            # placa na frente da canela, em ponta para cima
        def f(u, v):
            x = 2 * u - 1
            z = za + (zb - za) * v + ponta * (1 - abs(x) ** 1.2) * (1 - v)
            t = (z - ax[1].z) / (ax[0].z - ax[1].z)
            c = ax[1].lerp(ax[0], t)
            g = math.radians(meia * x) - s * .10
            d = V((math.sin(g), -math.cos(g), 0))
            h = arv.ray_cast(c + d * .4, -d)[0]
            return c + d * (((h - c).dot(d) if h else .075) + sobra + .012 * math.exp(-(x / .2) ** 2))
        q, ouro, v = grade(nome, f, 21, 20, mat, .009)
        x = np.tile(np.linspace(-1, 1, 21), 20)
        ouro = np.maximum(ouro, np.clip(1.2 - np.abs(np.abs(x) - .45 * (1 - v)) / .06, 0, 1) * (v > .1))
        L.pesa(q, [{lado + 'LowerLeg': 1.}] * len(q.data.vertices))
        return pinta(q, ouro, METAL)
    out.append(folha('Greva', .47, .15, 80, .085, .014))
    out.append(folha('Joelheira', .50, .40, 88, .10, .030))
    return out


def monta():
    mat = F.liso('MagoCeleste', (1., .93, .78), .6)
    alvo = L.da_base('Alvo', 'body', None, lambda c, w: w[F.IT].sum() > .55)
    out = []
    # corpo de pano justo por baixo de tudo
    man = L.manequim()
    j = L.copia(man, 'Justo', mat)
    L.corta(j, V((0, -.02, PESCOCO + .02)), V((0, -.2, 1)))
    L.corta(j, V((0, 0, .30)), V((0, 0, -1)))
    L.infla(j, lambda p: .010 + .004 * ruido(p, 14, 3))
    L.mod(j, 'DECIMATE', ratio=.35)
    L.aplica(j)
    out.append(pinta(j))
    arv = L.arvore(alvo, j)
    m = L.da_base('Maos', 'body', mat, lambda c, w: w[F.IM].sum() > .02)
    out.append(pinta(m))
    # o rosto é um vazio escuro com dois olhos acesos
    r = L.da_base('Rosto', 'body', mat, lambda c, w: w[F.IH].sum() > .5 and c[2] > PESCOCO - .03)
    L.suaviza(r, 30)
    out.append(pinta(r, 0., VAZIO))
    for s, n in ((1, 'LeftEye'), (-1, 'RightEye')):
        q = A[n] + V((s * .002, -.024, .004))
        o = L.objeto('Olho', [q + V((s * x, y, z)) for x, y, z in ((-.019, .004, -.004), (.0, -.004, -.0075), (.022, .009, .009), (.0, -.004, .0055))], [(0, 1, 2, 3)], mat)
        L.pesa(o, [{'Head': 1.}] * 4)
        out.append(pinta(o, 1., VAZIO))
    # abas da túnica: a de trás por baixo, a central por cima
    cintura = QUADRIL + .085
    for i, (g0, g1, dz, c, bico, ab, vira) in enumerate((
            (-14, 74, .0, .78, .16, .17, .06), (-74, 14, .0, .78, .16, .17, -.06),
            (66, 134, .0, .90, .22, .27, .10), (-134, -66, .0, .90, .22, .27, -.10),
            (122, 184, .0, .94, .20, .25, .03), (176, 238, .0, .94, .20, .25, -.03))):
        out.append(painel('Aba%d' % i, arv, g0, g1, cintura + dz, c, bico, ab, 1.7 * i + .4, mat, vira=vira))
    est = painel('Estola', arv, -25, 25, cintura + .01, .66, .34, .150, .9, mat, 23, 34, .007)
    c = L.coords(est)
    c[:, 1] -= .020
    L.grava(est, c)
    out.append(est)
    for lado in ('Left', 'Right'):
        o, n = M.manga(lado, alvo, mat)
        k = np.repeat(np.arange(len(o.data.vertices) // n), n) / (len(o.data.vertices) // n - 1)
        out.append(pinta(o, np.maximum((k > .90) * 1., np.clip(1 - np.abs(k - .52) / .03, 0, 1)), PANO, .55 * np.clip((k - .6) / .4, 0, 1)))
        out += ombreira(lado, mat)
        out += bota(lado, mat)
    out.append(couraca(arv, mat))
    out.append(capa(arv, mat))
    # capuz fundo, com bico na testa
    alto = F.ALTO
    abre = lambda z: (15 + 25 * rampa(z, PESCOCO + .01, OLHO) - 39 * rampa(z, OLHO + .015, alto + .010)) if z > PESCOCO else 15 + 26 * rampa(z, PESCOCO - .01, PESCOCO - .09)

    def folga(z, g):
        frente = rampa(math.cos(g), .0, .75)
        if z > PESCOCO - .02:
            return .034 + .012 * rampa(z, PESCOCO, OLHO) + frente * (.082 + .045 * rampa(z, OLHO, alto)) * rampa(z, PESCOCO, OLHO)
        return .052 + .012 * rampa(z, PESCOCO - .02, PESCOCO - .09)
    c = F.queda('Capuz', mat, alvo, alto + .078, PESCOCO - .095, 46, 96, folga, abre, .010, .055, 5.1, .4, alto - .040)
    F.pesa_queda(c, .5)
    i, j = np.arange(len(c.data.vertices)) % 97, np.arange(len(c.data.vertices)) // 97
    out.append(pinta(c, (((i < 3) | (i > 93) | (j > 43)) & (j > 3)) * 1.))
    # cinto de placas com a gema, e a gema do peito
    f = L.cinta('Cinto', V((0, A['Hips'].y, cintura + .01)), V((0, 0, 1)), .078, .022, L.arvore(*[o for o in out if o.name.startswith(('Aba', 'Estola'))]), mat)
    L.pesa(f, [{'Hips': .5, 'Spine': .5}] * len(f.data.vertices))
    k = np.arange(len(f.data.vertices)) % 6
    out.append(pinta(f, ((k == 0) | (k == 3) | (k > 3)) * 1., METAL))
    yc = min(p.co.y for p in f.data.vertices)
    out.append(losango('Fivela', (0, yc - .006, cintura + .01), .062, .066, .016, 'Hips', mat, 1., METAL))
    out.append(losango('GemaCinto', (0, yc - .018, cintura + .01), .030, .036, .018, 'Hips', mat))
    h = arv.ray_cast(V((0, -.9, PESCOCO - .20)), V((0, 1, 0)))[0]
    out.append(losango('EngastePeito', (0, h.y - .050, PESCOCO - .20), .040, .050, .016, 'UpperChest', mat, 1., METAL))
    out.append(losango('GemaPeito', (0, h.y - .064, PESCOCO - .20), .021, .028, .016, 'UpperChest', mat))
    return out


# ---------------------------------------------------------------- peças soltas (Y para cima no Godot = Z aqui)
def lamina(nome, base, d, comp, larg, fina, mat, lado=None, barriga=.28):
    """Ponta de lança: losango comprido que nasce em `base` na direção d."""
    d = V(d).normalized()
    x = (V(lado) if lado else V((0, 1, 0)).cross(d)).normalized()
    y = d.cross(x).normalized()
    b = V(base)
    m = b + d * comp * barriga
    vs = [b, m + x * larg, m + y * fina, m - x * larg, m - y * fina, b + d * comp]
    o = L.objeto(nome, vs, [(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)], mat)
    o.data.shade_flat()
    return o


def aro(nome, c, r, grosso, mat, eixo='y', n=64):
    e = (lambda a: V((math.cos(a), 0, math.sin(a)))) if eixo == 'y' else (lambda a: V((math.cos(a), math.sin(a), 0)))
    return L.tubo(nome, [V(c) + e(2 * math.pi * i / n) * r for i in range(n)], grosso, mat, 8, True)


def cajado(mat):
    """Mesmo eixo e tamanho do cajado de madeira, para as animações servirem."""
    out = []
    x = V((.018, 0, 0))
    zs = [-1.10, -.93, -.91, .30, .33, .36, .40, .44, .50]
    rs = [.004, .021, .013, .013, .024, .013, .019, .012, .024]
    out.append(pinta(L.tubo('Haste', [x + V((0, 0, z)) for z in zs], rs, mat, 12), lambda p: float(p[2] > .28 or p[2] < -.89), METAL))
    for z in (-.62, -.05, .12):
        out.append(pinta(L.tubo('Anel', [x + V((0, 0, z + d)) for d in (-.022, -.010, .010, .022)], [.012, .019, .019, .012], mat, 12), 1., METAL))
    c = x + V((0, 0, .66))
    for i in range(8):
        a = math.pi / 4 * i
        d = V((math.sin(a), 0, math.cos(a)))
        comp = (.30 if i == 0 else .20 if i in (2, 6) else .15) if i % 2 == 0 else .105
        out.append(pinta(lamina('Raio', c + d * .028, d, comp, .030 if i % 2 == 0 else .019, .013, mat), lambda p: .35, METAL))
    for r, g in ((.062, .0060), (.082, .0035)):
        out.append(pinta(aro('Aro', c, r, g, mat), 1., METAL))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=.030, location=c)
    o = bpy.context.active_object
    o.data.materials.append(mat)
    o.data.shade_smooth()
    bpy.ops.object.transform_apply(location=True)
    out.append(pinta(o, 1., VAZIO))
    for s in (1, -1):                   # chifres que abraçam a estrela por baixo
        pts = [x + V((s * .016, 0, .46)), x + V((s * .060, 0, .47)), x + V((s * .100, 0, .52)), x + V((s * .110, 0, .585)), x + V((s * .095, 0, .63))]
        out.append(pinta(L.tubo('Chifre', pts, [.011, .011, .010, .007, .001], mat, 8), 1., METAL))
    return L.une(out, 'CajadoCeleste')


def lanca(mat):
    """Lança de luz de 2 m, ponta para baixo, com a origem na ponta."""
    out = [pinta(L.tubo('Haste', [V((0, 0, z)) for z in (.50, .56, .60, 1.96, 2.0)], [.010, .026, .012, .012, .001], mat, 10), .4, METAL)]
    out.append(pinta(lamina('Ponta', (0, 0, .62), (0, 0, -1), .62, .058, .020, mat, (1, 0, 0), .22), .5, METAL))
    for s in (1, -1):
        out.append(pinta(lamina('Guarda', (s * .01, 0, .60), (s * .8, 0, .6), .17, .020, .012, mat, None, .3), 1., METAL))
        out.append(pinta(lamina('Guarda', (s * .01, 0, .60), (s * 1, 0, -.25), .11, .016, .010, mat, None, .3), 1., METAL))
    return L.une(out, 'LancaCeleste')


def coroa(mat):
    """Resplendor atrás do capuz: dois aros e pontas, a maior para cima."""
    out = [pinta(aro('Aro', (0, 0, 0), .205, .0070, mat, n=96), 1., METAL), pinta(aro('Aro', (0, 0, 0), .232, .0032, mat, n=96), 1., METAL)]
    n = 12
    for i in range(n):
        a = 2 * math.pi * i / n
        d = V((math.sin(a), 0, math.cos(a)))
        comp = (.17 if i == 0 else .125 if i % 3 == 0 else .070)
        out.append(pinta(lamina('Ponta', d * .222, d, comp, .017 if i % 3 == 0 else .011, .006, mat), .6, METAL))
    return L.une(out, 'CoroaCeleste')


def pena(mat):
    """Pena de 1 x 1, da raiz (z = 0) à ponta, com a haste erguida e a ponta virada para trás. Quem dá o tamanho é a asa."""
    nu, nv = 7, 14

    def f(u, v):
        x = 2 * u - 1
        larg = .5 * (math.sin(math.pi * (.10 + .88 * v)) ** .55) * (1 - .15 * v)
        return V((x * larg + .10 * v * v, .10 * v * v + .09 * abs(x) ** 1.5, v))
    P = [f(i / (nu - 1), j / (nv - 1)) for j in range(nv) for i in range(nu)]
    fs = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu - 1)]
    o = L.objeto('PenaCeleste', P, fs, mat)
    uv = o.data.uv_layers.new(name='UVMap').data
    for l in o.data.loops:
        i = l.vertex_index
        uv[l.index].uv = (i % nu / (nu - 1), 1 - i // nu / (nv - 1))        # no Godot: V = 0 na raiz
    return o                            # sem cor: a asa dá a de cada pena


# ---------------------------------------------------------------- saída
def exporta(arq, pele):
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_animations=False, export_apply=False, export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_rest_position_armature=pele)
    print('%s %.2f MB' % (os.path.basename(arq), os.path.getsize(arq) / 1e6))


def previa(o):
    """Só para a foto: as cores que o sombreador dá a cada marca."""
    at = o.data.color_attributes[0]
    c = np.empty(len(at.data) * 4, np.float32)
    at.data.foreach_get('color', c)
    c = c.reshape(-1, 4)
    r, g, a = c[:, :1], c[:, 1:2], c[:, 3:]
    cor = np.where(g > .75, [.09, .035, .01], np.where(g > .25, [1., .74, .36], np.array([1., .92, .74]) * (1 - .35 * a) + np.array([1., .55, .12]) * .35 * a))
    cor = cor * (1 - r) + np.where(g > .75, [1., 1., .9], [.80, .40, .04]) * r
    at.data.foreach_set('color', np.concatenate([cor, np.ones_like(r)], 1).astype(np.float32).ravel())


def fotos(prefixo, vistas, escala, alvo=.95):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'
    sc.display.shading.color_type = 'VERTEX'
    sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 620, 820
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.data.type, cam.data.ortho_scale = 'ORTHO', escala
    for n, g in vistas:
        g = math.radians(g)
        cam.location = (6 * math.sin(g), -6 * math.cos(g), alvo + .42)
        cam.rotation_euler = (math.radians(86), 0, g)
        sc.render.filepath = '/tmp/%s_%s.png' % (prefixo, n)
        bpy.ops.render.render(write_still=True)


def main():
    foto = '--foto' in sys.argv
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pecas = monta()
    a = bpy.data.armatures.new('Esqueleto')
    arm = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail, r.use_deform = (0, 0, 0), (0, 0, .15), False
    for n in OSSOS:
        b = a.edit_bones.new(n)
        b.head, b.tail = A[n], F.B[n]
        b.parent = a.edit_bones[L.PAI[n] or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in pecas:
            bpy.data.objects.remove(o)
    j = L.une(pecas, 'MagoCeleste')
    j.parent = arm
    j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    j.data.calc_loop_triangles()
    print(len(j.data.loop_triangles), 'triângulos')
    exporta(os.path.join(PASTA, 'mago_celeste.glb'), True)
    if foto:
        previa(j)
        fotos('celeste', (('frente', 0), ('lado', 42), ('costas', 200)), 2.1)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = F.liso('PecasCelestes', (1., .93, .78), .6)
    q = [cajado(mat), lanca(mat), coroa(mat), pena(mat)]
    exporta(os.path.join(PASTA, 'pecas_celestes.glb'), False)
    if foto:
        for i, o in enumerate(q):
            if o.data.color_attributes:
                previa(o)
            o.location = ((-.75, 0, 1.0), (.0, 0, .1), (.62, 0, 1.4), (.62, 0, .1))[i]
        fotos('pecas', (('frente', 12),), 2.6)


if __name__ == '__main__':
    main()
