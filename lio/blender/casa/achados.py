"""O que o Lio encontra: a vela que ele leva na mão, as folhas do senhor e o que o avô escondeu (cajado no pano, retrato e diário).

Uso: python casa/achados.py   -> assets/environments/achados/achados.glb (os materiais são postos por scripts/environments/pecas_lenha.gd)
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
from base import Malha, cano, peca, prop, ruido, suave
from casa import livro
from saida import RAIZ, grava_glb, primitivas

base.MATERIAIS["retrato"] = base.MATERIAIS["papel"]            # a pintura (blender/escritos.py) entra no jogo
pecas = {}
r = np.random.default_rng(44)
malha = lambda a, b: np.array([(i * b + j, i * b + b + j, i * b + b + j + 1, i * b + j + 1) for i in range(a - 1) for j in range(b - 1)])


def eixo(z):
    """A curva do cajado (blender/cajado.py), para o pano seguir a madeira."""
    k = np.minimum(1, np.abs(z) / .30) ** 2
    return np.column_stack([(.030 * np.sin(z * 4.1 + .3) + .010 * np.sin(z * 11)) * k, (.024 * np.sin(z * 3.3 + 1.9) + .008 * np.sin(z * 13 + 1)) * k, z])


def embrulho():
    """O cajado enrolado em pano, volta sobre volta, e amarrado como quem embrulha uma criança."""
    M = Malha()
    n, m = 190, 33
    z, a = np.linspace(-1.13, .84, n), np.linspace(0, 2 * np.pi, m)
    Zz, Aa = (q.ravel() for q in np.meshgrid(z, a, indexing="ij"))
    volta = (Aa / (2 * np.pi) + Zz * 5.2 + .10 * np.sin(Zz * 9)) % 1.0          # a beira de cada volta do pano
    R = .034 + .010 * suave(-.9, .2, Zz) + .034 * suave(.42, .62, Zz)
    nos = (-.98, -.52, -.06, .36, .70)
    for q in nos:
        R -= (.010 + .012 * (q > .6)) * np.exp(-((Zz - q) / .022) ** 2)
    R += .0085 * (1 - volta) ** 1.5 + .006 * ruido(np.column_stack([np.cos(Aa), np.sin(Aa), Zz * 9]), .55, 5, 3)
    R += .0045 * np.sin(Aa * 7 + Zz * 30) * suave(.05, .0, np.min(np.abs(Zz[:, None] - np.array(nos)), 1))
    ponta = suave(-1.13, -1.06, Zz) * (1 - .55 * suave(.74, .79, Zz) + .30 * suave(.79, .84, Zz))
    P = eixo(Zz) + np.column_stack([np.cos(Aa) * R * ponta, np.sin(Aa) * R * ponta, Zz * 0])
    P[:, 0] += .022 * suave(.42, .62, Zz) * suave(.84, .70, Zz)                     # o braço torto faz volume
    tinta = .46 + .10 * (volta > .06) - .16 * (volta < .10) + .06 * ruido(P, .10, 9, 2)
    M.junta(P, np.column_stack([Aa * .05, Zz]) / .30, malha(n, m)[:, ::-1], "tecido", tinta)
    for q in nos:
        c = eixo(np.array([q]))[0]
        rr = .036 + .010 * float(suave(-.9, .2, q)) + .020 * (q > .3) + .010 * (q > .6)
        for k in range(3):
            t = np.linspace(0, 2 * np.pi, 25)
            cano(M, np.column_stack([c[0] + np.cos(t) * rr, c[1] + np.sin(t) * rr, q + (k - 1) * .0085 + .004 * np.sin(t + k * 2)]), .0042, "corda", 6, .46, trança=.18, liso=2, fecha=False)
        g = r.uniform(0, 6.28)
        o = c + [np.cos(g) * rr, np.sin(g) * rr, 0]
        for s in (-1, 1):
            f = np.array([np.cos(g + s * .7), np.sin(g + s * .7), 0])
            cano(M, [o, o + f * .018 + [0, 0, .004], o + f * .030 + [0, 0, -.020], o + f * .034 + [0, 0, -.055 - r.uniform(0, .02)]], .0036, "corda", 6, .5, trança=.18, liso=3)
    pecas["embrulho"] = M.objeto("embrulho")


def retrato():
    """Moldura simples de madeira e a tela pintada; de pé, virado para -Y (Godot: +Z)."""
    M = Malha()
    w, h, b = .168, .223, .026
    k = dict(mat="madeira", cima=(0, -1, 0), chanfro=.004, bruto=.0012, torto=.0006, passo=.03, esc=.4)
    for s in (-1, 1):
        peca(M, (s * (w + b) / 2, 0, -h / 2 - b), (s * (w + b) / 2, 0, h / 2 + b), b, .020, tinta=.40, **k)
        peca(M, (-w / 2 - b * .98, -.001, s * (h + b) / 2), (w / 2 + b * .98, -.001, s * (h + b) / 2), b, .020, tinta=.44, **k)
        peca(M, (s * (w / 2 - .001), -.008, -h / 2), (s * (w / 2 - .001), -.008, h / 2), .005, .008, tinta=.70, **k)
        peca(M, (-w / 2, -.008, s * (h / 2 - .001)), (w / 2, -.008, s * (h / 2 - .001)), .005, .008, tinta=.70, **k)
    peca(M, (0, .006, -h / 2 - .01), (0, .006, h / 2 + .01), w + .02, .004, tinta=.30, **k)
    n, m = 9, 11
    u, v = (q.ravel() for q in np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"))
    P = np.column_stack([(u - .5) * w, -.004 - .0012 * np.sin(u * np.pi) * np.sin(v * np.pi), (v - .5) * h])
    M.junta(P, np.column_stack([u, v]), malha(n, m), "retrato", .5)
    pecas["retrato"] = M.objeto("retrato")


def diario():
    """Caderno grosso, deitado, com a capa para cima: tira de couro em volta e o círculo partido em metal."""
    M = Malha()
    w, h, e = .170, .235, .056
    livro(M, (0, 0, 0), w, h, e, 0, .34)
    t = e / 2 + .0055
    for x in (-w * .20, w * .24):                                        # as duas tiras que o fecham
        cano(M, [(x, -h / 2 - .004, -t), (x, -h / 2 - .006, 0), (x, -h / 2 - .003, t), (x + .002, 0, t + .001), (x, h / 2 + .003, t), (x, h / 2 + .004, 0), (x, h / 2 + .003, -t)], .0036, "couro", 6, .22, liso=5)
    for x in (-1, 1):
        for y in (-1, 1):                                                # cantoneiras
            peca(M, (x * (w / 2 - .016), y * (h / 2 - .003), t - .002), (x * (w / 2 - .003), y * (h / 2 - .016), t - .002), .020, .003, "ferro", chanfro=.0008, nx=1, ny=1, bruto=.0004, torto=0, tinta=.5)
    q = .030
    for ini, fim, dx, dy in ((-68, 118, 0, 0), (138, 268, -.24 * q, -.16 * q)):
        g = -np.radians(np.linspace(ini, fim, 22))
        cano(M, np.column_stack([.002 + dx + q * np.cos(g), dy + q * np.sin(g), np.full(22, t + .001)]), .0021, "ferro", 7, .75, liso=2)
    pecas["diario"] = M.objeto("diario")


def folha():
    """Uma folha solta, meio enrolada pela idade; deitada, com o alto para +Y."""
    M = Malha()
    n, m = 15, 19
    u, v = (q.ravel() for q in np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"))
    w, h = .190, .262
    z = .020 * np.maximum(0, np.abs(v - .5) * 2 - .62) ** 1.5 * (1 + .5 * u) + .008 * (u - .5) ** 2 + .004 * ruido(np.column_stack([u, v, u * 0]), .35, 3, 2) + .002
    P = np.column_stack([(u - .5) * w, (v - .5) * h, z])
    M.junta(P, np.column_stack([u, v]), malha(n, m), "papel", .5)
    pecas["folha"] = M.objeto("folha")


def vela():
    """Castiçal de madeira com a vela acesa; a origem fica onde a mão fecha."""
    o = prop("wooden_candlestick", (0, 0, 0), base=None, tris=4200, obj="vela")
    v = np.zeros(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    v = (v - [(v[:, 0].min() + v[:, 0].max()) / 2, (v[:, 1].min() + v[:, 1].max()) / 2, v[:, 2].min()]) * 1.05
    alto = v[:, 2].max()
    v[:, 2] -= alto * .34
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    o.name = "vela"
    pecas["vela"] = o


if __name__ == "__main__":
    for f in (embrulho, retrato, diario, folha, vela):
        f()
    os.makedirs(os.path.join(RAIZ, "achados"), exist_ok=True)
    um = lambda o: {k: np.full(len(o.data.vertices), .2) for k in "RGB"}
    grava_glb(os.path.join(RAIZ, "achados", "achados.glb"), {n: primitivas(o, um(o)) for n, o in pecas.items()}, {})
    for n, o in pecas.items():
        v = np.array([q.co[:] for q in o.data.vertices])
        print("ACHADO", n, len(o.data.polygons), v.min(0).round(3), v.max(0).round(3), [m.name for m in o.data.materials])
