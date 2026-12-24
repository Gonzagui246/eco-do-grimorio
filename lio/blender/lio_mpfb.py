"""Cabelo, barba, bigode e sobrancelhas do Lio a partir dos fios do MPFB, o MakeHuman dentro do Blender (pacote "haireditor", CC0).

`dados/pelos_mpfb.npz` guarda os fios-guia dos penteados usados e a cabeça padrão em que eles foram feitos. Aqui eles passam para a
cabeça do Lio (mesma malha do MakeHuman, outra forma), ganham fios vizinhos e viram as fitas de lio_rosto.Fios.

Para refazer o arquivo de dados:
  blender --background --factory-startup --disable-autoexec --python lio_mpfb.py -- <pasta hair/haireditor do pacote>
"""
import math
import os
import random
import sys

import bpy
import numpy as np

AQUI = os.path.dirname(os.path.abspath(__file__))
DADOS = os.path.join(AQUI, 'dados', 'pelos_mpfb.npz')
USADOS = {'tail_base': 8, 'short_ponnytail': 24, 'hair_to_shoulder': 16, 'wild_thick_beard': 6, 'wild_thick_moustache': 6, 'wild_thick_eyebrow': 5}       # penteado: pontos por fio
CORPO = 13380                                                # vértices do corpo na malha do MakeHuman; o resto são peças auxiliares


def reparte(p, m):
    """n x k x 3 -> n x m x 3, com os pontos igualmente espaçados ao longo de cada fio."""
    d = np.linalg.norm(np.diff(p, axis=1), axis=2)
    s = np.concatenate([np.zeros((len(p), 1)), np.cumsum(d, 1)], 1)
    s /= np.maximum(s[:, -1:], 1e-9)
    u = np.linspace(0, 1, m)
    k = np.clip((s[:, None, :] <= u[None, :, None]).sum(2) - 1, 0, p.shape[1] - 2)
    a, b = np.take_along_axis(s, k, 1), np.take_along_axis(s, k + 1, 1)
    f = np.clip((u[None] - a) / np.maximum(b - a, 1e-9), 0, 1)[..., None]
    return np.take_along_axis(p, k[..., None], 1) * (1 - f) + np.take_along_axis(p, k[..., None] + 1, 1) * f


def extrai(pasta):
    fora = {}
    with bpy.data.libraries.load(os.path.join(pasta, 'fur.blend')) as (_, para):
        para.meshes = ['base']
    v = np.empty(len(bpy.data.meshes['base'].vertices) * 3)
    bpy.data.meshes['base'].vertices.foreach_get('co', v)
    fora['cabeca'] = v.reshape(-1, 3)[:CORPO]
    with bpy.data.libraries.load(os.path.join(pasta, 'hair.blend')) as (_, para):
        para.hair_curves = list(USADOS)
    for nome, m in USADOS.items():
        c = bpy.data.hair_curves[nome]
        p, k = np.empty(len(c.points) * 3), np.empty(len(c.curves), int)
        c.points.foreach_get('position', p)
        c.curves.foreach_get('points_length', k)
        p, ini = p.reshape(-1, 3), np.r_[0, np.cumsum(k)]
        fios = [reparte(p[ini[i]:ini[i + 1]][None], m)[0] for i in range(len(k)) if k[i] > 1]
        fora[nome] = np.array(fios)
        print('%-22s %d fios x %d pontos' % (nome, len(fios), m))
    np.savez_compressed(DADOS, **{k: np.round(v, 5).astype(np.float32) for k, v in fora.items()})
    print('pelos_mpfb.npz %.1f MB' % (os.path.getsize(DADOS) / 1e6))


if __name__ == '__main__':
    extrai(sys.argv[sys.argv.index('--') + 1])
    sys.exit()

from mathutils import Vector as V                              # noqa: E402
from mathutils.kdtree import KDTree                            # noqa: E402

import lio_modelo as L                                         # noqa: E402

_z = np.load(DADOS)
rnd = random.Random(77)
sorte = np.random.default_rng(77)


def _campo(esculpe):
    """Função que leva qualquer ponto da cabeça padrão para a cabeça do Lio: escala e lugar, mais o desvio dos vértices mais próximos."""
    de = _z['cabeca'].astype(float)
    ate = np.array(L.VB[:CORPO], float)
    alto = ate[:, 2] > 1.50
    ate[alto] = esculpe(ate[alto])
    m = de[:, 2] > de[:, 2].max() - .30
    a, b = de[m], ate[m]
    ca, cb = a.mean(0), b.mean(0)
    esc = math.sqrt(((b - cb) ** 2).sum() / ((a - ca) ** 2).sum())
    a = (a - ca) * esc + cb
    kd = KDTree(len(a))
    for i, p in enumerate(a):
        kd.insert(p, i)
    kd.balance()
    dif = b - a
    print('cabeça padrão -> Lio: escala %.3f, desvio médio %.1f mm' % (esc, np.linalg.norm(dif, axis=1).mean() * 1000))

    def leva(p):
        q = (p.reshape(-1, 3) - ca) * esc + cb
        fora = np.empty_like(q)
        for i, x in enumerate(q):
            viz = kd.find_n(x, 10)
            w = np.array([1 / (d * d + 4e-5) for _, _, d in viz])
            fora[i] = x + (dif[[k for _, k, _ in viz]] * w[:, None]).sum(0) / w.sum()
        return fora.reshape(p.shape)
    return leva


_leva = None


def guias(nome, esculpe):
    global _leva
    _leva = _leva or _campo(esculpe)
    return _leva(_z[nome].astype(float))


def filhos(g, n, raio, peso=None, junta=.0, viz=4):
    """n fios novos entre os fios-guia, misturando cada um com vizinhos de raiz próxima. junta = quanto a ponta volta para o guia (mecha)."""
    kd = KDTree(len(g))
    for i, p in enumerate(g[:, 0]):
        kd.insert(p, i)
    kd.balance()
    w = np.ones(len(g)) if peso is None else np.asarray(peso, float)
    ids = sorte.choice(len(g), n, p=w / w.sum())
    u = np.linspace(0, 1, g.shape[1])[:, None]
    fora = np.empty((n,) + g.shape[1:])
    for j, i in enumerate(ids):
        perto = [k for _, k, d in kd.find_n(g[i, 0], viz + 1) if k != i and d < raio]
        q = g[i].copy()
        for k in perto and rnd.sample(perto, min(2, len(perto))):
            q += (g[k] - g[i]) * (rnd.random() * .5 * (1 - junta * u ** 1.4))
        fora[j] = q
    return fora, ids


def ondula(p, forca, escala=9.):
    """Ondas suaves ao longo do fio, diferentes em cada um."""
    n, m = p.shape[:2]
    u = np.linspace(0, 1, m)[None, :, None]
    f = sorte.uniform(0, 6.283, (n, 1, 3))
    k = sorte.uniform(.5, 1., (n, 1, 3)) * escala
    return p + np.sin(u * k + f) * forca * u ** .7 * sorte.normal(1, .35, (n, 1, 3))


def assenta(p, bvh, alto, raiz=-.0012):
    """Mantém o fio por fora da superfície: alto = distância mínima em cada ponto. Devolve pontos e normais."""
    N = np.empty_like(p)
    for i in range(len(p)):
        for j in range(p.shape[1]):
            c, n, _, _ = bvh.find_nearest(V(p[i, j]))
            quer = raiz if j == 0 else (alto if np.isscalar(alto) else alto[i, j])
            if j == 0 or (V(p[i, j]) - c).dot(n) < quer:
                p[i, j] = c + n * quer
            N[i, j] = n
    return p, N


def alisa(p, vezes=2):
    """Tira os cotovelos que a colisão deixa, sem mexer na raiz nem na ponta."""
    for _ in range(vezes):
        p[:, 1:-1] = p[:, 1:-1] * .5 + (p[:, :-2] + p[:, 2:]) * .25
    return p


def inteiros(p):
    """Fios sem salto: a colisão com a roupa às vezes joga um ponto para o outro lado do pano."""
    d = np.linalg.norm(np.diff(p, axis=1), axis=2)
    return d.max(1) < np.maximum(2.6 * np.median(d, axis=1), .004)


# ---------------------------------------------------------------- cabelo
def _fita(F, p, N, larg, tom, gris, fundo, peso, afina=(.72, 2.2)):
    F.fio(p, N, lambda k, lg=larg: lg * (1 - afina[0] * k ** afina[1]), min(1, max(0, tom)), min(1, max(0, gris)), fundo, peso)


def cabelo(R, pele, roupa, mat):
    """tail_base penteado até a amarra, a ponta do short_ponnytail no coque e hair_to_shoulder, aparado, solto na nuca."""
    so, tudo = L.arvore(pele), L.arvore(pele, *roupa)
    F = R.Fios()
    firme = lambda p, t: {'Head': 1.}

    def cai(p, t):
        k = L.rampa(p[2], 1.63, 1.47)
        return {'Head': 1 - k, 'Neck': k * (1 - k), 'UpperChest': k * k}
    alt, az = R.altura, R.azimute
    grisa = lambda c: .07 + .22 * R.rampa(az(c), 25, 62) * (1 - R.rampa(az(c), 105, 150)) * (1 - R.rampa(alt(c), .45, .85))
    NO = np.array(R.NO)
    limite = lambda c: np.interp(az(c), (0, 78, 96, 112, 150, 180), (-.50, -.10, .06, .34, .56, .60))        # acima disto o cabelo vai para a amarra; abaixo, cai solto

    # puxado para trás até a amarra
    g = guias('tail_base', R.esculpe)
    raiz = g[:, 0]
    na_testa = R.zona_cabelo(raiz) > .02
    alto_ = alt(raiz) > limite(raiz) - .03
    g = g[na_testa & alto_]
    print('tail_base: %d guias na cabeça do Lio' % len(g))
    u = np.linspace(0, 1, g.shape[1])[None, :, None]
    fim = NO + sorte.normal(0, 1, (len(g), 3)) * (.0045, .003, .0045)
    g = g + (fim - g[:, -1])[:, None] * u ** 1.6                                    # todos chegam à amarra do Lio
    borda = 1 + 1.3 * R.rampa(alt(g[:, 0]) - R.altura_cabelo(az(g[:, 0])), .16, .0)      # mais fios na linha do cabelo e acima da orelha
    borda *= 1 + 1.6 * R.rampa(az(g[:, 0]), 48, 72) * R.rampa(alt(g[:, 0]), .62, .30)
    p, de = filhos(g, 6000, .016, borda, .45)
    p = reparte(ondula(p, .0011), 9)
    cam = sorte.random(len(p))
    t = np.linspace(0, 1, 9)
    subida = R.rampa(t, -.02, .26)
    alto = (.0016 + .0092 * cam[:, None] + .0040 * R.rampa(alt(p[:, 0]), .55, 1.)[:, None]) * subida[None] + .006 * R.rampa(t, .82, 1.)[None]
    fins = p[:, -1].copy()
    p, N = assenta(p, so, alto)
    p[:, -1] = fins
    cinza = grisa(p[:, 0])
    for i in range(len(p)):
        c = float(cam[i])
        gr = cinza[i] + (rnd.random() < cinza[i]) * rnd.uniform(.3, .8) - .10
        _fita(F, p[i], N[i], .00082 * rnd.uniform(.75, 1.2), .24 + .30 * rnd.random() + rnd.gauss(0, .12), gr, .25 + .75 * c, firme)

    # solto atrás das orelhas e na nuca, aparado em camadas
    g = guias('hair_to_shoulder', R.esculpe)
    raiz = g[:, 0]
    baixo = (az(raiz) > 106) & (alt(raiz) < limite(raiz) + .10) & (R.zona_cabelo(raiz) > .3)
    g = g[baixo]
    print('hair_to_shoulder: %d guias na nuca' % len(g))
    p, _ = filhos(g, 3000, .016, .35 + R.rampa(alt(g[:, 0]), .55, .0), -.35)
    comp = np.linalg.norm(np.diff(p, axis=1), axis=2).sum(1)
    quer = .030 + .078 * sorte.random(len(p)) ** 1.25 + .046 * R.rampa(alt(p[:, 0]), .0, .50)
    corta = np.clip(quer / comp, .10, 1.)
    p = np.stack([_apara(q, k, 10) for q, k in zip(p, corta)])
    cam = sorte.random(len(p))
    t = np.linspace(0, 1, 10)
    p = ondula(p, .0050, 6.)
    p[:, :, 0] *= 1 - .22 * t[None] ** 1.5                                          # as pontas se juntam na nuca, em vez de abrir como cortina
    p[:, :, 1] += .010 * (t[None] ** 2) * sorte.normal(.2, 1., (len(p), 1))
    p, N = assenta(p, so, (.0012 + .0125 * cam[:, None]) * R.rampa(t, -.02, .30)[None])
    p, N = assenta(alisa(p), tudo, .0014, -.0012)
    ok = inteiros(p)
    p, N, cam = alisa(p, 1)[ok], N[ok], cam[ok]
    cinza = grisa(p[:, 0]) * .9
    for i in range(len(p)):
        gr = cinza[i] + (rnd.random() < cinza[i]) * rnd.uniform(.3, .8) - .10
        _fita(F, p[i], N[i], .00084 * rnd.uniform(.75, 1.2), .16 + .32 * rnd.random() + rnd.gauss(0, .12), gr, .25 + .75 * float(cam[i]), cai)

    # a ponta que sobra depois da amarra: o rabo do short_ponnytail, curto, levantado na direção da CAUDA
    rabo = _z['short_ponnytail'].astype(float)
    no0 = np.median(rabo[:, 11], axis=0)
    ini = np.argmin(np.linalg.norm(rabo - no0, axis=2), axis=1)
    pontas = [q[k:k + 9] - q[k] for q, k in zip(rabo, ini) if 4 < k < 15]
    d0 = V(np.mean([q[2] for q in pontas], axis=0)).normalized()
    gira = np.array(d0.rotation_difference(V(R.CAUDA)).to_matrix())
    print('short_ponnytail: %d fios na ponta' % len(pontas))
    for _ in range(760):
        q = rnd.choice(pontas) @ gira.T
        a, r = rnd.uniform(0, 6.283), rnd.random() ** .5
        fora = np.array((math.cos(a), .35 * math.sin(a), math.sin(a)))
        q = _apara(q, rnd.uniform(.55, 1.) * .092 / max(1e-6, np.linalg.norm(np.diff(q, axis=0), axis=1).sum()), 9)
        s = np.linspace(0, 1, 9)[:, None]
        q = NO + fora * .0070 * r + q + fora * (.034 * r) * s ** 1.2 + np.array((0, .004, -.020)) * s ** 2.2 + sorte.normal(0, .0022, 3) * s
        n = np.tile(fora + (0, .2, .4), (9, 1))
        q, _ = assenta(q[None], so, np.full((1, 9), .0050), 0) if rnd.random() < .5 else (q[None], 0)
        q[0, 0] = NO + fora * .0070 * r
        _fita(F, q[0], n / np.linalg.norm(n[0]), .00072 * rnd.uniform(.75, 1.2), .24 + .3 * rnd.random(), .12 + (rnd.random() < .14) * .5, .45 + .55 * r, firme, (.8, 1.6))
    R.solta_mechas(F, pele, so, firme)
    return F.objeto('Cabelo', mat), F


def _apara(q, k, m):
    """Corta o fio na fração k do comprimento e reparte em m pontos."""
    k = min(1., k)
    return reparte(reparte(q[None], 25)[:, :max(3, int(round(1 + 24 * k)))], m)[0]


# ---------------------------------------------------------------- barba, bigode e sobrancelhas
def barba(R, pele, roupa, mat):
    """wild_thick_beard e wild_thick_moustache: barba curta e fechada no queixo e no maxilar; nas bochechas, só a sombra e fios curtos."""
    so, tudo = L.arvore(pele), L.arvore(pele, *roupa)
    F = R.Fios()
    OZ = R.OZ

    def peso(raiz):
        kj = L.rampa(raiz[2], OZ - .060, OZ - .074) * L.rampa(float(R.azimute(raiz[None])[0]), 85, 40)
        return lambda q, t: {'Jaw': kj, 'Head': 1 - kj}
    boca = OZ - .0705
    for nome, novos, larg in (('wild_thick_beard', 1200, .00058), ('wild_thick_moustache', 1400, .00050)):
        g = guias(nome, R.esculpe)
        mais, _ = filhos(g, novos, .006, None, .2)
        p = np.concatenate([g, mais])
        if nome == 'wild_thick_beard':                        # a costeleta: os fios de cima repetidos até a linha do cabelo, cada vez mais ralos
            c = g[:, 0]
            topo = g[(R.azimute(c) > 62) & (c[:, 2] > np.quantile(c[:, 2], .80))]
            cop = topo[sorte.integers(0, len(topo), 1500)]
            k = sorte.random(1500) ** 1.5
            cop = cop + np.column_stack([np.zeros(1500), .010 * k, .036 * k])[:, None]
            p = np.concatenate([p, cop[(R.azimute(cop[:, 0]) < 92)]])
        c = p[:, 0]
        lab = (c[:, 0] / .0245) ** 2 + ((c[:, 2] - boca + .0010) / .0060) ** 2
        p = p[lab > 1.]
        cam = sorte.random(len(p))
        t = np.linspace(0, 1, p.shape[1])
        p, N = assenta(ondula(p, .0009), tudo, (.0006 + .0034 * cam[:, None]) * R.rampa(t, -.02, .45)[None], -.0010)
        p = reparte(p, 4)
        N = reparte(N, 4)
        fi = R.azimute(p[:, 0])
        queixo = (1 - R.rampa(fi, 18, 52)) * R.rampa(p[:, 0, 2], boca + .004, boca - .020)
        gr = .08 + .24 * queixo if nome.endswith('beard') else np.full(len(p), .14)
        for i in range(len(p)):
            _fita(F, p[i], N[i], larg * rnd.uniform(.75, 1.2), .32 + rnd.gauss(0, .18), (rnd.random() < gr[i]) * rnd.uniform(.45, 1.), np.linspace(.35, 1, 4), peso(p[i, 0]), (.75, 1.6))
        print('%s: %d fios' % (nome, len(p)))
    R.barba_rala(F, pele, tudo, peso)
    return F.objeto('Barba', mat), F


def sobrancelhas(R, F, pele, so, firme):
    g = guias('wild_thick_eyebrow', R.esculpe)
    x = np.abs(g[:, 0, 0])
    a, b = np.quantile(x, (.03, .97))                         # a do pacote vai até a têmpora: cabe no tamanho da pintada na pele
    s = np.sign(g[:, 0, 0])[:, None]
    velho = np.abs(g[:, :, 0])
    g[:, :, 0] = s * (.0112 + (velho - a) * .0365 / (b - a))
    grossura = np.polyval(np.polyfit(x, g[:, 0, 2], 2), velho)         # curva do meio da sobrancelha do pacote
    g[:, :, 2] = R.linha_sobrancelha(np.abs(g[:, :, 0])) + (g[:, :, 2] - grossura) * (1.10 - .45 * R.rampa(np.abs(g[:, :, 0]), .024, .046)) - .0014 * R.rampa(np.abs(g[:, :, 0]), .026, .048)
    p, _ = filhos(g, 1150, .009, 1.35 - .85 * R.rampa(np.abs(g[:, 0, 0]), .026, .047), .1)
    p = ondula(p, .0007)
    for i in range(len(p)):                                   # encosta na pele, visto de frente
        for j in range(p.shape[1]):
            h, n, _, _ = so.ray_cast(V((p[i, j, 0], -.5, p[i, j, 2])), V((0, 1, 0)))
            if h is not None:
                p[i, j] = h + n * (-.0008 if j == 0 else .0006 + .0011 * j / 4 * rnd.uniform(.5, 1.4))
    p, N = assenta(p, so, .0004, -.0008)
    for i in range(len(p)):
        _fita(F, p[i], N[i], .00021 * rnd.uniform(.75, 1.25), .66 + rnd.gauss(0, .16), (rnd.random() < .26) * rnd.uniform(.35, .75), np.linspace(.72, 1, p.shape[1]), firme, (.7, 1.))
    print('wild_thick_eyebrow: %d fios' % len(p))
