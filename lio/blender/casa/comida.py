"""Peças soltas da cena de cozinhar e comer: caldeirão pendurado, tábua com raízes, faca, colher e tigelas.

Uso: python casa/comida.py   -> assets/environments/comida/comida.glb (os materiais são postos por scripts/environments/pecas_lenha.gd)
Colher e faca: a origem é onde a mão direita segura e a ponta aponta para +Z.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
bpy.ops.wm.read_factory_settings(use_empty=True)
from base import MATERIAIS, Malha, cano, eixos, peca, prop, rng, torno
from saida import RAIZ, grava_glb, primitivas

MATERIAIS["tabua"] = MATERIAIS["viga"]          # nome próprio, para a cor dela não depender da lenha
MATERIAIS["raiz_dentro"] = MATERIAIS["raiz"]    # a casca é escura, o corte é claro

r = np.random.default_rng(12)
pecas = {}


def anel(c, a, b, vira, rr=.0045):
    """Elo de corrente: oval em pé, de frente ou de lado."""
    t = np.linspace(0, 2 * np.pi, 17)
    P = np.column_stack([np.zeros(17), a * np.cos(t), b * np.sin(t)])
    return c + (P[:, [1, 0, 2]] if vira else P), rr


def disco(M, z, raio, mat, seg=28, ondula=.0025):
    a = np.linspace(0, 2 * np.pi, seg + 1)[:-1]
    P = np.vstack([[0, 0, z], *[np.column_stack([k * raio * np.cos(a), k * raio * np.sin(a), z + r.normal(0, ondula, seg) * (k < 1)]) for k in (.5, 1)]])
    F = [(0, 1 + i, 1 + (i + 1) % seg, 1 + (i + 1) % seg) for i in range(seg)]
    F += [(1 + i, 1 + seg + i, 1 + seg + (i + 1) % seg, 1 + (i + 1) % seg) for i in range(seg)]
    M.junta(P, P[:, :2] / .3, np.array(F), mat, .5)


def rodela(M, c, s, h, seg=14, torto=.08, eixo=None):
    """Fatia de raiz: casca em volta, miolo claro em cima."""
    sorte = rng.bit_generator.state
    torno(M, c, [(0, 0), (s, 0), (s, h)], "raiz", seg, torto, eixo=eixo)
    rng.bit_generator.state = sorte             # o mesmo contorno torto nas duas partes
    torno(M, c, [(s, h), (s * .90, h + .0006), (0, h + .0010)], "raiz_dentro", seg, torto, eixo=eixo)


def pedacos(M, z, raio, n):
    """Rodelas de raiz boiando no caldo."""
    for _ in range(n):
        a, d, s = r.uniform(0, 6.28), raio * np.sqrt(r.uniform(0, .7)), r.uniform(.010, .017)
        rodela(M, (d * np.cos(a), d * np.sin(a), z - .0055), s, .006, 10, .10)


# caldeirão de ferro pendurado num braço preso na pedra, ao lado da boca da lareira: puxado para fora do fogo, como se faz para mexer
M = Malha()
torno(M, (0, 0, 0), [(0, 0), (.09, .004), (.145, .045), (.166, .105), (.155, .165), (.146, .188), (.168, .206), (.160, .210), (.137, .190), (.148, .110), (.13, .055), (.07, .018), (0, .016)], "ferro", 36, .015)
t = np.linspace(0, np.pi, 13)
cano(M, np.column_stack([.121 * np.cos(t), .102 * np.cos(t), .185 + .20 * np.sin(t)]), .0065, "ferro", 8, .5, liso=2)      # alça na diagonal, para se ver o arco dela
for k in range(3):
    P, rr = anel(np.array([0, 0, .41 + .058 * k]), .016, .036, k % 2 == 0)
    cano(M, P, rr, "ferro", 6, .5, liso=1, fecha=False)
px, py, topo = -.02, .51, .549                  # o poste do braço, em relação ao caldeirão
cano(M, [(px, py, .13), (px, py, .59)], .011, "ferro", 10, .5, liso=1)
cano(M, [(px, py, topo), (0, .10, topo), (0, -.02, topo), (0, -.055, topo + .010), (0, -.070, topo + .034), (0, -.058, topo + .046)], [.0095, .009, .0085, .008, .006, .005], "ferro", 8, .5, liso=3)
cano(M, [(px, py, .19), (px * .8, .41, .30), (px * .5, .27, .455), (px * .3, .19, topo - .006)], .0075, "ferro", 8, .5, liso=3)
for z in (.165, .575):
    cano(M, [(px - .10, py, z), (px, py, z)], .0085, "ferro", 8, .5, liso=1)
    torno(M, (px, py, z - .014), [(.011, 0), (.019, .001), (.019, .027), (.011, .028)], "ferro", 12, .01)
disco(M, .158, .148, "caldo")
pedacos(M, .158, .13, 9)
pecas["caldeirao"] = M.objeto("caldeirao")

# tábua de corte
M = Malha()
peca(M, (0, -.19, .011), (0, .19, .011), .25, .022, "tabua", chanfro=.008, bruto=.002, torto=.001, nx=5)
pecas["tabua"] = M.objeto("tabua")

# raízes: duas inteiras, uma pela metade e as rodelas já cortadas (a faca desce perto da origem)
M = Malha()
T = .022


def raiz(a, b, grossa, corta=1.0):
    a, b = np.array(a, float), np.array(b, float)
    n = 9
    k = np.linspace(0, corta, n)
    P = a + (b - a) * k[:, None] + r.normal(0, .0022, (n, 3)) * [1, 1, .3]
    R = grossa * np.interp(k, [0, .08, .22, .6, 1], [.45, .92, 1, .62, .10])
    P[:, 2] = T + R * .92
    cano(M, P, R, "raiz", 12, .5, liso=2)
    if corta < 1.0:                             # a face cortada, virada para a faca
        d = (P[-1] - P[-2]) / np.linalg.norm(P[-1] - P[-2])
        torno(M, P[-1], [(R[-1] * .96, .0004), (R[-1] * .86, .0012), (0, .0018)], "raiz_dentro", 14, .02, eixo=eixos(d))
    if corta == 1.0:
        for _ in range(4):                      # o que sobrou das folhas
            d = (a - b) / np.linalg.norm(a - b) + r.normal(0, .35, 3)
            cano(M, [P[0], P[0] + d * .022, P[0] + d * r.uniform(.03, .05)], [.004, .003, .0015], "palha", 5, .4, liso=1)


raiz((.095, -.15, 0), (.075, .08, 0), .024)
raiz((.055, -.16, 0), (.045, .05, 0), .020)
raiz((-.03, -.165, 0), (-.02, .06, 0), .025, .62)
for i in range(11):
    x, y = r.uniform(-.09, .02), r.uniform(.035, .16)
    s = r.uniform(.013, .022)
    rodela(M, (x, y, T + .001 + .006 * (i % 3 == 0)), s, .006)
pecas["raizes"] = M.objeto("raizes")

# tigelas: a dele e a que ninguém usa
for nome, cheia in (("tigela", False), ("tigela_cheia", True)):
    o = prop("wooden_bowl_02", (0, 0, 0), (0, 0, .4 if cheia else 2.2), 1.2, tris=1800, obj=nome)
    if cheia:
        M = Malha()
        disco(M, .062, .068, "caldo", 24, .001)
        pedacos(M, .062, .055, 6)
        c = M.objeto("caldo")
        bpy.ops.object.select_all(action="DESELECT")
        for q in (o, c):
            q.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.join()
    o.name = nome
    pecas[nome] = o


def na_mao(nome, prop_, eixo, pega, escala, tris=2500):
    """Vira a peça para a ponta ficar em +Z e põe a origem na pega."""
    o = prop(prop_, (0, 0, 0), base=None, tris=tris, obj=nome)
    v = np.zeros(len(o.data.vertices) * 3, np.float32)
    o.data.vertices.foreach_get("co", v)
    v = v.reshape(-1, 3) @ np.array(eixo, float).T * escala - [0, 0, pega]
    o.data.vertices.foreach_set("co", v.astype(np.float32).ravel())
    o.data.update()
    o.name = nome
    pecas[nome] = o


def envelhece(textura, cinza=.70, claro=.60):
    """cor_velha.jpg: a madeira nova e alaranjada vira madeira gasta de muitos anos."""
    from PIL import Image
    p = os.path.join(RAIZ, "texturas", textura)
    im = np.asarray(Image.open(os.path.join(p, "cor.jpg")).convert("RGB"), np.float32) / 255
    luz = (im @ [.30, .59, .11])[..., None]
    im = (im * (1 - cinza) + luz * cinza) * claro * [1.0, .95, .87]
    Image.fromarray((im.clip(0, 1) * 255).astype(np.uint8)).save(os.path.join(p, "cor_velha.jpg"), quality=90)


envelhece("ph_wooden_bowl_02")
na_mao("colher", "wooden_spoon", [[1, 0, 0], [0, 0, 1], [0, -1, 0]], -.150, 1.0)          # de pé: era deitada para -Y
na_mao("faca", "fish_knife", [[0, 1, 0], [0, 0, 1], [1, 0, 0]], .0, 1.25)
os.makedirs(os.path.join(RAIZ, "comida"), exist_ok=True)
um = lambda o: {k: np.full(len(o.data.vertices), .2) for k in "RGB"}
grava_glb(os.path.join(RAIZ, "comida", "comida.glb"), {n: primitivas(o, um(o)) for n, o in pecas.items()}, {})
for n, o in pecas.items():
    v = np.array([q.co[:] for q in o.data.vertices])
    print("COMIDA", n, len(o.data.polygons), v.min(0).round(3), v.max(0).round(3), [m.name for m in o.data.materials])
