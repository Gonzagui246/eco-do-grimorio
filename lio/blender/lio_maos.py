"""Mãos do Lio: poses e movimentos dos dedos vindos do Handcraft (MIT, Copyright 2026 Kevin Ngo; ver docs/LICENCAS.md).

`dados/maos.npz` guarda só as trilhas de rotação usadas, da mão esquerda (a direita é o espelho): quadros x 15 juntas x 4,
60 quadros por segundo, na ordem indicador, médio, anelar, mínimo e polegar, da base para a ponta.
Aqui cada junta passa para o osso do Lio pela posição dos nós dos dedos dele, sem depender do comprimento da mão.

Para refazer o arquivo de dados, com o Python comum:   python lio_maos.py <pasta com hands.glb do Handcraft>
"""
import json
import os
import struct
import sys

import numpy as np

DADOS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dados', 'maos.npz')
USADAS = ('Rest', 'Stretch', 'Fatigue', 'Chill', 'Flinch', 'Fidget', 'Resolve', 'Halt', 'Easy', 'Beckon', 'Ripple', 'Gather', 'Fan', 'Rail', 'Handle', 'Line', 'RollGrip',
          'Feed', 'Cup', 'Pinch', 'Press', 'Case', 'Crimp', 'BearWeight', 'Stylus', 'Toss', 'Point')
FATOR = 60.                                                  # quadros por segundo da origem


def extrai(pasta):
    d = open(os.path.join(pasta, 'hands.glb'), 'rb').read()
    n = struct.unpack('<I', d[12:16])[0]
    j, b = json.loads(d[20:20 + n]), d[20 + n + 8:]

    def dados(i):
        a = j['accessors'][i]
        o = j['bufferViews'][a['bufferView']].get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(b, np.float32, a['count'] * 4, o).reshape(-1, 4)
    nos = {x['name']: x for x in j['nodes']}
    ordem = ['%s_0%d_l' % (d, k) for d in ('index', 'middle', 'ring', 'pinky', 'thumb') for k in (1, 2, 3)]
    fora = {'_descanso': np.array([nos[o]['rotation'] for o in ordem], np.float32), '_lugar': np.array([nos[o]['translation'] for o in ordem], np.float32)}
    for an in j['animations']:
        if an['name'][-2:] == '_l' and an['name'][:-2] in USADAS:
            por = {j['nodes'][c['target']['node']]['name']: dados(an['samplers'][c['sampler']]['output']) for c in an['channels']}
            fora[an['name'][:-2]] = np.stack([por[o] for o in ordem], 1)
    np.savez_compressed(DADOS, **{k: v.astype(np.float32) for k, v in fora.items()})
    print('maos.npz %d KB, %d movimentos' % (os.path.getsize(DADOS) / 1024, len(fora) - 2))


if __name__ == '__main__':
    extrai(sys.argv[1])
    sys.exit()

from mathutils import Matrix, Quaternion, Vector as V          # noqa: E402  (daqui para baixo, só dentro do Blender)

import lio_modelo as L                                         # noqa: E402

DEDOS = ('Index', 'Middle', 'Ring', 'Little', 'Thumb')
JUNTAS = {d: ('Proximal', 'Intermediate', 'Distal') for d in DEDOS[:4]}
JUNTAS['Thumb'] = ('Metacarpal', 'Proximal', 'Distal')
_z = np.load(DADOS)
BASE, LUGAR = _z['_descanso'], _z['_lugar']


def _q(v, lado):
    x, y, z, w = (float(k) for k in v)
    return Quaternion((w, x, y, z)) if lado == 'Left' else Quaternion((w, -x, -y, z))


def _encaixe(lado):
    """Giro e escala que levam a mão da origem para a mão do Lio em descanso, pelos cinco nós dos dedos."""
    s = np.array([LUGAR[i * 3] for i in range(5)], float)
    if lado == 'Right':
        s[:, 2] *= -1
    a = np.array([L.A[lado + d + JUNTAS[d][0]] - L.A[lado + 'Hand'] for d in DEDOS], float)
    peso = np.array([1, 1.4, 1, 1, .5])[:, None]
    u, sg, vt = np.linalg.svd((s * peso).T @ (a * peso))
    r = vt.T @ np.diag([1, 1, np.sign(np.linalg.det(vt.T @ u.T))]) @ u.T
    escala = float((np.linalg.norm(a[:4], axis=1) / np.linalg.norm(s[:4], axis=1)).mean())
    return Matrix(r.tolist()).to_quaternion(), escala


ENCAIXE = {l: _encaixe(l) for l in ('Left', 'Right')}


def _corrente(qs):
    a = qs[0]
    b = a @ qs[1]
    return a, b, b @ qs[2]


def _prepara(lado):
    """Por junta: o descanso da origem (invertido) e o giro que deita o osso do Lio sobre o osso da origem."""
    r = ENCAIXE[lado][0]
    fora = []
    for i, d in enumerate(DEDOS):
        g0 = _corrente([_q(BASE[i * 3 + k], lado) for k in range(3)])
        l = []
        for k, j in enumerate(JUNTAS[d]):
            nome = lado + d + j
            osso = (L.B[nome] - L.A[nome]).normalized()
            l.append((nome, g0[k].inverted(), osso.rotation_difference(r @ g0[k] @ V((1, 0, 0)))))
        fora.append(l)
    return fora


PREPARO = {l: _prepara(l) for l in ('Left', 'Right')}
_memo = {}


def pose(lado, nome, t):
    """{osso: giro local} no instante t (segundos) do movimento `nome`, já nos ossos do Lio."""
    v = _z[nome] if nome not in _memo else _memo[nome]
    _memo[nome] = v
    x = max(0., min(len(v) - 1.001, t * FATOR))
    i, f = int(x), x - int(x)
    r = ENCAIXE[lado][0]
    ri = r.inverted()
    fora = {}
    for n, l in enumerate(PREPARO[lado]):
        g = _corrente([_q(v[i][n * 3 + k], lado).slerp(_q(v[i + 1][n * 3 + k], lado), f) for k in range(3)])
        pai = Quaternion()
        for k, (osso, volta, deita) in enumerate(l):
            q = r @ g[k] @ volta @ ri @ deita
            fora[osso] = pai.inverted() @ q
            pai = q
    return fora


def dura(nome):
    if nome not in _memo:
        _memo[nome] = _z[nome]
    return (len(_memo[nome]) - 1) / FATOR


def mistura(a, b, k, atraso=0.):
    """De a para b. atraso > 0: o mínimo e o anelar chegam primeiro e o polegar por último, como uma mão que fecha de verdade."""
    fora = {}
    for o in a:
        kk = k
        if atraso:
            n = next(i for i, d in enumerate(DEDOS) if d in o)
            kk = max(0., min(1., k + atraso * (n - 1.5 if n < 4 else -2.) * 4 * k * (1 - k)))
        fora[o] = a[o].slerp(b[o], kk)
    return fora


# instantes escolhidos: (movimento, segundo)
ABERTA, RELAXADA, PUNHO, CABO, FINO = ('Halt', 1.0), ('Rest', .82), ('Resolve', 2.2), ('Handle', 2.08), ('Rail', 1.45)
_fixas = {}


def fixa(lado, qual):
    if (lado, qual) not in _fixas:
        _fixas[(lado, qual)] = pose(lado, *qual)
    return _fixas[(lado, qual)]


def pegada_do_cabo():
    """Onde o cabo passa na mão direita: (eixo, direção dos dedos, para onde olha a palma, centro), nos eixos do personagem."""
    r, esc = ENCAIXE['Right']
    return r @ V((0, 1, 0)), r @ V((1, 0, 0)), r @ V((0, 0, -1)), r @ (V((.097, 0, -.0361)) * esc)


# ---------------------------------------------------------------- a mão em cada instante
def _respira(fase, lado):
    """Segundo do movimento `Rest` para o instante atual: os dedos nunca ficam congelados, e as duas mãos não mexem juntas."""
    if not fase:
        return RELAXADA[1]
    f, seg, repete = fase
    d = dura('Rest')
    if repete and seg >= 2.4:
        return d * ((f * max(1, round(seg / d)) + (0. if lado == 'Left' else .37)) % 1.)
    v = (f if repete else f * seg / 1.6) + (.0 if lado == 'Left' else .5)
    return 1.6 + .75 * float(np.sin(2 * np.pi * v))


def fecha(lado, graus, cabo=0., fase=None):
    """Negativo abre a palma, 16 é a mão solta, 62 fecha: em punho (cabo = 0) ou em volta da madeira (cabo = 1)."""
    solta = pose(lado, 'Rest', _respira(fase, lado))
    if graus < 16:
        return mistura(solta, fixa(lado, ABERTA), min(1., (16 - graus) / 30.))
    cabo = max(0., min(1., cabo))
    fim = fixa(lado, CABO) if cabo > .99 else fixa(lado, PUNHO) if cabo < .01 else mistura(fixa(lado, PUNHO), fixa(lado, CABO), cabo)
    return mistura(solta, fim, min(1., (graus - 16) / 46.), .16)


def _rola(lado, t):
    """A pegada do cabo com a folga do movimento `RollGrip`: os dedos aliviam, deixam a madeira rolar e fecham de novo."""
    a, b, c = fixa(lado, CABO), fixa(lado, ('RollGrip', 0.)), pose(lado, 'RollGrip', t)
    return {o: a[o] @ b[o].inverted() @ c[o] for o in a}


def rolagem(f, seg, graus=15.):
    """Quanto o cabo gira na palma (graus) junto com _rola, num ciclo de `seg` segundos."""
    t = f * seg
    s = lambda a, b: (lambda x: x * x * (3 - 2 * x))(max(0., min(1., (t - a) / (b - a))))
    return graus * (s(.77, 1.20) - s(1.33, 1.92))


# Mãos próprias de alguns gestos: {gesto: {lado: [(instante de 0 a 1, (movimento, segundo) ou None)]}}. None = a mão que a pose já tinha.
# Duas chaves seguidas do mesmo movimento tocam o movimento; entre movimentos diferentes a mão passa de um para o outro.
_SOLTA_O_CABO = lambda a, b, fim=RELAXADA: [(0, CABO), (a, CABO), ((a + b) / 2, ('Handle', 2.72)), (b, ('Handle', 2.92)), (min(.98, b + .16), fim), (1, fim)]
GESTOS = {
    'puxar': {'Right': [(0, RELAXADA), (.10, ('Handle', .45)), (.24, ('Handle', .63)), (.34, ('Handle', 1.05)), (1, CABO)]},
    'guardar': {'Right': _SOLTA_O_CABO(.60, .76)},
    'embainha': {'Right': [(0, CABO), (.32, CABO), (.42, ('Handle', 2.80)), (.60, PUNHO), (1, PUNHO)]},
    'saque': {'Right': [(0, ('Handle', .70)), (.12, ('Handle', 1.05)), (1, CABO)]},
    'testa': {'Right': [(0, CABO), (.44, CABO), (.50, ('Feed', 1.10)), (.56, ('Feed', 1.55)), (.70, ('Feed', 2.05)), (.76, ('Feed', 2.24)), (.84, CABO), (1, CABO)]},
    'ajeita': {'Left': [(0, None), (.32, None), (.40, ('Case', .80)), (.47, ('Case', 1.30)), (.60, ('Case', 1.95)), (.70, ('Case', 2.90)), (.80, None), (1, None)]},
    'ombros': {'Left': [(0, None), (.16, None), (.30, ('Stretch', 1.0)), (.44, ('Stretch', 1.75)), (.62, None), (1, None)]},
    'alcancar': {'Left': [(0, None), (.12, None), (.32, ('Press', .72)), (.50, ('Press', 1.10)), (.68, ('Press', 1.95)), (.86, None), (1, None)]},
    'abaixar': {'Left': [(0, None), (.10, None), (.28, ('Pinch', .66)), (.46, ('Pinch', 1.10)), (.76, ('Pinch', 1.50)), (.90, ('Gather', 1.35)), (1, None)]},
    'proteger': {'Left': [(0, None), (.05, ('Flinch', .70)), (.14, ('Halt', .55)), (.46, ('Halt', 1.60)), (.62, None), (1, None)]},
    'conjurar': {'Left': [(0, None), (.10, ('Cup', .50)), (.30, ('Cup', 1.60)), (.52, ('Toss', .72)), (.62, ('Halt', .52)), (.80, ('Halt', 1.20)), (1, None)]},
    'apanhar': {'Left': [(0, None), (.14, ('Flinch', .62)), (.40, ('Flinch', .95)), (.80, None), (1, None)]},
    'cansado': {'Left': [(0, ('Fatigue', 0.)), (1, ('Fatigue', 3.05))]},
    'solto_cansado': {'Left': [(0, ('Fatigue', 0.)), (1, ('Fatigue', 3.05))]},
    'sentado_fogo': {'Right': [(0, ('Fidget', 0.)), (1, ('Fidget', 3.73))]},
    'maos_guarda': {'Left': [(0, ('Resolve', 1.90)), (.5, ('Resolve', 2.72)), (1, ('Resolve', 1.90))], 'Right': [(0, ('Resolve', 2.72)), (.5, ('Resolve', 1.90)), (1, ('Resolve', 2.72))]},
    'fogo_palma': {l: [(0, None), (.20, ('Cup', 1.30)), (.34, ('Cup', 1.60)), (.44, ('Halt', .52)), (.74, ('Halt', 1.55)), (1, None)] for l in ('Left', 'Right')},
    'fogo_circulo': {l: [(0, None), (.20, ('Cup', .90)), (.44, ('Cup', 1.60)), (.76, ('Cup', 2.20)), (1, None)] for l in ('Left', 'Right')},
    'feitico': {l: [(0, None), (.26, None), (.36, ('Cup', .95)), (.60, ('Cup', 1.60)), (.69, ('Halt', .52)), (.88, ('Halt', 1.55)), (1, None)] for l in ('Left', 'Right')},
    'queimou': {l: [(0, ('Halt', .60)), (.10, ('Flinch', .62)), (.22, ('Flinch', .95)), (.34, ('Stretch', 1.05)), (.52, ('Flinch', 1.60)), (.80, ('Flinch', 2.10)), (1, None)] for l in ('Left', 'Right')},
    'bracada': {l: [(0, ('Case', 1.60)), (1, ('Case', 1.60))] for l in ('Left', 'Right')},
    'arremesso': {'Right': [(0, CABO), (.37, CABO), (.42, ('Handle', 2.72)), (.47, ('Halt', .70)), (.70, None), (1, CABO)], 'Left': [(0, ('Halt', 1.)), (.40, ('Halt', 1.3)), (.60, None), (1, None)]},
    'lanca_mira': {'Left': [(0, ('Halt', 1.)), (.5, ('Halt', 1.4)), (1, ('Halt', 1.))]},
}
_FINO, _VARA = ('Line', 1.40), FINO                          # colher, faca e espeto pedem a mão mais fechada; o machado, o meio-termo
for _n, _g in (('cortar', _FINO), ('mexer', _FINO), ('comer', _FINO), ('come_carne', _FINO), ('assa', _FINO), ('talhar', _FINO), ('acender', _FINO), ('rachar', _VARA), ('machado_pronto', _VARA)):
    GESTOS.setdefault(_n, {})['Right'] = [(0, _g), (1, _g)]
for _n in ('rachar', 'machado_pronto'):
    GESTOS[_n]['Left'] = [(0, _VARA), (1, _VARA)]
GESTOS['cortar']['Left'] = [(0, ('Crimp', 1.10)), (1, ('Crimp', 1.10))]          # segura a raiz com as pontas dos dedos dobradas
GESTOS['talhar']['Left'] = [(0, None), (.12, _VARA), (.86, _VARA), (1, None)]


def _na_linha(lado, chaves, f, atual):
    i = max(0, min(len(chaves) - 2, sum(k[0] <= f for k in chaves) - 1))
    (fa, a), (fb, b) = chaves[i], chaves[i + 1]
    x = max(0., min(1., (f - fa) / max(1e-6, fb - fa)))
    if a and b and a[0] == b[0]:
        return pose(lado, a[0], a[1] + (b[1] - a[1]) * x)
    de, ate = (pose(lado, *k) if k else atual for k in (a, b))
    return mistura(de, ate, x * x * (3 - 2 * x), .10)


def completa(p, nome, f, seg):
    """Troca os dedos da pose pelos do gesto, quando ele tem mãos próprias."""
    linha = dict(GESTOS.get(nome, {}))
    if nome == 'parado':
        p.r.update(_rola('Right', dura('RollGrip') * min(1., f * seg / dura('RollGrip'))))
        from lio_animacao import N0, U0, rot
        p.r['Cajado'] = rot(U0, rolagem(f, seg))
    for lado, chaves in linha.items():
        atual = {o: p.r.get(o, Quaternion()) for l in PREPARO[lado] for o, _, _ in l}
        p.r.update(_na_linha(lado, chaves, f, atual))
    for d in [o for l in ('Left', 'Right') for d in PREPARO[l] for o, _, _ in d]:
        p.g.pop(d, None)
        p.p.pop(d, None)
    return p


def com_maos(nome, fn, seg, repete):
    """A mesma função de pose, com o relógio das mãos ligado e os dedos próprios do gesto."""
    from lio_animacao import Pose

    def pose_(f):
        antes, Pose.fase = Pose.fase, (f, seg, repete)
        try:
            return completa(fn(f), nome, f, seg).fecha()
        finally:
            Pose.fase = antes
    return pose_
