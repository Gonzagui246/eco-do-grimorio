"""Cabeça do Lio refeita sobre o lio.blend pronto: traços esculpidos, pele pintada ponto a ponto e cabelo, barba e sobrancelhas fio a fio.

Uso: blender --background --python lio_rosto.py -- [--previa] [--sem-pele] [--sem-fios] [--sem-mpfb]
  --previa   grava só as malhas em assets/characters/lio/previa.glb (rápido, para ver no estúdio de fotos)
Sem --previa grava o lio.blend; depois rode  lio.py -- --so-animacao  para exportar o lio.glb.
A primeira vez guarda a forma original dentro do próprio .blend; rodar de novo parte sempre dela.
"""
import math
import os
import random
import sys

import bmesh
import bpy
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from mathutils import Vector as V  # noqa: E402

import lio_textura as T  # noqa: E402
from lio_textura import Image  # noqa: E402
import lio_modelo as L  # noqa: E402
import lio_pelos as H  # noqa: E402
import lio_cachecol as LC  # noqa: E402
import lio_traje as LT  # noqa: E402

OZ = H.OLHO_Z
TAM = 2048
LARGURA_MAX = .002          # o segundo mapa UV guarda largura / isto
NO = V((0, .046, OZ + .074))          # onde o cabelo é amarrado
CAUDA = V((0, .86, .42)).normalized()
# cores da pele, trocadas por quem usa a mesma pintura em outra pessoa (senhor.py)
TOM = {'pele': (.284, .152, .094), 'barba': (.052, .038, .031), 'cabelo': (.030, .023, .019), 'sobrancelha': (.105, .066, .048), 'ponto': (.055, .040, .033), 'mancha': 1., 'sujo': 1., 'cicatriz': 1.}
rnd = random.Random(31)
sorte = np.random.default_rng(31)


# ------------------------------------------------------------------ forma
def esculpe(p):
    """Deforma o espaço em volta do rosto: queixo largo, nariz reto e forte, sobrancelha pesada, maçãs altas. p: n x 3."""
    p = np.asarray(p, float)
    s, a = np.sign(p[:, 0]), np.abs(p[:, 0])
    P = np.column_stack([a, p[:, 1], p[:, 2]])
    q = p.copy()

    def peso(c, r):
        return np.exp(-(((P - c) / r) ** 2).sum(1))

    def move(c, r, d):
        w = peso(c, r)
        q[:, 0] += s * w * d[0]
        q[:, 1] += w * d[1]
        q[:, 2] += w * d[2]

    def alarga(c, r, k):
        q[:, 0] += peso(c, r) * p[:, 0] * k
    move((.027, -.160, 1.721), (.024, .020, .009), (0, -.0034, -.0016))          # arco da sobrancelha
    move((0, -.158, 1.717), (.011, .016, .011), (0, -.0012, -.0010))
    move((.035, -.152, 1.7115), (.017, .012, .0045), (0, -.0012, -.0028))         # pálpebra mais fechada por cima
    move((0, -.180, 1.656), (.015, .018, .011), (0, .0030, .0052))                # ponta do nariz: mais curta e firme
    alarga((0, -.166, 1.661), (.030, .022, .013), .07)
    alarga((0, -.160, 1.686), (.020, .022, .019), .20)
    move((0, -.163, 1.688), (.010, .015, .010), (0, -.0016, 0))                   # osso do nariz
    move((.057, -.088, 1.604), (.028, .042, .026), (.0056, 0, -.0010))            # canto do maxilar
    move((0, -.152, 1.597), (.028, .022, .017), (0, -.0046, -.0016))
    alarga((0, -.150, 1.600), (.045, .030, .018), .13)
    move((.056, -.118, 1.678), (.017, .022, .011), (.0026, -.0030, .0004))        # maçã
    move((.050, -.116, 1.648), (.015, .020, .012), (-.0024, .0022, 0))            # vão da bochecha
    move((.0255, -.150, 1.632), (.006, .010, .005), (.0010, 0, -.0016))           # canto da boca para baixo
    move((0, -.158, 1.627), (.018, .010, .005), (0, -.0010, 0))
    return q


def esculpe_malhas():
    """Aplica a forma na pele e devolve a malha da pele. A forma original fica no atributo 'antes'."""
    o = bpy.data.objects['LioPele']
    me = o.data
    n = len(me.vertices)
    if 'antes' not in me.attributes:
        c = np.empty(n * 3)
        me.vertices.foreach_get('co', c)
        me.attributes.new('antes', 'FLOAT_VECTOR', 'POINT').data.foreach_set('vector', c)
    c = np.empty(n * 3)
    me.attributes['antes'].data.foreach_get('vector', c)
    c = c.reshape(-1, 3)
    novo = c.copy()
    m = c[:, 2] > 1.50
    novo[m] = esculpe(c[m])
    me.vertices.foreach_set('co', novo.ravel())
    me.update()
    return o


# ------------------------------------------------------------------ medidas por ponto (versões em lote de lio_pelos)
def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def azimute(p):
    return np.degrees(np.arctan2(np.abs(p[:, 0]), -(p[:, 1] + .055)))


def altura_cabelo(fi):
    """Linha do cabelo (0 = olhos, 1 = topo): entradas discretas, costeleta e nuca."""
    return np.interp(fi, (0, 20, 36, 50, 62, 78, 90, 100, 114, 135, 180), (.60, .62, .67, .55, .34, .16, .06, .10, -.14, -.52, -.62))


def altura(p):
    return (p[:, 2] - OZ) / (H.TOPO - OZ)


def zona_cabelo(p):
    h, fi = altura(p), azimute(p)
    return rampa(h - altura_cabelo(fi), -.03, .05) * np.where((fi < 96) & (p[:, 2] < OZ - .002), 0, 1)


def linha_sobrancelha(x):
    """Altura do meio da sobrancelha pela distância ao nariz: quase reta e baixa, cai na ponta."""
    t = np.clip((np.asarray(x) - .0105) / .042, 0, 1)
    return OZ + .0166 + .0040 * rampa(t, 0, .60) - .0052 * rampa(t, .64, 1.)


def zona_barba(p):
    """0..1: barba cheia e curta, com costeleta até o cabelo e a boca livre."""
    fi, z, x = azimute(p), p[:, 2], np.abs(p[:, 0])
    bz, boca = H.B['Jaw'].z, OZ - .0705
    topo = boca + .013 + .044 * rampa(fi, 40, 74) + .034 * rampa(fi, 72, 84)
    k = rampa(z, topo + .009, topo - .009) * rampa(z, bz - .046, bz - .020) * (1 - rampa(fi, 88, 97))
    lab = (x / .0255) ** 2 + ((z - boca + .0010) / .0068) ** 2                       # lábios
    k *= rampa(lab, .75, 1.35)
    filtro = (x < .0045) & (z > boca + .005)
    k *= np.where(filtro, .55, 1)
    k *= np.where((fi < 30) & (z > boca + .0165), 0, 1)                             # acima do bigode
    k *= np.where((x < .020) & (z < boca - .006) & (z > boca - .013) & (x > .006), .55, 1)
    return k


# ------------------------------------------------------------------ pele
PERM = sorte.permutation(256)
VAL = sorte.random(256).astype(np.float32) * 2 - 1


def ruido(p, esc, oit=4, rug=.5, sem=0., estica=(1, 1, 1)):
    q0 = np.asarray(p, np.float32) * np.float32(esc) * np.asarray(estica, np.float32) + np.float32(sem * 17.13)
    tot, amp, soma = 0, 1., 0.
    for o in range(oit):
        q = q0 * 2 ** o + o * 5.7
        i = np.floor(q)
        f = q - i
        i = i.astype(np.int32)
        f = f * f * (3 - 2 * f)
        r = 0
        for dx in (0, 1):
            wx = f[:, 0] if dx else 1 - f[:, 0]
            a = PERM[(i[:, 0] + dx) & 255]
            for dy in (0, 1):
                wy = f[:, 1] if dy else 1 - f[:, 1]
                b = PERM[(a + i[:, 1] + dy) & 255]
                for dz in (0, 1):
                    wz = f[:, 2] if dz else 1 - f[:, 2]
                    r = r + VAL[PERM[(b + i[:, 2] + dz) & 255]] * wx * wy * wz
        tot = tot + r * amp
        soma += amp
        amp *= rug
    return tot / soma * 1.6


def abre_atlas(o):
    """Para cada ponto do atlas: posição, normal e metros por ponto. Devolve também os triângulos."""
    me = o.data
    me.calc_loop_triangles()
    nt = len(me.loop_triangles)
    vi, li = np.empty(nt * 3, np.int32), np.empty(nt * 3, np.int32)
    me.loop_triangles.foreach_get('vertices', vi)
    me.loop_triangles.foreach_get('loops', li)
    co, no = np.empty(len(me.vertices) * 3), np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get('co', co)
    me.vertices.foreach_get('normal', no)
    co, no = co.reshape(-1, 3), no.reshape(-1, 3)
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers[0].data.foreach_get('uv', uv)
    uv = uv.reshape(-1, 2)
    tp, tn, tu = co[vi].reshape(-1, 3, 3), no[vi].reshape(-1, 3, 3), uv[li].reshape(-1, 3, 2)
    pos, nor = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    esc = np.zeros((TAM, TAM), np.float32)
    px = np.stack([tu[..., 0] * TAM - .5, (1 - tu[..., 1]) * TAM - .5], -1)
    a3 = np.linalg.norm(np.cross(tp[:, 1] - tp[:, 0], tp[:, 2] - tp[:, 0]), axis=1)
    e1, e2 = px[:, 1] - px[:, 0], px[:, 2] - px[:, 0]
    a2 = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]
    for t in range(nt):
        if abs(a2[t]) < 1e-6:
            continue
        lo, hi = np.floor(px[t].min(0) - .7).astype(int), np.ceil(px[t].max(0) + .7).astype(int) + 1
        lo, hi = np.maximum(lo, 0), np.minimum(hi, TAM)
        if (hi <= lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1]))
        dx, dy = x - px[t, 0, 0], y - px[t, 0, 1]
        b = (dx * e2[t, 1] - dy * e2[t, 0]) / a2[t]
        c = (dy * e1[t, 0] - dx * e1[t, 1]) / a2[t]
        d = 1 - b - c
        folga = .7 / max(1., math.sqrt(abs(a2[t])))
        m = (b >= -folga) & (c >= -folga) & (d >= -folga)
        if not m.any():
            continue
        W = np.stack([d[m], b[m], c[m]], -1)
        novo = esc[y[m], x[m]] == 0
        dentro = (W >= -1e-4).all(1) | novo
        yy, xx, W = y[m][dentro], x[m][dentro], W[dentro]
        pos[yy, xx] = W @ tp[t]
        nor[yy, xx] = W @ tn[t]
        esc[yy, xx] = math.sqrt(a3[t] / abs(a2[t]))
    return pos, nor, esc, (tp, tu, a3 / 2)


def sorteia(tris, n, dens):
    """n pontos sobre a pele conforme a densidade: posição e lugar no atlas."""
    tp, tu, area = tris
    w = area * dens(tp.mean(1))
    if w.sum() <= 0:
        return np.zeros((0, 3)), np.zeros((0, 2))
    t = sorte.choice(len(w), n, p=w / w.sum())
    u, v = sorte.random(n), sorte.random(n)
    f = u + v > 1
    u[f], v[f] = 1 - u[f], 1 - v[f]
    W = np.stack([1 - u - v, u, v], -1)[..., None]
    return (tp[t] * W).sum(1), (tu[t] * W).sum(1)


def pinga(mapa, uv, raio, valor):
    """Soma um pingo redondo (gaussiana) em cada lugar do atlas. raio e valor: um número por pingo."""
    x, y = uv[:, 0] * TAM - .5, (1 - uv[:, 1]) * TAM - .5
    ix, iy = np.round(x).astype(int), np.round(y).astype(int)
    k = 3
    for dy in range(-k, k + 1):
        for dx in range(-k, k + 1):
            X, Y = ix + dx, iy + dy
            m = (X >= 0) & (Y >= 0) & (X < TAM) & (Y < TAM)
            g = valor * np.exp(-(((X - x) ** 2 + (Y - y) ** 2) / raio ** 2))
            np.add.at(mapa, (Y[m], X[m]), g[m])


def ruga(p, pontos3, larg, fundo, ondas=.35, sem=0.):
    """Sulco com as beiradas levantadas ao longo de uma linha 3D. Devolve (altura em metros, máscara do sulco)."""
    alt, masc = np.zeros(len(p), np.float32), np.zeros(len(p), np.float32)
    Q = np.array(pontos3)
    m = ((p > Q.min(0) - larg * 5) & (p < Q.max(0) + larg * 5)).all(1)
    if not m.any():
        return alt, masc
    s = p[m]
    comp = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))])
    d, t = np.full(len(s), 9.), np.zeros(len(s))
    for a, b, ca, cb in zip(Q[:-1], Q[1:], comp[:-1], comp[1:]):
        e = b - a
        k = np.clip(((s - a) @ e) / (e @ e + 1e-12), 0, 1)
        dd = np.linalg.norm(s - a - k[:, None] * e, axis=1)
        f = dd < d
        d[f], t[f] = dd[f], (ca + (cb - ca) * k[f]) / comp[-1]
    d = np.abs(d + ruido(s, 420, 2, .5, sem) * larg * .30)
    w = np.sin(np.pi * np.clip(t, .02, .98)) ** .55 * (1 + ondas * ruido(s, 110, 2, .5, sem + 3))
    sulco = np.exp(-(d / larg) ** 2) * w
    alt[m] = -fundo * sulco + fundo * .34 * np.exp(-((d - larg * 1.9) / (larg * 1.0)) ** 2) * w
    masc[m] = sulco
    return alt, masc


def linhas_do_rosto(bvh):
    """Rugas de um homem de uns 40 anos que passou a vida ao ar livre. Cada uma: pontos (x, z), largura e fundo em milímetros."""
    def sobe(l):
        out = []
        for x, z in l:
            h = bvh.ray_cast(V((x, -.5, z)), V((0, 1, 0)))[0]
            if h is None:
                h = bvh.find_nearest(V((x, -.12, z)))[0]
            out.append(tuple(h))
        return out
    j = lambda e=.0012: rnd.uniform(-e, e)
    R = []
    for z, x0, x1, f in ((1.7435, -.040, .012, .42), (1.7445, .004, .043, .46), (1.7545, -.046, -.004, .44), (1.7550, -.012, .046, .48), (1.7665, -.036, .034, .34)):
        n = 9
        f *= .56
        R.append(([(x0 + (x1 - x0) * i / (n - 1), z + .0016 * math.sin(i * 1.1 + z * 900) - 1.1 * (x0 + (x1 - x0) * i / (n - 1)) ** 2 + j(.0006)) for i in range(n)], 1.00, f))
    R.append(([(-.0062, 1.7135), (-.0070, 1.7210), (-.0066, 1.7290), (-.0056, 1.7360)], 1.25, .40))        # entre as sobrancelhas
    R.append(([(.0068, 1.7125), (.0078, 1.7205), (.0076, 1.7300), (.0062, 1.7385)], 1.30, .46))
    R.append(([(-.0085, 1.7085), (0, 1.7070), (.0085, 1.7085)], .9, .40))
    for s in (-1, 1):
        k = 1 + .12 * s
        for dz, fz, f in ((.0085, 1.0, .40), (.0010, 1.1, .46), (-.0065, 1.0, .40), (-.0130, .8, .28)):       # pés de galinha
            R.append(([(s * .0505, OZ + dz * .25 + j(.0005)), (s * .0560, OZ + dz * .62 + j(.0005)), (s * (.0605 + .002 * fz), OZ + dz + j(.0008))], .72, f * k))
        R.append(([(s * .0165, OZ - .0065), (s * .0235, OZ - .0122), (s * .0325, OZ - .0145), (s * .0430, OZ - .0122)], 1.7, .40 * k))        # bolsa do olho
        R.append(([(s * .0200, OZ - .0125), (s * .0280, OZ - .0190), (s * .0370, OZ - .0215), (s * .0460, OZ - .0195)], 1.9, .24))
        R.append(([(s * .0195, OZ - .0375), (s * .0245, OZ - .0445), (s * .0295, OZ - .0550), (s * .0330, OZ - .0680), (s * .0340, OZ - .0780)], 2.6, .98 * k))       # do nariz à boca
        R.append(([(s * .0520, OZ - .0330), (s * .0500, OZ - .0440), (s * .0465, OZ - .0540)], 1.4, .34))
    return [(sobe(l), a / 1000, b / 1000, i) for i, (l, a, b) in enumerate(R)]


def _srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def _espalha_borda(img, ok, vezes=10):
    """Continua a cor para fora dos pedaços do atlas, para a borda não aparecer de longe."""
    img, ok = img.copy(), ok.copy()
    for _ in range(vezes):
        soma, n = np.zeros_like(img), np.zeros(ok.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            q = np.roll(ok, (dy, dx), (0, 1))
            soma += np.roll(img, (dy, dx), (0, 1)) * q[..., None]
            n += q
        f = ~ok & (n > 0)
        img[f] = soma[f] / n[f][:, None]
        ok |= f
    return img


def pinta(o, bvh):
    """Pinta cor, relevo e brilho da pele, direto no atlas."""
    pos, nor, esc, tris = abre_atlas(o)
    ok = esc > 0
    p, nn = pos[ok], nor[ok]
    nn = nn / np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-6)
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    fi, h = azimute(p), altura(p)
    cab = rampa(z, 1.50, 1.53)
    face = cab * rampa(fi, 110, 88)
    mao = 1 - rampa(z, 1.40, 1.46)
    boca = OZ - .0705
    gau = lambda cx, cy, cz, rx, ry, rz: np.exp(-(((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / rz) ** 2))
    r1, r2, r3 = ruido(p, 22, 4, .55, 1), ruido(p, 75, 4, .6, 2), ruido(p, 260, 3, .6, 3)

    c = np.tile(np.array(TOM['pele'], np.float32), (len(p), 1))
    mult = lambda w, m: c.__imul__(1 + np.clip(w, 0, 1)[:, None] * (np.array(m, np.float32) - 1))
    mix = lambda w, m: c.__iadd__((np.array(m, np.float32) - c) * np.clip(w, 0, 1)[:, None])
    c *= (1 + .10 * r1 + .10 * r2 + .05 * r3)[:, None]
    mult(face * rampa(z, 1.728, 1.752) * .8, (1.02, .97, .86))                                      # testa queimada de sol
    verm = np.clip(gau(0, -.176, 1.661, .020, .020, .013) * .95 + gau(.047, -.130, 1.668, .022, .03, .015) * .75 + gau(0, -.165, 1.690, .009, .02, .02) * .4
                   + rampa(fi, 78, 88) * rampa(fi, 118, 104) * cab * rampa(np.abs(p[:, 0]), .074, .082) * .8, 0, 1)
    mult(verm * (.72 + .5 * r2), (1.10, .72, .66))
    mult(face * gau(.030, -.150, OZ - .008, .020, .03, .012) * .55, (.74, .62, .64))                 # olheira
    mult(face * gau(.033, -.150, OZ + .010, .020, .03, .008) * .55, (.76, .64, .62))
    mult(face * gau(.012, -.150, OZ + .004, .009, .03, .014) * .7, (.68, .55, .55))                  # canto de dentro, na sombra
    vaso = np.clip(1 - np.abs(ruido(p, 170, 3, .6, 7)) * 6.5, 0, 1)
    mult(vaso * verm * .55, (1.12, .55, .52))
    mancha = rampa(ruido(p, 210, 3, .65, 9), .42, .62)
    mult(mancha * (.20 + .45 * mao + .30 * face * rampa(z, 1.665, 1.70)) * TOM['mancha'], (.62, .52, .46))
    # lábios
    lab = (x / .0245) ** 2 + ((z - boca + .0010) / np.where(z > boca, .0052, .0070)) ** 2
    lb = rampa(lab, 1.15, .72) * rampa(y, -.140, -.147) * cab
    mix(lb * .72, (.265, .110, .088))
    mult(lb * np.exp(-((z - boca) / .0011) ** 2), (.25, .18, .18))
    # onde nasce pelo a pele é escura e pontilhada
    zb, zc = zona_barba(p) * cab, zona_cabelo(p) * cab
    sob_queixo = rampa(z, boca - .020, boca - .036) * rampa(y, -.155, -.128)                         # embaixo do queixo quase não nasce pelo: pele, não mancha
    mix(zb * (.84 + .16 * r3) * (1 - .80 * sob_queixo), TOM['barba'])
    mix(zc * .93, TOM['cabelo'])
    sob = cab * np.exp(-(((x - .032) / .021) ** 2) ** 2) * np.exp(-((z - linha_sobrancelha(x)) / .0044) ** 2) * rampa(y, -.10, -.13)
    mix(sob * .40, TOM['sobrancelha'])

    alto = np.zeros(len(p), np.float32)                         # relevo em metros
    alto += (r3 * .00011 + ruido(p, 620, 2, .6, 5) * .000050 + ruido(p, 130, 3, .5, 6) * .00016) * (1 - .6 * zc)
    fenda = np.zeros(len(p), np.float32)
    for l, a, f, i in linhas_do_rosto(bvh):
        q, m = ruga(p, l, a, f, sem=i * 1.7)
        alto += q
        fenda = np.maximum(fenda, m * min(1, f / .0008))
    # cicatriz antiga na maçã esquerda
    cic = [tuple(bvh.ray_cast(V((a, -.5, b)), V((0, 1, 0)))[0]) for a, b in ((.0440, OZ - .0190), (.0475, OZ - .0265), (.0500, OZ - .0350), (.0560, OZ - .0440))]
    q, m = ruga(p, cic, .0011, .00035, .5, 40)
    alto += q * TOM['cicatriz']
    mix(m * .55 * TOM['cicatriz'], (.47, .285, .215))
    mult(fenda * .62, TOM.get('fenda', (.62, .46, .42)))
    junta = mao * rampa(ruido(p, 95, 4, .65, 12), .1, .6)
    mult(junta * .4, (1.05, .78, .70))
    suj = rampa(ruido(p, 34, 5, .68, 14), .10, .62)
    mix(suj * (.12 * cab + .46 * mao + .34 * cab * rampa(z, 1.60, 1.56)) * TOM['sujo'], (.080, .056, .040))
    mix(fenda * .25, (.09, .055, .04))

    H1 = np.zeros((TAM, TAM), np.float32)
    H1[ok] = alto
    dens = lambda q: (.35 + 1.1 * np.exp(-(((np.abs(q[:, 0]) - .02) / .035) ** 2 + ((q[:, 2] - 1.668) / .028) ** 2))) * (q[:, 2] > 1.54) * (azimute(q) < 105)
    _, uv = sorteia(tris, 60000, dens)                          # poros
    pinga(H1, uv, sorte.uniform(.8, 1.35, len(uv)), -sorte.uniform(.000025, .000085, len(uv)))
    # barba por fazer em volta da barba e na linha do cabelo
    pontos_ = np.zeros((TAM, TAM), np.float32)

    def ralo(q):
        b, k = zona_barba(q), zona_cabelo(q)
        larga = zona_barba(q + (0, 0, -.011)) * .8 + zona_barba(q + (0, 0, .014)) * .5
        return (np.clip(larga + b, 0, 1) * .9 + rampa(altura(q) - altura_cabelo(azimute(q)), -.16, .02) * .7 * (q[:, 2] > OZ + .01) + k * .2) * (q[:, 2] > 1.55)
    _, uv = sorteia(tris, 46000, ralo)
    pinga(pontos_, uv, sorte.uniform(.55, .95, len(uv)), sorte.uniform(.35, .85, len(uv)))
    mix(np.clip(pontos_[ok], 0, 1) * .62, TOM['ponto'])
    alto = H1[ok]

    # brilho: zona oleosa na testa e no nariz, lábio úmido, resto seco
    ru = .56 + .05 * r2 + .05 * r3
    ru -= .10 * gau(0, -.17, 1.675, .016, .03, .03) + .07 * face * gau(0, -.15, 1.755, .035, .04, .018)
    ru += (.20 * zb + .25 * zc + .16 * suj * mao + .10 * fenda) - .16 * lb
    # relevo -> normal
    G = np.full((TAM, TAM), np.nan, np.float32)
    G[ok] = alto
    dif = lambda a, b: np.where(np.isnan(a - b), 0, a - b)
    e = np.maximum(esc, 1e-6)
    gu = dif(np.roll(G, -1, 1), np.roll(G, 1, 1)) / (2 * e)
    gv = dif(np.roll(G, 1, 0), np.roll(G, -1, 0)) / (2 * e)
    f = 1.15
    N = np.stack([-gu * f, -gv * f, np.ones_like(gu)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)

    velho = os.path.join(T.TEX, 'Pele_orm.jpg')
    ao = np.asarray(Image.open(velho).convert('RGB').resize((TAM, TAM)), np.float32)[..., 0] / 255
    A = np.zeros((TAM, TAM, 3), np.float32)
    A[ok] = np.stack([ao[ok] * (1 - .35 * fenda) * (1 - .45 * zc), np.clip(ru, .3, .95), np.zeros(len(p))], -1)
    C = np.zeros((TAM, TAM, 3), np.float32)
    C[ok] = _srgb(c)
    N[~ok] = (0, 0, 1)
    arq = {}
    for q, im in (('cor', C), ('normal', N * .5 + .5), ('orm', A)):
        im = _espalha_borda(im, ok)
        arq[q] = os.path.join(T.TEX, 'Pele2_%s.jpg' % q)
        Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(arq[q], quality=94, subsampling=0)
    print('pele: %.0f%% do atlas, %.2f mm por ponto no rosto' % (ok.mean() * 100, np.median(esc[ok][(z > 1.6) & (fi < 60)]) * 1000))
    return arq


# ------------------------------------------------------------------ fios
class Fios:
    """Junta fios e grava uma malha de fitas: UV = (lado, ao longo), cor = (tom, grisalho, fundo) e UV2.x = largura / LARGURA_MAX."""

    def __init__(s):
        s.p, s.n, s.c, s.uv, s.w, s.f = [], [], [], [], [], []
        s.k = 0

    def fio(s, pts, nrm, larg, tom, gris, fundo, peso):
        """pts, nrm: listas de pontos; larg: função de t; fundo: número ou lista (0 = enterrado, 1 = por cima); peso: função do ponto."""
        m = len(pts)
        P, N = np.array(pts, float), np.array(nrm, float)
        t = np.empty_like(P)
        t[1:-1] = P[2:] - P[:-2]
        t[0], t[-1] = P[1] - P[0], P[-1] - P[-2]
        l = np.cross(t, N)
        l /= np.maximum(np.linalg.norm(l, axis=1, keepdims=True), 1e-9)
        u = np.linspace(0, 1, m)
        w = np.array([larg(k) for k in u])
        fu = np.full(m, fundo) if np.isscalar(fundo) else np.asarray(fundo)
        for i in range(m):
            for lado in (-.5, .5):
                s.p.append(P[i] + l[i] * w[i] * lado)
                s.n.append(N[i])
                s.uv.append((lado + .5, u[i]))
                s.c.append((tom, gris, fu[i], min(1, w[i] / LARGURA_MAX)))
                s.w.append(peso(P[i], u[i]))
        s.f += [(s.k + i * 2, s.k + i * 2 + 1, s.k + i * 2 + 3, s.k + i * 2 + 2) for i in range(m - 1)]
        s.k += 2 * m

    def objeto(s, nome, mat):
        o = L.objeto(nome, s.p, s.f, mat)
        uv = np.array(s.uv, np.float32)
        lv = np.empty(len(o.data.loops), np.int32)
        o.data.loops.foreach_get('vertex_index', lv)
        o.data.uv_layers.new(name='UVMap').data.foreach_set('uv', uv[lv].ravel())
        larg = np.array(s.c, np.float32)[:, 3]
        o.data.uv_layers.new(name='Largura').data.foreach_set('uv', np.column_stack([larg, np.zeros_like(larg)])[lv].ravel())
        a = o.data.color_attributes.new('fio', 'FLOAT_COLOR', 'POINT')
        a.data.foreach_set('color', np.array(s.c, np.float32).ravel())
        o.data.normals_split_custom_set_from_vertices([tuple(k) for k in s.n])
        L.pesa(o, s.w)
        return o


def _mecha(F, guia, nrm, n, esp, larg, tom, gris, peso, junta=.55, alto=.003, onda=.0010, fundo=1., bvh=None, minimo=.0012, solto=0.):
    """Uma mecha: n fios em volta da linha-guia, que se juntam na ponta."""
    m = len(guia)
    G, N = np.array(guia, float), np.array(nrm, float)
    t = np.empty_like(G)
    t[1:-1] = G[2:] - G[:-2]
    t[0], t[-1] = G[1] - G[0], G[-1] - G[-2]
    lat = np.cross(t, N)
    lat /= np.maximum(np.linalg.norm(lat, axis=1, keepdims=True), 1e-9)
    u = np.linspace(0, 1, m)
    for _ in range(n):
        a, h = rnd.gauss(0, 1), rnd.random()
        f1, f2, o1 = rnd.uniform(0, 6.3), rnd.uniform(0, 6.3), rnd.uniform(3, 8)
        fecha = 1 - junta * u ** 1.3
        corre = rnd.uniform(-.004, .004)
        q = G + lat * (a * esp * fecha + onda * (.3 + u) * np.sin(u * o1 + f1))[:, None] + N * (alto * h * (1 - .4 * u) + onda * .8 * u * np.sin(u * o1 * .8 + f2))[:, None]
        q += t / np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9) * (corre * (1 - u))[:, None]
        if solto:
            d = np.array([rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)])
            q += d[None] * (solto * u ** 2)[:, None]
        q = q[:max(3, int(round(m * rnd.uniform(.86, 1.0))))] if n > 4 else q
        if bvh:
            for i in range(len(q)):
                c, hn, _, _ = bvh.find_nearest(V(q[i]))
                al = (V(q[i]) - c).dot(hn)
                quer = -.0012 if i == 0 else minimo * min(1, i / 1.5)
                if i == 0 or al < quer:
                    q[i] = np.array(c + hn * quer)
        lg = larg * rnd.uniform(.75, 1.2)
        F.fio(q, N[:len(q)], lambda k, lg=lg: lg * (1 - .72 * k ** 2.2), min(1, max(0, tom + rnd.gauss(0, .16))), min(1, max(0, gris + (rnd.random() < gris) * rnd.uniform(.3, .8) - .10)),
              min(1, fundo * (.55 + .45 * h)), peso)


def solta_mechas(F, pele, so, firme):
    """O que escapa do penteado: mechas na testa e nas têmporas, penugem na linha do cabelo e fios arrepiados."""
    um = lambda f: (lambda c: float(f(np.array([c[:]]))[0]))
    zc, az, al = um(zona_cabelo), um(azimute), um(altura)
    dens = lambda c: 1. if c.z > 1.55 and zc(c) > .5 else 0.
    preso = lambda c: al(c) > .30 + .30 * L.rampa(az(c), 80, 150)
    # mechas que escaparam na testa e nas têmporas
    for x, z, comp, ab, n in ((.030, 1.7850, .100, .50, 12), (.0385, 1.7780, .085, .75, 9), (-.034, 1.7820, .092, .62, 11), (-.0465, 1.7640, .080, .85, 8), (.050, 1.7600, .070, .95, 7), (-.012, 1.7880, .070, .28, 5)):
        h0 = so.ray_cast(V((x, -.5, z)), V((0, 1, 0)))
        if h0[0] is None:
            continue
        s = 1 if x > 0 else -1
        d = V((s * ab, -.75, .32))
        g, nr = H.cresce(h0[0], h0[1], 12, comp, d, .62, .0055, so, rnd, .012, .035)
        _mecha(F, g, nr, n + 4, .0020, .00050, .35, .12, firme, .50, .0020, .0022, 1., so, .003, .007)
    # penugem: fios curtos que amaciam a linha do cabelo
    borda = lambda c: 1. if c.z > OZ + .01 and .04 < zc(c) < .97 and az(c) < 104 else 0.
    for p in H.pontos(pele, 620, borda, 9):
        c, hn, _, _ = so.find_nearest(p)
        d = (NO - p)
        d = (d - hn * d.dot(hn)).normalized() + V((rnd.gauss(0, .16), rnd.gauss(0, .12), rnd.gauss(0, .16)))
        g, nr = H.cresce(p, hn, 6, rnd.uniform(.016, .040), d + hn * .10, .02, .0012 + .0016 * rnd.random(), so, rnd, .0015, .05)
        F.fio(g, nr, lambda k: .00046 * (1 - .75 * k), rnd.uniform(.15, .6), .30 * rnd.random(), .8, firme)
    # fios arrepiados
    for p in H.pontos(pele, 190, lambda c: dens(c) if preso(c) else 0, 7):
        fim = NO + V((rnd.gauss(0, .014), rnd.gauss(0, .008), rnd.gauss(0, .014)))
        sobra, g, nr, m = rnd.uniform(.001, .009), [], [], 8
        ate = rnd.uniform(.45, 1.)
        for i in range(m):
            t = i / (m - 1)
            c, hn, _, _ = so.find_nearest(p.lerp(fim, t * ate))
            g.append(c + hn * ((.010 + sobra * math.sin(math.pi * min(1, t * 1.05)) + sobra * .6 * t) * L.rampa(t, -.02, .22) - .001 * (i == 0)))
            nr.append(hn)
        F.fio(g, nr, lambda k: .00030 * (1 - .6 * k), rnd.uniform(.3, .8), .40 * rnd.random(), 1., firme)


def cabelo(pele, roupa, mat):
    so = L.arvore(pele)
    tudo = L.arvore(pele, *roupa)
    F = Fios()
    firme = lambda p, t: {'Head': 1.}

    def cai(p, t):
        k = L.rampa(p[2], 1.63, 1.47)
        return {'Head': 1 - k, 'Neck': k * (1 - k), 'UpperChest': k * k}
    um = lambda f: (lambda c: float(f(np.array([c[:]]))[0]))
    zc, az, al = um(zona_cabelo), um(azimute), um(altura)
    dens = lambda c: 1. if c.z > 1.55 and zc(c) > .5 else 0.
    preso = lambda c: al(c) > .30 + .30 * L.rampa(az(c), 80, 150)
    grisa = lambda c: .07 + .20 * L.rampa(az(c), 25, 62) * (1 - L.rampa(az(c), 105, 150)) * (1 - L.rampa(al(c), .45, .85))
    # puxado para trás até a amarra
    for p in H.pontos(pele, 300, lambda c: dens(c) * (1.5 if al(c) < altura_cabelo(np.array([az(c)]))[0] + .12 else 1) if preso(c) else 0, 1):
        cam = rnd.random()
        m, g, nr = 9, [], []
        fim = NO + V((rnd.uniform(-.008, .008), -.004, rnd.uniform(-.007, .007)))
        lado = 1 if p.x > 0 else -1
        for i in range(m):
            t = i / (m - 1)
            q = p.lerp(fim, t) + V((lado * .006, 0, -.007)) * math.sin(math.pi * t) * (1 - al(p) * .8)          # leve queda no meio do caminho
            c, hn, _, _ = so.find_nearest(q)
            k = (.0030 + .0085 * cam + .0035 * L.rampa(al(c), .55, 1.)) * L.rampa(t, -.02, .24) + .007 * L.rampa(t, .82, 1)
            g.append(c + hn * k if t < .95 else fim)
            nr.append(hn)
        _mecha(F, g, nr, 17, .0046, .00082, .22 + .34 * rnd.random(), grisa(p), firme, .50, .0030, .0010, .30 + .70 * cam, so)
    # solto atrás das orelhas e na nuca
    for p in H.pontos(pele, 250, lambda c: dens(c) if az(c) > 103 and not preso(c) else 0, 2):
        n, fi, lado = so.find_nearest(p)[1], az(p), 1 if p.x > 0 else -1
        cam = rnd.random()
        d = V((lado * .10 - p.x * 1.6, .42, -.95)) + V((rnd.gauss(0, .24), rnd.gauss(0, .16), 0))
        # em camadas: as raízes de cima caem mais longe, as da nuca são curtas; cada mecha termina numa altura
        comp = (.045 + .085 * rnd.random() ** .8 + .030 * L.rampa(al(p), .15, .55)) * (1 - .30 * L.rampa(fi, 125, 100))
        g, nr = H.cresce(p, n, 11, comp, d - n * d.dot(n), .70, .003 + .013 * cam, tudo, rnd, .010 * rnd.random(), .13)
        _mecha(F, g, nr, 16, .0040, .00086, .14 + .34 * rnd.random(), grisa(p) * .9, cai, .84, .0040, .0032, .28 + .72 * cam, tudo, .0010, .007)
    solta_mechas(F, pele, so, firme)
    # rabo curto e espetado
    a = CAUDA.orthogonal().normalized()
    b = CAUDA.cross(a)
    for i in range(46):
        g0, r = rnd.uniform(0, 6.3), rnd.random() ** .5
        fora = a * math.cos(g0) + b * math.sin(g0)
        d = (CAUDA + fora * (.12 + .62 * r)).normalized()
        comp, m = rnd.uniform(.055, .105), 9
        p, g, nr = NO + fora * .0065 * r, [], []
        for k in range(m):
            t = k / (m - 1)
            g.append(p.copy())
            nr.append((fora + V((0, .2, .5))).normalized())
            d = (d + V((0, .02, -.22)) * t + V((rnd.gauss(0, .05), rnd.gauss(0, .05), rnd.gauss(0, .05)))).normalized()
            p = p + d * comp / (m - 1)
            c, hn, _, _ = so.find_nearest(p)
            if (p - c).dot(hn) < .006:
                p = c + hn * .006
        _mecha(F, g, nr, 16, .0030, .00070, .22 + .3 * rnd.random(), .12, firme, .62, .0030, .0016, .45 + .55 * r, None, 0, .006)
    return F.objeto('Cabelo', mat), F


def barba_rala(F, pele, tudo, peso):
    """Fios de dois a quatro milímetros onde a barba vai sumindo: bochecha, pescoço e em volta da boca."""
    um = lambda f: (lambda c: float(f(np.array([c[:]]))[0]))
    zb, az = um(zona_barba), um(azimute)
    for p in H.pontos(pele, 5200, lambda c: (.35 + zb(c) if zb(c) > .02 and OZ + .030 > c.z > 1.54 else 0), 5):
        n = tudo.find_nearest(p)[1]
        d = V((-p.x * 1.5, -.05, -1.)) + n * .55 + V((rnd.gauss(0, .30), rnd.gauss(0, .14), rnd.gauss(0, .14)))
        pts, nr = H.cresce(p, n, 3, rnd.uniform(.0022, .0046), d, .35, .0006, tudo, rnd, .0008, .12)
        F.fio(pts, nr, lambda t: .00040 * (1 - .7 * t), min(1, max(0, .30 + rnd.gauss(0, .18))), (rnd.random() < .10) * rnd.uniform(.4, .9), np.linspace(.35, .8, len(pts)), peso(np.array(p)))


def barba(pele, roupa, mat):
    so = L.arvore(pele)
    tudo = L.arvore(pele, *roupa)
    F = Fios()
    um = lambda f: (lambda c: float(f(np.array([c[:]]))[0]))
    zb, az = um(zona_barba), um(azimute)
    boca = OZ - .0705
    for p in H.pontos(pele, 12500, lambda c: (zb(c) * (1.5 if az(c) < 32 else 1.) if OZ + .030 > c.z > 1.54 else 0), 3):
        n, fi = so.find_nearest(p)[1], az(p)
        k = zb(p)
        if rnd.random() > .25 + k:
            continue
        s = 1 if p.x > 0 else -1
        queixo = (1 - L.rampa(fi, 20, 66)) * L.rampa(p.z, boca + .004, boca - .022)
        if p.z > boca and fi < 32:                              # bigode: desce para os lados, por cima do lábio
            d = V((s * (.35 + 14 * abs(p.x)), -.20, -1.)) + n * .45
            comp, gr = .0120 + .0045 * rnd.random(), .14
        else:
            d = V((-p.x * 4.0 * queixo, -.06 - .10 * queixo, -1.)) + n * (.34 + .06 * queixo)
            comp, gr = .0060 + .0045 * rnd.random() + (.0085 + .0085 * rnd.random()) * queixo, .05 + .19 * queixo
        d += V((rnd.gauss(0, .30), rnd.gauss(0, .14), rnd.gauss(0, .14)))
        comp *= .45 + .55 * min(1, k * 1.3)
        pts, nr = H.cresce(p, n, 5 if comp > .012 else 4, comp, d, .55, .0008 + .0042 * rnd.random(), tudo, rnd, .0020, .16)
        lg = .00056 * rnd.uniform(.75, 1.2)
        kj = L.rampa(p.z, OZ - .060, OZ - .074) * L.rampa(fi, 85, 40)
        F.fio(pts, nr, lambda t, lg=lg: lg * (1 - .75 * t ** 1.6), min(1, max(0, .28 + rnd.gauss(0, .20))), (rnd.random() < gr) * rnd.uniform(.45, 1.), np.linspace(.35, 1, len(pts)),
              lambda q, t, kj=kj: {'Jaw': kj, 'Head': 1 - kj})
    return F.objeto('Barba', mat), F


def sobrancelhas(pele, mat, mpfb=None):
    so = L.arvore(pele)
    F = Fios()
    firme = lambda p, t: {'Head': 1.}
    if mpfb:
        mpfb.sobrancelhas(sys.modules[__name__], F, pele, so, firme)
    for s in () if mpfb else (1, -1):
        for i in range(430):
            t = rnd.random() ** .92
            grossa = .0046 * (1 - .15 * t) * L.rampa(t, -.10, .12) * (1 - .72 * L.rampa(t, .66, 1.))
            e = rnd.uniform(-1, 1)
            x = .0105 + .0420 * t
            z = float(linha_sobrancelha(x)) + e * grossa
            h, n, _, _ = so.ray_cast(V((s * x, -.5, z)), V((0, 1, 0)))
            if h is None:
                continue
            sobe = .95 * (1 - L.rampa(t, .0, .34)) - .30 * L.rampa(t, .5, 1.) - .35 * e
            d = V((s * (.45 + .8 * t), 0, sobe))
            d = d - n * d.dot(n)
            pts, nr = H.cresce(h, n, 4, rnd.uniform(.0065, .0105), d.normalized() + n * .28, .10, .0010 + .0008 * rnd.random(), so, rnd, .0012, .06)
            F.fio(pts, nr, lambda q: .00034 * (1 - .7 * q), max(0, .50 + rnd.gauss(0, .20)), (rnd.random() < .20) * rnd.uniform(.4, .8), np.linspace(.45, 1, 4), firme)
    # cílios: saem da borda das pálpebras da base
    for g in ('helper-l-eyelashes-1', 'helper-l-eyelashes-2', 'helper-r-eyelashes-1', 'helper-r-eyelashes-2'):
        o = L.da_base('Cil', g)
        for f in o.data.polygons:
            v = sorted((o.data.vertices[i].co.copy() for i in f.vertices), key=lambda c: -c.y)
            raiz, ponta = v[:2], v[2:]
            if (raiz[0] - ponta[0]).length > (raiz[0] - ponta[1]).length:
                ponta = ponta[::-1]
            for _ in range(2 if g.endswith('1') else 1):
                k = rnd.random()
                a, b = raiz[0].lerp(raiz[1], k), ponta[0].lerp(ponta[1], min(1, max(0, k + rnd.gauss(0, .15))))
                n = V((0, -1, 0))
                F.fio([a, a.lerp(b, .55), a.lerp(b, rnd.uniform(.8, 1.05))], [n] * 3, lambda q: .00024 * (1 - .6 * q), .15, 0., .7, firme)
        bpy.data.objects.remove(o)
    return F.objeto('Sobrancelhas', mat), F


def material_fio():
    m = bpy.data.materials.get('LioPelo') or bpy.data.materials.new('LioPelo')
    m.use_nodes = True
    t = m.node_tree
    for n in list(t.nodes):
        t.nodes.remove(n)
    s, b, a = t.nodes.new('ShaderNodeOutputMaterial'), t.nodes.new('ShaderNodeBsdfPrincipled'), t.nodes.new('ShaderNodeVertexColor')
    a.layer_name = 'fio'
    t.links.new(a.outputs[0], b.inputs['Base Color'])
    t.links.new(b.outputs[0], s.inputs['Surface'])
    m.use_backface_culling = False
    return m


def couro_seco(couro):
    """Acerta o couro do atlas: era liso demais (a lua virava um espelho branco na tampa da bolsa) e a correia era clara demais."""
    if 'seco' in couro.data:
        return
    r, c = LC.pecas(couro.data), L.coords(couro)
    corr = max(np.unique(r), key=lambda u: c[r == u][:, 2].max())
    so = L.copia(couro, 'SoCorreia')
    bm = bmesh.new()
    bm.from_mesh(so.data)
    bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if r[v.index] != corr], context='VERTS')
    bm.to_mesh(so.data)
    bm.free()
    onde = (abre_atlas(so)[2] > 0).astype(np.float32)
    bpy.data.objects.remove(so)

    def troca(n, arq, muda, dados):
        w, h = n.image.size
        a = np.empty(w * h * 4, np.float32)
        n.image.pixels.foreach_get(a)                               # a imagem de dentro do lio.blend: a da pasta é de outro atlas
        a = muda(a.reshape(h, w, 4)[::-1, :, :3].copy(), np.asarray(Image.fromarray(onde).resize((w, h), Image.BILINEAR)))
        novo = os.path.join(T.TEX, arq)
        Image.fromarray((a.clip(0, 1) * 255 + .5).astype(np.uint8)).save(novo, quality=93)
        n.image = bpy.data.images.load(novo)
        if dados:
            n.image.colorspace_settings.name = 'Non-Color'

    def brilho(a, m):
        metal = np.clip((a[..., 2] - .3) * 3, 0, 1)
        a[..., 1] = a[..., 1] * metal + np.clip(.45 + a[..., 1] * .55, .66, 1) * (1 - metal)
        return a
    for m in couro.data.materials:
        for n in list(m.node_tree.nodes) if m and m.node_tree else ():
            if n.type != 'TEX_IMAGE' or not n.image:
                continue
            nome = n.image.name.lower()
            if '_orm' in nome:
                troca(n, 'Couro2_orm.jpg', brilho, True)
            elif '_cor' in nome:
                troca(n, 'Couro2_cor.jpg', lambda a, m: a * (1 - m[..., None] * (1 - np.array((.60, .52, .46), np.float32))), False)
    couro.data['seco'] = 1


def refaz(pele_nova=True, fios=True, mpfb=True):
    arm = bpy.data.objects['Esqueleto']
    o = esculpe_malhas()
    bvh = L.arvore(o)
    if pele_nova:
        o.data.materials.clear()
        velho = bpy.data.materials.get('LioPele')
        if velho:
            bpy.data.materials.remove(velho)
        o.data.materials.append(T.final('LioPele', pinta(o, bvh)))
    couro_seco(bpy.data.objects['LioCouro'])
    LT.faz(bpy.data.objects['LioTecido'], bpy.data.objects['LioCouro'], arm)
    LC.faz(bpy.data.objects['LioTecido'], o, bpy.data.objects['LioCouro'], arm)
    if 'laco' not in o.data:                    # a tira de couro que prende o cabelo acompanha a amarra nova
        tec = bpy.data.objects['LioTecido']
        c = L.coords(tec)
        m = c[:, 2] > 1.75
        if m.any():
            c[m] += np.array(NO + CAUDA * .004) - (c[m].min(0) + c[m].max(0)) / 2
            L.grava(tec, c)
        o.data['laco'] = 1
    if fios:
        for n in ('LioPelo',):
            v = bpy.data.objects.get(n)
            if v:
                bpy.data.objects.remove(v)
        mat = material_fio()
        roupa = [bpy.data.objects['LioTecido'], bpy.data.objects['LioCachecol']]
        if mpfb:                                # fios do MPFB (CC0); sem ele, os desenhados aqui
            import lio_mpfb as M
            eu = sys.modules[__name__]
            partes = [M.cabelo(eu, o, roupa, mat), M.barba(eu, o, roupa, mat), sobrancelhas(o, mat, M)]
        else:
            partes = [cabelo(o, roupa, mat), barba(o, roupa, mat), sobrancelhas(o, mat)]
        print('fios:', [len(f.f) * 2 for _, f in partes], 'triângulos')
        j = L.une([a for a, _ in partes], 'LioPelo')
        j.parent = arm
        j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    for grupo in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for d in list(grupo):
            if d.users == 0:
                grupo.remove(d)


if __name__ == '__main__':
    arg = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    blend = os.path.join(AQUI, 'lio.blend')
    bpy.ops.wm.open_mainfile(filepath=blend)
    refaz('--sem-pele' not in arg, '--sem-fios' not in arg, '--sem-mpfb' not in arg)
    if '--previa' in arg:
        saida = os.path.join(AQUI, '..', 'assets', 'characters', 'lio', 'previa.glb')
        bpy.ops.export_scene.gltf(filepath=saida, export_format='GLB', export_yup=True, export_apply=False, export_animations=False, export_image_format='AUTO',
                                  export_tangents=True, export_skins=True, export_def_bones=False, export_rest_position_armature=True)
        print('previa.glb %.1f MB' % (os.path.getsize(saida) / 1e6))
    else:
        bpy.ops.file.pack_all()
        bpy.context.preferences.filepaths.save_version = 0
        bpy.ops.wm.save_as_mainfile(filepath=blend)
        print('lio.blend gravado')
