"""A aldeia queimada, no pé da montanha do templo: mirante, descida, portão da paliçada, praça das casas em cinza e a forja.

Coordenadas locais: a trilha do templo chega em (0, -6); a praça fica em (0, 80).
Uso: python aldeia.py [amostras]      grava lio/assets/environments/aldeia/
     SONHO=1 python aldeia.py ...     a mesma aldeia trinta e cinco anos antes, inteira, na noite do fogo: grava assets/environments/sonho/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import base
import construcoes as C
from base import cano, grade, peca, pedra, prop, ruido, suave, torno
from construcoes import Fuligem, Ref, queimado
from regiao import Mapa, diz

olha = lambda x, y, tx, ty: np.arctan2(ty - y, tx - x) + np.pi / 2       # giro para a fachada olhar para (tx, ty)
PRACA = np.array([0.0, 80.0])
SONHO = bool(os.environ.get("SONHO"))
CAMINHOS = {
    "descida": [(0, -6, 14.6), (0, 0, 14.0), (2.6, 6, 13.2), (5.6, 10.4, 12.65), (3.6, 15.6, 12.2), (-2, 20, 11.2), (-8, 26, 9.6), (-13.6, 33.5, 7.5), (-12.4, 41, 5.5), (-5.6, 47.2, 3.5), (-.6, 53, 1.5), (0, 58.5, .55), (0, 63, .25), (0, 72, .08), (0, 80, .0), (2, 92, .10), (3, 98, .22)],
    "atalho": [(8, 84, .0), (17, 84, .15), (25, 83, .9), (32, 75, 3.0), (33.4, 61, 6.0), (30.5, 47, 8.8), (25.5, 33, 11.2), (20.6, 20.5, 12.4), (17.0, 12.0, 12.6), (11, 11.2, 12.6)],
    "menina": [(-9, 79, .0), (-15.5, 78.4, .05), (-23.5, 76.5, .35), (-30, 71.6, .9), (-33.4, 66.6, 1.1)],
    "moinho": [(-7, 88, .0), (-13, 95.5, .25), (-19.5, 101, .9), (-28, 109, 2.4), (-34, 117, 3.4), (-37, 125, 4.2)],
}
FORJA = (3.0, 104.2, 11.0, 8.0, .35)         # x, y, largura, fundo, altura do piso
MENINA = (-36.4, 60.8, 6.0, 5.2, 1.15)
MENINA_ANG = olha(-36.4, 60.8, -33.6, 66.4)
CASAS = [  # x, y, w, d, para onde a fachada olha, ruína, queima, andar de cima, semente
    (16.4, 93.0, 8.0, 6.0, (0, 84), .55, 1.0, 2.2, 3), (21.6, 74.4, 7.0, 6.0, (0, 78), .34, .85, 2.2, 5), (13.6, 65.8, 6.6, 5.2, (0, 76), .82, 1.0, 0, 7),
    (-14.6, 67.6, 7.4, 5.4, (0, 78), .60, 1.0, 2.0, 9), (-21.6, 88.4, 8.2, 6.0, (0, 81), .72, 1.0, 2.2, 11)]
if SONHO:
    CASAS = [(x, y, w, d, o, .0, .30, max(h2, 2.0), se) for x, y, w, d, o, _, _, h2, se in CASAS]
PLANOS = [(8.0, 12.4, 5.6, 4.6, 0, 12.6, 1.3), (FORJA[0], FORJA[1], FORJA[2] / 2 + .3, FORJA[3] / 2 + .3, 0, FORJA[4] - .06, 1.6), (MENINA[0], MENINA[1], MENINA[2] / 2 + .3, MENINA[3] / 2 + .3, MENINA_ANG, MENINA[4] - .06, 1.8)]
PLANOS += [(x, y, w / 2 + .2, d / 2 + .2, olha(x, y, *o), .02, 1.6) for x, y, w, d, o, *_ in CASAS]
AREAS = [(*PRACA, *PRACA, 13.6), (-5.6, 55.6, 8.8, 55.4, 6.6), (3.0, 11.4, 12.6, 11.4, 3.6), (3.4, 14.2, 12.2, 14.2, 2.0), (3, 97.2, 3, 99.0, 2.6), (.2, 102.6, 5.8, 102.6, 1.9), (-.6, 105.6, 6.6, 105.6, 1.7),
         (-10.0, 57.7, -4.0, 56.4, 1.9), (-33.6, 66.2, -35.6, 62.0, .85), (-37.6, 61.2, -35.4, 60.4, 1.7), (19.4, 84.2, 21, 84, 2.4), (18.6, 13.4, 19.6, 17.0, 1.9), (-25, 76, -29, 73, 2.6), (-14.4, 69.2, -14.0, 70.4, 1.4),
         (-27.4, 75.0, -29.0, 73.4, 4.8), (28.4, 80.4, 30.6, 78.0, 4.8), (-22.6, 103.4, -24.6, 105.4, 5.4), (-33.2, 65.6, -33.2, 64.6, 1.6)]        # onde se luta pela resina, com espaço para os feitiços


def sem_mata(x, y):
    """Da mureta do mirante se vê a aldeia inteira; em volta dela a mata queimou e ficou rala."""
    v = suave(-9, -5, x) * (1 - suave(23, 27, x)) * suave(15, 17, y) * (1 - suave(60, 64, y))
    e = (1 - suave(33, 46, np.hypot(x - PRACA[0], (y - PRACA[1] - 4) * .92))) * (1 - suave(110, 114, y))       # atrás da forja a mata ficou
    d = .75 * (1 - suave(4, 9, np.hypot(x + 9.5, y - 40)))
    return np.clip(np.maximum(np.maximum(v, e), d), 0, 1)


m = Mapa("sonho" if SONHO else "aldeia", -800.0 if SONHO else 800.0, 733, CAMINHOS, larguras={"descida": 1.8, "atalho": 1.6, "menina": 1.7, "moinho": 1.8}, areas=AREAS, planos=PLANOS,
         baixadas=[(9, 32, 14, 12.5, 4.6), (9, 47, 15, 11, 1.4)], montes=[(3, 122, 34, 17, 15), (40, 100, 18, 22, 9), (-46, 88, 14, 24, 8), (40, 20, 16, 40, 5)], sem_mata=sem_mata,
         barro=[(*PRACA, 9.5), (0, 57, 3.6), (3, 98, 1.6), (8, 11.8, 2.2), (-9, 57, 1.2)])
r, Z = m.r, m.Z
for x, y, w, d, o, *_ in CASAS:
    m.ocupa_caixa(x, y, w + 1.2, d + 1.0, olha(x, y, *o))
m.ocupa_caixa(FORJA[0], FORJA[1], FORJA[2] + 1.6, FORJA[3] + 1.4)
m.ocupa_caixa(MENINA[0], MENINA[1], MENINA[2] + .9, MENINA[3] + .9, MENINA_ANG)


# ------------------------------------------------------------------ mirante

def mirante():
    """Um terraço de pedra de quando a estrada era larga: dali se vê a aldeia, o portão do atalho e o baú atrás dele."""
    M = m.parte("mirante")
    g = 12.6
    C.balaustrada(M, (2.7, 16.75), (13.3, 16.75), g, g, quebra=(6.9, 8.1))
    C.balaustrada(M, (13.35, 16.6), (13.35, 13.3), g, g)
    C.balaustrada(M, (13.35, 9.5), (13.35, 7.6), g, g)
    n = 0
    while n < 190:                             # lajeado velho, com falhas
        x, y = r.uniform(2.9, 13.1), r.uniform(8.0, 16.4)
        if ruido(np.array([[x, y, 0]]), 1.7, 21, 2)[0] < -.30:
            n += .4
            continue
        w, an = r.uniform(.45, .85), r.choice([0, np.pi / 2]) + r.normal(0, .06)
        e = np.array([[np.cos(an), np.sin(an), r.normal(0, .02)], [-np.sin(an), np.cos(an), r.normal(0, .02)], [0, 0, 1.0]])
        pedra(M, (x, y, g - .055 + r.uniform(-.015, .015)), (w * 1.2, w, .14), eixo=e, n=4, redondo=.12, bruto=.05, lascas=5, mat="laje", metros=.9, tinta=r.uniform(.28, .40))
        n += 1
    # o portão do atalho: grade de madeira com a tranca do lado de lá
    for y in (9.75, 13.05):
        for k in range(4):
            pedra(M, (13.35, y, g + .28 + .55 * k), (.56, .52, .54), n=5, bruto=.05, lascas=6, mat="entulho", tinta=r.uniform(.38, .48))
        A.col(13.35, y, g - .2, g + 2.3, .56, .52)
    G = m.movel("portao_atalho", (13.35, 10.05, g))
    for k in range(8):
        y = 10.13 + k * .378
        peca(G, (13.35, y, g + .06), (13.35, y, g + 2.0 + .06 * (k % 2)), .11, .09, "viga", passo=.4, chanfro=.02, bruto=.012, torto=.01, tinta=.34)
    for z in (.42, 1.62):
        peca(G, (13.42, 10.06, g + z), (13.42, 12.86, g + z), .09, .14, "viga", passo=.5, chanfro=.02, bruto=.010, tinta=.30)
    peca(G, (13.54, 9.75, g + 1.06), (13.54, 13.1, g + 1.02), .10, .13, "tronco", passo=.5, chanfro=.03, bruto=.012, tinta=.42)
    # estátua sem cabeça e uma roda velha
    prop("gothic_statue", (3.5, 8.3, g - .05), (0, 0, 2.4), 1.0, tris=9000, tinta=.42, obj="fora")
    A.col(3.5, 8.3, g - .2, g + 1.9, .7, .7)
    m.bau("atalho", 18.9, 16.2, -.5)
    for x, y, e, g_, q in ((3.4, 20.4, 1.0, 2.9, "namaqualand_cliff_01"), (11.4, 21.2, 1.05, 3.4, "namaqualand_cliff_02")):
        prop(q, (x, y, 3.6), (0, 0, g_), e, tris=12000, tinta=.40, obj="fora")


# ------------------------------------------------------------------ descida

def descida():
    """A mata queimada: o braseiro caído com raízes mortas em volta, a passagem fechada e o barraco que alguém já abriu."""
    M = m.parte("descida")
    # o braseiro caído: as raízes em volta dele secaram e se enrolaram para longe
    x, y = m.lado(m.ponto("descida", -13.4, 36.5), 2.0)
    g = Z(x, y)
    for w, h, z, dx in ((.86, .16, .06, 0), (.70, .13, .20, .03)):
        pedra(M, (x + dx, y, g + z), (w, w, h), n=6, bruto=.04, lascas=5, redondo=.12, mat="entulho", tinta=.42)
    e = np.array([[0, 0, 1.0], [np.cos(.7), np.sin(.7), 0], [-np.sin(.7), np.cos(.7), 0]])
    pedra(M, (x + .95, y + .62, g + .24), (.70, .50, .50), eixo=e[[1, 2, 0]], n=6, bruto=.03, lascas=5, redondo=.12, mat="entulho", tinta=.40)
    torno(M, (x + 1.35, y + 1.05, g + .33), [(.10, 0), (.22, .02), (.36, .13), (.44, .27), (.46, .30), (.42, .29), (.32, .15), (.0, .07)], "ferro", 22, .03, .42, metros=.6, eixo=np.array([[.35, .55, .76], [-.84, .54, 0], [-.41, -.64, .65]]))
    n = 26
    a = np.linspace(0, 2 * np.pi, n + 1)[:-1]
    q = np.arange(n)
    R_ = 1.5 + .35 * np.sin(a * 3)
    V = np.vstack([np.column_stack([x + 1.3 + R_ * np.cos(a), y + 1.0 + R_ * np.sin(a) * .8, [Z(x + 1.3 + k * np.cos(b), y + 1.0 + k * np.sin(b) * .8) + .012 for k, b in zip(R_, a)]]), [x + 1.3, y + 1.0, Z(x + 1.3, y + 1.0) + .03]])
    M.junta(V, V[:, :2] / .8, np.column_stack([q, (q + 1) % n, np.full(n, n)]), "fuligem", .26)
    for k in range(17):                        # raízes mortas: claras, em caracol, fugindo da cinza
        b = k * 2 * np.pi / 17 + r.uniform(-.1, .1)
        o = np.array([x + 1.3 + 4.1 * np.cos(b), y + 1.0 + 3.7 * np.sin(b)])
        forte = r.uniform(.8, 1.35)
        pts, d, p = [], np.array([-np.cos(b), -np.sin(b)]), o.copy()
        for i in range(19):
            t = i / 18
            an = t * t * 5.6 * (1 if k % 2 else -1)
            v = np.array([d[0] * np.cos(an) - d[1] * np.sin(an), d[0] * np.sin(an) + d[1] * np.cos(an)])
            p = p + v * .165 * (1 - .45 * t)
            pts.append((*p, Z(*p) - .22 * max(0, 1 - t * 7) + .03 + .55 * forte * t * (1 if t < .8 else .9)))
        cano(M, pts, [.092 * forte * (1 - .84 * i / 18) + .006 for i in range(19)], "osso_raiz", 8, .52, metros=.5, liso=1, trança=.10)
    m.marca("fogos", x + 1.35, y + 1.05, g + .42, .34, 11)
    m.lugar("braseiro_caido", x + 1.3, y + 1.0, .4)
    m.ocupa.append((x + 1.1, y + .9, 5.0))
    # a passagem estreita, fechada pelas raízes vivas
    i = m.ponto("descida", -5.0, 47.6)
    c, t = m.c[i], m.t[i]
    ang = np.arctan2(t[1], t[0]) - np.pi / 2
    R = Ref(*c, ang)
    C.raizes(m.movel("raizes_passagem", (*c, R.z)), R, 3.6, 2.5, semente=4, grossa=.19, n=17)
    m.marca("raizes", *c, R.z, "raizes_passagem", ang, 3.8, 2.6)
    for lado, e, q in ((1, 1.25, 0), (-1, 1.15, 1)):
        p = m.lado(i, lado * 3.9)
        prop("boulder_01", (*p, Z(*p) - .55), (.1, -.1, 1.3 + 2 * q), 1.9 * e, tris=5000, tinta=.38, obj="fora")
        A.col(*p, Z(*p) - .8, Z(*p) + 2.6, 2.9 * e, 3.2 * e, ang)
        p = m.lado(i, lado * 6.2)
        prop("rock_face_02" if q else "rock_face_01", (*p, Z(*p) - 1.0), (0, 0, ang + (0 if q else np.pi)), 1.1, tris=7000, tinta=.38, obj="fora")
    # o barraco que já foi aberto: a mesma tranca do portão, em pequeno, queimada
    x, y = -10.6, 58.3
    g = Z(x, y)
    R = Ref(x, y, olha(x, y, -4.0, 56.0), g)
    with Fuligem(M, queimado(R, 2.0, .55)):
        for p0, p1, f in (((-1.5, 1.5), (1.5, 1.5), [1.9, 2.1, 1.7]), ((-1.5, -1.3), (-1.5, 1.5), [1.5, 1.9, 1.9]), ((1.5, -1.3), (1.5, 1.5), [1.4, 1.2, 1.7])):
            C.pedra_parede(M, R, p0, p1, A.quebrado(f, np.hypot(p1[0] - p0[0], p1[1] - p0[1]), int(abs(p0[0] * 7 + p1[1]))), esp=.40)
        C.agua_de_telhado(M, R(-1.9, 1.9, 2.05), R.v(1, 0), R.v(0, -np.cos(.12), np.sin(.12)), 3.8, 3.2, "telha", lambda u, v: ruido(np.array([[u, v, 1.7]]), .9, 8, 2)[0] > -.28, .30, (.26, 1.1))
    for a in (-1.05, 1.05):
        C.tora(M, R(a, -1.55, -.4), R(a, -1.55, 2.9), .11, .24)
    peca(M, R(-1.3, -1.55, 2.82), R(1.4, -1.55, 2.86), .16, .16, "viga", passo=.5, chanfro=.03, bruto=.014, tinta=.24)
    for k in range(6):                         # a gradezinha, no alto
        C.tora(M, R(-.80 + k * .32, -1.55, 1.75), R(-.80 + k * .32, -1.55, 2.85), .075, .26, 7, ponta=False)
    p = R(1.75, -1.65)
    pedra(M, (*p[:2], Z(*p[:2]) + .16), (.52, .48, .46), n=6, redondo=.35, bruto=.08, lascas=8, mat="entulho", tinta=.42)
    cano(M, [p + [.05, 0, .42], p + [.22, .10, .16], p + [.55, -.05, .03], p + [.85, .15, .03]], .018, "cordame", 6, .14, trança=.18, liso=3)
    e_ = R(2.3, -2.6)
    peca(M, (*e_[:2], Z(*e_[:2]) - .3), (*(e_[:2] + [.05, .02]), Z(*e_[:2]) + .42), .09, .09, "viga", passo=.3, chanfro=.02, bruto=.014, tinta=.13, quebra=(0, .1))
    b = R(-1.2, -4.2)
    C.barril(*b[:2], .72, tombado=.6)
    tr = [b[:2] + (e_[:2] - b[:2]) * t + np.array([np.sin(t * 7) * .25, np.cos(t * 5) * .18]) for t in np.linspace(.12, 1, 26)]
    m.marca("resina", *tr[0], None, "queimada", [v for p in tr for v in (p[0] + m.dx, Z(*p) + .012, -p[1])])
    m.bau("barraco", *R(0, .75)[:2], R.ang, g, .86, .42)
    m.ocupa_caixa(x, y, 3.6, 3.6, R.ang)
    m.lugar("barraco", *R(0, -2.4)[:2])
    # árvores que queimaram em pé
    M = m.parte("queimadas")
    with Fuligem(M, lambda P: .34 + .20 * np.clip(ruido(P, .7, 5, 2), 0, 1)):
        for k, (x, y, e) in enumerate(((-16.5, 24, .95), (-3.0, 30.5, 1.0), (-18.6, 39.0, 1.1), (6.2, 52.6, .9), (-17.4, 56.0, 1.0), (27.5, 66.5, 1.0), (-27.0, 81.5, 1.05), (12.0, 103.0, .95), (-8.6, 101.5, 1.0), (24.4, 90.0, .9), (-25.0, 68.0, .9))):
            m.antiga(M, x, y, e, k + 60, 0, (0, 80))
            m.ocupa.append((x, y, 1.5 * e))


# ------------------------------------------------------------------ portão

def portao():
    """A paliçada fechada por dentro: a grade sobe quando o contrapeso cai, e o que segura o contrapeso é uma corda."""
    M = m.parte("portao")
    qm = lambda p: float(np.clip(1 - abs(p[0] + 11.5) / 3.2, 0, 1))
    C.palicada(M, (-19.5, 65.2), (-2.35, 63.0), queima=qm)
    C.palicada(M, (2.35, 63.0), (11.2, 62.2))
    C.palicada(M, (-19.5, 65.2), (-24.6, 71.4), alto=2.4)
    C.palicada(M, (17.4, 63.2), (24.2, 69.4), alto=2.4)
    for s in (-1, 1):
        g = Z(2.15 * s, 63)
        C.tora(M, (2.15 * s, 63.0, g - .6), (2.15 * s, 63.0, g + 5.1), .24, .30, 12)
        C.tora(M, (2.15 * s, 63.55, g - .6), (2.15 * s, 63.5, g + 5.0), .17, .27, 10)
        A.col(2.15 * s, 63.2, g - .5, g + 5, .55, .95)
        for z in (1.2, 2.6, 4.2):              # amarras
            cano(M, [(2.15 * s + .30 * np.cos(a), 63.25 + .50 * np.sin(a), g + z + .012 * a) for a in np.linspace(0, 18.8, 40)], .016, "cordame", 5, .32, trança=.18, liso=1, fecha=False)
    g = Z(0, 63)
    C.tora(M, (-2.9, 63.25, g + 4.72), (4.0, 63.25, g + 4.80), .20, .28, 11)
    C.tora(M, (3.75, 63.6, g + 4.62), (3.75, 66.4, g + 4.66), .13, .27, 9)
    C.tora(M, (3.75, 66.2, g - .5), (3.75, 66.2, g + 4.62), .15, .28, 9)
    A.col(3.75, 66.2, g - .4, g + 4, .3, .3)
    # crânio de cervo e panos no alto do portão: aviso
    prop("lantern_chandelier_01", (0, 63.25, g + 3.62), (0, 0, .4), .62, tris=5200, tinta=.34, obj="fora", base=None)
    G = m.movel("portao", (0, 63.25, g))
    for k in range(13):
        x = -1.80 + k * .30
        C.tora(G, (x, 63.25 + r.normal(0, .012), g + .05), (x + r.normal(0, .02), 63.25, g + 2.95 + r.uniform(-.1, .1)), .135, .30 + r.uniform(-.05, .05), 9, ponta=True)
    for z in (.55, 1.60, 2.55):
        for dy in (-.17, .17):
            peca(G, (-1.95, 63.25 + dy, g + z), (1.95, 63.25 + dy, g + z + .02), .10, .16, "viga", passo=.5, chanfro=.02, bruto=.012, tinta=.26)
    W = m.movel("contrapeso", (3.05, 65.0, g + 3.55))
    pedra(W, (3.05, 65.0, g + 3.55), (.88, .82, .86), n=8, redondo=.35, bruto=.07, lascas=10, mat="entulho", tinta=.42)
    for k in range(5):
        a = k * np.pi / 5
        cano(W, [(3.05 + .47 * np.cos(a) * np.cos(b), 65.0 + .47 * np.sin(a) * np.cos(b), g + 3.55 + .48 * np.sin(b)) for b in np.linspace(0, 2 * np.pi, 22)], .017, "cordame", 5, .32, trança=.18, liso=1, fecha=False)
    K = m.movel("corda", (3.05, 65.0, g + 4.0))
    x1, y1 = 5.0, 66.6
    cano(K, [(3.05, 65.0, g + 4.02), (3.1, 65.0, g + 4.62), (3.75, 65.4, g + 4.84), (4.05, 65.7, g + 4.3), (4.6, 66.25, g + 2.3), (x1, y1, Z(x1, y1) + .34)], .024, "cordame", 7, .36, trança=.18, liso=5)
    cano(K, [(x1 + .10 * np.cos(a), y1 + .10 * np.sin(a), Z(x1, y1) + .22 + .010 * a) for a in np.linspace(0, 18, 40)], .020, "cordame", 6, .36, trança=.18, liso=1)
    peca(M, (x1, y1, Z(x1, y1) - .4), (x1 + .04, y1 + .05, Z(x1, y1) + .58), .13, .13, "viga", passo=.3, chanfro=.03, bruto=.014, tinta=.30)
    A.col(x1, y1, 0, .8, .25, .25)
    m.lugar("corda", x1, y1, .3)
    # a resina: o barril rachou do lado de fora e o fio escorreu por baixo das toras até a estaca
    b = np.array([6.9, 56.4])
    C.barril(*b, .85, tombado=2.3)
    C.barril(8.0, 57.6, .85)
    C.barril(7.6, 55.2, .80)
    prop("wooden_crate_01", (8.7, 56.2, Z(8.7, 56.2) - .02), (0, 0, .5), .9, tris=1500, tinta=.38, obj="fora")
    A.col(8.7, 56.2, 0, 1.2, .7, .7, .5)
    pts = np.array([b + [-.45, .45], (6.0, 58.4), (6.3, 60.0), (5.5, 61.4), (5.7, 62.9), (5.2, 64.4), (5.35, 65.6), (x1, y1)])
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pts, axis=0).T))])
    q = np.linspace(0, s[-1], 60)
    tr = np.column_stack([np.interp(q, s, pts[:, k]) for k in (0, 1)])
    for _ in range(8):
        tr[1:-1] = (tr[:-2] + 2 * tr[1:-1] + tr[2:]) / 4
    if not SONHO:
        m.marca("resina", *tr[0], None, "portao", [v for p in tr for v in (p[0] + m.dx, Z(*p) + .012, -p[1])])
    m.ocupa += [(6.9, 57.0, 1.6), (5.8, 61, 1.2), (5.3, 65, 1.4), (0, 63.2, 2.6)]
    m.lugar("portao", 0, 63.2)
    m.lugar("clareira", 1.6, 55.6)


# ------------------------------------------------------------------ praça

def pocinho(M):
    x, y = 6.8, 74.6
    g = Z(x, y)
    for k in range(5):
        a = k * .23
        while a < 6.28 + k * .23 - .1:
            w = r.uniform(.30, .44)
            c, s = np.cos(a + w / 2), np.sin(a + w / 2)
            pedra(M, (x + .84 * c, y + .84 * s, g + .09 + k * .165), (.32, w * .88, .175), eixo=np.array([[c, s, 0], [-s, c, 0], [0, 0, 1.0]]), bruto=.08, lascas=8, n=4, mat="entulho", tinta=.38 + r.uniform(-.1, .1))
            a += w
    for k in range(3):
        A.col(x, y, g - .2, g + .85, 2.0, 1.1, k * np.pi / 3)
    n = 24
    a = np.linspace(0, 2 * np.pi, n + 1)
    V = np.array([(x + .68 * np.cos(t), y + .68 * np.sin(t), g + z) for z in (.8, -.8) for t in a])
    q = np.arange(n)
    M.junta(V, np.column_stack([np.tile(a, 2), V[:, 2]]), np.column_stack([q, q + n + 1, q + n + 2, q + 1]), "rocha", .08)
    M.junta(np.vstack([V[n + 1:-1], [x, y, g - .8]]), np.zeros((n + 1, 2)), np.column_stack([q, (q + 1) % n, np.full(n, n)]), "rocha", .01)
    for s in (-1, 1):
        peca(M, (x + s * 1.05, y, g - .2), (x + s * 1.02, y, g + 2.1), .15, .15, chanfro=.02, bruto=.012, tinta=.28)
    peca(M, (x - 1.3, y, g + 2.05), (x + 1.3, y, g + 2.08), .14, .14, chanfro=.02, bruto=.012, tinta=.28)
    cano(M, [(x, y, g + 2.0), (x, y, g + .95)], .014, "cordame", 6, .32, liso=1)
    prop("wooden_bucket_01", (x, y, g + .72), (0, 0, .8), .95, tris=2600, tinta=.34, obj="fora")


def praca():
    """Casas em volta de um chão de pedra e lama, a pilha do que foi queimado, o poço e os três braseiros."""
    M = m.parte("praca")
    n = v = 0
    while n < 760 and v < 9000:                # calçada em roda, comida pela lama
        v += 1
        a, d = r.uniform(0, 6.28), 13.4 * np.sqrt(r.random())
        x, y = PRACA + d * np.array([np.cos(a), np.sin(a)])
        if ruido(np.array([[x, y, 0]]), 2.6, 33, 3)[0] < -.02 + .25 * (d / 13.4) - .25 * (d < 4) or not m.livres(np.array([x]), np.array([y]), -.3)[0]:
            continue
        w, an = r.uniform(.34, .62), a + r.normal(0, .12)
        e = np.array([[np.cos(an), np.sin(an), r.normal(0, .04)], [-np.sin(an), np.cos(an), r.normal(0, .04)], [0, 0, 1.0]])
        pedra(M, (x, y, Z(x, y) - .05 + r.uniform(-.012, .012)), (w, w * r.uniform(1.0, 1.5), .15), eixo=e, n=3, redondo=.22, bruto=.05, lascas=3, mat="laje", metros=.8, tinta=r.uniform(.25, .38))
        n += 1
    for k, (x, y, w, d, o, ruina, queima, h2, se) in enumerate(CASAS):
        R = Ref(x, y, olha(x, y, *o), .02)
        C.casa(m.parte("casa_%d" % k), R, w, d, 2.5, h2, 2.3, ruina, queima, porta=(.5, .32, .5, .62, .4)[k], semente=se)
        for a, b, e in (((-.17, .12, 1.7), (.22, -.18, 1.1)) if k in (0, 1, 3, 4) else ((0, 0, 1.3),)):
            m.marca("fogos", *R(a * w, b * d)[:2], .10, e, k)
        if SONHO:                              # o fogo no telhado, da beira até a cumeeira, e saindo pelas janelas de cima
            alto = 2.5 + h2
            for a, b, z, e, fuma in ((-.34, .02, alto + 1.75, 1.7, 1), (-.02, -.05, alto + 1.95, 2.1, 0), (.32, .04, alto + 1.7, 1.6, 0), (.12, -.30, alto + .75, 1.25, 0), (-.30, -.50, 2.5 + .9, .8, 0), (.32, -.50, 2.5 + .9, .7, 0)):
                m.marca("fogos", *R(a * w, b * d)[:2], z, e, k, fuma)
    if SONHO:
        return praca_viva(M)
    # a pilha: o que os doentes tinham tocado
    x, y = -6.8, 86.2
    g = Z(x, y)
    n = 30
    a = np.linspace(0, 2 * np.pi, n + 1)[:-1]
    q = np.arange(n)
    rr = 2.6 + .5 * np.sin(a * 4 + 1)
    V = np.vstack([np.column_stack([x + rr * np.cos(a), y + rr * np.sin(a), [Z(x + k * np.cos(b), y + k * np.sin(b)) + .012 for k, b in zip(rr, a)]]), np.column_stack([x + rr * .5 * np.cos(a), y + rr * .5 * np.sin(a), np.full(n, g + .20)]), [[x, y, g + .42]]])
    M.junta(V, V[:, :2] / 1.0, np.column_stack([q, (q + 1) % n, (q + 1) % n + n, q + n]), "fuligem", .30)
    M.junta(V[n:], V[n:, :2] / 1.0, np.column_stack([q, (q + 1) % n, np.full(n, n)]), "fuligem", .24)
    for k in range(17):
        a, d = r.uniform(0, 6.28), r.uniform(1.0, 1.9)
        o = np.array([x + d * np.cos(a), y + d * np.sin(a), g + .08])
        f = np.array([x + r.normal(0, .25), y + r.normal(0, .25), g + r.uniform(.9, 1.7)])
        peca(M, o, f, .13, .14, "viga", passo=.35, chanfro=.03, bruto=.022, torto=.05, tinta=.10, quebra=(.05, .25))
    prop("WoodenChair_01", (x + .7, y - .5, g + .45), (.9, .3, .4), .9, tris=2600, tinta=.10, obj="fora")
    prop("old_bed_frame", (x - .5, y + .4, g + .25), (.5, .25, 1.2), .85, tris=4000, tinta=.12, obj="fora")
    prop("spinning_wheel_01", (x + 1.6, y + .9, g + .02), (.2, 1.2, 2.2), .8, tris=4200, tinta=.12, obj="fora")
    A.col(x, y, g - .1, g + 1.4, 2.6, 2.6, .6)
    m.marca("fogos", x, y, g + .45, .85, 9)
    m.lugar("pilha", x, y, .6)
    m.ocupa.append((x, y, 2.4))
    # mesa do registro, debaixo de um toldo rasgado
    tx, ty = -9.9, 83.0
    g = Z(tx, ty)
    prop("wooden_table_02", (tx, ty, g - .01), (0, 0, 1.25), .82, tris=2600, tinta=.32, obj="fora")
    A.col(tx, ty, g - .1, g + .8, 1.5, .8, 1.25)
    prop("wooden_stool_01", (tx + 1.0, ty - .1, g + .18), (1.5, .2, .4), .9, tris=1500, tinta=.32, obj="fora")
    m.lugar("registro", tx, ty, .70)
    pocinho(M)
    x, y = 6.8, 74.6
    m.lugar("poco", x, y, 1.0)
    m.ocupa.append((x, y, 1.6))
    # os três braseiros; o desenho de cada um é do Godot
    for nome, x, y in (("peito", -9.6, 74.6), ("circulo", 9.8, 86.4), ("palma", 10.8, 78.6)):
        z = C.braseiro(m.parte("braseiros"), x, y)
        m.marca("braseiros", x, y, z, nome, np.arctan2(PRACA[0] - x, -(PRACA[1] - y)))
        m.ocupa.append((x, y, 1.0))
    # carroça virada, barris e lenha
    C.barril(12.4, 70.6, .8)
    C.barril(13.2, 71.6, .8, tombado=1.0)
    prop("wooden_barrels_01", (-12.4, 73.0, Z(-12.4, 73.0) - .02), (0, 0, .7), .85, partes=["wooden_barrels_01_barrel01"], tris=2500, tinta=.36, obj="fora")
    A.col(-12.4, 73.0, 0, 1.0, .7, .7)
    prop("wooden_ladder", (16.0, 86.6, Z(16, 86.6) + .05), (1.45, .1, .6), 1.0, tris=1500, tinta=.24, obj="fora")
    prop("wicker_basket_02", (4.8, 76.0, Z(4.8, 76)), (.4, .3, 1.0), 1.0, tris=2200, tinta=.36, obj="fora")
    for x, y, g_ in ((-3.6, 71.8, .6), (4.4, 90.4, 2.0)):
        C.poste(M, x, y, 2.6, None, g_)
    m.lugar("praca", *PRACA)
    m.lugar("praca_sul", 0, 68.5)
    # o atalho começa atrás de raízes finas, entre duas casas
    i = m.ponto("atalho", 15.4, 84)
    R = Ref(*m.c[i], np.arctan2(m.t[i][1], m.t[i][0]) - np.pi / 2)
    C.raizes(m.movel("raizes_atalho", (*m.c[i], R.z)), R, 3.4, 2.3, semente=8, grossa=.15, n=14)
    m.marca("raizes", *m.c[i], R.z, "raizes_atalho", R.ang, 3.6, 2.4)
    for lado in (-1, 1):
        A.muro(M, m.lado(i, lado * 1.75), m.lado(i, lado * 3.6), A.quebrado([1.8, 2.3, 1.5], 1.85, 50 + lado), malha=.10)


def praca_viva(M):
    """O que só existia antes daquela noite: o sino, a carroça de lenha, barris e bancos em volta do poço."""
    x, y = 4.4, 90.4                           # na aldeia de hoje, deste sino só sobrou o poste torto
    g = Z(x, y)
    S = m.movel("sineira", (x, y, g))
    for s in (-1, 1):
        C.tora(S, (x + .98 * s, y, g - .3), (x + .64 * s, y, g + 5.3), .17, .26, 10)
        for q in (-1, 1):
            C.tora(S, (x + .98 * s, y + .95 * q, g - .1), (x + .72 * s, y + .05 * q, g + 3.3), .095, .24, 8)
    for z, w in ((1.6, 1.0), (3.3, .86), (4.95, .95)):
        C.tora(S, (x - w, y, g + z), (x + w, y, g + z + .03), .10, .25, 8)
    for lado in (-1, 1):
        C.agua_de_telhado(S, np.array([x - 1.35, y, g + 6.15]), np.array([1.0, 0, 0]), np.array([0, lado * np.cos(.78), -np.sin(.78)]), 2.7, 1.5, "telha", lambda u, v: True, .30, (.26, .75))
    torno(S, (x, y, g + 4.0), [(.05, .74), (.17, .71), (.23, .56), (.28, .30), (.37, .07), (.42, .0), (.37, .0), (.24, .26), (.0, .60)], "ferro", 24, .0, .46, metros=.7)
    cano(S, [(x + .42, y, g + 4.75), (x + .50, y - .05, g + 2.6), (x + .46, y - .1, g + .9)], .016, "cordame", 6, .34, liso=3)
    m.lugar("sineira", x, y)
    # poço, com as caixas atrás das quais eles se abaixam
    pocinho(M)
    for q, dx, dy, a, e in (("wooden_crate_01", -1.9, -.7, .5, 1.05), ("wooden_crate_01", -2.0, -1.55, 1.2, .9), ("wooden_barrels_01", 1.55, .1, .2, .85)):
        X, Y = 6.8 + dx, 74.6 + dy
        prop(q, (X, Y, Z(X, Y) - .02), (0, 0, a), e, tris=2400, tinta=.38, obj="fora", **({"partes": ["wooden_barrels_01_barrel01"]} if "barrels" in q else {}))
        A.col(X, Y, 0, 1.0, .75, .75, a)
    prop("wicker_basket_02", (5.6, 75.9, Z(5.6, 75.9)), (0, 0, 1.0), 1.0, tris=2200, tinta=.36, obj="fora")
    C.barril(12.4, 70.6, .8)
    C.barril(13.2, 71.6, .8, tombado=1.0)
    prop("painted_wooden_bench", (-8.4, 74.2, Z(-8.4, 74.2)), (0, 0, .7), 1.0, tris=2400, tinta=.32, obj="fora")
    A.col(-8.4, 74.2, 0, .5, 1.6, .5, .7)
    prop("wooden_ladder", (16.0, 86.6, Z(16, 86.6) + .05), (1.45, .1, .6), 1.0, tris=1500, tinta=.24, obj="fora")
    C.poste(M, -3.6, 71.8, 2.6, None, .6)
    m.lugar("praca", *PRACA)
    m.lugar("poco", 6.8, 74.6, 1.0)


# ------------------------------------------------------------------ forja

def forja():
    """A única casa que ele não deixou queimar. A porta é de ferro; dentro, a parede inteira é uma pintura."""
    M = m.parte("forja")
    x, y, w, d, g = FORJA
    R = Ref(x, y, 0, g)
    # encostada no rochedo
    for cx, cy, e, g_, q in ((-8.6, 111.6, 1.15, .25, "namaqualand_cliff_01"), (3.4, 113.4, 1.35, -.08, "namaqualand_cliff_02"), (14.6, 111.4, 1.15, -.35, "namaqualand_cliff_01"), (-17.5, 113.5, 1.0, .5, "namaqualand_cliff_02"), (23.5, 110.0, 1.0, -.6, "namaqualand_cliff_02")):
        prop(q, (cx, cy, Z(cx, cy) - 1.6), (0, 0, g_), e, tris=12000, tinta=.38, obj="fora")
        m.ocupa.append((cx, cy + 1.5, 4.5 * e))
    a, b, h = w / 2, d / 2, 3.5
    with Fuligem(M, lambda P: 1 - .45 * np.clip(suave(1.6, 3.6, P[:, 2] - g) * .8 + ruido(P, 1.0, 44, 3) * .5, 0, 1)):
        C.pedra_parede(M, R, (-a, -b), (a, -b), h, [(a - 1.55, a + 1.55, -.5, 3.0)], esp=.60, solta=False)
        C.pedra_parede(M, R, (a, -b), (a, b), h, [(3.3, 4.3, 1.5, 2.3)], esp=.60, solta=False)
        C.pedra_parede(M, R, (a, b), (-a, b), h, esp=.60, solta=False)
        C.pedra_parede(M, R, (-a, b), (-a, -b), h, [(3.3, 4.3, 1.5, 2.3)], esp=.60, solta=False)
        for x0, y0 in ((-a, -b), (a, -b), (a, b), (-a, b)):
            z, k = 0.0, 0
            while z < h - .1:
                t = r.uniform(.34, .46)
                l = (.86, .56) if k % 2 else (.56, .86)
                pedra(M, R(x0 - np.sign(x0) * (l[0] / 2 - .34), y0 - np.sign(y0) * (l[1] / 2 - .34), z + t / 2), (*l, t - .015), n=5, bruto=.05, lascas=6, mat="entulho", tinta=.44 + r.uniform(-.06, .06))
                z += t
                k += 1
        for k in range(9):                     # arco de aduelas sobre a porta
            an = np.pi * (k + .5) / 9
            e = np.array([[np.sin(an), 0, -np.cos(an)], [0, 1, 0], [np.cos(an), 0, np.sin(an)]])
            pedra(M, R(-1.78 * np.cos(an) * 1.0, -b - .02, 2.62 + 1.02 * np.sin(an)), (.60, .78, .50), eixo=e, n=5, bruto=.05, lascas=6, mat="entulho", tinta=.46 + r.uniform(-.05, .05))
        for s in (-1, 1):
            for k in range(5):
                pedra(M, R(s * 1.80, -b - .02, .28 + .54 * k), (.50, .80, .53), n=5, bruto=.05, lascas=6, mat="entulho", tinta=.45 + r.uniform(-.05, .05))
        for s in (-1, 1):
            C.empena(M, R, a - .05, b, h, 2.5, s, "muro", .40)
        C.telhado(M, R, a, b + .1, h + .05, 2.5, ruina=.30, semente=6, queima=.6)
        C.chamine(M, R, 0, b - .7, 0, h + 4.4, 2.4, 1.5)
    grade(M, R(-a, -b, -.03), R.ea, R.eb, 22, 16, w, d, "laje", lambda P, U: ruido(P, .5, 3) * .015, 1.6, tinta=.30)
    # a fornalha no fundo: boca, brasas e coifa
    for z in range(3):
        for k in range(6):
            pedra(M, R(-1.55 + .62 * k, b - 1.75, .16 + .30 * z), (.60, .56, .29), n=5, bruto=.05, lascas=6, mat="entulho", tinta=.34 + r.uniform(-.05, .05))
    grade(M, R(-1.75, b - 1.85, .93), R.ea, R.eb, 14, 8, 3.5, 1.5, "brasa", lambda P, U: ruido(P, .16, 7, 2) * .05, .8, tinta=.36)
    R.col(0, b - 1.2, -.1, 1.2, 3.8, 1.7)
    m.marca("brasas", *R(0, b - 1.2)[:2], g + .98, 3.2, 1.1)
    # bigorna em cima do toco
    p = R(-.1, .55)
    cano(M, [p + [0, 0, -.1], p + [0, 0, .30], p + [0, 0, .56]], [.36, .33, .34], "tronco", 14, .32, metros=.8, liso=2)
    e0 = np.array([[1.0, 0, 0], [0, 1.0, 0], [0, 0, 1.0]])
    for c, t in (((0, 0, .60), (.42, .24, .08)), ((0, 0, .70), (.20, .15, .16)), ((.02, 0, .84), (.58, .19, .15))):
        pedra(M, p + np.array(c), t, eixo=e0, n=5, bruto=.012, redondo=.05, lascas=2, mat="ferro", tinta=.50)
    cano(M, [p + [.30, 0, .85], p + [.45, 0, .87], p + [.62, 0, .90]], [.085, .055, .012], "ferro", 10, .50, metros=.5, liso=3)
    A.col(*p[:2], g, g + .95, .7, .5)
    m.lugar("bigorna", *p[:2], z=g + .93)
    C.barril(*R(-2.4, .3)[:2], .9, z=g)
    prop("wooden_table_02", R(-3.9, -1.2, 0), (0, 0, np.pi / 2), .85, tris=2600, tinta=.34, obj="fora")
    R.col(-3.9, -1.2, 0, .8, .85, 1.5)
    prop("wooden_crate_01", R(4.4, -2.6, 0), (0, 0, .3), 1.0, tris=1500, tinta=.36, obj="fora")
    prop("wooden_bucket_01", R(2.7, 1.2, 0), (0, 0, .8), 1.0, tris=2600, tinta=.36, obj="fora")
    m.bau("forja", *R(4.6, 1.9)[:2], -np.pi / 2, g, .95)
    m.lugar("carta_forja", *R(-3.9, -1.2)[:2], z=g + .70)
    m.lugar("mural_forja", *R(-3.6, b - .32)[:2], z=g + 1.75)
    # portas de ferro
    for nome, s in (("porta_e", -1), ("porta_d", 1)):
        P = m.movel(nome, tuple(R(s * 1.52, -b + .05)))
        for k in range(5):
            u = s * (1.52 - .15 - .295 * k)
            peca(P, R(u, -b + .05, .04), R(u, -b + .05, 2.96), .29, .10, "viga", cima=(0, 1, 0), passo=.5, chanfro=.012, bruto=.008, tinta=.24)
        for z in (.42, 1.45, 2.5):
            for dy in (-.075, .075):
                peca(P, R(s * 1.50, -b + .05 + dy, z), R(s * .06, -b + .05 + dy, z), .16, .030, "ferro", cima=(0, 1, 0), passo=.3, chanfro=.006, bruto=.004, tinta=.46)
            for k in range(5):
                pedra(P, R(s * (1.37 - .295 * k), -b - .05, z), (.05, .04, .05), n=2, redondo=.6, bruto=.0, mat="ferro", tinta=.55)
        torno(P, R(s * .22, -b - .10, 1.25), [(.085, 0), (.10, .012), (.10, .03), (.085, .04)], "ferro", 14, .0, .5, metros=.3, eixo=np.array([[1.0, 0, 0], [0, 0, 1.0], [0, -1.0, 0]]))
    m.lugar("forja", x, y)
    m.lugar("forja_porta", x, y - b - 1.6)
    for s in (-1, 1):                          # dois braseiros de parede, sempre acesos
        p = R(s * 2.75, -b - .55)
        z = C.braseiro(M, *p[:2], .75)
        m.marca("fogos", *p[:2], z - .02, .34, 20)


# ------------------------------------------------------------------ casa da menina

def menina():
    """A casa que ninguém queimou. No quarto, velas em roda e um desenho."""
    M = m.parte("menina")
    x, y, w, d, g = MENINA
    R = Ref(x, y, MENINA_ANG, g)
    C.casa(M, R, w, d, 2.45, 0, 2.5, .10, .0, porta=.5, semente=21, mat="telha")
    prop("old_bed_frame", R(1.75, .9, 0), (0, 0, R.ang + np.pi), .82, tris=5000, tinta=.38, obj="fora")
    R.col(1.75, .9, 0, .6, 1.0, 1.8)
    prop("spinning_wheel_01", R(-2.1, 1.4, 0), (0, 0, R.ang + .6), .85, tris=5200, tinta=.36, obj="fora")
    prop("wooden_stool_01", R(-1.5, .5, 0), (0, 0, .5), .85, tris=1500, tinta=.36, obj="fora")
    prop("wicker_basket_01", R(-2.3, -1.6, 0), (0, 0, .5), 1.0, tris=2200, tinta=.36, obj="fora")
    for k in range(9):                         # velas em roda, já gastas
        a = 2 * np.pi * k / 9 + .2
        p = R(-.2 + .72 * np.cos(a), .75 + .72 * np.sin(a), 0)
        h = r.uniform(.05, .14)
        torno(M, p, [(.055, 0), (.050, .012), (.030, .02), (.027, h), (.018, h + .004), (.0, h)], "cera", 10, .04, .5, metros=.2)
        m.marca("velas", *p[:2], g + h + .005)
    m.lugar("desenho", *R(-.2, .75)[:2], z=g + .03)
    m.lugar("menina", x, y)
    m.lugar("menina_porta", *R(0, -d / 2 - 1.2)[:2])
    m.marca("lampioes", *R(2.0, -1.9)[:2], g + .9)


# ------------------------------------------------------------------ estrada do Moinho e atalho

def saidas():
    M = m.parte("saidas")
    i = m.ponto("moinho", -28.4, 109.4)
    c, ang = m.c[i], np.arctan2(m.t[i][1], m.t[i][0]) - np.pi / 2
    R = Ref(*c, ang)
    C.raizes(m.movel("raizes_moinho", (*c, R.z)), R, 5.2, 4.0, semente=15, grossa=.34, n=24)
    m.marca("raizes", *c, R.z, "raizes_moinho", ang, 5.4, 4.0)
    for lado in (-1, 1):
        p = m.lado(i, lado * 5.0)
        prop("namaqualand_cliff_02" if lado > 0 else "namaqualand_cliff_01", (*p, Z(*p) - 1.0), (0, 0, ang + 1.5 * lado), .95, tris=12000, tinta=.38, obj="fora")
        A.col(*p, Z(*p) - 1, Z(*p) + 4, 3.0, 5.0, ang)
        for k in range(3):                     # marcos altos da estrada velha
            q = m.lado(m.ponto("moinho", -16 - 5 * k, 98 + 4 * k), lado * 2.3)
            for z, w in ((.30, .46), (.92, .40), (1.45, .34)):
                pedra(M, (*q, Z(*q) + z), (w, w, .60), n=5, bruto=.06, lascas=7, mat="entulho", tinta=r.uniform(.36, .46))
            A.col(*q, Z(*q) - .2, Z(*q) + 1.7, .45, .45)
    m.lugar("moinho", *m.c[m.ponto("moinho", -35, 119)])
    m.lugar("raizes_moinho", *c)
    # a resina que sobrou: um barrilinho em cada ponta da aldeia
    R = Ref(MENINA[0], MENINA[1], MENINA_ANG, MENINA[4])
    for nome, (x, y) in (("menina", R(-1.5, -3.9)[:2]), ("atalho", (17.4, 15.3)), ("moinho", (-27.6, 102.4))):
        C.barril(x, y, .62)
        m.lugar("resina_" + nome, x, y, .55)
        m.ocupa.append((x, y, .8))
    # baú escondido atrás das casas do nascente, na subida do atalho
    p = m.lado(m.ponto("atalho", 33, 66), -1.7)
    m.bau("encosta", *p, 1.9)
    # degraus velhos na parte mais íngreme
    for nome, (x0, y0), (x1, y1) in (("atalho", (33.3, 57), (31.6, 51)), ("descida", (-9.5, 27.6), (-12.2, 31.4))):
        a, b = m.ponto(nome, x0, y0), m.ponto(nome, x1, y1)
        for j in range(min(a, b), max(a, b), 3):
            p, t = m.c[j], m.t[j]
            q = -.95
            while q < .95:
                l = r.uniform(.45, .8)
                s = m.lado(j, q + l / 2)
                pedra(M, (*s, Z(*s) - .03), (.42, l, .20), eixo=np.array([[*t, 0], [-t[1], t[0], 0], [0, 0, 1.0]]), n=4, bruto=.05, lascas=5, redondo=.15, mat="laje", tinta=r.uniform(.28, .40))
                q += l


if not SONHO:
    mirante()
    descida()
portao()
praca()
forja()
menina()
if not SONHO:
    saidas()
m.beira(["descida", "moinho", "atalho", "menina"], pedras=130, calcada=260, raizes=0 if SONHO else 5, troncos=2 if SONHO else 7)
m.lugar("entrada", 0, -2.5)
m.lugar("mirante", 8, 14.2)
m.lugar("atalho_alto", 17.0, 12.4)
m.lugar("atalho_baixo", 13.0, 84)
m.aberto += [(8, 17, 3.5), (0, 66, 4), (3, 97, 5)]
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": .92, "mato": .72, "capim": .75}, next((int(a) for a in sys.argv[1:] if a.isdigit()), 48))
