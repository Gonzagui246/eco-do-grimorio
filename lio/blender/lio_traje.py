"""Traje do Lio conforme a imagem que o Guilherme mandou em 23/12: botas de couro com sola, tira e fivela, cinto largo
por baixo da corda e um frasco verde. Usado por lio_rosto.py, depois do cachecol.

Tudo vira uma malha (LioTraje) com um atlas próprio, pintado ponto a ponto como a pele.
"""
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import lio_modelo as L  # noqa: E402
import lio_textura as T  # noqa: E402
from lio_cachecol import pecas  # noqa: E402
from lio_textura import Image  # noqa: E402

COURO = os.path.join(AQUI, 'casa', 'polyhaven', 'texturas', 'brown_leather_1k')
TAM = 2048
BOTA, SOLA, TIRA, FERRO, CINTO, FRASCO, ROLHA = range(7)


def rampa(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def _parte(o, k):
    a = o.data.attributes.new('parte', 'INT', 'POINT')
    a.data.foreach_set('value', np.full(len(o.data.vertices), k, np.int32))
    return o


# ------------------------------------------------------------------ botas
def _pe_velho(couro):
    """Separa a bota esquerda antiga (serve de forma) e apaga as duas da malha de couro."""
    r, c = pecas(couro.data), L.coords(couro)
    baixo = [u for u in np.unique(r) if c[r == u][:, 2].max() < .46]
    esq = [u for u in baixo if c[r == u][:, 0].mean() > 0]
    maior = max(esq, key=lambda u: (r == u).sum())
    n = L.copia(couro, 'BotaForma')
    n.modifiers.clear()
    n.parent = None
    for o, tira in ((n, r != maior), (couro, np.isin(r, baixo))):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bm.verts.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if tira[v.index]], context='VERTS')
        bm.to_mesh(o.data)
        bm.free()
    return n


def _contorno(c, meio, n=72):
    """Raio da pegada em cada direção, alisado: serve para a sola."""
    q = c[(c[:, 2] > .016) & (c[:, 2] < .038)][:, :2] - meio
    a, d = np.arctan2(q[:, 0], -q[:, 1]), np.linalg.norm(q, axis=1)
    r = np.zeros(n)
    for i in range(n):
        g = i * 2 * math.pi / n
        e = np.abs((a - g + math.pi) % (2 * math.pi) - math.pi) < .10
        r[i] = d[e].max() if e.any() else 0
    for i in range(n):
        if r[i] == 0:
            r[i] = max(r[i - 1], r[(i + 1) % n])
    for _ in range(4):
        r = (np.roll(r, 1) + r * 2 + np.roll(r, -1)) / 4
    return r


def botas(couro):
    o = _pe_velho(couro)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bm.to_mesh(o.data)
    bm.free()
    L.mod(o, 'REMESH', mode='VOXEL', voxel_size=.0055)
    L.aplica(o)
    L.suaviza(o, 16, .5)
    c = L.coords(o)
    x0 = c[c[:, 2] < .06][:, 0].mean()
    meio = np.array([x0, -.055])
    # bico mais largo e redondo, calcanhar cheio, peito do pé alto; embaixo tudo apoia na sola
    bico = 1 - rampa(c[:, 1], -.185, -.115)
    c[:, 0] += (c[:, 0] - x0) * .16 * bico * (1 - rampa(c[:, 2], .05, .09))
    c[:, 2] += .007 * bico * rampa(c[:, 2], .020, .045)
    c[:, 2] = np.where(c[:, 2] < .030, .013 + (c[:, 2] - c[:, 2].min()) * (.017 / (.030 - c[:, 2].min())), c[:, 2])
    tor = rampa(c[:, 2], .065, .095) * (1 - rampa(c[:, 2], .135, .17))
    frente = rampa(-c[:, 1], .00, .05)
    c[:, 1] += (.0032 * np.sin(c[:, 2] * 230 + c[:, 0] * 30) + .0018 * np.sin(c[:, 2] * 390 + 2)) * tor
    c[:, 1] -= .003 * frente * tor
    L.grava(o, c)
    bpy.context.view_layer.update()
    r = _contorno(c, meio)
    n = len(r)
    # rugas onde o pé dobra
    c = L.coords(o)
    for y, f in ((-.098, .0022), (-.110, .0028), (-.121, .0018)):
        d = c[:, 1] - (y + .9 * (c[:, 0] - x0) ** 2 * 10 * .2)
        c[:, 2] -= f * np.exp(-(d / .0036) ** 2) * rampa(c[:, 2], .030, .055)
        c[:, 2] += f * .5 * np.exp(-((d - .0065) / .0040) ** 2) * rampa(c[:, 2], .030, .055)
    L.grava(o, c)
    L.corta(o, V((0, 0, .27)), V((0, 0, 1)))
    L.mod(o, 'DECIMATE', ratio=.42)
    L.aplica(o)
    _parte(o, BOTA)
    # sola com vira costurada e salto
    vs, fs = [], []
    niveis = ((.0000, -.0010), (.0030, .0012), (.0125, .0020), (.0165, .0008), (.0180, -.016))
    for z, fora in niveis:
        for i in range(n):
            g = i * 2 * math.pi / n
            q = meio + (r[i] + fora) * np.array([math.sin(g), -math.cos(g)])
            arco = float(rampa(q[1], -.085, -.060) * (1 - rampa(q[1], -.030, -.012)))
            vs.append(V((q[0], q[1], max(z, .0062 * arco) if z < .01 else z)))
    k = len(niveis)
    fs += [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(k - 1) for i in range(n)]
    vs.append(V((meio[0], meio[1], .002)))
    fs += [(k * n, (i + 1) % n, i) for i in range(n)]
    sola = _parte(L.objeto('Sola', vs, fs), SOLA)
    L.arruma(sola)
    # tira por cima do peito do pé, com fivela do lado de fora
    alvo = L.arvore(o)
    centro, nor = V((x0, -.024, .080)), V((0, -.24, 1)).normalized()
    tira = _parte(L.cinta('Tira', centro, nor, .019, .0032, alvo, None, .0012, 56, .3), TIRA)
    tb = L.arvore(tira)
    d = V((.80, -.52, 0))
    d = (d - nor * d.dot(nor)).normalized()
    h, hn, _, _ = tb.ray_cast(centro + d * .3, -d, .4)
    lado = nor.cross(hn).normalized()
    fiv = _parte(fivela(h + hn * .0025, hn, lado, nor, .015, .0145, .0019), FERRO)
    pecas_ = [o, sola, tira, fiv]
    return pecas_


def fivela(c, frente, lado, cima, a, b, r):
    """Aro retangular de cantos redondos com o pino do meio."""
    pts = []
    for i in range(28):
        g = i * 2 * math.pi / 28
        s, t = math.sin(g), math.cos(g)
        e = .42
        pts.append(c + lado * (a * math.copysign(abs(s) ** e, s)) + cima * (b * math.copysign(abs(t) ** e, t)))
    aro = L.tubo('Fivela', pts, [r] * 28, None, 8, True)
    pino = L.tubo('Pino', [c - lado * a + frente * r, c + frente * r * 1.6, c + lado * a * 1.05 + frente * r], [r * .75] * 3, None, 6)
    return L.une([aro, pino], 'Fivela')


# ------------------------------------------------------------------ cinto e frasco
def cinto(tec):
    r, c = pecas(tec.data), L.coords(tec)
    quer = [u for u in np.unique(r) if (r == u).sum() in (432, 3146, 3138)]          # faixa da cintura e saia
    vs = [V(q) for q in c]
    tun = max(np.unique(r), key=lambda u: (r == u).sum())
    ok = np.isin(r, quer + [tun])
    from mathutils.bvhtree import BVHTree
    alvo = BVHTree.FromPolygons(vs, [list(f.vertices) for f in tec.data.polygons if all(ok[i] for i in f.vertices)])
    centro, nor = V((0, -.035, 1.040)), V((.03, .05, 1)).normalized()
    b = _parte(L.cinta('Cinto', centro, nor, .044, .0045, alvo, None, .0075, 84, .5), CINTO)
    tb = L.arvore(b)
    d = V((.30, -1, 0))
    d = (d - nor * d.dot(nor)).normalized()
    h, hn, _, _ = tb.ray_cast(centro + d * .5, -d, .6)
    f = _parte(fivela(h + hn * .004, hn, nor.cross(hn).normalized(), nor, .030, .029, .0032), FERRO)
    return [b, f]


def frasco():
    c = V((-.176, -.168, .925))
    perfil = ((.004, 0), (.0175, .001), (.0215, .007), (.0225, .020), (.0215, .034), (.0150, .044), (.0085, .050), (.0080, .060), (.0100, .062), (.0100, .066), (.0060, .0665))
    n = 20
    vs = [c + V((r * math.sin(i * 2 * math.pi / n), r * math.cos(i * 2 * math.pi / n), z)) for r, z in perfil for i in range(n)]
    fs = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(perfil) - 1) for i in range(n)]
    v = _parte(L.objeto('Frasco', vs, fs + [tuple(range(n))[::-1]]), FRASCO)
    L.arruma(v)
    pr = ((.0072, .064), (.0078, .074), (.0060, .0765), (.0005, .077))
    vs = [c + V((r * math.sin(i * .628), r * math.cos(i * .628), z)) for r, z in pr for i in range(10)]
    k = _parte(L.objeto('Rolha', vs, [(j * 10 + i, j * 10 + (i + 1) % 10, (j + 1) * 10 + (i + 1) % 10, (j + 1) * 10 + i) for j in range(3) for i in range(10)]), ROLHA)
    L.arruma(k)
    volta = [c + V((.0098 * math.sin(i * .5236), .0098 * math.cos(i * .5236), .056)) for i in range(12)]
    a = _parte(L.tubo('Cordao', volta, [.0016] * 12, None, 6, True), ROLHA)
    alca = _parte(L.tubo('Alca', [c + V((0, .0095, .056)), c + V((.004, .010, .085)), c + V((.006, .006, .118))], [.0015] * 3, None, 6), ROLHA)
    return [v, k, a, alca]


# ------------------------------------------------------------------ pintura
def _tri(arq, p, n, tam):
    """Textura escaneada projetada pelos três lados, sem emenda."""
    a = np.asarray(Image.open(os.path.join(COURO, arq + '.jpg')).convert('RGB'), np.float32) / 255
    H, W = a.shape[:2]
    w = np.abs(n) ** 4
    w /= w.sum(1, keepdims=True) + 1e-9
    s = 0
    for e, (i, j) in enumerate(((1, 2), (0, 2), (0, 1))):
        u, v = (p[:, i] / tam % 1) * W, (p[:, j] / tam % 1) * H
        s = s + a[v.astype(int) % H, u.astype(int) % W] * w[:, e:e + 1]
    return s


def pinta(o):
    import lio_rosto as R
    parte = np.empty(len(o.data.vertices), np.int32)
    o.data.attributes['parte'].data.foreach_get('value', parte)
    c = L.coords(o).copy()
    c2 = c.copy()
    c2[:, 0] += parte * 10.                                  # truque: a peça viaja na coordenada x do atlas
    L.grava(o, c2)
    pos, nor, esc, tris = R.abre_atlas(o)
    L.grava(o, c)
    ok = esc > 0
    p, n = pos[ok], nor[ok]
    k = np.round((p[:, 0] - .0) / 10.).astype(int)
    p[:, 0] -= k * 10.
    y, z = p[:, 1], p[:, 2]
    r1, r2, r3 = R.ruido(p, 14, 4, .55, 1), R.ruido(p, 60, 3, .55, 2), R.ruido(p, 260, 2, .55, 3)
    cor = np.zeros((len(p), 3), np.float32)
    rug, met, ao = np.full(len(p), .7, np.float32), np.zeros(len(p), np.float32), np.ones(len(p), np.float32)
    alto = np.zeros(len(p), np.float32)
    lei, alt = _tri('cor', p, n, .15), _tri('altura', p, n, .15).mean(1)
    lei = lei / lei.mean(0) * .55 + (lei.mean(1) / lei.mean())[:, None] * .45
    mix = lambda w, m: cor.__iadd__((np.array(m, np.float32) - cor) * np.clip(w, 0, 1)[:, None])
    for q, tom in ((BOTA, (.050, .028, .017)), (TIRA, (.032, .018, .012)), (CINTO, (.056, .030, .018)), (SOLA, (.013, .010, .008))):
        m = k == q
        cor[m] = np.array(tom, np.float32) * lei[m] * (1 + .30 * r1[m] + .18 * r2[m])[:, None]
    couro = np.isin(k, (BOTA, TIRA, CINTO, SOLA))
    alto += couro * (alt - .5) * .0009 + couro * r3 * .00012
    rug = np.where(couro, .74 + .10 * r2 + .10 * (1 - alt), rug)
    # gasto claro nos cantos e no bico, barro seco embaixo
    bico = (k == BOTA) * (1 - rampa(y, -.20, -.13)) * (1 - rampa(z, .03, .07))
    mix(bico * np.clip(.25 + r2 * 1.2, 0, 1) * .55, (.105, .066, .041))
    mix((k == BOTA) * rampa(r2, .22, .55) * .30, (.100, .062, .038))
    lama = np.isin(k, (BOTA, SOLA)) * np.clip((1 - rampa(z, .012, .075)) * 1.1 + r1 * .9 - .15, 0, 1)
    mix(lama * np.where(k == SOLA, .22, .42), (.044, .034, .026))
    rug = np.where(couro, np.clip(rug + lama * .18, 0, 1), rug)
    ao *= 1 - .55 * (k == BOTA) * np.exp(-((z - .018) / .005) ** 2)
    ao *= 1 - .45 * (k == BOTA) * rampa(z, .115, .150)       # some dentro das faixas da canela
    # costura: a gáspea e a vira da sola
    def pesponto(d, ao_longo, passo=.0052, larg=.00075):
        t = (ao_longo / passo) % 1
        fio = np.exp(-(d / larg) ** 2) * (np.abs(t - .5) < .34)
        return fio, np.exp(-(d / (larg * 2.4)) ** 2)
    curva = y + .070 - 1.6 * (z - .05) * (z > .05) + .0
    fio, sulco = pesponto(curva * .55, z + p[:, 0])
    m = (k == BOTA) * (z > .024) * (z < .115)
    alto += m * (fio * .0007 - sulco * .0005)
    mix(m * fio * .8, (.200, .160, .110))
    ao *= 1 - .4 * m * (sulco - fio * .6).clip(0, 1)
    fio, sulco = pesponto(z - .0168, np.arctan2(p[:, 0] - .19, -y - .055) * .09, .0060, .0008)
    m = (k == SOLA)
    mix(m * fio * .7, (.070, .053, .036))
    alto += m * fio * .0006
    # cinto: bordas costuradas e furos
    m = k == CINTO
    if m.any():
        nor_ = np.array(V((.03, .05, 1)).normalized())
        h = (p - np.array((0, -.035, 1.040))) @ nor_
        ang = np.arctan2(p[:, 0], -(y + .035)) * .19
        for b in (-.0165, .0165):
            fio, sulco = pesponto(h - b, ang, .0070, .0009)
            alto += m * (fio * .0007 - sulco * .0005)
            mix(m * fio * .75, (.170, .130, .088))
        furo = m * np.exp(-(((ang + .012) % .024 - .012) / .0021) ** 2 - (h / .0021) ** 2) * (ang > .085) * (ang < .22)
        mix(furo, (.008, .006, .005))
        alto -= furo * .0012
        mix(m * rampa(np.abs(h), .0185, .0215) * .6, (.150, .095, .060))
    m = k == FERRO
    cor[m] = np.array((.255, .205, .135), np.float32) * (1 + .35 * r2[m] + .2 * r1[m])[:, None]
    met[m], rug[m] = 1., np.clip(.44 + .20 * r2[m], .25, .9)
    fer = m * rampa(r1 + r2 * .5, .15, .55)
    mix(fer * .7, (.075, .040, .022))
    met -= fer * .7
    m = k == FRASCO
    cor[m] = np.array((.008, .024, .013), np.float32) * (1 + .5 * r1[m] + .6 * rampa(z[m], .93, .965))[:, None]
    rug[m] = np.clip(.12 + .22 * rampa(r2[m], .1, .6), 0, 1)
    m = k == ROLHA
    cor[m] = np.array((.185, .125, .078), np.float32) * (1 + .5 * r2[m] + .4 * r3[m])[:, None]
    rug[m] = .92

    G = np.full((TAM, TAM), np.nan, np.float32)
    G[ok] = alto
    dif = lambda a, b: np.where(np.isnan(a - b), 0, a - b)
    e = np.maximum(esc, 1e-6)
    gu = dif(np.roll(G, -1, 1), np.roll(G, 1, 1)) / (2 * e)
    gv = dif(np.roll(G, 1, 0), np.roll(G, -1, 0)) / (2 * e)
    N = np.stack([-gu, -gv, np.ones_like(gu)], -1)
    N /= np.linalg.norm(N, axis=-1, keepdims=True)
    N[~ok] = (0, 0, 1)
    C, A = np.zeros((TAM, TAM, 3), np.float32), np.zeros((TAM, TAM, 3), np.float32)
    C[ok] = R._srgb(cor * (.55 + .45 * ao)[:, None])
    A[ok] = np.stack([ao, np.clip(rug, .05, 1), np.clip(met, 0, 1)], -1)
    arq = {}
    for q, im in (('cor', C), ('normal', N * .5 + .5), ('orm', A)):
        im = R._espalha_borda(im, ok)
        arq[q] = os.path.join(T.TEX, 'Traje_%s.jpg' % q)
        Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).save(arq[q], quality=93, subsampling=0)
    return arq


# ------------------------------------------------------------------ tudo junto
def faz(tec, couro, arm=None):
    if bpy.data.objects.get('LioTraje'):
        return
    esq = botas(couro)
    outras = cinto(tec) + frasco()
    j = L.une(esq + outras, 'LioTraje')
    for uv in list(j.data.uv_layers):
        j.data.uv_layers.remove(uv)
    j.data.uv_layers.new(name='UVMap')
    j.data.materials.clear()
    bpy.ops.object.select_all(action='DESELECT')
    j.select_set(True)
    bpy.context.view_layer.objects.active = j
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.004, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    j.data.materials.append(T.final('LioTraje', pinta(j)))
    # a bota direita é o espelho da esquerda, com a mesma pintura
    parte = np.empty(len(j.data.vertices), np.int32)
    j.data.attributes['parte'].data.foreach_get('value', parte)
    c = L.coords(j)
    pe = (c[:, 2] < .40)
    bm = bmesh.new()
    bm.from_mesh(j.data)
    bm.verts.ensure_lookup_table()
    fs = [f for f in bm.faces if all(pe[v.index] for v in f.verts)]
    d = bmesh.ops.duplicate(bm, geom=list({v for f in fs for v in f.verts}) + list({e for f in fs for e in f.edges}) + fs)['geom']
    novos = [g for g in d if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.transform(bm, matrix=Matrix.Scale(-1, 4, V((1, 0, 0))), verts=novos)
    bmesh.ops.reverse_faces(bm, faces=[g for g in d if isinstance(g, bmesh.types.BMFace)])
    bm.to_mesh(j.data)
    bm.free()
    for f in j.data.polygons:
        f.use_smooth = True
    j.vertex_groups.clear()
    L.herda(j, tec)
    w = L.le_pesos(j)
    parte = np.empty(len(j.data.vertices), np.int32)
    j.data.attributes['parte'].data.foreach_get('value', parte)
    for i, v in enumerate(j.data.vertices):
        if v.co.z < .40:
            lado = 'Left' if v.co.x > 0 else 'Right'
            if parte[i] in (TIRA, FERRO):
                w[i] = {lado + 'Foot': 1.}
                continue
            t = float(rampa(-v.co.y, .112, .150))
            q = float(rampa(v.co.z, .125, .085))
            w[i] = {lado + 'Toes': t * q, lado + 'Foot': (1 - t) * q, lado + 'LowerLeg': 1 - q}
        elif parte[i] in (FRASCO, ROLHA):
            w[i] = {'Hips': 1.}
    L.pesa(j, w)
    j.data.attributes.remove(j.data.attributes['parte'])
    if arm:
        j.parent = arm
        j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    print('traje:', len(j.data.polygons), 'faces')
    return j
