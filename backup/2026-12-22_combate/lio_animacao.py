"""Animações do Lio, calculadas quadro a quadro (cinemática inversa nas pernas e nos braços).

Cada movimento é uma função fase -> pose. A pose guarda, por osso, a rotação em relação ao
descanso nos eixos do personagem (frente = -Y, esquerda = +X). A barra da túnica passa por uma
pequena simulação (corrente de pontos) e vira quadros-chave nos ossos Saia*.
"""
import math

import bpy
from mathutils import Matrix, Quaternion, Vector as V

import lio_modelo as L

QPS = 30
A, B, PAI = L.A, L.B, dict(L.PAI)
PI2 = 2 * math.pi
X, Y, ZZ = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
ESPINHA = ('Spine', 'Chest', 'UpperChest')
DEDOS = ('Index', 'Middle', 'Ring', 'Little')
BOLA, CALCANHAR = V((.0, -.165, 0)), V((.0, .055, 0))       # apoios do pé, relativos ao tornozelo


def rot(eixo, graus):
    return Quaternion(eixo, math.radians(graus))


def quadro(d, h):
    """Base ortonormal com X = d e Z ≈ h."""
    d = d.normalized()
    h = (h - d * h.dot(d)).normalized()
    return Matrix((d, h.cross(d), h)).transposed()


def gira(d0, h0, d1, h1):
    return (quadro(d1, h1) @ quadro(d0, h0).transposed()).to_quaternion()


def onda(f, desvio=0.):
    return math.sin(PI2 * (f + desvio))


def suave(t):
    t = min(1., max(0., t))
    return t * t * (3 - 2 * t)


# ---------------------------------------------------------------- mão e cajado
def _pegada():
    """Eixo do cabo, direção dos dedos e centro da pegada na mão direita em descanso."""
    u = (A['RightIndexProximal'] - A['RightLittleProximal']).normalized()
    f = (A['RightMiddleProximal'] - A['RightHand']).normalized()
    n = u.cross(f).normalized()
    if n.z > 0:                                             # palma virada para baixo no descanso
        n = -n
    f = (f - u * f.dot(u)).normalized()
    return u, f, n, A['RightMiddleProximal'] - A['RightHand'] + f * .006 + n * .034


U0, F0, N0, PEGA = _pegada()


def ossos_extra():
    """Osso que carrega o cajado: nasce na palma e aponta para a ponta de cima."""
    c = A['RightHand'] + PEGA
    return [('Cajado', 'RightHand', c, c + U0 * .12)]


# ---------------------------------------------------------------- pose
class Pose:
    def __init__(s):
        s.r = {}                                            # rotação local (eixos do personagem)
        s.quadril = V((0, 0, 0))
        s.g, s.p = {}, {}

    def poe(s, osso, q):
        s.r[osso] = q @ s.r[osso] if osso in s.r else q

    def tronco(s, frente=0, lado=0, giro=0):
        for n, k in zip(ESPINHA, (.3, .3, .4)):
            s.poe(n, rot(ZZ, giro * k) @ rot(Y, lado * k) @ rot(X, frente * k))

    def cabeca(s, frente=0, giro=0, lado=0):
        for n, k in (('Neck', .4), ('Head', .6)):
            s.poe(n, rot(ZZ, giro * k) @ rot(Y, lado * k) @ rot(X, frente * k))

    def fk(s, osso):
        if osso in s.g:
            return
        pai = PAI.get(osso)
        if osso == 'Hips' or not pai:
            s.g[osso] = s.r.get(osso, Quaternion())
            s.p[osso] = A[osso] + s.quadril
            return
        s.fk(pai)
        s.p[osso] = s.p[pai] + s.g[pai] @ (A[osso] - A[pai])
        s.g[osso] = s.g[pai] @ s.r.get(osso, Quaternion())

    def fixa(s, osso, g):
        """Impõe a rotação global do osso."""
        s.fk(PAI[osso])
        s.r[osso] = s.g[PAI[osso]].inverted() @ g
        s.g.pop(osso, None)
        s.fk(osso)

    def membro(s, a, b, c, alvo, polo, dobra0):
        """Dois ossos até o alvo; `polo` diz para onde a junta aponta; `dobra0` é para onde o 2º osso dobra no descanso."""
        s.fk(a)
        o = s.p[a]
        l1, l2 = (A[b] - A[a]).length, (A[c] - A[b]).length
        d = alvo - o
        dist = min(d.length, (l1 + l2) * .9985)
        d = d.normalized()
        ca = max(-1, min(1, (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)))
        lado = (polo - d * polo.dot(d)).normalized()
        d1 = d * ca + lado * math.sqrt(1 - ca * ca)
        d2 = (o + d * dist - (o + d1 * l1)).normalized()
        h = d.cross(-lado).normalized()
        r1, r2 = (A[b] - A[a]).normalized(), (A[c] - A[b]).normalized()
        h0 = r1.cross(dobra0).normalized()
        s.fixa(a, gira(r1, h0, d1, h))
        s.fixa(b, gira(r2, h0, d2, h))

    def perna(s, lado, pe, arfa=0., giro=0., polo=0., dedos=None):
        """pe = deslocamento do pé no chão; arfa > 0 levanta o calcanhar; giro = ponta para fora."""
        sg = 1 if lado == 'Left' else -1
        torn = A[lado + 'Foot']
        chao = V((torn.x, torn.y, 0))
        g = rot(ZZ, giro * sg) @ rot(X, arfa)
        apoio = BOLA if arfa > 0 else CALCANHAR
        rel = V((0, 0, torn.z))
        alvo = chao + pe + rot(ZZ, giro * sg) @ (apoio + rot(X, arfa) @ (rel - apoio))
        s.membro(lado + 'UpperLeg', lado + 'LowerLeg', lado + 'Foot', alvo, V((.16 * sg + polo * sg, -1, 0)), Y)
        s.fixa(lado + 'Foot', g)
        if dedos is None:
            dedos = arfa * .85 if arfa > 0 else 0
        s.poe(lado + 'Toes', rot(X, -dedos))

    def braco(s, lado, alvo, polo):
        s.membro(lado + 'UpperArm', lado + 'LowerArm', lado + 'Hand', alvo, polo, -Y)

    def braco_solto(s, lado, frente, abre, cotovelo, giro=0):
        """Braço livre: ângulo para a frente, afastamento do corpo e dobra do cotovelo."""
        sg = 1 if lado == 'Left' else -1
        s.fk('UpperChest')
        gt = s.g['UpperChest']
        r1 = (A[lado + 'LowerArm'] - A[lado + 'UpperArm']).normalized()
        r2 = (A[lado + 'Hand'] - A[lado + 'LowerArm']).normalized()
        h0 = r1.cross(-Y).normalized()
        q = rot(ZZ, giro * sg) @ rot(X, -frente) @ rot(Y, -abre * sg)
        d1 = q @ V((0, 0, -1))
        h = q @ V((-1, 0, 0))
        d2 = Quaternion(h, math.radians(cotovelo)) @ d1
        if d2.dot(q @ V((0, -1, 0))) < 0:
            h = -h
            d2 = Quaternion(h, math.radians(cotovelo)) @ d1
        s.fixa(lado + 'UpperArm', gt @ gira(r1, h0, d1, h))
        s.fixa(lado + 'LowerArm', gt @ gira(r2, h0, d2, h))

    def cajado(s, pega, u, f, polo):
        """Mão direita no ponto `pega`, cajado apontando para `u`, dedos na direção `f`."""
        u = u.normalized()
        f = (f - u * f.dot(u)).normalized()
        g = gira(U0, F0, u, f)
        s.braco('Right', pega - g @ PEGA, polo)
        s.fixa('RightHand', g)
        # divide a torção do punho com o antebraço
        eixo = (A['RightHand'] - A['RightLowerArm']).normalized()
        q = s.g['RightLowerArm'].inverted() @ g
        ang = 2 * math.atan2(V((q.x, q.y, q.z)).dot(eixo), q.w)
        ang = (ang + math.pi) % PI2 - math.pi
        s.poe('RightLowerArmTwist', Quaternion(eixo, ang * .6))

    def mao(s, lado, curva, polegar=0.):
        """Fecha os dedos; curva = graus nas três juntas."""
        sg = 1 if lado == 'Left' else -1
        esp = lambda v: V((-v.x * (1 if lado == 'Left' else -1), v.y, v.z)) if lado == 'Left' else v
        u, n = esp(U0), esp(N0)
        for i, d in enumerate(DEDOS):
            for j, k in zip(('Proximal', 'Intermediate', 'Distal'), curva):
                nome = lado + d + j
                dd = (B[nome] - A[nome]).normalized()
                e = dd.cross(n).normalized()
                s.poe(nome, Quaternion(e, math.radians(k * (1 + .06 * i))))
        for j, k in (('Metacarpal', .5), ('Proximal', .8), ('Distal', 1.)):
            nome = lado + 'Thumb' + j
            dd = (B[nome] - A[nome]).normalized()
            s.poe(nome, Quaternion(dd.cross(n - u * .6).normalized(), math.radians(polegar * k)))

    def fecha(s):
        for o in L.OSSOS:
            s.fk(o)
        return s


# ---------------------------------------------------------------- andar e correr
PUNHO = (62, 74, 42)
SOLTA = (16, 22, 14)


def passada(f, apoio, ciclo, altura, arfa_sai, arfa_bate, direcao=V((0, -1, 0))):
    """Pé no instante f do ciclo: devolve deslocamento e inclinação. No apoio, o pé anda junto com o chão."""
    f %= 1.
    meio = ciclo * apoio / 2
    if f < apoio:
        t = f / apoio
        x = meio - ciclo * f
        a = -arfa_bate * (1 - suave(t / .16)) + arfa_sai * suave((t - .62) / .38)
        return direcao * x, a
    t = (f - apoio) / (1 - apoio)
    # Hermite: sai e chega na velocidade do chão, sem tranco
    v = -ciclo * (1 - apoio)
    h = lambda p0, p1, m0, m1: ((2 * t ** 3 - 3 * t * t + 1) * p0 + (t ** 3 - 2 * t * t + t) * m0 + (-2 * t ** 3 + 3 * t * t) * p1 + (t ** 3 - t * t) * m1)
    x = h(-meio, meio, v * .55, v * .55)
    z = altura * math.sin(math.pi * t ** .82) ** 1.25
    a = arfa_sai * (1 - suave(t / .55)) - arfa_bate * suave((t - .55) / .45)
    return direcao * x + V((0, 0, z)), a


def locomocao(c):
    """Monta a função de pose de um ciclo; c = parâmetros do andar."""
    d = V(c.get('dir', (0, -1, 0))).normalized()
    ap, S = c['apoio'], c['ciclo']

    def pose(f):
        p = Pose()
        fe, fd = f, f + .5                                   # pé esquerdo, pé direito
        baixo = c['agacha']
        sobe = c['sobe'] * math.cos(PI2 * 2 * (f - c.get('pico', ap / 2)))
        p.quadril = V((c['ginga'] * math.sin(PI2 * (f - ap / 2 + .25)), c.get('recuo', 0), -baixo + sobe))
        gq = c['giro_q'] * math.cos(PI2 * f)                 # quadril acompanha a perna da frente
        p.poe('Hips', rot(ZZ, -gq) @ rot(Y, c['cai'] * math.sin(PI2 * (f - ap / 2 + .25))) @ rot(X, c['inclina'] * .45))
        p.tronco(c['inclina'] * .55 + c.get('curva', 0) + 1.2 * math.cos(PI2 * 2 * f), -c['cai'] * .8 * math.sin(PI2 * (f - ap / 2 + .25)), gq + c['giro_t'] * math.cos(PI2 * f))
        p.cabeca(-(c['inclina'] + c.get('curva', 0)) * .85 + c.get('olha', 4), -c['giro_t'] * .8 * math.cos(PI2 * f))
        for lado, ff in (('Left', fe), ('Right', fd)):
            sg = 1 if lado == 'Left' else -1
            pe, a = passada(ff, ap, S, c['altura'], c['sai'], c['bate'], d)
            pe.x -= sg * c['fecha']
            p.perna(lado, pe, a, c.get('ponta', 6))
        # braço esquerdo balança contra a perna esquerda
        b = math.cos(PI2 * (f + .5 - .04))
        p.poe('LeftShoulder', rot(ZZ, -4 * b) @ rot(Y, 3))
        p.braco_solto('Left', c['braco'][0] + c['braco'][1] * b, c['abre'], c['cotovelo'] + c.get('cotovelo2', 0) * b, c.get('fecha_braco', 0))
        p.poe('LeftHand', rot(X, -6 * math.cos(PI2 * (f + .38))))
        p.mao('Left', c.get('dedos', SOLTA), 12)
        c['mao'](p, f)
        if not hasattr(c['mao'], 'solta'):
            p.mao('Right', PUNHO, 34)
        return p.fecha()
    return pose


def bengala(S, passo=.5, avanca=.0):
    """Cajado como bengala: finca junto com o pé esquerdo e acompanha o chão."""
    def mao(p, f):
        ap = .56
        pe, _ = passada(f + .04, ap, S * passo / .5 * .5, .10, 0, 0)
        ponta = V((-.37, -.20 - avanca + pe.y * 1., pe.z + .012))
        # a mão balança menos que a ponta
        alto = V((-.355 + .01 * onda(f), -.235 - avanca + pe.y * .55, 1.085 + pe.z * .75 + p.quadril.z * .6))
        u = (alto - ponta).normalized()
        p.poe('RightShoulder', rot(ZZ, -4 * math.cos(PI2 * f)))
        p.cajado(ponta + u * 1.08, u, V((.25, -1, -.12)), V((-.55, .75, -.4)))
    return mao


def carrega(centro, balanco, u, sobe=.02):
    """Cajado levado ao lado do corpo, na horizontal, balançando com o braço."""
    def mao(p, f):
        b = math.cos(PI2 * (f - .04))
        p.fk('UpperChest')
        o = p.p['RightUpperArm'] if 'RightUpperArm' in p.p else (p.p['UpperChest'] + p.g['UpperChest'] @ (A['RightUpperArm'] - A['UpperChest']))
        p.poe('RightShoulder', rot(ZZ, -5 * b))
        pega = o + V(centro) + V((.03 * b, -balanco * b, sobe * math.cos(PI2 * 2 * f) + abs(b) * b * .04))
        uu = rot(X, 5 * b) @ rot(ZZ, 3 * b) @ V(u)
        p.cajado(pega, uu, V((.05, -.35, -1)), V((-.45, 1, -.1)))
    return mao


def livre(braco, abre, cotovelo, cotovelo2=0, dedos=SOLTA):
    """Mão direita vazia: o braço balança como o esquerdo, contra a perna do mesmo lado."""
    def mao(p, f):
        b = math.cos(PI2 * (f - .04))
        p.poe('RightShoulder', rot(ZZ, 4 * b) @ rot(Y, -3))
        p.braco_solto('Right', braco[0] + braco[1] * b, abre, cotovelo + cotovelo2 * b)
        p.poe('RightHand', rot(X, -6 * math.cos(PI2 * (f - .12))))
        p.mao('Right', dedos, 12)
    mao.solta = True
    return mao


ANDAR = dict(ciclo=1.36, apoio=.61, altura=.075, sai=46, bate=17, agacha=.034, sobe=.017, ginga=.022, giro_q=5.5, giro_t=5, cai=2.6, inclina=5, curva=4,
             fecha=.105, braco=(4, 17), abre=11, cotovelo=22, cotovelo2=6, olha=5, mao=bengala(1.36))
CORRER = dict(ciclo=2.25, apoio=.40, altura=.23, sai=58, bate=5, agacha=.085, sobe=-.034, pico=.20, ginga=.012, giro_q=8, giro_t=11, cai=3, inclina=15, curva=4,
              fecha=.125, braco=(2, 40), abre=15, cotovelo=78, cotovelo2=12, olha=4, dedos=(38, 48, 30), mao=carrega((-.14, .03, -.42), .16, (.10, -1, .16)))
DISPARA = dict(ciclo=3.25, apoio=.31, altura=.34, sai=64, bate=0, agacha=.105, sobe=-.042, pico=.155, ginga=.010, giro_q=11, giro_t=15, cai=3, inclina=24, curva=4,
               fecha=.135, braco=(6, 58), abre=14, cotovelo=88, cotovelo2=14, olha=2, dedos=(48, 58, 36), mao=carrega((-.15, .05, -.40), .20, (.08, -1, .10)))
AGACHADO = dict(ciclo=1.02, apoio=.64, altura=.085, sai=38, bate=8, agacha=.275, sobe=.010, ginga=.026, giro_q=7, giro_t=5, cai=2, inclina=36, curva=10, recuo=.09,
                fecha=.070, ponta=12, braco=(30, 12), abre=20, cotovelo=62, cotovelo2=6, olha=9, dedos=(26, 34, 20), mao=carrega((-.13, -.10, -.42), .05, (.12, -1, .22), .006))
TRAS = dict(ANDAR, dir=(0, 1, 0), ciclo=1.0, sai=26, bate=-14, altura=.06, inclina=3, giro_q=3, giro_t=3, braco=(8, 9), cotovelo=34, agacha=.050, mao=carrega((-.15, -.13, -.40), .03, (-.04, -.55, 1), .006))
LADO_E = dict(TRAS, dir=(1, 0, 0), ciclo=.72, apoio=.58, sai=16, bate=4, giro_q=2, giro_t=2, ginga=.012, cai=1.5, fecha=.0, altura=.07)
LADO_D = dict(LADO_E, dir=(-1, 0, 0))
ANDAR_S = dict(ANDAR, mao=livre((4, 17), 11, 22, 6))
CORRER_S = dict(CORRER, mao=livre((2, 40), 15, 78, 12, (38, 48, 30)))
DISPARA_S = dict(DISPARA, mao=livre((6, 58), 14, 88, 14, (48, 58, 36)))


# ---------------------------------------------------------------- parado e transições
def parado(f):
    """Peso na perna esquerda, cajado fincado, respiração lenta."""
    p = Pose()
    r = onda(f)                                              # respiração
    l = onda(f / 1., .15)
    p.quadril = V((.022 + .004 * l, .004, -.026 + .0035 * r))
    p.poe('Hips', rot(Y, 2.4) @ rot(ZZ, 5))
    p.tronco(4 + 1.1 * r, -3 + .4 * l, -6)
    p.poe('LeftShoulder', rot(Y, 3 - 1.3 * r))
    p.poe('RightShoulder', rot(Y, -5 + 1.3 * r))
    p.cabeca(1 - .9 * r, 3 + 1.6 * onda(f, .4), 1.5)
    p.perna('Left', V((-.085, .02, 0)), 0, 10)
    p.perna('Right', V((.055, -.10, 0)), 0, 17)
    p.braco_solto('Left', 5 + .8 * r, 11 + .5 * r, 20 + r, 6)
    p.mao('Left', SOLTA, 12)
    p.cajado(V((-.360, -.300, 1.118)), V((.010, -.030, 1)), V((.35, -1, -.10)), V((-.62, .55, -.55)))
    p.mao('Right', PUNHO, 34)
    return p.fecha()


def parado_solto(f):
    """O mesmo descanso, de mãos vazias."""
    p = parado(f)
    for o in [o for o in p.r if o.startswith('Right') and not any(k in o for k in ('Leg', 'Foot', 'Toes'))]:
        del p.r[o]
    p.g.clear()
    p.p.clear()
    r = onda(f)
    p.poe('RightShoulder', rot(Y, -4 + 1.3 * r))
    p.braco_solto('Right', 3 + .8 * r, 10 + .5 * r, 24 + r, 6)
    p.mao('Right', SOLTA, 12)
    return p.fecha()


def bracada(f):
    """Braços por baixo de uma pilha de achas, encostada na barriga; só os braços entram na mistura."""
    p = parado_solto(f)
    for o in [o for o in p.r if any(k in o for k in ('Shoulder', 'Arm', 'Hand', 'Index', 'Middle', 'Ring', 'Little', 'Thumb'))]:
        del p.r[o]
    p.g.clear()
    p.p.clear()
    p.fk('UpperChest')
    o = p.p['UpperChest']
    g = p.g['UpperChest']
    for lado, sg in (('Left', 1), ('Right', -1)):
        p.poe(lado + 'Shoulder', rot(X, 4))
        p.braco(lado, o + g @ V((.17 * sg, -.36, -.30)), V((.75 * sg, .55, -.55)))
        p.mao(lado, (30, 40, 26), 10)
    return p.fecha()


def agachado_parado(f):
    p = Pose()
    r = onda(f)
    p.quadril = V((0, .10, -.285 + .004 * r))
    p.poe('Hips', rot(ZZ, 10) @ rot(X, 16))
    p.tronco(28 + 1.2 * r, 0, -10)
    p.cabeca(-34 - r, 2 * onda(f, .3))
    p.perna('Left', V((-.035, -.17, 0)), 0, 8)
    p.perna('Right', V((.02, .17, 0)), 24, 16)
    p.braco_solto('Left', 34 + r, 22, 66, 0)
    p.mao('Left', (26, 34, 20), 14)
    carrega((-.13, -.10, -.42), 0, (.12, -1, .22), 0)(p, .29)
    p.mao('Right', PUNHO, 34)
    return p.fecha()


def freia(f):
    """Para uma corrida: corpo para trás, perna da frente trava, depois assenta."""
    k = suave(f / .22) * (1 - suave((f - .34) / .66))
    p = Pose()
    p.quadril = V((.01, .10 * k, -.035 - .125 * k))
    p.poe('Hips', rot(ZZ, 5 + 14 * k) @ rot(X, -5 * k))
    p.tronco(5 - 4 * k + 10 * k * suave((f - .2) / .3), -2, -6 - 6 * k)
    p.cabeca(2 + 5 * k, 3 - 6 * k)
    p.perna('Left', V((-.085, .02 + .20 * k, 0)), 30 * k, 10)
    p.perna('Right', V((.055, -.10 - .30 * k, 0)), -14 * k * (1 - suave((f - .16) / .16)), 17)
    p.braco_solto('Left', 5 + 26 * k, 11 + 26 * k, 20 + 34 * k, 0)
    p.mao('Left', (22, 28, 18), 12)
    q = 1 - suave((f - .30) / .60)
    a, u0, b, u1 = V((-.40, -.10, .98)), V((.05, -.75, .60)), V((-.360, -.300, 1.118)), V((.010, -.030, 1))
    p.cajado(b.lerp(a, q), u1.lerp(u0, q), V((.35, -1, -.10)).lerp(V((.05, -.6, -1)), q), V((-.62, .65, -.45)))
    p.mao('Right', PUNHO, 34)
    return p.fecha()


def vira(f):
    """Meia-volta correndo: planta o pé, baixa o corpo e gira o tronco antes do quadril."""
    k = math.sin(math.pi * min(1, f * 1.0)) ** .8
    g = suave(f / .55)
    p = Pose()
    p.quadril = V((.03 * k, .05 * k, -.07 - .13 * k))
    p.poe('Hips', rot(ZZ, 16 * k) @ rot(X, 8) @ rot(Y, 5 * k))
    p.tronco(10 + 8 * k, 6 * k, 30 * k * (1 - g * .5))
    p.cabeca(-10, 24 * k)
    p.perna('Left', V((-.10, .12 - .34 * g, .06 * math.sin(math.pi * g))), 34 * (1 - g), 14)
    p.perna('Right', V((.03, -.24 + .44 * g, 0)), 40 * suave((f - .45) / .55), 24 * k)
    p.braco_solto('Left', 10 + 22 * k, 18 + 24 * k, 62, 0)
    p.mao('Left', (34, 42, 26), 12)
    carrega((-.15, .0, -.42), .12, (.10, -1, .18), 0)(p, .25 + .5 * g)
    p.mao('Right', PUNHO, 34)
    return p.fecha()


# ---------------------------------------------------------------- golpes, esquiva e gestos
# Cada gesto é uma lista de poses-chave; entre elas a curva é contínua (Catmull-Rom), sem paradas no meio do golpe.
# q = quadril (deslocamento), h = giro, inclinação e queda do quadril, t = tronco (frente, lado, giro), c = cabeça (frente, giro),
# e / d = pé esquerdo / direito (x, y, z, calcanhar), b = braço livre (frente, abre, cotovelo),
# g = giro do braço livre (negativo = para dentro), m = mão do cajado (ponto), u = direção do cajado, j = quanto a mão esquerda segura o cajado (0 a 1),
# l = ponto da mão esquerda e k = quanto ela obedece a esse ponto em vez de b (0 a 1)
GUARDA = dict(q=(.0, .02, -.06), h=(-8, 4, 0), t=(8, 0, -8), c=(-4, 14), e=(-.02, -.20, 0, 0), d=(.01, .20, 0, 14), b=(18, 18, 58), m=(-.34, -.34, 1.12), u=(.10, -.30, .95), j=0, g=0, l=(.20, -.30, 1.0), k=0)


def _catmull(ks, f):
    ts = [k[0] for k in ks]
    i = max(0, min(len(ks) - 2, sum(t <= f for t in ts) - 1))
    a, b = ks[i], ks[i + 1]
    dt = b[0] - a[0]
    x = min(1, max(0, (f - a[0]) / dt))
    antes, depois = ks[max(0, i - 1)], ks[min(len(ks) - 1, i + 2)]
    r = {}
    for n, va in a[1].items():
        if not isinstance(va, tuple):
            r[n] = va + (b[1][n] - va) * suave(x)
            continue
        l = []
        for v0, v1, v2, v3 in zip(antes[1][n], va, b[1][n], depois[1][n]):
            m1 = (v2 - v0) / max(1e-6, b[0] - antes[0]) * dt if i > 0 else 0
            m2 = (v3 - v1) / max(1e-6, depois[0] - a[0]) * dt if i + 2 < len(ks) else 0
            l.append((2 * x ** 3 - 3 * x * x + 1) * v1 + (x ** 3 - 2 * x * x + x) * m1 + (-2 * x ** 3 + 3 * x * x) * v2 + (x ** 3 - x * x) * m2)
        r[n] = tuple(l)
    return r


def gesto(*chaves):
    """Função fase -> pose a partir de (instante, mudanças); o que não muda vem da chave anterior."""
    ks, k = [], dict(GUARDA)
    for t, mud in chaves:
        k = {**k, **mud}
        ks.append((t, k))

    def pose(f):
        k = _catmull(ks, f)
        p = Pose()
        p.quadril = V(k['q'])
        p.poe('Hips', rot(ZZ, k['h'][0]) @ rot(Y, k['h'][2]) @ rot(X, k['h'][1]))
        p.tronco(*k['t'])
        p.cabeca(*k['c'])
        for lado, n in (('Left', 'e'), ('Right', 'd')):
            x, y, z, a = k[n]
            p.perna(lado, V((x, y, max(0, z))), a, 10 if lado == 'Left' else 16)
        m, u = V(k['m']), V(k['u']).normalized()
        # a mão acompanha o antebraço, sem dobrar o punho além do natural
        f_ = (m - V((-.30, .06, 1.16))).normalized() + V((0, 0, -.30))
        f_ = f_ - u * f_.dot(u)
        if f_.length < .25:
            f_ += V((.2, -.3, -1)) - u * V((.2, -.3, -1)).dot(u)
        p.poe('RightShoulder', rot(ZZ, -8 * max(-1, min(1, (m.y + .2) * 2))))
        p.cajado(m, u, f_, V((-.7, .55, -.55)))
        p.mao('Right', PUNHO, 34)
        p.braco_solto('Left', *k['b'], k['g'])
        if k['j'] > .02:                                     # segunda mão no cabo
            solto = {o: p.r[o].copy() for o in ('LeftUpperArm', 'LeftLowerArm')}
            p.braco('Left', m - u * .36 + V((.05, .05, .02)), V((.8, .5, -.6)))
            for o, q0 in solto.items():
                p.r[o] = q0.slerp(p.r[o], k['j'])
            p.g.clear()
            p.p.clear()
        if k['k'] > .02:                                     # mão esquerda levada a um ponto
            solto = {o: p.r[o].copy() for o in ('LeftUpperArm', 'LeftLowerArm')}
            p.braco('Left', V(k['l']), V((.8, .5, -.6)))
            for o, q0 in solto.items():
                p.r[o] = q0.slerp(p.r[o], k['k'])
            p.g.clear()
            p.p.clear()
        c = [a + (b - a) * k['j'] for a, b in zip((26, 34, 20), PUNHO)]
        p.mao('Left', c, 20)
        return p.fecha()
    return pose


GOLPE_1 = gesto(                                             # diagonal, da direita para a esquerda
    (0, {}),
    (.26, dict(q=(-.03, .07, -.08), h=(-24, 2, 0), t=(2, 4, -34), c=(0, 40), e=(-.02, -.22, .03, 0), d=(0, .20, 0, 6), b=(38, 26, 50), m=(-.52, .06, 1.44), u=(-.45, .62, .64))),
    (.40, dict(q=(-.01, -.03, -.10), h=(-4, 6, 0), t=(12, 0, -8), c=(-4, 16), e=(-.02, -.36, .02, -8), d=(0, .22, 0, 20), b=(10, 30, 60), m=(-.32, -.52, 1.36), u=(-.55, -.80, .24))),
    (.52, dict(q=(.03, -.10, -.14), h=(16, 8, 0), t=(20, -4, 24), c=(-10, -12), e=(-.02, -.38, 0, 0), d=(0, .24, 0, 40), b=(-14, 34, 66), m=(.10, -.60, 1.10), u=(.62, -.75, -.22))),
    (.68, dict(q=(.04, -.10, -.14), h=(22, 8, 0), t=(20, -5, 34), c=(-10, -22), d=(0, .24, 0, 44), b=(-24, 34, 58), m=(.20, -.40, .98), u=(.93, -.12, -.34))),
    (1, dict(q=(.02, -.04, -.10), h=(10, 6, 0), t=(12, -2, 18), c=(-6, -8), d=(0, .20, 0, 26), b=(0, 26, 54), m=(.04, -.44, 1.05), u=(.80, -.42, .30))))
GOLPE_2 = gesto(                                             # volta de revés, da esquerda para a direita
    (0, dict(q=(.02, -.04, -.10), h=(10, 6, 0), t=(12, -2, 18), c=(-6, -8), e=(-.02, -.38, 0, 0), d=(0, .20, 0, 26), b=(0, 26, 54), m=(.04, -.44, 1.05), u=(.80, -.42, .30))),
    (.24, dict(q=(.05, .0, -.10), h=(24, 4, 0), t=(6, -6, 36), c=(-4, -34), d=(0, .16, .04, 20), b=(-10, 20, 80), m=(.10, -.34, 1.26), u=(.78, .40, .46))),
    (.40, dict(q=(.0, -.08, -.13), h=(-2, 8, 0), t=(16, 0, 4), c=(-8, 0), d=(0, -.10, .05, 10), b=(16, 44, 40), m=(-.12, -.64, 1.22), u=(.42, -.90, .10))),
    (.54, dict(q=(-.04, -.12, -.15), h=(-22, 8, 0), t=(16, 4, -26), c=(-8, 26), d=(0, -.22, 0, 0), b=(30, 52, 30), m=(-.58, -.42, 1.16), u=(-.84, -.52, -.05))),
    (.70, dict(h=(-28, 7, 0), t=(14, 5, -36), c=(-8, 40), e=(-.02, -.34, 0, 20), b=(34, 50, 34), m=(-.66, -.14, 1.12), u=(-.93, .32, -.10))),
    (1, dict(q=(-.02, -.05, -.10), h=(-16, 5, 0), t=(8, 2, -20), c=(-6, 26), b=(26, 30, 50), m=(-.50, -.16, 1.16), u=(-.50, .10, .80))))
GOLPE_3 = gesto(                                             # de cima para baixo, com as duas mãos
    (0, dict(q=(-.02, -.05, -.10), h=(-16, 5, 0), t=(8, 2, -20), c=(-6, 26), e=(-.02, -.34, 0, 20), d=(0, -.22, 0, 0), b=(26, 30, 50), m=(-.50, -.16, 1.16), u=(-.50, .10, .80))),
    (.30, dict(q=(-.01, .02, -.02), h=(-8, -4, 0), t=(-14, 0, -8), c=(8, 10), e=(-.02, -.30, .12, 10), d=(0, -.02, 0, 10), b=(120, 14, 70), m=(-.12, -.10, 1.86), u=(-.16, .82, .50), j=1)),
    (.42, dict(q=(0, -.08, -.08), h=(0, 6, 0), t=(8, 0, 0), c=(-4, 2), e=(-.02, -.52, .04, -10), d=(0, .16, 0, 26), m=(-.06, -.50, 1.62), u=(-.04, -.62, .78))),
    (.52, dict(q=(.01, -.16, -.22), h=(4, 14, 0), t=(32, 0, 4), c=(-22, 0), e=(-.02, -.56, 0, 0), d=(0, .20, 0, 48), m=(-.02, -.62, 1.02), u=(0, -.96, -.18))),
    (.66, dict(q=(.01, -.17, -.25), h=(4, 16, 0), t=(36, 0, 4), c=(-26, 0), m=(0, -.58, .84), u=(0, -.90, -.42))),
    (1, dict(q=(0, -.06, -.12), h=(-2, 8, 0), t=(16, 0, -4), c=(-10, 6), e=(-.02, -.36, 0, 0), d=(0, .20, 0, 24), b=(20, 18, 58), m=(-.24, -.44, 1.08), u=(.05, -.50, .80), j=0)))
FORTE = gesto(                                               # varredura larga com o corpo todo
    (0, {}),
    (.20, dict(q=(-.04, .08, -.14), h=(-30, 6, 0), t=(10, 5, -40), c=(-6, 58), d=(0, .30, 0, 0), b=(50, 10, 50), m=(-.44, .04, 1.16), u=(-.55, .78, .10), j=1)),
    (.42, dict(q=(-.05, .11, -.18), h=(-40, 6, 0), t=(12, 6, -50), c=(-8, 74), e=(-.02, -.20, .0, 6), m=(-.42, .12, 1.10), u=(-.42, .90, -.04))),
    (.53, dict(q=(-.01, -.04, -.17), h=(-12, 8, 0), t=(16, 0, -20), c=(-8, 28), e=(-.02, -.46, .03, -10), d=(0, .28, 0, 24), m=(-.46, -.36, 1.18), u=(-.86, -.48, .10))),
    (.62, dict(q=(.03, -.14, -.19), h=(18, 10, 0), t=(20, -4, 18), c=(-10, -6), e=(-.02, -.50, 0, 0), d=(0, .26, 0, 44), m=(-.04, -.66, 1.18), u=(.12, -.99, .06))),
    (.72, dict(q=(.06, -.15, -.20), h=(34, 9, 0), t=(18, -6, 42), c=(-10, -30), d=(0, .24, 0, 50), b=(-30, 44, 40), m=(.34, -.46, 1.12), u=(.92, -.38, -.04), j=.3)),
    (.84, dict(h=(36, 8, 0), t=(16, -6, 50), c=(-8, -40), b=(-36, 46, 34), m=(.36, -.20, 1.10), u=(.86, .48, -.06), j=0)),
    (1, dict(q=(.02, -.05, -.12), h=(14, 6, 0), t=(12, -2, 22), c=(-6, -8), d=(0, .20, 0, 26), b=(0, 26, 54), m=(.06, -.42, 1.08), u=(.72, -.40, .45))))
ESQUIVA = gesto(                                             # avança baixo, pernas abertas, e assenta
    (0, {}),
    (.18, dict(q=(0, .0, -.24), h=(0, 22, 0), t=(26, 0, -6), c=(-30, 4), e=(-.02, -.40, .10, 0), d=(0, .34, 0, 50), b=(-30, 34, 50), m=(-.44, .02, .92), u=(.05, -.92, .20))),
    (.45, dict(q=(0, -.04, -.34), h=(0, 26, 0), t=(30, 0, 0), c=(-38, 0), e=(-.02, -.56, .02, -6), d=(0, .52, .05, 58), b=(-44, 38, 40), m=(-.46, .08, .84), u=(.05, -.95, .12))),
    (.70, dict(q=(0, .0, -.26), h=(0, 14, 0), t=(20, 0, 0), c=(-24, 4), e=(-.02, -.30, 0, 0), d=(0, .10, .10, 40), b=(4, 30, 60), m=(-.42, -.16, .98), u=(.06, -.80, .45))),
    (1, GUARDA))
ESQUIVA_TRAS = gesto(
    (0, {}),
    (.20, dict(q=(0, .10, -.20), h=(0, -4, 0), t=(16, 0, 0), c=(-12, 6), e=(-.02, -.10, .10, 0), d=(0, .50, .08, 20), b=(50, 40, 50), m=(-.38, -.36, 1.05), u=(.35, -.40, .80))),
    (.48, dict(q=(0, .12, -.28), h=(0, 2, 0), t=(26, 0, 0), c=(-22, 6), e=(-.02, -.34, .0, -10), d=(0, .46, 0, 30), b=(56, 44, 44), m=(-.36, -.44, 1.00), u=(.40, -.45, .75))),
    (1, GUARDA))
_calmo = dict(q=(.02, .0, -.03), h=(3, 2, 0), t=(5, -2, -4), c=(0, 3), e=(-.06, -.02, 0, 0), d=(.04, -.04, 0, 0), b=(8, 11, 22), m=(-.360, -.300, 1.118), u=(.010, -.030, 1), j=0, g=0)
ABAIXAR = gesto(                                             # ajoelha e toca o chão com a mão esquerda
    (0, _calmo),
    (.34, dict(q=(0, .06, -.44), h=(4, 20, 0), t=(34, -4, 10), c=(4, 4), e=(-.02, -.26, 0, 0), d=(.02, .22, 0, 56), b=(64, 6, 24), m=(-.42, -.26, .84), u=(-.36, .48, .74))),
    (.68, dict(q=(0, .06, -.46), t=(38, -4, 14), c=(8, 2), b=(58, 4, 16), m=(-.42, -.26, .82))),
    (1, _calmo))
ALCANCAR = gesto(                                            # estende a mão esquerda para tocar algo à altura do peito
    (0, _calmo),
    (.32, dict(q=(.02, -.05, -.05), h=(-6, 5, 0), t=(12, -2, -10), c=(6, 8), e=(-.05, -.22, 0, 0), d=(.03, .06, 0, 14), b=(70, 6, 26))),
    (.66, dict(t=(14, -2, -12), c=(8, 8), b=(74, 4, 18))),
    (1, _calmo))
PROTEGE = gesto(                                             # ergue o braço contra a claridade e vai baixando
    (0, _calmo),
    (.12, dict(q=(.02, .10, -.09), h=(4, -5, 0), t=(-6, 2, 10), c=(10, 12), e=(-.05, -.04, 0, 0), d=(.04, .20, 0, 0), b=(98, 2, 104), g=-34, m=(-.42, -.16, 1.10), u=(-.10, .10, 1))),
    (.45, dict(q=(.02, .09, -.07), t=(-4, 2, 9), c=(6, 10), b=(92, 2, 100))),
    (.75, dict(q=(.02, .02, -.04), h=(3, 0, 0), t=(3, -1, 0), c=(-2, 4), d=(.04, .04, 0, 0), b=(42, 10, 56), g=-8, m=(-.37, -.27, 1.115), u=(0, 0, 1))),
    (1, _calmo))


CONJURA = gesto(                                             # junta o fogo na mão esquerda, recua e atira
    (0, {}),
    (.26, dict(q=(.01, .03, -.09), h=(6, 3, 0), t=(6, -2, 10), c=(8, -4), b=(58, -4, 104), g=-14, m=(-.46, -.20, 1.08), u=(-.20, -.10, 1))),
    (.50, dict(q=(.0, .08, -.12), h=(14, 0, 0), t=(0, -4, 26), c=(2, -26), d=(0, .24, 0, 10), b=(44, 6, 112), g=-6)),
    (.62, dict(q=(-.01, -.10, -.13), h=(-10, 8, 0), t=(14, 2, -20), c=(-8, 22), e=(-.02, -.42, 0, 0), d=(0, .22, 0, 36), b=(88, 2, 8), g=0, m=(-.52, -.02, 1.10), u=(-.30, .30, .90))),
    (.78, dict(q=(-.01, -.11, -.13), t=(15, 2, -22), b=(84, 4, 14))),
    (1, dict(q=(0, -.03, -.08), h=(-6, 5, 0), t=(8, 0, -8), c=(-4, 8), e=(-.02, -.26, 0, 0), d=(0, .18, 0, 16), b=(30, 20, 50), m=(-.42, -.24, 1.12), u=(-.02, -.05, 1))))
APANHA = gesto(                                              # leva um golpe: o tronco gira e o pé de trás segura
    (0, {}),
    (.20, dict(q=(-.02, .12, -.14), h=(-10, -4, 0), t=(-4, 6, -30), c=(16, -24), d=(.04, .40, 0, 10), b=(46, 48, 70), g=0, m=(-.48, .02, 1.12), u=(-.35, .20, .85))),
    (.48, dict(q=(-.01, .10, -.18), h=(-6, 4, 0), t=(18, 4, -16), c=(-10, -10), b=(30, 34, 74))),
    (1, {**GUARDA}))
CAI = gesto(                                                 # joelhos, mão no chão
    (0, {}),
    (.16, dict(q=(0, .10, -.12), h=(-8, -4, 0), t=(-6, 4, -16), c=(14, -14), b=(40, 46, 60))),
    (.46, dict(q=(0, .06, -.46), h=(4, 18, 0), t=(28, 4, 6), c=(10, 0), e=(-.02, -.10, 0, 20), d=(.02, .28, 0, 60), b=(58, 14, 20), m=(-.44, -.18, .80), u=(-.30, .30, .85))),
    (1, dict(q=(0, .05, -.50), h=(4, 24, 0), t=(42, 6, 8), c=(22, 0), b=(52, 10, 14), m=(-.44, -.20, .76))))


RACHA = gesto(                                               # machado por cima da cabeça e para baixo, no cepo
    (0, dict(q=(0, -.02, -.06), h=(0, 6, 0), t=(12, 0, 0), c=(6, 0), e=(.05, -.12, 0, 0), d=(-.05, .04, 0, 0), m=(-.10, -.46, .98), u=(.06, -.72, .30), j=1)),
    (.16, dict(q=(0, .0, -.05), h=(-3, 4, 0), t=(8, 0, -6), c=(8, 4), m=(-.18, -.42, 1.12), u=(-.20, -.50, .84))),
    (.40, dict(q=(0, .05, -.015), h=(-4, -6, 0), t=(-16, 0, -4), c=(20, 3), m=(-.10, -.12, 1.90), u=(-.05, .86, .40))),
    (.47, dict(q=(0, .04, -.02), h=(-3, -4, 0), t=(-12, 0, -3), c=(18, 2), m=(-.08, -.24, 1.90), u=(-.03, .62, .74))),
    (.555, dict(q=(0, -.03, -.12), h=(0, 12, 0), t=(20, 0, 0), c=(4, 0), m=(-.05, -.56, 1.34), u=(0, -.76, .62))),
    (.60, dict(q=(0, -.03, -.20), h=(0, 20, 0), t=(36, 0, 0), c=(-8, 0), m=(-.03, -.52, .74), u=(0, -.97, -.16))),
    (.70, dict(q=(0, -.03, -.21), t=(38, 0, 0), m=(-.03, -.50, .70), u=(0, -.95, -.20))),
    (1, dict(q=(0, -.02, -.06), h=(0, 6, 0), t=(12, 0, 0), c=(6, 0), m=(-.10, -.46, .98), u=(.06, -.72, .30))))
def machado_pronto(f):
    """Entre uma machadada e outra: machado erguido à frente, respirando."""
    p = RACHA(0)
    r = onda(f)
    p.quadril = p.quadril + V((0, 0, .004 * r))
    p.poe('Chest', rot(X, .8 * r))
    p.g.clear()
    p.p.clear()
    return p.fecha()


_joelho = dict(q=(0, .06, -.46), h=(0, 18, 0), t=(34, 0, 4), c=(6, 0), e=(-.02, -.26, 0, 0), d=(.02, .22, 0, 56), b=(74, -4, 34), g=-10, m=(-.24, -.40, .80), u=(-.4, .5, .74), j=0)
ACENDER = gesto(                                             # ajoelha e bate a pederneira três vezes diante da lareira
    (0, _calmo), (.18, _joelho),
    (.26, dict(m=(-.20, -.44, .92))), (.30, dict(m=(-.04, -.56, .66))), (.36, dict(m=(-.10, -.52, .72))),
    (.44, dict(m=(-.20, -.44, .92))), (.48, dict(m=(-.04, -.56, .66))), (.54, dict(m=(-.10, -.52, .72))),
    (.62, dict(m=(-.22, -.42, .96))), (.655, dict(m=(-.03, -.58, .64))), (.72, dict(m=(-.12, -.50, .72), t=(40, 0, 2), c=(2, 0))),
    (.86, dict(m=(-.26, -.36, .78), t=(26, 0, 4), c=(10, 0))), (1, _calmo))


# ---- cozinhar e comer. Sentado: banco a 45 cm, mesa a 76 cm, a tigela uns 52 cm à frente dele
_sentado = dict(q=(0, .02, -.425), h=(0, 2, 0), t=(14, 0, 0), c=(10, 0), e=(-.03, -.40, 0, 0), d=(.03, -.34, 0, 0), b=(30, 8, 70), g=-10, j=0, k=1, l=(.15, -.40, .85))
_FACA = [(0, dict(_sentado, t=(20, 0, 0), c=(20, 2), l=(.085, -.47, .855), m=(-.13, -.42, .895), u=(.62, -.62, -.02)))]
for _i, _f in enumerate((.10, .33, .56, .79)):               # quatro cortes; a raiz anda um pouco a cada um
    _x = .006 * _i
    _FACA += [(_f, dict(m=(-.13 + _x, -.405, .915), u=(.62, -.60, .10))), (_f + .055, dict(m=(-.13 + _x, -.44, .852), u=(.62, -.64, -.14), c=(22, 2))),
              (_f + .10, dict(m=(-.125 + _x, -.43, .872), u=(.62, -.62, -.08), l=(.085 - _x, -.47, .855)))]
CORTAR = gesto(*_FACA, (1, dict(m=(-.13, -.42, .895), u=(.62, -.62, -.02), c=(20, 2))))

_panela = dict(q=(0, .06, -.46), h=(0, 14, 0), t=(26, 0, 4), c=(12, 0), e=(-.02, -.26, 0, 0), d=(.02, .22, 0, 56), b=(52, 0, 46), g=-8, j=0, k=0)
_VOLTAS = []
for _i in range(19):                                         # a colher dá duas voltas e pouco no caldeirão
    _a = _i / 8 * PI2
    _VOLTAS.append((.024 * _i, dict(_panela if _i == 0 else {}, m=(-.05 + .045 * math.sin(_a), -.56 + .040 * math.cos(_a), .80), u=(.10 + .10 * math.sin(_a), -.42 + .10 * math.cos(_a), -.86))))
MEXER = gesto(*_VOLTAS,
    (.50, dict(m=(-.10, -.52, .92), u=(.20, -.62, -.20), c=(8, 0))),
    (.58, dict(m=(-.21, -.47, .98), u=(.60, .42, .30), t=(24, 0, 2), c=(2, -2))),                      # sopra
    (.635, dict(m=(-.19, -.43, 1.00), u=(.60, .50, .52), c=(-2, -2))),
    (.68, dict(m=(-.19, -.42, 1.01), u=(.60, .50, .56), c=(-6, -2))),                                  # prova
    (.72, dict(m=(-.24, -.46, .94), u=(.50, .20, .50), t=(16, 0, 2), c=(-12, 10))),                    # e não gosta: a cabeça recua e nega
    (.755, dict(c=(-6, -14), t=(18, 2, -2))), (.79, dict(c=(0, 9))), (.825, dict(c=(6, -3), m=(-.22, -.48, .90), u=(.40, -.20, .40))),
    (.92, dict(m=(-.10, -.52, .86), u=(.18, -.55, -.55), t=(24, 0, 3), c=(14, 0))),
    (1, dict(m=(-.05, -.54, .80), u=(.10, -.36, -.86), t=(26, 0, 4))))

_na_tigela = dict(m=(-.115, -.43, 1.00), u=(.50, -.32, -.80), c=(16, 0), t=(16, 0, 0))
_na_boca = dict(m=(-.16, -.375, 1.055), u=(.72, .50, .46), c=(8, 0), t=(18, 0, 0))
COMER = gesto(                                               # uma colherada, o olhar no lugar vazio, a mão que vai e desiste
    (0, dict(_sentado, **_na_tigela)),
    (.05, dict(m=(-.10, -.46, .985))), (.09, dict(m=(-.13, -.42, 1.03), u=(.62, -.20, -.10))),
    (.15, _na_boca), (.18, dict(c=(4, 0))), (.25, dict(_na_tigela, m=(-.14, -.40, 1.00), t=(12, 0, 0), c=(12, 0))),
    (.36, dict(c=(10, 26), t=(12, 0, 5), l=(.17, -.38, .85))),
    (.43, dict(c=(12, 34))),
    (.54, dict(l=(.38, -.44, .92), t=(16, -3, 12), c=(12, 30))),                                       # quase toca a tigela dela
    (.61, dict(l=(.40, -.45, .91))), (.66, dict(l=(.385, -.43, .915), c=(14, 28))),
    (.77, dict(l=(.17, -.36, .85), t=(16, 0, 2), c=(20, 8))),
    (.86, dict(l=(.14, -.36, .85), c=(24, 0), t=(20, 0, 0), m=(-.13, -.41, 1.00))),
    (1, dict(c=(24, 0), m=(-.115, -.43, 1.00))))


COLCHAO = .70                                                 # altura do corpo deitado na cama do Lio


def acorda(f):
    """Dorme de costas, o sonho sacode, e ele se senta de uma vez, sem ar."""
    t = f * 6.
    treme = suave((t - .5) / .5) * (1 - suave((t - 1.25) / .15))
    s = suave((t - 1.25) / .34)                              # sentar é quase um tranco
    volta = math.exp(-max(0, t - 1.60) * 2.6) * math.sin(max(0, t - 1.60) * 9)
    ar = math.sin(PI2 * max(0, t - 1.5) / 1.05) * (1 - .55 * suave((t - 2.5) / 3)) * s
    p = Pose()
    p.quadril = V((0, .02 * s, COLCHAO + .12 - A['Hips'].z + .004 * ar))
    p.poe('Hips', rot(Y, 5 * treme * onda(t * 2.1)) @ rot(X, -84 + 74 * s + 4 * volta))
    p.tronco(-4 + 30 * s + 5 * volta + 3.2 * ar, 0, 6 * treme * onda(t * 1.7) - 10 * suave((t - 3.2) / .9) * s)
    p.cabeca(6 - 8 * s - 4 * volta - 2.5 * ar, 22 * treme * onda(t * 1.3) - 26 * suave((t - 3.2) / .8), 0)
    q = A['Hips'] + p.quadril
    for lado, sg in (('Left', 1), ('Right', -1)):
        j = (.14 if lado == 'Left' else .05) * s
        p.membro(lado + 'UpperLeg', lado + 'LowerLeg', lado + 'Foot', V((.13 * sg, q.y - .86 + j, COLCHAO + .07)), V((.15 * sg, 0, 1)), Y)
        p.fixa(lado + 'Foot', rot(ZZ, 8 * sg) @ rot(X, -72))
    dorme = {'Left': V((.24, -.10, COLCHAO + .22)), 'Right': V((-.40, -.10, COLCHAO + .06))}
    sobe = suave((t - 1.95) / .5) * s                        # a mão esquerda vai ao peito
    p.fk('UpperChest')
    peito = p.p['UpperChest'] + p.g['UpperChest'] @ V((-.02, -.23, .02))
    e = dorme['Left'].lerp(V((.34, .10, COLCHAO + .04)), s).lerp(peito, sobe)
    d = dorme['Right'].lerp(V((-.36, .12, COLCHAO + .04)), s)
    p.braco('Left', e, V((.8, .5, -.4)))
    p.braco('Right', d, V((-.8, .6, -.2)))
    p.mao('Left', (30, 40, 26), 18)
    p.mao('Right', (20, 26, 16), 14)
    return p.fecha()


# nome: (função, segundos, repete, velocidade em m/s que o ciclo representa)
def lista():
    c = {}
    for n, d in (('andar', ANDAR), ('correr', CORRER), ('disparar', DISPARA), ('agachado_andar', AGACHADO), ('andar_tras', TRAS), ('andar_esquerda', LADO_E), ('andar_direita', LADO_D)):
        c[n] = (locomocao(d), 1., True, V(d.get('dir', (0, -1, 0))) * d['ciclo'])
    c['parado'] = (parado, 4., True, V())
    for n, d in (('solto_andar', ANDAR_S), ('solto_correr', CORRER_S), ('solto_disparar', DISPARA_S)):
        c[n] = (locomocao(d), 1., True, V((0, -1, 0)) * d['ciclo'])
    c['solto_parado'] = (parado_solto, 4., True, V())
    c['bracada'] = (bracada, 4., True, V())
    c['machado_pronto'] = (machado_pronto, 3.2, True, V())
    c['agachado_parado'] = (agachado_parado, 3.6, True, V())
    c['parar'] = (freia, .7, False, V())
    c['virar'] = (vira, .5, False, V())
    for n, fn, seg in (('golpe_1', GOLPE_1, .80), ('golpe_2', GOLPE_2, .80), ('golpe_3', GOLPE_3, 1.0), ('golpe_forte', FORTE, 1.35), ('esquiva', ESQUIVA, .60), ('esquiva_tras', ESQUIVA_TRAS, .55),
                       ('abaixar', ABAIXAR, 2.4), ('alcancar', ALCANCAR, 1.8), ('proteger', PROTEGE, 4.0), ('conjurar', CONJURA, 1.05), ('apanhar', APANHA, .60), ('cair', CAI, 1.8), ('rachar', RACHA, 1.9), ('acender', ACENDER, 5.2), ('cortar', CORTAR, 3.6), ('mexer', MEXER, 9.0), ('comer', COMER, 13.0), ('acordar', acorda, 6.0)):
        c[n] = (fn, seg, False, V())
    return c


# ---------------------------------------------------------------- pano da túnica
NC, NE = 9, 3


def _saia_descanso(arm):
    pts = []
    for i in range(NC):
        bs = [arm.data.bones['Saia%d_%d' % (i, k)] for k in range(NE)]
        pts.append([b.head_local.copy() for b in bs] + [bs[-1].tail_local.copy()])
    return pts


def _afasta(q, a, b, r, fora):
    """Tira q de dentro da cápsula a-b, sempre pelo lado de fora da roupa."""
    ab = b - a
    t = max(0., min(1., (q - a).dot(ab) / ab.length_squared))
    d = q - (a + ab * t)
    if d.length < r:
        f = d.dot(fora)
        return q + fora * (math.sqrt(max(0, f * f - d.length_squared + r * r)) - f)
    return q


def pano(poses, repete, vel, desc, dt):
    """Corrente de pontos por gomo da saia. Devolve, por quadro, as rotações dos ossos Saia*."""
    n = len(poses)
    voltas = max(3, int(3.2 / (n * dt)) + 1) if repete else 1
    seq = [k % n for k in range(n * voltas)] if repete else [0] * 40 + list(range(n))
    comp = [[(desc[i][k + 1] - desc[i][k]).length for k in range(NE)] for i in range(NC)]
    viz = [[(desc[i][k] - desc[(i + 1) % NC][k]).length for k in range(NE + 1)] for i in range(NC)]
    h0 = A['Hips']
    ang = [math.atan2(desc[i][1].x, -desc[i][1].y) for i in range(NC)]      # 0 = frente, + = esquerda

    def molde(j, gh, gp, i, k):
        """Onde o pano quer estar: acompanha o quadril e, na frente, deita sobre a coxa dobrada."""
        base = j['Hips'] + gh @ (desc[i][k] - h0)
        lado = 'Left' if ang[i] > 0 else 'Right'
        frente = (gh.inverted() @ gp[lado] @ V((0, 0, -1))).y * -1         # quanto a coxa sobe para a frente
        c = math.cos(ang[i] - math.copysign(.5, ang[i]))
        w = max(0, c) ** .6 * suave(frente * 1.5) if frente > 0 else max(0, -c) * suave(-frente * 1.5) * .6
        v = desc[i][k] - A[lado + 'UpperLeg']
        lg = math.hypot(v.x, v.y)
        coxa = j[lado + 'UpperLeg'] + gp[lado] @ V((v.x * min(1, .125 / lg), v.y * min(1, .125 / lg), v.z - (.14 * w if frente > 0 else 0)))      # rente à coxa
        return base.lerp(coxa, (0, .95, .85, .45)[k] * w), w

    def presa(p, i, k):
        return p.p['Hips'] + p.g['Hips'] @ (desc[i][k] - h0)
    p0 = poses[0]
    j0 = {o: p0.p[o] for o in ('Hips', 'LeftUpperLeg', 'RightUpperLeg')}
    gp0 = {l: p0.g[l + 'UpperLeg'] for l in ('Left', 'Right')}
    q = [[molde(j0, p0.g['Hips'], gp0, i, k)[0] if k else presa(p0, i, k) for k in range(NE + 1)] for i in range(NC)]
    ant = [[v.copy() for v in l] for l in q]
    sub, saida = 4, []
    vento = -vel * .55
    for passo, idx in enumerate(seq):
        p, prox = poses[idx], poses[(idx + 1) % n if repete else min(idx + 1, n - 1)]
        for sb in range(sub):
            t = sb / sub
            j = {o: p.p[o].lerp(prox.p[o], t) for o in ('LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot', 'Hips')}
            gh = p.g['Hips'].slerp(prox.g['Hips'], t)
            gp = {l: p.g[l + 'UpperLeg'].slerp(prox.g[l + 'UpperLeg'], t) for l in ('Left', 'Right')}
            caps = [(j[l + 'UpperLeg'], j[l + 'LowerLeg'], .128, .098) for l in ('Left', 'Right')] + [(j[l + 'LowerLeg'], j[l + 'Foot'], .098, .086) for l in ('Left', 'Right')]
            h = dt / sub
            sai = []                                         # para onde cada gomo se afasta das coxas
            for i in range(NC):
                n0 = V((math.sin(ang[i]), -math.cos(ang[i]), 0))
                w = molde(j, gh, gp, i, 2)[1]
                sai.append((gh @ n0).lerp(gp['Left' if ang[i] > 0 else 'Right'] @ n0, w).normalized())
            for i in range(NC):
                q[i][0] = j['Hips'] + gh @ (desc[i][0] - h0)
                for k in range(1, NE + 1):
                    v = (q[i][k] - ant[i][k]) * .925
                    onde = q[i][k]
                    ar = (vento + V((.05 * math.sin(passo * .21 + i), 0, 0))) * (1.9 * k / NE)
                    alvo, w = molde(j, gh, gp, i, k)
                    ant[i][k] = onde.copy()
                    q[i][k] = onde + v + (V((0, 0, -9.8)) + ar + (alvo - onde) * (26 + 90 * w)) * h * h
            for _ in range(5):
                for i in range(NC):
                    for k in range(1, NE + 1):
                        d = q[i][k] - q[i][k - 1]
                        q[i][k] = q[i][k - 1] + d * (comp[i][k - 1] / max(d.length, 1e-5))
                    a, b = q[i], q[(i + 1) % NC]
                    for k in range(1, NE + 1):
                        d = b[k] - a[k]
                        e = (d.length - max(viz[i][k] * .72, min(viz[i][k] * 1.18, d.length))) * .5
                        d.normalize()
                        a[k] += d * e
                        b[k] -= d * e
                for a, b, r1, r2 in caps:
                    for i in range(NC):
                        for k in range(1, NE + 1):
                            r = r1 + (r2 - r1) * .5
                            q[i][k] = _afasta(q[i][k], a, b, r, sai[i])
                            for w in (.5,):                             # meio do gomo e meio entre gomos
                                m = q[i][k].lerp(q[i][k - 1], w)
                                e = _afasta(m, a, b, r, sai[i]) - m
                                q[i][k] += e * 1.1
                                o = (i + 1) % NC
                                m = q[i][k].lerp(q[o][k], .5)
                                e = _afasta(m, a, b, r * .96, (sai[i] + sai[o]).normalized()) - m
                                q[i][k] += e * .9
                                q[o][k] += e * .9
                for i in range(NC):
                    for k in range(1, NE + 1):
                        q[i][k].z = max(q[i][k].z, .05)
        if passo >= len(seq) - n:
            saida.append([[v.copy() for v in l] for l in q])
    res = []
    for f, l in enumerate(saida):
        gh, r = poses[f].g['Hips'], {}
        for i in range(NC):
            pai = gh
            for k in range(NE):
                d0 = (desc[i][k + 1] - desc[i][k]).normalized()
                d1 = (l[i][k + 1] - l[i][k]).normalized()
                g = (pai @ d0).rotation_difference(d1) @ pai
                r['Saia%d_%d' % (i, k)] = pai.inverted() @ g
                pai = g
        res.append(r)
    return res


# ---------------------------------------------------------------- grava as ações
def grava_acao(arm, nome, poses, saias, n, base):
    """Uma lista de poses (e de ossos de pano) vira uma ação com chaves lineares."""
    ac = bpy.data.actions.new(nome)
    ac.use_fake_user = True
    arm.animation_data.action = ac
    ac.use_frame_range, ac.frame_start, ac.frame_end = True, 0, n
    chaves = {}
    for k in range(n + 1):
        p, sa = poses[k % len(poses)], saias[k % len(poses)]
        for o, q in list(p.r.items()) + list(sa.items()):
            bq = base[o].inverted() @ q @ base[o]
            l = chaves.setdefault(('pose.bones["%s"].rotation_quaternion' % o, 4, o), [])
            if l and l[-1].dot(bq) < 0:
                bq = -bq
            l.append(bq)
        chaves.setdefault(('pose.bones["Hips"].location', 3, 'Hips'), []).append(base['Hips'].inverted() @ p.quadril)
    slot = ac.slots.new('OBJECT', arm.name)
    arm.animation_data.action_slot = slot
    saco = ac.layers.new('Base').strips.new(type='KEYFRAME').channelbag(slot, ensure=True)
    for (dp, dim, o), vs in chaves.items():
        for e in range(dim):
            fc = saco.fcurves.new(dp, index=e)
            fc.keyframe_points.add(len(vs))
            fc.keyframe_points.foreach_set('co', [x for k, v in enumerate(vs) for x in (k, v[e])])
            fc.keyframe_points.foreach_set('interpolation', [1] * len(vs))
            fc.update()
    print('animação %s: %d quadros' % (nome, n))


def cria(arm, so=None):
    desc = _saia_descanso(arm)
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    arm.animation_data_create()
    sc = bpy.context.scene
    sc.render.fps = QPS
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for nome, (fn, seg, repete, vel) in lista().items():
        if so and nome not in so:
            continue
        n = int(round(seg * QPS))
        poses = [fn(k / n) for k in range(n if repete else n + 1)]
        saias = pano(poses, repete, vel, desc, 1 / QPS)
        grava_acao(arm, nome, poses, saias, n, base)
