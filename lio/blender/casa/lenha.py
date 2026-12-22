"""Peças soltas da cena da lenha: as duas metades de uma tora, a braçada que o Lio carrega e o machado.

Uso: python casa/lenha.py   -> assets/environments/lenha/lenha.glb (os materiais são postos por scripts/environments/pecas_lenha.gd)
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from base import Malha, prop, ruido
from saida import RAIZ, grava_glb, primitivas

ALT, RAIO = .37, .100
r = np.random.default_rng(31)


def metade(M, lado, semente, raio=RAIO, alt=ALT, R=np.eye(3), o=(0, 0, 0)):
    """Meia tora em pé: casca por fora, topo e face rachada em madeira clara. A face rachada fica em x = 0."""
    na, nz = 13, 9
    t = np.linspace(-np.pi / 2, np.pi / 2, na)
    z = np.linspace(0, alt, nz)
    T, H = np.meshgrid(t, z, indexing="ij")
    T, H = T.ravel(), H.ravel()
    pt = np.column_stack([np.cos(T), np.sin(T), H * 3])
    q = raio * (1 + .10 * ruido(pt, .8, semente, 2))
    fenda = lambda y, h: .010 * ruido(np.column_stack([y * 9, h * 2.2, y * 0]), .35, 77, 3)      # a mesma nas duas metades
    fora = np.column_stack([np.cos(T) * q, np.sin(T) * q, H])
    borda = (np.abs(np.abs(T) - np.pi / 2) < 1e-6)
    fora[borda, 0] = 0
    fora[:, 0] = fora[:, 0] * lado + fenda(fora[:, 1], H) * (np.cos(T) < 1e-3)
    f = lambda a, b: np.array([(i * b + j, i * b + j + b, i * b + j + b + 1, i * b + j + 1) for i in range(a - 1) for j in range(b - 1)])
    poe = lambda P: P @ np.asarray(R).T + np.asarray(o)
    vira = (lambda F: F) if lado > 0 else (lambda F: F[:, ::-1])
    M.junta(poe(fora), np.column_stack([T * raio, H]) / .30, vira(f(na, nz)), "casca", np.full(len(T), .5))
    # face rachada
    s = np.linspace(-1, 1, na)
    S, H2 = np.meshgrid(s, z, indexing="ij")
    S, H2 = S.ravel(), H2.ravel()
    ybor = np.where(S < 0, -np.interp(H2, z, -fora[borda & (T < 0)][:, 1]), np.interp(H2, z, fora[borda & (T > 0)][:, 1]))
    y = np.abs(S) * ybor
    face = np.column_stack([fenda(y, H2), y, H2])
    M.junta(poe(face), np.column_stack([y + .11 * semente, H2]) / .45, vira(f(na, nz)[:, ::-1]), "viga", np.full(len(S), .5))
    # topos
    for k, h in ((0, 0), (nz - 1, alt)):
        arco = fora[np.arange(na) * nz + k]
        corda = face[np.arange(na) * nz + k]
        P = np.vstack([arco, corda])
        F = np.array([(i, i + 1, na + i + 1, na + i) for i in range(na - 1)])
        F = F if (k > 0) == (lado > 0) else F[:, ::-1]
        M.junta(poe(P), P[:, :2] / .28, F, "viga", np.full(len(P), .5))


def rx(a, eixo):
    c, s = np.cos(a), np.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[eixo])


pecas = {}
for nome, lado in (("metade_a", 1), ("metade_b", -1)):
    M = Malha()
    metade(M, lado, 5 + lado)
    pecas[nome] = M.objeto(nome)
# braçada: achas deitadas, atravessadas à frente do corpo
M = Malha()
for k, (y, z) in enumerate([(-.13, 0), (0, -.01), (.13, .005), (-.07, .085), (.06, .09), (0, .165)]):
    giro = rx(r.uniform(-.07, .07), "z") @ rx(np.pi / 2, "y") @ rx(r.uniform(0, 6.28), "z")
    e = r.uniform(.78, .92)
    metade(M, 1, 20 + k, RAIO * e, ALT * 1.12, giro, np.array([r.uniform(-.03, .03), y, z]) - giro @ [.03, 0, ALT * .56])
pecas["bracada"] = M.objeto("bracada")
m = prop("wooden_axe", (0, 0, 0), base=None, tris=3000, obj="machado")
v = np.zeros(len(m.data.vertices) * 3, np.float32)
m.data.vertices.foreach_get("co", v)
v = (v.reshape(-1, 3) - [0, .003, .03]) * 1.35           # a origem fica onde a mão direita segura
m.data.vertices.foreach_set("co", v.ravel())
m.data.update()
m.name = "machado"
pecas["machado"] = m
l = prop("wooden_lantern_01", (0, 0, 0), (0, 0, .7), .85, tris=4000, obj="lampiao")       # o que ele deixa no chão enquanto trabalha
l.name = "lampiao"
pecas["lampiao"] = l
os.makedirs(os.path.join(RAIZ, "lenha"), exist_ok=True)
um = lambda o: {k: np.full(len(o.data.vertices), .2) for k in "RGB"}
grava_glb(os.path.join(RAIZ, "lenha", "lenha.glb"), {n: primitivas(o, um(o)) for n, o in pecas.items()}, {})
print("LENHA", {n: len(o.data.polygons) for n, o in pecas.items()})
