"""Gestos do Lio que só a história usa: a lança, o acampamento e o primeiro fogo no templo.

`livre(...)` descreve as duas mãos vazias: L/R = onde fica cada mão, Lf/Rf = para onde vão os dedos,
Lp/Rp = para onde olha a palma, Lc/Rc = quanto os dedos fecham (0 aberta, 1 punho).
"""
import math

from mathutils import Vector as V

import lio_animacao as G
from lio_animacao import GUARDA, PUNHO, Pose, gesto, onda, rot, suave, X, Y, ZZ

CALMO = dict(q=(0, 0, -.03), h=(0, 2, 0), t=(4, 0, 0), c=(0, 0), e=(-.05, -.02, 0, 0), d=(.05, .04, 0, 0),
             L=(.235, -.14, .86), Lf=(.05, -.25, -1), Lp=(-1, .1, 0), Lc=.32, R=(-.235, -.14, .86), Rf=(-.05, -.25, -1), Rp=(1, .1, 0), Rc=.32)


def mao(p, lado, alvo, dedos, palma, fecha):
    s = 1 if lado == 'Left' else -1
    esp = (lambda v: V((-v.x, v.y, v.z))) if lado == 'Left' else (lambda v: V(v))
    f, n = V(dedos).normalized(), V(palma)
    n = (n - f * n.dot(f)).normalized()
    p.braco(lado, V(alvo), V((.75 * s, .55, -.65)))
    p.fixa(lado + 'Hand', G.gira(esp(G.F0), esp(G.N0), f, n))
    p.mao(lado, tuple(a + (b - a) * fecha for a, b in zip((4, 6, 4), PUNHO)), 6 + 28 * fecha)


def livre(*chaves):
    ks, k = [], dict(CALMO)
    for t, m in chaves:
        k = {**k, **m}
        ks.append((t, dict(k)))

    def pose(f):
        k = G._catmull(ks, f)
        p = Pose()
        p.quadril = V(k['q'])
        p.poe('Hips', rot(ZZ, k['h'][0]) @ rot(Y, k['h'][2]) @ rot(X, k['h'][1]))
        p.tronco(*k['t'])
        p.cabeca(*k['c'])
        for lado, n in (('Left', 'e'), ('Right', 'd')):
            x, y, z, a = k[n]
            p.perna(lado, V((x, y, max(0, z))), a, 12)
        for lado, n in (('Left', 'L'), ('Right', 'R')):
            mao(p, lado, k[n], k[n + 'f'], k[n + 'p'], max(0, min(1, k[n + 'c'])))
        return p.fecha()
    return pose


# ---------------------------------------------------------------- a lança
def mira_lanca(f):
    """Lança erguida ao lado da orelha, o braço esquerdo medindo a distância. O jogo usa só os braços deste ciclo."""
    r, l = onda(f), onda(f, .3)
    return gesto((0, dict(q=(0, .06, -.10 + .004 * r), h=(16, 0, 0), t=(-4, 0, 18), c=(2, -28), e=(-.02, -.26, 0, 0), d=(0, .24, 0, 6), j=0, k=1,
                          l=(.13, -.60, 1.40 + .008 * r), m=(-.33, .17 + .010 * l, 1.60 + .006 * r), u=(.10, -1, -.05 + .02 * l))), (1, {}))(0)


ARREMESSO = gesto(                                           # recua, gira o quadril e solta à altura da cabeça
    (0, dict(q=(0, .06, -.10), h=(16, 0, 0), t=(-4, 0, 18), c=(2, -28), e=(-.02, -.26, 0, 0), d=(0, .24, 0, 6), j=0, k=1, l=(.13, -.60, 1.40), m=(-.33, .17, 1.60), u=(.10, -1, -.05))),
    (.24, dict(q=(0, .14, -.14), h=(24, -6, 0), t=(-10, 0, 26), c=(4, -40), d=(0, .28, 0, 10), m=(-.36, .32, 1.56), u=(.10, -1, .04), l=(.10, -.62, 1.46))),
    (.42, dict(q=(0, -.14, -.16), h=(-6, 10, 0), t=(10, 0, -12), c=(-10, 12), e=(-.02, -.56, 0, 0), d=(0, .24, 0, 44), m=(-.22, -.46, 1.62), u=(.05, -1, -.02), l=(.26, -.22, 1.16), k=.8)),
    (.56, dict(q=(0, -.22, -.22), h=(-22, 22, 0), t=(26, -4, -30), c=(-28, 30), d=(0, .30, .02, 62), m=(.02, -.60, .98), u=(.5, -.7, -.6), l=(.34, .02, .98), k=.6)),
    (.74, dict(q=(0, -.20, -.20), t=(24, -4, -28), m=(.06, -.52, .86))),
    (1, dict(GUARDA, k=0)))

_talha = dict(q=(0, .06, -.46), h=(4, 16, 0), t=(30, 0, 4), c=(18, 2), e=(-.02, -.26, 0, 0), d=(.02, .22, 0, 56), j=0, k=1, l=(.16, -.34, .74), m=(-.10, -.40, .78), u=(.72, -.52, -.16))
_LASCAS = []
for _i, _f in enumerate((.20, .36, .52, .68)):               # quatro lascas para longe do corpo
    _LASCAS += [(_f, dict(m=(-.06, -.36, .78), u=(.72, -.52, -.10))), (_f + .055, dict(m=(-.17, -.56, .69), u=(.70, -.60, -.24), t=(32, 0, 0))), (_f + .105, dict(m=(-.14, -.48, .75), t=(30, 0, 4)))]
TALHAR = gesto((0, G._calmo), (.13, _talha), *_LASCAS, (.86, dict(m=(-.18, -.40, .84), l=(.12, -.44, .92), u=(.30, -.40, .70), c=(8, 0), t=(24, 0, 0))), (1, G._calmo))

# ---------------------------------------------------------------- diante da fogueira. Tronco a 40 cm do chão
_no_tronco = dict(q=(0, .06, -.50), h=(0, 2, 0), t=(15, 0, 0), c=(6, 0), e=(-.05, -.42, 0, 0), d=(.06, -.34, 0, 0), L=(.13, -.46, .58), Lf=(-.35, -.75, -.40), Lp=(-.35, .10, -1), Lc=.30,
                  R=(-.15, -.44, .60), Rf=(.35, -.70, -.45), Rp=(.35, .10, -1), Rc=.36)


# o cajado por cima do ombro direito até as costas; a posição final é a de `CajadoCostas` (scripts/player/cajado_costas.gd)
_costas_u = V((-.477, -.10, .873))
_costas_m = G.A['UpperChest'] + V((.02, .235, .02)) + _costas_u * .40
GUARDAR = gesto(
    (0, G._calmo),
    (.22, dict(m=(-.50, -.20, 1.28), u=(-.16, -.36, .92), t=(0, -2, -8), c=(-1, 2), P=(-.9, .35, -.35))),
    (.40, dict(m=(-.47, .06, 1.62), u=(-.28, -.34, .86), P=(-1, .1, -.1), t=(0, -4, -14), c=(0, -10))),
    (.54, dict(m=tuple(_costas_m), u=tuple(_costas_u), P=(-.9, -.35, .30), t=(2, -3, -10), c=(2, -8))),
    (.72, dict(m=tuple(_costas_m - _costas_u * .03), t=(2, -2, -8))),
    (.86, dict(m=(-.46, -.10, 1.50), u=(-.35, -.10, .90), P=(-1, .1, -.2), t=(0, -2, -5), c=(0, 0))),
    (1, dict(G._calmo, P=(-.7, .55, -.55))))


# no meio da luta: o cajado sai das costas por cima do ombro e já desce batendo
SAQUE = gesto(
    (0, dict(q=(0, .02, -.10), h=(-16, 4, 0), t=(0, -3, -20), c=(-2, 26), e=(-.02, -.24, 0, 0), d=(-.02, .24, 0, 10), b=(60, 16, 70), m=tuple(_costas_m), u=tuple(_costas_u), P=(-.9, -.35, .30), g=-6)),
    (.18, dict(m=tuple(_costas_m + V((.0, .02, .16))), t=(-6, -2, -24), q=(-.02, .06, -.06), b=(84, 14, 50))),
    (.36, dict(q=(0, .0, .0), h=(-6, -4, 0), t=(-14, 0, -10), c=(6, 12), e=(-.02, -.44, .10, 0), d=(0, .22, .02, 24), m=(-.16, -.06, 1.88), u=(-.14, .50, .85), P=(-.8, .3, .2), b=(60, 30, 40))),
    (.52, dict(q=(.02, -.22, -.30), h=(14, 16, 0), t=(30, -3, 18), c=(-22, -10), e=(-.02, -.68, 0, 0), d=(0, .28, 0, 52), m=(.02, -.70, .92), u=(.12, -.96, -.22), P=(-.7, .55, -.55), b=(-30, 44, 40))),
    (.68, dict(q=(.02, -.22, -.31), m=(.04, -.66, .84), u=(.16, -.92, -.34))),
    (1, dict(GUARDA)))


def sentado_fogo(f):
    """Sentado diante do fogo, costas firmes, os antebraços nos joelhos."""
    r, l = onda(f), onda(f, .3)
    return livre((0, dict(_no_tronco, t=(15 + 1.4 * r, 0, 2 * l), c=(8 - r, 5 * l), L=(.13, -.46 + .006 * l, .58 + .004 * r), R=(-.15, -.44, .60 + .005 * r))), (1, {}))(0)


_espeto = dict(m=(-.17, -.50, .66), u=(.10, -.95, .22), j=0, k=1, l=(.17, -.40, .60))


def assa(f):
    """Gira o espeto sobre o fogo, sentado no tronco."""
    r, l = onda(f), onda(f, .3)
    g = gesto((0, dict(q=(0, .06, -.50), h=(0, 4, 0), t=(26 + r, 0, -2), c=(12, 4 * l), e=(-.05, -.42, 0, 0), d=(.06, -.34, 0, 0), s=(28 * onda(f * 2), 0), **dict(_espeto, m=(-.17, -.50 + .004 * l, .66 + .006 * r)))), (1, {}))
    return g(0)


COME_CARNE = gesto(                                          # duas mordidas, o olhar perdido no fogo
    (0, dict(q=(0, .06, -.50), h=(0, 4, 0), t=(26, 0, -2), c=(12, 0), e=(-.05, -.42, 0, 0), d=(.06, -.34, 0, 0), **_espeto)),
    (.12, dict(m=(-.15, -.34, 1.00), u=(.55, -.40, .55), t=(18, 0, 0), c=(10, -4), l=(.12, -.30, .96))),
    (.20, dict(m=(-.09, -.255, 1.09), u=(.85, -.20, .40), c=(14, -2), t=(22, 0, 0), l=(.06, -.24, 1.05))), (.25, dict(c=(4, 8), m=(-.13, -.29, 1.04), l=(.11, -.28, 1.00))),
    (.42, dict(m=(-.16, -.38, .88), c=(12, 4), t=(24, 0, 0), l=(.14, -.38, .84))), (.52, dict(c=(10, -6))),
    (.62, dict(m=(-.09, -.255, 1.09), u=(.85, -.20, .40), c=(14, -2), t=(22, 0, 0), l=(.06, -.24, 1.05))), (.67, dict(c=(4, 8), m=(-.13, -.29, 1.04))),
    (.84, dict(m=(-.16, -.42, .80), c=(16, 0), t=(26, 0, 0), l=(.15, -.40, .72))), (1, _espeto))

# ---------------------------------------------------------------- o primeiro fogo
_PEITO = dict(L=(.02, -.185, 1.27), Lf=(-1, -.10, .18), Lp=(0, 1, 0), Lc=.06, t=(2, 0, 0), c=(16, 0))
_JUNTO = dict(R=(-.045, -.205, 1.24), Rf=(1, -.10, .16), Rp=(0, 1, 0), Rc=.06)
_BOLA = dict(L=(.115, -.40, 1.17), Lf=(-.12, -.62, .75), Lp=(-1, .15, -.1), Lc=.20, R=(-.115, -.40, 1.17), Rf=(.12, -.62, .75), Rp=(1, .15, -.1), Rc=.20)
_LARGA = dict(L=(.27, -.42, 1.20), Lf=(-.05, -.62, .78), Lp=(-1, .10, .05), Lc=.10, R=(-.27, -.42, 1.20), Rf=(.05, -.62, .78), Rp=(1, .10, .05), Rc=.10)
_PALMA = dict(L=(.075, -.63, 1.33), Lf=(-.18, -.15, 1), Lp=(0, -1, .05), Lc=.0, R=(-.075, -.63, 1.33), Rf=(.18, -.15, 1), Rp=(0, -1, .05), Rc=.0)

FOGO_PEITO = livre(                                          # primeiro gesto: a mão no peito, a respiração acalma
    (0, {}), (.30, dict(_PEITO, c=(20, 0), t=(4, 0, 0), q=(0, .02, -.04))), (.52, dict(t=(-3, 0, 0), c=(8, 0), q=(0, .02, -.02))), (.74, dict(t=(3, 0, 0), c=(16, 0), q=(0, .02, -.04))), (1, CALMO))
FOGO_CIRCULO = livre(                                        # segundo: as mãos abrem em volta de um círculo que não se vê
    (0, {}), (.24, dict(_BOLA, t=(8, 0, 0), c=(12, 0), q=(0, .02, -.06), e=(-.02, -.16, 0, 0), d=(0, .14, 0, 0))), (.50, dict(_LARGA, t=(4, 0, 0), c=(6, 0))),
    (.76, dict(_LARGA, L=(.25, -.42, 1.23), R=(-.25, -.42, 1.17))), (1, CALMO))
FOGO_PALMA = livre(                                          # terceiro: fecha o círculo e o empurra para fora do corpo
    (0, {}), (.26, dict(_BOLA, L=(.10, -.26, 1.16), R=(-.10, -.26, 1.16), q=(0, .10, -.10), h=(0, -4, 0), t=(-2, 0, 0), c=(6, 0), e=(-.02, -.10, 0, 0), d=(0, .30, 0, 0))),
    (.42, dict(_PALMA, q=(0, -.14, -.16), h=(0, 10, 0), t=(16, 0, 0), c=(-14, 0), e=(-.02, -.50, 0, 0), d=(0, .30, 0, 34))), (.72, dict(_PALMA, t=(18, 0, 0), q=(0, -.15, -.17))), (1, dict(CALMO, e=(-.03, -.20, 0, 0))))
FEITICO = livre(                                             # os três em seguida, como nos murais
    (0, {}), (.14, dict(_PEITO, **_JUNTO, q=(0, .02, -.04))), (.26, dict(c=(8, 0), t=(-3, 0, 0))),
    (.38, dict(_BOLA, t=(8, 0, 0), c=(10, 0), q=(0, .04, -.08), e=(-.02, -.18, 0, 0), d=(0, .18, 0, 0))), (.52, dict(_LARGA, t=(2, 0, 0), c=(4, 0), q=(0, .05, -.08))),
    (.62, dict(_BOLA, L=(.10, -.25, 1.16), R=(-.10, -.25, 1.16), q=(0, .11, -.12), h=(0, -5, 0), t=(-4, 0, 0), c=(6, 0), d=(0, .32, 0, 0))),
    (.70, dict(_PALMA, q=(0, -.16, -.18), h=(0, 11, 0), t=(17, 0, 0), c=(-15, 0), e=(-.02, -.54, 0, 0), d=(0, .30, 0, 36))), (.88, dict(_PALMA, t=(19, 0, 0), q=(0, -.17, -.19))),
    (1, dict(CALMO, e=(-.03, -.22, 0, 0), d=(.03, .16, 0, 0), q=(0, 0, -.05))))
QUEIMOU = livre(                                             # nada aconteceu: sacode as mãos e olha para as palmas
    (0, dict(e=(-.03, -.22, 0, 0), d=(.03, .16, 0, 0))), (.16, dict(L=(.30, -.30, .98), Lf=(.4, -.5, -.6), Lc=.1, R=(-.30, -.30, .98), Rf=(-.4, -.5, -.6), Rc=.1, c=(14, 0), t=(8, 0, 0))),
    (.24, dict(L=(.27, -.34, 1.06), R=(-.27, -.34, 1.06))), (.32, dict(L=(.31, -.28, .96), R=(-.31, -.28, .96))),
    (.52, dict(L=(.11, -.36, 1.12), Lf=(-.35, -.80, .35), Lp=(-.05, .45, 1), Lc=.25, R=(-.11, -.36, 1.12), Rf=(.35, -.80, .35), Rp=(.05, .45, 1), Rc=.25, c=(30, 0), t=(12, 0, 0))),
    (.78, dict(c=(32, 5))), (1, CALMO))
ABAFA = livre(                                               # bate com o casaco nas chamas: quatro golpes de mão aberta
    (0, {}), *[(t, dict(m)) for t, m in (
        (.12, dict(q=(0, -.06, -.12), t=(16, 0, -10), c=(-8, 10), e=(-.02, -.34, 0, 0), d=(0, .20, 0, 20), R=(-.30, -.40, 1.52), Rf=(.1, -.5, .8), Rp=(.3, -1, -.3), Rc=.1, L=(.26, -.46, 1.10), Lf=(0, -.7, .6), Lp=(-.3, -1, 0), Lc=.1)),
        (.21, dict(t=(24, 0, 14), R=(-.10, -.62, 1.08), Rf=(.1, -.9, .0), L=(.34, -.32, 1.46), Lf=(-.1, -.5, .8), Lp=(-.3, -1, -.3))),
        (.32, dict(t=(24, 0, -14), L=(.10, -.62, 1.06), Lf=(-.1, -.9, .0), R=(-.34, -.32, 1.48), Rf=(.1, -.5, .8))),
        (.43, dict(t=(26, 0, 14), R=(-.08, -.62, .98), Rf=(.1, -.9, -.1), L=(.34, -.32, 1.44), Lf=(-.1, -.5, .8))),
        (.54, dict(t=(28, 0, -14), L=(.08, -.62, .94), Lf=(-.1, -.9, -.1), R=(-.32, -.32, 1.36), Rf=(.1, -.5, .8))),
        (.66, dict(t=(30, 0, 6), R=(-.08, -.60, .88), Rf=(.1, -.8, -.4), L=(.22, -.44, .96))))], (1, CALMO))


def lista():
    c = {'lanca_mira': (mira_lanca, 3.4, True, V()), 'sentado_fogo': (sentado_fogo, 4.6, True, V()), 'assa': (assa, 5.0, True, V())}
    for n, fn, seg in (('arremesso', ARREMESSO, .95), ('talhar', TALHAR, 5.2), ('come_carne', COME_CARNE, 9.0), ('fogo_peito', FOGO_PEITO, 2.2), ('fogo_circulo', FOGO_CIRCULO, 2.0), ('fogo_palma', FOGO_PALMA, 1.5),
                       ('guardar', GUARDAR, .95), ('puxar', lambda f: GUARDAR(1 - f), .80), ('saque', SAQUE, .72), ('feitico', FEITICO, 4.2), ('queimou', QUEIMOU, 3.0), ('abafa', ABAFA, 2.6)):
        c[n] = (fn, seg, False, V())
    return c
