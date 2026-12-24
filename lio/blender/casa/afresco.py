"""Murais do templo, pintados por código: dois magos de manto no reboco velho e um terceiro quase todo perdido.

Uso: python afresco.py [inteiro]      grava <LIO_POLYHAVEN>/feitas/afresco.jpg (o Blender e o Godot usam a mesma imagem)
A imagem tem quatro faixas em pé: 0 = mago do cajado, 1 = mago encapuzado, 2 = o que caiu, 3 = friso de runas com o círculo dos magos.
"""
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (o bmesh só aparece depois dele)
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import base
from base import ruido, suave

W, H = 512, 1024
r = np.random.default_rng(62)
OCRE, TERRA, SOMBRA, OURO, LUZ, AZUL = (150, 112, 70), (112, 52, 34), (46, 32, 26), (206, 152, 66), (246, 214, 140), (70, 82, 92)


def campo(escala, semente, oit=3, estica=(1, 1)):
    y, x = np.mgrid[0:H, 0:W]
    return ruido(np.column_stack([x.ravel() * estica[0], y.ravel() * estica[1], x.ravel() * 0]) / 512, escala, semente, oit).reshape(H, W)


def pinceladas(im, pontos, cor, larg, n=26, abre=14, tremor=5):
    """Dobras de pano: vários traços quase paralelos ao caminho dado, cada um de um tom."""
    d = ImageDraw.Draw(im, "RGBA")
    p = np.asarray(pontos, float)
    s = np.linspace(0, 1, 24)
    q = np.column_stack([np.interp(s, np.linspace(0, 1, len(p)), p[:, i]) for i in (0, 1)])
    for _ in range(n):
        k = r.uniform(.45, 1.45)
        o = r.normal(0, abre, 2)
        v = q + o + np.cumsum(r.normal(0, tremor / 5, q.shape), 0)
        a, b = sorted(r.integers(0, 24, 2))
        if b - a > 4:
            d.line([tuple(t) for t in v[a:b]], fill=(*[int(min(255, c * k)) for c in cor], int(r.uniform(60, 150))), width=int(r.uniform(.4, 1) * larg) + 1)


def halo(d, x, y, raio, runas=True):
    for k, w in ((1.0, 4), (.86, 2)):
        d.ellipse([x - raio * k, y - raio * k, x + raio * k, y + raio * k], outline=(*OURO, 230), width=w)
    if runas:
        for a in np.linspace(0, 2 * np.pi, 19)[:-1]:
            c, s = np.cos(a), np.sin(a)
            p = lambda u, v: (x + raio * u * c - v * s, y + raio * u * s + v * c)
            d.line([p(.89, 0), p(.97, 0)], fill=(*OURO, 230), width=3)
            f = r.integers(4)
            if f == 0:
                d.line([p(.97, 0), p(.93, 6)], fill=(*OURO, 230), width=2)
            elif f == 1:
                d.line([p(.93, -6), p(.93, 6)], fill=(*OURO, 230), width=2)
            elif f == 2:
                d.line([p(.89, 5), p(.93, 0), p(.89, -5)], fill=(*OURO, 230), width=2)


def fundo():
    im = Image.new("RGB", (W, H), OCRE)
    d = ImageDraw.Draw(im, "RGBA")
    for _ in range(420):
        x, y = r.uniform(0, W), r.uniform(0, H)
        k = r.uniform(.72, 1.18)
        d.ellipse([x - 60, y - 34, x + 60, y + 34], fill=(*[int(c * k) for c in OCRE], 34))
    d.rectangle([0, 0, W, 70], fill=(*TERRA, 170))
    d.rectangle([0, H - 96, W, H], fill=(*TERRA, 190))
    for y in (74, H - 104):
        d.line([(0, y), (W, y)], fill=(*OURO, 220), width=5)
    for x in range(12, W, 40):
        d.line([(x, 54), (x + 14, 22), (x + 28, 54)], fill=(*OURO, 190), width=3)
        d.line([(x, H - 40), (x + 14, H - 72), (x + 28, H - 40)], fill=(*OURO, 170), width=3)
    return im


def manto(im, cx, pe, ombro, abre, cor, capuz):
    d = ImageDraw.Draw(im, "RGBA")
    d.polygon([(cx - 58, ombro), (cx + 58, ombro), (cx + 88, ombro + 220), (cx + abre, pe), (cx - abre, pe), (cx - 86, ombro + 220)], fill=(*cor, 255))
    for x in np.linspace(-.92, .92, 13):
        pinceladas(im, [(cx + x * 48, ombro + 20), (cx + x * 74, ombro + 230), (cx + x * abre * .96, pe - 6)], cor, 9, 9, 5)
        pinceladas(im, [(cx + x * 60, ombro + 180), (cx + x * abre * .94, pe - 4)], SOMBRA, 5, 4, 5)
    pinceladas(im, [(cx - 70, ombro + 205), (cx, ombro + 222), (cx + 72, ombro + 203)], SOMBRA, 8, 14, 3)        # cinto
    pinceladas(im, [(cx - 70, ombro + 213), (cx, ombro + 230), (cx + 72, ombro + 211)], OURO, 4, 10, 3)
    pinceladas(im, [(cx + 6, ombro + 228), (cx + 10, ombro + 420)], OURO, 5, 10, 3)
    # cabeça
    y = ombro - 52
    if capuz:
        d.polygon([(cx - 66, ombro + 16), (cx - 52, y - 24), (cx - 8, y - 84), (cx + 34, y - 66), (cx + 56, y - 6), (cx + 64, ombro + 16)], fill=(*[int(c * .8) for c in cor], 255))
        d.ellipse([cx - 30, y - 48, cx + 34, y + 40], fill=(30, 21, 18, 255))
        pinceladas(im, [(cx - 50, ombro), (cx - 44, y - 28), (cx - 6, y - 78), (cx + 40, y - 40), (cx + 52, ombro)], cor, 10, 16, 4)
        d.ellipse([cx - 8, y - 10, cx + 28, y + 34], fill=(104, 74, 54, 220))
    else:
        d.ellipse([cx - 31, y - 44, cx + 31, y + 38], fill=(176, 130, 96, 255))
        pinceladas(im, [(cx - 34, y + 6), (cx - 30, y - 40), (cx, y - 54), (cx + 30, y - 40), (cx + 34, y + 6)], (150, 142, 128), 8, 22, 4)
        pinceladas(im, [(cx, y + 14), (cx + 2, y + 92)], (170, 162, 146), 9, 34, 10)          # barba
        d.line([(cx - 18, y - 6), (cx - 6, y - 4)], fill=(*SOMBRA, 255), width=4)
        d.line([(cx + 6, y - 4), (cx + 19, y - 6)], fill=(*SOMBRA, 255), width=4)
        d.line([(cx, y - 2), (cx + 3, y + 10)], fill=(120, 82, 60, 255), width=4)


def braco(im, a, b, c, cor, dedos=(0, -1)):
    """Ombro, cotovelo e mão; a manga abre no punho."""
    d = ImageDraw.Draw(im, "RGBA")
    a, b, c = (np.array(q, float) for q in (a, b, c))
    v = (c - b) / np.linalg.norm(c - b)
    n = np.array([-v[1], v[0]])
    d.line([tuple(a), tuple(b)], fill=(*cor, 255), width=44)
    d.ellipse([b[0] - 24, b[1] - 24, b[0] + 24, b[1] + 24], fill=(*cor, 255))
    p = c - v * 22
    d.polygon([tuple(b + n * 22), tuple(p + n * 32), tuple(p - n * 34), tuple(b - n * 22)], fill=(*cor, 255))
    pinceladas(im, [a, b, p], SOMBRA, 6, 12, 11)
    pinceladas(im, [a, b, p], tuple(min(255, int(k * 1.35)) for k in cor), 6, 12, 10)
    d.ellipse([c[0] - 13, c[1] - 13, c[0] + 13, c[1] + 13], fill=(178, 132, 98, 255))
    f = np.array(dedos, float)
    m = np.array([-f[1], f[0]])
    for k in (-1.5, -.5, .5, 1.5):
        d.line([tuple(c + m * k * 5), tuple(c + f * 30 + m * k * 7)], fill=(178, 132, 98, 255), width=6)


def chama(im, x, y, t):
    g = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(g)
    for k, c in ((2.6, (*OURO, 60)), (1.5, (*OURO, 110)), (1.0, (*LUZ, 240))):
        d.polygon([(x, y - 46 * t * k), (x + 17 * t * k, y), (x, y + 15 * t * k), (x - 17 * t * k, y)], fill=c)
    im.paste(Image.alpha_composite(im.convert("RGBA"), g.filter(ImageFilter.GaussianBlur(5))).convert("RGB"))
    d = ImageDraw.Draw(im, "RGBA")
    for a in np.linspace(0, 2 * np.pi, 25)[:-1]:
        q = r.uniform(70, 120) * t
        d.line([(x + 48 * t * np.cos(a), y + 48 * t * np.sin(a)), (x + q * np.cos(a), y + q * np.sin(a))], fill=(*OURO, 150), width=2)


def mago_do_cajado():
    im = fundo()
    halo(ImageDraw.Draw(im, "RGBA"), 236, 258, 118)
    d = ImageDraw.Draw(im, "RGBA")
    d.line([(404, 908), (396, 560), (404, 210)], fill=(72, 48, 32, 255), width=17)
    d.arc([366, 168, 424, 232], 120, 400, fill=(72, 48, 32, 255), width=13)
    manto(im, 236, 906, 330, 168, TERRA, False)
    braco(im, (290, 356), (350, 446), (398, 392), TERRA, (.2, -.98))
    braco(im, (184, 356), (128, 468), (218, 470), TERRA, (.95, -.3))       # a mão no peito: primeiro gesto
    chama(im, 398, 190, 1.25)
    return im


def mago_encapuzado():
    im = fundo()
    cor = (62, 58, 66)
    halo(ImageDraw.Draw(im, "RGBA"), 256, 268, 122)
    manto(im, 256, 906, 334, 156, cor, True)
    # segundo gesto: as duas mãos abertas em volta de um círculo
    braco(im, (206, 362), (112, 452), (148, 548), cor, (.55, .83))
    braco(im, (308, 362), (402, 452), (364, 548), cor, (-.55, .83))
    d = ImageDraw.Draw(im, "RGBA")
    halo(d, 256, 588, 92)
    chama(im, 256, 596, .8)
    return im


def mago_perdido():
    im = fundo()
    cor = (120, 96, 60)
    halo(ImageDraw.Draw(im, "RGBA"), 250, 262, 116)
    manto(im, 250, 906, 332, 160, cor, False)
    return im


def o_que_caiu(im):
    """O terceiro mago como era antes de quebrarem a parede: o cajado partido ao meio e uma luz que sai da mão aberta."""
    cor = (120, 96, 60)
    d = ImageDraw.Draw(im, "RGBA")
    d.line([(124, 470), (112, 700), (104, 908)], fill=(72, 48, 32, 255), width=18)
    d.polygon([(113, 476), (118, 428), (125, 452), (131, 420), (136, 474)], fill=(72, 48, 32, 255))        # a ponta quebrada
    braco(im, (204, 360), (140, 470), (118, 566), cor, (.1, .98))
    braco(im, (300, 360), (372, 456), (410, 548), cor, (.62, -.78))
    chama(im, 428, 470, 1.15)
    d = ImageDraw.Draw(im, "RGBA")
    for a, k in zip(np.linspace(-2.6, -.4, 9), (90, 130, 104, 150, 116, 142, 98, 126, 88)):                 # a luz sobe e vai embora
        d.line([(428 + 40 * np.cos(a), 470 + 40 * np.sin(a)), (428 + k * np.cos(a), 470 + k * np.sin(a))], fill=(*LUZ, 170), width=3)
    return im


def friso():
    im = fundo()
    d = ImageDraw.Draw(im, "RGBA")
    halo(d, 256, 420, 196)
    for k in range(7):
        a = k * 2 * np.pi / 7 - np.pi / 2
        x, y = 256 + 118 * np.cos(a), 420 + 118 * np.sin(a)
        d.polygon([(x - 17, y + 40), (x, y - 26), (x + 17, y + 40)], fill=(*((TERRA, AZUL, (62, 58, 66))[k % 3]), 255))
        d.ellipse([x - 10, y - 38, x + 10, y - 16], fill=(170, 128, 94, 255))
        d.line([(x, y), (256, 420)], fill=(*OURO, 90), width=2)
    chama(im, 256, 428, 1.1)
    for y in (680, 742, 804):
        for x in range(60, 460, 34):
            t = r.integers(5)
            c = (*SOMBRA, 210)
            d.line([(x, y), (x, y + 38)], fill=c, width=4)
            d.line([(x, y + (0, 12, 38, 20, 6)[t]), (x + 15, y + (12, 0, 24, 34, 20)[t])], fill=c, width=4)
    return im


def envelhece(im, k, perde):
    """Tinta gasta: descasca até o reboco, escorre, racha e escurece embaixo."""
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.1))).astype(np.float32)
    # o traço treme um pouco, como pincel no reboco
    dx, dy = campo(.05, 200 + k, 2) * 4, campo(.05, 210 + k, 2) * 4
    y, x = np.mgrid[0:H, 0:W]
    a = a[np.clip(y + dy, 0, H - 1).astype(int), np.clip(x + dx, 0, W - 1).astype(int)]
    a = a * (1 + .20 * campo(.30, 220 + k, 4)[..., None]) * (.88 + .12 * campo(.012, 230 + k, 2)[..., None])
    cinza = a.mean(2, keepdims=True)
    a = cinza + (a - cinza) * .80
    gasto = suave(.02, .55, campo(.10, 240 + k, 4))[..., None] * .42
    reboco = np.float32([128, 118, 104]) * (1 + .22 * campo(.22, 250 + k, 4)[..., None] + .10 * campo(.02, 251 + k, 2)[..., None])
    a = a * (1 - gasto) + reboco * gasto
    falha = campo(.55, 260 + k, 4) + .35 * campo(.07, 270 + k, 3) + perde(x / W, y / H)
    m = suave(.36, .40, falha)[..., None]
    beira = np.exp(-((falha - .365) / .018) ** 2)[..., None]
    a = a * (1 - m) + reboco * .92 * m
    a = a * (1 - .45 * beira)
    racha = np.abs(campo(.38, 280 + k, 3))
    a *= (1 - .55 * np.exp(-(racha / .006) ** 2))[..., None]
    a *= (1 - .32 * suave(.72, 1, y / H) * (1 + .5 * campo(.3, 290 + k, 2, (3, .5))))[..., None]
    return np.clip(a, 0, 255).astype(np.uint8)


def pinta():
    faixas = [envelhece(mago_do_cajado(), 0, lambda x, y: .30 * (y > .8) - .10), envelhece(mago_encapuzado(), 1, lambda x, y: .34 * suave(.75, 1, y) - .12),
              envelhece(mago_perdido(), 2, lambda x, y: .9 * suave(.62, .30, y + .35 * (x - .5)) * 0 + .95 * suave(.30, .52, y)), envelhece(friso(), 3, lambda x, y: .1 * (x > .7) - .12)]
    return Image.fromarray(np.concatenate(faixas, 1))


def inteiro():
    """A terceira faixa sem o rombo; os sorteios seguem a mesma ordem de `pinta`, para a parte de cima ser igual à da parede."""
    mago_do_cajado()
    mago_encapuzado()
    return Image.fromarray(envelhece(o_que_caiu(mago_perdido()), 2, lambda x, y: .10 * suave(.8, 1, y) - .16))


if __name__ == "__main__":
    if "inteiro" in sys.argv:
        inteiro().save(os.path.join(base.AQUI, "..", "..", "assets", "environments", "texturas", "afresco", "perdido.jpg"), quality=92)
        sys.exit()
    d = os.path.join(base.FONTES, "feitas")
    os.makedirs(d, exist_ok=True)
    pinta().save(os.path.join(d, "afresco.jpg"), quality=90)
    print("OK", os.path.join(d, "afresco.jpg"))
