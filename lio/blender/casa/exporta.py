"""Monta a casa, calcula a luz rebatida (Cycles) por vértice e grava lio/assets/environments/casa/.

COLOR_0: R = rebatida do fogo x4, G = céu e lua x2, B = velas (raiz cúbica, 8 bits), A = tinta da peça.
Uso: python exporta.py [amostras] [--so-monta]
"""
import json
import os
import shutil
import struct
import sys
import time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mathutils
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
import casa
from base import Image

SAIDA = os.path.normpath(os.path.join(base.AQUI, "..", "..", "assets", "environments", "casa"))
AMOSTRAS = next((int(a) for a in sys.argv[1:] if a.isdigit()), 192)
# cor que multiplica cada objeto escaneado (o original costuma ser claro e saturado demais)
PROPS = {
    "treasure_chest": (.36, .46, .52), "wicker_basket_01": (.55, .54, .52), "wooden_spoon": (.45, .38, .32), "fish_knife": (.7, .7, .7),
    "wooden_crate_01": (.62, .58, .52), "wine_barrel_01": (.48, .49, .50), "wooden_bucket_01": (.55, .52, .48), "wooden_broom": (.6, .55, .5),
    "wooden_broom_bristles": (.6, .55, .5), "wooden_axe": (.6, .58, .55), "wooden_lantern_01": (.6, .58, .55),
    "nettle_plant": (1.25, .92, .72), "dry_branches_medium_01": (.7, .65, .6), "ornate_medieval_dagger": (.8, .78, .75),
    "rock_moss_set_02": (.75, .75, .78), "dead_tree_trunk": (.7, .7, .72), "tree_stump_01": (.7, .7, .7), "fern_02": (.42, .48, .44), "grass_medium_01": (.55, .56, .50)}
MIUDOS = ("wooden_spoon", "fish_knife", "wooden_broom", "wooden_broom_bristles", "wooden_axe", "wooden_lantern_01", "ornate_medieval_dagger",
          "dry_branches_medium_01", "wooden_bucket_01")
t0 = time.time()
diz = lambda *a: print("%6.1fs" % (time.time() - t0), *a, flush=True)


def copia(de, para, lado):
    """Copia a textura (reduzindo as de objeto miúdo) e deixa o .import do Godot com compressão de vídeo e mipmaps."""
    im = Image.open(de)
    if im.width > lado:
        im.resize((lado, lado), Image.LANCZOS).save(para, quality=88)
    elif para.endswith(".jpg"):
        im.convert("RGB").save(para, quality=88)
    else:
        shutil.copyfile(de, para)
    if not os.path.exists(para + ".import"):
        normal = os.path.basename(para).startswith("normal")
        with open(para + ".import", "w") as f:
            f.write('[remap]\n\nimporter="texture"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\n' % (1 if normal else 2))


def le(o):
    a = np.zeros(len(o.data.vertices) * 4, np.float32)
    o.data.color_attributes["luz"].data.foreach_get("color", a)
    return a.reshape(-1, 4)[:, :3].mean(1)


def assa(obs, luzes, ceu, filtro, amostras):
    sc = bpy.context.scene
    for l in luzes_todas:
        l.hide_render = l not in luzes
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = ceu
    sc.cycles.samples = amostras
    r = {}
    for o in obs:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.bake(type="DIFFUSE", pass_filter=filtro, target="VERTEX_COLORS")
        r[o.name] = le(o)
    return r


def suaviza(o, a, voltas=5):
    """Tira o chiado: média com os vizinhos de aresta, juntando vértices na mesma posição."""
    me = o.data
    n = len(me.vertices)
    e = np.zeros(len(me.edges) * 2, np.int32)
    me.edges.foreach_get("vertices", e)
    e = e.reshape(-1, 2)
    # pontos muito mais claros que todos os vizinhos são erro de amostragem
    mx = np.zeros(n)
    for i, j in ((0, 1), (1, 0)):
        np.maximum.at(mx, e[:, i], a[e[:, j]])
    a = np.where(mx > 0, np.minimum(a, mx), a)
    for _ in range(voltas):
        s, c = a * 1.0, np.ones(n)
        for i, j in ((0, 1), (1, 0)):
            # só vizinhos parecidos, para não borrar sombra de contato
            p = 1 / (1 + ((a[e[:, i]] - a[e[:, j]]) / (0.25 * (a[e[:, i]] + a[e[:, j]]) + 1e-3)) ** 2)
            np.add.at(s, e[:, i], a[e[:, j]] * p)
            np.add.at(c, e[:, i], p)
        a = s / c
    return a


def grava_glb(arq, grupos):
    """grupos: {nome: [(material, pos, nor, uv, cor, idx)]}"""
    bin_, views, accs, meshes, nodes, mats = bytearray(), [], [], [], [], {}

    def acc(a, tipo, comp, alvo, norm=False, lim=False):
        while len(bin_) % 4:
            bin_.append(0)
        views.append({"buffer": 0, "byteOffset": len(bin_), "byteLength": a.nbytes, "target": alvo})
        bin_.extend(a.tobytes())
        d = {"bufferView": len(views) - 1, "componentType": comp, "count": len(a), "type": tipo}
        if norm:
            d["normalized"] = True
        if lim:
            d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
        accs.append(d)
        return len(accs) - 1
    for nome, ps in grupos.items():
        prim = []
        for m, p, n, u, c, i in ps:
            mats.setdefault(m, len(mats))
            prim.append({"attributes": {"POSITION": acc(p, "VEC3", 5126, 34962, lim=True), "NORMAL": acc(n, "VEC3", 5126, 34962),
                                        "TEXCOORD_0": acc(u, "VEC2", 5126, 34962), "COLOR_0": acc(c, "VEC4", 5121, 34962, True)},
                         "indices": acc(i, "SCALAR", 5125, 34963), "material": mats[m]})
        meshes.append({"name": nome, "primitives": prim})
        nodes.append({"name": nome, "mesh": len(meshes) - 1})
    g = {"asset": {"version": "2.0", "generator": "casa do Lio"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
         "materials": [{"name": m} for m in mats], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(bin_)}]}
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    bin_ += b"\0" * (-len(bin_) % 4)
    with open(arq, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(bin_)))
        f.write(struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(bin_), b"BIN\0") + bytes(bin_))


def primitivas(o, luz):
    me = o.data
    nl, nv = len(me.loops), len(me.vertices)
    vi = np.zeros(nl, np.int32); me.loops.foreach_get("vertex_index", vi)
    co = np.zeros(nv * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    no = np.zeros(nl * 3, np.float32); me.corner_normals.foreach_get("vector", no); no = no.reshape(-1, 3)
    uv = np.zeros(nl * 2, np.float32); me.uv_layers[0].uv.foreach_get("vector", uv); uv = uv.reshape(-1, 2)
    ti = np.zeros(nv, np.float32); me.attributes["tinta"].data.foreach_get("value", ti)
    me.calc_loop_triangles()
    k = len(me.loop_triangles)
    tl = np.zeros(k * 3, np.int32); me.loop_triangles.foreach_get("loops", tl); tl = tl.reshape(-1, 3)
    mi = np.zeros(k, np.int32); me.loop_triangles.foreach_get("material_index", mi)
    if o.name == "casa_telhado":      # quinas entre as tábuas pegavam a luz do céu pelas frestas e cintilavam
        m = np.zeros((nv, 3))
        np.add.at(m, vi, no)
        m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
        luz["G"] = np.where(m[:, 2] < .5, np.minimum(luz["G"], .01), luz["G"])
    cor = np.column_stack([np.cbrt(np.clip(luz[c], 0, 1)) for c in "RGB"] + [ti])
    cor = np.round(np.clip(cor, 0, 1) * 255).astype(np.uint8)
    r = []
    for m in np.unique(mi):
        t = tl[mi == m].ravel()
        chave = np.column_stack([vi[t], np.round(no[t] * 60).astype(np.int32), np.round(uv[t] * 8192).astype(np.int32)])
        _, pri, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True)
        l = t[pri]
        p, n = co[vi[l]], no[l]
        n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        u = uv[l]
        r.append((me.materials[m].name.split(".0")[0], p[:, [0, 2, 1]] * np.float32([1, 1, -1]), n[:, [0, 2, 1]] * np.float32([1, 1, -1]),
                  np.column_stack([u[:, 0], 1 - u[:, 1]]).astype(np.float32), cor[vi[l]], inv.ravel().astype(np.uint32)))
    return r


obs, chamas = casa.monta()
props = [o for o in bpy.data.objects if o.type == "MESH" and o not in obs]
grupos = {}
for o in props:
    grupos.setdefault("fora_objetos" if o.name.startswith("fora") else "casa_escaneados", []).append(o)
for nome, l in grupos.items():
    for o in l:
        o.data.uv_layers[0].name = "UV"
        while len(o.data.uv_layers) > 1:
            o.data.uv_layers.remove(o.data.uv_layers[-1])
    bpy.ops.object.select_all(action="DESELECT")
    for o in l:
        o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]
    bpy.ops.object.join()
    l[0].name = nome
    obs.append(l[0])
diz("montada", {o.name: len(o.data.vertices) for o in obs})
if "--so-monta" in sys.argv:
    bpy.context.scene["chamas"] = [float(v) for c in chamas for v in c]
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(base.FONTES, "casa.blend"))
    sys.exit()

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.max_bounces = 6
sc.cycles.use_denoising = False
sc.cycles.sample_clamp_indirect = 0.6
sc.cycles.use_adaptive_sampling = False
w = bpy.data.worlds.new("w")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)


def luz(tipo, pos, en, raio):
    l = bpy.data.lights.new(tipo, tipo)
    l.energy = en
    if tipo == "SUN":
        l.angle = raio
    else:
        l.shadow_soft_size = raio
    o = bpy.data.objects.new(tipo, l)
    o.location = pos
    sc.collection.objects.link(o)
    return o


# para a conta da luz, madeiras e pedras ficam mais claras: rebate mais e a sala não vira um breu
for m in bpy.data.materials:
    for q in m.node_tree.nodes if m.node_tree else ():
        if q.type == "VECT_MATH" and q.operation == "SCALE":
            q.inputs[0].default_value = [min(1.6, c * 2.6) for c in q.inputs[0].default_value]

fogo = luz("POINT", (-2.42, casa.LAREIRA_Y, .46), 60, .10)
velas = [luz("POINT", (x, y, z + .035), 6, .02) for x, y, z in chamas]
lua = luz("SUN", (0, 0, 9), 2.0, .02)
lua.rotation_euler = mathutils.Vector(casa.LUA).to_track_quat("-Z", "Y").to_euler()
luzes_todas = [fogo, lua] + velas
for o in obs:
    c = o.data.color_attributes.new("luz", "FLOAT_COLOR", "POINT")
    o.data.color_attributes.active_color = c
dentro = [o for o in obs if not o.name.startswith("fora")]
R = assa(dentro, [fogo], 0, {"INDIRECT"}, AMOSTRAS)
diz("fogo")
B = assa(dentro, velas, 0, {"DIRECT", "INDIRECT"}, AMOSTRAS // 2)
diz("velas")
G1 = assa(dentro, [lua], 0, {"INDIRECT"}, AMOSTRAS)
diz("lua")
G2 = assa([o for o in obs if o.name != "fora_objetos"], [], .5, {"DIRECT", "INDIRECT"}, AMOSTRAS)
diz("ceu")
g = {}
for o in obs:
    z = np.zeros(len(o.data.vertices))
    l = {"R": R.get(o.name, z), "B": B.get(o.name, z), "G": G1.get(o.name, z) + G2.get(o.name, z + .42)}
    diz(o.name, {k: np.round(np.percentile(v, [5, 50, 95, 99.5]), 3).tolist() for k, v in l.items()})
    # do lado de fora o céu é aberto: menos ganho, senão a noite vira dia
    p = np.zeros(len(z) * 3, np.float32)
    o.data.vertices.foreach_get("co", p)
    p = np.abs(p.reshape(-1, 3)[:, :2]).max(1)
    l["G"] = l["G"] * (1 - .76 * base.suave(3.12, 3.22, p))
    if o.name in R:
        l = {k: suaviza(o, v) for k, v in l.items()}
    l["R"], l["G"], l["B"] = l["R"] * 4, l["G"] * 2, l["B"]
    g[o.name] = primitivas(o, l)
os.makedirs(SAIDA, exist_ok=True)
grava_glb(os.path.join(SAIDA, "casa.glb"), g)
v2 = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3)]
mats = {k: {"cor": list(v[2]), "aspereza": v[3], "metal": v[4], "tex": v[0].strip("*") + ("" if v[0][0] == "*" else "_" + v[1])} for k, v in base.MATERIAIS.items()}
mats["cera"]["tex"] = ""
for o in obs:
    for m in o.data.materials:
        n = m.name.split(".0")[0]
        if n not in mats:
            mats[n] = {"cor": list(PROPS.get(n, (.7, .7, .7))), "aspereza": 1.0, "metal": 1.0, "tex": "ph_" + n, "corte": 0.0}
            f = {}
            for q in m.node_tree.nodes:
                if q.type == "TEX_IMAGE" and q.image:
                    a = os.path.basename(q.image.filepath_raw or q.image.name).lower()
                    f["normal" if "nor" in a else "orm" if ("arm" in a or "rough" in a or "metal" in a) else "alfa" if "alpha" in a else "cor"] = bpy.path.abspath(q.image.filepath_raw)
            a = os.path.join(base.FONTES, "modelos", n, "textures", n + "_alpha_1k.png")
            if os.path.exists(a):
                f["alfa"] = a
            mats[n]["_arq"] = f
base_tex = os.path.join(SAIDA, "texturas")
os.makedirs(base_tex, exist_ok=True)
for n, m in mats.items():
    if not m["tex"]:
        continue
    d = os.path.join(base_tex, m["tex"])
    os.makedirs(d, exist_ok=True)
    arqs = m.pop("_arq", None) or {q: base.caminho(n, q) for q in ("cor", "normal", "orm")}
    for q, a in arqs.items():
        if a and os.path.exists(a):
            copia(a, os.path.join(d, q + os.path.splitext(a)[1].lower().replace("jpeg", "jpg")), 512 if n in MIUDOS else 4096)
        elif a:
            diz("falta", n, q, a)
json.dump({"materiais": mats, "chamas": [v2(c) for c in chamas], "pinheiros": [[*v2(p[:3]), round(p[3], 2), round(p[4], 2), p[5]] for p in casa.pinheiros()],
           "furo": [round(float(v), 3) for v in (*casa.furo_real, *casa.FURO[2:])], "lua": v2(casa.LUA)},
          open(os.path.join(SAIDA, "casa.json"), "w"), indent=0)
diz("gravado", os.path.getsize(os.path.join(SAIDA, "casa.glb")) / 1e6, "MB", {k: sum(len(p[5]) // 3 for p in v) for k, v in g.items()})
