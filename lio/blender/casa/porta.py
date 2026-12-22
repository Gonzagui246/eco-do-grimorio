"""Separa a folha da porta do resto dos objetos da casa do Lio, para ela abrir e fechar no jogo. Nada muda de lugar nem de cor.
Uso: python porta.py   (exporta.py já chama no fim; rodar de novo não muda nada)"""
import json
import os
import struct

import numpy as np

ARQ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", "casa", "casa.glb")
TIPO = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
PARTES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
ANG = np.radians(54)                                                # abertura com que ela foi modelada (casa.py, porta)
DOBRADICA = np.array([1.77, 0.0, -3.13])                            # em coordenadas do Godot
AO_LONGO, PARA_FORA = np.array([-np.cos(ANG), 0, -np.sin(ANG)]), np.array([np.sin(ANG), 0, -np.cos(ANG)])


def separa(arq=ARQ):
    d = open(arq, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), bytearray(d[28 + n:])
    if any(no["name"] == "porta" for no in j["nodes"]):
        return print("a porta já está separada")

    def le(i):
        a, v = j["accessors"][i], j["bufferViews"][j["accessors"][i]["bufferView"]]
        c = PARTES[a["type"]]
        return np.frombuffer(bytes(b[v.get("byteOffset", 0) + a.get("byteOffset", 0):][:a["count"] * c * np.dtype(TIPO[a["componentType"]]).itemsize]), TIPO[a["componentType"]]).reshape(-1, c)

    def grava(i, dados):
        """Novo acessor no fim do bloco, com o mesmo formato do acessor i."""
        a = {k: v for k, v in j["accessors"][i].items() if k not in ("bufferView", "byteOffset", "min", "max")}
        b.extend(b"\0" * (-len(b) % 4))
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": dados.nbytes, **{k: v for k, v in j["bufferViews"][j["accessors"][i]["bufferView"]].items() if k == "target"}})
        b.extend(dados.tobytes())
        a.update(bufferView=len(j["bufferViews"]) - 1, count=len(dados))
        if "min" in j["accessors"][i]:
            a.update(min=dados.min(0).tolist(), max=dados.max(0).tolist())
        j["accessors"].append(a)
        return len(j["accessors"]) - 1

    malha = next(j["meshes"][no["mesh"]] for no in j["nodes"] if no["name"] == "casa_objetos")
    folha = []
    for p in malha["primitives"]:
        if j["materials"][p["material"]]["name"] not in ("madeira", "ferro"):
            continue
        pos, tri = le(p["attributes"]["POSITION"]), le(p["indices"]).reshape(-1, 3)
        q = pos - DOBRADICA
        s, f = q @ AO_LONGO, q @ PARA_FORA
        dela = ((s > -.05) & (s < 1.26) & (f > -.13) & (f < .06) & (q[:, 1] > 0) & (q[:, 1] < 2.25))[tri].all(1)
        if not dela.any():
            continue
        novos = {}
        for nome, quais in (("porta", dela), ("resto", ~dela)):
            usa, idx = np.unique(tri[quais], return_inverse=True)
            at = {}
            for a, i in p["attributes"].items():
                v = le(i)[usa]
                at[a] = grava(i, (v - DOBRADICA).astype("<f4") if a == "POSITION" and nome == "porta" else v)
            novos[nome] = {**p, "attributes": at, "indices": grava(p["indices"], idx.reshape(-1, 1).astype(TIPO[j["accessors"][p["indices"]]["componentType"]]))}
        folha.append(novos["porta"])
        p.update(novos["resto"])
        print(j["materials"][p["material"]]["name"], int(dela.sum()), "triângulos na porta")
    j["meshes"].append({"name": "porta", "primitives": folha})
    j["nodes"].append({"name": "porta", "mesh": len(j["meshes"]) - 1, "translation": DOBRADICA.tolist()})
    j["scenes"][0]["nodes"].append(len(j["nodes"]) - 1)
    # só o que ainda é usado vai para o arquivo
    limpo, acessores, vistas = bytearray(), [], []
    for m in j["meshes"]:
        for p in m["primitives"]:
            for onde, k in [(p["attributes"], a) for a in p["attributes"]] + [(p, "indices")]:
                a = dict(j["accessors"][onde[k]])
                dados = le(onde[k]).tobytes()
                limpo.extend(b"\0" * (-len(limpo) % 4))
                vistas.append({**{q: v for q, v in j["bufferViews"][a["bufferView"]].items() if q == "target"}, "buffer": 0, "byteOffset": len(limpo), "byteLength": len(dados)})
                limpo.extend(dados)
                a.pop("byteOffset", None)
                a["bufferView"] = len(vistas) - 1
                acessores.append(a)
                onde[k] = len(acessores) - 1
    j["accessors"], j["bufferViews"], b = acessores, vistas, limpo
    b.extend(b"\0" * (-len(b) % 4))
    j["buffers"] = [{"byteLength": len(b)}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(arq, "wb") as f:
        f.write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(t) + len(b), len(t), 0x4E4F534A) + t + struct.pack("<II", len(b), 0x004E4942) + b)
    print("OK porta separada")


if __name__ == "__main__":
    separa()
