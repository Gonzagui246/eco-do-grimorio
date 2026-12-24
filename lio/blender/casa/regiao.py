"""Caixa para montar uma região ao ar livre: trilhas com altura, relevo, mata, plantas, rio e a gravação para o Godot.

Cada aldeia do vale é um arquivo pequeno que descreve caminhos, áreas e construções e chama `Mapa`.
As coordenadas são locais (x para leste, y para norte); o deslocamento `dx` só entra na gravação,
porque no jogo cada região mora num pedaço diferente do mundo.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import arredores as A
import base
import detalhes
from base import cano, pedra, prop, ruido, suave, Malha
from enxuga import enxuga
from saida import RAIZ, assa_juntas, diz, grava_cena, junta, prepara, primitivas, recebe_luz, suaviza, v2

PASSO = .21                 # metros entre pontos das curvas
CORES = {"nettle_plant": (.60, .66, .58), "mountainside": (.52, .56, .58), "namaqualand_cliff_01": (.42, .45, .47), "namaqualand_cliff_02": (.42, .45, .47), "rock_face_01": (.52, .55, .56),
         "rock_face_02": (.52, .55, .56), "boulder_01": (.56, .58, .58), "modular_wooden_pier_planks": (.55, .56, .56), "modular_wooden_pier_poles": (.52, .52, .52), "WoodenChair_01": (.42, .38, .34),
         "wooden_table_02": (.46, .42, .38), "wooden_bookshelf_worn": (.42, .38, .34), "book_encyclopedia_set_01_cover": (.42, .36, .32), "book_encyclopedia_set_01_paper": (.55, .50, .42),
         "wooden_barrels_01_barrel01": (.46, .46, .46)}


def linha(pts, passo=PASSO, voltas=120):
    """Curva lisa por pontos (x, y, h), com amostras a cada `passo`. Devolve n x 3."""
    p = np.asarray(pts, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[:, :2], axis=0), axis=1))])
    s = np.linspace(0, d[-1], max(9, int(d[-1] / passo)))
    q = np.column_stack([np.interp(s, d, p[:, i]) for i in range(3)])
    for _ in range(voltas):
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    return q


class Mapa(detalhes.Trilha):
    PONTA = 1

    def __init__(s, nome, dx, semente, caminhos, largura=1.75, larguras=None, areas=(), planos=(), baixadas=(), montes=(), rios=(), sem_mata=None, trilha_de=None, barro=(), relevo=None, sobe=1.0):
        """caminhos: {nome: [(x, y, h)…]}; areas: (x0, y0, x1, y1, raio) andáveis; planos: (cx, cy, a, b, ang, h[, borda]) chão reto;
        baixadas: (x, y, rx, ry, h) vales que só se veem; montes: (x, y, rx, ry, h) que se somam; rios: ([(x, y, h)…], largura);
        sem_mata(x, y) -> 0..1 tira árvores; barro: (x, y, raio) chão pisado; relevo(x, y, z, f, t) -> z ajuste final; sobe: quanto a mata sobe em volta."""
        s.nome, s.dx = nome, dx
        base.rng = s.r = A.r = np.random.default_rng(semente)
        s.semente = semente
        s.caminhos = {n: linha(p) for n, p in caminhos.items()}
        s.faixa, ini = {}, 0
        for n, c in s.caminhos.items():
            s.faixa[n] = (ini, ini + len(c))
            ini += len(c)
        tudo = np.concatenate(list(s.caminhos.values()))
        s.c, s.alturas = tudo[:, :2], tudo[:, 2]
        t = np.concatenate([np.gradient(c[:, :2], axis=0) for c in s.caminhos.values()])
        s.t = t / np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
        s.areas = list(areas)
        for n, c in s.caminhos.items():
            l = (larguras or {}).get(n, largura)
            if l > 0:
                k = list(range(0, len(c), 20))
                if k[-1] != len(c) - 1:
                    k.append(len(c) - 1)
                s.areas += [(*c[a, :2], *c[b, :2], l) for a, b in zip(k[:-1], k[1:])]
        s.trilha = np.concatenate([s.caminhos[n][:, :2] for n in (trilha_de or s.caminhos)])
        s.planos, s.baixadas, s.montes, s.barro, s._relevo, s.sobe = list(planos), list(baixadas), list(montes), list(barro), relevo, sobe
        s.rios = [(linha(p, .5, 40), w) for p, w in rios]
        s.sem_mata = sem_mata or (lambda x, y: np.zeros(len(x)))
        s.ramo, s.ocupa, s.aberto, s.moldes = A.ramo, [], [], None
        A.CURVA, A.AREA = s.trilha, s.areas
        A.TRILHA = s.trilha
        A.COL.clear()
        s.col, s.fora = A.col, A.fora
        s.Z = A.Z = lambda x, y: float(s.terreno(x, y)[0])
        s.partes, s.moveis, s.soltos, s.lugares, s.extras, s.bonecos, s.marcos = {}, {}, {}, {}, {}, [], []

    # -------------------------------------------------------------- medidas

    def ponto(s, nome, x=None, y=None):
        """Índice, na curva única, do ponto do caminho `nome` mais perto de (x, y)."""
        a, b = s.faixa[nome]
        c = s.c[a:b]
        d = (0 if x is None else (c[:, 0] - x) ** 2) + (0 if y is None else (c[:, 1] - y) ** 2)
        return a + int(np.argmin(d))

    def longe_riacho(s, x, y):
        x, y = np.asarray(x, float), np.asarray(y, float)
        m = np.full(len(x), 1e9)
        for c, w in s.rios:
            for i in range(len(c)):
                m = np.minimum(m, np.hypot(x - c[i, 0], y - c[i, 1]) - w / 2)
        return m

    @staticmethod
    def _plano(x, y, p):
        """Distância até um retângulo girado."""
        cx, cy, a, b, ang = p[:5]
        c, k = np.cos(ang), np.sin(ang)
        u, v = (x - cx) * c + (y - cy) * k, -(x - cx) * k + (y - cy) * c
        return np.hypot(np.maximum(np.abs(u) - a, 0), np.maximum(np.abs(v) - b, 0))

    def livre(s, x, y, folga):
        return any((x - a) ** 2 + (y - b) ** 2 < (c + folga) ** 2 for a, b, c in s.ocupa if c + folga > 0)

    def livres(s, x, y, folga):
        """Máscara: True onde nada está ocupando."""
        m = np.ones(len(x), bool)
        for a, b, c in s.ocupa:
            if c + folga > 0:
                m &= (x - a) ** 2 + (y - b) ** 2 >= (c + folga) ** 2
        return m

    def ocupa_caixa(s, cx, cy, w, d, ang=0.0, folga=.4):
        """Reserva o lugar de uma construção (retângulo coberto por círculos)."""
        c, k = np.cos(ang), np.sin(ang)
        r = min(w, d) / 2 + folga
        n = max(1, int(np.ceil(max(w, d) / (r * 1.1))))
        for i in range(n):
            u = (i + .5) / n - .5
            a, b = (u * (w - 0), 0) if w >= d else (0, u * d)
            s.ocupa.append((cx + a * c - b * k, cy + a * k + b * c, r * 1.12))

    # -------------------------------------------------------------- relevo

    def _nivel(s, x, y):
        h = np.empty(len(x))
        c, a = s.c[::5], s.alturas[::5]
        for i in range(0, len(x), 20000):
            q = slice(i, i + 20000)
            w = ((x[q, None] - c[:, 0]) ** 2 + (y[q, None] - c[:, 1]) ** 2 + 1.2) ** -2.4
            h[q] = (w * a).sum(1) / w.sum(1)
        return h

    def terreno(s, x, y):
        x, y = np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float))
        P = np.column_stack([x, y, x * 0]) + [s.semente * 13.7, 0, 0]
        f, t = s.fora(x, y), A.longe_trilha(x, y)
        z = s._nivel(x, y) + ruido(P, 3.4, 70, 3) * .15 + ruido(P, .5, 72, 2) * .022 - .07 * np.exp(-(t / .75) ** 2)
        z += s.sobe * (suave(.4, 6, f) * (1.0 + ruido(P, 6, 71, 2) * .9) + suave(8, 26, f) * 2.2 * (1 + ruido(P, 11, 74, 2) * .7))
        for cx, cy, rx, ry, h in s.montes:
            e = np.hypot((x - cx) / rx, (y - cy) / ry)
            z += h * (1 - suave(0, 1, e)) * suave(1.4, 9, f) * (1 + ruido(P, 5, 75, 3) * .30)
        for cx, cy, rx, ry, h in s.baixadas:
            e = np.hypot((x - cx) / rx, (y - cy) / ry) + ruido(P, 6, 76, 2) * .10
            k = (1 - suave(.72, 1.12, e)) * suave(.9, 4.2, f)
            z = z * (1 - k) + (h + ruido(P, 5, 77, 3) * .5) * k
        if s.rios:
            for c, w in s.rios:
                i = np.zeros(len(x), int)
                d = np.full(len(x), 1e9)
                for k in range(len(c)):
                    q = np.hypot(x - c[k, 0], y - c[k, 1])
                    i, d = np.where(q < d, k, i), np.minimum(d, q)
                d = d - w / 2 + ruido(P, 1.1, 78, 2) * .28
                k = 1 - suave(-.35, 1.7, d)
                z = z * (1 - k) + np.minimum(z, c[i, 2] - .55 - .35 * suave(0, -1.6, d) + ruido(P, .7, 79, 2) * .10) * k
        for p in s.planos:
            d = s._plano(x, y, p)
            z = z + (p[5] - z) * (1 - suave(.05, p[6] if len(p) > 6 else 1.6, d))
        if s._relevo:
            z = s._relevo(x, y, z, f, t)
        return z

    def chao(s):
        """O terreno em quadrados de 24 m, só até onde a névoa deixa ver."""
        q, lado, pecas = .42, 57, []
        L = q * lado
        a = np.array([(min(p[0], p[2]) - p[4], min(p[1], p[3]) - p[4], max(p[0], p[2]) + p[4], max(p[1], p[3]) + p[4]) for p in s.areas])
        x0, y0, x1, y1 = a[:, 0].min() - 36, a[:, 1].min() - 36, a[:, 2].max() + 36, a[:, 3].max() + 36
        vistas = [(b[0], b[1], max(b[2], b[3]) * 1.1) for b in s.baixadas]
        for i in range(int(np.floor(x0 / L)), int(np.ceil(x1 / L))):
            for j in range(int(np.floor(y0 / L)), int(np.ceil(y1 / L))):
                g = np.array([(i + u, j + v) for u in (0, .25, .5, .75, 1) for v in (0, .25, .5, .75, 1)]) * L
                if s.fora(g[:, 0], g[:, 1]).min() > 30 and not any(np.hypot(g[:, 0] - u, g[:, 1] - v).min() < r for u, v, r in vistas):
                    continue
                x, y = np.meshgrid(i * L + np.arange(lado + 1) * q, j * L + np.arange(lado + 1) * q, indexing="ij")
                x, y = x.ravel(), y.ravel()
                P = np.column_stack([x, y, s.terreno(x, y)])
                k, l = np.meshgrid(np.arange(lado), np.arange(lado), indexing="ij")
                o = (k * (lado + 1) + l).ravel()
                M = Malha()
                M.junta(P, P[:, :2] / 2.4, np.column_stack([o, o + lado + 1, o + lado + 2, o + 1]), "terra", .46 + ruido(P, 1.6, 73, 3) * .10)
                pecas.append(M.objeto("terreno_%d" % len(pecas)))
        return pecas

    def mistura(s, x, y):
        """Quanto o chão é barro pisado (0..1), gravado no canal R do terreno."""
        P = np.column_stack([x, y, x * 0])
        m = 1 - suave(.45, 1.15, A.longe_trilha(x, y) + ruido(P, .8, 75, 2) * .35)
        for cx, cy, a in s.barro:
            m = np.maximum(m, .92 * (1 - suave(a, a + 2.2, np.hypot(x - cx, y - cy) + ruido(P, 1.2, 77, 2) * 1.1)) * np.clip(.72 + ruido(P, 2.1, 80, 2) * .6, 0, 1))
        if s.rios:
            m = np.maximum(m, 1 - suave(.5, 1.8, s.longe_riacho(x, y) + ruido(P, .9, 306, 2) * .4))
        return m

    # -------------------------------------------------------------- mata

    def espalha(s, denso=1.0, mato=1.0, capim=1.0, ate=122.0):
        """Árvores de perto (malha), de longe (cartão), plantas e o mato que fecha os lados."""
        q = np.random.default_rng(s.semente + 88)
        n = 60000 + int(len(s.c) * 30)
        i = q.integers(0, len(s.areas), n)
        a = np.array(s.areas)[i]
        k = q.random(n)
        an, d = q.uniform(0, 2 * np.pi, n), a[:, 4] + 34 * np.sqrt(q.random(n))
        x, y = a[:, 0] + (a[:, 2] - a[:, 0]) * k + d * np.cos(an), a[:, 1] + (a[:, 3] - a[:, 1]) * k + d * np.sin(an)
        f = s.fora(x, y)
        ok = (f > .7) & (f < 33) & (q.random(n) > s.sem_mata(x, y)) & s.livres(x, y, .9)
        if s.rios:
            ok &= s.longe_riacho(x, y) > 1.1
        for p in s.planos:
            ok &= s._plano(x, y, p) > .8
        x, y, f = x[ok], y[ok], f[ok]
        celulas, perto, longe = {}, [], []
        for i in range(len(x)):
            md = (1.75 + min(f[i], 9) * .11) / denso
            c = (int(x[i] // 3), int(y[i] // 3))
            if any((a - x[i]) ** 2 + (b - y[i]) ** 2 < md * md for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in celulas.get((c[0] + u, c[1] + v), ())):
                continue
            celulas.setdefault(c, []).append((x[i], y[i]))
            if f[i] < 7.0:
                perto.append((x[i], y[i], 0, q.uniform(.75, 1.2), q.uniform(0, 6.28), int(q.integers(3))))
            else:
                longe.append((x[i], y[i], 0, q.uniform(9, 15), q.uniform(0, 3.14), int(q.integers(2))))
        perto, longe = np.array(perto), np.array(longe)
        perto[:, 2], longe[:, 2] = s.terreno(perto[:, 0], perto[:, 1]) - .05, s.terreno(longe[:, 0], longe[:, 1]) - .15
        arv = np.column_stack([perto[:, :3], perto[:, 3:5], perto[:, 5] + 100, np.full(len(perto), .5)])
        return perto, longe, np.concatenate([s._em_pe(s.plantas(q, capim)), s._em_pe(arv), s.fecha(q, perto, mato)])

    @staticmethod
    def _em_pe(l):
        """De x, y, z, tamanho, giro, molde e tinta para a linha de cópia, já nos eixos do Godot."""
        co, k, o, e = np.cos(l[:, 4]), np.sin(l[:, 4]), l[:, 0] * 0, l[:, 3]
        return np.column_stack([l[:, 5], l[:, 0], l[:, 2], -l[:, 1], co * e, o, -k * e, o, e, o, k * e, o, co * e, l[:, 6] / .5])

    @staticmethod
    def _deitado(p, cima, gira, e, molde, tinta):
        c = np.asarray(cima, float) / np.linalg.norm(cima)
        x = np.cross(c, [0, 0, 1.0] if abs(c[2]) < .9 else [1.0, 0, 0])
        x /= np.linalg.norm(x)
        x = x * np.cos(gira) + np.cross(c, x) * np.sin(gira)
        z = np.cross(x, c)
        e = np.broadcast_to(np.asarray(e, float), (3,))
        return [molde, *p, *(x * e[0]), *(c * e[1]), *(z * e[2]), tinta]

    def _limpa(s, x, y, folga=.1):
        ok = s.livres(x, y, folga)
        for c in A.COL:
            r = max(c[1][:2]) / 2 + .6
            if r < 6:
                ok &= np.hypot(x - c[0][0], y - c[0][1]) > r
        for a, b, c in s.aberto:
            ok &= np.hypot(x - a, y - b) > c
        for p in s.planos:
            ok &= s._plano(x, y, p) > .5
        if s.rios:
            ok &= s.longe_riacho(x, y) > 1.0
        return ok

    def fecha(s, q, arvores, mato):
        """O mato fecha dos dois lados e galhos com folhas se debruçam por cima (moldes 48 a 51)."""
        n, l = int(30000 * max(1, len(s.c) / 960)), []
        i = q.integers(0, len(s.areas), n)
        a = np.array(s.areas)[i]
        k, an, d = q.random(n), q.uniform(0, 2 * np.pi, n), a[:, 4] + q.uniform(.4, 3.6, n)
        x, y = a[:, 0] + (a[:, 2] - a[:, 0]) * k + d * np.cos(an), a[:, 1] + (a[:, 3] - a[:, 1]) * k + d * np.sin(an)
        f = s.fora(x, y)
        ok = (f > .55) & (f < 3.4) & (q.random(n) < mato) & (q.random(n) > s.sem_mata(x, y))
        x, y, f = x[ok], y[ok], f[ok]
        ok = s._limpa(x, y)
        x, y, f = x[ok], y[ok], f[ok]
        z, postos = s.terreno(x, y), {}
        for k in range(len(x)):
            c = (int(np.floor(x[k])), int(np.floor(y[k])))
            if any((a - x[k]) ** 2 + (b - y[k]) ** 2 < .95 for u in (-1, 0, 1) for v in (-1, 0, 1) for a, b in postos.get((c[0] + u, c[1] + v), ())):
                continue
            postos.setdefault(c, []).append((x[k], y[k]))
            e = np.interp(suave(.5, 2.2, f[k]), [0, 1], [.62, 1.55]) * q.uniform(.8, 1.25)
            inc = q.uniform(-.14, .14, 2)
            l.append(s._deitado((x[k], z[k] - .10, -y[k]), (inc[0], 1, inc[1]), q.uniform(0, 6.28), (e, e * q.uniform(.9, 1.25), e), 48 + q.integers(4), q.uniform(1.1, 1.9)))
        f = s.fora(arvores[:, 0], arvores[:, 1])
        for (x_, y_, z_, *_), f_ in zip(arvores, f):
            if not 0 < f_ < 2.6 or q.random() > mato or q.random() < s.sem_mata(np.array([x_]), np.array([y_]))[0]:
                continue
            rumo = s.c[np.hypot(*(s.c - [x_, y_]).T).argmin()] - [x_, y_]
            for _ in range(4):
                a = np.arctan2(rumo[1], rumo[0]) + q.uniform(-.9, .9)
                l.append(s._deitado((x_, z_ + q.uniform(2.7, 4.6), -y_), (np.cos(a), q.uniform(-.10, .28), -np.sin(a)), q.uniform(0, 6.28), q.uniform(1.0, 1.55), 48 + q.integers(4), q.uniform(1.1, 1.9)))
        return np.array(l, float).reshape(-1, 14)

    def plantas(s, q, capim=1.0):
        """Linhas x, y, z, tamanho, giro, molde e tinta. Moldes 0 a 39: os de arredores.py."""
        esc = len(s.c) / 960
        n = int(150000 * esc)
        i = q.integers(0, len(s.areas), n)
        a = np.array(s.areas)[i]
        k, an, d = q.random(n), q.uniform(0, 2 * np.pi, n), (a[:, 4] + 5) * np.sqrt(q.random(n))
        x, y = a[:, 0] + (a[:, 2] - a[:, 0]) * k + d * np.cos(an), a[:, 1] + (a[:, 3] - a[:, 1]) * k + d * np.sin(an)
        f, t = s.fora(x, y), s.mistura(x, y)
        P = np.column_stack([x, y, x * 0])
        livre = (f < 5.5) & s.livres(x, y, -.35)
        piso = np.zeros(n, bool)
        for p in s.planos:
            piso |= s._plano(x, y, p) < .1
        if s.rios:
            livre &= s.longe_riacho(x, y) > .3
        linhas = []

        def poe(m, quantos, tipo, tam, tinta=(.34, .5)):
            k = q.permutation(np.flatnonzero(m))[:int(quantos * esc)]
            w = len(k)
            linhas.append(np.column_stack([x[k], y[k], s.terreno(x[k], y[k]) - .02, q.uniform(*tam, w), q.uniform(0, 6.28, w), tipo * 4 + q.integers(0, 4, w), q.uniform(*tinta, w)]))
        limpo = (t < .25) | (q.random(n) < .03)
        mata = livre & limpo & (ruido(P, 1.6, 90, 2) > q.uniform(-.55, .25, n)) & ~piso
        chao = livre & ~piso
        poe(mata, 17000 * capim, 0, (1.2, 2.5))
        poe(mata & (f > -.3), 2600 * capim, 1, (.7, 1.25))
        poe(mata & (f > .3), 260, 2, (.5, .95))
        poe(mata & (f > -.6), 1500 * capim, 3, (1.8, 3.4))
        poe(chao & (t < .3), 1900 * capim, 4, (.7, 1.25), (.36, .5))
        poe(chao & (t < .35), 1500 * capim, 5, (.8, 1.7), (.36, .5))
        poe(chao, 3400, 6, (.35, 1.5), (.36, .5))
        poe(chao & (t < .75), 1500, 7, (.45, 1.0), (.36, .5))
        poe(chao, 4200, 8, (.8, 1.5), (.36, .5))
        poe(chao & (t < .3) & (f > -.8), 420, 9, (.8, 1.7), (.36, .5))
        poe(piso & livre & (ruido(P, 1.1, 93, 2) > .22), 700, 0, (.40, 1.0))
        return np.concatenate(linhas)

    # -------------------------------------------------------------- beira do caminho

    def beira(s, nomes, pedras=120, calcada=0, raizes=0, troncos=0):
        """Pedras, lajes velhas, raízes e troncos ao longo dos caminhos `nomes`."""
        M, r = s.parte("trilha"), s.r
        k = np.concatenate([np.arange(*s.faixa[n]) for n in nomes])
        moldes = ["rock_moss_set_02_rock%02d" % q for q in (8, 9, 10, 11, 12, 13)]
        um = lambda v: np.array([v])

        def cabe(x, y, f0, f1, folga=.2):
            f = s.fora(um(x), um(y))[0]
            return f0 < f < f1 and s._limpa(um(x), um(y), folga)[0]
        n = v = 0
        while n < calcada and v < 9000:
            v += 1
            i = int(r.choice(k))
            x, y = s.lado(i, r.normal(0, .52))
            if ruido(np.array([[i * .11, 0, 0.0]]), 3.2, 61, 2)[0] < r.uniform(-.5, .35) - .2 or not s.livres(um(x), um(y), -.3)[0]:
                continue
            w, an, q = r.uniform(.24, .60), r.uniform(0, 3.1), r.normal(0, .06, 2)
            e = np.array([[np.cos(an), np.sin(an), q[0]], [-np.sin(an), np.cos(an), q[1]], [0, 0, 1.0]])
            pedra(M, (x, y, s.Z(x, y) - .035 + r.uniform(-.012, .012)), (w * r.uniform(1.0, 1.5), w, .13), eixo=e, n=5, redondo=.2, bruto=.12, lascas=5, mat="laje", metros=.8, tinta=r.uniform(.27, .39))
            n += 1
        n = v = 0
        while n < pedras and v < 9000:
            v += 1
            x, y = s.lado(int(r.choice(k)), r.choice([-1, 1]) * r.uniform(2.0, 6.0))
            if cabe(x, y, .45, 5):
                prop("rock_moss_set_02", (x, y, s.Z(x, y) - .22), (0, 0, r.uniform(0, 6.2)), r.uniform(.5, 1.35), partes=[moldes[n % 6]], tris=1100, tinta=r.uniform(.34, .46), obj="fora")
                n += 1
        n = v = 0
        while n < pedras and v < 9000:
            v += 1
            x, y = s.lado(int(r.choice(k)), r.choice([-1, 1]) * r.uniform(1.15, 2.3))
            if cabe(x, y, -1.0, 3):
                prop("rock_moss_set_01", (x, y, s.Z(x, y) - .05), (r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(0, 6.2)), r.uniform(.10, .30), partes=["rock_moss_set_01_" + ("rock03", "rock06", "rock01", "rock04")[n % 4]],
                     tris=500, tinta=r.uniform(.34, .46), obj="fora")
                n += 1
        n = v = 0
        while n < raizes and v < 999:
            v += 1
            x, y = s.lado(int(r.choice(k)), r.uniform(-.9, .9))
            if s._limpa(um(x), um(y), .5)[0]:
                prop("pine_roots", (x, y, s.Z(x, y) - .055), (0, 0, r.uniform(0, 6.2)), r.uniform(.75, .95), partes=["pine_roots_" + "ab"[n % 2]], tris=3600, tinta=.36, obj="fora")
                n += 1
        n = v = 0
        while n < troncos and v < 999:
            v += 1
            x, y = s.lado(int(r.choice(k)), r.choice([-1, 1]) * r.uniform(3.0, 4.2))
            if cabe(x, y, .9, 4, 1.2):
                e, g = r.uniform(.85, 1.1), r.uniform(0, 3.1)
                prop("dead_tree_trunk", (x, y, s.Z(x, y) - .03), (0, 0, g), e, tris=3500, tinta=.42, obj="fora")
                s.col(x, y, s.Z(x, y) - .3, s.Z(x, y) + .45, 2.6 * e, .5, g)
                n += 1

    # -------------------------------------------------------------- gravação

    def parte(s, nome):
        return s.partes.setdefault(nome, Malha())

    def movel(s, nome, origem):
        """Peça que se mexe no jogo: vira um nó `movel_<nome>` com o zero em `origem`."""
        M = Malha()
        s.moveis[nome] = (M, tuple(float(v) for v in origem))
        return M

    def bau(s, nome, x, y, ang=0.0, z=None, escala=.9, tinta=.44, col=True):
        """Baú que abre: o corpo fica no cenário e a tampa vira o nó `movel_tampa_<nome>`, com a dobradiça no zero."""
        z = s.Z(x, y) - .02 if z is None else z
        prop("treasure_chest", (x, y, z), (0, 0, ang), escala, partes=["treasure_chest_bottom", "treasure_chest_handle_left", "treasure_chest_handle_right"], tris=3600, base=None, tinta=tinta, obj="fora")
        o = prop("treasure_chest", (x, y, z), (0, 0, ang), escala, partes=["treasure_chest_lid"], tris=2400, base=None, tinta=tinta, obj="fora")
        o.name = "movel_tampa_" + nome
        v = .26 * escala
        s.soltos[o.name] = (o, (x - np.sin(ang) * v, y + np.cos(ang) * v, z + .42 * escala))
        if col:
            s.col(x, y, z - .3, z + .66 * escala, 1.05 * escala, .66 * escala, ang)
        s.marca("baus", x, y, z, nome, ang, h=.45)
        s.ocupa.append((x, y, .9))

    def lugar(s, nome, x, y, h=0.0, z=None):
        s.lugares[nome] = (x, y, (s.Z(x, y) if z is None else z) + h)

    def marca(s, lista, x, y, z=None, *mais, h=0.0):
        """Acrescenta um ponto a uma lista que o Godot lê (fogos, lampioes, baus…): [x, y, z, …]."""
        s.extras.setdefault(lista, []).append(((x, y, (s.Z(x, y) if z is None else z) + h), mais))

    def _fatias(s, nome, M):
        r_, ini = {}, 0
        for v, uv, t, f, m in zip(M.v, M.uv, M.t, M.f, M.m):
            if not len(f) or np.isnan(v).any():
                if len(f):
                    diz("peça com número inválido em", nome, M.mats[m[0]], np.nanmean(v, 0))
                ini += len(v)
                continue
            c = v.mean(0)
            r_.setdefault("%s_%d_%d" % (nome, int((c[0] + 480) // 24), int((c[1] + 480) // 24)), Malha()).junta(v, uv, f - ini, M.mats[m[0]], t)
            ini += len(v)
        return r_

    def _soltos(s, obs):
        grupos = {}
        for o in obs:
            n = len(o.data.vertices)
            p = np.zeros(n * 3, np.float32)
            o.data.vertices.foreach_get("co", p)
            c = p.reshape(-1, 3).mean(0)
            grande = any(q in o.name for q in ("mountainside", "cliff", "rock_face", "castle", "fort"))
            grupos.setdefault("%s_%d_%d" % ("montanha" if grande else "escaneados", int((c[0] + 480) // 24), int((c[1] + 480) // 24)), []).append(o)
        return [junta(l, n) for n, l in sorted(grupos.items())]

    def grava(s, copias_de=None, amostras=48, cores=None, escuro=lambda x, y: 1.0, luz=1.0, tambem=()):
        """Monta tudo, calcula a luz por vértice e grava <nome>.glb, .json e copias.dat. copias_de: argumentos de `espalha`."""
        dx = s.dx
        mv = lambda p: v2((p[0] + dx, p[1], p[2]))
        faixas = s.chao()
        diz("terreno", len(faixas), "pedaços", sum(len(o.data.vertices) for o in faixas))
        feitas = [m.objeto(n) for nome, M in s.partes.items() for n, m in sorted(s._fatias(nome, M).items())]
        mexe, origens = [], {}
        for n, (M, o) in s.moveis.items():
            mexe.append(M.objeto("movel_" + n))
            origens["movel_" + n] = mv(o)
        for n, (o, q) in s.soltos.items():
            mexe.append(o)
            origens[n] = mv(q)
        bonecos = []
        for k, (x, y, e, olha) in enumerate(s.bonecos):
            M = Malha()
            A.boneco(M, x, y, e, olha=olha)
            bonecos.append(M.objeto("boneco_%d" % k))
            origens["boneco_%d" % k] = mv((x, y, s.Z(x, y)))
        soltos = s._soltos([o for o in bpy.data.objects if o.type == "MESH" and o not in faixas + feitas + mexe + bonecos])
        alvo = faixas + feitas + soltos + mexe + bonecos
        diz("montado", len(alvo), "peças", sum(len(o.data.vertices) for o in alvo), "vértices")
        perto, longe, copias = s.espalha(**(copias_de or {}))
        diz(len(perto), "árvores", len(longe), "ao longe", len(copias), "cópias")
        prepara()
        recebe_luz(alvo)
        G = assa_juntas(alvo, [], .5, {"DIRECT", "INDIRECT"}, amostras)
        diz("céu")
        g = {}
        for o in alvo:
            n = len(o.data.vertices)
            p = np.zeros(n * 3, np.float32)
            o.data.vertices.foreach_get("co", p)
            p = p.reshape(-1, 3).astype(float)
            f = s.fora(p[:, 0], p[:, 1])
            mata = 1 - .45 * suave(-1.0, 3.0, f) * (1 - .8 * s.sem_mata(p[:, 0], p[:, 1]))
            l = {"R": np.zeros(n), "G": np.minimum(suaviza(o, G[o.name]) * mata * .48 * luz, .24), "B": np.zeros(n)}
            if o.name.startswith("terreno"):
                l["R"] = s.mistura(p[:, 0], p[:, 1]) ** 3
            co = p.copy()
            co[:, 0] += dx
            o.data.vertices.foreach_set("co", co.astype(np.float32).ravel())
            o.data.update()
            g[o.name] = primitivas(o, l)
        moldes = s.moldes() if s.moldes else []           # plantas que só esta região tem: nome planta_N, na origem
        for o in moldes:
            n = len(o.data.vertices)
            p = np.zeros(n * 3, np.float32)
            o.data.vertices.foreach_get("co", p)
            g[o.name] = primitivas(o, {"R": np.zeros(n), "G": .42 * (.45 + .55 * suave(0, .6, p.reshape(-1, 3)[:, 2])) * .48, "B": np.zeros(n)})
        pasta = os.path.join(RAIZ, s.nome)
        os.makedirs(pasta, exist_ok=True)
        copias[:, 1] += dx
        grupos = s._grava_copias(pasta, copias)
        troncos = perto[s.fora(perto[:, 0], perto[:, 1]) < 3.0]
        f = lambda q: [round(float(v), 3) for v in q]
        extras = {n: [f(mv(p)) + [f(v) if isinstance(v, (tuple, list, np.ndarray)) else v if isinstance(v, str) else round(float(v), 3) for v in m] for p, m in l] for n, l in s.extras.items()}
        principal = next(iter(s.caminhos.values()))
        grava_cena(s.nome, g, alvo + moldes, {
            "area": [f((a + dx, -b, c + dx, -d, r)) for a, b, c, d, r in s.areas], "curva": [f(mv(c)) for c in principal[::8]],
            "caminhos": {n: [f(mv(c)) for c in l[::8]] for n, l in s.caminhos.items()},
            "copias": grupos, "troncos": [[*mv(c[:3]), round(.24 * float(c[3]), 3)] for c in troncos],
            "pinheiros": [[*mv(p[:3]), round(p[3], 2), round(p[4], 2), int(p[5])] for p in longe],
            "caixas": [[*f(mv(c[0])), *f((c[1][0], c[1][2], c[1][1])), round(float(c[2]), 4), round(float(c[3]) if len(c) > 3 else 0.0, 4)] for c in A.COL],
            "rios": [{"pontos": [f(mv(q)) for q in c], "largura": w} for c, w in s.rios],
            "bonecos": [origens["boneco_%d" % k] + [b[2]] for k, b in enumerate(s.bonecos)],
            "lugares": {n: f(mv(p)) for n, p in s.lugares.items()}, "extras": extras},
            origens, ("trilha", *tambem), {**CORES, **(cores or {})})
        enxuga(os.path.join(pasta, s.nome + ".glb"))

    @staticmethod
    def _grava_copias(pasta, l):
        """Agrupa as cópias por molde e quadrado do mapa, na ordem que o MultiMesh do Godot lê direto (12 números de posição e 4 de cor)."""
        lado = np.where(l[:, 0] >= 100, 16.0, 8.0)
        c = np.floor(l[:, [1, 3]] / lado[:, None]).astype(int)
        o = np.lexsort((np.random.default_rng(3).random(len(l)), c[:, 1], c[:, 0], l[:, 0]))
        l, c, lado = l[o], c[o], lado[o]
        meio = (c + .5) * lado[:, None]
        m = np.ones((len(l), 16), np.float32)
        for k in range(3):
            m[:, k * 4:k * 4 + 3] = l[:, [4 + k, 7 + k, 10 + k]]
        m[:, 3], m[:, 7], m[:, 11], m[:, 15] = l[:, 1] - meio[:, 0], l[:, 2], l[:, 3] - meio[:, 1], l[:, 13]
        m.astype("<f4").tofile(os.path.join(pasta, "copias.dat"))
        _, ini, n = np.unique(np.column_stack([l[:, 0], c]), axis=0, return_index=True, return_counts=True)
        return [[int(l[i, 0]), float(meio[i, 0]), float(meio[i, 1]), int(k)] for i, k in sorted(zip(ini, n))]
