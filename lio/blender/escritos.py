"""Desenha o que o Lio encontra para ler: as folhas do senhor, o diário e o retrato do avô, e o mapa.

Uso: python escritos.py [nomes|criaturas|diario|manual|mapa|retrato]     grava lio/assets/escritos/  (sem argumento, faz tudo)
São só os traços de tinta, com fundo transparente: o papel e os textos entram no jogo (scripts/ui/folha.gd e textos/escritos.json).
Os desenhos saem do que existe: as criaturas, da arte do Guilherme; os bonecos, o carvalho e o cajado, dos modelos do jogo.
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
from runas import sinal  # noqa: E402

RAIZ = os.path.normpath(os.path.join(AQUI, "..", ".."))
ARTE = os.path.join(RAIZ, "contexto", "referencias")
PARA = os.path.join(AQUI, "..", "assets", "escritos")
TINTA = (38, 24, 14)
r = np.random.default_rng(12)


def borra(a, s):
    """Desfoque gaussiano em ponto flutuante, primeiro nas linhas e depois nas colunas."""
    a = np.asarray(a, np.float32)
    n = max(1, int(s * 3 + .5))
    j = max(1, int(round(s * .95)))
    k = np.exp(-.5 * (np.arange(-n, n + 1) / s) ** 2)
    k /= k.sum()
    for _ in range(2):
        if s < 12:
            q = np.pad(a, ((0, 0), (n, n)), "edge")
            a = sum(k[i] * q[:, i:i + a.shape[1]] for i in range(2 * n + 1))
        else:                                       # largo: três médias corridas dão a mesma curva
            for _ in range(3):
                c = np.cumsum(np.pad(a, ((0, 0), (j + 1, j)), "edge"), 1, dtype=np.float64)
                a = ((c[:, 2 * j + 1:] - c[:, :-2 * j - 1]) / (2 * j + 1)).astype(np.float32)
        a = a.T
    return a


suave = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def fonte(tam, qual="la-belle-aurore"):
    """A mesma letra do jogo; o PIL precisa dela em ttf."""
    from fontTools.ttLib import TTFont
    b = io.BytesIO()
    f = TTFont(os.path.join(AQUI, "..", "assets", "fontes", qual + "-latin-400-normal.woff2"))
    f.flavor = None
    f.save(b)
    b.seek(0)
    return ImageFont.truetype(b, tam)


def ruido(w, h, escala, semente=1):
    g = np.random.default_rng(semente)
    a = sum(np.asarray(Image.fromarray(g.random((max(2, int(h / e)), max(2, int(w / e)))).astype(np.float32), "F").resize((w, h), Image.BICUBIC)) * p for e, p in ((escala, .6), (escala / 2.3, .3), (escala / 5, .1)))
    return (a - a.min()) / (a.max() - a.min())


def grava(tinta, nome):
    """0 = papel, 1 = tinta cheia. A pena falha um pouco e a tinta desbotou por igual."""
    h, w = tinta.shape
    a = np.clip(tinta, 0, 1) * (.72 + .28 * ruido(w, h, 60, 5)) * (.86 + .14 * ruido(w, h, 5, 6))
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = TINTA
    im[..., 3] = a * 235
    os.makedirs(PARA, exist_ok=True)
    Image.fromarray(im).save(os.path.join(PARA, nome + ".png"))


def pena(cinza, dentro, traco=1.5, escuro=1.0):
    """De uma imagem para bico de pena: contornos e hachura nas sombras. `dentro` = 1 onde há desenho."""
    h, w = cinza.shape
    base = borra(cinza * dentro, 26) / np.maximum(borra(dentro, 26), .05)
    x = np.clip(.52 + (cinza - base) * 2.6 + (base - .28) * .7, 0, 1) * dentro + (1 - dentro)
    d = borra(x, traco) - .965 * borra(x, traco * 1.7)
    linhas = 1 - np.clip(1 + np.tanh((d - .012) * 75), 0, 1)
    borda = np.clip(np.hypot(*np.gradient(borra(dentro, traco))) * 7, 0, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    treme = ruido(w, h, 40, 9) * 10
    tom = borra(x, 2.2)
    risco = lambda a, passo: .5 + .5 * np.cos(2 * np.pi * (xx * np.cos(a) + yy * np.sin(a) + treme) / passo)
    hac = np.maximum(suave(.55, .85, risco(.75, 7.5)) * suave(.62, .42, tom), suave(.55, .85, risco(2.35, 7.0)) * suave(.40, .24, tom))
    hac = np.maximum(hac, suave(.22, .08, tom) * .85)
    return np.clip(np.maximum(linhas * .95, hac * .72 * escuro) * dentro + borda * .9, 0, 1)


def cola(folha, desenho, x, y):
    h, w = desenho.shape
    a = folha[y:y + h, x:x + w]
    a[:] = np.maximum(a, desenho[:a.shape[0], :a.shape[1]])


def risca(d, a, b, larg=4, treme=3.0):
    """Um traço à mão, de a até b."""
    n = 24
    t = np.linspace(0, 1, n)
    p = np.outer(1 - t, a) + np.outer(t, b)
    p += np.cumsum(r.normal(0, treme / 9, (n, 2)), 0) + np.sin(t * np.pi)[:, None] * r.uniform(-treme, treme, 2)
    for i in range(n - 1):
        d.line([tuple(p[i]), tuple(p[i + 1])], fill=255, width=max(1, int(round(larg * (1 - .55 * abs(t[i] - .4))))))


def marca(d, x, y, q, larg):
    """O círculo partido: duas metades que não se encontram."""
    d.arc([x - q, y - q, x + q, y + q], -68, 118, fill=255, width=larg)
    d.arc([x - q - .24 * q, y - q + .16 * q, x + q - .24 * q, y + q + .16 * q], 138, 268, fill=255, width=larg)


def branca(w=900, h=1240):
    im = Image.new("L", (w, h), 0)
    return im, ImageDraw.Draw(im)


def num(im, raio=.7):
    return np.asarray(im.filter(ImageFilter.GaussianBlur(raio)), np.float32) / 255


# ------------------------------------------------------------------ as folhas do senhor

def nomes():
    im, d = branca()
    f = fonte(92)
    for k, n in enumerate(("Vau", "Moinho", "Santa Pedra", "Olmo", "Ribeira", "Carvalhal", "Alta")):
        x, y = 170 + int(r.integers(-14, 15)), 130 + k * 138
        d.text((x, y), n, font=f, fill=235)
        q = d.textbbox((x, y), n, font=f)
        m = (q[1] + q[3]) / 2
        if n == "Carvalhal":
            d.text((q[2] + 46, y - 34), "?", font=fonte(150), fill=255)
            risca(d, (q[0] - 6, q[3] + 12), (q[2] + 14, q[3] + 4), 4)
        else:
            for _ in range(2):
                risca(d, (q[0] - 26 + r.uniform(-8, 8), m + r.uniform(-4, 14)), (q[2] + 26 + r.uniform(-8, 8), m + r.uniform(-14, 6)), 6, 6)
    marca(d, 806, 1150, 30, 5)
    grava(num(im), "nomes")
    im, d = branca()
    marca(d, 806, 1150, 30, 5)
    grava(num(im), "marca")


def recorta(caixa, larg):
    """Uma criatura da arte: tons de cinza e a silhueta dela contra o fundo liso."""
    im = Image.open(os.path.join(ARTE, "lio_criaturas_22-12.jpg")).convert("RGB").crop(caixa)
    im = im.resize((larg, int(larg * im.height / im.width)), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    c = a @ np.array([.3, .59, .11], np.float32)
    fundo = np.median(np.concatenate([a[:, :6].reshape(-1, 3), a[:, -6:].reshape(-1, 3)]), 0)
    longe = np.abs(a - fundo).max(2)
    m = borra((longe > .085).astype(np.float32), 2.2)
    m = borra((m > .5).astype(np.float32), 1.0)
    return c, m


def criaturas():
    im, d = branca()
    marca(d, 806, 1150, 30, 5)
    F = num(im)
    for caixa, larg, x, y in (((14, 395, 325, 672), 445, 26, 215), ((384, 224, 624, 672), 345, 515, 40)):
        c, m = recorta(caixa, larg)
        m[-26:] *= np.linspace(1, 0, 26)[:, None]              # sem o chão da arte
        x_ = np.arange(m.shape[1])
        m *= suave(0, 34, x_) * suave(0, 34, x_[::-1])         # o traço acaba antes de a arte acabar
        cola(F, pena(c, m), x, y)
    p = Image.open(os.path.join(AQUI, "..", "assets", "environments", "arredores", "pegada.png")).convert("RGBA").resize((290, 290), Image.LANCZOS)
    a = np.asarray(p, np.float32)[..., 3] / 255
    a = borra(a, 1.5)
    cola(F, pena(1 - a * .75, suave(.10, .35, a), 1.8), 84, 928)
    grava(F, "criaturas")


# ------------------------------------------------------------------ o diário do avô: páginas da esquerda

def runas(d, x0, y0, x1, y1, lado=40, falha=.12):
    """Linhas de letras que o Lio não lê, com palavras de tamanhos diferentes."""
    y = y0
    while y < y1 - lado:
        x = x0 + r.uniform(0, 10)
        fim = x1 - (r.uniform(60, 330) if r.random() < .22 else 0)
        while x < fim - lado:
            for _ in range(int(r.integers(2, 7))):
                if x > fim - lado * .7:
                    break
                s = Image.new("L", (64 * 4, 64 * 4))
                sinal(ImageDraw.Draw(s), 0, r)
                s = s.resize((lado, lado), Image.LANCZOS).rotate(r.uniform(-5, 5))
                d.bitmap((int(x), int(y + r.uniform(-2, 2))), s, fill=int(r.uniform(190, 250)))
                x += lado * .74
            x += lado * .55
        y += lado * 1.42


def modelo(arquivo, nomes_, camera, alvo, w, h, lente=50, gira=None):
    """Uma peça do jogo fotografada contra o branco: devolve tons de cinza e silhueta."""
    import bpy
    from mathutils import Vector
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(AQUI, "..", "assets", arquivo))
    for o in list(bpy.data.objects):
        if o.type == "MESH" and nomes_ and not o.name.startswith(tuple(nomes_)):
            bpy.data.objects.remove(o)
    barro = bpy.data.materials.new("barro")
    barro.use_nodes = True
    barro.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.55, .55, .55, 1)
    barro.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 1
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.materials.clear()
            o.data.materials.append(barro)
            if gira:
                gira(o)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = False
    sc.render.film_transparent = True
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (.35, .35, .35, 1)
    s = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    s.data.energy, s.data.angle = 3.2, .1
    s.rotation_euler = (.75, .35, -.6)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = lente
    cam.location = camera
    cam.rotation_euler = (Vector(alvo) - Vector(camera)).to_track_quat("-Z", "Y").to_euler()
    for o in (s, cam):
        sc.collection.objects.link(o)
    sc.camera = cam
    sc.render.filepath = "/tmp/escrito_modelo.png"
    bpy.ops.render.render(write_still=True)
    a = np.asarray(Image.open("/tmp/escrito_modelo.png").convert("RGBA"), np.float32) / 255
    return a[..., :3].mean(2), a[..., 3]


def diario():
    W, H = 800, 1080
    # 1, 4 e 6: só letras
    for k, (y1, lado) in {1: (930, 42), 4: (980, 40), 6: (620, 44)}.items():
        im, d = branca(W, H)
        runas(d, 95, 110, 715, y1, lado)
        if k == 6:
            marca(d, 400, 800, 74, 9)
        grava(num(im), "diario_%d" % k)
    # 2: os três bonecos do quintal
    c, m = modelo("environments/arredores/arredores.glb", ["boneco_"], (-1.2, -3.2, 1.7), (.62, .1, .82), 720, 560, 48, _enfileira)
    im, d = branca(W, H)
    runas(d, 95, 100, 715, 330, 40)
    runas(d, 150, 930, 640, 1000, 34)
    F = num(im)
    cola(F, pena(c, m), 40, 350)
    grava(F, "diario_2")
    # 3: o carvalho e o oco
    c, m = modelo("environments/arredores/arredores.glb", ["quintal_carvalho"], (2.6, 6.4, 1.75), (7.5, 8.7, 2.55), 740, 800, 30)
    im, d = branca(W, H)
    runas(d, 95, 900, 715, 1010, 36)
    F = num(im)
    cola(F, pena(c, m), 30, 70)
    grava(F, "diario_3")
    # 5: o embrulho, ainda fechado (o caderno não conta o que há dentro)
    c, m = modelo("environments/achados/achados.glb", ["embrulho"], (1.66, -2.35, .30), (0, 0, -.13), 420, 900, 50)
    im, d = branca(W, H)
    runas(d, 440, 130, 730, 860, 36)
    F = num(im)
    cola(F, pena(c, m, 1.2), 30, 90)
    grava(F, "diario_5")


# ------------------------------------------------------------------ o manual da cabana

def relevo(w, h, caps, luz=(-.55, -.62, .56)):
    """Formas roliças (a, b, raio em a, raio em b), unidas e iluminadas: serve de modelo para o bico de pena."""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    z = np.zeros((h, w), np.float32)
    for a, b, ra, rb in caps:
        a, b = np.float32(a), np.float32(b)
        d = b - a
        t = np.clip(((xx - a[0]) * d[0] + (yy - a[1]) * d[1]) / max(1e-6, float(d @ d)), 0, 1)
        q = np.hypot(xx - a[0] - t * d[0], yy - a[1] - t * d[1])
        ra_ = ra + (rb - ra) * t
        z = np.maximum(z, np.sqrt(np.maximum(ra_ ** 2 - q ** 2, 0)))
    dentro = (z > 0).astype(np.float32)
    zz = borra(z, 1.6)
    gy, gx = np.gradient(zz)
    n = np.stack([-gx, -gy, np.ones_like(gx)], 2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return np.clip(n @ (np.float32(luz) / np.linalg.norm(luz)), 0, 1) * .8 + .12, borra(dentro, .8)


def _labareda(d, x, y, q):
    """Três línguas de fogo, uma dentro da outra, com o pé em (x, y) e altura q."""
    for alto, larg, dx, grossa, forca in ((1.0, .32, 0, 10, 250), (.82, .25, .05, 5, 215), (.64, .17, .02, 7, 235), (.40, .09, -.03, 5, 220)):
        for lado in (-1, 1):
            p = []
            for t in np.linspace(0, 1, 40):
                v = q * alto
                b = np.sin(np.pi * t ** .62) ** .85 * larg * q * (1 + .22 * np.sin(6.5 * t + lado + 9 * dx))
                p.append((x + dx * q + lado * b + .10 * q * t * t * np.sin(3.2 * t + 1.2), y - v * t))
            for k in range(len(p) - 1):
                d.line([p[k], p[k + 1]], fill=forca, width=max(1, int(round(grossa * (1 - .72 * k / len(p))))))
    for k in range(9):                              # faíscas
        a, b = x + q * r.uniform(-.34, .34), y - q * r.uniform(.85, 1.35)
        d.ellipse([a - 2.2, b - 2.2, a + 2.2, b + 2.2], fill=200)


def _raiz(caps, p, an, ra, g, foge, fina=5.0):
    """Uma raiz que afina, solta filhas e se enrola para longe do fogo."""
    p = np.array(p, float)
    while ra > fina:
        q = p + 13 * np.array([np.cos(an), np.sin(an)])
        caps.append((tuple(p), tuple(q), ra, ra * .978))
        d = q - foge
        perto = np.exp(-(np.hypot(*d) / 250) ** 2)
        quer = np.arctan2(d[1], d[0])
        an += g.normal(0, .10) + .55 * perto * np.sin(quer - an)
        if perto > .30:                          # a ponta se enrola para trás e seca
            an -= .20
            ra *= .955
        if q[1] < 330:
            ra *= .90
        if g.random() < .035 and ra > 10:
            _raiz(caps, q, an + g.choice([-1, 1]) * g.uniform(.5, .9), ra * .55, g, foge, fina)
        p, ra = q, ra * .978


def manual():
    W, H = 800, 1080
    # 1: a mão aberta que solta o fogo
    im, d = branca(W, H)
    runas(d, 95, 90, 715, 230, 38)
    _labareda(d, 392, 500, 250)
    c, m = mao_do_lio(640, 620)
    F = num(im)
    F[330:950, 80:720] *= 1 - np.clip(borra(m, 2) * 1.6, 0, 1)
    cola(F, pena(c, m, 1.2), 80, 330)
    grava(F, "manual_1")
    # 2: a raiz roxa e o fogo que a encolhe
    im, d = branca(W, H)
    runas(d, 95, 95, 715, 215, 36)
    _labareda(d, 590, 900, 260)
    F = num(im)
    g = np.random.default_rng(11)
    caps = []
    for k in range(6):
        _raiz(caps, (70 + 40 * k, 990 - 8 * k), -1.35 + .15 * k + g.normal(0, .08), 25 - 1.6 * k, g, np.array([600.0, 790.0]))
    c, m = relevo(W, H, caps)
    cola(F, pena(c, m, 1.3), 0, 0)
    grava(F, "manual_2")


def mao_do_lio(w, h):
    """A mão esquerda do modelo, aberta, vista pela palma (fotografada no Blender por foto_mao.py)."""
    import shutil
    import subprocess
    import tempfile
    para = os.path.join(tempfile.gettempdir(), "lio_mao.png")
    blender = os.environ.get("BLENDER") or shutil.which("blender") or "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe"
    subprocess.run([blender, "--background", "--python", os.path.join(AQUI, "foto_mao.py"), "--", para, str(w), str(h)], check=True, stdout=subprocess.DEVNULL)
    a = np.asarray(Image.open(para).convert("RGBA"), np.float32) / 255
    return a[..., :3].mean(2), a[..., 3]


def _enfileira(o):
    k = int(o.name[7])
    v = np.array([q[:] for q in o.bound_box])
    o.location = (k * .95 - (v[:, 0].min() + v[:, 0].max()) / 2 - .2 * (k == 2), k * .25, 0)


# ------------------------------------------------------------------ o mapa

def mapa():
    a = np.asarray(Image.open(os.path.join(AQUI, "dados", "mapa_do_avo.png")).convert("L"), np.float32) / 255
    grava(np.clip((1 - a) * 1.08, 0, 1), "mapa")


# ------------------------------------------------------------------ o retrato, pintado a óleo

def pinta(alvo, tamanhos=(26, 13, 7, 4), semente=3):
    """Pinceladas curtas seguindo as formas, das largas às finas."""
    g = np.random.default_rng(semente)
    h, w = alvo.shape[:2]
    tela = Image.new("RGB", (w, h), (52, 40, 28))
    for q in tamanhos:
        ref = np.stack([borra(alvo[..., k], q * .45) for k in range(3)], 2)
        cz = borra(ref.mean(2), q * .5)
        gy, gx = np.gradient(cz)
        d = ImageDraw.Draw(tela)
        atual = np.asarray(tela, np.float32) / 255
        passo = max(2, int(q * .55))
        pts = [(x, y) for y in range(0, h, passo) for x in range(0, w, passo)]
        g.shuffle(pts)
        for x, y in pts:
            x = min(w - 1, max(0, x + int(g.integers(-passo, passo + 1))))
            y = min(h - 1, max(0, y + int(g.integers(-passo, passo + 1))))
            if q < 20 and np.abs(ref[y, x] - atual[y, x]).max() < .035:
                continue
            a = np.arctan2(gx[y, x], -gy[y, x]) if np.hypot(gx[y, x], gy[y, x]) > .0012 else .9 + g.normal(0, .5)
            a += g.normal(0, .12)
            c = np.clip(ref[y, x] * 255 * g.uniform(.94, 1.06) + g.normal(0, 3, 3), 0, 255).astype(int)
            comp = q * g.uniform(1.1, 2.3)
            v = np.array([np.cos(a), np.sin(a)]) * comp / 2
            n = np.array([-v[1], v[0]]) / comp * q * .62
            for e in np.linspace(-1, 1, 4):                       # as cerdas do pincel
                k = tuple(int(t) for t in np.clip(c * (1 + .05 * e * g.choice([-1, 1])), 0, 255))
                d.line([tuple(np.array([x, y]) - v + n * e), tuple(np.array([x, y]) + v + n * e)], fill=k, width=max(1, int(q * .34)))
    return tela.filter(ImageFilter.GaussianBlur(.6))


def retrato():
    im = Image.open(os.path.join(ARTE, "lio_referencia_21-12.png")).convert("RGB").crop((101, 238, 259, 448)).resize((632, 840), Image.LANCZOS)
    a = np.asarray(im, np.float32) / 255
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    # fundo terroso e roupa apagada: só o rosto e as mãos do tempo aparecem
    claro = a.mean(2)
    fundo = suave(.055, .0, np.abs(a - np.array([.165, .165, .165])).max(2)) * (yy < h * .80)
    fundo = suave(.35, .75, borra(fundo, 5))
    terra = np.array([.21, .155, .095]) * (.55 + .75 * np.exp(-(((xx / w - .36) / .42) ** 2 + ((yy / h - .36) / .40) ** 2)))[..., None]
    a = a * (1 - fundo[..., None]) + terra * fundo[..., None]
    baixo = suave(.60, .95, yy / h)[..., None]
    a = a * (1 - .62 * baixo) + a.mean(2, keepdims=True) * np.array([.60, .47, .33]) * .55 * baixo
    a *= (1.06 - .36 * suave(.30, 1.05, np.hypot((xx / w - .47) * 1.15, yy / h - .40)))[..., None]
    p = np.asarray(pinta(np.clip(a * 1.12, 0, 1)), np.float32) / 255
    # verniz velho, trama da tela e craquelado
    p = p * np.array([1.04, .94, .74]) + np.array([.030, .021, .008])
    p *= (1 + .035 * np.sin(xx * 1.9) * np.sin(yy * 1.9))[..., None]
    g = np.random.default_rng(8)
    s = g.random((240, 2)) * [w, h]
    P = np.stack([xx[::2, ::2], yy[::2, ::2]], 2).reshape(-1, 1, 2) + 9 * (np.stack([ruido(w, h, 30, 21), ruido(w, h, 30, 22)], 2)[::2, ::2].reshape(-1, 1, 2) - .5)
    dist = np.partition(np.sqrt(((P - s[None]) ** 2).sum(2)), 1, 1)
    trinca = suave(1.5, .2, dist[:, 1] - dist[:, 0]).reshape(P[:, 0, 0].reshape(xx[::2, ::2].shape).shape)
    trinca = np.asarray(Image.fromarray(trinca.astype(np.float32), "F").resize((w, h), Image.BICUBIC)) * suave(.35, .7, ruido(w, h, 120, 23))
    p *= (1 - .42 * trinca)[..., None]
    p *= (.80 + .20 * ruido(w, h, 180, 24))[..., None]
    os.makedirs(PARA, exist_ok=True)
    Image.fromarray((np.clip(p, 0, 1) * 255).astype(np.uint8)).save(os.path.join(PARA, "retrato.jpg"), quality=91)


if __name__ == "__main__":
    quais = sys.argv[1:] or ["nomes", "criaturas", "diario", "mapa", "retrato"]
    for q in quais:
        globals()[q]()
        print("OK", q, flush=True)
