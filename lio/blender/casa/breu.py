"""O sonho do Capítulo 1: um caminho no breu, a aldeia em chamas, o abismo diante da casa e o oco onde ele cai.

O traçado repete, ao contrário, o caminho da casa do Lio até a cabana do velho; as casas são as do Carvalhal.
Uso: python breu.py [amostras]      grava lio/assets/environments/breu/
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import arredores as A
import construcoes as C
from base import cano, peca, pedra, prop, ruido, suave, torno, Malha
from construcoes import Ref
from regiao import Mapa, diz

olha = lambda x, y, tx, ty: np.arctan2(ty - y, tx - x) + np.pi / 2       # giro para a fachada olhar para (tx, ty)
CAMINHOS = {
    "fuga": [(0, -4, 1.6), (1.4, 7, 1.5), (-1.0, 15, 1.2), (-3.4, 23, .9), (-1.6, 31, .5), (2.6, 38, .2), (4.0, 46, 0), (.6, 53, 0), (-4.4, 60, 0), (-5.4, 68, 0), (-1.2, 75.5, 0), (2.6, 83, 0), (2.2, 91, 0), (1.6, 95.2, 0)],
    "casa": [(1.6, 100.6, 0), (1.5, 103, .0), (1.4, 105, .02)],
}
CASAS = [  # x, y, w, d, para onde olha, semente
    (11.4, 44.5, 6.6, 5.2, (4, 46), 3), (-6.6, 43.0, 7.2, 5.4, (3, 44), 5), (8.6, 57.5, 7.0, 5.4, (-2, 57), 7), (-12.8, 58.0, 6.8, 5.2, (-4, 60), 9),
    (4.0, 68.2, 6.6, 5.2, (-5, 68), 11), (-13.0, 71.5, 7.4, 5.4, (-4, 72), 13), (9.4, 78.5, 6.8, 5.2, (0, 78), 15), (-7.4, 84.0, 7.0, 5.4, (2, 84), 17), (11.8, 90.0, 6.8, 5.2, (2, 90), 19)]
LAR = (1.4, 108.7, 8.6, 6.2)                 # a casa dele
SUL, NORTE, MEIA = 95.6, 100.9, 12.0         # o abismo: de y a y, e até onde vai para os lados
PLANOS = [(x, y, w / 2 + .2, d / 2 + .2, olha(x, y, *o), .02, 1.6) for x, y, w, d, o, _ in CASAS] + [(LAR[0], LAR[1], LAR[2] / 2 + .3, LAR[3] / 2 + .3, 0, .02, 1.6)]
FUNDO = {"abre": True}


def beira(x, y):
    """Quanto o ponto está para dentro do abismo, em metros; negativo fora."""
    P = np.column_stack([np.asarray(x, float), np.asarray(y, float) * .15, np.zeros(len(x))])
    s = SUL + ruido(P, 1.7, 41, 3) * .85 + .02 * np.abs(P[:, 0]) ** 1.6
    n = NORTE + ruido(P + [0, 9, 0], 1.6, 43, 3) * .75 - .012 * np.abs(P[:, 0]) ** 1.6
    return np.minimum(np.minimum(np.asarray(y) - s, n - np.asarray(y)), (MEIA - np.abs(P[:, 0])) * .8)


def relevo(x, y, z, f, t):
    if not FUNDO["abre"]:
        return z
    return z - 17.0 * suave(.10, .62, beira(x, y))


def sem_mata(x, y):
    e = suave(27, 36, y) * (1 - suave(24, 32, np.abs(x)))
    return np.clip(np.maximum(e, .35), 0, 1)


m = Mapa("breu", -1200.0, 911, CAMINHOS, larguras={"fuga": 2.5, "casa": 2.4}, areas=[(4, 45, 0, 53, 4.2), (-4.6, 60, -5.2, 68, 4.0), (0, 77, 2.4, 91, 4.0), (-3.5, 94.0, 6.5, 94.0, 2.0)], planos=PLANOS,
         sem_mata=sem_mata, relevo=relevo, barro=[(3, 45, 4), (-4, 62, 4.5), (1.5, 82, 4), (1.6, 93, 4.5), (1.5, 103, 3)], sobe=.8)
r, Z = m.r, m.Z
for x, y, w, d, o, _ in CASAS:
    m.ocupa_caixa(x, y, w + 1.2, d + 1.0, olha(x, y, *o))
m.ocupa_caixa(LAR[0], LAR[1], LAR[2] + 1.2, LAR[3] + 1.0)
for x in np.arange(-MEIA, MEIA + .1, 2.0):
    m.ocupa.append((x, (SUL + NORTE) / 2, 3.4))


# ------------------------------------------------------------------ casas de palha

def palha(M, R, a, b, c, alto, beira_=.45, mat=None, ruina=0.0, semente=1, tinta=.42, caibros=True, lasca=None, queima=0.0):
    """Telhado de palha grossa, com buracos por onde o fogo saiu. Entra no lugar das duas águas de pedra de construcoes.casa."""
    com = b + .55
    for lado in (-1, 1):
        nu, nv = 54, 34
        u, v = np.meshgrid(np.linspace(-a - .5, a + .5, nu), np.linspace(0, 1, nv), indexing="ij")
        u, v = u.ravel(), v.ravel()
        fim = com + ruido(np.column_stack([u, u * 0 + lado + semente, u * 0]), .25, 9, 2) * .10
        s = v * fim
        for cam, dz in ((0, .34), (1, .02)):
            h = c + alto - alto / b * s + dz * (1 - .45 * v ** 6)
            P = R.o + np.outer(u, R.ea) + np.outer(lado * s, R.eb)
            P[:, 2] = R.z + h
            P[:, 2] += ruido(P, .35, 14 + cam, 3) * .06 * (cam == 0) + ruido(P * [3, 3, 1], .3, 16, 2) * .025 * (cam == 0)
            i, j = np.meshgrid(np.arange(nu - 1), np.arange(nv - 1), indexing="ij")
            k = (i * nv + j).ravel()
            F = np.column_stack([k, k + nv, k + nv + 1, k + 1])
            if (lado > 0) != (cam == 0):
                F = F[:, ::-1]
            if queima > 0:                      # o fogo comeu de cima para baixo, em rombos
                q = np.column_stack([u, s, u * 0 + lado * 3.1 + semente])
                furo = ruido(q, 1.25, 61, 3) + .35 * (1 - v) > .52
                F = F[~furo[F].any(1)]
            M.junta(P, np.column_stack([u, s * 1.25]) / .9, F, "palha", .44 + ruido(P, .5, 17, 3) * .13 - .12 * (cam == 1))
        ev = R.v(0, lado * b, -alto) / np.hypot(b, alto)
        for x in np.arange(-a - .46, a + .46, .10):
            f = com + ruido(np.array([[x, lado + semente, 0]]), .25, 9, 2)[0] * .10
            q = R(x + r.uniform(-.02, .02), lado * f, c + alto - alto / b * f + .10)
            cano(M, [q - ev * .25, q + ev * r.uniform(.02, .14)], [.08, .055], "palha", 6, .36 + r.uniform(-.07, .07), metros=.3, liso=1)
        for x in np.linspace(-a - .2, a + .2, max(3, int(2 * a / .95))):
            p = R(x, 0, c + alto - .13)
            peca(M, p, p + ev * np.hypot(com, com * alto / b), .11, .14, "viga", cima=(0, 0, 1), passo=.6, chanfro=.018, bruto=.012, torto=.03, tinta=.20, nx=2, ny=2)
        for s in (-1, 1):                       # as pontas cruzadas em cima de cada empena
            p = R(s * (a + .42), -lado * .42, c + alto + .72)
            peca(M, p, p + ev * (np.hypot(com, com * alto / b) + .60), .12, .13, "viga", cima=(0, 0, 1), passo=.6, chanfro=.02, bruto=.012, torto=.03, tinta=.24, nx=2, ny=2)
    peca(M, R(-a - .5, 0, c + alto + .30), R(a + .5, 0, c + alto + .30), .30, .22, "palha", chanfro=.07, bruto=.03, torto=.03, tinta=.34)


C.telhado = palha


def casas():
    for k, (x, y, w, d, o, se) in enumerate(CASAS):
        R = Ref(x, y, olha(x, y, *o), .02)
        cume = 2.9
        C.casa(m.parte("casa_%d" % k), R, w, d, 2.35, 0, cume, .0, .55, porta=(.5, .36, .62)[k % 3], semente=se)
        alto = 2.35
        for a, b, z, e in ((-.32, -.12, alto + cume * .80, 1.45), (.10, .02, alto + cume, 1.9), (.36, -.20, alto + cume * .62, 1.25), (0, -.42, .3, .95), (-.32, -.56, 1.25, .60)):
            m.marca("fogos", *R(a * w, b * d)[:2], z, e, k, 0)
    x, y, w, d = LAR
    R = Ref(x, y, 0, .02)
    C.casa(m.parte("lar"), R, w, d, 2.5, 2.0, 3.1, .0, .40, porta=.5, semente=23)
    for a, b, z, e in ((-.36, -.10, 6.6, 1.9), (.02, .0, 7.9, 2.4), (.34, -.12, 6.9, 1.9), (-.27, -.56, 3.7, .85), (.27, -.56, 3.7, .85), (.0, .10, .2, 1.3), (-.50, -.70, .1, .8), (.56, -.62, .1, .9)):
        m.marca("fogos", *R(a * w, b * d)[:2], z, e, 9, 0)


# ------------------------------------------------------------------ rua

def cerca(M, pts, falta=.25):
    """Cerca de duas travessas, com paus caídos."""
    pts = [np.array([x, y, Z(x, y)]) for x, y in pts]
    for i, p in enumerate(pts):
        t = r.normal(0, .10, 2)
        peca(M, p - [0, 0, .3], p + [t[0], t[1], r.uniform(.95, 1.25)], .13, .12, "viga", passo=.4, chanfro=.025, bruto=.02, torto=.03, tinta=.24)
        if i:
            q = pts[i - 1]
            for h in (.42, .86):
                if r.random() < falta:
                    peca(M, q + [0, 0, h], p * .7 + q * .3 + [0, 0, .08], .09, .06, "viga", passo=.4, chanfro=.015, bruto=.015, torto=.04, tinta=.20, quebra=(0, .3))
                else:
                    peca(M, q + [0, 0, h + r.normal(0, .04)], p + [0, 0, h + r.normal(0, .04)], .09, .06, "viga", passo=.4, chanfro=.015, bruto=.015, torto=.04, tinta=.24)


def rua():
    M = m.parte("rua")
    for pts in ([(-1.6, 34.5), (-.6, 36.3), (.2, 38.2), (.6, 40.2)], [(5.0, 34.6), (6.0, 36.4), (6.8, 38.4)], [(8.4, 50.0), (6.6, 51.4), (4.9, 52.6)], [(-9.4, 63.6), (-9.9, 65.4), (-10.0, 67.2)],
                [(5.2, 73.2), (5.8, 74.6), (6.0, 76.0)], [(-2.4, 88.6), (-3.6, 90.2), (-5.2, 91.6), (-7.2, 92.4)], [(7.2, 94.0), (8.9, 93.7), (10.6, 93.9)], [(6.6, 102.6), (8.2, 102.3), (9.8, 102.7), (11.2, 103.4)]):
        cerca(M, pts)
    # vigas em brasa atravessadas: obrigam a desviar sem parar
    for k, (p, q) in enumerate((((-10.4, 63.0, .1), (-6.3, 64.2, .55)), ((5.8, 80.6, .1), (1.9, 81.8, .50)))):
        g = Z(p[0], p[1])
        for dz, w in ((0, .26), (.24, .20)):
            peca(M, (p[0], p[1] + dz, g + p[2] + dz), (q[0], q[1] + dz * 2, g + q[2] + dz), w, w, "viga", passo=.4, chanfro=.03, bruto=.03, torto=.05, tinta=.09, quebra=(.1, .3))
        c = (np.array(p) + q) / 2
        A.col(c[0], c[1], g - .2, g + 1.2, np.hypot(q[0] - p[0], q[1] - p[1]) - .3, .5, np.arctan2(q[1] - p[1], q[0] - p[0]))
        m.marca("fogos", c[0] - .4, c[1], g + .25, .55, 20 + k, 0)
        m.marca("fogos", p[0] * .8 + q[0] * .2, p[1] * .8 + q[1] * .2, g + .2, .75, 20 + k, 0)
    for x, y, e in ((7.0, 42.2, .5), (-1.9, 49.6, .55), (-8.7, 56.2, .6), (.6, 62.6, .5), (-9.0, 75.2, .6), (4.4, 74.6, .45), (-2.6, 80.2, .5), (6.2, 86.6, .6), (-2.2, 94.0, .5), (5.6, 102.0, .55), (-2.6, 102.6, .6)):
        m.marca("fogos", x, y, Z(x, y) + .02, e, 30, 0)
    C.barril(7.0, 47.6, .8)
    C.barril(7.8, 48.4, .8, tombado=1.0)
    C.barril(-8.6, 77.0, .8, tombado=.4)
    prop("wooden_crate_01", (.4, 65.2, Z(.4, 65.2) - .02), (0, 0, .5), 1.0, tris=1600, tinta=.32, obj="fora")
    prop("wicker_basket_02", (-7.6, 53.8, Z(-7.6, 53.8)), (1.3, .2, 1.0), 1.0, tris=1600, tinta=.34, obj="fora")
    prop("wooden_ladder", (6.1, 70.6, Z(6.1, 70.6) + .05), (1.45, .1, .6), 1.0, tris=1200, tinta=.24, obj="fora")
    prop("wooden_bucket_01", (3.6, 86.0, Z(3.6, 86.0) + .14), (1.4, 0, .8), .95, tris=1600, tinta=.32, obj="fora")
    # árvores mortas nas margens do escuro
    for x, y, e, g in ((4.4, 12.0, 1.0, .4), (-5.6, 18.4, 1.1, 2.0), (2.6, 27.4, 1.0, 4.0), (-7.4, 32.0, 1.15, 1.0)):
        C.tora(M, (x, y, Z(x, y) - .4), (x + r.normal(0, .5), y + r.normal(0, .5), Z(x, y) + 5.2 * e), .24 * e, .16, 10)
        for k in range(9):
            h = r.uniform(1.8, 5.0) * e
            a = g + k * 2.4
            p = np.array([x, y, Z(x, y) + h])
            d = np.array([np.cos(a), np.sin(a), .35])
            n = np.array([-np.sin(a), np.cos(a), 0])
            q = p + d * r.uniform(.8, 1.3) + n * r.normal(0, .25)
            s = q + d * r.uniform(.6, 1.1) + [0, 0, r.uniform(-.2, .5)] + n * r.normal(0, .4)
            cano(M, [p, (p + q) / 2 + [0, 0, .12], q, s], [.075, .055, .038, .010], "tronco", 6, .16, metros=.6, liso=2)
        A.col(x, y, Z(x, y) - .3, Z(x, y) + 3, .5, .5)


# ------------------------------------------------------------------ o abismo

def contorno():
    """A boca do abismo, em ordem, com a direção que sai dele."""
    xs = np.arange(-MEIA + .35, MEIA - .34, .30)

    def acha(x, y0, y1):                        # onde beira = .45 entre y0 (fora) e y1 (dentro)
        for _ in range(26):
            k = (y0 + y1) / 2
            y0, y1 = np.where(beira(x, k) < .45, k, y0), np.where(beira(x, k) < .45, y1, k)
        return (y0 + y1) / 2
    meio = np.full(len(xs), (SUL + NORTE) / 2)
    bom = beira(xs, meio) > .5
    xs, meio = xs[bom], meio[bom]
    sul, norte = acha(xs, meio * 0 + SUL - 2.5, meio), acha(xs, meio * 0 + NORTE + 2.5, meio)
    P = np.vstack([np.column_stack([xs, sul]), np.column_stack([xs, norte])[::-1]])
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([P, P[:1]]), axis=0), axis=1))])
    s = np.linspace(0, d[-1], int(d[-1] / .28), endpoint=False)
    Q = np.vstack([P, P[:1]])
    P = np.column_stack([np.interp(s, d, Q[:, i]) for i in (0, 1)])
    t = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    return P, np.column_stack([t[:, 1], -t[:, 0]]), s


def abismo():
    M = m.parte("abismo")
    P, n, s = contorno()
    FUNDO["abre"] = False
    topo = m.terreno(P[:, 0] + n[:, 0] * .55, P[:, 1] + n[:, 1] * .55)
    linhas = np.concatenate([[-.02, .05], np.linspace(.35, 15.5, 46)])
    V, U = [], []
    for k, h in enumerate(linhas):
        q = np.column_stack([P[:, 0] * .6, P[:, 1] * .6, np.full(len(P), h * .32)])
        sai = (ruido(q, 1.0, 51, 4) * .62 + ruido(q * [3, 3, 2.0], 1.0, 52, 3) * .20) * min(1, h / 1.5) - .06 * h        # as paredes se aproximam no fundo
        fora_ = .62 if k == 0 else (.12 if k == 1 else sai)
        X = P + n * np.asarray(fora_).reshape(-1, 1) if np.ndim(fora_) else P + n * fora_
        V.append(np.column_stack([X, topo - h]))
        U.append(np.column_stack([s, np.full(len(P), h)]) / 1.6)
    N = len(P)
    V, U = np.vstack(V), np.vstack(U)
    i = np.arange(N)
    F = np.vstack([np.column_stack([k * N + i, k * N + (i + 1) % N, (k + 1) * N + (i + 1) % N, (k + 1) * N + i]) for k in range(len(linhas) - 1)])
    a, b, c = V[F[N * 9 + 20, 0]], V[F[N * 9 + 20, 1]], V[F[N * 9 + 20, 2]]
    if np.cross(b - a, c - a)[:2] @ n[20] > 0:       # a face olha para dentro do vão
        F = F[:, ::-1]
    F = F[i.max() + 1:] if False else F
    q = (F % N).max(1) - (F % N).min(1) < N - 1        # a emenda do contorno repete a textura: fecha com outra coluna
    M.junta(V, U, F[q], "rocha", np.clip(.34 - .012 * np.repeat(linhas, N) + ruido(V, 1.3, 53, 3) * .12, .06, .6))
    W, G_ = [], []
    for k in range(len(linhas)):
        W += [V[k * N + N - 1], V[k * N]]
        G_ += [U[k * N + N - 1], U[k * N + N - 1] + [.18, 0]]
    k = np.arange(len(linhas) - 1) * 2
    f = np.column_stack([k, k + 1, k + 3, k + 2])
    M.junta(np.array(W), np.array(G_), np.vstack([f, f[:, ::-1]]), "rocha", .26)
    # pedras na boca e raízes que ficaram penduradas
    for j in range(0, N, 2):                    # soltas e desiguais: em fila, pareceriam um muro
        if r.random() > .40:
            continue
        p = P[j] + n[j] * r.uniform(-.08, .9)
        t = .20 + .75 * r.random() ** 2.2
        pedra(M, (*p, topo[j] - t * r.uniform(.28, .42)), (t, t * r.uniform(.7, 1.1), t * .7), n=6, bruto=.10, lascas=7, redondo=.2, tinta=r.uniform(.24, .40))
    for j in range(4, N, 6):
        p = np.array([*(P[j] + n[j] * .25), topo[j] - .12])
        d = np.array([*-n[j], 0])
        pts = [p, p + d * .45 + [0, 0, -.15]]
        for _ in range(r.integers(3, 7)):
            pts.append(pts[-1] + d * r.uniform(-.04, .10) + [r.normal(0, .10), r.normal(0, .10), -r.uniform(.22, .42)])
        g = r.uniform(.03, .075)
        cano(M, pts, list(np.linspace(g, .008, len(pts))), "tronco", 6, .20, metros=.6, liso=2)
    # o chão que ainda está inteiro quando ele chega: placas que caem no jogo
    nx, ny = 12, 3
    gx = np.linspace(-MEIA + .2, MEIA - .2, nx + 1)
    gy = np.linspace(SUL - .75, NORTE + .75, ny + 1)
    X, Y = np.meshgrid(gx, gy, indexing="ij")
    X[1:-1] += r.uniform(-.38, .38, X[1:-1].shape)
    Y[:, 1:-1] += r.uniform(-.34, .34, Y[:, 1:-1].shape)
    k = 0
    for i in range(nx):
        for j in range(ny):
            q = np.array([[X[i, j], Y[i, j]], [X[i + 1, j], Y[i + 1, j]], [X[i + 1, j + 1], Y[i + 1, j + 1]], [X[i, j + 1], Y[i, j + 1]]])
            c = q.mean(0)
            z0 = float(m.terreno(c[0], c[1])[0])
            L = m.movel("placa_%02d" % k, (c[0], c[1], z0))
            g = 7
            u, v = np.meshgrid(np.linspace(0, 1, g), np.linspace(0, 1, g), indexing="ij")
            u, v = u.ravel()[:, None], v.ravel()[:, None]
            T = (q[0] * (1 - u) + q[1] * u) * (1 - v) + (q[3] * (1 - u) + q[2] * u) * v
            T = np.column_stack([T, m.terreno(T[:, 0], T[:, 1]) + .012])
            a, b = np.meshgrid(np.arange(g - 1), np.arange(g - 1), indexing="ij")
            o = (a * g + b).ravel()
            L.junta(T, T[:, :2] / 2.4, np.column_stack([o, o + g, o + g + 1, o + 1]), "terra", .46 + ruido(T, 1.6, 73, 3) * .10)
            volta = np.concatenate([np.arange(g) * g, (g - 1) * g + np.arange(1, g), (g - 2 - np.arange(g - 1)) * g + g - 1, np.arange(g - 2, 0, -1)])
            B, e = T[volta], len(volta)
            baixo = B * [1, 1, 1] - [0, 0, 1] * (.75 + ruido(B, .6, 81, 3)[:, None] * .5)
            baixo[:, :2] = c + (baixo[:, :2] - c) * .72
            S = np.vstack([B, baixo, [[*c, z0 - 1.25]]])
            w = np.arange(e)
            uv = np.column_stack([np.concatenate([w * .3, w * .3, [0]]), np.concatenate([w * 0, w * 0 + .8, [1.4]])])
            L.junta(S, uv, np.column_stack([w, w + e, (w + 1) % e + e, (w + 1) % e]), "rocha", .26)
            L.junta(S[e:], uv[e:], np.column_stack([w, np.full(e, e), (w + 1) % e]), "rocha", .18)
            k += 1
    FUNDO["abre"] = True
    m.lugar("beira", 1.6, SUL - .1, z=0.0)
    m.lugar("outro_lado", 1.6, NORTE + .1, z=0.0)
    m.lugar("mae", 1.5, 102.3, z=.02)
    m.lugar("porta", LAR[0], LAR[1] - LAR[3] / 2, 1.2)


# ------------------------------------------------------------------ o oco, visto de dentro

def oco():
    """Um poço de casca e raiz, longe de tudo: ele está no fundo e a mãe aparece na boca."""
    M = m.parte("oco")
    x0, y0, z0, alto = 60.0, 50.0, 0.0, 8.4
    nu, nv = 150, 150
    a, h = np.meshgrid(np.linspace(0, 2 * np.pi, nu + 1), np.linspace(0, alto, nv), indexing="ij")
    a, h = a.ravel(), h.ravel()
    c, s = np.cos(a), np.sin(a)
    q = np.column_stack([c * 1.3, s * 1.3, h * .28])
    raio = 1.02 - .035 * h + .22 * suave(1.6, 0, h) + ruido(q, .55, 91, 4) * .20 + ruido(q * [4, 4, .8], .5, 92, 3) * .10 + .035 * np.sin(a * 11 + 1.2 * np.sin(h * .8))
    raio += .30 * suave(alto - .7, alto, h) ** 2                            # a boca se abre
    torce = .10 * np.sin(h * .55)
    P = np.column_stack([x0 + raio * c + torce, y0 + raio * s + .08 * np.cos(h * .5), z0 + h + suave(alto - .5, alto, h) * ruido(q, .4, 93, 3) * .35])
    i, j = np.meshgrid(np.arange(nu), np.arange(nv - 1), indexing="ij")
    k = (i * nv + j).ravel()
    M.junta(P, np.column_stack([a / (2 * np.pi) * 6, h / 1.05]), np.column_stack([k, k + 1, k + nv + 1, k + nv]), "casca", np.clip(.40 + ruido(q, .4, 94, 3) * .22, .1, .7))
    for t in range(17):                         # raízes que descem pela parede
        g, b = r.uniform(.022, .07), r.uniform(0, 6.28)
        pts = []
        for z in np.arange(alto - .1, r.uniform(1.0, 5.4), -.34):
            b += r.normal(0, .10)
            rr = 1.02 - .035 * z - .10 + r.normal(0, .025)
            pts.append((x0 + rr * np.cos(b) + .10 * np.sin(z * .55), y0 + rr * np.sin(b) + .08 * np.cos(z * .5), z0 + z))
        if len(pts) > 3:
            cano(M, pts, list(np.linspace(g, g * .3, len(pts))), "tronco", 7, .30, metros=.5, liso=3)
    m.lugar("oco", x0, y0, z=z0)
    m.lugar("boca", x0, y0, z=z0 + alto)


def lanterna():
    """A lanterna do menino: ferro batido, quatro arames em volta do vidro. O zero fica na alça, onde a mão segura."""
    x, y, z = 60.0, 40.0, 5.0
    M = m.movel("lanterna", (x, y, z))
    g = z - .300                                # a base fica 30 cm abaixo da mão
    torno(M, (x, y, g), [(.0, .0), (.062, .0), (.064, .008), (.058, .016), (.052, .040), (.036, .050), (.030, .052), (.0, .052)], "ferro", 22, .0, .50, metros=.3)
    torno(M, (x, y, g), [(.030, .168), (.046, .170), (.048, .178), (.034, .188), (.030, .206), (.038, .210), (.036, .218), (.016, .228), (.0, .230)], "ferro", 22, .0, .46, metros=.3)
    for k in range(4):
        a = .785 + k * 1.5708
        c, s = np.cos(a), np.sin(a)
        cano(M, [(x + .046 * c, y + .046 * s, g + .036), (x + .060 * c, y + .060 * s, g + .075), (x + .061 * c, y + .061 * s, g + .130), (x + .044 * c, y + .044 * s, g + .174)], .0032, "ferro", 6, .46, metros=.3, liso=4)
    for h in (.092, .126):
        a = np.linspace(0, 2 * np.pi, 25)
        cano(M, [(x + .0605 * np.cos(q), y + .0605 * np.sin(q), g + h) for q in a], .0024, "ferro", 6, .46, metros=.3, liso=1, fecha=False)
    a = np.linspace(-.35, np.pi + .35, 15)
    cano(M, [(x + .062 * np.cos(q), y, g + .200 + (.100 * np.sin(q) if np.sin(q) > 0 else .05 * np.sin(q))) for q in a], .0036, "ferro", 6, .50, metros=.3, liso=3)


casas()
rua()
abismo()
oco()
lanterna()
m.beira(["fuga"], pedras=80, calcada=90, raizes=0, troncos=1)
m.lugar("entrada", 0, -2)
if __name__ == "__main__":
    diz("peças prontas")
    m.grava({"denso": .62, "mato": .55, "capim": .7}, next((int(a) for a in sys.argv[1:] if a.isdigit()), 48))
