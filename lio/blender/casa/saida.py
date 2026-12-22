"""Funções comuns para calcular a luz por vértice (Cycles) e gravar os cenários para o Godot.

COLOR_0: R = rebatida do fogo x4, G = céu e lua x2, B = velas (raiz cúbica, 8 bits), A = tinta da peça.
"""
import json
import os
import shutil
import struct
import time
import bpy
import numpy as np
import base
from base import Image

# cor que multiplica cada objeto escaneado (o original costuma ser claro e saturado demais)
PROPS = {
    "treasure_chest": (.36, .46, .52), "wicker_basket_01": (.55, .54, .52), "wooden_spoon": (.45, .38, .32), "fish_knife": (.7, .7, .7),
    "wooden_crate_01": (.62, .58, .52), "wine_barrel_01": (.48, .49, .50), "wooden_bucket_01": (.55, .52, .48), "wooden_broom": (.6, .55, .5),
    "wooden_broom_bristles": (.6, .55, .5), "wooden_axe": (.6, .58, .55), "wooden_lantern_01": (.6, .58, .55),
    "nettle_plant": (1.25, .92, .72), "dry_branches_medium_01": (.7, .65, .6), "ornate_medieval_dagger": (.8, .78, .75),
    "rock_moss_set_02": (.75, .75, .78), "dead_tree_trunk": (.7, .7, .72), "tree_stump_01": (.7, .7, .7), "fern_02": (.42, .48, .44), "grass_medium_01": (.55, .56, .50),
    "shrub_02": (.50, .54, .48), "shrub_04": (.6, .6, .55), "single_root": (.6, .58, .55),
    "pine_roots_a": (.50, .47, .42), "pine_roots_b": (.50, .47, .42), "root_cluster_01": (.50, .50, .48), "dead_tree_trunk_02": (.55, .56, .56), "rock_moss_set_01": (.60, .62, .62),
    "periwinkle_plant": (.42, .50, .42), "weed_plant_02": (.50, .54, .46), "bark_debris_01": (.55, .50, .46), "wooden_bowl_01": (.5, .46, .42),
    "rusted_spade_01": (.5, .5, .5), "picke_dirty_01": (.5, .5, .5), "painted_wooden_bench": (.30, .29, .27)}
MIUDOS = ("wooden_spoon", "fish_knife", "wooden_broom", "wooden_broom_bristles", "wooden_axe", "wooden_lantern_01", "ornate_medieval_dagger",
          "dry_branches_medium_01", "wooden_bucket_01")
t0 = time.time()
diz = lambda *a: print("%6.1fs" % (time.time() - t0), *a, flush=True)


_luzes = []
RAIZ = os.path.normpath(os.path.join(base.AQUI, "..", "..", "assets", "environments"))
v2 = lambda p: [round(float(p[0]), 3), round(float(p[2]), 3), round(float(-p[1]), 3)]        # Blender -> Godot


def placa():
    """Põe o Cycles na placa de vídeo: OptiX, senão CUDA (ou outra). LIO_PLACA=CPU, CUDA ou OPTIX escolhe à mão."""
    sc = bpy.context.scene
    quer = os.environ.get("LIO_PLACA", "").strip().upper()
    if quer == "CPU":
        sc.cycles.device = "CPU"
        diz("Cycles no processador (LIO_PLACA=CPU)")
        return "CPU"
    cp = bpy.context.preferences.addons["cycles"].preferences
    for tipo in [quer] if quer else ["OPTIX", "CUDA", "HIP", "ONEAPI", "METAL"]:
        try:
            cp.compute_device_type = tipo
        except TypeError:            # este Blender não conhece o tipo
            continue
        (getattr(cp, "refresh_devices", None) or cp.get_devices)()
        achadas = [d for d in cp.devices if d.type == tipo]
        if achadas:
            for d in cp.devices:     # só a placa: o processador junto mais atrapalha que ajuda
                d.use = d.type == tipo
            sc.cycles.device = "GPU"
            diz("Cycles na placa de vídeo:", tipo, "/", ", ".join(d.name for d in achadas))
            return tipo
    sc.cycles.device = "CPU"
    diz("nenhuma placa de vídeo serve ao Cycles; calculando no processador")
    return "CPU"


def prepara():
    """Cycles pronto para calcular luz, com céu branco."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    placa()
    sc.cycles.max_bounces = 6
    sc.cycles.use_denoising = False
    sc.cycles.sample_clamp_indirect = 0.6
    sc.cycles.use_adaptive_sampling = False
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
    # para a conta da luz, madeiras e pedras ficam mais claras: rebate mais e a sala não vira um breu
    for m in bpy.data.materials:
        for q in m.node_tree.nodes if m.node_tree else ():
            if q.type == "VECT_MATH" and q.operation == "SCALE":
                q.inputs[0].default_value = [min(1.6, c * 2.6) for c in q.inputs[0].default_value]


def luz(tipo, pos, en, raio):
    l = bpy.data.lights.new(tipo, tipo)
    l.energy = en
    if tipo == "SUN":
        l.angle = raio
    else:
        l.shadow_soft_size = raio
    o = bpy.data.objects.new(tipo, l)
    o.location = pos
    bpy.context.scene.collection.objects.link(o)
    _luzes.append(o)
    return o


def recebe_luz(obs):
    for o in obs:
        c = o.data.color_attributes.new("luz", "FLOAT_COLOR", "POINT")
        o.data.color_attributes.active_color = c


def junta(l, nome):
    """Une objetos numa malha só, deixando um único mapa UV."""
    for o in l:
        o.data.uv_layers[0].name = "UV"
        while len(o.data.uv_layers) > 1:
            o.data.uv_layers.remove(o.data.uv_layers[-1])
    bpy.ops.object.select_all(action="DESELECT")
    for o in l:
        o.select_set(True)
    bpy.context.view_layer.objects.active = l[0]
    if len(l) > 1:
        bpy.ops.object.join()
    l[0].name = nome
    return l[0]


def grava_cena(nome, g, obs, extras, origens=None, tambem=(), cores=None):
    """Grava <nome>/<nome>.glb e .json e copia as texturas usadas para a pasta comum."""
    pasta = os.path.join(RAIZ, nome)
    os.makedirs(pasta, exist_ok=True)
    grava_glb(os.path.join(pasta, nome + ".glb"), g, origens or {})
    mats = {}
    for m in [m for o in obs for m in o.data.materials] + list(tambem):
        n = m if isinstance(m, str) else m.name.split(".0")[0]
        if n in mats:
            continue
        if n in base.MATERIAIS:
            v = base.MATERIAIS[n]
            mats[n] = {"cor": list(v[2]), "aspereza": v[3], "metal": v[4], "tex": "" if v[0] == "*cera" else v[0].strip("*") + ("" if v[0][0] == "*" else "_" + v[1])}
            arqs = {q: base.caminho(n, q) for q in ("cor", "normal", "orm")}
            a = os.path.join(base.FONTES, "feitas", v[0][1:] + "_alfa.png")
            if os.path.exists(a):
                arqs["alfa"] = a
        else:
            mats[n] = {"cor": list({**PROPS, **(cores or {})}.get(n, (.7, .7, .7))), "aspereza": 1.0, "metal": 1.0, "tex": "ph_" + n}
            arqs = {}
            for q in m.node_tree.nodes:
                if q.type == "TEX_IMAGE" and q.image:
                    a = os.path.basename(q.image.filepath_raw or q.image.name).lower()
                    arqs["normal" if "nor" in a else "orm" if ("arm" in a or "rough" in a or "metal" in a) else "alfa" if "alpha" in a else "cor"] = bpy.path.abspath(q.image.filepath_raw)
            a = os.path.join(base.FONTES, "modelos", n, "textures", n + "_alpha_1k.png")
            if os.path.exists(a):
                arqs["alfa"] = a
        if not mats[n]["tex"]:
            continue
        d = os.path.join(RAIZ, "texturas", mats[n]["tex"])
        os.makedirs(d, exist_ok=True)
        for q, a in arqs.items():
            if a and os.path.exists(a):
                copia(a, os.path.join(d, q + os.path.splitext(a)[1].lower().replace("jpeg", "jpg")), 512 if n in MIUDOS else 4096)
            elif a:
                diz("falta", n, q, a)
    with open(os.path.join(pasta, nome + ".json"), "w") as f:
        json.dump({"materiais": mats, **extras}, f, indent=0)
    diz("gravado", os.path.getsize(os.path.join(pasta, nome + ".glb")) / 1e6, "MB", {k: sum(len(p[5]) // 3 for p in v) for k, v in g.items()})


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
    """Luz recebida em cada vértice, só com as luzes dadas. obs já precisam do atributo de cor `luz`."""
    sc = bpy.context.scene
    for l in _luzes:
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


def assa_juntas(obs, luzes, ceu, filtro, amostras):
    """O mesmo que `assa`, com todas as peças numa malha só: o Cycles monta a cena uma vez em vez de uma por peça."""
    copias = []
    for k, o in enumerate(obs):
        c = o.copy()
        c.data = o.data.copy()
        bpy.context.scene.collection.objects.link(c)
        n = len(c.data.vertices)
        c.data.attributes.new("dono", "INT", "POINT").data.foreach_set("value", np.full(n, k, np.int32))
        c.data.attributes.new("vez", "INT", "POINT").data.foreach_set("value", np.arange(n, dtype=np.int32))
        o.hide_render = True
        copias.append(c)
    bpy.ops.object.select_all(action="DESELECT")
    for c in copias:
        c.select_set(True)
    bpy.context.view_layer.objects.active = t = copias[0]
    bpy.ops.object.join()
    t.data.color_attributes.active_color = t.data.color_attributes["luz"]
    luz = assa([t], luzes, ceu, filtro, amostras)[t.name]
    dono, vez = (np.zeros(len(luz), np.int32) for _ in range(2))
    t.data.attributes["dono"].data.foreach_get("value", dono)
    t.data.attributes["vez"].data.foreach_get("value", vez)
    ordem = np.lexsort((vez, dono))
    fim = np.cumsum(np.bincount(dono, minlength=len(obs)))
    r = {o.name: luz[ordem][f - len(o.data.vertices):f] for o, f in zip(obs, fim)}
    bpy.data.objects.remove(t)
    for o in obs:
        o.hide_render = False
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


def grava_glb(arq, grupos, origens):
    """grupos: {nome: [(material, pos, nor, uv, cor, idx)]}; origens: {nome: ponto que vira o zero da peça}"""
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
            if nome in origens:
                p = (p - np.float32(origens[nome])).astype(np.float32)
            prim.append({"attributes": {"POSITION": acc(p, "VEC3", 5126, 34962, lim=True), "NORMAL": acc(n, "VEC3", 5126, 34962),
                                        "TEXCOORD_0": acc(u, "VEC2", 5126, 34962), "COLOR_0": acc(c, "VEC4", 5121, 34962, True)},
                         "indices": acc(i, "SCALAR", 5125, 34963), "material": mats[m]})
        meshes.append({"name": nome, "primitives": prim})
        nodes.append({"name": nome, "mesh": len(meshes) - 1})
        if nome in origens:
            nodes[-1]["translation"] = [float(v) for v in origens[nome]]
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


