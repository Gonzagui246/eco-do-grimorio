"""O que se lê e se vê na aldeia queimada: o plano do portão, o registro dos doentes, o desenho da menina, a carta do forjador e a pintura da forja.
Uso: python escritos_aldeia.py [portao|registro|menina|bacias]           grava lio/assets/escritos/
     blender --background --python escritos_aldeia.py -- mural            a pintura usa o afresco do templo, que pede o Blender
"""
import os
import sys
sys.path += [os.path.join(os.path.dirname(os.path.abspath(__file__)), ".libs")]
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [AQUI, os.path.join(AQUI, "casa")]
import escritos as E
from escritos import branca, grava, num, risca, _labareda, sinal, suave

r = np.random.default_rng(41)


def traco(d, pts, larg=5, treme=1.2, fecha=False):
    """Linha quebrada à mão."""
    pts = list(pts) + ([pts[0]] if fecha else [])
    for a, b in zip(pts[:-1], pts[1:]):
        risca(d, a, b, larg, treme)


def roda(d, x, y, q, larg=5, volta=1.04, de=0.0, achata=1.0):
    p = [(x + q * (1 + r.normal(0, .010)) * np.cos(t), y + q * achata * (1 + r.normal(0, .010)) * np.sin(t)) for t in np.linspace(de, de + 2 * np.pi * volta, 60)]
    d.line(p, fill=240, width=larg, joint="curve")


def hachura(d, x0, y0, x1, y1, passo=11, larg=2):
    n = int((x1 - x0 + y1 - y0) / passo)
    for k in range(n):
        s = k * passo
        a = (x0 + min(s, x1 - x0), y0 + max(0, s - (x1 - x0)))
        b = (x0 + max(0, s - (y1 - y0)), y0 + min(s, y1 - y0))
        risca(d, a, b, larg, .8)


def portao():
    """O portão do cerco: a pedra pendurada segura a grade embaixo ou em cima, conforme a corda."""
    im, d = branca()
    for x in (250, 560):                                    # esteios
        for k in (-17, 17):
            risca(d, (x + k, 230), (x + k + r.uniform(-3, 3), 790), 6, 2)
        hachura(d, x + 2, 240, x + 15, 780, 16)
    for y in (228, 268):
        risca(d, (170, y), (720, y + 4), 6, 2)
    for k in range(9):                                      # a grade
        x = 282 + k * 31
        traco(d, [(x, 780), (x, 470), (x + 9, 440), (x + 18, 470), (x + 18, 780)], 4, 1)
    for y in (520, 640, 740):
        risca(d, (272, y), (540, y), 7, 1.5)
    # roldanas, corda e pedra
    for x in (410, 660):
        roda(d, x, 268, 24, 5)
        roda(d, x, 268, 7, 4)
    traco(d, [(400, 440), (398, 270)], 4, 1)
    traco(d, [(410, 243), (660, 243)], 4, 1)
    traco(d, [(684, 270), (690, 400)], 4, 1)
    traco(d, [(640, 410), (694, 396), (742, 430), (748, 494), (700, 528), (644, 506), (632, 452)], 7, 2, True)
    hachura(d, 660, 430, 738, 515, 12)
    # a corda que prende a pedra desce até a estaca
    traco(d, [(700, 398), (770, 330), (800, 520), (812, 760)], 4, 1.5)
    for k in range(5):
        risca(d, (798, 742 + 9 * k), (828, 738 + 9 * k), 3, .6)
    traco(d, [(804, 700), (806, 830)], 9, 1)
    traco(d, [(822, 700), (822, 830)], 9, 1)
    risca(d, (120, 800), (870, 806), 5, 3)
    # para onde cada coisa anda
    for x, y, s in ((590, 460, 1), (232, 600, -1)):
        risca(d, (x, y - 60 * s), (x, y + 60 * s), 4, 1)
        traco(d, [(x - 14, y + 38 * s), (x, y + 62 * s), (x + 14, y + 38 * s)], 4, .8)
    # o barril riscado com um não
    traco(d, [(110, 640), (104, 700), (110, 770), (180, 770), (186, 700), (180, 640)], 5, 1, True)
    for y in (668, 742):
        risca(d, (106, y), (184, y), 4, 1)
    _labareda(d, 145, 632, 70)
    risca(d, (84, 610), (206, 792), 9, 2)
    grava(num(im), "aldeia_portao")


def registro():
    """Nomes nas letras velhas, em colunas; quem mudou tem um risco por cima."""
    im, d = branca()
    g = np.random.default_rng(6)
    k = 0
    riscados = {1, 2, 4, 5, 7, 8, 10, 11, 12, 14, 15}
    for c in range(2):
        for l in range(9):
            x, y = 110 + c * 390, 640 + l * 58
            n = int(g.integers(4, 8))
            for q in range(n):
                s = Image.new("L", (64 * 4, 64 * 4))
                sinal(ImageDraw.Draw(s), 0, g)
                d.bitmap((x + 34 * q, y + int(g.integers(-2, 3))), s.resize((44, 44), Image.LANCZOS).rotate(g.uniform(-5, 5)), fill=int(g.uniform(190, 250)))
            if k in riscados:
                risca(d, (x - 14, y + 20), (x + 34 * n + 12, y + 14 + int(g.integers(-6, 7))), 6, 3)
            k += 1
    grava(num(im), "aldeia_registro")


def boneca(d, x, y, q, bracos, larg=7, capuz=True):
    """Gente como criança desenha: capuz pontudo, vestido em triângulo, braços de graveto."""
    roda(d, x, y, .26 * q, larg)
    if capuz:
        traco(d, [(x - .34 * q, y + .20 * q), (x - .30 * q, y - .22 * q), (x + .02 * q, y - .52 * q), (x + .32 * q, y - .20 * q), (x + .34 * q, y + .22 * q)], larg, 2)
    for s in (-1, 1):
        d.ellipse([x + s * .10 * q - 4, y - 6, x + s * .10 * q + 4, y + 4], fill=240)
    d.arc([x - .12 * q, y - .06 * q, x + .12 * q, y + .15 * q], 20, 160, fill=235, width=4)
    traco(d, [(x, y + .28 * q), (x - .42 * q, y + 1.36 * q), (x + .42 * q, y + 1.36 * q), (x, y + .28 * q)], larg, 2.5)
    for b in bracos:
        traco(d, [(x + u * q, y + v * q) for u, v in b], larg, 2)


def menina():
    """Três vezes a mesma menina, na ordem em que ela faz, e as velas que acendem sozinhas."""
    im, d = branca()
    boneca(d, 190, 300, 170, [[(-.10, .52), (-.34, .74), (-.02, .66)], [(.10, .52), (.34, .74), (.02, .70)]])
    boneca(d, 450, 300, 170, [[(-.10, .50), (-.46, .66)], [(.10, .50), (.46, .66)]])
    roda(d, 450, 300 + .82 * 170, 84, 8)
    boneca(d, 710, 300, 170, [[(-.10, .50), (-.44, .30)], [(.10, .50), (.44, .56), (.58, .34)]])
    for a in np.radians((-150, -120, -90, -60, -30)):        # a mão aberta, com os dedos
        risca(d, (710 + 99, 300 + 58), (710 + 99 + 34 * np.cos(a), 300 + 58 + 34 * np.sin(a)), 6, 1)
    _labareda(d, 812, 318, 62)
    for x in (320, 580):                                     # setas tortas de um para o outro
        traco(d, [(x - 26, 560), (x, 574), (x + 28, 560)], 6, 2)
        traco(d, [(x + 10, 546), (x + 30, 559), (x + 14, 578)], 6, 1)
    for k in range(9):                                       # nove velas em roda
        a = 2 * np.pi * k / 9 - np.pi / 2
        x, y = 450 + 250 * np.cos(a), 860 + 120 * np.sin(a)
        traco(d, [(x - 11, y), (x - 11, y - 48), (x + 11, y - 48), (x + 11, y)], 5, 1.2, True)
        roda(d, x, y - 66, 10, 5, achata=1.5)
    boneca(d, 450, 800, 74, [[(-.1, .5), (-.5, .3)], [(.1, .5), (.5, .3)]], 5, False)
    grava(num(im, .9), "aldeia_menina")


def bacias():
    """As três bacias da praça e o pé de cada uma."""
    im, d = branca()
    for k, x in enumerate((190, 450, 710)):
        y = 330
        traco(d, [(x - 92, y - 40), (x - 64, y + 10), (x - 20, y + 30), (x + 20, y + 30), (x + 64, y + 10), (x + 92, y - 40)], 7, 2)
        roda(d, x, y - 40, 92, 6, achata=.20)
        traco(d, [(x - 34, y + 34), (x - 40, y + 210), (x + 40, y + 210), (x + 34, y + 34)], 6, 1.5)
        _labareda(d, x, y - 46, 150)
        g = np.asarray(Image.open(os.path.join(E.PARA, "gesto_%s.png" % ("peito", "circulo", "palma")[k])).split()[3].resize((66, 82), Image.LANCZOS))
        im.paste(210, (x - 33, y + 84), Image.fromarray(g))
    grava(num(im), "aldeia_bacias")


def mural():
    """A parede da forja: sete de pé, um fio que sai do peito de cada um, e as duas mãos que puxam: uma de ouro, por cima; uma de noite, por baixo."""
    import afresco as A
    L, H = 1536, 960
    A.W, A.H = L, H
    im = A.fundo().convert("RGB")
    d = ImageDraw.Draw(im, "RGBA")
    cores = [(206, 96, 34), (92, 120, 170), (150, 140, 128), (70, 150, 160), (120, 150, 190), (110, 160, 110), (170, 110, 60)]
    ouro, noite = (232, 186, 86), (58, 30, 84)
    xs = [230 + 180 * k for k in range(7)]
    # sol partido em cima, água preta embaixo
    for q in (150, 176, 200):
        d.arc([L / 2 - q, 40 - q * .4, L / 2 + q, 40 + 1.6 * q], 200, 340, fill=(*ouro, 210), width=6)
    for k in range(5):
        y = 880 + 16 * k
        d.line([(x, y + 9 * np.sin(x / 60 + k * 1.3)) for x in range(0, L, 12)], fill=(*noite, 170), width=9)

    def mao(cx, cy, s, cor):
        """Mão enorme, de dedos compridos; s = 1 vem de baixo, -1 vem de cima."""
        for k in range(5):
            u = (k - 2) * 74
            alto = (150, 196, 214, 190, 128)[k]
            p = [(cx + u * .55, cy), (cx + u * .82, cy - s * alto * .55), (cx + u * 1.15, cy - s * alto)]
            for a, b, w in ((p[0], p[1], 40), (p[1], p[2], 30)):
                d.line([a, b], fill=(*cor, 255), width=w)
                for q in (a, b):
                    d.ellipse([q[0] - w / 2, q[1] - w / 2, q[0] + w / 2, q[1] + w / 2], fill=(*cor, 255))
            d.line([p[1], p[2]], fill=(255, 240, 200, 60), width=6)
        d.ellipse([cx - 120, cy - 70, cx + 120, cy + 80], fill=(*cor, 255))
    mao(L / 2, 132, -1, ouro)
    mao(L / 2, 868, 1, noite)
    for k, x in enumerate(xs):
        c = cores[k]
        alto = 330 + 26 * abs(k - 3)
        A_ = ImageDraw.Draw(im, "RGBA")
        esc = tuple(int(v * .42) for v in c)
        A_.polygon([(x - 34, alto + 60), (x + 34, alto + 60), (x + 62, 700), (x - 62, 700)], fill=(*esc, 255))
        for q in range(7):
            v = -46 + 15 * q
            A_.line([(x + v * .5, alto + 80), (x + v * 1.15, 694)], fill=tuple(int(t * (.55 + .12 * (q % 3))) for t in c) + (210,), width=6)
        A_.polygon([(x - 38, alto + 66), (x - 32, alto - 4), (x, alto - 48), (x + 32, alto - 4), (x + 38, alto + 66)], fill=(*esc, 255))
        A_.ellipse([x - 19, alto - 8, x + 19, alto + 42], fill=(24, 18, 16, 255))
        A_.ellipse([x - 13, alto + 108, x + 13, alto + 134], fill=(*c, 255), outline=(250, 236, 200, 230), width=3)
        # os dois fios que saem do peito
        for s, (tx, ty), cor in ((-1, (L / 2 + (k - 3) * 46, 336 - 12 * (3 - abs(k - 3))), ouro), (1, (L / 2 + (k - 3) * 46, 664 + 12 * (3 - abs(k - 3))), noite)):
            p0, p1 = np.array([x, alto + 121.0]), np.array([tx, ty])
            m = (p0 + p1) / 2 + [0, s * 46]
            t = np.linspace(0, 1, 40)[:, None]
            q = (1 - t) ** 2 * p0 + 2 * t * (1 - t) * m + t ** 2 * p1
            A_.line([tuple(v) for v in q], fill=(*c, 235), width=9, joint="curve")
            A_.line([tuple(v) for v in q[18:]], fill=(*cor, 235), width=5, joint="curve")
    im = A.envelhece(im, 5, lambda x, y: .16 * suave(.80, 1.0, np.abs(x - .5) * 2) + .10 * suave(.86, 1.0, y) - .13)
    a = np.asarray(im, np.float32)[..., :3]
    a = a * (255.0 if a.max() <= 1.5 else 1.0)
    # a beira some no reboco: some com transparência irregular
    yy, xx = np.mgrid[0:H, 0:L]
    b = np.minimum.reduce([xx / 90, (L - 1 - xx) / 90, yy / 80, (H - 1 - yy) / 80])
    k = np.clip(b * 1.4 - 1.1 * E.ruido(L, H, 90, 31), 0, 1)
    Image.fromarray(np.dstack([a, k * 255]).clip(0, 255).astype(np.uint8)).save(os.path.join(E.PARA, "aldeia_mural.png"))


if __name__ == "__main__":
    for q in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]) or ["portao", "registro", "menina", "bacias"]:
        globals()[q]()
        print("OK", q, flush=True)
