"""A mata entre o vale e o lago: a trilha que se divide duas vezes, a clareira da primeira noite e, à vista do fogo, o campo onde o Lio caça.

Coordenadas locais: chega-se pelo sul, em (0, -6); a clareira fica em (0, 128), o campo a oeste dela, em (-29, 134), e a saída em (-12, 160).
Em cada divisão há uma pilha de pedras do senhor, com uma laje comprida que aponta o caminho certo.
Uso: python mata.py [amostras]      grava lio/assets/environments/mata/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import base
import construcoes as C
import jornada as J                 # o campo, o acampamento e o capim alto servem aqui, noutro lugar
from base import cano, peca, pedra, prop, ruido, suave
from construcoes import Ref
from casa import lenha
from regiao import Mapa, diz

CAMPO, CLAREIRA, ACAMPAMENTO = np.array([-29.0, 134.0]), np.array([0.0, 128.0]), np.array([5.0, 130.5])
ABRIGO = (45.4, 122.6, 4.4, 3.6, .62)           # o abrigo do caçador: x, y, largura, fundo, altura do piso
CAMINHOS = {
    "trilha": [(0, -9, 0), (0, -2, 0), (1.6, 8, .1), (-1, 17, .2), (0, 26, .2), (1.5, 36, .2), (4, 46, .4), (9, 54, .8), (10, 63, 1.25), (15.5, 71, 1.5), (23.5, 78, 1.9), (27, 88, 2.2), (22, 98, 2.4), (13.5, 104.5, 2.3), (5, 111, 2.0),
               (0, 119, 1.9), (-1.5, 130, 1.9), (-4, 141, 2.0), (-9, 150, 2.4), (-12, 163, 3.0)],
    "alto": [(10, 63, 1.25), (4, 69.5, 1.9), (-4.5, 73, 3.0), (-12.5, 78.5, 4.5), (-17, 87, 5.8), (-18.5, 95, 6.4)],
    "baixo": [(27, 88, 2.2), (34.5, 92.5, 1.9), (41, 100, 1.3), (45, 109, .85), (44.6, 118, .65)],
    "campo": [(-1.5, 129, 1.9), (-9, 129.5, 1.9), (-16, 131.5, 1.7), (-23, 133.5, 1.5), (-29, 134, 1.5), (-36, 135, 1.5)],
}
AREAS = [(*CAMPO, *CAMPO, 14.0), (*CLAREIRA, *CLAREIRA, 13.4), (*ACAMPAMENTO, *ACAMPAMENTO, 3.6), (-18.5, 95, -19.5, 98, 4.6), (44.6, 116.4, 45.2, 118.4, 4.6), (45.4, 121.4, 45.4, 122.8, 1.0),
         (8, 60, 11.5, 65, 3.4), (25.5, 85, 28.5, 90, 3.6)]


def sem_mata(x, y):
    a = 1 - suave(14.6, 17.5, np.hypot(x - CAMPO[0], y - CAMPO[1]))
    b = 1 - suave(13.8, 16.5, np.hypot(x - CLAREIRA[0], y - CLAREIRA[1]))
    c = (1 - suave(7, 14, np.hypot(x + 23, y - 101))) * .9        # do alto se vê o vale
    return np.clip(np.maximum.reduce([a, b, c]), 0, 1)


m = Mapa("mata", 1600.0, 1311, CAMINHOS, larguras={"trilha": 1.8, "alto": 1.6, "baixo": 1.6, "campo": 1.4}, areas=AREAS,
         planos=[(ABRIGO[0], ABRIGO[1], ABRIGO[2] / 2 + .3, ABRIGO[3] / 2 + .3, 0, ABRIGO[4] - .06, 1.8)],
         baixadas=[(-34, 108, 18, 22, -4)], montes=[(-30, 40, 16, 40, 8), (34, 34, 18, 34, 9), (-2, 90, 14, 14, 6), (60, 100, 16, 34, 8), (24, 134, 14, 20, 7), (-34, 160, 20, 11, 7), (-53, 134, 9, 20, 6)],
         sem_mata=sem_mata, barro=[(1.0, 128, 5.0), (10, 63, 2.0), (27, 88, 2.0), (45, 118, 2.6)])
r, Z = m.r, m.Z
J.p2 = lambda x, y: np.array([x, y], float)
J.CAMPO, J.ACAMPAMENTO, J.FOGUEIRA = CAMPO, ACAMPAMENTO, ACAMPAMENTO + [-1.0, -.7]
J.Z, J.r, J.T = Z, r, m
J.PEDRAS.clear()


def marco_do_senhor(x, y, para):
    """Pilha de pedras chatas com uma laje comprida em cima, virada para o caminho certo."""
    M = m.parte("marcos")
    z, w = Z(x, y) - .06, .62
    for k in range(5):
        h, an = r.uniform(.15, .20), r.uniform(0, 3.1)
        e = np.array([[np.cos(an), np.sin(an), 0], [-np.sin(an), np.cos(an), 0], [0, 0, 1.0]])
        pedra(M, (x + r.uniform(-.03, .03), y + r.uniform(-.03, .03), z + h / 2), (w * 1.15, w, h * 1.1), eixo=e, n=6, redondo=.25, bruto=.09, lascas=6, mat="entulho", metros=.8, tinta=r.uniform(.40, .52))
        z += h
        w *= .87
    d = np.array(para, float) - [x, y]
    an = np.arctan2(d[1], d[0])
    e = np.array([[np.cos(an), np.sin(an), .06], [-np.sin(an), np.cos(an), 0], [0, 0, 1.0]])
    pedra(M, (x + .24 * np.cos(an), y + .24 * np.sin(an), z + .05), (.98, .30, .12), eixo=e, n=8, redondo=.30, bruto=.06, lascas=5, mat="laje", metros=.8, tinta=.58)
    A.col(x, y, Z(x, y) - .2, z + .1, .62, .62)
    m.ocupa.append((x, y, .9))
    m.lugares.setdefault("marco_1" if "marco_1" not in m.lugares else "marco_2", (x, y, Z(x, y) + .8))


def alto():
    """O alto da pedra: um banco, uma cova com nome e a vista do vale."""
    M = m.parte("alto")
    for x, y, e, g, q in ((-24.6, 94.0, .8, .6, "namaqualand_cliff_01"), (-21.0, 103.0, .7, 2.2, "namaqualand_cliff_02")):
        prop(q, (x, y, Z(x, y) - 1.6), (0, 0, g), e, tris=9000, tinta=.40, obj="fora")
    A.col(-24.4, 94.2, 3, 9, 4.0, 5.0, .6)
    A.col(-21.0, 103.2, 3, 9, 6.0, 4.0, .2)
    # a laje de sentar
    x, y = -20.8, 98.6
    pedra(M, (x, y, Z(x, y) + .20), (1.7, .62, .42), n=8, redondo=.2, bruto=.06, lascas=8, mat="laje", tinta=.42)
    A.col(x, y, Z(x, y) - .2, Z(x, y) + .42, 1.6, .6)
    m.ocupa.append((x, y, 1.1))
    m.lugar("vista", x, y, .4)
    m.bau("alto", -16.6, 98.0, -1.2)


def abrigo():
    """Quatro esteios, um telhado de casca e a parede do vento: onde o caçador do vale passava a noite."""
    x, y, w, d, g = ABRIGO
    M, R = m.parte("abrigo"), Ref(x, y, 0.0, g)
    a, b = w / 2, d / 2
    k = dict(mat="viga", passo=.5, chanfro=.022, bruto=.016, torto=.03)
    for u, h in ((-a, 2.05), (a, 2.05)):
        for v, e in ((-b, .35), (b, 0)):
            peca(M, R(u, v, -.4), R(u, v, h + e), .16, .16, tinta=r.uniform(.28, .36), **k)
            R.col(u, v, -.3, h + e, .22, .22)
    peca(M, R(-a - .3, -b, 2.42), R(a + .3, -b, 2.42), .14, .16, tinta=.32, **k)
    peca(M, R(-a - .3, b, 2.08), R(a + .3, b, 2.08), .14, .16, tinta=.32, **k)
    inc = np.arctan2(.34, d)
    C.agua_de_telhado(M, R(-a - .35, b + .35, 2.12), R.v(1, 0), R.v(0, -np.cos(inc), np.sin(inc)), w + .7, d + .8, "telha", lambda u, v: ruido(np.array([[u, v, .7]]), .9, 12, 2)[0] > -.42, .34, (.26, 1.1))
    n = 20
    for i in range(n):
        if i in (6, 13):
            continue
        q = np.array([-a + w * (i + .5) / n, b])
        peca(M, R(*q, -.05), R(*q, 2.0 + r.uniform(-.12, .04)), w / n - .014, .032, cima=R.v(0, 1), mat="tabuas", chanfro=.006, bruto=.006, ny=1, passo=.4, tinta=r.uniform(.28, .42), quebra=(0, .08 if i % 4 == 0 else .02))
    R.col(0, b, -.3, 2.0, w, .16)
    J.pano(M, R(-1.75, .2, .10), R.v(1, 0), R.v(0, 1), 1.9, 1.15, "pele", .44, .0, 61)
    prop("wooden_crate_01", R(1.35, .95, 0), (0, 0, .25), .72, tris=1800, tinta=.36, obj="fora")
    R.col(1.35, .95, 0, .6, .6, .6, .25)
    C.barril(*R(1.55, .15)[:2], .7, z=g)
    m.lugar("folha_cacador", *R(1.35, .95)[:2], z=g + .66)
    m.bau("abrigo", *R(-1.45, .55)[:2], np.pi, z=g)
    for t in range(3):                             # couro esticado para secar
        u = 3.0 + .9 * t
        peca(M, (x - u, y - 1.4, Z(x - u, y - 1.4) - .3), (x - u, y - 1.4, Z(x - u, y - 1.4) + 1.6), .07, .07, tinta=.34, **k)
    q = Z(x - 3.4, y - 1.4)
    peca(M, (x - 4.95, y - 1.4, q + 1.55), (x - 2.85, y - 1.4, q + 1.5), .06, .06, tinta=.34, **k)
    J.pano(M, (x - 4.6, y - 1.36, q + 1.5), np.array([1.0, 0, 0]), np.array([0, .05, -1.0]), 1.45, 1.05, "pele", .44, .04, 63)
    A.col(x - 3.9, y - 1.4, q - .2, q + 1.6, 2.2, .2)
    m.ocupa_caixa(x, y, w + .8, d + .8)
    m.ocupa.append((x - 3.9, y - 1.4, 1.4))


def clareira():
    J.acampamento(m.parte("acampamento"))
    m.ocupa.append((*ACAMPAMENTO, 3.4))
    f = J.FOGUEIRA
    m.lugar("acampamento", *ACAMPAMENTO)
    m.lugar("fogueira", *f)
    m.lugar("cama", *(ACAMPAMENTO + [2.0, 1.2]), .25)
    # a lenha que o senhor deixou seca, encostada na rocha: dá para a noite inteira
    M, x, y = m.parte("acampamento"), f[0] + 1.75, f[1] - 1.55
    for i in range(5):
        for j in range(7 - i % 2):
            u, z = -.45 + .15 * j + .075 * (i % 2), Z(x, y) + .07 + .125 * i
            lenha(M, (x + u, y - .24 + r.uniform(-.03, .03), z), (x + u, y + .24, z + r.uniform(-.01, .01)), r.uniform(.060, .076), .50 + r.uniform(-.06, .08))
    for u in (-.58, .60):
        peca(M, (x + u, y, Z(x, y) - .3), (x + u * 1.04, y, Z(x, y) + .86), .06, .06, chanfro=.015, bruto=.010, torto=.03, tinta=.40)
    A.col(x, y, Z(x, y) - .2, Z(x, y) + .66, 1.2, .5)
    m.ocupa.append((x, y, .9))
    m.lugar("monte_de_lenha", x, y, .5)
    for x, y, g, e in ((-9.8, 121.6, .5, 1.0), (-10.6, 133.4, 2.0, .9), (8.6, 119.0, -.6, .9)):
        prop("dead_tree_trunk_02", (x, y, Z(x, y) - .14), (0, .04, g), e, tris=4000, tinta=.38, obj="fora")
        A.col(x, y, Z(x, y) - .2, Z(x, y) + .45, 2.6 * e, .7, g)
        m.ocupa.append((x, y, 1.3))
    for x, y, e, g in ((-6.2, 137.4, 1.2, 1.0), (10.8, 124.6, 1.1, 3.0)):
        prop("boulder_01", (x, y, Z(x, y) - .22 * e), (.05, -.05, g), e, tris=3000, tinta=.40, obj="fora")
        A.col(x, y, Z(x, y) - .3, Z(x, y) + .72 * e, 1.05 * e, 1.5 * e, g)
        m.ocupa.append((x, y, 1.2 * e))


def campo():
    J.campo(m.parte("campo"))
    m.lugar("campo", *CAMPO)
    m.lugar("toca", *(CAMPO + [7.6, 2.8]))
    m.marca("campo", *CAMPO, None, 14.0)


def capim_alto(q):
    """Capim dourado até a cintura no campo inteiro, ralo na trilha (moldes 40 a 43)."""
    n = 42000
    a, d = q.uniform(0, 6.28, n), 15.6 * np.sqrt(q.random(n))
    x, y = CAMPO[0] + d * np.cos(a), CAMPO[1] + d * np.sin(a)
    t, P = m.mistura(x, y), np.column_stack([x, y, x * 0])
    alto_ = .5 + .5 * ruido(P, 2.6, 94, 3)
    ok = (m.fora(x, y) < 2.0) & ((t < .3) | (q.random(n) < .04)) & (alto_ > q.uniform(-.1, .75, n)) & m.livres(x, y, 0)
    for u, v, e in J.PEDRAS:
        ok &= np.hypot(x - u, y - v) > .62 * e
    k = np.flatnonzero(ok)[:14500]
    w = len(k)
    return np.column_stack([x[k], y[k], m.terreno(x[k], y[k]) - .03, (.55 + .55 * np.clip(alto_[k], 0, 1)) * q.uniform(.75, 1.2, w), q.uniform(0, 6.28, w), 40 + q.integers(0, 4, w), q.uniform(.38, .56, w)])


def plantas(q, capim=1.0):
    l = Mapa.plantas(m, q, capim)
    dentro = np.hypot(l[:, 0] - CAMPO[0], l[:, 1] - CAMPO[1]) < 13.4
    return np.concatenate([l[~(dentro & (l[:, 5] < 16))], capim_alto(q)])


def moldes():
    l = [J.tufo(k, "capim") for k in range(4)]
    for k, o in enumerate(l):
        o.name = "planta_%d" % (40 + k)
    return l


m.plantas, m.moldes = plantas, moldes
campo()
marco_do_senhor(12.6, 60.6, (17.5, 73.0))
marco_do_senhor(29.4, 85.4, (22, 98))
alto()
abrigo()
clareira()
m.beira(["trilha", "alto", "baixo"], pedras=150, calcada=60, raizes=12, troncos=12)
m.lugar("entrada", 0, -5.0)
m.lugar("divisa_1", 10, 62.4)
m.lugar("divisa_2", 26.8, 87.2)
m.lugar("alto", -18.6, 96)
m.lugar("baixo", 44.8, 117)
m.lugar("clareira", *CLAREIRA)
m.lugar("saida", -11.6, 158)
for de, para in (((-8, 48, 11), (1, 32, 0)), ((-20, 146, 12), (-29, 133, 1.5)), ((14, 138, 11), (-2, 126, 1.9)), ((-14, 118, 12), (3, 130, 1.9)), ((2, 70, 11), (11, 62, 1)), ((34, 98, 12), (27, 87, 2.2)), ((-26, 88, 14), (-18, 96, 6)), ((54, 112, 11), (45, 119, .7))):
    m.marca("luares", *de, para[0] + m.dx, para[2], -para[1])
m.aberto += [(0, 17, 3), (*CLAREIRA, 8), (-19, 97, 5), (45, 118, 5)]
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": 1.0, "mato": .92, "capim": .9}, next((int(a) for a in sys.argv[1:] if a.isdigit()), 48))
