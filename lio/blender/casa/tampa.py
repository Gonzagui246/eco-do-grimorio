"""Tábuas que fecham o esconderijo antes da Cena 4. A luz delas é copiada do piso ao lado, já calculado no casa.glb.

Uso: python tampa.py  (depois do exporta.py)
"""
import json
import os
import struct
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from base import Malha, peca, pedra, rng as r
from saida import RAIZ, grava_glb, primitivas

PASTA = os.path.join(RAIZ, "casa")


def piso():
    """Posição e cor (raiz cúbica) dos vértices de cima do assoalho gravado."""
    d = open(os.path.join(PASTA, "casa.glb"), "rb").read()
    n = struct.unpack_from("<I", d, 12)[0]
    g = json.loads(d[20:20 + n])

    def le(i, tipo, c):
        a = g["accessors"][i]
        return np.frombuffer(d, tipo, a["count"] * c, 28 + n + g["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, c)
    for m in g["meshes"]:
        for q in m["primitives"]:
            if m["name"] == "casa_piso" and g["materials"][q["material"]]["name"] == "assoalho":
                p, c = le(q["attributes"]["POSITION"], "<f4", 3), le(q["attributes"]["COLOR_0"], "u1", 4)
                f = p[:, 1] > -.004
                return p[f][:, [0, 2, 1]] * [1, -1, 1], c[f][:, :3] / 255.0


x0, x1, y0, y1 = json.load(open(os.path.join(PASTA, "casa.json")))["furo"]
M = Malha()
k = round((x1 - x0) / .21)
w = (x1 - x0) / k
for i in range(k):
    x, z = x0 + (i + .5) * w, -.016 + r.uniform(-.003, .003)
    peca(M, (x, y0 + .006, z), (x + .002, y1 - .006, z + (.004 if i == 1 else 0)), w - .008, .034, "assoalho", passo=.09, chanfro=.006, nx=5, ny=1, torto=.003, bruto=.0045, tinta=.5 + r.uniform(-.08, .08))
    if i != 1:                       # a do meio está sem pregos: é a que se solta
        for yy in (y0 + .05, y1 - .05):
            pedra(M, (x, yy, z + .0165), (.011, .011, .005), mat="ferro", n=2, bruto=.05)
o = M.objeto("tampa")
v = np.zeros(len(o.data.vertices) * 3, np.float32)
o.data.vertices.foreach_get("co", v)
v = v.reshape(-1, 3)
P, C = piso()
perto = (np.abs(P[:, 0] - (x0 + x1) / 2) < .9) & (np.abs(P[:, 1] - (y0 + y1) / 2) < 1.2)
P, C = P[perto], C[perto]
d2 = 1 / (((v[:, None, :2] - P[None, :, :2]) ** 2).sum(2) + .01) ** 2
c = (d2[..., None] * C[None]).sum(1) / d2.sum(1, keepdims=True)
c *= np.where(v[:, 2] < -.012, .55, 1)[:, None]
grava_glb(os.path.join(PASTA, "tampa.glb"), {"tampa": primitivas(o, dict(zip("RGB", (c ** 3).T)))}, {})
print("tampa.glb", len(v))
