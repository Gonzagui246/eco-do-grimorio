"""Roupas e objetos do Lio, conforme contexto/referencias/lio_referencia_21-12.png."""
import math
import random

import bmesh
import bpy
from mathutils import Vector as V

from lio_modelo import (A, OSSOS, apara, aplica, arruma, arvore, assenta, bota, caixa, cinta, copia, corta, espessura, grava, coords, herda,
                        infla, le_pesos, manequim, mod, normais, objeto, pesa, rampa, ruido, simula, suaviza, tubo)

EIXO = V((0, -.012, 0))                         # eixo vertical do tronco
# correntes de ossos da saia: ângulo (0 = frente, + = esquerda do Lio) e alturas das juntas
SAIA_ANG = (16, 56, 97, 139, 180, -139, -97, -56, -16)
SAIA_Z = (.985, .80, .625, .460)


def rad(p):
    """Ângulo em graus em volta do corpo: 0 = frente, 90 = esquerda, ±180 = costas."""
    return math.degrees(math.atan2(p[0] - EIXO.x, -(p[1] - EIXO.y)))


def dirh(g):
    g = math.radians(g)
    return V((math.sin(g), -math.cos(g), 0))


def bate(alvo, g, z, longe=.7):
    """Ponto da superfície visto de fora, no ângulo g e altura z."""
    d = dirh(g)
    return alvo.ray_cast(EIXO + V((0, 0, z)) + d * longe, -d, longe)[0]


def marca(o, nome, f):
    """Guarda um número por vértice (0..1) como grupo temporário; vira atributo no fim."""
    g = o.vertex_groups.get(nome) or o.vertex_groups.new(name=nome)
    for v in o.data.vertices:
        g.add([v.index], min(1., max(0., f(v.co, v.index))), 'REPLACE')


def faixa_uv(o, f):
    l = o.data.uv_layers.get('Faixa') or o.data.uv_layers.new(name='Faixa')
    for lp in o.data.loops:
        l.data[lp.index].uv = f(lp.vertex_index)


def fecha_marcas(o):
    """Converte _borda (distância até a barra, 0..20 cm) no atributo que os materiais leem."""
    w = le_pesos(o)
    for nome, padrao in (('borda', 1.),):
        at = o.data.attributes.new(nome, 'FLOAT', 'POINT')
        at.data.foreach_set('value', [d.get('_' + nome, padrao if o.vertex_groups.get('_' + nome) is None else 0.) for d in w])
        g = o.vertex_groups.get('_' + nome)
        if g:
            o.vertex_groups.remove(g)
    if not o.data.uv_layers.get('Faixa'):
        o.data.uv_layers.new(name='Faixa')


# ---------------------------------------------------------------- peças
def roupas(M, todo):
    P = {}
    man = manequim()
    ombro, cotov, punho = A['LeftUpperArm'], A['LeftLowerArm'], A['LeftHand']
    eb, ea = (cotov - ombro).normalized(), (punho - cotov).normalized()
    esp = lambda v, s: V((v[0] * s, v[1], v[2]))

    def braco(p):                               # metros do ombro para a mão, ao longo do braço
        q = V((abs(p[0]), p[1], p[2]))
        a = (q - cotov).dot(ea)
        return (cotov - ombro).length + a if a > 0 and q.x > .3 else (q - ombro).dot(eb)
    L1 = (cotov - ombro).length
    # ---- camisa escura de baixo: manga justa, amassada, que entra por baixo das faixas do antebraço
    man1 = copia(man, 'Mangas', M['Pano'])
    for s in (1, -1):
        corta(man1, esp(cotov + ea * .085, s), esp(ea, s))
    corta(man1, V((0, 0, 1.0)), V((0, 0, -1)))
    apara(man1, lambda c: abs(c.x) < (.23 if c.z < 1.31 else .135))
    infla(man1, lambda p: .003 + .012 * rampa(braco(p), .13, .22) + .004 * math.sin(braco(p) * 95) * rampa(braco(p), .10, .18))
    mod(man1, 'SUBSURF', levels=1, render_levels=1)
    aplica(man1)
    pino = man1.vertex_groups.new(name='pino')
    for v in man1.data.vertices:
        k = max(1 - rampa(braco(v.co), .10, .19), rampa(braco(v.co), L1 + .050, L1 + .070))
        if k > .01:
            pino.add([v.index], k, 'REPLACE')
    simula(man1, [todo], 26, 'pino', encolhe=-.10, rigidez=6, flexao=.10)
    man1.vertex_groups.remove(man1.vertex_groups['pino'])
    apara(man1, lambda c: abs(c.x) < (.23 if c.z < 1.31 else .16) or braco(c) < .075, .5)
    P['mangas'] = man1
    # ---- calça escura
    cal = copia(man, 'Calca', M['La'])
    corta(cal, V((0, 0, .92)), V((0, 0, 1)))
    corta(cal, V((0, 0, .30)), V((0, 0, -1)))
    infla(cal, lambda p: .010 + .006 * rampa(p[2], .30, .45) + .003 * math.sin(p[2] * 70 + p[0] * 20) * rampa(p[2], .3, .4))
    P['calca'] = cal
    # ---- túnica: corpo + ombro caído curto e rasgado, gola cruzada
    tun = copia(man, 'Tunica', M['Marrom'])
    fim2 = .150
    for s in (1, -1):
        corta(tun, esp(ombro + eb * fim2, s), esp(eb, s), lambda c: c.z > 1.28 or abs(c.x) > .27)
    corta(tun, V((0, -.02, 1.545)), V((0, -.30, 1)))
    corta(tun, V((0, 0, .995)), V((0, 0, -1)))
    suaviza(tun, 6)
    infla(tun, lambda p: .020 + .040 * rampa(braco(p), -.02, fim2) * rampa(abs(p[0]), .15, .22))
    mod(tun, 'SUBSURF', levels=1, render_levels=1)
    aplica(tun)
    pino = tun.vertex_groups.new(name='pino')
    for v in tun.data.vertices:
        k = max(1 - rampa(v.co.z, 1.10, 1.17), rampa(v.co.z, 1.46, 1.50) * (1 - rampa(abs(v.co.x), .14, .19)))
        if k > .01:
            pino.add([v.index], k, 'REPLACE')
    marca(tun, '_borda', lambda p, i: (fim2 - braco(p)) / .20 if abs(p[0]) > .17 else 1)
    simula(tun, [todo], 26, 'pino', encolhe=-.055, rigidez=7, flexao=.25)
    tun.vertex_groups.remove(tun.vertex_groups['pino'])
    assenta(tun, arvore(man1), .007, 2, .3, lambda p: braco(p) > .03 and abs(p[0]) > .20)
    tronco = copia(todo, 'Tronco')              # corpo sem os braços, para os raios não baterem nas mãos
    apara(tronco, lambda c: abs(c.x) > (.27 if c.z < 1.3 else 1))
    base = arvore(tun, tronco)                  # superfície usada para apoiar gola, contas e cintos
    apara(tun, lambda c: c.y < 0 and abs(c.x) < (c.z - 1.372) * .62)
    mod(tun, 'DECIMATE', ratio=.55)
    aplica(tun)
    P['tunica'] = tun
    gola(M, P, base, tun)
    # ---- saia em duas camadas
    pernas = arvore(tronco)
    bpy.data.objects.remove(tronco)
    P['saia_baixo'] = camada(M['Pano'], 'SaiaBaixo', base, pernas, .455, 0., [(0, 4.5, .80), (110, 3, .66), (-120, 3, .62)], 1)
    P['saia'] = camada(M['Marrom'], 'Saia', base, pernas, .525, .016, [(0, 7., .90), (72, 3.5, .74), (-72, 3.5, .74)], 2)
    cintura(M, P, base, tun)
    correia(M, P, base, tun)
    cachecol(M, P, todo, tun)
    # ---- antebraços enfaixados
    for lado, s in (('Left', 1), ('Right', -1)):
        br = copia(man, 'Faixas' + lado, M['Faixa'])
        ini = esp(cotov, s)
        d = esp(ea, s)
        corta(br, ini + d * .055, -d)
        corta(br, esp(punho, s) + d * .012, d)
        corta(br, V((s * .3, 0, 0)), V((-s, 0, 0)))
        suaviza(br, 6)
        infla(br, lambda p: .009)
        herda(br, todo)
        P['braco' + lado] = br
        t = arvore(br)
        rnd = random.Random(3 + s)
        for i in range(7):
            incl = V((rnd.uniform(-.22, .22), rnd.uniform(-.22, .22), rnd.uniform(-.22, .22)))
            c = cinta('FaixaBraco%s%d' % (lado, i), ini + d * (.076 + .0245 * i), d + incl, .036, .0028, t, M['Gola' if i % 3 == 1 else 'Faixa'],
                      .0012 + .0016 * (i % 2), 26, .12, .0015)
            herda(c, br)
            P['faixab%s%d' % (lado, i)] = c
        dm = esp((A['LeftMiddleProximal'] - punho).normalized(), s)
        for i, (av, inc) in enumerate(((.008, .10), (.026, -.16), (.043, .12))):   # voltas na palma
            c = cinta('FaixaMao%s%d' % (lado, i), esp(punho, s) + dm * av, dm + V((0, inc, inc * .4)), .026, .0022, arvore(todo), M['Faixa'], .0012 + .0012 * (i % 2), 26, .075, .001)
            herda(c, todo)
            P['faixam%s%d' % (lado, i)] = c
    # ---- botas e canelas enfaixadas
    for lado, s in (('Left', 1), ('Right', -1)):
        bo = P['bota' + lado] = bota(M, todo, lado, s)
        t = arvore(bo)
        rnd = random.Random(9 + s)
        for i in range(8):
            z = .125 + .031 * i
            c = cinta('FaixaPerna%s%d' % (lado, i), (s * .186, -.005, z), (rnd.uniform(-.20, .20), rnd.uniform(-.1, .22), 1), .040, .003, t,
                      M['Faixa'], .0015 + .002 * (i % 2), 28, .13, .002)
            herda(c, bo)
            P['faixap%s%d' % (lado, i)] = c
    bpy.data.objects.remove(man)
    for o in P.values():
        if o.data.materials[0].name in TECIDO:
            fecha_marcas(o)
    return P


TECIDO = ('Pano', 'PanoBarro', 'La', 'Gola', 'Marrom', 'Cachecol', 'Erva', 'Faixa', 'Corda', 'Papel')


def banda(nome, seg, larg, alvo, folga, mat, passo=.016):
    """Tira de pano sobre a superfície, por pontos (ângulo, altura). UV 'Faixa' = (metros, 0..1)."""
    pts = []
    for (g0, z0), (g1, z1) in zip(seg, seg[1:]):
        n = 8
        for i in range(n):
            t = i / n
            p = bate(alvo, g0 + (g1 - g0) * t, z0 + (z1 - z0) * t)
            if p:
                pts.append(p)
    for _ in range(6):                          # alisa o traçado
        pts = [pts[0]] + [(a + b * 2 + c) / 4 for a, b, c in zip(pts, pts[1:], pts[2:])] + [pts[-1]]
    comp, linhas, ant = 0., [], None
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        q, n, _, _ = alvo.find_nearest(p)
        n = n.normalized()
        l = t.cross(n).normalized()
        comp += (p - ant).length if ant else 0
        ant = p
        lin = []
        for k in range(6):
            a = (k / 5 - .5) * larg
            q2, n2, _, _ = alvo.find_nearest(p + l * a)
            n2 = (n2 + n * 2).normalized()
            lin.append(q2 + n2 * (folga + (.003 if 0 < k < 5 else 0) + .0015 * ruido(p, 22)))
        linhas.append((lin, comp))
    for _ in range(3):                          # evita quinas onde a superfície vira de repente
        for i in range(1, len(linhas) - 1):
            for k in range(6):
                linhas[i][0][k] = (linhas[i - 1][0][k] + linhas[i][0][k] * 2 + linhas[i + 1][0][k]) / 4
    vs = [v for l, _ in linhas for v in l]
    o = objeto(nome, vs, [(i * 6 + k, i * 6 + k + 1, (i + 1) * 6 + k + 1, (i + 1) * 6 + k) for i in range(len(linhas) - 1) for k in range(5)], mat)
    faixa_uv(o, lambda i: (linhas[i // 6][1] / (larg * 4), (i % 6) / 5))
    c, n = o.data.polygons[len(o.data.polygons) // 2].center, o.data.polygons[len(o.data.polygons) // 2].normal
    if n.dot(V((c.x, c.y, 0)) - EIXO) < 0:
        o.data.flip_normals()
    return espessura(o, .005)


def gola(M, P, base, tun):
    """Transpasse da túnica: duas tiras de pano cruzadas no peito."""
    pano = [(-40, 1.10), (-22, 1.225), (0, 1.372), (38, 1.462), (70, 1.505), (120, 1.538), (180, 1.553)]
    for nome, seg, folga in (('GolaD', [(-g, z) for g, z in pano], .0085), ('GolaE', pano, .0135)):
        o = banda(nome, seg, .062, base, folga, M['Gola'])
        herda(o, tun)
        P[nome] = o


def camada(mat, nome, base, pernas, barra, folga, fendas, semente):
    """Saia longa: nasce na cintura, cai com dobras e abre em fendas. Só um lado de pano (material dupla face)."""
    nu, nv = 120, 26
    z0 = 1.045
    raio, linhas = {}, []
    for j in range(nv):
        v = j / (nv - 1)
        for i in range(nu):
            g = -180 + 360 * i / nu
            z = z0 - v * (z0 - barra)
            h = bate(base if z > 1.0 else pernas, g, z)
            corpo = (h - EIXO - V((0, 0, z))).length + (.012 if z > 1.0 else .030) if h else 0
            r = max(corpo, raio[(j - 1, i)] + .0022) if j else corpo
            raio[(j, i)] = r
        for _ in range(4):                      # fecha os vãos entre as pernas
            linha = [raio[(j, i)] for i in range(nu)]
            for i in range(nu):
                raio[(j, i)] = max(linha[i], (linha[i - 1] + linha[(i + 1) % nu]) / 2)
    vs, dist = [], []
    for j in range(nv):
        v = j / (nv - 1)
        for i in range(nu + 1):
            g = -180 + 360 * i / nu
            gr = math.radians(g)
            k = rampa(v, .06, .7)
            dobra = .013 * math.sin(gr * 9 + semente + .8 * math.sin(gr * 2)) + .007 * math.sin(gr * 17 + 2 * semente + v)
            dobra += .012 * ruido((math.sin(gr) * 2, math.cos(gr) * 2, v * 1.2), 1.4, semente)
            z = z0 - v * (z0 - barra) + .012 * math.sin(gr * 3 + semente) * v
            r = raio[(j, i % nu)] + folga * rampa(v, 0, .12) + dobra * k + .030 * v
            vs.append(EIXO + dirh(g) * r + V((0, 0, z)))
            d = z - barra + .0
            for c, ab, topo in fendas:
                if z < topo:
                    d = min(d, (abs(g - c) - ab * rampa(z, topo, topo - .25) * .5) * math.radians(1) * r * 1.6)
            dist.append(d)
    n = nu + 1
    fs = []
    for j in range(nv - 1):
        for i in range(nu):
            q = (j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i)
            if max(dist[a] for a in q) > 0:
                fs.append(q)
    o = objeto(nome, vs, fs, mat)
    arruma(o)
    if sum(p.normal.dot(V((p.center.x, p.center.y, 0)) - EIXO) for p in o.data.polygons) < 0:
        o.data.flip_normals()
    pesa(o, [peso_saia(v.co) for v in o.data.vertices])
    marca(o, '_borda', lambda p, i: dist[i] / .20)
    faixa_uv(o, lambda i: (math.radians(-180 + 360 * (i % n) / nu) * .30 / .30, (vs[i].z - barra - .055) / .22))
    return o


def peso_saia(p):
    """Mistura quadril -> ossos da saia pela altura e pelo ângulo."""
    t = rampa(p[2], 1.02, .90)
    d = {'Hips': 1 - t}
    if t > 0:
        g = rad(p)
        n = len(SAIA_ANG)
        ang = [a % 360 for a in SAIA_ANG]
        g %= 360
        for i in range(n):
            a, b = ang[i], ang[(i + 1) % n]
            vao = (b - a) % 360
            x = (g - a) % 360
            if x <= vao:
                f = rampa(x, 0, vao)
                viz = ((i, 1 - f), ((i + 1) % n, f))
                break
        k = next((j for j in range(3) if p[2] > SAIA_Z[j + 1]), 2)
        f = min(1., max(0., (SAIA_Z[k] - p[2]) / (SAIA_Z[k] - SAIA_Z[k + 1])))
        mist = {k: 1.}
        if f < .4 and k > 0:
            mist = {k: .5 + f / .8, k - 1: .5 - f / .8}
        elif f > .6 and k < 2:
            mist = {k: .5 + (1 - f) / .8, k + 1: .5 - (1 - f) / .8}
        for i, w in viz:
            for kk, m in mist.items():
                if w * m * t > .004:
                    d['Saia%d_%d' % (i, kk)] = w * m * t
    return d


def ossos_saia(saia):
    t = arvore(saia)
    out = []
    for i, g in enumerate(SAIA_ANG):
        pts = []
        for z in SAIA_Z:
            h = None
            for dg in (0, 6, -6, 12, -12, 20, -20):
                h = h or bate(t, g + dg, max(z, .54))
            r = (h - EIXO - V((0, 0, max(z, .54)))).length if h else .22
            pts.append(EIXO + dirh(g) * (r + (.015 if z < .54 else 0)) + V((0, 0, z)))
        for k in range(3):
            out.append(('Saia%d_%d' % (i, k), 'Hips' if k == 0 else 'Saia%d_%d' % (i, k - 1), pts[k], pts[k + 1]))
    return out


def corda(nome, pts, r, mat, fechado=False, torcao=5.2):
    """Corda de três pernas torcidas."""
    ac = [0.]
    for a, b in zip(pts, pts[1:]):
        ac.append(ac[-1] + (V(b) - V(a)).length)
    return tubo(nome, pts, r, mat, 9, fechado, lambda i, g: .80 + .32 * abs(math.cos(1.5 * g + ac[i] / r * torcao / 6)))


def volta(alvo, z, folga, n=110, g0=-180, g1=180):
    """Laço em volta do corpo: z(ângulo em graus) dá a altura."""
    pts = []
    for i in range(n):
        g = g0 + (g1 - g0) * i / n
        h = bate(alvo, g, z(g))
        pts.append([g, z(g), (h - EIXO - V((0, 0, z(g)))).length if h else 0])
    m = len(pts)
    for _ in range(25):
        rs = [p[2] for p in pts]
        for i in range(m):
            pts[i][2] = max(rs[i], (rs[i - 1] + rs[(i + 1) % m]) / 2 * .9995)
    return [EIXO + dirh(g) * (r + folga) + V((0, 0, zz)) for g, zz, r in pts]


def cintura(M, P, base, tun):
    fora = arvore(tun, P['saia'])

    def poe(k, o, fonte=tun, rigido=False):
        herda(o, fonte, rigido)
        P[k] = o
        return o
    # faixa larga de pano em voltas
    for i, (z, inc, larg) in enumerate(((1.050, .06, .050), (1.092, -.07, .048), (1.075, .02, .044), (1.125, .05, .040))):
        poe('faixa%d' % i, cinta('Cinta%d' % i, (0, 0, z), (inc, .08 + inc * .4, 1), larg, .0035, fora, M['Faixa'], .003 + .0022 * i, 72, .6, .003))
    f2 = arvore(tun, P['saia'], *[P['faixa%d' % i] for i in range(4)])
    r = .0082
    poe('corda1', corda('Corda1', volta(f2, lambda g: 1.108 - .010 * math.cos(math.radians(g)), r * .8), r, M['Corda'], True))
    poe('corda2', corda('Corda2', volta(f2, lambda g: 1.066 + .012 * math.sin(math.radians(g)), r * .8), r, M['Corda'], True))
    poe('corda3', corda('Corda3', volta(f2, lambda g: 1.005 - .040 * math.sin(math.radians(g + 60)) ** 2 - .02 * rampa(g, 0, 90), r), r * .85, M['Corda'], True), P['saia'])
    f3 = arvore(tun, P['saia'], P['corda1'], P['corda2'], *[P['faixa%d' % i] for i in range(4)])
    # nó e pontas com franja, frente e costas
    for j, (g, zs) in enumerate(((7, (.76, .84)), (172, (.80, .87)))):
        c = bate(f3, g, 1.087) + dirh(g) * .012
        l = V((0, 0, 1)).cross(dirh(g)).normalized()
        no = [c + l * .020 * math.sin(2 * a) + V((0, 0, .022 * math.cos(3 * a))) + dirh(g) * .009 * math.sin(3 * a + 1) for a in [2 * math.pi * i / 40 for i in range(40)]]
        poe('no%d' % j, corda('No%d' % j, no, .0078, M['Corda'], True), tun, True)
        for i, zf in enumerate(zs):
            pts = []
            for k in range(22):
                t = k / 21
                z = 1.080 + (zf - 1.080) * t
                gg = g + (i - .5) * 7 + 2.2 * math.sin(t * 5 + i * 2)
                h = bate(f3, gg, z) or bate(f3, gg + 9, z) or pts[-1]
                rr = (h - EIXO - V((0, 0, h.z))).length
                rr = max(rr, ((pts[-1] - EIXO - V((0, 0, pts[-1].z))).length - .010) if pts else 0)
                pts.append(EIXO + dirh(gg) * (rr + .010 * (1 if not pts else 0) + (0 if pts else 0)) + V((0, 0, z)))
            pts = [p + dirh(g) * .009 for p in pts]
            poe('ponta%d%d' % (j, i), corda('Ponta%d%d' % (j, i), pts, .0072, M['Corda']), P['saia'])
            fim = pts[-1]
            fr = tubo('Franja%d%d' % (j, i), [fim + V((0, 0, .016 - .011 * k)) for k in range(8)], [.0085, .0125, .0100, .0125, .0140, .0150, .0165, .0150],
                      M['Corda'], 12, False, lambda a, b: 1 + .16 * math.cos(b * 6))
            poe('franja%d%d' % (j, i), fr, P['saia'])
    # plaquinhas entalhadas, ervas e bolsas
    pendura(M, P, f3, -14, .925)
    pendura(M, P, f3, -8, .895)
    pendura(M, P, f3, 24, .915)
    ervas(M, P, f3, -27)
    bolsa(M, P, f3, tun, -66, .985, (.135, .062, .145))
    bolsa(M, P, f3, tun, 128, .990, (.105, .052, .110))
    saquinho(M, P, f3, tun, 44)


def bolsa(M, P, alvo, tun, g, z, tam):
    """Bolsa de couro presa no cinto, com aba e passador."""
    d = dirh(g)
    l = V((0, 0, 1)).cross(d).normalized()
    c = (bate(alvo, g, z) or bate(alvo, g, z + .03)) + d * (tam[1] * .5 + .002)
    def corpo(q):
        k = 1 - .16 * rampa(q.z, -.1, 1)
        return V((q.x * k * (1 - .10 * abs(q.z) ** 3), q.y * (1 + .22 * (1 - q.z) * (1 - q.x * q.x) if q.y > 0 else 1), q.z - .10 * q.x * q.x * (q.z < 0)))
    def aba(q):
        return V((q.x, q.y + .30 * (1 - q.z) * (1 - .5 * q.x * q.x) * (q.y > 0), q.z + .55 * q.x * q.x * (q.z < 0)))
    ei = (l, d, V((0, 0, 1)))
    itens = [caixa('Bolsa%d' % g, c, ei, tam, M['Couro'], .008, corpo),
             caixa('Aba%d' % g, c + d * .006 + V((0, 0, tam[2] * .27)), ei, (tam[0] * 1.04, tam[1] * 1.10, tam[2] * .56), M['CouroEscuro'], .006, aba),
             caixa('Passador%d' % g, c + d * (tam[1] * .74) + V((0, 0, -tam[2] * .06)), ei, (.017, .008, .056), M['Couro'], .002)]
    for i, x in enumerate((-.32, .32)):
        itens.append(caixa('Alca%d_%d' % (g, i), c + l * (tam[0] * x) - d * (tam[1] * .46) + V((0, 0, tam[2] * .52)), ei, (.020, .010, .060), M['Couro'], .003))
    for o in itens:
        herda(o, tun, True)
        P[o.name] = o


def saquinho(M, P, alvo, tun, g):
    d = dirh(g)
    c = (bate(alvo, g, .965) or bate(alvo, g, 1.0)) + d * .036
    n, perfil = 16, ((.0, -.052), (.026, -.050), (.040, -.034), (.043, -.012), (.036, .012), (.020, .030), (.013, .038), (.021, .050), (.024, .060), (.010, .054))
    vs = [c + V((math.cos(2 * math.pi * k / n), math.sin(2 * math.pi * k / n), 0)) * r * (1 + (.10 * math.cos(6 * math.pi * k / n * 2) if z > .0 else .02)) + V((0, 0, z)) for r, z in perfil for k in range(n)]
    o = objeto('Saquinho', vs, [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(perfil) - 1) for k in range(n)], M['CouroBota'])
    arruma(o)
    no = tubo('NoSaquinho', [c + V((.0155 * math.cos(a), .0155 * math.sin(a), .038 + .002 * math.sin(a))) for a in [2 * math.pi * i / 20 for i in range(20)]], .0035, M['Corda'], 6, True)
    fio = tubo('FioSaquinho', [c + V((0, 0, .040)) - d * .012, c + V((0, 0, .075)) - d * .024, c + V((0, 0, .115)) - d * .024], .0030, M['Corda'], 5)
    for q in (o, no, fio):
        herda(q, tun, True)
        P[q.name] = q


def ervas(M, P, alvo, g):
    """Maço de ervas secas amarrado de ponta-cabeça."""
    rnd = random.Random(4)
    d = dirh(g)
    l = V((0, 0, 1)).cross(d).normalized()
    c = (bate(alvo, g, 1.0) or bate(alvo, g, 1.06)) + d * .022
    vs, fs = [], []
    for i in range(15):
        ab, fr = rnd.uniform(-1, 1), rnd.uniform(-.2, 1)
        comp = rnd.uniform(.13, .20)
        pts = [c + V((0, 0, .035)) - V((0, 0, comp * t)) + l * ab * (.006 + .036 * t ** 1.3) + d * fr * (.004 + .020 * t) for t in [k / 7 for k in range(8)]]
        P['ramo%d' % i] = tubo('Ramo%d' % i, pts, .0011, M['Erva'], 4)
        for k in range(3, 8):
            for s in (1, -1):
                e = (l * s + V((0, 0, -.9)) + d * rnd.uniform(-.3, .8)).normalized()
                w = e.cross(d + l * rnd.uniform(-.6, .6)).normalized()
                q, t, b = pts[k], rnd.uniform(.020, .034), len(vs)
                vs += [q, q + e * t * .5 + w * t * .20, q + e * t - V((0, 0, .004)), q + e * t * .5 - w * t * .20]
                fs.append((b, b + 1, b + 2, b + 3))
    P['folhas'] = objeto('Folhas', vs, fs, M['Erva'])
    P['amarraerva'] = tubo('AmarraErva', [c + V((0, 0, .004)) + (l * math.cos(a) * .0125 + d * math.sin(a) * .0105) for a in [2 * math.pi * i / 18 for i in range(18)]], .0036, M['Corda'], 6, True)
    P['fioerva'] = tubo('FioErva', [c + V((0, 0, .004)) - d * .008, c + V((0, 0, .05)) - d * .014, c + V((0, 0, .085)) - d * .012], .0022, M['Corda'], 5)
    for k in [k for k in P if k.startswith('ramo')] + ['folhas', 'amarraerva', 'fioerva']:
        herda(P[k], P['saia'])


def etiqueta(M, nome, p, g, tam=(.024, .058)):
    d = dirh(g)
    l = V((0, 0, 1)).cross(d).normalized()
    nv = 7
    vs = [p + l * (u - .5) * tam[0] * (1 - .05 * (i % 2)) - V((0, 0, tam[1] * i / (nv - 1))) + d * (.004 * math.sin(i * .9) + .003 * (abs(u - .5) * 2) ** 2)
          for i in range(nv) for u in (0, .5, 1)]
    o = objeto(nome, vs, [(i * 3 + k, i * 3 + k + 1, i * 3 + k + 4, i * 3 + k + 3) for i in range(nv - 1) for k in (0, 1)], M['Papel'])
    if o.data.polygons[0].normal.dot(d) < 0:
        o.data.flip_normals()
    faixa_uv(o, lambda i: ((i % 3) / 2, 1 - (i // 3) / (nv - 1)))
    return espessura(o, .0045)


def pendura(M, P, alvo, g, z):
    """Plaquinha entalhada pendurada na corda da cintura."""
    topo = bate(alvo, g, 1.060) or bate(alvo, g + 6, 1.060)
    h = bate(alvo, g, z) or bate(alvo, g + 8, z) or topo
    raio = lambda q: (q - EIXO - V((0, 0, q.z))).length
    r0, r1 = raio(topo) + .010, max(raio(topo), raio(h)) + .009
    fio = [EIXO + dirh(g) * (r0 + (r1 - r0) * i / 4) + V((0, 0, 1.060 + (z - 1.060) * i / 4)) for i in range(5)]
    for o in (tubo('Fio%d' % g, fio, .0017, M['Corda'], 5), etiqueta(M, 'Placa%d' % g, fio[-1], g)):
        herda(o, P['saia'])
        P[o.name] = o


def correia(M, P, base, tun):
    """Correia de couro atravessada: do ombro direito ao lado esquerdo da cintura."""
    fora = arvore(tun, P['GolaD'], P['GolaE'])
    nn = V((.80, 0, .60)).normalized()
    c = cinta('Correia', V((0, -.012, 1.285)), nn, .044, .005, fora, M['Couro'], .002, 84, .6, .001)
    herda(c, tun)
    P['correia'] = c
    t = arvore(c)
    p = bate(t, -20, 1.385) or bate(t, -14, 1.36)
    n = dirh(-20)
    u = (V((0, 1, 0)).cross(nn))
    u = (u - n * u.dot(n)).normalized()
    v = n.cross(u)
    pts = [p + n * .003 + u * x * .026 + v * y * .031 for x, y in ((-1, -.8), (-1, 0), (-1, .8), (-.8, 1), (0, 1), (.8, 1), (1, .8), (1, 0), (1, -.8), (.8, -1), (0, -1), (-.8, -1))]
    fv = [tubo('Fivela', pts, .0036, M['Metal'], 7, True), tubo('Pino', [p + n * .008 + u * .026, p + n * .009, p + n * .006 - u * .026], .0026, M['Metal'], 6)]
    for o in fv:
        herda(o, c, True)
        P[o.name] = o


def cachecol(M, P, todo, tun):
    """Capuz-cachecol grosso: uma volta que cai sobre os ombros (simulada) e duas voltas no pescoço."""
    nu, nv, vs = 112, 20, []
    for j in range(nv):
        v = j / (nv - 1)
        for i in range(nu):
            g = -180 + 360 * i / nu
            gr = math.radians(g)
            comp = .175 + .050 * math.cos(gr) ** 2 + .035 * max(0, math.cos(gr)) + .012 * math.sin(3 * gr + 1)
            r = .082 + comp * v
            z = 1.590 - .10 * v ** 1.5 + .006 * math.sin(gr * 7) * v
            vs.append(V((0, -.020, z)) + dirh(g) * r)
    fs = [(j * nu + i, j * nu + (i + 1) % nu, (j + 1) * nu + (i + 1) % nu, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu)]
    o = objeto('Cachecol', vs, fs, M['Cachecol'])
    arruma(o)
    if o.data.polygons[len(fs) // 2].normal.z < 0:
        o.data.flip_normals()
    pino = o.vertex_groups.new(name='pino')
    pino.add(list(range(nu * 2)), 1., 'REPLACE')
    marca(o, '_borda', lambda p, i: (1 - (i // nu) / (nv - 1)) * .21 / .20)
    simula(o, [todo, tun, P['GolaD'], P['GolaE'], P['correia']], 34, 'pino', encolhe=-.045, rigidez=6, flexao=2.5, dist=.007)
    assenta(o, arvore(todo, tun, P['GolaD'], P['GolaE'], P['correia']), .007, 9, .5)
    o.vertex_groups.remove(o.vertex_groups['pino'])
    herda(o, todo)
    P['cachecol'] = o
    for k, (rx, ry, z, cai, r, y) in enumerate(((.108, .116, 1.532, .040, .030, -.030), (.086, .098, 1.562, .030, .026, -.026))):
        pts = []
        for i in range(72):
            g = 2 * math.pi * i / 72
            pts.append(V((rx * math.sin(g), y - ry * math.cos(g), z - cai * math.cos(g) + .006 * math.sin(2 * g + k * 2))))
        t = tubo('Volta%d' % k, pts, r, M['Cachecol'], 20, True,
                 lambda i, a, k=k: 1 + .13 * math.sin(4 * a + 2 * math.sin(2 * math.pi * i / 72 * 2 + k)) + .07 * math.sin(7 * a - 2 * math.pi * i / 72 * 3) + .06 * math.sin(2 * math.pi * i / 72 * 5 + k))
        herda(t, todo)
        P['volta%d' % k] = t
