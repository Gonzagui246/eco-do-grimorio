"""O senhor da casa que não existe: oitenta anos, magro, curvado, gorro e casaco de lã remendado, luvas sem dedos, barba branca curta e mal aparada.

Uso:   blender --background --python senhor.py        Saída: ../assets/characters/senhor/senhor.glb
Corpo de prepara_senhor.py; esqueleto e cinemática do Lio; pele de lio_rosto; fios de lio_mpfb. Só existe sentado na cadeira de balanço
(ele não se levanta): a manta do colo já nasce na posição da cadeira.
"""
import math
import os
import random
import sys

os.environ['LIO_CORPO'] = 'senhor'
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from mathutils import Vector as V  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import familia as F  # noqa: E402
import lio_animacao as G  # noqa: E402
import lio_modelo as L  # noqa: E402
import lio_pelos as H  # noqa: E402
import lio_rosto as R  # noqa: E402
import lio_textura as T  # noqa: E402
import lio_mpfb as M  # noqa: E402
from lio_textura import Image  # noqa: E402

A, B, OSSOS = L.A, L.B, L.OSSOS
OZ = R.OZ
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'senhor')
TEX = os.path.join(AQUI, 'texturas', 'senhor')
rnd = random.Random(80)
sorte = np.random.default_rng(80)
rampa, ruido = L.rampa, L.ruido
BOCA = OZ - .0705

# ---------------------------------------------------------------- rosto
R.TOM.update(pele=(.340, .210, .148), barba=(.300, .190, .142), cabelo=(.300, .200, .155), sobrancelha=(.300, .205, .160), ponto=(.46, .42, .38), mancha=1.9, sujo=.45, cicatriz=0., fenda=(.66, .55, .50))


def linhas(bvh):
    """Rugas de quem tem oitenta anos: fundas na testa, em volta dos olhos, do nariz à boca, da boca ao queixo e no pescoço."""
    def sobe(l, de=-.5):
        out = []
        for x, z in l:
            h = bvh.ray_cast(V((x, de, z)), V((0, 1, 0)))[0]
            out.append(tuple(h or bvh.find_nearest(V((x, -.12, z)))[0]))
        return out
    j = lambda e=.0012: rnd.uniform(-e, e)
    r = []
    for z, x0, x1, f in ((1.7395, -.044, .016, .80), (1.7405, .002, .047, .86), (1.7480, -.050, .050, .95), (1.7565, -.046, -.002, .85), (1.7575, -.012, .050, .90), (1.7660, -.044, .040, .78), (1.7745, -.030, .034, .60)):
        n = 10
        xs = [x0 + (x1 - x0) * i / (n - 1) for i in range(n)]
        r.append(([(x, z + .0020 * math.sin(i * 1.1 + z * 900) - 1.2 * x ** 2 + j(.0007)) for i, x in enumerate(xs)], 1.35, f))
    r += [([(-.0060, 1.7100), (-.0074, 1.7200), (-.0070, 1.7300), (-.0056, 1.7390)], 1.5, .95), ([(.0066, 1.7090), (.0080, 1.7195), (.0078, 1.7310), (.0060, 1.7400)], 1.5, 1.05),
          ([(-.0095, 1.7060), (0, 1.7040), (.0095, 1.7060)], 1.2, .80)]
    for s in (-1, 1):
        k = 1 + .12 * s
        for dz, fz, f in ((.0140, .9, .60), (.0080, 1.2, .85), (.0005, 1.4, .95), (-.0070, 1.3, .85), (-.0140, 1.1, .70), (-.0205, .9, .50)):
            r.append(([(s * .0495, OZ + dz * .22 + j(.0005)), (s * .0560, OZ + dz * .60 + j(.0006)), (s * (.0610 + .004 * fz), OZ + dz + j(.0010)), (s * (.0650 + .005 * fz), OZ + dz * 1.35 + j(.0012))], .85, f * k))
        r += [([(s * .0155, OZ - .0070), (s * .0235, OZ - .0135), (s * .0335, OZ - .0160), (s * .0445, OZ - .0125)], 1.9, .95 * k),
              ([(s * .0185, OZ - .0140), (s * .0280, OZ - .0210), (s * .0380, OZ - .0235), (s * .0480, OZ - .0205)], 2.2, .75),
              ([(s * .0190, OZ - .0365), (s * .0250, OZ - .0445), (s * .0305, OZ - .0560), (s * .0345, OZ - .0690), (s * .0350, OZ - .0800)], 3.0, 1.70 * k),
              ([(s * .0270, BOCA - .003), (s * .0285, BOCA - .014), (s * .0270, BOCA - .026)], 2.2, 1.10),
              ([(s * .0530, OZ - .0330), (s * .0505, OZ - .0470), (s * .0455, OZ - .0600), (s * .0420, OZ - .0720)], 2.2, .95),
              ([(s * .0600, OZ - .0360), (s * .0580, OZ - .0520), (s * .0530, OZ - .0680)], 1.8, .70)]
        for i in range(4):                                    # risquinhos em volta dos lábios
            x = s * (.0035 + .0052 * i)
            r.append(([(x, BOCA + .0045), (x * 1.06, BOCA + .0085), (x * 1.12, BOCA + .0125 - .0006 * i)], .62, .55))
    for z, f in ((1.555, .8), (1.538, .9), (1.522, .7)):       # pescoço
        r.append(([(-.040, z + .006), (-.020, z), (0, z - .003), (.020, z), (.040, z + .006)], 1.8, f))
    return [(sobe(l), a / 1000, b / 1000, i) for i, (l, a, b) in enumerate(r)]


R.linhas_do_rosto = linhas


def pele():
    mat = {'Pele': bpy.data.materials.new('Prova')}
    cab, maos = L.corpo(mat)
    T.desdobra([cab, maos], escala=lambda o: (lambda p: 1.75 if p.center.y < -.06 and p.center.z > 1.57 else 1.) if o is cab else .85)
    for o in (cab, maos):
        for uv in [u.name for u in o.data.uv_layers if u.name != 'Atlas']:
            o.data.uv_layers.remove(o.data.uv_layers[uv])
        o.data.uv_layers[0].name = 'UVMap'
    j = L.une([cab, maos], 'LioPele')
    os.makedirs(TEX, exist_ok=True)
    T.TEX = TEX
    Image.new('RGB', (64, 64), (255, 160, 0)).save(os.path.join(TEX, 'Pele_orm.jpg'))
    arq = R.pinta(j, L.arvore(j))
    j.data.materials.clear()
    j.data.materials.append(T.final('LioPele', arq))
    return j


def olho_claro():
    """Íris quase sem cor e a pupila velada de quem já viu demais."""
    arq = os.path.join(TEX, 'olho.jpg')
    T.textura_olho(arq)
    c = np.asarray(Image.open(arq).convert('RGB'), np.float32) / 255
    n = len(c)
    y, x = np.mgrid[0:n, 0:n] / (n - 1) - .5
    r = np.hypot(x, y) / .8 * math.pi
    iris = np.clip((.475 - r) / .03, 0, 1)[..., None]
    fib = c.mean(2, keepdims=True)
    claro = np.array((.50, .585, .615), np.float32) * (.55 + 1.5 * fib) * (1 - .45 * np.clip((r - .40) / .07, 0, 1))[..., None]
    pup = np.clip((.185 - r) / .03, 0, 1)[..., None]
    claro = claro * (1 - pup) + np.array((.085, .095, .105), np.float32) * pup
    branco = c * np.array((1.02, .96, .90), np.float32) * .92
    Image.fromarray(((branco * (1 - iris) + claro * iris).clip(0, 1) * 255).astype(np.uint8)).save(arq, quality=94)
    return T.final('LioOlho', {'cor': arq}, False, .10)


def linha_gorro(c):
    """Altura do meio da barra do gorro, para o lado em que o ponto está."""
    fi = math.degrees(math.atan2(abs(c[0]), -(c[1] - A['Head'].y + .01)))
    return OZ + np.interp(fi, (0, 45, 80, 110, 180), (.056, .053, .041, .021, -.008))


# ---------------------------------------------------------------- fios: tudo branco
def alvo_cinza():
    return min(1., max(0., rnd.gauss(.90, .12)))


def barba(o, roupa, mat):
    so, tudo = L.arvore(o), L.arvore(o, *roupa)
    f = R.Fios()

    def peso(raiz):
        kj = rampa(raiz[2], OZ - .060, OZ - .074) * rampa(float(R.azimute(np.array(raiz)[None])[0]), 85, 40)
        return lambda q, t: {'Jaw': kj, 'Head': 1 - kj}
    for nome, novos, larg in (('wild_thick_beard', 2600, .00054), ('wild_thick_moustache', 1300, .00048)):
        g = M.guias(nome, lambda p: p)
        mais, _ = M.filhos(g, novos, .006, None, .2)
        p = np.concatenate([g, mais])
        queixudo = nome.endswith('beard')
        if queixudo:                                          # a costeleta até o gorro
            c = g[:, 0]
            topo = g[(R.azimute(c) > 62) & (c[:, 2] > np.quantile(c[:, 2], .80))]
            cop = topo[sorte.integers(0, len(topo), 1700)]
            k = sorte.random(1700) ** 1.3
            cop = cop + np.column_stack([np.zeros(1700), .010 * k, .036 * k])[:, None]
            p = np.concatenate([p, cop[(R.azimute(cop[:, 0]) < 94)]])
        c = p[:, 0]
        p = p[(c[:, 0] / .0235) ** 2 + ((c[:, 2] - BOCA + .0010) / .0052) ** 2 > 1.]
        c = p[:, 0]
        # aparada com faca, sem espelho: comprida no queixo, com falhas e tufos
        queixo = (1 - R.rampa(R.azimute(c), 14, 58)) * R.rampa(c[:, 2], BOCA + .004, BOCA - .020)
        tufo = np.array([ruido(q, 70, 4) for q in c])
        vezes = (1.35 + 1.75 * queixo + .9 * tufo + .35 * sorte.normal(0, 1, len(c))) if queixudo else 1.25 + .5 * tufo
        p = c[:, None] + (p - c[:, None]) * np.clip(vezes, .55, 3.6)[:, None, None]
        t = np.linspace(0, 1, p.shape[1])
        p[:, :, 2] -= (queixo[:, None] * .006 * t[None] ** 2)
        cam = sorte.random(len(p))
        p, N = M.assenta(M.ondula(p, .0024, 8.), tudo, (.0008 + (.0040 + .0070 * queixo[:, None]) * cam[:, None]) * R.rampa(t, -.02, .45)[None], -.0010)
        p, N = M.reparte(p, 5), M.reparte(N, 5)
        for i in range(len(p)):
            M._fita(f, p[i], N[i], larg * rnd.uniform(.75, 1.25), .55 + rnd.gauss(0, .18), alvo_cinza() - .22 * (nome.endswith('moustache') and rnd.random() < .3), np.linspace(.45, 1, 5), peso(p[i, 0]), (.70, 1.7))
        print('%s: %d fios' % (nome, len(p)))
    return f.objeto('Barba', mat), f


def cabelo(o, roupa, mat):
    """O que o gorro deixa ver: fios finos nas têmporas, por cima das orelhas e na nuca."""
    tudo = L.arvore(o, *roupa)
    f = R.Fios()
    um = lambda g: (lambda c: float(g(np.array([c[:]]))[0]))
    az, al = um(R.azimute), um(R.altura)

    def dens(c):
        fi, h = az(c), al(c)
        if c.z < 1.56 or fi < 66 or c.z > linha_gorro(c) - .015:       # nada nasce debaixo do gorro
            return 0.
        baixo = np.interp(fi, (66, 80, 96, 104, 120, 180), (.10, .02, .14, -.04, -.42, -.52))
        return 1. if baixo < h < .46 else 0.
    for p in H.pontos(o, 620, dens, 12):
        n = tudo.find_nearest(p)[1]
        lado, fi = (1 if p.x > 0 else -1), az(p)
        d = V((lado * .30, .35 if fi > 95 else .10, -1.)) + V((rnd.gauss(0, .28), rnd.gauss(0, .22), rnd.gauss(0, .1)))
        comp = rnd.uniform(.028, .062) * (1.15 if fi > 110 else .80)
        g, nr = H.cresce(p, n, 8, comp, d - n * d.dot(n), .6, .0025 + .007 * rnd.random(), tudo, rnd, .006 * rnd.random(), .16)
        R._mecha(f, g, nr, 7, .0026, .00050, .55, .85, lambda q, t: {'Head': 1.}, .35, .0030, .0036, .6 + .4 * rnd.random(), tudo, .0010, .006)
    f.c = [(t, max(g, .72), fu, w) for t, g, fu, w in f.c]
    return f.objeto('Cabelo', mat), f


def sobrancelhas(o, mat):
    f = R.Fios()
    so = L.arvore(o)
    firme = lambda p, t: {'Head': 1.}
    M.sobrancelhas(R, f, o, so, firme)
    # compridas e desalinhadas
    for s in (1, -1):
        for i in range(190):
            t = rnd.random()
            x = .012 + .038 * t
            h, n, _, _ = so.ray_cast(V((s * x, -.5, float(R.linha_sobrancelha(x)) + rnd.uniform(-.0035, .0035))), V((0, 1, 0)))
            if h is None:
                continue
            d = V((s * (.5 + .6 * t), -.35, rnd.uniform(-.5, .7)))
            pts, nr = H.cresce(h, n, 5, rnd.uniform(.009, .017), d.normalized() + n * .45, .35, .0016, so, rnd, .0025, .12)
            f.fio(pts, nr, lambda q: .00036 * (1 - .7 * q), .5, .9, np.linspace(.6, 1, 5), firme)
    f.c = [(t, max(g, .80), fu, w) for t, g, fu, w in f.c]
    return f.objeto('Sobrancelhas', mat), f


# ---------------------------------------------------------------- roupa
def gorro(cab, mat):
    """Gorro de lã até acima das orelhas, com a barra dobrada e o topo mole caído para trás."""
    cy = A['Head'].y

    def fora(c):
        fi = math.degrees(math.atan2(abs(c.x), -(c.y - cy + .02)))
        return c.z < OZ + np.interp(fi, (0, 45, 80, 110, 180), (.043, .040, .028, .008, -.022)) or c.z < 1.55
    o = L.copia(cab, 'Gorro', mat)
    L.apara(o, fora)
    L.mod(o, 'SUBSURF', levels=1, render_levels=1)
    L.aplica(o)
    L.suaviza(o, 30)
    topo = max(v.co.z for v in o.data.vertices)
    base = min(v.co.z for v in o.data.vertices)

    def f(p):
        k = rampa(p[2], base, topo)
        g = math.atan2(p[0], -(p[1] - cy))
        return .011 + .010 * k + .0016 * math.sin(g * 46) * (1 - .7 * k) + .006 * ruido(p, 26, 3) * (.3 + k)
    L.infla(o, f)
    c = L.coords(o)
    k = np.array([rampa(z, base + .05, topo) for z in c[:, 2]])
    c[:, 1] += .022 * k ** 1.5                                 # cai para trás
    c[:, 2] += .010 * k - .012 * k ** 3
    L.grava(o, c)
    F.uv_caixa(o, .16)
    L.pesa(o, [{'Head': 1.}] * len(o.data.vertices))
    # barra dobrada: uma faixa em pé, não um tubo
    pts = []
    arv = L.arvore(o)
    for i in range(72):
        g = 2 * math.pi * i / 72
        d = V((math.sin(g), -math.cos(g), 0))
        z = linha_gorro((d.x, cy - .01 + d.y))
        h = arv.ray_cast(V((0, cy - .01, z)) + d * .4, -d)[0] or V((0, cy, z)) + d * .10
        pts.append(h + d * .001)
    b = L.tubo('Barra', pts, .0195, mat, 14, True)
    c = L.coords(b)
    eixo_ = np.repeat(np.array([p[:] for p in pts]), 14, axis=0)[:len(c)]
    rel = c - eixo_
    fora_ = eixo_ - np.array((0, cy - .01, 0))
    fora_[:, 2] = 0
    fora_ /= np.linalg.norm(fora_, axis=1, keepdims=True)
    r = (rel * fora_).sum(1, keepdims=True)
    canelado = .0012 * np.sin(np.arange(len(c)) // 14 * 2.6)[:, None]
    L.grava(b, eixo_ + fora_ * (.0035 + r * .35 + canelado) + np.array((0, 0, 1)) * rel[:, 2:3] * 1.12)
    F.uv_caixa(b, .10)
    L.pesa(b, [{'Head': 1.}] * len(b.data.vertices))
    return [o, b]


def roupas(pele_):
    la = F.tecido('LioCasaco', 'hessian_230_1k', (.150, .124, .098))
    escura = F.tecido('LioRemendo', 'hessian_230_1k', (.135, .138, .150))
    linho = F.tecido('LioCamisa', 'hessian_230_1k', (.165, .140, .110))
    lenco = F.tecido('LioGorro', 'hessian_230_1k', (.115, .064, .050))
    couro = F.tecido('LioBotina', 'brown_leather_1k', (.060, .042, .030), .85)
    man = L.manequim()
    out = gorro(pele_, lenco)
    ea = (A['LeftHand'] - A['LeftLowerArm']).normalized()
    pulso = lambda s, d: V((A['LeftHand'].x * s, *A['LeftHand'][1:])) + V((ea.x * s, *ea[1:])) * d
    # camisa que aparece no peito e nos punhos
    c = L.copia(man, 'Camisa', linho)
    L.corta(c, V((0, 0, A['Hips'].z - .02)), V((0, 0, -1)))
    L.corta(c, V((0, -.02, A['Neck'].z + .024)), V((0, -.25, 1)))
    for s in (1, -1):
        L.corta(c, pulso(s, .004), V((ea.x * s, *ea[1:])))
    L.infla(c, lambda p: .008 + .004 * ruido(p, 24, 2))
    F.uv_caixa(c, .22)
    out.append(c)
    # casaco pesado, grande demais para o que sobrou dele
    k = L.copia(man, 'Casaco', la)
    L.corta(k, V((0, 0, A['Hips'].z - .16)), V((0, 0, -1)))
    L.corta(k, V((0, .0, A['Neck'].z - .002)), V((0, -.62, 1)))
    for s in (1, -1):
        L.corta(k, pulso(s, -.022), V((ea.x * s, *ea[1:])))
    L.mod(k, 'SUBSURF', levels=1, render_levels=1)
    L.aplica(k)
    om, co = A['LeftUpperArm'].x, A['LeftLowerArm'].x

    def folga(p):
        x = abs(p[0])
        manga = rampa(x, om - .02, om + .05)
        junto = math.exp(-((x - co) / .055) ** 2) + .8 * math.exp(-((x - A['LeftHand'].x + .06) / .05) ** 2)
        pregas = .0065 * math.sin(x * 210 + 5 * ruido(p, 9, 6) + p[2] * 30) * junto * manga
        cai = .012 * rampa(-p[2], -1.25, -.95) * (1 - manga)
        return .019 + .010 * manga + pregas + cai + .008 * ruido((p[0], p[1], p[2] * .5), 11, 4) + .004 * ruido(p, 34, 8)
    L.infla(k, folga)
    F.uv_caixa(k, .17)
    out.append(k)
    arv = L.arvore(k)
    # abertura da frente: uma beirada por cima da outra, e três botões de osso
    for q, (x, e) in enumerate(((-.012, .010), (.030, .016))):
        zs = np.linspace(A['Hips'].z - .10, A['Neck'].z - .070, 26)
        vs = []
        for i, z in enumerate(zs):
            for w in (-.030, -.012, .012, .030):
                h = arv.ray_cast(V((x + w, -.6, z)), V((0, 1, 0)))[0] or V((x + w, -.12, z))
                vs.append(h + V((0, -(e if abs(w) < .02 else -.004) - .003 * math.sin(i * .9 + q), 0)))
        fs = [(i * 4 + a, i * 4 + a + 1, i * 4 + a + 5, i * 4 + a + 4) for i in range(25) for a in range(3)]
        b = L.objeto('Beirada%d' % q, vs, fs, la)
        L.herda(b, k)
        F.uv_caixa(b, .17)
        out.append(b)
    osso = F.liso('LioOsso', (.30, .25, .18), .55)
    for z in (A['Chest'].z + .030, A['Chest'].z + .125, A['UpperChest'].z + .055):
        h = arv.ray_cast(V((.030, -.6, z)), V((0, 1, 0)))[0]
        b = L.tubo('Botao', [h + V((0, -.018, 0)), h + V((0, -.025, 0))], .0115, osso, 14)
        F.uv_caixa(b, .1)
        L.herda(b, k, True)
        out.append(b)
    # remendos: cotovelos, peito e ombro
    for nome, p0, r, mt in (('Cotovelo', A['RightLowerArm'] + V((0, .05, 0)), .062, escura), ('CotoveloE', A['LeftLowerArm'] + V((.02, .05, 0)), .055, linho), ('Peito', V((-.085, -.16, A['UpperChest'].z + .02)), .052, escura), ('Ombro', A['LeftUpperArm'] + V((.05, -.02, .06)), .050, escura)):
        c0 = arv.find_nearest(p0)[0]
        b = L.copia(k, 'Remendo' + nome, mt)
        a0 = rnd.uniform(0, 1.5)

        n = arv.find_nearest(p0)[1]                           # cortado reto dos quatro lados, como quem cose um retalho
        u = (V((math.cos(a0), .1, math.sin(a0))) - n * n.dot(V((math.cos(a0), .1, math.sin(a0))))).normalized()
        w = n.cross(u)
        L.apara(b, lambda c, c0=c0, r=r, n=n: (c - c0).length > r * 2 or abs((c - c0).dot(n)) > r)
        for q in (u, -u, w, -w):
            if len(b.data.vertices):
                L.corta(b, c0 + q * r, q)
        if not len(b.data.vertices):
            bpy.data.objects.remove(b)
            continue
        L.infla(b, lambda p: .0036)
        F.uv_caixa(b, .13)
        out.append(b)
    # gola levantada
    corpo = L.da_base('Alvo', 'body', None, lambda c, w: w[F.IT].sum() > .55)
    pz = A['Neck'].z
    gola = F.queda('Gola', la, corpo, pz + .052, pz - .075, 9, 64, lambda z, g: .026 + .016 * rampa(z, pz, pz + .05), lambda z: 26 - 12 * rampa(z, pz + .05, pz - .06), .006, .020, 3.3, .17)
    L.herda(gola, k)
    gola = L.espessura(gola, .007) or gola
    F.uv_caixa(gola, .17)
    out.append(gola)
    # cachecol fino por dentro da gola
    pc = F.eixo(pz + .010)
    pts = [pc + V((math.sin(a) * .070, -math.cos(a) * .066 - .006, .010 * math.sin(a * 2) - .010 * math.cos(a))) for a in np.linspace(0, 2 * math.pi, 40, endpoint=False)]
    v = L.tubo('Volta', pts, .022, lenco, 12, True)
    L.pesa(v, [{'UpperChest': .5, 'Neck': .5}] * len(v.data.vertices))
    F.uv_caixa(v, .12)
    out.append(v)
    # luvas sem dedos
    dedo = [OSSOS.index(n) for n in OSSOS if any(d in n for d in ('Index', 'Middle', 'Ring', 'Little', 'Thumb')) and ('Intermediate' in n or 'Distal' in n)]
    mao = [OSSOS.index(n) for n in OSSOS if n in ('LeftHand', 'RightHand')] + [OSSOS.index(n) for n in OSSOS if 'Proximal' in n or 'Metacarpal' in n]
    lv = L.da_base('Luvas', 'body', lenco, lambda c, w: (w[mao].sum() > .10 or abs(c[0]) > A['LeftHand'].x - .05) and w[dedo].sum() < .30)
    L.infla(lv, lambda p: .0026 + .0008 * ruido(p, 120, 3))
    F.uv_caixa(lv, .07)
    out.append(lv)
    # calça e botinas: quase tudo fica debaixo da manta
    q = L.copia(man, 'Calca', escura)
    L.corta(q, V((0, 0, A['Hips'].z + .04)), V((0, 0, 1)))
    L.corta(q, V((0, 0, .09)), V((0, 0, -1)))
    L.infla(q, lambda p: .013 + .006 * ruido(p, 18, 3))
    F.uv_caixa(q, .2)
    out.append(q)
    b = L.da_base('Botas', 'body', couro, lambda c, w: w[F.IP].sum() > .02 or c[2] < A['LeftFoot'].z + .09)
    L.suaviza(b, 14)
    L.infla(b, lambda p: .013)
    F.uv_caixa(b, .25)
    out.append(b)
    for o in (man, corpo):
        bpy.data.objects.remove(o)
    return out


# ---------------------------------------------------------------- poses: sentado na cadeira de balanço (assento a 43 cm, braços a 70)
QUADRIL = V((0, .015, .545 - A['Hips'].z))
BRACO = V((.300, -.205, .775))


def senta(f, frente=0., cab=(0, 0, 0), lado=0., dir_=None, esq=None, fala=0., giro=0., ar=2):
    """frente 0 = encostado na sombra; 1 = debruçado para o fogo. dir_/esq: mão fora do braço da cadeira (alvo, dedos, palma, curva)."""
    r = math.sin(G.PI2 * f * ar)
    p = G.Pose()
    p.quadril = QUADRIL + V((0, -.02 * frente, .002 * r))
    p.poe('Hips', G.rot(G.X, -9 + 13 * frente))
    p.tronco(17 + 17 * frente + 1.5 * r, lado, giro)
    p.cabeca(-2 - 14 * frente - 1.0 * r + cab[0], cab[1], cab[2])
    p.perna('Left', V((.030, -.40, 0)), 0, 10)
    p.perna('Right', V((-.035, -.33, 0)), 0, 14)
    for l, sg, m in (('Left', 1, esq), ('Right', -1, dir_)):
        if m:
            F.mao_em(p, l, V(m[0]), m[1], m[2], (.9 * sg, .35, -.75), m[3], 12)
        else:
            F.mao_em(p, l, V((BRACO.x * sg, BRACO.y, BRACO.z + .0015 * r)), (-.10 * sg, -.93, -.30), (0, -.28, -1), (.95 * sg, .35, -.6), (26, 30, 18), 10)
    if fala:
        b = max(0., math.sin(G.PI2 * f * 7) * .6 + math.sin(G.PI2 * f * 11 + 1.) * .4)
        p.poe('Jaw', G.rot(G.X, fala * (1.2 + 5.5 * b)))
    return p.fecha()


def quieto(f):
    return senta(f, cab=(1.5 * math.sin(G.PI2 * f), 7 * math.sin(G.PI2 * f), 2))


def falando(f):
    return senta(f, .10, (3.5 * math.sin(G.PI2 * f * 3), 5 * math.sin(G.PI2 * f), 3), fala=1.)


def gesticula(f):
    """A mão direita larga a cadeira e desenha no ar o que ele conta."""
    s, c, n = math.sin(G.PI2 * f), math.cos(G.PI2 * f), math.sin(G.PI2 * f * 2)
    m = (V((-.235 + .05 * s, -.42 - .03 * c, 1.03 + .035 * n)), (.25 + .2 * s, -.9, .22 + .15 * n), (.75, .1, -.55 + .2 * c), (18 + 6 * n, 20, 12))
    return senta(f, .28, (2.5 * n, 6 * s, 2), dir_=m, fala=1.)


def debruca(f):
    """Sai do encosto e traz o rosto para perto do fogo."""
    k = G.suave(f / .72)
    return senta(f, .10 + .95 * k, (1.5 * math.sin(G.PI2 * f), 4 - 6 * k, 3 * k), ar=1)


def perto(f):
    return senta(f, 1.05, (2.2 * math.sin(G.PI2 * f * 2), -2 + 3 * math.sin(G.PI2 * f), 3), fala=.9)


def oferece(f):
    """Aponta a tigela com a mão aberta: coma."""
    k = G.suave(f / .35) * (1 - G.suave((f - .72) / .28))
    e = (BRACO.lerp(V((.47, -.52, .92)), k), V((-.10, -.93, -.30)).lerp(V((.30, -.95, -.05)), k), V((0, -.28, -1)).lerp(V((-.35, .05, .95)), k), (26 - 14 * k, 30 - 16 * k, 18 - 8 * k))
    return senta(f, .10 + .35 * k, (3 * k, 10 * k, 2), esq=e, fala=.9 * k)


ACOES = {'quieto': (quieto, 6., True), 'falando': (falando, 5., True), 'gesticula': (gesticula, 6., True), 'debruca': (debruca, 2.6, False), 'perto': (perto, 5., True), 'oferece': (oferece, 3.4, False)}


def veste_pose(arm, p):
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        q = p.r.get(pb.name)
        pb.rotation_quaternion = base[pb.name].inverted() @ q @ base[pb.name] if q is not None else (1, 0, 0, 0)
    arm.pose.bones['Hips'].location = base['Hips'].inverted() @ p.quadril
    bpy.context.view_layer.update()


def manta(arm, pecas):
    """Pano pesado que cai no colo: simulado em cima das pernas já sentadas."""
    veste_pose(arm, quieto(0))
    dg = bpy.context.evaluated_depsgraph_get()
    cols = []
    for o in pecas:
        if o.name.startswith(('Calca', 'Casaco', 'Botas')):
            c = bpy.data.objects.new('Col' + o.name, bpy.data.meshes.new_from_object(o.evaluated_get(dg)))
            bpy.context.scene.collection.objects.link(c)
            cols.append(c)
    eixos, cinza = (V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))), F.liso('Col', (.5, .5, .5), 1)
    for nome, centro, tam in (('Assento', (0, -.10, .40), (.60, .50, .06)), ('BracoE', (.335, -.02, .72), (.07, .40, .045)), ('BracoD', (-.335, -.02, .72), (.07, .40, .045))):
        cols.append(L.caixa(nome, V(centro), eixos, tam, cinza, .004))
    n, m, larg, comp = 46, 58, .84, 1.02
    vs = [((i / (n - 1) - .5) * larg, .02 - comp * j / (m - 1), .86 + .015 * math.sin(i * .7)) for j in range(m) for i in range(n)]
    fs = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(m - 1) for i in range(n - 1)]
    pano = F.tecido('LioManta', 'hessian_230_1k', (.165, .088, .060))
    im = bpy.data.images['LioManta']                          # listras tecidas, das duas direções
    px = np.empty(len(im.pixels), np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(im.size[1], im.size[0], 4)
    u, v = (np.linspace(0, 1, im.size[k], endpoint=False) for k in (0, 1))
    lista = lambda q: 1 - .55 * ((q > .06) & (q < .34)) + .9 * ((q > .47) & (q < .50)) + .5 * ((q > .54) & (q < .555)) - .30 * ((q > .72) & (q < .80))
    px[..., :3] *= (np.sqrt(np.clip(lista(u), 0, 3))[None, :] * np.sqrt(np.clip(lista(v), 0, 3))[:, None])[..., None]
    im.pixels.foreach_set(px.clip(0, 1).ravel())
    im.pack()
    o = L.objeto('Manta', vs, fs, pano)
    for u in list(o.data.uv_layers):
        o.data.uv_layers.remove(u)
    l = o.data.uv_layers.new(name='UVMap').data
    for lp in o.data.loops:
        v = lp.vertex_index
        l[lp.index].uv = (v % n / (n - 1) * larg / .17, v // n / (m - 1) * comp / .17)
    g = o.vertex_groups.new(name='pino')                      # a beirada de cima fica presa na cintura
    g.add([i for i in range(n) if abs(i / (n - 1) - .5) < .22], 1., 'REPLACE')
    L.simula(o, cols, 70, 'pino', .5, 0., 10, 1.2, .010)
    o.vertex_groups.clear()
    L.mod(o, 'SUBSURF', levels=1, render_levels=1)
    L.aplica(o)
    o = L.espessura(o, .008) or o
    o.data.shade_smooth()
    for c in cols:
        bpy.data.objects.remove(c)
    for pb in arm.pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    return o


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    corpo = pele()
    vestido = roupas(corpo)
    fio = R.material_fio()
    tapa = [o for o in vestido if o.name.startswith(('Gola', 'Volta', 'Gorro', 'Barra', 'Casaco'))]
    fios = [barba(corpo, tapa, fio)[0], cabelo(corpo, tapa, fio)[0], sobrancelhas(corpo, fio)[0]]
    L.apara(corpo, lambda c: c.z > 1.6 and c.z > linha_gorro(c) + .010)          # debaixo do gorro não há pele para furar a lã
    pecas = [corpo] + vestido + fios + L.olhos({'Olho': olho_claro()})
    a = bpy.data.armatures.new('Esqueleto')
    arm = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail, r.use_deform = (0, 0, 0), (0, 0, .15), False
    for n in OSSOS:
        b = a.edit_bones.new(n)
        b.head, b.tail = A[n], B[n]
        b.parent = a.edit_bones[L.PAI[n] or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in pecas:
            bpy.data.objects.remove(o)
    for o in pecas:
        o.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    colo = manta(arm, vestido)
    por_mat = {}
    for o in pecas:
        o.modifiers.clear()
        por_mat.setdefault(o.data.materials[0].name, []).append(o)
    for n, objs in por_mat.items():
        for o in objs:
            if n != 'LioPelo':
                for at in list(o.data.color_attributes):
                    o.data.color_attributes.remove(at)
        j = L.une(objs, n)
        j.parent = arm
        j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    colo.name = 'LioManta'
    colo.parent = arm
    arm.animation_data_create()
    bpy.context.scene.render.fps = G.QPS
    base = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
    for pb in arm.pose.bones:
        pb.rotation_mode = 'QUATERNION'
    for nome, (fn, seg, repete) in ACOES.items():
        n = int(round(seg * G.QPS))
        poses = [fn(k / n) for k in range(n if repete else n + 1)]
        G.grava_acao(arm, nome, poses, [{}] * len(poses), n, base)
    os.makedirs(SAIDA, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(AQUI, 'senhor.blend'))
    arq = os.path.join(SAIDA, 'senhor.glb')
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_yup=True, export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
                              export_optimize_animation_size=True, export_image_format='AUTO', export_tangents=True, export_rest_position_armature=True)
    print('senhor.glb %.1f MB, %d triângulos' % (os.path.getsize(arq) / 1e6, sum(len(o.data.polygons) * 2 for o in bpy.data.objects if o.type == 'MESH')))


if __name__ == '__main__':
    main()
