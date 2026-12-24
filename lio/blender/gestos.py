"""Os três gestos do primeiro fogo, em traço de cinzel: peito, círculo e palma. Aparecem nos braseiros da aldeia.
Uso: python gestos.py      grava lio/assets/escritos/gesto_<nome>.png
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

L, H, E = 256, 320, 4
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "escritos")


def curva(*p, n=40):
    """Curva suave que passa por todos os pontos."""
    p = np.array(p, float)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    s = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        t = np.linspace(0, 1, n)[:, None]
        s.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(s)


def risco(d, pts, w0=9, w1=None, r=None):
    """Um golpe de cinzel: entra fino, engrossa e sai fino."""
    n = len(pts)
    for i, p in enumerate(pts):
        t = i / max(1, n - 1)
        w = (w0 if w1 is None else w0 + (w1 - w0) * t) * (.45 + .55 * np.sin(np.pi * min(1, max(0, t))) ** .35)
        w *= 1 + r.normal(0, .05)
        x, y = p * E
        d.ellipse([x - w * E / 2, y - w * E / 2, x + w * E / 2, y + w * E / 2], fill=255)


def chama(d, x, y, e, r):
    risco(d, curva((x, y + 26 * e), (x - 13 * e, y + 12 * e), (x - 6 * e, y - 6 * e), (x + 1 * e, y - 30 * e)), 6 * e ** .5, r=r)
    risco(d, curva((x, y + 26 * e), (x + 13 * e, y + 12 * e), (x + 8 * e, y - 4 * e), (x + 1 * e, y - 30 * e)), 6 * e ** .5, r=r)
    risco(d, curva((x, y + 20 * e), (x - 3 * e, y + 8 * e), (x + 2 * e, y - 6 * e)), 5 * e ** .5, r=r)


def corpo(d, r):
    # capuz
    risco(d, curva((92, 100), (88, 66), (104, 34), (130, 18), (154, 36), (168, 68), (164, 100)), 10, r=r)
    risco(d, curva((106, 98), (106, 70), (128, 50), (150, 70), (150, 98)), 6, r=r)
    # ombros e manto
    risco(d, curva((94, 98), (70, 116), (54, 150), (46, 210), (38, 300)), 10, r=r)
    risco(d, curva((162, 98), (186, 116), (202, 150), (210, 210), (218, 300)), 10, r=r)
    risco(d, curva((96, 232), (90, 268), (84, 302)), 5, r=r)
    risco(d, curva((160, 232), (166, 268), (172, 302)), 5, r=r)


def peito(d, r):
    risco(d, curva((62, 168), (76, 204), (104, 204), (134, 178)), 10, r=r)
    risco(d, curva((194, 168), (180, 204), (152, 204), (122, 182)), 10, r=r)
    for k in range(3):
        risco(d, curva((118 + 3 * k, 190 - 8 * k), (134, 184 - 8 * k), (146 - 2 * k, 180 - 8 * k)), 5, r=r)
    chama(d, 128, 136, .95, r)


def circulo(d, r):
    a = np.linspace(0, 2 * np.pi, 160)
    risco(d, np.column_stack([128 + 60 * np.cos(a - 1.3), 186 + 60 * np.sin(a - 1.3)]), 10, r=r)
    risco(d, curva((62, 150), (60, 178), (74, 196)), 9, r=r)
    risco(d, curva((194, 150), (196, 178), (182, 196)), 9, r=r)
    for s in (-1, 1):
        for k in range(3):
            risco(d, curva((128 + s * 62, 190 + 9 * k), (128 + s * 48, 194 + 9 * k), (128 + s * 40, 190 + 9 * k)), 5, r=r)
    chama(d, 128, 186, 1.0, r)


def palma(d, r):
    # um braço estendido, a mão aberta e o fogo que sai dela
    risco(d, curva((62, 160), (70, 200), (96, 216), (112, 196)), 9, r=r)
    risco(d, curva((190, 150), (170, 176), (140, 186)), 9, r=r)
    risco(d, curva((198, 186), (176, 206), (140, 210)), 8, r=r)
    risco(d, curva((140, 184), (118, 176), (108, 184), (112, 206), (140, 212)), 7, r=r)
    for k in range(4):
        an = np.radians(205 + 26 * k)
        p = np.array([118, 190])
        v = np.array([np.cos(an), np.sin(an)])
        risco(d, curva(p + v * 12, p + v * 26, p + v * 38), 6, r=r)
    for k in range(5):
        an = np.radians(196 + 26 * k)
        v = np.array([np.cos(an), np.sin(an)])
        risco(d, curva(np.array([118, 190]) + v * 50, np.array([118, 190]) + v * 62, np.array([118, 190]) + v * (76 + 8 * (k % 2))), 5, r=r)


for nome, gesto in (("peito", peito), ("circulo", circulo), ("palma", palma)):
    r = np.random.default_rng(len(nome))
    im = Image.new("L", (L * E, H * E), 0)
    d = ImageDraw.Draw(im)
    corpo(d, r)
    gesto(d, r)
    a = np.asarray(im.resize((L, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(.6)), float) / 255
    # a pedra gasta come o traço
    g = np.asarray(Image.fromarray((r.random((40, 32)) * 255).astype(np.uint8)).resize((L, H), Image.BICUBIC), float) / 255
    f = np.asarray(Image.fromarray((r.random((160, 128)) * 255).astype(np.uint8)).resize((L, H), Image.BICUBIC), float) / 255
    a = np.clip(a * np.clip(1.25 - .7 * (g > .72) - .35 * f, .15, 1), 0, 1)
    Image.fromarray(np.dstack([np.full((H, L, 3), 255, np.uint8), (a * 255).astype(np.uint8)])).save(os.path.join(SAIDA, "gesto_%s.png" % nome))
