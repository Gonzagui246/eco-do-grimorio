"""Cabelo, barba e sobrancelha para a distância de jogo: poucas fitas largas no lugar dos 60 mil fios, que de longe são mais finos que um ponto da tela.
Uso: python cabelo_longe.py <lio pronto.glb> /tmp/cabelo        (só numpy; depois, faz_cabelo.gd grava o .res do jogo)"""
import json, struct, sys
import numpy as np

LARGURA_MAX = 0.002                                   # a mesma do sombreador fios_lio
R = np.random.default_rng(5)
arq = open(sys.argv[1], "rb"); arq.read(12)
n, _ = struct.unpack("<II", arq.read(8)); G = json.loads(arq.read(n)); arq.read(8); BASE = arq.tell()
TIPO = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def le(i):
    a = G["accessors"][i]; b = G["bufferViews"][a["bufferView"]]; t = np.dtype(TIPO[a["componentType"]]); c = COMP[a["type"]]
    passo = b.get("byteStride", t.itemsize * c); arq.seek(BASE + b.get("byteOffset", 0) + a.get("byteOffset", 0))
    r = np.ascontiguousarray(np.frombuffer(arq.read(passo * a["count"]), "u1").reshape(-1, passo)[:, :t.itemsize * c]).view(t).reshape(-1, c)
    return r.astype(np.float32) / np.iinfo(t).max if a.get("normalized") else r


NOMES = {"p": "POSITION", "n": "NORMAL", "t": "TANGENT", "uv": "TEXCOORD_0", "u2": "TEXCOORD_1", "cor": "COLOR_0", "j": "JOINTS_0", "w": "WEIGHTS_0"}
partes = []
for no in G["nodes"]:
    if no.get("name") in ("LioPelo", "LioPeloPerto"):
        at = G["meshes"][no["mesh"]]["primitives"][0]["attributes"]; partes.append({k: le(at[v]) for k, v in NOMES.items()})
A = {k: np.concatenate([q[k] for q in partes]) for k in NOMES}

# cada fio é uma sequência de pares (lado 0, lado 1), da raiz à ponta
assert (A["uv"][0::2, 0] < 0.5).all() and (A["uv"][1::2, 0] > 0.5).all(), "os pares não estão em ordem"
t01 = A["uv"][0::2, 1]; ini = np.r_[0, np.nonzero(np.diff(t01) < -1e-4)[0] + 1]; fim = np.r_[ini[1:], len(t01)]
L = np.repeat(np.arange(len(ini)), fim - ini)
meio = (A["p"][0::2] + A["p"][1::2]) * 0.5; q = A["u2"][0::2, 1] * 4; tipo = np.floor(q[ini] + 1e-4).astype(int)
media = lambda x: np.bincount(L, x) / (fim - ini)
cheio = media(q) - tipo; exposto = media(A["cor"][0::2, 2] ** 2)
ponta = meio[fim - 1]
testa = (tipo == 0) & (ponta[:, 1] > 1.70) & (ponta[:, 1] < 1.775) & (ponta[:, 2] > 0.088)      # os que caem sobre a pele
solto = (tipo == 0) & (cheio < 0.35) & ~testa


def sorteia(onde, quantos):
    i = np.nonzero(onde)[0]; quantos = min(quantos, len(i)); p = 0.15 + exposto[i]
    return R.choice(i, quantos, replace=False, p=p / p.sum())


#        fios, quantos ficam, pedaços por fio, largura em mm (None = a dele vezes 2), clareia a mecha até
ESCOLHA = [(( tipo == 0) & ~testa & ~solto, 6500, 7, 1.9, None), (solto, 420, 6, 0.7, None), (testa, 40, 5, 0.5, 0.62),
           ((tipo == 1) & (cheio >= 0.35), 4200, 4, 1.5, None), ((tipo == 1) & (cheio < 0.35), 1300, 3, 0.7, 0.50), (tipo == 2, 1500, 3, None, None)]
S = {k: [] for k in NOMES}; F = []; base = 0
for onde, quantos, seg, larg, claro in ESCOLHA:
    fios = sorteia(onde, quantos); print(int(onde.sum()), "->", len(fios), "fios de", seg, "pedaços")
    linha = np.round(ini[fios][:, None] + np.linspace(0, 1, seg + 1)[None] * (fim - ini - 1)[fios][:, None]).astype(int)      # linhas que ficam
    li = linha.reshape(-1); v = np.stack([li * 2, li * 2 + 1], 1).reshape(-1); d = {k: A[k][v].copy() for k in NOMES}
    w0 = A["u2"][li * 2, 0] * LARGURA_MAX; w = np.minimum(w0 * 2 if larg is None else np.full(len(li), larg / 1000), LARGURA_MAX)
    lado = (d["uv"][:, :1] - 0.5); d["p"] = (np.repeat(meio[li], 2, 0) + d["t"][:, :3] * lado * np.repeat(w, 2)[:, None]).astype(np.float32)
    d["u2"][:, 0] = np.repeat(w, 2) / LARGURA_MAX
    if claro:
        d["cor"][:, 1] = np.maximum(d["cor"][:, 1], claro)
    for k in NOMES:
        S[k].append(d[k])
    a = base + (np.arange(len(fios))[:, None] * (seg + 1) + np.arange(seg)[None]).reshape(-1) * 2
    F.append(np.stack([a, a + 1, a + 2, a + 2, a + 1, a + 3], 1).reshape(-1)); base += len(v)
S = {k: np.concatenate(v) for k, v in S.items()}; F = np.concatenate(F).astype(np.int32)
for k, v in S.items():
    v.astype(np.int32 if k == "j" else np.float32).tofile(f"{sys.argv[2]}.{k}")
F.tofile(sys.argv[2] + ".f"); print(len(F) // 3, "triângulos,", len(S["p"]), "pontos")
