"""Arredores da casa do Lio: quintal com os bonecos de treino, árvore oca, ruínas do povoado, trilha e a casa do velho.

Mesma escala e origem da casa (porta em y = +3). A trilha sai do quintal e serpenteia pela floresta até y = 58.
Uso: python arredores.py [amostras]
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
import casa
import casa_fora
import detalhes
import reparte
from base import *  # noqa
from casa import lenha, L, BEIRAL, CUME
from saida import RAIZ, assa, diz, grava_cena, junta, prepara, primitivas, recebe_luz, suaviza, v2

base.rng = r = casa.r = np.random.default_rng(77)
TRILHA = np.array([(1.2, 3.6), (1.5, 8), (2.4, 13.5), (.6, 19.5), (-3.6, 25), (-6.6, 31), (-5.2, 37.5), (-.6, 43), (3.2, 48), (4.6, 53), (5.0, 56)])
VELHO = np.array([5.0, 60.4])          # centro da sala do fogo na casa do velho; porta em y = 58
VELHO_L = 6.56                         # da sala do fogo até a parede de fora da direita: a casa cresce para o lado dos escritos
VELHO_C, VELHO_A = VELHO[0] + (VELHO_L - 2.7) / 2, (VELHO_L - 2.7) / 2       # meio da casa inteira e quanto ela passa da antiga para cada lado
CARVALHO = np.array([7.4, 8.6])
RUINA = np.array([6.6, 21.5])
RUINA2 = np.array([-12.0, 30.5])
TRONCO = np.array([-5.9, 34.6])        # tronco caído sobre a trilha: passa agachado
CAMERAS = [(-2.2, -14.5), (-1.0, -14.0), (-8.6, -28.3), (-9.7, -27.9), (.8, -16.9), (3.0, -16.1), (2.6, -48.8)]     # de onde as cenas filmam (x, z do Godot)
BONECOS = [(-6.6, 7.6, 1.0), (-7.9, 10.4, 1.0), (-4.9, 11.2, .66)]      # o menor é o da infância
# por onde o Lio pode andar: segmentos (x0, y0, x1, y1, raio)
AREA = [(-4.5, 8.2, 4.8, 8.2, 5.2), (*RUINA, *RUINA, 4.6), (2.6, 16.5, *RUINA, 2.2), (*RUINA2, *RUINA2, 3.6), (-6.6, 31, *RUINA2, 1.7), (3.5, 54.6, 6.5, 54.6, 3.4)]
AREA += [(*a, *b, 1.75) for a, b in zip(TRILHA[:-1], TRILHA[1:])]


COL = []            # caixas de colisão: centro (x, y, z), tamanho (x, y, z), giro em torno da vertical


def col(x, y, z0, z1, w, d, ang=0.0):
    COL.append(((x, y, (z0 + z1) / 2), (w, d, z1 - z0), ang))


def _curva(n=400):
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(TRILHA, axis=0), axis=1))])
    s = np.linspace(0, d[-1], n)
    q = np.column_stack([np.interp(s, d, TRILHA[:, i]) for i in (0, 1)])
    for _ in range(300):
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    return q


CURVA = _curva()


def longe_trilha(x, y):
    if len(x) < 9:
        return np.hypot(x[:, None] - CURVA[::4, 0], y[:, None] - CURVA[::4, 1]).min(1)
    m = np.full(len(x), 1e9)
    for i in range(0, len(CURVA), 4):
        m = np.minimum(m, np.hypot(x - CURVA[i, 0], y - CURVA[i, 1]))
    return m


def fora(x, y):
    """Distância até a área andável (negativa dentro)."""
    m = np.full(len(x), 1e9)
    for x0, y0, x1, y1, raio in AREA:
        d = np.array([x1 - x0, y1 - y0])
        t = np.clip(((x - x0) * d[0] + (y - y0) * d[1]) / max(d @ d, 1e-9), 0, 1)
        m = np.minimum(m, np.hypot(x - x0 - t * d[0], y - y0 - t * d[1]) - raio)
    return m


DET = detalhes.Trilha(CURVA, fora)


def terreno(x, y):
    x, y = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float))
    P = np.column_stack([x, y, x * 0])
    casa_ = np.maximum(np.maximum(np.abs(x) - 3.4, np.abs(y) - 3.4), 0)
    velho = np.maximum(np.maximum(np.abs(x - VELHO_C) - 2.9 - VELHO_A, np.abs(y - VELHO[1]) - 2.6), 0)
    plano = suave(.2, 3.0, np.minimum(casa_, velho))
    f = fora(x, y)
    t = longe_trilha(x, y)
    z = -.10 + plano * (ruido(P, 3.4, 70, 3) * .15 + ruido(P, .5, 72, 2) * .022)
    z -= .07 * np.exp(-(t / .75) ** 2) * suave(.1, 1.0, casa_)
    z += suave(.4, 6, f) * (1.0 + ruido(P, 6, 71, 2) * .9) + suave(8, 26, f) * 2.2 * (1 + ruido(P, 11, 74, 2) * .7)
    z = DET.relevo(x, y, z, t, f)
    # embaixo da casa do velho o chão afunda, para não furar o assoalho
    d = np.maximum(np.abs(x - VELHO_C) - 2.35 - VELHO_A, np.abs(y - VELHO[1]) - 2.05)
    return np.where(d < .28, np.minimum(z, -.40 + .40 * suave(0, .28, d)), z)


Z = lambda x, y: float(terreno(x, y)[0])


def chao(M):
    x0, x1, y0, y1, q = -34, 38, -16, 82, .36
    nx, ny = int((x1 - x0) / q), int((y1 - y0) / q)
    x, y = np.meshgrid(np.linspace(x0, x1, nx + 1), np.linspace(y0, y1, ny + 1), indexing="ij")
    x, y = x.ravel(), y.ravel()
    P = np.column_stack([x, y, terreno(x, y)])
    i, j = np.meshgrid(np.arange(nx), np.arange(ny), indexing="ij")
    A = (i * (ny + 1) + j).ravel()
    F = np.column_stack([A, A + ny + 1, A + ny + 2, A + 1])
    c = P[F].mean(1)
    F = F[~((np.abs(c[:, 0]) < 3.15) & (np.abs(c[:, 1]) < 3.15))]
    us, inv = np.unique(F, return_inverse=True)
    M.junta(P[us], P[us][:, :2] / 2.4, inv.reshape(F.shape), "terra", (.46 + ruido(P, 1.6, 73, 3) * .10)[us])


def mistura_trilha(x, y):
    """Quanto o chão é barro pisado (0..1), gravado no canal R do terreno."""
    P = np.column_stack([x, y, x * 0])
    t = longe_trilha(x, y) + ruido(P, .8, 75, 2) * .35
    m = 1 - suave(.45, 1.15, t)
    for bx, by, _ in BONECOS:
        m = np.maximum(m, .9 * (1 - suave(.5, 1.5, np.hypot(x - bx, y - by) + ruido(P, .5, 76) * .3)))
    m = np.maximum(m, .8 * (1 - suave(1.2, 2.6, np.hypot(x - VELHO[0], y - 56.4) + ruido(P, .7, 77) * .5)))
    m = np.maximum(m, .95 * (1 - suave(.7, 1.6, DET.longe_riacho(x, y) + ruido(P, .6, 78, 2) * .35)))
    return m


# ------------------------------------------------------------------ construções

ALT = altura("old_stone_wall")


def muro(M, p0, p1, topo, esp=.42, furos=(), tinta=.42, mat="muro", pedras=True, base_=-.35, malha=.07, chao_=None):
    """Parede de pedra de p0 a p1 com o topo na altura topo(s), s em metros; duas faces e pedras soltas na borda.
    malha: tamanho do quadrado do relevo; chao_: altura do chão, quando não é a do terreno no meio da parede."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = p1 - p0
    c = np.linalg.norm(d)
    d /= c
    n = np.array([-d[1], d[0]])
    g = (Z(*((p0 + p1) / 2)) if chao_ is None else chao_) + base_
    s = np.linspace(0, c, 60)
    hs = np.array([topo(v) for v in s])
    alto = hs.max() - base_ + .02
    rel = lambda P, U: amostra(ALT, U[:, 0], U[:, 1]) * .06 - .02 + ruido(P, .7, 3, 2) * .03
    t = lambda P, U: tinta + ruido(P, .6, 28, 2) * .10 - .10 * (1 - suave(0, .5, P[:, 2] - g + base_))
    q, passo = 0.0, .7
    vaos = [f for f in furos if f[2] < .3]
    while q < c - .01:
        e = min(q + passo, c)
        for a, b, _, _ in vaos:
            if q < a < e:
                e = a
            if a <= q + .001 < b:
                q, e = b, min(b + passo, c)
        hh = topo(min((q + e) / 2, c))
        if hh > .12:
            m = p0 + d * (q + e) / 2
            col(*m, g + base_, g - base_ + hh, e - q, esp, np.arctan2(d[1], d[0]))
        q = e
    of = r.uniform(0, 1, 2)
    fz = [(a, b, e - base_, f - base_) for a, b, e, f in furos]
    for lado in (1, -1):
        o = p0 + n * lado * esp / 2

        def corta(P, dd):
            q = (P[:, :2] - p0) @ d
            return P[:, 2] - g + base_ > np.interp(q, s, hs)
        grade(M, (*o, g), (*d, 0), (0, 0, 1), int(c / malha), int(alto / malha), c, alto, mat, rel, 1.8, of, fz, t, corta, vira=lado > 0)
    # topo, pontas e vãos fechados por pedras
    if pedras:
        q = 0.0
        while q < c:
            w = r.uniform(.20, .38)
            h = topo(min(q + w / 2, c))
            if h > .05 and not any(a - .05 < q + w / 2 < b + .05 and e < h < f for a, b, e, f in furos):
                for lado in (-.25, .25):
                    m = p0 + d * (q + w / 2) + n * lado * esp
                    pedra(M, (*m, g - base_ + h - .06), (w * 1.05, esp * .62, r.uniform(.16, .26)), eixo=np.array([[*d, 0], [*n, 0], [0, 0, 1.0]]), bruto=.09, lascas=8, n=5, mat="entulho", tinta=tinta + r.uniform(-.09, .09))
            q += w
        pontas = [(0.0, 0, 9), (c, 0, 9)] + [(x, e, f) for a, b, e, f in furos for x in (a, b)]
        for x, e, f in pontas:
            h, z = topo(min(max(x, .01), c - .01)), e + base_ * (e == 0)
            while z < min(h, f):
                k = r.uniform(.15, .24)
                m = p0 + d * x
                pedra(M, (*m, g - base_ + z + k / 2), (r.uniform(.20, .30), esp * 1.04, k * 1.03), eixo=np.array([[*d, 0], [*n, 0], [0, 0, 1.0]]), bruto=.08, lascas=8, n=5, mat="entulho", tinta=tinta + r.uniform(-.09, .09))
                z += k


def quebrado(alturas, c, semente):
    """Perfil de ruína: alturas nos pontos igualmente espaçados, com dentes irregulares."""
    a = np.asarray(alturas, float)

    def f(s):
        h = np.interp(s, np.linspace(0, c, len(a)), a)
        k = ruido(np.array([[s, semente * 7.3, 0]]), .45, semente, 2)[0]
        return max(0, h + k * .22 * min(1, h))
    return f


def entulho(M, cx, cy, raio, n, tam=(.12, .38)):
    for _ in range(n):
        a, q = r.uniform(0, 6.28), raio * np.sqrt(r.random())
        x, y = cx + q * np.cos(a), cy + q * np.sin(a)
        t = r.uniform(*tam) * (1 - .4 * q / raio)
        g = r.uniform(0, 3.1)
        e = np.array([[np.cos(g), np.sin(g), 0], [-np.sin(g), np.cos(g), 0], [0, 0, 1.0]])
        pedra(M, (x, y, Z(x, y) + t * .16), (t * 1.4, t, t * .75), eixo=e, bruto=.10, lascas=8, n=5, mat="entulho", tinta=.40 + r.uniform(-.09, .09))


def ruina(M):
    """A casa dos vizinhos: paredes caídas, lareira em pé, vigas queimadas."""
    cx, cy = RUINA
    a, b = 2.9, 2.4
    p = [(cx - a, cy - b), (cx + a, cy - b), (cx + a, cy + b), (cx - a, cy + b)]
    muro(M, p[3], p[2], quebrado([1.1, 2.1, 2.5, 2.3, 1.7], 2 * a, 1), furos=((3.6, 4.4, .95, 1.75),))
    muro(M, p[1], p[2], quebrado([.35, .7, 1.5, 1.7], 2 * b, 2))
    muro(M, p[0], (cx - .75, cy - b), quebrado([1.5, 1.2, .55], a - .75, 3))
    muro(M, (cx + .5, cy - b), p[1], quebrado([.35, .5, .3], a - .5, 4))
    muro(M, p[0], (cx - a, cy + .2), quebrado([1.5, .8, .3], b + .2, 5))
    entulho(M, cx - a, cy + 1.3, 1.0, 16)
    entulho(M, cx + a - .4, cy - b + .4, 1.3, 16)
    entulho(M, cx + .4, cy + .8, 1.8, 14, (.08, .22))
    # chaminé que sobrou
    x, y = cx + a - .62, cy + .9
    g = Z(x, y)
    z = -.1
    while z < 3.5:
        h = r.uniform(.13, .22)
        k = suave(1.1, 1.9, np.array(z))
        w, q = .82 - .34 * float(k), .62 - .20 * float(k)
        if z > 3.0:
            w *= .7
        for s in (-1, 1):
            yy = y - w
            while yy < y + w:
                t = min(r.uniform(.16, .30), y + w - yy)
                if not (s < 0 and z < .75 and abs(yy + t / 2 - y) < .42):
                    pedra(M, (x + s * q / 2 + r.uniform(-.02, .02), yy + t / 2, g + z + h / 2), (.24, t, h), bruto=.09, lascas=8, n=5, mat="entulho", tinta=.38 + r.uniform(-.1, .1))
                yy += t
            for f in (-1, 1):
                pedra(M, (x, y + f * (w - .1), g + z + h / 2), (q, .22, h), bruto=.09, lascas=8, n=5, mat="entulho", tinta=.38 + r.uniform(-.1, .1))
        z += h
    col(x, y, g - .2, g + 3.5, .9, 1.7)
    peca(M, (x - .36, y - .75, g + .92), (x - .36, y + .75, g + .95), .16, .16, "madeira", chanfro=.02, bruto=.02, tinta=.22)
    # vigas queimadas
    for a0, a1 in (((cx - 2.2, cy + 2.2, 2.0), (cx + .3, cy - .9, .02)), ((cx - .4, cy + 2.3, 2.2), (cx + 1.0, cy - 1.0, .05)), ((cx - 2.4, cy - .6, .05), (cx + .1, cy + 1.5, .12))):
        q0, q1 = np.array(a0), np.array(a1)
        q0[2] += Z(*q0[:2]); q1[2] += Z(*q1[:2])
        peca(M, q0, q1, .17, .19, "madeira", chanfro=.03, bruto=.022, torto=.05, tinta=.20, quebra=(.25, .2))
    # cavalinho de madeira de uma criança, no chão
    h = np.array([cx - 1.1, cy - 1.2, Z(cx - 1.1, cy - 1.2) + .035])
    e = lambda x, y, z: h + [x * .8 - y * .6, x * .6 + y * .8, z]
    peca(M, e(-.09, 0, .03), e(.09, 0, .03), .065, .07, chanfro=.02, bruto=.003, torto=.002, tinta=.42, esc=.3)
    peca(M, e(.075, 0, .05), e(.135, 0, .13), .045, .05, chanfro=.014, bruto=.003, torto=.002, tinta=.42, esc=.3)
    peca(M, e(.115, 0, .125), e(.185, 0, .10), .038, .04, chanfro=.012, bruto=.002, torto=.001, tinta=.42, esc=.3)
    for x, y in ((-.07, -.03), (-.07, .045), (.07, -.045)):
        peca(M, e(x, y, .02), e(x + .02, y * 2.4, -.05 + .03 * (y > 0)), .018, .02, chanfro=.005, bruto=.001, torto=.001, tinta=.40, nx=1, ny=1, esc=.3)


def ruina2(M):
    """O poço do povoado e um muro."""
    cx, cy = RUINA2
    muro(M, (cx - 3.2, cy - 1.6), (cx - 2.4, cy + 2.8), quebrado([.3, 1.3, 1.9, .9], 4.4, 6))
    muro(M, (cx - 2.4, cy + 2.8), (cx + 1.6, cy + 3.3), quebrado([.9, 1.4, .6, .3], 4.0, 7))
    entulho(M, cx + 1.2, cy + 2.6, 1.3, 16)
    g = Z(cx, cy)
    for k in range(5):
        a = k * .23
        while a < 6.28 + k * .23 - .1:
            w = r.uniform(.30, .44)
            if not (k == 4 and 1.0 < a % 6.28 < 2.6):
                c, s = np.cos(a + w / 2), np.sin(a + w / 2)
                pedra(M, (cx + .78 * c, cy + .78 * s, g + .09 + k * .165), (.30, w * .82, .175), eixo=np.array([[c, s, 0], [-s, c, 0], [0, 0, 1.0]]), bruto=.08, lascas=8, n=5, mat="entulho", tinta=.40 + r.uniform(-.1, .1))
            a += w
    for k in range(3):
        col(cx, cy, g - .2, g + .80, 1.86, 1.0, k * np.pi / 3)
    n = 24
    a = np.linspace(0, 2 * np.pi, n + 1)
    V = np.array([(cx + .62 * np.cos(t), cy + .62 * np.sin(t), g + z) for z in (.7, -.6) for t in a])
    A = np.arange(n)
    M.junta(V, np.column_stack([np.tile(a, 2), V[:, 2]]), np.column_stack([A, A + n + 1, A + n + 2, A + 1]), "rocha", .10)
    M.junta(np.vstack([V[n + 1:-1], [cx, cy, g - .6]]), np.zeros((n + 1, 2)), np.column_stack([A, (A + 1) % n, np.full(n, n)]), "rocha", .02)
    for s in (-1, 1):
        peca(M, (cx + s * .95, cy, g - .2), (cx + s * .93, cy + .02, g + (1.95 if s < 0 else 1.2)), .13, .13, chanfro=.02, bruto=.012, quebra=(0, .25 if s > 0 else .03), tinta=.40)
    peca(M, (cx - 1.0, cy, g + 1.86), (cx + .55, cy - .35, g + .82), .10, .10, chanfro=.02, bruto=.012, tinta=.38)
    prop("wooden_bucket_01", (cx + 1.25, cy - .75, Z(cx + 1.25, cy - .75) + .10), (1.35, 0, .8), 1.0, tris=2600, tinta=.36, obj="fora")


def casa_do_velho(M):
    """Fachada da casa do velho: comprida, inteira, com telhado de palha e luz nas duas janelas."""
    cx, cy = VELHO
    a, a2, b, h, cume = 2.7, VELHO_L, 2.4, 2.25, 4.0
    y0 = cy - b
    muro(M, (cx - a, y0), (cx + a2, y0), lambda s: h, furos=((2.15, 3.15, -.5, 2.0), (3.9, 4.65, .95, 1.65), (6.8, 7.55, .95, 1.65)), pedras=False, tinta=.46)
    muro(M, (cx - a, cy + b), (cx + a2, cy + b), lambda s: h, pedras=False)
    emp = lambda s: h + (cume - h) * (1 - abs(s / (2 * b) - .5) * 2) - .05
    muro(M, (cx - a, y0), (cx - a, cy + b), emp, pedras=False)
    muro(M, (cx + a2, y0), (cx + a2, cy + b), emp, pedras=False)
    x0 = cx - a
    for x in (x0 + 2.10, x0 + 3.20):
        peca(M, (x, y0 - .12, -.15), (x, y0 - .12, 2.12), .17, .22, chanfro=.02, bruto=.010)
    peca(M, (x0 + 1.9, y0 - .12, 2.10), (x0 + 3.4, y0 - .12, 2.12), .20, .24, chanfro=.02, bruto=.012)
    for w in (0, 2.9):
        for z in (.90, 1.70):
            peca(M, (x0 + 3.75 + w, y0 - .16, z), (x0 + 4.8 + w, y0 - .16, z), .13, .16, chanfro=.02, bruto=.01)
        for x in (x0 + 3.84, x0 + 4.275, x0 + 4.71):
            peca(M, (x + w, y0 - .10, .93), (x + w, y0 - .10, 1.68), .06, .06, chanfro=.01)
        peca(M, (x0 + 3.86 + w, y0 - .10, 1.30), (x0 + 4.70 + w, y0 - .10, 1.30), .05, .05, chanfro=.01)
    peca(M, (x0 + 2.05, y0 - .1, -.07), (x0 + 3.25, y0 - .1, -.07), .42, .08, chanfro=.02, bruto=.01)
    # folha da porta, aberta para dentro
    ang = np.radians(97)
    e = np.array([-np.cos(ang), np.sin(ang), 0])
    n = np.array([-np.sin(ang), -np.cos(ang), 0])
    o = np.array([x0 + 3.12, y0 + .30, .01])
    for k in range(5):
        q = o + e * (.095 + k * .19)
        peca(M, q, q + [0, 0, 1.98], .185, .036, "madeira", cima=n, chanfro=.006, nx=3, ny=1, torto=.003, tinta=.44 + r.uniform(-.06, .06), esc=.7)
    for z in (.35, 1.6):
        peca(M, o + e * .02 + n * .03 + [0, 0, z], o + e * .95 + n * .03 + [0, 0, z], .13, .03, "madeira", cima=n, chanfro=.006, nx=3, ny=1, tinta=.40, esc=.7)
    # telhado de palha grosso
    for s in (-1, 1):
        n2, m = 76, 34
        u, v = np.meshgrid(np.linspace(-a - .45, a2 + .45, n2), np.linspace(0, 1, m), indexing="ij")
        u, v = u.ravel(), v.ravel()
        com = b + .62
        beira = com + ruido(np.column_stack([u, u * 0 + s, u * 0]), .25, 9, 2) * .09
        yy = v * beira
        for cam, dz in ((0, .30), (1, 0)):
            zz = cume + .02 - (cume - h) / b * yy + dz * (1 - .45 * v ** 6)
            P = np.column_stack([cx + u, cy + s * yy, zz])
            P[:, 2] += ruido(P, .35, 14 + cam, 3) * .05 * (cam == 0) + ruido(P * [6, 1, 1], .3, 16, 2) * .025 * (cam == 0)
            i, j = np.meshgrid(np.arange(n2 - 1), np.arange(m - 1), indexing="ij")
            A = (i * m + j).ravel()
            F = np.column_stack([A, A + m, A + m + 1, A + 1])
            if (s > 0) == (cam == 0):
                pass
            else:
                F = F[:, ::-1]
            M.junta(P, np.column_stack([u, yy * 1.25]) / .9, F, "palha", .44 + ruido(P, .5, 17, 3) * .13 - .12 * (cam == 1))
        # beira grossa da palha, em feixes
        for x in np.arange(cx - a - .42, cx + a2 + .42, .085):
            bb = com + ruido(np.array([[x - cx, s, 0]]), .25, 9, 2)[0] * .09
            z1 = cume + .02 - (cume - h) / b * bb
            q = np.array([x + r.uniform(-.02, .02), cy + s * bb, z1 + .08])
            d = np.array([0, s * 1.0, -(cume - h) / b]) / np.hypot(1, (cume - h) / b)
            cano(M, [q - d * .25, q + d * r.uniform(.02, .10)], [.075, .055], "palha", 7, .36 + r.uniform(-.07, .07), metros=.3, liso=1)
    for s in (-1, 1):
        COL.append(((cx + (a2 - a) / 2, cy + s * 1.5, 3.3), (a + a2 + .9, .30, 3.6), 0.0, s * np.arctan2(b, cume - h)))
    peca(M, (cx - a - .5, cy, cume + .30), (cx + a2 + .5, cy, cume + .30), .26, .20, "palha", chanfro=.07, bruto=.03, torto=.02, tinta=.36, esc=.5)
    # chaminé de pedra que sai da palha (a lareira está em velho.py)
    guarda = r.bit_generator.state          # o sorteio do resto do mapa não pode mudar
    z = cume - (cume - h) / b * .95 - .1
    while z < cume + .75:
        q = r.uniform(.12, .19)
        for lx, ly, tx, ty in ((-.26, 0, .24, .60), (.26, 0, .24, .60), (0, -.24, .38, .22), (0, .24, .38, .22)):
            pedra(M, (cx - a + .42 + lx + r.uniform(-.01, .01), cy + .55 + ly, z + q / 2), (tx, ty, q + .01), bruto=.09, lascas=9, mat="entulho", tinta=.38 + r.uniform(-.08, .08))
        z += q
    r.bit_generator.state = guarda
    # por dentro quem manda é velho.py; aqui fica só o fundo escuro embaixo do assoalho dele
    grade(M, (cx - a, y0, -.05), (1, 0, 0), (0, 1, 0), 34, 18, a + a2, 2 * b, "assoalho", lambda P, U: ruido(P, .3, 5) * .004, 2.0)
    # lenha, banco e lampião na frente
    for k in range(11):
        x = cx - a + .25 + (k % 4) * .17 + .08 * (k // 4 % 2)
        lenha(M, (x, y0 - .75, .02 + (k // 4) * .14), (x, y0 - .28, .02 + (k // 4) * .14), r.uniform(.06, .075), .40)
    prop("wooden_lantern_01", (x0 + 1.85, y0 - .32, 1.55), (0, 0, .4), .9, tris=4500, tinta=.45, obj="fora")
    cano(M, [(x0 + 1.85, y0 - .02, 2.02), (x0 + 1.85, y0 - .33, 2.03), (x0 + 1.85, y0 - .33, 1.93)], .010, "ferro", 7, .5, liso=1)
    col(cx + 1.7, y0 - .55, -.2, .45, 1.4, .34)
    col(cx - a + .52, y0 - .5, -.2, .42, .85, .5)
    for z in (.42,):
        peca(M, (cx + 1.0, y0 - .55, z), (cx + 2.4, y0 - .55, z), .30, .05, chanfro=.01, nx=4, tinta=.42)
        for x in (cx + 1.2, cx + 2.2):
            peca(M, (x, y0 - .55, -.12), (x, y0 - .55, z - .02), .22, .06, chanfro=.01, tinta=.40)


# ------------------------------------------------------------------ quintal

def toco(M, x, y, raio, alto):
    """O cepo de rachar lenha: um pedaço de tronco serrado, com casca, raízes curtas, os anéis no topo e as marcas do machado."""
    g = Z(x, y)
    n, m = 72, 14
    a, h = (k.ravel() for k in np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(-.18, alto, m), indexing="ij"))
    C_ = np.column_stack([np.cos(a), np.sin(a), h * 1.2])
    pe = np.exp(-np.maximum(h, 0) / .10)
    rr = raio * (1 + ruido(C_, .9, 81, 2) * .07) + ruido(C_ * [1, 1, .25], .16, 82, 3) * .026 + pe * .10 * (.4 + .6 * np.maximum(0, np.cos(a * 5 + .7)))
    rr -= .012 * suave(alto - .03, alto, h)
    P = np.column_stack([x + rr * np.cos(a), y + rr * np.sin(a), g + h])
    i, j = np.meshgrid(np.arange(n), np.arange(m - 1), indexing="ij")
    q = (i * m + j).ravel()
    M.junta(P, np.column_stack([a * raio, h]) / .9, np.column_stack([q, q + m, q + m + 1, q + 1]), "casca", .40 + ruido(C_, .4, 83, 2) * .10 - .10 * pe)
    k = 16                                                 # o topo serrado: os anéis saem na tinta; dois cortes fundos do machado
    a, t = (c.ravel() for c in np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, 1, k * 4), indexing="ij"))
    borda = np.interp(a, np.linspace(0, 2 * np.pi, n + 1), rr.reshape(n + 1, m)[:, -1])
    X, Y = t * borda * np.cos(a), t * borda * np.sin(a)
    T = np.column_stack([X, Y, X * 0])
    corte = np.zeros(len(X))
    for u, v, w in ((.4, .02, .22), (1.1, -.07, .16), (-.5, .10, .14)):
        s = X * np.cos(u) + Y * np.sin(u)
        corte = np.maximum(corte, np.exp(-((-X * np.sin(u) + Y * np.cos(u) - v) / .008) ** 2) * (np.abs(s) < w))
    zt = g + alto + ruido(T, .12, 84, 2) * .004 - corte * .022
    aneis = np.sin((t * raio + ruido(T, .16, 85, 2) * .012) / .0105 * np.pi)
    tinta = .74 + .13 * aneis - .22 * suave(.90, 1.0, t) - .30 * corte - .10 * np.exp(-(t / .08) ** 2)
    i, j = np.meshgrid(np.arange(n), np.arange(k * 4 - 1), indexing="ij")
    q = (i * k * 4 + j).ravel()
    M.junta(np.column_stack([x + X, y + Y, zt]), np.column_stack([X, Y]) / 1.4, np.column_stack([q, q + k * 4, q + k * 4 + 1, q + 1]), "tabuas", tinta)


def boneco(M, x, y, k, olha=(1.0, 3.0)):
    """Boneco de treino entalhado num tronco: cabeça lascada, braços de galho, cordas, couro gasto e marcas de golpe."""
    g = Z(x, y)
    vira = np.arctan2(olha[0] - x, -(olha[1] - y))          # de frente para a casa, no quintal
    c, s = np.cos(vira * .5), np.sin(vira * .5)
    p = lambda a, b, z: np.array([x + (a * c - b * s) * k, y + (a * s + b * c) * k, g + z * k])
    peca(M, p(0, 0, -.35), p(0, 0, .62), .15 * k, .15 * k, "madeira", chanfro=.035 * k, bruto=.012, tinta=.34)
    for a, b in ((.40, .12), (-.36, .2), (.05, -.42)):
        peca(M, p(a, b, -.08), p(a * .1, b * .1, .50), .075 * k, .075 * k, "madeira", chanfro=.015, bruto=.008, tinta=.32)
    # tronco do corpo, com cintura e ombros
    n, m = 40, 46
    a, v = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, 1, m), indexing="ij")
    a, v = a.ravel(), v.ravel()
    raio = np.interp(v, [0, .06, .35, .72, .90, 1], [.125, .150, .142, .185, .176, .110])
    C = np.column_stack([np.cos(a), np.sin(a), v * 1.2])
    raio = raio * (1 + ruido(C, .7, 61, 2) * .10) + ruido(np.column_stack([C[:, :2] * 5, v * .8]), .5, 62, 2) * .010
    fundo = np.zeros(len(a))
    for a0, v0, inc, comp in ((4.5, .70, .5, .75), (4.9, .58, -.6, .9), (4.2, .45, .35, .7), (5.2, .80, .2, .6), (4.7, .30, -.3, .7), (3.6, .62, .6, .5), (5.6, .50, -.5, .5)):
        da = (a - a0 + np.pi) % (2 * np.pi) - np.pi
        e = np.abs(v - v0 - inc * da * .16)
        fundo = np.maximum(fundo, np.exp(-(e / .016) ** 2) * (np.abs(da) < comp * .6) * (1 - (np.abs(da) / (comp * .6)) ** 2))
    raio = raio - fundo * .032
    P = np.array([p(q * np.cos(t), q * np.sin(t) * .86, .56 + w * .88) for q, t, w in zip(raio, a, v)])
    i, j = np.meshgrid(np.arange(n), np.arange(m - 1), indexing="ij")
    A = (i * m + j).ravel()
    M.junta(P, np.column_stack([v * .9, a / (2 * np.pi) * 1.0]), np.column_stack([A, A + m, A + m + 1, A + 1]), "madeira", .40 + ruido(C, .4, 63, 2) * .08 + fundo * .22)
    topo = np.vstack([P[m - 1::m][:-1], p(0, 0, 1.455)])
    A = np.arange(n)
    M.junta(topo, topo[:, :2] / .6, np.column_stack([A, (A + 1) % n, np.full(n, n)]), "madeira", .46)
    # pescoço e cabeça talhada a machado
    peca(M, p(0, 0, 1.40), p(0, 0, 1.56), .11 * k, .11 * k, "madeira", chanfro=.03 * k, bruto=.006, tinta=.36)
    pedra(M, p(0, -.01, 1.68), np.array([.205, .215, .30]) * k, mat="madeira", n=12, redondo=.30, bruto=.10, lascas=16, tinta=.40, metros=.5)
    # braços: galhos em alturas diferentes
    for q0, q1, r0 in (((-.10, 0, 1.24), (-.62, -.16, 1.36), .042), ((.10, 0, 1.18), (.56, -.24, 1.10), .044), ((0, -.10, .92), (.05, -.46, .98), .034)):
        q0, q1 = np.array(q0), np.array(q1)
        cano(M, [p(*(q0 + (q1 - q0) * t + [0, 0, .02 * np.sin(t * 5)])) for t in (0, .33, .66, 1)], [r0 * k * 1.1, r0 * k, r0 * k * .92, r0 * k * .80], "madeira", 10, .42, metros=.5, liso=2)
        pedra(M, p(*q1), np.array([r0, r0, r0]) * 1.7 * k, mat="madeira", n=4, bruto=.12, tinta=.52, metros=.4)
    # couro amarrado no peito e na cabeça, cordas
    for z0, z1, q in ((1.02, 1.25, .195),):
        n2 = 30
        t, w = np.meshgrid(np.linspace(-2.2, 2.2, n2), np.linspace(0, 1, 8), indexing="ij")
        t, w = t.ravel(), w.ravel()
        qq = q * (1.0 + ruido(np.column_stack([t, w, t * 0]), .5, 64, 2) * .05)
        P = np.array([p(e * np.sin(u), -e * np.cos(u) * .90, z0 + (z1 - z0) * z_ + .018 * np.sin(u * 3)) for e, u, z_ in zip(qq, t, w)])
        i, j = np.meshgrid(np.arange(n2 - 1), np.arange(7), indexing="ij")
        A = (i * 8 + j).ravel()
        F = np.column_stack([A, A + 8, A + 9, A + 1])
        for f in (F, F[:, ::-1]):
            M.junta(P, np.column_stack([t * .2, w * .23]) / .4, f, "pele", .42)
    for z, q in ((1.06, .203), (1.21, .205), (.70, .152), (.725, .154), (.75, .153)):
        t = np.linspace(0, 2 * np.pi, 29)
        cano(M, [p(q * np.cos(u), q * .90 * np.sin(u), z + .010 * np.sin(u * 2 + z * 9)) for u in t], .010 * k, "cordame", 6, .30, trança=.18, liso=2, fecha=False)
    for sx in (-1, 1):
        cano(M, [p(sx * .03, -.145, .72), p(sx * .05, -.165, .66), p(sx * .06, -.150, .56)], .007 * k, "cordame", 5, .30, trança=.18, liso=2)


def carvalho(M, centro=None, olha=None, chao=None):
    """A árvore oca onde esconderam o Lio quando criança. A abertura olha para a casa; o sonho (breu.py) põe a dele noutro lugar."""
    cx, cy = CARVALHO if centro is None else centro
    altura = chao or Z
    g = altura(cx, cy)
    if olha is None:
        olha = np.arctan2(5.0 - cy, 1.0 - cx)
    na, nz = 96, 90
    a = np.linspace(0, 2 * np.pi, na + 1)
    z = np.linspace(0, 1, nz + 1) ** 1.25 * 7.4 - .35
    AA, ZZ_ = np.meshgrid(a, z, indexing="ij")
    A_, Z_ = AA.ravel(), ZZ_.ravel()
    C = np.column_stack([np.cos(A_), np.sin(A_), Z_ * .22])
    R = 1.02 - .055 * Z_ + .75 * np.exp(-np.maximum(Z_ + .1, 0) / .42) * (.55 + .45 * np.cos(A_ * 7 + 1.2)) * .9
    R += ruido(C, .55, 41, 3) * .20 + ruido(np.column_stack([C[:, :2] * 3.2, Z_ * .35]), .35, 42, 2) * .075
    dif = np.abs((A_ - olha + np.pi) % (2 * np.pi) - np.pi)
    # vão em forma de ogiva
    meia = .52 * np.sqrt(np.clip(1 - np.clip((Z_ - .1) / 1.25, 0, 1) ** 2.2, 0, 1)) + ruido(C, .25, 43, 2) * .05
    k = 1 - suave(-.10, .10, dif - meia)
    k = k * (Z_ < 1.55)
    beico = np.exp(-((dif - meia) / .13) ** 2) * (Z_ < 1.7) * .10
    R = R * (1 - .80 * k) + beico
    top = suave(6.0, 7.05, Z_)
    x = cx + R * np.cos(A_) + .10 * Z_ * np.sin(Z_ * .5) * .5
    y = cy + R * np.sin(A_) + .05 * Z_
    zz = g + Z_ - top * (ruido(np.column_stack([np.cos(A_), np.sin(A_), A_ * 0]) * 2, .4, 44, 2) * .5 + .5) * 1.6
    i, j = np.meshgrid(np.arange(na), np.arange(nz), indexing="ij")
    Q = (i * (nz + 1) + j).ravel()
    F = np.column_stack([Q, Q + nz + 1, Q + nz + 2, Q + 1])
    P = np.column_stack([x, y, zz])
    M.junta(P, np.column_stack([A_ / (2 * np.pi) * 5, Z_ / 1.7]), F, "carvalho", .44 + ruido(P, .5, 45, 2) * .10 - .30 * k)
    # galhos grossos, quase sem folha
    for h, an, c, rr in ((3.9, 2.4, 3.4, .24), (4.7, 4.4, 3.8, .27), (5.4, .6, 3.2, .22), (5.9, 3.3, 2.8, .18), (3.2, 5.6, 2.2, .15)):
        galho_seco(M, np.array([cx + .5 * np.cos(an), cy + .5 * np.sin(an) + .05 * h, g + h]), an, .75, c, rr, 3)
    for k in range(3):
        col(cx, cy, g - .5, g + 5, 2.3, 1.3, k * np.pi / 3)
    # raízes
    for an in np.linspace(0, 6.28, 9)[:-1] + .3:
        if abs((an - olha + np.pi) % (2 * np.pi) - np.pi) < .55:
            continue
        pts = []
        for q in np.linspace(.8, 2.7, 7):
            b = an + .28 * np.sin(q * 2.2 + an * 3)
            X, Y = cx + q * np.cos(b), cy + q * np.sin(b)
            pts.append((X, Y, altura(X, Y) + .16 * (1 - (q - .8) / 1.9) - .05))
        cano(M, pts, [.20, .17, .14, .11, .08, .06, .03], "carvalho", 9, .42, metros=.8, trança=.08, liso=3)


def galho_seco(M, o, an, sobe, c, rr, nivel):
    k = 7
    p, d = [o], np.array([np.cos(an) * np.cos(sobe * .8), np.sin(an) * np.cos(sobe * .8), np.sin(sobe * .8)])
    for i in range(k - 1):
        d = d + r.normal(0, .16, 3) + [0, 0, .05]
        d /= np.linalg.norm(d)
        p.append(p[-1] + d * c / (k - 1))
    cano(M, p, np.linspace(rr, rr * .28, k), "carvalho", 9 if nivel > 1 else 6, .40, metros=.8, trança=.05, liso=2)
    if nivel > 1:
        for i in (2, 3, 4, 5):
            galho_seco(M, np.array(p[i]), an + r.choice([-1, 1]) * r.uniform(.5, 1.1), sobe + r.uniform(-.3, .4), c * r.uniform(.40, .6), rr * .45 * (1 - i * .08), nivel - 1)


def quintal(M):
    carvalho(M)
    # cerca velha em volta do treino
    pts = [(-9.6, 5.4), (-10.0, 7.6), (-9.9, 9.8), (-9.3, 12.0), (-7.6, 13.2), (-5.5, 13.6), (-3.4, 13.4)]
    for k, (x, y) in enumerate(pts):
        h = r.uniform(.95, 1.15) if k != 3 else .55
        peca(M, (x, y, Z(x, y) - .3), (x + r.uniform(-.07, .07), y + r.uniform(-.07, .07), Z(x, y) + h), .11, .11, chanfro=.025, bruto=.012, tinta=.38, quebra=(0, .06))
    for (a, b), (c, d) in zip(pts[:-1], pts[1:]):
        col((a + c) / 2, (b + d) / 2, Z(a, b) - .3, Z(a, b) + 1.0, float(np.hypot(c - a, d - b)), .12, np.arctan2(d - b, c - a))
        for h in (.42, .84):
            if r.random() < .22:
                x, y = (a + c) / 2, (b + d) / 2
                peca(M, (a, b, Z(a, b) + h), (x, y + .2, Z(x, y) + .04), .09, .05, chanfro=.012, bruto=.01, quebra=(0, .15), tinta=.36)
                continue
            peca(M, (a, b, Z(a, b) + h + r.uniform(-.04, .04)), (c, d, Z(c, d) + h + r.uniform(-.04, .04)), .10, .05, chanfro=.012, bruto=.010, torto=.03, tinta=.38)
    # suporte com varas de treino e cepo com machado
    x, y = -4.0, 13.0
    # lenha rachada junto da casa, cepo e machado
    # o machado é peça solta: o Lio usa (blender/casa/lenha.py)
    toco(M, -4.6, 4.9, .36, .44)
    for k in range(9):
        X, Y = -4.4 + r.normal(0, .5), 5.5 + r.normal(0, .4)
        a = r.uniform(0, 3.1)
        z = Z(X, Y) + .05
        lenha(M, (X - .2 * np.cos(a), Y - .2 * np.sin(a), z), (X + .2 * np.cos(a), Y + .2 * np.sin(a), z + .01), r.uniform(.05, .07), .46)
    col(-4.6, 4.9, -.4, .34, .66, .66)
    # pedras do caminho da porta
    for x, y, w in ((1.35, 6.35, .52), (1.62, 7.0, .46), (1.35, 7.7, .5)):
        pedra(M, (x, y, Z(x, y) + .02), (w, w * .72, .13), n=9, bruto=.10, lascas=7, mat="entulho", tinta=.36)
    # varal com pele esticada entre dois paus
    a, b = np.array([4.4, 5.2]), np.array([5.7, 5.9])
    for q in (a, b):
        peca(M, (*q, Z(*q) - .3), (*q, Z(*q) + 1.75), .08, .08, chanfro=.02, bruto=.01, tinta=.40)
    za = Z(*a)
    col(*((a + b) / 2), za - .2, za + 1.75, 1.6, .16, np.arctan2(*(b - a)[::-1]))
    peca(M, (*(a - [.15, .08]), za + 1.66), (*(b + [.15, .08]), za + 1.68), .06, .06, chanfro=.015, tinta=.42)
    peca(M, (*(a - [.10, .05]), za + .45), (*(b + [.10, .05]), za + .42), .05, .05, chanfro=.012, tinta=.42)
    d = (b - a) / np.linalg.norm(b - a)
    n = 30
    u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(0, 1, n), indexing="ij")
    u, v = u.ravel(), v.ravel()
    larg = .98 - .28 * np.sin(np.pi * v) ** 2 + ruido(np.column_stack([u * 0 + np.sign(u), v * 4, u * 0]), .5, 51, 2) * .10
    P = np.column_stack([*(((a + b) / 2)[:, None] + d[:, None] * (u * larg)), za + .56 + v * .98])
    P[:, :2] += np.array([-d[1], d[0]]) * (ruido(P, .35, 52, 2) * .05)[:, None]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + n, A + n + 1, A + 1])
    for f in (F, F[:, ::-1]):
        M.junta(P, np.column_stack([u, v]) / .4, f, "pele", .44)
    for s in (-1, 1):
        for q in (.03, .5, .97):
            w = (a + b) / 2 + d * s * (.49 - .14 * np.sin(np.pi * q) ** 2)
            e = b if s > 0 else a
            cano(M, [(*w, za + .56 + q * .98), (*e, za + .56 + q * 1.0)], .006, "corda", 5, .42, liso=1)


def trilha(M):
    # tronco caído que se atravessa agachado
    x, y = TRONCO
    g = Z(x, y)
    pts = [(x - 4.6, y + 1.9, Z(x - 4.6, y + 1.9) + .15), (x - 2.2, y + .9, g + 1.55), (x, y, g + 1.80), (x + 2.3, y - .9, g + 2.02), (x + 5.0, y - 2.0, g + 2.50), (x + 8.0, y - 3.2, g + 2.9)]
    cano(M, pts, [.34, .36, .37, .38, .42, .46], "tronco", 18, .40, metros=.9, trança=.03, liso=6)
    for q0, q1 in zip(pts[:-1], pts[1:]):
        q0, q1 = np.array(q0), np.array(q1)
        for t in (.25, .75):
            m = q0 * (1 - t) + q1 * t
            col(m[0], m[1], m[2] - .33, m[2] + .33, float(np.hypot(*(q1 - q0)[:2])) / 2 + .1, .62, np.arctan2(*(q1 - q0)[:2][::-1]))
    for t, an, c in ((1.1, 1.2, .8), (2.2, 4.4, .6), (2.9, 1.6, .9), (3.4, 5.0, .5)):
        i = int(t)
        o = np.array(pts[i]) * (1 - t + i) + np.array(pts[i + 1]) * (t - i)
        cano(M, [o, o + [np.cos(an) * c * .5, np.sin(an) * c * .5, .25 * np.sin(an * 3)], o + [np.cos(an) * c, np.sin(an) * c, .3 * np.sin(an * 3)]], [.07, .05, .02], "tronco", 7, .36, metros=.4)
    pedras_ = ["rock_moss_set_02_rock%02d" % k for k in (8, 9, 10, 11, 12, 13)]
    n = 0
    while n < 44:
        i = int(r.integers(len(CURVA)))
        a, d = r.uniform(0, 6.28), r.uniform(2.2, 6.5)
        x, y = CURVA[i] + d * np.array([np.cos(a), np.sin(a)])
        f = fora(np.array([x]), np.array([y]))[0]
        if f < .5 or f > 5 or y < 4:
            continue
        giro, esc, tom = r.uniform(0, 6.2), r.uniform(.5, 1.25), r.uniform(.36, .46)
        n += 1
        if abs(x - VELHO_C) < 3.2 + VELHO_A and abs(y - VELHO[1]) < 2.9:      # nenhuma dentro da casa do velho
            continue
        prop("rock_moss_set_02", (x, y, Z(x, y) - .22), (0, 0, giro), esc, partes=[pedras_[(n - 1) % 6]], tris=1500, tinta=tom, obj="fora")
    for x, y, g_, e in ((-2.6, 21.6, .9, 1.0), (4.8, 41.6, 2.2, 1.1), (-9.4, 36.6, .2, .9)):
        prop("dead_tree_trunk", (x, y, Z(x, y) - .03), (0, 0, g_), e, tris=4000, tinta=.42, obj="fora")
        col(x, y, Z(x, y) - .3, Z(x, y) + .45, 2.6 * e, .5, g_)
    for x, y in ((3.6, 14.6), (-7.0, 26.4), (1.4, 47.6)):
        prop("tree_stump_01", (x, y, Z(x, y) - .06), (0, 0, x), .7, tris=4000, tinta=.42, obj="fora")
    # raízes que atravessam o caminho
    for i in (90, 150, 205, 262, 330):
        c, d = CURVA[i], CURVA[i + 2] - CURVA[i]
        n_ = np.array([-d[1], d[0]]) / np.linalg.norm(d)
        prop("single_root", (*c, Z(*c) - .055), (0, 0, np.arctan2(n_[1], n_[0]) + np.pi / 2 + .3), r.uniform(1.1, 1.5), tris=3000, tinta=.40, obj="fora")


# ------------------------------------------------------------------ árvores e plantas espalhadas pelo Godot

def arvore(M, k):
    """Pinheiro com tronco de verdade e galhos em cartões; nasce na origem e é repetido no Godot."""
    alto = (12.5, 10.5, 14.0)[k]
    rr = (.21, .16, .26)[k]
    n = 9
    z = np.linspace(-.3, alto, n)
    p = np.column_stack([ruido(np.column_stack([z, z * 0, z * 0]), 4, 80 + k) * .25, ruido(np.column_stack([z, z * 0 + 3, z * 0]), 4, 80 + k) * .25, z])
    p[0, :2] = p[1, :2] = 0
    cano(M, p, [rr * 1.75] + list(np.linspace(rr * 1.1, rr * .12, n - 1)), "tronco", 12, .42, metros=.75, trança=.03, liso=3)
    for i in range(5):
        a = i * 1.257 + k
        cano(M, [(rr * np.cos(a), rr * np.sin(a), .28), (rr * 2.2 * np.cos(a + .2), rr * 2.2 * np.sin(a + .2), .02), (rr * 4.2 * np.cos(a + .1), rr * 4.2 * np.sin(a + .1), -.14)], [rr * .5, rr * .36, rr * .1], "tronco", 7, .40, metros=.5, liso=3)
    em = lambda zz: np.array([np.interp(zz, p[:, 2], p[:, 0]), np.interp(zz, p[:, 2], p[:, 1]), zz])
    # tocos de galho seco embaixo
    for i in range(16):
        zz, a = r.uniform(1.4, alto * .45), r.uniform(0, 6.28)
        c = r.uniform(.25, .95)
        o = em(zz)
        cano(M, [o, o + [np.cos(a) * c * .6, np.sin(a) * c * .6, -.05], o + [np.cos(a) * c, np.sin(a) * c, -.16 * c]], [.026, .016, .006], "tronco", 5, .34, metros=.3, liso=1)
    # copa: ramos que saem do tronco e caem um pouco nas pontas
    zz = alto * (.26, .34, .30)[k]
    while zz < alto * .985:
        t = (zz - alto * .26) / (alto * .74)
        for i in range(5 if t < .75 else 4):
            a = i * 6.283 / 5 + zz * 2.1 + r.uniform(-.3, .3)
            c = (1.0 - t) ** .72 * (2.7, 2.1, 3.0)[k] * r.uniform(.75, 1.12) + .35
            ramo(M, em(zz), a, c, c * .62, -.12 - .28 * (1 - t) + .55 * t, int(r.integers(2)))
        zz += .34 + .28 * (1 - t)
    for a in (0, 1.57):
        ramo(M, em(alto - .9), a, 1.3, .7, 1.45, 0)


def ramo(M, o, a, c, w, sobe, qual):
    d = np.array([np.cos(a), np.sin(a), 0])
    l = np.array([-np.sin(a), np.cos(a), 0])
    n = 4
    P, U = [], []
    for i in range(n + 1):
        t = i / n
        e = o + d * c * t * np.cos(sobe * .6) + [0, 0, c * (np.sin(sobe) * t - .16 * t * t)]
        for s in (-1, 0, 1):
            P.append(e + l * s * w * .5 + [0, 0, -.10 * w * abs(s)])
            U.append(((qual + .5 + s * .5) / 2, 1 - (1 - t) * .985 if False else t * .985))
    P, U = np.array(P), np.array(U)
    F = []
    for i in range(n):
        for s in (0, 1):
            q = i * 3 + s
            F.append((q, q + 3, q + 4, q + 1))
    M.junta(P, U, np.array(F), "galho", .5 + r.uniform(-.08, .08))


def espalha():
    """Listas de posições: árvores perto (malha), árvores longe (cartão) e plantas rasteiras."""
    q = np.random.default_rng(8)
    perto, longe, plantas = [], [], []
    pontos = []
    tent = 0
    while tent < 26000:
        tent += 1
        x, y = q.uniform(-33, 37), q.uniform(-14, 80)
        f = fora(np.array([x]), np.array([y]))[0]
        if f < .7 or (abs(x) < 4.6 and -4.6 < y < 4.2) or (abs(x - VELHO_C) < 4.2 + VELHO_A and abs(y - VELHO[1]) < 3.9) or np.hypot(x - CARVALHO[0], y - CARVALHO[1]) < 3.4 \
                or DET.livre(x, y, .9) or DET.longe_riacho(np.array([x]), np.array([y]))[0] < 1.5 or any(np.hypot(x - a, y + b) < 1.6 for a, b in CAMERAS):
            continue
        md = 1.7 + min(f, 9) * .10
        if any((a - x) ** 2 + (b - y) ** 2 < md * md for a, b in pontos):
            continue
        if f < 7.5 and len(perto) < 330:
            perto.append((x, y, Z(x, y) - .05, q.uniform(.75, 1.2), q.uniform(0, 6.28), int(q.integers(3))))
        elif f >= 7.5 and len(longe) < 420:
            longe.append((x, y, Z(x, y) - .15, q.uniform(9, 15), q.uniform(0, 3.14), int(q.integers(2))))
        else:
            continue
        pontos.append((x, y))
    n = 0
    while n < 9000:
        s_ = q.random()
        if s_ < .10:
            c = (RUINA, RUINA2)[int(s_ < .04)]
            x, y = c + q.normal(0, 2.1, 2)
        elif s_ < .36:
            x, y = q.uniform(-10, 10.5), q.uniform(3.6, 14)
        else:
            c = CURVA[int(q.integers(len(CURVA)))]
            x, y = c + q.normal(0, 3.6, 2)
        f = fora(np.array([x]), np.array([y]))[0]
        if f > 5.5 or (abs(x) < 3.6 and y < 3.9) or (-.1 < x < 2.6 and y < 5.9) or (abs(x - VELHO_C) < 2.9 + VELHO_A and y > 57.7) or (n % 9 == 0 and f < -.3) \
                or DET.livre(x, y, -.45) or DET.longe_riacho(np.array([x]), np.array([y]))[0] < .8:
            continue
        t = float(mistura_trilha(np.array([x]), np.array([y]))[0])
        if t > .25 and q.random() < .97:
            continue
        # capim em tufos: mais onde o ruído é alto
        if ruido(np.array([[x, y, 0.0]]), 1.6, 90, 2)[0] < q.uniform(-.55, .25):
            continue
        tipo = 0
        s = q.uniform(1.2, 2.5)
        if n % 9 == 0 or (s_ < .10 and n % 2):
            tipo, s = 1, q.uniform(.7, 1.25)
        elif n % 97 == 1 and f > .3:
            tipo, s = 2, q.uniform(.5, .95)
        elif n % 14 == 3:
            tipo, s = 3, q.uniform(1.8, 3.4)
        plantas.append((x, y, Z(x, y) - .02, s, q.uniform(0, 6.28), tipo * 4 + int(q.integers(4)), q.uniform(.34, .5)))
        n += 1
    plantas += detalhes.espalha_miudezas(DET, CURVA, Z, mistura_trilha)
    plantas = [p for p in plantas if abs(p[0] - VELHO_C) > 2.75 + VELHO_A or abs(p[1] - VELHO[1]) > 2.45]
    gx0, gx1, gy0, gy1 = casa_fora.GALPAO
    dentro = lambda p, m: gx0 - m < p[0] < gx1 + m and gy0 - m < p[1] < gy1 + m
    plantas = [p for p in plantas if not dentro(p, .15) and np.hypot(p[0] + 4.6, p[1] - 4.9) > .85]
    perto = [p for p in perto if not dentro(p, .9)]
    return perto, longe, plantas


PLANTAS = [("grass_medium_01", p) for p in ("grass_medium_01_tall_a_LOD0", "grass_medium_01_tall_b_LOD0", "grass_medium_01_tall_c_LOD0", "grass_medium_01_mid_b_LOD0")] + \
    [("fern_02", p) for p in ("fern_02_a", "fern_02_b", "fern_02_c", "fern_02_d")] + [("shrub_02", p) for p in ("shrub_02_a", "shrub_02_b", "shrub_02_c", "shrub_02_d")] + \
    [("nettle_plant", p) for p in ("nettle_plant_tall_a_LOD0", "nettle_plant_tall_b_LOD0", "nettle_plant_medium_a_LOD0", "nettle_plant_medium_b_LOD0")]


if __name__ == "__main__":
    AMOSTRAS = next((int(a) for a in sys.argv[1:] if a.isdigit()), 64)
    T, C, Q = Malha(), Malha(), Malha()
    chao(T)
    ruina(C)
    ruina2(C)
    casa_do_velho(C)
    F = Malha()
    casa_fora.monta(F, Z, col)
    quintal(Q)
    trilha(Q)
    DET.ramo = ramo
    D = DET.monta(Z, col)
    obs = [T.objeto("terreno"), C.objeto("construcoes"), F.objeto("casa_fora"), Q.objeto("quintal"), D.objeto("detalhes")]
    bon = []
    for k, (x, y, e) in enumerate(BONECOS):
        M = Malha()
        boneco(M, x, y, e)
        bon.append(M.objeto("boneco_%d" % k))
    obs.append(junta([o for o in bpy.data.objects if o.type == "MESH" and o not in obs + bon], "escaneados"))
    diz("montado", {o.name: len(o.data.vertices) for o in obs + bon})
    # caixas no lugar das casas, só para a sombra do céu
    X = Malha()
    peca(X, (0, 0, -.2), (0, 0, 2.5), 6.2, 6.2, "pedra", passo=1, bruto=0, torto=0, chanfro=.01)
    peca(X, (0, 0, 2.5), (0, 0, 3.4), 6.2, 3.2, "pedra", passo=1, bruto=0, torto=0, chanfro=.01)
    caixa = X.objeto("caixa")
    prepara()
    alvo = obs + bon
    recebe_luz(alvo)
    G = assa(alvo, [], .5, {"DIRECT", "INDIRECT"}, AMOSTRAS)
    diz("céu")
    g, origens = {}, {}
    for o in alvo:
        n = len(o.data.vertices)
        p = np.zeros(n * 3, np.float32)
        o.data.vertices.foreach_get("co", p)
        p = p.reshape(-1, 3)
        # embaixo das árvores chega menos céu
        mata = 1 - .45 * suave(-1.0, 3.0, fora(p[:, 0], p[:, 1]))
        l = {"R": np.zeros(n), "G": np.minimum(suaviza(o, G[o.name]) * mata * .24 * 2, .24), "B": np.zeros(n)}
        if o.name == "terreno":
            l["R"] = mistura_trilha(p[:, 0], p[:, 1]) ** 3
        g[o.name] = primitivas(o, l)
    for k, (x, y, e) in enumerate(BONECOS):
        origens["boneco_%d" % k] = v2((x, y, Z(x, y)))
    # moldes que o Godot repete
    bpy.data.objects.remove(caixa)
    moldes = []
    for k in range(3):
        M = Malha()
        arvore(M, k)
        moldes.append(M.objeto("arvore_%d" % k))
    for k, (nome, parte) in enumerate(PLANTAS):
        o = prop(nome, (0, 0, 0), (0, 0, 0), 1.0, partes=[parte], tris=900 if nome == "shrub_02" else 320 if nome == "grass_medium_01" else 700, obj="molde")
        o.data.uv_layers[0].name = "UV"
        o.name = "planta_%d" % k
        moldes.append(o)
    for k, qual in enumerate(detalhes.MIUDEZAS):
        o = detalhes.molde(k, qual)
        o.name = "planta_%d" % (16 + k)
        moldes.append(o)
    for o in moldes:
        n = len(o.data.vertices)
        p = np.zeros(n * 3, np.float32)
        o.data.vertices.foreach_get("co", p)
        z = p.reshape(-1, 3)[:, 2]
        c = np.full(n, .42) * (.45 + .55 * suave(0, max(.05, float(z.max()) * .6), z) if o.name.startswith("planta") else .55 + .45 * suave(2, 9, z))
        g[o.name] = primitivas(o, {"R": np.zeros(n), "G": c * .24 * 2, "B": np.zeros(n)})
    perto, longe, plantas = espalha()
    diz(len(perto), "árvores", len(longe), "ao longe", len(plantas), "plantas")
    for nome, l in (("arvores", perto), ("plantas", plantas)):
        a = np.array(l, np.float32)
        a[:, :3] = a[:, [0, 2, 1]] * [1, 1, -1]
        os.makedirs(os.path.join(RAIZ, "arredores"), exist_ok=True)
        a.astype("<f4").tofile(os.path.join(RAIZ, "arredores", nome + ".dat"))
    f = lambda q: [round(float(v), 3) for v in q]
    grava_cena("arredores", g, alvo + moldes, {
        "area": [f((x0, -y0, x1, -y1, a)) for x0, y0, x1, y1, a in AREA], "curva": [f(v2((*c, Z(*c)))) for c in CURVA[::8]],
        "riacho": [f(v2((*c, detalhes.AGUA))) for c in DET.riacho], "ponte": f(v2((*CURVA[detalhes.PONTE], Z(*CURVA[detalhes.PONTE] + DET.t[detalhes.PONTE] * 2.6)))),
        "pinheiros": [[*v2(p[:3]), round(p[3], 2), round(p[4], 2), p[5]] for p in longe],
        "caixas": [[*f(v2(c[0])), *f((c[1][0], c[1][2], c[1][1])), round(float(c[2]), 4), round(float(c[3]) if len(c) > 3 else 0.0, 4)] for c in COL],
        "bonecos": [origens["boneco_%d" % k] + [e] for k, (_, _, e) in enumerate(BONECOS)],
        "lugares": {"carvalho": v2((*CARVALHO, Z(*CARVALHO))), "ruina": v2((*RUINA, Z(*RUINA))), "poco": v2((*RUINA2, Z(*RUINA2))), "tronco": v2((*TRONCO, Z(*TRONCO))),
                    "cavalinho": v2((RUINA[0] - 1.1, RUINA[1] - 1.2, Z(RUINA[0] - 1.1, RUINA[1] - 1.2))), "velho": v2((*VELHO, 0)), "lampiao": v2(casa_fora.LAMPIAO), "lampiao_galpao": v2(casa_fora.LAMPIAO_GALPAO), "vaga": v2((*casa_fora.VAGA, Z(*casa_fora.VAGA))), "cepo": v2((-4.6, 4.9, Z(-4.6, 4.9))), "varal": v2((5.05, 5.55, 0)),
                    **{n: v2((*DET.lado(i, d), Z(*DET.lado(i, d)))) for n, i, d in (("portao", 77, 0), ("ponte", detalhes.PONTE, 0), ("carroca", 333, -2.9), ("amuletos", 355, 0))}, "marco": v2((-8.35, 33.25, Z(-8.35, 33.25)))}}, origens, ("trilha",), {"nettle_plant": (.60, .66, .58), "fern_02": (.46, .50, .46)})
    reparte.reparte()
