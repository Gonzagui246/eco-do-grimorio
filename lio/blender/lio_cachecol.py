"""Cachecol do Lio: pano grosso que abraça o pescoço, cai em dobras fundas no peito e termina rasgado sobre os ombros.

Usado por lio_rosto.py. As dobras são desenhadas (a simulação de pano amassava como papel): a base segue a túnica por
raios que saem do peito, e cada dobra é uma onda com a crista caída, mais funda na frente.
"""
import math
import os
import sys
import time

import bmesh
import bpy
import numpy as np
from mathutils import Vector as V, noise
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import lio_modelo as L  # noqa: E402
import lio_textura as T  # noqa: E402
from PIL import Image  # noqa: E402

NU, NV = 264, 78                   # colunas em volta, linhas do pescoço à barra
CENTRO = V((0, -.030, 1.40))      # de onde saem os raios que acham a túnica
EIXO = -.036                      # y do meio do pescoço
TAM = (2048, 1024)
TEX = os.path.join(AQUI, 'texturas')
PANO = os.path.join(AQUI, 'casa', 'polyhaven', 'texturas', 'hessian_230_1k')


def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pecas(me):
    """Número da peça solta de cada vértice."""
    n = len(me.vertices)
    e = np.empty(len(me.edges) * 2, np.int32)
    me.edges.foreach_get('vertices', e)
    e = e.reshape(-1, 2)
    r = np.arange(n)
    while True:
        m = np.minimum(r[e[:, 0]], r[e[:, 1]])
        q = r.copy()
        np.minimum.at(q, e[:, 0], m)
        np.minimum.at(q, e[:, 1], m)
        q = q[q]
        if (q == r).all():
            return r
        r = q


def tira_velho(tec):
    """Tira do tecido o cachecol antigo (uma argola e duas voltas)."""
    r = pecas(tec.data)
    c = L.coords(tec)
    fora = np.zeros(len(r), bool)
    for u, k in zip(*np.unique(r, return_counts=True)):
        if k in (2240, 1440) and c[r == u][:, 2].max() > 1.60:
            fora |= r == u
    if fora.any():
        bm = bmesh.new()
        bm.from_mesh(tec.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if fora[v.index]], context='VERTS')
        bm.to_mesh(tec.data)
        bm.free()
    return int(fora.sum())


def _apoio(tec, pele, couro):
    """Superfície que o cachecol abraça: a túnica e a base do pescoço."""
    r, c = pecas(tec.data), L.coords(tec)
    tun = max(np.unique(r), key=lambda u: (r == u).sum())
    vs, fs = [], []
    rc, cc = pecas(couro.data), L.coords(couro)
    corr = max(np.unique(rc), key=lambda u: cc[rc == u][:, 2].max())
    for o, ok in ((tec, r == tun), (couro, rc == corr), (pele, None)):
        q = L.coords(o)
        if ok is None:
            ok = (q[:, 2] > 1.42) & (q[:, 2] < 1.575) & (np.abs(q[:, 0]) < .13) & (q[:, 1] > -.115)
        k = len(vs)
        vs += [V(v) for v in q]
        fs += [[k + i for i in f.vertices] for f in o.data.polygons if all(ok[i] for i in f.vertices)]
    return BVHTree.FromPolygons(vs, fs)


def _suave(a, su, sv):
    """Média gaussiana: dá a volta em u, espelha em v."""
    for eixo, s in ((1, su), (0, sv)):
        if s <= 0:
            continue
        n = int(s * 3) + 1
        k = np.exp(-.5 * (np.arange(-n, n + 1) / s) ** 2)
        k /= k.sum()
        b = np.concatenate([a[:, -n:], a, a[:, :n]], 1) if eixo else np.concatenate([a[n:0:-1], a, a[-2:-n - 2:-1]], 0)
        a = np.stack([np.apply_along_axis(lambda q: np.convolve(q, k, 'valid'), eixo, b[..., i]) for i in range(a.shape[2])], -1)
    return a


def _normais(p):
    du = np.roll(p, -1, 1) - np.roll(p, 1, 1)
    dv = np.gradient(p, axis=0)
    n = np.cross(dv, du)
    n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-9
    t = dv / (np.linalg.norm(dv, axis=2, keepdims=True) + 1e-9)
    return n, t


def _nz(a, b, c):
    f = lambda x, y, z: noise.noise(V((x, y, z)))
    return np.vectorize(f)(a, b, c)


def desce_fivela(couro, quanto=.125):
    """A fivela da correia sai de baixo do cachecol: escorrega pela correia."""
    if 'fivela' in couro.data:
        return
    r, c = pecas(couro.data), L.coords(couro)
    corr = max(np.unique(r), key=lambda u: c[r == u][:, 2].max())
    f = c[(r == corr) & (c[:, 1] < -.05)]                     # a parte da frente da correia
    for u in np.unique(r):
        q = r == u
        if u == corr or c[q][:, 2].min() < 1.30 or c[q][:, 2].max() > 1.45:
            continue
        z = c[q][:, 2].mean()
        meio = lambda h: f[np.abs(f[:, 2] - h) < .022].mean(0)
        c[q] += meio(z - quanto) - meio(z)
    L.grava(couro, c)
    couro.data['fivela'] = 1


def forma(tec, pele, couro):
    """Devolve os pontos (NV, NU, 3) e a sombra das dobras (0 fundo, 1 crista)."""
    bvh = _apoio(tec, pele, couro)
    g = np.arange(NU) * 2 * math.pi / NU                  # 0 = frente
    fr, tr = np.clip(np.cos(g), 0, 1), np.clip(-np.cos(g), 0, 1)
    P = np.zeros((NV, NU, 3))
    for i in range(NU):
        dx, dy = math.sin(g[i]), -math.cos(g[i])
        zt = 1.598 - .056 * fr[i] ** 1.4 + .030 * tr[i]
        rt = .098 + .010 * fr[i]
        linha = [V((dx * rt, EIXO + dy * rt * 1.05, zt))]
        baixo = math.radians(9 - 37 * fr[i] ** 1.5 - 19 * tr[i] ** 1.5)
        for k in range(26):
            e = math.radians(60) + (baixo - math.radians(60)) * k / 25
            d = V((dx * math.cos(e), dy * math.cos(e), math.sin(e)))
            o, longe = CENTRO.copy(), None
            for _ in range(8):
                h, _, _, _ = bvh.ray_cast(o, d, .34)
                if h is None or (h - CENTRO).length > .30:
                    break
                longe, o = h, h + d * .0008
            if longe is not None:
                folga = .010 + .024 * max(0, 1 - k / 7.) ** 1.2
                linha.append(longe + d * folga)
        a = np.array(linha)
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(a, axis=0), axis=1))])
        q = np.linspace(0, s[-1], NV)
        P[:, i] = np.stack([np.interp(q, s, a[:, j]) for j in range(3)], -1)
    P = _suave(P, 5., 3.5)
    N, D = _normais(P)
    if (N[NV // 2, 0, 1]) > 0:
        N = -N
    v = np.linspace(0, 1, NV)[:, None] * np.ones((1, NU))
    G = np.ones((NV, 1)) * g[None]
    x, y = np.cos(G), np.sin(G)
    F, B = np.clip(x, 0, 1), np.clip(-x, 0, 1)
    # dobras grandes: mais voltas na frente, onde o pano sobra e cai em U
    voltas = 2.55 + 1.05 * F ** 1.2 + .15 * B
    torto = .34 * _nz(x * 1.1 + 3, y * 1.1, v * 1.3) + .13 * _nz(x * 2.6, y * 2.6 + 7, v * 3.)
    fase = voltas * v ** .88 + torto - .04
    # capuz caído nas costas: uma bolsa de pano com dobras em U, uma dentro da outra
    a = G - math.pi                                       # 0 = meio das costas
    capuz = np.exp(-(np.abs(a) / .92) ** 4)
    fase_c = 3.1 * (v - .20 * np.cos(np.clip(a * 1.15, -math.pi / 2, math.pi / 2))) + .10 * _nz(x * 2 + 5, y * 2, v * 2)
    fase = fase * (1 - capuz) + fase_c * capuz
    onda = .5 + .5 * np.cos(2 * math.pi * fase)
    crista = onda ** .62
    env = rampa(v, -.10, .16) * (1 - .80 * rampa(v, .58, .97))
    bolsa = capuz * np.sin(math.pi * np.clip((v - .08) / .70, 0, 1)) ** .8
    vary = .82 + .42 * _nz(x * 1.7, y * 1.7 + 3, v * 2.2 + 5)
    A = (.0190 + .0150 * F ** 1.2 - .0030 * B) * env * vary
    P2 = P + N * (A * crista + .017 * bolsa)[..., None] + D * (A * 1.20 * onda ** 1.5 + .022 * bolsa)[..., None]
    # dobras menores em diagonal e ondas soltas perto da barra
    N2, _ = _normais(P2)
    if N2[NV // 2, 0, 1] > 0:
        N2 = -N2
    diag = np.abs(np.sin(G * 6.5 + v * 7 + 2.2 * _nz(x * 1.5, y * 1.5, v * 2.)))
    fina = (1 - diag) ** 2.2 * (.35 + .65 * np.clip(_nz(x * 2.2 + 9, y * 2.2, v * 3) + .5, 0, 1))
    barra = rampa(v, .62, 1.)
    solto = np.sin(G * 11 + 2.5 * _nz(x * 1.3, y * 1.3 + 2, 0 * v)) * .5 + .5
    P2 += N2 * (.0062 * fina * (.35 + .65 * env) + .0085 * barra * solto * (.6 + .8 * _nz(x * 2, y * 2, v * 0 + 4)))[..., None]
    P2 = _suave(P2, .8, .7)
    # nada atravessa a túnica (o empurrão é espalhado para não fazer degrau)
    falta = np.zeros((NV, NU, 1))
    for j in range(4, NV):
        for i in range(NU):
            q = V(P2[j, i])
            h, n, _, dist = bvh.find_nearest(q)
            if h is None:
                continue
            fora = V(N[j, i])
            if n.dot(fora) < 0:
                n = -n
            alto = (q - h).dot(n)
            if dist < .05:
                falta[j, i] = max(0., .0065 - alto)
    largo = falta.copy()
    for _ in range(3):
        largo = np.maximum(falta, _suave(largo, 2.2, 1.6))
    P2 += N * _suave(largo, 1.2, 1.)
    luz = np.clip(crista * env + (1 - env) * .8, 0, 1) * (1 - .25 * fina * env)
    return P2, luz, v


def tira_coberto(o, P):
    """Apaga da roupa o que o cachecol esconde: não atravessa o pano e pesa menos."""
    k = NV - 9                                              # deixa sobra de roupa por baixo da barra
    vs = [V(q) for q in P[:k].reshape(-1, 3)]
    fs = [(j * NU + i, j * NU + (i + 1) % NU, (j + 1) * NU + (i + 1) % NU, (j + 1) * NU + i) for j in range(k - 1) for i in range(NU)]
    bvh = BVHTree.FromPolygons(vs, fs)
    c = L.coords(o)
    some = np.zeros(len(c), bool)
    for i in np.nonzero((c[:, 2] > 1.28) & (c[:, 2] < 1.62) & (np.abs(c[:, 0]) < .30))[0]:
        d = V(c[i]) - CENTRO
        if d.length > .02:
            h = bvh.ray_cast(CENTRO, d.normalized(), .5)[0]
            some[i] = h is not None and (h - CENTRO).length > d.length - .012
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(some[v.index] for v in f.verts)], context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    print('coberto:', o.name, int(some.sum()), 'vértices')


def _malha(P):
    """Pano com avesso: a gola entra e desce por dentro, a barra vira a ponta."""
    n, _ = _normais(P)
    if n[NV // 2, 0, 1] > 0:
        n = -n
    eixo = np.zeros_like(P[0])
    eixo[:, 1] = EIXO
    dentro = eixo - P[0]
    dentro[:, 2] = 0
    dentro /= np.linalg.norm(dentro, axis=1, keepdims=True)
    gola = [P[0] + dentro * a + np.array((0, 0, b)) for a, b in ((.026, -.052), (.019, -.030), (.012, -.012), (.0055, -.0018))]
    linhas = np.concatenate([np.array(gola), P], 0)
    return linhas


def pinta(luz, v):
    """Textura do pano de uma volta inteira: trama escaneada, tinta marrom, fundo das dobras escuro e barra desfiada no alfa."""
    W, H = TAM
    def lado(arq):
        a = np.asarray(Image.open(os.path.join(PANO, arq + '.jpg')).convert('RGB'), np.float32) / 255
        ladr = 205                                        # 1 azulejo = 13 cm de pano
        im = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((ladr, ladr), Image.LANCZOS), np.float32) / 255
        return np.tile(im, (H // ladr + 1, W // ladr + 1, 1))[:H, :W]
    c, n, o = lado('cor'), lado('normal'), lado('orm')
    au = lambda m: np.asarray(Image.fromarray(m.astype(np.float32)).resize((W, H), Image.BICUBIC))
    k = len(luz)
    sombra = au(np.concatenate([np.full((4, NU), .25), luz], 0))
    vv = au(np.concatenate([np.full((4, NU), 0.), v], 0))
    cinza = c.mean(2)
    cinza = (cinza / cinza.mean()) ** 1.25
    rng = np.random.default_rng(7)
    def nuvem(esc):
        q = rng.random((max(2, H // esc), max(2, W // esc))).astype(np.float32)
        q[:, -1] = q[:, 0]
        return np.asarray(Image.fromarray(q).resize((W, H), Image.BICUBIC))
    m = .5 * nuvem(220) + .3 * nuvem(90) + .2 * nuvem(24)
    base = np.array((.050, .034, .025))[None, None] * (1 - m[..., None]) + np.array((.108, .070, .048))[None, None] * m[..., None]
    gasto = np.clip((sombra - .72) * 3, 0, 1) * np.clip(nuvem(40) * 1.6 - .5, 0, 1)
    cor = base * cinza[..., None] * (1 + .55 * gasto[..., None])
    pe = np.clip((vv - .80) / .2, 0, 1)
    cor *= (1 - .38 * pe * (.4 + .6 * nuvem(30)))[..., None]
    cor *= (.26 + .74 * np.clip(sombra, 0, 1) ** .9)[..., None]
    # barra: rasgos largos, dentes pequenos e fios soltos
    x = np.arange(W)
    nos = np.sort(rng.random(58)) * W
    alt = np.where(np.arange(58) % 2 == 0, rng.random(58) * .25, .45 + .55 * rng.random(58))       # dentes: ponta, rasgo, ponta
    f1 = np.interp(x, nos, alt, period=W)
    f2 = np.interp(x, np.linspace(0, W, 301), np.append(rng.random(300), 0), period=W)
    fim = H * (1 - .030 - .082 * f1 - .020 * f2)
    yy = np.arange(H)[:, None]
    alfa = (yy < fim[None]).astype(np.float32)
    # costura da barra: um pesponto torto, dois dedos acima do rasgo mais fundo
    linha = H * (.868 + .006 * np.sin(x * 2 * np.pi * 5 / W) + .004 * np.sin(x * 2 * np.pi * 17 / W))
    dist = np.abs(yy - linha[None])
    ponto = (((x + 3 * np.sin(x * .05)) % 19) < 11)[None]
    sulco = np.exp(-(dist / 5.) ** 2)
    cor *= (1 - .42 * sulco)[..., None]
    fio_c = (dist < 1.9) & ponto
    cor = np.where(fio_c[..., None], np.array((.165, .122, .082))[None, None] * (.75 + .5 * m[..., None]), cor)
    fio = np.zeros(W)
    for _ in range(620):
        a = rng.integers(0, W)
        larg = rng.integers(1, 3)
        fio[a:a + larg] = np.maximum(fio[a:a + larg], rng.random() ** 1.5 * .075 * H + 3)
    alfa = np.maximum(alfa, ((yy >= fim[None]) & (yy < (fim + fio)[None])).astype(np.float32))
    srgb = np.where(cor <= .0031308, cor * 12.92, 1.055 * np.clip(cor, 1e-6, None) ** (1 / 2.4) - .055)
    saida = {q: os.path.join(TEX, 'Cachecol_%s.%s' % (q, e)) for q, e in (('cor', 'png'), ('normal', 'jpg'), ('orm', 'jpg'))}
    im = np.concatenate([srgb, alfa[..., None]], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(saida['cor'])
    Image.fromarray((np.clip(n, 0, 1) * 255 + .5).astype(np.uint8)).save(saida['normal'], quality=93)
    orm = np.stack([.35 + .65 * np.clip(sombra, 0, 1), np.clip(.80 + .18 * o[..., 1], 0, 1), np.zeros((H, W))], -1)
    Image.fromarray((np.clip(orm, 0, 1) * 255 + .5).astype(np.uint8)).save(saida['orm'], quality=93)
    return saida


def faz(tec, pele, couro, arm=None):
    """Tira o cachecol antigo do tecido e veste o novo, com material próprio e pesos da túnica."""
    tira_velho(tec)
    desce_fivela(couro)
    P, luz, v = forma(tec, pele, couro)
    linhas = _malha(P)
    nl = len(linhas)
    vs = [V(q) for q in linhas.reshape(-1, 3)]
    fs = [(j * NU + i, (j + 1) * NU + i, (j + 1) * NU + (i + 1) % NU, j * NU + (i + 1) % NU) for j in range(nl - 1) for i in range(NU)]
    velho = bpy.data.objects.get('LioCachecol')
    if velho:
        bpy.data.objects.remove(velho)
    mat = bpy.data.materials.get('LioCachecol')
    if mat:
        bpy.data.materials.remove(mat)
    o = L.objeto('LioCachecol', vs, fs, T.final('LioCachecol', pinta(luz, v), alfa=True))
    uv = o.data.uv_layers.new(name='UVMap').data
    for f in o.data.polygons:
        for li in f.loop_indices:
            j, i = divmod(o.data.loops[li].vertex_index, NU)
            if i == 0 and f.index % NU == NU - 1:
                i = NU
            uv[li].uv = (i / NU, 1 - j / (nl - 1))
    for f in o.data.polygons:
        f.use_smooth = True
    # pesos: os da túnica, com o braço puxando menos e a gola acompanhando o pescoço
    L.herda(o, tec)
    tira_coberto(tec, P)
    tira_coberto(couro, P)
    w = L.le_pesos(o)
    novo = []
    for i, d in enumerate(w):
        d = dict(d)
        for l in ('Left', 'Right'):
            b = d.pop(l + 'UpperArm', 0) + d.pop(l + 'LowerArm', 0)
            if b:
                d[l + 'UpperArm'] = b * .50
                d[l + 'Shoulder'] = d.get(l + 'Shoulder', 0) + b * .50
        k = .45 * float(1 - rampa(np.float64(i // NU), 2, 26))
        d = {n: x * (1 - k) for n, x in d.items()}
        d['Neck'] = d.get('Neck', 0) + k
        novo.append(d)
    L.pesa(o, novo)
    if arm:
        o.parent = arm
        o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    return o


if __name__ == '__main__':
    bpy.ops.wm.open_mainfile(filepath=os.path.join(AQUI, 'lio.blend'))
    t = time.time()
    ob = bpy.data.objects
    o = faz(ob['LioTecido'], ob['LioPele'], ob['LioCouro'])
    print('cachecol em %.0f s: %d faces, z de %.3f a %.3f' % (time.time() - t, len(o.data.polygons), min(v.co.z for v in o.data.vertices), max(v.co.z for v in o.data.vertices)))
    bpy.ops.wm.save_as_mainfile(filepath=sys.argv[-1], copy=True)
