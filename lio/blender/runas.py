"""Desenha a faixa de símbolos dos anéis de magia: sinais inventados para o jogo, feitos de hastes, arcos e pontos.

Uso: python runas.py   (grava assets/efeitos/runas.png)
"""
import os

import numpy as np
from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
N, L, Q = 24, 64, 4                  # sinais, lado de cada um, desenho ampliado para sair liso


def sinal(d, x, r):
    """Um sinal: haste em pé, dois ou três traços presos nela e um arco ou ponto."""
    p = lambda a, b: (x + (.5 + a * .5) * L * Q, (.5 - b * .5) * L * Q)
    w = int(.075 * L * Q)
    linha = lambda *k: d.line([p(*q) for q in k], fill=255, width=w, joint="curve")
    c = r.choice([-.25, 0, .25])
    if r.random() < .8:
        linha((c, -.72), (c, .72))
    for _ in range(int(r.integers(1, 4))):
        a, b = r.choice([-.6, -.3, 0, .3, .6], 2)
        s = r.choice([-1, 1])
        linha((c, a), (c + s * r.uniform(.3, .5), b))
        if r.random() < .3:
            linha((c + s * .4, b), (c + s * .4, b + .3 * r.choice([-1, 1])))
    t = r.random()
    if t < .45:
        q, a = r.uniform(.2, .34), r.uniform(0, 360)
        e, f = p(c - q, .35 + q), p(c + q, .35 - q)
        d.arc([*e, *f], a, a + r.uniform(180, 330), fill=255, width=w)
    elif t < .8:
        e, f = p(c + .45 - .09, -.55 + .09), p(c + .45 + .09, -.55 - .09)
        d.ellipse([*e, *f], fill=255)


if __name__ == "__main__":
    r = np.random.default_rng(90)
    im = Image.new("L", (N * L * Q, L * Q))
    d = ImageDraw.Draw(im)
    for k in range(N):
        sinal(d, k * L * Q, r)
    para = os.path.join(AQUI, "..", "assets", "efeitos")
    os.makedirs(para, exist_ok=True)
    im.resize((N * L, L), Image.LANCZOS).save(os.path.join(para, "runas.png"))
