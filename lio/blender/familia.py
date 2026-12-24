"""Figuras do sonho que abre o Capítulo 1: a mãe de capa e o Lio criança.

Uso:   LIO_CORPO=mae python familia.py        (ou LIO_CORPO=menino)
Saída: ../assets/characters/sonho/<mae|menino>.glb      (com LIO_ROUPA=breu: <mae|menino>_breu.glb, o sonho da lanterna)
O corpo vem de prepara_base.py; o esqueleto e a cinemática são os mesmos do Lio.
O rosto da mãe fica sempre na sombra do capuz: o Lio não consegue se lembrar dele.
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector as V

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
QUEM = os.environ.setdefault('LIO_CORPO', 'mae')
FONTES = os.environ.get('LIO_POLYHAVEN', os.path.join(AQUI, 'casa', 'polyhaven'))
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'sonho')
BREU = os.environ.get('LIO_ROUPA') == 'breu'
TEX = os.path.join(AQUI, 'texturas')

import lio_animacao as G  # noqa: E402
import lio_modelo as L    # noqa: E402

A, B, OSSOS = L.A, L.B, L.OSSOS
rampa, ruido = L.rampa, L.ruido
ALTO = B['Head'].z
TRONCO = ('Hips', 'Spine', 'Chest', 'UpperChest', 'Neck', 'Head', 'Jaw', 'LeftShoulder', 'RightShoulder', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg')
IT = [OSSOS.index(n) for n in TRONCO]
IH = [OSSOS.index(n) for n in ('Head', 'Neck', 'Jaw', 'LeftEye', 'RightEye')]
IP = [OSSOS.index(n) for n in ('LeftFoot', 'RightFoot', 'LeftToes', 'RightToes')]
IM = [i for i, n in enumerate(OSSOS) if 'Hand' in n or any(d in n for d in ('Thumb', 'Index', 'Middle', 'Ring', 'Little'))]


# ---------------------------------------------------------------- materiais
def tecido(nome, fonte, cor, rug=1.):
    """Textura escaneada multiplicada por uma cor, já gravada junta (o glTF não multiplica nós)."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes['Principled BSDF']
    pasta = os.path.join(FONTES, 'texturas', fonte)
    for arq, dest in (('cor', 'Base Color'), ('normal', 'Normal')):
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = bpy.data.images.load(os.path.join(pasta, arq + '.jpg'))
        if arq == 'cor':
            px = np.empty(len(n.image.pixels), np.float32)
            n.image.pixels.foreach_get(px)
            px = px.reshape(-1, 4)
            px[:, :3] = px[:, :3].mean(1, keepdims=True) * .65 + px[:, :3] * .35
            px[:, :3] *= np.array(cor, np.float32) / px[:, :3].mean(0)
            im = bpy.data.images.new(nome, *n.image.size)
            im.pixels.foreach_set(px.clip(0, 1).ravel())
            im.pack()
            n.image = im
            t.links.new(n.outputs[0], b.inputs[dest])
        else:
            n.image.colorspace_settings.name = 'Non-Color'
            k = t.nodes.new('ShaderNodeNormalMap')
            t.links.new(n.outputs[0], k.inputs['Color'])
            t.links.new(k.outputs[0], b.inputs[dest])
    b.inputs['Roughness'].default_value = rug
    m.use_backface_culling = False
    return m


def liso(nome, cor, rug):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*cor, 1)
    b.inputs['Roughness'].default_value = rug
    return m


def uv_caixa(o, metros=.5):
    """UV por projeção na direção principal de cada face."""
    l = (o.data.uv_layers.get('UVMap') or o.data.uv_layers.new(name='UVMap')).data
    for p in o.data.polygons:
        n = [abs(x) for x in p.normal]
        e = ((1, 2), (0, 2), (0, 1))[n.index(max(n))]
        for i in p.loop_indices:
            c = o.data.vertices[o.data.loops[i].vertex_index].co
            l[i].uv = (c[e[0]] / metros, c[e[1]] / metros)


# ---------------------------------------------------------------- panos que caem do corpo
def eixo(z):
    """Centro do corpo na altura z (acompanha pescoço e cabeça)."""
    pts = ((0, V((0, .0, 0))), (A['Hips'].z, V((0, A['Hips'].y - .01, 0))), (A['UpperChest'].z, V((0, A['UpperChest'].y - .02, 0))),
           (A['Neck'].z, V((0, A['Neck'].y - .01, 0))), (A['Head'].z, V((0, A['Head'].y - .02, 0))), (9, V((0, A['Head'].y - .02, 0))))
    for (a, p), (b, q) in zip(pts, pts[1:]):
        if z <= b:
            return p.lerp(q, (z - a) / (b - a)) + V((0, 0, z))


def queda(nome, mat, alvo, z0, z1, nv, nu, folga, abre, dobra, alarga, semente, uv=.45, topo=0):
    """Pano em volta do corpo de z0 até z1. folga(v,g), abre(z) = meia abertura na frente em graus (0 = fechado)."""
    arv = L.arvore(alvo)
    raio = np.zeros((nv, nu + 1))
    zs = [z0 + (z1 - z0) * j / (nv - 1) for j in range(nv)]
    ang = lambda z, i: abre(z) + (360 - 2 * abre(z)) * i / nu
    for j, z in enumerate(zs):
        for i in range(nu + 1):
            g = math.radians(ang(z, i))
            d = V((math.sin(g), -math.cos(g), 0))
            c = eixo(z)
            h, *_ = arv.ray_cast(c + d * .9, -d)
            r = (h - c).dot(d) if h else 0
            raio[j, i] = max(r, .02) + folga(z, g)
    # o pano estica por cima das reentrâncias: alisa pegando sempre o maior valor
    for _ in range(10):
        m = raio.copy()
        m[1:-1] = np.maximum(m[1:-1], (raio[:-2] + raio[2:]) / 2)
        m[:, 1:-1] = np.maximum(m[:, 1:-1], (raio[:, :-2] + raio[:, 2:]) / 2)
        if abre(z1) == 0:
            m[:, 0] = m[:, -1] = np.maximum(m[:, 0], (m[:, 1] + m[:, -2]) / 2)
        raio = m
    if topo:                                          # capuz: cai reto da cabeça aos ombros e fecha em cima
        for j in range(1, nv):
            if zs[j - 1] < topo:
                raio[j] = np.maximum(raio[j], raio[j - 1] * .992)
        for j, z in enumerate(zs):
            raio[j] *= math.sqrt(max(0, 1 - (max(0, z - topo) / (z0 - topo)) ** 2))
    vs, uvs = [], []
    for j, z in enumerate(zs):
        v = j / (nv - 1)
        for i in range(nu + 1):
            gr = math.radians(ang(z, i))
            k = rampa(v, .12, .75)
            x = dobra * (math.sin(gr * 11 + semente + math.sin(gr * 2)) + .55 * math.sin(gr * 19 + 2 * semente + v * 1.5))
            x += dobra * 1.3 * ruido((math.sin(gr) * 2, math.cos(gr) * 2, v * 1.6), 1.6, semente)
            r = raio[j, i] + x * k + alarga * v * v + .006 * ruido((math.sin(gr) * 3, math.cos(gr) * 3, z * 9), 1.5, semente)
            zz = z + (.02 * math.sin(gr * 5 + semente) + .02 * ruido((gr * 3, 0, 0), 1, semente)) * rampa(v, .8, 1)
            c = eixo(z)
            vs.append(V((c.x + math.sin(gr) * r, c.y - math.cos(gr) * r, zz)))
            uvs.append((math.radians(ang(z, i)) * .28 / uv, z / uv))
    n = nu + 1
    fs = [(j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1) for j in range(nv - 1) for i in range(nu)]
    o = L.objeto(nome, vs, fs, mat)
    l = o.data.uv_layers.new(name='UVMap').data
    for lp in o.data.loops:
        l[lp.index].uv = uvs[lp.vertex_index]
    return o


def pesa_queda(o, solto=.6):
    """Tronco em cima; da cintura para baixo o pano segue as pernas, repartido pelo lado."""
    q, j, t = A['Hips'].z, A['LeftLowerLeg'].z, A['LeftFoot'].z
    cadeia = [('Hips', q), ('Spine', A['Spine'].z), ('Chest', A['Chest'].z), ('UpperChest', A['UpperChest'].z + .06), ('Neck', A['Neck'].z + .03), ('Head', A['Head'].z + .04)]
    w = []
    for v in o.data.vertices:
        p = v.co
        if p.z > q:
            for (a, za), (b, zb) in zip(cadeia, cadeia[1:]):
                if p.z <= zb:
                    k = rampa(p.z, za, zb)
                    w.append({a: 1 - k, b: k})
                    break
            else:
                w.append({'Head': 1.})
            continue
        e = rampa(p.x, -.16, .16)
        alto = rampa(p.z, q, q - .22) * solto
        baixo = rampa(p.z, j + .12, j - .16)
        d = {'Hips': 1 - alto}
        for lado, k in (('Left', e), ('Right', 1 - e)):
            d[lado + 'UpperLeg'] = alto * k * (1 - baixo)
            d[lado + 'LowerLeg'] = alto * k * baixo
        w.append({n: x for n, x in d.items() if x > .003})
    L.pesa(o, w)


# ---------------------------------------------------------------- corpo e roupa
def pele():
    m = liso('Pele', (.46, .27, .19) if QUEM == 'mae' else (.50, .30, .215), .58)
    pesc = A['UpperChest'].z + .05
    o = L.da_base('Pele', 'body', m, lambda c, w: w[IH].sum() > .02 or w[IM].sum() > .02 or (c[2] > pesc and w[IT].sum() > .5))
    return o


def couro_cabeludo(cab, cor):
    """Casca escura debaixo das mechas, para o risco do cabelo não parecer calvo."""
    import lio_pelos as H
    oz, cy = A['LeftEye'].z, A['Head'].y

    def fora(c):
        fi = math.degrees(math.atan2(abs(c.x), -(c.y - cy + .02)))
        return (c.z - oz) / (ALTO - oz) < H.altura_cabelo(fi) + .03 or c.z < A['Neck'].z
    o = L.copia(cab, 'Couro cabeludo', liso('Raiz', cor, .9))
    L.apara(o, fora)
    L.infla(o, lambda p: .0025)
    return o


def cabelo(cab, mat, comp, n, capuz=False):
    import lio_pelos as H
    arv = L.arvore(cab)
    rnd = random.Random(4)
    oz, topo = A['LeftEye'].z, ALTO
    esc = (topo - oz) / .115
    cy = A['Head'].y

    def dens(c):
        fi = math.degrees(math.atan2(abs(c.x), -(c.y - cy + .02)))
        h = (c.z - oz) / (topo - oz)
        if capuz and (fi > 75 or h > H.altura_cabelo(fi) + .75):      # debaixo do capuz só aparece a franja
            return 0.
        return 1. if h > H.altura_cabelo(fi) and c.z > A['Neck'].z else 0.
    lst = []
    for p in H.pontos(cab, n, dens, 9):
        _, nn, _, _ = arv.find_nearest(p)
        frente = rampa(-(p.y - cy), .02, .09)
        if capuz:
            d0 = V((math.copysign(1.2, p.x), .10, -.5)) + V((rnd.gauss(0, .1), 0, 0))
        else:
            d0 = nn * .15 + V((p.x * 4, .25 - .75 * frente, -.35)) + V((rnd.gauss(0, .25), rnd.gauss(0, .25), 0))
        c = comp * rnd.uniform(.75, 1.2) * (.8 if frente > .5 and not capuz else 1)
        pts, nr = H.cresce(p, nn, 8, c, d0, .9, .004 * esc + rnd.uniform(0, .007), arv, rnd, .002, .05)
        lst.append((pts, nr, lambda t, l=rnd.uniform(.022, .034) * esc: l * (1 - .35 * t), rnd.randrange(0, 5)))
    o = H.tiras('Cabelo', lst, mat)
    L.pesa(o, [{'Head': 1.}] * len(o.data.vertices))
    return o


def veste_mae():
    la = tecido('Capa', 'hessian_230_1k', (.060, .052, .047))
    linho = tecido('Vestido', 'hessian_230_1k', (.105, .058, .034) if BREU else (.135, .120, .102))
    couro = tecido('Couro', 'brown_leather_1k', (.075, .048, .032), .8)
    corpo = L.da_base('Alvo', 'body', None, lambda c, w: w[IT].sum() > .55)
    man = L.manequim()
    out = [pele()]
    # corpete e mangas
    c = L.copia(man, 'Corpete', linho)
    L.corta(c, V((0, 0, A['Hips'].z - .04)), V((0, 0, -1)))
    L.corta(c, V((0, -.02, A['Neck'].z + .015)), V((0, -.25, 1)))
    ea = (A['LeftHand'] - A['LeftLowerArm']).normalized()
    for s in (1, -1):
        L.corta(c, V((A['LeftHand'].x * s, *A['LeftHand'][1:])) - V((ea.x * s, *ea[1:])) * .01, V((ea.x * s, *ea[1:])))
    comeco = A['LeftLowerArm'].x
    L.infla(c, lambda p: .010 + .016 * rampa(abs(p[0]), comeco, A['LeftHand'].x) + .005 * ruido(p, 16, 2))
    uv_caixa(c, .20)
    out.append(c)
    # saia do vestido
    s = queda('Saia', linho, corpo, A['Hips'].z + .09, .035, 26, 110, lambda z, g: .014, lambda z: 0, .017, .10, 1.7, .35)
    pesa_queda(s, .75)
    out.append(s)
    cz = V((0, A['Hips'].y, A['Hips'].z + .085))
    f = L.cinta('Cinto', cz, V((0, 0, 1)), .05, .006, L.arvore(s), couro)
    L.pesa(f, [{'Hips': .5, 'Spine': .5}] * len(f.data.vertices))
    uv_caixa(f, .3)
    out.append(f)
    if BREU:                                                   # sem capa: avental claro e o cabelo preso
        av = L.copia(s, 'Avental', tecido('Avental', 'hessian_230_1k', (.36, .32, .26)))
        L.apara(av, lambda c: abs(math.degrees(math.atan2(c.x, -(c.y - A['Hips'].y)))) > 52 or c.z < .20)
        L.infla(av, lambda p: .007)
        out.append(av)
        out.append(couro_cabeludo(out[0], (.022, .015, .011)))
        pelo = fios((.30, .21, .15))
        out.append(cabelo(out[0], pelo, .085, 1100))
        nuca = V((0, A['Head'].y + .125, A['LeftEye'].z + .015))
        for k in range(9):
            a = k * .7
            pts = [nuca + V((math.cos(a + j * .55) * .034, .012 * math.sin(k) + .010, math.sin(a + j * .55) * .040)) for j in range(8)]
            o = L.tubo('Coque%d' % k, pts, .017, liso('Raiz', (.022, .015, .011), .9), 8, False, lambda i, g: 1 + .18 * math.sin(g * 4))
            L.pesa(o, [{'Head': 1.}] * len(o.data.vertices))
            uv_caixa(o, .2)
            out.append(o)
        return out
    # capa com capuz: abre na frente, mais fechada no pescoço
    olho, pesc = A['LeftEye'].z, A['Neck'].z

    def abre(z):
        if z > pesc:
            return 15 + 24 * rampa(z, pesc + .01, olho) - 38 * rampa(z, olho + .015, ALTO + .012)
        return 15 + 33 * rampa(z, pesc - .04, pesc - .40)

    def folga(z, g):
        frente = rampa(math.cos(g), .0, .75)
        if z > pesc - .02:
            return .026 + .006 * rampa(z, pesc, olho) + frente * .070 * rampa(z, pesc, olho)
        return .034
    capa = queda('Capa', la, corpo, ALTO + .040, .10, 70, 96, folga, abre, .024, .10, 4.2, .40, ALTO - .045)
    pesa_queda(capa, .55)
    # os ombros da capa acompanham um pouco os braços
    for v in capa.data.vertices:
        if A['UpperChest'].z - .12 < v.co.z < A['Neck'].z and abs(v.co.x) > .13:
            for g in v.groups:
                g.weight *= .55
            capa.vertex_groups.get('LeftShoulder' if v.co.x > 0 else 'RightShoulder') or capa.vertex_groups.new(name='LeftShoulder' if v.co.x > 0 else 'RightShoulder')
            capa.vertex_groups['LeftShoulder' if v.co.x > 0 else 'RightShoulder'].add([v.index], .45, 'REPLACE')
    capa = L.espessura(capa, .006) or capa
    out.append(capa)
    # mechas que escapam do capuz
    out.append(couro_cabeludo(out[0], (.030, .022, .016)))
    out.append(cabelo(out[0], fios((.42, .30, .22)), .12, 260, True))
    return out


def fios(tom):
    import lio_textura as T
    arq = os.path.join(TEX, 'fios.png')
    if not os.path.exists(arq):
        T.textura_fios(arq)
    from PIL import Image
    im = Image.open(arq)
    r, g, b, a = im.split()
    escuro = [c.point(lambda x, k=k: int(x * k)) for c, k in zip((r, g, b), tom)]
    novo = os.path.join(TEX, 'fios_%s%s.png' % (QUEM, '_breu' if BREU else ''))
    Image.merge('RGBA', (*escuro, a)).save(novo)
    return T.final('SonhoPelo', {'cor': novo}, True, .6)


def veste_menino():
    la = tecido('Tunica', 'hessian_230_1k', (.300, .245, .170) if BREU else (.125, .098, .075))
    escuro = tecido('Calca', 'hessian_230_1k', (.090, .062, .042) if BREU else (.050, .048, .050))
    lenco = tecido('Cachecol', 'hessian_230_1k', (.150, .060, .045))
    couro = tecido('Couro', 'brown_leather_1k', (.065, .043, .030), .8)
    corpo = L.da_base('Alvo', 'body', None, lambda c, w: w[IT].sum() > .55)
    man = L.manequim()
    out = [pele()]
    q = A['Hips'].z
    c = L.copia(man, 'Calca', escuro)
    L.corta(c, V((0, 0, q + .05)), V((0, 0, 1)))
    L.corta(c, V((0, 0, .07)), V((0, 0, -1)))
    L.infla(c, lambda p: .012 + .005 * ruido(p, 20, 3))
    uv_caixa(c, .3)
    out.append(c)
    t = L.copia(man, 'Camisa', la)
    L.corta(t, V((0, 0, q)), V((0, 0, -1)))
    L.corta(t, V((0, -.02, A['Neck'].z + .01)), V((0, -.2, 1)))
    ea = (A['LeftHand'] - A['LeftLowerArm']).normalized()
    for s in (1, -1):
        L.corta(t, V((A['LeftHand'].x * s, *A['LeftHand'][1:])), V((ea.x * s, *ea[1:])))
    L.infla(t, lambda p: .013 + .010 * rampa(abs(p[0]), A['LeftUpperArm'].x + .05, A['LeftHand'].x) + .005 * ruido(p, 20, 5))
    uv_caixa(t, .3)
    out.append(t)
    s = queda('Barra', la, corpo, q + .10, A['LeftLowerLeg'].z + .04, 16, 72, lambda z, g: .017, lambda z: 0, .010, .045, 2.2, .3)
    pesa_queda(s, .7)
    out.append(s)
    f = L.cinta('Cinto', V((0, A['Hips'].y, q + .09)), V((0, 0, 1)), .032, .005, L.arvore(s), couro)
    L.pesa(f, [{'Hips': .5, 'Spine': .5}] * len(f.data.vertices))
    uv_caixa(f, .3)
    out.append(f)
    # botinas: o próprio pé, inflado
    b = L.da_base('Botas', 'body', couro, lambda c, w: w[IP].sum() > .02 or c[2] < A['LeftFoot'].z + .07)
    L.suaviza(b, 14)
    L.infla(b, lambda p: .014)
    uv_caixa(b, .3)
    out.append(b)
    if BREU:                                                   # em vez do cachecol, o cordão no peito e a bolsinha no cinto
        arv = L.arvore(t)
        topo = A['Neck'].z - .005
        for k in range(4):
            z = topo - .028 - .022 * k
            for sg in (1, -1):
                pts = []
                for j in range(5):
                    x, zz = sg * (.018 - .009 * j), z - .0055 * j
                    h, *_ = arv.ray_cast(V((x, -.6, zz)), V((0, 1, 0)))
                    pts.append((h or V((x, -.1, zz))) + V((0, -.003, 0)))
                o = L.tubo('Cordao%d%d' % (k, sg), pts, .0028, couro, 6, False)
                L.pesa(o, [{'UpperChest': 1.}] * len(o.data.vertices))
                uv_caixa(o, .2)
                out.append(o)
        ab = L.arvore(s)
        g = math.radians(48)
        d = V((math.sin(g), -math.cos(g), 0))
        cz = V((0, A['Hips'].y, q + .055))
        h, *_ = ab.ray_cast(cz + d * .9, -d)
        c0 = (h or cz + d * .15) + d * .018
        lado = V((-d.y, d.x, 0))
        pts = [c0 + V((0, 0, .040 - .016 * j)) for j in range(6)]
        o = L.tubo('Bolsa', pts, [.018, .034, .043, .046, .042, .024], couro, 14, False, lambda i, a: 1 - .30 * abs(math.cos(a)))
        L.pesa(o, [{'Hips': 1.}] * len(o.data.vertices))
        uv_caixa(o, .2)
        out.append(o)
        out.append(couro_cabeludo(out[0], (.024, .017, .012)))
        out.append(cabelo(out[0], fios((.32, .22, .16)), .105, 1100))
        return out
    # cachecol grande demais para ele, em duas voltas e uma ponta nas costas
    pc = eixo(A['Neck'].z + .012)
    for k, (dz, r) in enumerate(((0, .070), (.030, .062))):
        pts = [pc + V((math.sin(a) * r * 1.12, -math.cos(a) * r + .004, dz + .010 * math.sin(a * 2 + k * 2) - .012 * math.cos(a))) for a in np.linspace(0, 2 * math.pi, 40, endpoint=False)]
        o = L.tubo('Volta%d' % k, pts, .027, lenco, 14, True, lambda i, g, k=k: 1 + .16 * math.sin(g * 5 + i * .35 + k) + .10 * math.sin(i * .9 + k))
        L.pesa(o, [{'UpperChest': .5, 'Neck': .5}] * len(o.data.vertices))
        uv_caixa(o, .25)
        out.append(o)
    topo = pc + V((.03, .075, -.005))
    pts = [topo + V((.010 * math.sin(i), .012 + .006 * i, -.036 * i)) for i in range(8)]
    o = L.tubo('Ponta', pts, [.030, .036, .040, .042, .043, .044, .045, .046], lenco, 14, False, lambda i, g: .30 + .75 * abs(math.cos(g)))
    L.pesa(o, [{'UpperChest': 1.}] * len(o.data.vertices))
    uv_caixa(o, .25)
    out.append(o)
    out.append(couro_cabeludo(out[0], (.028, .021, .016)))
    out.append(cabelo(out[0], fios((.36, .26, .20)), .095, 1000))
    return out


# ---------------------------------------------------------------- poses
def mao_em(p, lado, alvo, dedos, palma, polo, curva=(12, 16, 10), polegar=10):
    """Leva a mão a um ponto com os dedos e a palma nas direções dadas."""
    esp = (lambda v: V((-v.x, v.y, v.z))) if lado == 'Left' else (lambda v: V(v))
    p.braco(lado, V(alvo), V(polo))
    p.fixa(lado + 'Hand', G.gira(esp(G.F0), esp(G.N0), V(dedos), V(palma)))
    p.mao(lado, curva, polegar)


def corrida_mae(f):
    """Corre curvada, puxando o menino pela mão esquerda, que fica para trás."""
    c = dict(ciclo=2.0, apoio=.42, altura=.16, sai=50, bate=4, agacha=.10, sobe=-.028, pico=.20, ginga=.012, giro_q=7, giro_t=5, cai=3, inclina=17, curva=6,
             fecha=.10, braco=(2, 30), abre=15, cotovelo=70, olha=6)
    k = f / LARGO

    def direita(p, f):
        b = math.cos(G.PI2 * (f - .04))
        # segura a capa junto do peito
        mao_em(p, 'Right', p.p['UpperChest'] + V((.03, -.24 - .015 * b, -.06 + .012 * b)), (.8, -.15, .5), (.1, 1, -.1), (-.7, .1, -.8), (50, 60, 40), 25)
    p = CORRIDA(dict(c, mao=direita))(f)
    for o in [x for x in p.r if x.startswith('Left') and ('Arm' in x or 'Hand' in x or any(d in x for d in ('Thumb', 'Index', 'Middle', 'Ring', 'Little')))]:
        p.r.pop(o)
    p.g.clear()
    p.p.clear()
    p.fecha()
    s = .02 * math.sin(G.PI2 * 2 * k)
    mao_em(p, 'Left', MAOS + V((0, 0, s)), (.2, .75, -.65), (-.95, .1, -.2), (.6, .5, -.4), (50, 55, 35), 30)
    return p.fecha()


CORRIDA, LARGO = G.locomocao, 1.
# ponto onde as mãos se encontram, visto da mãe; o menino corre atrás e à esquerda dela
MAOS = V((.36, .30, .80))
MENINO = V((.52, .62, 0))


def corrida_menino(f):
    c = dict(ciclo=1.0, apoio=.42, altura=.13, sai=50, bate=4, agacha=.035, sobe=-.020, pico=.20, ginga=.010, giro_q=8, giro_t=6, cai=3, inclina=15, curva=3,
             fecha=.06, braco=(0, 34), abre=20, cotovelo=66, olha=4)

    def direita(p, f):
        mao_em(p, 'Right', MAOS - MENINO + V((0, 0, .02 * math.sin(G.PI2 * f))), (-.1, -.75, .65), (.95, .1, .2), (-.7, .3, -.5), (45, 50, 30), 25)
    return CORRIDA(dict(c, mao=direita))(f)


_K = dict(q=(0, .02, -.40), h=(0, 6, 0), t=(10, 0, 0), c=(4, 0, 0), ld=(-.30, -.20, .62), ldf=(.2, -.9, -.2), ldp=(.2, 0, -1), le=(.30, -.20, .62), lef=(-.2, -.9, -.2), lep=(-.2, 0, -1), cd=(20, 24, 16), ce=(20, 24, 16))
SEGUNDOS = 26.
DESPEDIDA = [                                 # de joelhos diante do oco; frente = o menino
    (0., {}),
    (1.6, dict(t=(20, 0, 0), c=(-4, 0, 0), ld=(-.13, -.46, .74), ldf=(.1, -1, .1), ldp=(1, 0, 0), le=(.13, -.46, .74), lef=(-.1, -1, .1), lep=(-1, 0, 0))),     # ajeita o cachecol dele
    (3.6, dict(t=(17, 1, 2), c=(-2, 2, 2), ld=(-.11, -.45, .76), le=(.12, -.47, .73))),
    (4.6, dict(t=(6, 0, 34), c=(-6, 48, 0), ld=(-.13, -.40, .74), le=(.10, -.46, .74))),                                                                        # olha para trás
    (6.2, dict(t=(6, 0, 36), c=(-8, 52, 0))),
    (7.2, dict(t=(20, 0, 0), c=(-4, 0, 0), ld=(-.12, -.44, .76), le=(.12, -.44, .76))),
    (9.0, dict(t=(22, 0, 0), c=(-6, 0, 3), ld=(-.03, -.50, .875), ldf=(.08, .02, 1), ldp=(.75, .65, 0), cd=(4, 4, 3))),                                           # dedo nos lábios
    (11.0, dict(t=(23, 0, 0), c=(-7, 0, 4))),
    (12.4, dict(t=(28, 0, 0), c=(-10, 0, 4), ld=(-.10, -.62, .80), ldf=(.05, -1, .15), ldp=(1, 0, .1), cd=(10, 12, 8), le=(.10, -.50, .72))),                  # toca o rosto
    (15.4, dict(t=(29, 0, 1), c=(-11, 0, 6), ld=(-.09, -.63, .81))),
    (16.6, dict(t=(12, 0, -20), c=(-6, -44, 0), ld=(-.20, -.42, .74), le=(.16, -.36, .70))),                                                                   # o barulho
    (18.0, dict(t=(10, 0, -24), c=(-6, -50, 0))),
    (19.0, dict(q=(0, .02, -.36), t=(18, 0, 0), c=(-6, 0, 0), ld=(-.20, -.36, .74), le=(.16, -.36, .72))),
    (20.4, dict(q=(.02, .10, -.10), t=(16, 0, -14), h=(-16, 4, 0), c=(2, -10, 0), ld=(-.22, -.24, .82), le=(.20, -.22, .84), ldf=(.1, -.5, -.8), lef=(-.1, -.5, -.8))),
    (21.6, dict(q=(.02, .16, -.03), t=(4, 0, -24), h=(-34, 0, 0), c=(4, -26, 0), ld=(-.24, -.10, .86), le=(.18, -.22, 1.0))),
    (26., dict()),
]


def despedida(f):
    ks, k = [], dict(_K)
    for t, m in DESPEDIDA:
        k = {**k, **m}
        ks.append((t / SEGUNDOS, k))
    k = G._catmull(ks, f)
    t = f * SEGUNDOS
    p = G.Pose()
    r = math.sin(t * 5.2)                      # respiração curta, de quem correu
    p.quadril = V(k['q']) + V((0, 0, .004 * r))
    p.poe('Hips', G.rot(G.ZZ, k['h'][0]) @ G.rot(G.X, k['h'][1]))
    p.tronco(k['t'][0] + 1.6 * r, k['t'][1], k['t'][2])
    p.cabeca(k['c'][0] - 1.2 * r, k['c'][1], k['c'][2])
    baixo = min(1, max(0, -k['q'][2] / .36))
    p.perna('Left', V((-.01, -.14, 0)), 0, 8)
    p.perna('Right', V((.02, .26 * baixo, 0)), 58 * baixo, 8)
    for l, a, polo in (('Right', 'ld', (-.8, .2, -.7)), ('Left', 'le', (.8, .2, -.7))):
        mao_em(p, l, V(k[a]) + V((0, 0, .004 * r)), k[a + 'f'], k[a + 'p'], polo, k['cd' if l == 'Right' else 'ce'], 12)
    return p.fecha()


def fuga_mae(f):
    """Corre sozinha, afastando-se."""
    c = dict(ciclo=2.3, apoio=.40, altura=.20, sai=54, bate=4, agacha=.08, sobe=-.030, pico=.20, ginga=.012, giro_q=8, giro_t=9, cai=3, inclina=15, curva=5,
             fecha=.10, braco=(2, 38), abre=16, cotovelo=74, olha=4)

    def direita(p, f):
        b = -math.cos(G.PI2 * (f + .46))
        p.braco_solto('Right', 2 + 38 * b, 16, 74)
    return CORRIDA(dict(c, mao=direita))(f)


# ---------------------------------------------------------------- a parte jogável do sonho
def chama_mae(f):
    """Virada para o menino, curvada, a mão estendida: vem."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 3 * f)
    p = G.Pose()
    p.quadril = V((.012 * s, .03, -.075 + .005 * r))
    p.poe('Hips', G.rot(G.X, 7))
    p.tronco(19 + 1.4 * r, 2 * s, -7)
    p.cabeca(-15 - 1.2 * r, 5, 0)
    p.perna('Left', V((.02, -.20, 0)), 0, 8)
    p.perna('Right', V((-.03, .24, 0)), 34, 14)
    puxa = max(0, math.sin(G.PI2 * 2 * f))                     # os dedos chamam
    mao_em(p, 'Left', V((.15, -.60 + .035 * puxa, .90 + .012 * r)), (-.05, -1, .02 + .25 * puxa), (-.25, .1, 1), (.7, .4, -.6), (8 + 26 * puxa, 10 + 26 * puxa, 8 + 16 * puxa), 6)
    mao_em(p, 'Right', p.p['UpperChest'] + V((.02, -.21, -.10 + .006 * r)), (.8, -.15, .5), (.1, 1, -.1), (-.7, .1, -.8), (50, 60, 40), 25)
    return p.fecha()


def abriga_mae(f):
    """Ajoelhada atrás do poço, o braço em volta do menino, espiando por cima."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 3 * f)
    p = G.Pose()
    p.quadril = V((0, .03, -.40 + .004 * r))
    p.poe('Hips', G.rot(G.X, 9))
    p.tronco(24 + 1.3 * r, 0, -8)
    p.cabeca(-20 - r, 8 + 9 * s, 0)
    p.perna('Left', V((-.01, -.14, 0)), 0, 8)
    p.perna('Right', V((.02, .26, 0)), 58, 8)
    mao_em(p, 'Left', V((.31, -.33, .60 + .004 * r)), (-.55, -.75, -.25), (-.7, .35, -.6), (.8, .2, -.6), (22, 26, 16), 14)
    mao_em(p, 'Right', V((-.20, -.44, .74 + .004 * r)), (.1, -.95, .15), (.1, -.1, -1), (-.8, .2, -.7), (14, 18, 12), 10)
    return p.fecha()


def parado_menino(f):
    """Parado, sem fôlego, as mãos agarradas no cachecol, olhando em volta."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 4 * f)
    p = G.Pose()
    p.quadril = V((.006 * s, .01, -.022 + .004 * r))
    p.poe('Hips', G.rot(G.X, 3))
    p.tronco(8 + 2.2 * r, 0, 5 * s)
    p.cabeca(-9 - 1.5 * r, 24 * math.sin(G.PI2 * f + .6), 3 * s)
    p.perna('Left', V((.006, -.05, 0)), 0, 10)
    p.perna('Right', V((-.006, .045, 0)), 4, 14)
    p.fk('UpperChest')
    for l, sg in (('Left', 1), ('Right', -1)):
        mao_em(p, l, p.p['UpperChest'] + V((.045 * sg, -.115 - .004 * r, .035 + .006 * r)), (-.55 * sg, -.25, .75), (-.35 * sg, .9, .1), (.7 * sg, -.1, -.8), (46, 54, 36), 22)
    return p.fecha()


def encolhe_menino(f):
    """De cócoras, a cabeça entre os braços."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 4 * f)
    p = G.Pose()
    p.quadril = V((.004 * s, .075, -.265 + .003 * r))
    p.poe('Hips', G.rot(G.X, 16))
    p.tronco(40 + 1.8 * r, 0, 2 * s)
    p.cabeca(-6 - 2 * r, 7 * s, 0)
    p.perna('Left', V((.030, -.045, 0)), 20, 16)
    p.perna('Right', V((-.030, .020, 0)), 34, 16)
    p.fk('Head')
    for l, sg in (('Left', 1), ('Right', -1)):
        mao_em(p, l, p.p['Head'] + p.g['Head'] @ V((.092 * sg, -.015, .050)), (-.25 * sg, -.25, .95), (-.95 * sg, 0, -.2), (.85 * sg, -.45, -.5), (16, 22, 14), 10)
    return p.fecha()


def livre_menino(ciclo, forca):
    """Andar ou correr com os dois braços soltos."""
    corre = forca > .5
    c = dict(ciclo=ciclo, apoio=.42 if corre else .60, altura=.13 if corre else .055, sai=50 if corre else 34, bate=4 if corre else 10, agacha=.035 if corre else .016,
             sobe=-.020 if corre else .008, ginga=.010, giro_q=8, giro_t=8, cai=3, inclina=15 if corre else 5, curva=3, fecha=.05 if corre else .03,
             braco=(2, 40 if corre else 20), abre=17, cotovelo=78 if corre else 34, olha=4)
    if corre:
        c['pico'] = .20

    def direita(p, f):
        b = -math.cos(G.PI2 * (f + .46))
        p.braco_solto('Right', c['braco'][0] + c['braco'][1] * b, c['abre'], c['cotovelo'])
    return CORRIDA(dict(c, mao=direita))


def segura_lanterna(p, f, sobe=0., frente=0.):
    """O braço direito erguido à frente, a alça no punho; balança pouco para a chama não apagar."""
    r = math.sin(G.PI2 * 2 * f)
    mao_em(p, 'Right', p.p['UpperChest'] + V((-.175, -.345 - frente, .115 + sobe + .008 * r)), (.10, -.98, .15), (.05, 0, -1), (-.75, .25, -.75), (68, 84, 50), 30)


def com_lanterna(ciclo, forca):
    corre = forca > .5
    c = dict(ciclo=ciclo, apoio=.42 if corre else .62, altura=.13 if corre else .05, sai=50 if corre else 30, bate=4 if corre else 10, agacha=.040 if corre else .030,
             sobe=-.020 if corre else .007, ginga=.010, giro_q=8 if corre else 6, giro_t=5 if corre else 3, cai=3, inclina=15 if corre else 9, curva=4 if corre else 7, fecha=.05 if corre else .03,
             braco=(0, 40) if corre else (6, 12), abre=20, cotovelo=76 if corre else 40, olha=4)
    if corre:
        c['pico'] = .20
    return CORRIDA(dict(c, mao=lambda p, f: segura_lanterna(p, f, .0 if corre else .03)))


def parado_lanterna(f):
    """Encolhido, a lanterna erguida, procurando de onde vem a voz."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 3 * f)
    p = G.Pose()
    p.quadril = V((.006 * s, .015, -.030 + .003 * r))
    p.poe('Hips', G.rot(G.X, 5))
    p.tronco(11 + 1.6 * r, 0, 7 * s)
    p.cabeca(-12 - r, 26 * math.sin(G.PI2 * f + .5), 2 * s)
    p.perna('Left', V((.010, -.075, 0)), 0, 10)
    p.perna('Right', V((-.012, .070, 0)), 10, 16)
    p.fk('UpperChest')
    mao_em(p, 'Left', p.p['UpperChest'] + V((.060, -.120 - .004 * r, .010 + .006 * r)), (-.65, -.25, .65), (-.25, .95, .1), (.8, -.1, -.7), (44, 52, 34), 22)
    segura_lanterna(p, f, .045)
    return p.fecha()


def salto_menino(f):
    """Impulso na beira, o corpo inteiro esticado para a mão dela, e os braços que não acham nada."""
    t = f * 1.5
    sobe, fim = rampa(t, .0, .22), rampa(t, .62, 1.15)
    p = G.Pose()
    p.quadril = V((0, 0, -.07 * (1 - sobe) + .03 * sobe))
    p.poe('Hips', G.rot(G.X, 12 + 26 * sobe - 46 * fim))
    p.tronco(14 + 6 * sobe - 26 * fim, 0, -10 * sobe * (1 - fim))
    p.cabeca(-20 - 18 * sobe - 8 * fim, 0, 0)
    pedala = math.sin(t * 9) * fim
    p.perna('Left', V((.0, -.26 * sobe + .22 * fim + .10 * pedala, .16 * sobe + .06 * fim)), 10 + 20 * sobe, 6)
    p.perna('Right', V((.0, .34 * sobe - .20 * fim - .10 * pedala, .12 * sobe + .10 * fim)), 60 * sobe, 6)
    p.fk('UpperChest')
    o = p.p['UpperChest']
    alto = .05 + .10 * sobe + .22 * fim
    mao_em(p, 'Left', o + V((.09 + .06 * fim, -.20 - .20 * sobe + .10 * fim, alto)), (-.05, -.9, .35 + .6 * fim), (-.3, .1, -1), (.8, .3, -.5), (4, 6, 4), 2)
    mao_em(p, 'Right', o + V((-.10 - .08 * fim, -.16 - .20 * sobe + .10 * fim, alto - .02)), (.05, -.9, .35 + .6 * fim), (.3, .1, -1), (-.8, .3, -.5), (4, 6, 4), 2)
    return p.fecha()


def alcanca_mae(f):
    """Na porta de casa: o corpo todo para a frente, os braços abertos para ele."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 3 * f)
    p = G.Pose()
    p.quadril = V((.010 * s, -.02, -.075 + .006 * r))
    p.poe('Hips', G.rot(G.X, 9))
    p.tronco(15 + 1.6 * r, 2 * s, -6)
    p.cabeca(-15 - 1.4 * r, 3, 0)
    p.perna('Left', V((.02, -.26, 0)), 0, 8)
    p.perna('Right', V((-.03, .26, 0)), 36, 14)
    p.fk('UpperChest')
    o = p.p['UpperChest']
    mao_em(p, 'Left', o + V((.16, -.50 - .02 * r, .02 + .02 * s)), (-.1, -1, .10), (-.35, .1, .9), (.7, .3, -.7), (6, 8, 6), 4)
    mao_em(p, 'Right', o + V((-.24, -.40 + .02 * r, .00 - .02 * s)), (.15, -1, .10), (.35, .1, .9), (-.7, .3, -.7), (8, 10, 8), 4)
    return p.fecha()


def beira_mae(f):
    """De joelhos na boca do buraco, dobrada para dentro, um braço esticado para baixo."""
    s, r = math.sin(G.PI2 * f), math.sin(G.PI2 * 3 * f)
    p = G.Pose()
    p.quadril = V((0, .10, -.42 + .004 * r))
    p.poe('Hips', G.rot(G.X, 34))
    p.tronco(46 + 2 * r, 2 * s, -6 + 4 * s)
    p.cabeca(4 - 2 * r, 8 * s, 4 * s)
    p.perna('Left', V((.05, .24, 0)), 58, 10)
    p.perna('Right', V((-.05, .27, 0)), 60, 10)
    p.fk('UpperChest')
    o = p.p['UpperChest']
    mao_em(p, 'Left', o + V((.10 + .03 * s, -.24, -.44 + .03 * r)), (.0, -.25, -1), (-.2, -.9, .2), (.7, .5, .2), (6, 8, 6), 4)
    mao_em(p, 'Right', V((-.30, -.36, .10)), (.3, -.9, -.3), (0, -.2, -1), (-.8, .4, .3), (10, 12, 8), 8)
    return p.fecha()


ACOES = {
    'mae': {'correr_mao': (corrida_mae, .74, True), 'despedida': (despedida, SEGUNDOS, False), 'correr': (fuga_mae, .72, True), 'chama': (chama_mae, 3.0, True), 'abriga': (abriga_mae, 3.2, True)},
    'menino': {'correr_mao': (corrida_menino, .37, True), 'correr': (livre_menino(1.0, 1.), .36, True), 'andar': (livre_menino(.70, .3), .60, True), 'parado': (parado_menino, 3.2, True), 'encolhe': (encolhe_menino, 3.2, True)},
}


if BREU:
    ACOES['mae'] = {n: ACOES['mae'][n] for n in ('correr', 'chama')} | {'alcanca': (alcanca_mae, 2.4, True), 'beira': (beira_mae, 2.8, True)}
    ACOES['menino'] = {n: ACOES['menino'][n] for n in ('correr', 'parado')} | {'andar_luz': (com_lanterna(.72, .3), .62, True), 'correr_luz': (com_lanterna(1.0, 1.), .36, True),
                                                                              'parado_luz': (parado_lanterna, 3.4, True), 'salto': (salto_menino, 1.5, False)}


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pecas = veste_mae() if QUEM == 'mae' else veste_menino()
    pecas += L.olhos({'Olho': olho()})
    if QUEM == 'mae':                                          # ele nunca lembra do rosto dela: a cabeça é outra matéria, quase sem luz
        corpo = next(o for o in pecas if o.data.materials[0].name == 'Pele')
        rosto = L.copia(corpo, 'Rosto', liso('Rosto', (.030, .021, .017), .95))
        z = A['Neck'].z + .03
        L.apara(rosto, lambda c: c.z < z)
        L.apara(corpo, lambda c: c.z >= z)
        pecas.append(rosto)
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
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in pecas:
            bpy.data.objects.remove(o)
    # uma malha por material
    por_mat = {}
    for o in pecas:
        por_mat.setdefault(o.data.materials[0].name, []).append(o)
    for n, objs in por_mat.items():
        for o in objs:
            for at in list(o.data.color_attributes):
                o.data.color_attributes.remove(at)
        j = L.une(objs, 'Sonho' + n)
        j.parent = arm
        j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    arm.animation_data_create()
    bpy.context.scene.render.fps = G.QPS
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for nome, (fn, seg, repete) in ACOES[QUEM].items():
        n = int(round(seg * G.QPS))
        poses = [fn(k / n) for k in range(n if repete else n + 1)]
        G.grava_acao(arm, nome, poses, [{}] * len(poses), n, base)
    os.makedirs(SAIDA, exist_ok=True)
    if '--blend' in sys.argv:
        bpy.ops.wm.save_as_mainfile(filepath='/tmp/%s.blend' % QUEM)
    arq = os.path.join(SAIDA, QUEM + ('_breu' if BREU else '') + '.glb')
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
                              export_optimize_animation_size=True, export_image_format='JPEG', export_tangents=True, export_rest_position_armature=True)
    print('%s.glb %.1f MB, %d triângulos' % (QUEM, os.path.getsize(arq) / 1e6, sum(len(o.data.loop_triangles) or len(o.data.polygons) * 2 for o in bpy.data.objects if o.type == 'MESH')))


def olho():
    import lio_textura as T
    arq = os.path.join(TEX, 'olho.jpg')
    if not os.path.exists(arq):
        T.textura_olho(arq)
    return T.final('SonhoOlho', {'cor': arq}, False, .12)


if __name__ == '__main__':
    main()
