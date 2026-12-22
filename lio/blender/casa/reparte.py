"""Separa as malhas grandes dos arredores pelos lugares do mapa, para o Godot não desenhar a casa do velho quando se olha para a do Lio.
Uso: python reparte.py   (arredores.py já chama no fim; rodar de novo não muda nada)"""
import json
import os
import struct

import numpy as np

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", "arredores")
MALHAS = ("construcoes", "quintal", "escaneados", "detalhes")
TIPO = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
PARTES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def reparte(pasta=PASTA):
    arq = os.path.join(pasta, "arredores.glb")
    d = open(arq, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), d[28 + n:]
    lugares = json.load(open(os.path.join(pasta, "arredores.json")))["lugares"]
    nomes = sorted(lugares)
    centros = np.array([lugares[k] for k in nomes])[:, [0, 2]]
    novo = {k: j[k] for k in ("asset", "scene", "scenes", "materials")}
    novo.update(nodes=[], meshes=[], accessors=[], bufferViews=[])
    bloco = bytearray()

    def le(i):
        a, v = j["accessors"][i], j["bufferViews"][j["accessors"][i]["bufferView"]]
        c = PARTES[a["type"]]
        return np.frombuffer(b, TIPO[a["componentType"]], a["count"] * c, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, c)

    def grava(i, dados):
        a = {k: v for k, v in j["accessors"][i].items() if k not in ("bufferView", "byteOffset", "min", "max")}
        bloco.extend(b"\0" * (-len(bloco) % 4))
        novo["bufferViews"].append({"buffer": 0, "byteOffset": len(bloco), "byteLength": dados.nbytes, **{k: v for k, v in j["bufferViews"][j["accessors"][i]["bufferView"]].items() if k == "target"}})
        bloco.extend(dados.tobytes())
        a.update(bufferView=len(novo["bufferViews"]) - 1, count=len(dados))
        if "min" in j["accessors"][i]:
            a.update(min=dados.min(0).tolist(), max=dados.max(0).tolist())
        novo["accessors"].append(a)
        return len(novo["accessors"]) - 1

    for no in j["nodes"]:
        m = j["meshes"][no["mesh"]]
        partes = {}
        for p in m["primitives"]:
            pos, tri = le(p["attributes"]["POSITION"]), le(p["indices"]).reshape(-1, 3)
            perto = np.zeros(len(tri), int)
            if no["name"] in MALHAS:
                c = pos[tri].mean(1)[:, [0, 2]]
                perto = ((c[:, None] - centros[None]) ** 2).sum(2).argmin(1)
            for k in np.unique(perto):
                usa, idx = np.unique(tri[perto == k], return_inverse=True)
                q = {**p, "attributes": {a: grava(i, le(i)[usa]) for a, i in p["attributes"].items()}}
                q["indices"] = grava(p["indices"], idx.reshape(-1, 1).astype(TIPO[j["accessors"][p["indices"]]["componentType"]]))
                partes.setdefault(k, []).append(q)
        for k, prim in partes.items():
            nome = no["name"] + ("_" + nomes[k] if no["name"] in MALHAS else "")
            novo["nodes"].append({**no, "name": nome, "mesh": len(novo["meshes"])})
            novo["meshes"].append({**m, "name": nome, "primitives": prim})
    novo["scenes"] = [{**j["scenes"][0], "nodes": list(range(len(novo["nodes"])))}]
    bloco.extend(b"\0" * (-len(bloco) % 4))
    novo["buffers"] = [{"byteLength": len(bloco)}]
    t = json.dumps(novo, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(arq, "wb") as f:
        f.write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(t) + len(bloco), len(t), 0x4E4F534A) + t + struct.pack("<II", len(bloco), 0x004E4942) + bloco)
    print("OK arredores separados em", len(novo["nodes"]), "malhas")


if __name__ == "__main__":
    reparte()
