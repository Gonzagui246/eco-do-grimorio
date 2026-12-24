"""Corpo simples do Lio, só para os mapas de sombra: junta as peças que tapam a luz com o menor número de triângulos que não foge 2 mm da forma.
Uso: python sombra.py lio_novo.glb sombra.npz [erro em metros]        (numpy e meshoptimizer; depois, faz_sombra.gd grava o .res do jogo)"""
import json, struct, sys
import numpy as np
import meshoptimizer as mo

PECAS = ["LioCachecol", "LioTecido", "LioCouro", "LioTraje", "LioCabeca", "LioPele", "LioAmarra"]
ERRO = float(sys.argv[3]) if len(sys.argv) > 3 else 0.002

arq = open(sys.argv[1], "rb"); arq.read(12)
n, _ = struct.unpack("<II", arq.read(8)); G = json.loads(arq.read(n)); arq.read(8); BASE = arq.tell()
TIPO = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def le(i):
    a = G["accessors"][i]; b = G["bufferViews"][a["bufferView"]]; t = np.dtype(TIPO[a["componentType"]]); c = COMP[a["type"]]
    passo = b.get("byteStride", t.itemsize * c); arq.seek(BASE + b.get("byteOffset", 0) + a.get("byteOffset", 0))
    r = np.ascontiguousarray(np.frombuffer(arq.read(passo * a["count"]), "u1").reshape(-1, passo)[:, :t.itemsize * c]).view(t).reshape(-1, c)
    return r.astype(np.float32) / np.iinfo(t).max if a.get("normalized") else r


P, F, J, W = [], [], [], []
for no in G["nodes"]:
    if no.get("name") not in PECAS or "mesh" not in no:
        continue
    p = G["meshes"][no["mesh"]]["primitives"][0]; at = p["attributes"]
    pos, tri = le(at["POSITION"]).astype(np.float32), le(p["indices"]).reshape(-1, 3).astype(np.int64)
    _, um, de = np.unique(np.round(pos / 2e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True)      # solda as costuras
    v = np.ascontiguousarray(pos[um]); t = de.reshape(-1)[tri]; t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    fim = np.zeros(t.size, np.uint32)
    k = mo.simplify(fim, t.reshape(-1).astype(np.uint32), v, target_index_count=3, target_error=ERRO / float((v.max(0) - v.min(0)).max()))
    uso, f = np.unique(fim[:k], return_inverse=True); f = f.reshape(-1, 3).astype(np.int32)
    F.append(f + sum(map(len, P))); P.append(v[uso]); J.append(le(at["JOINTS_0"]).astype(np.int32)[um][uso]); W.append(le(at["WEIGHTS_0"]).astype(np.float32)[um][uso])
    print("%-12s %6d -> %5d triângulos, %5d pontos" % (no["name"], len(tri), len(f), len(uso)))
P, F, J, W = np.concatenate(P), np.concatenate(F), np.concatenate(J), np.concatenate(W)
W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
for nome, m, t in (("p", P, "<f4"), ("f", F, "<i4"), ("j", J, "<i4"), ("w", W, "<f4")):
    m.astype(t).tofile(sys.argv[2] + "." + nome)
print("total %d triângulos, %d pontos" % (len(F), len(P)))
