"""O que o Lio encontra: a vela que ele leva na mão, as folhas do senhor, o que o avô escondeu (cajado no pano, retrato e diário)
e, na viagem, o galho que vira lança, os gravetos da fogueira e a pegada da lebre.

Uso: python casa/achados.py   -> assets/environments/achados/achados.glb (os materiais são postos por scripts/environments/pecas_lenha.gd)
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
from base import Malha, cano, peca, prop, ruido, suave
from casa import livro
from saida import RAIZ, grava_glb, primitivas

base.MATERIAIS["retrato"] = base.MATERIAIS["papel"]            # a pintura (blender/escritos.py) entra no jogo
pecas = {}
r = np.random.default_rng(44)
malha = lambda a, b: np.array([(i * b + j, i * b + b + j, i * b + b + j + 1, i * b + j + 1) for i in range(a - 1) for j in range(b - 1)])


def eixo(z):
    """A curva do cajado (blender/cajado.py), para o pano seguir a madeira."""
    k = np.minimum(1, np.abs(z) / .30) ** 2
    return np.column_stack([(.030 * np.sin(z * 4.1 + .3) + .010 * np.sin(z * 11)) * k, (.024 * np.sin(z * 3.3 + 1.9) + .008 * np.sin(z * 13 + 1)) * k, z])


def embrulho():
    """O cajado enrolado em pano, volta sobre volta, e amarrado como quem embrulha uma criança."""
    M = Malha()
    n, m = 190, 33
    z, a = np.linspace(-1.13, .84, n), np.linspace(0, 2 * np.pi, m)
    Zz, Aa = (q.ravel() for q in np.meshgrid(z, a, indexing="ij"))
    volta = (Aa / (2 * np.pi) + Zz * 5.2 + .10 * np.sin(Zz * 9)) % 1.0          # a beira de cada volta do pano
    R = .034 + .010 * suave(-.9, .2, Zz) + .034 * suave(.42, .62, Zz)
    nos = (-.98, -.52, -.06, .36, .70)
    for q in nos:
        R -= (.010 + .012 * (q > .6)) * np.exp(-((Zz - q) / .022) ** 2)
    R += .0085 * (1 - volta) ** 1.5 + .006 * ruido(np.column_stack([np.cos(Aa), np.sin(Aa), Zz * 9]), .55, 5, 3)
    R += .0045 * np.sin(Aa * 7 + Zz * 30) * suave(.05, .0, np.min(np.abs(Zz[:, None] - np.array(nos)), 1))
    ponta = suave(-1.13, -1.06, Zz) * (1 - .55 * suave(.74, .79, Zz) + .30 * suave(.79, .84, Zz))
    P = eixo(Zz) + np.column_stack([np.cos(Aa) * R * ponta, np.sin(Aa) * R * ponta, Zz * 0])
    P[:, 0] += .022 * suave(.42, .62, Zz) * suave(.84, .70, Zz)                     # o braço torto faz volume
    tinta = .46 + .10 * (volta > .06) - .16 * (volta < .10) + .06 * ruido(P, .10, 9, 2)
    M.junta(P, np.column_stack([Aa * .05, Zz]) / .30, malha(n, m)[:, ::-1], "tecido", tinta)
    for q in nos:
        c = eixo(np.array([q]))[0]
        rr = .036 + .010 * float(suave(-.9, .2, q)) + .020 * (q > .3) + .010 * (q > .6)
        for k in range(3):
            t = np.linspace(0, 2 * np.pi, 25)
            cano(M, np.column_stack([c[0] + np.cos(t) * rr, c[1] + np.sin(t) * rr, q + (k - 1) * .0085 + .004 * np.sin(t + k * 2)]), .0042, "corda", 6, .46, trança=.18, liso=2, fecha=False)
        g = r.uniform(0, 6.28)
        o = c + [np.cos(g) * rr, np.sin(g) * rr, 0]
        for s in (-1, 1):
            f = np.array([np.cos(g + s * .7), np.sin(g + s * .7), 0])
            cano(M, [o, o + f * .018 + [0, 0, .004], o + f * .030 + [0, 0, -.020], o + f * .034 + [0, 0, -.055 - r.uniform(0, .02)]], .0036, "corda", 6, .5, trança=.18, liso=3)
    pecas["embrulho"] = M.objeto("embrulho")


def retrato():
    """Moldura simples de madeira e a tela pintada; de pé, virado para -Y (Godot: +Z)."""
    M = Malha()
    w, h, b = .168, .223, .026
    k = dict(mat="madeira", cima=(0, -1, 0), chanfro=.004, bruto=.0012, torto=.0006, passo=.03, esc=.4)
    for s in (-1, 1):
        peca(M, (s * (w + b) / 2, 0, -h / 2 - b), (s * (w + b) / 2, 0, h / 2 + b), b, .020, tinta=.40, **k)
        peca(M, (-w / 2 - b * .98, -.001, s * (h + b) / 2), (w / 2 + b * .98, -.001, s * (h + b) / 2), b, .020, tinta=.44, **k)
        peca(M, (s * (w / 2 - .001), -.008, -h / 2), (s * (w / 2 - .001), -.008, h / 2), .005, .008, tinta=.70, **k)
        peca(M, (-w / 2, -.008, s * (h / 2 - .001)), (w / 2, -.008, s * (h / 2 - .001)), .005, .008, tinta=.70, **k)
    peca(M, (0, .006, -h / 2 - .01), (0, .006, h / 2 + .01), w + .02, .004, tinta=.30, **k)
    n, m = 9, 11
    u, v = (q.ravel() for q in np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"))
    P = np.column_stack([(u - .5) * w, -.004 - .0012 * np.sin(u * np.pi) * np.sin(v * np.pi), (v - .5) * h])
    M.junta(P, np.column_stack([u, v]), malha(n, m), "retrato", .5)
    pecas["retrato"] = M.objeto("retrato")


def diario():
    """Caderno grosso, deitado, com a capa para cima: tira de couro em volta e o círculo partido em metal."""
    M = Malha()
    w, h, e = .170, .235, .056
    livro(M, (0, 0, 0), w, h, e, 0, .34)
    t = e / 2 + .0055
    for x in (-w * .20, w * .24):                                        # as duas tiras que o fecham
        cano(M, [(x, -h / 2 - .004, -t), (x, -h / 2 - .006, 0), (x, -h / 2 - .003, t), (x + .002, 0, t + .001), (x, h / 2 + .003, t), (x, h / 2 + .004, 0), (x, h / 2 + .003, -t)], .0036, "couro", 6, .22, liso=5)
    for x in (-1, 1):
        for y in (-1, 1):                                                # cantoneiras
            peca(M, (x * (w / 2 - .016), y * (h / 2 - .003), t - .002), (x * (w / 2 - .003), y * (h / 2 - .016), t - .002), .020, .003, "ferro", chanfro=.0008, nx=1, ny=1, bruto=.0004, torto=0, tinta=.5)
    q = .030
    for ini, fim, dx, dy in ((-68, 118, 0, 0), (138, 268, -.24 * q, -.16 * q)):
        g = -np.radians(np.linspace(ini, fim, 22))
        cano(M, np.column_stack([.002 + dx + q * np.cos(g), dy + q * np.sin(g), np.full(22, t + .001)]), .0021, "ferro", 7, .75, liso=2)
    pecas["diario"] = M.objeto("diario")


def folha():
    """Uma folha solta, meio enrolada pela idade; deitada, com o alto para +Y."""
    M = Malha()
    n, m = 15, 19
    u, v = (q.ravel() for q in np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"))
    w, h = .190, .262
    z = .020 * np.maximum(0, np.abs(v - .5) * 2 - .62) ** 1.5 * (1 + .5 * u) + .008 * (u - .5) ** 2 + .004 * ruido(np.column_stack([u, v, u * 0]), .35, 3, 2) + .002
    P = np.column_stack([(u - .5) * w, (v - .5) * h, z])
    M.junta(P, np.column_stack([u, v]), malha(n, m), "papel", .5)
    pecas["folha"] = M.objeto("folha")


def vela():
    """Castiçal de madeira com a vela acesa; a origem fica onde a mão fecha."""
    o = prop("wooden_candlestick", (0, 0, 0), base=None, tris=4200, obj="vela")
    v = np.zeros(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3)
    v = (v - [(v[:, 0].min() + v[:, 0].max()) / 2, (v[:, 1].min() + v[:, 1].max()) / 2, v[:, 2].min()]) * 1.05
    alto = v[:, 2].max()
    v[:, 2] -= alto * .34
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    o.name = "vela"
    pecas["vela"] = o


def _torto(z):
    """O galho escolhido: quase reto, e reto de todo onde a mão fecha."""
    k = np.minimum(1, np.abs(z) / .22) ** 2
    return np.column_stack([(.013 * np.sin(z * 2.6 + .4) + .004 * np.sin(z * 9)) * k, (.011 * np.sin(z * 2.1 + 2.2) + .003 * np.sin(z * 11 + 1)) * k, z])


def _vara(nome, talhada):
    """Galho de 1,9 m com casca; talhado, os 38 cm da frente ficam sem casca e afinam em facetas de faca. A origem fica onde a mão fecha."""
    M = Malha()
    m = 25
    a = np.linspace(0, 2 * np.pi, m)
    nos = ((-.86, .8, .006), (-.41, 3.9, .005), (.17, 5.3, .004), (.52, 2.1, .006))
    corte = .40
    grosso = lambda z: .0178 - .0042 * (z + 1.12) / 1.92

    def pedaco(z, raio, mat, tinta, metros):
        Zz, Aa = (q.ravel() for q in np.meshgrid(z, a, indexing="ij"))
        R = raio(Zz, Aa)
        M.junta(_torto(Zz) + np.column_stack([np.cos(Aa) * R, np.sin(Aa) * R, Zz * 0]), np.column_stack([Aa * .018, Zz]) / metros, malha(len(z), m)[:, ::-1], mat, tinta(Zz, Aa))

    def casca(z, t):
        R = grosso(z) + .0016 * ruido(np.column_stack([np.cos(t), np.sin(t), z * 14]), .7, 21, 3)
        for c, lado, alto in nos:
            R += alto * np.exp(-((z - c) / .016) ** 2) * np.clip(np.cos(t - lado), 0, 1) ** 2
        fim = .80 if not talhada else corte
        beira = fim + (.012 * np.sin(t * 3 + 1) if talhada else 0)
        return R * np.where(z < -1.10, .72, 1) * np.where(z > beira, .82, 1)

    pedaco(np.linspace(-1.12, corte + .012 if talhada else .80, 120), casca, "casca", lambda z, t: .40 + .10 * ruido(np.column_stack([np.cos(t), np.sin(t), z * 6]), .8, 22, 2), .16)
    M.junta(np.vstack([_torto(np.full(m - 1, -1.12)) + np.column_stack([np.cos(a[:-1]), np.sin(a[:-1]), a[:-1] * 0]) * .0125, _torto(np.array([-1.122]))]), np.zeros((m, 2)),
            np.array([(i, (i + 1) % (m - 1), m - 1) for i in range(m - 1)])[:, ::-1], "viga", .42)
    if talhada:
        lados = 7

        def ponta(z, t):
            fino = np.interp(z, [corte - .02, corte + .02, .60, .775, .80], [1.0, .86, .80, .20, .015])
            g = (t + .35 * np.floor((z - corte) / .075) + .8) % (2 * np.pi / lados) - np.pi / lados          # cada lasca começa noutro lugar
            return grosso(z) * fino * np.cos(np.pi / lados) / np.cos(g)

        pedaco(np.concatenate([np.linspace(corte - .02, .60, 40), np.linspace(.605, .80, 34)]), ponta, "viga",
               lambda z, t: .50 + .07 * (np.floor((t + .35 * np.floor((z - corte) / .075)) * lados / (2 * np.pi)) % 2) + .05 * ruido(np.column_stack([np.cos(t), np.sin(t), z * 5]), .8, 23, 2) - .10 * suave(.70, .80, z), .20)
    else:
        M.junta(np.vstack([_torto(np.full(m - 1, .80)) + np.column_stack([np.cos(a[:-1]), np.sin(a[:-1]), a[:-1] * 0]) * .0110, _torto(np.array([.806]))]), np.zeros((m, 2)),
                np.array([(i, (i + 1) % (m - 1), m - 1) for i in range(m - 1)]), "viga", .40)
        for c, lado, _ in nos[1:]:                                   # tocos de ramo que ele ainda vai tirar
            o = _torto(np.array([c]))[0]
            f = np.array([np.cos(lado), np.sin(lado), .55])
            cano(M, [o, o + f * .035, o + f * .075 + [0, .004, .01]], .0050, "casca", 7, .40, liso=3)
    pecas[nome] = M.objeto(nome)


def gravetos():
    """Um punhado de galhos secos no chão, para o fogo."""
    M = Malha()
    q = np.random.default_rng(8)
    for i in range(6):
        g = q.uniform(-.45, .45) + (np.pi if i % 2 else 0)
        c = np.array([q.uniform(-.07, .07), q.uniform(-.06, .06), .014 + .013 * (i // 2)])
        d = np.array([np.cos(g), np.sin(g), q.uniform(-.03, .03)])
        n = q.uniform(.21, .30)
        lado = np.array([-d[1], d[0], 0])
        cano(M, [c - d * n, c - d * n * .3 + lado * q.uniform(-.02, .02), c + d * n * .4 + lado * q.uniform(-.02, .02), c + d * n + [0, 0, .01]], q.uniform(.0075, .0125), "casca", 8, q.uniform(.34, .48), liso=4)
        if i % 2:
            o = c + d * n * .4
            cano(M, [o, o + (d + lado) * .05 + [0, 0, .015], o + (d + lado * .7) * .11 + [0, 0, .02]], .0048, "casca", 6, .4, liso=3)
    pecas["gravetos"] = M.objeto("gravetos")


def pegada():
    """O rastro de um salto: as patas de trás caem lado a lado, à frente das da frente, uma atrás da outra. Alto da imagem = para onde ela vai."""
    from PIL import Image, ImageDraw, ImageFilter
    n = 512
    im = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(im)
    for x, y, w, h in ((.36, .24, .075, .150), (.62, .27, .075, .150), (.47, .66, .056, .080), (.53, .86, .056, .080)):
        d.ellipse([(x - w / 2) * n, (y - h / 2) * n, (x + w / 2) * n, (y + h / 2) * n], fill=235)
        for k in (-1, -.35, .35, 1):                                 # dedos
            d.ellipse([(x + k * w * .36 - .012) * n, (y - h * .56 - .014 + abs(k) * .012) * n, (x + k * w * .36 + .012) * n, (y - h * .56 + .018 + abs(k) * .012) * n], fill=235)
    fundo = np.asarray(im.filter(ImageFilter.GaussianBlur(7)), float) / 255
    beira = np.asarray(im.filter(ImageFilter.GaussianBlur(20)), float) / 255
    g = np.random.default_rng(3).normal(0, 1, (n // 4, n // 4))
    gr = np.asarray(Image.fromarray(np.uint8(np.clip(g * 40 + 128, 0, 255))).resize((n, n), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3)), float) / 255 - .5
    al = np.clip(fundo * 1.25 + gr * 1.2 * (fundo > .05), 0, 1) * .86
    cor = np.stack([np.full((n, n), k) for k in (.055, .043, .034)], -1) + (np.clip(beira - fundo, 0, 1) * .10)[..., None]
    Image.fromarray(np.uint8(np.clip(np.dstack([cor, al]), 0, 1) * 255), "RGBA").resize((256, 256), Image.LANCZOS).save(os.path.join(RAIZ, "achados", "pegada_lebre.png"))


if __name__ == "__main__":
    os.makedirs(os.path.join(RAIZ, "achados"), exist_ok=True)
    for f in (embrulho, retrato, diario, folha, vela, gravetos, pegada):
        f()
    _vara("galho", False)
    _vara("lanca", True)
    um = lambda o: {k: np.full(len(o.data.vertices), .2) for k in "RGB"}
    grava_glb(os.path.join(RAIZ, "achados", "achados.glb"), {n: primitivas(o, um(o)) for n, o in pecas.items()}, {})
    for n, o in pecas.items():
        v = np.array([q.co[:] for q in o.data.vertices])
        print("ACHADO", n, len(o.data.polygons), v.min(0).round(3), v.max(0).round(3), [m.name for m in o.data.materials])
