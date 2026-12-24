"""Malhas simples do cenário, só para os mapas de sombra: a casa por fora tem 670 mil triângulos, e o lampião os desenhava seis vezes por quadro.
Uso: python sombras.py casa arredores ...        (pastas de assets/environments; precisa de numpy e meshoptimizer)
Grava sombra.dat ao lado do GLB. Refaça sempre que o GLB mudar; se esquecer, o jogo percebe e volta a usar a malha inteira.
Formato (inteiros de 32 bits e números de 32 bits): peças; por peça: nome (32 letras), índices que ela tinha, pedaços;
por pedaço: pontos, índices, os pontos (x, y, z) e os índices."""
import json, os, struct, sys
import numpy as np
import meshoptimizer as mo

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/environments")
ERRO = {"casa": 0.008, "velho": 0.008}      # quanto a sombra pode fugir da peça, em metros: menos onde a câmera e o fogo ficam perto
ERRO_FORA = 0.012
MINIMO = 4000                               # peça com menos triângulos que isto fica como está
CELULA = 2.5                                # a peça é cortada em quadrados: cada lado da luz só desenha os seus
FOLHAGEM = {"nettle_plant", "fern_02", "grass_medium_01", "shrub_02", "galho", "periwinkle_plant", "weed_plant_02", "capim", "junco", "hera"}      # recorte pela transparência e vento: a sombra delas é a da peça mesmo
TIPO = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
COMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def pecas(caminho):
    with open(caminho, "rb") as f:
        f.read(12); n, _ = struct.unpack("<II", f.read(8)); g = json.loads(f.read(n)); f.read(8); base = f.tell()

        def le(i):
            a = g["accessors"][i]; b = g["bufferViews"][a["bufferView"]]; t = np.dtype(TIPO[a["componentType"]]); c = COMP[a["type"]]
            passo = b.get("byteStride", t.itemsize * c); f.seek(base + b.get("byteOffset", 0) + a.get("byteOffset", 0))
            r = np.frombuffer(f.read(passo * a["count"]), "u1").reshape(-1, passo)[:, :t.itemsize * c]
            return np.ascontiguousarray(r).view(t).reshape(-1, c)

        for no in g["nodes"]:
            if "mesh" not in no:
                continue
            p, t, k = [], [], 0
            for s in g["meshes"][no["mesh"]]["primitives"]:
                if "material" in s and g["materials"][s["material"]]["name"] in FOLHAGEM:
                    continue
                v = le(s["attributes"]["POSITION"]).astype(np.float32); i = le(s["indices"]).reshape(-1, 3).astype(np.int64)
                p.append(v); t.append(i + k); k += len(v)
            if p:
                yield no["name"], np.concatenate(p), np.concatenate(t)


def simples(p, t, erro):
    _, um, de = np.unique(np.round(p / 1e-4).astype(np.int64), axis=0, return_index=True, return_inverse=True)      # solda as costuras
    v = np.ascontiguousarray(p[um]); t = de.reshape(-1)[t]
    t = t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]
    fim = np.zeros(t.size, np.uint32); tam = float((v.max(0) - v.min(0)).max())
    n = mo.simplify(fim, t.reshape(-1).astype(np.uint32), v, target_index_count=3, target_error=erro / tam)
    return v, fim[:n].reshape(-1, 3).astype(np.int64)


def faz(pasta):
    glb = "%s/%s/%s.glb" % (AQUI, pasta, pasta); saida = []; antes = depois = 0
    for nome, p, t in pecas(glb):
        if len(t) < MINIMO or nome.startswith(("arvore", "planta", "terreno", "boneco")):      # repetidas, chão e o que se mexe
            continue
        v, s = simples(p, t, ERRO.get(pasta, ERRO_FORA))
        q = np.floor(v[s].mean(1)[:, [0, 2]] / CELULA).astype(np.int64)
        _, qual = np.unique(q, axis=0, return_inverse=True); qual = qual.reshape(-1); partes = []
        for c in range(qual.max() + 1):
            uso, i = np.unique(s[qual == c], return_inverse=True)
            partes.append(struct.pack("<ii", len(uso), i.size) + v[uso].astype("<f4").tobytes() + i.astype("<i4").tobytes())
        saida.append(nome.encode()[:32].ljust(32, b"\0") + struct.pack("<ii", t.size, len(partes)) + b"".join(partes))
        antes += len(t); depois += len(s)
    with open("%s/%s/sombra.dat" % (AQUI, pasta), "wb") as f:
        f.write(struct.pack("<i", len(saida)) + b"".join(saida))
    print("%-10s %2d peças, %5d mil triângulos -> %4d mil, %.1f MB" % (pasta, len(saida), antes / 1000, depois / 1000, os.path.getsize("%s/%s/sombra.dat" % (AQUI, pasta)) / 1e6))


for pasta in sys.argv[1:]:
    faz(pasta)
