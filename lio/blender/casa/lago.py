"""O lago das três candeias: a mata acaba numa praia larga, e a água não devolve quem ficou nela.

Coordenadas locais: chega-se pelo sul, em (0, -6); a praia fica em (0, 40), o lago a leste dela e a cabana ao norte, em (40, 90).
A água do jogo desce em dois passos, quando as candeias acendem (scripts/historia/lago_luta.gd). Por isso o fundo tem dois caminhos de pedra:
o da ilha, que aparece no primeiro passo, e o da enseada, no segundo.
Uso: python lago.py [amostras]      grava lio/assets/environments/lago/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import base
import construcoes as C
import jornada as J                 # as peças do lago pequeno e da cabana servem aqui, noutro lugar
from base import cano, peca, pedra, prop, ruido, suave
from construcoes import Ref
from regiao import Mapa, diz, linha

LAGO, RAIO = np.array([38.0, 42.0]), np.array([24.0, 19.0])
AGUA, BAIXA, SECA = -.55, -.95, -1.32       # a altura da água: cheia, com duas candeias acesas, com três
ILHA = np.array([31.0, 45.0])
CABANA, ALTO_CABANA = np.array([40.0, 90.0]), 1.9
BARCOS = (-19.6, 58.4, 6.4, 5.4, .30)       # casa de barcos: x, y, largura, fundo, altura do piso
BARCOS_ANG = np.arctan2(50 - 58.4, -8 + 19.6) + np.pi / 2
PIER = (np.array([9.0, 38.0]), np.array([19.0, 38.7]))
CAMINHOS = {
    "trilha": [(0, -9, 1.7), (0, -2, 1.5), (2.4, 6, 1.2), (-1.2, 14, .65), (0, 21, .15), (1.5, 28, -.22), (1, 36, -.30), (1, 44, -.30), (2, 52, -.25), (5, 58.5, -.15), (9.6, 63, -.45), (13.5, 66.2, -.2), (19, 69.5, .6), (26, 73, 1.2),
               (32, 77.5, 1.6), (34.5, 83, 1.8), (31.5, 90, 2.1), (27, 97, 2.9), (22.5, 105, 4.0), (20, 113, 5.2)],
    "pesca": [(3, 28, -.22), (9.5, 21, .05), (19, 16.6, .30), (30, 15.0, .25), (40, 16.0, .0), (46.5, 19.0, -.28)],
    "barcos": [(-1, 48, -.25), (-8, 51.4, -.05), (-14.2, 54.8, .22)],
    "ilha": [(9.5, 53.0, -.42), (16, 53.4, -.80), (22, 51.0, -.80), (26.4, 48.0, -.62), (31, 45, .02)],
}
AREAS = [(0, 34, 0, 46, 13.2), (*ILHA, *ILHA, 5.4), (45.4, 18.6, 47.2, 19.2, 5.2), (*PIER[0], *(PIER[0] + (PIER[1] - PIER[0]) * .64), .85), (34.5, 83.0, 38.5, 83.6, 4.0),
         (39.4, 85.6, 39.55, 88.4, .75), (39.55, 88.0, *CABANA, .75), (*(CABANA - [1.9, 0]), *(CABANA + [1.9, 0]), 1.95), (-15.0, 55.2, -17.2, 56.7, 1.6), (-19.0, 57.8, -20.0, 58.6, 1.75), (13.5, 66, 19, 69.5, 2.4)]
VAU, ENSEADA = linha(CAMINHOS["ilha"][:-1]), np.array([[24.0, 58.0], [15.0, 62.0], [9.0, 65.0], [2.0, 69.5]])


def longe_lago(x, y):
    """Metros até a margem com a água cheia; negativo dentro dela."""
    P = np.column_stack([x, y, x * 0])
    e = np.hypot((x - LAGO[0]) / RAIO[0], (y - LAGO[1]) / RAIO[1])
    d = (e - 1) * 20.0 + ruido(P, 6.0, 301, 2) * 1.5
    return np.minimum(d, longe_linha(ENSEADA, x, y) - 2.5 + ruido(P, 2.0, 302, 2) * .4)


def longe_linha(l, x, y):
    m = np.full(len(x), 1e9)
    for a, b in zip(l[:-1, :2], l[1:, :2]):
        d = b - a
        t = np.clip(((x - a[0]) * d[0] + (y - a[1]) * d[1]) / (d @ d), 0, 1)
        m = np.minimum(m, np.hypot(x - a[0] - d[0] * t, y - a[1] - d[1] * t))
    return m


def relevo(x, y, z, f, t):
    P = np.column_stack([x, y, x * 0])
    dl = longe_lago(x, y)
    z = np.minimum(z, AGUA + .42 + .20 * np.maximum(dl, 0) + suave(9, 15, dl) * 20)          # da trilha se vê a água
    k = 1 - suave(.4, 3.8, dl)
    fundo = AGUA + .10 * dl - .20 * np.maximum(0, -dl - 3.0) + ruido(P, .9, 305, 2) * .035
    enseada = 1 - suave(2.4, 4.2, longe_linha(ENSEADA, x, y))
    fundo = np.where(enseada > 0, np.minimum(fundo, fundo * (1 - enseada) + -1.62 * enseada), fundo)
    z = z * (1 - k) + np.maximum(fundo, AGUA - 2.2) * k
    z = np.where(dl > 0, np.maximum(z, AGUA + .07 * suave(0, .5, dl)), z)
    # a ilha e o vau que leva até ela
    d = np.hypot(x - ILHA[0], y - ILHA[1]) + ruido(P, 2.2, 311, 2) * .5
    z = np.maximum(z, .10 - (d / 6.6) ** 3 * .75 - 1.2 * suave(6.8, 10, d))
    d = longe_linha(VAU, x, y)
    alto = np.interp(x, VAU[:, 0], VAU[:, 2])
    z = np.where(z < alto, z + (alto - .06 - z) * (1 - suave(.9, 2.2, d)), z)
    # as pedras da enseada pousam num lombo de cascalho
    d = longe_linha(TRAVESSA, x, y)
    z = np.where(z < -1.22, z + (-1.22 - z) * (1 - suave(1.0, 2.0, d)), z)
    # e nas duas pontas o barranco vira rampa, que dá para descer e subir andando
    for a, b in RAMPAS:
        u = b[:2] - a[:2]
        t = np.clip(((x - a[0]) * u[0] + (y - a[1]) * u[1]) / (u @ u), 0, 1)
        d = np.hypot(x - a[0] - u[0] * t, y - a[1] - u[1] * t)
        z = np.minimum(z, a[2] + (b[2] - a[2]) * t + 9 * suave(1.1, 4.5, d))
    return z


TRAVESSA = np.array([[6.0, 59.5], [9.6, 63.0], [13.5, 66.2]])
RAMPAS = [(np.array([12.6, 65.5, -1.22]), np.array([17.2, 68.4, .30])), (np.array([7.7, 61.2, -1.22]), np.array([4.4, 57.4, -.12]))]


def sem_mata(x, y):
    a = 1 - suave(1.5, 4.0, longe_lago(x, y))
    b = 1 - suave(14.5, 17.5, np.hypot(x, np.maximum(np.abs(y - 40) - 6, 0)))
    return np.clip(np.maximum(a, b), 0, 1)


m = Mapa("lago", 1200.0, 917, CAMINHOS, larguras={"trilha": 1.8, "pesca": 1.7, "barcos": 1.8, "ilha": 1.05}, areas=AREAS,
         planos=[(*CABANA, J.CASA[0] / 2 + .3, J.CASA[1] / 2 + .3, 0, ALTO_CABANA - .07, 2.6), (*BARCOS[:2], BARCOS[2] / 2 + .2, BARCOS[3] / 2 + .2, BARCOS_ANG, BARCOS[4] - .06, 1.8)],
         montes=[(74, 44, 18, 40, 11), (44, -8, 40, 14, 7), (-34, 34, 16, 46, 8), (10, 92, 18, 20, 8), (62, 88, 18, 22, 10)], sem_mata=sem_mata, barro=[(1, 40, 10.5), (46, 19, 3.6), (37, 83, 3.0), (-15, 55, 1.6)], relevo=relevo)
r, Z = m.r, m.Z
for x, y in ((x, y) for x in np.arange(-2, 70, 3.0) for y in np.arange(18, 74, 3.0)):          # nada nasce dentro da água
    if longe_lago(np.array([x]), np.array([y]))[0] < -1.2 and np.hypot(x - ILHA[0], y - ILHA[1]) > 7.5:
        m.ocupa.append((x, y, 2.5))
m.ocupa_caixa(*CABANA, J.CASA[0] + 1.0, J.CASA[1] + 1.0)
m.ocupa_caixa(BARCOS[0], BARCOS[1], BARCOS[2] + .8, BARCOS[3] + .8, BARCOS_ANG)
J.p2 = lambda x, y: np.array([x, y], float)
J.CABANA, J.ALTO_CABANA, J.MESA, J.BAU = CABANA, ALTO_CABANA, CABANA + [.35, .55], CABANA + [1.95, .28]
J.Z, J.r, J.T = Z, r, m
J.VELAS.clear()
PEDRAS = ["rock_moss_set_02_rock%02d" % k for k in (8, 9, 10, 11, 12, 13)]


def candeia(nome, x, y, giro):
    """Poste com uma candeia de ferro: apagada até o Lio acender."""
    l = []
    C.poste(m.parte("candeias"), x, y, 2.35, l, giro)
    m.marca("candeias", *l[0], nome)
    m.lugar("candeia_" + nome, x + .75 * np.cos(giro), y + .75 * np.sin(giro))
    m.ocupa.append((x, y, .5))


def junco(M, x, y, q):
    """Uma touceira de juncos na beira."""
    g = Z(x, y) - .04
    for _ in range(15):
        a, d, b = q.uniform(0, 6.28), abs(q.normal(0, .16)), q.uniform(0, 6.28)
        o, rumo, l = np.array([x + d * np.cos(a), y + d * np.sin(a), g]), np.array([np.cos(b), np.sin(b), 0]), np.array([-np.sin(b), np.cos(b), 0])
        h, w, cai, s = 1.6 * q.uniform(.55, 1.1), q.uniform(.006, .012), .13 * q.uniform(.3, 1.6), np.linspace(0, 1, 5)
        P = o + np.outer(s * h, [0, 0, 1.0]) + np.outer(cai * s ** 2.2, rumo)
        larg, i, u = w * (1 - .85 * s), np.arange(4), q.uniform(0, 1)
        V = np.vstack([P - np.outer(larg, l), P + np.outer(larg, l)])
        F = np.column_stack([i, i + 5, i + 6, i + 1])
        for f in (F, F[:, ::-1]):
            M.junta(V, np.column_stack([np.repeat([u, u + .03], 5), np.tile(s * h / .9, 2)]), f, "junco", np.tile(.34 + .22 * s, 2) * q.uniform(.8, 1.25))
        if q.random() < .3:
            cano(M, [P[3], P[3] + [0, 0, .07], P[3] + [0, 0, .14]], [.010, .013, .008], "carvalho", 5, .30, metros=.3, liso=1)


def pier(M):
    a, b = PIER
    d = (b - a) / np.linalg.norm(b - a)
    an, alto = np.arctan2(d[1], d[0]), AGUA + .62
    for k, (parte, meio) in enumerate((("section_01", 1.33), ("section_02", 4.31), ("section_04", 10.40))):
        q = a + d * (1.55 + 3.05 * k - meio * .92)
        prop("modular_wooden_pier", (*q, alto - 2.66 * .92), (0, 0, an - np.pi / 2), .92, partes=["modular_wooden_pier_" + parte], tris=6500, tinta=.40, base=None, obj="fora")
    q = a + d * 3.15
    A.col(*q, AGUA - 1.4, alto + .02, 6.3, 2.0, an)
    q0, q1 = a - d * 1.55, a + d * .10
    z0 = Z(*q0)
    for lado in (-.42, 0, .42):
        n = np.array([-d[1], d[0]]) * lado
        peca(M, (*(q0 + n), z0 - .02), (*(q1 + n), alto + .02), .40, .05, "tabuas", chanfro=.008, bruto=.007, torto=.01, tinta=r.uniform(.32, .42), quebra=(.05, .02), ny=1)
    q = (q0 + q1) / 2
    A.COL.append(((*q, (z0 + alto) / 2 - .03), (1.35, 1.75, .10), an - np.pi / 2, float(np.arctan2(alto - z0, np.linalg.norm(q1 - q0)))))
    m.lugar("pier", *a, z=alto)
    m.lugar("pier_fim", *(a + d * 6.2), z=alto)
    m.ocupa.append((*(a + d * 1.0), 1.6))


def rede(M, p, q):
    """Rede velha entre duas estacas."""
    p, q = np.array(p, float), np.array(q, float)
    for e in (p, q):
        peca(M, (*e, Z(*e) - .4), (e[0] + r.uniform(-.1, .1), e[1] + r.uniform(-.1, .1), Z(*e) + 1.55), .09, .09, chanfro=.02, bruto=.012, tinta=.34, quebra=(0, .10))
    s = lambda t: .32 * np.sin(np.pi * t)
    for v in np.linspace(.25, 1.35, 9):
        cano(M, [(*(p + (q - p) * t), Z(*p) + v - s(t) * v) for t in np.linspace(0, 1, 7)], .006, "cordame", 4, .32, liso=2)
    n = int(np.linalg.norm(q - p) / .12)
    for t in np.linspace(.04, .96, n):
        cano(M, [(*(p + (q - p) * t), Z(*p) + v - s(t) * v) for v in (.25, .80, 1.35)], .005, "cordame", 4, .32, liso=1)
    A.col(*((p + q) / 2), Z(*p) - .2, Z(*p) + 1.3, np.linalg.norm(q - p), .12, np.arctan2(*(q - p)[::-1]))


def margem():
    M = m.parte("lago")
    pier(M)
    for k, (x, y, e) in enumerate(((26, 33, 1.1), (30, 56, .95), (43, 52, 1.15), (47, 34, 1.0), (22, 44.5, .75), (54, 45, 1.1), (36, 29, .8), (17, 31.5, .65), (52, 56, .9))):
        J.seca(M, x, y, e, k)
    J.bote(M, np.array([6.0, 49.6]), .9, vira=True)
    J.bote(M, np.array([-7.4, 30.6]), 2.2, vira=True)
    J.bote(M, np.array([21.0, 34.4]), 2.4, vira=False)
    J.bote(M, np.array([49.6, 22.4]), .7, vira=False)
    for x, y in ((6.0, 49.6), (-7.4, 30.6), (49.6, 22.4)):
        m.ocupa.append((x, y, 1.6))
    rede(M, (-10.6, 44.0), (-8.6, 46.6))
    rede(M, (43.6, 15.6), (46.4, 15.0))
    rede(M, (48.6, 15.8), (50.6, 17.4))
    um = lambda v: np.array([v])
    n = v = 0
    while n < 120 and v < 9000:
        v += 1
        x, y = LAGO + RAIO * 1.12 * r.uniform(-1.2, 1.2, 2)
        dl = longe_lago(um(x), um(y))[0]
        if not -2.4 < dl < 2.2 or m.fora(um(x), um(y))[0] < .35:
            continue
        prop("rock_moss_set_02", (x, y, Z(x, y) - .12), (0, 0, r.uniform(0, 6.2)), r.uniform(.3, 1.25), partes=[PEDRAS[n % 6]], tris=650, tinta=r.uniform(.28, .42), obj="fora")
        n += 1
    q, M, n, v = np.random.default_rng(12), m.parte("juncos"), 0, 0
    while n < 230 and v < 20000:
        v += 1
        x, y = LAGO + RAIO * 1.12 * q.uniform(-1.15, 1.15, 2)
        P = np.array([[x, y, 0.0]])
        if -1.7 < longe_lago(um(x), um(y))[0] < .5 and m.fora(um(x), um(y))[0] > .1 and ruido(P, 3.5, 21, 2)[0] > .0:
            junco(M, x, y, q)
            n += 1
    prop("dead_tree_trunk_02", (13.4, 28.6, AGUA - .16), (0, .06, .5), 1.0, tris=4000, tinta=.36, obj="fora")
    prop("dead_tree_trunk_02", (28.0, 40.2, AGUA - .20), (0, .05, 2.2), .9, tris=4000, tinta=.36, obj="fora")
    # pedras de cobertura e de aviso na praia: quebram a linha da luta sem apertar
    for x, y, e, k in ((-9.6, 37.4, 1.7, 0), (4.6, 30.2, 1.3, 2), (-3.6, 52.6, 1.5, 4)):
        prop("rock_moss_set_02", (x, y, Z(x, y) - .25), (0, 0, k * 1.3), e, partes=[PEDRAS[k]], tris=1800, tinta=.38, obj="fora")
        A.col(x, y, Z(x, y) - .3, Z(x, y) + .75 * e, 1.0 * e, .9 * e, k * 1.3)
        m.ocupa.append((x, y, 1.0 * e))
    candeia("praia", 8.2, 43.6, .2)
    candeia("pesca", 47.8, 20.6, 1.9)
    candeia("ilha", 32.0, 46.8, -1.2)
    m.bau("lago", 44.0, 17.4, .5)


def passo_de_pedra(l, topo, w=(.62, .95)):
    """Lajes postas à mão ao longo de l, com o topo na altura dada."""
    M, s = m.parte("vau"), 0.0
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(l[:, :2], axis=0), axis=1))])
    while s < d[-1]:
        x, y = np.interp(s, d, l[:, 0]) + r.normal(0, .10), np.interp(s, d, l[:, 1]) + r.normal(0, .10)
        a, c = r.uniform(*w), r.uniform(*w)
        an = r.uniform(0, 3.1)
        h = topo(x) + r.uniform(-.015, .02)
        pedra(M, (x, y, h - .16), (a, c, .34), eixo=np.array([[np.cos(an), np.sin(an), 0], [-np.sin(an), np.cos(an), 0], [0, 0, 1.0]]), n=5, bruto=.07, lascas=7, mat="laje", tinta=r.uniform(.28, .40))
        s += r.uniform(.78, .96)


def ilha():
    passo_de_pedra(VAU[VAU[:, 0] > 13], lambda x: float(np.interp(x, VAU[:, 0], VAU[:, 2])) + .02)
    passo_de_pedra(linha(np.column_stack([TRAVESSA, [0, 0, 0]])), lambda x: -1.14)
    M = m.parte("lago")
    # três pedras de pé em volta da candeia, com as marcas de quem contou os que a água levou
    for k, (x, y, h) in enumerate(((29.0, 47.6, 1.9), (33.9, 46.2, 1.6), (30.6, 42.2, 1.3))):
        g = Z(x, y)
        pedra(M, (x, y, g + h / 2 - .2), (.62, .34, h + .4), eixo=np.array([[np.cos(k * 2.0), np.sin(k * 2.0), 0], [-np.sin(k * 2.0), np.cos(k * 2.0), 0], [.04, .03, 1.0]]), n=7, bruto=.05, lascas=8, mat="rocha", tinta=.42)
        A.col(x, y, g - .2, g + h, .62, .40, k * 2.0)
        m.ocupa.append((x, y, .5))
    m.lugar("pedra_nomes", 29.0, 47.6, 1.1)


def casa_de_barcos():
    """Galpão aberto para a praia: esteios, telhado de tábua, um barco que nunca foi acabado e o azeite."""
    x, y, w, d, g = BARCOS
    M, R = m.parte("barcos"), Ref(x, y, BARCOS_ANG, BARCOS[4])
    a, b, alto = w / 2, d / 2, 2.35
    k = dict(mat="viga", passo=.5, chanfro=.022, bruto=.014, torto=.02)
    for u in (-a, 0, a):
        for v in (-b, b):
            if u == 0 and v < 0:
                continue
            peca(M, R(u, v, -.4), R(u, v, alto), .19, .19, tinta=r.uniform(.28, .36), **k)
            R.col(u, v, -.3, alto, .24, .24)
    for v in (-b, b):
        peca(M, R(-a - .3, v, alto + .08), R(a + .3, v, alto + .08), .18, .20, tinta=.32, **k)
    for u in (-a, a):
        peca(M, R(u, -b, alto + .06), R(u, b, alto + .06), .16, .17, tinta=.32, **k)
    tab = dict(mat="tabuas", chanfro=.006, bruto=.006, ny=1, passo=.4)
    for p0, p1, n, pula in ((np.array([-a, b]), np.array([a, b]), 32, (20, 21)), (np.array([-a, -b]), np.array([-a, b]), 27, (6,)), (np.array([a, -b]), np.array([a, b]), 27, (15, 16, 17))):
        e = (p1 - p0) / np.linalg.norm(p1 - p0)
        c = np.linalg.norm(p1 - p0) / n
        cima = R.v(-e[1], e[0])
        for i in range(n):
            if i in pula:
                continue
            q = p0 + e * c * (i + .5)
            peca(M, R(*q, -.05), R(*q, alto + r.uniform(-.10, .02)), c - .014, .032, cima=cima, tinta=r.uniform(.28, .42), quebra=(0, .10 if i % 5 == 0 else .02), **tab)
        q = (p0 + p1) / 2
        R.col(*q, -.3, alto, *( (w, .16) if abs(e[0]) > .5 else (.16, d)))
    C.telhado(M, R, a, b, alto + .15, 1.35, .42, "telha", .16, 31, .36)
    for lado in (-1, 1):
        for v in np.arange(-b + .1, b, .21):
            h = 1.35 * (1 - abs(v) / b) - .05
            if h > .12:
                peca(M, R(lado * a, v, alto + .05), R(lado * a, v, alto + .12 + h), .20, .03, cima=R.ea, tinta=r.uniform(.28, .40), **tab)
    # bancada, barco em cavaletes só com as cavernas, remos, barris e corda
    peca(M, R(-2.5, b - .5, .82), R(-.3, b - .5, .82), .62, .07, tinta=.38, **{**tab, "ny": 2})
    for u in (-2.35, -.45):
        for v in (b - .72, b - .28):
            peca(M, R(u, v, 0), R(u, v, .80), .09, .09, tinta=.33, **k)
    R.col(-1.4, b - .5, 0, .86, 2.2, .62)
    quilha = [R(1.5 + .05 * t, -1.6 + 3.2 * t, .52 + .32 * (2 * t - 1) ** 4) for t in np.linspace(0, 1, 9)]
    cano(M, quilha, .055, "viga", 7, .36, metros=.5, liso=2)
    for t in np.linspace(.10, .90, 9):
        meia = .56 * (1 - abs(2 * t - 1) ** 2.4)
        cano(M, [R(1.52 + meia * np.sin(q) * (1 if abs(q) > .01 else 0), -1.6 + 3.2 * t, .54 + .46 * (1 - np.cos(q)) ) for q in np.linspace(-1.45, 1.45, 9)], .026, "viga", 6, .36, metros=.4, liso=2)
    for t in (.22, .78):
        for u in (1.0, 2.05):
            peca(M, R(u, -1.6 + 3.2 * t, 0), R(1.52 + (u - 1.52) * .3, -1.6 + 3.2 * t, .50), .08, .08, tinta=.32, **k)
    R.col(1.52, 0, 0, .95, 1.15, 3.3)
    for u, s in ((-a + .22, .0), (-a + .24, .18)):
        p0, p1 = R(u + s * .4, -.6 + s, .04), R(u - .02, -.2 + s, 2.05)
        cano(M, [p0, p1], .022, "viga", 6, .40, metros=.5, liso=1)
        peca(M, p0, p0 + (p1 - p0) * .26, .15, .022, cima=R.ea, tinta=.40, **tab)
    C.barril(*R(-a + .55, 1.1)[:2], .82, z=g)
    C.barril(*R(-a + .60, .35)[:2], .74, z=g)
    prop("wooden_crate_01", R(.45, b - .55, 0), (0, 0, R.ang + .2), .7, tris=1800, tinta=.36, obj="fora")
    prop("wicker_basket_01", R(-1.9, b - .5, .86), (0, 0, .5), .75, tris=1600, tinta=.36, obj="fora")
    prop("brass_pot_01", R(-.75, b - .52, .86), (0, 0, .4), .75, tris=1500, tinta=.34, obj="fora")
    for q in range(3):
        an = np.linspace(0, 6.28, 17)
        cano(M, [R(-.2 + (.24 - .02 * q) * np.cos(t), -b + .8 + (.24 - .02 * q) * np.sin(t), .03 + .035 * q) for t in an], .02, "cordame", 6, .36, liso=1)
    m.lugar("azeite", *R(-.75, b - .52)[:2], z=g + .98)
    m.lugar("folha_candeias", *R(-1.4, b - .52)[:2], z=g + .90)
    m.lugar("barcos", *R(-.4, 0)[:2], z=g)


def cabana():
    guarda = J.prop
    J.prop = lambda nome, *a, **k: None if nome == "treasure_chest" else guarda(nome, *a, **k)
    J.cabana(m.parte("cabana"))
    J.dentro_da_cabana(m.parte("cabana_dentro"))
    J.prop = guarda
    m.bau("cabana", *J.BAU, np.pi / 2, z=ALTO_CABANA, escala=.82, tinta=.42, col=False)
    for v in J.VELAS:
        m.marca("velas_cabana", *v)
    m.lugar("cabana", *CABANA, z=ALTO_CABANA)
    m.lugar("porta", CABANA[0] - .45, CABANA[1] - J.CASA[1] / 2, z=ALTO_CABANA)
    m.lugar("manual", J.MESA[0] - .06, J.MESA[1], z=ALTO_CABANA + .96)
    M = m.parte("cabana")
    # horta morta e lenha do lado de fora: alguém viveu aqui muito tempo
    for k in range(7):
        J.lenha(M, (43.9, 88.2 + .17 * k, Z(43.9, 89) + .10), (44.5, 88.2 + .17 * k, Z(44.5, 89) + .10), .07, .2)


margem()
ilha()
casa_de_barcos()
cabana()
m.beira(["trilha", "pesca", "barcos"], pedras=110, calcada=120, raizes=8, troncos=6)
m.lugar("entrada", 0, -5.0)
m.lugar("mirante", 0, 20)
m.lugar("praia", 1.0, 40)
m.lugar("pesca", 45.6, 18.6)
m.lugar("ilha", *ILHA)
m.lugar("vau", 11.2, 53.1)
m.lugar("enseada", 6.4, 59.9)
m.lugar("outro_lado", 14.4, 66.8)
m.lugar("saida", 21.8, 107)
m.marca("lago", *LAGO, AGUA, 31.0, 26.0, BAIXA, SECA)
for de, para in (((30, 60, 13), (4, 42, 0)), ((60, 30, 13), (44, 19, 0)), ((44, 58, 12), (32, 46, 0)), ((30, 78, 11), (39.6, 87, 2.6)), ((-28, 66, 11), (-17, 56, 1)), ((8, 74, 11), (12, 63, 0))):
    m.marca("luares", *de, para[0] + m.dx, para[2], -para[1])
m.aberto += [(0, 17, 4), (6, 40, 9), (36, 82, 5), (46, 20, 5), (12, 55, 4)]
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": .95, "mato": .8, "capim": .8}, next((int(a) for a in sys.argv[1:] if a.isdigit()), 48))
