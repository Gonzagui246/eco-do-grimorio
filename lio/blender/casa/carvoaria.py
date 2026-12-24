"""A carvoaria do Carvalhal: entre o lago e a montanha, onde se fazia o carvão da forja.

Coordenadas locais: chega-se pelo sul, em (0, -6); a praça das medas fica em (0, 50), com a meda grande ao norte dela, em (3, 61.5).
A oeste, em (-45, 58), a meda da choça; a leste, em (47, 31), a meda do valado, e no caminho dela a fumaça deita no chão.
A garganta em (0, 80) é a única saída, e a fumaça das três medas a enche (scripts/historia/carvoaria.gd).
Uso: python carvoaria.py [amostras]      grava lio/assets/environments/carvoaria/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import construcoes as C
import jornada as J                 # o pano e a pele servem aqui também
from base import cano, peca, pedra, prop, ruido, suave, torno
from regiao import Mapa, diz

PRACA, OESTE, LESTE = np.array([0.0, 49.0]), np.array([-45.0, 58.0]), np.array([47.0, 31.0])
# as medas: x, y, raio, altura, respiros (ângulos em graus a partir do leste, para o norte)
MEDAS = {"grande": (3.0, 61.0, 3.0, 2.9, (30, 90, 150, 210, 270, 330)), "oeste": (-46.5, 60.0, 2.2, 2.1, (45, 135, 225, 315)), "leste": (49.0, 32.5, 2.2, 2.1, (45, 135, 225, 315))}
CHOCA = np.array([-55.5, 53.5])
ALTO = np.array([-31.0, 111.0])
CAMINHOS = {
    "trilha": [(0, -9, 0), (0, -2, 0), (-1.6, 8, .1), (2.2, 17, .3), (1, 26, .3), (0, 36, .3), (-1.5, 46, .3), (-5, 54, .3), (-5.5, 62, .4), (-2, 70, .6), (0, 78, .9), (-1, 87, 1.4), (-6, 96, 2.0), (-13, 104, 2.8),
               (-15, 114, 3.8), (-10, 124, 4.8), (-3, 132, 5.8), (-1, 144, 6.8)],
    "oeste": [(-1.5, 46, .3), (-12, 49, .2), (-21, 46.5, -.1), (-31, 49.5, -.2), (-39, 55, 0), (-45, 57, 0)],
    "leste": [(-1.5, 46, .3), (10, 45.5, .1), (18, 41, -.5), (26, 38.5, -1.1), (34, 35, -.9), (41, 32, -.4), (46, 31, -.3)],
    "alto": [(-13, 104, 2.8), (-20, 106.5, 3.4), (-26, 110, 4.1), (-31, 111, 4.5)],
}
AREAS = [(-1, 47, 1, 51, 13.0), (*OESTE, *OESTE, 11.4), (*LESTE, *LESTE, 11.4), (*CHOCA, *(OESTE + [-6, -2]), 2.4), (*ALTO, *ALTO, 4.4), (-4.5, 62, 2, 66, 2.6), (3, 61, 3, 61, 6.3)]
VALAS = [(14, 43.5), (31, 36.5)]                      # onde a fumaça deita, no caminho do leste


def sem_mata(x, y):
    a = 1 - suave(14.2, 17.5, np.hypot(x, np.maximum(np.abs(y - 49) - 2, 0)))
    b = 1 - suave(12, 14.5, np.hypot(x - OESTE[0], y - OESTE[1]))
    c = 1 - suave(12, 14.5, np.hypot(x - LESTE[0], y - LESTE[1]))
    d = 1 - suave(4, 6.5, np.hypot(x - 1, y - 62))
    vista = (1 - suave(9, 18, np.hypot(x + 42, y - 113))) * .95           # do alto se vê a claridade da aldeia
    rala = .35 * (1 - suave(20, 60, np.hypot(x, y - 50)))                 # os carvoeiros levaram as árvores
    return np.clip(np.maximum.reduce([a, b, c, d, vista, rala]), 0, 1)


m = Mapa("carvoaria", 2800.0, 523, CAMINHOS, larguras={"trilha": 1.9, "oeste": 1.8, "leste": 1.8, "alto": 1.5}, areas=AREAS,
         planos=[(x, y, R * .8, R * .8, 0, {"grande": .36, "oeste": .02, "leste": -.28}[n], 1.8) for n, (x, y, R, _, _) in MEDAS.items()] + [(*CHOCA, 1.6, 1.6, 0, .08, 1.8)],
         baixadas=[(-54, 114, 20, 24, -5)], montes=[(16, 82, 14, 18, 11), (-17, 80, 13, 14, 11), (24, 12, 16, 26, 7), (-26, 22, 18, 24, 8), (60, 56, 20, 20, 9), (-50, 84, 26, 13, 8), (14, 116, 16, 26, 9), (70, 24, 14, 24, 8), (-72, 54, 12, 24, 8)],
         sem_mata=sem_mata, barro=[(0, 49, 12.0), (3, 61, 5.0), (*OESTE, 9.0), (*LESTE, 9.0), (*CHOCA, 3.0)])
r, Z = m.r, m.Z
J.Z, J.r = Z, r


def meda(nome):
    """Um monte de lenha coberto de terra, que queima por dentro. Os respiros são bocas de pedra em volta do pé."""
    x, y, R, H, bocas = MEDAS[nome]
    M, g = m.parte("medas"), Z(x, y)
    torno(M, (x, y, g - .12), [(R + .25, 0), (R + .02, .22), (R * .93, H * .35), (R * .74, H * .64), (R * .46, H * .87), (R * .20, H * .98), (.24, H * 1.03), (.10, H * .96), (0, H * .90)], "fuligem", 44, .07, .52, metros=1.5)
    n = int(2 * np.pi * R / .52)
    for k in range(n):                                # a coroa de pedras que segura a terra
        a = 2 * np.pi * k / n
        if min(abs((np.degrees(a) - b + 180) % 360 - 180) for b in bocas) < np.degrees(.50 / R):
            continue
        q = R + .22 + r.uniform(-.05, .05)
        e = np.array([[-np.sin(a), np.cos(a), 0], [np.cos(a), np.sin(a), 0], [0, 0, 1.0]])
        pedra(M, (x + q * np.cos(a), y + q * np.sin(a), g + .10), (r.uniform(.40, .56), .34, r.uniform(.28, .40)), eixo=e, n=6, redondo=.35, bruto=.10, lascas=5, mat="entulho", tinta=r.uniform(.30, .42))
    for b in bocas:                                   # a boca: duas ombreiras e uma verga
        a = np.radians(b)
        d, t = np.array([np.cos(a), np.sin(a)]), np.array([-np.sin(a), np.cos(a)])
        e = np.array([[*t, 0], [*d, 0], [0, 0, 1.0]])
        for f in (-1, 1):
            pedra(M, (*(np.array([x, y]) + d * (R + .22) + t * f * .36), g + .22), (.24, .50, .56), eixo=e, n=6, redondo=.22, bruto=.07, lascas=6, mat="entulho", tinta=.36)
        pedra(M, (*(np.array([x, y]) + d * (R + .18)), g + .58), (1.02, .50, .22), eixo=e, n=7, redondo=.24, bruto=.07, lascas=6, mat="laje", tinta=.44)
    for k in range(int(9 * R)):                        # toras que a terra não cobriu
        a, h = r.uniform(0, 6.28), r.uniform(.45, .80)
        q = np.interp(h, [.35, .64, .87], [R * .93, R * .74, R * .46])
        p, t = np.array([x + q * np.cos(a), y + q * np.sin(a), g + H * h - .16]), np.array([np.cos(a) * .55, np.sin(a) * .55, -.85])
        C.tora(M, p - t * .34, p + t * .40, r.uniform(.05, .085), .22, 7)
    for k in range(3):
        A.col(x, y, g - .4, g + H * .8, 1.414 * (R + .12), 1.414 * (R + .12), k * np.pi / 6)
    m.ocupa.append((x, y, R + 1.1))
    m.lugar("meda_" + nome, x, y, z=g)
    # o mastro com a tira de pano: diz de onde o vento vem
    u, v = {"grande": (-4.6, 2.6), "oeste": (4.3, 3.0), "leste": (-4.2, 3.2)}[nome]
    u, v = x + u, y + v
    q = Z(u, v)
    C.tora(M, (u, v, q - .4), (u + .05, v, q + 3.5), .060, .34, 8)
    A.col(u, v, q - .3, q + 3.0, .22, .22)
    m.ocupa.append((u, v, .5))
    m.lugar("fita_" + nome, u + .05, v, z=q + 3.36)


def pilha(x, y, ang, comp=2.6, alto=5):
    """Lenha empilhada entre dois esteios."""
    M, g = m.parte("lenha"), Z(x, y)
    d, t = np.array([np.cos(ang), np.sin(ang)]), np.array([-np.sin(ang), np.cos(ang)])
    for f in (-1, 1):
        q = np.array([x, y]) + d * f * (comp / 2 + .10)
        C.tora(M, (*q, g - .3), (*q, g + alto * .21 + .25), .06, .32, 7)
    for h in range(alto):
        for k in range(int(comp / .22) - (h % 2)):
            if h == alto - 1 and r.random() < .35:
                continue
            q = np.array([x, y]) + d * (-comp / 2 + .13 + .22 * k + .11 * (h % 2)) + t * r.normal(0, .04)
            C.tora(M, (*(q - t * .55), g + .10 + .195 * h), (*(q + t * .55), g + .10 + .195 * h), r.uniform(.085, .108), r.uniform(.30, .44), 7)
    A.col(x, y, g - .2, g + alto * .2, comp + .3, 1.15, ang)
    m.ocupa_caixa(x, y, comp + .4, 1.3, ang)


def carvao(x, y, raio):
    """Monte de carvão já pronto."""
    M, g = m.parte("lenha"), Z(x, y)
    for k in range(int(46 * raio)):
        a, q = r.uniform(0, 6.28), raio * np.sqrt(r.random())
        w = r.uniform(.10, .24)
        e = np.linalg.qr(r.normal(size=(3, 3)))[0]
        pedra(M, (x + q * np.cos(a), y + q * np.sin(a), g + (raio - q) * .52 * r.uniform(.75, 1.0) + .04), (w * 1.6, w, w * .9), eixo=e, n=4, redondo=.15, bruto=.10, lascas=3, mat="fuligem", tinta=r.uniform(.12, .22))
    A.col(x, y, g - .2, g + raio * .45, raio * 1.3, raio * 1.3)
    m.ocupa.append((x, y, raio + .2))


def choca():
    """A casa do carvoeiro: varas em cone cobertas de casca, com a boca virada para a meda, para vigiar o fogo deitado."""
    M = m.parte("choca")
    (x, y), g = CHOCA, Z(*CHOCA)
    boca, R, H, n = np.arctan2(OESTE[1] - y, OESTE[0] - x), 2.35, 3.5, 40
    for k in range(n):
        a = boca + 2 * np.pi * (k + .5) / n
        if abs((a - boca + np.pi) % (2 * np.pi) - np.pi) < .42:
            continue
        d = np.array([np.cos(a), np.sin(a)])
        t = np.array([-d[1], d[0]])
        C.tora(M, (*([x, y] + d * R), g - .15), (*([x, y] - d * .22), g + H + r.uniform(0, .5)), .062, r.uniform(.26, .36), 7)
        for h in range(7):                             # casca em escamas por fora
            q = R * (1 - (h + .5) / 8.2) + .08
            p = np.array([*([x, y] + d * q), g + H * (h + .5) / 8.2])
            e = np.array([[*t, 0], [*(-d * .56), .83], [*(d * .83), .56]])
            pedra(M, p, (2 * np.pi * q / n * 1.5 + .03, H / 7.2, .035), eixo=e, n=4, redondo=.1, bruto=.05, lascas=2, mat="casca", metros=.7, tinta=r.uniform(.24, .38))
    for f in (-1, 1):                                  # a boca
        a = boca + f * .44
        d = np.array([np.cos(a), np.sin(a)])
        C.tora(M, (*([x, y] + d * R), g - .2), (*([x, y] + d * R * .42), g + 2.05), .085, .30, 8)
    for k in range(12):
        a = boca + .62 + k * (2 * np.pi - 1.24) / 11
        A.col(x + R * .86 * np.cos(a), y + R * .86 * np.sin(a), g - .2, g + 2.2, .16, 1.15, a)
    f = np.array([np.cos(boca), np.sin(boca)])
    s = np.array([-f[1], f[0]])
    q = CHOCA - f * .55 + s * .95
    J.pano(M, (*(CHOCA - f * 1.35 - s * 1.25), g + .10), np.array([*f, 0]), np.array([*s, 0]), 1.75, .85, "pele", .44, .0, 61)
    prop("wooden_crate_01", (*q, g), (0, 0, boca + .2), .62, tris=1800, tinta=.36, obj="fora")
    A.col(*q, g, g + .5, .55, .55, boca)
    m.lugar("folha_respiros", *q, z=g + .58)
    m.lugar("choca", x, y, z=g)
    q = CHOCA - f * 1.25 + s * .1
    m.bau("choca", *q, boca + np.pi / 2, z=g)
    m.ocupa.append((x, y, R + .4))
    q = CHOCA + f * 3.0 - s * 1.7
    prop("rusted_spade_01", (*q, Z(*q) + .05), (.0, .0, 1.2), 1.0, tris=1800, tinta=.4, obj="fora")


def penhascos():
    for nome, x, y, z, px, py, e, tris in (("namaqualand_cliff_01", 8.4, 77.5, -1.0, 0, 77, 1.1, 11000), ("rock_face_01", -8.0, 76.0, -.9, 0, 77, 1.5, 7000), ("namaqualand_cliff_02", 9.6, 88.5, -.6, 0, 88, 1.1, 14000), ("rock_face_02", -9.2, 86.5, -.6, -1, 86, 1.6, 6000),
                                           ("mountainside", 16.5, 72.0, -1.2, 5, 66, 1.3, 14000), ("rock_face_01", -36.6, 117.0, 1.2, -31, 111, 1.1, 7000), ("mountainside", 3.5, 112.0, 1.6, -12, 114, 1.4, 14000)):
        prop(nome, (x, y, z), (0, 0, np.arctan2(py - y, px - x) + np.pi / 2), e, tris=tris, tinta=r.uniform(.36, .42), obj="fora")


def alto():
    M = m.parte("alto")
    x, y = -33.6, 110.2
    pedra(M, (x, y, Z(x, y) + .20), (.62, 1.7, .42), n=8, redondo=.2, bruto=.06, lascas=8, mat="laje", tinta=.42)
    A.col(x, y, Z(x, y) - .2, Z(x, y) + .42, .6, 1.6)
    m.ocupa.append((x, y, 1.1))
    m.lugar("folha_conta", x, y, .46)
    m.lugar("alto", *ALTO)
    m.bau("alto", -30.4, 114.0, .1)


for n in MEDAS:
    meda(n)
choca()
penhascos()
alto()
for l in ((-12.6, 41.6, 1.0), (12.4, 55.2, 1.9, 3.0), (11.6, 39.6, -.7), (-52.6, 66.2, .8, 2.2), (-36.6, 64.6, 2.2), (55.6, 25.4, .9, 3.0), (43.2, 21.6, .2, 2.2)):
    pilha(*l)
for l in ((9.6, 60.0, 1.0), (-10.8, 57.6, .8), (-40.8, 50.2, .8), (55.6, 37.2, .9)):
    carvao(*l)
for x, y, q, e in ((8.2, 57.4, "wicker_basket_01", 1.25), (-9.2, 58.9, "wicker_basket_01", 1.1), (-42.0, 51.5, "wicker_basket_01", 1.2), (54.2, 38.2, "wicker_basket_01", 1.1), (10.6, 56.8, "tree_stump_01", .9), (-50.6, 48.6, "tree_stump_01", .8), (38.4, 24.2, "tree_stump_01", .9), (5.6, 36.2, "tree_stump_01", .8)):
    prop(q, (x, y, Z(x, y) - .03), (0, 0, r.uniform(0, 6)), e, tris=2200, tinta=.36, obj="fora")
    m.ocupa.append((x, y, .5))
m.beira(["trilha", "oeste", "leste", "alto"], pedras=140, calcada=50, raizes=8, troncos=12)
m.lugar("entrada", 0, -5.0)
m.lugar("praca", *PRACA)
m.lugar("oeste", *OESTE)
m.lugar("leste", *LESTE)
m.lugar("garganta", 0, 77)
m.lugar("vala_a", *VALAS[0])
m.lugar("vala_b", *VALAS[1])
m.lugar("saida", -1.3, 141)
for de, para in (((12, 34, 16), (-1, 47, .3)), ((-14, 66, 16), (2, 55, .3)), ((-32, 70, 14), (-44, 56, 0)), ((60, 44, 14), (48, 31, -.3)), ((22, 54, 11), (22, 40, -.8)), ((-22, 58, 12), (-22, 47, 0)), ((5, 92, 15), (-1, 82, 1)),
                 ((-26, 122, 15), (-14, 110, 3.4)), ((-42, 118, 14), (-31, 111, 4.5)), ((10, 138, 16), (-4, 131, 5.6)), ((8, 14, 12), (1, 22, .3))):
    m.marca("luares", *de, para[0] + m.dx, para[2], -para[1])
m.aberto += [(*PRACA, 11), (*OESTE, 9), (*LESTE, 9), (*ALTO, 5), (3, 66, 3)]
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": .95, "mato": .85, "capim": .7}, next((int(v) for v in sys.argv[1:] if v.isdigit()), 48))
