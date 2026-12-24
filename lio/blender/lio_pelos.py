"""Cabelo grisalho meio preso, barba curta e sobrancelhas: tiras com textura de fios."""
import math
import random

from mathutils import Vector as V

from lio_modelo import A, B, SOLA, arvore, da_base, objeto, pesa, rampa, tubo

OLHO_Z = A['LeftEye'].z
TOPO = 1.80 + SOLA
BARBA = .013                                    # comprimento no queixo (m)
COQUE = V((0, .078, TOPO - .026))


def altura_cabelo(fi):
    """Linha do cabelo (0 = olhos, 1 = topo) pelo ângulo em volta da cabeça (0 = testa)."""
    pts = ((0, .66), (28, .72), (48, .62), (62, .36), (80, .20), (98, .16), (112, -.12), (135, -.52), (180, -.62))
    for (a, x), (b, y) in zip(pts, pts[1:]):
        if fi <= b:
            return x + (y - x) * (fi - a) / (b - a)
    return pts[-1][1]


def azimute(p):
    return math.degrees(math.atan2(abs(p.x), -(p.y + .055)))


def zona_barba(p):
    """0..1: quanto a pele nesse ponto tem barba."""
    fi, bz = azimute(p), B['Jaw'].z
    boca = OLHO_Z - .066
    topo = boca + .016 + (.040 * rampa(fi, 45, 80))
    k = rampa(p.z, topo + .006, topo - .006) * rampa(p.z, bz - .050, bz - .022) * (1 - rampa(fi, 86, 98))
    if abs(p.x) < .024 and abs(p.z - boca + .002) < .0100:
        k = 0
    if abs(p.x) > .017 and p.z > boca + .010 and fi < 32:
        k *= .3
    if abs(p.x) < .017 and p.z > boca + .024:
        k = 0
    return k


def pontos(o, n, dens, semente):
    """Sorteia raízes na superfície conforme a densidade."""
    rnd = random.Random(semente)
    tri = []
    for p in o.data.polygons:
        vs = [o.data.vertices[i].co for i in p.vertices]
        d = dens(p.center)
        if d > 0:
            for a, b, c in ((0, 1, 2), (0, 2, 3)) if len(vs) == 4 else ((0, 1, 2),):
                tri.append(((vs[b] - vs[a]).cross(vs[c] - vs[a]).length / 2 * d, vs[a], vs[b], vs[c]))
    passo = sum(t[0] for t in tri) / n
    out, ac, s = [], rnd.random(), 0
    for w, a, b, c in tri:
        s += w / passo
        while ac < s:
            u, v = rnd.random(), rnd.random()
            if u + v > 1:
                u, v = 1 - u, 1 - v
            out.append(a + (b - a) * u + (c - a) * v)
            ac += 1
    rnd.shuffle(out)
    return out


def tiras(nome, lista, mat):
    """lista de (pontos, normais, largura(t), coluna de textura): malha com UV e normais para fora."""
    vs, fs, uvs, ns = [], [], [], []
    for pts, nrm, larg, col in lista:
        b, m = len(vs), len(pts)
        for i in range(m):
            t = (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)]).normalized()
            l = t.cross(nrm[i]).normalized()
            w = larg(i / (m - 1)) / 2
            for s, u in ((-1, 0), (0, .5), (1, 1)):
                vs.append(pts[i] + l * w * s + nrm[i] * (.0018 if s == 0 else 0))
                uvs.append(((col + .04 + u * .92) / 8, 1 - i / (m - 1)))
                ns.append((nrm[i] + l * s * .35).normalized())
        fs += [(b + i * 3 + k, b + i * 3 + k + 1, b + i * 3 + k + 4, b + i * 3 + k + 3) for i in range(m - 1) for k in (0, 1)]
    o = objeto(nome, vs, fs, mat)
    l = o.data.uv_layers.new(name='UVMap').data
    for lp in o.data.loops:
        l[lp.index].uv = uvs[lp.vertex_index]
    o.data.normals_split_custom_set_from_vertices(ns)
    return o


def cresce(p, n, passos, comp, dir0, queda, afasta, cab, rnd, abre=.0, solto=.10):
    """Fio-guia: nasce em p, segue dir0 e vai caindo; nunca entra na cabeça nem na roupa."""
    pts, nrm = [p - n * .002], [n]
    d = dir0.normalized()
    for i in range(1, passos):
        t = i / (passos - 1)
        d = (d + V((0, 0, -1)) * queda * t + V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))) * solto).normalized()
        q = pts[-1] + d * comp / (passos - 1)
        h, hn, _, _ = cab.find_nearest(q)
        alt = afasta * min(1, t * 2.2) + abre * t * t
        if (q - h).dot(hn) < alt:
            q = q + hn * (alt - (q - h).dot(hn))
        d = (q - pts[-1]).normalized()
        nn = hn - d * hn.dot(d)
        pts.append(q)
        nrm.append(nn.normalized() if nn.length > .2 else nrm[-1])
    nrm[0] = nrm[1]
    return pts, nrm


def ate_coque(p, n, cab, rnd, alto):
    """Fio puxado da raiz até o coque, colado na cabeça."""
    pts, nrm = [], []
    fim = COQUE + V((rnd.uniform(-.018, .018), -.012, -.014))
    m = 8
    for i in range(m):
        t = i / (m - 1)
        q = p.lerp(fim, t)
        h, hn, _, _ = cab.find_nearest(q)
        k = alto * min(1, 3 * t) + .010 * rampa(t, .8, 1)
        q = h + hn * k if t < .93 else fim
        pts.append(q if i else p - n * .002)
        nrm.append(hn)
    return pts, nrm


def pelos(M, cabeca, roupas):
    cab = arvore(cabeca, *roupas)
    so_cab = arvore(cabeca)
    rnd = random.Random(11)
    k_z = TOPO - OLHO_Z
    h_de = lambda c: (c.z - OLHO_Z) / k_z
    dens = lambda c: 1. if h_de(c) > altura_cabelo(azimute(c)) and not (azimute(c) < 100 and c.z < OLHO_Z + .02) else 0.
    preso = lambda c: h_de(c) > .40 + .22 * rampa(azimute(c), 70, 150)
    col = lambda: rnd.randrange(0, 5)
    out, lst = [], []
    # parte de cima: puxada para o coque
    for p in pontos(cabeca, 230, lambda c: dens(c) if preso(c) else 0, 1):
        n = so_cab.find_nearest(p)[1]
        pts, nr = ate_coque(p, n, so_cab, rnd, .0035 + .007 * rnd.random())
        lg = .017 + .010 * rnd.random()
        lst.append((pts, nr, lambda t, lg=lg: lg * (1 - .5 * t), col()))
    # parte de baixo: solta até as costas
    for p in pontos(cabeca, 250, lambda c: dens(c) if not preso(c) or h_de(c) < .62 and azimute(c) > 80 else 0, 2):
        n = so_cab.find_nearest(p)[1]
        fi, lado = azimute(p), 1 if p.x > 0 else -1
        d = V((lado * .15, .55, -.85)) + V((rnd.gauss(0, .14), rnd.gauss(0, .10), 0))
        comp = (.105 + .050 * rnd.random()) * (1 - .25 * rampa(fi, 105, 70))
        pts, nr = cresce(p, n, 11, comp, d - n * d.dot(n), .7, .004 + .012 * rnd.random(), cab, rnd, .010 * rnd.random(), .09)
        lg = .017 + .011 * rnd.random()
        lst.append((pts, nr, lambda t, lg=lg: lg * (1 - .5 * t ** 2), col()))
    # fios que escaparam
    for p in pontos(cabeca, 22, lambda c: dens(c) * (1 if azimute(c) < 85 and h_de(c) < altura_cabelo(azimute(c)) + .16 else 0), 5):
        n = so_cab.find_nearest(p)[1]
        d = V((.7 if p.x > 0 else -.7, .1, .1))
        pts, nr = cresce(p, n, 9, .085 + .05 * rnd.random(), d - n * d.dot(n) * .6, .8, .007, cab, rnd, .010)
        lst.append((pts, nr, lambda t: .009 * (1 - .6 * t * t), rnd.randrange(5, 8)))
    # coque: tiras enroladas
    for i in range(26):
        e = V((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, .7))).normalized()
        a = e.orthogonal().normalized()
        b = e.cross(a)
        R, f0 = .019 + .007 * rnd.random(), rnd.uniform(0, 6.3)
        off = e * rnd.uniform(-.010, .010)
        pts, nr = [], []
        for k in range(9):
            g = f0 + 3.9 * k / 8
            d = a * math.cos(g) + b * math.sin(g)
            pts.append(COQUE + V((0, -.004, -.012)) + off + V((d.x * 1.12, d.y, d.z * .85)) * R)
            nr.append((d + off * 8).normalized())
        lst.append((pts, nr, lambda t: .021 * (1 - .3 * abs(2 * t - 1)), col()))
    for i in range(12):                         # pontas que sobram do coque
        g = rnd.uniform(0, 6.3)
        d = V((math.cos(g) * .7, .75, math.sin(g) * .7)).normalized()
        a = COQUE + V((0, -.002, -.012))
        pts = [a + d * (.010 + .052 * t) + V((0, 0, -.030 * t * t)) + V((rnd.gauss(0, .002), 0, rnd.gauss(0, .002))) for t in (0, .25, .5, .75, 1)]
        lst.append((pts, [d.orthogonal().normalized()] * 5, lambda t: .013 * (1 - .4 * t), rnd.randrange(5, 8)))
    o = tiras('Cabelo', lst, M['Pelo'])
    peso_longo(o)
    out.append(o)
    # barba
    lst = []
    boca = OLHO_Z - .066
    for p in pontos(cabeca, 1150, lambda c: zona_barba(c) if c.z < OLHO_Z else 0, 3):
        n = so_cab.find_nearest(p)[1]
        fi = azimute(p)
        if p.z > boca + .006 and fi < 30:                          # bigode
            d, comp, larg = V((1. if p.x > 0 else -1., -.1, -.9)), .021, .0055
        else:
            q = (1 - rampa(fi, 22, 70)) * rampa(p.z, boca + .01, boca - .03)
            d, comp, larg = V((-p.x * 2.5 * q, -.25, -1)), .013 + (BARBA + .012 * rnd.random()) * q, .0065
        d += n * .22 + V((rnd.gauss(0, .16), 0, rnd.gauss(0, .08)))
        pts, nr = cresce(p, n, 7, comp * rnd.uniform(.8, 1.15), d, .30, .002 + .005 * rnd.random(), cab, rnd, .004, .07)
        lst.append((pts, nr, lambda t, lg=larg: lg * (1 - .45 * t), rnd.choice((0, 1, 2, 3, 4, 5, 6, 7))))
    o = tiras('Barba', lst, M['Pelo'])
    w = []
    for v in o.data.vertices:
        k = rampa(v.co.z, OLHO_Z - .058, OLHO_Z - .072) * rampa(azimute(v.co), 85, 40)
        w.append({'Jaw': k, 'Head': 1 - k})
    pesa(o, w)
    out.append(o)
    # sobrancelhas
    lst = []
    for s in (1, -1):
        for i in range(18):
            t = i / 17
            z = OLHO_Z + .0205 + .007 * math.sin(t * 2.3) - .004 * t + rnd.gauss(0, .0012)
            h = so_cab.ray_cast(V((s * (.013 + .040 * t), -.5, z)), V((0, 1, 0)))
            d = V((s * (.35 + t), 0, .75 - 1.35 * t))
            pts, nr = cresce(h[0], h[1], 4, .014, d - h[1] * d.dot(h[1]), .15, .0018, so_cab, rnd, .0015)
            lst.append((pts, nr, lambda q: .0075 * (1 - .3 * q), rnd.randrange(5, 8)))
    o = tiras('Sobrancelhas', lst, M['Pelo'])
    pesa(o, [{'Head': 1.}] * len(o.data.vertices))
    out.append(o)
    # cílios da própria base
    for g in ('helper-l-eyelashes-1', 'helper-l-eyelashes-2', 'helper-r-eyelashes-1', 'helper-r-eyelashes-2'):
        o = da_base('Cilios', g, M['Pelo'])
        l = o.data.uv_layers[0].data
        ys = [v.co.y for v in o.data.vertices]
        for lp in o.data.loops:
            c = o.data.vertices[lp.vertex_index].co
            l[lp.index].uv = ((5.1 + .8 * abs(c.x) / .05) / 8, .55 - .5 * (max(ys) - c.y) / (max(ys) - min(ys)))
        pesa(o, [{'Head': 1.}] * len(o.data.vertices))
        out.append(o)
    return out


def peso_longo(o):
    """Cabelo comprido: a raiz segue a cabeça, as pontas seguem as costas."""
    w = []
    for v in o.data.vertices:
        k = rampa(v.co.z, 1.63, 1.47)
        w.append({'Head': (1 - k), 'Neck': k * (1 - k), 'UpperChest': k * k})
    pesa(o, w)


def adereco(M):
    """Tira de couro que prende o coque."""
    c, e = COQUE + V((0, -.012, -.012)), V((0, .75, .55)).normalized()
    a = e.orthogonal().normalized()
    b = e.cross(a)
    o = tubo('Laco', [c + e * (.004 * math.sin(3 * g)) + (a * math.cos(g) + b * math.sin(g)) * .0165 for g in [4 * math.pi * i / 40 for i in range(40)]], .0030, M['Corda'], 6)
    pesa(o, [{'Head': 1.}] * len(o.data.vertices))
    return {'laco': o}
