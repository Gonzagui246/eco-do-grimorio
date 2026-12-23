"""Construções das aldeias: casas de pedra com andar de enxaimel, telhados de ardósia, paliçada, escadas, pontes, braseiros e raízes.

Tudo é montado num referencial próprio (Ref): a corre ao longo da fachada, b vai para o fundo, c sobe.
`ruina` vai de 0 (inteira) a 1 (só restos). `queima` escurece o que pegou fogo.
"""
import numpy as np
import arredores as A
import base
from base import amostra, cano, grade, peca, pedra, ruido, suave, torno


class Ref:
    """Ponto de apoio de uma construção: (x, y), giro em radianos e a altura do piso."""

    def __init__(s, x, y, ang=0.0, z=None):
        s.x, s.y, s.ang = x, y, ang
        s.z = A.Z(x, y) if z is None else z
        c, k = np.cos(ang), np.sin(ang)
        s.o, s.ea, s.eb = np.array([x, y, s.z]), np.array([c, k, 0.0]), np.array([-k, c, 0.0])

    def __call__(s, a, b, c=0.0):
        return s.o + s.ea * a + s.eb * b + np.array([0, 0, c])

    def v(s, a, b, c=0.0):
        return s.ea * a + s.eb * b + np.array([0, 0, c])

    def col(s, a, b, c0, c1, w, d, ang=0.0):
        p = s(a, b)
        A.col(p[0], p[1], s.z + c0, s.z + c1, w, d, s.ang + ang)


class Fuligem:
    """`with Fuligem(M, f):` multiplica a tinta do que for somado por f(P): o que queimou fica preto."""

    def __init__(s, M, f):
        s.M, s.f = M, f

    def __enter__(s):
        s.n = len(s.M.v)

    def __exit__(s, *_):
        for k in range(s.n, len(s.M.v)):
            s.M.t[k] = s.M.t[k] * s.f(s.M.v[k])


def queimado(R, alto=2.4, forca=.62, escala=1.1):
    """Preto onde o fogo lambeu: mais em cima, em manchas."""
    return lambda P: 1 - forca * np.clip(suave(.2, 1.0, (P[:, 2] - R.z) / alto) * .75 + ruido(P, escala, 512, 3) * .55 + .12, 0, 1)


# ------------------------------------------------------------------ paredes

def pedra_parede(M, R, p0, p1, topo, furos=(), esp=.46, malha=.10, solta=True, tinta=.44):
    """Parede de pedra de p0 a p1 (a, b). topo: altura ou função de s. furos: (s0, s1, c0, c1)."""
    q0, q1 = R(*p0), R(*p1)
    A.muro(M, q0[:2], q1[:2], topo if callable(topo) else (lambda s: topo), esp=esp, furos=furos, tinta=tinta, pedras=solta, malha=malha, chao_=R.z)


def caixilho(M, R, p0, p1, furos, esp=.46, tinta=.34):
    """Batentes e vergas de madeira grossa em volta das portas e janelas."""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    d = (p1 - p0) / np.linalg.norm(p1 - p0)
    n = np.array([-d[1], d[0]])
    for a, b, c0, c1 in furos:
        for lado in (-1, 1):
            e = n * lado * (esp / 2 + .015)
            q = lambda s, c: R(*(p0 + d * s + e), c)
            k = dict(cima=R.v(*n), passo=.3, chanfro=.02)
            peca(M, q(a - .02, max(c0, -.15)), q(a - .02, c1), .15, .11, "viga", bruto=.010, tinta=tinta, **k)
            peca(M, q(b + .02, max(c0, -.15)), q(b + .02, c1), .15, .11, "viga", bruto=.010, tinta=tinta, **k)
            peca(M, q(a - .24, c1 + .08), q(b + .24, c1 + .10), .13, .20, "viga", bruto=.014, tinta=tinta - .02, **k)
            if c0 > .3:
                peca(M, q(a - .16, c0 - .05), q(b + .16, c0 - .05), .17, .11, "viga", bruto=.010, tinta=tinta, **k)


def janela(M, R, p0, p1, furo, tinta=.30, luz=None):
    """Grade de pinázios; com `luz`, a lista recebe o vão, e o Godot acende um pano claro atrás."""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    d = (p1 - p0) / np.linalg.norm(p1 - p0)
    a, b, c0, c1 = furo
    q = lambda s, c: R(*(p0 + d * s), c)
    k = dict(passo=.5, chanfro=.01, bruto=.004, tinta=tinta, nx=1, ny=1)
    for t in (1 / 3, 2 / 3) if b - a > .8 else (.5,):
        peca(M, q(a + (b - a) * t, c0), q(a + (b - a) * t, c1), .05, .05, "viga", **k)
    for t in (.36, .70):
        peca(M, q(a, c0 + (c1 - c0) * t), q(b, c0 + (c1 - c0) * t), .05, .05, "viga", **k)
    if luz is not None:
        luz.append((q(a, c0), q(b, c0), c1 - c0))


def enxaimel(M, R, p0, p1, c0, c1, furos=(), falta=None, tinta=.40, reboco="caiado", semente=1):
    """Andar de madeira e barro: esteios, travessas, escoras e painéis de reboco. falta(s) -> altura até onde a parede existe."""
    p0, p1 = np.array(p0, float), np.array(p1, float)
    w = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / w
    n = np.array([-d[1], d[0]])
    q = lambda s, c, e=0.0: R(*(p0 + d * s + n * e), c)
    alto = (lambda s: c1) if falta is None else falta
    vaos = max(2, int(round(w / 1.25)))
    s = np.linspace(0, w, vaos + 1)
    fz = [(a, b, e - c0, f - c0) for a, b, e, f in furos]
    xs = np.linspace(0, w, 40)
    hs = np.array([alto(k) for k in xs])
    corta = lambda P, dd: P[:, 2] - R.z > np.interp((P - R(*p0)) @ R.v(*d), xs, hs) + (0 if falta is None else 1) * ruido(P, .25, semente + 4, 2) * .16
    for lado in (1, -1):                       # reboco dos dois lados, recuado da madeira
        rel = lambda P, U: ruido(P, .35, semente, 3) * .014 + ruido(P, .06, semente + 2, 2) * .004
        grade(M, q(0, c0, lado * .055), R.v(*d), (0, 0, 1), int(w / .16), max(2, int((c1 - c0) / .16)), w, c1 - c0, reboco, rel, 2.2, furos=fz,
              tinta=lambda P, U: tinta + .06 + ruido(P, .8, semente + 6, 3) * .10, corta=corta, vira=lado > 0)
    k = dict(mat="viga", passo=.45, chanfro=.022, bruto=.012, torto=.02, cima=R.v(*n))
    for x in s:
        h = min(c1, alto(x))
        if h > c0 + .3:
            peca(M, q(x, c0 - .04), q(x, h), .19, .20, tinta=tinta - .10 + base.rng.uniform(-.03, .03), quebra=(0, 0 if h >= c1 - .01 else .35), **k)
    for c, h in ((c0, .22), (c1, .20)):
        i = 0
        while i < vaos:
            j = i
            while j < vaos and min(alto(s[j]), alto(s[j + 1])) > c - .05:
                j += 1
            if j > i:
                peca(M, q(s[i] - .12, c), q(s[j] + .12, c), .22, h, tinta=tinta - .11, **k)
            i = max(j, i + 1)
    for i in range(vaos):
        a, b = s[i] + .08, s[i + 1] - .08
        if min(alto(a), alto(b)) < c1 - .1 or any(a < f[1] and b > f[0] for f in furos):
            continue
        m = (c0 + c1) / 2
        if (i + semente) % 3 == 0:
            peca(M, q(a, c0 + .1), q(b, c1 - .1), .13, .12, tinta=tinta - .09, **k)
            peca(M, q(b, c0 + .1), q(a, c1 - .1), .13, .12, tinta=tinta - .09, **k)
        elif (i + semente) % 3 == 1:
            peca(M, q(a, m), q(b, m), .13, .13, tinta=tinta - .09, **k)
        else:
            peca(M, q(a, c0 + .1), q(b, c1 - .1), .13, .12, tinta=tinta - .09, **k)


# ------------------------------------------------------------------ telhados

def caixinhas(M, C, ex, ey, ez, tam, mat, tinta, metros=.8):
    """Muitas lascas de uma vez: centros C (n, 3), eixos (iguais para todas ou um por peça) e tamanhos (n, 3). Sem a face de baixo."""
    n = len(C)
    if not n:
        return
    C, tam = np.asarray(C, float), np.asarray(tam, float) / 2
    s = np.array([[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1], [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]], float)
    f = np.array([[4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]])
    l = s[None] * tam[:, None]
    ex, ey, ez = (np.broadcast_to(np.asarray(e, float), (n, 3)) for e in (ex, ey, ez))
    P = C[:, None] + l[..., :1] * ex[:, None] + l[..., 1:2] * ey[:, None] + l[..., 2:] * ez[:, None]
    of = base.rng.uniform(0, 1, (n, 1, 1, 2))
    q = l[:, f]                                                             # cada face com os vértices dela: arestas vivas
    k = np.arange(5)[None, :, None, None]
    U = np.where(k == 0, q[..., :2], np.where(k % 2 == 1, q[..., [0, 2]], q[..., [1, 2]])) / metros + of
    V = P[:, f].reshape(-1, 3)
    M.junta(V, U.reshape(-1, 2), np.arange(len(V)).reshape(-1, 4), mat, np.repeat(np.broadcast_to(np.asarray(tinta, float), (n,)), 20))


def agua_de_telhado(M, o, eu, ev, W, H, mat="ardosia", tem=None, tinta=.42, lasca=(.34, .42), esp=.028, forro=True):
    """Um lado do telhado: o = canto da cumeeira, eu ao longo dela, ev descendo. tem(u, v) -> bool diz onde ainda há telha."""
    o, eu, ev = (np.asarray(k, float) for k in (o, eu, ev))
    nz = np.cross(eu, ev)
    nz = nz / np.linalg.norm(nz) * (1 if nz[2] > 0 else -1)
    passo = lasca[1] * .60
    C, T, TT = [], [], []
    for j in range(int(np.ceil(H / passo))):
        u = -base.rng.uniform(0, lasca[0])
        while u < W:
            w = lasca[0] * base.rng.uniform(.65, 1.25)
            v = j * passo + base.rng.normal(0, .012)
            m = u + w / 2
            if 0 < m < W and (tem is None or tem(m, v)) and base.rng.random() > .012:
                C.append(o + eu * m + ev * (v + lasca[1] / 2) + nz * (.030 + base.rng.uniform(0, .014)))
                T.append((w * .97, lasca[1] * base.rng.uniform(.92, 1.08), esp * base.rng.uniform(.8, 1.3)))
                TT.append(tinta + base.rng.normal(0, .055))
            u += w
    if C:
        inc = .07                              # a borda de baixo levanta: cada fiada cobre a seguinte
        ey = ev * np.cos(inc) + nz * np.sin(inc)
        ez = np.cross(eu, ey)
        sinal = 1 if ez @ nz > 0 else -1
        caixinhas(M, C, eu * sinal, ey, ez * sinal, T, mat, TT)
    if forro:                                  # tábuas por baixo
        nu, nv = max(2, int(W / .5)), max(2, int(H / .5))
        cort = None if tem is None else (lambda P, d: np.array([not tem((q - o) @ eu, (q - o) @ ev) for q in P]))
        for vira in (False, True):
            grade(M, o - nz * (.03 if vira else .0), eu, ev, nu, nv, W, H, "tabuas", lambda P, U: P[:, 0] * 0, 1.6, tinta=.24, corta=cort, vira=vira)


def telhado(M, R, a, b, c, alto, beira=.45, mat="ardosia", ruina=0.0, semente=1, tinta=.42, caibros=True, lasca=(.34, .42), queima=0.0):
    """Duas águas com a cumeeira ao longo de a (meias medidas a e b), a partir da altura c. ruina: quanto do telhado já caiu."""
    com = np.hypot(b + beira, alto * (b + beira) / b)
    for lado in (-1, 1):
        ev = R.v(0, lado * b, -alto)
        ev /= np.linalg.norm(ev)
        o = R(-a - beira, 0, c + alto)
        W = 2 * (a + beira)

        def tem(u, v, lado=lado):
            k = ruido(np.array([[u, v, lado * 3.1]]), 1.5, semente, 3)[0] * .5 + .5
            return k > ruina * (1.05 - .30 * abs(u / W - .5) * 2)
        agua_de_telhado(M, o, R.v(1, 0), ev, W, com, mat, None if ruina <= 0 else tem, tinta, lasca)
        if caibros:
            n = max(3, int(W / .95))
            for i in range(n + 1):
                p = o + R.v(1, 0) * (W * i / n) - np.array([0, 0, .13])
                fim = com * (1 if ruina < .3 or base.rng.random() > ruina * .55 else base.rng.uniform(.3, .75))
                if ruina > .5 and base.rng.random() < (ruina - .5) * .7:
                    continue
                peca(M, p, p + ev * fim, .11, .15, "viga", cima=(0, 0, 1), passo=.55, chanfro=.018, bruto=.012, torto=.03, tinta=.30 - .16 * queima, quebra=(0, .3 if fim < com else 0), nx=2, ny=2)
    if ruina < .75:
        peca(M, R(-a - beira, 0, c + alto - .10), R(a + beira, 0, c + alto - .08), .18, .20, "viga", passo=.5, chanfro=.03, bruto=.014, torto=.05, tinta=.30 - .16 * queima)
    if ruina < .15:                            # cumeeira de pedras deitadas
        u = -a - beira
        while u < a + beira:
            w = base.rng.uniform(.30, .44)
            pedra(M, R(u + w / 2, 0, c + alto + .05), (w, .34, .10), eixo=np.array([R.ea, R.eb, [0, 0, 1.0]]), n=4, bruto=.06, lascas=4, mat=mat if mat == "ardosia" else "entulho", tinta=tinta - .04)
            u += w


def empena(M, R, a, b, c, alto, lado, mat="caiado", tinta=.40, falta=1.0):
    """O triângulo de cada ponta, com esteios à vista."""
    o = R(lado * a, -b, c)
    corta = lambda P, d: (P[:, 2] - R.z - c) > (alto * (1 - np.abs((P - R.o) @ R.eb) / b)) * falta + ruido(P, .3, 77, 2) * .12 * (falta < 1)
    for vira in (False, True):
        grade(M, o + R.ea * (.055 if not vira else -.055), R.eb, (0, 0, 1), int(2 * b / .16), int(alto / .16), 2 * b, alto, mat, lambda P, U: ruido(P, .35, 5, 3) * .012, 2.2,
              tinta=lambda P, U: tinta + ruido(P, .8, 9, 3) * .10, corta=corta, vira=vira)
    k = dict(mat="viga", passo=.5, chanfro=.022, bruto=.012, torto=.02, cima=R.ea)
    for y in (-.5, 0, .5):
        h = alto * (1 - abs(y)) * falta
        if h > .4:
            peca(M, R(lado * a, y * b, c), R(lado * a, y * b, c + h), .16, .18, tinta=tinta - .10, **k)
    if falta > .9:
        peca(M, R(lado * a, -b * .5, c + alto * .46), R(lado * a, b * .5, c + alto * .46), .16, .15, tinta=tinta - .10, **k)
        for s in (-1, 1):
            peca(M, R(lado * a, s * b, c - .02), R(lado * a, 0, c + alto), .18, .18, tinta=tinta - .11, **k)


def chamine(M, R, a, b, c0, c1, w=.9, d=.8, tinta=.42):
    """Chaminé de pedra com coroa."""
    p = lambda x, y, z: R(a + x, b + y, z)
    for i, (x, y, q) in enumerate(((0, -d / 2, w), (0, d / 2, w), (-w / 2, 0, d), (w / 2, 0, d))):
        na = i >= 2
        o = p(x if na else -w / 2, -d / 2 if na else y, c0)
        grade(M, o, R.eb if na else R.ea, (0, 0, 1), max(3, int(q / .12)), max(4, int((c1 - c0) / .12)), q, c1 - c0, "muro",
              lambda P, U: amostra(A.ALT, U[:, 0], U[:, 1]) * .06 - .01 + ruido(P, .5, 31, 2) * .03, 1.6, uv0=(i * .31, .2),
              tinta=lambda P, U: tinta - .16 * suave(c1 - 1.2, c1, P[:, 2] - R.z), vira=i in (1, 2))
    for k in range(2):
        z = c1 - .06 + k * .16
        q = .10 - .05 * k
        for x, y, tx, ty in ((0, -d / 2, w + .22, .26), (0, d / 2, w + .22, .26), (-w / 2, 0, .26, d - .05), (w / 2, 0, .26, d - .05)):
            pedra(M, p(x * (1 + q), y * (1 + q), z), (tx, ty, .17), eixo=np.array([R.ea, R.eb, [0, 0, 1.0]]), n=5, bruto=.06, lascas=6, mat="entulho", tinta=tinta - .12)


# ------------------------------------------------------------------ casa inteira

def casa(M, R, w, d, h1=2.5, h2=2.2, cume=2.2, ruina=0.0, queima=0.0, porta=.5, semente=1, mat="ardosia", acesa=None, com_chamine=True, balanco=.28, porta_atras=False):
    """Térreo de pedra, andar de enxaimel um pouco saliente e telhado. `porta`: posição na fachada (0 a 1). `acesa`: lista que recebe as janelas com luz."""
    a, b = w / 2, d / 2
    r = np.random.default_rng(semente * 77 + 5)
    p = [(-a, -b), (a, -b), (a, b), (-a, b)]
    x = w * porta
    f_frente = [(x - .55, x + .55, -.5, 2.05)] + [(w * s - .42, w * s + .42, .95, 1.75) for s in (.18, .82) if abs(w * s - x) > 1.35]
    f_lado = [(d * .5 - .45, d * .5 + .45, .95, 1.75)]
    f_fundo = [(w * .5 - .55, w * .5 + .55, -.5, 2.05)] if porta_atras else [(w * .62 - .40, w * .62 + .40, .95, 1.75)]
    cor = (lambda q: 1.0) if queima <= 0 else queimado(R, h1 + h2, .72 * queima)

    def corte(comp, k):
        if ruina < .35:
            return h1
        return A.quebrado(np.clip(r.uniform(h1 * (1.15 - ruina), h1 * 1.05, 6), .3, h1), comp, k + semente * 9)
    with Fuligem(M, cor):
        for i, (q0, q1, fu, comp) in enumerate(((p[0], p[1], f_frente, w), (p[1], p[2], f_lado, d), (p[2], p[3], f_fundo, w), (p[3], p[0], f_lado, d))):
            pedra_parede(M, R, q0, q1, corte(comp, i), fu, solta=ruina >= .35)
            if ruina < .8:
                caixilho(M, R, q0, q1, fu if ruina < .5 else fu[:1])
            if ruina < .5:
                for f in fu:
                    if f[2] > 0:
                        janela(M, R, q0, q1, f, luz=acesa)
        for x0, y0 in p:                       # cunhais
            z, k = 0.0, 0
            while z < h1 - .1 and ruina < .6:
                t = r.uniform(.28, .38)
                l = (.62, .40) if k % 2 else (.40, .62)
                pedra(M, R(x0 - np.sign(x0) * (l[0] / 2 - .27), y0 - np.sign(y0) * (l[1] / 2 - .27), z + t / 2), (*l, t - .015), eixo=np.array([R.ea, R.eb, [0, 0, 1.0]]), n=5, bruto=.05, lascas=6,
                      mat="entulho", tinta=.44 + r.uniform(-.06, .06))
                z += t
                k += 1
        topo, aa, bb = h1, a, b
        if h2 > 0:
            aa, bb = a + balanco, b + balanco
            q = [(-aa, -bb), (aa, -bb), (aa, bb), (-aa, bb)]
            for x0 in np.arange(-a + .2, a, .75):   # pontas das vigas que sustentam o balanço
                peca(M, R(x0, -bb - .10, h1 + .09), R(x0, bb + .10, h1 + .09), .15, .19, "viga", passo=.8, chanfro=.02, bruto=.010, tinta=.30, nx=2, ny=2)
            for i in range(4):
                comp = 2 * (aa if i % 2 == 0 else bb)
                falta = None
                if ruina > .2:
                    f = A.quebrado(np.clip(h1 + .2 + h2 * r.uniform(1.25 - ruina * 1.5, 1.3 - ruina * .4, 5), h1 + .2, h1 + .2 + h2), comp, 40 + i + semente)
                    falta = lambda s, f=f: min(h1 + .2 + h2, f(s))
                jan = [(comp * s - .40, comp * s + .40, h1 + .95, h1 + 1.85) for s in ((.27, .73) if comp > 4.5 else (.5,))]
                enxaimel(M, R, q[i], q[(i + 1) % 4], h1 + .2, h1 + .2 + h2, jan, falta, semente=semente + i)
                if ruina < .4:
                    for f in jan:
                        janela(M, R, q[i], q[(i + 1) % 4], f, luz=acesa)
            topo = h1 + .2 + h2
        if ruina < .92:
            if ruina < .75:
                for lado in (-1, 1):
                    empena(M, R, aa, bb, topo, cume, lado, falta=1.0 if ruina < .3 else 1.0 - ruina * r.uniform(.2, .9))
            telhado(M, R, aa, bb, topo + .05, cume, ruina=0 if ruina < .12 else min(.98, ruina * 1.15), semente=semente, mat=mat, queima=queima)
        if com_chamine:
            chamine(M, R, a - .55, .3, 0 if ruina > .4 else topo - .4, topo + cume * (1.12 if ruina < .7 else .55), tinta=.44)
        grade(M, R(-a, -b, -.03), R.ea, R.eb, max(3, int(w / .5)), max(3, int(d / .5)), w, d, "laje" if queima <= 0 else "fuligem", lambda P, U: ruido(P, .5, 3) * .01, 1.6, tinta=.34)
    if ruina > .3:                             # o que caiu
        for k in range(int(5 + ruina * 9)):
            o = R(r.uniform(-a, a) * .8, r.uniform(-b, b) * .8, r.uniform(.6, h1 + 1.0) * (1 if k % 2 else .4))
            e = R(r.uniform(-a, a), r.uniform(-b, b), .10)
            peca(M, o, e, .15, .17, "viga", passo=.4, chanfro=.03, bruto=.022, torto=.05, tinta=.13 + .10 * (1 - queima), quebra=(.25, .2))
        for k in range(int(3 + ruina * 4)):
            q = R(*[(r.uniform(-a, a), -b - .5), (a + .5, r.uniform(-b, b)), (r.uniform(-a, a), b + .5), (-a - .5, r.uniform(-b, b))][r.integers(4)])
            A.entulho(M, q[0], q[1], r.uniform(.7, 1.3), 9, (.10, .34))


# ------------------------------------------------------------------ peças de rua

def tora(M, p0, p1, raio, tinta=.38, seg=9, ponta=False):
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    pts = [p0, p0 * .5 + p1 * .5 + base.rng.normal(0, .02, 3), p1]
    rr = [raio * 1.05, raio, raio * .92]
    if ponta:
        d = (p1 - p0) / np.linalg.norm(p1 - p0)
        pts += [p1 + d * raio * 2.4]
        rr += [raio * .10]
    cano(M, pts, rr, "tronco", seg, tinta, metros=.6, trança=.03, liso=2)


def palicada(M, p0, p1, alto=2.7, tinta=.30, torta=.05, falhas=(), queima=None):
    """Troncos fincados lado a lado, apontados. falhas: trechos (s0, s1) abertos."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    w = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / w
    s, r = 0.0, base.rng
    while s < w:
        q = r.uniform(.12, .165)
        m = s + q
        if not any(a < m < b for a, b in falhas):
            p = p0 + d * m + r.normal(0, .025, 2)
            g = A.Z(*p)
            h = alto * r.uniform(.90, 1.08)
            t = tinta + r.uniform(-.06, .06)
            if queima is not None:
                k = float(queima(p))
                h *= 1 - .75 * k * r.uniform(.4, 1)
                t *= 1 - .6 * k
            tora(M, (*p, g - .45), (*(p + r.normal(0, torta, 2)), g + h), q, t, 8, ponta=True)
        s += q * 1.92
    ini = 0.0
    for a, b in list(falhas) + [(w, w)]:
        if a - ini > .3:
            m = p0 + d * (ini + a) / 2
            z0, z1 = A.Z(*(p0 + d * ini)), A.Z(*(p0 + d * a))
            A.col(*m, min(z0, z1) - .5, max(z0, z1) + alto + .8, a - ini, .42, np.arctan2(d[1], d[0]))
        ini = b


def escadaria(M, p0, p1, w, z0, z1, mat="laje", tinta=.36):
    """Degraus de pedra de p0 (z0) a p1 (z1). A colisão é uma rampa."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / c
    n = np.array([-d[1], d[0]])
    k = max(2, int(round(abs(z1 - z0) / .17)))
    e = np.array([[*d, 0], [*n, 0], [0, 0, 1.0]])
    for i in range(k):
        z = z0 + (z1 - z0) * (i + 1) / k
        m = p0 + d * c * (i + .5) / k
        q = -w / 2
        while q < w / 2 - .05:
            l = min(base.rng.uniform(.5, .9), w / 2 - q)
            pedra(M, (*(m + n * (q + l / 2)), z - .13), (c / k * 1.12, l - .012, .26), eixo=e, n=6, bruto=.035, lascas=4, redondo=.1, mat=mat, tinta=tinta + base.rng.uniform(-.05, .05))
            q += l
    A.COL.append(((*(p0 + d * c / 2), (z0 + z1) / 2 - .12), (w, np.hypot(c, z1 - z0) + .3, .24), np.arctan2(d[1], d[0]) - np.pi / 2, np.arctan2(z1 - z0, c)))


def balaustrada(M, p0, p1, z0, z1, alto=.95, tinta=.44, quebra=None, col=True):
    """Mureta de pedra talhada: pilaretes, colunetas e parapeito. quebra: (s0, s1) onde caiu."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / c
    n = np.array([-d[1], d[0]])
    e = np.array([[*d, 0], [*n, 0], [0, 0, 1.0]])
    z = lambda s: z0 + (z1 - z0) * s / c
    k = max(1, int(round(c / 1.9)))
    foi = lambda s: bool(quebra) and quebra[0] < s < quebra[1]
    for i in range(k + 1):
        s = c * i / k
        if not foi(s):
            pedra(M, (*(p0 + d * s), z(s) + alto / 2 - .1), (.36, .36, alto + .2), eixo=e, n=6, bruto=.04, lascas=5, mat="entulho", tinta=tinta)
            pedra(M, (*(p0 + d * s), z(s) + alto + .10), (.48, .48, .14), eixo=e, n=5, bruto=.04, lascas=5, mat="entulho", tinta=tinta + .03)
    q = 0.0
    while q < c - .02:
        l = min(base.rng.uniform(.55, .95), c - q)
        s = q + l / 2
        if not foi(s):
            for alt, larg, h in ((alto - .06, .30, .17), (.10, .32, .24)):
                pedra(M, (*(p0 + d * s), z(s) + alt), (l - .012, larg, h), eixo=e, n=5, bruto=.045, lascas=5, mat="entulho", tinta=tinta + base.rng.uniform(-.05, .05))
            for t in (.28, .74):
                pedra(M, (*(p0 + d * (q + l * t)), z(s) + alto * .5), (.15, .16, alto * .72), eixo=e, n=4, bruto=.05, lascas=3, mat="entulho", tinta=tinta)
        q += l
    if col:
        for a, b in ((0, c),) if not quebra else ((0, quebra[0]), (quebra[1], c)):
            if b - a > .3:
                A.col(*(p0 + d * (a + b) / 2), min(z(a), z(b)) - .3, max(z(a), z(b)) + alto + .5, b - a, .36, np.arctan2(d[1], d[0]))


def ponte_de_pedra(M, p0, p1, w, z0, z1, flecha=.8, agua=-1.6, tinta=.42):
    """Ponte em arco: tabuleiro de lajes, aduelas e muretas. Devolve a altura do tabuleiro em função de s."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    c = np.linalg.norm(p1 - p0)
    d = (p1 - p0) / c
    n = np.array([-d[1], d[0]])
    ang = np.arctan2(d[1], d[0])
    piso = lambda s: z0 + (z1 - z0) * s / c + flecha * np.sin(np.pi * np.clip(s / c, 0, 1))

    def eixo(s):
        inc = np.arctan2(piso(s + .1) - piso(s - .1), .2)
        return np.array([[*(d * np.cos(inc)), np.sin(inc)], [*n, 0], [*(-d * np.sin(inc)), np.cos(inc)]])
    k = int(c / .55)
    for i in range(k):
        s = c * (i + .5) / k
        q = -w / 2
        while q < w / 2 - .05:
            l = min(base.rng.uniform(.45, .85), w / 2 - q)
            pedra(M, (*(p0 + d * s + n * (q + l / 2)), piso(s) - .10), (c / k * 1.05, l - .012, .22), eixo=eixo(s), n=5, bruto=.03, lascas=4, redondo=.1, mat="laje", tinta=tinta - .06 + base.rng.uniform(-.05, .05))
            q += l
        if i % 2 == 0:                          # colisão em pranchas de dois passos
            t = s + c / k / 2
            A.COL.append(((*(p0 + d * t), piso(t) - .15), (w, c / k * 2.15, .30), ang - np.pi / 2, np.arctan2(piso(s + c / k) - piso(s), c / k)))
    vao = c * .36                               # arco: aduelas nas duas faces, tímpano e o céu do vão
    alto = min(piso(c / 2) - .55 - agua, vao * 1.15)
    m = p0 + d * c / 2
    for lado in (-1, 1):
        for an in np.linspace(.06, np.pi - .06, 19):
            tg = np.array([*(-d * np.sin(an)), np.cos(an) * alto / vao])
            tg /= np.linalg.norm(tg)
            pedra(M, (*(m + d * vao * np.cos(an) + n * lado * (w / 2 - .02)), agua + alto * np.sin(an)), (.44, .46, .42), eixo=np.array([tg, [*n, 0], np.cross([*n, 0], tg)]), n=5, bruto=.05, lascas=5, mat="entulho", tinta=tinta)

        def corta(P, dd):
            s = (P[:, :2] - p0) @ d
            u = np.clip(np.abs(s - c / 2) / vao, 0, 1)
            return (P[:, 2] > piso(s) - .1) | (P[:, 2] < np.where(np.abs(s - c / 2) < vao, agua + alto * np.sqrt(1 - u ** 2), -99))
        H = piso(c / 2) - agua + .5
        grade(M, (*(p0 + n * lado * w / 2), agua - .4), (*d, 0), (0, 0, 1), int(c / .16), int(H / .16), c, H, "muro", lambda P, U: amostra(A.ALT, U[:, 0], U[:, 1]) * .06 - .01, 1.8,
              tinta=lambda P, U: tinta - .12 * (1 - suave(agua, agua + 1, P[:, 2])), corta=corta, vira=lado > 0)
    n2, m2 = 24, 8
    an, v = (k.ravel() for k in np.meshgrid(np.linspace(0, np.pi, n2), np.linspace(-w / 2, w / 2, m2), indexing="ij"))
    P = np.column_stack([m + np.outer(vao * np.cos(an), d) + np.outer(v, n), agua + alto * np.sin(an)])
    i, j = np.meshgrid(np.arange(n2 - 1), np.arange(m2 - 1), indexing="ij")
    q = (i * m2 + j).ravel()
    M.junta(P, np.column_stack([an * vao, v]) / 1.8, np.column_stack([q, q + 1, q + m2 + 1, q + m2]), "muro", tinta - .14)
    for lado in (-1, 1):
        s = 0.0
        while s < c - .02:
            l = min(base.rng.uniform(.6, .95), c - s)
            pedra(M, (*(p0 + d * (s + l / 2) + n * lado * (w / 2 - .16)), piso(s + l / 2) + .32), (l - .012, .34, .72), eixo=eixo(s + l / 2), n=5, bruto=.05, lascas=6, mat="entulho", tinta=tinta + base.rng.uniform(-.06, .06))
            s += l
        A.col(*(p0 + d * c / 2 + n * lado * (w / 2 - .16)), min(z0, z1) - .3, max(z0, z1) + flecha + 1.0, c, .34, ang)
    return piso


def poste(M, x, y, alto=2.5, lampioes=None, giro=0.0):
    """Poste de madeira com braço e lampião. lampioes recebe a posição da chama."""
    g = A.Z(x, y)
    d = np.array([np.cos(giro), np.sin(giro), 0])
    topo = np.array([x, y, g + alto])
    k = dict(mat="viga", passo=.4)
    peca(M, (x, y, g - .4), topo + [0, 0, .25], .15, .15, chanfro=.03, bruto=.014, torto=.03, tinta=.32, **k)
    peca(M, topo - d * .18, topo + d * .62, .10, .11, chanfro=.02, bruto=.010, tinta=.32, **k)
    peca(M, topo + [0, 0, -.52], topo + d * .42 + [0, 0, -.06], .07, .08, chanfro=.016, bruto=.008, tinta=.30, **k)
    for q in range(6):
        a = q * 1.05
        pedra(M, (x + .20 * np.cos(a), y + .20 * np.sin(a), g + .02), (.22, .18, .22), n=4, bruto=.10, lascas=5, mat="entulho", tinta=.40)
    A.col(x, y, g - .3, g + alto, .24, .24)
    if lampioes is not None:
        p = topo + d * .52 + [0, 0, -.42]
        base.prop("wooden_lantern_01", p + [0, 0, -.18], (0, 0, giro), .95, tris=2600, tinta=.42, obj="fora")
        cano(M, [topo + d * .52, topo + d * .52 + [0, 0, -.20]], .008, "ferro", 5, .5, liso=1)
        lampioes.append(tuple(p + [0, 0, .02]))


def barril(x, y, e=.8, tombado=None, z=None):
    """Barril em pé ou tombado (giro no chão)."""
    g = A.Z(x, y) if z is None else z
    if tombado is None:
        base.prop("wine_barrel_01", (x, y, g - .02), (0, 0, x * 7 % 6), e, tris=2200, tinta=.38, obj="fora")
        A.col(x, y, g - .1, g + .95 * e, .62 * e, .62 * e)
    else:
        base.prop("wine_barrel_01", (x, y, g + .02), (np.pi / 2, 0, tombado), e, tris=2200, tinta=.36, obj="fora")
        A.col(x, y, g - .1, g + .6 * e, .62 * e, .9 * e, tombado)


def braseiro(M, x, y, alto=.95, tinta=.44):
    """Pedestal de pedra com uma bacia de ferro. Devolve a altura do fogo."""
    g = A.Z(x, y)
    for k, (w, h, z) in enumerate(((.86, .16, .06), (.70, .13, .20), (.52, alto - .30, .27 + (alto - .30) / 2), (.68, .12, alto + .02))):
        pedra(M, (x, y, g + z), (w, w, h), n=6, bruto=.03, lascas=5, redondo=.12, mat="entulho", tinta=tinta - .03 * k)
    torno(M, (x, y, g + alto + .07), [(.10, 0), (.22, .02), (.36, .13), (.44, .27), (.46, .30), (.42, .29), (.32, .15), (.12, .08), (.0, .07)], "ferro", 22, .03, .42, metros=.6)
    A.col(x, y, g - .2, g + alto + .32, .72, .72)
    return g + alto + .26


def raizes(M, R, w, h, semente=1, grossa=.17, n=15, mat="raiz_roxa"):
    """Raízes que fecham uma passagem de largura w: saem do chão dos dois lados e se trançam.
    A tinta diz a distância da base (0 = base, 1 = ponta): é por ela que o fogo as encolhe."""
    r = np.random.default_rng(semente)
    for k in range(n):
        lado = 1 if k % 2 else -1
        p = np.array([lado * w * r.uniform(.12, .56), r.normal(0, .30), -.35])
        d = np.array([-lado * r.uniform(.15, .9), r.normal(0, .16), 1.0])
        pts, rr = [p.copy()], [1.0]
        passos = int(h * r.uniform(1.1, 2.1) / .20)
        for i in range(passos):
            t = i / passos
            d = d + np.array([-p[0] * .10 - lado * .10 * (t < .5), -p[1] * .30, .16 * (1 - 2.6 * t) - .55 * max(0, p[2] - h * .85)]) + r.normal(0, .20, 3)
            d /= np.linalg.norm(d)
            p = p + d * .20
            p[2] = max(p[2], .02)
            pts.append(p.copy())
            rr.append(max(.10, 1 - .86 * (i + 1) / passos))
        g = grossa * r.uniform(.55, 1.15)
        pts = np.array([R(*q) for q in pts])
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
        n0 = len(M.v)
        cano(M, pts, [g * q for q in rr], mat, 9, .5, metros=.5, trança=.14, liso=2, fecha=False)
        aneis = len(M.v[n0]) // 10
        M.t[n0] = np.repeat(np.linspace(0, 1, aneis), 10)
        for i in range(2, len(pts) - 2, 2):     # espinhos
            if r.random() > .8:
                continue
            t = pts[i + 1] - pts[i]
            t /= np.linalg.norm(t)
            e = np.cross(t, r.normal(0, 1, 3))
            e /= np.linalg.norm(e)
            q, c = g * rr[i], g * r.uniform(.8, 1.5) + .05
            n1 = len(M.v)
            cano(M, [pts[i] + e * q * .7, pts[i] + e * (q + c * .6) + t * c * .2, pts[i] + e * (q + c) + t * c * .5], [q * .42, q * .22, .003], mat, 5, .5, metros=.4, liso=1, fecha=False)
            M.t[n1][:] = s[i] / s[-1]
