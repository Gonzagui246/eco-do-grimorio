"""Os artefatos que o Lio guarda no diário e gira na mão: a boneca de pano da aldeia e o cachimbo do vizinho.

Uso: python casa/artefatos.py   -> assets/environments/achados/artefatos.glb (os materiais são postos por scripts/environments/pecas_lenha.gd)
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
from base import Malha, cano, ruido, suave
from saida import RAIZ, grava_glb, primitivas

pecas = {}
r = np.random.default_rng(71)


def saco(M, perfil, achata, mat, tinta, metros=.10, seg=40, n=60, dobra=.0022, abre=None, semente=3):
    """Pano recheado: perfil [(z, meia largura)] de baixo para cima, achatado na frente, com rugas. abre(a, v) desloca o ponto."""
    p = np.asarray(perfil, float)
    s = np.linspace(0, 1, n)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]) / np.linalg.norm(np.diff(p, axis=0), axis=1).sum()
    z, w = np.interp(s, d, p[:, 0]), np.interp(s, d, p[:, 1])
    for _ in range(6):
        z[1:-1], w[1:-1] = (z[:-2] + 2 * z[1:-1] + z[2:]) / 4, (w[:-2] + 2 * w[1:-1] + w[2:]) / 4
    a = np.linspace(0, 2 * np.pi, seg + 1)
    Z, A = (q.ravel() for q in np.meshgrid(z, a, indexing="ij"))
    W = np.repeat(w, seg + 1)
    Q = np.column_stack([np.cos(A), np.sin(A), Z * 14])
    W = W + (ruido(Q, .5, semente, 3) * dobra * 2 + np.sin(A * 9 + Z * 90) * dobra * .5) * suave(.002, .012, W)
    P = np.column_stack([np.cos(A) * W, np.sin(A) * W * achata, Z])
    if abre is not None:
        P = abre(P)
    k, j = np.meshgrid(np.arange(n - 1), np.arange(seg), indexing="ij")
    o = (k * (seg + 1) + j).ravel()
    M.junta(P, np.column_stack([A * .05, Z]) / metros, np.column_stack([o, o + 1, o + seg + 2, o + seg + 1]), mat, tinta + .08 * ruido(P, .02, semente + 5, 3))


def pontos(M, l, passo=.0075, tam=.0045, cor=.30):
    """Costura: pontinhos atravessados ao longo de uma linha."""
    l = np.asarray(l, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(l, axis=0), axis=1))])
    for s in np.arange(passo / 2, d[-1], passo):
        q = np.array([np.interp(s, d, l[:, i]) for i in range(3)])
        t = np.array([np.interp(min(s + .002, d[-1]), d, l[:, i]) for i in range(3)]) - q
        t /= max(np.linalg.norm(t), 1e-9)
        n = np.cross(t, [0, -1, 0])
        n /= max(np.linalg.norm(n), 1e-9)
        v = n * tam * r.uniform(.8, 1.2) + t * r.uniform(-.001, .001)
        cano(M, [q - v + [0, .0012, 0], q + [0, -.0012, 0], q + v + [0, .0012, 0]], .0007, "corda", 5, cor, liso=2)


def boneca():
    """Vinte e quatro centímetros de pano recheado: capuz costurado, um vestido remendado e as mãos abertas."""
    M = Malha()
    # corpo e saia
    saco(M, [(-.105, .001), (-.105, .046), (-.060, .040), (-.010, .030), (.030, .027), (.046, .015), (.050, .001)], .62, "tecido", .34, semente=4)
    # pernas, uma mais curta que a outra
    for s, c in ((-1, .056), (1, .048)):
        cano(M, [(s * .018, .001, -.095), (s * .020, -.002, -.12), (s * .021, -.003, -.10 - c)], [.0125, .0115, .0125], "tecido", 16, .52, metros=.1, liso=6)
        cano(M, [(s * .021, -.003, -.092 - c), (s * .022, -.012, -.108 - c)], [.0135, .0115], "couro", 14, .40, metros=.1, liso=5)
    # braços caídos para fora, com a mão aberta: cinco dedos de pano
    for s in (-1, 1):
        o = np.array([s * .058, -.010, -.020])
        cano(M, [(s * .022, 0, .034), (s * .040, -.004, .014), o], [.0115, .0100, .0080], "tecido", 14, .36, metros=.1, liso=6)
        cano(M, [o + [s * .002, 0, -.001], o + [s * .011, -.001, -.012]], [.0095, .0085], "tecido", 12, .60, metros=.1, liso=4)
        for k in range(5):
            g = np.deg2rad(-62 + 31 * k)
            d = np.array([s * np.cos(g - .55), -.10, np.sin(g - .55)])
            q = o + [s * .010, -.001, -.011]
            cano(M, [q + d * .003, q + d * .013, q + d * (.019 - .002 * abs(k - 2))], [.0036, .0032, .0024], "tecido", 8, .60, metros=.1, liso=4)
    # cabeça e capuz; do rosto, só dois pontos de linha
    saco(M, [(.046, .001), (.047, .014), (.060, .026), (.080, .030), (.098, .022), (.106, .001)], .92, "tecido", .62, dobra=.0012, semente=8)

    def capuz(P):
        frente = suave(.0, -.030, P[:, 1]) * suave(.112, .086, P[:, 2]) * suave(.034, .052, P[:, 2]) * suave(.030, .012, np.abs(P[:, 0]))
        P[:, 1] += frente * .034                     # a abertura do rosto recua para dentro
        P[:, 1] += suave(.085, .130, P[:, 2]) * .020      # a ponta cai para trás
        return P
    saco(M, [(.030, .036), (.040, .034), (.058, .034), (.082, .037), (.104, .028), (.124, .010), (.134, .001)], .98, "tecido", .24, abre=capuz, semente=12)
    for s in (-1, 1):
        q = np.array([s * .0095, -.0285, .080])
        for a in (.7, -.7):
            v = np.array([np.cos(a), 0, np.sin(a)]) * .0036
            cano(M, [q - v, q + [0, -.0010, 0], q + v], .0009, "corda", 5, .12, liso=2)
    # costuras: o capuz, o peito e um remendo na saia
    t = np.linspace(-2.2, 2.2, 40)
    pontos(M, np.column_stack([np.sin(t) * .0260, -.0245 - .004 * np.cos(t), .078 + np.cos(t) * .026]))
    pontos(M, [(0, -.0185, .036), (.001, -.0200, .010), (-.001, -.0235, -.030)])
    u, v = np.meshgrid(np.linspace(-1, 1, 14), np.linspace(-1, 1, 14), indexing="ij")
    x, z = .016 + u.ravel() * .015, -.066 + v.ravel() * .015
    y = -np.sqrt(np.maximum(1 - (x / .044) ** 2, .1)) * .044 * .62 - .0022
    i, j = np.meshgrid(np.arange(13), np.arange(13), indexing="ij")
    o = (i * 14 + j).ravel()
    M.junta(np.column_stack([x, y, z]), np.column_stack([x, z]) / .08, np.column_stack([o, o + 14, o + 15, o + 1]), "couro", .55)
    q = lambda a, b: (.016 + a * .0145, -np.sqrt(max(1 - ((.016 + a * .0145) / .044) ** 2, .1)) * .044 * .62 - .0026, -.066 + b * .0145)
    pontos(M, [q(-1, -1), q(0, -1), q(1, -1), q(1, 0), q(1, 1), q(0, 1), q(-1, 1), q(-1, 0), q(-1, -1)])
    # cordão na cintura
    for k in range(2):
        a = np.linspace(0, 2 * np.pi, 40)
        cano(M, np.column_stack([np.cos(a) * .0335, np.sin(a) * .0215, -.012 + .0028 * k + .001 * np.sin(a * 2)]), .0014, "corda", 6, .50, trança=.2, liso=2, fecha=False)
    for s in (-1, 1):
        cano(M, [(0, -.0218, -.011), (s * .006, -.026, -.020), (s * .008, -.028, -.036)], .0012, "corda", 6, .50, trança=.2, liso=5)
    pecas["boneca"] = M.objeto("boneca")


def cachimbo():
    """Fornilho de raiz, gasto do polegar, e a haste torta com um anel de couro e a boquilha mordida."""
    M = Malha()
    perfil = [(.001, -.030), (.010, -.029), (.0165, -.022), (.0190, -.010), (.0185, .006), (.0170, .018), (.0160, .022), (.0135, .0225), (.0120, .019), (.0115, .000), (.0080, -.010), (.001, -.012)]
    base.torno(M, (-.055, 0, 0), perfil, "viga", 44, torto=.0006, tinta=.30, metros=.09)
    base.torno(M, (-.055, 0, 0), [(.0118, -.004), (.0112, .006), (.006, .009), (.001, .0095)], "casca", 24, torto=.004, tinta=.10, metros=.05)      # o fumo velho
    cano(M, [(-.050, 0, -.018), (-.030, 0, -.014), (-.006, 0, -.002), (.012, 0, .010)], [.0125, .0088, .0070, .0072], "viga", 22, .32, metros=.09, liso=10)
    cano(M, [(.010, 0, .0085), (.017, 0, .0135)], [.0086, .0086], "couro", 22, .42, metros=.05, liso=5)
    cano(M, [(.016, 0, .013), (.040, 0, .027), (.066, 0, .034), (.084, 0, .034)], [.0060, .0050, .0044, .0050], "viga", 18, .14, metros=.12, liso=10)
    base.peca(M, (.080, 0, .0342), (.094, 0, .0325), .0110, .0052, "viga", chanfro=.0018, bruto=.0005, torto=.0002, passo=.002, tinta=.13, esc=8.0)
    pecas["cachimbo"] = M.objeto("cachimbo")


if __name__ == "__main__":
    boneca()
    cachimbo()
    um = lambda o: {k: np.full(len(o.data.vertices), .2) for k in "RGB"}
    grava_glb(os.path.join(RAIZ, "achados", "artefatos.glb"), {n: primitivas(o, um(o)) for n, o in pecas.items()}, {})
    for n, o in pecas.items():
        v = np.array([q.co[:] for q in o.data.vertices])
        print("ACHADO", n, len(o.data.polygons), v.min(0).round(3), v.max(0).round(3), [m.name for m in o.data.materials])
