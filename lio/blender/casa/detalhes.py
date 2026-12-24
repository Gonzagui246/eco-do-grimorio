"""O que se encontra pela trilha: portão caído, árvores antigas, barrancos com raízes, marco com velas, riacho com ponte,
carroça quebrada, cercas e amuletos nos galhos. Também espalha pedras, gravetos, folhas e cogumelos que o Godot repete.

arredores.py chama `Trilha(curva, fora, Z, col)`; as posições são dadas pelo ponto da curva (0 a 399) e pela distância até ela.
"""
import numpy as np

import base
from base import Malha, cano, eixos, material, peca, pedra, prop, ruido, suave

r = np.random.default_rng(212)
PONTE = 274                         # onde o riacho cruza a trilha
AGUA = -.44                         # altura da água
# ponto da curva, lado (+ esquerda, - direita) em metros, tamanho, tem agulhas
ANTIGAS = [(100, 3.1, 1.0, 1), (152, -2.75, .92, 1), (174, 2.7, 1.1, 0), (221, -3.0, 1.0, 1), (249, 2.9, .85, 1),
           (302, -2.9, 1.05, 1), (320, 2.75, .9, 0), (352, 2.9, 1.1, 1), (367, -3.0, .95, 1)]


class Trilha:
    PONTA = 2                   # alisamento dos galhos mais finos

    def __init__(self, curva, fora):
        self.c, self.fora = curva, fora
        self.Z = self.col = None
        t = np.gradient(curva, axis=0)
        self.t = t / np.linalg.norm(t, axis=1, keepdims=True)
        p, t = curva[PONTE], self.t[PONTE]
        n = np.array([-t[1], t[0]])
        s = np.linspace(-26, 26, 105)
        self.riacho = p + s[:, None] * n + (1.5 * np.sin(s * .33) * suave(1.5, 6, np.abs(s)))[:, None] * t
        self.ocupa = [(*self.lado(i, d), 1.5 * e) for i, d, e, _ in ANTIGAS]

    def lado(self, i, d):
        t = self.t[i]
        return self.c[i] + d * np.array([-t[1], t[0]])

    def longe_riacho(self, x, y):
        a, b = self.riacho[:-1], self.riacho[1:]
        if len(x) < 9:
            d = b - a
            k = np.clip(((x[:, None] - a[:, 0]) * d[:, 0] + (y[:, None] - a[:, 1]) * d[:, 1]) / (d ** 2).sum(1), 0, 1)
            return np.hypot(x[:, None] - a[:, 0] - k * d[:, 0], y[:, None] - a[:, 1] - k * d[:, 1]).min(1)
        m = np.full(len(x), 1e9)
        for p, q in zip(a, b):
            d = q - p
            k = np.clip(((x - p[0]) * d[0] + (y - p[1]) * d[1]) / (d @ d), 0, 1)
            m = np.minimum(m, np.hypot(x - p[0] - k * d[0], y - p[1] - k * d[1]))
        return m

    def relevo(self, x, y, z, t, f):
        """Barrancos dos dois lados da trilha e o leito do riacho."""
        P = np.column_stack([x, y, x * 0])
        w = suave(21.5, 23.2, y) * (1 - suave(26.0, 27.6, y)) + .8 * suave(43.4, 44.6, y) * (1 - suave(46.6, 48.2, y))
        z = z + w * .50 * suave(.95, 1.9, t + ruido(P, .9, 171, 2) * .25) * (1 - suave(3.0, 5.0, f)) * (.85 + .3 * ruido(P, 1.1, 172, 2))
        d = self.longe_riacho(x, y) + ruido(P, .8, 173, 2) * .16
        larg = 1.9 + .22 * np.clip(f, 0, 8)
        k = 1 - suave(.55, larg, d)
        return z * (1 - k) + k * (AGUA - .20 + ruido(P, .5, 174, 2) * .07)

    # -------------------------------------------------------------- peças

    def monta(self, Z, col):
        """Devolve a malha com tudo que é modelado; os objetos escaneados entram soltos na cena."""
        self.Z, self.col = Z, col
        M = Malha()
        for k, (i, d, e, folhas) in enumerate(ANTIGAS):
            self.antiga(M, *self.lado(i, d), e, k, folhas, self.c[i])
        self.portao(M)
        self.lajes(M)
        self.marco(M)
        self.ponte(M)
        self.carroca(M)
        self.cercas(M)
        self.amuletos(M)
        self.escaneados()
        return M

    def antiga(self, M, cx, cy, e, k, folhas, olha):
        """Árvore velha, com raízes grossas que descem até a trilha."""
        g = self.Z(cx, cy)
        alto = 11.5 * e if folhas else 8.2 * e
        na, nz = 60, 54
        a = np.linspace(0, 2 * np.pi, na + 1)
        z = np.linspace(0, 1, nz + 1) ** 1.45 * alto - .4
        A, H = (v.ravel() for v in np.meshgrid(a, z, indexing="ij"))
        C = np.column_stack([np.cos(A), np.sin(A), H * .22 + k * 9.1])
        rumo = np.arctan2(olha[1] - cy, olha[0] - cx)
        R = e * (.60 * (1 - np.clip(H / alto, 0, 1) ** 1.2 * .80))
        nerv = .5 + .5 * np.cos(A * 6 + k + .8 * np.sin(A * 2 + k))
        R += e * (.95 * np.exp(-np.maximum(H + .15, 0) / .38) * nerv ** 1.6 + .16 * np.exp(-np.maximum(H, 0) / 1.4) * nerv)
        R += ruido(C, .55, 141 + k, 3) * .13 * e + ruido(np.column_stack([C[:, :2] * 3.2, H * .35]), .35, 142 + k, 2) * .06
        inc = r.uniform(-.05, .05, 2)
        eixo = lambda h: np.array([inc[0] * h + .10 * h * np.sin(h * .4 + k) * .4, inc[1] * h])
        x = cx + R * np.cos(A) + inc[0] * H + .04 * H * np.sin(H * .4 + k)
        y = cy + R * np.sin(A) + inc[1] * H
        zz = g + H
        if not folhas:                # topo quebrado por raio
            zz = zz - suave(.80 * alto, .95 * alto, H) * (.5 + .5 * ruido(np.column_stack([np.cos(A), np.sin(A), A * 0]) * 2, .4, 144 + k, 2)) * 1.9
        i, j = np.meshgrid(np.arange(na), np.arange(nz), indexing="ij")
        Q = (i * (nz + 1) + j).ravel()
        P = np.column_stack([x, y, zz])
        M.junta(P, np.column_stack([A / (2 * np.pi) * 3, H / 1.6]), np.column_stack([Q, Q + nz + 1, Q + nz + 2, Q + 1]), "carvalho", .40 + ruido(P, .5, 145, 2) * .10)
        for b in np.linspace(0, 6.283, 8)[:-1] + r.uniform(0, .8):
            perto = np.cos(b - rumo)
            c = e * (2.1 + .7 * perto) * r.uniform(.8, 1.15)
            pts = []
            for q in np.linspace(.55 * e, c, 8):
                w = b + .30 * np.sin(q * 2.2 + b * 3)
                X, Y = cx + q * np.cos(w), cy + q * np.sin(w)
                pts.append((X, Y, self.Z(X, Y) + e * .20 * (1 - (q - .55 * e) / (c - .55 * e)) - .035 + .03 * np.sin(q * 5 + b)))
            cano(M, pts, np.array([.21, .18, .145, .115, .09, .07, .05, .025]) * e, "carvalho", 9, .38, metros=.8, trança=.08, liso=3)
        for n in range(6):
            h = alto * r.uniform(.36, .80)
            o = np.array([cx + eixo(h)[0], cy + eixo(h)[1], g + h])
            self.galho(M, o, r.uniform(0, 6.28), r.uniform(.2, .9), e * r.uniform(1.8, 3.4), .15 * e, 2)
        # galho baixo que se debruça sobre a trilha
        o = np.array([cx, cy, g + 3.55 * e + .3])
        self.galho(M, o, rumo + r.uniform(-.35, .35), .18, 3.7, .17 * e, 2)
        if folhas:
            h = alto * .45
            while h < alto * .97:
                t = (h - alto * .45) / (alto * .55)
                for b in np.arange(5) * 1.257 + h * 2.1:
                    c = (1 - t) ** .7 * 2.9 * e * r.uniform(.75, 1.1) + .5
                    self.ramo(M, np.array([cx + eixo(h)[0], cy + eixo(h)[1], g + h]), b + r.uniform(-.3, .3), c, c * .66, -.15 - .25 * (1 - t) + .5 * t, int(r.integers(2)))
                h += .42 + .30 * (1 - t)
        for q in range(3):
            self.col(cx, cy, g - .5, g + 4, 1.35 * e, .78 * e, q * np.pi / 3)

    def galho(self, M, o, an, sobe, c, rr, nivel):
        k = 7
        p, d = [o], np.array([np.cos(an) * np.cos(sobe), np.sin(an) * np.cos(sobe), np.sin(sobe)])
        for _ in range(k - 1):
            d = d + r.normal(0, .17, 3) + [0, 0, .03]
            d /= np.linalg.norm(d)
            p.append(p[-1] + d * c / (k - 1))
        cano(M, p, np.linspace(rr, rr * .22, k), "carvalho", 8 if nivel > 1 else 5, .36, metros=.8, trança=.05, liso=2 if nivel else self.PONTA)
        if nivel:
            for i in (2, 3, 4, 5):
                self.galho(M, np.array(p[i]), an + r.choice([-1, 1]) * r.uniform(.5, 1.1), sobe + r.uniform(-.35, .35), c * r.uniform(.32, .5), rr * .42 * (1 - i * .08), nivel - 1)

    def portao(self, M):
        """A entrada do antigo povoado: dois mourões, travessa e a placa presa por uma corda só."""
        i = 77
        t = self.t[i]
        tp = []
        for s, alto, inc in ((1, 2.75, .10), (-1, 2.68, -.06)):
            x, y = self.lado(i, s * 1.62)
            g = self.Z(x, y)
            topo = np.array([x + inc * t[0] + .04 * s, y + inc * t[1], g + alto])
            peca(M, (x, y, g - .4), topo, .23, .21, chanfro=.035, bruto=.016, torto=.03, tinta=.36, quebra=(0, .10))
            self.col(x, y, g - .4, g + alto, .3, .3)
            tp.append(topo)
            for k in range(13):       # pedras que calçam o pé
                a, q = r.uniform(0, 6.28), r.uniform(.18, .46)
                w = r.uniform(.17, .32)
                pedra(M, (x + q * np.cos(a), y + q * np.sin(a), g + r.uniform(.0, .22) * (1 - q)), (w * 1.3, w, w * .8), n=5, bruto=.09, lascas=8, mat="entulho", tinta=r.uniform(.32, .44))
        a, b = tp
        d = (b - a) / np.linalg.norm(b - a)
        a, b = a - d * .42 - [0, 0, .16], b + d * .50 - [0, 0, .13]
        peca(M, a, b, .20, .17, chanfro=.03, bruto=.016, torto=.04, tinta=.35, quebra=(.12, .16))
        for s, q in ((1, tp[0]), (-1, tp[1])):          # mãos-francesas
            u = d * s
            peca(M, q + u * .04 - [0, 0, .75], q + u * .55 - [0, 0, .24], .10, .09, chanfro=.018, bruto=.01, tinta=.36)
        # placa: uma corda arrebentou
        m = a * .5 + b * .5
        u = np.array([d[0] * np.cos(.42), d[1] * np.cos(.42), -np.sin(.42)])
        o = m - d * .40 - [0, 0, .34]
        for w in (0, .155, .31):
            v = np.array([d[0] * -np.sin(.42), d[1] * -np.sin(.42), -np.cos(.42)])
            peca(M, o + v * w, o + v * w + u * r.uniform(.84, .92), .15, .03, "tabuas", cima=np.cross(u, v), chanfro=.006, bruto=.006, tinta=.34, quebra=(.03, .06), ny=1)
        cano(M, [m - d * .36 - [0, 0, .05], m - d * .37 - [0, 0, .2], o + u * .04], .010, "cordame", 6, .34, trança=.18, liso=2)
        cano(M, [m + d * .40 - [0, 0, .05], m + d * .42 - [0, 0, .22], m + d * .41 - [0, 0, .44]], .010, "cordame", 6, .34, trança=.18, liso=2)
        # muro baixo desmoronado para o lado do carvalho
        p = self.lado(i, -1.9)
        for k in range(46):
            q = r.uniform(0, 3.4)
            x, y = p + q * np.array([.93, -.20]) + r.normal(0, .16, 2)
            w = r.uniform(.2, .42)
            an = r.uniform(0, 3)
            pedra(M, (x, y, self.Z(x, y) + r.uniform(0, .52) * (1 - q / 4.2)), (w * 1.35, w, w * .72), eixo=np.array([[np.cos(an), np.sin(an), 0], [-np.sin(an), np.cos(an), 0], [0, 0, 1.0]]), n=5, bruto=.09, lascas=8, mat="entulho", tinta=r.uniform(.32, .46))

    def lajes(self, M):
        """Pedras chatas afundadas na terra: sobras do calçamento antigo."""
        n = 0
        while n < 150:
            i = int(r.integers(24, 396))
            if abs(i - PONTE) < 18 or ruido(np.array([[i * .143, 0, 0.0]]), 3.2, 61, 2)[0] < r.uniform(-.5, .35):
                continue
            x, y = self.lado(i, r.normal(0, .52))
            w = r.uniform(.24, .60)
            an = r.uniform(0, 3.1)
            q = r.normal(0, .06, 2)
            e = np.array([[np.cos(an), np.sin(an), q[0]], [-np.sin(an), np.cos(an), q[1]], [0, 0, 1.0]])
            pedra(M, (x, y, self.Z(x, y) - .035 + r.uniform(-.012, .012)), (w * r.uniform(1.0, 1.5), w, .13), eixo=e, n=7, redondo=.2, bruto=.12, lascas=5, mat="laje", metros=.8, tinta=r.uniform(.34, .48))
            n += 1

    def marco(self, M):
        """Marco de pedra na encruzilhada, com um nicho e velas que alguém deixou há muito tempo."""
        x, y = -8.35, 33.25
        g = self.Z(x, y)
        an = np.arctan2(31.0 - y, -6.4 - x)
        c, s = np.cos(an), np.sin(an)
        E = np.array([[c, s, 0], [-s, c, 0], [0, 0, 1.0]])
        p = lambda a, b, z: np.array([x, y, g + z]) + E[0] * a + E[1] * b
        for a, b, z, w in ((0, 0, .02, (.92, 1.02, .30)), (.02, .01, .25, (.70, .80, .24)), (-.02, 0, .46, (.58, .66, .24)), (-.04, 0, .68, (.55, .62, .22)),
                           (-.05, -.24, .90, (.44, .15, .28)), (-.05, .24, .90, (.44, .15, .28)), (-.22, 0, .90, (.12, .40, .28)), (-.02, 0, 1.10, (.66, .78, .13)), (-.03, .01, 1.22, (.42, .50, .14)), (-.03, .02, 1.36, (.20, .22, .17))):
            pedra(M, p(a, b, z), w, eixo=E, n=9, redondo=.2, bruto=.07, lascas=9, mat="entulho", metros=.8, tinta=r.uniform(.36, .44))
        for a, b, h in ((.10, -.10, .10), (.02, -.02, .06), (.13, .07, .075), (.30, .20, .05)):
            z = .795 if a < .2 else .58
            base.torno(M, p(a, b, z), [(.030, 0), (.026, .01), (.020, h * .5), (.020, h), (.008, h + .002), (.001, h - .004)], "cera", 12, torto=.12, tinta=.40)
        prop("wooden_bowl_01", p(.40, -.12, .13), (0, .1, .3), .9, tris=900, tinta=.36, obj="fora")
        self.col(x, y, g - .3, g + 1.3, .8, .9, an)
        for _ in range(16):
            a, q = r.uniform(0, 6.28), r.uniform(.55, 1.3)
            w = r.uniform(.10, .24)
            X, Y = x + q * np.cos(a), y + q * np.sin(a)
            pedra(M, (X, Y, self.Z(X, Y) + .01), (w * 1.3, w, w * .7), n=5, bruto=.1, lascas=8, mat="entulho", tinta=r.uniform(.34, .44))
        self.ocupa.append((x, y, 1.0))

    def ponte(self, M):
        """Ponte de toras e tábuas gastas sobre o riacho."""
        p, t = self.c[PONTE], self.t[PONTE]
        n = np.array([-t[1], t[0]])
        c = 2.45
        za, zb = (self.Z(*(p + t * s * c)) + .045 for s in (-1, 1))
        q = lambda a, b, z=0.0: np.array([*(p + t * a + n * b), za + (zb - za) * (a / (2 * c) + .5) + z])
        for b in (-.52, .50):
            cano(M, [q(-c - .25, b, -.17), q(0, b, -.15), q(c + .25, b, -.17)], [.105, .115, .10], "tronco", 12, .36, metros=.7, liso=4)
        a = -c
        k = 0
        while a < c:
            w = r.uniform(.16, .235)
            if k != 13:
                b0, b1 = -.80 + r.uniform(-.08, .08), .80 + r.uniform(-.08, .08)
                dz = r.uniform(-.008, .008)
                if k == 6:
                    b1 = .28                   # tábua partida
                peca(M, q(a + w / 2, b0, -.026 + dz), q(a + w / 2 + r.uniform(-.025, .025), b1, -.026 + r.uniform(-.008, .008)), w - .018, .052, "tabuas", chanfro=.008, bruto=.007, torto=.008, tinta=r.uniform(.30, .42), quebra=(.02, .16 if k == 6 else .03))
            a += w
            k += 1
        # guarda-corpo de um lado, corda caída do outro
        pe = [(-c + .15, -.84), (0, -.86), (c - .15, -.84)]
        for a, b in pe:
            peca(M, q(a, b, -.62), q(a + r.uniform(-.05, .05), b - .02, .92), .10, .10, chanfro=.022, bruto=.012, tinta=.36, quebra=(0, .05))
        for (a0, b0), (a1, b1) in zip(pe[:-1], pe[1:]):
            peca(M, q(a0, b0, .78 + r.uniform(-.03, .03)), q(a1, b1, .78 + r.uniform(-.03, .03)), .085, .06, chanfro=.015, bruto=.012, torto=.03, tinta=.36)
        for a, h in ((-c + .15, .95), (c - .2, .50)):
            peca(M, q(a, .85, -.62), q(a + .04, .90, h), .10, .10, chanfro=.022, bruto=.012, tinta=.36, quebra=(0, .12))
        cano(M, [q(-c + .18, .87, .80), q(-1.2, .90, .30), q(-.2, .95, -.05), q(.4, 1.1, -.30)], .014, "cordame", 6, .32, trança=.18, liso=5)
        self.col(*p, za - .5, (za + zb) / 2, 2 * c, 1.62, np.arctan2(t[1], t[0]))
        ang = np.arctan2(t[1], t[0])
        x, y = p - n * .86
        self.col(x, y, za - .3, za + .9, 2 * c - .2, .12, ang)
        # pedras do leito e das margens
        nomes = ["rock_moss_set_02_rock%02d" % k for k in (8, 9, 10, 11, 12, 13)]
        for k in range(34):
            j = int(r.integers(22, 83))
            if abs(j - 52) < 4 and k % 3:
                continue
            x, y = self.riacho[j] + r.normal(0, .75, 2)
            if np.abs((np.array([x, y]) - p) @ n) < 1.1:
                continue
            prop("rock_moss_set_02", (x, y, self.Z(x, y) - .12), (0, 0, r.uniform(0, 6.2)), r.uniform(.22, .62), partes=[nomes[k % 6]], tris=900, tinta=r.uniform(.32, .44), obj="fora")
        prop("dead_tree_trunk_02", (*self.riacho[64], AGUA - .10), (0, .05, np.arctan2(t[1], t[0]) + .5), .75, tris=3500, tinta=.38, obj="fora")

    def carroca(self, M):
        """Carroça de quem tentou fugir: um eixo quebrado, a carga espalhada."""
        i = 333
        t = self.t[i]
        x, y = self.lado(i, -2.95)
        g = self.Z(x, y)
        an = np.arctan2(t[1], t[0]) + .32
        ux = np.array([np.cos(an) * .985, np.sin(an) * .985, .10])
        ux /= np.linalg.norm(ux)
        uy = np.array([-np.sin(an) * .975, np.cos(an) * .975, .21])
        uy -= ux * (uy @ ux)
        uy /= np.linalg.norm(uy)
        uz = np.cross(ux, uy)
        p = lambda a, b, z: np.array([x, y, g + .56]) + ux * a + uy * b + uz * z
        for b in (-.42, .42):
            peca(M, p(-1.15, b, -.07), p(2.35 if b > 0 else 1.55, b * .8, -.07), .10, .11, chanfro=.018, bruto=.010, torto=.02, tinta=.35, quebra=(0, .02 if b > 0 else .22), cima=uz)
        for k in range(10):
            if k in (3, 7):
                continue
            a = -1.05 + k * .215
            peca(M, p(a, -.60, .0), p(a + r.uniform(-.02, .02), .60 - (.42 if k == 8 else 0), .0), .19, .032, "tabuas", cima=uz, chanfro=.006, bruto=.006, tinta=r.uniform(.30, .42), quebra=(.03, .14 if k == 8 else .03), ny=1)
        for b in (-.60, .60):
            for a in (-1.05, -.05, .95):
                peca(M, p(a, b, -.06), p(a, b * 1.10, .50), .055, .055, chanfro=.012, bruto=.006, tinta=.36, cima=ux)
            for z in (.16, .40):
                if b > 0 and z > .3:
                    continue
                peca(M, p(-1.12, b * (1 + z * .2), z), p(1.02, b * (1 + z * .2), z), .15, .026, "tabuas", cima=uy, chanfro=.006, bruto=.006, torto=.012, tinta=.36, quebra=(.03, .08), ny=1)
        cano(M, [p(.02, -.88, -.17), p(.02, .80, -.17)], [.05, .045], "viga", 9, .34, metros=.5, liso=3)
        self.roda(M, p(.02, .80, -.17), ux, uz, uy, .52, ())
        cx, cy = self.lado(i - 9, -2.2)
        q = np.array([cx, cy, self.Z(cx, cy) + .10])
        self.roda(M, q, np.array([1, 0, .10]), np.array([0, 1, .12]), np.array([-.10, -.12, 1]), .52, (3, 4, 5))
        # carga
        X, Y = self.lado(i + 9, -2.5)
        prop("wooden_crate_01", (X, Y, self.Z(X, Y) - .02), (.05, .10, .8), .78, tris=2200, tinta=.36, obj="fora")
        X, Y = self.lado(i - 4, -3.6)
        prop("wine_barrel_01", (X, Y, self.Z(X, Y) - .06), (1.50, 0, .5), .72, tris=2600, tinta=.36, obj="fora")
        X, Y = self.lado(i + 4, -2.1)
        prop("wicker_basket_01", (X, Y, self.Z(X, Y) - .02), (1.1, 0, 2.2), .8, tris=2200, tinta=.34, obj="fora")
        self.pano(M, p(-.7, .1, .06), ux, uy, .85, .75)
        self.col(x, y, g - .3, g + 1.0, 2.3, 1.3, an)
        self.ocupa += [(x, y, 1.6), (*self.lado(i - 9, -2.2), .7)]

    def roda(self, M, c, e1, e2, e3, R, falta):
        e1, e2, e3 = (np.asarray(e, float) / np.linalg.norm(e) for e in (e1, e2, e3))
        q = lambda d, a: c + e1 * d * np.cos(a) + e2 * d * np.sin(a)
        for i in range(16):
            a, b = 2 * np.pi * i / 16, 2 * np.pi * (i + 1) / 16
            if i in falta:
                continue
            peca(M, q(R, a), q(R, b), .075, .080, "viga", cima=e3, passo=.05, torto=.003, bruto=.005, chanfro=.012, tinta=.36)
            cano(M, [q(R + .046, a), q(R + .046, (a + b) / 2), q(R + .046, b)], .012, "ferro", 6, .5, liso=1)
        for i in range(10):
            if i != 6 and int(i * 1.6) not in falta:
                peca(M, q(.07, 2 * np.pi * i / 10 + .1), q(R - .03, 2 * np.pi * i / 10 + .1), .045, .05, "viga", passo=.1, torto=.004, bruto=.004, chanfro=.010, tinta=.36)
        cano(M, [c - e3 * .10, c + e3 * .12], [.095, .080], "viga", 10, .34, metros=.4, liso=1)

    def pano(self, M, c, ux, uy, w, h):
        """Lona rasgada, jogada por cima."""
        n = 26
        u, v = (k.ravel() for k in np.meshgrid(np.linspace(-.5, .5, n), np.linspace(-.5, .5, n), indexing="ij"))
        Q = np.column_stack([u, v, u * 0])
        P = c + ux * (u * w)[:, None] + uy * (v * h * (1 + .3 * ruido(Q, .3, 31, 2)))[:, None]
        P[:, 2] += .05 + ruido(Q, .22, 32, 3) * .06 - .25 * suave(.40, .55, np.abs(u))
        i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing="ij")
        A = (i * n + j).ravel()
        F = np.column_stack([A, A + n, A + n + 1, A + 1])
        F = F[ruido(Q[F].mean(1), .16, 33, 2) + 1.7 * np.maximum(np.abs(Q[F].mean(1)[:, 0]), np.abs(Q[F].mean(1)[:, 1])) < .98]
        for f in (F, F[:, ::-1]):
            M.junta(P, np.column_stack([u * w, v * h]) / .5, f, "manta", .42)

    def cercas(self, M):
        for i0, i1, d, passo in ((236, 262, -2.05, 9), (294, 322, 2.05, 9), (292, 316, -2.10, 12), (338, 347, 2.05, 9)):
            pts = [self.lado(i, d + r.uniform(-.10, .10)) for i in range(i0, i1 + 1, passo)]
            topo = []
            for x, y in pts:
                if self.longe_riacho(np.array([x]), np.array([y]))[0] < 1.6:
                    topo.append(None)
                    continue
                g = self.Z(x, y)
                h = r.uniform(.55, 1.05)
                peca(M, (x, y, g - .3), (x + r.uniform(-.14, .14), y + r.uniform(-.14, .14), g + h), .105, .10, chanfro=.022, bruto=.013, tinta=.36, quebra=(0, .12))
                topo.append((x, y, g, h))
            for a, b in zip(topo[:-1], topo[1:]):
                if a is None or b is None:
                    continue
                for h in (.32, .66):
                    if r.random() < .30:
                        continue
                    cai = r.random() < .35
                    peca(M, (*a[:2], a[2] + min(h, a[3] - .06)), (*b[:2], b[2] + (.03 if cai else min(h, b[3] - .06))), .095, .045, chanfro=.012, bruto=.012, torto=.035, tinta=.36, quebra=(.03, .10))

    def amuletos(self, M):
        """Gravetos amarrados, ossos e tiras de pano pendurados nos galhos perto da casa do velho."""
        for i, d, zc in ((322, .75, 2.55), (326, .15, 2.85), (349, .95, 2.45), (355, .30, 2.70), (358, -.65, 2.50), (366, -.75, 2.62), (371, .2, 2.95)):
            x, y = self.lado(i, d)
            z = self.Z(x, y) + zc
            t = self.t[i]
            w = np.array([-t[1], t[0], 0]) * np.cos(.5 * (i % 5)) + np.array([*t, 0]) * np.sin(.5 * (i % 5))
            q = lambda a, h: np.array([x, y, z + h]) + w * a
            cano(M, [q(.02, 1.5), q(0, .8), q(0, .0)], .0045, "cordame", 5, .34, liso=2)
            L = r.uniform(.15, .21)
            for a, b in (((-L, -L * 1.5), (L * 1.1, -L * 1.45)), ((-L * 1.05, -L * 1.6), (.02, .05)), ((L * 1.05, -L * 1.6), (-.02, .04)), ((0, .02), (.01, -L * 2.4))):
                cano(M, [q(*a), (q(*a) + q(*b)) / 2 + r.normal(0, .008, 3), q(*b)], [.010, .009, .006], "carvalho", 6, .46, metros=.3, liso=2)
            for a, c in ((-L * .7, .22), (0, .34), (L * .75, .18)):
                cano(M, [q(a, -L * 1.45), q(a + .01, -L * 1.45 - c * .5), q(a, -L * 1.45 - c)], .003, "cordame", 4, .34, liso=1)
                if a:
                    pedra(M, q(a, -L * 1.45 - c), (.028, .024, .075), n=4, bruto=.15, mat="osso", tinta=.46, metros=.3)
                else:
                    n = 9
                    k = np.linspace(0, 1, n)
                    V = np.vstack([[q(-.028 * (1 - .4 * v) + .02 * np.sin(v * 5 + i), -L * 1.45 - .05 - v * .42) for v in k], [q(.028 * (1 - .4 * v) + .02 * np.sin(v * 5 + i), -L * 1.45 - .05 - v * .42) for v in k]])
                    A = np.arange(n - 1)
                    F = np.column_stack([A, A + n, A + n + 1, A + 1])
                    for f in (F, F[:, ::-1]):
                        M.junta(V, np.column_stack([np.repeat([0, .1], n), np.tile(k * .8, 2)]), f, "manta", .46)

    def escaneados(self):
        """Raízes nos barrancos, pedras com musgo na beira e troncos podres."""
        for i, d, e, g in ((160, 2.0, .55, .4), (178, -2.1, .5, 2.6), (306, 2.2, .5, 1.2), (337, 2.3, .55, 4.0)):
            x, y = self.lado(i, d)
            prop("root_cluster_01", (x, y, self.Z(x, y) - .22), (0, 0, g), e, tris=6000, tinta=.36, obj="fora")
        for i, d, e in ((112, .5, .8), (142, -.7, .9), (166, .9, .8), (196, -.5, .9), (238, .8, .8), (258, -.3, .9), (308, .6, .9), (344, -.8, .8), (372, .7, .8)):
            x, y = self.lado(i, d)
            prop("pine_roots", (x, y, self.Z(x, y) - .055), (0, 0, r.uniform(0, 6.2)), e, partes=["pine_roots_" + "ab"[i % 2]], tris=4200, tinta=.36, obj="fora")
        n = 0
        while n < 64:
            i = int(r.integers(80, 396))
            d = r.choice([-1, 1]) * r.uniform(1.15, 2.3)
            x, y = self.lado(i, d)
            f = self.fora(np.array([x]), np.array([y]))[0]
            if f < -1.0 or abs(i - PONTE) < 14 or self.livre(x, y, .2):
                continue
            k = ("rock03", "rock06", "rock01", "rock04")[n % 4]
            prop("rock_moss_set_01", (x, y, self.Z(x, y) - .05), (r.uniform(-.2, .2), r.uniform(-.2, .2), r.uniform(0, 6.2)), r.uniform(.10, .30), partes=["rock_moss_set_01_" + k], tris=700, tinta=r.uniform(.34, .46), obj="fora")
            n += 1

    def livre(self, x, y, folga):
        """Verdadeiro quando o ponto cai em cima de alguma peça."""
        return any(np.hypot(x - a, y - b) < c + folga for a, b, c in self.ocupa)


# ------------------------------------------------------------------ miudezas repetidas pelo Godot

MIUDEZAS = [("periwinkle_plant", p, 420) for p in ("periwinkle_plant_04_LOD0", "periwinkle_plant_06_LOD0", "periwinkle_plant_05_LOD0", "periwinkle_plant_03_LOD0")] + \
    [("weed_plant_02", p, 380) for p in ("weed_plant_02_a_LOD0", "weed_plant_02_b_LOD0", "weed_plant_02_d_LOD0", "weed_plant_02_e_LOD0")] + \
    [("rock_moss_set_01", p, 160) for p in ("rock_moss_set_01_rock03", "rock_moss_set_01_rock06", "rock_moss_set_01_rock02", "rock_moss_set_01_rock05")] + \
    [("dry_branches_medium_01", p, 420) for p in ("dry_branches_medium_01_a", "dry_branches_medium_01_b", "dry_branches_medium_01_c")] + [("bark_debris_01", "bark_debris_01_b", 420)] + \
    ["folhas"] * 4 + ["cogumelos"] * 4
# escala do molde: as pedras do conjunto têm uns 2 m
ESCALA = {"rock_moss_set_01": .10}


def molde(k, qual):
    """Um punhado de coisa pequena, nascendo na origem."""
    if isinstance(qual, tuple):
        nome, parte, tris = qual
        o = prop(nome, (0, 0, -.02 if nome.startswith("rock") else 0), (0, 0, 0), ESCALA.get(nome, 1.0), partes=[parte], tris=tris, obj="molde")
        o.data.uv_layers[0].name = "UV"
        return o
    M = Malha()
    if qual == "folhas":
        for _ in range(26):
            x, y = r.normal(0, .26, 2)
            a, c, w = r.uniform(0, 6.28), r.uniform(.035, .065), r.uniform(.015, .026)
            d, n = np.array([np.cos(a), np.sin(a), r.uniform(-.25, .35)]), np.array([-np.sin(a), np.cos(a), r.uniform(-.4, .4)])
            o = np.array([x, y, .008 + abs(r.normal(0, .010))])
            V = np.array([o - d * c, o - d * c * .2 + n * w + [0, 0, .008], o + d * c * .5 + n * w * .8 + [0, 0, .006], o + d * c, o + d * c * .5 - n * w * .8 + [0, 0, .006], o - d * c * .2 - n * w + [0, 0, .008]])
            uv = r.uniform(0, 1, 2) + np.array([[0, 0], [.02, .02], [.02, .05], [0, .07], [-.02, .05], [-.02, .02]])
            F = np.array([[0, 1, 2, 3], [0, 3, 4, 5]])
            t = r.uniform(.38, .62)
            for f in (F, F[:, ::-1]):
                M.junta(V, uv, f, "folha", t)
    else:
        for _ in range(5 + k % 3):
            x, y = r.normal(0, .055, 2)
            h, R = r.uniform(.035, .10), r.uniform(.012, .026)
            q = r.normal(0, .015, 2)
            cano(M, [(x, y, -.02), (x + q[0] * .4, y + q[1] * .4, h * .5), (x + q[0], y + q[1], h)], [.0055, .0042, .0036], "cogumelo", 6, .30, metros=.1, liso=1)
            base.torno(M, (x + q[0], y + q[1], h - R * .35), [(.002, .10 * R), (R * .8, 0), (R, .10 * R), (R * .86, .55 * R), (R * .45, .92 * R), (.001, R)], "cogumelo", 10, torto=.10, tinta=.56, metros=.1)
    return M.objeto("molde_%d" % k)


def espalha_miudezas(T, curva, Z, mistura):
    """Linhas iguais às das plantas: x, y, z, tamanho, giro, tipo (a partir de 16) e tinta."""
    q = np.random.default_rng(31)
    linhas = []

    def tenta(n, tipo, longe, tam, tinta=(.36, .50), trilha=None, grupo=1, aberto=0.25):
        feitos = 0
        while feitos < n:
            c = curva[int(q.integers(20, len(curva)))]
            x, y = c + q.normal(0, longe, 2)
            f = T.fora(np.array([x]), np.array([y]))[0]
            if f > 4.5 or (abs(x) < 4 and y < 5.4) or T.livre(x, y, -.55) or T.longe_riacho(np.array([x]), np.array([y]))[0] < .95:
                continue
            m = float(mistura(np.array([x]), np.array([y]))[0])
            if trilha is not None and m > trilha:
                continue
            for _ in range(grupo):
                a, b = (x, y) if grupo == 1 else (x, y) + q.normal(0, aberto, 2)
                linhas.append((a, b, Z(a, b) - .01, q.uniform(*tam), q.uniform(0, 6.28), 16 + tipo * 4 + int(q.integers(4)), q.uniform(*tinta)))
            feitos += 1
    tenta(260, 0, 2.6, (.7, 1.25), trilha=.3, grupo=3, aberto=.35)       # vinca rasteira
    tenta(420, 1, 2.4, (.8, 1.7), trilha=.35)                            # mato baixo
    tenta(900, 2, 1.7, (.35, 1.5))                                       # pedrinhas
    tenta(420, 3, 2.1, (.45, 1.0), trilha=.75)                           # gravetos e cascas
    tenta(1100, 4, 1.9, (.8, 1.5))                                       # folhas soltas
    tenta(150, 5, 1.9, (.8, 1.7), trilha=.30, grupo=2, aberto=.22)       # cogumelos
    return linhas
