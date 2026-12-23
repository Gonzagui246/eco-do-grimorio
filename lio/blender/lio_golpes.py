"""Golpes e conjurações do Lio com o corpo inteiro: pernas, quadril e costas vêm de gente de verdade (acervo da Carnegie Mellon, dados/movimentos/cmu.npz)
e das poses de lio_combate; aqui eles ganham ritmo de luta, as mãos no cajado, o cajado que corre na palma e o atraso natural de cada parte do corpo.
"""
import math
import os

import numpy as np
from mathutils import Matrix, Quaternion, Vector as V

import lio_animacao as G
import lio_captura as C

A = G.A
_Z = np.load(os.path.join(C.PASTA, 'cmu.npz'))
_N = [str(n) for n in _Z['nomes']]
_ID = {n: i for i, n in enumerate(_N)}
Q = lambda v: Quaternion((float(v[0]), float(v[1]), float(v[2]), float(v[3])))


class Captura:
    """Um trecho do acervo com a mesma cara de lio_captura.Clipe: {osso: (posição, giro em relação ao descanso)}, no tamanho e nos eixos do Mesh2Motion."""
    _feitas = {}

    def __new__(cls, nome):
        if nome not in cls._feitas:
            cls._feitas[nome] = super().__new__(cls)
            cls._feitas[nome]._le(nome)
        return cls._feitas[nome]

    def _le(s, nome):
        s.P, s.Q, T = _Z[nome + '|P'].astype(float), _Z[nome + '|Q'].astype(float), _Z[nome + '|T'].astype(float)
        s.qps = float(_Z['qps'])
        s.dur = (len(s.P) - 1) / s.qps
        j = lambda n: V(T[_ID[n]])
        perna = (j('thigh_l') - j('calf_l')).length + (j('calf_l') - j('foot_l')).length
        perna0 = (C.P0['thigh_l'] - C.P0['calf_l']).length + (C.P0['calf_l'] - C.P0['foot_l']).length
        s.k = perna0 / perna
        # onde cada junta da pose em T fica no corpo de referência (a diferença entre os dois corpos)
        meio = V((T[_ID['pelvis']][0], T[_ID['pelvis']][1], 0))
        s.des = {n: (C.P0[n] - (j(n) - meio) * s.k if n in C.P0 else V()) for n in _N}
        s.aj = {}
        for lado, l, sg in C.LADOS:
            soma = V()
            for e in range(0, len(s.P), 3):
                a, b, c = (V(s.P[e, _ID[n + l]]) for n in ('upperarm_', 'lowerarm_', 'hand_'))
                x = (b - a).cross(c - b)
                soma += Q(s.Q[e, _ID['upperarm_' + l]]).inverted() @ x
            dobra = soma.normalized()
            r1, r2 = A[lado + 'LowerArm'] - A[lado + 'UpperArm'], A[lado + 'Hand'] - A[lado + 'LowerArm']
            h = r1.cross(r2)
            s.aj['upperarm_' + l] = G.gira(r1, h, j('lowerarm_' + l) - j('upperarm_' + l), dobra) @ C.AJ[lado + 'UpperArm'].inverted()
            s.aj['lowerarm_' + l] = G.gira(r2, h, j('hand_' + l) - j('lowerarm_' + l), dobra) @ C.AJ[lado + 'LowerArm'].inverted()
            s.aj['hand_' + l] = G.gira(A[lado + 'MiddleProximal'] - A[lado + 'Hand'], A[lado + 'IndexProximal'] - A[lado + 'LittleProximal'],
                                       j('middle_01_' + l) - j('hand_' + l), V((0, -1, 0))) @ C.AJ[lado + 'Hand'].inverted()
        s.memo = {}

    def em(s, t, cru=False):
        t = max(0., min(s.dur, t))
        c = round(t, 4)
        if c in s.memo:
            return s.memo[c]
        x = t * s.qps
        k = min(len(s.P) - 2, int(x))
        f = x - k
        r = {}
        for n, i in _ID.items():
            p = V(s.P[k, i] * (1 - f) + s.P[k + 1, i] * f)
            q = Q(s.Q[k, i]).slerp(Q(s.Q[k + 1, i]), f)
            if n in s.aj:
                q = q @ s.aj[n]
            r[n] = (p * s.k + s.des[n], q)
        r['root'] = (V((r['pelvis'][0].x - C.P0['pelvis'].x, r['pelvis'][0].y - C.P0['pelvis'].y, 0)), Quaternion())
        s.memo[c] = r
        return r


# ---------------------------------------------------------------- ritmo
def linha(ks, f, por=None):
    """Curva que passa pelas chaves (instante, valor...) sem passar do ponto entre elas (cúbica monótona)."""
    t = [k[0] for k in ks]
    v = np.array([np.atleast_1d(np.array(k[1] if len(k) == 2 else k[1:], float)) for k in ks])
    if f <= t[0]:
        return v[0]
    if f >= t[-1]:
        return v[-1]
    i = max(i for i in range(len(t) - 1) if t[i] <= f)
    h = np.diff(t)[:, None]
    d = np.diff(v, axis=0) / h
    m = np.zeros_like(v)
    m[0], m[-1] = d[0], d[-1]
    for k in range(1, len(t) - 1):
        a, b = d[k - 1], d[k]
        w1, w2 = 2 * h[k] + h[k - 1], h[k] + 2 * h[k - 1]
        with np.errstate(divide='ignore', invalid='ignore'):
            m[k] = np.where(a * b > 0, (w1 + w2) / (w1 / a + w2 / b), 0.)
    x = (f - t[i]) / h[i, 0]
    return (1 + 2 * x) * (1 - x) ** 2 * v[i] + x * (1 - x) ** 2 * h[i] * m[i] + x * x * (3 - 2 * x) * v[i + 1] + x * x * (x - 1) * h[i] * m[i + 1]


class Ritmo:
    """Um trecho com outro andamento: chaves (fase do golpe, segundo do trecho). O que o corpo anda no chão sai em `anda`."""
    def __init__(s, clipe, *ks):
        s.c = clipe if hasattr(clipe, 'em') else Captura(clipe)
        s.ks = ks

    def seg(s, f):
        return float(linha(s.ks, f)[0])

    def anda(s, f):
        r = s.c.em(s.seg(f))['root'][0]
        return V((r.x, r.y, 0))

    def em(s, f):
        e = s.c.em(s.seg(f))
        r = e['root'][0]
        return {o: (p - V((r.x, r.y, 0)), q) for o, (p, q) in e.items()}


class Virado(C.Espelho):
    """O trecho visto no espelho."""
    def __init__(s, nome):
        s.c = Captura(nome)
        s.dur = s.c.dur


def dir_(azi, ele):
    """Direção em graus: azi 0 = para a frente, + = para a esquerda dele; ele = para cima."""
    a, e = math.radians(azi), math.radians(ele)
    return V((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))


esp = lambda v: V((-v.x, v.y, v.z))
CORRE = {}                                                   # golpe -> quanto o cajado corre na palma direita, por quadro
DEPOIS = {}                                                  # golpe -> caminho do corpo no chão


def esquerda(p, m, u, junta, cotovelo):
    """A mão esquerda fecha no cabo, a `junta` metros da direita (+ = para o lado da copa)."""
    p.fk('LeftUpperArm')
    alvo = m + u * junta
    fe = (alvo - p.p['LeftUpperArm']).normalized() + V((0, 0, -.25))
    fe = (fe - u * fe.dot(u)).normalized()
    g = G.gira(esp(G.U0), esp(G.F0), u, fe)
    p.braco('Left', alvo - g @ esp(G.PEGA), cotovelo)
    p.fixa('LeftHand', g)
    C._torce(p, 'Left')


def segura(p, e, u, corre=0., junta=.34, solta=0., cotovelo=None, desvio=None):
    """Cajado nas duas mãos: a direita onde a captura a põe; `u` = para onde a copa aponta; junta = da mão direita à esquerda (+ = a esquerda fica mais perto da copa);
    solta = 1 tira a mão esquerda. corre = quanto a pegada desce pelo cabo (m)."""
    peito = p.g['UpperChest'] @ e['spine_03'][1].inverted()
    palma = {l: e['hand_' + l][0].lerp(e['middle_01_' + l][0], .9) for l in 'lr'}
    p.fk('RightUpperArm')
    m = p.p['RightUpperArm'] + peito @ (palma['r'] - e['upperarm_r'][0]) * C.ESC_BRACO
    if desvio is not None:
        m += V(desvio)
    u = u.normalized()
    f = (m - p.p['RightUpperArm']).normalized() + V((0, 0, -.25))
    cot = peito @ (e['lowerarm_r'][0] - e['upperarm_r'][0].lerp(e['hand_r'][0], .5)) if cotovelo is None else V(cotovelo)
    livre = {o: p.r[o].copy() for o in ('LeftUpperArm', 'LeftLowerArm', 'LeftHand') if o in p.r}
    p.cajado(m, u, f, cot + V((0, 0, -.02)))
    p.mao('Right', G.PUNHO, 34)
    cot = peito @ (e['lowerarm_l'][0] - e['upperarm_l'][0].lerp(e['hand_l'][0], .5))
    esquerda(p, m, u, junta, cot + V((0, 0, -.02)))
    if solta > 0:
        for o, q in livre.items():
            p.r[o] = p.r[o].slerp(q, solta)
        p.g.clear()
        p.p.clear()
    p.mao('Left', tuple(a + (b - a) * solta for a, b in zip(G.PUNHO, (20, 28, 16))), 34 - 14 * solta)
    return m


def guarda(f):
    """Diante do inimigo: base larga, joelhos soltos, as duas mãos no cajado e a copa apontada para o rosto dele."""
    import lio_combate as K
    r, l = G.onda(f), G.onda(f, .22)
    m, u = V((-.13 + .006 * l, -.36 + .010 * l, 1.14 + .014 * r)), V((-.16 + .02 * l, -.90, .44 + .02 * r)).normalized()
    p = K.gesto((0, dict(q=(.012 * l, .02, -.115 + .012 * r), h=(-26, 5, 0), t=(6 + 1.6 * r, 1.0 * l, -4), c=(-4 - 1.2 * r, 27), e=(-.02, -.30, 0, 0), d=(-.05, .25, 0, 14), m=tuple(m), u=tuple(u), P=(-.8, .3, -.6))), (1, {}))(0.)
    p.g.clear()
    p.p.clear()
    p.fk('UpperChest')
    esquerda(p, m, u, -.34, V((.7, .5, -.7)))
    p.mao('Left', G.PUNHO, 34)
    p.g.clear()
    p.p.clear()
    p.corre = .08
    return p.fecha()


def golpe(r, copa, corre=((0, 0.), (1, 0.)), junta=((0, .34), (1, .34)), solta=((0, 0.), (1, 0.)), mais=(), desvio=((0, 0, 0, 0), (1, 0, 0, 0)), porte=.5, volta=None, passo=(1., 1.), ergue=None):
    """copa = chaves (fase, azimute, altura) da ponta do cajado; mais = chaves (fase, {osso: (frente, lado, giro)}) somadas ao corpo;
    volta = fase em que o corpo começa a voltar para a guarda."""
    def pose(f):
        e = r.em(f)
        x = float(linha(ergue, f)[0]) if ergue else 0.
        if x > 0:
            e['pelvis'] = (e['pelvis'][0], e['pelvis'][1].slerp(Quaternion(), x * .7))
        p = C.corpo(e, dedos=G.PUNHO, porte=porte, passo=passo, ergue=x)
        for o, ks in mais:
            a = linha(ks, f)
            p.poe(o, G.rot(G.ZZ, a[2]) @ G.rot(G.Y, a[1]) @ G.rot(G.X, a[0]))
        if mais:
            p.g.clear()
            p.p.clear()
            p.fk('UpperChest')
        a = linha(copa, f)
        d = linha(desvio, f)
        segura(p, e, dir_(a[0], a[1]), junta=float(linha(junta, f)[0]), solta=float(linha(solta, f)[0]), desvio=d)
        p.corre = float(linha(corre, f)[0])
        p.g.clear()
        p.p.clear()
        p.fecha()
        if volta is not None and f > volta:                  # os pés e o corpo assentam na guarda
            k = G.suave((f - volta) / (1 - volta))
            g = guarda(0.)
            p.quadril = p.quadril.lerp(g.quadril, k)
            for o in set(p.r) | set(g.r):
                p.r[o] = p.r.get(o, Quaternion()).slerp(g.r.get(o, Quaternion()), k)
            p.corre += (g.corre - p.corre) * k
            p.g.clear()
            p.p.clear()
            p.fecha()
        return p
    pose.anda, pose.volta = r.anda, volta
    return pose


def vira_mao(p, lado, dedos, polegar, k=1.):
    """Mão aberta: para onde apontam os dedos e para que lado fica o polegar; k = quanto (0 a 1)."""
    p.g.clear()
    p.p.clear()
    p.fk(lado + 'Hand')
    g = G.gira(A[lado + 'MiddleProximal'] - A[lado + 'Hand'], A[lado + 'IndexProximal'] - A[lado + 'LittleProximal'], V(dedos), V(polegar))
    p.fixa(lado + 'Hand', p.g[lado + 'Hand'].slerp(g, k))
    C._torce(p, lado)


def leva_mao(p, lado, onde, cotovelo, k=1.):
    """Leva o pulso a `onde` (fora, frente, cima), contado do ombro em metros; k = quanto sai de onde a captura o pôs."""
    sg = 1 if lado == 'Left' else -1
    p.g.clear()
    p.p.clear()
    p.fk(lado + 'Hand')
    o, m, c = p.p[lado + 'UpperArm'].copy(), p.p[lado + 'Hand'].copy(), p.p[lado + 'LowerArm'].copy()
    alvo = o + V((onde[0] * sg, -onde[1], onde[2]))
    joe = V((cotovelo[0] * sg, -cotovelo[1], cotovelo[2]))
    p.braco(lado, m.lerp(alvo, k), ((c - (o + m) / 2) * (1 - k)).normalized() * (1 - k) + joe.normalized() * k)
    C._torce(p, lado)


def punhos(r, abertas=None, porte=.3, mais=(), volta=None, bracos=None, dedos=G.PUNHO, ergue=None, passo=(1., 1.), baixa=0.):
    """Mãos vazias. abertas = (de, até): trecho com as palmas abertas; ergue = chaves (fase, quanto o tronco se endireita)."""
    def pose(f):
        e = r.em(f)
        d = dedos
        if abertas:
            k = G.suave((f - abertas[0]) / .08) * (1 - G.suave((f - abertas[1]) / .14))
            d = tuple(a + (b - a) * k for a, b in zip(dedos, (-18, -12, -8)))
        x = float(linha(ergue, f)[0]) if ergue else 0.
        if x > 0:
            e['pelvis'] = (e['pelvis'][0], e['pelvis'][1].slerp(Quaternion(), x * .7))
        p = C.corpo(e, dedos=d, porte=porte, ergue=x, passo=passo, baixa=baixa)
        for o, ks in mais:
            a = linha(ks, f)
            p.poe(o, G.rot(G.ZZ, a[2]) @ G.rot(G.Y, a[1]) @ G.rot(G.X, a[0]))
        if bracos:
            bracos(p, f)
        p.g.clear()
        p.p.clear()
        p.fecha()
        if volta is not None and f > volta:
            k = G.suave((f - volta) / (1 - volta))
            g = C.guarda_maos(0.)
            p.quadril = p.quadril.lerp(g.quadril, k)
            for o in set(p.r) | set(g.r):
                p.r[o] = p.r.get(o, Quaternion()).slerp(g.r.get(o, Quaternion()), k)
            p.g.clear()
            p.p.clear()
            p.fecha()
        return p
    pose.anda, pose.volta = r.anda, volta
    return pose


def _soco(lado, quando, entra=.15, sai=.17, onde=(-.09, .56, .0)):
    """No instante do golpe o braço estica até o fim, reto para a frente."""
    def fn(p, f):
        k = G.suave((f - quando + entra) / entra) * (1 - G.suave((f - quando - .06) / sai))
        if k > 0:
            leva_mao(p, lado, onde, (.45, 0, -.9), k)
    return fn


def _palmada(p, f):
    """A palma direita abre e para de frente para o inimigo no fim do braço; a esquerda recolhe na cintura."""
    k = G.suave((f - .26) / .12) * (1 - G.suave((f - .78) / .16))
    if k > 0:
        leva_mao(p, 'Right', (-.10, .55, -.02), (.3, 0, -1), k)
        vira_mao(p, 'Right', (.05, -.30, .95), (1, 0, 0), k)


def _abre(p, f):
    """Explosão: os braços descem do alto e se escancaram, palmas para fora."""
    k = G.suave((f - .38) / .10)
    if k <= 0:
        return
    a = linha(((.38, .16, .10, .50), (.47, .46, .22, .24), (.54, .55, .04, -.02), (.62, .52, -.12, -.10), (.80, .50, -.10, -.14)), f)
    for lado, sg in (('Left', 1), ('Right', -1)):
        leva_mao(p, lado, a, (.5, -.6, -.6), k)
        vira_mao(p, lado, (.62 * sg, -.10, .72), (-.2 * sg, -1, 0), k * .9)


def _sobe_mais(p, f):
    k = G.suave((f - .34) / .16) * (1 - G.suave((f - .66) / .2))
    if k > 0:
        leva_mao(p, 'Right', (-.10, .27, .44), (.25, .6, -.7), k * .9)


def _sobe_mais_e(p, f):
    k = G.suave((f - .32) / .16) * (1 - G.suave((f - .64) / .2))
    if k > 0:
        leva_mao(p, 'Left', (-.10, .27, .44), (.25, .6, -.7), k * .9)


def _lista():
    c = {}
    par = ((0, -.30), (1, -.30))                             # a mão esquerda sempre na ponta de baixo do cabo
    # sequência leve: desce da direita, volta da esquerda, desce por cima da cabeça
    c['golpe_1'] = (golpe(Ritmo('tacada', (0, .42), (.20, .55), (.43, .74), (.60, .94), (1, 1.40)),
                          copa=((0, -120, 62), (.18, -150, 50), (.33, -105, 32), (.43, 0, 0), (.52, 75, -20), (.66, 115, -24), (1, 125, -12)),
                          corre=((0, .10), (.33, .32), (.60, .38), (1, .12)), junta=par, volta=.72), .72)
    c['golpe_2'] = (golpe(Ritmo(Virado('tacada'), (0, .40), (.20, .55), (.42, .74), (.60, .94), (1, 1.40)),
                          copa=((0, 125, -12), (.18, 150, 10), (.32, 100, 12), (.42, 0, 8), (.52, -75, 16), (.66, -115, 26), (1, -125, 40)),
                          corre=((0, .12), (.33, .30), (.60, .34), (1, .08)), junta=par, volta=.74), .74)
    c['golpe_3'] = (golpe(Ritmo('arremesso', (0, .60), (.30, 1.00), (.50, 1.30), (.70, 1.52), (1, 2.05)),
                          copa=((0, -30, 60), (.16, -18, 120), (.32, -10, 168), (.41, -6, 118), (.50, -2, 0), (.56, 0, -26), (.74, 0, -30), (1, -10, 10)),
                          corre=((0, .08), (.40, .34), (.75, .34), (1, .08)), junta=par, volta=.76), .98)
    c['golpe_forte'] = (golpe(Ritmo('tacada', (0, .22), (.32, .50), (.58, .74), (.74, .94), (1, 1.45)),
                              copa=((0, -140, 40), (.32, -168, 26), (.48, -120, 10), (.58, 0, 0), (.67, 95, 4), (.80, 150, 14), (1, 160, 26)),
                              corre=((0, .10), (.32, .32), (.58, .50), (.80, .46), (1, .10)), junta=par, volta=.82), 1.15)
    c['estocada'] = (golpe(Ritmo('estoca', (0, .16), (.22, .34), (.40, .54), (.64, .66), (1, 1.10)),
                           copa=((0, -30, 14), (.22, -8, 5), (.40, 0, 1), (.64, 0, 0), (1, -8, 30)),
                           corre=((0, .05), (.22, -.10), (.40, .36), (.66, .36), (1, .08)), junta=par, solta=((0, 0), (.24, .1), (.40, 1), (.70, 1), (1, 0)), volta=.68), .78)
    c['agulhas'] = (golpe(Ritmo('estoca', (0, .28), (.13, .54), (.20, .62), (.32, 2.24), (.42, 2.46), (.49, 2.56), (.60, 4.16), (.70, 4.40), (.84, 4.56), (1, 4.90)),
                          copa=((0, -20, 12), (.13, 0, 6), (.27, -10, 0), (.42, 0, -8), (.56, -14, 6), (.70, 0, 2), (.84, 0, 0), (1, -8, 26)),
                          corre=((0, -.05), (.13, .30), (.27, -.12), (.42, .30), (.56, -.16), (.70, .40), (.84, .38), (1, .08)), junta=par, solta=((0, .6), (.13, 1), (.8, 1), (1, 0)), volta=.86), 1.15)
    c['investida'] = (golpe(Ritmo('tacada', (0, .34), (.20, .52), (.42, .74), (.60, .94), (1, 1.40)),
                            copa=((0, -160, -34), (.20, -150, -36), (.33, -80, -22), (.42, 0, 4), (.52, 60, 38), (.66, 80, 58), (1, 60, 60)),
                            corre=((0, .10), (.33, .36), (.60, .36), (1, .08)), junta=par, volta=.72), .82)
    c['contra'] = (golpe(Ritmo(Virado('tacada'), (0, .46), (.18, .56), (.42, .74), (.60, .96), (1, 1.40)),
                         copa=((0, 150, -8), (.20, 172, 4), (.33, 110, 4), (.42, 0, 2), (.50, -80, 6), (.64, -150, 14), (1, -160, 34)),
                         corre=((0, .12), (.33, .44), (.60, .46), (1, .08)), junta=par, volta=.72), .86)
    c['ascende'] = (golpe(Ritmo('sobe_gancho', (0, .22), (.26, .42), (.46, .62), (.62, .76), (1, .98)),
                          copa=((0, -150, -30), (.26, -160, -48), (.38, -60, -46), (.46, 0, 0), (.54, 10, 62), (.66, 0, 96), (1, -14, 60)),
                          corre=((0, .08), (.38, .32), (.66, .32), (1, .08)), junta=par, solta=((0, 0), (.50, 0), (.60, 1), (.8, 1), (1, 0)), volta=.74), .92)
    # feitiços do cajado
    c['f_cajado'] = (golpe(Ritmo(Virado('tacada'), (0, .40), (.18, .54), (.42, .74), (.58, .92), (1, 1.40)),   # meia-lua: ceifa baixo, da esquerda para a direita
                           copa=((0, 120, -10), (.20, 160, -26), (.33, 100, -30), (.42, 5, -14), (.52, -80, 6), (.66, -130, 30), (1, -120, 50)),
                           corre=((0, .10), (.33, .40), (.60, .42), (1, .08)), junta=par, volta=.72), .74)
    c['conj_chama'] = (golpe(Ritmo('arremesso', (0, .42), (.34, .98), (.56, 1.30), (.74, 1.52), (1, 2.05)),    # ruptura: do alto da cabeça até o chão
                             copa=((0, -40, 40), (.18, -20, 110), (.36, -8, 172), (.47, -4, 112), (.56, 0, -8), (.61, 0, -30), (.80, 0, -33), (1, -10, 10)),
                             corre=((0, .08), (.44, .40), (.80, .40), (1, .08)), junta=par, volta=.82), 1.05)
    # mãos: o um-dois é um movimento só, cortado em dois botões; depois o gancho e o que sobe
    c['m_jabe'] = (punhos(Ritmo('um_dois', (0, .22), (.31, .47), (.52, .56), (1, .74)), bracos=_soco('Left', .31), passo=(1.35, 1.1), baixa=.055,
                          mais=(('Spine', ((0, 0, 0, 5), (.31, 9, 0, -13), (.55, 4, 0, -4), (1, 0, 0, 0))), ('Head', ((0, 0, 0, 0), (.31, -6, 0, 10), (.55, -2, 0, 3), (1, 0, 0, 0))))), .42)
    c['m_direto'] = (punhos(Ritmo('um_dois', (0, .56), (.32, .81), (.55, .94), (1, 1.35)), volta=.70, bracos=_soco('Right', .32), passo=(1.35, 1.1), baixa=.07,
                            mais=(('Spine', ((0, 3, 0, -8), (.32, 12, 0, 16), (.55, 8, 0, 9), (1, 0, 0, 0))), ('Head', ((0, 0, 0, 4), (.32, -8, 0, -12), (.55, -4, 0, -6), (1, 0, 0, 0))))), .50)
    c['m_gancho'] = (punhos(Ritmo('sobe_gancho', (0, .72), (.28, .90), (.42, 1.08), (.60, 1.22), (1, 1.75)), volta=.72, passo=(1.2, 1.1), baixa=.06,
                            mais=(('Spine', ((0, 0, 0, 0), (.26, 4, 0, 16), (.42, 7, 0, -8), (.60, 5, 0, -14), (1, 0, 0, 0))),)), .80)
    c['m_sobe'] = (punhos(Ritmo('sobe_gancho', (0, .24), (.28, .42), (.45, .60), (.62, .74), (1, .95)), volta=.75, bracos=_sobe_mais), .70)
    c['m_esquiva'] = (punhos(Ritmo(Virado('sobe_gancho'), (0, .28), (.24, .42), (.42, .60), (.60, .74), (1, .95)), volta=.74, bracos=_sobe_mais_e), .70)
    c['m_chao'] = (punhos(Ritmo('chao', (0, .10), (.24, .28), (.44, .56), (.66, .76), (1, 1.05)), volta=.78), .98)
    # feitiços das mãos: a palmada com o corpo inteiro atrás; ergue tudo acima da cabeça, pisa e se escancara
    c['f_rajada'] = (punhos(Ritmo('estoca', (0, .18), (.20, .33), (.39, .54), (.70, .68), (1, 1.05)), abertas=(.10, .80), volta=.74, bracos=_palmada, passo=(1.08, 1.)), .66)
    c['f_explosao'] = (punhos(Ritmo('bruxo', (0, .0), (.22, .45), (.38, .90), (.50, 1.28), (.72, 1.44), (1, 1.70)), abertas=(.04, .84), volta=.78, bracos=_abre,
                              ergue=((0, 0), (.42, 0), (.56, .85), (1, .85)), mais=(('Head', ((0, 0, 0, 0), (.44, 0, 0, 0), (.56, -12, 0, 0), (.80, -8, 0, 0), (1, 0, 0, 0))),)), 1.16)
    # peso: ergue o cajado com a perna no ar e desaba com ele
    c['conj_peso'] = (golpe(Ritmo('bruxo', (0, .0), (.22, .45), (.36, .88), (.50, 1.26), (.76, 1.46), (1, 1.70)),
                            copa=((0, -40, 30), (.16, -14, 84), (.34, -8, 128), (.42, -4, 96), (.50, 0, -4), (.55, 0, -24), (.78, 0, -27), (1, -10, 10)),
                            corre=((0, .08), (.36, .30), (.78, .30), (1, .08)), junta=par, volta=.80, ergue=((0, 0), (.42, 0), (.54, .5), (1, .5))), 1.24)
    c = {n: (fn, seg, False, V()) for n, (fn, seg) in c.items()}
    c['guarda'] = (guarda, 3.0, True, V())
    return c


GOLPES = _lista()


def lista():
    """Os golpes para lio_animacao, com o quanto o corpo anda em cada um."""
    for n, (fn, seg, repete, vel) in GOLPES.items():
        if not hasattr(fn, 'anda'):
            continue
        k = int(round(seg * G.QPS))
        soma, pts, antes = V(), [V()], fn.anda(0.)
        for i in range(1, k + 1):
            f = i / k
            agora = fn.anda(f)
            soma = soma + (agora - antes) * C.ESC * (1 - G.suave((f - fn.volta) / (1 - fn.volta) * 1.6) if fn.volta else 1.)
            pts.append(soma)
            antes = agora
        C.DESLOCA[n] = [[round(-q.y, 4), round(q.x, 4)] for q in pts]
    return dict(GOLPES)
