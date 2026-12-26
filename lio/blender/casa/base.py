"""Peças básicas da casa: ruído, malhas com UV e tinta por vértice, vigas, tábuas, paredes, pedras, potes."""
import os
import shutil
import numpy as np
import bmesh
import bpy
try:
    from PIL import Image
except ImportError:          # o Python que vem no Blender não tem o Pillow
    import subprocess
    import sys
    _libs = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".libs")
    sys.path.insert(0, _libs)
    try:
        from PIL import Image
    except ImportError:
        _py = os.path.join(sys.prefix, "bin", "python.exe" if os.name == "nt" else "python3")
        subprocess.check_call([_py, "-m", "pip", "install", "--target", _libs, "pillow"])
        import importlib
        importlib.invalidate_caches()         # sem isto o Python não vê a pasta que acabou de ganhar o Pillow
        from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
FONTES = os.environ.get("LIO_POLYHAVEN", os.path.join(AQUI, "polyhaven"))

# nome: (textura Poly Haven, resolução, cor que multiplica, aspereza extra, metálico)
MATERIAIS = {
    "pedra": ("old_stone_wall", "2k", (0.62, 0.60, 0.57), 1.0, 0.0),
    "reboco": ("rough_plaster_broken", "2k", (0.52, 0.55, 0.62), 1.0, 0.0),
    "madeira": ("rough_wood", "2k", (0.60, 0.52, 0.45), 0.95, 0.0),
    "assoalho": ("dark_wooden_planks", "2k", (1.0, 1.03, 1.06), 0.85, 0.0),
    "tabuas": ("weathered_brown_planks", "2k", (0.60, 0.65, 0.68), 1.0, 0.0),
    "rocha": ("rock_boulder_dry", "1k", (0.44, 0.42, 0.40), 1.0, 0.0),
    "fuligem": ("burned_ground_01", "1k", (0.42, 0.38, 0.36), 1.0, 0.0),
    "barro": ("rust_coarse_01", "1k", (0.33, 0.42, 0.50), 0.8, 0.0),
    "ceramica": ("clay_plaster", "1k", (0.70, 0.60, 0.54), 0.7, 0.0),
    "couro": ("brown_leather", "1k", (0.62, 0.78, 0.86), 0.9, 0.0),
    "tecido": ("hessian_230", "1k", (0.60, 0.52, 0.44), 1.0, 0.0),
    "manta": ("hessian_230", "1k", (0.30, 0.22, 0.17), 1.0, 0.0),
    "corda": ("hessian_230", "1k", (0.80, 0.66, 0.48), 1.0, 0.0),
    "ferro": ("rust_coarse_01", "1k", (0.22, 0.20, 0.19), 0.75, 0.6),
    "brasa": ("burned_ground_01", "1k", (0.35, 0.30, 0.28), 1.0, 0.0),
    "terra": ("forest_ground_04", "1k", (0.42, 0.45, 0.44), 1.0, 0.0),
    "po": ("rock_surface", "1k", (0.62, 0.54, 0.47), 1.0, 0.0),
    "trilha": ("stony_dirt_path", "1k", (0.50, 0.55, 0.56), 1.0, 0.0),
    "tronco": ("pine_bark", "1k", (0.40, 0.47, 0.50), 1.0, 0.0),
    "muro": ("old_stone_wall", "2k", (0.56, 0.60, 0.58), 1.0, 0.0),
    "entulho": ("rock_surface", "1k", (0.50, 0.54, 0.54), 1.0, 0.0),
    "caiado": ("rough_plaster_broken", "2k", (0.42, 0.46, 0.50), 1.0, 0.0),
    "viga": ("rough_wood", "2k", (0.50, 0.47, 0.43), 1.0, 0.0),
    "telha": ("weathered_brown_planks", "2k", (0.50, 0.52, 0.51), 1.0, 0.0),
    "cordame": ("hessian_230", "1k", (0.52, 0.48, 0.42), 1.0, 0.0),
    "pele": ("brown_leather", "1k", (0.40, 0.46, 0.48), 1.0, 0.0),
    "carvalho": ("jolcham_oak_bark_01", "1k", (0.62, 0.60, 0.56), 1.0, 0.0),
    "palha": ("thatch_roof_angled", "1k", (0.78, 0.66, 0.50), 1.0, 0.0),
    "galho": ("*galho", "1k", (0.62, 0.70, 0.62), 1.0, 0.0),
    "casca": ("pine_bark", "1k", (0.60, 0.52, 0.46), 1.0, 0.0),
    "papel": ("*papel", "1k", (1.0, 1.0, 1.0), 1.0, 0.0),
    "mapa": ("*mapa", "1k", (1.0, 1.0, 1.0), 1.0, 0.0),
    "escritos": ("*escritos", "1k", (1.0, 1.0, 1.0), 1.0, 0.0),
    "cera": ("*cera", "1k", (0.93, 0.86, 0.70), 0.5, 0.0),
    "folha": ("forest_leaves_03", "1k", (0.62, 0.50, 0.38), 1.0, 0.0),
    "laje": ("rock_pitted_mossy", "1k", (0.34, 0.40, 0.42), 1.0, 0.0),
    "osso": ("clay_plaster", "1k", (0.72, 0.68, 0.58), 0.8, 0.0),
    "raiz": ("clay_plaster", "1k", (0.86, 0.68, 0.42), 0.8, 0.0),
    "caldo": ("clay_plaster", "1k", (0.34, 0.20, 0.08), 0.4, 0.0),
    "ardosia": ("rock_08", "1k", (0.27, 0.32, 0.36), 1.0, 0.0),
    "hera": ("forest_leaves_03", "1k", (0.34, 0.46, 0.27), 1.0, 0.0),
    "capim": ("thatch_roof_angled", "1k", (0.74, 0.62, 0.42), 1.0, 0.0),
    "junco": ("thatch_roof_angled", "1k", (0.40, 0.42, 0.30), 1.0, 0.0),
    "penhasco": ("rock_08", "1k", (0.40, 0.44, 0.46), 1.0, 0.0),
    "afresco": ("*afresco", "1k", (0.80, 0.80, 0.80), 1.0, 0.0),
    "cogumelo": ("clay_plaster", "1k", (0.50, 0.44, 0.36), 0.8, 0.0),
    "raiz_roxa": ("pine_bark", "1k", (0.34, 0.27, 0.42), 0.75, 0.0),
    "osso_raiz": ("pine_bark", "1k", (1.05, 0.98, 0.90), 0.95, 0.0),       # raiz roxa morta: seca e desbotada
}

rng = np.random.default_rng(1974)


def _hash(i, j, k, s):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1274126177) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1.0


def ruido(p, escala=1.0, semente=0, oitavas=1):
    """Ruído de valor suave, -1..1. p: (N,3)."""
    p = np.asarray(p, float)
    t, a, o = 0.0, 1.0, np.zeros(len(p))
    for q in range(oitavas):
        c = p / escala * (2 ** q)
        i = np.floor(c).astype(np.int64)
        f = c - i
        f = f * f * (3 - 2 * f)
        r = 0
        for dx in (0, 1):
            for dy in (0, 1):
                for dz in (0, 1):
                    w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                    r = r + w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, semente + q * 17)
        o += r * a
        t += a
        a *= 0.5
    return o / t


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Malha:
    """Acumula peças de um mesmo objeto; cada vértice tem UV e tinta (0,5 = neutra)."""

    def __init__(self):
        self.v, self.uv, self.t, self.f, self.m = [], [], [], [], []
        self.n = 0
        self.mats = []

    def junta(self, v, uv, faces, mat, tinta=0.5):
        v = np.asarray(v, float)
        uv = np.asarray(uv, float)
        faces = np.asarray(faces, int)
        if faces.shape[1] == 3:
            faces = np.column_stack([faces, faces[:, 2]])
        if mat not in self.mats:
            self.mats.append(mat)
        self.v.append(v)
        self.uv.append(uv)
        self.t.append(np.broadcast_to(np.asarray(tinta, float), (len(v),)).copy())
        self.f.append(faces + self.n)
        self.m.append(np.full(len(faces), self.mats.index(mat)))
        self.n += len(v)

    def objeto(self, nome):
        v, uv, t = np.concatenate(self.v), np.concatenate(self.uv), np.concatenate(self.t)
        f, m = np.concatenate(self.f), np.concatenate(self.m)
        # tira faces sem área
        a, b, c, d = (v[f[:, i]] for i in range(4))
        nf = np.cross(c - a, d - b)
        tri = f[:, 2] == f[:, 3]
        nf[tri] = np.cross(b - a, c - a)[tri]
        ok = np.linalg.norm(nf, axis=1) > 1e-10
        f, m, nf, tri = f[ok], m[ok], nf[ok], tri[ok]
        # normais suaves, soldando costuras de UV
        n0 = np.zeros_like(v)
        for i in range(4):
            q = nf if i < 3 else np.where(tri[:, None], 0, nf)
            np.add.at(n0, f[:, i], q)
        n0u = n0 / np.maximum(np.linalg.norm(n0, axis=1, keepdims=True), 1e-12)
        _, g = np.unique(np.round(v * 5000).astype(np.int64), axis=0, return_inverse=True)
        g = g.ravel()
        s = np.zeros((g.max() + 1, 3))
        np.add.at(s, g, n0)
        s = s[g]
        s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-12)
        nn = np.where(((s * n0u).sum(1) > 0.7)[:, None], s, n0u)

        me = bpy.data.meshes.new(nome)
        cont = np.where(tri, 3, 4)
        ini = np.concatenate([[0], np.cumsum(cont)[:-1]])
        masc = np.ones((len(f), 4), bool)
        masc[tri, 3] = False
        laco = f[masc]
        me.vertices.add(len(v))
        me.vertices.foreach_set("co", v.astype(np.float32).ravel())
        me.loops.add(len(laco))
        me.loops.foreach_set("vertex_index", laco.astype(np.int32))
        me.polygons.add(len(f))
        me.polygons.foreach_set("loop_start", ini.astype(np.int32))
        me.polygons.foreach_set("material_index", m.astype(np.int32))
        me.update(calc_edges=True)
        me.polygons.foreach_set("use_smooth", np.ones(len(f), bool))
        l = me.uv_layers.new(name="UV")
        l.uv.foreach_set("vector", uv[laco].astype(np.float32).ravel())
        me.attributes.new("tinta", "FLOAT", "POINT").data.foreach_set("value", t.astype(np.float32))
        me.normals_split_custom_set_from_vertices(nn.tolist())
        for x in self.mats:
            me.materials.append(material(x))
        ob = bpy.data.objects.new(nome, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ---------------------------------------------------------------- texturas

def _papel(tam=1024, mapa=False):
    y, x = np.mgrid[0:tam, 0:tam] / tam
    p = np.column_stack([x.ravel(), y.ravel(), np.zeros(x.size)])
    a = ruido(p, 0.35, 5, 5).reshape(tam, tam)
    b = ruido(p * [1, 14, 1], 0.06, 9, 3).reshape(tam, tam)
    borda = np.minimum.reduce([x, y, 1 - x, 1 - y])
    k = 0.86 + 0.06 * a + 0.04 * b - 0.35 * np.exp(-borda * 30)
    im = np.stack([k * 0.72, k * 0.60, k * 0.42], -1)
    im = Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8))
    if mapa:
        from PIL import ImageDraw
        d = ImageDraw.Draw(im)
        t = (58, 40, 26)
        r = np.random.default_rng(4)
        s = np.linspace(0.05, 0.95, 60)
        for c, w in ((0.38, 5), (0.41, 3)):
            d.line([(int(u * tam), int((c + 0.07 * np.sin(u * 9) + 0.03 * np.sin(u * 23)) * tam)) for u in s], fill=t, width=w)
        d.line([(int((0.72 + 0.09 * np.sin(u * 7)) * tam), int(u * tam)) for u in np.linspace(0.45, 0.93, 40)], fill=(90, 52, 30), width=3)
        for _ in range(34):
            q, w = r.uniform(0.08, 0.6), r.uniform(0.55, 0.9)
            h = 16
            X, Y = q * tam, w * tam
            d.line([(X - 9, Y), (X, Y - 2 * h), (X + 9, Y)], fill=t, width=2)
        for q in (0.2, 0.3, 0.42, 0.55):
            X, Y = q * tam, 0.2 * tam
            d.line([(X - 60, Y + 40), (X, Y - 50), (X + 55, Y + 40)], fill=t, width=4)
            d.line([(X, Y - 50), (X + 14, Y), (X + 5, Y + 36)], fill=t, width=2)
        d.ellipse([0.62 * tam, 0.5 * tam, 0.82 * tam, 0.6 * tam], outline=t, width=4)
        X, Y = 0.72 * tam, 0.86 * tam
        d.line([(X - 18, Y - 18), (X + 18, Y + 18)], fill=(110, 30, 20), width=7)
        d.line([(X + 18, Y - 18), (X - 18, Y + 18)], fill=(110, 30, 20), width=7)
        for l in range(5):
            y0 = int((0.05 + l * 0.018) * tam)
            d.line([(int(0.66 * tam), y0), (int(r.uniform(0.82, 0.93) * tam), y0)], fill=t, width=2)
    return im


def _escritos(tam=2048):
    """Quatro folhas do senhor num quadro só: a letra corrida, o carvalho rabiscado, o vale com as sete marcas e a conta dos invernos."""
    from PIL import ImageDraw
    im = Image.new("RGB", (tam, tam))
    m = tam // 2
    folha = _papel(m)
    for i in range(2):
        for j in range(2):
            im.paste(folha.transpose(Image.ROTATE_180) if (i + j) % 2 else folha, (i * m, j * m))
    d, r = ImageDraw.Draw(im), np.random.default_rng(11)
    t, forte = (46, 31, 22), (92, 26, 18)

    def linha_escrita(x0, x1, y, h=15, w=3):
        x = x0
        while x < x1:
            n = r.integers(3, 9)                          # uma palavra
            pts = []
            for k in range(n * 5):
                a = k * 1.35
                pts.append((x + k * 2.6 + 3.4 * np.cos(a), y - h * (.38 + .36 * np.sin(a)) * (1.7 if r.random() < .10 else 1) + r.uniform(-1, 1)))
            d.line(pts, fill=t, width=w, joint="curve")
            x = pts[-1][0] + r.uniform(12, 22)

    for k in range(24):                                   # 1: de cima a baixo, com um trecho riscado
        linha_escrita(80 + 4 * np.sin(k), m - r.uniform(110, 260), 105 + k * 36)
    for k in range(5):
        d.line([(120, 520 + 9 * k), (m - 260, 512 + 9 * k + r.uniform(-6, 6))], fill=t, width=5)
    X, Y = m + m // 2, m - 170                            # 2: o carvalho e o oco, repassado muitas vezes
    for s in (-1, 1):
        for q in range(4):
            d.line([(X + s * (70 + 6 * q), Y), (X + s * (48 + 3 * q), Y - 250), (X + s * (66 + 3 * q), Y - 400)], fill=t, width=4)
    for k in range(26):
        a = np.pi * (1.02 + .96 * k / 25)
        c = r.uniform(230, 330)
        x1, y1 = X + np.cos(a) * c, Y - 390 + np.sin(a) * c * .95
        d.line([(X + np.cos(a) * 40, Y - 390), (X + np.cos(a) * c * .55 + r.uniform(-24, 24), Y - 390 + np.sin(a) * c * .5), (x1, y1)], fill=t, width=3)
        for _ in range(4):
            u, v = x1 + r.uniform(-40, 40), y1 + r.uniform(-34, 34)
            d.arc([u - 20, v - 16, u + 20, v + 16], r.uniform(0, 180), r.uniform(200, 360), fill=t, width=2)
    for q in range(16):
        e = 1 + .03 * q
        d.ellipse([X - 34 * e, Y - 200 - 52 * e, X + 34 * e, Y - 200 + 52 * e], outline=t, width=3)
    d.ellipse([X - 74, Y - 292, X + 74, Y - 108], outline=forte, width=6)
    linha_escrita(m + 110, m + 520, m - 90)
    c = [(m // 2 + 330 * np.cos(a), m + m // 2 + 300 * np.sin(a)) for a in np.linspace(-2.6, 2.9, 7)]      # 3: sete marcas e um risco entre elas
    d.line(c, fill=t, width=4)
    for k, (x, y) in enumerate(c):
        d.ellipse([x - 26, y - 26, x + 26, y + 26], outline=forte if k in (0, 6) else t, width=6)
        d.line([(x - 9, y - 9), (x + 9, y + 9)], fill=t, width=4)
        linha_escrita(x - 40, x + 60, y + 62, 13)
    for q in range(5):
        d.arc([m // 2 - 90 - 7 * q, m + m // 2 - 90 - 7 * q, m // 2 + 90 + 7 * q, m + m // 2 + 90 + 7 * q], 20 * q, 330 + 5 * q, fill=t, width=3)
    for k in range(35):                                   # 4: trinta e cinco invernos, de cinco em cinco
        x, y = m + 120 + (k // 5 % 4) * 205 + (k % 5) * 32, m + 150 + (k // 20) * 230
        d.line([(x, y), (x + r.uniform(-6, 6), y + 130)] if k % 5 < 4 else [(x - 140, y + 110), (x + 8, y + 20)], fill=t, width=7)
    for k in range(9):
        linha_escrita(m + 100, tam - r.uniform(130, 330), m + 640 + k * 38)
    return im


def caminho(mat, qual):
    """Arquivo da textura (cor, normal, orm) ou None."""
    tex, res = MATERIAIS[mat][:2]
    if tex[0] == "*":
        if qual != "cor" or tex == "*cera":
            return None
        a = os.path.join(FONTES, "feitas", tex[1:] + ".jpg")
        if not os.path.exists(a):
            os.makedirs(os.path.dirname(a), exist_ok=True)
            jogo = os.path.join(AQUI, "..", "..", "assets", "environments", "texturas", tex[1:])
            if os.path.exists(os.path.join(jogo, "cor.jpg")):        # numa máquina nova: a mesma imagem que o jogo já usa
                shutil.copyfile(os.path.join(jogo, "cor.jpg"), a)
                if os.path.exists(os.path.join(jogo, "alfa.png")):
                    shutil.copyfile(os.path.join(jogo, "alfa.png"), a[:-4] + "_alfa.png")
            else:
                (_escritos() if tex == "*escritos" else _papel(mapa=tex == "*mapa")).save(a, quality=88)
        return a
    return os.path.join(FONTES, "texturas", tex + "_" + res, qual + ".jpg")


def altura(tex):
    a = np.asarray(Image.open(os.path.join(FONTES, "texturas", tex + "_2k", "altura.jpg")).convert("L")).astype(np.float32) / 255
    # leve desfoque para não serrilhar a malha
    a = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((256, 256), Image.BOX)).astype(np.float32) / 255
    lo, hi = np.percentile(a, [2, 98])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def amostra(a, u, v):
    h, w = a.shape
    x, y = (u % 1) * w - 0.5, ((1 - v) % 1) * h - 0.5
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - i, y - j
    g = lambda jj, ii: a[jj % h, ii % w]
    return (g(j, i) * (1 - fx) + g(j, i + 1) * fx) * (1 - fy) + (g(j + 1, i) * (1 - fx) + g(j + 1, i + 1) * fx) * fy


def material(nome):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    _, _, cor, asp, metal = MATERIAIS[nome]
    at = nt.nodes.new("ShaderNodeAttribute")
    at.attribute_name = "tinta"
    dobro = nt.nodes.new("ShaderNodeVectorMath")
    dobro.operation = "SCALE"
    dobro.inputs[0].default_value = cor
    x2 = nt.nodes.new("ShaderNodeMath")
    x2.operation = "MULTIPLY"
    x2.inputs[1].default_value = 2
    nt.links.new(at.outputs["Fac"], x2.inputs[0])
    nt.links.new(x2.outputs[0], dobro.inputs["Scale"])
    arq = caminho(nome, "cor")
    if arq:
        i = nt.nodes.new("ShaderNodeTexImage")
        i.image = bpy.data.images.load(arq, check_existing=True)
        mul = nt.nodes.new("ShaderNodeVectorMath")
        mul.operation = "MULTIPLY"
        nt.links.new(i.outputs[0], mul.inputs[0])
        nt.links.new(dobro.outputs[0], mul.inputs[1])
        nt.links.new(mul.outputs[0], b.inputs["Base Color"])
    else:
        nt.links.new(dobro.outputs[0], b.inputs["Base Color"])
    arq = caminho(nome, "normal")
    if arq:
        i = nt.nodes.new("ShaderNodeTexImage")
        i.image = bpy.data.images.load(arq, check_existing=True)
        i.image.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(i.outputs[0], n.inputs["Color"])
        nt.links.new(n.outputs[0], b.inputs["Normal"])
        i = nt.nodes.new("ShaderNodeTexImage")
        i.image = bpy.data.images.load(caminho(nome, "orm"), check_existing=True)
        i.image.colorspace_settings.name = "Non-Color"
        s = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(i.outputs[0], s.inputs[0])
        r = nt.nodes.new("ShaderNodeMath")
        r.operation = "MULTIPLY"
        r.inputs[1].default_value = asp
        nt.links.new(s.outputs[1], r.inputs[0])
        nt.links.new(r.outputs[0], b.inputs["Roughness"])
    else:
        b.inputs["Roughness"].default_value = asp * 0.85
    b.inputs["Metallic"].default_value = metal
    return m


# ---------------------------------------------------------------- formas

def eixos(d, gira=0.0, cima=(0, 0, 1)):
    """Base (largura, altura, comprimento) para uma peça na direção d."""
    d = np.asarray(d, float)
    d = d / np.linalg.norm(d)
    c = np.asarray(cima, float)
    if abs(d @ c) > 0.95:
        c = np.array([0, 1.0, 0])
    x = np.cross(c, d)
    x /= np.linalg.norm(x)
    y = np.cross(d, x)
    a, b = np.cos(gira), np.sin(gira)
    return x * a + y * b, y * a - x * b, d


def _perfil(w, h, r, nx, ny):
    """Retângulo de cantos chanfrados, sentido anti-horário, com subdivisões."""
    hx, hy = w / 2, h / 2
    r = min(r, hx * 0.9, hy * 0.9)
    lados = []
    lados += [(-hx + r + (2 * hx - 2 * r) * i / nx, -hy) for i in range(nx + 1)]
    lados += [(hx, -hy + r + (2 * hy - 2 * r) * i / ny) for i in range(ny + 1)]
    lados += [(hx - r - (2 * hx - 2 * r) * i / nx, hy) for i in range(nx + 1)]
    lados += [(-hx, hy - r - (2 * hy - 2 * r) * i / ny) for i in range(ny + 1)]
    return np.array(lados)


# faixas das tábuas dentro das texturas (fração da altura da imagem, de cima para baixo)
FAIXAS = {
    "assoalho": np.array([120, 328, 550, 778, 1023, 1255, 1484, 1703, 1933]) / 2048,
    "tabuas": np.array([81, 237, 394, 552, 710, 869, 1025, 1181, 1338, 1496, 1653, 1813, 1973]) / 2048,
}
METROS = {"assoalho": 2.0, "tabuas": 1.8}
FAIXAS["telha"], METROS["telha"] = FAIXAS["tabuas"], METROS["tabuas"]


def peca(M, p0, p1, w, h, mat="madeira", gira=0.0, cima=(0, 0, 1), passo=0.10, chanfro=0.018,
         torto=0.012, bruto=0.006, tinta=None, nx=3, ny=3, afina=1.0, quebra=(0, 0), esc=0.85):
    """Viga ou tábua de p0 a p1. quebra: comprimento lascado em cada ponta."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    ex, ey, ez = eixos(p1 - p0, gira, cima)
    s = int(rng.integers(1 << 20))
    pf = _perfil(w, h, chanfro, nx, ny)
    n = len(pf)
    k = max(2, int(np.ceil(c / passo))) + 1
    t = np.linspace(0, 1, k)
    V = np.zeros((k, n + 1, 3))
    P = np.vstack([pf, pf[:1]])
    q = np.column_stack([t * c, np.zeros(k), np.zeros(k)])
    bx, by = ruido(q, 0.9, s, 2) * torto, ruido(q, 0.9, s + 5, 2) * torto
    esp = 1 + ruido(q, 0.5, s + 9, 2) * 0.05
    g = (1 + (afina - 1) * t) * esp
    lx = P[None, :, 0] * g[:, None]
    ly = P[None, :, 1] * g[:, None]
    lz = np.repeat((t * c)[:, None], n + 1, 1)
    idx = np.concatenate([np.arange(n), [0]])
    fase = np.column_stack([np.tile(P[:, 0], k), np.tile(P[:, 1], k), lz.ravel() * 0.12])
    r1 = ruido(fase, 0.022, s + 21, 2).reshape(k, n + 1)
    r2 = ruido(np.column_stack([np.tile(P[:, 0], k), np.tile(P[:, 1], k), lz.ravel()]), 0.13, s + 33, 2).reshape(k, n + 1)
    d = np.maximum(np.linalg.norm(P, axis=1), 1e-6)
    e = (r1 * 0.55 + r2 * 0.8) * bruto
    lx = lx + e * (P[:, 0] / d)[None]
    ly = ly + e * (P[:, 1] / d)[None]
    # pontas lascadas: cada fibra acaba num comprimento diferente
    fib = ruido(np.column_stack([P[:, 0], P[:, 1] * 0.4, np.zeros(n + 1)]), 0.028, s + 50, 2)
    if quebra[0]:
        lz = lz + (1 - suave(0, 0.35, t))[:, None] * (fib * 0.5 + 0.5)[None] * quebra[0]
    if quebra[1]:
        lz = lz - suave(0.65, 1, t)[:, None] * (np.roll(fib, 3) * 0.5 + 0.5)[None] * quebra[1]
    V = p0 + (lx + bx[:, None])[..., None] * ex + (ly + by[:, None])[..., None] * ey + lz[..., None] * ez
    if tinta is None:
        tinta = 0.5 + rng.uniform(-0.11, 0.09)
    of = rng.uniform(0, 1, 2)
    if mat in FAIXAS:
        fx = FAIXAS[mat]
        i = int(rng.integers(len(fx) - 1))
        a, b = fx[i], fx[i + 1]
        m = (b - a) * 0.05
        inv = rng.random() < 0.5
        x = P[:, 0] / w + 0.5
        x = 1 - x if inv else x
        U = lz / METROS[mat] + of[0]
        W = np.repeat((1 - (a + m + x * (b - a - 2 * m)))[None], k, 0)
        ti = tinta - 0.10 * (np.abs(P[:, 1]) < h / 2 * 0.98)
        uv = np.stack([U, W], -1)
    else:
        per = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        uv = np.stack([np.repeat((per / esc + of[0])[None], k, 0), lz / esc + of[1]], -1)
        ti = np.full(n + 1, tinta)
    T = np.repeat(ti[None], k, 0) + r2 * 0.03
    i, j = np.meshgrid(np.arange(k - 1), np.arange(n), indexing="ij")
    A = (i * (n + 1) + j).ravel()
    F = np.column_stack([A, A + 1, A + n + 2, A + n + 1])
    M.junta(V.reshape(-1, 3), uv.reshape(-1, 2), F, mat, T.ravel())
    # topos
    for ponta, anel in ((0, V[0, :n]), (1, V[-1, :n])):
        ce = anel.mean(0)
        vv = np.vstack([anel, ce])
        o = rng.uniform(0, 1, 2)
        if mat in FAIXAS:
            uu = np.vstack([pf, [0, 0]])
            uu = np.column_stack([uu[:, 1] / 2 + o[0], np.repeat(1 - (a + b) / 2, n + 1) + uu[:, 0] * 0.02])
        else:
            uu = np.vstack([pf, [0, 0]]) / 0.6 + o
        J = np.arange(n)
        ff = np.column_stack([J, (J + 1) % n, np.full(n, n)])
        if ponta == 0:
            ff = ff[:, ::-1]
        M.junta(vv, uu, ff, mat, tinta - 0.14)


def grade(M, origem, eu, ev, nu, nv, W, H, mat, desl, metros, uv0=(0, 0), furos=(), tinta=0.5, corta=None, vira=False):
    """Painel subdividido. desl(P,u,v)->deslocamento na normal; furos: (u0,u1,v0,v1) em metros; corta(P)->bool."""
    origem, eu, ev = (np.asarray(a, float) for a in (origem, eu, ev))
    n = np.cross(eu, ev)
    if vira:
        n = -n
    u, v = np.meshgrid(np.linspace(0, W, nu + 1), np.linspace(0, H, nv + 1), indexing="ij")
    u, v = u.ravel(), v.ravel()
    P = origem + u[:, None] * eu + v[:, None] * ev
    U = np.column_stack([u / metros + uv0[0], v / metros + uv0[1]])
    d = desl(P, U)
    t = tinta(P, U) if callable(tinta) else tinta
    P = P + d[:, None] * n
    i, j = np.meshgrid(np.arange(nu), np.arange(nv), indexing="ij")
    i, j = i.ravel(), j.ravel()
    cu, cv = (i + 0.5) * W / nu, (j + 0.5) * H / nv
    ok = np.ones(len(i), bool)
    for a, b, c, e in furos:
        ok &= ~((cu > a) & (cu < b) & (cv > c) & (cv < e))
    A = i * (nv + 1) + j
    F = np.column_stack([A, A + nv + 1, A + nv + 2, A + 1])
    if vira:
        F = F[:, ::-1]
    if corta is not None:
        z = corta(P, d)
        ok &= ~z[F].all(1)
    F = F[ok]
    us, inv = np.unique(F, return_inverse=True)
    M.junta(P[us], U[us], inv.reshape(F.shape), mat, t[us] if np.ndim(t) else t)


_cubo = {}


def _esfera_cubo(n):
    if n in _cubo:
        return _cubo[n]
    V, F = [], []
    g = np.linspace(-1, 1, n + 1)
    b = 0
    for ax in range(3):
        for s in (-1, 1):
            a, c = np.meshgrid(g, g, indexing="ij")
            p = np.zeros((a.size, 3))
            p[:, ax] = s
            p[:, (ax + 1) % 3] = a.ravel()
            p[:, (ax + 2) % 3] = c.ravel()
            i, j = np.meshgrid(np.arange(n), np.arange(n), indexing="ij")
            A = (i * (n + 1) + j).ravel() + b
            f = np.column_stack([A, A + n + 1, A + n + 2, A + 1])
            F.append(f if s > 0 else f[:, ::-1])
            V.append(p)
            b += len(p)
    _cubo[n] = (np.vstack(V), np.vstack(F))
    return _cubo[n]


def pedra(M, c, tam, eixo=None, mat="rocha", n=7, redondo=0.35, bruto=0.10, tinta=None, metros=0.9, lascas=0, sem=()):
    """Pedra irregular dentro de uma caixa de tamanho tam. lascas: cortes planos; sem: faces (eixo, lado) que não aparecem."""
    V, F = _esfera_cubo(n)
    for ax, s in sem:
        F = np.where((np.arange(len(F)) // (n * n) == ax * 2 + (s > 0))[:, None], -1, F)
    F = F[F[:, 0] >= 0]
    s = int(rng.integers(1 << 20))
    p = 5.0 - 2.4 * redondo / 0.35 if not lascas else 9.0
    r = (np.abs(V) ** p).sum(1) ** (1 / p)
    X = V / r[:, None]
    for _ in range(lascas):
        q = rng.normal(0, 1, 3)
        q /= np.linalg.norm(q)
        X = X - np.maximum(0, X @ q - np.abs(q).sum() * rng.uniform(0.62, 0.84))[:, None] * q
    X = X * (1 + ruido(X * 1.0, 0.9, s, 3) * bruto)[:, None]
    tam = np.asarray(tam, float)
    X = X * tam / 2
    lado = np.abs(V).argmax(1)
    u = np.where(lado == 0, X[:, 1], X[:, 0])
    v = np.where(lado == 2, X[:, 1], X[:, 2])
    uv = np.column_stack([u, v]) / metros + rng.uniform(0, 1, 2)
    if eixo is not None:
        X = X @ np.asarray(eixo)
        if np.linalg.det(np.asarray(eixo)) < 0:
            F = F[:, ::-1]
    if tinta is None:
        tinta = 0.5 + rng.uniform(-0.13, 0.13)
    t = tinta + ruido(X + s % 97, 0.08, s, 2) * 0.05
    M.junta(X + np.asarray(c, float), uv, F, mat, t)


def torno(M, c, perfil, mat="barro", seg=28, torto=0.02, tinta=0.5, metros=0.5, eixo=None):
    """Peça de torno: perfil [(raio, z)] de baixo para cima (pode voltar por dentro)."""
    p = np.asarray(perfil, float)
    # suaviza o perfil
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    k = max(8, int(d[-1] / max(d[-1] / 26, 0.004)))
    s = np.linspace(0, d[-1], k)
    q = np.column_stack([np.interp(s, d, p[:, 0]), np.interp(s, d, p[:, 1])])
    for _ in range(2):
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    a = np.linspace(0, 2 * np.pi, seg + 1)
    sm = int(rng.integers(1 << 20))
    R = q[:, 0][:, None] * np.ones(seg + 1)
    X = np.stack([R * np.cos(a), R * np.sin(a), np.repeat(q[:, 1][:, None], seg + 1, 1)], -1).reshape(-1, 3)
    X = X + X * [1, 1, 0] * (ruido(X, p[:, 1].max() * 0.6 + 0.02, sm, 2) * torto)[:, None]
    U = np.stack([np.repeat((a / (2 * np.pi) * max(1, round(2 * np.pi * p[:, 0].max() / metros)))[None], k, 0),
                  np.repeat((s / metros)[:, None], seg + 1, 1)], -1).reshape(-1, 2) + rng.uniform(0, 1, 2)
    i, j = np.meshgrid(np.arange(k - 1), np.arange(seg), indexing="ij")
    A = (i * (seg + 1) + j).ravel()
    F = np.column_stack([A, A + 1, A + seg + 2, A + seg + 1])
    if eixo is not None:
        X = X @ np.asarray(eixo)
    M.junta(X + np.asarray(c, float), U, F, mat, tinta + ruido(X, 0.05, sm + 3, 2) * 0.06)


def cano(M, pts, r, mat="corda", seg=8, tinta=0.5, metros=0.12, trança=0.0, fecha=True, liso=4):
    """Tubo por uma linha de pontos (corda, galho, alça). r: raio ou lista de raios."""
    pts = np.asarray(pts, float)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    k = max(len(pts), (len(pts) - 1) * liso + 1)
    s = np.linspace(0, d[-1], k)
    q = np.column_stack([np.interp(s, d, pts[:, i]) for i in range(3)])
    for _ in range(liso):
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    rr = np.interp(s, d, np.broadcast_to(np.asarray(r, float), (len(pts),)))
    tg = np.gradient(q, axis=0)
    tg /= np.maximum(np.linalg.norm(tg, axis=1, keepdims=True), 1e-9)
    x = np.cross(tg[0], [0.3, 0.5, 0.81])
    x /= np.linalg.norm(x)
    X = []
    a = np.linspace(0, 2 * np.pi, seg + 1)
    for i in range(k):
        x = x - tg[i] * (x @ tg[i])
        x /= np.linalg.norm(x)
        y = np.cross(tg[i], x)
        rt = rr[i] * (1 + trança * np.cos(3 * a + s[i] / max(rr[i], 1e-4) * 0.9))
        X.append(q[i] + (rt * np.cos(a))[:, None] * x + (rt * np.sin(a))[:, None] * y)
    X = np.concatenate(X)
    U = np.stack([np.repeat((a / (2 * np.pi))[None], k, 0) * max(1, round(2 * np.pi * rr.max() / metros)) if rr.max() > 0.02
                  else np.repeat((a / (2 * np.pi) * 0.4)[None], k, 0), np.repeat((s / metros)[:, None], seg + 1, 1)], -1).reshape(-1, 2)
    i, j = np.meshgrid(np.arange(k - 1), np.arange(seg), indexing="ij")
    A = (i * (seg + 1) + j).ravel()
    M.junta(X, U + rng.uniform(0, 1, 2), np.column_stack([A, A + 1, A + seg + 2, A + seg + 1]), mat, tinta)
    if fecha:
        for w, fl in ((0, True), (k - 1, False)):
            an = X[w * (seg + 1):w * (seg + 1) + seg]
            J = np.arange(seg)
            f = np.column_stack([J, (J + 1) % seg, np.full(seg, seg)])
            M.junta(np.vstack([an, an.mean(0)]), np.zeros((seg + 1, 2)) + 0.3, f[:, ::-1] if fl else f, mat, tinta - 0.1)


def rolo(M, c, comp, r, d, mat="papel", voltas=2.6, tinta=0.5, fita=True, aberto=0.0):
    """Pergaminho enrolado, com a espiral aparecendo nas pontas. aberto: quanto fica desenrolado (m)."""
    ex, ey, ez = eixos(d)
    n = 60
    a = np.linspace(0, voltas * 2 * np.pi, n)
    R = np.linspace(r * 0.45, r, n)
    x, y = R * np.cos(a), R * np.sin(a)
    if aberto:
        m = 14
        t = np.linspace(0, 1, m + 1)[1:]
        dx, dy = -np.sin(a[-1]), np.cos(a[-1])
        x = np.concatenate([x, x[-1] + dx * aberto * t])
        y = np.concatenate([y, y[-1] + dy * aberto * t + 0.012 * np.sin(t * 5)])
        n += m
    k = 9
    z = np.linspace(-0.5, 0.5, k)
    arc = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
    sm = int(rng.integers(1 << 20))
    P = []
    for i in range(k):
        borda = 1 + 0.012 * ruido(np.column_stack([arc * 9, np.full(n, i // 5), np.zeros(n)]), 0.2, sm)
        P.append(np.asarray(c, float) + x[:, None] * ex + y[:, None] * ey + (z[i] * comp * borda)[:, None] * ez)
    P = np.concatenate(P)
    U = np.column_stack([np.tile(arc / arc[-1], k), np.repeat(z + 0.5, n)])
    i, j = np.meshgrid(np.arange(k - 1), np.arange(n - 1), indexing="ij")
    A = (i * n + j).ravel()
    F = np.column_stack([A, A + 1, A + n + 1, A + n])
    M.junta(P, U, F, mat, tinta)
    M.junta(P, U, F[:, ::-1], mat, tinta - 0.12)
    if fita and not aberto:
        for z0 in (-0.02, 0.018):
            b = np.linspace(0, 2 * np.pi, 15)
            cano(M, np.asarray(c) + z0 * ez + (r * 1.03) * (np.cos(b)[:, None] * ex + np.sin(b)[:, None] * ey), 0.0028, "corda", 5, 0.35, liso=1, fecha=False)


# ---------------------------------------------------------------- objetos escaneados (Poly Haven)

_props, _simples = {}, {}


SOLTOS = ("boulder_01",)          # vêm com os triângulos soltos: sem soldar, não dá para simplificar


def _carrega(nome):
    if nome in _props:
        return _props[nome]
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(FONTES, "modelos", nome, nome + ".gltf"))
    novos = [o for o in bpy.data.objects if o not in antes]
    r = {}
    for o in novos:
        if o.type == "MESH":
            me = o.data
            me.transform(o.matrix_world)
            if nome in SOLTOS:
                b = bmesh.new()
                b.from_mesh(me)
                bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
                b.to_mesh(me)
                b.free()
                if "custom_normal" in me.attributes:
                    me.attributes.remove(me.attributes["custom_normal"])
                me.shade_smooth()
            r[o.name.split(".")[0]] = me
    for o in novos:
        bpy.data.objects.remove(o)
    _props[nome] = r
    return r


def prop(nome, pos, giro=(0, 0, 0), escala=1.0, partes=None, tris=None, tinta=0.5, base="chao", obj=None, mat=None):
    """Copia um objeto escaneado para a cena. base: 'chao' centra em x,y e apoia em z; None mantém a origem."""
    import mathutils
    chave = (nome, tuple(partes) if partes else None, tris)
    if chave not in _simples:                    # juntar e simplificar custa caro: uma vez por modelo
        ms = _carrega(nome)
        ks = [k for k in ms if partes is None or k in partes]
        assert ks, (nome, list(ms))
        obs = []
        for k in ks:
            o = bpy.data.objects.new(k, ms[k].copy())
            bpy.context.scene.collection.objects.link(o)
            obs.append(o)
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        if len(obs) > 1:
            bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        if tris and n > tris:
            d = o.modifiers.new("d", "DECIMATE")
            d.ratio = tris / n
            bpy.ops.object.modifier_apply(modifier="d")
        _simples[chave] = o.data
        bpy.data.objects.remove(o)
    o = bpy.data.objects.new(nome, _simples[chave].copy())
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    v = np.zeros(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    if base:
        v = v - [(v[:, 0].min() + v[:, 0].max()) / 2, (v[:, 1].min() + v[:, 1].max()) / 2, v[:, 2].min()]
    v = v * escala
    R = np.array(mathutils.Euler(giro, "XYZ").to_matrix())
    v = v @ R.T + np.asarray(pos, float)
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    vidro = [i for i, m in enumerate(o.data.materials) if m.name.endswith(("_glass", "_flame", "_lamp"))]
    if vidro:                    # vidros opacos tampariam a chama
        b = bmesh.new()
        b.from_mesh(o.data)
        bmesh.ops.delete(b, geom=[f for f in b.faces if f.material_index in vidro], context="FACES")
        b.to_mesh(o.data)
        b.free()
    if mat:
        o.data.materials.clear()
        o.data.materials.append(material(mat))
        o.data.polygons.foreach_set("material_index", np.zeros(len(o.data.polygons), np.int32))
    if "tinta" in o.data.attributes:
        o.data.attributes.remove(o.data.attributes["tinta"])
    o.data.attributes.new("tinta", "FLOAT", "POINT").data.foreach_set("value", np.full(len(o.data.vertices), tinta, np.float32))
    for c in list(o.data.color_attributes):
        o.data.color_attributes.remove(c)
    o.name = (obj or "obj") + "_" + nome
    return o
