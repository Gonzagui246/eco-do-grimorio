"""Recorta os trechos usados do acervo de captura da Carnegie Mellon (mocap.cs.cmu.edu, uso livre, também comercial; BVH de B. Hahne).

Uso (Python do sistema): python -I cmu_recorta.py <pasta dos .bvh>      grava dados/movimentos/cmu.npz, só com os trechos da tabela.
Cada trecho: (arquivo, começo, fim, frente). frente = instante em que o quadril olha para o inimigo; ('pes', instante): do pé direito ao esquerdo; ('mao_r', instante): do peito à mão.
"""
import os
import sys

import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
UNIDADE = .056444                                            # a do acervo, em metros
JUNTAS = {'pelvis': 'Hips', 'spine_01': 'LowerBack', 'spine_02': 'Spine', 'spine_03': 'Spine1', 'neck_01': 'Neck1', 'head': 'Head'}
for _l, _s in (('Left', 'l'), ('Right', 'r')):
    for _n, _o in (('clavicle_', 'Shoulder'), ('upperarm_', 'Arm'), ('lowerarm_', 'ForeArm'), ('hand_', 'Hand'), ('middle_01_', 'HandIndex1'), ('thigh_', 'UpLeg'), ('calf_', 'Leg'), ('foot_', 'Foot'), ('ball_', 'ToeBase')):
        JUNTAS[_n + _s] = _l + _o
    JUNTAS['thumb_01_' + _s] = _l[0] + 'Thumb'
NOMES = list(JUNTAS)
QPS = 60
TRECHOS = {
    'tacada': ('124_07', 2.10, 4.05, ('pes', 2.95)),         # beisebol: passo, quadril, volta inteira do tronco
    'arremesso': ('124_01', 2.40, 4.70, ('pes', 3.60)),      # arremesso por cima, com o corpo todo atrás
    'machado': ('79_01', 1.60, 3.90, 3.0),                   # rachar lenha
    'um_dois': ('14_01', 7.80, 9.40, ('mao_r', 8.66)),       # boxe: jabe e direto
    'sobe_gancho': ('14_01', 23.20, 25.10, ('mao_r', 23.92)),  # boxe: soco que sobe e gancho de esquerda
    'estoca': ('135_09', 2.00, 8.70, ('mao_r', 3.00)),       # caratê: passo e soco reto, quatro vezes
    'chao': ('135_02', 4.50, 6.10, 5.30),           # caratê: desce num joelho com o punho
    'joelho': ('135_02', 25.60, 27.40, ('mao_r', 25.70)),    # caratê: joelho alto e pisada funda
    'empurra': ('12_04', 43.80, 48.20, ('maos', 47.2)),       # tai chi: recolhe e empurra com as duas palmas
    'abre': ('12_04', 27.60, 33.20, ('mao_l', 31.5)),          # tai chi: passo e braço que se abre
    'bruxo': ('120_03', 8.00, 11.00, ('maos', 9.60)),                  # braços ao alto e descida
}


def le(arq):
    L = open(arq).read().split('\n')
    nomes, pai, off, canais, pilha, i, ult = [], [], [], [], [], 0, -1
    while not L[i].startswith('MOTION'):
        p = L[i].split()
        if p:
            if p[0] in ('ROOT', 'JOINT'):
                pai.append(pilha[-1] if pilha else -1)
                nomes.append(p[1])
                off.append([0, 0, 0])
                canais.append([])
                ult = len(nomes) - 1
            elif p[0] == 'End':
                ult = -1
            elif p[0] == '{':
                pilha.append(ult if ult >= 0 else pilha[-1])
            elif p[0] == '}':
                pilha.pop()
            elif p[0] == 'OFFSET' and ult >= 0:
                off[ult] = [float(v) for v in p[1:4]]
            elif p[0] == 'CHANNELS' and ult >= 0:
                canais[ult] = p[2:]
        i += 1
    dt = float(L[i + 2].split()[2])
    d = np.array([[float(v) for v in l.split()] for l in L[i + 3:] if l.strip()])
    n, J, k = len(d), len(nomes), 0
    P, R = np.zeros((n, J, 3)), np.zeros((n, J, 3, 3))

    def eixo(e, a):
        a = np.radians(a)
        c, s, o, z = np.cos(a), np.sin(a), np.ones_like(a), np.zeros_like(a)
        return np.stack({'X': [o, z, z, z, c, -s, z, s, c], 'Y': [c, z, s, z, o, z, -s, z, c], 'Z': [c, -s, z, s, c, z, z, z, o]}[e], 1).reshape(-1, 3, 3)
    for j in range(J):
        r, t = np.tile(np.eye(3), (n, 1, 1)), np.tile(np.array(off[j], float), (n, 1))
        for ca in canais[j]:
            if ca.endswith('position'):
                t[:, 'XYZ'.index(ca[0])] = d[:, k]
            else:
                r = r @ eixo(ca[0], d[:, k])
            k += 1
        q = pai[j]
        P[:, j] = t if q < 0 else P[:, q] + np.einsum('nij,nj->ni', R[:, q], t)
        R[:, j] = r if q < 0 else R[:, q] @ r
    M = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)  # altura em z, frente = -y, esquerda = +x
    return nomes, P @ M.T * UNIDADE, M @ R @ M.T, dt


def quat(R):
    """Matrizes (n,3,3) para quatérnios (w, x, y, z), sem troca de sinal pelo caminho."""
    t = np.stack([1 + R[:, 0, 0] + R[:, 1, 1] + R[:, 2, 2], 1 + R[:, 0, 0] - R[:, 1, 1] - R[:, 2, 2], 1 - R[:, 0, 0] + R[:, 1, 1] - R[:, 2, 2], 1 - R[:, 0, 0] - R[:, 1, 1] + R[:, 2, 2]], 1)
    k = t.argmax(1)
    a, b, c = R[:, 2, 1] - R[:, 1, 2], R[:, 0, 2] - R[:, 2, 0], R[:, 1, 0] - R[:, 0, 1]
    e, f, g = R[:, 1, 0] + R[:, 0, 1], R[:, 0, 2] + R[:, 2, 0], R[:, 2, 1] + R[:, 1, 2]
    L = np.arange(len(R))
    q = np.stack([np.stack([t[:, 0], a, b, c], 1), np.stack([a, t[:, 1], e, f], 1), np.stack([b, e, t[:, 2], g], 1), np.stack([c, f, g, t[:, 3]], 1)], 1)[L, k]
    q /= np.linalg.norm(q, axis=1, keepdims=True)
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0:
            q[i] = -q[i]
    return q


def recorta(pasta, nome):
    arq, ini, fim, frente = TRECHOS[nome]
    nomes, P, R, dt = le(os.path.join(pasta, arq + '.bvh'))
    ids = [nomes.index(JUNTAS[n]) for n in NOMES]
    T0, P, R = P[0, ids], P[:, ids], np.einsum('nqij,qkj->nqik', R[:, ids], R[0, ids])   # giro em relação à pose em T (primeiro quadro)
    em = lambda t: min(len(P) - 1, int(round(t / dt)))
    if isinstance(frente, tuple):
        k = em(frente[1])
        j = lambda n: P[k, NOMES.index(n)]
        d = {'pes': lambda: j('foot_l') - j('foot_r'), 'mao_r': lambda: j('hand_r') - j('spine_03'), 'mao_l': lambda: j('hand_l') - j('spine_03'),
             'maos': lambda: (j('hand_l') + j('hand_r')) / 2 - j('spine_03')}[frente[0]]()
    else:
        d = R[em(frente), 0] @ np.array([0, -1., 0])
    a = np.arctan2(-d[0], -d[1])                             # gira o mundo até a frente dele ser -y
    G = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
    ts = np.arange(ini, fim + 1e-6, 1 / QPS) / dt
    k = np.clip(np.round(ts).astype(int), 0, len(P) - 1)
    chao = np.percentile(P[1:, [NOMES.index('ball_l'), NOMES.index('ball_r')], 2], 3) - T0[NOMES.index('ball_l'), 2]
    p = (P[k] - [0, 0, chao]) @ G.T
    p[..., :2] -= p[0, 0, :2]
    q = np.stack([quat(G @ R[k, j]) for j in range(len(ids))], 1)
    return p.astype(np.float32), q.astype(np.float32), T0.astype(np.float32)


if __name__ == '__main__':
    fora = {'nomes': np.array(NOMES), 'qps': QPS}
    for n in TRECHOS:
        fora[n + '|P'], fora[n + '|Q'], fora[n + '|T'] = recorta(sys.argv[1], n)
        print(n, fora[n + '|P'].shape)
    np.savez_compressed(os.path.join(AQUI, 'dados', 'movimentos', 'cmu.npz'), **fora)
