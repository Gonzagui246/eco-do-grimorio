"""Geometria do Lio: corpo, roupas, acessórios, cabelo e barba. Usado pelo lio.py.

Medidas em metros, frente = -Y, esquerda do Lio = +X. Cada peça vira um objeto com grupos de
vértices (pesos) e um material; o lio.py junta tudo, assa as texturas e exporta.
"""
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector as V, noise
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
SOLA = .018                                   # espessura da sola: levanta o corpo inteiro
CORPO = os.environ.get('LIO_CORPO', 'lio')       # o familia.py troca para a mãe ou o menino
Z = np.load(os.path.join(AQUI, 'dados', 'base_%s.npz' % CORPO))
VB = Z['v'].astype(float) + (0, 0, SOLA)
OSSOS = [str(o) for o in Z['osso']]
PAI = dict(zip(OSSOS, (str(p) for p in Z['pai'])))
A = {o: V(p) + V((0, 0, SOLA)) for o, p in zip(OSSOS, Z['a'])}
B = {o: V(p) + V((0, 0, SOLA)) for o, p in zip(OSSOS, Z['b'])}
PESOS = Z['pesos'].astype(float)
GRUPOS = [str(g) for g in Z['nomes_grupo']]
random.seed(7)


def rampa(x, a, b):
    t = min(1., max(0., (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def ruido(p, esc, semente=0.):
    return noise.noise(V(p) * esc + V((semente, semente * 1.7, -semente)))


# ---------------------------------------------------------------- utilidades de malha
def sombreia(o):
    o.data.shade_smooth()
    return o


def objeto(nome, verts, faces, mat=None):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.validate()
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    if mat:
        me.materials.append(mat)
    me.shade_smooth()
    return o


def coords(o):
    c = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get('co', c)
    return c.reshape(-1, 3)


def grava(o, c):
    o.data.vertices.foreach_set('co', np.asarray(c).ravel())
    o.data.update()


def normais(o):
    c = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get('normal', c)
    return c.reshape(-1, 3)


def aplica(o):
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=True, depsgraph=dg)
    o.modifiers.clear()
    velha = o.data
    o.data = me
    bpy.data.meshes.remove(velha)
    return o


def mod(o, tipo, **k):
    m = o.modifiers.new(tipo, tipo)
    for a, b in k.items():
        setattr(m, a, b)
    return m


def suaviza(o, vezes, fator=.5, z=None):
    """Alisa a malha; `z(co)` devolve quanto alisar em cada ponto."""
    n = len(o.data.vertices)
    ar = np.array([e.vertices[:] for e in o.data.edges])
    c = coords(o)
    g = np.bincount(ar.ravel(), minlength=n)[:, None]
    m = np.array([z(p) for p in c])[:, None] if z else np.ones((n, 1))
    lados = {}                                  # a borda aberta fica parada, senão a peça encolhe
    for p in o.data.polygons:
        for e in p.edge_keys:
            lados[e] = lados.get(e, 0) + 1
    m[sorted({v for e, k in lados.items() if k == 1 for v in e})] = 0
    for _ in range(vezes):
        s = np.zeros_like(c)
        np.add.at(s, ar[:, 0], c[ar[:, 1]])
        np.add.at(s, ar[:, 1], c[ar[:, 0]])
        c += (s / np.maximum(g, 1) - c) * fator * m
    grava(o, c)


def assenta(o, alvo, dist, vezes=1, alisa=0., onde=None):
    """Afasta a peça da superfície `alvo` (BVH) até a distância mínima, alisando entre as passadas."""
    ar = np.array([e.vertices[:] for e in o.data.edges])
    c = coords(o)
    g = np.maximum(np.bincount(ar.ravel(), minlength=len(c)), 1)[:, None]
    for _ in range(vezes):
        if alisa:
            s = np.zeros_like(c)
            np.add.at(s, ar[:, 0], c[ar[:, 1]])
            np.add.at(s, ar[:, 1], c[ar[:, 0]])
            c += (s / g - c) * alisa
        for i, p in enumerate(c):
            if onde and not onde(p):
                continue
            h, n, _, d = alvo.find_nearest(V(p), .05)
            if h:
                f = (V(p) - h).dot(n)
                if f < dist:
                    c[i] = p + np.array(n) * (dist - f)
    grava(o, c)


def corta(o, ponto, normal, onde=None):
    """Remove o que está do lado para onde a normal aponta; `onde(centro)` limita o corte a uma região."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    fs = [f for f in bm.faces if onde is None or onde(f.calc_center_median())]
    geom = fs + list({e for f in fs for e in f.edges}) + list({v for f in fs for v in f.verts})
    bmesh.ops.bisect_plane(bm, geom=geom, plane_co=ponto, plane_no=normal, clear_outer=True)
    bm.to_mesh(o.data)
    bm.free()


def copia(o, nome, mat=None):
    n = o.copy()
    n.data = o.data.copy()
    n.name = nome
    bpy.context.scene.collection.objects.link(n)
    n.data.materials.clear()
    if mat:
        n.data.materials.append(mat)
    return n


def arvore(*objs):
    bm = bmesh.new()
    for o in objs:
        bm.from_mesh(o.data)
    t = BVHTree.FromBMesh(bm)
    bm.free()
    return t


def da_base(nome, grupo, mat=None, filtro=None):
    """Recorta um grupo da base, já com os pesos do esqueleto."""
    q = Z['quads'][Z['grupo'] == GRUPOS.index(grupo)]
    uvq = Z['uvq'][Z['grupo'] == GRUPOS.index(grupo)]
    if filtro is not None:
        m = np.array([filtro(VB[i].mean(0), PESOS[i].mean(0)) for i in q])
        q, uvq = q[m], uvq[m]
    us, inv = np.unique(q, return_inverse=True)
    o = objeto(nome, VB[us], inv.reshape(-1, 4).tolist(), mat)
    o.data.uv_layers.new(name='UVMap').data.foreach_set('uv', Z['uv'][uvq].ravel())
    pesa(o, PESOS[us])
    return o


def pesa(o, w):
    """w: matriz verts x ossos (ordem OSSOS) ou lista de dicionários."""
    o.vertex_groups.clear()
    gs = {}
    for i, linha in enumerate(w):
        it = linha.items() if isinstance(linha, dict) else ((OSSOS[k], linha[k]) for k in np.nonzero(linha > .004)[0])
        for n, p in it:
            if p > .004:
                gs.setdefault(n, []).append((i, p))
    for n in sorted(gs):
        g = o.vertex_groups.new(name=n)
        for i, p in gs[n]:
            g.add([i], float(p), 'REPLACE')


def le_pesos(o):
    nomes = [g.name for g in o.vertex_groups]
    return [{nomes[g.group]: g.weight for g in v.groups} for v in o.data.vertices]


def apara(o, escondido, resto=1.):
    """Tira as faces que nunca aparecem e reduz a malha."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if escondido(f.calc_center_median())], context='FACES')
    bm.to_mesh(o.data)
    bm.free()
    if resto < 1:
        mod(o, 'DECIMATE', ratio=resto)
        aplica(o)


def herda(o, fonte, rigido=False):
    """Copia pesos da superfície mais próxima da fonte (rigido = média única para a peça toda)."""
    w = le_pesos(fonte)
    t = BVHTree.FromPolygons([v.co for v in fonte.data.vertices], [p.vertices for p in fonte.data.polygons])
    out = []
    for v in o.data.vertices:
        p, _, f, _ = t.find_nearest(v.co)
        d, soma = {}, 0
        for i in fonte.data.polygons[f].vertices:
            k = 1 / ((fonte.data.vertices[i].co - p).length + .002)
            soma += k
            for n, x in w[i].items():
                d[n] = d.get(n, 0) + x * k
        out.append({n: x / soma for n, x in d.items()})
    if rigido:
        m = {}
        for d in out:
            for n, x in d.items():
                m[n] = m.get(n, 0) + x / len(out)
        out = [m] * len(out)
    pesa(o, out)


def espessura(o, e, borda=True):
    mod(o, 'SOLIDIFY', thickness=e, offset=-1, use_rim=borda)
    return aplica(o)


def chanfra(o, larg, seg=2):
    mod(o, 'BEVEL', width=larg, segments=seg, limit_method='ANGLE', angle_limit=.6)
    return aplica(o)


def tubo(nome, pts, raios, mat, n=10, fechado=False, secao=None):
    """Varre uma seção ao longo dos pontos. secao(i, a) -> raio multiplicador."""
    pts = [V(p) for p in pts]
    m = len(pts)
    vs, a = [], None
    for i, p in enumerate(pts):
        t = (pts[(i + 1) % m] - pts[i - 1]) if fechado else (pts[min(i + 1, m - 1)] - pts[max(i - 1, 0)])
        t.normalize()
        a = (a - t * a.dot(t)).normalized() if a else t.orthogonal().normalized()
        b = t.cross(a)
        r = raios[i] if hasattr(raios, '__len__') else raios
        for k in range(n):
            g = 2 * math.pi * k / n
            vs.append(p + (a * math.cos(g) + b * math.sin(g)) * r * (secao(i, g) if secao else 1))
    fs = [(i * n + k, i * n + (k + 1) % n, ((i + 1) % m) * n + (k + 1) % n, ((i + 1) % m) * n + k)
          for i in range(m if fechado else m - 1) for k in range(n)]
    if not fechado:
        fs += [tuple(range(n))[::-1], tuple(range((m - 1) * n, m * n))]
    return objeto(nome, vs, fs, mat)


def cinta(nome, centro, normal, larg, esp, alvo, mat, folga=.002, n=64, alcance=.6, irregular=0., arco=None):
    """Tira de couro/pano que abraça a superfície `alvo` (BVH) no plano dado."""
    c, nn = V(centro), V(normal).normalized()
    u = nn.orthogonal().normalized()
    w = nn.cross(u)
    linhas = []
    for i in range(n):
        g = 2 * math.pi * i / n
        d = u * math.cos(g) + w * math.sin(g)
        if arco and not arco(d):
            linhas.append(None)
            continue
        lin = []
        desv = irregular * math.sin(g * 3 + 1) + irregular * .6 * math.sin(g * 7)
        for s in (-1, -.5, .5, 1):
            o = c + nn * (s * larg / 2 + desv)
            h = alvo.ray_cast(o + d * alcance, -d, alcance)[0]
            lin.append((h or o + d * .05, d))
        linhas.append(lin)
    # tira esticada: não entra nos vãos (fecho convexo aproximado por vizinhança)
    raio = [[(l[k][0] - (c + nn * (nn.dot(l[k][0] - c)))).length if l else 0 for k in range(4)] for l in linhas]
    for _ in range(12):
        for i in range(n):
            if linhas[i] is None or linhas[i - 1] is None or linhas[(i + 1) % n] is None:
                continue
            for k in range(4):
                raio[i][k] = max(raio[i][k], (raio[i - 1][k] + raio[(i + 1) % n][k]) / 2 * math.cos(2 * math.pi / n) ** .5)
    vs, ok = [], []
    for i, l in enumerate(linhas):
        if l is None:
            continue
        ok.append(i)
        for k, s in enumerate((-1, -.5, .5, 1)):
            h, d = l[k]
            base = c + nn * nn.dot(h - c)
            bojo = 1 if k in (1, 2) else .55
            vs.append(base + d * (raio[i][k] + folga + esp * bojo))
        for k in (3, 0):
            h, d = l[k]
            vs.append(c + nn * nn.dot(h - c) + d * (raio[i][k] - .002))
    m = len(ok)
    fs = [(a * 6 + k, a * 6 + (k + 1) % 6, ((a + 1) % m) * 6 + (k + 1) % 6, ((a + 1) % m) * 6 + k)
          for a in range(m) if (ok[(a + 1) % m] - ok[a]) % n == 1 for k in range(6)]
    o = objeto(nome, vs, fs, mat)
    arruma(o)
    return o


def arruma(o):
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(o.data)
    bm.free()


def caixa(nome, centro, eixos, tam, mat, chanfro=.006, forma=None):
    """Bloco arredondado. eixos = (x, y, z) unitários; forma(co -1..1) ajusta o volume."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=2)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=3, use_grid_fill=True)
    R = Matrix((eixos[0], eixos[1], eixos[2])).transposed()
    for v in bm.verts:
        c = forma(v.co.copy()) if forma else v.co
        v.co = V(centro) + R @ V((c.x * tam[0] / 2, c.y * tam[1] / 2, c.z * tam[2] / 2))
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(mat)
    if chanfro:
        chanfra(o, chanfro)
    o.data.shade_smooth()
    return o


def simula(o, colisores, quadros, pino=None, massa=.3, encolhe=0., rigidez=8, flexao=.4, dist=.004):
    """Assenta o pano sobre o corpo com a simulação do Blender."""
    sc = bpy.context.scene
    for c in colisores:
        c.modifiers.new('col', 'COLLISION')
        c.collision.thickness_outer = dist
        c.collision.cloth_friction = 12
    m = mod(o, 'CLOTH')
    s = m.settings
    s.quality, s.mass, s.air_damping = 6, massa, 2
    s.tension_stiffness = s.compression_stiffness = s.shear_stiffness = rigidez
    s.bending_stiffness = flexao
    s.shrink_min = encolhe
    if pino:
        s.vertex_group_mass = pino
    m.collision_settings.distance_min = dist
    m.point_cache.frame_start, m.point_cache.frame_end = 1, quadros
    for f in range(1, quadros + 1):
        sc.frame_set(f)
    aplica(o)
    sc.frame_set(1)
    for c in colisores:
        c.modifiers.clear()


# ---------------------------------------------------------------- corpo
def corpo(M):
    ih = [OSSOS.index(n) for n in ('Head', 'Neck', 'Jaw', 'LeftEye', 'RightEye')]
    im = [i for i, n in enumerate(OSSOS) if 'Hand' in n or any(d in n for d in ('Thumb', 'Index', 'Middle', 'Ring', 'Little'))]
    cab = da_base('Cabeca', 'body', M['Pele'], lambda c, w: w[ih].sum() > .02 or (abs(c[0]) < .12 and (c[2] > 1.44 or (c[2] > 1.32 and c[1] < -.04))))
    maos = da_base('Maos', 'body', M['Pele'], lambda c, w: w[im].sum() > .02 or abs(c[0]) > .47)
    return cab, maos


def olhos(M):
    out = []
    for lado, s in (('Left', 1), ('Right', -1)):
        q = Z['quads'][Z['grupo'] == GRUPOS.index('helper-%s-eye' % ('l' if s > 0 else 'r'))]
        p = VB[np.unique(q)]
        c, r = (p.max(0) + p.min(0)) / 2, (p.max(0) - p.min(0)).max() / 2
        frente = (V((0, -1, -.06))).normalized()
        a = frente.orthogonal().normalized()
        b = frente.cross(a)
        n, m, vs, fs, uv = 20, 12, [], [], []
        for i in range(m + 1):
            t = math.pi * .62 * i / m
            for k in range(n):
                g = 2 * math.pi * k / n
                rr = r * (1 + .035 * math.exp(-(t / .36) ** 4))          # córnea
                vs.append(V(c) + (frente * math.cos(t) + (a * math.cos(g) + b * math.sin(g)) * math.sin(t)) * rr)
                uv.append((.5 + math.cos(g) * t / math.pi * .8, .5 + math.sin(g) * t / math.pi * .8))
        fs = [(i * n + k, (i + 1) * n + k, (i + 1) * n + (k + 1) % n, i * n + (k + 1) % n) for i in range(m) for k in range(n)]
        o = objeto('Olho' + lado, vs, fs, M['Olho'])
        arruma(o)
        l = o.data.uv_layers.new(name='UVMap').data
        for lp in o.data.loops:
            l[lp.index].uv = uv[lp.vertex_index]
        pesa(o, [{lado + 'Eye': 1.}] * len(vs))
        out.append(o)
    return out


# ---------------------------------------------------------------- roupas
def manequim():
    """Superfície lisa do corpo (malha de ajuste da base), subdividida: molde de todas as roupas."""
    o = da_base('Manequim', 'helper-tights')
    mod(o, 'SUBSURF', levels=1, render_levels=1)
    aplica(o)
    return o


def infla(o, f):
    c, n = coords(o), normais(o)
    grava(o, c + n * np.array([f(p) for p in c])[:, None])


def bota(M, corpo_todo, lado, s):
    """Pé e canela viram um volume único (sem dedos), com sola e cano dobrado."""
    o = copia(corpo_todo, 'Bota' + lado, M['CouroBota'])
    corta(o, V((0, 0, .40)), V((0, 0, 1)))
    corta(o, V((0, 0, 0)), V((-s, 0, 0)))
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bm.to_mesh(o.data)
    bm.free()
    infla(o, lambda p: .011 + .010 * rampa(p[2], .20, .38))
    mod(o, 'REMESH', mode='VOXEL', voxel_size=.0075)
    aplica(o)
    suaviza(o, 14, .5, lambda p: .35 + .65 * (1 - rampa(p[1], -.17, -.10)))
    c = coords(o)
    meio = np.array([s * .19, -.05])
    for p in c:
        k = 1 - rampa(p[2], .018, .030)
        if k > 0:                                                   # sola: mais larga e reta embaixo
            d = p[:2] - meio
            p[:2] += d / (np.linalg.norm(d) + 1e-6) * .006 * k
            salto = p[1] > -.012
            arco = -.075 < p[1] < -.012
            p[2] = max(p[2], .010 if arco else 0) if p[2] > .012 else (.010 if arco else 0)
        if p[1] < -.12 and p[2] > .03:
            p[2] += .006 * rampa(-p[1], .12, .18)
        # rugas no tornozelo e no peito do pé
        p[1] += .0035 * math.sin(p[2] * 210 + p[0] * 25) * rampa(p[2], .075, .11) * (1 - rampa(p[2], .15, .22))
    grava(o, c)
    corta(o, V((0, 0, .372)), V((0, .05, 1)))
    mod(o, 'DECIMATE', ratio=.36)
    aplica(o)
    arruma(o)
    o.data.shade_smooth()
    herda(o, corpo_todo)
    w = le_pesos(o)
    for i, v in enumerate(o.data.vertices):                          # um pé só, sem dedos soltos
        if v.co.z < .10:
            d = rampa(v.co.y, -.125, -.165)
            k = rampa(v.co.z, .115, .075)
            w[i] = {lado + 'Toes': d * k, lado + 'Foot': (1 - d) * k, lado + 'LowerLeg': 1 - k}
    pesa(o, w)
    return o


def une(objs, nome):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = nome
    return o


