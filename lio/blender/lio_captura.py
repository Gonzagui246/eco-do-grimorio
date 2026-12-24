"""Leva os movimentos do Mesh2Motion (CC0, dados/movimentos/*.glb) ao corpo do Lio.

Cada função devolve fase -> Pose, como em lio_animacao: a túnica, o cajado e a gravação continuam os mesmos.
Só depende dos nomes dos ossos do Lio: quando o modelo dele mudar, basta gerar de novo.
"""
import json
import math
import os
import struct

import numpy as np
from mathutils import Quaternion, Vector as V

import lio_animacao as G

A = G.A
AQUI = os.path.dirname(os.path.abspath(__file__))
PASTA = os.path.join(AQUI, 'dados', 'movimentos')
LADOS = (('Left', 'l', 1), ('Right', 'r', -1))


# ---------------------------------------------------------------- arquivo (glTF com EXT_meshopt_compression)
TIPO = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def _descompacta(d, n, st, filtro):
    bl = min((8192 // st) & ~15, 256)
    base = np.frombuffer(d[-st:], np.uint8).astype(int).copy()
    o, out = 1, np.zeros((n, st), np.uint8)
    for i0 in range(0, n, bl):
        m = min(bl, n - i0)
        gr = (m + 15) // 16
        for k in range(st):
            cab = d[o:o + (gr + 3) // 4]
            o += (gr + 3) // 4
            v = np.zeros(gr * 16, int)
            for g in range(gr):
                modo = (cab[g // 4] >> ((g % 4) * 2)) & 3
                if modo == 3:
                    v[g * 16:g * 16 + 16] = list(d[o:o + 16])
                    o += 16
                elif modo:
                    bits = 2 * modo
                    cheio, q = (1 << bits) - 1, 2 * bits
                    c = d[o:o + q]
                    o += q
                    for e in range(16):
                        x = (c[e * bits // 8] >> (8 - bits - (e * bits) % 8)) & cheio
                        if x == cheio:
                            x = d[o]
                            o += 1
                        v[g * 16 + e] = x
            v = v[:m]
            r = (base[k] + np.cumsum(np.where(v & 1, -(v >> 1) - 1, v >> 1))) & 255
            out[i0:i0 + m, k] = r
            base[k] = r[-1]
    if filtro == 'QUATERNION':
        a = np.frombuffer(out.tobytes(), np.int16).reshape(-1, 4)
        w3 = a[:, 3].astype(int)
        x = a[:, :3] / (w3 | 3)[:, None] * math.sqrt(.5)
        r, L = np.zeros((n, 4)), np.arange(n)
        for t, c in ((1, x[:, 0]), (2, x[:, 1]), (3, x[:, 2]), (0, np.sqrt(np.maximum(0, 1 - (x ** 2).sum(1))))):
            r[L, ((w3 & 3) + t) % 4] = c
        return np.round(r * 32767).astype(np.int16).tobytes()
    if filtro == 'EXPONENTIAL':
        a = np.frombuffer(out.tobytes(), np.int32)
        return (((a << 8) >> 8) * np.exp2((a >> 24).astype(float))).astype(np.float32).tobytes()
    return out.tobytes()


class Clipe:
    """Posição e giro (em relação ao descanso) de cada osso, nos eixos do Blender: frente = -Y, esquerda = +X."""
    _feitos = {}

    def __new__(cls, nome):
        if nome not in cls._feitos:
            cls._feitos[nome] = super().__new__(cls)
            cls._feitos[nome]._le(nome)
        return cls._feitos[nome]

    def _le(s, nome):
        b = open(os.path.join(PASTA, nome + '.glb'), 'rb').read()
        n = struct.unpack('<I', b[12:16])[0]
        j, bn = json.loads(b[20:20 + n]), b[20 + n + 8:]
        vistas = []
        for bv in j['bufferViews']:
            x = bv.get('extensions', {}).get('EXT_meshopt_compression')
            if x:
                o = x.get('byteOffset', 0)
                vistas.append((_descompacta(bn[o:o + x['byteLength']], x['count'], x['byteStride'], x.get('filter')) if x['mode'] == 'ATTRIBUTES' else b'', x['byteStride']))
            else:
                o = bv.get('byteOffset', 0)
                vistas.append((bn[o:o + bv['byteLength']], bv.get('byteStride', 0)))

        def dados(i):
            a = j['accessors'][i]
            buf, st = vistas[a['bufferView']]
            t, k = TIPO[a['componentType']], NC[a['type']]
            tam = k * np.dtype(t).itemsize
            st, o = max(st, tam), a.get('byteOffset', 0)
            v = np.stack([np.frombuffer(buf[o + q * st:o + q * st + tam], t) for q in range(a['count'])]).astype(float)
            return np.maximum(v / np.iinfo(t).max, -1) if a.get('normalized') else v
        s.nos = [x.get('name', '') for x in j['nodes']]
        s.pai = {}
        for i, x in enumerate(j['nodes']):
            for c in x.get('children', []):
                s.pai[c] = i
        s.T = [V(x.get('translation', (0, 0, 0))) for x in j['nodes']]
        s.R = [Quaternion((r[3], r[0], r[1], r[2])) for r in (x.get('rotation', (0, 0, 0, 1)) for x in j['nodes'])]
        s.canais, s.dur = {}, 0.
        for an in j.get('animations', [])[:1]:
            for c in an['channels']:
                sm = an['samplers'][c['sampler']]
                if c['target']['path'] in ('rotation', 'translation'):
                    t = dados(sm['input'])[:, 0]
                    s.canais[(c['target']['node'], c['target']['path'])] = (t, dados(sm['output']))
                    s.dur = max(s.dur, float(t[-1]))
        s.memo = {}

    def em(s, t, cru=False):
        """{osso: (posição, giro)} no instante t; cru = sem descontar o descanso."""
        t = round(t, 4)
        if (t, cru) in s.memo:
            return s.memo[(t, cru)]
        g, p = {}, {}

        def valor(i, qual):
            ts, vs = s.canais[(i, qual)]
            k = int(max(0, min(len(ts) - 1, np.searchsorted(ts, t, 'right') - 1)))
            q = min(k + 1, len(ts) - 1)
            f = max(0., min(1., (t - ts[k]) / (ts[q] - ts[k]))) if q > k else 0.
            a, b = vs[k], vs[q]
            if qual == 'translation':
                return V(a * (1 - f) + b * f)
            return Quaternion((a[3], a[0], a[1], a[2])).slerp(Quaternion((b[3], b[0], b[1], b[2])), f)

        def vai(i):
            if i in g:
                return
            r = valor(i, 'rotation') if (i, 'rotation') in s.canais else s.R[i]
            d = valor(i, 'translation') if (i, 'translation') in s.canais else s.T[i]
            if i in s.pai:
                vai(s.pai[i])
                p[i], g[i] = p[s.pai[i]] + g[s.pai[i]] @ d, g[s.pai[i]] @ r
            else:
                p[i], g[i] = d.copy(), r.copy()
        res = {}
        for i, nome in enumerate(s.nos):
            vai(i)
            q, v = g[i].normalized(), p[i]
            if not cru:
                q = q @ DESC[nome][1].inverted() if nome in DESC else q
            res[nome] = (V((v.x, -v.z, v.y)), q if cru else Quaternion((q.w, q.x, -q.z, q.y)))
        s.memo[(t, cru)] = res
        return res


class Espelho:
    """O mesmo clipe visto no espelho: o que era da esquerda passa para a direita."""
    def __init__(s, nome):
        s.c = Clipe(nome)
        s.dur = s.c.dur

    def em(s, t, cru=False):
        r = {}
        for o, (p, q) in s.c.em(t).items():
            n = o[:-2] + {'_l': '_r', '_r': '_l'}[o[-2:]] if o[-2:] in ('_l', '_r') else o
            r[n] = (V((-p.x, p.y, p.z)), Quaternion((q.w, q.x, -q.y, -q.z)))
        return r


class Chaves:
    """Vai de um instante de clipe a outro: (fase, clipe, segundo do clipe)... Serve para emendar clipes e para mudar o ritmo de um só."""
    dur = 1.

    def __init__(s, *ks):
        s.ks = [(f, c if hasattr(c, 'em') else Clipe(c), t) for f, c, t in ks]

    @staticmethod
    def _parado(c, t):
        """O instante do clipe sem o que ele anda pelo chão: quem leva o corpo é o jogo."""
        e = c.em(min(c.dur, t))
        r = e['root'][0] if 'root' in e else V()
        return {o: (p - V((r.x, r.y, 0)), q) for o, (p, q) in e.items()} if abs(r.x) + abs(r.y) > .01 else e

    def em(s, f, cru=False):
        for (a, c1, t1), (b, c2, t2) in zip(s.ks, s.ks[1:]):
            if f <= b or b >= s.ks[-1][0]:
                k = max(0., min(1., (f - a) / max(1e-6, b - a)))
                if c1 is c2:
                    return s._parado(c1, t1 + (t2 - t1) * k)
                k = G.suave(k)
                e1, e2 = s._parado(c1, t1), s._parado(c2, t2)
                return {o: (e1[o][0].lerp(e2[o][0], k), e1[o][1].slerp(e2[o][1], k)) for o in e1 if o in e2}


DESC = {}                                                    # descanso da origem: pose em T, palmas para baixo
DESC.update(Clipe('rest-pose').em(0, True))
P0 = {o: v[0] for o, v in DESC.items()}
ESC = ((A['LeftUpperLeg'] - A['LeftLowerLeg']).length + (A['LeftLowerLeg'] - A['LeftFoot']).length) / ((P0['thigh_l'] - P0['calf_l']).length + (P0['calf_l'] - P0['foot_l']).length)
ESC_BRACO = ((A['LeftUpperArm'] - A['LeftLowerArm']).length + (A['LeftLowerArm'] - A['LeftHand']).length) / ((P0['upperarm_l'] - P0['lowerarm_l']).length + (P0['lowerarm_l'] - P0['hand_l']).length)


def _dobras():
    """Eixo em que o cotovelo da origem dobra, medido numa corrida, no referencial do braço em descanso."""
    r, c = {}, Clipe('sprint')
    for _, l, _ in LADOS:
        soma = V()
        for k in range(20):
            e = c.em(c.dur * k / 20)
            d1, d2 = e['lowerarm_' + l][0] - e['upperarm_' + l][0], e['hand_' + l][0] - e['lowerarm_' + l][0]
            soma += e['upperarm_' + l][1].inverted() @ d1.cross(d2)
        r[l] = soma.normalized()
    return r


DOBRA = _dobras()


def _ajustes():
    """Giro que põe cada osso do braço do Lio, em descanso, como o da origem em descanso."""
    c = {}
    for lado, l, sg in LADOS:
        r1, r2 = A[lado + 'LowerArm'] - A[lado + 'UpperArm'], A[lado + 'Hand'] - A[lado + 'LowerArm']
        h = r1.cross(r2)
        c[lado + 'UpperArm'] = G.gira(r1, h, P0['lowerarm_' + l] - P0['upperarm_' + l], DOBRA[l])
        c[lado + 'LowerArm'] = G.gira(r2, h, P0['hand_' + l] - P0['lowerarm_' + l], DOBRA[l])
        c[lado + 'Hand'] = G.gira(A[lado + 'MiddleProximal'] - A[lado + 'Hand'], A[lado + 'IndexProximal'] - A[lado + 'LittleProximal'],
                                  P0['middle_01_' + l] - P0['hand_' + l], P0['index_01_' + l] - P0['pinky_01_' + l])
    return c


AJ = _ajustes()


# ---------------------------------------------------------------- do clipe para a pose do Lio
def _torce(p, lado):
    """O antebraço leva parte do giro da mão, para o punho não estrangular."""
    e = (A[lado + 'Hand'] - A[lado + 'LowerArm']).normalized()
    q = p.g[lado + 'LowerArm'].inverted() @ p.g[lado + 'Hand']
    ang = (2 * math.atan2(V((q.x, q.y, q.z)).dot(e), q.w) + math.pi) % (2 * math.pi) - math.pi
    p.poe(lado + 'LowerArmTwist', Quaternion(e, ang * .6))


PORTE = {'Spine': 0., 'Chest': -3.2, 'UpperChest': -7., 'Neck': -6., 'Head': -3.}
COLUNA = (('Hips', 'pelvis'), ('Spine', 'spine_01'), ('Chest', 'spine_02'), ('UpperChest', 'spine_03'), ('Neck', 'neck_01'), ('Head', 'head'))
# Quanto cada osso inclina para a frente (graus, em média no clipe). O corpo de base já nasce com 8 graus de costas curvas e 18 de
# pescoço à frente, e os clipes somam mais: por isso o peito e o pescoço vão para trás até a orelha ficar em cima do ombro.
ALTIVO = {
    'parado': {'Hips': 4., 'Spine': 5., 'Chest': 1., 'UpperChest': -6.5, 'Neck': -12., 'Head': -2.},
    'andar': {'Hips': 5., 'Spine': 5., 'Chest': 1.5, 'UpperChest': -2.5, 'Neck': -10.5, 'Head': -1.},
    'correr': {'Hips': 10., 'Spine': 10., 'Chest': 8., 'UpperChest': 4., 'Neck': -4., 'Head': -1.},
    'disparar': {'Hips': 15., 'Spine': 16., 'Chest': 13., 'UpperChest': 9., 'Neck': 0., 'Head': 0.},
}


def alinha(c, jeito, vezes=24):
    """Correção em graus para a média do clipe ter a coluna de ALTIVO; o balanço de cada passo continua."""
    es = [c.em(c.dur * k / vezes) for k in range(vezes)]
    pende = lambda q: (lambda v: math.degrees(math.atan2(-v.y, v.z)))(q @ V((0, 0, 1)))
    return {o: ALTIVO[jeito][o] - sum(pende(e[n][1]) for e in es) / vezes for o, n in COLUNA}


def _bracos(p, e, dedos, porte=1., estica=0.):
    tras = 11 if isinstance(porte, dict) else 7 * porte          # ombros abertos, omoplatas juntas
    desce = 3.5 if isinstance(porte, dict) else 2.5 * porte
    peito = p.g['UpperChest'] @ e['spine_03'][1].inverted()
    if estica:                                                   # braço mais solto: o cotovelo abre
        e = dict(e)
        for _, l, _ in LADOS:
            d1 = (e['lowerarm_' + l][0] - e['upperarm_' + l][0]).normalized()
            d2 = (e['hand_' + l][0] - e['lowerarm_' + l][0]).normalized()
            q = Quaternion().slerp(d2.rotation_difference(d1), estica)
            for n in ('lowerarm_', 'hand_'):
                e[n + l] = (e[n + l][0], q @ e[n + l][1])
    for lado, l, sg in LADOS:
        p.fixa(lado + 'Shoulder', peito @ G.rot(G.ZZ, tras * sg) @ G.rot(G.Y, desce * sg) @ e['clavicle_' + l][1])
        for o, n in (('UpperArm', 'upperarm_'), ('LowerArm', 'lowerarm_'), ('Hand', 'hand_')):
            g = peito @ e[n + l][1] @ AJ[lado + o]
            if o == 'Hand' and estica:                           # punho solto acompanha o antebraço
                g = g.slerp(p.g[lado + 'LowerArm'], min(1., estica * 1.2))
            p.fixa(lado + o, g)
        _torce(p, lado)
        p.mao(lado, dedos, 12)


def _duas_maos(p, e):
    """As duas mãos no cajado, onde as da origem seguram a arma; a ponta de cima vai para o lado da mão esquerda."""
    peito = p.g['UpperChest'] @ e['spine_03'][1].inverted()
    palma = {l: e['hand_' + l][0].lerp(e['middle_01_' + l][0], .9) for l in 'lr'}
    p.fk('RightUpperArm')
    m = p.p['RightUpperArm'] + peito @ (palma['r'] - e['upperarm_r'][0]) * ESC_BRACO
    d = peito @ (palma['l'] - palma['r'])
    u = d.normalized()
    f = peito @ (e['middle_01_r'][0] - e['hand_r'][0])
    cot = peito @ (e['lowerarm_r'][0] - e['upperarm_r'][0].lerp(e['hand_r'][0], .5))
    p.cajado(m, u, f, cot)
    p.mao('Right', G.PUNHO, 34)
    esp = lambda v: V((-v.x, v.y, v.z))
    f = peito @ (e['middle_01_l'][0] - e['hand_l'][0])
    f = (f - u * f.dot(u)).normalized()
    g = G.gira(esp(G.U0), esp(G.F0), u, f)
    cot = peito @ (e['lowerarm_l'][0] - e['upperarm_l'][0].lerp(e['hand_l'][0], .5))
    p.braco('Left', m + d * ESC_BRACO - g @ esp(G.PEGA), cot)
    p.fixa('LeftHand', g)
    _torce(p, 'Left')
    p.mao('Left', G.PUNHO, 34)


def corpo(e, passo=(1., 1.), baixa=0., desvio=None, abre=.012, bracos=None, dedos=G.SOLTA, ergue=0., porte=1., estica=0.):
    """Pose do Lio a partir de um instante do clipe. passo = quanto a passada cresce (frente, lado); ergue = quanto o tronco se endireita (0 a 1);
    porte = peito aberto, ombros para trás e cabeça erguida (homem forte, nunca curvado); pode ser a correção de alinha()."""
    p = G.Pose()
    p.quadril = (e['pelvis'][0] - P0['pelvis']) * ESC + V((0, 0, -baixa))
    reto = porte if isinstance(porte, dict) else None
    p.r['Hips'] = (G.rot(G.X, reto['Hips']) @ e['pelvis'][1]) if reto else e['pelvis'][1].copy()
    p.fk('Hips')
    for o, n in COLUNA[1:]:
        p.fixa(o, G.rot(G.X, reto[o] if reto else PORTE[o] * porte) @ e[n][1].slerp(Quaternion(), 0. if reto else min(1., ergue * (1.35 if o in ('Neck', 'Head') else 1.))))
    for lado, l, sg in LADOS:
        t, joe, cox = e['foot_' + l][0], e['calf_' + l][0], e['thigh_' + l][0]
        alvo = V((t.x * ESC * passo[1] + abre * sg, A[lado + 'Foot'].y + (t.y - P0['foot_' + l].y) * ESC * passo[0], A[lado + 'Foot'].z + (t.z - P0['foot_' + l].z) * ESC))
        if desvio:
            alvo += desvio[l]
        eixo = (t - cox).normalized()
        fora = (joe - cox) - eixo * (joe - cox).dot(eixo)
        p.membro(lado + 'UpperLeg', lado + 'LowerLeg', lado + 'Foot', alvo, fora * 12 + e['foot_' + l][1] @ V((.10 * sg, -1, 0)) * .25, G.Y)
        p.fixa(lado + 'Foot', e['foot_' + l][1])
        p.fixa(lado + 'Toes', e['ball_' + l][1])
    _bracos(p, bracos or e, dedos, porte, estica)
    return p


# ---------------------------------------------------------------- ciclos: a passada certa, sem o pé escorregar
def _batida(c):
    """Fração do ciclo em que o pé esquerdo encosta no chão."""
    n = 120
    z = np.array([min(c.em(c.dur * k / n)['ball_l'][0].z, c.em(c.dur * k / n)['foot_l'][0].z - P0['foot_l'].z + P0['ball_l'].z) for k in range(n)])
    no = z < z.min() + .028
    corre, melhor = 0, (0, 0)
    for k in range(2 * n):                                   # começo do maior trecho no chão
        corre = corre + 1 if no[k % n] else 0
        if corre > melhor[0] and corre < n:
            melhor = (corre, k - corre + 1)
    return (melhor[1] % n) / n


def ciclo(nome, passada, direcao=(0, -1, 0), baixa=0., arma=None, bracos=None, dedos=G.SOLTA, abre=.012, ergue=0., porte=1., jeito=None, estica=0.):
    """Ciclo de 1 s que cobre `passada` metros; f = 0 é a batida do pé esquerdo."""
    c = Clipe(nome)
    if jeito:
        porte = alinha(c, jeito)
    f0 = _batida(c)
    b = Clipe(bracos) if bracos else None
    b0 = _batida(b) if b else 0
    d = V(direcao)
    n = 60
    em = lambda f: c.em(c.dur * ((f + f0) % 1.))
    # passo: quanto cada pé anda enquanto está no chão, em relação ao que devia andar
    chao, pos = {}, {}
    for _, l, _ in LADOS:
        z = np.array([em(k / n)['ball_' + l][0].z for k in range(n)])
        pos[l] = np.array([em(k / n)['ball_' + l][0].dot(d) * ESC for k in range(n)])
        vel = np.array([pos[l][(k + 1) % n] - pos[l][k - 1] for k in range(n)]) * n / 2
        chao[l] = (z < z.min() + .025) & (vel < 0)
    v0 = np.mean([np.median([(pos[l][(k + 1) % n] - pos[l][k - 1]) * n / 2 for k in range(n) if chao[l][k]]) for l in 'lr'])
    fator = max(.6, min(1.35, passada / -v0))
    eixo = 0 if abs(d.y) > .5 else 1
    passo = (fator, 1.) if eixo == 0 else (1., fator)
    corr = {}
    for _, l, _ in LADOS:
        ks = {k for k in range(n) if chao[l][k] or chao[l][k - 1] and chao[l][(k + 1) % n]}
        trecho = []
        for ini in range(n):                                 # o maior trecho seguido no chão
            t = []
            while len(t) < n and (ini + len(t)) % n in ks:
                t.append(ini + len(t))
            if len(t) > len(trecho):
                trecho = t
        x = np.array([pos[l][k % n] * fator for k in trecho])
        ideal = -passada * np.array([(k - trecho[0]) / n for k in trecho])
        er = ideal - x
        er -= er.mean()
        v = np.zeros(n)
        for k, q in zip(trecho, er):
            v[k % n] = q
        solto = n - len(trecho)
        for i in range(solto):
            v[(trecho[-1] + 1 + i) % n] = er[-1] + (er[0] - er[-1]) * G.suave((i + 1) / (solto + 1))
        corr[l] = v
    print('ciclo %-15s batida %.2f  passada natural %.2f m -> %.2f (x%.2f)  ajuste maximo %.0f cm' % (nome, f0, -v0, passada, fator, 100 * max(abs(v).max() for v in corr.values())))

    def pose(f):
        k = (f % 1.) * n
        i, r = int(k) % n, k - int(k)
        dv = {l: d * float(corr[l][i] * (1 - r) + corr[l][(i + 1) % n] * r) for l in 'lr'}
        p = corpo(em(f), passo, baixa, dv, abre, b.em(b.dur * ((f + b0) % 1.)) if b else None, dedos, ergue, porte, estica)
        if arma == 'duas':
            _duas_maos(p, em(f))
        elif arma:
            arma(p, f)
            if not hasattr(arma, 'solta'):
                p.mao('Right', G.PUNHO, 34)
        p.g.clear()
        p.p.clear()
        return p.fecha()
    return pose


PEGA_BAIXA = V((-.105, -.055, -.535))                         # a mão do cajado, contada a partir do ombro direito
COPA_BAIXA = V((-.10, -.95, -.27))                           # cajado levado baixo, a copa à frente: arma na mão, nunca bengala


def parado(solto=False, cansado=0.):
    """Em pé, atento: peso numa perna, peito aberto, o cajado baixo ao lado do corpo. cansado = puxa o ar fundo, sem se curvar."""
    c = Clipe('idle-a')
    reto = alinha(c, 'parado')

    def pose(f):
        r = G.onda(f * (3 if cansado else 1))
        p = corpo(c.em(c.dur * f), passo=(.50, 1.), abre=.030, baixa=-.020 + .034 * cansado + .004 * r, porte=reto, estica=.72)
        if cansado:
            for o, k, v in (('Spine', 3, .5), ('Chest', 3, 2.6), ('UpperChest', 2, 3.4), ('Head', 0, -3)):
                p.r[o] = G.rot(G.X, (k + v * r) * cansado) @ p.r[o]
            for lado, _, sg in LADOS:
                p.r[lado + 'Shoulder'] = G.rot(G.Y, (-3 - 3 * r) * sg * cansado) @ p.r[lado + 'Shoulder']
            p.g.clear()
            p.p.clear()
            p.fecha()
        if not solto:
            p.fk('RightUpperArm')
            l = G.onda(f, .2)
            p.cajado(p.p['RightUpperArm'] + PEGA_BAIXA + V((0, .004 * l, .004 * r)), COPA_BAIXA + V((.012 * l, 0, .010 * r)), V((.05, -.35, -1)), V((-.45, 1, -.1)))
            p.mao('Right', G.PUNHO, 34)
        p.g.clear()
        p.p.clear()
        return p.fecha()
    return pose


def guarda_maos(f):
    """Postura de luta de mãos vazias: guarda alta, joelhos vivos, pronto para sair."""
    r, l = G.onda(f * 2), G.onda(f, .1)
    p = corpo(Clipe('punch-jab').em(0.), baixa=.060 + .012 * r, abre=.02, dedos=(52, 64, 38), porte=.2)
    p.quadril += V((.010 * l, .008 * G.onda(f, .35), 0))
    p.r['Chest'] = G.rot(G.X, 1.4 * r) @ G.rot(G.ZZ, 2.0 * l) @ p.r['Chest']
    p.g.clear()
    p.p.clear()
    return p.fecha()


def agachado(clipe='crouch-idle'):
    """Baixo e quieto, como quem espreita um bicho: o cajado rente ao chão."""
    c = Clipe(clipe)

    def pose(f):
        p = corpo(c.em(c.dur * f), ergue=.18, porte=.4, dedos=(26, 34, 20))
        p.fk('RightUpperArm')
        _rente(p, f)
        p.mao('Right', G.PUNHO, 34)
        p.g.clear()
        p.p.clear()
        return p.fecha()
    return pose


# ---------------------------------------------------------------- gestos: o corpo anda o que o clipe anda
DESLOCA = {}                                                 # nome -> [[frente, esquerda] em metros a cada 1/30 s]


def _ao_lado(p, f):
    """Cajado baixo ao lado do corpo, a ponta de cima para a frente: não encosta no chão quando ele se abaixa."""
    p.cajado(p.p['RightUpperArm'] + V((-.14, -.20, -.36)), V((-.12, -.92, .40)), V((.05, -.35, -1)), V((-.45, 1, -.1)))


def _rente(p, f):
    """Agachado: cajado na horizontal, a um palmo do chão."""
    p.fk("RightUpperArm")
    o = p.p["RightUpperArm"]
    p.cajado(V((o.x - .12, o.y - .20, max(.34, o.z - .46))), V((.10, -1, .10)), V((.05, -.35, -1)), V((-.45, 1, -.1)))


def _caindo(p, f):
    """Derrubado: o cajado cai com ele, deitado, sem furar o chão."""
    o = p.p['RightUpperArm']
    k = G.suave((o.z - .35) / .6)
    p.cajado(V((o.x - .20, o.y - .26, max(.10, o.z - .42))), V((-.15, -.96, 0)).lerp(V((-.12, -.92, .30)), k), V((.05, -.35, -1)), V((-.45, 1, .3)))


def _atravessado(p, f):
    """No rolamento o cajado vai atravessado diante do peito; quando ele se levanta, volta para o lado."""
    k, q = G.suave(max(0., min(1., (f - .62) / .30))), p.g['UpperChest']
    pega = (p.p['RightUpperArm'] + q @ V((.05, -.36, -.14))).lerp(p.p['RightUpperArm'] + V((-.14, -.20, -.36)), k)
    u = (q @ V((1, -.10, .20))).lerp(V((-.12, -.92, .40)), k)
    p.cajado(pega, u, (q @ V((0, -1, -.15))).lerp(V((.05, -.35, -1)), k), (q @ V((-.6, .2, -.8))).lerp(V((-.45, 1, -.1)), k))


def gesto(nome, clipe, ini, fim, seg, rm=None, distancia=None, dedos=G.PUNHO, arma=_ao_lado, ergue=0., rente=False):
    c = Clipe(clipe)
    tempo = lambda f: ini + (fim - ini) * f
    if rm:
        r = Clipe(rm)
        n = int(round(seg * G.QPS))
        o = r.em(ini)['root'][0]
        pts = [r.em(tempo(k / n))['root'][0] - o for k in range(n + 1)]
        k = distancia / pts[-1].length if distancia else ESC
        DESLOCA[nome] = [[round(-q.y * k, 4), round(q.x * k, 4)] for q in pts]

    def no_ar(t):
        """Altura do ponto mais baixo do corpo: rente = o mergulho passa perto do chão, não por cima."""
        e = c.em(max(0., min(c.dur, t)))
        return max(-1. if rente == 'levanta' else 0., min(e[o][0].z for o in ('hand_l', 'hand_r', 'head', 'ball_l', 'ball_r', 'foot_l', 'foot_r', 'pelvis', 'spine_03')) - .09) * ESC

    def pose(f):
        baixa = sum(no_ar(tempo(f) + d) for d in (-.06, -.03, 0, .03, .06)) / 5 if rente else 0.
        p = corpo(c.em(min(c.dur, tempo(f))), baixa=baixa, desvio={l: V((0, 0, -baixa)) for l in 'lr'}, dedos=(30, 40, 26), ergue=ergue)
        p.fk('RightUpperArm')
        arma(p, f)
        p.mao('Right', dedos, 34)
        p.g.clear()
        p.p.clear()
        return p.fecha()
    return pose


def golpe(*ks, dedos=G.PUNHO, abertas=None, ergue=0., porte=.2, rente=False):
    """Golpe de mãos vazias feito de instantes de clipes. abertas = (de, até): trecho em que as palmas se abrem."""
    c = Chaves(*ks)

    def pose(f):
        e = c.em(f)
        d = dedos
        if abertas:
            k = G.suave((f - abertas[0]) / .08) * (1 - G.suave((f - abertas[1]) / .14))
            d = tuple(a + (b - a) * k for a, b in zip(dedos, (-18, -12, -8)))
        baixa = max(0., min(e['ball_l'][0].z, e['ball_r'][0].z) - P0['ball_l'].z) * ESC if rente else 0.
        p = corpo(e, dedos=d, ergue=ergue, porte=porte, baixa=baixa, desvio={l: V((0, 0, -baixa)) for l in 'lr'})
        p.g.clear()
        p.p.clear()
        return p.fecha()
    return pose


_NAS_COSTAS_U = V((-.477, -.10, .873))                       # as mesmas de lio_historia.GUARDAR
_NAS_COSTAS_M = V((.02, .235, .02)) + _NAS_COSTAS_U * .40


def embainha(f):
    """A troca para as mãos: o cajado vai às costas e a perna esquerda já entra chutando."""
    e = Chaves((0, 'punch-jab', 0.), (.18, 'kick-front', .14), (.44, 'kick-front', .46), (.58, 'kick-front', .54), (1, 'kick-front', 1.1)).em(f)
    p = corpo(e, dedos=G.PUNHO, porte=.2)
    livre_ = {o: q.copy() for o, q in p.r.items() if o.startswith('Right') and not any(k in o for k in ('Leg', 'Foot', 'Toes'))}
    k1, k2 = G.suave(f / .22), G.suave((f - .20) / .18)
    p.fk('UpperChest')
    b, q = p.p['UpperChest'], p.g['UpperChest']
    m = (b + q @ V((-.32, -.34, -.16))).lerp(b + q @ V((-.40, .02, .34)), k1).lerp(b + q @ _NAS_COSTAS_M, k2)
    u = V((.14, -.52, .84)).lerp(V((-.20, -.30, .95)), k1).lerp(_NAS_COSTAS_U, k2)
    p.cajado(m, q @ u, q @ V((-.1, .3, -.2)).lerp(V((.2, .2, -1)), k2), q @ V((-1, .1, -.1)).lerp(V((-.9, -.35, .3)), k2))
    p.mao('Right', G.PUNHO, 34)
    s_ = G.suave((f - .46) / .22)                            # solta a madeira e volta para a guarda
    for o, r in livre_.items():
        p.r[o] = p.r[o].slerp(r, s_) if o in p.r else r
    p.g.clear()
    p.p.clear()
    return p.fecha()


PASSADA = {'andar': 1.62, 'correr': 2.85, 'disparar': 4.50, 'agachado_andar': 1.30, 'andar_tras': 1.05, 'andar_esquerda': .74, 'andar_direita': .74}


def lista():
    c, S = {}, PASSADA
    F = V((0, -1, 0))
    cx = lambda **k: ciclo(**k)
    lado_a_lado = lambda: G.carrega((-.15, -.13, -.40), .02, (-.04, -.55, 1), .004)
    c['andar'] = (cx(nome='walk', passada=S['andar'], baixa=.004, jeito='andar', estica=.40, arma=G.carrega(tuple(PEGA_BAIXA), .10, tuple(COPA_BAIXA), .010)), 1., True, F * S['andar'])
    c['solto_andar'] = (cx(nome='walk', passada=S['andar'], baixa=.004, jeito='andar', estica=.40), 1., True, F * S['andar'])
    c['correr'] = (cx(nome='run-female', passada=S['correr'], abre=.030, jeito='correr', arma=G.carrega((-.16, -.02, -.46), .13, (-.10, -.93, .22)), dedos=(38, 48, 30)), 1., True, F * S['correr'])
    c['solto_correr'] = (cx(nome='run-female', passada=S['correr'], abre=.030, jeito='correr', dedos=(38, 48, 30)), 1., True, F * S['correr'])
    c['disparar'] = (cx(nome='sprint', passada=S['disparar'], jeito='disparar', arma=G.carrega((-.17, .00, -.44), .14, (-.10, -.95, .14)), dedos=(40, 50, 30)), 1., True, F * S['disparar'])
    c['solto_disparar'] = (cx(nome='sprint', passada=S['disparar'], jeito='disparar', dedos=(48, 58, 36)), 1., True, F * S['disparar'])
    c['andar_tras'] = (cx(nome='walk-backwards', jeito='andar', passada=S['andar_tras'], direcao=(0, 1, 0), arma=G.carrega(tuple(PEGA_BAIXA), .06, tuple(COPA_BAIXA), .010)), 1., True, -F * S['andar_tras'])
    # no acervo, esquerda e direita dos passos de lado são as de quem olha
    c['andar_esquerda'] = (cx(nome='strafe-right', jeito='andar', passada=S['andar_esquerda'], direcao=(1, 0, 0), arma=lado_a_lado()), 1., True, V((S['andar_esquerda'], 0, 0)))
    c['andar_direita'] = (cx(nome='strafe-left', jeito='andar', passada=S['andar_direita'], direcao=(-1, 0, 0), arma=lado_a_lado()), 1., True, V((-S['andar_direita'], 0, 0)))
    c['parado'] = (parado(), 4., True, V())
    c['solto_parado'] = (parado(True), 4., True, V())
    c['cansado'] = (parado(cansado=1.), 3.6, True, V())
    c['solto_cansado'] = (parado(True, 1.), 3.6, True, V())
    c['esquiva_esq'] = (gesto('esquiva_esq', 'dodge-left', 0, .74, .56, 'dodge-left-rm', 1.75, ergue=.38), .56, False, V())
    c['esquiva_dir'] = (gesto('esquiva_dir', 'dodge-right', 0, .74, .56, 'dodge-right-rm', 1.75, ergue=.38), .56, False, V())
    c['esquiva_tras'] = (gesto('esquiva_tras', 'dodge-back', 0, .84, .60, 'dodge-back-rm', 1.60), .60, False, V())
    c['esquiva'] = (gesto('esquiva', 'roll', .12, 1.46, .92, 'roll-rm', 2.70, arma=_atravessado, rente=True), .92, False, V())
    c['agachado_parado'] = (agachado(), 3.6, True, V())
    c['agachado_andar'] = (cx(nome='crouch-walk', passada=S['agachado_andar'], arma=_rente, ergue=.18, porte=.4, dedos=(26, 34, 20)), 1., True, F * S['agachado_andar'])
    # mãos: jabe, direto, gancho, chutes, ombrada, soco no chão
    J, Q = 'punch-jab', 'melee-hook'
    c['maos_guarda'] = (guarda_maos, 1.8, True, V())
    for n, seg, fn in (
            ('m_jabe', .42, golpe((0, J, .10), (.30, J, .27), (.55, J, .48), (1, J, .85))),
            ('m_direto', .50, golpe((0, 'punch-cross', .15), (.32, 'punch-cross', .44), (.58, 'punch-cross', .66), (1, 'punch-cross', 1.10))),
            ('m_gancho', .86, golpe((0, Q, 0.), (.24, Q, .17), (.40, Q, .29), (.56, Q, .46), (.62, 'melee-hook-rec', 0.), (1, 'melee-hook-rec', .58))),
            ('m_chute', .84, golpe((0, J, 0.), (.14, 'kick-breach', .36), (.44, 'kick-breach', .74), (.56, 'kick-breach', .88), (1, 'kick-breach', 1.45))),
            ('m_giro', .86, golpe((0, 'kick-spin', .10), (.46, 'kick-spin', .68), (.60, 'kick-spin', .80), (1, 'kick-spin', 1.45), rente=True)),
            ('m_lado', .62, golpe((0, 'kick-side', .12), (.42, 'kick-side', .48), (.58, 'kick-side', .60), (1, 'kick-side', 1.15))),
            ('m_meia', .62, golpe((0, 'kick-roundhouse', .15), (.42, 'kick-roundhouse', .48), (.58, 'kick-roundhouse', .58), (1, 'kick-roundhouse', 1.15))),
            ('m_chao', .98, golpe((0, J, 0.), (.10, 'attack-ground-pound', .12), (.30, 'attack-ground-pound', .34), (.44, 'attack-ground-pound', .62), (.64, 'attack-ground-pound', .74), (1, 'attack-ground-pound', 1.05))),
            ('m_corre', .62, golpe((0, 'shield-dash-rm', 0.), (.30, 'shield-dash-rm', .15), (.56, 'shield-dash-rm', .42), (1, 'shield-dash-rm', .95))),
            ('m_esquiva', .70, golpe((0, Espelho(Q), .08), (.24, Espelho(Q), .20), (.40, Espelho(Q), .30), (.56, Espelho(Q), .44), (1, Espelho('melee-hook-rec'), .50))),
            ('f_rajada', .66, golpe((0, J, 0.), (.24, 'power-up', .30), (.40, 'two-hand-blast', .05), (.70, 'two-hand-blast', .36), (1, J, 0.), abertas=(.30, .74))),
            ('f_explosao', 1.16, golpe((0, J, 0.), (.16, 'power-burst', .50), (.32, 'power-burst', 1.10), (.42, 'power-burst', 1.35), (.50, 'power-burst', 2.35), (.76, 'power-burst', 3.0), (1, J, 0.), abertas=(.44, .80)))):
        c[n] = (fn, seg, False, V())
    c['embainha'] = (embainha, .66, False, V())
    for r in ('hit-knockback',):
        c['derrubado'] = (gesto('derrubado', r, 0., Clipe(r).dur, 1.55, 'hit-knockback-rm', 2.3, arma=_caindo, rente='levanta'), 1.55, False, V())
    return c


def grava_deslocamento(arq):
    with open(arq, 'w', encoding='utf-8') as f:
        json.dump({'qps': G.QPS, 'gestos': DESLOCA}, f, separators=(',', ':'))
