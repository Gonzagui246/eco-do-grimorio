"""Letras e selo das conjurações, em campo de distância: a borda fica nítida de perto e a largura do traço se escolhe no shader.
Uso (Python comum, com Pillow, numpy e scipy):  python texturas_magia.py      grava em assets/conjuracoes/"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(AQUI, '..'))
import runas                                                 # noqa: E402  (os mesmos sinais do resto do jogo)

SAI = os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes')


def campo(im, alcance):
    a = np.asarray(im) > 127
    d = edt(a) - edt(~a)
    return Image.fromarray(np.uint8(np.clip(.5 + d / (2 * alcance), 0, 1) * 255))


def letras(n=24, lado=128, q=4):
    im = Image.new('L', (n * runas.L * runas.Q, runas.L * runas.Q))
    d, r = ImageDraw.Draw(im), np.random.default_rng(90)
    for k in range(n):
        runas.sinal(d, k * runas.L * runas.Q, r)
    im = im.resize((n * lado * q, lado * q), Image.LANCZOS)
    campo(im, 9 * q).resize((n * lado, lado), Image.LANCZOS).save(os.path.join(SAI, 'letras.png'))


def selo(lado=1024, q=3):
    """Flor de arcos entrelaçados, estrelas e duas voltas de letras, como o miolo da luz-guia."""
    s = lado * q
    im = Image.new('L', (s, s))
    d = ImageDraw.Draw(im)
    c = s / 2
    R = lambda k: k * s / 2
    w = lambda k: max(1, round(k * q))

    def circ(r, e, x=0., y=0.):
        d.ellipse([c + R(x) - R(r), c + R(y) - R(r), c + R(x) + R(r), c + R(y) + R(r)], outline=255, width=w(e))

    def pol(n, passo, r, e, g=0.):
        p = [(c + R(r) * math.cos(g + 2 * math.pi * i / n), c + R(r) * math.sin(g + 2 * math.pi * i / n)) for i in range(n)]
        for i in range(n):
            d.line([p[i], p[(i + passo) % n]], fill=255, width=w(e))
    circ(.965, 4), circ(.93, 1.6), circ(.775, 1.6), circ(.75, 3), circ(.50, 2.4), circ(.475, 1.4), circ(.30, 1.4), circ(.17, 3), circ(.10, 1.5)
    for i in range(12):
        a = 2 * math.pi * i / 12
        circ(.25, 1.7, .50 * math.cos(a), .50 * math.sin(a))
    pol(12, 5, .75, 1.4)
    pol(8, 3, .475, 2)
    pol(6, 2, .30, 2, math.pi / 6)
    for i in range(72):
        a = 2 * math.pi * i / 72
        r0, r1 = (.93, .895 if i % 6 else .87)
        d.line([(c + R(r0) * math.cos(a), c + R(r0) * math.sin(a)), (c + R(r1) * math.cos(a), c + R(r1) * math.sin(a))], fill=255, width=w(1.5))
    rd = np.random.default_rng(29)
    n = 30
    for i in range(n):
        im1 = Image.new('L', (runas.L * runas.Q,) * 2)
        runas.sinal(ImageDraw.Draw(im1), 0, rd)
        t = int(R(.105))
        im1 = im1.resize((t, t), Image.LANCZOS).rotate(-360 * i / n - 90, resample=Image.BICUBIC, expand=True)
        a = 2 * math.pi * i / n
        im.paste(255, (int(c + R(.838) * math.cos(a) - im1.width / 2), int(c + R(.838) * math.sin(a) - im1.height / 2)), im1)
    campo(im, 10 * q).resize((lado, lado), Image.LANCZOS).save(os.path.join(SAI, 'selo.png'))


if __name__ == '__main__':
    os.makedirs(SAI, exist_ok=True)
    letras()
    selo()
