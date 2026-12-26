"""Exterior da casa do Lio: paredes de pedra empilhada com reboco velho, empenas de tábua, telhado de lascas de madeira
arqueado, varanda, chaminé de pedra, galpão da lenha e os apetrechos de caça. Veste a casa por fora; o interior não muda.
"""
import numpy as np

from base import amostra, altura, cano, eixos, grade, peca, pedra, prop, ruido, suave
from casa import BEIRAL, CUME, JANELA, L, LAREIRA_Y, PORTA, lenha

r = np.random.default_rng(42)
FACE = 3.38                    # meio das pedras de fora
CX, MX, YF = 1.25, 1.42, 5.0   # varanda: centro, meia largura do telhado, frente
LAMPIAO = (2.18, 4.72, 1.72)
E3 = lambda d, n: np.array([[*d, 0], [*n, 0], [0, 0, 1.0]])


def empilha(M, p0, p1, alto, vaos=(), z0=-.30, esp=.24, tam=(.22, .46), escuro=0.0):
    """Parede de pedras de verdade, em fiadas irregulares. vaos: (s0, s1, z0, z1) ao longo da parede."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / c
    n = np.array([-d[1], d[0]])
    z = z0
    while z < alto - .04:
        # pedras maiores embaixo
        h = min(r.uniform(.17, .27) if z < .5 else r.uniform(.12, .21), alto - z)
        if alto - z - h < .07:
            h = alto - z
        s = -r.uniform(0, .12)
        while s < c:
            w = r.uniform(*tam) * (1.15 if z < .4 else 1)
            e = min(s + w, c + .06)
            for a, b, e0, e1 in vaos:
                if z + h > e0 + .03 and z < e1 - .03:
                    if s < a < e:
                        e = a if a - s > .07 else s
                    elif a <= s + 1e-6 < b:
                        s = e = b
            if e - s > .06:
                w = e - s
                m = p0 + d * (s + w / 2) + n * r.uniform(-.030, .035)
                gira = r.normal(0, .035)
                dd = d * np.cos(gira) + n * np.sin(gira)
                pedra(M, (*m, z + h / 2 + r.uniform(-.01, .01)), (w * 1.03, esp, h * 1.05), eixo=E3(dd, [-dd[1], dd[0]]), mat="entulho", bruto=.085, lascas=9, n=5,
                      tinta=.44 - escuro + r.uniform(-.13, .13) - .08 * (z < .1), metros=r.uniform(.7, 1.2))
                s = e
            elif e <= s:
                s += .02
            else:
                s = e
        z += h


def reboco(M, p0, p1, z0, z1, vaos, semente, fora):
    """Restos de argamassa por cima das pedras; a borda mergulha na parede em vez de acabar num corte."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / c
    n = np.array([-d[1], d[0]])
    p0 = p0 + n * .115 * (1 if fora else -1)
    vaos = [(a, b, e0 - z0, e1 - z0) for a, b, e0, e1 in vaos]
    alt = altura("rough_plaster_broken")

    def f(P):
        a = ruido(P, .95, semente, 3) + .40 * ruido(P, .20, semente + 3, 2)
        return a + .55 * suave(.6, 1.7, P[:, 2]) - .30

    def desl(P, U):
        k = suave(-.10, .16, f(P))
        return -.13 + .165 * k + amostra(alt, U[:, 0], U[:, 1]) * .020 * k + ruido(P, .3, semente + 7, 2) * .012

    grade(M, (*p0, z0), (*d, 0), (0, 0, 1), int(c / .045), int((z1 - z0) / .045), c, z1 - z0, "caiado", desl, 1.5, (.2, .1), vaos,
          lambda P, U: .44 + ruido(P, .7, semente + 9, 3) * .12 - .12 * (1 - suave(.2, 1.0, P[:, 2])) - .10 * suave(1.9, 2.4, P[:, 2]), lambda P, q: q < -.075, vira=fora)


def lascas_madeira(M, o, dx, desce, nrm, comp_x, comp_y, arco, passo=.27, tinta=.36, limite=None):
    """Telhado de lascas: fiadas de baixo para cima, cada uma cobrindo a outra. arco(s, t) -> altura extra."""
    o, dx, desce, nrm = (np.asarray(v, float) for v in (o, dx, desce, nrm))
    q = comp_y
    while q > -.02:
        s = -r.uniform(0, .1)
        while s < comp_x:
            w = r.uniform(.11, .25)
            c = passo * r.uniform(1.65, 2.05)
            m = s + w / 2
            if r.random() > .035 and (limite is None or limite(m, q)):
                p = lambda t, sobe: o + dx * m + desce * t + nrm * (arco(m, t) + sobe) + dx * 0
                a, b = p(max(q - c, 0), .004), p(q + r.uniform(-.05, .07), .040 + r.uniform(0, .022))
                peca(M, a, b + dx * r.normal(0, .012), w * .97, .020, "telha", cima=nrm + dx * r.normal(0, .035), chanfro=.004, passo=.26, nx=2, ny=1, torto=.008, bruto=.005,
                     tinta=tinta + r.uniform(-.12, .13), quebra=(0, .07 if r.random() < .5 else .02))
            s += w
        q -= passo * r.uniform(.92, 1.06)


def viga(M, a, b, w, h, **k):
    peca(M, a, b, w, h, k.pop("mat", "viga"), **{**dict(chanfro=.022, bruto=.013, torto=.022, tinta=.36 + r.uniform(-.05, .05)), **k})


def paredes(M):
    v = lambda V, x0, folga=.09: (V[0] - x0 - folga, V[1] - x0 + folga, (V[2] - folga) if V[2] > 0 else -1, V[3] + folga)
    a = L + .30
    empilha(M, (-a, FACE), (a, FACE), 2.36, (v(JANELA, -a), v(PORTA, -a)))
    empilha(M, (a, FACE), (a, -FACE), 2.46)
    empilha(M, (-a, -FACE), (-a, FACE), 2.46)
    reboco(M, (-a, FACE), (a, FACE), .2, 2.36, (v(JANELA, -a, .15), v(PORTA, -a, .15)), 31, True)
    reboco(M, (a, FACE), (a, -FACE), .2, 2.40, (), 52, True)
    reboco(M, (-a, -FACE), (-a, FACE), .2, 2.40, (), 73, True)
    # cunhais: pedras grandes nas quinas, alternadas
    for sx in (-1, 1):
        z, k = -.3, 0
        while z < 2.30:
            h = r.uniform(.22, .32)
            t = (.50, .33) if k % 2 else (.33, .50)
            pedra(M, (sx * (a + .02), FACE, z + h / 2), (*t, h * 1.03), mat="entulho", bruto=.07, lascas=10, n=6, tinta=.48 + r.uniform(-.09, .09))
            z += h
            k += 1
    # frechal, vergas, peitoril e ombreiras de madeira
    f = FACE + .13
    viga(M, (-a - .12, f - .06, 2.40), (a + .12, f - .06, 2.42), .20, .17)
    x0, x1, z0, z1 = JANELA
    viga(M, (x0 - .30, f, z1 + .10), (x1 + .28, f, z1 + .12), .20, .19, quebra=(.03, .05))
    viga(M, (x0 - .20, f + .02, z0 - .07), (x1 + .20, f + .02, z0 - .07), .22, .10)
    for x in (x0 - .055, x1 + .055):
        viga(M, (x, f - .02, z0 - .02), (x, f - .02, z1 + .02), .12, .16)
    x0, x1, z0, z1 = PORTA
    viga(M, (x0 - .34, f, z1 + .13), (x1 + .34, f, z1 + .11), .24, .24, quebra=(.05, .03))
    for x in (x0 - .10, x1 + .11):
        viga(M, (x, f - .02, -.2), (x, f - .02, z1 + .03), .19, .20)
    viga(M, (x0 - .10, FACE - .02, -.03), (x1 + .10, FACE - .02, -.03), .40, .09)
    # empenas: tábuas em pé, gastas, por cima das antigas
    for sx in (-1, 1):
        y = -L - .32
        while y < L + .32:
            w = r.uniform(.15, .25)
            h = CUME - (CUME - BEIRAL) / L * abs(y + w / 2) + .02
            if h > 2.50:
                peca(M, (sx * (L + .28), y + w / 2, 2.36 + r.uniform(-.06, .02)), (sx * (L + .28 + r.uniform(0, .02)), y + w / 2, h), w - .006, .030, "telha", cima=(1, 0, 0), chanfro=.005, nx=2, ny=1,
                     torto=.008, tinta=.34 + r.uniform(-.10, .10), quebra=(.05, 0))
            y += w
        viga(M, (sx * (L + .34), -L - .25, 2.42), (sx * (L + .34), L + .25, 2.42), .17, .19)
        viga(M, (sx * (L + .32), -1.3, 3.28), (sx * (L + .32), 1.3, 3.30), .12, .13)


def telhado(M):
    """Duas águas com a cumeeira selada pelo peso dos anos."""
    b = L + .66
    comp_y = np.hypot(b, (CUME - BEIRAL) / L * b)
    X = L + .72
    sela = lambda m: -.15 * np.sin(np.pi * np.clip(m / (2 * X), 0, 1)) ** 1.2
    # a varanda e a chaminé atravessam a água; onde elas passam, as lascas param
    for s in (-1, 1):
        d = np.array([0, s * L, BEIRAL - CUME]) / np.hypot(L, CUME - BEIRAL)
        nrm = np.array([0, s * (CUME - BEIRAL), L]) / np.hypot(L, CUME - BEIRAL)
        o = np.array([-X, 0, CUME + .045]) + nrm * .25

        def livre(m, q, s=s):
            x, y = m - X, q * L / np.hypot(L, CUME - BEIRAL)
            return not (s > 0 and -3.95 < x < -2.52 and 1.20 < y < 2.24)
        lascas_madeira(M, o, (1, 0, 0), d, nrm, 2 * X, comp_y, lambda m, t: sela(m) * (1 - .35 * t / comp_y) + .03 * float(ruido(np.array([[m, t, s]]), 1.3, 88)[0]), limite=livre)
        # caibros aparecendo no beiral e ripa da ponta
        for x in np.arange(-X + .18, X, .62):
            e = np.array([x + r.uniform(-.04, .04), 0, CUME - .02]) + nrm * (.12 + sela(x + X) * .8)
            viga(M, e + d * (comp_y - .95), e + d * (comp_y - .06 + r.uniform(-.05, .04)), .10, .11, quebra=(0, .05), tinta=.32)
        e = np.array([0, 0, CUME + .045]) + nrm * .185 + d * (comp_y - .05)
        viga(M, e - [X - .05, 0, 0], e + [X - .05, 0, 0], .10, .07, torto=.03, tinta=.32)
        for x in (-X + .02, X - .02):
            e = np.array([x, 0, CUME + .045]) + nrm * .17
            viga(M, e, e + d * (comp_y + .02), .05, .22, cima=nrm, quebra=(0, .08), tinta=.34)
    # cumeeira: duas tábuas em V, em pedaços
    x = -X
    while x < X - .1:
        c = min(r.uniform(.9, 1.6), X - x)
        for s in (-1, 1):
            n = np.array([0, s * .5, .87])
            p = lambda q: np.array([q, s * .085, CUME + .33 + sela(q + X)])
            peca(M, p(x), p(x + c + .06), .24, .026, "telha", cima=n, chanfro=.005, nx=2, ny=1, torto=.01, tinta=.34 + r.uniform(-.08, .08), quebra=(.03, .03))
        x += c
    # pedras que seguram as tábuas no vento
    for x, y in ((-1.6, 3.18), (-.6, 3.26), (2.9, 3.20), (-2.3, 2.95)):
        z = CUME - (CUME - BEIRAL) / L * y + .045 + .37
        pedra(M, (x, y, z), (.26, .20, .13), mat="entulho", bruto=.1, lascas=7, n=5, tinta=.42)


def chamine(M):
    """Chaminé de pedra encostada na empena, larga no pé e estreita no alto."""
    cy, x0 = LAREIRA_Y, -(L + .28)
    z = -.35
    while z < 5.35:
        h = r.uniform(.15, .26)
        k = float(suave(1.5, 2.5, np.array(z)))
        larg, prof = 1.62 - .74 * k, .78 - .14 * k          # y, x
        fora = x0 - prof
        dentro = -2.52 if z > 3.05 else x0 + .1
        q = 0.0
        for lado in (0, 1, 2, 3):                            # frente, trás, face de fora, face de dentro
            if lado == 3 and z < 3.0:
                continue
            c = (dentro - fora) if lado < 2 else larg - .24
            q = 0.0
            while q < c - .02:
                w = min(r.uniform(.18, .38), c - q)
                if c - q - w < .09:
                    w = c - q
                m = q + w / 2
                if lado < 2:
                    p, t = (fora + m, cy + (larg / 2 - .12) * (1 if lado == 0 else -1)), (w, .25)
                else:
                    p, t = ((fora + .12) if lado == 2 else (dentro - .12), cy - larg / 2 + .12 + m), (.25, w)
                pedra(M, (p[0] + r.uniform(-.025, .025), p[1] + r.uniform(-.025, .025), z + h / 2), (t[0] * 1.04, t[1] * 1.04, h * 1.05), mat="entulho", bruto=.085, lascas=9, n=5,
                      tinta=.43 + r.uniform(-.13, .12) - .12 * float(suave(4.7, 5.4, np.array(z))), metros=r.uniform(.7, 1.2))
                q += w
        z += h
    # capelo: quatro pedras e uma laje
    xm = (x0 - .64 - 2.52) / 2
    for sx in (-1, 1):
        for sy in (-1, 1):
            pedra(M, (xm + sx * .40, cy + sy * .28, 5.52), (.18, .18, .26), mat="entulho", bruto=.1, lascas=7, n=5, tinta=.30)
    pedra(M, (xm, cy, 5.71), (1.30, 1.02, .11), mat="entulho", n=9, bruto=.07, lascas=8, tinta=.36)


def varanda(M):
    zb, zc = 2.36, 3.22                       # beiral e cumeeira do telhadinho
    yb = 2.05                                 # onde ele entra na água da casa
    # assoalho e degraus
    y = L + .40
    while y < YF - .02:
        w = r.uniform(.15, .22)
        peca(M, (CX - 1.24 + r.uniform(-.05, .05), y + w / 2, -.035 + r.uniform(-.006, .006)), (CX + 1.24 + r.uniform(-.05, .05), y + w / 2, -.035 + r.uniform(-.006, .006)), w - .010, .045, "assoalho",
             chanfro=.007, nx=4, ny=1, torto=.006, bruto=.006, tinta=.34 + r.uniform(-.10, .10), quebra=(.02, .02))
        y += w
    for x in (CX - 1.1, CX, CX + 1.1):
        viga(M, (x, L + .35, -.13), (x, YF, -.13), .13, .14)
    for x, y, w, p in ((CX - .15, YF + .22, .95, .42), (CX - .02, YF + .72, .74, .40)):
        pedra(M, (x, y, -.12 - .035 * (y > 5.4)), (w, p, .16), mat="entulho", n=9, bruto=.07, lascas=8, tinta=.40)
    # esteios tortos, com base de pedra e mãos-francesas
    for sx in (-1, 1):
        x = CX + sx * 1.14
        pedra(M, (x, YF - .16, -.12), (.36, .36, .30), mat="entulho", n=7, bruto=.08, lascas=9, tinta=.40)
        viga(M, (x, YF - .16, 0), (x + sx * .03, YF - .18, zb), .17, .17, torto=.05, bruto=.018, chanfro=.035, tinta=.38)
        viga(M, (x, YF - .17, 1.72), (x - sx * .50, YF - .17, zb + .02), .10, .10, torto=.02)
        viga(M, (x, YF - .19, 1.78), (x, YF - .72, zb + .0), .10, .10, torto=.02)
        viga(M, (x + sx * .02, L + .30, zb + .03), (x + sx * .02, YF + .14, zb + .05), .16, .17, torto=.025)
    viga(M, (CX - 1.42, YF - .17, zb + .16), (CX + 1.42, YF - .17, zb + .14), .17, .18, quebra=(.03, .04))
    viga(M, (CX, YF - .17, zb + .2), (CX, YF - .17, zc - .08), .12, .12)
    viga(M, (CX, yb - .3, zc - .05), (CX, YF + .28, zc - .05), .13, .15, quebra=(0, .05))
    # duas águas, com o encontro cortado pela inclinação do telhado grande
    alto = zc - zb + .12
    larg = MX
    h = np.hypot(larg, alto)
    for s in (-1, 1):
        d = np.array([s * larg, 0, -alto]) / h
        nrm = np.array([s * alto, 0, larg]) / h
        o = np.array([CX, yb, zc + .07])

        def livre(m, q, d=d):
            z = o[2] + d[2] * q
            return z > CUME - (CUME - BEIRAL) / L * (yb + m) + .10
        lascas_madeira(M, o, (0, 1, 0), d, nrm, YF + .34 - yb, h + .12, lambda m, t: -.04 * np.sin(np.pi * m / 3.2) + .02 * float(ruido(np.array([[m, t, s * 3.0]]), .9, 89)[0]), passo=.24, limite=livre)
        for y in np.arange(L + .5, YF + .3, .46):
            e = np.array([CX, y, zc - .02])
            viga(M, e, e + d * (h + .02), .075, .085, cima=nrm, tinta=.32)
        e = np.array([CX, YF + .30, zc + .04])
        viga(M, e, e + d * (h + .14), .045, .19, cima=nrm, quebra=(0, .06), tinta=.35)
    # empena da varanda: três tábuas gastas
    for x, a in ((-.52, .32), (-.24, .55), (.24, .55), (.52, .32)):
        peca(M, (CX + x, YF - .10, zb + .2), (CX + x + r.uniform(-.02, .02), YF - .10, zb + .22 + a), .24, .026, "telha", cima=(0, 1, 0), chanfro=.005, nx=2, ny=1, tinta=.34 + r.uniform(-.08, .08), quebra=(.05, .01))


GALPAO = (L + .36, 5.75, -1.75, 2.75)          # x0, x1, y0, y1; a frente (y1) é aberta
LAMPIAO_GALPAO = (4.62, 1.95, 1.66)
VAGA = (5.32, 1.30)                             # onde o Lio empilha a lenha nova


def galpao(M, Z, col):
    """Galpão de tábuas na lateral direita: lenha seca contra a parede de fora, bancada, ferramentas e um lampião."""
    x0, x1, y0, y1 = GALPAO
    alto = lambda x: 2.36 - (x - x0) * .165                # água do telhado
    ys = (y0 + .08, .50, y1 - .08)
    for y in ys:
        g = Z(x1, y)
        viga(M, (x1 - .06, y, g - .3), (x1 - .05, y + r.uniform(-.03, .03), alto(x1) - .12), .14, .14, torto=.03, bruto=.016, tinta=.36)
        viga(M, (x0 - .02, y, alto(x0) - .12), (x1 + .14, y, alto(x1 + .14) - .12), .10, .12, tinta=.32)
    viga(M, (x0 + .06, y1 - .06, Z(x0, y1) - .3), (x0 + .05, y1 - .06, alto(x0) - .14), .13, .13, torto=.03, bruto=.015, tinta=.36)
    viga(M, (x1 - .05, y0 - .2, alto(x1) - .11), (x1 - .05, y1 + .25, alto(x1) - .10), .13, .14, torto=.03)
    # mão-francesa na frente
    viga(M, (x1 - .08, y1 - .08, alto(x1) - .75), (x1 - .60, y1 - .08, alto(x1 - .6) - .18), .08, .08, torto=.02)
    # telhado de lascas
    d = np.array([x1 - x0 + .42, 0, -(x1 - x0 + .42) * .165])
    c = np.linalg.norm(d)
    lascas_madeira(M, (x0 - .02, y0 - .22, 2.40), (0, 1, 0), d / c, np.array([.165, 0, 1]) / np.hypot(1, .165), y1 - y0 + .55, c, lambda m, t: -.04 * np.sin(np.pi * m / 5.0), passo=.27)
    # tábuas em pé, com frestas: parede de fora e do fundo
    def tabuas(a, b, topo):
        a, b = np.array(a, float), np.array(b, float)
        n = np.linalg.norm(b - a)
        e = (b - a) / n
        fora = (e[1], -e[0], 0)
        s = .02
        while s < n - .05:
            w = r.uniform(.15, .23)
            p = a + e * (s + w / 2)
            g = Z(*p)
            h = topo(p[0]) - r.uniform(.0, .03)
            if r.random() > .05:
                peca(M, (*p, g - .12 + r.uniform(0, .08)), (*(p + e * r.uniform(-.012, .012)), h), w - .014, .030, "telha", cima=fora, chanfro=.005, nx=2, ny=1, torto=.006, bruto=.005,
                     tinta=.37 + r.uniform(-.09, .09), quebra=(.03, .02))
            s += w + r.uniform(0, .018)
        for k in (.55, 1.45):                              # travessas por dentro
            q = [np.array([*(a - np.array(fora[:2]) * .05), 0]), np.array([*(b - np.array(fora[:2]) * .05), 0])]
            viga(M, q[0] + [0, 0, Z(*a) + k], q[1] + [0, 0, Z(*b) + k], .05, .09, tinta=.34)
    tabuas((x1 + .04, y0), (x1 + .04, y1), lambda x: alto(x1) - .02)
    tabuas((x0, y0 - .02), (x1, y0 - .02), lambda x: alto(x) - .14)
    # lenha seca contra a parede de fora; a vaga no meio é da lenha de hoje
    for y in (y0 + .30, .72, 1.92):
        for x in (x1 - .52, x1 - .16):
            viga(M, (x, y, Z(x, y) - .2), (x, y, Z(x, y) + 1.18), .055, .055, tinta=.34)
    for ini, fim, altura in ((y0 + .42, .66, 8), (2.0, y1 - .22, 5)):
        n = int((fim - ini) / .152)
        for h in range(altura):
            for i in range(n - (h % 2)):
                if h == altura - 1 and r.random() < .45:
                    continue
                y = ini + (i + .5 + .5 * (h % 2)) * .152
                zz = Z(x1 - .3, y) + .07 + h * .134
                lenha(M, (x1 - .54 + r.uniform(-.03, .02), y, zz), (x1 - .10, y, zz), r.uniform(.060, .078), .42 + r.uniform(-.06, .06))
    # bancada encostada na casa, com ferramentas
    for y in (-1.05, .15):
        for x in (x0 + .10, x0 + .50):
            viga(M, (x, y, Z(x, y) - .1), (x, y, .80), .07, .07, tinta=.35)
    for k in range(3):
        viga(M, (x0 + .11 + k * .19, -1.25, .83), (x0 + .11 + k * .19, .35, .83), .185, .045, tinta=.40 + r.uniform(-.05, .05))
    prop("wooden_bucket_01", (x0 + .30, .02, .855), (0, 0, .3), .70, tris=2200, tinta=.38, obj="fora")
    prop("wicker_basket_01", (x0 + .30, -.92, .855), (0, 0, 1.2), .62, tris=2400, tinta=.38, obj="fora")
    prop("wine_barrel_01", (x0 + .48, y0 + .42 - .08, Z(x0 + .5, y0 + .4) - .02), (0, 0, 1.2), .82, tris=5000, tinta=.36, obj="fora")
    prop("wooden_crate_01", (x0 + .42, .92, Z(x0 + .4, .9) - .02), (0, 0, .12), .85, tris=3000, tinta=.36, obj="fora")
    prop("rusted_spade_01", (x0 + .10, 1.55, Z(x0 + .1, 1.5)), (-.10, 0, np.pi / 2), 1.1, tris=1500, tinta=.42, obj="fora")
    # serra de arco, corda e foice penduradas no fundo
    y = y0 + .10
    for k in range(4):
        t = np.linspace(0, 2 * np.pi, 21)
        cano(M, [(4.95 + (.13 + .006 * k) * np.cos(a), y + .02 + .012 * k, 1.42 + (.18 + .01 * k) * np.sin(a)) for a in t], .010, "cordame", 6, .34, trança=.18, liso=2, fecha=False)
    a = np.linspace(.15, np.pi - .15, 12)
    cano(M, [(4.35 + .30 * np.cos(q), y + .03, 1.38 + .22 * np.sin(q)) for q in a], .013, "viga", 7, .46, liso=2)
    peca(M, (4.06, y + .03, 1.41), (4.64, y + .03, 1.41), .035, .004, "ferro", cima=(0, 1, 0), chanfro=.001, nx=1, ny=1, tinta=.55)
    # lampião pendurado na viga do meio
    X, Y, H = LAMPIAO_GALPAO
    prop("wooden_lantern_01", (X, Y, H), (0, 0, .9), .85, tris=4000, tinta=.42, obj="fora")
    cano(M, [(X, Y, alto(X) - .06), (X, Y, H + .30)], .007, "ferro", 6, .5, liso=1)
    viga(M, (X, .50, alto(X) - .06), (X, y1 - .08, alto(X) - .06), .07, .07, tinta=.33)
    # cavacos e casca pelo chão
    for k in range(70):
        x, y = r.uniform(x0 + .5, x1 - .5), r.uniform(y0 + .2, y1 + .5)
        t = r.uniform(0, 3.1)
        z = Z(x, y) + .012
        l_ = r.uniform(.03, .09)
        peca(M, (x - l_ * np.cos(t), y - l_ * np.sin(t), z), (x + l_ * np.cos(t), y + l_ * np.sin(t), z + r.uniform(0, .012)), r.uniform(.02, .045), .008, "viga", passo=1, chanfro=.002, nx=1, ny=1, tinta=r.uniform(.42, .62))
    col(x1, (y0 + y1) / 2, -.4, 2.4, .16, y1 - y0)
    col((x0 + x1) / 2, y0, -.4, 2.4, x1 - x0, .16)
    col(x1 - .32, -.52, -.4, 1.2, .55, 2.36)
    col(x1 - .32, 2.28, -.4, 1.0, .55, .60)
    col(x0 + .30, -.62, -.4, .90, .60, 2.2)
    col(x0 + .40, .92, -.4, .6, .62, .55)
    for y in ys:                                    # esteios da frente e do meio
        col(x1 - .06, y, -.4, 2.3, .18, .18)
    col(x0 + .06, y1 - .06, -.4, 2.3, .18, .18)
    col(x1 - .32, 1.30, -.4, .55, .55, .95)         # a vaga da lenha nova
    col(x0 + .48, y0 + .34, -.4, .9, .70, .70)      # o barril


def apetrechos(M, Z):
    f = FACE + .17
    # venezianas de tábua, uma delas caída de um gonzo
    x0, x1, z0, z1 = JANELA
    for lado, cai in ((-1, 0.0), (1, .13)):
        b = x0 - .12 if lado < 0 else x1 + .12
        for k in range(3):
            q = .085 + k * .165
            p = lambda s, z: (b + lado * (s * np.cos(cai) + (z - z1) * np.sin(cai) * -lado), f + .05, z1 + (z - z1) * np.cos(cai) - s * np.sin(cai))
            peca(M, p(q, z0 - .01), p(q, z1 + .02), .158, .028, "telha", cima=(0, 1, 0), chanfro=.005, nx=2, ny=1, torto=.004, tinta=.40 + r.uniform(-.07, .07), quebra=(.03, .02))
        for z in (z0 + .16, z1 - .16):
            peca(M, p(.01, z), p(.49, z), .085, .026, "telha", cima=(0, 1, 0), chanfro=.005, nx=2, ny=1, tinta=.36)
            peca(M, p(-.05, z), p(.30, z), .030, .010, "ferro", cima=(0, 1, 0), chanfro=.003, nx=1, ny=1, tinta=.45)
    # lenha empilhada sob a janela
    for n in range(4):
        for k in range(11 - n):
            X = -3.02 + k * .172 + .086 * n
            lenha(M, (X, f + .06, -.03 + n * .150), (X + r.uniform(-.02, .02), f + .48, -.03 + n * .150), r.uniform(.068, .086), .40 + r.uniform(-.05, .05))
    # roda de carroça encostada
    c = np.array([-.52, f + .20, .50])
    t = np.linspace(0, 2 * np.pi, 33)
    e2 = np.array([0, -.26, .965])
    roda = lambda q, a, y=0: c + np.array([1, 0, 0]) * q * np.cos(a) + e2 * q * np.sin(a) + np.array([0, .965, .26]) * y
    for i in range(16):
        a, b = 2 * np.pi * i / 16, 2 * np.pi * (i + 1) / 16
        if i == 3:
            continue
        viga(M, roda(.53, a), roda(.53, b), .075, .085, cima=(0, .965, .26), passo=.05, torto=.003, bruto=.005, chanfro=.012)
        cano(M, [roda(.578, a), roda(.578, (a + b) / 2), roda(.578, b)], .012, "ferro", 6, .5, liso=1)
    for i in range(10):
        a = 2 * np.pi * i / 10 + .1
        if i != 6:
            viga(M, roda(.07, a), roda(.50, a), .045, .05, passo=.1, torto=.004, bruto=.004, chanfro=.010)
    pedra(M, c, (.19, .19, .19), mat="viga", n=7, bruto=.04, tinta=.36)
    # lanças de caça, pá e picareta apoiadas entre a janela e a porta
    for x, inc, comp in ((-.02, .05, 2.05), (.14, .02, 1.86), (.24, -.05, 1.95)):
        a = np.array([x, f + .34, Z(x, f + .34)])
        b = np.array([x + inc * 1.6, f + .03, comp - .1])
        d = (b - a) / np.linalg.norm(b - a)
        cano(M, [a, (a + b) / 2 + [.008, 0, 0], b], [.017, .018, .014], "viga", 8, .46, metros=.5, liso=3)
        lamina(M, b, d)
        for k in range(4):
            q = b - d * (.02 + k * .016)
            u = np.linspace(0, 2 * np.pi, 9)
            e = eixos(d)
            cano(M, [q + (e[1] * np.cos(w) + e[2] * np.sin(w)) * .019 for w in u], .0045, "cordame", 5, .34, liso=1, fecha=False)
    prop("rusted_spade_01", (2.72, f + .12, Z(2.7, 3.6)), (-.16, 0, .1), 1.15, tris=1500, tinta=.42, obj="fora")
    # peles secando na parede da direita, laço de corda e cesto no esteio
    x = 2.62
    n = 26
    u, v = np.meshgrid(np.linspace(-.5, .5, n), np.linspace(0, 1, n), indexing="ij")
    u, v = u.ravel(), v.ravel()
    larg = .52 - .15 * np.sin(np.pi * v) ** 2 + ruido(np.column_stack([np.sign(u), v * 4, u * 0]), .5, 51, 2) * .06
    P = np.column_stack([x + u * larg, f + .02 + .03 * np.sin(u * 6) + ruido(np.column_stack([u, v, u * 0]), .3, 5, 2) * .015, 1.12 + v * .82])
    i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + n, A + n + 1, A + 1])
    M.junta(P, np.column_stack([u, v]) / .5, F, "pele", .46)
    M.junta(P, np.column_stack([u, v]) / .5, F[:, ::-1], "pele", .30)
    e = np.array([CX - 1.14, YF - .07, 1.52])
    for k in range(5):
        t = np.linspace(0, 2 * np.pi, 21)
        cano(M, [e + [(.12 + .006 * k) * np.sin(a), .035 + .011 * k, (.17 + .01 * k) * np.cos(a) - .15] for a in t], .0095, "cordame", 6, .32, trança=.18, liso=2, fecha=False)
    prop("wicker_basket_01", (CX - .92, L + .62, -.01), (0, 0, .5), .85, tris=3000, tinta=.38, obj="fora")
    prop("wooden_bucket_01", (CX + 1.02, YF + .32, Z(CX + 1.0, YF + .3) - .01), (0, 0, .9), .95, tris=2600, tinta=.38, obj="fora")
    prop("wooden_lantern_01", (LAMPIAO[0], LAMPIAO[1], LAMPIAO[2]), (0, 0, .4), .95, tris=4500, tinta=.42, obj="fora")
    cano(M, [(CX + 1.14, YF - .19, 2.20), (LAMPIAO[0], LAMPIAO[1], 2.22), (LAMPIAO[0], LAMPIAO[1], 2.05)], .009, "ferro", 6, .5, liso=2)


def lamina(M, o, d):
    """Ponta de lança em folha."""
    e = eixos(d)
    V = []
    perfil = ((0, .010, .010), (.05, .013, .010), (.09, .030, .007), (.15, .027, .006), (.22, .014, .004), (.27, .001, .001))
    for z, a, b in perfil:
        V += [o + d * z + e[1] * a, o + d * z + e[2] * b, o + d * z - e[1] * a, o + d * z - e[2] * b]
    F = [(i * 4 + k, i * 4 + (k + 1) % 4, i * 4 + 4 + (k + 1) % 4, i * 4 + 4 + k) for i in range(len(perfil) - 1) for k in range(4)]
    V = np.array(V)
    M.junta(V, np.column_stack([V[:, 0], V[:, 2]]) / .3, np.array(F), "ferro", .62)


def monta(M, Z, col):
    paredes(M)
    telhado(M)
    chamine(M)
    varanda(M)
    galpao(M, Z, col)
    apetrechos(M, Z)
    for sx in (-1, 1):
        col(CX + sx * 1.15, YF - .17, -.3, 2.5, .22, .22)
    col(CX, (L + .4 + YF) / 2, -.4, -.012, 2.5, YF - L - .38)
    col(CX, YF + .24, -.4, -.05, 1.0, .42)
    col(-2.1, FACE + .42, -.3, .60, 1.95, .55)
    col(-.52, FACE + .32, -.3, 1.05, 1.1, .34)
    col(.12, FACE + .26, -.3, 1.9, .42, .28)
