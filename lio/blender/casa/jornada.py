"""A jornada: caminho da casa do velho até a montanha, com o campo da lebre, o acampamento, o lago, a cabana e o templo dos magos de luz.

Mesma escala e mesmo jeito de arredores.py, mas noutro ponto do mundo (DX), porque os dois mapas nunca aparecem juntos.
A trilha começa em y = -4 e sobe até o pátio do templo, em y = 157.
Uso: python jornada.py [amostras]      grava lio/assets/environments/jornada/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import arredores as A
import base
import detalhes
from base import cano, grade, pedra, peca, prop, ruido, suave, torno, Malha
from casa import lenha
from saida import RAIZ, assa_juntas, diz, grava_cena, junta, prepara, primitivas, recebe_luz, suaviza, v2

DX = 400.0
base.rng = r = A.r = np.random.default_rng(311)
p2 = lambda x, y: np.array([x + DX, y], float)
CAMPO, ACAMPAMENTO, LAGO, CABANA, PATIO, TEMPLO = p2(5, 35), p2(17.5, 55), p2(22, 77), p2(25.5, 106), p2(0, 156.6), p2(0, 172.6)
LAGO_RAIO = (15.5, 13.0)
AGUA = -.55
ALTO_CABANA, ALTO_PATIO, ALTO_TEMPLO = 1.75, 9.2, 10.1
CASA = (6.0, 4.6)                    # cabana: largura (x) e fundo (y); a porta olha para o sul
NAVE = (16.0, 8.0)                   # templo: largura e fundo da parte coberta
ESCADA = (163.2, 166.0)              # começo e fim dos degraus
FRENTE = TEMPLO[1] - NAVE[1] / 2     # y da fachada
PIER = (p2(4.6, 81.0), p2(14.2, 81.6))
# trilha: x, y e altura do chão
CAMINHO = np.array([(0, -4, 0), (0, 2, 0), (1.5, 8, .05), (-1, 15, .10), (1, 22, .15), (4, 30, .15), (6, 38, .20), (10, 45, .45), (13, 51, .75), (10.5, 59, .55), (5.5, 66, -.10),
                    (4, 72, -.30), (4.4, 79, -.30), (8, 88, .10), (14, 94, .75), (20, 99.5, 1.45), (19.6, 107, 1.85), (14, 115, 2.40), (7, 120, 3.05), (-2, 122.5, 3.75), (-9.5, 126, 4.8),
                    (-13.5, 133, 6.6), (-11.5, 141, 8.2), (-5, 147, 8.85), (0, 152, 9.2), (0, 160, 9.2)], float)
AREA = [(*CAMPO, *CAMPO, 10.6), (*CAMPO, *p2(8, 43), 6.0), (*p2(13, 51), *ACAMPAMENTO, 2.0), (*ACAMPAMENTO, *ACAMPAMENTO, 3.6), (*p2(3.2, 68), *p2(4.2, 85), 4.4),
        (*PIER[0], *(PIER[0] + (PIER[1] - PIER[0]) * .60), .85), (*p2(20, 101), *p2(24, 101.2), 2.6), (*p2(25.0, 102.6), *CABANA, .75), (*(CABANA - [1.9, 0]), *(CABANA + [1.9, 0]), 1.95), (*p2(19.0, 103), *p2(18.8, 109), 2.6),
        (*p2(-3, 154.6), *p2(3, 154.6), 5.2), (*p2(-4.6, 156.8), *p2(4.6, 156.8), 5.2), (*p2(-3.8, 162), *p2(3.8, 162), 3.2), (*p2(-5, 166.6), *p2(5, 166.6), 1.7),
        (*p2(-4.6, 172.4), *p2(4.6, 172.4), 3.1), (*p2(-5.35, 167), *p2(-5.35, 171), .62), (*p2(5.85, 167), *p2(5.85, 171), .62)]

A.TRILHA = CAMINHO[:, :2] + [DX, 0]
A.CURVA = CURVA = A._curva(960)
AREA += [(*a, *b, 1.75) for a, b in zip(CURVA[:-24:24], CURVA[24::24])]
A.AREA = AREA
A.COL.clear()
col, fora, longe_trilha = A.col, A.fora, A.longe_trilha
_s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(CURVA, axis=0), axis=1))])
# altura da trilha em cada ponto da curva: a do ponto de controle mais perto, alisada
_perto = [int(np.hypot(*(CURVA - c[:2] - [DX, 0]).T).argmin()) for c in CAMINHO]
ALTURA = np.interp(np.arange(len(CURVA)), _perto, CAMINHO[:, 2])
for _ in range(400):
    ALTURA[1:-1] = (ALTURA[:-2] + 2 * ALTURA[1:-1] + ALTURA[2:]) / 4


def ponto(y, depois=0):
    """Índice da curva onde a trilha cruza a altura y do mapa (o primeiro depois do índice dado)."""
    return depois + int(np.abs(CURVA[depois:, 1] - y).argmin())


# ------------------------------------------------------------------ relevo

def retangulo(x, y, c, a, b):
    """Distância até um retângulo de meia largura a e meia altura b."""
    return np.hypot(np.maximum(np.abs(x - c[0]) - a, 0), np.maximum(np.abs(y - c[1]) - b, 0))


def longe_lago(x, y):
    """Metros até a margem; negativo dentro da água."""
    P = np.column_stack([x, y, x * 0])
    e = np.hypot((x - LAGO[0]) / LAGO_RAIO[0], (y - LAGO[1]) / LAGO_RAIO[1])
    return (e - 1) * 14.0 + ruido(P, 5.0, 301, 2) * 1.1


def _nivel(x, y):
    """Altura geral: a da trilha mais próxima, passando de um trecho a outro sem degrau."""
    h = np.empty(len(x))
    c, a = CURVA[::5], ALTURA[::5]
    for i in range(0, len(x), 20000):
        s = slice(i, i + 20000)
        w = ((x[s, None] - c[:, 0]) ** 2 + (y[s, None] - c[:, 1]) ** 2 + 1.2) ** -2.4
        h[s] = (w * a).sum(1) / w.sum(1)
    return h


def terreno(x, y):
    x, y = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float))
    P = np.column_stack([x, y, x * 0])
    f, t, dl = fora(x, y), longe_trilha(x, y), longe_lago(x, y)
    aberto = np.minimum(f, np.maximum(dl, -1))            # quanto mais longe do que é aberto, mais alto
    campo = 1 - suave(8, 14, np.hypot(x - CAMPO[0], y - CAMPO[1]))
    z = _nivel(x, y) + ruido(P, 3.4, 70, 3) * .15 + ruido(P, .5, 72, 2) * .022 + campo * ruido(P, 5.5, 302, 2) * .34
    z -= .07 * np.exp(-(t / .75) ** 2)
    z += suave(.4, 6, aberto) * (1.0 + ruido(P, 6, 71, 2) * .9) * (1 - .55 * campo) + suave(8, 26, aberto) * 2.2 * (1 + ruido(P, 11, 74, 2) * .7)
    # barrancos no bosque e paredes de pedra na subida da montanha
    w = suave(9, 12, y) * (1 - suave(20, 23, y)) + suave(47, 49, y) * (1 - suave(60, 63, y)) * .8 + suave(89, 91, y) * (1 - suave(97, 99, y))
    z += w * .55 * suave(.95, 1.9, t + ruido(P, .9, 171, 2) * .25) * (1 - suave(3.0, 5.0, f)) * (.85 + .3 * ruido(P, 1.1, 172, 2))
    monte = suave(117, 132, y)
    z += monte * (suave(1.2, 7, f) * (3.4 + ruido(P, 4, 303, 3) * 2.2) + suave(7, 34, f) * (11 + ruido(P, 12, 304, 2) * 4))
    z += suave(181, 200, y) * 13
    # praia rasa e fundo do lago
    k = 1 - suave(.4, 3.6, dl)
    fundo = AGUA + .10 * dl - .24 * np.maximum(0, -dl - 2.6) + ruido(P, .9, 305, 2) * .035
    z = z * (1 - k) + np.maximum(fundo, AGUA - 1.9) * k
    z = np.where(dl > 0, np.maximum(z, AGUA + .07 * suave(0, .5, dl)), z)               # sem poças: a água só aparece no lago
    # pisos planos: cabana, pátio, escada e templo
    d = retangulo(x, y, CABANA, CASA[0] / 2 + .3, CASA[1] / 2 + .3)
    z = z + (ALTO_CABANA - .07 - z) * (1 - suave(.1, 2.6, d))
    sobe = np.interp(y, ESCADA, (ALTO_PATIO, ALTO_TEMPLO))
    d = np.minimum(retangulo(x, y, PATIO, 9.2, 6.6), retangulo(x, y, TEMPLO - [0, 1.0], NAVE[0] / 2 + .5, NAVE[1] / 2 + 5.6))
    return z + (sobe - .035 - z) * (1 - suave(.05, 1.7, d))


Z = A.Z = lambda x, y: float(terreno(x, y)[0])


def chao():
    """O terreno em faixas de 24 m, só até onde a névoa deixa ver."""
    q, faixas = .42, []
    for n, y0 in enumerate(np.arange(-16, 200, 24.0)):
        c = CURVA[(CURVA[:, 1] > y0 - 14) & (CURVA[:, 1] < y0 + 38)]
        x0, x1 = (c[:, 0].min() - 30, c[:, 0].max() + 30) if len(c) else (DX - 30, DX + 30)
        if y0 < 95 and y0 > 40:
            x1 = max(x1, LAGO[0] + LAGO_RAIO[0] + 14)
        x0, x1 = DX + np.floor((x0 - DX) / q) * q, DX + np.ceil((x1 - DX) / q) * q
        nx, ny = int(round((x1 - x0) / q)), int(round(24 / q)) + 1
        x, y = np.meshgrid(x0 + np.arange(nx + 1) * q, y0 + np.arange(ny + 1) * q, indexing="ij")
        x, y = x.ravel(), y.ravel()
        P = np.column_stack([x, y, terreno(x, y)])
        i, j = np.meshgrid(np.arange(nx), np.arange(ny), indexing="ij")
        a = (i * (ny + 1) + j).ravel()
        M = Malha()
        M.junta(P, P[:, :2] / 2.4, np.column_stack([a, a + ny + 1, a + ny + 2, a + 1]), "terra", .46 + ruido(P, 1.6, 73, 3) * .10)
        faixas.append(M.objeto("terreno_%d" % n))
    return faixas


def mistura_trilha(x, y):
    """Quanto o chão é barro pisado (0..1), gravado no canal R do terreno."""
    P = np.column_stack([x, y, x * 0])
    t = longe_trilha(x, y) + ruido(P, .8, 75, 2) * .35
    m = 1 - suave(.45, 1.15, t)
    beira = longe_lago(x, y) + ruido(P, .9, 306, 2) * .5
    m = np.maximum(m, 1 - suave(.9, 2.3, beira))
    for c, a in ((ACAMPAMENTO, 1.9), (CABANA + [-.5, -3.6], 1.6)):
        m = np.maximum(m, .9 * (1 - suave(a, a + 1.3, np.hypot(x - c[0], y - c[1]) + ruido(P, .7, 77) * .5)))
    # no templo o chão é de pedra, com terra nas juntas
    m = np.maximum(m, .55 * (retangulo(x, y, PATIO, 9.2, 6.6) < .3))
    return m


class Caminho(detalhes.Trilha):
    """As peças de detalhes.py que servem aqui (árvores antigas, cercas), sobre a trilha da jornada."""
    PONTA = 1

    def __init__(self):
        self.c, self.fora = CURVA, fora
        self.Z, self.col = Z, col
        t = np.gradient(CURVA, axis=0)
        self.t = t / np.linalg.norm(t, axis=1, keepdims=True)
        self.ramo = A.ramo
        self.ocupa = [(*c, e) for c, e in ((ACAMPAMENTO, 4.6), (CABANA, 4.6), (CABANA + [-1.5, -3.8], 2.2))]

    def longe_riacho(self, x, y):
        return longe_lago(np.asarray(x, float), np.asarray(y, float)) + 1.0


T = Caminho()
# ponto da curva, lado (+ esquerda, - direita), tamanho, tem agulhas
ANTIGAS = [(ponto(6), 3.0, 1.0, 1), (ponto(12), -3.0, .95, 1), (ponto(18), 2.9, 1.1, 0), (ponto(48), 3.1, 1.0, 1), (ponto(57), -3.1, .95, 0), (ponto(63), 3.0, 1.05, 1),
           (ponto(91), 3.0, 1.0, 1), (ponto(96), -3.0, 1.1, 0), (ponto(112), 3.1, 1.0, 1), (ponto(118), -3.0, .9, 1)]
T.ocupa += [(*T.lado(i, d), 1.5 * e) for i, d, e, _ in ANTIGAS]


# ------------------------------------------------------------------ trilha e campo

def pela_trilha(M):
    for k, (i, d, e, folhas) in enumerate(ANTIGAS):
        T.antiga(M, *T.lado(i, d), e, k + 20, folhas, CURVA[i])
    # calçamento antigo: some no campo e na praia, volta na subida
    n = 0
    while n < 330:
        i = int(r.integers(20, 905))
        x, y = T.lado(i, r.normal(0, .52))
        sobe = y > 118
        if np.hypot(x - CAMPO[0], y - CAMPO[1]) < 11 or 61 < y < 89 or ruido(np.array([[i * .11, 0, 0.0]]), 3.2, 61, 2)[0] < r.uniform(-.5, .35) - .5 * sobe:
            continue
        w, an, q = r.uniform(.24, .60), r.uniform(0, 3.1), r.normal(0, .06, 2)
        e = np.array([[np.cos(an), np.sin(an), q[0]], [-np.sin(an), np.cos(an), q[1]], [0, 0, 1.0]])
        pedra(M, (x, y, Z(x, y) - .035 + r.uniform(-.012, .012)), (w * r.uniform(1.0, 1.5), w, .13), eixo=e, n=5, redondo=.2, bruto=.12, lascas=5, mat="laje", metros=.8, tinta=r.uniform(.27, .39))
        n += 1
    # pilhas de pedra: quem fez o caminho marcou as curvas
    for y, d in ((3.5, -1.7), (26, 1.9), (46.5, -1.8), (65, 1.8), (90, -1.8), (111, 1.9), (124, -1.8), (138, 1.7)):
        marco(M, *T.lado(ponto(y), d))
    nomes = ["rock_moss_set_02_rock%02d" % k for k in (8, 9, 10, 11, 12, 13)]
    n = 0
    while n < 120:
        i, d = int(r.integers(10, 940)), r.choice([-1, 1]) * r.uniform(2.2, 6.0)
        x, y = T.lado(i, d)
        f, l = fora(np.array([x]), np.array([y]))[0], longe_lago(np.array([x]), np.array([y]))[0]
        if f < .45 or f > 5 or l < -5 or y > 148 or T.livre(x, y, .2):
            continue
        sobe = y > 117
        prop("rock_moss_set_02", (x, y, Z(x, y) - .22), (0, 0, r.uniform(0, 6.2)), r.uniform(.5, 1.25) * (1.3 if sobe else 1), partes=[nomes[n % 6]], tris=1100, tinta=r.uniform(.34, .46), obj="fora")
        n += 1
    n = 0
    while n < 110:
        x, y = T.lado(int(r.integers(10, 900)), r.choice([-1, 1]) * r.uniform(1.15, 2.3))
        if fora(np.array([x]), np.array([y]))[0] < -1.0 or T.livre(x, y, .2):
            continue
        prop("rock_moss_set_01", (x, y, Z(x, y) - .05), (r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(0, 6.2)), r.uniform(.10, .30), partes=["rock_moss_set_01_" + ("rock03", "rock06", "rock01", "rock04")[n % 4]],
             tris=500, tinta=r.uniform(.34, .46), obj="fora")
        n += 1
    for y, d, e, g in ((9, -2.0, .55, .4), (50, 2.1, .5, 2.6), (60, -2.1, .5, 1.2), (93, 2.2, .55, 4.0)):
        x, y = T.lado(ponto(y), d)
        prop("root_cluster_01", (x, y, Z(x, y) - .22), (0, 0, g), e, tris=5000, tinta=.36, obj="fora")
    for k, (y, d, e) in enumerate(((5, .5, .8), (10, -.7, .9), (17, .9, .8), (49, -.5, .9), (56, .8, .8), (62, -.3, .9), (90, .6, .9), (95, -.8, .8), (113, .7, .8), (119, -.2, .9))):
        x, y = T.lado(ponto(y), d)
        prop("pine_roots", (x, y, Z(x, y) - .055), (0, 0, r.uniform(0, 6.2)), e, partes=["pine_roots_" + "ab"[k % 2]], tris=3600, tinta=.36, obj="fora")
    for y, d, g, e in ((14, 3.4, .9, 1.0), (47, -3.2, 2.2, 1.1), (92, -3.3, .2, .9), (116, 3.4, 1.4, 1.0)):
        x, y = T.lado(ponto(y), d)
        prop("dead_tree_trunk", (x, y, Z(x, y) - .03), (0, 0, g), e, tris=3500, tinta=.42, obj="fora")
        col(x, y, Z(x, y) - .3, Z(x, y) + .45, 2.6 * e, .5, g)
    # um pinheiro que caiu por cima do caminho; passa-se por baixo sem agachar
    x, y = CURVA[ponto(60)]
    g = Z(x, y)
    pts = [(x - 5.2, y - 1.4, Z(x - 5.2, y - 1.4) + .25), (x - 2.4, y - .6, g + 1.9), (x + .2, y, g + 2.55), (x + 3.0, y + .8, g + 3.2), (x + 7.0, y + 2.0, g + 4.3)]
    cano(M, pts, [.36, .34, .32, .30, .26], "tronco", 16, .40, metros=.9, trança=.03, liso=6)
    for t, an, c in ((.9, 1.2, .9), (1.6, 4.4, .7), (2.3, 1.6, 1.0), (2.8, 5.0, .7), (3.3, 2.4, .9)):
        i = int(t)
        o = np.array(pts[i]) * (1 - t + i) + np.array(pts[i + 1]) * (t - i)
        cano(M, [o, o + [np.cos(an) * c * .5, np.sin(an) * c * .5, -.10], o + [np.cos(an) * c, np.sin(an) * c, -.35]], [.06, .045, .015], "tronco", 7, .36, metros=.4)


def marco(M, x, y):
    """Pilha de pedras chatas, com uma marca de runa que a luz acende (o Godot desenha a marca)."""
    z, w = Z(x, y) - .05, r.uniform(.46, .56)
    for _ in range(int(r.integers(4, 6))):
        h = r.uniform(.12, .19)
        an = r.uniform(0, 3.1)
        e = np.array([[np.cos(an), np.sin(an), r.normal(0, .05)], [-np.sin(an), np.cos(an), r.normal(0, .05)], [0, 0, 1.0]])
        pedra(M, (x + r.uniform(-.03, .03), y + r.uniform(-.03, .03), z + h / 2), (w * 1.15, w, h * 1.1), eixo=e, n=6, redondo=.25, bruto=.10, lascas=6, mat="entulho", metros=.8, tinta=r.uniform(.36, .50))
        z += h
        w *= r.uniform(.74, .88)
    col(x, y, z - 1.0, z, .5, .5)
    MARCOS.append((x, y, z))


MARCOS = []


def campo(M):
    """Campo aberto de capim alto: pedras para se esconder, um muro velho e a toca da lebre."""
    cx, cy = CAMPO
    for x, y, e, g in ((-3.6, -2.6, 1.25, .4), (2.8, 1.6, 1.05, 2.0), (-5.8, 4.4, 1.5, 3.6), (6.4, -3.4, 1.35, 1.1), (.4, 6.8, 1.1, 5.0)):
        x, y = cx + x, cy + y
        prop("boulder_01", (x, y, Z(x, y) - .22 * e), (r.uniform(-.1, .1), r.uniform(-.1, .1), g), e, tris=3000, tinta=.40, obj="fora")
        col(x, y, Z(x, y) - .3, Z(x, y) + .72 * e, 1.05 * e, 1.5 * e, g)
        PEDRAS.append((x, y, e))
    A.muro(M, (cx - 9.4, cy - 4.4), (cx - 9.9, cy + 2.6), A.quebrado([.2, .75, .95, .5, .8, .15], 7.0, 31), malha=.09)
    A.muro(M, (cx + 3.4, cy + 9.6), (cx + 9.0, cy + 6.2), A.quebrado([.15, .7, .9, .35, .6, .2], 6.6, 32), malha=.09)
    A.entulho(M, cx - 9.3, cy + 3.4, 1.0, 12)
    A.entulho(M, cx + 3.0, cy + 9.8, .9, 10)
    # a toca, debaixo de uma raiz
    x, y = cx + 7.6, cy + 3.2
    g = Z(x, y)
    for a in np.linspace(.4, 2.75, 9):
        pedra(M, (x + .46 * np.cos(a), y + .05, g + .40 * np.sin(a) - .04), (.26, .42, .22), eixo=np.array([[np.sin(a), 0, -np.cos(a)], [0, 1, 0], [np.cos(a), 0, np.sin(a)]]), n=5, bruto=.10, lascas=8, mat="entulho", tinta=r.uniform(.34, .46))
    n = 22
    a = np.linspace(0, 2 * np.pi, n + 1)
    V = np.array([(x + k * np.cos(t), y + z, g + .10 + k * .8 * np.sin(t)) for k, z in ((.40, -.02), (.26, .55)) for t in a])
    q = np.arange(n)
    M.junta(V, V[:, [0, 2]], np.column_stack([q, q + 1, q + n + 2, q + n + 1]), "terra", .10)
    M.junta(np.vstack([V[n + 1:-1], V[n + 1:-1].mean(0)]), np.zeros((n + 1, 2)), np.column_stack([q, (q + 1) % n, np.full(n, n)]), "terra", .02)
    T.ocupa.append((x, y, .8))


PEDRAS = []


# ------------------------------------------------------------------ acampamento

def pano(M, o, eu, ev, w, h, mat, tinta=.42, cai=.10, semente=1, m=26):
    """Pano ou pele esticada entre pontos: cai no meio e tem a borda gasta."""
    u, v = (k.ravel() for k in np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, m), indexing="ij"))
    Q = np.column_stack([u, v, u * 0])
    n = np.cross(eu, ev)
    n = n / np.linalg.norm(n) * (1 if n[2] > 0 else -1)
    P = np.asarray(o, float) + np.outer(u * w, eu) + np.outer(v * h, ev)
    P += np.outer(-cai * 4 * u * (1 - u) * (.4 + .6 * v) + ruido(Q, .18, semente, 3) * .035, n)
    i, j = np.meshgrid(np.arange(m - 1), np.arange(m - 1), indexing="ij")
    q = (i * m + j).ravel()
    F = np.column_stack([q, q + m, q + m + 1, q + 1])
    c = Q[F].mean(1)
    F = F[np.minimum.reduce([c[:, 0], 1 - c[:, 0], c[:, 1], 1 - c[:, 1]]) + ruido(c, .10, semente + 3, 2) * .05 > .012]
    for f in (F, F[:, ::-1]):
        M.junta(P, np.column_stack([u * w, v * h]) / .5, f, mat, tinta + ruido(Q, .25, semente + 5, 2) * .06)


def acampamento(M):
    """Abrigo encostado na rocha: varas, uma pele esticada, cama de galhos e o lugar do fogo."""
    cx, cy = ACAMPAMENTO
    g = Z(cx, cy)
    prop("namaqualand_cliff_01", (cx + 4.6, cy + 1.6, g - .9), (0, 0, -1.35), .92, tris=16000, tinta=.40, obj="fora")
    prop("rock_face_01", (cx + 1.6, cy + 5.4, g - .8), (0, 0, .15), 1.0, tris=8000, tinta=.40, obj="fora")
    col(cx + 4.7, cy + 1.6, g - 1, g + 4, 3.4, 7.2)
    col(cx + 1.6, cy + 5.4, g - 1, g + 3, 4.6, 2.4)
    # armação
    ex, ey = cx + 1.0, cy + 1.2
    for y in (-1.35, 1.35):
        peca(M, (ex, ey + y, g - .25), (ex + .06, ey + y * .98, g + 1.72), .085, .085, chanfro=.02, bruto=.010, torto=.03, tinta=.38)
        peca(M, (ex - .12, ey + y, g + 1.66), (ex + 2.5, ey + y * 1.05, g + .82), .070, .070, chanfro=.02, bruto=.010, torto=.03, tinta=.36)
    peca(M, (ex + .03, ey - 1.65, g + 1.70), (ex + .03, ey + 1.65, g + 1.73), .075, .075, chanfro=.02, bruto=.010, torto=.04, tinta=.38)
    d = np.array([2.5, 0, -.86]) / np.hypot(2.5, .86)
    pano(M, (ex - .06, ey - 1.48, g + 1.78), np.array([0, 1.0, 0]), d, 2.96, 2.62, "pele", .40, .13, 41)
    for y in np.linspace(-1.4, 1.4, 6):
        cano(M, [(ex + .03 + .05 * np.cos(a), ey + y + .02 * a / 6, g + 1.72 + .06 * np.sin(a)) for a in np.linspace(0, 12.5, 16)], .007, "cordame", 5, .34, trança=.18, liso=2, fecha=False)
    for k in range(16):                     # cama de galhos de pinheiro
        an, x, y = r.uniform(-.5, .5) + np.pi * (k % 2), ex + 1.15 + r.uniform(-.5, .5), ey + r.uniform(-.85, .85)
        A.ramo(M, np.array([x - .4 * np.cos(an), y - .4 * np.sin(an), g + .05 + .008 * k]), an, .95, .55, .06, k % 2)
    pano(M, (ex + .62, ey - .85, g + .20), np.array([0, 1.0, 0]), np.array([1.0, 0, .02]), 1.7, 1.05, "pele", .46, .0, 45)
    # fogueira: pedras em volta, cinza e tocos; o fogo é do Godot
    fx, fy = FOGUEIRA
    gz = Z(fx, fy)
    for a in np.linspace(0, 2 * np.pi, 12)[:-1]:
        w = r.uniform(.17, .25)
        pedra(M, (fx + .44 * np.cos(a), fy + .44 * np.sin(a), gz + .05), (w * 1.25, w, w * .85), eixo=np.array([[-np.sin(a), np.cos(a), 0], [np.cos(a), np.sin(a), 0], [0, 0, 1.0]]), n=5, bruto=.09, lascas=8, mat="entulho", tinta=r.uniform(.28, .40))
    n = 20
    a = np.linspace(0, 2 * np.pi, n + 1)[:-1]
    V = np.vstack([np.column_stack([fx + .40 * np.cos(a), fy + .40 * np.sin(a), np.full(n, gz + .015)]), [fx, fy, gz + .06]])
    q = np.arange(n)
    M.junta(V, V[:, :2] / .8, np.column_stack([q, (q + 1) % n, np.full(n, n)]), "fuligem", .34)
    # tronco de sentar e lenha
    prop("dead_tree_trunk", (fx - 1.35, fy + .55, Z(fx - 1.35, fy + .55) - .10), (0, 0, 1.25), .62, tris=3500, tinta=.42, obj="fora")
    col(fx - 1.35, fy + .55, gz - .3, gz + .34, .42, 1.7, -.32)
    for k in range(7):
        x, y = fx + 1.0 + .10 * (k % 4), fy - .95
        lenha(M, (x, y - .22, gz + .07 + .12 * (k // 4)), (x, y + .22, gz + .07 + .12 * (k // 4)), r.uniform(.05, .065), .44)
    # forquilhas do espeto
    for s in (-1, 1):
        x = fx + s * .62
        cano(M, [(x, fy, gz - .15), (x + .01, fy, gz + .30), (x, fy, gz + .56)], [.022, .020, .018], "tronco", 7, .40, metros=.4)
        for t in (-1, 1):
            cano(M, [(x, fy, gz + .55), (x, fy + t * .05, gz + .62), (x, fy + t * .07, gz + .69)], [.016, .014, .009], "tronco", 6, .40, metros=.4)


FOGUEIRA = ACAMPAMENTO + [-1.0, -.7]


# ------------------------------------------------------------------ lago

def seca(M, x, y, e, k):
    """Árvore morta em pé dentro da água."""
    g = Z(x, y) - .3
    alto = r.uniform(4.5, 7.0) * e
    pts = [np.array([x + .22 * np.sin(q * 3 + k) * q, y + .22 * np.cos(q * 2.3 + k) * q, g + alto * q]) for q in np.linspace(0, 1, 7)]
    cano(M, pts, np.array([.30, .20, .17, .14, .11, .08, .03]) * e, "carvalho", 12, .34, metros=.8, trança=.06, liso=4)
    for q in range(5):
        an = q * 1.26 + k
        cano(M, [(x + .1 * np.cos(an), y + .1 * np.sin(an), g + .55), (x + .5 * e * np.cos(an), y + .5 * e * np.sin(an), g + .2), (x + 1.0 * e * np.cos(an), y + 1.0 * e * np.sin(an), g)], [.12 * e, .09 * e, .04 * e], "carvalho", 7, .32, metros=.6, liso=3)
    for q in range(6):
        i = 2 + q % 4
        T.galho(M, pts[i], r.uniform(0, 6.28), r.uniform(.15, .8), e * r.uniform(1.0, 2.1), .075 * e, 1)


def lago(M):
    cx, cy = LAGO
    for k, (x, y, e) in enumerate(((-9.5, -6.8, 1.0), (-7.4, 7.6, .85), (-2.0, -8.5, 1.1), (3.0, 4.5, 1.0), (-4.4, 1.0, .75), (8.0, -3.0, 1.1), (-11.6, 3.8, .6))):
        seca(M, cx + x, cy + y, e, k)
    # píer de tábuas: três trechos escaneados; o último cedeu e desce para dentro da água
    a, b = PIER
    d = (b - a) / np.linalg.norm(b - a)
    an = np.arctan2(d[1], d[0])
    for k, (parte, meio) in enumerate((("section_01", 1.33), ("section_02", 4.31), ("section_04", 10.40))):
        m = a + d * (1.55 + 3.05 * k - meio * .92)                       # no modelo o piso fica a 2,66 m e cada trecho tem o seu lugar no eixo y
        prop("modular_wooden_pier", (*m, ALTO_PIER - 2.66 * .92), (0, 0, an - np.pi / 2), .92, partes=["modular_wooden_pier_" + parte], tris=6500, tinta=.40, base=None, obj="fora")
    m = a + d * 3.15
    col(*m, AGUA - 1.2, ALTO_PIER + .02, 6.3, 2.0, an)
    # prancha que sobe da areia
    q0, q1 = a - d * 1.55, a + d * .10
    z0 = Z(*q0)
    for lado in (-.42, 0, .42):
        n = np.array([-d[1], d[0]]) * lado
        peca(M, (*(q0 + n), z0 - .02), (*(q1 + n), ALTO_PIER + .02), .40, .05, "tabuas", chanfro=.008, bruto=.007, torto=.01, tinta=r.uniform(.32, .42), quebra=(.05, .02), ny=1)
    q = (q0 + q1) / 2
    A.COL.append(((*q, (z0 + ALTO_PIER) / 2 - .03), (1.35, 1.75, .10), an - np.pi / 2, float(np.arctan2(ALTO_PIER - z0, np.linalg.norm(q1 - q0)))))
    # barco virado na praia
    bote(M, p2(1.9, 74.2), .9, vira=True)
    bote(M, p2(11.8, 73.6), 2.4, vira=False)
    nomes = ["rock_moss_set_02_rock%02d" % k for k in (8, 9, 10, 11, 12, 13)]
    n = 0
    while n < 46:
        an = r.uniform(0, 6.28)
        x, y = LAGO + np.array(LAGO_RAIO) * [np.cos(an), np.sin(an)] * r.uniform(.86, 1.08)
        f = fora(np.array([x]), np.array([y]))[0]
        if f < .25:
            continue
        prop("rock_moss_set_02", (x, y, Z(x, y) - .12), (0, 0, r.uniform(0, 6.2)), r.uniform(.3, 1.0), partes=[nomes[n % 6]], tris=700, tinta=r.uniform(.30, .42), obj="fora")
        n += 1
    prop("dead_tree_trunk_02", (*p2(8.9, 69.4), AGUA - .20), (0, .06, .9), .95, tris=4000, tinta=.36, obj="fora")
    # estacas e rede velha
    for x, y, h in ((-.4, 69.2, 1.5), (.7, 70.8, 1.3), (1.6, 72.4, 1.6)):
        q = p2(x, y)
        peca(M, (*q, Z(*q) - .4), (q[0] + r.uniform(-.1, .1), q[1] + r.uniform(-.1, .1), Z(*q) + h), .09, .09, chanfro=.02, bruto=.012, tinta=.34, quebra=(0, .10))
    q0, q1 = p2(-.4, 69.2), p2(.7, 70.8)
    for v in np.linspace(.25, 1.25, 8):
        cano(M, [(*(q0 + (q1 - q0) * t), Z(*q0) + v - .30 * np.sin(np.pi * t) * v) for t in np.linspace(0, 1, 7)], .006, "cordame", 4, .32, liso=2)
    for t in np.linspace(.04, .96, 13):
        s = .30 * np.sin(np.pi * t)
        cano(M, [(*(q0 + (q1 - q0) * t), Z(*q0) + v - s * v) for v in (.25, .75, 1.25)], .005, "cordame", 4, .32, liso=1)


ALTO_PIER = AGUA + .62


def bote(M, c, an, vira):
    """Canoa de tábuas, de 3,4 m; virada para baixo na areia ou meio afundada."""
    comp, boca, funda = 1.7, .52, .42
    nx, ny = 30, 14
    u, v = (k.ravel() for k in np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, ny), indexing="ij"))
    larg = boca * (1 - np.abs(u) ** 2.6) + .015
    a = v * 1.45
    X = np.column_stack([u * comp, larg * np.sin(a) / np.sin(1.45), -funda * (1 - .35 * u ** 2) * (np.cos(a) - np.cos(1.45)) / (1 - np.cos(1.45)) + .22 * u ** 4])
    X[:, 1:] *= (1 + .025 * (np.abs(((v + 1) * 3.5) % 1 - .5) * 2)[:, None])        # as tábuas do casco se sobrepõem
    if vira:
        X[:, 2] = -X[:, 2]
        inc = .10
    else:
        inc = -.16
    X = np.column_stack([X[:, 0] * np.cos(inc) - X[:, 2] * np.sin(inc), X[:, 1], X[:, 0] * np.sin(inc) + X[:, 2] * np.cos(inc)])
    co, s = np.cos(an), np.sin(an)
    z = Z(*c) + (.10 if vira else .42)
    P = np.column_stack([c[0] + X[:, 0] * co - X[:, 1] * s, c[1] + X[:, 0] * s + X[:, 1] * co, z + X[:, 2]])
    i, j = np.meshgrid(np.arange(nx - 1), np.arange(ny - 1), indexing="ij")
    q = (i * ny + j).ravel()
    F = np.column_stack([q, q + ny, q + ny + 1, q + 1])
    m = F.reshape(-1, 4)
    furo = ruido(X[m].mean(1), .35, 47, 2) > (.52 if vira else .60)
    F = F[~furo]
    faixa = base.FAIXAS["tabuas"]
    k = np.clip(((v + 1) * 3.5).astype(int), 0, 6)
    t = np.clip((v + 1) * 3.5 - k, 0, 1)
    uv = np.column_stack([u * comp / 1.8, 1 - (faixa[k] + .1 * (faixa[k + 1] - faixa[k]) + t * .8 * (faixa[k + 1] - faixa[k]))])
    for f in (F, F[:, ::-1]):
        M.junta(P, uv, f, "tabuas", .34 + ruido(X, .4, 48, 2) * .08)
    tr = lambda x, y, h: np.array([c[0] + x * co - y * s, c[1] + x * s + y * co, z + h + x * np.sin(inc)])
    for lado in (-1, 1):                # borda
        cano(M, [tr(x, lado * (boca * (1 - abs(x / comp) ** 2.6) + .02), .22 * (x / comp) ** 4 * (-1 if vira else 1)) for x in np.linspace(-comp, comp, 11)], .026, "viga", 6, .34, metros=.5, liso=2)
    if not vira:
        for x in (-.75, .1, .8):
            peca(M, tr(x, -boca * .92, -.05), tr(x, boca * .92, -.05), .17, .03, "tabuas", chanfro=.006, tinta=.34, ny=1, quebra=(.02, .02))
    col(*c, z - .5, z + (.42 if vira else .10), 3.0, .95, an)


# ------------------------------------------------------------------ cabana

def passa(de, para, c, an=0.0):
    """Junta uma Malha feita em volta da origem em outra, virada e levada até c."""
    ini, co, s = 0, np.cos(an), np.sin(an)
    for v, uv, t, f, m in zip(de.v, de.uv, de.t, de.f, de.m):
        w = np.column_stack([v[:, 0] * co - v[:, 1] * s + c[0], v[:, 0] * s + v[:, 1] * co + c[1], v[:, 2] + c[2]])
        para.junta(w, uv, f - ini, de.mats[m[0]], t)
        ini += len(v)


def tora(M, a, b, raio, tinta=None):
    a, b = np.asarray(a, float), np.asarray(b, float)
    m = (a + b) / 2 + r.normal(0, .012, 3)
    cano(M, [a, m, b], [raio * r.uniform(.94, 1.08), raio, raio * r.uniform(.90, 1.04)], "tronco", 10, r.uniform(.34, .46) if tinta is None else tinta, metros=.9, liso=3)


def cabana(M):
    """Cabana de toras abandonada: um canto caiu, o telhado abriu, e a mesa ficou como alguém a deixou."""
    cx, cy = CABANA
    g = ALTO_CABANA
    a, b = CASA[0] / 2, CASA[1] / 2
    raio, passo, n = .125, .222, 10
    porta, janela = (-.95, .05, 2.02), (1.25, 2.05, .95, 1.62)          # em x, na parede da frente (y = -b)
    topo = g + n * passo + .02
    cume = topo + 1.55

    def parede(p, q, vaos, falta=lambda k: (0, 0)):
        """Toras empilhadas de p a q; vaos: (início, fim, de baixo, de cima) em metros; falta: quanto some em cada ponta."""
        p, q = np.array(p, float), np.array(q, float)
        c = np.linalg.norm(q - p)
        d = (q - p) / c
        for k in range(n):
            z = g + .06 + passo * k + raio * (d[1] != 0) * .9
            f0, f1 = falta(k)
            partes = [(-.26 + f0, c + .26 - f1)]
            for v0, v1, z0, z1 in vaos:
                if z0 < z - g < z1:
                    partes = [x for s0, s1 in partes for x in ((s0, min(s1, v0)), (max(s0, v1), s1))]
            for s0, s1 in partes:
                if s1 - s0 > .12:
                    tora(M, (*(p + d * s0), z), (*(p + d * s1), z), raio)
        # calafeto de barro entre as toras, só onde a parede está inteira
        partes = [(falta(n - 1)[0], c - falta(n - 1)[1])]
        for v0, v1, z0, z1 in vaos:
            if z0 < .1:
                partes = [x for s0, s1 in partes for x in ((s0, min(s1, v0)), (max(s0, v1), s1))]
        for s0, s1 in partes:
            if s1 - s0 > .2:
                fu = tuple((v0 - s0, v1 - s0, z0, z1) for v0, v1, z0, z1 in vaos if z0 > .1)
                for lado in (1, -1):
                    nrm = np.array([-d[1], d[0]]) * lado * .045
                    grade(M, (*(p + d * s0 + nrm), g), (*d, 0), (0, 0, 1), int((s1 - s0) / .16), 14, s1 - s0, n * passo - .05, "caiado", lambda P, U: ruido(P, .3, 5, 2) * .012, 1.4, (0, 0), fu, .36, None, vira=lado > 0)

    caiu = lambda k: (0, max(0, (k - 4) * .30 + r.uniform(0, .2)))              # canto nordeste
    parede((cx - a, cy - b), (cx + a, cy - b), ((porta[0] + a, porta[1] + a, -1, porta[2]), (janela[0] + a, janela[1] + a, janela[2], janela[3])))
    parede((cx - a, cy + b), (cx + a, cy + b), (), caiu)
    parede((cx - a, cy - b), (cx - a, cy + b), ())
    parede((cx + a, cy - b), (cx + a, cy + b), (), caiu)
    y0 = cy - b
    for x in (porta[0] - .02, porta[1] + .02):
        peca(M, (cx + x, y0, g - .05), (cx + x, y0, g + porta[2] + .06), .13, .32, chanfro=.02, bruto=.010, tinta=.38)
    peca(M, (cx + porta[0] - .2, y0, g + porta[2] + .10), (cx + porta[1] + .2, y0, g + porta[2] + .10), .34, .14, chanfro=.02, bruto=.010, tinta=.38)
    peca(M, (cx + porta[0] - .1, y0, g - .02), (cx + porta[1] + .1, y0, g - .02), .36, .08, chanfro=.02, bruto=.010, tinta=.36)
    for x in janela[:2]:
        peca(M, (cx + x, y0, g + janela[2] - .04), (cx + x, y0, g + janela[3] + .04), .09, .30, chanfro=.02, bruto=.010, tinta=.38)
    # porta caída para dentro, presa por uma dobradiça
    o, e, s = np.array([cx + porta[1] - .06, y0 + .20, g + .06]), np.array([-.52, .84, .05]), np.array([.10, .10, .99])
    e /= np.linalg.norm(e)
    for k in range(5):
        q = o + e * (.10 + .175 * k)
        peca(M, q, q + s * (1.86 - .16 * (k == 3)), .165, .035, "tabuas", cima=np.cross(e, s), chanfro=.006, bruto=.006, tinta=r.uniform(.30, .40), ny=1, quebra=(.02, .10 * (k == 3)))
    for h in (.35, 1.5):
        peca(M, o + s * h + e * .03 - np.cross(e, s) * .03, o + s * h + e * .86 - np.cross(e, s) * .03, .12, .03, "tabuas", cima=np.cross(e, s), chanfro=.006, tinta=.34, ny=1)
    # piso de tábuas, com falhas perto do canto caído
    y = cy - b + .12
    k = 0
    while y < cy + b - .10:
        w = r.uniform(.17, .22)
        fim = a - .10 - (r.uniform(0, 1.3) if y > cy + .7 else 0)
        if r.random() > .05:
            peca(M, (cx - a + .10, y + w / 2, g - .02), (cx + fim, y + w / 2, g - .02 + r.uniform(-.006, .006)), w - .012, .04, "assoalho", chanfro=.005, bruto=.004, tinta=r.uniform(.32, .44), ny=1, quebra=(0, .12), passo=.25)
        y += w
        k += 1
    # empenas de tábua, cumeeira, caibros e telhado aberto
    for lado in (-1, 1):
        x = cx + lado * (a - .02)
        for y in np.arange(-b + .12, b, .20):
            h = (cume - topo) * (1 - abs(y) / b) - .04
            if h < .12 or (lado > 0 and y > .5):
                continue
            peca(M, (x, cy + y, topo - .08), (x, cy + y, topo + h), .19, .035, "tabuas", cima=(1, 0, 0), chanfro=.006, bruto=.005, tinta=r.uniform(.32, .42), ny=1, quebra=(0, .08), passo=.2)
    peca(M, (cx - a - .45, cy, cume), (cx + 1.35, cy, cume - .05), .16, .18, chanfro=.03, bruto=.014, torto=.04, tinta=.34, quebra=(.03, .30))
    peca(M, (cx + 1.5, cy + .15, cume - .20), (cx + a + .1, cy + .9, topo - .5), .15, .17, chanfro=.03, bruto=.014, torto=.04, tinta=.32, quebra=(.30, .05))
    for lado in (-1, 1):
        for i, x in enumerate(np.arange(-a - .3, a + .2, .62)):
            some = x > (.9 if lado > 0 else 1.9)
            if some and lado > 0:
                continue
            fim = np.array([cx + x, cy + lado * (b + .42), topo - .24])
            ini = np.array([cx + x, cy + lado * .05, cume - .02])
            peca(M, fim, ini if not some else fim + (ini - fim) * .55, .09, .11, chanfro=.018, bruto=.010, torto=.03, tinta=.34, quebra=(.02, .03 if not some else .22))
        d = np.array([0, lado * (b + .42), -(cume - topo + .22)])
        c = np.linalg.norm(d)
        d /= c
        nn = np.array([0, (cume - topo + .22) / c, lado * (b + .42) / c]) * lado
        fiada = 0
        s = c - .12
        while s > .05:
            x = -a - .42
            while x < a + .35:
                w = r.uniform(.15, .24)
                buraco = (x > (.75 if lado > 0 else 2.0) + .5 * ruido(np.array([[s, x, 0.0]]), .5, 51 + lado, 2)[0]) or ruido(np.array([[x, s, lado * 3.0]]), .55, 52, 2)[0] > .50
                if not buraco:
                    q = np.array([cx + x + w / 2, cy, cume + .07]) + d * s + nn * (.035 + r.uniform(0, .012))
                    peca(M, q, q - d * min(.52, s + .03) + nn * .012, w - .012, .022, "telha", cima=nn, chanfro=.004, bruto=.004, tinta=r.uniform(.28, .44), nx=2, ny=1, passo=.26, quebra=(.05, 0), torto=.004)
                x += w
            s -= .36
            fiada += 1
    # o que caiu do telhado e da parede
    for k in range(9):
        q = np.array([cx + a - .9 + r.normal(0, .55), cy + b - .8 + r.normal(0, .5)])
        an = r.uniform(0, 3.1)
        l = r.uniform(.6, 1.5)
        v = np.array([np.cos(an) * l / 2, np.sin(an) * l / 2, r.uniform(-.25, .25)])
        peca(M, (*(q - v[:2]), g + .22 - v[2] + .04 * k), (*(q + v[:2]), g + .22 + v[2] + .04 * k), r.uniform(.12, .2), .035 if k % 3 else .11, "telha" if k % 3 else "madeira", chanfro=.01, bruto=.008, tinta=r.uniform(.28, .40), quebra=(.06, .12), ny=1)
    tora(M, (cx + a + .5, cy + b - 1.6, g + .10), (cx + a - .4, cy + b + .9, g + .22), raio)
    tora(M, (cx + a + .9, cy + b - .6, g + .08), (cx + a + .1, cy + b + 1.4, g + .10), raio)
    # lareira de pedra na parede oeste, apagada há anos
    lx, ly = cx - a + .42, cy + .35
    z = 0.0
    while z < cume - g + .75:
        q = r.uniform(.13, .20)
        w = np.interp(z, [0, 1.15, 1.8, 9], [.72, .72, .36, .34])
        f = np.interp(z, [0, 1.15, 1.8, 9], [.44, .44, .28, .26])
        for sx, sy, tx, ty in ((0, -w + .12, f * 2, .26), (0, w - .12, f * 2, .26), (-f + .1, 0, .22, w * 2 - .3), (f - .1, 0, .22, w * 2 - .3)):
            if sx > 0 and z < .72:          # boca
                continue
            y = -ty / 2
            while y < ty / 2 - .02:
                t = min(r.uniform(.2, .36), ty / 2 - y) if ty > .5 else ty
                pedra(M, (lx + sx + r.uniform(-.012, .012), ly + sy + y + t / 2, g + z + q / 2), (tx if tx > .3 else .24, t * 1.03, q * 1.04), n=5, bruto=.08, lascas=7, mat="entulho", tinta=r.uniform(.30, .44))
                y += t
        z += q
    peca(M, (lx + f + .30, ly - .82, g + .88), (lx + f + .30, ly + .82, g + .90), .16, .15, chanfro=.02, bruto=.012, tinta=.32)
    grade(M, (lx - .20, ly - .5, g + .012), (0, 1, 0), (1, 0, 0), 14, 14, 1.0, .95, "fuligem", lambda P, U: ruido(P, .15, 3, 2) * .02 + .01, .8, vira=True, tinta=.26)
    for k in range(3):
        lenha(M, (lx + .05 + .08 * k, ly - .22, g + .07), (lx + .12 + .06 * k, ly + .24, g + .07 + .03 * k), .05, .16)
    # colisões
    alto = n * passo
    for x0, x1 in ((-a, porta[0]), (porta[1], a)):
        col(cx + (x0 + x1) / 2, y0, g - .3, g + alto, x1 - x0, .30)
    for x, y, w, d in ((0, b, 2 * a, .30), (-a, 0, .30, 2 * b), (a, 0, .30, 2 * b)):
        col(cx + x, cy + y, g - .3, g + alto, w, d)
    col(lx, ly, g, g + 2.4, .90, 1.45)
    col(cx + a - .85, cy + b - .75, g, g + .75, 1.5, 1.3)


def dentro_da_cabana(M):
    """Móveis e papéis: quem morou aqui estudava magia."""
    cx, cy, g = *CABANA, ALTO_CABANA
    x, y = MESA
    prop("wooden_table_02", (x, y, g), (0, 0, 0), 1.18, tris=1500, tinta=.40, obj="fora")
    col(x, y, g, g + .82, 1.30, .80)
    alto = g + .80 * 1.18
    prop("WoodenChair_01", (x + .10, y - .78, g + .30), (1.42, .10, .35), .55, tris=4500, tinta=.38, obj="fora")
    prop("wooden_bookshelf_worn", (cx - .4, cy + CASA[1] / 2 - .42, g), (0, 0, 0), .92, tris=6000, tinta=.38, obj="fora")
    col(cx - .4, cy + CASA[1] / 2 - .42, g, g + 1.9, 1.3, .55)
    r2 = np.random.default_rng(5)
    for h, xs in ((.115, (-.50, .30)), (.395, (-.44, -.06)), (.675, (.10,)), (.965, (-.50, -.10, .36)), (1.285, (-.34,))):       # as prateleiras do modelo
        for q in xs:
            for k in range(int(r2.integers(2, 5))):
                prop("book_encyclopedia_set_01", (cx - .4 + q + .045 * k, cy + CASA[1] / 2 - .44, g + h * .92 + .004), (0, r2.uniform(-.10, .12), 0), .92, partes=["book_encyclopedia_set_01_book%02d" % r2.integers(1, 21)], tris=130, tinta=.34, obj="fora")
    # o manual aberto na mesa, folhas soltas, vela e tinteiro
    livro_aberto(M, (x - .06, y - .02, alto + .004), .14)
    for k in range(9):
        q = np.array([x + r2.uniform(-.50, .55), y + r2.uniform(-.28, .28)])
        if abs(q[0] - x + .06) < .27 and abs(q[1] - y) < .22:
            continue
        an, z = r2.uniform(0, 6.2), alto + .004 + .0012 * k
        folha(M, (*q, z), an, .15, .21)
    for k in range(12):
        q = np.array([x + r2.normal(0, .9), y + r2.normal(-.2, .7)])
        folha(M, (*q, g + .012 + .001 * k), r2.uniform(0, 6.2), .15, .21)
    for dx, dy, h in ((-.52, .22, .13), (-.44, .27, .07), (.50, -.25, .10)):
        torno(M, (x + dx, y + dy, alto), [(.030, 0), (.026, .01), (.020, h * .5), (.020, h), (.008, h + .002), (.001, h - .004)], "cera", 12, torto=.12, tinta=.44)
        VELAS.append((x + dx, y + dy, alto + h))
    prop("wooden_bowl_01", (x + .44, y + .20, alto), (0, 0, .3), .7, tris=800, tinta=.36, obj="fora")
    # cama: estrado de paus, palha e um cobertor comido
    bx, by = cx + 1.95, cy - 1.15
    for sx in (-.42, .42):
        peca(M, (bx + sx, by - .98, g + .34), (bx + sx, by + .98, g + .34), .09, .10, chanfro=.018, bruto=.008, tinta=.36)
        for sy in (-.95, .95):
            peca(M, (bx + sx, by + sy, g), (bx + sx, by + sy, g + (.72 if sy < 0 else .44)), .09, .09, chanfro=.018, bruto=.008, tinta=.36)
    for q in np.linspace(-.85, .85, 8):
        peca(M, (bx - .42, by + q, g + .38), (bx + .42, by + q, g + .38 - .10 * (abs(q - .37) < .1)), .11, .025, "tabuas", chanfro=.005, tinta=.36, ny=1)
    pano(M, (bx - .46, by - .72, g + .47), np.array([1.0, 0, 0]), np.array([0, 1.0, -.03]), .94, 1.55, "manta", .40, .03, 61)
    col(bx, by, g, g + .5, .95, 2.0)
    prop("wooden_barrels_01", (cx - 2.35, cy - 1.75, g), (0, 0, .4), .78, partes=["wooden_barrels_01_barrel01"], tris=2500, tinta=.36, obj="fora")
    col(cx - 2.35, cy - 1.75, g, g + .72, .6, .6)
    prop("wooden_crate_01", (cx - 1.75, cy - 1.95, g), (0, 0, .15), .62, tris=1800, tinta=.36, obj="fora")
    prop("wicker_basket_01", (cx + .75, cy + 1.75, g), (0, 0, .8), .8, tris=1800, tinta=.36, obj="fora")
    # baú do dono, ao pé da cama
    prop("treasure_chest", (*BAU, g), (0, 0, np.pi / 2), .82, tris=5000, tinta=.42, obj="fora")
    col(*BAU, g, g + .5, .55, .85)


MESA = CABANA + [.35, .55]
BAU = CABANA + [1.95, .28]
VELAS = []


def livro_aberto(M, c, an, w=.17, h=.25):
    """O manual: capa de couro e as duas metades de folhas abertas, com a curva perto da lombada."""
    co, s = np.cos(an), np.sin(an)
    p = lambda x, y, z: np.array([c[0] + x * co - y * s, c[1] + x * s + y * co, c[2] + z])
    peca(M, p(-w - .012, 0, .004), p(w + .012, 0, .004), h + .024, .007, "couro", chanfro=.002, nx=2, ny=1, bruto=.0015, torto=.002, tinta=.40)
    n, m = 14, 6
    for lado, g in ((-1, .026), (1, .019)):
        u, v = (k.ravel() for k in np.meshgrid(np.linspace(0, 1, n), np.linspace(-.5, .5, m), indexing="ij"))
        z = .008 + g * (1 - np.exp(-u * 9)) * (1 - .35 * u ** 3)
        P = np.array([p(lado * a * w, b * h, k) for a, b, k in zip(u, v, z)])
        i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
        q = (i * m + j).ravel()
        F = np.column_stack([q, q + m, q + m + 1, q + 1])
        M.junta(P, np.column_stack([u, v + .5]), F if lado > 0 else F[:, ::-1], "papel", .46)
        for b in (-.5, .5):                 # o corte das folhas
            k = np.linspace(0, 1, n)
            z = .008 + g * (1 - np.exp(-k * 9)) * (1 - .35 * k ** 3)
            V = np.array([p(lado * a * w, b * h, t) for a, t in zip(k, z)] + [p(lado * a * w, b * h, .006) for a in k])
            i = np.arange(n - 1)
            F = np.column_stack([i, i + 1, i + n + 1, i + n])
            for f in (F, F[:, ::-1]):
                M.junta(V, V[:, [0, 2]] * 4, f, "papel", .36)


def folha(M, c, an, w, h):
    n = 5
    u, v = (k.ravel() for k in np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n), indexing="ij"))
    z = .010 * (np.abs(u) * 2) ** 3 * r.uniform(0, 1.6) + .006 * (np.abs(v) * 2) ** 3
    co, s = np.cos(an), np.sin(an)
    P = np.column_stack([c[0] + u * w * co - v * h * s, c[1] + u * w * s + v * h * co, c[2] + z])
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    q = (i * n + j).ravel()
    F = np.column_stack([q, q + n, q + n + 1, q + 1])
    M.junta(P, np.column_stack([u + .5, v + .5]), F, "papel", r.uniform(.36, .46))


# ------------------------------------------------------------------ montanha

def montanha():
    """Paredões escaneados fechando a subida e o fundo do templo."""
    def rocha(nome, x, y, z, g, e, tris, inc=(0, 0)):
        prop(nome, (x + DX, y, z), (*inc, g), e, tris=tris, tinta=r.uniform(.38, .44), obj="fora")
    # a frente dos escaneados olha para -y; g vira para onde ela deve olhar
    olha = lambda x, y, px, py: np.arctan2(py - y, px - x) + np.pi / 2
    for nome, x, y, z, px, py, e, tris in (
            ("mountainside", -21.5, 128, 3.0, -10, 128, 1.45, 14000), ("namaqualand_cliff_02", -22.5, 141, 5.0, -12, 139, 1.05, 14000), ("rock_face_01", -5.2, 131.5, 3.6, -11, 131, 1.25, 7000),
            ("namaqualand_cliff_01", -3.6, 138.5, 5.4, -11, 137, .95, 11000), ("rock_face_02", -16.6, 125.2, 3.6, -11, 128, 1.7, 6000), ("rock_face_01", 8.5, 127.5, 2.4, 3, 121, 1.35, 7000),
            ("namaqualand_cliff_01", -.5, 129.0, 3.4, -4, 123, .95, 11000), ("rock_face_02", 1.5, 116.4, 1.6, 3, 121, 1.5, 6000),
            ("mountainside", -14.5, 184.5, 8.0, -2, 160, 1.9, 16000), ("mountainside", 6.0, 189.0, 8.0, 0, 160, 2.2, 16000), ("namaqualand_cliff_02", 21, 178.5, 7.2, 4, 165, 1.25, 14000),
            ("namaqualand_cliff_01", -18.5, 170, 8.0, -4, 164, 1.25, 11000), ("mountainside", 23.5, 163, 6.4, 6, 158, 1.45, 14000), ("rock_face_01", -13.8, 152.5, 7.6, -4, 154, 1.5, 7000)):
        rocha(nome, x, y, z, olha(x, y, px, py), e, tris)


# ------------------------------------------------------------------ templo

def bloco(M, c, tam, n=4, mat="entulho", tinta=None, **k):
    pedra(M, c, tam, n=n, bruto=k.pop("bruto", .035), lascas=k.pop("lascas", 5), redondo=.12, mat=mat, metros=k.pop("metros", 1.0), tinta=r.uniform(.40, .52) if tinta is None else tinta, **k)


def lajeado(M, x0, x1, y0, y1, z, w=1.05, d=.80, falta=.02):
    """Piso de lajes grandes, gastas, com mato nas juntas; umas afundaram, outras sumiram."""
    y, k = y0, 0
    while y < y1 - .05:
        h = min(d * r.uniform(.85, 1.15), y1 - y)
        if y1 - y - h < .3:
            h = y1 - y
        x = x0 - w * .5 * (k % 2) * r.uniform(.4, 1)
        while x < x1 - .02:
            l = w * r.uniform(.75, 1.35)
            a, b = max(x, x0), min(x + l, x1)
            if b - a > .12 and r.random() > falta:
                inc = r.normal(0, .010, 2)
                e = np.array([[1, 0, inc[0]], [0, 1, inc[1]], [-inc[0], -inc[1], 1]])
                pedra(M, ((a + b) / 2, y + h / 2, z - .07 + r.uniform(-.012, .008)), (b - a - .02, h - .02, .15), eixo=e, n=5, redondo=.12, bruto=.028, lascas=4, mat="laje", metros=1.1, tinta=r.uniform(.36, .48), sem=((2, -1),))
            x += l
        y += h
        k += 1


def degraus(M, x0, x1, y0, y1, z0, z1, n):
    for k in range(n):
        y, z, p = y0 + (y1 - y0) * k / n, z0 + (z1 - z0) * (k + 1) / n, (y1 - y0) / n
        x = x0
        while x < x1 - .05:
            l = min(r.uniform(.8, 1.5), x1 - x)
            if x1 - x - l < .35:
                l = x1 - x
            bloco(M, (x + l / 2, y + p / 2 + .06 + r.uniform(-.015, .015), z - .14 + r.uniform(-.012, .006)), (l - .012, p + .14, .28), n=5, mat="laje", bruto=.03, tinta=r.uniform(.36, .47), sem=((2, -1),))
            x += l


def balaustrada(M, p0, p1, z0, z1=None, falta=(), passo=.36):
    """Pilares, balaústres torneados e corrimão; falta: pedaços (0 a 1) que caíram."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    z1 = z0 if z1 is None else z1
    c = np.linalg.norm(p1 - p0)
    an = np.arctan2(*(p1 - p0)[::-1])
    e = np.array([[np.cos(an), np.sin(an), 0], [-np.sin(an), np.cos(an), 0], [0, 0, 1.0]])
    q = lambda t: np.array([*(p0 + (p1 - p0) * t), z0 + (z1 - z0) * t])
    caiu = lambda t: any(a <= t <= b for a, b in falta)
    for t in (0, 1):
        o = q(t)
        for h, w, a in ((.09, .46, .18), (.52, .36, .74), (.96, .48, .15), (1.06, .30, .10)):
            pedra(M, o + [0, 0, h], (w, w, a), eixo=e, n=5, redondo=.1, bruto=.03, lascas=4, mat="entulho", tinta=r.uniform(.42, .52))
        col(*o[:2], o[2] - .2, o[2] + 1.05, .42, .42, an)
    n = max(1, int(round((c - .5) / passo)))
    for i in range(n):
        t = (.25 + passo / 2 + i * (c - .5) / n) / c
        if caiu(t):
            continue
        torno(M, q(t) + [0, 0, .10], [(.075, 0), (.075, .05), (.045, .09), (.080, .24), (.078, .32), (.042, .50), (.050, .56), (.070, .60), (.070, .66)], "entulho", 9, torto=.05, tinta=r.uniform(.42, .52), metros=.8)
    m = max(1, int(round(c / 1.2)))
    for i in range(m):
        a, b = (i / m) * (1 - .4 / c) + .2 / c, ((i + 1) / m) * (1 - .4 / c) + .2 / c
        if caiu((a + b) / 2):
            continue
        for h, w, k in ((.05, .30, .11), (.83, .30, .13)):
            peca(M, q(a) + [0, 0, h], q(b) + [0, 0, h], w, k, "entulho", chanfro=.025, bruto=.012, torto=.004, tinta=r.uniform(.42, .52), esc=1.0)
        o = (q(a) + q(b)) / 2
        col(*o[:2], o[2] - .2, o[2] + .9, (b - a) * c, .26, an)


def coluna(M, x, y, z, alto, raio=.30, inteira=True):
    pedra(M, (x, y, z + .10), (raio * 2.7, raio * 2.7, .22), n=5, redondo=.1, bruto=.03, lascas=4, mat="entulho", tinta=.46)
    torno(M, (x, y, z + .2), [(raio * 1.25, 0), (raio * 1.25, .06), (raio * 1.05, .13), (raio, .2), (raio * .98, alto * .5), (raio * .92, alto)], "entulho", 20, torto=.03, tinta=.46, metros=1.0)
    if inteira:
        torno(M, (x, y, z + .2 + alto), [(raio * .92, 0), (raio * 1.05, .04), (raio * 1.0, .08), (raio * 1.35, .22)], "entulho", 20, torto=.02, tinta=.46, metros=1.0)
        pedra(M, (x, y, z + alto + .52), (raio * 3.0, raio * 3.0, .20), n=5, redondo=.1, bruto=.03, lascas=4, mat="entulho", tinta=.46)
    else:
        pedra(M, (x, y, z + .2 + alto), (raio * 1.8, raio * 1.8, .32), n=9, redondo=.35, bruto=.16, lascas=9, mat="entulho", tinta=.44)
    for k in range(2):
        col(x, y, z, z + alto + .2, raio * 1.7, raio * 1.7, k * np.pi / 4)


def painel(M, x0, x1, z0, z1, y, coluna_, lado=-1, tinta=.5):
    """Mural pintado: uma das quatro faixas da imagem do afresco, com a beira comida."""
    nx, nz = int((x1 - x0) / .05), int((z1 - z0) / .05)
    u, v = (k.ravel() for k in np.meshgrid(np.linspace(0, 1, nx + 1), np.linspace(0, 1, nz + 1), indexing="ij"))
    P = np.column_stack([x0 + (x1 - x0) * u, y + 0 * u, z0 + (z1 - z0) * v])
    P[:, 1] += ruido(P, .7, 81, 2) * .010
    s = u if lado < 0 else 1 - u
    U = np.column_stack([(coluna_ + .012 + .976 * s) / 4, .006 + .988 * v])
    i, j = np.meshgrid(np.arange(nx), np.arange(nz), indexing="ij")
    q = (i * (nz + 1) + j).ravel()
    F = np.column_stack([q, q + nz + 1, q + nz + 2, q + 1])
    c = np.column_stack([u, v, u * 0])[F].mean(1)
    borda = np.minimum(np.minimum(c[:, 0], 1 - c[:, 0]) * (x1 - x0), np.minimum(c[:, 1], 1 - c[:, 1]) * (z1 - z0))
    F = F[borda + ruido(P[F].mean(1), .22, 82 + coluna_, 3) * .10 > .03]
    M.junta(P, U, F if lado < 0 else F[:, ::-1], "afresco", tinta)


def reboco(M, x0, x1, z0, z1, y, lado, semente, quanto=.0, furos=()):
    """Manchas de reboco velho sobre a pedra."""
    alt = base.altura("rough_plaster_broken")

    def desl(P, U):
        return .010 + base.amostra(alt, U[:, 0], U[:, 1]) * .016 + ruido(P, .6, 12, 2) * .010
    falha = lambda P, d: ruido(P, .9, semente, 3) + .3 * ruido(P, .16, semente + 1, 2) < quanto
    grade(M, (x0, y, z0), (1, 0, 0), (0, 0, 1), int((x1 - x0) / .07), int((z1 - z0) / .07), x1 - x0, z1 - z0, "caiado", desl, 1.5, (semente * .13, .1), furos, lambda P, U: .46 + ruido(P, .6, 18, 3) * .10, falha, vira=lado > 0)


def hera(M, x, y, z, w, h, normal, n, semente):
    """Hera que desce da cornija: folhas pequenas de duas faces, mais densas em cima."""
    q = np.random.default_rng(semente)
    normal = np.asarray(normal, float)
    t = np.array([-normal[1], normal[0], 0])
    cipos = q.uniform(-.5, .5, max(3, int(w * 3)))
    for c in cipos:
        l = h * q.uniform(.35, 1.0)
        cano(M, [np.array([x, y, z]) + t * (c * w + .10 * np.sin(s * 5 + c * 9)) + normal * (.03 + .02 * np.sin(s * 9)) - [0, 0, s * l] for s in np.linspace(0, 1, 7)], [.010, .009, .008, .007, .006, .005, .003], "carvalho", 5, .30, metros=.4, liso=2)
    V, U, F, tt = [], [], [], []
    for k in range(n):
        c = q.choice(cipos)
        s = q.random() ** 1.6
        o = np.array([x, y, z]) + t * (c * w + .10 * np.sin(s * 5 + c * 9) + q.normal(0, .11)) + normal * (.05 + q.uniform(0, .10)) - [0, 0, s * h * q.uniform(.4, 1.0)]
        a = q.uniform(-.9, .9) - np.pi / 2
        d = t * np.cos(a) + np.array([0, 0, 1.0]) * np.sin(a) + normal * q.uniform(.1, .5)
        d /= np.linalg.norm(d)
        l = np.cross(normal, d) + normal * q.uniform(-.3, .3)
        l /= np.linalg.norm(l)
        e = q.uniform(.05, .095)
        b = len(V)
        for p in ((0, 0), (.45, .42), (.55, .12), (1.0, 0), (.55, -.12), (.45, -.42)):
            V.append(o + d * p[0] * e + l * p[1] * e)
            U.append((.3 + p[0] * .06 + (k % 7) * .09, .3 + p[1] * .06 + (k % 5) * .11))
        F += [(b, b + 1, b + 2, b + 3), (b, b + 3, b + 4, b + 5)]
        tt += [q.uniform(.34, .60)] * 6
    F = np.array(F)
    for f in (F, F[:, ::-1]):
        M.junta(np.array(V), np.array(U), f, "hera", np.array(tt))


def telhado(M):
    """Telhado de ardósia sobre caibros: dois pedaços inteiros e o meio desabado."""
    cx, cy = TEMPLO
    viga = lambda *a, **k: peca(*a, passo=.24, **k)
    a, b = NAVE[0] / 2, NAVE[1] / 2
    beira, cume = ALTO_TEMPLO + 4.75, ALTO_TEMPLO + 7.55
    com = b + .45
    c = np.hypot(com, cume - beira)
    limite = lambda s, lado, k: ruido(np.array([[s, k * 7.0, lado * 3.0]]), .9, 91, 2)[0] * 1.1
    for lado in (-1, 1):
        d = np.array([0, lado * com, -(cume - beira)]) / c
        n = np.array([0, lado * (cume - beira), com]) / c
        q = lambda x, s, h=0.0: np.array([cx + x, cy, cume]) + d * s + n * h
        # terças (ao comprido) e caibros
        for s in (.12, c * .38, c * .72, c - .25):
            viga(M, q(-a + .1, s, -.18), q(-.9 + r.uniform(-.5, .5), s, -.18), .17, .20, cima=n, chanfro=.022, bruto=.014, torto=.03, tinta=.30, quebra=(0, .45))
            viga(M, q(2.3 + r.uniform(-.5, .5), s, -.18), q(a - .1, s, -.18), .17, .20, cima=n, chanfro=.022, bruto=.014, torto=.03, tinta=.30, quebra=(.45, 0))
        for x in np.arange(-a + .25, a, .52):
            if -1.0 < x < 2.2:
                continue
            solto = -2.3 < x < 3.6
            s0, s1 = (r.uniform(.0, .5), c - r.uniform(0, 1.3)) if solto else (0, c)
            viga(M, q(x + r.uniform(-.03, .03), s0, -.03), q(x + r.uniform(-.06, .06) * (1 + solto), s1, -.03), .10, .13, cima=n, chanfro=.016, bruto=.011, torto=.025, tinta=.30, quebra=(.05 + .15 * solto, .03 + .30 * solto))
        for s in np.arange(.25, c, .55):        # ripas que sobraram depois das telhas
            viga(M, q(-3.6, s, .045), q(-1.5 + limite(s, lado, 1) * .8, s, .045), .055, .035, cima=n, chanfro=.006, bruto=.006, torto=.02, tinta=.32, nx=1, ny=1, quebra=(0, .25))
            viga(M, q(2.8 + limite(s, lado, 2) * .8, s, .045), q(4.6, s, .045), .055, .035, cima=n, chanfro=.006, bruto=.006, torto=.02, tinta=.32, nx=1, ny=1, quebra=(.25, 0))
        # telhas, uma a uma
        passo = .30
        for k in range(int(c / passo) + 1):
            s = c + .06 - k * passo
            esq, dir_ = -2.75 + limite(s, lado, 3), 4.05 + limite(s, lado, 4)
            x = -a - .05 - .17 * (k % 2)
            while x < a + .05:
                w = r.uniform(.28, .38)
                m = x + w / 2
                if (m < esq or m > dir_) and r.random() > .035:
                    solta = min(abs(m - esq), abs(m - dir_)) < .5
                    telha(M, q(m, s, .085 + r.uniform(0, .008)), np.array([1.0, 0, 0]), -d, n, w - .012, .47, r.normal(0, .02) + (r.normal(0, .12) if solta else 0), .05 * solta * r.random())
                x += w
        # cumeeira
    for x0, x1 in ((-a, -2.9), (4.3, a)):
        x = x0
        while x < x1:
            for lado in (-1, 1):
                d = np.array([0, lado * com, -(cume - beira)]) / c
                n = np.array([0, lado * (cume - beira), com]) / c
                telha(M, np.array([cx + x + .22, cy, cume + .10]) + d * .24 + n * .06, np.array([1.0, 0, 0]), -d, n, .42, .27, r.normal(0, .02), 0)
            x += .43
    # tesouras
    for x, quebrada in ((-5.6, 0), (-2.7, 0), (3.9, 1), (6.2, 0)):
        x += cx
        y0, y1 = cy - b, cy + b
        viga(M, (x, y0, beira - .05), (x, y1 if not quebrada else cy + .8, beira - .05 - .4 * quebrada), .24, .28, chanfro=.03, bruto=.016, torto=.04, tinta=.28, quebra=(0, .5 * quebrada))
        viga(M, (x, cy, beira + .05), (x, cy, cume - .25), .20, .20, chanfro=.03, bruto=.014, tinta=.28)
        for lado in (-1, 1):
            viga(M, (x, cy + lado * (b - .15), beira + .08), (x, cy + lado * .10, cume - .22), .20, .24, chanfro=.03, bruto=.014, torto=.03, tinta=.28)
            viga(M, (x, cy + lado * .1, beira + .35), (x, cy + lado * b * .52, beira + (cume - beira) * .46), .14, .16, chanfro=.02, bruto=.012, tinta=.28)
    # vigas que desabaram dentro
    for p, q, w in (((-1.6, -2.4, 3.4), (.9, 1.5, .18), .22), ((2.6, 1.8, 3.0), (-.2, -2.0, .20), .20), ((.2, 3.2, 3.3), (1.9, -.6, .12), .18), ((-1.9, 1.2, .16), (1.6, 2.6, .22), .20), ((2.9, -2.9, 2.6), (.6, -3.6, .10), .16)):
        viga(M, (cx + p[0], cy + p[1], ALTO_TEMPLO + p[2]), (cx + q[0], cy + q[1], ALTO_TEMPLO + q[2]), w, w * 1.15, chanfro=.03, bruto=.016, torto=.05, tinta=.27, quebra=(.30, .10))


def telha(M, c, ex, ey, n, w, h, gira, abre):
    """Uma ardósia: lâmina fina com a ponta de baixo lascada. ey aponta para a cumeeira."""
    co, s = np.cos(gira), np.sin(gira)
    x, y = ex * co + ey * s, ey * co - ex * s
    e = .020
    pontos = [(-w / 2, 0), (-w * .18, r.uniform(-.018, .012)), (w * .2, r.uniform(-.018, .012)), (w / 2, 0), (w / 2, h), (-w / 2, h)]
    V = [c + x * a + y * b + n * (.026 * (1 - b / h) + abre) for a, b in pontos]
    V += [v - n * e for v in V]
    o = r.uniform(0, 1, 2)
    U = [(o[0] + a, o[1] + b) for a, b in pontos] * 2
    F = np.array([(0, 1, 2, 3), (0, 3, 4, 5), (6, 7, 1, 0), (7, 8, 2, 1), (8, 9, 3, 2), (9, 10, 4, 3), (11, 6, 0, 5), (9, 8, 7, 6), (11, 10, 9, 6)])
    if np.dot(np.cross(x, y), n) < 0:
        F = F[:, ::-1]
    M.junta(np.array(V), np.array(U), F, "ardosia", r.uniform(.34, .58))


def templo(M, D):
    """A casa dos magos de luz, copiada da imagem do Guilherme. M: pedra e telhado; D: pinturas, hera e miudezas."""
    cx, cy = TEMPLO
    z = ALTO_TEMPLO
    a, b, h = NAVE[0] / 2, NAVE[1] / 2, 4.35
    yf, yb = cy - b, cy + b
    s = lambda x: x + a                     # da posição em x para metros ao longo da parede
    portas = ((-6.0, -4.7), (5.2, 6.5))

    def frente(q):
        k = ruido(np.array([[q, 3.3, 0]]), .5, 95, 2)[0]
        return float(np.clip(np.interp(q, [0, 5.9, 6.2, 6.8, 7.3, 9.6, 10.0, 10.5, 11.0, 16], [h, h, 3.3, 2.1, .45, .35, 1.6, 2.9, h, h]) + k * .35 * (5.9 < q < 11.0), .05, h))

    def fundo(q):
        k = ruido(np.array([[q, 8.3, 0]]), .6, 96, 2)[0]
        return float(np.clip(np.interp(q, [0, 6.4, 7.6, 9.4, 10.6, 16], [h, h, 3.5, 3.3, h, h]) + k * .4 * (6.4 < q < 10.6), .05, h))
    empena = lambda q: h + 3.05 * (1 - abs(q / (2 * b) - .5) * 2)
    k = dict(esp=.55, tinta=.46, pedras=True, malha=.10)
    A.muro(M, (cx - a, yf), (cx + a, yf), frente, furos=[(s(x0), s(x1), -.5, 2.65) for x0, x1 in portas], **k)
    A.muro(M, (cx - a, yb), (cx + a, yb), fundo, **k)
    k["pedras"] = False
    janelas = ((1.5, 2.3, 1.15, 3.0), (5.7, 6.5, 1.15, 3.0), (3.55, 4.45, 4.95, 5.85))
    A.muro(M, (cx - a, yf), (cx - a, yb), empena, furos=janelas, **k)
    A.muro(M, (cx + a, yf), (cx + a, yb), empena, furos=janelas, **k)
    for x in (cx - a, cx + a):              # aros de pedra das janelas, em arco, e o olho da empena
        for y0, y1, z0, z1 in janelas[:2]:
            m, w = yf + (y0 + y1) / 2, (y1 - y0) / 2
            for q in np.arange(z0, z1 - .15, .30):
                for f in (-1, 1):
                    bloco(M, (x, m + f * (w + .10), z + q + .15), (.66, .22, .30))
            for an in np.linspace(.15, np.pi - .15, 7):
                bloco(M, (x, m + (w + .12) * np.cos(an), z + z1 - .05 + (w + .10) * np.sin(an) * .75), (.66, .24, .20), eixo=np.array([[1, 0, 0], [0, np.sin(an), -np.cos(an)], [0, np.cos(an), np.sin(an)]]))
            bloco(M, (x, m, z + z0 - .07), (.76, 2 * w + .5, .15))
        for an in np.linspace(0, 2 * np.pi, 15)[:-1]:
            bloco(M, (x, cy + .56 * np.cos(an), z + 5.4 + .56 * np.sin(an)), (.68, .20, .25), eixo=np.array([[1, 0, 0], [0, np.sin(an), -np.cos(an)], [0, np.cos(an), np.sin(an)]]))
    # cunhais: blocos grandes alternados nas quinas
    for x in (cx - a, cx + a):
        for y, f in ((yf, -1), (yb, 1)):
            q, n = 0.0, 0
            while q < h - .1:
                t = min(r.uniform(.32, .40), h - q)
                lx, ly = (.95, .62) if n % 2 else (.66, .92)
                bloco(M, (x - np.sign(x - cx) * (lx / 2 - .34), y - f * (ly / 2 - .34), z + q + t / 2), (lx, ly, t - .012), n=6)
                q += t
                n += 1
    # cornija: três fiadas; quebra junto com a parede
    for w, t, q in ((.74, .20, h + .08), (.92, .16, h + .27), (1.10, .13, h + .42)):
        for y, trechos in ((yf, ((-a - .12, -2.1), (3.05, a + .12))), (yb, ((-a - .12, -1.5), (2.7, a + .12)))):
            for x0, x1 in trechos:
                n = int(np.ceil((x1 - x0) / 1.5))
                for i in range(n):
                    x = np.linspace(x0, x1, n + 1)
                    f = .12 * (i == n - 1 and x1 < a) + .12 * (i == 0 and x0 > -a)
                    peca(M, (cx + x[i] + .006 + f * r.random(), y, z + q), (cx + x[i + 1] - .006 - f * r.random(), y, z + q), w, t, "entulho", chanfro=.03, bruto=.014, torto=.004, tinta=r.uniform(.42, .52), esc=1.1, quebra=(f, f))
        for x in (cx - a, cx + a):
            for i in range(6):
                y = np.linspace(yf - .12, yb + .12, 7)
                peca(M, (x, y[i] + .006, z + q), (x, y[i + 1] - .006, z + q), w - .10, t, "entulho", chanfro=.03, bruto=.014, torto=.004, tinta=r.uniform(.42, .52), esc=1.1)
    # capeamento das empenas e os dois remates
    for x in (cx - a, cx + a):
        for f in (-1, 1):
            p0, p1 = np.array([x, cy + f * (b + .50), z + h + .42]), np.array([x, cy, z + h + 3.42])
            for i in range(5):
                q0, q1 = p0 + (p1 - p0) * i / 5, p0 + (p1 - p0) * (i + 1) / 5
                peca(M, q0 + (p1 - p0) * .002, q1 - (p1 - p0) * .002, .86, .24, "entulho", chanfro=.035, bruto=.016, torto=.005, tinta=r.uniform(.42, .52), esc=1.1)
        bloco(M, (x, cy, z + h + 3.62), (.95, .75, .55), n=6)
    # molduras das portas
    for x0, x1 in portas:
        for x in (x0 - .13, x1 + .13):
            for q in range(4):
                bloco(M, (cx + x, yf - .02, z + .33 + .66 * q), (.27, .72, .655), n=5)
        bloco(M, (cx + (x0 + x1) / 2, yf - .02, z + 2.80), (x1 - x0 + .56, .74, .32), n=7)
        for w, t, q in ((.86, .11, 3.01), (.98, .10, 3.11)):
            peca(M, (cx + x0 - .40, yf - .04, z + q), (cx + x1 + .40, yf - .04, z + q), w, t, "entulho", chanfro=.025, bruto=.012, torto=.004, tinta=.48, esc=1.1)
        bloco(M, (cx + (x0 + x1) / 2, yf, z - .03), (x1 - x0 + .3, .85, .16), n=6, mat="laje")
    # meia coluna no lado do rombo, como na imagem
    for x, q in ((-1.75, 2.6), (2.15, 2.2)):
        t = 0.0
        while t < q:
            e = r.uniform(.42, .58)
            bloco(M, (cx + x, yf - .05, z + t + e / 2), (.44, .80, e - .01), n=6)
            t += e
        bloco(M, (cx + x, yf - .05, z + q + .10), (.62, .95, .22), n=6)
    # chão: pátio, bordas, escada, varanda e nave
    lajeado(M, cx - 8.4, cx + 8.4, ESCADA[1], yf - .28, z, .95, .74)
    lajeado(M, cx - a + .3, cx + a - .3, yf + .28, yb - .28, z, 1.2, .95, falta=.05)
    degraus(M, cx - 5.4, cx + 5.4, *ESCADA, ALTO_PATIO, z, 5)
    for f in (-1, 1):                       # muro de arrimo da varanda dos dois lados da escada
        A.muro(M, (cx + f * 5.6, ESCADA[1] - .1), (cx + f * 8.6, ESCADA[1] - .1), lambda q: z - ALTO_PATIO + .32, esp=.5, base_=-.35, malha=.10, chao_=ALTO_PATIO, pedras=False)
        balaustrada(M, (cx + f * 5.65, ESCADA[0] + .05), (cx + f * 5.65, ESCADA[1] + .10), ALTO_PATIO + .10, z + .04, ((.55, .72),) if f > 0 else ())
        balaustrada(M, (cx + f * 5.65, ESCADA[1] + .10), (cx + f * 8.5, ESCADA[1] + .10), z, None, ((.35, .75),) if f > 0 else ())
        col(cx + f * 7.2, ESCADA[1] - .05, ALTO_PATIO - .3, z + .02, 3.0, .5)
    coluna(M, cx - 2.9, 167.0, z, 1.15, .32, False)
    coluna(M, cx + 3.6, 167.0, z, .70, .32, False)
    for x, y, q, i in ((-4.4, -1.1, 3.6, 1), (-4.4, 1.5, 3.6, 1), (4.7, 1.5, 3.6, 1), (4.7, -1.1, 1.7, 0), (-1.5, 1.5, 1.2, 0)):
        coluna(M, cx + x, cy + y, z, q, .27, bool(i))
    # paredes soltas em volta, como na imagem
    A.muro(M, (cx + 9.8, 163.6), (cx + 9.4, 168.4), A.quebrado([.7, 2.4, 3.3, 2.0, .6], 4.8, 97), esp=.6, chao_=z - .4, malha=.10)
    patio(M)
    # o que caiu: para fora, porque a parede foi derrubada por dentro
    for x, y, q, n in ((.4, yf - .9, 1.7, 46), (1.6, yf - 2.2, 1.5, 26), (-.8, yf + 1.2, 1.2, 14), (9.5, 169.4, .9, 14), (-9.2, 170.2, 1.3, 18), (8.0, 150.6, .9, 10)):
        entulho(M, cx + x, y, q, n)
    telhado(M)
    # pinturas: o do cajado à esquerda, o encapuzado à direita; dentro, o círculo dos sete e o que se perdeu
    y = yf - .30
    reboco(D, cx - 4.4, cx - 2.0, z + .2, z + h - .1, y - .03, -1, 101, -.42)
    reboco(D, cx + 2.75, cx + 4.95, z + .2, z + h - .1, y - .03, -1, 104, -.42)
    reboco(D, cx - 7.4, cx - 6.4, z + .9, z + h - .1, y - .01, -1, 107, -.02)
    painel(D, cx - 3.95, cx - 2.45, z + .55, z + 3.55, y - .085, 0)
    painel(D, cx + 3.10, cx + 4.60, z + .55, z + 3.55, y - .085, 1)
    y = yb - .30
    reboco(D, cx - 6.9, cx - .6, z + .1, z + h - .1, y - .02, -1, 110, -.30)
    reboco(D, cx + 1.9, cx + 6.9, z + .1, z + h - .1, y - .02, -1, 113, -.15)
    painel(D, cx - 3.65, cx - 1.95, z + .35, z + 3.75, y - .08, 3)
    painel(D, cx + 2.60, cx + 4.10, z + .55, z + 3.55, y - .08, 2)
    # altar baixo diante do círculo
    x = cx - 2.8
    for t, w, e, d in ((.14, 1.7, .28, .75), (.50, 1.35, .46, .55), (.79, 1.65, .16, .72)):
        bloco(M, (x, yb - .85, z + t), (w, d, e), n=7)
    col(x, yb - .85, z, z + .88, 1.65, .72)
    ALTAR.append((x, yb - .85, z + .87))
    # hera
    for x, w, q, n, e in ((-6.9, 1.6, 2.6, 420, 1), (-3.2, 1.9, 1.3, 330, 2), (-2.2, .9, 2.1, 260, 3), (3.4, 1.2, 1.2, 230, 4), (7.2, 1.4, 2.4, 380, 5)):
        hera(D, cx + x, yf - .42, z + h + .25, w, q, (0, -1, 0), n, e)
    for y, w, q, n, e in ((yf + 1.0, 1.4, 2.8, 320, 6), (yf + 4.2, 1.8, 2.2, 340, 7), (yf + 6.8, 1.2, 3.0, 300, 8)):
        hera(D, cx - a - .38, y, z + h + .25, w, q, (-1, 0, 0), n, e)
    hera(D, cx + 9.25, 166.0, z + 2.7, 2.2, 1.9, (-1, 0, 0), 330, 9)


def patio(M):
    """O pátio diante da escada: lajes, muretas e o que se partiu. montanha.py põe outro, maior, no lugar deste."""
    cx, cy = TEMPLO
    z = ALTO_TEMPLO
    lajeado(M, cx - 9.1, cx + 9.1, PATIO[1] - 6.5, ESCADA[0], ALTO_PATIO, falta=.035)
    degraus(M, cx - 9.0, cx + 9.0, PATIO[1] - 7.5, PATIO[1] - 6.5, ALTO_PATIO - .34, ALTO_PATIO, 2)
    balaustrada(M, (cx + 9.2, 151.2), (cx + 9.2, 156.6), ALTO_PATIO, None, ((.0, .02),))
    balaustrada(M, (cx + 9.2, 156.6), (cx + 9.2, 162.4), ALTO_PATIO, None, ((.42, .70),))
    balaustrada(M, (cx - 9.2, 157.6), (cx - 9.2, 162.6), ALTO_PATIO, None, ((.10, .55),))
    # pedestal quebrado na quina do pátio e colunas partidas no alto da escada
    for x, y, q in ((-9.0, 150.6, 1.05), (-6.4, 163.0, .0)):
        if q:
            for t, w, e in ((.12, .86, .26), (.56, .66, .66), (.96, .80, .18)):
                bloco(M, (cx + x, y, ALTO_PATIO + t), (w, w, e), n=6)
            col(cx + x, y, ALTO_PATIO - .4, ALTO_PATIO + 1.0, .8, .8)
    # tambor caído no pátio
    for x, y, an, l in ((6.6, 160.9, .5, 1.1), (7.6, 159.6, 1.9, .7)):
        v = np.array([np.cos(an), np.sin(an)]) * l / 2
        q = np.array([cx + x, y])
        cano(M, [(*(q - v), ALTO_PATIO + .27), (*q, ALTO_PATIO + .28), (*(q + v), ALTO_PATIO + .27)], [.30, .305, .30], "entulho", 18, .46, metros=1.0, liso=3)
        col(*q, ALTO_PATIO - .1, ALTO_PATIO + .55, l, .55, an)
    A.muro(M, (cx - 12.2, 149.2), (cx - 9.7, 149.4), A.quebrado([.5, 1.1, .8], 2.5, 98), esp=.6, malha=.10)
    A.muro(M, (cx + 6.4, 148.4), (cx + 10.6, 148.9), A.quebrado([.4, 1.0, 1.3, .7], 4.2, 99), esp=.6, malha=.10)


ALTAR = []


def entulho(M, cx, cy, raio, n, tam=(.16, .46)):
    """Pedras caídas em monte: altas no meio, espalhadas na beira."""
    for k in range(n):
        q = raio * np.sqrt(r.random())
        an, g = r.uniform(0, 6.28), r.uniform(0, 3.1)
        x, y = cx + q * np.cos(an), cy + q * np.sin(an)
        t = r.uniform(*tam) * (1 - .35 * q / raio)
        e = np.array([[np.cos(g), np.sin(g), r.normal(0, .25)], [-np.sin(g), np.cos(g), r.normal(0, .25)], [0, 0, 1.0]])
        pedra(M, (x, y, Z(x, y) + t * .22 + (1 - q / raio) ** 1.5 * r.uniform(0, .42)), (t * 1.4, t, t * .8), eixo=e, bruto=.06, lascas=7, redondo=.15, n=5, mat="entulho", tinta=r.uniform(.38, .52))
    col(cx, cy, Z(cx, cy) - .2, Z(cx, cy) + .40, raio * .9, raio * .7)


# ------------------------------------------------------------------ plantas

def tufo(k, qual):
    """Molde de capim alto ou junco: lâminas em pé, de duas faces, que nascem na origem."""
    q = np.random.default_rng(40 + k + 10 * (qual == "junco"))
    M = Malha()
    alto, n, mat, abre = (1.0, 30, "capim", .30) if qual == "capim" else (1.55, 17, "junco", .13)
    for _ in range(n):
        a, d = q.uniform(0, 6.28), abs(q.normal(0, .10))
        o = np.array([d * np.cos(a), d * np.sin(a), -.04])
        b = q.uniform(0, 6.28)
        rumo = np.array([np.cos(b), np.sin(b), 0])
        l = np.array([-np.sin(b), np.cos(b), 0])
        h, w, cai = alto * q.uniform(.55, 1.1), q.uniform(.006, .012), abre * q.uniform(.3, 1.4)
        s = np.linspace(0, 1, 5)
        P = o + np.outer(s * h, [0, 0, 1.0]) + np.outer(cai * s ** 2.2, rumo)
        larg = w * (1 - .85 * s)
        V = np.vstack([P - np.outer(larg, l), P + np.outer(larg, l)])
        i = np.arange(4)
        F = np.column_stack([i, i + 5, i + 6, i + 1])
        x = q.uniform(0, 1)
        M.junta(V, np.column_stack([np.repeat([x, x + .03], 5), np.tile(s * h / .9, 2)]), F, mat, np.tile(.34 + .22 * s, 2) * q.uniform(.8, 1.25))
        if qual == "junco" and q.random() < .35:          # a espiga escura do junco
            cano(M, [P[3], P[3] + [0, 0, .07], P[3] + [0, 0, .14]], [.010, .013, .008], "carvalho", 5, .30, metros=.3, liso=1)
    return M.objeto("tufo_%d" % k)


def espalha():
    """Árvores de perto (malha), árvores de longe (cartão) e plantas rasteiras, como em arredores.py."""
    q = np.random.default_rng(88)
    n = 60000
    y = q.uniform(-18, 200, n)
    x = CURVA[np.abs(CURVA[None, ::8, 1] - y[:, None]).argmin(1) * 8, 0] + q.uniform(-34, 34, n)
    m = (y > 46) & (y < 98) & (q.random(n) < .45)
    x[m] = q.uniform(LAGO[0] - 26, LAGO[0] + 34, m.sum())
    f, dl = fora(x, y), longe_lago(x, y)
    ok = (f > .7) & (dl > 1.0) & (retangulo(x, y, CABANA, 3.6, 3.0) > 1.0) & (retangulo(x, y, TEMPLO, 9.2, 5.2) > 1.2) & (retangulo(x, y, PATIO, 10.0, 8.2) > .6) & (np.hypot(x - ACAMPAMENTO[0] - 3.4, y - ACAMPAMENTO[1] - 2.2) > 5.6)
    x, y, f, dl = x[ok], y[ok], f[ok], dl[ok]
    f = np.minimum(f, np.maximum(dl, .7))
    celulas, perto, longe = {}, [], []
    for i in range(len(x)):
        if T.livre(x[i], y[i], .9):
            continue
        md = 1.75 + min(f[i], 9) * .11
        c = (int(x[i] // 3), int(y[i] // 3))
        if any((a - x[i]) ** 2 + (b - y[i]) ** 2 < md * md for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in celulas.get((c[0] + u, c[1] + v), ())):
            continue
        celulas.setdefault(c, []).append((x[i], y[i]))
        # na subida o bosque rareia e os pinheiros são menores
        rala = float(suave(120, 140, y[i]))
        if q.random() < .45 * rala:
            continue
        if f[i] < 7.0:
            perto.append((x[i], y[i], 0, q.uniform(.75, 1.2) * (1 - .22 * rala), q.uniform(0, 6.28), int(q.integers(3))))
        else:
            longe.append((x[i], y[i], 0, q.uniform(9, 15), q.uniform(0, 3.14), int(q.integers(2))))
    perto, longe = np.array(perto), np.array(longe)
    perto[:, 2], longe[:, 2] = terreno(perto[:, 0], perto[:, 1]) - .05, terreno(longe[:, 0], longe[:, 1]) - .15
    return perto, longe, np.concatenate([em_pe(plantas(q)), em_pe(np.column_stack([perto[:, :3], perto[:, 3:5], perto[:, 5] + 100, np.full(len(perto), .5)])), fecha_mata(q, perto)])


def em_pe(l):
    """De x, y, z, tamanho, giro, molde e tinta para a linha de cópia: molde, posição, três eixos e tinta, já nos eixos do Godot."""
    co, s, o, e = np.cos(l[:, 4]), np.sin(l[:, 4]), l[:, 0] * 0, l[:, 3]
    return np.column_stack([l[:, 5], l[:, 0], l[:, 2], -l[:, 1], co * e, o, -s * e, o, e, o, s * e, o, co * e, l[:, 6] / .5])


def deitado(p, cima, gira, e, molde, tinta):
    """Linha de cópia de um arbusto cujo topo aponta para `cima` (eixos do Godot)."""
    c = np.asarray(cima, float) / np.linalg.norm(cima)
    x = np.cross(c, [0, 0, 1.0] if abs(c[2]) < .9 else [1.0, 0, 0])
    x /= np.linalg.norm(x)
    x = x * np.cos(gira) + np.cross(c, x) * np.sin(gira)
    z = np.cross(x, c)
    e = np.broadcast_to(np.asarray(e, float), (3,))
    return [molde, *p, *(x * e[0]), *(c * e[1]), *(z * e[2]), tinta]


ABERTO = []                 # de onde as cenas filmam (x, y, raio): sem mato na frente


def fecha_mata(q, arvores):
    """O mato fecha dos dois lados da trilha e galhos com folhas se debruçam por cima (moldes 48 a 51, os arbustos de arredores)."""
    caixas = np.array([(*c[0][:2], max(c[1][:2]) / 2 + .7) for c in A.COL])

    def limpa(x, y, f):
        """Onde o mato alto pode ficar: fora do campo, da água, das construções e do que se examina."""
        ok = (longe_lago(x, y) > 1.3) & (retangulo(x, y, PATIO, 10.5, 8.6) > .5) & (retangulo(x, y, TEMPLO, 9.4, 6.0) > .8)
        ok &= (np.hypot(x - CAMPO[0], y - CAMPO[1]) > 12.2) | (f > 1.9)
        for a, b, c in list(caixas) + ABERTO:
            ok &= np.hypot(x - a, y - b) > c
        return ok & np.array([not T.livre(u, v, .1) for u, v in zip(x, y)], bool)
    n, l = 30000, []
    i = q.integers(0, len(CURVA), n)
    x, y = CURVA[i, 0] + q.uniform(-13, 13, n), CURVA[i, 1] + q.uniform(-6, 6, n)
    f = fora(x, y)
    ok = (f > .55) & (f < 3.4) & (q.random(n) > .72 * suave(117, 134, y))
    x, y, f = x[ok], y[ok], f[ok]
    ok = limpa(x, y, f)
    x, y, f = x[ok], y[ok], f[ok]
    z, postos = terreno(x, y), {}
    for k in range(len(x)):
        c = (int(x[k]), int(y[k]))
        if any((a - x[k]) ** 2 + (b - y[k]) ** 2 < .95 for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in postos.get((c[0] + u, c[1] + v), ())):
            continue
        postos.setdefault(c, []).append((x[k], y[k]))
        e = np.interp(suave(.5, 2.2, f[k]), [0, 1], [.62, 1.55]) * q.uniform(.8, 1.25)
        inc = q.uniform(-.14, .14, 2)
        l.append(deitado((x[k], z[k] - .10, -y[k]), (inc[0], 1, inc[1]), q.uniform(0, 6.28), (e, e * q.uniform(.9, 1.25), e), 48 + q.integers(4), q.uniform(1.1, 1.9)))
    # aveleiras: arbustos altos inclinados que fecham a trilha como um túnel
    pts = []
    for i in range(48, 700, 14):
        for _ in range(2):
            lado = 1 if (i // 14) % 2 else -1
            pts.append((*(T.lado(i, lado * q.uniform(2.5, 3.3)) + T.t[i] * q.uniform(-.8, .8)), i, lado))
    pts = np.array(pts)
    ok = (fora(pts[:, 0], pts[:, 1]) > .5) & (pts[:, 1] < 119)
    ok &= limpa(pts[:, 0], pts[:, 1], np.zeros(len(pts)))
    for x_, y_, i, lado in pts[ok]:
        t = T.t[int(i)]
        n = np.array([-t[1], t[0]]) * lado          # para fora da trilha
        c = np.array([0, 0, 1.0]) - np.array([*n, 0]) * q.uniform(.22, .50) + np.array([*t, 0]) * q.uniform(-.15, .15)
        l.append(deitado((x_, Z(x_, y_) - .15, -y_), (c[0], c[2], -c[1]), q.uniform(0, 6.28), q.uniform(1.75, 2.35), 48 + q.integers(4), q.uniform(1.1, 1.9)))
    f, dl = fora(arvores[:, 0], arvores[:, 1]), longe_lago(arvores[:, 0], arvores[:, 1])
    for (x_, y_, z_, *_), f_, d_ in zip(arvores, f, dl):
        if not 0 < f_ < 2.6 or y_ > 122 or np.hypot(x_ - CAMPO[0], y_ - CAMPO[1]) < 13.5:
            continue
        rumo = CURVA[np.hypot(*(CURVA - [x_, y_]).T).argmin()] - [x_, y_]
        for _ in range(4):                      # o arbusto deitado vira um galho: a ponta aponta para a trilha e pende
            a = np.arctan2(rumo[1], rumo[0]) + q.uniform(-.9, .9)
            l.append(deitado((x_, z_ + q.uniform(2.7, 4.6), -y_), (np.cos(a), q.uniform(-.10, .28), -np.sin(a)), q.uniform(0, 6.28), q.uniform(1.0, 1.55), 48 + q.integers(4), q.uniform(1.1, 1.9)))
    return np.array(l, float)


def grava_copias(pasta, l):
    """Agrupa as cópias por molde e quadrado do mapa, na ordem que o MultiMesh do Godot lê direto (12 números de posição e 4 de cor).
    Dentro do grupo a ordem é sorteada: o modo leve usa só o começo de cada um."""
    lado = np.where(l[:, 0] >= 100, 16.0, 8.0)
    c = np.floor(l[:, [1, 3]] / lado[:, None]).astype(int)
    o = np.lexsort((np.random.default_rng(3).random(len(l)), c[:, 1], c[:, 0], l[:, 0]))
    l, c, lado = l[o], c[o], lado[o]
    meio = (c + .5) * lado[:, None]
    m = np.ones((len(l), 16), np.float32)
    for k in range(3):                          # linha k da matriz: x, y e z de cada eixo e a posição
        m[:, k * 4:k * 4 + 3] = l[:, [4 + k, 7 + k, 10 + k]]
    m[:, 3], m[:, 7], m[:, 11], m[:, 15] = l[:, 1] - meio[:, 0], l[:, 2], l[:, 3] - meio[:, 1], l[:, 13]
    m.astype("<f4").tofile(os.path.join(pasta, "copias.dat"))
    _, ini, n = np.unique(np.column_stack([l[:, 0], c]), axis=0, return_index=True, return_counts=True)
    return [[int(l[i, 0]), float(meio[i, 0]), float(meio[i, 1]), int(k)] for i, k in sorted(zip(ini, n))]


def plantas(q):
    """Linhas x, y, z, tamanho, giro, molde e tinta. Moldes 0 a 39 são os de arredores.py; 40 a 43 capim alto, 44 a 47 junco."""
    n = 150000
    i = q.integers(0, len(CURVA), n)
    x, y = (CURVA[i] + q.normal(0, 3.4, (n, 2))).T
    f, dl, t = fora(x, y), longe_lago(x, y), mistura_trilha(x, y)
    P = np.column_stack([x, y, x * 0])
    no_campo = np.hypot(x - CAMPO[0], y - CAMPO[1]) < 11.5
    pedra_ = (retangulo(x, y, CABANA, 3.0, 2.3) < .1) | (retangulo(x, y, TEMPLO - [0, 2.4], 8.6, 6.6) < .1)
    patio = retangulo(x, y, PATIO, 9.2, 6.8) < .1
    livre = (f < 5.5) & (dl > .5) & ~pedra_ & np.array([not T.livre(a, b, -.55) for a, b in zip(x, y)])
    linhas = []

    def poe(m, quantos, tipo, tam, tinta=(.34, .5), base_=0):
        k = np.flatnonzero(m)
        k = q.permutation(k)[:quantos]
        w = len(k)
        linhas.append(np.column_stack([x[k], y[k], terreno(x[k], y[k]) - .02, q.uniform(*tam, w), q.uniform(0, 6.28, w), base_ + tipo * 4 + q.integers(0, 4, w), q.uniform(*tinta, w)]))
    limpo = (t < .25) | (q.random(n) < .03)
    tufos = ruido(P, 1.6, 90, 2) > q.uniform(-.55, .25, n)
    mata = livre & limpo & tufos & ~patio
    poe(mata & ~no_campo, 17000, 0, (1.2, 2.5))
    poe(mata & (f > -.3) & ~no_campo, 2600, 1, (.7, 1.25))
    poe(mata & (f > .3), 260, 2, (.5, .95))
    poe(mata & (f > -.6) & ~no_campo, 1500, 3, (1.8, 3.4))
    poe(livre & (t < .3) & ~patio, 1900, 4, (.7, 1.25), (.36, .5))
    poe(livre & (t < .35) & ~patio, 1500, 5, (.8, 1.7), (.36, .5))
    poe((f < 3) & (dl > -2.5) & ~pedra_, 3400, 6, (.35, 1.5), (.36, .5))
    poe(livre & (t < .75), 1500, 7, (.45, 1.0), (.36, .5))
    poe((f < 3) & (dl > .6) & ~pedra_, 4200, 8, (.8, 1.5), (.36, .5))
    poe(livre & (t < .3) & (f > -.8), 420, 9, (.8, 1.7), (.36, .5))
    # mato que nasce entre as lajes do pátio
    k = patio & (ruido(P, 1.1, 93, 2) > .12)
    poe(k, 900, 0, (.45, 1.1))
    poe(k, 220, 5, (.4, .9), (.36, .5))
    # campo da lebre: capim dourado até a cintura, ralo na trilha
    m = 26000
    a, d = q.uniform(0, 6.28, m), 13.2 * np.sqrt(q.random(m))
    x, y = CAMPO[0] + d * np.cos(a), CAMPO[1] + d * np.sin(a)
    f, t = fora(x, y), longe_trilha(x, y)
    P = np.column_stack([x, y, x * 0])
    alto = .5 + .5 * ruido(P, 2.6, 94, 3)
    ok = (f < 2.2) & ((t > .75 + .4 * q.random(m)) | (q.random(m) < .04)) & (alto > q.uniform(-.1, .75, m)) & np.array([not T.livre(u, v, 0) for u, v in zip(x, y)])
    for u, v, e in PEDRAS:
        ok &= np.hypot(x - u, y - v) > .62 * e
    k = np.flatnonzero(ok)[:9000]
    w = len(k)
    linhas.append(np.column_stack([x[k], y[k], terreno(x[k], y[k]) - .03, (.55 + .55 * np.clip(alto[k], 0, 1)) * q.uniform(.75, 1.2, w), q.uniform(0, 6.28, w), 40 + q.integers(0, 4, w), q.uniform(.38, .56, w)]))
    # juncos na margem, fora da praia
    m = 30000
    a = q.uniform(0, 6.28, m)
    e = q.uniform(.80, 1.10, m)
    x, y = LAGO[0] + LAGO_RAIO[0] * e * np.cos(a), LAGO[1] + LAGO_RAIO[1] * e * np.sin(a)
    f, dl = fora(x, y), longe_lago(x, y)
    P = np.column_stack([x, y, x * 0])
    ok = (dl > -3.4) & (dl < .9) & (f > -.6) & (ruido(P, 2.2, 95, 2) > q.uniform(-.3, .5, m))
    k = np.flatnonzero(ok)[:2600]
    w = len(k)
    linhas.append(np.column_stack([x[k], y[k], terreno(x[k], y[k]) - .03, q.uniform(.7, 1.25, w), q.uniform(0, 6.28, w), 44 + q.integers(0, 4, w), q.uniform(.34, .5, w)]))
    return np.concatenate(linhas)


# ------------------------------------------------------------------ montagem

def fatia(M, nome):
    """Divide uma Malha em pedaços: a trilha em faixas de 24 m; o templo em pátio, paredes e telhado."""
    r_, ini = {}, 0
    for v, uv, t, f, m in zip(M.v, M.uv, M.t, M.f, M.m):
        c = v.mean(0)
        k = int((c[1] + 24) // 24) if nome == "trilha" else 0 if c[1] < FRENTE - 1.6 else 2 if M.mats[m[0]] in ("madeira", "ardosia") else 1
        r_.setdefault("%s_%d" % (nome, k), Malha()).junta(v, uv, f - ini, M.mats[m[0]], t)
        ini += len(v)
    return dict(sorted(r_.items()))


def reparte_soltos(obs):
    """Une os objetos escaneados por pedaço do mapa, para o Godot só desenhar o que está perto."""
    grupos = {}
    for o in obs:
        n = len(o.data.vertices)
        p = np.zeros(n * 3, np.float32)
        o.data.vertices.foreach_get("co", p)
        c = p.reshape(-1, 3).mean(0)
        no_quarto = retangulo(c[0], c[1], CABANA, 3, 2.4) < .1
        grande = any(q in o.name for q in ("mountainside", "cliff", "rock_face"))
        grupos.setdefault("cabana_moveis" if no_quarto else "%s_%02d" % ("montanha" if grande else "escaneados", int((c[1] + 24) // 24)), []).append(o)
    return [junta(l, n) for n, l in sorted(grupos.items())]


if __name__ == "__main__":
    AMOSTRAS = next((int(a) for a in sys.argv[1:] if a.isdigit()), 48)
    faixas = chao()
    diz("terreno", sum(len(o.data.vertices) for o in faixas))
    partes = {n: Malha() for n in ("trilha", "campo", "acampamento", "lago", "cabana", "cabana_dentro", "templo", "templo_pintura")}
    pela_trilha(partes["trilha"])
    campo(partes["campo"])
    acampamento(partes["acampamento"])
    lago(partes["lago"])
    cabana(partes["cabana"])
    dentro_da_cabana(partes["cabana_dentro"])
    montanha()
    templo(partes["templo"], partes["templo_pintura"])
    diz("peças prontas")
    for nome in ("trilha", "templo"):           # malhas compridas em pedaços, para o Godot só desenhar o que está perto
        partes.update(fatia(partes.pop(nome), nome))
    feitas = [m.objeto(n) for n, m in partes.items()]
    bonecos, BONECOS = [], [p2(-3.4, 157.2), p2(.5, 154.4), p2(4.2, 157.8)]
    for k, c in enumerate(BONECOS):
        M = Malha()
        A.boneco(M, *c, 1.08, olha=(DX + (-1.0, .3, 1.4)[k], 140.0))
        bonecos.append(M.objeto("boneco_%d" % k))
    soltos = reparte_soltos([o for o in bpy.data.objects if o.type == "MESH" and o not in faixas + feitas + bonecos])
    alvo = faixas + feitas + soltos + bonecos
    diz("montado", {o.name: len(o.data.vertices) for o in alvo})
    perto, longe, copias = espalha()
    diz(len(perto), "árvores", len(longe), "ao longe", len(copias), "cópias")
    if os.environ.get("LIO_CENA"):              # guarda o cenário montado num .blend, para as cenas em vídeo (blender/cenas/), e para por aqui
        bpy.ops.wm.save_as_mainfile(filepath=os.environ["LIO_CENA"], compress=True)
        diz("cenário guardado em", os.environ["LIO_CENA"])
        sys.exit()
    prepara()
    recebe_luz(alvo)
    G = assa_juntas(alvo, [], .5, {"DIRECT", "INDIRECT"}, AMOSTRAS)
    diz("céu")
    g, origens = {}, {}
    for o in alvo:
        n = len(o.data.vertices)
        p = np.zeros(n * 3, np.float32)
        o.data.vertices.foreach_get("co", p)
        p = p.reshape(-1, 3)
        f = np.minimum(fora(p[:, 0], p[:, 1]), np.maximum(longe_lago(p[:, 0], p[:, 1]) + 2, 0))
        mata = 1 - .45 * suave(-1.0, 3.0, f) * (1 - .5 * suave(120, 145, p[:, 1]))
        l = {"R": np.zeros(n), "G": np.minimum(suaviza(o, G[o.name]) * mata * .24 * 2, .24), "B": np.zeros(n)}
        if o.name.startswith("terreno"):
            l["R"] = mistura_trilha(p[:, 0].astype(float), p[:, 1].astype(float)) ** 3
        g[o.name] = primitivas(o, l)
    for k, c in enumerate(BONECOS):
        origens["boneco_%d" % k] = v2((*c, Z(*c)))
    moldes = [tufo(k, "capim") for k in range(4)] + [tufo(k, "junco") for k in range(4)]
    for k, o in enumerate(moldes):
        o.name = "planta_%d" % (40 + k)
        n = len(o.data.vertices)
        p = np.zeros(n * 3, np.float32)
        o.data.vertices.foreach_get("co", p)
        z = p.reshape(-1, 3)[:, 2]
        g[o.name] = primitivas(o, {"R": np.zeros(n), "G": .42 * (.45 + .55 * suave(0, .6, z)) * .48, "B": np.zeros(n)})
    pasta = os.path.join(RAIZ, "jornada")
    os.makedirs(pasta, exist_ok=True)
    grupos = grava_copias(pasta, copias)
    troncos = perto[fora(perto[:, 0], perto[:, 1]) < 3.0]
    f = lambda q: [round(float(v), 3) for v in q]
    chao_ = lambda c, h=0.0: f(v2((*c, Z(*c) + h)))
    toca = CAMPO + [7.6, 2.8]
    grava_cena("jornada", g, alvo + moldes, {
        "area": [f((x0, -y0, x1, -y1, a)) for x0, y0, x1, y1, a in AREA], "curva": [f(v2((*c, h))) for c, h in zip(CURVA[::8], ALTURA[::8])],
        "copias": grupos, "troncos": [[*v2(c[:3]), round(.24 * float(c[3]), 3)] for c in troncos],
        "pinheiros": [[*v2(p[:3]), round(p[3], 2), round(p[4], 2), int(p[5])] for p in longe],
        "caixas": [[*f(v2(c[0])), *f((c[1][0], c[1][2], c[1][1])), round(float(c[2]), 4), round(float(c[3]) if len(c) > 3 else 0.0, 4)] for c in A.COL],
        "bonecos": [origens["boneco_%d" % k] + [1.08] for k in range(3)], "marcos": [f(v2(m)) for m in MARCOS], "velas": [f(v2(c)) for c in VELAS],
        "pedras": [[*chao_(c[:2]), round(c[2], 2)] for c in PEDRAS],
        "lago": {"centro": f(v2((*LAGO, AGUA))), "raio": list(LAGO_RAIO)},
        "lugares": {"entrada": chao_(CURVA[14]), "campo": chao_(CAMPO), "toca": chao_(toca), "acampamento": chao_(ACAMPAMENTO), "fogueira": chao_(FOGUEIRA), "cama": chao_(ACAMPAMENTO + [2.0, 1.2], .25),
                    "praia": chao_(p2(3.6, 76)), "pier": f(v2((*PIER[0], ALTO_PIER))), "pier_fim": f(v2((*(PIER[0] + (PIER[1] - PIER[0]) * .60), ALTO_PIER))), "cabana": f(v2((*CABANA, ALTO_CABANA))), "porta": f(v2((*(CABANA + [-.45, -CASA[1] / 2]), ALTO_CABANA))),
                    "manual": f(v2((*(MESA + [-.06, 0]), ALTO_CABANA + .96))), "bau": f(v2((*BAU, ALTO_CABANA + .4))), "patio": f(v2((*PATIO, ALTO_PATIO))), "templo": f(v2((*TEMPLO, ALTO_TEMPLO))),
                    "mural_cajado": f(v2((TEMPLO[0] - 3.2, FRENTE - .3, ALTO_TEMPLO + 1.9))), "mural_capuz": f(v2((TEMPLO[0] + 3.85, FRENTE - .3, ALTO_TEMPLO + 1.9))),
                    "mural_perdido": f(v2((TEMPLO[0] + 3.35, TEMPLO[1] + NAVE[1] / 2 - .35, ALTO_TEMPLO + 1.9))), "mural_circulo": f(v2((TEMPLO[0] - 2.8, TEMPLO[1] + NAVE[1] / 2 - .35, ALTO_TEMPLO + 2.3))), "altar": f(v2(ALTAR[0]))}},
        origens, ("trilha",), {"nettle_plant": (.60, .66, .58), "mountainside": (.52, .56, .58), "namaqualand_cliff_01": (.42, .45, .47), "namaqualand_cliff_02": (.42, .45, .47), "rock_face_01": (.52, .55, .56), "rock_face_02": (.52, .55, .56),
                               "boulder_01": (.56, .58, .58), "modular_wooden_pier_planks": (.55, .56, .56), "modular_wooden_pier_poles": (.52, .52, .52), "WoodenChair_01": (.42, .38, .34), "wooden_table_02": (.46, .42, .38),
                               "wooden_bookshelf_worn": (.42, .38, .34), "book_encyclopedia_set_01_cover": (.42, .36, .32), "book_encyclopedia_set_01_paper": (.55, .50, .42), "wooden_barrels_01_barrel01": (.46, .46, .46)})
