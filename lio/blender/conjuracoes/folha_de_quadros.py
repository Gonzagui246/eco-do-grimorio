"""Junta os quadros de fogo_filma.py em folhas para o Godot: a completa (Ultra), a leve (Baixa) e a de movimento, que emenda um quadro no outro.

Uso (Python comum, com numpy, opencv-python-headless e OpenEXR):  python folha_de_quadros.py <pasta da simulação> [tipos]      grava em assets/conjuracoes/
R = calor, G = luz de cima, B = luz da própria chama na fumaça, A = opacidade. No movimento, R e G = quanto cada ponto anda até o quadro seguinte.
"""
import glob
import os
import sys

import cv2
import numpy as np
import OpenEXR

AQUI = os.path.dirname(os.path.abspath(__file__))
SAI = os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes')
# realce = quanto se marcam as línguas de fogo
# recorte (fração da largura), quadro da completa e da leve (largura, altura), laço, força do calor
TIPOS = {
    'mao': dict(corta=.5, cheia=(192, 384), leve=(64, 128), laco=True, calor=1.0),
    'voo': dict(corta=.5, cheia=(192, 384), leve=(64, 128), laco=True, calor=1.0),
    'estouro': dict(corta=1., cheia=(320, 320), leve=(128, 128), laco=False, calor=.5, realce=2.2),
    'poeira': dict(corta=1., cheia=(320, 320), leve=(128, 128), laco=False, calor=0.),
}
N, LEVE = 64, 36                     # quadros: 8 x 8 na completa e no movimento, 6 x 6 na leve
PASSO = .06                          # maior deslocamento guardado, em fração do quadro


def le(f):
    c = OpenEXR.File(f).channels()
    return np.asarray((c.get('RGBA') or next(iter(c.values()))).pixels, np.float32)


def folha(qs, lado):
    return np.vstack([np.hstack(qs[i:i + lado]) for i in range(0, lado * lado, lado)])


for tipo, c in TIPOS.items():
    if len(sys.argv) > 2 and tipo not in sys.argv[2:]:
        continue
    fs = sorted(glob.glob(os.path.join(sys.argv[1], tipo, '*.exr')))
    if len(fs) < N:
        print(tipo, 'faltam quadros:', len(fs))
        continue
    qs = []
    for f in fs:
        a = le(f)
        l = a.shape[1]
        m = int(l * (1 - c['corta']) / 2)
        a = a[:, m:l - m]
        o = np.empty_like(a)
        o[..., 0] = 1 - np.exp(-a[..., 0] * c['calor'])
        for raio, k in ((l / 38, 1.1), (l / 130, .9)):       # realça as línguas, que a soma da profundidade do fogo amolece
            o[..., 0] = np.clip(o[..., 0] + k * c.get('realce', 1.) * (o[..., 0] - cv2.GaussianBlur(o[..., 0], (0, 0), raio)), 0, 1)
        o[..., 1] = np.sqrt(np.clip(a[..., 1] / 1.6, 0, 1))
        o[..., 2] = np.sqrt(np.clip(a[..., 2] / .8, 0, 1))
        o[..., 3] = np.clip(a[..., 3], 0, 1)
        qs.append(o)
    if c['laco']:                    # os quadros que sobram no fim se dissolvem no começo, e o laço fecha
        sobra = len(qs) - N
        for i in range(sobra):
            k = (i + 1) / (sobra + 1)
            qs[i] = qs[i] * k + qs[N + i] * (1 - k)
    qs = qs[:N]
    # a borda do quadro some, para nunca aparecer um corte reto
    h, w = qs[0].shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    b = np.minimum.reduce([x / (w * .07), (w - 1 - x) / (w * .07), y / (h * .07), (h - 1 - y) / (h * .07) if tipo not in ('estouro', 'poeira') else np.ones_like(x) * 9.]).clip(0, 1)
    if tipo == 'estouro':            # a fumaça enche o cubo da simulação no fim: um apagado redondo esconde as quinas
        d = np.hypot((x / w - .5) / .5, (y / h - .62) / .62)
        b = np.minimum(b, ((1. - d) / .38).clip(0, 1))
    b = (b * b * (3 - 2 * b))[..., None]
    qs = [q * b for q in qs]
    grava = lambda n, q, t, lado: cv2.imwrite(os.path.join(SAI, n), np.uint8(np.clip(folha([cv2.resize(i, t, interpolation=cv2.INTER_AREA) for i in q], lado), 0, 1)[..., [2, 1, 0, 3]] * 255 + .5))
    grava('fogo_%s.png' % tipo, qs, c['cheia'], 8)
    grava('fogo_%s_leve.png' % tipo, [qs[int(i * N / LEVE)] for i in range(LEVE)], c['leve'], 6)
    mv, tam = [], (c['cheia'][0] // 2, c['cheia'][1] // 2)
    cz = [np.uint8(np.clip(cv2.resize(q[..., 0] * .75 + q[..., 3] * .25, tam, interpolation=cv2.INTER_AREA), 0, 1) * 255) for q in qs]
    for i in range(N):
        fl = cv2.calcOpticalFlowFarneback(cz[i], cz[(i + 1) % N if c['laco'] else min(N - 1, i + 1)], None, .5, 4, 21, 4, 7, 1.5, 0)
        fl = cv2.GaussianBlur(fl, (0, 0), 2.5) / np.array(tam, np.float32) / PASSO
        g = cv2.resize(fl, (tam[0] // 2, tam[1] // 2), interpolation=cv2.INTER_AREA)
        mv.append(np.dstack([np.full(g.shape[:2], .5, np.float32), g[..., 1] * .5 + .5, g[..., 0] * .5 + .5]))
    cv2.imwrite(os.path.join(SAI, 'fogo_%s_mov.png' % tipo), np.uint8(np.clip(folha(mv, 8), 0, 1) * 255 + .5))
    print(tipo, 'pronto; maior passo %.3f' % max(np.abs(m[..., 1:] * 2 - 1).max() * PASSO for m in mv))
