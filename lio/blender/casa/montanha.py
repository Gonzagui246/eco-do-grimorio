"""A montanha do templo: a subida pela beira, dois patamares, e o pátio largo onde o Lio solta o primeiro fogo.

Coordenadas locais: chega-se pelo sul, em (0, 38); o pátio fica em (0, 150) e o templo em (0, 172.6), os mesmos números de jornada.py,
de onde vem o templo inteiro. A leste a montanha sobe; a oeste ela cai, e de lá se vê o vale.
Uso: python montanha.py [amostras]      grava lio/assets/environments/montanha/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import base
import construcoes as C
import jornada as J                 # o templo dos magos de luz e as pilhas de pedra servem aqui, noutro lugar
from base import cano, pedra, prop, ruido, suave
from regiao import Mapa, diz

PATIO, TEMPLO = np.array([0.0, 156.6]), np.array([0.0, 172.6])
MEIO = (0.0, 150.9, 14.5, 12.3)                 # o pátio inteiro: centro e meias medidas
ALTO_PATIO, ALTO_TEMPLO = J.ALTO_PATIO, J.ALTO_TEMPLO
PATAMAR_1, PATAMAR_2, MIRANTE, ERMIDA = np.array([-19.5, 76.0]), np.array([14.6, 110.0]), np.array([-41.5, 91.0]), np.array([36.0, 122.0])
CAMINHOS = {
    "trilha": [(0, 34, -4.3), (0, 42, -4.2), (2, 50, -3.8), (-2, 58, -3.1), (-9, 63.5, -2.3), (-16, 69, -1.3), (-20, 77, -.4), (-17, 85, 1.0), (-8, 90, 2.4), (2, 94, 3.7), (10, 100, 5.0), (14.5, 108, 5.8), (14, 116, 6.6),
               (8, 123, 7.6), (2, 128, 8.4), (0, 134, 9.0), (0, 140, 9.2), (0, 160, 9.2)],
    "mirante": [(-20, 77, -.4), (-27, 80, .3), (-34, 85, 1.3), (-41, 91, 2.1)],
    "ermida": [(14.5, 108, 5.8), (22, 109, 5.9), (29, 113.5, 6.4), (35, 120.5, 7.0)],
}
AREAS = [(*(PATAMAR_1 - [1.5, 0]), *(PATAMAR_1 + [1.5, 0]), 7.6), (*(PATAMAR_2 - [0, 1.5]), *(PATAMAR_2 + [0, 1.5]), 8.0), (*MIRANTE, *MIRANTE, 4.4), (*ERMIDA, *ERMIDA, 5.0),
         (-9.4, 143.4, 9.4, 143.4, 4.4), (-9.4, 150.5, 9.4, 150.5, 4.4), (-9.4, 157.6, 9.4, 157.6, 4.4), (-3.8, 162, 3.8, 162, 3.2), (-5, 166.6, 5, 166.6, 1.7),
         (-4.6, 172.4, 4.6, 172.4, 3.1), (-5.35, 167, -5.35, 171, .62), (5.85, 167, 5.85, 171, .62),
         # em volta do templo, por onde se procuram os pedaços das pinturas: oeste, fundo, leste e atrás do muro solto
         (-7.5, 161.5, -8.8, 165, 1.2), (-8.8, 165, -8.8, 178.5, 0.85), (-8, 179, 8, 179, 1.9), (9.8, 178, 9.8, 172, 0.9), (12, 160.5, 12.4, 163.6, 1.0)]
_T = np.array(CAMINHOS["trilha"], float)


def relevo(x, y, z, f, t):
    """A leste a encosta sobe, a oeste ela despenca; o pátio, a escada e o templo são planos."""
    P = np.column_stack([x, y, x * 0])
    n = ruido(P, 4, 303, 3)
    lado = suave(-3, 4, x - np.interp(y, _T[:, 1], _T[:, 0]) + ruido(P, 6, 306, 2) * 1.5)
    atras = suave(172, 186, y)
    lado = np.maximum(lado, atras)
    z = z + lado * (suave(1.0, 7, f) * (4.2 + n * 2.4) + suave(7, 34, f) * (13 + ruido(P, 12, 304, 2) * 4)) - (1 - lado) * (suave(1.6, 8, f) * (3.4 + n * 1.6) + suave(8, 30, f) * 13)
    z += suave(181, 200, y) * 11
    sobe = np.interp(y, J.ESCADA, (ALTO_PATIO, ALTO_TEMPLO))
    d = np.minimum(J.retangulo(x, y, MEIO[:2], *MEIO[2:]), J.retangulo(x, y, TEMPLO - [0, 1.0], J.NAVE[0] / 2 + .5, J.NAVE[1] / 2 + 5.6))
    return z + (sobe - .035 - z) * (1 - suave(.05, 1.7, d))


def sem_mata(x, y):
    a = 1 - suave(1.0, 4.0, J.retangulo(x, y, MEIO[:2], *MEIO[2:]))
    b = 1 - suave(8.5, 11, np.hypot(x - PATAMAR_1[0], y - PATAMAR_1[1]))
    c = 1 - suave(9, 11.5, np.hypot(x - PATAMAR_2[0], y - PATAMAR_2[1]))
    vista = (1 - suave(8, 18, np.hypot(x + 50, y - 90))) * .95        # do mirante e da beira do pátio se vê o vale
    vista = np.maximum(vista, (1 - suave(6, 14, np.hypot(x + 24, (y - 150) * .6))) * .92)
    rala = .45 * suave(60, 125, y)                                     # na subida o bosque rareia
    return np.clip(np.maximum.reduce([a, b, c, vista, rala]), 0, 1)


m = Mapa("montanha", 2000.0, 311, CAMINHOS, larguras={"trilha": 1.8, "mirante": 1.5, "ermida": 1.5}, areas=AREAS,
         planos=[(*MEIO[:2], MEIO[2], MEIO[3], 0, ALTO_PATIO - .035), (TEMPLO[0], TEMPLO[1] - 1, J.NAVE[0] / 2 + .5, J.NAVE[1] / 2 + 5.6, 0, ALTO_TEMPLO - .035)],
         sem_mata=sem_mata, barro=[(*PATAMAR_1, 5.0), (*PATAMAR_2, 5.4), (0, 151, 12.0)], relevo=relevo, sobe=.8)
r, Z = m.r, m.Z
m.ocupa_caixa(*TEMPLO, J.NAVE[0] + 2, J.NAVE[1] + 4)
J.p2 = lambda x, y: np.array([x, y], float)
J.DX, J.PATIO, J.TEMPLO, J.Z, J.r, J.T = 0.0, PATIO, TEMPLO, Z, r, m
J.MARCOS.clear()
bloco = J.bloco


def rocha(nome, x, y, z, px, py, e, tris=11000):
    """Paredão escaneado em (x, y), de frente para (px, py)."""
    prop(nome, (x, y, z), (0, 0, np.arctan2(py - y, px - x) + np.pi / 2), e, tris=tris, tinta=r.uniform(.38, .44), obj="fora")


def penhascos():
    for l in (("mountainside", 14.0, 60, -4.6, 1, 58, 1.45, 14000), ("rock_face_02", 9.5, 47.5, -4.8, 1, 47, 1.6, 6000), ("namaqualand_cliff_01", -10.5, 52.5, -5.2, -1, 54, 1.0, 11000),
              ("namaqualand_cliff_02", -4.5, 78.5, -1.6, -13, 76, 1.1, 14000), ("rock_face_01", -4.8, 84.0, .2, -11, 82, 1.35, 7000), ("mountainside", 12.5, 86.0, .4, 2, 92, 1.4, 14000), ("rock_face_02", 21.5, 95.5, 2.8, 11, 98, 1.7, 6000),
              ("namaqualand_cliff_01", 27.0, 102.0, 3.6, 19, 106, 1.05, 11000), ("rock_face_01", 25.6, 118.5, 5.0, 17, 113, 1.45, 7000), ("mountainside", 44.5, 123.5, 4.6, 36, 121, 1.3, 14000), ("namaqualand_cliff_02", 36.5, 131.5, 5.2, 35, 122, 1.0, 14000),
              ("namaqualand_cliff_01", -26.8, 72.0, -4.6, -20, 75, .9, 11000), ("rock_face_01", -46.8, 96.4, -.8, -41, 91, 1.25, 7000), ("mountainside", 15.5, 130.5, 5.4, 5, 128, 1.4, 14000), ("rock_face_02", -6.8, 129.6, 5.8, 1, 129, 1.5, 6000),
              ("mountainside", 24.5, 145.0, 6.2, 12, 147, 1.6, 14000), ("namaqualand_cliff_02", 25.0, 161.0, 6.6, 13, 158, 1.25, 14000), ("mountainside", 23.5, 177.0, 7.2, 8, 170, 1.5, 14000),
              ("mountainside", -14.5, 184.5, 8.0, -2, 160, 1.9, 16000), ("mountainside", 6.0, 189.0, 8.0, 0, 160, 2.2, 16000), ("namaqualand_cliff_01", -21.5, 171, 6.6, -8, 166, 1.25, 11000), ("rock_face_01", -20.4, 139.0, 6.4, -13, 143, 1.4, 7000)):
        rocha(*l)


def patio(M):
    """O pátio dos magos: lajes, muretas partidas, colunas sem teto e quatro piras de ferro."""
    (x, y, a, b), z = MEIO, ALTO_PATIO
    J.lajeado(M, x - a + .2, x + a - .2, y - b + .2, J.ESCADA[0], z, falta=.045)
    J.degraus(M, -4.2, 4.2, y - b - .9, y - b + .2, z - .34, z, 2)
    s, n = y - b + .15, y + b - .6
    for f, faltas in ((-1, ((.0, .16), (.42, .60))), (1, ((.30, .44),))):           # a beira do sul, dos dois lados da entrada
        J.balaustrada(M, (f * 4.6, s), (f * 9.4, s), z, None, faltas[:1])
        J.balaustrada(M, (f * 9.4, s), (f * (a - .15), s), z, None, faltas[1:])
    J.balaustrada(M, (a - .15, s), (a - .15, s + 7.2), z, None, ((.55, .80),))
    J.balaustrada(M, (a - .15, s + 14.0), (a - .15, n), z, None, ((.10, .30),))
    J.balaustrada(M, (-a + .15, s), (-a + .15, s + 6.4), z, None, ((.70, 1.0),))     # a oeste a mureta caiu: é por ali que se vê o vale
    J.balaustrada(M, (-a + .15, s + 15.2), (-a + .15, n), z, None, ((.0, .22),))
    for x_, y_, alto, inteira in ((-12.4, 147.6, 3.4, 1), (-12.4, 153.6, 1.3, 0), (12.4, 147.6, 1.9, 0), (12.4, 153.6, 3.6, 1), (-9.4, 162.0, 2.6, 0), (10.4, 162.2, 3.5, 1)):
        J.coluna(M, x_, y_, z, alto, .30, bool(inteira))
        m.ocupa.append((x_, y_, .7))
    for x_, y_, an, l in ((11.4, 150.3, .5, 1.1), (12.8, 151.4, 1.9, .7), (-12.8, 151.0, 2.6, 1.2)):      # tambores caídos
        v, q = np.array([np.cos(an), np.sin(an)]) * l / 2, np.array([x_, y_])
        cano(M, [(*(q - v), z + .27), (*q, z + .28), (*(q + v), z + .27)], [.30, .305, .30], "entulho", 18, .46, metros=1.0, liso=3)
        A.col(*q, z - .1, z + .55, l, .55, an)
    for k, (x_, y_) in enumerate(((-9.6, 143.2), (9.6, 143.2), (9.6, 158.2), (-9.6, 158.2))):
        q = C.braseiro(m.parte("braseiros"), x_, y_, .95)
        m.marca("braseiros", x_, y_, q, "pira_%d" % (k + 1), 0.0)
        m.ocupa.append((x_, y_, .7))


def patamares():
    """Dois descansos da subida: chão largo, com o que os magos deixaram."""
    M = m.parte("marcos")
    for x, y, alto, inteira in ((-24.6, 80.4, 2.4, 0), (-14.4, 81.2, 3.3, 1), (-22.6, 69.8, 1.0, 0), (19.8, 104.6, 3.3, 1), (9.0, 114.8, 1.6, 0), (20.2, 115.0, 2.8, 0)):
        J.coluna(M, x, y, Z(x, y) - .06, alto, .28, bool(inteira))
        m.ocupa.append((x, y, .8))
    for x, y, e, g in ((-25.4, 74.6, 1.1, .4), (-13.0, 72.6, .9, 2.0), (21.6, 110.4, 1.2, 1.1), (8.0, 106.2, .9, 2.8)):
        prop("boulder_01", (x, y, Z(x, y) - .22 * e), (.05, -.05, g), e, tris=3000, tinta=.40, obj="fora")
        A.col(x, y, Z(x, y) - .3, Z(x, y) + .72 * e, 1.05 * e, 1.5 * e, g)
        m.ocupa.append((x, y, 1.2 * e))
    for y, d in ((47, 1.9), (61, -1.9), (88, -1.8), (98, 1.9), (121, -1.8), (131, 1.8)):
        i = m.ponto("trilha", None, y)
        x_, y_ = m.lado(i, d)
        J.marco(M, x_, y_)
        m.ocupa.append((x_, y_, .7))
    for q in J.MARCOS:
        m.marca("runas", *q)


def mirante():
    """A beira de onde se vê o lago: um banco e o baú de quem subiu e não voltou."""
    M = m.parte("mirante")
    x, y = -44.2, 89.4
    pedra(M, (x, y, Z(x, y) + .20), (.62, 1.7, .42), n=8, redondo=.2, bruto=.06, lascas=8, mat="laje", tinta=.42)
    A.col(x, y, Z(x, y) - .2, Z(x, y) + .42, .6, 1.6)
    m.ocupa.append((x, y, 1.1))
    m.lugar("mirante", *MIRANTE)
    m.lugar("folha_subida", x, y, .46)
    m.bau("mirante", -42.0, 94.0, .2)


def ermida():
    """Um altar pequeno ao pé do paredão, com três colunas em volta: onde os aprendizes esperavam ser chamados."""
    M = m.parte("ermida")
    x, y = ERMIDA + [.6, 3.0]
    g = Z(x, y)
    for t, w, e, d in ((.12, 1.6, .28, .80), (.46, 1.25, .44, .58), (.74, 1.55, .15, .78)):
        bloco(M, (x, y, g + t), (w, d, e), n=7)
    A.col(x, y, g - .1, g + .82, 1.55, .78)
    m.ocupa.append((x, y, 1.1))
    m.lugar("folha_piras", x - .2, y, .84)
    for x_, y_, alto, inteira in ((33.2, 125.2, 3.0, 1), (39.8, 124.6, 1.8, 0), (31.6, 119.6, 1.1, 0)):
        J.coluna(M, x_, y_, Z(x_, y_) - .06, alto, .26, bool(inteira))
        m.ocupa.append((x_, y_, .8))
    m.lugar("ermida", *ERMIDA)
    m.bau("ermida", 39.2, 120.4, -1.2)


J.patio = patio
penhascos()
J.templo(m.parte("templo"), m.parte("templo_pintura"))
patamares()
mirante()
ermida()
for k, (x, y) in enumerate(((-3.4, 157.2), (.5, 154.4), (4.2, 157.8))):
    m.bonecos.append((x, y, 1.08, ((-1.0, .3, 1.4)[k], 140.0)))
    m.ocupa.append((x, y, .7))
m.beira(["trilha", "mirante", "ermida"], pedras=120, calcada=170, raizes=6, troncos=5)
a, b = TEMPLO[1], J.NAVE[1] / 2
m.lugar("entrada", 0, 39.0)
m.lugar("patamar_1", *PATAMAR_1)
m.lugar("patamar_2", *PATAMAR_2)
m.lugar("patio", *PATIO, z=ALTO_PATIO)
m.lugar("arena", 0, 149.5, z=ALTO_PATIO)
m.lugar("templo", *TEMPLO, z=ALTO_TEMPLO)
m.lugar("mural_cajado", -3.2, J.FRENTE - .3, z=ALTO_TEMPLO + 1.9)
m.lugar("mural_capuz", 3.85, J.FRENTE - .3, z=ALTO_TEMPLO + 1.9)
m.lugar("mural_perdido", 3.35, a + b - .35, z=ALTO_TEMPLO + 1.9)
m.lugar("mural_circulo", -2.8, a + b - .35, z=ALTO_TEMPLO + 2.3)
m.lugar("altar", *J.ALTAR[0][:2], z=J.ALTAR[0][2])
for de, para in (((8, 66, 8), (-6, 60, -3)), ((-8, 88, 12), (-20, 75, 0)), ((26, 122, 17), (13, 108, 6)), ((-30, 104, 14), (-41, 91, 2)), ((44, 134, 18), (36, 121, 7)), ((1, 181.6, 22), (-.5, 163.6, 10)), ((15, 168, 20), (0, 150, 9.2)), ((-16, 164, 19), (-2, 146, 9.2)),
                 ((-32, 90, 13), (-20.5, 78, -.6)), ((2, 124, 19), (13.5, 111, 5.9))):         # as duas lutas da subida pedem chão claro
    m.marca("luares", *de, para[0] + m.dx, para[2], -para[1])
m.aberto += [(0, 50, 3), (*PATAMAR_1, 6), (*PATAMAR_2, 6), (*MIRANTE, 5), (*ERMIDA, 5), (-17, 150, 6)]
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": .95, "mato": .75, "capim": .8}, next((int(v) for v in sys.argv[1:] if v.isdigit()), 48))
