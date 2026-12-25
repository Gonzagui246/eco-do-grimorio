"""Gera os sons do primeiro trecho em lio/assets/audio/, só com cálculo (nada baixado).

Uso: python sons.py [nome ...]
"""
import os
import sys
import wave

import numpy as np

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
R = 32000
r = np.random.default_rng(12)


def filtro(x, baixo=0.0, alto=None, suave=.15):
    """Passa-faixa por FFT com bordas macias (em oitavas)."""
    f = np.fft.rfftfreq(len(x), 1 / R)
    l = np.log2(np.maximum(f, 1e-3))
    g = np.ones(len(f))
    if baixo:
        g *= 1 / (1 + np.exp(-(l - np.log2(baixo)) / suave))
    if alto:
        g *= 1 / (1 + np.exp((l - np.log2(alto)) / suave))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def lento(n, hz, lo=0.0, hi=1.0):
    """Curva aleatória lenta que emenda o fim com o começo."""
    k = max(3, int(n / R * hz))
    p = r.random(k)
    p = np.concatenate([p, p[:2]])
    x = np.linspace(0, k, n, endpoint=False)
    i = x.astype(int)
    t = x - i
    t = t * t * (3 - 2 * t)
    return lo + (hi - lo) * (p[i] * (1 - t) + p[i + 1] * t)


def sala(x, s=1.6, mistura=.35, escuro=3500, volta=False):
    """Reverberação: convolução com ruído que decai; volta=True emenda a cauda no começo."""
    n = int(s * R)
    ir = filtro(r.normal(0, 1, n), 120, escuro) * np.exp(-np.arange(n) / R * 6.9 / s)
    ir /= np.sqrt((ir ** 2).sum())
    m = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)
    if volta:
        y[:n] += y[len(x):]
        return x * (1 - mistura) + y[:len(x)] * mistura
    return np.concatenate([x, np.zeros(n)]) * (1 - mistura) + y * mistura


def grava(nome, x, pico=.8):
    x = np.asarray(x) / max(1e-9, np.abs(x).max()) * pico
    with wave.open(os.path.join(SAIDA, nome + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(nome, "%.1f s" % (len(x) / R))


def env(n, sobe, cai):
    t = np.arange(n) / R
    return np.minimum(1, t / max(sobe, 1e-4)) * np.exp(-np.maximum(0, t - sobe) / cai)


def fogo():
    n = R * 14
    x = filtro(r.normal(0, 1, n), 60, 420) * lento(n, 5, .4, 1) * 1.1 + filtro(r.normal(0, 1, n), 900, 5000) * lento(n, 9, .0, .22)
    for _ in range(150):
        k = int(r.integers(150, 900))
        i = int(r.integers(0, n - k))
        x[i:i + k] += filtro(r.normal(0, 1, k), r.uniform(700, 2500), 9000) * np.exp(-np.arange(k) / (k * .16)) * r.uniform(.6, 5) * r.random()
    return x


def fogo_frio():
    """O fogo tomado: não estala. É um sopro oco que puxa o ar para dentro, com um zumbido fino que nunca assenta."""
    n = R * 12
    t = np.arange(n) / R
    puxa = .5 - .5 * np.cos(2 * np.pi * t / 3.0)                # quatro fôlegos na volta inteira
    x = filtro(r.normal(0, 1, n), 90, 380) * (.35 + .65 * puxa ** 2) + filtro(r.normal(0, 1, n), 480, 900, .25) * puxa ** 3 * .7
    for f, v in ((220, .05), (233, .045), (349, .02)):          # frequências inteiras nos 12 s: a volta não faz degrau
        x += np.sin(2 * np.pi * f * t + 2.2 * np.sin(2 * np.pi * t / 4.0)) * v * (.4 + .6 * puxa)
    return sala(x, 1.8, .45, 1800, volta=True)


def vento():
    n = R * 24
    x = np.zeros(n)
    for f, q, h in ((180, 1.0, .22), (420, .55, .30), (900, .20, .5)):
        x += filtro(r.normal(0, 1, n), f * .7, f * 1.5, .25) * lento(n, h, .15, 1) ** 2 * q * 6
    return x + filtro(r.normal(0, 1, n), 2500, 7000) * lento(n, .35, 0, 1) ** 3 * .5       # folhas


def riacho():
    """Água rasa entre pedras: sopro baixo e muitas bolhas, cada uma um assobio curtinho que sobe."""
    n = R * 16
    x = filtro(r.normal(0, 1, n), 250, 900) * lento(n, 3, .5, 1) * .45 + filtro(r.normal(0, 1, n), 1500, 6000) * lento(n, 4, .3, 1) * .10
    for _ in range(2600):
        d = r.uniform(.012, .070)
        k = int(d * R)
        i = int(r.integers(0, n))
        t = np.arange(k) / R
        f = np.exp(r.uniform(np.log(380), np.log(2300)))
        g = np.sin(2 * np.pi * (f * t + f * r.uniform(1, 5) * t ** 2)) * np.exp(-t / (d * .3)) * np.minimum(1, t / .002) * r.uniform(.1, 1) ** 2 * (700 / f) ** .4
        np.add.at(x, (i + np.arange(k)) % n, g * 1.6)
    return sala(x, .8, .20, 4000, volta=True)


def noite():
    """Grilos longe e um chamado de coruja."""
    n = R * 26
    t = np.arange(n) / R
    x = np.zeros(n)
    for f, ritmo, v, ph in ((4100, 2.0, .05, 0), (3650, 1.5, .035, .4), (4500, 2.5, .022, .7)):
        canto = np.clip(np.sin(2 * np.pi * ritmo * (t + ph)), 0, 1) ** .5 * (np.sin(2 * np.pi * 30 * t) > -.2)
        x += np.sin(2 * np.pi * f * t) * filtro(canto, 0, 300) * v * lento(n, .3, .2, 1)
    for quando in (6.0, 17.5):
        for a, d, f0 in ((0, .32, 395), (.55, .14, 400), (.75, .55, 385)):
            k = int(d * R)
            tt = np.arange(k) / R
            i = int((quando + a) * R)
            x[i:i + k] += np.sin(2 * np.pi * (f0 * tt - 22 * tt ** 2)) * np.sin(np.pi * tt / d) ** .7 * .055
    return sala(x, 2.2, .45, 5000, volta=True)


def batida(f0, dur, estalo):
    """Madeira contra madeira: modos inarmônicos curtos e um estalo."""
    n = int(dur * R)
    t = np.arange(n) / R
    x = np.zeros(n)
    for k, a, c in ((1, 1, .07), (2.32, .7, .045), (3.9, .5, .03), (5.6, .35, .018), (8.1, .2, .012)):
        x += a * np.sin(2 * np.pi * f0 * k * t * (1 - .02 * t / dur) + r.uniform(0, 6)) * np.exp(-t / c)
    x += filtro(r.normal(0, 1, n), 1200, 8000) * np.exp(-t / .006) * estalo
    x += np.sin(2 * np.pi * (62 * t + 30 * np.exp(-t / .03) * .03)) * np.exp(-t / .07) * 1.1
    return sala(x, .7, .16, 3000)


def assobio(dur, f):
    n = int(dur * R)
    t = np.linspace(0, 1, n)
    x = np.zeros(n)
    for k in range(4):
        c = f * (.6 + .25 * k)
        x += filtro(r.normal(0, 1, n), c * .75, c * 1.3, .1) * np.exp(-((t - .42 - .05 * k) / .16) ** 2)
    return x


def acorde(notas, dur, ataque=2.5, brilho=5):
    """Cordas graves e lentas: harmônicos com leve desafinação e respiração."""
    n = int(dur * R)
    t = np.arange(n) / R
    x = np.zeros(n)
    for f in notas:
        for d in (-.0025, 0, .0031):
            fase = 2 * np.pi * f * (1 + d) * t + .5 * np.sin(2 * np.pi * r.uniform(.08, .16) * t + r.uniform(0, 6))
            for h in range(1, brilho + 1):
                x += np.sin(fase * h + r.uniform(0, 6)) / h ** 1.9 / len(notas) * (1 + .25 * np.sin(2 * np.pi * r.uniform(.05, .2) * t + r.uniform(0, 6)))
    e = np.minimum(1, t / ataque) * np.minimum(1, (dur - t) / ataque)
    return x * np.clip(e, 0, 1) ** 1.3


HZ = lambda m: 440 * 2 ** ((m - 69) / 12)


def musica(partes, passo, brilho=5):
    n = int(sum(d for _, d in partes) * R)
    x = np.zeros(n)
    i = 0
    for notas, d in partes:
        a = acorde([HZ(m) for m in notas], d + passo, passo, brilho)
        k = np.arange(i, i + len(a)) % n
        np.add.at(x, k, a)
        i += int(d * R)
    return x


def quietude():
    return sala(musica([((38, 50, 57), 9), ((36, 48, 55, 64), 9), ((41, 48, 57), 9), ((38, 50, 53, 62), 9)], 3.0), 3.5, .5, 2500, volta=True)


def chamado():
    """Tema da luz: quinta aberta e um sino distante."""
    x = musica([((50, 57, 62), 8), ((46, 53, 62), 8), ((43, 50, 58, 62), 8), ((45, 52, 57, 64), 8)], 3.0, 4)
    x /= np.abs(x).max()
    n = len(x)
    for q, m in ((1, 74), (4.2, 77), (6.0, 81), (9, 79), (13, 74), (17.4, 77), (19, 74), (25, 76), (28.4, 81)):
        t = np.arange(int(4.5 * R)) / R
        s = sum(a * np.sin(2 * np.pi * HZ(m) * k * t) * np.exp(-t / c) for k, a, c in ((1, 1, 1.4), (2.01, .35, .7), (2.99, .16, .4)))
        k = (int(q * R) + np.arange(len(t))) % n
        x[k] += s * .16 * np.minimum(1, t / .01)
    return sala(x, 4.0, .5, 4500, volta=True)


def coro(dur, f0s, sobe, cai, ar=.25):
    """Vogal aberta e distante, feita de formantes; nenhuma palavra."""
    n = int(dur * R)
    t = np.arange(n) / R
    x = np.zeros(n)
    for f0 in f0s:
        vib = np.cumsum(f0 * (1 + .006 * np.sin(2 * np.pi * 5.1 * t + r.uniform(0, 6)) * np.minimum(1, t))) / R
        for h in range(1, 26):
            f = f0 * h
            g = sum(a * np.exp(-((f - c) / b) ** 2) for c, b, a in ((620, 140, 1), (1080, 170, .55), (2600, 260, .16), (3300, 300, .08))) + .02 / h
            x += g * np.sin(2 * np.pi * h * vib + r.uniform(0, 6))
    x = x / np.abs(x).max() + sum(filtro(r.normal(0, 1, n), c * .85, c * 1.15, .05) * a for c, a in ((620, 1), (1080, .7), (2600, .5))) * ar
    e = np.minimum(1, t / sobe) * np.minimum(1, (dur - t) / cai)
    return x * np.clip(e, 0, 1) ** 1.5


def luz_presenca():
    n = R * 12
    t = np.arange(n) / R
    x = np.zeros(n)
    for m, a in ((62, 1), (69, .7), (74, .45), (81, .2)):
        f = round(HZ(m) * 12) / 12
        x += a * np.sin(2 * np.pi * f * t) * lento(n, .8, .3, 1)
        x += a * .5 * np.sin(2 * np.pi * (f + 1 / 3) * t) * lento(n, .8, .3, 1)
    return sala(x + filtro(r.normal(0, 1, n), 4000, 9000) * lento(n, 2, 0, .06), 2.5, .4, 6000, volta=True)


def luz_surge():
    x = np.concatenate([coro(5, (147, 220, 294), 3.2, 1.6, .3) * .8, np.zeros(R)])
    t = np.arange(len(x)) / R
    x += np.sin(2 * np.pi * (55 * t)) * np.exp(-((t - 3.2) / 1.0) ** 2) * .5
    x += filtro(r.normal(0, 1, len(x)), 3000, 9000) * np.exp(-((t - 3.1) / .7) ** 2) * .15
    return sala(x, 4, .5, 5000)


def voz(f0s, dur):
    return sala(coro(dur, f0s, .5, .9, .5), 3.5, .6, 4000)


def estranho():
    """O que o Lio escuta antes de acordar: um gemido grave, metálico, que não é bicho nem vento."""
    n = R * 5
    t = np.arange(n) / R
    f = 58 + 9 * np.sin(2 * np.pi * .23 * t) - 3 * t
    x = sum(np.sin(2 * np.pi * np.cumsum(f * k) / R + k) / k ** .8 for k in (1, 2.76, 4.1, 5.4)) * np.sin(np.pi * t / 5) ** 1.5
    return sala(x, 4, .6, 1800)


def rosnado():
    n = int(R * 2.8)
    t = np.arange(n) / R
    f = 46 + 10 * np.sin(np.pi * t / 2.8)
    p = np.cumsum(f) / R
    x = (np.mod(p, 1) - .5) * (1 + .5 * r.normal(0, 1, n))
    x = filtro(x, 60, 700) * np.sin(np.pi * t / 2.8) ** .7 * (1 + .4 * np.sin(2 * np.pi * 21 * t))
    return sala(x, 3.5, .75, 900)


def porta():
    n = int(R * 1.8)
    t = np.arange(n) / R
    f = 210 + 120 * lento(n, 5) + 60 * t
    grao = np.mod(np.cumsum(f * .35) / R, 1) < .12
    x = filtro(grao * r.uniform(.5, 1, n), 300, 2600) * np.sin(np.pi * t / 1.8) ** .6
    return sala(x, .9, .3, 3000)


def lenha():
    x = np.zeros(int(R * .9))
    for q, f in ((0, 210), (.13, 260), (.31, 190)):
        b = batida(f, .25, 1.5)
        i = int(q * R)
        k = min(len(b), len(x) - i)
        x[i:i + k] += b[:k] * r.uniform(.6, 1)
    return x


def machadada():
    """Machado que racha a acha no cepo: a batida surda, o rasgo da madeira e as metades caindo."""
    x = np.zeros(int(R * 1.1))
    for q, f, a in ((0, 118, 1), (.27, 240, .22), (.36, 205, .16)):
        b = batida(f, .5, 3.4)
        i = int(q * R)
        k = min(len(b), len(x) - i)
        x[i:i + k] += b[:k] * a
    n = int(.16 * R)
    t = np.arange(n) / R
    x[:n] += filtro(r.normal(0, 1, n) * (r.random(n) < .06), 700, 6000) * 9 * np.exp(-t / .045)
    return x


def pederneira():
    """Aço raspando na pedra."""
    n = int(.45 * R)
    t = np.arange(n) / R
    raspa = filtro(r.normal(0, 1, n), 2500, 9500) * np.exp(-((t - .035) / .022) ** 2) * (1 + .7 * np.sin(2 * np.pi * 210 * t))
    tinido = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / c) for f, a, c in ((3150, .22, .05), (4870, .14, .035), (7300, .08, .02)))
    return sala(raspa + tinido, .5, .14, 5000)


def fervura():
    """Caldo grosso borbulhando na panela; emenda o fim com o começo."""
    n = int(6 * R)
    x = np.zeros(n)
    for _ in range(95):
        f, d, a = r.uniform(170, 520), r.uniform(.03, .09), r.uniform(.15, 1) ** 2
        m = int(d * 4 * R)
        t = np.arange(m) / R
        b = a * np.sin(2 * np.pi * (f * t + f * .9 * t * t / d)) * np.exp(-t / d) * np.minimum(1, t / .004)
        x[(int(r.integers(n)) + np.arange(m)) % n] += b
    chia = filtro(r.normal(0, 1, n), 1800, 6000) * lento(n, 3, .02, .07)
    return sala(x + chia, .5, .15, 3000, True)


def corte():
    """Faca que atravessa a raiz e para na tábua."""
    n = int(.32 * R)
    t = np.arange(n) / R
    entra = filtro(r.normal(0, 1, n), 900, 5200) * np.exp(-((t - .022) / .014) ** 2) * .55
    q = np.maximum(0, t - .045)
    para = (t > .045) * (np.sin(2 * np.pi * 310 * q) * np.exp(-q / .022) + .5 * np.sin(2 * np.pi * 790 * q) * np.exp(-q / .012) + .3 * r.normal(0, 1, n) * np.exp(-q / .004))
    return sala(entra + para, .4, .14, 4200)


def mexe():
    """Colher de pau raspando o fundo do caldeirão, meia volta."""
    n = int(1.1 * R)
    t = np.arange(n) / R
    raspa = filtro(r.normal(0, 1, n), 350, 1700) * np.sin(np.pi * t / 1.1) ** 1.6 * lento(n, 14, .35, 1)
    tine = .22 * np.sin(2 * np.pi * 940 * t) * np.exp(-np.maximum(0, t - .62) / .07) * (t > .62)
    return sala(raspa + tine, .5, .18, 2800)


def rangido():
    """Tábua solta sob o pé."""
    n = int(.9 * R)
    t = np.arange(n) / R
    f = 190 + 120 * np.sin(np.pi * t / .9) ** 2 + 14 * lento(n, 18)
    dente = np.maximum(0, np.sin(2 * np.pi * np.cumsum(f / 7) / R)) ** 14
    x = filtro(dente * r.normal(1, .35, n), 260, 3400) * np.sin(np.pi * t / .9) ** 1.5
    return sala(x, .6, .18, 2600)


def aviso():
    n = int(R * 1.6)
    t = np.arange(n) / R
    return sala(sum(a * np.sin(2 * np.pi * HZ(m) * t) * np.exp(-t / .5) * (t > q) for m, a, q in ((62, 1, 0), (69, .7, .09))) * np.minimum(1, t / .01), 2, .4, 4000)


def titulo():
    n = R * 6
    t = np.arange(n) / R
    x = sum(np.sin(2 * np.pi * f * t + i) * np.exp(-t / c) * a for i, (f, a, c) in enumerate(((36.7, 1.4, 2.2), (73.4, 1, 1.8), (110, .5, 1.2), (146.8, .3, .9))))
    return sala(x * np.minimum(1, t / .02) + filtro(r.normal(0, 1, n), 100, 900) * np.exp(-t / .12), 5, .45, 2500)


def anel(x, passa):
    """Emenda o fim no começo: os últimos `passa` segundos cruzam com os primeiros."""
    k = int(passa * R)
    f = np.linspace(0, 1, k)
    if x.ndim > 1:
        f = f[:, None]
    y = x[:-k].copy()
    y[:k] = y[:k] * f + x[-k:] * (1 - f)
    return y


def coracao():
    """Batida dupla de medo, 100 por minuto; repete."""
    n = int(R * 2.4)
    x = np.zeros(n)
    t = np.arange(int(R * .3)) / R
    for q, a in ((.05, 1), (.25, .6), (.65, 1), (.85, .6), (1.25, 1), (1.45, .6), (1.85, 1), (2.05, .6)):
        i = int(q * R)
        x[i:i + len(t)] += a * np.sin(2 * np.pi * (52 * t - 30 * t * t)) * np.exp(-t / .055) * np.minimum(1, t / .006)
    return x


def respira():
    """Criança escondida, prendendo o ar: inspira curto, solta tremido; repete."""
    n = int(R * 4.2)
    x = np.zeros(n)
    for q, d, g, a in ((.1, .45, 2100, .8), (.75, .70, 1300, 1), (1.75, .35, 2300, .7), (2.0, .30, 2300, .8), (2.6, .95, 1200, .9)):
        k = int(d * R)
        t = np.arange(k) / R
        e = np.sin(np.pi * t / d) ** 1.3 * (1 + .35 * np.sin(2 * np.pi * 11 * t))
        i = int(q * R)
        x[i:i + k] += a * filtro(r.normal(0, 1, k), g * .55, g * 1.9) * e
    return x


def passos():
    """Duas pessoas correndo sobre folhas; repete a cada 2,96 s, no passo da animação."""
    n = int(R * 2.96)
    x = np.zeros(n + R)
    for passo, peso, grave in ((.37, 1, 85), (.185, .45, 130)):
        for k in range(int(round(2.96 / passo))):
            i = int((k * passo + r.uniform(0, .012)) * R)
            t = np.arange(int(R * .16)) / R
            b = np.sin(2 * np.pi * grave * t) * np.exp(-t / .025) + .55 * filtro(r.normal(0, 1, len(t)), 900, 6500) * np.exp(-t / .045) * r.uniform(.6, 1.2)
            x[i:i + len(t)] += b * peso * r.uniform(.8, 1)
    x[:R] += x[n:]
    return x[:n]


def incendio():
    """A aldeia queimando ao longe: rugido, estalos e madeira que cede; repete."""
    n = R * 14
    x = filtro(r.normal(0, 1, n), 40, 420) * (1 + .5 * lento(n, 1.5)) * 1.2 + filtro(r.normal(0, 1, n), 700, 3500) * (1 + .6 * lento(n, 4)) * .10
    for _ in range(90):
        i, t = r.integers(0, n - R), np.arange(int(R * .05)) / R
        x[i:i + len(t)] += filtro(r.normal(0, 1, len(t)), 900, 7000) * np.exp(-t / .006) * r.uniform(.2, 1.1)
    for q in (3.1, 8.7):
        i, t = int(q * R), np.arange(int(R * 1.3)) / R
        x[i:i + len(t)] += filtro(r.normal(0, 1, len(t)), 60, 600) * np.exp(-t / .35) * 2
    return anel(x, 2.)


def ninar():
    """Canção de ninar em caixinha de música, no tom da voz da luz, com o fim em suspenso."""
    comp = .52
    notas = ((0, 74), (1, 69), (2, 77), (3, 76), (4, 74), (6, 72), (7, 69), (8, 70), (9, 69), (10, 65), (12, 67), (13, 69), (14, 64), (16, 74), (17, 69), (18, 77), (19, 81), (20, 79),
             (22, 77), (23, 76), (24, 74), (25, 70), (26, 73))
    baixo = ((0, 50), (4, 46), (8, 43), (12, 45), (16, 50), (20, 46), (24, 45))
    n = int(R * (comp * 28 + 5))
    x = np.zeros(n)
    for lista, a, dec in ((notas, 1, 1.1), (baixo, .55, 2.6)):
        for q, m in lista:
            i = int((q * comp * (1 + .004 * q) + r.uniform(0, .02)) * R)
            t = np.arange(min(n - i, int(R * 4))) / R
            f = HZ(m) * (1 + r.normal(0, .0012))
            x[i:i + len(t)] += a * r.uniform(.75, 1) * sum(g * np.sin(2 * np.pi * f * k * t) * np.exp(-t * k ** .7 / dec) for k, g in ((1, 1), (2.76, .22), (5.4, .07), (2, .12)))
    return sala(x, 4.5, .55, 3800)


def susto():
    """O ar que entra de uma vez quando ele acorda, e o baque grave do coração."""
    n = int(R * 2.2)
    t = np.arange(n) / R
    ar = filtro(r.normal(0, 1, n), 700, 3200) * np.clip(t / .32, 0, 1) ** 2 * (t < .36) + filtro(r.normal(0, 1, n), 500, 1900) * np.exp(-((t - .95) / .22) ** 2) * .5
    baque = np.sin(2 * np.pi * (48 * t - 6 * t * t)) * np.exp(-t / .45) * np.minimum(1, t / .004)
    return ar * .8 + baque * 1.1


def garganta(dur, f0, f1, aspero, corta, sala_s=2.2, tremor=17):
    """Voz da criatura: serra grave com ar passando por formantes que se movem."""
    n = int(R * dur)
    t = np.arange(n) / R
    f = (f0 + (f1 - f0) * (t / dur) ** .7) * (1 + .06 * np.sin(2 * np.pi * tremor * t)) * (1 + .05 * lento(n, 14, -1, 1))
    p = np.cumsum(f) / R
    voz_ = sum((np.mod(p * k, 1) - .5) * a for k, a in ((1, 1), (1.49, .7), (.5, .8)))
    ar = r.normal(0, 1, n)
    x = filtro(voz_ * (1 + aspero * ar), 70, corta) + .55 * filtro(ar * np.abs(voz_), 900, 5200)
    x = np.tanh(x * 2.4) * np.sin(np.pi * np.clip(t / dur, 0, 1) ** .55) ** .8
    return sala(x, sala_s, .45, 2400)


def criatura_bate():
    """Garra no corpo: pancada surda e rasgo."""
    n = int(R * .5)
    t = np.arange(n) / R
    return np.sin(2 * np.pi * (95 * t - 70 * t * t)) * np.exp(-t / .07) + .5 * filtro(r.normal(0, 1, n), 700, 3800) * np.exp(-t / .05) + .3 * filtro(r.normal(0, 1, n), 250, 900) * np.exp(-t / .12)


def criatura_morte():
    a, b = garganta(1.8, 150, 38, .9, 1500, 3.4, 11), filtro(r.normal(0, 1, R * 5), 200, 1800)
    t = np.arange(len(b)) / R
    b *= np.clip((t - .9) / .9, 0, 1) * np.exp(-np.maximum(0, t - 1.6) / .9)
    a = np.pad(a, (0, max(0, len(b) - len(a))))[:len(b)]
    return a / np.abs(a).max() + .5 * b / np.abs(b).max()


def fogo_junta():
    """O ar puxado para a palma, com um tom que sobe."""
    n = int(R * .85)
    t = np.arange(n) / R
    k = t / .85
    x = filtro(r.normal(0, 1, n), 180, 1500) * k ** 1.6 + .35 * np.sin(2 * np.pi * np.cumsum(180 + 420 * k ** 2) / R) * k ** 2 + .25 * filtro(r.normal(0, 1, n) * (r.random(n) < .004), 900, 6000) * 14 * k
    return sala(x * np.minimum(1, (.85 - t) / .03), 1.2, .3, 3500)


def fogo_lanca():
    n = int(R * .9)
    t = np.arange(n) / R
    x = filtro(r.normal(0, 1, n), 90, 1300) * np.exp(-t / .22) * np.minimum(1, t / .015) + .7 * np.sin(2 * np.pi * (120 * t - 60 * t * t)) * np.exp(-t / .11)
    return sala(x, 1.4, .3, 2600)


def fogo_bate():
    n = int(R * 1.8)
    t = np.arange(n) / R
    x = 1.3 * np.sin(2 * np.pi * (78 * t - 18 * t * t)) * np.exp(-t / .22) + filtro(r.normal(0, 1, n), 60, 2200) * np.exp(-t / .16) * np.minimum(1, t / .004)
    x += .5 * filtro(r.normal(0, 1, n), 300, 1500) * np.exp(-t / .6) * lento(n, 24) + .4 * filtro(r.normal(0, 1, n) * (r.random(n) < .003), 1200, 7000) * 12 * np.exp(-t / .5)
    return sala(np.tanh(x * 1.4), 2.2, .32, 2600)


def impacto():
    """Madeira dura em carne seca: estalo, corpo grave e lascas."""
    n = int(R * .42)
    t = np.arange(n) / R
    return 1.2 * np.sin(2 * np.pi * (125 * t - 110 * t * t)) * np.exp(-t / .05) + .8 * filtro(r.normal(0, 1, n), 1200, 6500) * np.exp(-t / .012) + .45 * filtro(r.normal(0, 1, n), 300, 1500) * np.exp(-t / .06)


def chao_bate():
    n = int(R * 1.3)
    t = np.arange(n) / R
    x = 1.5 * np.sin(2 * np.pi * (62 * t - 20 * t * t)) * np.exp(-t / .20) + .8 * filtro(r.normal(0, 1, n), 50, 900) * np.exp(-t / .10)
    x += .4 * filtro(r.normal(0, 1, n) * (r.random(n) < .012), 400, 5000) * 6 * np.exp(-t / .35)
    return sala(np.tanh(x * 1.5), 1.6, .25, 2000)


def tom(fs, dur, sobe, cai, brilho=3):
    n = int(R * dur)
    t = np.arange(n) / R
    x = sum(np.sin(2 * np.pi * f * k * t + r.random() * 6) / k ** 1.4 for f in fs for k in range(1, brilho + 1))
    return x * np.minimum(1, t / sobe) * np.exp(-np.maximum(0, t - sobe) / cai)


def selo():
    x = tom((147, 220, 294, 441), 1.6, .02, .5, 4)
    t = np.arange(len(x)) / R
    return sala(x + 2.0 * filtro(r.normal(0, 1, len(x)), 2500, 9000) * np.exp(-t / .25) * .5, 2.4, .45, 4500)


def peso_sobe():
    n = int(R * .95)
    t = np.arange(n) / R
    k = t / .95
    f = np.cumsum(38 + 60 * k ** 2) / R
    x = 1.4 * np.sin(2 * np.pi * f) * k ** .5 + .5 * np.sin(2 * np.pi * f * 3.01) * k + .5 * filtro(r.normal(0, 1, n), 80, 600) * k ** 2
    x += .25 * filtro(r.normal(0, 1, n) * (r.random(n) < .006), 500, 4000) * 9 * k
    return sala(x * np.minimum(1, (.95 - t) / .04), 1.4, .3, 1800)


def peso_bate():
    n = int(R * 2.2)
    t = np.arange(n) / R
    x = 1.8 * np.sin(2 * np.pi * (48 * t - 9 * t * t)) * np.exp(-t / .38) + 1.0 * filtro(r.normal(0, 1, n), 40, 1200) * np.exp(-t / .14)
    x += .6 * filtro(r.normal(0, 1, n) * (r.random(n) < .010), 300, 4500) * 7 * np.exp(-t / .5)
    return sala(np.tanh(x * 1.8), 2.8, .35, 1700)


def travessia():
    n = int(R * .7)
    t = np.arange(n) / R
    f = 300 + 1500 * np.exp(-((t - .24) / .10) ** 2)
    x = filtro(r.normal(0, 1, n), 700, 7000) * np.exp(-((t - .25) / .09) ** 2) + .5 * np.sin(2 * np.pi * np.cumsum(f) / R) * np.exp(-((t - .27) / .12) ** 2)
    return sala(x, 1.8, .4, 5000)


def corte_luz():
    x = tom((1320, 1980, 2790), .5, .002, .09, 2)
    t = np.arange(len(x)) / R
    return sala(x * .5 + 1.5 * filtro(r.normal(0, 1, len(x)), 2500, 11000) * np.exp(-t / .03) + np.sin(2 * np.pi * 110 * t) * np.exp(-t / .06), 1.2, .35, 6500)


def voz_grita():
    """Um grito humano grave empilhado em coro, com o ar rasgando por cima."""
    a = garganta(1.1, 130, 92, .55, 2400, 3.0, 9)
    b = coro(1.6, (98, 147, 196, 294), .03, .5, .3)
    n = max(len(a), len(b))
    x = np.pad(a / np.abs(a).max(), (0, n - len(a))) + .9 * np.pad(b / np.abs(b).max(), (0, n - len(b)))
    t = np.arange(n) / R
    return np.tanh(1.5 * (x + 1.2 * np.sin(2 * np.pi * (70 * t - 14 * t * t)) * np.exp(-t / .3) + .5 * filtro(r.normal(0, 1, n), 300, 3500) * np.exp(-t / .25)))


def sombra_seta():
    n = int(R * .8)
    t = np.arange(n) / R
    x = filtro(r.normal(0, 1, n), 150, 1400) * np.exp(-t / .2) * np.minimum(1, t / .02) + .7 * np.sin(2 * np.pi * np.cumsum(170 - 110 * t + 14 * np.sin(2 * np.pi * 31 * t)) / R) * np.exp(-t / .25)
    return sala(x, 1.8, .4, 1800)


def sombra_estoura():
    n = int(R * .9)
    t = np.arange(n) / R
    x = filtro(r.normal(0, 1, n), 120, 2600) * np.exp(-t / .10) + np.sin(2 * np.pi * (140 * t - 90 * t * t)) * np.exp(-t / .12) + .3 * filtro(r.normal(0, 1, n), 2500, 8000) * np.exp(-t / .22) * lento(n, 40)
    return sala(x, 1.6, .35, 2600)


def sombra_passo():
    n = int(R * .75)
    t = np.arange(n) / R
    return sala(filtro(r.normal(0, 1, n), 200, 2200) * np.exp(-((t - .22) / .15) ** 2) + .5 * np.sin(2 * np.pi * np.cumsum(80 + 90 * t) / R) * np.exp(-((t - .28) / .16) ** 2), 1.8, .5, 1600)


def espinho():
    n = int(R * .4)
    t = np.arange(n) / R
    return filtro(r.normal(0, 1, n), 500, 5200) * np.exp(-t / .045) * np.minimum(1, t / .008) + .9 * np.sin(2 * np.pi * (105 * t - 60 * t * t)) * np.exp(-t / .07) + .5 * filtro(r.normal(0, 1, n) * (r.random(n) < .03), 900, 6000) * 4 * np.exp(-t / .12)


def rebate():
    x = tom((520, 783, 1311, 2090), .9, .001, .16, 3)
    t = np.arange(len(x)) / R
    return sala(x + 2.0 * filtro(r.normal(0, 1, len(x)), 1500, 9000) * np.exp(-t / .015) + 1.5 * np.sin(2 * np.pi * 95 * t) * np.exp(-t / .07), 1.8, .35, 6000)


def grito(pontos, vogais, ar=.35, rouco=.25):
    """Uma voz de gente chamando: pontos = [(tempo, tom em Hz, volume)…]; vogais = [(tempo, F1, F2, F3)…], que a boca percorre."""
    dur = pontos[-1][0]
    n = int(dur * R)
    t = np.arange(n) / R
    q = np.array(pontos)
    f0 = np.interp(t, q[:, 0], q[:, 1]) * (1 + .018 * np.sin(2 * np.pi * 5.6 * t) + .010 * lento(n, 22, -1, 1))
    vol = np.interp(t, q[:, 0], q[:, 2])
    v = np.array(vogais)
    F = [np.interp(t, v[:, 0], v[:, k]) for k in (1, 2, 3)]
    fase = np.cumsum(f0) / R
    x = np.zeros(n)
    for h in range(1, 22):
        f = f0 * h
        g = sum(a * np.exp(-((f - c) / b) ** 2) for c, b, a in ((F[0], 130, 1), (F[1], 190, .62), (F[2], 260, .30))) + .03 / h
        x += g * np.sin(2 * np.pi * h * fase + h * .7) * (f < 9000)
    x *= 1 + rouco * lento(n, 60, -1, 1)
    x = x / np.abs(x).max() + ar * filtro(r.normal(0, 1, n), 900, 5200) * .35
    return x * vol


I_, O_, A_, E_ = (330, 2500, 3150), (520, 900, 2650), (900, 1450, 2800), (560, 2050, 2900)


def mae_longe():
    """Lio… lá na frente, no escuro."""
    x = grito([(0, 330, 0), (.10, 400, .8), (.42, 470, 1), (.62, 440, .9), (1.25, 395, .8), (1.7, 330, 0)], [(0, *I_), (.40, *I_), (.62, *O_), (1.7, *O_)], .5, .12)
    return sala(x, 4.2, .78, 2300)


def mae_grita():
    """LIO! De perto, com tudo o que ela tem."""
    x = grito([(0, 420, 0), (.05, 520, .9), (.28, 640, 1), (.42, 620, 1), (1.05, 560, .9), (1.45, 430, 0)], [(0, *I_), (.26, *I_), (.42, *O_), (1.45, 620, 1000, 2700)], .45, .42)
    return sala(np.tanh(x * 1.5), 2.2, .32, 5200)


def mae_buraco():
    """O mesmo nome, ouvido do fundo de um poço."""
    x = grito([(0, 380, 0), (.08, 470, .9), (.40, 560, 1), (.60, 540, 1), (1.5, 470, .85), (2.0, 360, 0)], [(0, *I_), (.38, *I_), (.60, *O_), (2.0, *O_)], .4, .3)
    y = sala(x, 5.0, .70, 1500)
    k = int(.31 * R)
    y[k:] += .5 * y[:-k].copy()
    return y


def gritaria():
    """Gente pedindo socorro ao longe, sem palavra que se entenda; repete."""
    n = R * 14
    x = np.zeros(n + R * 4)
    for _ in range(46):
        homem = r.random() < .45
        f, d = r.uniform(170, 290) if homem else r.uniform(340, 620), r.uniform(.5, 1.6)
        a, b = [(I_, O_), (A_, A_), (O_, O_), (E_, A_), (O_, O_)][r.integers(5)]
        k = .84 if homem else 1.0
        g = grito([(0, f * .8, 0), (.07, f, 1), (d * .5, f * r.uniform(1.02, 1.25), 1), (d, f * r.uniform(.65, .9), 0)], [(0, *(np.array(a) * k)), (d * .5, *(np.array(b) * k)), (d, *(np.array(b) * k))], .4, .4)
        i = r.integers(0, n - len(g))
        x[i:i + len(g)] += g * r.uniform(.25, 1)
    x = filtro(x[:n], 180, 3200)
    return sala(x, 3.5, .72, 2100, volta=True)


SONS = {
    "impacto": (impacto, .95), "chao_bate": (chao_bate, .95), "selo": (selo, .6), "peso_sobe": (peso_sobe, .8), "peso_bate": (peso_bate, .98), "travessia": (travessia, .75), "corte_luz": (corte_luz, .8),
    "voz_grita": (voz_grita, .95), "sombra_seta": (sombra_seta, .7), "sombra_estoura": (sombra_estoura, .75), "sombra_passo": (sombra_passo, .6), "espinho": (espinho, .7), "rebate": (rebate, .8),
    "alma": (lambda: sala(tom((587, 880, 1174), .7, .01, .18, 2), 1.6, .5, 6000), .4), "cura": (lambda: sala(tom((294, 370, 440, 587), 1.4, .12, .4, 2), 2.0, .5, 4000), .5), "aprende": (lambda: sala(tom((196, 294, 392, 587, 784), 2.0, .05, .6, 3), 2.6, .5, 5000), .6),
    "criatura_grito": (lambda: garganta(1.7, 95, 210, 1.1, 2600, 3.4), .9), "criatura_arma": (lambda: garganta(.7, 60, 120, .8, 1200, 1.2, 24), .6), "criatura_dano": (lambda: garganta(.45, 210, 120, 1., 2400, 1.4), .7),
    "criatura_morte": (criatura_morte, .85), "criatura_bate": (criatura_bate, .9), "fogo_junta": (fogo_junta, .6), "fogo_lanca": (fogo_lanca, .8), "fogo_bate": (fogo_bate, .95),
    "coracao": (coracao, .8), "respira": (respira, .35), "passos": (passos, .7), "incendio": (incendio, .6), "ninar": (ninar, .5), "susto": (susto, .9), "mae_longe": (mae_longe, .7), "mae_grita": (mae_grita, .85), "mae_buraco": (mae_buraco, .8), "gritaria": (gritaria, .6),
    "fogo": (fogo, .5), "fogo_frio": (fogo_frio, .5), "vento": (vento, .6), "riacho": (riacho, .5), "noite": (noite, .5), "madeira_1": (lambda: batida(175, .4, 2.2), .9), "madeira_2": (lambda: batida(205, .4, 2.6), .9),
    "madeira_3": (lambda: batida(150, .5, 3.0), .95), "assobio_1": (lambda: assobio(.42, 620), .5), "assobio_2": (lambda: assobio(.42, 760), .5), "assobio_forte": (lambda: assobio(.7, 380), .7),
    "quietude": (quietude, .55), "chamado": (chamado, .6), "luz_presenca": (luz_presenca, .5), "luz_surge": (luz_surge, .8), "voz_1": (lambda: voz((196, 294), 2.6), .6),
    "voz_2": (lambda: voz((220, 330), 2.2), .6), "estranho": (estranho, .7), "rosnado": (rosnado, .6), "porta": (porta, .5), "lenha": (lenha, .7), "aviso": (aviso, .5), "machadada": (machadada, .95), "pederneira": (pederneira, .55), "rangido": (rangido, .6), "fervura": (fervura, .5), "corte": (corte, .7), "mexe": (mexe, .4), "titulo": (titulo, .85)}

if __name__ == "__main__":
    os.makedirs(SAIDA, exist_ok=True)
    for nome, (fn, pico) in SONS.items():
        if len(sys.argv) < 2 or nome in sys.argv[1:]:
            r = np.random.default_rng(12 + len(nome))
            grava(nome, fn(), pico)
