"""Prepara a base anatômica do Lio, da mãe e dele criança (só precisa rodar de novo para mudar corpo ou rosto).

Lê a malha humana e os ajustes de forma do MakeHuman (recursos gráficos CC0, domínio público),
aplica idade, corpo e traços e grava dados/base_<quem>.npz, que o lio.py e o familia.py usam.

Uso: python prepara_base.py <human_full_size.json> <targets.npz> [lio | mae | menino]
"""
import json
import os
import re
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))

# Corpo: entre 40 e 50 anos, resistente, sem ser fisiculturista.
IDADE = 0.42        # 0 = jovem, 1 = idoso
MUSCULO = 0.62      # 0 = médio, 1 = máximo
MAGREZA = 0.10      # 0 = peso médio, 1 = mínimo
ALTURA = 1.80       # metros, descalço

ROSTO = {
    'head/head-rectangular': .35, 'head/head-fat-decr': .35, 'head/head-age-incr': .55,
    'forehead/forehead-temple-decr': .3,
    'nose/nose-hump-incr': .35, 'nose/nose-scale-vert-incr': .25, 'nose/nose-width2-incr': .3,
    'nose/nose-point-down': .25, 'nose/nose-trans-in': .15,
    'mouth/mouth-angles-down': .25, 'mouth/mouth-lowerlip-volume-decr': .3, 'mouth/mouth-upperlip-volume-decr': .35,
    'chin/chin-width-incr': .3, 'chin/chin-jaw-drop-incr': .15, 'chin/chin-prominent-incr': .2,
    'eyebrows/eyebrows-trans-down': .3, 'eyebrows/eyebrows-trans-forward': .35, 'eyebrows/eyebrows-angle-down': .25,
    'eyes/?-eye-bag-incr': .45, 'eyes/?-eye-eyefold-down': .15, 'eyes/?-eye-height2-decr': .05,
    'cheek/?-cheek-bones-incr': .4, 'cheek/?-cheek-volume-decr': .55, 'cheek/?-cheek-inner-decr': .2,
    'neck/neck-scale-horiz-incr': .2, 'torso/torso-vshape-incr': .25, 'stomach/stomach-tone-incr': .3,
}

# Outras figuras: (sexo, mistura de idades, altura, traços, músculo e magreza se não forem os comuns)
OUTROS = {
    'mae': ('female', {'young': 1.}, 1.67, {'head/head-oval': .4, 'cheek/?-cheek-volume-decr': .35, 'eyes/?-eye-bag-incr': .2}),
    'menino': ('male', {'child': 1.}, 1.12, {}),
    # corpo de partida do Caminhante Sombrio: seco, velho, só músculo e osso
    'caminhante': ('male', {'young': .5, 'old': .5}, 1.95, {'head/head-fat-decr': 1., 'cheek/?-cheek-volume-decr': 1., 'cheek/?-cheek-bones-incr': .8, 'neck/neck-scale-horiz-decr': .5}, .55, .85),
}

# Esqueleto do jogo (nomes do SkeletonProfileHumanoid do Godot) <- ossos da base que cada um absorve.
# (nome, pai, junta inicial, junta final, ossos absorvidos)
LADO = [
    ('Shoulder', 'UpperChest', 'clavicle', 'shoulder01', ['clavicle', 'shoulder01']),
    ('UpperArm', 'Shoulder', 'upperarm01', 'lowerarm01', ['upperarm01', 'upperarm02']),
    ('LowerArm', 'UpperArm', 'lowerarm01', 'wrist', ['lowerarm01']),
    ('LowerArmTwist', 'LowerArm', 'lowerarm02', 'wrist', ['lowerarm02']),
    ('Hand', 'LowerArm', 'wrist', 'metacarpal2>', ['wrist', 'metacarpal1', 'metacarpal2', 'metacarpal3', 'metacarpal4']),
    ('ThumbMetacarpal', 'Hand', 'finger1-1', 'finger1-2', ['finger1-1']),
    ('ThumbProximal', 'ThumbMetacarpal', 'finger1-2', 'finger1-3', ['finger1-2']),
    ('ThumbDistal', 'ThumbProximal', 'finger1-3', 'finger1-3>', ['finger1-3']),
    ('UpperLeg', 'Hips', 'upperleg01', 'lowerleg01', ['upperleg01', 'upperleg02']),
    ('LowerLeg', 'UpperLeg', 'lowerleg01', 'foot', ['lowerleg01', 'lowerleg02']),
    ('Foot', 'LowerLeg', 'foot', 'toe2-1', ['foot']),
    ('Toes', 'Foot', 'toe2-1', 'toe2-3>', ['toe%d-%d' % (a, b) for a in range(1, 6) for b in range(1, 4)]),
    ('Eye', 'Head', 'eye', 'eye>', ['eye']),
]
for i, dedo in enumerate(['Index', 'Middle', 'Ring', 'Little']):
    f = 'finger%d-' % (i + 2)
    LADO += [(dedo + 'Proximal', 'Hand', f + '1', f + '2', [f + '1']),
             (dedo + 'Intermediate', dedo + 'Proximal', f + '2', f + '3', [f + '2']),
             (dedo + 'Distal', dedo + 'Intermediate', f + '3', f + '3>', [f + '3'])]
CENTRO = [
    ('Hips', None, 'spine05', 'spine04', ['root', 'spine05', 'pelvis.L', 'pelvis.R']),
    ('Spine', 'Hips', 'spine04', 'spine03', ['spine04']),
    ('Chest', 'Spine', 'spine03', 'spine02', ['spine03']),
    ('UpperChest', 'Chest', 'spine02', 'neck01', ['spine02', 'spine01', 'breast.L', 'breast.R']),
    ('Neck', 'UpperChest', 'neck01', 'head', ['neck01', 'neck02', 'neck03']),
    ('Head', 'Neck', 'head', 'head>', ['head']),
    ('Jaw', 'Head', 'jaw', 'jaw>', ['jaw', 'special04', 'oris02', 'oris01', 'oris06.L', 'oris06.R', 'oris07.L', 'oris07.R', 'tongue00']),
]


def main(malha, alvos, quem='lio'):
    d = json.load(open(malha))
    z = np.load(alvos)
    v = np.array(d['vertices'], np.float64).reshape(-1, 3)

    def soma(nome, peso):
        for lado in ('l', 'r') if '?' in nome else ('',):
            n = 'targets/' + nome.replace('?', lado)
            v[z[n + '.index']] += z[n + '.vector'] * 1e-3 * peso

    sexo, idades, altura, tracos, *resto = OUTROS.get(quem, ('male', {'young': 1 - IDADE, 'old': IDADE}, ALTURA, ROSTO, MUSCULO, MAGREZA))
    musculo, magreza = resto or (0, .5)
    for idade, pi in idades.items():
        soma('macrodetails/caucasian-%s-%s' % (sexo, idade), pi)
        for musc, pm in (('averagemuscle', 1 - musculo), ('maxmuscle', musculo)):
            for gord, pg in (('averageweight', 1 - magreza), ('minweight', magreza)):
                if pm * pg:
                    soma('macrodetails/universal-%s-%s-%s-%s' % (sexo, idade, musc, gord), pi * pm * pg)
    for n, p in tracos.items():
        soma(n, p)

    q = np.array(d['faces']).reshape(-1, 10)
    assert (q[:, 0] == 11).all()
    grupos = [m['DbgName'] for m in d['materials']]
    juntas = d['metadata']['joint_pos_idxs']
    pos = {k: v[i].mean(0) for k, i in juntas.items()}

    def junta(n, lado):
        fim = n.endswith('>')
        n = n.rstrip('>')
        for cand in (n + lado, n):
            k = cand + ('____tail' if fim else '____head')
            if k in pos:
                return pos[k]
        raise KeyError(n)

    ossos, absorve = [], {}
    for nome, pai, a, b, lst in CENTRO:
        ossos.append((nome, pai or '', junta(a, ''), junta(b, '')))
        absorve.update({x: nome for x in lst})
    for sufixo, pre in (('.L', 'Left'), ('.R', 'Right')):
        for nome, pai, a, b, lst in LADO:
            p = pre + pai if any(pai == l[0] for l in LADO) else pai
            ossos.append((pre + nome, p, junta(a, sufixo), junta(b, sufixo)))
            absorve.update({x + sufixo: pre + nome for x in lst})

    nomes = [re.sub('____head$', '', b['name']) for b in d['bones']]
    pais = [b['parent'] for b in d['bones']]

    def destino(i):                       # ossos do rosto que sobram vão para o ancestral mais próximo
        while nomes[i] not in absorve:
            i = pais[i]
        return absorve[nomes[i]]

    indice = {o[0]: i for i, o in enumerate(ossos)}
    mapa = np.array([indice[destino(i)] if nomes[i] in absorve or pais[i] >= 0 else 0 for i in range(len(nomes))])
    si = np.array(d['skinIndices']).reshape(-1, 4)
    sw = np.array(d['skinWeights'], np.float64).reshape(-1, 4)
    pesos = np.zeros((len(v), len(ossos)), np.float32)
    for k in range(4):
        np.add.at(pesos, (np.arange(len(v)), mapa[si[:, k]]), sw[:, k])
    pesos /= np.maximum(pesos.sum(1, keepdims=True), 1e-6)

    # decímetros com Y para cima -> metros com Z para cima e frente em -Y; pés no chão
    corpo = q[q[:, 5] == grupos.index('body')]
    chao = v[np.unique(corpo[:, 1:5]), 1].min()
    esc = altura / (v[np.unique(corpo[:, 1:5]), 1].max() - chao)
    conv = lambda p: np.stack([p[..., 0], -p[..., 2], p[..., 1] - chao], -1) * esc
    uv = np.array(d['uvs'][0], np.float32).reshape(-1, 2)
    manter = [i for i, g in enumerate(grupos) if not g.startswith('joint')]
    q = q[np.isin(q[:, 5], manter)]
    np.savez_compressed(
        os.path.join(AQUI, 'dados', 'base_%s.npz' % quem), v=conv(v).astype(np.float32), quads=q[:, 1:5].astype(np.int32),
        grupo=q[:, 5].astype(np.int32), nomes_grupo=np.array(grupos[:max(manter) + 1]), uv=uv, uvq=q[:, 6:10].astype(np.int32),
        pesos=pesos.astype(np.float16), osso=np.array([o[0] for o in ossos]), pai=np.array([o[1] for o in ossos]),
        a=conv(np.array([o[2] for o in ossos])), b=conv(np.array([o[3] for o in ossos])))
    alt = conv(v)[np.unique(corpo[:, 1:5]), 2].max()
    print('base_%s.npz: %d quads, %d ossos, altura %.2f m' % (quem, len(q), len(ossos), alt))


if __name__ == '__main__':
    main(*sys.argv[1:4])
