"""Interior da casa do velho: antigo e acolhedor, com algo fora do lugar (duas cadeiras prontas, um relógio parado, nenhuma cama).

Uso: python velho.py [amostras]      grava lio/assets/environments/velho/
Medidas em metros, com a sala do fogo centrada na origem e o piso em z = 0; a porta fica em y = -2,14 (Godot: z = +2,14).
As paredes de fora são de arredores.py (casa_do_velho); aqui fica só o que se vê de dentro.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
import casa
from base import *  # noqa
from casa import livro, lenha, mapa_aberto, vela, _circ
from saida import assa, diz, grava_cena, junta, luz, prepara, primitivas, recebe_luz, suaviza, v2

A, B = 2.44, 2.14                       # meia largura e meia profundidade da sala do fogo
D = 6.30                                # a parede da direita: depois da sala do fogo vem o lado dos escritos, sem divisória
H, CUME, QUEDA = 2.25, 4.0, 1.75 / 2.4  # beiral, cumeeira e inclinação, iguais às de fora
PORTA = (-.55, .45, 0.0, 2.0)
JANELA = (1.20, 1.95, .95, 1.65)
JANELA_2 = (4.10, 4.85, .95, 1.65)
FOGO_Y = .55
teto = lambda y: CUME - .05 - QUEDA * np.abs(y)
X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
r = base.rng
chamas = []


def passa(de, para):
    """Junta uma Malha em outra."""
    ini = 0
    for v, uv, t, f, m in zip(de.v, de.uv, de.t, de.f, de.m):
        para.junta(v, uv, f - ini, de.mats[m[0]], t)
        ini += len(v)


def paredes(M):
    """Reboco grosso sobre pedra, mais escuro perto do chão e do fogo."""
    alt, pedra_ = altura("rough_plaster_broken"), altura("old_stone_wall")
    q = .04
    furos = tuple((x0 + A, x1 + A, z0 - .5 if z0 == 0 else z0, z1) for x0, x1, z0, z1 in (PORTA, JANELA, JANELA_2))
    lados = [((-A, -B, 0), X, A + D, furos, True, None), ((-A, B, 0), X, A + D, (), False, None),
             ((-A, -B, 0), Y, 2 * B, (), False, 1), ((D, -B, 0), Y, 2 * B, (), True, 1)]
    for i, (o, eu, c, fu, vira, empena) in enumerate(lados):
        h = CUME if empena else H + .30
        corta = (lambda P, d: P[:, 2] > teto(P[:, 1]) + .10) if empena else None
        falha = lambda P, k=i: ruido(P, .8, 40 + k, 3) + .30 * ruido(P, .15, 60 + k, 2) + .55 * suave(.2, 1.0, P[:, 2]) - .28
        fumo = lambda P: .13 * np.exp(-(((P[:, 0] + A) / 1.2) ** 2 + ((P[:, 1] - FOGO_Y) / 1.3) ** 2))
        grade(M, o, eu, Z, int(c / q), int(h / q), c, h, "pedra", lambda P, U: amostra(pedra_, U[:, 0], U[:, 1]) * .05 - .03, 1.7, (i * .37, .2), fu,
              lambda P, U: .44 + ruido(P, .7, 8, 2) * .10 - fumo(P), corta, vira=vira)

        def desl(P, U):
            f = suave(-.05, .10, falha(P))
            return -.05 + f * .085 + amostra(alt, U[:, 0], U[:, 1]) * .014 * f + ruido(P, .6, 12, 2) * .012
        grade(M, o, eu, Z, int(c / q), int(h / q), c, h, "reboco", desl, 1.5, (i * .31, .1), fu,
              lambda P, U: .52 - .13 * (1 - suave(.3, 1.3, P[:, 2])) + ruido(P, .6, 18, 3) * .12 - fumo(P),
              lambda P, d, e=empena: (d < -.03) | ((P[:, 2] > teto(P[:, 1]) + .10) if e else False), vira=vira)
    # espessura da parede na porta e na janela
    y0, esp = -B - .48, .52
    rel = lambda P, U: amostra(pedra_, U[:, 0], U[:, 1]) * .03 - .015
    for x0, x1, z0, z1 in (PORTA, JANELA, JANELA_2):
        for x, v in ((x0, False), (x1, True)):
            grade(M, (x, y0, z0), Y, Z, 10, int((z1 - z0) / .06), esp, z1 - z0, "pedra", rel, 1.7, (.2, .4), (), .42, vira=v)
        grade(M, (x0, y0, z1), X, Y, 16, 10, x1 - x0, esp, "pedra", rel, 1.7, (0, 0), (), .35, vira=True)
        if z0 > 0:
            peca(M, (x0 - .06, -B - .16, z0 - .01), (x1 + .06, -B - .16, z0 - .01), .46, .06, "madeira", tinta=.42)
    peca(M, (PORTA[0], -B - .20, -.02), (PORTA[1], -B - .20, -.02), .50, .07, "madeira", chanfro=.02, bruto=.012, tinta=.38)


def madeiramento(M):
    k = dict(chanfro=.018, bruto=.010, torto=.02)
    a, b = A - .05, B - .05
    d = D - .05
    for x in (-a, a, d):
        for y in (-b, b):
            peca(M, (x, y, -.02), (x, y, H), .20, .20, tinta=.40, **k)
    for x in (PORTA[0] - .075, PORTA[1] + .075):
        peca(M, (x, -b, -.02), (x, -b, H), .17, .17, tinta=.40, **k)
    peca(M, (PORTA[0] - .22, -b + .01, PORTA[3] + .09), (PORTA[1] + .22, -b + .01, PORTA[3] + .09), .19, .18, tinta=.40, **k)
    peca(M, (d, -.1, -.02), (d, -.1, H), .17, .17, tinta=.40, **k)
    for y in (-b, b):
        peca(M, (-A, y, H + .02), (D, y, H + .02), .22, .20, tinta=.40, **k)
    for x in (-a, d):
        peca(M, (x, -B, H + .02), (x, B, H + .02), .20, .19, tinta=.40, **k)
    # moldura da janela
    for x0, x1, z0, z1 in (JANELA, JANELA_2):
        peca(M, (x0 - .14, -b - .02, z1 + .07), (x1 + .14, -b - .02, z1 + .07), .15, .14, tinta=.40, **k)
        for x in (x0 - .05, x1 + .05):
            peca(M, (x, -b - .02, z0 - .02), (x, -b - .02, z1 + .02), .11, .12, tinta=.40, **k)
    # tirantes, pendurais, cumeeira e caibros
    for x in (-1.0, .95, a, 4.35):
        peca(M, (x, -B - .1, H + .20), (x, B + .1, H + .20), .17, .20, tinta=.36, chanfro=.022, bruto=.011, torto=.04)
        peca(M, (x, 0, H + .28), (x, 0, CUME - .2), .13, .13, tinta=.36, **k)
        for s in (-1, 1):
            peca(M, (x, s * .08, H + .55), (x, s * .95, teto(.95) - .12), .10, .10, tinta=.36, cima=X, **k)
    peca(M, (-A, 0, CUME - .20), (D, 0, CUME - .20), .15, .17, tinta=.34, **k)
    for s in (-1, 1):
        for x in np.arange(-A + .12, D, .52):
            peca(M, (x + r.uniform(-.03, .03), s * (B + .1), teto(B + .1) - .07), (x, 0, CUME - .12), .08, .10, "madeira", tinta=.33, bruto=.010, torto=.03)
        # palha por dentro, com pontas soltas
        n, m = 126, 50
        u, v = np.meshgrid(np.linspace(-A - .1, D + .1, n), np.linspace(0, B + .25, m), indexing="ij")
        u, v = u.ravel(), v.ravel()
        P = np.column_stack([u, s * v, teto(v)])
        P[:, 2] += ruido(P * [7, 1, 1], .3, 16, 2) * .022 + ruido(P, .5, 21, 2) * .02
        i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing="ij")
        q = (i * m + j).ravel()
        F = np.column_stack([q, q + m, q + m + 1, q + 1])
        M.junta(P, np.column_stack([u, v * 1.25]) / .9, F if s < 0 else F[:, ::-1], "palha", .40 + ruido(P, .5, 17, 3) * .12)


def piso(M):
    x = -A - .05
    while x < D:
        w = r.uniform(.19, .29)
        y = -B - .05
        while y < B:
            c = min(r.uniform(1.4, 3.2), B + .05 - y)
            if B + .05 - y - c < .5:
                c = B + .05 - y
            z = -.017 + r.uniform(-.004, .004)
            peca(M, (x + w / 2, y + .003, z), (x + w / 2, y + c - .003, z + r.uniform(-.003, .003)), w - r.uniform(.004, .009), .034, "assoalho", passo=.09,
                 chanfro=.006, nx=5, ny=1, torto=.003, bruto=.0045, tinta=.46 + r.uniform(-.12, .10))
            y += c
        x += w
    grade(M, (-A - .1, -B - .1, -.05), X, Y, 14, 8, A + D + .2, 2 * B + .2, "po", lambda P, U: P[:, 0] * 0, 1.3, tinta=.12)


def lareira(M):
    """A mesma construção da casa do Lio, trazida para esta parede e aparada embaixo da palha."""
    T = Malha()
    casa.lareira(T)
    d = np.array([casa.L - A, FOGO_Y - casa.LAREIRA_Y, 0])
    T.v = [v + d for v in T.v]
    for v, t in zip(T.v, T.t):
        v[:, 2] = np.minimum(v[:, 2], teto(v[:, 1]) + .02)
        # pedra mais escura que a do Lio, com fuligem subindo da boca
        t *= .80 - .38 * np.exp(-((v[:, 1] - FOGO_Y) / .42) ** 2) * suave(.72, .95, v[:, 2]) * (1 - suave(1.20, 1.9, v[:, 2])) * (v[:, 0] > -A + .3)
        # fundo da boca preto de fuligem, para as labaredas aparecerem
        boca = (np.abs(v[:, 1] - FOGO_Y) < .44) & (v[:, 0] < -A + .62) & (v[:, 2] > .05) & (v[:, 2] < 1.0)
        t *= np.where(boca, .30, 1.0)
    passa(T, M)


def tapete(M, c, w, h, giro):
    """Tapete de tiras trançadas, gasto na beira."""
    n = 40
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n), indexing="ij")
    u, v = u.ravel(), v.ravel()
    x, y = u * np.sqrt(1 - v ** 2 / 2) * w / 2, v * np.sqrt(1 - u ** 2 / 2) * h / 2
    t = np.maximum(np.abs(u), np.abs(v))
    z = .012 + .004 * np.cos(t * 9 * 2 * np.pi) + ruido(np.column_stack([x, y, x * 0]), .5, 5, 2) * .006 - .014 * suave(.93, 1.0, t)
    a, b = np.cos(giro), np.sin(giro)
    P = np.column_stack([c[0] + x * a - y * b, c[1] + x * b + y * a, np.maximum(z, .001)])
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    q = (i * n + j).ravel()
    tinta = np.where(np.floor(t * 9) % 3 == 0, .34, np.where(np.floor(t * 9) % 3 == 1, .17, .25))
    M.junta(P, np.column_stack([x, y]) / .35, np.column_stack([q, q + n, q + n + 1, q + 1]), "manta", tinta)


def acende(o):
    """Chama no ponto mais alto da peça (castiçais escaneados)."""
    v = np.array([p.co for p in o.data.vertices])
    p = v[v[:, 2].argmax()]
    chamas.append((float(p[0]), float(p[1]), float(p[2]) + .004))


def fila_de_livros(x0, x1, y, z, vao=.27):
    x = x0
    while x < x1 - .04:
        n = int(r.integers(1, 21))
        e = r.uniform(.86, 1.02) * min(1, vao / .25)
        larg = (.025 + .012 * (n > 12)) * e + .004
        t = r.uniform(-.02, .02) if r.uniform() < .85 else .16
        prop("book_encyclopedia_set_01", (x + larg / 2 + abs(t) * .1, y + r.uniform(-.015, .02), z), (0, t, 0), e, partes=["book_encyclopedia_set_01_book%02d" % n],
             tris=260, tinta=r.uniform(.30, .56), obj="livro")
        x += larg + abs(t) * .22 + (r.uniform(.05, .16) if r.uniform() < .07 else 0)


def moveis(M):
    s = lambda *a, **k: prop(*a, obj="velho", **k)
    tapete(M, (-.95, .30, 0), 2.0, 1.75, .2)
    # as duas cadeiras frente a frente, perto do fogo, com a mesinha já posta entre elas
    s("Rockingchair_01", (-.82, 1.12, .015), (0, 0, -.42), 1.0, tris=9000, tinta=.50)
    s("wooden_stool_01", (-1.02, -.52, .015), (0, 0, .4), 1.0, tris=3500, tinta=.46)
    s("round_wooden_table_01", (-.08, .28, .015), (0, 0, .5), (.56, .56, .56), tris=5000, tinta=.44)
    t = .015 + 1.0 * .56 + .004
    for x, y, g in ((-.18, .42, .3), (-.20, .10, 2.0)):
        s("wooden_bowl_02", (x, y, t), (0, 0, g), .95, tris=1800, tinta=.50)
    acende(s("wooden_candlestick", (.10, .30, t), (0, 0, 0), 1.1, tris=3500, tinta=.50))
    # fundo: relógio parado, estante e armário entalhado
    s("vintage_grandfather_clock_01", (-1.72, B - .27, 0), (0, 0, .05), .98, tris=7500, tinta=.44)
    ex, ey = -.42, B - .33
    s("wooden_bookshelf_worn", (ex, ey, 0), (0, 0, 0), 1.0, tris=5000, tinta=.40)
    for z, x0, x1, v in ((.115, -.60, .60, .25), (.395, -.62, .20, .25), (.675, -.20, .62, .26), (.965, -.62, .62, .28), (1.285, -.62, .34, .30)):
        fila_de_livros(ex + x0, ex + x1, ey - .06, z, v)
    livro(M, (ex + .45, ey - .05, .43), .17, .24, .045, .3, .40)
    livro(M, (ex + .44, ey - .04, .48), .16, .22, .038, -.1, .48)
    livro(M, (ex - .42, ey - .05, .71), .18, .25, .05, 1.4, .36)
    acende(s("brass_candleholders", (ex - .34, ey - .10, 1.665), (0, 0, 0), .72, partes=["brass_candleholder_01"], tris=3000, tinta=.5))
    for k in range(5):
        rolo(M, (ex + .18 + .075 * (k % 3) + .03 * (k // 3), ey - .02, 1.70 + .058 * (k // 3)), .34, .030, (.05 * r.normal(), 1, 0), tinta=.40 + .04 * (k % 3))
    s("GothicCabinet_01", (1.50, B - .40, 0), (0, 0, 0), .84, tris=9000, tinta=.50)
    s("brass_pot_01", (2.0, B - .34, 2.0), (0, 0, .7), .8, tris=1800, tinta=.40)
    s("wicker_basket_02", (1.12, B - .34, 2.0), (0, 0, -.3), 1.0, partes=["wicker_basket_02_base"], tris=2600, tinta=.42)
    # parede da direita: a mesa de quem procura alguma coisa
    mx, my, h = D - .44, .10, .80
    s("wooden_table_02", (mx, my, 0), (0, 0, np.pi / 2), 1.0, tinta=.42)
    h += .004
    mapa_aberto(M, (mx - .04, my - .10, h), .52, .42, .15)
    s("seadogs_compass", (mx - .16, my + .16, h), (0, 0, 2.2), 1.15, tris=4000, tinta=.5)
    for k, (w, e, g) in enumerate(((.19, .05, .1), (.17, .04, .35), (.18, .035, -.1))):
        livro(M, (mx + .14, my + .38, h + .028 + .048 * k), w, .25, e, g, (.38, .46, .34)[k])
    vela(M, (mx + .20, my + .10, h), .15, .026, chamas)
    vela(M, (mx + .26, my + .02, h), .07, .030)
    vela(M, (mx + .12, my - .46, h), .10, .024, chamas)
    rolo(M, (mx + .20, my - .28, h + .03), .36, .028, (.2, 1, 0), tinta=.44)
    s("carved_wooden_plate", (mx - .10, my - .42, h), (0, 0, 0), .8, tris=1500, tinta=.42)
    # papéis presos na parede, por cima da mesa
    for y, z, w, hh, g, mt in ((-.28, 1.48, .30, .40, .05, "papel"), (.12, 1.55, .52, .40, -.03, "mapa"), (.52, 1.42, .24, .32, .10, "papel")):
        T = Malha()
        mapa_aberto(T, (0, 0, 0), hh, w, 0, mt, .006)
        T.v = [np.column_stack([D - .075 - v[:, 2], my + y + v[:, 1] * np.cos(g) - v[:, 0] * np.sin(g), z + v[:, 0] * np.cos(g) + v[:, 1] * np.sin(g)]) for v in T.v]
        passa(T, M)
    # roca perto da janela
    s("spinning_wheel_01", (1.62, -1.38, 0), (0, 0, .75), 1.05, tris=12000, tinta=.46)
    s("wicker_basket_02", (1.02, -1.72, 0), (0, 0, .8), 1.5, tris=4500, tinta=.40)
    vela(M, (JANELA[0] + .16, -B - .10, JANELA[2] + .024), .09, .025, chamas)
    # lenha, vassoura e caldeirão no canto da lareira
    for k in range(13):
        lenha(M, (-A + .12 + .15 * (k % 4) + .07 * (k // 4 % 2), -B + .16, .075 + .125 * (k // 4)), (-A + .12 + .15 * (k % 4) + .07 * (k // 4 % 2), -B + .62, .075 + .125 * (k // 4)), r.uniform(.055, .068), .42)
    prop("wooden_broom", (-1.55, -B + .13, 0), (-.10, 0, .3), 1.0, tris=2500, tinta=.42, obj="velho")
    s("brass_pot_01", (-1.62, -.36, .02), (0, 0, .4), 1.0, tris=3000, tinta=.34)
    # consolo da lareira
    cx = -A + .50
    vela(M, (cx, FOGO_Y - .58, 1.348), .13, .025, chamas)
    vela(M, (cx + .05, FOGO_Y - .47, 1.348), .07, .028)
    vela(M, (cx - .02, FOGO_Y + .56, 1.348), .10, .024, chamas)
    torno(M, (cx, FOGO_Y + .28, 1.348), [(0, 0), (.045, 0), (.062, .04), (.058, .085), (.043, .11), (.050, .125), (.044, .124), (.037, .11), (0, .09)], "ceramica", 24, tinta=.40)
    livro(M, (cx, FOGO_Y - .10, 1.375), .15, .21, .04, 1.2, .40)
    # velas no chão, ao pé do relógio
    for x, y, h_, f in ((-1.28, B - .22, .10, chamas), (-1.20, B - .32, .05, None), (-1.33, B - .36, .14, chamas)):
        vela(M, (x, y, 0), h_, .030, f)
    # lustre de ferro na viga, com uma vela dentro
    s("lantern_chandelier_01", (.95, .12, 1.72), (0, 0, .3), .95, tris=6000, tinta=.5)
    chamas.append((.95, .12, 1.72 + .20))
    cano(M, [(.95, .12, 1.72 + .82), (.95, .12, H + .12)], .008, "ferro", 7, .4, liso=1)
    ervas(M)
    escritorio(M, s)


def papel(M, o, eu, ev, w, h, qual, semente, enrola=.02):
    """Uma folha escrita com o centro em `o`, deitada nos eixos eu, ev; `qual` (0 a 3) escolhe o que está nela. As beiras enrolam."""
    n = 9
    u, v = (k.ravel() for k in np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n), indexing="ij"))
    eu, ev = np.array(eu, float), np.array(ev, float)
    cima = np.cross(eu, ev)
    Q = np.column_stack([u * w, v * h, u * 0 + semente])
    P = np.asarray(o, float) + np.outer(u * w, eu) + np.outer(v * h, ev) + np.outer(.003 + enrola * (np.abs(v) * 2) ** 3 + (ruido(Q, .12, 70, 2) * .5 + .5) * enrola * .6, cima)
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    q = (i * n + j).ravel()
    F = np.column_stack([q, q + n, q + n + 1, q + 1])
    U = np.column_stack([(u + .5) * .5 + .5 * (qual % 2), (v + .5) * .5 + .5 * (1 - qual // 2)])
    M.junta(P, U, F, "escritos", .5)
    M.junta(P, U, F[:, ::-1], "papel", .38)


def escritorio(M, s):
    """O lado dos escritos: trinta e cinco invernos de folhas. Nas paredes, em varais, nas mesas e pelo chão, com um caminho estreito no meio."""
    q = np.random.default_rng(35)
    # duas estantes no fundo e uma mesa comprida entre as janelas
    for ex, cheia in ((3.35, 5), (4.75, 4)):
        s("wooden_bookshelf_worn", (ex, B - .33, 0), (0, 0, 0), 1.0, tris=5000, tinta=.38)
        for z, x0, x1, v in ((.115, -.62, .30, .25), (.395, -.62, .62, .25), (.675, -.62, .10, .26), (.965, -.30, .62, .28), (1.285, -.62, .50, .30))[:cheia]:
            fila_de_livros(ex + x0, ex + x1, B - .39, z, v)
        for k in range(6):
            rolo(M, (ex - .30 + .085 * k, B - .35, 1.70 + .06 * (k % 2)), .34, .030, (.06 * q.normal(), 1, 0), tinta=.40 + .03 * (k % 3))
        for k in range(7):
            papel(M, (ex + .25 + q.uniform(-.05, .05), B - .40 + q.uniform(-.03, .03), .70 + .008 * k if ex < 4 else .99 + .008 * k), (1, 0, 0), (0, 1, 0), .20, .27, int(q.integers(0, 4)), k)
    tx, ty, h = 3.45, -B + .52, .804
    s("wooden_table_02", (tx, ty, 0), (0, 0, 0), 1.0, tinta=.40)
    s("wooden_stool_01", (tx + .10, ty + .74, .015), (0, 0, 1.1), 1.0, tris=3500, tinta=.42)
    for k in range(11):
        a = q.uniform(-.5, .5)
        papel(M, (tx + q.uniform(-.48, .48), ty + q.uniform(-.20, .20), h + .004 * k), (np.cos(a), np.sin(a), 0), (-np.sin(a), np.cos(a), 0), .21, .28, k % 4, 20 + k)
    vela(M, (tx - .46, ty - .20, h + .02), .13, .026, chamas)
    vela(M, (tx + .50, ty - .16, h + .02), .06, .030)
    torno(M, (tx + .34, ty - .22, h + .02), [(0, 0), (.026, 0), (.034, .02), (.030, .045), (.016, .055), (.018, .064), (.012, .062), (0, .05)], "ceramica", 18, tinta=.26)
    for k, (w, e, g) in enumerate(((.20, .055, .2), (.18, .04, -.2), (.17, .045, .5), (.16, .035, .1))):
        livro(M, (5.55, -1.55, .03 + .05 * k), w, .26, e, g, (.38, .46, .34, .42)[k])
    s("wooden_crate_01", (5.75, 1.55, 0), (0, 0, .3), .85, tris=1800, tinta=.38)
    for k in range(7):
        rolo(M, (5.62 + .09 * (k % 4), 1.50 + .10 * (k // 4), .50 + .02 * k), .55, .030, (.25 * q.normal(), .3 * q.normal(), 1), tinta=.42)
    vela(M, (5.75, 1.20, 0), .11, .030, chamas)
    tapete(M, (4.30, .05, 0), 2.3, 1.5, -.1)
    # folhas pregadas nas paredes, umas por cima das outras; onde ficam as janelas e as estantes, não
    def parede(n, onde, eu, faixa, altura, evita=()):
        for k in range(n):
            a, z = q.uniform(*faixa), q.uniform(*altura)
            if any(x0 - .16 < a < x1 + .16 and z0 - .2 < z < z1 + .2 for x0, x1, z0, z1 in evita):
                continue
            g = q.normal() * .09
            e, c = np.array(eu, float), np.array([0, 0, 1.0])
            papel(M, onde(a, z, .004 * (k % 5)), e * np.cos(g) + c * np.sin(g), c * np.cos(g) - e * np.sin(g), q.uniform(.17, .24), q.uniform(.24, .32), int(q.integers(0, 4)), 40 + k, .012)
    parede(34, lambda a, z, e: (D - .085 - e, a, z), (0, -1, 0), (-1.95, 1.95), (.95, 2.25), ((-.95, .85, 1.2, 1.9),))
    parede(26, lambda a, z, e: (a, -B + .085 + e, z), (-1, 0, 0), (2.55, 6.1), (.95, 2.15), (JANELA_2,))
    parede(9, lambda a, z, e: (a, B - .085 - e, z), (1, 0, 0), (5.45, 6.1), (.7, 2.1))
    # um varal de folhas diante das estantes; no meio da sala, ou do lado da janela, taparia a câmera
    for y, x0, x1 in ((1.44, 2.62, 5.46),):
        fio = lambda x: 2.12 - .12 * np.sin(np.pi * (x - x0) / (x1 - x0))
        cano(M, [(x, y, fio(x)) for x in np.linspace(x0, x1, 14)], .004, "corda", 6, .4, liso=1)
        x = x0 + .25
        while x < x1 - .2:
            w = q.uniform(.18, .24)
            g = q.normal() * .10
            alto = q.uniform(.24, .31)
            lado = 1 if q.random() < .5 else -1
            papel(M, (x, y, fio(x) - alto / 2 + .01), (lado * np.cos(g), lado * np.sin(g), 0), (0, 0, 1), w, alto, int(q.integers(0, 4)), 90 + x, .018)
            peca(M, (x, y, fio(x) - .025), (x, y, fio(x) + .025), .012, .016, tinta=.44, chanfro=.002)
            x += w + q.uniform(.05, .30)
    # pelo chão: montes junto das paredes e folhas soltas até a porta da sala do fogo
    for k in range(64):
        x, y = q.uniform(2.3, D - .3), q.uniform(-B + .3, B - .75)
        if abs(y - .05) < .42 and x < 5.1 and q.random() < .75:
            continue                                       # por onde ele passa todo dia
        a = q.uniform(0, 6.28)
        papel(M, (x, y, .006 + .0025 * (k % 7)), (np.cos(a), np.sin(a), 0), (-np.sin(a), np.cos(a), 0), q.uniform(.18, .23), q.uniform(.25, .31), int(q.integers(0, 4)), 130 + k, .020)
    for x, y, n in ((2.62, 1.50, 16), (5.95, -.95, 20), (4.35, -1.75, 12), (2.62, -1.62, 9)):
        for k in range(n):
            a = q.normal() * .35
            papel(M, (x + q.normal() * .02, y + q.normal() * .02, .008 + .011 * k), (np.cos(a), np.sin(a), 0), (-np.sin(a), np.cos(a), 0), .21, .29, int(q.integers(0, 4)), 200 + k, .006)
    # um lustre a mais, na viga deste lado
    s("lantern_chandelier_01", (4.35, .10, 1.72), (0, 0, 1.1), .95, tris=6000, tinta=.5)
    chamas.append((4.35, .10, 1.72 + .20))
    cano(M, [(4.35, .10, 1.72 + .82), (4.35, .10, H + .12)], .008, "ferro", 7, .4, liso=1)


def ervas(M):
    """Maços pendurados no tirante da esquerda."""
    nomes = (("nettle_plant_tall_a_LOD0", 2.4), ("nettle_plant_tall_b_LOD0", 2.6), ("nettle_plant_medium_a_LOD0", 3.0))
    for k, y in enumerate((-1.45, -1.05, -.62, .1, 1.55)):
        z = H + .08
        cano(M, [(-1.0, y, z + .04), (-1.0, y, z - .06)], .004, "corda", 6, .4, liso=1)
        for q in range(3):
            n, e = nomes[(k + q) % 3]
            g = q * 2.1 + k
            prop("nettle_plant", (-1.0 + .02 * np.cos(g), y + .02 * np.sin(g), z - .03), (np.pi + .2 * np.cos(g), .2 * np.sin(g), g), e, partes=[n], tris=1100,
                 tinta=(.42, .30, .36, .46, .33)[k], obj="erva")


CORES = {"Rockingchair_01": (.46, .46, .46), "GothicCabinet_01": (.50, .52, .54), "wooden_bookshelf_worn": (.34, .32, .31), "wooden_stool_01": (.44, .42, .40),
         "round_wooden_table_01": (.36, .42, .46), "wooden_table_02": (.36, .35, .35), "spinning_wheel_01": (.62, .58, .55), "brass_candleholders_01": (.55, .50, .44),
         "wooden_candlestick": (.50, .47, .45), "brass_pot_01": (.42, .36, .32), "wooden_bowl_02": (.20, .21, .24), "wicker_basket_02": (.50, .48, .46),
         "vintage_grandfather_clock_01": (.46, .48, .49), "lantern_chandelier_01": (.55, .50, .46), "seadogs_compass": (.60, .56, .50),
         "book_encyclopedia_set_01_cover": (.50, .44, .40), "book_encyclopedia_set_01_paper": (.55, .50, .42), "carved_wooden_plate": (.55, .52, .48)}


def monta():
    P, Q, O = Malha(), Malha(), Malha()
    paredes(P)
    lareira(P)
    madeiramento(P)
    piso(Q)
    moveis(O)
    obs = [P.objeto("velho_paredes"), Q.objeto("velho_piso"), O.objeto("velho_objetos")]
    obs.append(junta([o for o in bpy.data.objects if o.type == "MESH" and o not in obs], "velho_escaneados"))
    return obs


if __name__ == "__main__":
    AMOSTRAS = next((int(a) for a in sys.argv[1:] if a.isdigit()), 96)
    obs = monta()
    diz("montada", {o.name: len(o.data.vertices) for o in obs})
    prepara()
    fogo = luz("POINT", (-A + .58, FOGO_Y, .46), 60, .10)
    velas = [luz("POINT", (x, y, z + .035), 6, .02) for x, y, z in chamas]
    recebe_luz(obs)
    R = assa(obs, [fogo], 0, {"INDIRECT"}, AMOSTRAS)
    diz("fogo")
    V = assa(obs, velas, 0, {"DIRECT", "INDIRECT"}, AMOSTRAS // 2)
    diz("velas")
    C = assa(obs, [], .5, {"DIRECT", "INDIRECT"}, AMOSTRAS)
    diz("ceu")
    g = {}
    for o in obs:
        l = {k: suaviza(o, v[o.name]) for k, v in (("R", R), ("G", C), ("B", V))}
        l["R"], l["G"] = l["R"] * 4, l["G"] * 2
        g[o.name] = primitivas(o, l)
    grava_cena("velho", g, obs, {"chamas": [v2(c) for c in chamas], "fogo": v2((-A + .58, FOGO_Y, .46))}, cores=CORES)
