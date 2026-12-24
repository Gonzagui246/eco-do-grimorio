"""Corpo do senhor: a mesma malha do Lio com as formas de um homem de oitenta anos, magro, tiradas do MPFB (CC0).

Malha, UV e pesos vêm de dados/base_lio.npz; as formas, dos arquivos .target do pacote, extraídos numa pasta.
Uso: python prepara_senhor.py <pasta com os .target.gz e o base.obj>      grava dados/base_senhor.npz
"""
import gzip
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import prepara_base as P                                     # noqa: E402

ALTURA = 1.816                                               # o olho fica na mesma altura do olho do Lio, para as medidas do rosto valerem; no jogo ele é encolhido
IDADES, MUSCULOS, GORDURAS = {'old': 1.}, {'averagemuscle': .45, 'minmuscle': .55}, {'averageweight': .25, 'minweight': .75}
TRACOS = {
    'head/head-age-incr': 1., 'head/head-fat-decr': .8, 'head/head-invertedtriangular': .30, 'head/head-scale-horiz-decr': .25,
    'forehead/forehead-temple-decr': .7, 'forehead/forehead-scale-vert-incr': .25,
    'nose/nose-scale-vert-incr': .55, 'nose/nose-volume-incr': .30, 'nose/nose-point-down': .60, 'nose/nose-hump-decr': .15, 'nose/nose-curve-convex': .30, 'nose/nose-width1-decr': .30,
    'nose/nose-flaring-incr': .25, 'nose/nose-base-down': .3,
    'mouth/mouth-angles-down': .45, 'mouth/mouth-lowerlip-volume-decr': .7, 'mouth/mouth-upperlip-volume-decr': .9, 'mouth/mouth-trans-in': .30, 'mouth/mouth-scale-horiz-decr': .15,
    'chin/chin-prominent-incr': .35, 'chin/chin-width-decr': .35, 'chin/chin-jaw-drop-incr': .2,
    'eyebrows/eyebrows-trans-down': .25, 'eyebrows/eyebrows-trans-forward': .45, 'eyebrows/eyebrows-angle-down': .30,
    'eyes/?-eye-bag-incr': .9, 'eyes/?-eye-eyefold-down': .55, 'eyes/?-eye-eyefold-angle-down': .5, 'eyes/?-eye-corner2-down': .4, 'eyes/?-eye-push1-in': .35, 'eyes/?-eye-scale-decr': .12,
    'cheek/?-cheek-bones-incr': .7, 'cheek/?-cheek-volume-decr': 1., 'cheek/?-cheek-inner-decr': .7,
    'ears/?-ear-scale-incr': .55, 'ears/?-ear-lobe-incr': .7, 'ears/?-ear-wing-incr': .3,
    'neck/neck-scale-horiz-decr': .5, 'neck/neck-scale-depth-decr': .3, 'neck/neck-trans-forward': .25,
}


def le_obj(arq):
    return np.array([[float(x) for x in l.split()[1:4]] for l in open(arq) if l.startswith('v ')])


def main(pasta):
    base = le_obj(os.path.join(pasta, '3dobjs__base.obj'))

    def soma(v, nome, peso):
        for lado in ('l', 'r') if '?' in nome else ('',):
            with gzip.open(os.path.join(pasta, 'targets__' + nome.replace('?', lado).replace('/', '__') + '.target.gz'), 'rt') as f:
                d = np.array([[float(x) for x in l.split()] for l in f if l.strip() and l[0] not in '#"'])
            if len(d):                                            # a forma média é um arquivo vazio
                v[d[:, 0].astype(int)] += d[:, 1:4] * peso

    def corpo(idades, musculos, gorduras, tracos):
        v = base.copy()
        for i, pi in idades.items():
            soma(v, 'macrodetails/caucasian-male-' + i, pi)
            for m, pm in musculos.items():
                for g, pg in gorduras.items():
                    soma(v, 'macrodetails/universal-male-%s-%s-%s' % (i, m, g), pi * pm * pg)
        for n, p in tracos.items():
            soma(v, n, p)
        return v
    z = dict(np.load(os.path.join(AQUI, 'dados', 'base_lio.npz')))
    iv = np.unique(z['quads'][z['grupo'] == list(z['nomes_grupo']).index('body')])

    def metros(v, altura):
        chao = v[iv, 1].min()
        esc = altura / (v[iv, 1].max() - chao)
        return np.stack([v[:, 0], -v[:, 2], v[:, 1] - chao], -1) * esc
    lio = metros(corpo({'young': 1 - P.IDADE, 'old': P.IDADE}, {'averagemuscle': 1 - P.MUSCULO, 'maxmuscle': P.MUSCULO}, {'averageweight': 1 - P.MAGREZA, 'minweight': P.MAGREZA}, P.ROSTO), P.ALTURA)
    dif = np.linalg.norm(lio - z['v'], axis=1)
    print('prova com o corpo do Lio: diferença média %.2f mm, maior %.2f mm' % (dif[iv].mean() * 1000, dif[iv].max() * 1000))
    velho = metros(corpo(IDADES, MUSCULOS, GORDURAS, TRACOS), ALTURA)
    muda = velho - z['v']
    # as juntas acompanham a carne em volta delas
    for k in ('a', 'b'):
        for i, p in enumerate(z[k]):
            d2 = ((z['v'] - p) ** 2).sum(1)
            viz = np.argsort(d2)[:60]
            w = 1 / (d2[viz] + 2e-4)
            z[k][i] = p + (muda[viz] * w[:, None]).sum(0) / w.sum()
    z['v'] = velho.astype(np.float32)
    np.savez_compressed(os.path.join(AQUI, 'dados', 'base_senhor.npz'), **z)
    o = list(z['osso'])
    print('base_senhor.npz: olho a %.3f m (Lio %.3f), quadril %.3f' % (z['a'][o.index('LeftEye')][2], np.load(os.path.join(AQUI, 'dados', 'base_lio.npz'))['a'][o.index('LeftEye')][2], z['a'][o.index('Hips')][2]))


if __name__ == '__main__':
    main(sys.argv[1])
