"""Casa do Lio (interior, esconderijo da Cena 4 e a frente na floresta), conforme as duas artes de referência.

Medidas em metros; Blender (x, y, z) vira Godot (x, z, -y).
Sala: x -3..3, y -3..3, beiral a 2,5 m, cumeeira no eixo x.
Parede x=-3: mesa, prateleira e lareira. Parede y=+3: janela quebrada, baú e porta. Parede x=+3: estante.
"""
import os
import sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *  # noqa
import base

L = 3.0            # meia largura da sala
BEIRAL = 2.5
CUME = 4.25
JANELA = (-2.02, -1.08, 1.05, 2.0)       # x0, x1, z0, z1
PORTA = (0.72, 1.78, 0.0, 2.1)
FURO = (0.22, 0.90, -1.02, -0.06)        # esconderijo: x0, x1, y0, y1
LAREIRA_Y = 1.72
LUA = (0.25, -1.0, -0.62)      # direção da luz: entra pela porta e pela janela
r = base.rng


def zteto(y):
    return BEIRAL + (CUME - BEIRAL) * (1 - np.abs(y) / L)


# ------------------------------------------------------------------ paredes

def paredes(M):
    alt = altura("old_stone_wall")
    rel = lambda P, U: amostra(alt, U[:, 0], U[:, 1]) * 0.055 - 0.02 + ruido(P, 0.8, 3, 2) * 0.02
    suj = lambda P, U: 0.47 - 0.10 * (1 - suave(0, 0.7, P[:, 2])) + ruido(P, 0.7, 8, 2) * 0.10
    q = 0.032
    n = int(2 * L / q)
    m = int(BEIRAL / q)
    jan = (JANELA[0] + L, JANELA[1] + L, JANELA[2], JANELA[3])
    por = (PORTA[0] + L, PORTA[1] + L, -1, PORTA[3])
    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    lados = [((-L, L, 0), X, (jan, por), False), ((-L, -L, 0), Y, (), False),
             ((L, -L, 0), Y, (), True), ((-L, -L, 0), X, (), True)]
    for i, (o, eu, fu, vira) in enumerate(lados):
        grade(M, o, eu, Z, n, m, 2 * L, BEIRAL + 0.02, "pedra", rel, 1.7, (i * 0.37, i * 0.21), fu, suj, vira=vira)
    # reboco velho por cima, caindo aos pedaços
    altr = altura("rough_plaster_broken")

    def masc(P, k):
        z = P[:, 2]
        a = ruido(P, 0.85, 40 + k, 3) + 0.35 * ruido(P, 0.16, 60 + k, 2)
        return a + 0.50 * suave(0.7, 1.5, z) - 0.50

    for i, (o, eu, fu, vira) in enumerate(lados):
        def desl(P, U, k=i):
            f = suave(-0.05, 0.10, masc(P, k))
            return -0.05 + f * 0.092 + amostra(altr, U[:, 0], U[:, 1]) * 0.014 * f + ruido(P, 0.5, 12, 2) * 0.012

        def corta(P, d):
            return d < -0.03
        grade(M, o, eu, Z, n, m, 2 * L, BEIRAL + 0.02, "reboco", desl, 1.5, (i * 0.31, 0.1), fu,
              lambda P, U: 0.50 - 0.12 * (1 - suave(0.4, 1.4, P[:, 2])) + ruido(P, 0.6, 18, 3) * 0.13, corta, vira=vira)
    # lado de fora (só se vê da clareira)
    e = L + 0.38
    fora = lambda P, U: amostra(alt, U[:, 0], U[:, 1]) * 0.06 - 0.03
    n2 = int(2 * e / 0.06)
    d = e - L
    fj = (JANELA[0] + e, JANELA[1] + e, JANELA[2] + 0.55, JANELA[3] + 0.55)
    fp = (PORTA[0] + e, PORTA[1] + e, 0.45, PORTA[3] + 0.55)
    musgo = lambda P, U: 0.40 + ruido(P, 0.7, 28, 2) * 0.1
    for o, eu, fu, vira, empena in (((-e, e, -0.55), X, (fj, fp), True, False), ((-e, -e, -0.55), Y, (), True, True),
                                    ((e, -e, -0.55), Y, (), False, True), ((-e, -e, -0.55), X, (), False, False)):
        h = (CUME if empena else zteto(e) - .02) + .55
        grade(M, o, eu, Z, n2, int(h / .06), 2 * e, h, "pedra", fora, 1.9, (0.5, 0.3), fu, musgo, vira=vira,
              corta=(lambda P, d: P[:, 2] > zteto(P[:, 1]) - .02) if empena else None)
    return d


def ombreiras(M, d):
    """Espessura da parede na janela e na porta, em pedra."""
    for (x0, x1, z0, z1) in (JANELA, PORTA):
        y0, y1 = L - 0.03, L + d
        alt = altura("old_stone_wall")
        rel = lambda P, U: amostra(alt, U[:, 0], U[:, 1]) * 0.03 - 0.015
        k = int((z1 - z0) / 0.06)
        for x, vira in ((x0, True), (x1, False)):
            grade(M, (x, y0, z0), (0, 1, 0), (0, 0, 1), 7, k, y1 - y0, z1 - z0, "pedra", rel, 1.7, (0.2, 0.4), (), 0.42, vira=not vira)
        grade(M, (x0, y0, z1), (1, 0, 0), (0, 1, 0), 16, 7, x1 - x0, y1 - y0, "pedra", rel, 1.7, (0, 0), (), 0.35, vira=True)
        if z0 > 0:
            peca(M, (x0 - 0.03, L + d / 2, z0 - 0.01), (x1 + 0.03, L + d / 2, z0 - 0.01), d + 0.08, 0.06, "madeira")


# ------------------------------------------------------------------ madeiramento

def estrutura(M):
    w = 0.20
    a = L - 0.035
    p = lambda x, y, h=BEIRAL, w=w, **k: peca(M, (x, y, -0.02), (x + r.uniform(-.015, .015), y, h), w, w, chanfro=0.018, bruto=0.009, torto=0.018, **k)
    # postes dos cantos e das paredes
    for x in (-a, a):
        for y in (-a, a):
            p(x, y, w=0.24)
    p(-a, -1.95, w=0.21)
    p(-a, 0.72, w=0.19)
    for x in (JANELA[1] + 0.95, PORTA[0] - 0.09, PORTA[1] + 0.10):
        if x < 0.2:
            continue
        p(x, a)
    p(a, 0.45)
    p(a, -1.3)
    p(-0.9, -a)
    p(1.2, -a)
    # frechais
    for y in (-a, a):
        peca(M, (-L, y, BEIRAL + 0.02), (L, y, BEIRAL + 0.02), 0.24, 0.22, chanfro=0.018, bruto=0.010, torto=0.02)
    for x in (-a, a):
        peca(M, (x, -L, BEIRAL + 0.01), (x, L, BEIRAL + 0.01), 0.22, 0.20, chanfro=0.018, bruto=0.010, torto=0.02)
    # travessas a meia altura
    z = JANELA[2] - 0.09
    peca(M, (-L, a, z), (PORTA[0] - 0.15, a, z), 0.13, 0.15, chanfro=0.025, bruto=0.01)
    peca(M, (-a, -L, 1.0), (-a, 0.7, 1.0), 0.13, 0.15, chanfro=0.025, bruto=0.01)
    peca(M, (a, -L, 1.0), (a, 0.4, 1.0), 0.13, 0.15, chanfro=0.025, bruto=0.01)
    peca(M, (-L, -a, 1.0), (L, -a, 1.0), 0.13, 0.15, chanfro=0.025, bruto=0.01)
    # moldura da janela
    x0, x1, z0, z1 = JANELA
    peca(M, (x0 - 0.16, a - 0.02, z1 + 0.07), (x1 + 0.18, a - 0.02, z1 + 0.09), 0.17, 0.15, chanfro=0.02, bruto=0.01)
    for x in (x0 - 0.05, x1 + 0.05):
        peca(M, (x, a, z0 - 0.02), (x, a, z1 + 0.02), 0.11, 0.13, chanfro=0.018, bruto=0.008)
    # verga e soleira da porta
    x0, x1, z0, z1 = PORTA
    peca(M, (x0 - 0.05, a, z1 + 0.09), (x1 + 0.05, a, z1 + 0.09), 0.20, 0.18, chanfro=0.025, bruto=0.012)
    peca(M, (x0 - 0.02, L + 0.10, 0.0), (x1 + 0.02, L + 0.10, 0.0), 0.34, 0.07, chanfro=0.02, bruto=0.012)
    # tirantes (atravessam a sala) e viga mestra
    for x in (-2.0, 0.42, 2.25):
        peca(M, (x, -L - 0.1, BEIRAL + 0.23), (x + r.uniform(-.04, .04), L + 0.1, BEIRAL + 0.23), 0.20, 0.23, chanfro=0.022, bruto=0.011, torto=0.035)
        for s in (-1, 1):   # pontaletes do telhado
            peca(M, (x, s * 0.9, BEIRAL + 0.3), (x, s * 0.9, zteto(0.9) - 0.1), 0.13, 0.13, chanfro=0.02, bruto=0.01)
        peca(M, (x, 0, BEIRAL + 0.3), (x, 0, CUME - 0.15), 0.15, 0.15, chanfro=0.02, bruto=0.01)
    peca(M, (-L, 0.0, BEIRAL + 0.44), (L, 0.02, BEIRAL + 0.44), 0.19, 0.21, chanfro=0.022, bruto=0.011, torto=0.03)
    # mãos francesas
    for x in (0.42, 2.25):
        peca(M, (x, L - 0.08, 1.85), (x, L - 0.62, BEIRAL + 0.16), 0.11, 0.13, chanfro=0.02, bruto=0.01, cima=(1, 0, 0))
    peca(M, (-L + 0.06, a - 0.02, 1.72), (-L + 0.75, a - 0.02, BEIRAL), 0.11, 0.12, chanfro=0.02, bruto=0.01, cima=(0, 1, 0))
    peca(M, (PORTA[0] - 0.12, a - 0.02, 1.95), (PORTA[0] - 0.62, a - 0.02, BEIRAL), 0.10, 0.12, chanfro=0.02, bruto=0.01, cima=(0, 1, 0))
    peca(M, (-a + 0.02, -1.93, 1.6), (-a + 0.02, -1.10, BEIRAL), 0.11, 0.13, chanfro=0.02, bruto=0.01, cima=(1, 0, 0))
    peca(M, (-a + 0.02, 0.70, 1.7), (-a + 0.02, 0.02, BEIRAL), 0.11, 0.13, chanfro=0.02, bruto=0.01, cima=(1, 0, 0))
    peca(M, (-a + 0.04, -1.95, 1.75), (-2.25, -1.95, BEIRAL + 0.15), 0.12, 0.13, chanfro=0.02, bruto=0.01, cima=(0, 1, 0))
    # cumeeira, terças e caibros
    peca(M, (-L - 0.4, 0, CUME - 0.10), (L + 0.4, 0, CUME - 0.10), 0.16, 0.18, bruto=0.012)
    for s in (-1, 1):
        peca(M, (-L - 0.4, s * 1.5, zteto(1.5) - 0.14), (L + 0.4, s * 1.5, zteto(1.5) - 0.14), 0.13, 0.13, bruto=0.012, gira=0.5 * s)
        for x in np.arange(-2.85, 3.0, 0.63):
            b = 3.55
            zb = BEIRAL - (CUME - BEIRAL) / L * 0.55
            x += r.uniform(-.05, .05)
            peca(M, (x, s * b, zb - 0.02), (x + r.uniform(-.03, .03), 0, CUME - 0.02), 0.09, 0.12, bruto=0.010, torto=0.02)
    # corda amarrada nas vigas
    for x, y, z, w, h in ((0.42, 1.25, BEIRAL + 0.23, .20, .23), (-2.0, 1.0, BEIRAL + 0.23, .20, .23)):
        for k in range(4):
            c = _anel(x, y + k * 0.017, z, w / 2 + 0.012, h / 2 + 0.012)
            cano(M, c, 0.0085, "corda", 7, 0.45, trança=0.18, liso=2, fecha=False)


def _anel(x, y, z, a, b, plano="xz"):
    t = np.linspace(0, 2 * np.pi, 25)
    k = 0.35
    c, s = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** k * a, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** k * b
    return np.column_stack([x + c, np.full(25, y), z + s]) if plano == "xz" else np.column_stack([np.full(25, x), y + c, z + s])


def telhado(M):
    inc = np.array([0, L, BEIRAL - CUME])
    comp = np.linalg.norm(inc) * 3.62 / L
    for s in (-1, 1):
        d = np.array([0, s * L, BEIRAL - CUME]) / np.linalg.norm(inc)
        nrm = np.array([0, s * (CUME - BEIRAL), L]) / np.linalg.norm(inc)
        q = 0.0
        while q < comp:
            w = r.uniform(0.15, 0.21)
            x = -L - 0.42
            while x < L + 0.42:
                c = min(r.uniform(1.6, 3.4), L + 0.42 - x)
                if L + 0.42 - x - c < 0.5:
                    c = L + 0.42 - x
                o = np.array([0, 0, CUME + 0.045]) + d * (q + w / 2) + nrm * r.uniform(-.006, .008)
                peca(M, o + [x + .004, 0, 0], o + [x + c - .004, 0, 0], w - 0.004, 0.026, "tabuas", cima=nrm, chanfro=0.005,
                     passo=0.16, nx=2, ny=1, torto=0.006, bruto=0.004, tinta=0.36 + r.uniform(-.08, .08))
                x += c
            q += w
        # cobertura de fora, tábuas descendo a água
        x = -L - 0.45
        while x < L + 0.45:
            w = r.uniform(0.17, 0.24)
            o = np.array([x + w / 2, 0, CUME + 0.045]) + nrm * (0.035 + r.uniform(0, .018))
            peca(M, o, o + d * (comp + r.uniform(-.05, .08)), w + 0.03, 0.03, "tabuas", cima=nrm, chanfro=0.006, passo=0.3, nx=2, ny=1,
                 tinta=0.30 + r.uniform(-.07, .05), quebra=(0, 0.1))
            x += w
    # empenas de tábuas
    for x in (-L + 0.02, L - 0.02):
        y = -L - 0.3
        while y < L + 0.3:
            w = r.uniform(0.15, 0.22)
            h = min(zteto(y), zteto(y + w)) + 0.10
            if h > BEIRAL + 0.15:
                peca(M, (x, y + w / 2, BEIRAL - 0.02), (x, y + w / 2, h), w - .004, 0.028, "tabuas", cima=(1, 0, 0), chanfro=0.005, nx=2, ny=1,
                     tinta=0.36 + r.uniform(-.07, .07))
            y += w


# ------------------------------------------------------------------ piso

def piso(M, S):
    """S recebe as tábuas soltas do esconderijo."""
    x = -L - 0.05
    larg = []
    while x < L:
        w = r.uniform(0.17, 0.25)
        larg.append([x, w])
        x += w
    # encaixa o esconderijo em emendas de tábua
    xs = np.array([a for a, _ in larg] + [x])
    i0 = np.abs(xs - FURO[0]).argmin()
    i1 = np.abs(xs - FURO[1]).argmin()
    global furo_real
    furo_real = (xs[i0], xs[i1])
    for i, (x, w) in enumerate(larg):
        cortes = [-L - 0.05]
        while cortes[-1] < L:
            cortes.append(cortes[-1] + r.uniform(1.7, 3.6))
        cortes[-1] = L + 0.05
        if len(cortes) > 2 and cortes[-1] - cortes[-2] < 0.5:
            cortes.pop(-2)
        if i0 <= i < i1:
            j = r.uniform(-0.03, 0.03)
            cortes = [-L - 0.05, FURO[2] + j, None, FURO[3] + r.uniform(-.03, .03), L + 0.05]
        a = cortes[0]
        for b in cortes[1:]:
            if b is None:
                a = None
                continue
            if a is None:
                a = b
                continue
            z = -0.016 + r.uniform(-.0035, .0035)
            peca(M, (x + w / 2, a + .0025, z), (x + w / 2 + r.uniform(-.002, .002), b - .0025, z + r.uniform(-.003, .003)), w - r.uniform(.004, .009), 0.034,
                 "assoalho", passo=0.09, chanfro=0.006, nx=5, ny=1, torto=0.003, bruto=0.0045, tinta=0.5 + r.uniform(-.13, .10))
            # pregos
            for yy in (a + 0.05, b - 0.05):
                for dx in (-0.28, 0.28):
                    pedra(M, (x + w / 2 + dx * w, yy, z + 0.0165), (0.011, 0.011, 0.005), mat="ferro", n=2, bruto=0.05)
            a = b
    # barrotes e fundo escuro
    grade(M, (-L - .6, -L - .6, -.55), (1, 0, 0), (0, 1, 0), 4, 4, 2 * L + 1.2, 2 * L + 1.2, "po", lambda P, U: P[:, 0] * 0, 1.3, tinta=.2)
    fx0, fx1 = furo_real
    grade(M, (-L - 0.1, -L - 0.1, -0.11), (1, 0, 0), (0, 1, 0), 40, 40, 2 * L + 0.2, 2 * L + 0.2, "po", lambda P, U: ruido(P, 0.4, 3, 2) * 0.01, 1.3,
          furos=((fx0 + L + .1, fx1 + L + .1, FURO[2] + L + .1, FURO[3] + L + .1),), tinta=0.25)
    for y in (FURO[2] - 0.05, FURO[3] + 0.05):
        peca(M, (fx0 - .5, y, -0.08), (fx1 + .5, y, -0.08), 0.09, 0.09, tinta=0.33)
    # cova do esconderijo
    x0, x1, y0, y1 = fx0 - 0.02, fx1 + 0.02, FURO[2] - 0.03, FURO[3] + 0.03
    z = -0.36
    b = lambda P, U: ruido(P, 0.12, 7, 3) * 0.018
    X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    grade(M, (x0, y0, z), X, Y, 24, 32, x1 - x0, y1 - y0, "po", lambda P, U: ruido(P, 0.2, 9, 3) * 0.03, 0.9, tinta=0.55)
    for o, e, c, v in (((x0, y0, z), X, x1 - x0, True), ((x0, y1, z), X, x1 - x0, False), ((x0, y0, z), Y, y1 - y0, False), ((x1, y0, z), Y, y1 - y0, True)):
        grade(M, o, e, Z, 24, 11, c, 0.34, "po", b, 0.9, tinta=0.42, vira=v)
    # tábuas soltas, atravessadas ao lado do buraco como na arte
    c = np.array([fx1 + 0.40, FURO[3] + 0.02, 0.022])
    g = np.radians(-62)
    d = np.array([np.sin(g), np.cos(g), 0.0])
    lado = np.array([d[1], -d[0], 0])
    for k, (af, cp, dz, da) in enumerate(((-0.115, 1.12, 0, 0.0), (0.115, 1.02, 0.002, 0.04))):
        dd = np.array([np.sin(g + da), np.cos(g + da), 0.012 * k])
        o = c + lado * af + [0, 0, dz]
        peca(S, o - dd * cp / 2, o + dd * cp / 2, 0.215, 0.036, "assoalho", passo=0.07, chanfro=0.007, nx=5, ny=1, torto=0.004, bruto=0.006,
             tinta=0.62, quebra=(0.03, 0.02))


# ------------------------------------------------------------------ lareira

def lareira(M):
    cy, x0 = LAREIRA_Y, -L
    meia, prof = 0.70, 0.62
    bm, arco0 = 0.40, 0.42              # meia boca e altura onde o arco começa
    topo = 1.24
    fx = x0 + prof
    # miolo escuro (argamassa)
    def bloco(a, b, tinta=0.3, mat="rocha"):
        a, b = np.array(a, float), np.array(b, float)
        peca(M, ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, a[2]), ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, b[2]), b[0] - a[0], b[1] - a[1], mat, tinta=tinta,
             cima=(0, 1, 0), chanfro=0.02, bruto=0.02, torto=0.0)
    for s in (-1, 1):
        y = sorted((cy + s * (bm + 0.05), cy + s * (meia - 0.05)))
        bloco((x0, y[0], 0), (fx - 0.06, y[1], topo))
    # fileiras de pedra dos dois lados e em cima do arco
    def fileira(y0, y1, x, z, h, eixo_x=False, prf=0.16):
        q = y0
        while q < y1 - 0.02:
            w = min(r.uniform(0.13, 0.27), y1 - q)
            if y1 - q - w < 0.09:
                w = y1 - q
            cc = (q + w / 2, x) if eixo_x else (x, q + w / 2)
            tam = (w + 0.004, prf, h + 0.004) if eixo_x else (prf, w + 0.004, h + 0.004)
            pedra(M, (cc[0] + r.uniform(-.012, .012), cc[1] + r.uniform(-.012, .012), z + h / 2), np.array(tam) * r.uniform(.96, 1.03), bruto=0.09, lascas=9,
                  sem=(((1, 1 if x < LAREIRA_Y else -1),) if eixo_x else ((0, -1),)))
            q += w
    z = 0.0
    while z < topo - 0.03:
        h = min(r.uniform(0.10, 0.17), topo - z)
        if topo - z - h < 0.07:
            h = topo - z
        zc = z + h / 2
        if zc < arco0:
            a = bm + 0.01
        else:
            k = bm + 0.15
            a = np.sqrt(max(0, k * k - (zc - arco0) ** 2))
        if zc - arco0 < bm + 0.15 and a > 0.05:
            fileira(cy - meia, cy - a, fx - 0.06, z, h)
            fileira(cy + a, cy + meia, fx - 0.06, z, h)
        else:
            fileira(cy - meia, cy + meia, fx - 0.06, z, h)
        for s in (-1, 1):
            fileira(x0 + 0.02, fx - 0.12, cy + s * (meia - 0.05), z, h, True, 0.15)
        z += h
    # arco
    n = 11
    for i in range(n):
        t = np.pi * (i + 0.5) / n
        c, s = np.cos(t), np.sin(t)
        e = np.array([[1, 0, 0], [0, -s, c], [0, c, s]])      # linhas: eixos locais
        pedra(M, (fx - 0.05, cy + (bm + 0.075) * c, arco0 + (bm + 0.075) * s), (0.20, np.pi * (bm + .075) / n * 1.0, 0.165), eixo=e, bruto=0.08, lascas=8, sem=((0, -1),))
    # fundo, abóbada e teto por dentro
    def dentro(P, U):
        return ruido(P, 0.12, 6, 3) * 0.03
    grade(M, (x0 + 0.06, cy - bm - .06, 0.06), (0, 1, 0), (0, 0, 1), 22, 22, 2 * bm + .12, 0.95, "rocha", dentro, 0.8, tinta=0.13)
    for s in (-1, 1):
        grade(M, (x0, cy + s * (bm + .0), 0.05), (1, 0, 0), (0, 0, 1), 14, 10, prof - 0.1, arco0, "rocha", dentro, 0.8, tinta=0.19, vira=s > 0 and False or s < 0)
    a = np.linspace(0, np.pi, 19)
    xs = np.linspace(x0, fx - 0.1, 9)
    V = np.array([(x, cy + bm * np.cos(t), arco0 + bm * np.sin(t)) for x in xs for t in a])
    V = V + (V - [0, cy, arco0]) * [0, 1, 1] * (ruido(V, 0.12, 6, 3) * 0.06)[:, None]
    i, j = np.meshgrid(np.arange(8), np.arange(18), indexing="ij")
    A = (i * 19 + j).ravel()
    F = np.column_stack([A, A + 1, A + 20, A + 19])
    M.junta(V, V[:, [0, 2]] / 0.8, F, "rocha", 0.14)
    M.junta(V, V[:, [0, 2]] / 0.8, F[:, ::-1], "rocha", 0.14)
    bloco((x0, cy - meia + .05, arco0 + bm + 0.03), (fx - 0.08, cy + meia - .05, topo - .02))
    # laje do fogo e soleira de pedras
    grade(M, (x0, cy - bm - .05, 0.075), (1, 0, 0), (0, 1, 0), 24, 30, prof + 0.02, 2 * bm + .1, "fuligem", lambda P, U: 0.02 + ruido(P, 0.09, 6, 3) * 0.022, 0.8, tinta=0.42)
    y = cy - meia - 0.10
    while y < cy + meia + 0.06:
        w = r.uniform(0.17, 0.30)
        p = r.uniform(0.17, 0.21)
        pedra(M, (fx + 0.09, y + w / 2, 0.035), (p + .05, w - .006, 0.15), bruto=0.07, lascas=8, tinta=0.42 + r.uniform(-.1, .1))
        w2 = w
        pedra(M, (fx + 0.30, y + w2 / 2 + r.uniform(-.03, .03), 0.025), (0.22, w2 - .006, 0.12), bruto=0.08, lascas=9, tinta=0.42 + r.uniform(-.1, .1))
        y += w
    # consolo
    peca(M, (fx - 0.10, cy - meia - 0.13, topo + 0.055), (fx - 0.10, cy + meia + 0.13, topo + 0.05), 0.40, 0.11, chanfro=0.02, bruto=0.012, torto=0.01, tinta=0.42)
    # chaminé que afina até o telhado
    z = topo + 0.10
    fim = 4.0
    while z < fim:
        h = r.uniform(0.11, 0.19)
        k = suave(topo, topo + 1.1, z)
        mw = 0.62 - 0.20 * k
        pr = 0.50 - 0.14 * k
        fileira(cy - mw, cy + mw, x0 + pr - 0.07, z, h, prf=0.17)
        for s in (-1, 1):
            fileira(x0, x0 + pr - 0.12, cy + s * (mw - 0.06), z, h, True, 0.15)
        z += h
    peca(M, (x0 + 0.18, cy, topo + .05), (x0 + 0.12, cy, fim), 0.80, 0.34, "rocha", cima=(1, 0, 0), tinta=0.25, afina=0.72, chanfro=0.02, bruto=0.02, torto=0)
    # lenha queimando e gravetos na frente
    for a, b, rr in (((-2.72, cy - .26, .13), (-2.62, cy + .27, .12), .045), ((-2.55, cy - .20, .125), (-2.72, cy + .22, .20), .038),
                     ((-2.80, cy - .05, .13), (-2.45, cy + .06, .22), .036), ((-2.50, cy + .20, .12), (-2.74, cy - .12, .24), .030)):
        lenha(M, a, b, rr, 0.16)
    for k in range(60):         # carvões acesos
        q = r.normal(0, .5, 2)
        s = r.uniform(.022, .05)
        pedra(M, (-2.62 + q[0] * .16, cy + np.clip(q[1], -1, 1) * .27, .105 + r.uniform(0, .025)), (s * 1.3, s, s * .8), mat="brasa", n=3, lascas=3, metros=.2)
    for k in range(4):
        y = cy - 0.35 + r.uniform(-.1, .2)
        t = r.uniform(-.5, .5)
        c = np.array([-1.98 + r.uniform(-.08, .1), y - 0.35, 0.03 + 0.012 * k])
        d = np.array([np.sin(t), np.cos(t), 0.02]) * r.uniform(.17, .3)
        lenha(M, c - d, c + d, r.uniform(.012, .024), 0.42)
    # atiçadores encostados
    for y, dx in ((cy + 0.86, 0.10), (cy + 0.93, 0.16)):
        cano(M, [(-2.72 + dx, y, 0.01), (-2.88 + dx * .5, y + .02, 1.12)], 0.011, "ferro", 7, 0.5, liso=1)


def lenha(M, a, b, rr, tinta=0.45):
    a, b = np.array(a, float), np.array(b, float)
    n = 7
    p = a + (b - a) * np.linspace(0, 1, n)[:, None] + np.random.default_rng(int(r.integers(1e9))).normal(0, rr * 0.13, (n, 3))
    cano(M, p, rr * (1 + r.uniform(-.15, .15, n)), "casca", 10, tinta, metros=0.5, trança=0.07, liso=2)


# ------------------------------------------------------------------ móveis e objetos

def vela(M, p, h, rr=0.022, chamas=None):
    n = 26
    x, y, z = p
    prof = [(rr * 1.7, 0), (rr * 1.75, .003), (rr * 1.15, .008), (rr, .02), (rr * .98, h * .6), (rr * 1.02, h - .004), (rr * .85, h), (rr * .55, h - .006), (0.001, h - .007)]
    torno(M, p, prof, "cera", 18, 0.10, 0.5, 0.3)
    for _ in range(int(r.integers(3, 6))):         # cera escorrida
        a = r.uniform(0, 6.28)
        c = r.uniform(.25, .8) * h
        q = np.array([x + np.cos(a) * rr * .98, y + np.sin(a) * rr * .98, 0])
        cano(M, [q + [0, 0, z + h - .003], q + [0, 0, z + h - c * .5], q + [0, 0, z + h - c]], [rr * .13, rr * .17, rr * .24], "cera", 6, 0.52, liso=2)
    cano(M, [(x, y, z + h - .008), (x + .001, y, z + h + .006), (x + .003, y, z + h + .011)], 0.0013, "fuligem", 5, 0.1, liso=1)
    if chamas is not None:
        chamas.append((x + .002, y, z + h + .010))


def mesa(M, chamas):
    x0, x1, y0, y1, h = -2.90, -2.20, -1.72, 0.12, 0.76
    q = x0
    for w in (0.235, 0.23, 0.235):
        peca(M, (q + w / 2, y0 + r.uniform(-.02, .02), h - .025), (q + w / 2, y1 + r.uniform(-.02, .02), h - .025), w - .004, 0.05, "madeira", chanfro=0.010, bruto=0.006,
             nx=5, passo=0.08, torto=0.004, tinta=0.50 + r.uniform(-.05, .05))
        q += w
    for x in (x0 + .07, x1 - .08):
        for y in (y0 + .12, y1 - .12):
            peca(M, (x, y, 0), (x, y, h - .05), 0.095, 0.095, chanfro=0.012, bruto=0.008)
        peca(M, (x, y0 + .1, h - .11), (x, y1 - .1, h - .11), 0.045, 0.11, chanfro=0.01)
    for y in (y0 + .12, y1 - .12):
        peca(M, (x0 + .05, y, h - .11), (x1 - .05, y, h - .11), 0.045, 0.11, chanfro=0.01)
        peca(M, (x0 + .05, y, .17), (x1 - .05, y, .17), 0.05, 0.07, chanfro=0.01)
    peca(M, (x0 + .37, y0 + .12, .17), (x0 + .37, y1 - .12, .17), 0.05, 0.07, chanfro=0.01)
    # banco comprido
    peca(M, (-1.80, -1.22, .43), (-1.78, -0.30, .43), 0.30, 0.045, chanfro=0.010, nx=5, tinta=0.52)
    for y in (-1.10, -.42):
        for x, d in ((-1.90, -.03), (-1.68, .03)):
            peca(M, (x + d, y, 0), (x, y, .41), 0.055, 0.055, chanfro=0.008)
        peca(M, (-1.92, y, .16), (-1.66, y, .16), 0.035, 0.05, chanfro=0.006)
    peca(M, (-1.79, -1.10, .16), (-1.79, -.42, .16), 0.035, 0.05, chanfro=0.006)
    # em cima da mesa
    t = h + .002
    vela(M, (-2.70, -1.32, t), .13, .026, chamas)
    vela(M, (-2.60, -1.24, t), .075, .028)
    vela(M, (-2.74, -0.06, t), .16, .017, chamas)
    rolo(M, (-2.48, -1.40, t + .032), .34, .032, (0.35, 1, 0))
    rolo(M, (-2.36, -1.16, t + .024), .28, .024, (-0.25, 1, 0), tinta=.46)
    pano(M, (-2.27, -.98, t + .004), .34, .30)
    mapa_aberto(M, (-2.52, -.72, t + .004), .40, .30, 0.12)
    for (x, y, g, c) in ((-2.40, -.42, .3, .20), (-2.34, -.32, -.2, .17), (-2.55, -.40, .9, .15)):
        d = np.array([np.sin(g), np.cos(g), 0]) * c / 2
        peca(M, np.array([x, y, t + .008]) - d, np.array([x, y, t + .008]) + d, .016, .011, "madeira", chanfro=.004, nx=1, ny=1, tinta=.33, esc=.3)
        cano(M, [np.array([x, y, t + .008]) + d, np.array([x, y, t + .008]) + d * 1.55], [.004, .0015], "ferro", 6, .5, liso=1)
    torno(M, (-2.68, -.30, t), [(0, 0), (.045, 0), (.052, .02), (.050, .07), (.046, .105), (.041, .104), (.044, .06), (0, .012)], "ceramica", 24, tinta=.42)
    for a in range(5):
        g = a * 1.26
        cano(M, [(-2.68 + .02 * np.cos(g), -.30 + .02 * np.sin(g), t + .02), (-2.68 + .05 * np.cos(g), -.30 + .05 * np.sin(g), t + r.uniform(.17, .23))], [.004, .0045], "madeira", 6, .5, liso=1)
    torno(M, (-2.40, -.10, t), [(0, 0), (.04, 0), (.07, .03), (.078, .045), (.072, .045), (.04, .010), (0, .008)], "madeira", 24, tinta=.4)
    prop("fish_knife", (-2.30, -.62, t + .010), (1.57, 0, .5), 1.0, tris=1500, obj="mesa")
    for x, y, s in ((-2.47, -.98, .03), (-2.62, -.98, .036), (-2.33, -.80, .022)):
        pedra(M, (x, y, t + s * .35), (s * 1.3, s, s * .8), n=4)
    # embaixo e ao lado: rolos em pé e no chão
    for i, (x, y, dx, dy) in enumerate(((-2.80, -2.02, .02, -.10), (-2.70, -2.10, .05, -.02), (-2.82, -2.14, -.03, .04), (-2.72, -1.98, .06, .06))):
        cc = np.array([x, y, .33])
        rolo(M, cc, .64, .042, (dx, dy, 1), fita=False, tinta=.42 + .03 * i)
    cano(M, _circ((-2.76, -2.06, .33), .105), .006, "corda", 6, .4, trança=.15, liso=2, fecha=False)
    rolo(M, (-2.18, -2.20, .042), .52, .040, (.30, 1, 0))
    rolo(M, (-2.05, -2.30, .037), .46, .035, (.05, 1, 0), tinta=.45)


def _circ(c, rr, n=25, k=.8):
    a = np.linspace(0, 2 * np.pi, n)
    return np.column_stack([c[0] + rr * np.cos(a) * k, c[1] + rr * np.sin(a), np.full(n, c[2])])


def pano(M, c, w, h):
    def d(P, U):
        q = P - np.asarray(c)
        fora = np.maximum(0, P[:, 0] + 2.20)           # cai pela beira da mesa
        return ruido(P, .09, 77, 2) * .006 + .006 - fora * 0
    n = 26
    u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n), indexing="ij")
    X = c[0] + u.ravel() * w * 1.25
    Y = c[1] + v.ravel() * h + .25 * u.ravel() * h
    fora = np.maximum(0, X + 2.195)
    P = np.column_stack([np.minimum(X, -2.195) + np.minimum(fora, .02), Y, c[2] + .004 - np.maximum(0, fora - .012)])
    P[:, 2] += ruido(np.column_stack([X, Y, Y * 0]), .09, 77, 2) * .005 + .003
    P[:, 0] += (fora > .012) * ruido(np.column_stack([X * 0, Y, X * 0]), .07, 5) * .012
    ok = np.minimum(.5 - np.abs(u.ravel()), .5 - np.abs(v.ravel())) + ruido(np.column_stack([X, Y, Y * 0]), .035, 8) * .05 > .0
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + n, A + n + 1, A + 1])
    F = F[ok[F].all(1)]
    us, inv = np.unique(F, return_inverse=True)
    F = inv.reshape(F.shape)
    for f in (F, F[:, ::-1]):
        M.junta(P[us], np.column_stack([X, Y])[us] / .3, f, "tecido", .5)


def mapa_aberto(M, c, w, h, giro=0.0, mat="mapa", ondula=.010):
    n = 24
    u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n), indexing="ij")
    u, v = u.ravel(), v.ravel()
    x, y = u * w, v * h
    z = .002 + ondula * 2.2 * np.maximum(0, np.abs(v) * 2 - .72) ** 1.2 * 3 + (ruido(np.column_stack([x, y, x * 0]), .13, 33, 2) * .5 + .5) * ondula * .5
    a, b = np.cos(giro), np.sin(giro)
    P = np.column_stack([c[0] + x * a - y * b, c[1] + x * b + y * a, c[2] + z])
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + n, A + n + 1, A + 1])
    U = np.column_stack([v + .5, u + .5])
    M.junta(P, U, F, mat, .5)
    M.junta(P, U, F[:, ::-1], "papel", .4)


def prateleira(M, chamas):
    """Prateleira da parede da mesa, com pinos e ferramentas penduradas."""
    x, z = -L + 0.035, 1.56
    y0, y1 = -1.50, -0.16
    peca(M, (x + .13, y0, z), (x + .13, y1, z), .25, .042, chanfro=.008, tinta=.46)
    peca(M, (x + .025, y0 + .05, z - .10), (x + .025, y1 - .05, z - .10), .10, .03, cima=(1, 0, 0), chanfro=.006, tinta=.42)
    for y in (y0 + .14, y1 - .14):
        peca(M, (x + .03, y, z - .24), (x + .03, y, z - .02), .05, .05, chanfro=.008)
        peca(M, (x + .04, y, z - .20), (x + .21, y, z - .03), .04, .05, chanfro=.008, cima=(0, 1, 0))
    t = z + .022
    vela(M, (x + .13, y0 + .12, t), .10, .027)
    vela(M, (x + .10, y0 + .26, t), .12, .024, chamas)
    vela(M, (x + .15, y0 + .37, t), .05, .029)
    torno(M, (x + .13, y1 - .42, t), [(0, 0), (.05, 0), (.075, .035), (.082, .06), (.076, .06), (.05, .02), (0, .012)], "madeira", 24, tinta=.36)
    torno(M, (x + .13, y1 - .25, t), [(0, 0), (.045, 0), (.062, .04), (.058, .085), (.043, .11), (.050, .125), (.044, .124), (.037, .11), (0, .09)], "ceramica", 24, tinta=.40)
    torno(M, (x + .14, y1 - .10, t), [(0, 0), (.035, 0), (.045, .03), (.042, .07), (.036, .09), (.031, .089), (.036, .05), (0, .02)], "barro", 24, tinta=.36)
    prop("dry_branches_medium_01", (x + .13, y0 + .62, t), (0, 0, .1), .32, partes=["dry_branches_medium_01_b"], tris=1400, obj="prat")
    # ferramentas nos pinos
    yy = np.linspace(y0 + .22, y1 - .22, 7)
    for i, y in enumerate(yy):
        cano(M, [(x + .03, y, z - .10), (x + .075, y, z - .09)], .008, "madeira", 7, .4, liso=1)
    xf = x + .06
    prop("wooden_spoon", (xf + .005, yy[0], z - .37), (np.pi / 2, np.pi, np.pi / 2), 1.0, tris=1200, obj="fer", base="chao")
    # concha
    cano(M, [(xf, yy[1], z - .10), (xf, yy[1] + .004, z - .33)], [.006, .008], "madeira", 7, .42)
    torno(M, (xf + .012, yy[1] + .004, z - .375), [(0, -.02), (.03, -.012), (.042, .010), (.045, .03), (.040, .03), (.03, .0), (0, -.008)], "madeira", 20, tinta=.38)
    # formão, sovela, faca, alicate e raspadeira
    for i, (c, w, cabo) in enumerate(((.30, .018, .10), (.27, .012, .09))):
        y = yy[2 + i]
        cano(M, [(xf, y, z - .10), (xf, y, z - .10 - cabo)], [.010, .013], "madeira", 9, .30, liso=2)
        peca(M, (xf, y, z - .10 - cabo), (xf, y, z - .10 - c), w, .004, "ferro", cima=(1, 0, 0), chanfro=.001, nx=1, ny=1, bruto=.0005, torto=.001)
    y = yy[4]
    for s in (-1, 1):
        cano(M, [(xf, y + s * .022, z - .11), (xf, y + s * .016, z - .22), (xf, y, z - .27), (xf, y - s * .013, z - .30), (xf, y - s * .002, z - .335)], [.005, .006, .008, .006, .004], "ferro", 7, .55, liso=4)
    y = yy[5]
    peca(M, (xf, y, z - .16), (xf, y, z - .34), .030, .004, "ferro", cima=(1, 0, 0), chanfro=.001, nx=2, ny=1, bruto=.0008, afina=.35, torto=.004)
    cano(M, [(xf, y, z - .09), (xf, y, z - .165)], [.012, .010], "madeira", 9, .28)
    y = yy[6]
    cano(M, [(xf, y, z - .10), (xf, y, z - .31)], .008, "madeira", 8, .4)
    peca(M, (xf, y - .055, z - .315), (xf, y + .055, z - .315), .03, .022, "ferro", chanfro=.004, bruto=.001)
    # argola de arame pendurada mais adiante
    for k in range(3):
        a = np.linspace(0, 2 * np.pi, 21)
        cano(M, np.column_stack([np.full(21, x + .02 + k * .006), .28 + .10 * np.cos(a), 1.42 + .10 * np.sin(a) + k * .004]), .004, "corda", 6, .4, liso=2, fecha=False)


def bolsa(M, c, w=.30, h=.24, d=.10, normal=(1, 0, 0), alca=None, deitada=False):
    """Bolsa de couro com aba, correia e fivela."""
    nx = np.asarray(normal, float)
    nx = nx / np.linalg.norm(nx)
    cima = np.array([0, 0, 1.0]) if not deitada else np.array([0.25, 0.97, 0])
    lado = np.cross(cima, nx)
    c = np.asarray(c, float)
    V, F = base._esfera_cubo(14)
    p = 4.2
    X = V / ((np.abs(V) ** p).sum(1) ** (1 / p))[:, None]
    X = X * (1 + ruido(X, .5, 91, 3) * .06)[:, None]
    barr = 1 + .16 * np.clip((1 - X[:, 2]) / 2, 0, 1) ** 1.5
    Q = c + (X[:, 0] * w / 2 * barr)[:, None] * lado + (X[:, 2] * h / 2)[:, None] * cima + (X[:, 1] * d / 2 * barr * (1 - .25 * np.maximum(0, X[:, 2])))[:, None] * nx
    ld = np.abs(V).argmax(1)
    U = np.column_stack([np.where(ld == 0, X[:, 1], X[:, 0]) * w, np.where(ld == 2, X[:, 1], X[:, 2]) * h]) / .35
    M.junta(Q, U, F[:, ::-1], "couro", .42 + ruido(X, .4, 3, 3) * .10)
    # aba por cima da frente
    n, m = 20, 18
    a = np.linspace(-1, 1, n)
    b = np.linspace(0, 1, m)
    P, UU = [], []
    for v in b:
        for u in a:
            k = 1.04 + .05 * v
            ang = min(v / .28, 1) * np.pi / 2
            if v < .28:
                yy, zz = -np.cos(ang) * .25 + .25 * 0 + np.sin(ang) * .92, 1 + .10 * np.sin(ang * 2) * .4 + .05
                yy = -.55 + 1.55 * (v / .28)
                zz = 1.05 + .05 * np.sin(v / .28 * np.pi) - .05 * (v / .28) ** 3
            else:
                t = (v - .28) / .72
                yy = 1.07 + .13 * t
                zz = 1.0 - t * (1.18 - .22 * u * u) 
            P.append(c + u * k * w / 2 * lado + zz * h / 2 * cima + yy * d / 2 * nx)
            UU.append((u * w / 2 / .35, v * h * 1.1 / .35))
    P = np.array(P)
    P += (ruido(P, .06, 4, 2) * .004)[:, None] * nx
    i, j = np.meshgrid(np.arange(m - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + 1, A + n + 1, A + n])
    M.junta(P, np.array(UU), F[:, ::-1], "couro", .36)
    M.junta(P - nx * .005, np.array(UU), F, "couro", .3)
    # correia e fivela
    f = c + nx * d * .62
    peca(M, f + cima * h * .30, f - cima * h * .36 + nx * .006, .026, .006, "couro", cima=nx, chanfro=.002, nx=2, ny=1, bruto=.001, torto=.002, tinta=.28)
    b0 = f - cima * h * .16 + nx * .006
    a = np.linspace(0, 2 * np.pi, 17)
    cano(M, b0 + (np.cos(a) * .02)[:, None] * lado + (np.sin(a) * .016)[:, None] * cima, .003, "ferro", 6, .8, liso=1, fecha=False)
    if alca is not None:
        P = np.asarray(alca, float)
        for q0, q1 in zip(P[:-1], P[1:]):
            pass
        cano(M, P, .011, "couro", 7, .34, liso=6)


def ervas(M):
    """Varal de corda com maços de ervas secas."""
    pts = [(-2.45, -2.5, 2.52), (-2.5, -1.9, 2.33), (-2.52, -1.2, 2.28), (-2.5, -.5, 2.30), (-2.42, .15, 2.40), (-2.05, .9, 2.56)]
    cano(M, pts, .008, "corda", 7, .42, trança=.18, liso=10)
    s = (("nettle_plant_tall_a_LOD0", 2.5, .55), ("nettle_plant_tall_b_LOD0", 2.7, .50), ("nettle_plant_medium_a_LOD0", 3.1, .50), ("nettle_plant_tall_a_LOD0", 2.1, .40))
    for k, y in enumerate((-1.92, -1.42, -.92, -.42)):
        x = np.interp(y, [p[1] for p in pts], [p[0] for p in pts])
        z = np.interp(y, [p[1] for p in pts], [p[2] for p in pts]) - .03
        cano(M, [(x, y, z + .035), (x, y, z - .05)], .004, "corda", 6, .4, liso=1)
        for q in range(4):
            nm, e, _ = s[(k + q) % 4]
            g = q * 1.7 + k
            prop("nettle_plant", (x + .02 * np.cos(g), y + .02 * np.sin(g), z), (np.pi + .20 * np.cos(g), .20 * np.sin(g), g), e * (1.05 + .1 * (k % 2)), partes=[nm], tris=1500, tinta=(.42, .30, .36, .46)[k], obj="erva", base="chao")
        for b in range(3):
            cano(M, _circ((x, y, z - .035 - .007 * b), .022), .004, "corda", 5, .42, liso=1, fecha=False)


def janela(M):
    x0, x1, z0, z1 = JANELA
    y = L + .06
    w = x1 - x0
    # caixilho quebrado
    peca(M, (x0 + w * .36, y, z0), (x0 + w * .40, y, z1), .055, .045, chanfro=.006, quebra=(0, 0), tinta=.4)
    peca(M, (x0, y - .02, z1 - .20), (x0 + w * .52, y - .02, z1 - .23), .12, .024, cima=(0, 1, 0), chanfro=.004, quebra=(0, .16), tinta=.45)
    peca(M, (x0, y - .02, z0 + .43), (x0 + w * .46, y - .02, z0 + .40), .075, .022, cima=(0, 1, 0), chanfro=.004, quebra=(0, .12), tinta=.4)
    peca(M, (x0, y - .025, z0 + .20), (x0 + w * .72, y - .025, z0 + .07), .11, .024, cima=(0, 1, 0), chanfro=.004, quebra=(0, .20), tinta=.47)
    peca(M, (x1, y - .02, z1 - .10), (x1 - w * .30, y - .02, z1 - .15), .10, .022, cima=(0, 1, 0), chanfro=.004, quebra=(0, .14), tinta=.42)
    peca(M, (x1, y - .02, z0 + .52), (x1 - w * .24, y - .02, z0 + .47), .13, .024, cima=(0, 1, 0), chanfro=.004, quebra=(0, .16), tinta=.45)
    peca(M, (x1, y - .02, z0 + .20), (x1 - w * .17, y - .02, z0 + .22), .09, .022, cima=(0, 1, 0), chanfro=.004, quebra=(0, .10), tinta=.4)


def porta(M):
    """Folha entreaberta para fora, dobradiça do lado direito."""
    x0, x1, z0, z1 = PORTA
    ang = np.radians(54)
    e = np.array([-np.cos(ang), np.sin(ang), 0])       # da dobradiça para a ponta
    n = np.array([-np.sin(ang), -np.cos(ang), 0])      # lado de dentro
    o = np.array([x1 - .01, L + .13, 0.04])
    w = x1 - x0 - .03
    q = 0
    ls = np.array([.17, .155, .18, .16, .175, .17])
    ls = ls / ls.sum() * w
    for l in ls:
        p = o + e * (q + l / 2)
        peca(M, p, p + [0, 0, z1 - .07 + r.uniform(-.035, .02)], l - .007, .036, "madeira", cima=n, chanfro=.006, nx=4, ny=1, torto=.004, bruto=.005, quebra=(.03, .06),
             tinta=.47 + r.uniform(-.08, .07), esc=.7)
        q += l
    f = n * .032
    for z in (.30, 1.72):
        peca(M, o + e * .02 + f + [0, 0, z], o + e * (w - .02) + f + [0, 0, z + .01], .15, .032, "madeira", cima=n, chanfro=.006, nx=4, ny=1, tinta=.44, esc=.7)
    a, b = o + e * .06 + f + [0, 0, .40], o + e * (w - .07) + f + [0, 0, 1.63]
    peca(M, a, b, .13, .030, "madeira", cima=n, chanfro=.006, nx=4, ny=1, tinta=.48, esc=.7)
    a, b = o + e * .06 + f * 1.7 + [0, 0, 1.63], o + e * (w - .07) + f * 1.7 + [0, 0, .40]
    peca(M, a, b, .13, .026, "madeira", cima=n, chanfro=.006, nx=4, ny=1, tinta=.42, esc=.7)
    for z in (.30, 1.72):       # dobradiças e pregos
        peca(M, o + f * 1.55 + [0, 0, z], o + e * .34 + f * 1.55 + [0, 0, z], .045, .008, "ferro", cima=n, chanfro=.002, nx=1, ny=1, bruto=.001, torto=.001, afina=.5)
        cano(M, [o + [.0, .0, z - .05], o + [0, 0, z + .06]], .016, "ferro", 8, .5, liso=1)
        for t in np.linspace(.12, .92, 6):
            for d in (-.035, .035):
                pedra(M, o + e * w * t + f * 1.55 + [0, 0, z + d], (.016, .016, .016), mat="ferro", n=2, bruto=.05)
    # tranca
    p = o + e * (w - .05) + f * 1.6 + [0, 0, 1.02]
    peca(M, p, p - e * .20, .05, .008, "ferro", cima=n, chanfro=.002, nx=1, ny=1, bruto=.001)
    cano(M, [p - e * .17 + n * .018, p + e * .10 + n * .018], .010, "ferro", 8, .6, liso=1)
    cano(M, [p - e * .06 + n * .018, p - e * .06 + n * .05, p - e * .06 + n * .055 - np.array([0, 0, .05])], .007, "ferro", 7, .6, liso=3)


def estante(M):
    """Estante aberta na parede direita, ao lado da porta."""
    x0, x1 = L - .46, L - .06
    y0, y1 = .92, 2.62
    alt = 2.12
    for y in (y0, y1):
        for x in (x0 + .03, x1 - .03):
            peca(M, (x, y, 0), (x, y, alt), .065, .065, chanfro=.008, bruto=.006)
    q = y0
    while q < y1 - .02:
        w = min(r.uniform(.17, .24), y1 - q)
        peca(M, (x1, q + w / 2, .05), (x1, q + w / 2, alt - .04), w - .004, .02, "tabuas", cima=(1, 0, 0), chanfro=.004, nx=2, ny=1, tinta=.34)
        q += w
    zs = (.16, .74, 1.27, 1.78)
    for z in zs + (alt,):
        peca(M, (x0 + .10, y0 - .05, z), (x0 + .10, y1 + .05, z), .20, .032, chanfro=.006, nx=4, tinta=.45)
        peca(M, (x0 + .31, y0 - .05, z), (x0 + .31, y1 + .05, z), .21, .032, chanfro=.006, nx=4, tinta=.42)
    xc = x0 + .21
    p1 = lambda s, al: [(0, 0), (.55 * s, 0), (.62 * s, .04 * al), (.98 * s, .38 * al), (s, .55 * al), (.80 * s, .80 * al), (.55 * s, .90 * al), (.66 * s, al), (.60 * s, al), (.48 * s, .90 * al), (.7 * s, .78 * al), (.85 * s, .5 * al), (0, .2 * al)]
    p2 = lambda s, al: [(0, 0), (.7 * s, 0), (s, .25 * al), (.95 * s, .5 * al), (.5 * s, .72 * al), (.33 * s, .82 * al), (.35 * s, .93 * al), (.46 * s, al), (.38 * s, al), (.26 * s, .9 * al), (.25 * s, .7 * al)]
    p3 = lambda s, al: [(0, 0), (.85 * s, 0), (s, .10 * al), (s, .80 * al), (.93 * s, .9 * al), (.95 * s, al), (.86 * s, al), (.84 * s, .86 * al), (.9 * s, .7 * al), (.88 * s, .2 * al), (0, .12 * al)]
    T = zs
    itens = [
        (0, 1.05, p1(.12, .24), "barro", .34), (0, 1.33, p2(.10, .30), "ceramica", .36),
        (1, 1.08, p1(.15, .27), "barro", .30), (1, 1.36, p3(.055, .12), "ceramica", .42), (1, 1.49, p3(.045, .09), "ceramica", .50), (1, 1.80, p1(.12, .19), "ceramica", .34), (1, 2.15, p1(.14, .25), "barro", .36), (1, 2.44, p3(.06, .14), "barro", .3),
        (2, 1.10, p1(.135, .29), "barro", .32), (2, 1.40, p3(.05, .15), "ceramica", .36), (2, 1.53, p3(.05, .13), "barro", .42), (2, 1.86, p2(.11, .33), "barro", .30), (2, 2.30, p1(.13, .24), "ceramica", .34),
        (3, 1.12, p1(.15, .20), "barro", .36), (3, 1.50, p2(.085, .25), "ceramica", .32), (3, 1.95, p1(.12, .18), "barro", .3), (3, 2.35, p3(.07, .15), "ceramica", .4)]
    for n, y, p, mat, t in itens:
        torno(M, (xc + r.uniform(-.05, .03), y, T[n] + .017), p, mat, 32, .03, t)
    # tampas de pano nos potes pequenos
    for n, y, rr, al in ((1, 1.36, .055, .12), (2, 1.40, .05, .15)):
        torno(M, (xc, y, T[n] + .017 + al), [(0, .012), (rr * .9, .010), (rr * 1.08, -.004), (rr * 1.12, -.03)], "tecido", 24, .10, .45)
    prop("wooden_crate_01", (xc - .02, 2.02, T[0] + .017), (0, 0, np.pi / 2), .62, partes=["wooden_crate_01"], tris=2600, tinta=.40, obj="est")
    for k in range(6):
        rolo(M, (xc - .02 + r.uniform(-.06, .06), 1.86 + k * .062, T[0] + .20), .22, .021, (r.uniform(-.2, .2), .25, 1), fita=False, tinta=.42 + r.uniform(-.06, .05))
    # chão ao lado: potão e jarro
    torno(M, (2.30, .42, 0), [(0, 0), (.17, 0), (.20, .03), (.31, .26), (.325, .36), (.27, .50), (.215, .55), (.255, .60), (.245, .612), (.20, .56), (.24, .50), (.29, .36), (0, .06)], "barro", 40, .015, .36, .6)
    for s in (-1, 1):
        a = np.array([2.30, .42, 0]) + np.array([-.5 * s, .866 * s, 0]) * .275
        u = np.array([-.5 * s, .866 * s, 0])
        cano(M, [a + [0, 0, .49], a + u * .07 + [0, 0, .47], a + u * .075 + [0, 0, .40], a + u * .04 + [0, 0, .34]], .016, "barro", 9, .36, liso=4)
    torno(M, (2.36, 2.82, 0), p2(.13, .36), "barro", 32, .03, .30)
    torno(M, (2.02, .92, 0), p3(.075, .10), "ceramica", 24, .03, .38)
    # ervas penduradas no canto da estante
    for q in range(4):
        prop("nettle_plant", (x0 - .02 + .012 * np.cos(q * 1.8), y0 - .03 + .012 * np.sin(q * 1.8), 1.95), (np.pi + .12 * np.cos(q * 1.8), .12 * np.sin(q * 1.8), q * 1.8), 1.8, partes=["nettle_plant_tall_b_LOD0"], tris=1200, tinta=.30, obj="erva")


def canto_bau(M):
    c, g = np.array([-1.02, 2.40, 0]), np.radians(-14)
    G = lambda x, y: c[:2] + [x * np.cos(g) - y * np.sin(g), x * np.sin(g) + y * np.cos(g)]
    # corpo e tampa aberta, vindos do baú escaneado
    prop("treasure_chest", c, (0, 0, g), 1.0, partes=["treasure_chest_bottom", "treasure_chest_handle_left", "treasure_chest_handle_right"], tris=9000, base=None, obj="bau")
    o = prop("treasure_chest", (0, 0, 0), (0, 0, 0), 1.0, partes=["treasure_chest_lid"], tris=6000, base=None, obj="bau")
    n = len(o.data.vertices)
    v = np.zeros(n * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    piv = np.array([0, .26, .42])
    a = np.radians(-98)
    q = v - piv
    v = piv + np.column_stack([q[:, 0], q[:, 1] * np.cos(a) - q[:, 2] * np.sin(a), q[:, 1] * np.sin(a) + q[:, 2] * np.cos(a)])
    v = np.column_stack([v[:, 0] * np.cos(g) - v[:, 1] * np.sin(g), v[:, 0] * np.sin(g) + v[:, 1] * np.cos(g), v[:, 2]]) + c
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    # fundo escuro e pergaminhos
    for x, y, s in ((-.22, 0, .5), (.18, .02, .55)):
        p = G(x, y)
        pedra(M, (*p, .23), (.42, .36, .16), mat="tecido", n=8, bruto=.2, tinta=.30, metros=.3)
    for x, y, d, cc in ((-.30, -.02, (-.35, -.45, .55), .42), (-.17, -.06, (-.15, -.5, .5), .40), (.10, .02, (.9, .1, .18), .40), (.22, -.07, (.8, -.3, .10), .34)):
        p = G(x, y)
        rolo(M, (*p, .40), cc, .032, d, tinta=.50, fita=False)
    # cesto com lenha
    prop("wicker_basket_01", (-2.24, 2.42, 0), (0, 0, .4), (1.05, 1.15, 2.7), tris=9000, tinta=.42, obj="cesto")
    for k in range(9):
        t = k * .7
        x, y = -2.24 + .09 * np.cos(t), 2.42 + .075 * np.sin(t)
        lenha(M, (x, y, .05), (x + .11 * np.cos(t), y + .09 * np.sin(t), r.uniform(.36, .52)), r.uniform(.013, .022), .42)


def frente(M):
    """Parede da frente e lado direito: cama, barril, balde (ficam atrás do jogador no começo)."""
    x0, x1, y0, y1 = 2.02, 2.90, -2.80, -.86
    for x in (x0, x1 - .04):
        peca(M, (x, y0, .30), (x, y1, .30), .06, .15, chanfro=.01)
        for y, h in ((y0, .92), (y1, .62)):
            peca(M, (x, y, 0), (x, y, h), .085, .085, chanfro=.012)
    for y, h in ((y0, .84), (y1, .54)):
        for z in np.arange(.30, h, .17):
            peca(M, (x0, y, z), (x1 - .04, y, z), .14, .03, cima=(0, 1, 0), chanfro=.006)
    # colchão de palha e manta
    def colchao(P, U):
        a = np.minimum.reduce([P[:, 0] - x0, x1 - .04 - P[:, 0], P[:, 1] - y0, y1 - P[:, 1]])
        return -.13 * (1 - suave(-.01, .11, a)) + ruido(P, .22, 4, 3) * .025
    grade(M, (x0 + .02, y0 + .03, .52), (1, 0, 0), (0, 1, 0), 34, 70, x1 - x0 - .08, y1 - y0 - .06, "tecido", colchao, .35, tinta=.55)

    def manta(P, U):
        a = np.minimum(P[:, 0] - (x0 - .05), 9)
        return .045 + ruido(P, .16, 14, 3) * .035 + ruido(P * [1, .25, 1], .07, 15, 2) * .012 - .22 * (1 - suave(0, .13, a))
    grade(M, (x0 - .05, y0 + .75, .52), (1, 0, 0), (0, 1, 0), 40, 50, x1 - x0 - .02, 1.22, "manta", manta, .5, tinta=.26)
    pedra(M, (2.45, y0 + .30, .60), (.62, .36, .16), mat="tecido", n=12, bruto=.10, tinta=.46, metros=.3)
    prop("wine_barrel_01", (-.35, -2.52, 0), (0, 0, .8), .92, tris=7000, tinta=.42, obj="fr")
    prop("wooden_bucket_01", (.42, -2.60, 0), (0, 0, .4), 1.0, tris=3500, tinta=.42, obj="fr")
    prop("wooden_broom", (1.42, -2.86, .02), (-.13, 0, .1), 1.0, tris=4500, tinta=.42, obj="fr", base="chao")
    prop("wooden_axe", (-1.62, -2.86, .0), (.16, 0, 1.35), 1.0, tris=2200, tinta=.45, obj="fr")
    for k in range(13):       # pilha de lenha
        fi = k // 5
        x = -2.55 + (k % 5) * .17 + .08 * (fi % 2)
        lenha(M, (x, -2.86, .08 + fi * .14), (x + r.uniform(-.03, .03), -2.36, .08 + fi * .14), r.uniform(.062, .078), .42)
    prop("wooden_lantern_01", (-.35, -2.52, .80), (0, 0, .5), .85, tris=4500, tinta=.45, obj="fr")
    # peles no chão ao lado da cama? a casa é pobre: só uma esteira
    n = 40
    grade(M, (1.05, -2.25, .010), (1, 0, 0), (0, 1, 0), 22, 34, .78, 1.25, "manta", lambda P, U: ruido(P, .18, 21, 2) * .006 + .004, .40, tinta=.55,
          corta=lambda P, d: (np.minimum.reduce([P[:, 0] - 1.05, 1.83 - P[:, 0], P[:, 1] + 2.25, -1.0 - P[:, 1]]) + ruido(P, .05, 3) * .03) < 0)


def esconderijo(M):
    x0, x1 = furo_real
    y0, y1 = FURO[2], FURO[3]
    z = -.34
    m = (x0 + x1) / 2
    rolo(M, (m - .10, y1 - .22, z + .17), .40, .045, (.93, .40, .05), tinta=.55)
    rolo(M, (m - .02, y1 - .12, z + .10), .42, .038, (1, .15, .02), tinta=.48)
    # pacote embrulhado em pano e corda
    a = .35
    e = np.array([[np.cos(a), np.sin(a), 0], [-np.sin(a), np.cos(a), 0], [0, 0, 1.0]])
    c = np.array([m + .17, y0 + .55, z + .12])
    pedra(M, c, (.30, .22, .15), eixo=e, mat="tecido", n=12, bruto=.07, redondo=.10, tinta=.56, metros=.25)
    t = np.linspace(0, 2 * np.pi, 29)
    q = lambda u, v: np.sign(u) * np.abs(u) ** .45 * v
    for eixo, w in ((0, .112), (1, .152)):
        P = np.zeros((29, 3))
        P[:, 1 - eixo] = q(np.cos(t), w + .002)
        P[:, 2] = q(np.sin(t), .078)
        cano(M, c + P @ e, .0055, "corda", 6, .50, trança=.18, liso=2, fecha=False)
    # diário, papéis e livro
    livro(M, (m - .15, y0 + .24, z + .07), .24, .18, .05, .5)
    for k in range(5):
        mapa_aberto(M, (m - .13 + r.uniform(-.03, .03), y0 + .25 + r.uniform(-.03, .03), z + .125 + k * .004), .25, .19, .7 + r.uniform(-.25, .25), mat="papel", ondula=.012)
    livro(M, (m + .10, y0 + .22, z + .05), .15, .11, .035, -.4, tinta=.30)
    for k in range(3):
        pedra(M, (m + .12 + .05 * k, y0 + .33 + .02 * k, z + .05), (.05, .035, .03), mat="madeira", n=4, tinta=.35)
    # faca e lascas no piso
    prop("ornate_medieval_dagger", (x1 + .19, y0 + .26, .012), (np.pi / 2, 0, .95), 1.0, partes=["ornate_medieval_dagger"], tris=2500, tinta=.45, obj="esc")
    for k in range(16):
        x, y = x0 - .12 + r.normal(0, .12), y1 + .10 + r.normal(0, .12)
        g = r.uniform(0, 3.1)
        d = np.array([np.cos(g), np.sin(g), r.uniform(0, .2)]) * r.uniform(.012, .035)
        peca(M, np.array([x, y, .006]) - d, np.array([x, y, .008]) + d, .010, .0025, "madeira", chanfro=.0008, nx=1, ny=1, bruto=.0008, torto=.002, tinta=.85, esc=.3)
    # pertences no chão, como na Cena 4
    bolsa(M, (-.92, -1.62, .062), .36, .28, .115, normal=(0, 0, 1), deitada=True,
          alca=[(-1.06, -1.52, .05), (-1.24, -1.66, .02), (-1.20, -1.96, .014), (-.92, -2.02, .014), (-.70, -1.86, .02), (-.75, -1.62, .05)])
    torno(M, (-.56, -1.88, 0), [(0, 0), (.05, 0), (.062, .03), (.058, .075), (.03, .11), (.020, .14), (.026, .155), (.020, .154), (.013, .13)], "barro", 24, .04, .34)
    cano(M, [(-.56, -1.88, .148), (-.56, -1.88, .172)], [.014, .016], "madeira", 8, .6, liso=1)
    for q in range(5):
        prop("nettle_plant", (-.28 + .02 * q, -1.86 - .015 * q, .03), (np.pi / 2 + r.uniform(-.1, .1), 0, 1.2 + r.uniform(-.25, .25)), 1.5, partes=["nettle_plant_tall_a_LOD0"], tris=1000, tinta=.36, obj="erva", base="chao")


def livro(M, c, w, h, e, giro, tinta=.42):
    a, b = np.cos(giro), np.sin(giro)
    ex, ey, ez = np.array([a, b, 0]), np.array([-b, a, 0]), np.array([0, 0, 1.0])
    c = np.asarray(c, float)
    for s in (-1, 1):
        o = c + ez * s * (e / 2)
        peca(M, o - ex * w / 2, o + ex * w / 2, h, .007, "couro", cima=ez, chanfro=.002, nx=3, ny=1, bruto=.0015, torto=.002, tinta=tinta)
    peca(M, c - ey * (h / 2) - ex * w / 2, c - ey * (h / 2) + ex * w / 2, e + .006, .008, "couro", cima=ey, chanfro=.003, nx=2, ny=1, bruto=.001, torto=.001, tinta=tinta)
    peca(M, c - ex * (w / 2 - .008), c + ex * (w / 2 - .008), h - .016, e - .004, "papel", cima=ez, chanfro=.001, nx=2, ny=2, bruto=.001, torto=0, tinta=.42)


def sujeira(M):
    """Folhas secas e pó perto da porta e pelos cantos."""
    for k in range(120):
        if k < 70:
            x, y = 1.1 + r.normal(0, .55), 2.75 - abs(r.normal(0, .8))
        else:
            x, y = r.uniform(-2.8, 2.8), r.uniform(-2.8, 2.8)
        if not (-2.85 < x < 2.85 and -2.85 < y < 2.95) or (FURO[0] - .1 < x < FURO[1] + .1 and FURO[2] - .1 < y < FURO[3] + .1) or (x < -2.2 and .9 < y < 2.6):
            continue
        folha(M, (x, y, .008), r.uniform(.022, .045))


def folha(M, c, s):
    n = 5
    u = np.linspace(-1, 1, n)
    g, q = r.uniform(0, 6.28), r.uniform(.2, .8)
    larg = np.array([.02, .52, .62, .40, .02])
    P = []
    for i in range(n):
        for l in (-1, 0, 1):
            P.append((u[i], l * larg[i], q * (.35 * abs(l) + .25 * u[i] ** 2)))
    P = np.array(P) * s
    P[:, 2] += .002
    P = P @ np.array([[np.cos(g), np.sin(g), 0], [-np.sin(g), np.cos(g), 0], [0, 0, 1]]) + np.asarray(c)
    F = []
    for i in range(n - 1):
        for l in range(2):
            a = i * 3 + l
            F.append((a, a + 3, a + 4, a + 1))
    F = np.array(F)
    U = np.column_stack([np.repeat(u, 3), np.tile([-1, 0, 1], n)]) * .012 + r.uniform(0, 1, 2)
    t = r.uniform(.35, .7)
    M.junta(P, U, F, "folha", t)
    M.junta(P, U, F[:, ::-1], "folha", t * .8)


# ------------------------------------------------------------------ lado de fora

def terreno(x, y):
    d = np.maximum(np.maximum(np.abs(x) - 3.4, np.abs(y) - 3.4), 0)
    P = np.column_stack([x, y, x * 0])
    return -.10 + suave(.3, 3, d) * ruido(P, 3.2, 70, 3) * .16 + suave(5, 18, d) * (1.1 + ruido(P, 7, 71, 2) * 1.3)


def quintal(M):
    n = 150
    s = np.linspace(-1, 1, n + 1)
    g = np.sign(s) * (np.abs(s) ** 1.7) * 26
    x, y = np.meshgrid(g, g + 5, indexing="ij")
    x, y = x.ravel(), y.ravel()
    P = np.column_stack([x, y, terreno(x, y)])
    trilha = np.exp(-((x - 1.1 - .5 * np.sin(y * .5)) / .55) ** 2) * suave(2.6, 3.4, y)
    P[:, 2] -= trilha * .035
    P[:, 2] += ruido(P, .35, 72, 2) * .02 * suave(3.4, 4.5, np.maximum(np.abs(x), np.abs(y)))
    i, j = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
    A = (i * (n + 1) + j).ravel()
    F = np.column_stack([A, A + n + 1, A + n + 2, A + 1])
    c = P[F].mean(1)
    F = F[~((np.abs(c[:, 0]) < 3.2) & (np.abs(c[:, 1]) < 3.2))]
    us, inv = np.unique(F, return_inverse=True)
    M.junta(P[us], P[us][:, :2] / 2.4, inv.reshape(F.shape), "terra", (.46 + .16 * trilha + ruido(P, 1.4, 73, 2) * .10)[us])
    for k, (x, y, w) in enumerate(((1.25, 3.68, .62), (1.10, 4.35, .50), (1.42, 4.95, .55), (1.02, 5.6, .46), (1.45, 6.3, .5))):
        pedra(M, (x, y, terreno(np.array([x]), np.array([y]))[0] + .01), (w, w * .72, .13), n=9, bruto=.10, lascas=7, tinta=.42)
    # pedras com musgo, tronco, toco, samambaias e capim
    z = lambda x, y: float(terreno(np.array([x]), np.array([y]))[0])
    for i, (nm, x, y, g, e) in enumerate((("rock_moss_set_02_rock08", 3.3, 5.2, .5, .9), ("rock_moss_set_02_rock12", -1.7, 6.6, 1.2, .8), ("rock_moss_set_02_rock11", 4.9, 8.4, 2.4, 1.0),
                                          ("rock_moss_set_02_rock09", -4.4, 5.4, .2, .9), ("rock_moss_set_02_rock10", -.6, 9.8, 3.0, 1.0), ("rock_moss_set_02_rock13", 2.6, 10.4, .8, .9))):
        prop("rock_moss_set_02", (x, y, z(x, y) - .12), (0, 0, g), e, partes=[nm], tris=2600, tinta=.42, obj="fora")
    prop("dead_tree_trunk", (-2.2, 5.0, z(-2.2, 5.0) - .03), (0, 0, .35), 1.15, tris=5000, tinta=.42, obj="fora")
    prop("tree_stump_01", (3.0, 7.0, z(3.0, 7.0) - .05), (0, 0, .5), .75, tris=5000, tinta=.42, obj="fora")
    fs = ("fern_02_a", "fern_02_b", "fern_02_c", "fern_02_d")
    for k in range(34):
        x, y = r.uniform(-7, 7), r.uniform(3.9, 12)
        if abs(x - 1.2) < 1.0 and y < 8:
            continue
        prop("fern_02", (x, y, z(x, y) - .03), (0, 0, r.uniform(0, 6)), r.uniform(.7, 1.2), partes=[fs[k % 4]], tinta=r.uniform(.32, .46), obj="fora")
    gs = ["grass_medium_01_tall_a_LOD0", "grass_medium_01_tall_b_LOD0", "grass_medium_01_tall_c_LOD0", "grass_medium_01_mid_b_LOD0", "grass_medium_01_small_a_LOD0"]
    for k in range(760):
        x, y = 1.2 + r.normal(0, 3.2), 3.55 + abs(r.normal(0, 3.0))
        if abs(x - 1.2 - .5 * np.sin(y * .5)) < .42 and r.random() < .92:
            continue
        prop("grass_medium_01", (x, y, z(x, y) - .02), (r.uniform(-.1, .1), r.uniform(-.1, .1), r.uniform(0, 6)), r.uniform(1.3, 2.6), partes=[gs[k % 5]], tris=300, tinta=r.uniform(.34, .5), obj="fora")


def pinheiros():
    """Posições dos pinheiros (cartões com imagem); o Godot e a prévia usam a mesma lista."""
    q = np.random.default_rng(8)
    L_ = []
    while len(L_) < 95:
        x, y = q.uniform(-20, 20), q.uniform(-6, 26)
        if y < 7.5 and abs(x) < 7.5:
            continue
        if abs(x - 1.5) < 1.3 and y < 13:
            continue
        if any((a[0] - x) ** 2 + (a[1] - y) ** 2 < 2.2 for a in L_):
            continue
        L_.append((x, y, float(terreno(np.array([x]), np.array([y]))[0]) - .15, q.uniform(7.5, 13), q.uniform(0, 3.14), int(q.integers(2))))
    return L_


def monta():
    chamas = []
    A, B, C, S, P, Q = (Malha() for _ in range(6))
    d = paredes(A)
    ombreiras(A, d)
    estrutura(A)
    for v in A.v:              # nada do madeiramento fura o telhado por fora
        v[:, 2] = np.minimum(v[:, 2], zteto(v[:, 1]) + .01)
    telhado(B)
    piso(C, S)
    lareira(A)
    janela(A)
    mesa(P, chamas)
    prateleira(P, chamas)
    bolsa(P, (-L + .22, -1.95, 1.52), .30, .25, .10, alca=[(-L + .20, -2.08, 1.62), (-L + .19, -2.07, 1.80), (-L + .12, -1.96, 2.06), (-L + .19, -1.85, 1.80), (-L + .20, -1.82, 1.62)])
    cano(P, [(-L + .06, -1.96, 2.05), (-L + .16, -1.96, 2.075)], .011, "ferro", 7, .5, liso=1)
    ervas(P)
    porta(P)
    estante(P)
    canto_bau(P)
    frente(P)
    esconderijo(P)
    sujeira(P)
    # velas do consolo e a corda pendurada na viga perto da porta
    vela(P, (-2.50, 1.22, 1.348), .11, .024, chamas)
    vela(P, (-2.44, 1.32, 1.348), .07, .026)
    vela(P, (-2.48, 2.24, 1.348), .09, .024, chamas)
    vela(P, (-.35, -2.52, .845), .07, .020, chamas)      # dentro da lanterna, em cima do barril
    cano(P, [(.42, 2.25, 2.62), (.44, 2.26, 2.36), (.47, 2.22, 2.22), (.52, 2.18, 2.20), (.55, 2.16, 2.34), (.53, 2.17, 2.62)], .007, "corda", 7, .42, trança=.18, liso=8)
    quintal(Q)
    obs = [A.objeto("casa_paredes"), B.objeto("casa_telhado"), C.objeto("casa_piso"), S.objeto("tabuas_soltas"), P.objeto("casa_objetos"), Q.objeto("fora_chao")]
    return obs, chamas
