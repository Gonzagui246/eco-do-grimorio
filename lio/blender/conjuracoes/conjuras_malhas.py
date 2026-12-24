"""Peso, Travessia, Voz e o especial: anéis, selos, fitas, pedras, água e ondas de som, animados no Blender. O Godot só toca.

Uso (python com bpy):  python conjuras_malhas.py [peso_mao cheia_onda ...]      sem nomes, grava todas em assets/conjuracoes/
As regras dos nomes e dos comandos Ctl_ são as de chama_malhas.py; aqui entram ainda Agua_ e Gota_ (água), Onda_ (ar que o som empurra) e Asa_ (fitas das asas).
Eixos do Blender: frente do Lio = -Y, para cima = +Z. Os instantes das peças da mão são os de lio_conjuras.py.
"""
import math
import random
import sys

import bpy
from mathutils import Quaternion, Vector as V, noise

import chama_malhas as M
from chama_malhas import PI2, QPS, anel, anima, comando, comeca, faixa, malha, salta, sobe, suave

EIXO = {'x': V((1, 0, 0)), 'y': V((0, 1, 0)), 'z': V((0, 0, 1))}
DEITA = Quaternion((1, 0, 0), math.pi / 2)                  # anel() nasce em pé, no plano XZ; assim ele deita no chão
UV4 = [(0, 0), (1, 0), (1, 1), (0, 1)]
NADA = .0005


def gira(eixo, a):
    return Quaternion(EIXO.get(eixo, eixo), a)


def sai(t, k):
    return 1 - math.exp(-max(0., t) * k)


def selo(nome, fn, dura, deitado=True, cor=(0, 0, 0, 1)):
    v = [(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)] if deitado else [(-.5, 0, -.5), (.5, 0, -.5), (.5, 0, .5), (-.5, 0, .5)]
    o = malha(nome, v, UV4, [(0, 1, 2, 3)], cor)
    anima(o, fn, dura)


def fita(nome, ps, larg, fn, dura, atraso=0., sorte=.5, vira=V((0, -1, .15)), perfil=lambda x: .25 + .75 * math.sin(math.pi * x) ** .7):
    """Tira de luz por uma lista de pontos. vira = de onde ela costuma ser vista: a largura fica de frente para lá."""
    n = len(ps)
    ls = []
    for i in range(n):
        f = (ps[min(n - 1, i + 1)] - ps[max(0, i - 1)]).normalized().cross(vira(ps[i]) if callable(vira) else vira)
        ls.append(f.normalized() if f.length > .05 else (ls[-1] if ls else V((1, 0, 0))))
        if i and ls[i].dot(ls[i - 1]) < 0:
            ls[i] = -ls[i]
    for _ in range(3):
        ls = [(ls[max(0, i - 1)] + ls[i] * 2 + ls[min(n - 1, i + 1)]).normalized() for i in range(n)]
    o = faixa(nome, ps, [larg * perfil(i / (n - 1)) for i in range(n)], ls, cor=(atraso, sorte, 0, 1))
    anima(o, fn, dura)
    return o


def rocha(nome, sem, lascas=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=lascas, radius=1)
    o = bpy.context.object
    o.name = nome
    s = V((sem * 3.7, sem * 1.3, 0))
    for v in o.data.vertices:
        v.co *= .72 + .55 * noise.noise(v.co * 1.1 + s) + .22 * noise.noise(v.co * 2.7 + s)
    o.data.shade_flat()
    o.rotation_mode = 'QUATERNION'
    return o


def queda(p, v, g, eixo, w, tam, dura, de=0., quica=.30):
    """Voa, bate no chão, quica e rola: (lugar, giro) por quadro a partir do instante `de`."""
    linha = []
    for q in range(round(dura * QPS) + 1):
        linha.append((p.copy(), g.copy()))
        if q / QPS < de:
            continue
        for _ in range(8):
            h = 1 / QPS / 8
            v = V((v.x, v.y, v.z - 9.8 * h))
            p = p + v * h
            g = Quaternion(eixo, w * h) @ g
            if p.z < tam * .6 and v.z < 0:
                p.z = tam * .6
                v = V((v.x * .5, v.y * .5, -v.z * quica if v.z < -.6 else 0))
                w *= .5
    return linha


def na(linha, t):
    return linha[max(0, min(len(linha) - 1, round(t * QPS)))]


# ================================================================ PESO
def peso_mao():
    """A mão que ergue o que não se vê: anéis que pesam, fios de luz que esticam até o chão e pedrinhas que perderam o peso."""
    dura, NASCE, SOLTA = 3.7, .62, 2.14
    r = random.Random(4)
    some = lambda t: 1 - sobe(t, SOLTA - .04, SOLTA + .04)
    for i in range(4):
        a = .13 + .035 * i
        o = anel('Anel_%d' % i, a, a * r.uniform(.9, 1.), .030, em_pe=.8, n=112, cor=(r.random(), r.random(), 0, 1))
        s, fase, t0 = (1 if i % 2 else -1), r.uniform(0, PI2), NASCE + .10 * i
        anima(o, lambda t, s=s, fase=fase, t0=t0, i=i: (V((0, 0, -.055 * i + .03 + .03 * math.sin(t * 2.2 + fase))), gira('z', s * (1.1 * t + 2.2 * sobe(t, 1.6, SOLTA))) @ gira('x', .22 * math.sin(t * 1.7 + fase)) @ gira('y', .22 * math.cos(t * 1.4 + fase)) @ DEITA,
              max(NADA, salta((t - t0) / .4) * some(t))), dura)
    for i in range(5):
        a = r.uniform(.10, .27)
        o = anel('Fio_%d' % i, a, a * r.uniform(.6, 1.), .0065, n=96, cor=(r.random(), r.random(), 0, 1))
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), .8)).normalized()
        anima(o, lambda t, e=e, t0=NASCE + .06 * i, s=r.choice((-1, 1)) * r.uniform(.8, 1.6): (V((0, 0, .02)), Quaternion(e, s * t) @ DEITA, max(NADA, salta((t - t0) / .35) * some(t))), dura)
    selo('Selo_mao', lambda t: (V((0, 0, -.12)), gira('z', -.9 * t), max(NADA, .42 * salta((t - NASCE) / .45) * some(t))), dura)
    for i in range(9):                                       # o peso: fios que pendem da mão até o chão e se retesam
        a, rr = PI2 * i / 9 + r.uniform(-.2, .2), r.uniform(.05, .24)
        ps = []
        for k in range(60):
            x = k / 59
            w = noise.noise_vector(V((x * 2.6, i * 2.7, 0))) * .07 * math.sin(math.pi * x)
            ps.append(V((math.cos(a) * rr * (.35 + 1.3 * x), math.sin(a) * rr * (.35 + 1.3 * x), -.10 - 1.05 * x)) + w)
        fita('Fita_cai%d' % i, ps, r.uniform(.008, .017), lambda t: (V(), Quaternion(), (1 - .45 * sobe(t, 1.0, 1.8),) * 2 + (1,)), dura, .05 * i, r.random())
    for i in range(6):
        ps = [V((math.cos(a) * rr, math.sin(a) * rr, .30 * x - .12)) for x in (k / 59 for k in range(60)) for a, rr in ((PI2 * (i / 6 + 1.3 * x), .06 + .15 * math.sin(math.pi * x)),)]
        fita('Fita_sobe%d' % i, ps, .010, lambda t: (V(), gira('z', .8 * t), 1), dura, .04 * i, r.random())
    for i in range(16):
        o = rocha('Pedra_%d' % i, i, 1)
        a, rr, tam, w = r.uniform(0, PI2), r.uniform(.10, .34), r.uniform(.006, .021), r.uniform(1, 4)
        t0, z = NASCE + r.uniform(0, .5), r.uniform(-.12, .24)
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        anima(o, lambda t, a=a, rr=rr, tam=tam, w=w, t0=t0, z=z, e=e: (V((math.cos(a + .9 * t) * rr, math.sin(a + .9 * t) * rr, z - .85 * (1 - sai(t - t0, 3.2)) - 14 * max(0, t - SOLTA) ** 2)), Quaternion(e, w * t),
              max(NADA, tam * sobe(t, t0, t0 + .15) * (1 - sobe(t, SOLTA + .12, SOLTA + .25)))), dura)
    for i, (tam, d) in enumerate(((.95, .45), (1.7, .60), (2.6, .75))):
        o = anel('Anel_tiro%d' % i, 1., 1., .09, em_pe=.55, n=96, cor=(.3 * i, r.random(), 0, 1))
        t0 = SOLTA + .02 + .03 * i
        anima(o, lambda t, tam=tam, d=d, t0=t0, s=(1 if i % 2 else -1): (V((0, 0, -.10 - .28 * sai(t - t0, 9))), gira('z', s * 1.5 * t) @ DEITA, max(NADA, tam * .5 * sai(t - t0, 8) if t < t0 + d else NADA)), dura)
    pulsa = lambda t: 1 + .10 * math.sin(t * 17) * math.sin(t * 6.1)
    comando('luz', lambda t: 1.0 * sobe(t, NASCE - .05, 1.2) * pulsa(t) * (1 - sobe(t, SOLTA, SOLTA + .3)) + 2.2 * math.exp(-max(0, t - SOLTA) * 7) * (t >= SOLTA), dura)
    comando('aneis', lambda t: sobe(t, NASCE, NASCE + .3) * (1 + .9 * sobe(t, 1.6, SOLTA)) * some(t), dura)
    comando('tiro', lambda t: (t >= SOLTA) * math.exp(-max(0, t - SOLTA) * 4.2) * 1.5, dura)
    comando('fita_ponta', lambda t: 1.6 * sobe(t, NASCE, 1.5), dura)
    comando('fita_cauda', lambda t: 1.7 * sobe(t, 1.75, SOLTA + .02), dura)
    comando('po', lambda t: sobe(t, NASCE, 1.0) * (1 - sobe(t, SOLTA - .05, SOLTA)), dura)


def _celulas(r, n, raio):
    """O chão partido: polígonos de Voronoi dentro de um círculo."""
    cs = []
    while len(cs) < n:
        a, d = r.uniform(0, PI2), raio * math.sqrt(r.random())
        p = V((math.cos(a) * d, math.sin(a) * d))
        if all((p - q).length > raio * .82 / math.sqrt(n) * 1.25 for q in cs):
            cs.append(p)
    borda = [V((math.cos(PI2 * i / 28) * raio * (1 + .07 * math.sin(i * 2.9)), math.sin(PI2 * i / 28) * raio * (1 + .07 * math.sin(i * 2.9)))) for i in range(28)]
    for c in cs:
        pol = borda
        for o in cs:
            if o is c:
                continue
            m, d = (c + o) / 2, (o - c).normalized()
            novo = []
            for i, p in enumerate(pol):
                q = pol[(i + 1) % len(pol)]
                a, b = (p - m).dot(d), (q - m).dot(d)
                if a <= 0:
                    novo.append(p)
                if a * b < 0:
                    novo.append(p + (q - p) * (a / (a - b)))
            pol = novo
        yield c, pol


def _racha(pol, grao=.16):
    """Quebra as beiradas retas da placa em dentes de pedra."""
    sai_ = []
    for i, p in enumerate(pol):
        q = pol[(i + 1) % len(pol)]
        n = max(1, int((q - p).length / grao))
        for k in range(n):
            s = p + (q - p) * (k / n)
            w = noise.noise_vector(V((s.x * 3.1, s.y * 3.1, .7)))
            sai_.append(s + V((w.x, w.y)) * .075)
    return sai_


def peso_campo():
    """O círculo onde o chão larga o que segurava. Sobe (0 a 1,36 s), para no ar e desaba. Raio de 3,9 m; o Godot aumenta conforme o nível."""
    dura, CAI, R = 4.6, 1.36, 3.9
    r = random.Random(17)
    ergue = lambda t, k=2.6: (1 - (1 - min(1, max(0, t / CAI))) ** k)
    cai = lambda t: min(1., max(0., (t - CAI) / .13)) ** 2
    some = lambda t, a=2.6, b=3.6: 1 - sobe(t, a, b)
    selo('Selo_chao', lambda t: (V((0, 0, .05)), gira('z', .35 * t + .8 * sai(t - CAI, 5)), max(NADA, 2 * R * (.15 + .85 * sai(t, 7)) * (1 + .22 * sai(t - CAI, 9)))), dura)
    selo('Selo_ceu', lambda t: (V((0, 0, 4.4 * ergue(t) * (1 - cai(t)) + .09)), gira('z', -.7 * t), max(NADA, 2 * R * (.25 + .40 * sai(t - .1, 4)) * (1 + .5 * cai(t)))), dura, cor=(.4, 0, 0, 1))
    for i in range(5):                                       # o cilindro de letras que sobe em andares e despenca
        z = .25 + .92 * i
        o = anel('Anel_%d' % i, 1, 1, .058 if i % 2 == 0 else .036, em_pe=1., n=160, cor=(.2 * i, r.random(), 0, 1))
        anima(o, lambda t, z=z, i=i, s=(1 if i % 2 else -1): (V((0, 0, .06 + z * ergue(t - .05 * i, 3) * (1 - cai(t)))), gira('z', s * (.5 * t + 1.2 * sai(t - CAI, 3))) @ DEITA,
              max(NADA, R * (1.02 - .055 * i) * sai(t - .04 * i, 9) * (1 + (.25 + .16 * i) * sai(t - CAI - .1, 6)))), dura)
    for i in range(30):                                      # o que puxa para cima: fios de luz do chão ao alto; na queda a luz desce por eles
        a, d, alto = r.uniform(0, PI2), R * math.sqrt(r.uniform(.03, .95)), r.uniform(1.6, 4.4)
        ps = []
        for k in range(64):
            x = k / 63
            w = noise.noise_vector(V((x * 2.2, i * 3.3, 0))) * .28 * x
            g = .5 * x
            ps.append(V((math.cos(a + g) * d * (1 - .18 * x), math.sin(a + g) * d * (1 - .18 * x), alto * x + .02)) + w)
        fita('Fita_%d' % i, ps, r.uniform(.022, .060), lambda t: (V(), gira('z', .28 * t), (1, 1, max(.02, 1 - .6 * cai(t)))), dura, r.uniform(0, .4), r.random())
    # as placas do chão, com a fenda acesa por baixo
    for i, (c, pol) in enumerate(_celulas(r, 19, R * .86)):
        beira = _racha(pol)
        n = len(beira)
        fundo = r.uniform(.20, .42)
        vs, meio = [], V((c.x, c.y, 0))
        for p in beira:                                      # a de cima, a cintura e a ponta de baixo, que afina
            vs.append(V((p.x - c.x, p.y - c.y, 0)) * .965)
        for p in beira:
            w = noise.noise(V((p.x * 4, p.y * 4, i)))
            vs.append(V((p.x - c.x, p.y - c.y, 0)) * (.90 + .10 * w) + V((0, 0, -fundo * (.45 + .25 * w))))
        for p in beira:
            w = noise.noise(V((p.x * 3, p.y * 3, i + 9)))
            vs.append(V((p.x - c.x, p.y - c.y, 0)) * (.45 + .20 * w) + V((0, 0, -fundo * (1. + .35 * w))))
        topo, base = len(vs), len(vs) + 1
        vs += [V((0, 0, .025)), V((0, 0, -fundo * 1.25))]
        fs = []
        for k in range(n):
            j = (k + 1) % n
            fs += [(topo, k, j), (k, n + k, n + j, j), (n + k, 2 * n + k, 2 * n + j, n + j), (2 * n + k, base, 2 * n + j)]
        o = malha('Pedra_placa%d' % i, vs, [(v.x, v.y) for v in vs], fs)
        o.data.shade_flat()
        d = meio.length / R
        alto, atr = r.uniform(.55, 1.5) * (1.25 - .7 * d), .10 * d + r.uniform(0, .10)
        e, w, fim = V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.3, .3))).normalized(), r.uniform(.10, .38), V((r.uniform(-1, 1), r.uniform(-1, 1), 0)).normalized()
        torto, afunda = r.uniform(.03, .13), r.uniform(-.03, .07)

        def fn(t, meio=meio, alto=alto, atr=atr, e=e, w=w, fim=fim, torto=torto, afunda=afunda):
            s = ergue(max(0, t - atr) * CAI / (CAI - atr), 2.2)
            c_ = cai(t)
            z = -.06 * (1 - sobe(t, atr, atr + .06)) + (alto * s + .04 * math.sin(t * 5 + alto * 9) * s) * (1 - c_) + afunda * c_ + .09 * math.sin(math.pi * min(1, max(0, (t - CAI - .13) / .22)))
            q = Quaternion(e, w * s * (1 + .4 * t) * (1 - c_)) @ Quaternion(fim, torto * c_)
            return V((meio.x, meio.y, z - .55 * sobe(t, 3.3, dura))), q, 1.
        anima(o, fn, dura)
        ps = [V((p.x - c.x, p.y - c.y, 0)) * .93 + V((0, 0, -fundo * .30)) for p in beira]
        ps.append(ps[0])
        f = faixa('Fio_placa%d' % i, ps, [.050] * len(ps), [V((0, 0, 1))] * len(ps), cor=(r.random(), r.random(), 0, 1))
        anima(f, fn, dura)
        ps = [V((p.x, p.y, .035)) for p in beira] + [V((beira[0].x, beira[0].y, .035))]
        f = faixa('Fio_fenda%d' % i, ps, [.085] * len(ps), [(V((p.x - c.x, p.y - c.y, 0))).normalized() for p in ps], cor=(r.random(), r.random(), 0, 1))
        anima(f, lambda t: (V(), Quaternion(), 1), dura)
    for i in range(46):                                      # pedras soltas: sobem rodando, param, caem e rolam
        o = rocha('Pedra_s%d' % i, i + 40, 2 if i < 16 else 1)
        a, d, tam = r.uniform(0, PI2), R * math.sqrt(r.random()) * .95, r.uniform(.03, .10) * (1.9 if i % 9 == 0 else 1)
        alto, atr, w = r.uniform(.8, 3.7), r.uniform(0, .25), r.uniform(.8, 3.2)
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        no_ar = lambda t, a=a, d=d, tam=tam, alto=alto, atr=atr: V((math.cos(a + .22 * t) * d, math.sin(a + .22 * t) * d, tam * .3 + alto * ergue(max(0, t - atr) * CAI / (CAI - atr), 2.4)))
        p = no_ar(CAI)
        linha = queda(p, V((math.cos(a) * .5, math.sin(a) * .5, -11)), Quaternion(e, w * CAI), e, w * 3, tam, dura, CAI, .22)
        esc = V((r.uniform(.7, 1.3), r.uniform(.7, 1.2), r.uniform(.6, 1.))) * tam
        anima(o, lambda t, no_ar=no_ar, linha=linha, e=e, w=w, esc=esc: (*((no_ar(t), Quaternion(e, w * t)) if t < CAI else na(linha, t)), tuple(esc * max(.002, sobe(t, 0, .12) * (1 - sobe(t, 3.6, dura - .1))))), dura)
    for i in range(22):                                      # lascas que o baque atira para fora
        o = rocha('Pedra_l%d' % i, i + 90, 1)
        a, vh, tam = r.uniform(0, PI2), r.uniform(1.5, 5.), r.uniform(.02, .06)
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        linha = queda(V((math.cos(a) * R * .7, math.sin(a) * R * .7, .05)), V((math.cos(a) * vh, math.sin(a) * vh, r.uniform(2.5, 6.))), Quaternion(), e, r.uniform(6, 15), tam, dura, CAI + .10)
        anima(o, lambda t, linha=linha, tam=tam: (*na(linha, t), max(NADA, tam * (t > CAI + .10) * (1 - sobe(t, 3.6, dura - .1)))), dura)
    treme = lambda t: 1 + .15 * math.sin(t * 29) * math.sin(t * 11)
    comando('selo', lambda t: (.75 * sobe(t, 0, .3) + .55 * sobe(t, .8, CAI)) * (t < CAI + .13) + (t >= CAI + .13) * (1.7 * math.exp(-(t - CAI - .13) * 3) + .30 * some(t)), dura)
    comando('aneis', lambda t: .9 * sobe(t, .02, .25) if t < CAI + .13 else 1.5 * math.exp(-(t - CAI - .13) * 3.4), dura)
    comando('fenda', lambda t: (.5 + .6 * sobe(t, .3, CAI)) * sobe(t, .02, .2) * treme(t) * (1 - .4 * cai(t)) * some(t, 1.9, 3.2), dura)
    comando('fita_ponta', lambda t: 1.5 * sobe(t, 0, 1.0) * (1 - .97 * sobe(t, CAI - .03, CAI + .16)), dura)
    comando('fita_cauda', lambda t: .35 * sobe(t, .5, 1.3) * (1 - cai(t)), dura)
    comando('luz', lambda t: 1.0 * sobe(t, 0, .8) * treme(t) if t < CAI + .1 else 3.4 * math.exp(-(t - CAI - .1) * 5) + .8 * some(t, 1.8, 3.4), dura)
    comando('clarao', lambda t: (t >= CAI + .1) * math.exp(-max(0, t - CAI - .1) * 12), dura)


# ================================================================ TRAVESSIA
def _tubo(nome, a, b, grosso, sem, voltas=3, n=72, m=10):
    """Um laço de água: um anel de grossura desigual, como um jorro que se fecha."""
    vs, us, fs = [], [], []
    for i in range(n + 1):
        t = PI2 * i / n
        c = V((math.cos(t) * a, math.sin(t) * b, .045 * math.sin(t * voltas + sem)))
        fora = V((math.cos(t), math.sin(t), 0))
        g = grosso * (.65 + .55 * math.sin(t * 2 + sem) ** 2 + .35 * noise.noise(V((math.cos(t) * 2, math.sin(t) * 2, sem))))
        for k in range(m + 1):
            u = PI2 * k / m
            vs.append(c + (fora * math.cos(u) + V((0, 0, 1)) * math.sin(u)) * g)
            us.append((i / n * 3, k / m))
            if i and k:
                x = i * (m + 1) + k
                fs.append((x - m - 2, x - 1, x, x - m - 1))
    o = malha(nome, vs, us, fs, (0, .5, 0, 1))
    o.data.shade_smooth()
    return o


def _gota(nome, sem):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=1)
    o = bpy.context.object
    o.name = nome
    for v in o.data.vertices:
        v.co *= 1 + .22 * noise.noise(v.co * 1.2 + V((sem * 2.1, 0, 0)))
    o.data.shade_smooth()
    o.rotation_mode = 'QUATERNION'
    return o


def cheia_mao():
    """A água que a mão junta enquanto rema: laços que correm em volta dela, gotas e letras."""
    dura, NASCE, SOLTA = 3.5, .34, 1.66
    r = random.Random(9)
    vai = lambda t: 1 - sobe(t, SOLTA - .02, SOLTA + .10)
    for i in range(4):
        o = _tubo('Agua_%d' % i, .13 + .032 * i, .11 + .036 * i, .013 + .0035 * i, i * 1.9)
        e = V((r.uniform(-.7, .7), r.uniform(-.7, .7), 1)).normalized()
        g0, s, t0 = Quaternion(V((r.uniform(-1, 1), r.uniform(-1, 1), 0)).normalized(), r.uniform(.2, 1.1)), (1 if i % 2 else -1), NASCE + .13 * i
        anima(o, lambda t, e=e, g0=g0, s=s, t0=t0: (V((0, -.5 * sobe(t, SOLTA, SOLTA + .1), 0)), Quaternion(e, s * (3.4 * t + 3 * sobe(t, 1.2, SOLTA))) @ g0, max(NADA, salta((t - t0) / .4) * vai(t) * (1 + .06 * math.sin(t * 8 + t0 * 9)))), dura)
    for i in range(3):
        a = .20 + .05 * i
        o = anel('Anel_%d' % i, a, a * .86, .028, em_pe=.3, n=104, cor=(r.random(), r.random(), 0, 1))
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), .5)).normalized()
        anima(o, lambda t, e=e, i=i, t0=NASCE + .2 + .12 * i: (V(), Quaternion(e, (1 if i % 2 else -1) * 1.7 * t) @ gira('x', .6 * i), max(NADA, salta((t - t0) / .35) * vai(t))), dura)
    for i in range(9):
        ps = []
        f0, vol, ab = PI2 * i / 9, r.uniform(1.1, 1.8), r.uniform(.16, .34)
        for k in range(70):
            x = k / 69
            a = f0 + PI2 * vol * x
            rr = ab * (1.25 - .9 * x)
            ps.append(V((math.cos(a) * rr, math.sin(a) * rr, .22 * math.sin(PI2 * x + i) * (1 - x))))
        fita('Fita_%d' % i, ps, r.uniform(.009, .020), lambda t: (V(), gira('z', 2.2 * t), 1 - .3 * sobe(t, 1.2, SOLTA)), dura, .06 * i, r.random(), V((0, -.5, 1)))
    for i in range(26):
        o = _gota('Gota_%d' % i, i)
        a, rr, tam, w, t0 = r.uniform(0, PI2), r.uniform(.14, .42), r.uniform(.004, .014), r.uniform(2.5, 5), NASCE + r.uniform(0, .7)
        d = V((r.uniform(-.8, .8), r.uniform(-7, -3), r.uniform(-.5, 2.2)))
        z = r.uniform(-.16, .16)
        anima(o, lambda t, a=a, rr=rr, tam=tam, w=w, t0=t0, d=d, z=z: (V((math.cos(a + w * t) * rr, math.sin(a + w * t) * rr, z + .04 * math.sin(t * 5 + a))) + (d * max(0, t - SOLTA) - V((0, 0, 4.9 * max(0, t - SOLTA) ** 2))), Quaternion(),
              (max(NADA, tam * sobe(t, t0, t0 + .2) * (1 - sobe(t, SOLTA + .25, SOLTA + .45))),) * 3), dura)
    for i, (tam, longe, d) in enumerate(((.8, .2, .5), (1.4, .6, .65), (2.1, 1.1, .8))):
        o = anel('Anel_tiro%d' % i, 1., .62, .085, em_pe=.35, n=96, cor=(.3 * i, r.random(), 0, 1))
        t0 = SOLTA + .01 + .035 * i
        anima(o, lambda t, tam=tam, longe=longe, t0=t0, d=d: (V((0, -longe * sai(t - t0, 9), -.10)), Quaternion(), max(NADA, tam * .5 * sai(t - t0, 9) if t < t0 + d else NADA)), dura)
    comando('luz', lambda t: .95 * sobe(t, NASCE, 1.0) * (1 - sobe(t, SOLTA, SOLTA + .3)) + 2.0 * math.exp(-max(0, t - SOLTA) * 7) * (t >= SOLTA), dura)
    comando('aneis', lambda t: sobe(t, NASCE + .2, NASCE + .5) * (1 + .8 * sobe(t, 1.2, SOLTA)) * vai(t), dura)
    comando('tiro', lambda t: (t >= SOLTA) * math.exp(-max(0, t - SOLTA) * 4.5) * 1.4, dura)
    comando('fita_ponta', lambda t: 1.6 * sobe(t, NASCE, 1.35), dura)
    comando('fita_cauda', lambda t: 1.7 * sobe(t, 1.15, SOLTA + .05), dura)
    comando('po', lambda t: sobe(t, NASCE, .8) * (1 - sobe(t, SOLTA, SOLTA + .05)), dura)


def formas(o, quadros, dura):
    """Uma malha que muda de forma: `quadros` = [(instante, [lugares])]. Vira blend shapes, um acendendo enquanto o outro apaga."""
    o.shape_key_add(name='base')
    for j, (t, ps) in enumerate(quadros[1:], 1):
        k = o.shape_key_add(name='f%02d' % j)
        for i, p in enumerate(ps):
            k.data[i].co = p
        antes, depois = quadros[j - 1][0], quadros[j + 1][0] if j + 1 < len(quadros) else None
        for q, v in ((antes, 0), (t, 1), (depois, 0)):
            if q is not None:
                k.value = v
                k.keyframe_insert('value', frame=q * QPS)
    from bpy_extras import anim_utils
    ad = o.data.shape_keys.animation_data
    for c in anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot).fcurves:
        for p in c.keyframe_points:
            p.interpolation = 'LINEAR'


ONDA = 1.9                                                  # duração do arquivo; o Godot anda por ele conforme a onda avança


def _perfil(cresce, enrola, cai, u, s, sem):
    """Um ponto da onda: u = -1 a 1 na largura, s = 0 a 1 do pé de trás, por cima da crista, até o pé da frente. Medidas: 3,2 m de largura e 1,5 de altura."""
    bojo = max(0., 1 - abs(u) ** 2.3) ** .85
    c = suave(enrola * 1.35 - .35 * abs(u) + .18 * noise.noise(V((u * 2.1, 3.3, 0))))
    alto = 1.5 * cresce * (1 - .80 * cai) * (.10 + .90 * bojo) * (1 + .10 * noise.noise(V((u * 3.2, .4, 0))))
    # a parede de dentro: do pé da frente sobe curvando para trás, passa pela vertical e tomba para a frente
    passos, pts = 26, []
    y, z = -.30 - .25 * bojo, 0.
    comp = 1.55 / passos
    pts.append((y, z))
    for k in range(passos):
        x = (k + .5) / passos
        a = math.radians(152 - 62 * suave(x / .55) - (40 + 190 * c) * suave((x - .48) / .52) ** 1.15)      # 90 = para cima; menos que 90 = para a frente
        y -= math.cos(a) * comp
        z += math.sin(a) * comp
        pts.append((y, z))
    topo = max(p[1] for p in pts)
    k = alto / max(topo, .2)
    pts = [(py * (.45 + .55 * k), pz * k) for py, pz in pts]
    corte = .55
    if s > corte:                                            # dentro, da ponta do lábio até o pé da frente
        x = 1 - (s - corte) / (1 - corte)
        i = min(passos - 1, int(x * passos))
        f = x * passos - i
        p = [pts[i][q] + (pts[i + 1][q] - pts[i][q]) * f for q in (0, 1)]
    else:                                                    # fora: o dorso, que engrossa para baixo
        x = s / corte
        i = min(passos - 1, int(x * passos))
        f = x * passos - i
        p = [pts[i][q] + (pts[i + 1][q] - pts[i][q]) * f for q in (0, 1)]
        d = (pts[i + 1][0] - pts[i][0], pts[i + 1][1] - pts[i][1])
        n = math.hypot(*d) or 1
        g = (.025 + .62 * (1 - x) ** 2.4) * (.25 + .75 * bojo) * cresce
        nx, nz = d[1] / n, -d[0] / n                         # para trás e para cima
        p = [p[0] + abs(nx) * g, max(0, p[1] + nz * g * (.4 if nz < 0 else .55))]
    larg = 1.6 * (1 - .10 * (1 - cresce))
    w = noise.noise_vector(V((u * 4.2, s * 5.0 + sem, sem * .7))) * (.035 + .10 * suave((min(s, 1.1 - s) - .30) / .25) * c) * cresce
    return V((u * larg + w.x, p[0] + w.y, max(-.05, p[1] + w.z * .8 - .04)))


def cheia_onda():
    """A onda: levanta, corre (é o Godot que a leva) e se enrola até desabar. A frente é -Y."""
    r = random.Random(31)
    nu, ns = 60, 46
    quadros = []
    for j in range(15):
        t = ONDA * j / 14
        c, e, q = sobe(t, -.12, .42), sobe(t, .20, 1.45), sobe(t, 1.35, ONDA)
        quadros.append((t, [_perfil(c, e, q, 2 * a / nu - 1, b / ns, t * 1.6) for a in range(nu + 1) for b in range(ns + 1)]))
    us = [(a / nu * 4, b / ns) for a in range(nu + 1) for b in range(ns + 1)]
    cores = [(max(0, 1 - abs(2 * a / nu - 1) ** 3), .5, 1 - min(1, abs(b / ns - .55) / .20), 1) for a in range(nu + 1) for b in range(ns + 1)]      # x = longe das pontas, z = perto do lábio
    fs = [(a * (ns + 1) + b, a * (ns + 1) + b + 1, (a + 1) * (ns + 1) + b + 1, (a + 1) * (ns + 1) + b) for a in range(nu) for b in range(ns)]
    o = malha('Agua_onda', quadros[0][1], us, fs, cores)
    o.data.shade_smooth()
    formas(o, quadros, ONDA)
    # luz que corre no oco da onda, de ponta a ponta, em espiral
    for i in range(9):
        f0, vol, s = PI2 * i / 9, r.uniform(1.6, 2.6), (1 if i % 2 else -1)
        ps = []
        for k in range(90):
            x = k / 89
            a = f0 + PI2 * vol * x
            b = math.sin(math.pi * x) ** .6
            ps.append(V((s * (x - .5) * 3.3, -.28 - math.cos(a) * (.16 + .20 * b), .20 + .50 * b + math.sin(a) * (.12 + .30 * b))))
        fita('Fita_%d' % i, ps, r.uniform(.022, .050), lambda t: (V((0, 0, 0)), Quaternion(), (1, .9, max(.05, sobe(t, 0, .4) * (1 - .7 * sobe(t, 1.4, ONDA))))), ONDA, .05 * i, r.random())
    for i in range(5):                                       # e fios que sobem pela parede
        x0 = -1.2 + .6 * i
        ps = [V((x0 + .25 * math.sin(3 * x + i), -.35 + .75 * math.sin(math.pi * min(1, x * .8)) - .9 * max(0, x - .6), 1.45 * math.sin(math.pi * .55 * x) * (1 - .2 * abs(x0)))) for x in (k / 59 for k in range(60))]
        fita('Fita_s%d' % i, ps, .035, lambda t: (V(), Quaternion(), (1, 1, max(.05, sobe(t, 0, .4) * (1 - .8 * sobe(t, 1.35, ONDA))))), ONDA, .08 * i, r.random())
    for i in range(3):
        o = anel('Anel_%d' % i, .50 + .16 * i, .46 + .16 * i, .075 if i != 1 else .05, em_pe=.9, n=112, cor=(.3 * i, r.random(), 0, 1))
        anima(o, lambda t, i=i: (V(((i - 1) * .95, -.30, .62)), gira('z', math.pi / 2) @ gira('y', (1.8 if i % 2 else -1.8) * t), max(NADA, sobe(t, .05 * i, .45) * (1 - sobe(t, 1.3, 1.7)))), ONDA)
    for i in range(70):                                      # gotas que o lábio atira, uma leva atrás da outra
        o = _gota('Gota_%d' % i, i)
        t0, u, tam = r.uniform(.10, 1.45), r.uniform(-.85, .85), r.uniform(.006, .022)
        p0, v0 = V((u * 1.6, -.25, 1.35 * (1 - abs(u) ** 2.6) ** .6)), V((u * .8 + r.uniform(-.5, .5), r.uniform(-2.8, -.4), r.uniform(.4, 2.4)))
        vida = r.uniform(.45, .8)

        def fn(t, t0=t0, p0=p0, v0=v0, tam=tam, vida=vida):
            x = max(0, t - t0)
            v = v0 - V((0, 0, 9.8 * x))
            return p0 + v0 * x - V((0, 0, 4.9 * x * x)), V((0, 0, 1)).rotation_difference(v), tuple(V((.8, .8, 1 + .12 * v.length)) * tam * max(.002, (t > t0) * (1 - sobe(x, vida * .7, vida))))
        anima(o, fn, ONDA)
    comando('luz', lambda t: sobe(t, 0, .3) * (1 - .8 * sobe(t, 1.4, ONDA)), ONDA)
    comando('aneis', lambda t: .9 * sobe(t, .05, .4) * (1 - sobe(t, 1.2, 1.7)), ONDA)
    comando('fita_ponta', lambda t: 1.6 * sobe(t, 0, .7), ONDA)
    comando('fita_cauda', lambda t: 1.6 * sobe(t, .7, 1.8), ONDA)
    comando('some', lambda t: sobe(t, 1.55, ONDA), ONDA)


def cheia_quebra():
    """Onde a onda acaba: uma coroa de água que se abre e cai, gotas, selo e fitas."""
    dura = 1.9
    r = random.Random(12)
    nu, ns = 110, 18
    dedo = [.78 + .55 * noise.noise(V((math.cos(PI2 * a / nu) * 2.2, math.sin(PI2 * a / nu) * 2.2, 5))) + .30 * noise.noise(V((math.cos(PI2 * a / nu) * 6, math.sin(PI2 * a / nu) * 6, 2))) for a in range(nu)]
    dedo.append(dedo[0])
    quadros = []
    for j in range(12):
        t = dura * .72 * (j / 11) ** 1.2
        ps = []
        for a in range(nu + 1):
            an = PI2 * a / nu
            for b in range(ns + 1):
                x = b / ns                                   # cada ponto da beirada é atirado mais alto que o de baixo e cai com o peso dele
                tt = t * (1 - .15 * (1 - x))
                rr = .35 + (1.1 + 1.0 * x) * sai(tt, 2.6) + .3 * x * tt
                z = max(0, (.4 + 4.0 * x) * dedo[a] * tt - 4.9 * tt * tt * (.55 + .45 * x))
                w = noise.noise_vector(V((math.cos(an) * 3, math.sin(an) * 3, x * 3 + t * 2))) * .10 * x * min(1, t * 4)
                ps.append(V((math.cos(an) * rr, math.sin(an) * rr, z)) + w)
        quadros.append((t, ps))
    us = [(a / nu * 14, b / ns * .8) for a in range(nu + 1) for b in range(ns + 1)]
    cores = [(1, .5, (b / ns) ** 1.6, 1) for a in range(nu + 1) for b in range(ns + 1)]
    fs = [(a * (ns + 1) + b, (a + 1) * (ns + 1) + b, (a + 1) * (ns + 1) + b + 1, a * (ns + 1) + b + 1) for a in range(nu) for b in range(ns)]
    o = malha('Agua_coroa', quadros[0][1], us, fs, cores)
    o.data.shade_smooth()
    formas(o, quadros, dura)
    selo('Selo_chao', lambda t: (V((0, 0, .05)), gira('z', .9 * sai(t, 3)), 1.2 + 4.0 * sai(t, 6)), dura)
    for i, (ra, al) in enumerate(((2.3, .12), (1.6, .55), (2.9, .06))):
        o = anel('Anel_%d' % i, 1, 1, .07, em_pe=.75, n=128, cor=(.2 * i, r.random(), 0, 1))
        anima(o, lambda t, ra=ra, al=al, s=(.8 if i % 2 else -.8): (V((0, 0, .06 + al * sai(t, 5))), gira('z', s * t) @ DEITA, .05 + ra * sai(t, 6)), dura)
    for i in range(12):
        f0, vol, alto, ra = PI2 * i / 12, r.uniform(.4, .8), r.uniform(.9, 2.2), r.uniform(.5, 1.0)
        ps = [V((math.cos(f0 + PI2 * vol * x) * ra * (.6 + 1.1 * x), math.sin(f0 + PI2 * vol * x) * ra * (.6 + 1.1 * x), alto * math.sin(math.pi * .8 * x) + .04)) for x in (k / 69 for k in range(70))]
        fita('Fita_%d' % i, ps, r.uniform(.03, .06), lambda t: (V(), gira('z', 1.4 * sai(t, 2.2)), .6 + .8 * sai(t, 4)), dura, r.uniform(0, .25), r.random())
    for i in range(64):
        o = _gota('Gota_%d' % i, i + 80)
        a, vh, vz, tam = r.uniform(0, PI2), r.uniform(.6, 3.8), r.uniform(2.2, 6.2), r.uniform(.007, .027)
        p0, v0 = V((math.cos(a) * .4, math.sin(a) * .4, .1)), V((math.cos(a) * vh, math.sin(a) * vh, vz))

        def fn(t, p0=p0, v0=v0, tam=tam):
            p, v = p0 + v0 * t - V((0, 0, 4.9 * t * t)), v0 - V((0, 0, 9.8 * t))
            return V((p.x, p.y, max(0, p.z))), V((0, 0, 1)).rotation_difference(v), tuple(V((.8, .8, 1 + .10 * v.length)) * tam * (1 if p.z > 0 else .002))
        anima(o, fn, dura)
    comando('selo', lambda t: sobe(t, 0, .05) * 1.4 * math.exp(-t * 2.4), dura)
    comando('aneis', lambda t: sobe(t, 0, .04) * math.exp(-t * 2.8) * 1.4, dura)
    comando('fita_ponta', lambda t: 1.45 * sai(t, 4.5), dura)
    comando('fita_cauda', lambda t: 1.6 * sobe(t, .15, 1.1), dura)
    comando('luz', lambda t: 2.6 * math.exp(-t * 4), dura)
    comando('clarao', lambda t: math.exp(-t * 12), dura)
    comando('some', lambda t: sobe(t, .75, 1.35), dura)


# ================================================================ VOZ
def voz_mao():
    """A voz se juntando na garganta: colares de letras que se fecham, fitas que ele inspira. A origem é a boca."""
    dura, NASCE, SOLTA = 3.4, .42, 1.48
    r = random.Random(6)
    aperta = lambda t: 1 - .62 * sobe(t, .95, SOLTA - .04)
    some = lambda t: 1 - sobe(t, SOLTA - .03, SOLTA + .03)
    for i in range(5):
        a = .17 + .045 * i
        o = anel('Anel_%d' % i, a, a * .92, .030, em_pe=.8, n=120, cor=(r.random(), r.random(), 0, 1))
        anima(o, lambda t, i=i, s=(1 if i % 2 else -1), t0=NASCE + .09 * i, f=r.uniform(0, 6): (V((0, .09 - .015 * i, -.13 - .035 * i + .02 * math.sin(t * 3 + f))), gira('z', s * (1.3 * t + 4 * sobe(t, .95, SOLTA) ** 2)) @ gira('x', -.25 + .10 * math.sin(t * 2 + f)) @ DEITA,
              max(NADA, salta((t - t0) / .4) * aperta(t) * some(t))), dura)
    for i in range(12):                                      # o ar que entra
        f0, vol, longe, alto = PI2 * i / 12 + r.uniform(-.2, .2), r.uniform(.5, .9), r.uniform(.7, 1.4), r.uniform(-.5, .5)
        ps = []
        for k in range(80):
            x = k / 79
            a = f0 + PI2 * vol * x
            rr = longe * (1 - x) ** 1.4 + .012
            ps.append(V((math.cos(a) * rr, -.10 - .75 * longe * (1 - x) ** 1.2, math.sin(a) * rr + alto * (1 - x) ** 2)) + noise.noise_vector(V((x * 3, i * 2.3, 0))) * .08 * math.sin(math.pi * x))
        fita('Fita_%d' % i, ps, r.uniform(.009, .022), lambda t: (V(), Quaternion(), 1), dura, .055 * i, r.random())
    selo('Selo_peito', lambda t: (V((0, -.14, -.22)), gira('y', 1.2 * t), max(NADA, .34 * salta((t - NASCE - .15) / .4) * aperta(t) * some(t))), dura, deitado=False)
    for i, (tam, longe, d) in enumerate(((.7, .25, .45), (1.2, .7, .6), (1.8, 1.3, .75))):
        o = anel('Anel_tiro%d' % i, 1., 1., .085, em_pe=.35, n=96, cor=(.3 * i, r.random(), 0, 1))
        t0 = SOLTA + .01 + .04 * i
        anima(o, lambda t, tam=tam, longe=longe, t0=t0, d=d, s=(1.6 if i % 2 else -1.6): (V((0, -longe * sai(t - t0, 8) - .10, 0)), gira('y', s * t), max(NADA, tam * .5 * sai(t - t0, 8) if t < t0 + d else NADA)), dura)
    comando('luz', lambda t: .8 * sobe(t, NASCE, 1.2) * (1 - sobe(t, SOLTA, SOLTA + .4)) + 2.2 * math.exp(-max(0, t - SOLTA) * 4.5) * (t >= SOLTA), dura)
    comando('aneis', lambda t: sobe(t, NASCE, NASCE + .3) * (1 + 1.1 * sobe(t, .95, SOLTA)) * some(t), dura)
    comando('tiro', lambda t: (t >= SOLTA) * math.exp(-max(0, t - SOLTA) * 4) * 1.5, dura)
    comando('fita_ponta', lambda t: 1.65 * sobe(t, NASCE - .1, 1.25), dura)
    comando('fita_cauda', lambda t: 1.7 * sobe(t, .85, SOLTA), dura)
    comando('po', lambda t: sobe(t, NASCE, .9) * (1 - sobe(t, 1.3, SOLTA)), dura)


def voz_grito():
    """O grito: frentes de ar que correm 10 m, com letras, fios que tremem e fitas em funil. Sai da boca para -Y."""
    dura, LONGE, CHEGA = 2.2, 10., .62
    r = random.Random(15)
    onde = lambda t, t0: LONGE * math.sqrt(max(0, min(1.35, (t - t0) / CHEGA)))
    raio = lambda d: .16 + .30 * d
    # as frentes: calotas que ondulam, onde o ar entorta a luz
    for i in range(5):
        vs, us, fs, cs = [], [], [], []
        nu, nr = 72, 14
        for a in range(nu + 1):
            an = PI2 * a / nu
            for b in range(nr + 1):
                x = b / nr
                treme = .035 * math.sin(an * 7 + i) * x + .05 * noise.noise(V((math.cos(an) * 2, math.sin(an) * 2, i * 3.)))
                rr = x * (1 + treme)
                vs.append(V((math.cos(an) * rr, .55 * x * x + .035 * math.sin(x * 26), math.sin(an) * rr)))
                us.append((a / nu, x))
                cs.append((.2 * i, r.random(), x, 1))
                if a and b:
                    k = a * (nr + 1) + b
                    fs.append((k - nr - 2, k - nr - 1, k, k - 1))
        o = malha('Onda_%d' % i, vs, us, fs, cs)
        o.data.shade_smooth()
        t0 = .085 * i
        anima(o, lambda t, t0=t0: (V((0, -onde(t, t0), 0)), Quaternion(), max(NADA, raio(onde(t, t0)) * 1.05 if t0 < t < t0 + CHEGA * 1.35 else NADA)), dura)
    for i in range(7):
        k = 1. if i % 2 == 0 else 1.18
        o = anel('Anel_%d' % i, 1, 1, .125 if i % 2 == 0 else .07, em_pe=.35, n=144, cor=(.23 * i % 1, r.random(), 0, 1))
        t0 = .06 * i
        anima(o, lambda t, t0=t0, k=k, s=(1.4 if i % 2 else -1.4): (V((0, -onde(t, t0) + .05, 0)), gira('y', s * t), max(NADA, raio(onde(t, t0)) * k if t0 < t < t0 + CHEGA * 1.35 else NADA)), dura)
    for i in range(12):                                      # a corda da voz: anéis que vibram
        o = anel('Fio_%d' % i, 1, 1, .02, n=200, cor=(r.random(), r.random(), 0, 1))
        lob = 9 + i * 2
        for v in o.data.vertices:
            a = math.atan2(v.co.z, v.co.x)
            v.co *= 1 + .05 * math.sin(a * lob) + .02 * math.sin(a * 31)
        t0 = .045 * i + .02
        anima(o, lambda t, t0=t0, k=r.uniform(.75, 1.3), s=r.uniform(-2, 2): (V((0, -onde(t, t0), 0)), gira('y', s * t), max(NADA, raio(onde(t, t0)) * k * (1 + .06 * math.sin(t * 60)) if t0 < t < t0 + CHEGA * 1.35 else NADA)), dura)
    for i in range(16):
        f0, vol, ab = PI2 * i / 16, r.uniform(.5, 1.1), r.uniform(.55, 1.05)
        ps = []
        for k in range(90):
            x = k / 89
            d = LONGE * .95 * x
            a = f0 + PI2 * vol * x ** .8
            ps.append(V((math.cos(a) * raio(d) * ab, -d, math.sin(a) * raio(d) * ab)))
        fita('Fita_%d' % i, ps, r.uniform(.05, .13), lambda t: (V(), gira('y', 1.1 * t), 1), dura, r.uniform(0, .25), r.random(), lambda p: V((p.x, 0, p.z)).normalized() * -1 + V((0, .3, 0)), lambda x: (.12 + .88 * x) * (1 - .9 * max(0, x - .8) / .2))
    selo('Selo_boca', lambda t: (V((0, -.55, 0)), gira('y', 2.6 * sai(t, 4)), .2 + 1.9 * sai(t, 9)), dura, deitado=False)
    selo('Selo_meio', lambda t: (V((0, -2.6, 0)), gira('y', -2.2 * sai(t, 4)), .1 + 3.3 * sai(t - .10, 8)), dura, deitado=False, cor=(.5, 0, 0, 1))
    for i in range(34):                                      # o que estava no chão vai junto
        o = rocha('Pedra_%d' % i, i + 7, 1)
        y, x = r.uniform(1., 7.5), r.uniform(-1, 1)
        tam, t0 = r.uniform(.012, .050), (y / LONGE) ** 2 * CHEGA
        p = V((x * .32 * y, -y, -1.35 + tam))
        e = V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        linha = queda(p + V((0, 0, 1.35)), V((x * r.uniform(1, 3), -r.uniform(3, 7.5), r.uniform(1.6, 4.4))), Quaternion(), e, r.uniform(6, 16), tam, dura, t0)
        anima(o, lambda t, linha=linha, tam=tam: (na(linha, t)[0] - V((0, 0, 1.35)), na(linha, t)[1], tam * (1 - .999 * sobe(t, dura - .35, dura))), dura)
    comando('aneis', lambda t: sobe(t, 0, .03) * 1.5 * (1 - sobe(t, .45, 1.15)), dura)
    comando('onda', lambda t: sobe(t, 0, .03) * (1 - sobe(t, .55, 1.1)), dura)
    comando('selo', lambda t: sobe(t, 0, .04) * 1.4 * math.exp(-t * 3.6), dura)
    comando('fita_ponta', lambda t: 1.5 * min(1, t / .70) ** .6, dura)
    comando('fita_cauda', lambda t: 1.6 * sobe(t, .12, 1.0), dura)
    comando('luz', lambda t: 3.0 * math.exp(-t * 3.4), dura)
    comando('clarao', lambda t: math.exp(-t * 11), dura)


# ================================================================ O ESPECIAL
def mago_sobe():
    """O Lio vira o Mago de Luz: a luz sobe do chão em andares, fecha-se nele e estoura; as asas se riscam no ar antes de se abrirem. A origem é o chão."""
    dura, SOLTA, CRESCE, GIG = 4.2, 1.62, 1.0, 3.4
    r = random.Random(27)
    maior = lambda t: 1 + (GIG - 1) * salta((t - SOLTA) / CRESCE) if t > SOLTA else 1.
    some = lambda t, a=2.6, b=3.6: 1 - sobe(t, a, b)
    selo('Selo_chao', lambda t: (V((0, 0, .05)), gira('z', .7 * t + 2.2 * sobe(t, .9, SOLTA) ** 2), max(NADA, 3.4 * salta((t - .15) / .5) * (1 - .35 * sobe(t, 1.0, SOLTA)) * (1 + 2.6 * sai(t - SOLTA, 6)))), dura)
    selo('Selo_dois', lambda t: (V((0, 0, .08 + 2.1 * sobe(t, .5, 1.5) * (1 - sobe(t, 1.45, SOLTA)) + 6.6 * salta((t - SOLTA) / 1.1) * (t > SOLTA))), gira('z', -1.1 * t), max(NADA, 2.2 * salta((t - .35) / .5) * (1 - .55 * sobe(t, 1.0, SOLTA)) * (1 + 2.2 * sai(t - SOLTA, 4)))), dura, cor=(.5, 0, 0, 1))
    for i in range(8):                                       # andares de letras: sobem dos pés, apertam o corpo e se abrem com ele
        z, s = .12 + 1.75 * i / 7, (1 if i % 2 else -1)
        o = anel('Anel_%d' % i, 1, 1, (.115 if i % 3 == 0 else .070), em_pe=.92, n=144, cor=(.13 * i, r.random(), 0, 1))
        t0, tb = .22 + .085 * i, V((r.uniform(-1, 1), r.uniform(-1, 1), 0)).normalized()
        anima(o, lambda t, z=z, s=s, t0=t0, i=i, tb=tb: (V((0, 0, z * sai(t - t0, 4) * maior(t))), gira('z', s * (.9 * t + 5 * sobe(t, 1.0, SOLTA) ** 2)) @ Quaternion(tb, .10 * math.sin(t * 2 + i)) @ DEITA,
              max(NADA, salta((t - t0) / .4) * (1.25 - .80 * sobe(t, .9, SOLTA)) * (1 + (4.2 + .35 * (i % 3)) * sai(t - SOLTA, 4.5)))), dura)
    for i in range(16):                                      # a luz que sobe do chão em espiral e entra no peito
        f0, vol, ra = PI2 * i / 16, r.uniform(.9, 1.6), r.uniform(1.0, 1.9)
        ps = []
        for k in range(96):
            x = k / 95
            a = f0 + PI2 * vol * x
            rr = ra * (1 - x) ** .85 * (.75 + .25 * math.cos(x * 5)) + .06
            ps.append(V((math.cos(a) * rr, math.sin(a) * rr, .03 + 1.30 * x ** 1.5)))
        fita('Fita_%d' % i, ps, r.uniform(.022, .055), lambda t: (V(), gira('z', 1.0 * t), 1), dura, .035 * i, r.random(), lambda p: V((p.x, p.y, .3)).normalized())
    for lado in (-1, 1):                                     # as asas: cada pena é um risco que sai das costas
        for i in range(13):
            x0 = i / 12
            comp = 1.05 + .95 * math.sin(math.pi * (.18 + .62 * x0))
            ang = math.radians(78 - 128 * x0)                # da pena de cima à de baixo
            ps = []
            for k in range(60):
                x = k / 59
                curva = ang + .85 * (1 - x) * (1 if x0 < .6 else .5) - .30 * x
                ps.append(V((lado * (.07 + comp * x * math.cos(curva)), .20 + .34 * x - .14 * x * x, 1.36 + comp * x * math.sin(curva) * .95 - .10 * x0)))
            fita('Asa_%s%d' % ('e' if lado > 0 else 'd', i), ps, .085 - .035 * x0, lambda t: (V(), Quaternion(), maior(t)), dura, .040 * i, r.random(), V((0, 1, 0)), lambda x: (.35 + .65 * math.sin(math.pi * min(1, x * 1.1)) ** .6) * (1 - .8 * max(0, x - .85) / .15))
    for i in range(9):                                       # raios que o estouro deita no chão
        a = PI2 * i / 9 + r.uniform(-.2, .2)
        L = r.uniform(3.2, 5.2)
        ps = [V((math.cos(a + .25 * math.sin(3 * x)) * (.5 + L * x), math.sin(a + .25 * math.sin(3 * x)) * (.5 + L * x), .07)) for x in (k / 49 for k in range(50))]
        fita('Raio_%d' % i, ps, .11, lambda t: (V(), Quaternion(), 1), dura, r.uniform(0, .15), r.random(), V((0, 0, 1)))
    for i in range(34):                                      # pedras que flutuam em volta e são jogadas longe
        o = rocha('Pedra_%d' % i, i + 60, 2 if i < 8 else 1)
        a, d, alto, tam, w = r.uniform(0, PI2), r.uniform(.8, 2.3), r.uniform(.3, 2.0), r.uniform(.015, .055), r.uniform(1, 4)
        t0, e = .3 + r.uniform(0, .5), V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        ar = lambda t, a=a, d=d, alto=alto, t0=t0, tam=tam: V((math.cos(a + .8 * t) * d * (1 - .2 * sobe(t, .9, SOLTA)), math.sin(a + .8 * t) * d * (1 - .2 * sobe(t, .9, SOLTA)), tam + alto * sai(t - t0, 1.8)))
        p = ar(SOLTA)
        linha = queda(p, V((p.x, p.y, 0)).normalized() * r.uniform(4, 9) + V((0, 0, r.uniform(1, 4.5))), Quaternion(e, w * SOLTA), e, w * 4, tam, dura, SOLTA)
        anima(o, lambda t, ar=ar, linha=linha, e=e, w=w, tam=tam: (*((ar(t), Quaternion(e, w * t)) if t < SOLTA else na(linha, t)), tam * max(.002, sobe(t, .1, .3) * (1 - sobe(t, 3.6, dura)))), dura)
    comando('selo', lambda t: sobe(t, .15, .5) * (.8 + .7 * sobe(t, .9, SOLTA)) if t < SOLTA else 1.8 * math.exp(-(t - SOLTA) * 1.6) * some(t), dura)
    comando('aneis', lambda t: sobe(t, .25, .6) * (.8 + 1.0 * sobe(t, .9, SOLTA)) if t < SOLTA else 1.8 * math.exp(-(t - SOLTA) * 1.5) * some(t), dura)
    comando('fita_ponta', lambda t: 1.6 * sobe(t, .2, 1.45), dura)
    comando('fita_cauda', lambda t: 1.7 * sobe(t, .85, SOLTA + .05), dura)
    comando('asa_ponta', lambda t: 1.6 * sobe(t, SOLTA + .10, SOLTA + 1.0), dura)
    comando('asa_cauda', lambda t: 1.7 * sobe(t, SOLTA + .95, 3.7), dura)
    comando('raio_ponta', lambda t: 1.3 * sai(t - SOLTA, 6), dura)
    comando('raio_cauda', lambda t: 1.5 * sobe(t, SOLTA + .15, SOLTA + 1.1), dura)
    comando('luz', lambda t: 1.1 * sobe(t, .2, 1.5) if t < SOLTA else 4.0 * math.exp(-(t - SOLTA) * 2.6) + .7 * some(t, 3., 4.), dura)
    comando('clarao', lambda t: (t >= SOLTA) * math.exp(-max(0, t - SOLTA) * 7), dura)
    comando('po', lambda t: sobe(t, .3, .8) * (1 - sobe(t, 1.45, SOLTA)), dura)


PECAS = {f.__name__: f for f in (peso_mao, peso_campo, cheia_mao, cheia_onda, cheia_quebra, voz_mao, voz_grito, mago_sobe)}
if __name__ == '__main__':
    for n in sys.argv[1:] or PECAS:
        comeca()
        PECAS[n]()
        M.grava(n)
