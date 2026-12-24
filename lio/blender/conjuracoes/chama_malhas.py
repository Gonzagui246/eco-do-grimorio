"""A Chama: anéis de letras, selo, fitas de luz, pedras e os comandos do fogo, animados no Blender. O Godot só toca.

Uso (python com bpy):  python chama_malhas.py      grava chama_mao.glb, chama_voo.glb e chama_estouro.glb em assets/conjuracoes/
O nome de cada peça diz ao Godot que material usar: Anel_ (letras), Fio_, Selo_, Fita_ e Pedra_.
Ctl_ é um comando: a escala X dele, quadro a quadro, é um número (força do fogo, da luz, quanto da fita já apareceu...).
Eixos do Blender: frente do Lio = -Y, para cima = +Z. A origem de chama_mao é o meio da chama, um palmo acima da palma.
"""
import math
import os
import random

import bpy
from mathutils import Matrix, Quaternion, Vector as V, noise

AQUI = os.path.dirname(os.path.abspath(__file__))
SAI = os.path.join(AQUI, '..', '..', 'assets', 'conjuracoes')
QPS = 30
PI2 = 2 * math.pi
# os instantes são os de lio_chama.py
NASCE, ABRE, FECHA, SOLTA, FIM = .72, 1.02, 1.56, 2.03, 3.8


def suave(x):
    x = min(1., max(0., x))
    return x * x * (3 - 2 * x)


def sobe(t, a, b):
    return suave((t - a) / (b - a))


def salta(x):
    """Chega passando um pouco do ponto."""
    x = min(1., max(0., x))
    return 1 + 2.4 * (x - 1) ** 3 + 1.4 * (x - 1) ** 2


def comeca():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = QPS


def malha(nome, verts, uvs, faces, cor=None):
    me = bpy.data.meshes.new(nome)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    uv = me.uv_layers.new(name='UV')
    for l in me.loops:
        uv.data[l.index].uv = uvs[l.vertex_index]
    if cor is not None:
        c = me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT')
        for i in range(len(verts)):
            c.data[i].color = cor if isinstance(cor, tuple) else cor[i]
        me.color_attributes.active_color = c
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_mode = 'QUATERNION'
    return o


def faixa(nome, pontos, larguras, lados, fecha=False, cor=None):
    """Tira de luz por uma lista de pontos; lados = para onde ela se alarga em cada um. UV.x corre o comprimento, UV.y a largura."""
    vs, us, fs, n = [], [], [], len(pontos)
    for i, (p, w, l) in enumerate(zip(pontos, larguras, lados)):
        for k in (0, 1):
            vs.append(V(p) + V(l) * w * (k - .5))
            us.append((i / (n - 1), k))
        if i:
            a = 2 * i
            fs.append((a - 2, a - 1, a + 1, a))
    return malha(nome, vs, us, fs, cor)


def anel(nome, a, b, larg, em_pe=0., n=128, cor=(0, 0, 0, 1)):
    """Elipse no plano XZ. em_pe = 1 deixa a faixa de pé, como a borda de uma coroa."""
    ps, ls = [], []
    for i in range(n + 1):
        t = PI2 * i / n
        ps.append(V((math.cos(t) * a, 0, math.sin(t) * b)))
        fora = V((math.cos(t) * b, 0, math.sin(t) * a)).normalized()
        ls.append((fora * (1 - em_pe) + V((0, 1, 0)) * em_pe).normalized())
    return faixa(nome, ps, [larg] * (n + 1), ls, cor=cor)


def anima(o, fn, seg):
    """fn(t) -> (lugar, giro, escala), gravado quadro a quadro."""
    ant = None
    for q in range(round(seg * QPS) + 1):
        p, g, e = fn(q / QPS)
        if ant and ant.dot(g) < 0:
            g = -g
        ant = g
        o.location, o.rotation_quaternion = p, g
        o.scale = (e,) * 3 if isinstance(e, (int, float)) else e
        for d in ('location', 'rotation_quaternion', 'scale'):
            o.keyframe_insert(d, frame=q)


def comando(nome, fn, seg):
    o = bpy.data.objects.new('Ctl_' + nome, None)
    bpy.context.scene.collection.objects.link(o)
    o.rotation_mode = 'QUATERNION'
    anima(o, lambda t: (V(), Quaternion(), (max(0, fn(t)) + .001, 1, 1)), seg)


def grava(nome):
    """Junta as animações de todas as peças numa só, com o nome do arquivo."""
    bpy.context.scene.frame_start = 0
    fim = 0
    formas = [o.data.shape_keys for o in bpy.data.objects if o.type == 'MESH' and o.data.shape_keys]
    for o in list(bpy.data.objects) + formas:
        ad = o.animation_data
        if ad and ad.action:
            ac, slot = ad.action, ad.action_slot
            fim = max(fim, ac.frame_range[1])
            tr = ad.nla_tracks.new()
            tr.name = nome
            s = tr.strips.new(nome, 0, ac)
            s.action_slot = slot
            ad.action = None
    bpy.context.scene.frame_end = int(fim)
    os.makedirs(SAI, exist_ok=True)
    arq = os.path.join(SAI, nome + '.glb')
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_materials='NONE',
                              export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_normals=True)
    print('gravado', nome, os.path.getsize(arq) // 1024, 'KB')


# ---------------------------------------------------------------- na mão
def mao():
    comeca()
    r = random.Random(3)
    recolhe = lambda t: 1 - .86 * sobe(t, FECHA, SOLTA - .10)
    some = lambda t: 1 - sobe(t, SOLTA - .06, SOLTA + .03)

    # a flor: elipses com letras que giram em eixos diferentes, cada uma abrindo na sua vez
    def petala(nome, i, n, com_letras):
        a = r.uniform(.225, .255) if com_letras else r.uniform(.17, .30)
        b = a * (r.uniform(.46, .60) if com_letras else r.uniform(.30, .75))
        o = anel(nome, a, b, .030 if com_letras else .0075, em_pe=.25 if com_letras else 0., cor=(r.random(), r.random(), 0, 1))
        eixo = Quaternion((0, 1, 0), math.pi * i / n + r.uniform(-.08, .08))
        tomba, vel, fase = r.uniform(.30, .75), r.choice((-1, 1)) * r.uniform(.9, 1.5), r.uniform(0, PI2)
        t0 = ABRE + .045 * i + r.uniform(0, .05)

        def fn(t):
            corre = t + 1.9 * sobe(t, FECHA, SOLTA) ** 2          # ao recolher, tudo roda mais depressa
            g = Quaternion((0, 1, 0), .55 * vel * corre) @ eixo @ Quaternion((1, 0, 0), tomba * math.sin(vel * corre * 1.7 + fase)) @ Quaternion((0, 0, 1), .5 * math.sin(corre * 1.3 + fase))
            return V((0, 0, .02 * math.sin(t * 2 + fase))), g, max(.0005, salta((t - t0) / .34) * recolhe(t) * some(t) * (1 + .03 * math.sin(t * 5 + fase)))
        anima(o, fn, FIM)
    for i in range(5):
        petala('Anel_%d' % i, i, 5, True)
    for i in range(7):
        petala('Fio_%d' % i, i, 7, False)

    # o selo por trás da chama, virado para quem olha o Lio de frente, e um deitado sob a mão
    disco = [(-.5, 0, -.5), (.5, 0, -.5), (.5, 0, .5), (-.5, 0, .5)]
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    s = malha('Selo_meio', disco, uv, [(0, 1, 2, 3)], (0, 0, 0, 1))
    anima(s, lambda t: (V((0, .03, 0)), Quaternion((0, 1, 0), 1.1 * t + 5 * sobe(t, FECHA, SOLTA) ** 2), max(.0005, .30 * salta((t - ABRE - .12) / .4) * recolhe(t) * some(t))), FIM)
    s = malha('Selo_mao', [(x, z, 0) for x, _, z in disco], uv, [(0, 1, 2, 3)], (.5, 0, 0, 1))
    anima(s, lambda t: (V((0, 0, -.13)), Quaternion((0, 0, 1), -.8 * t), max(.0005, .36 * salta((t - NASCE) / .45) * (1 - .9 * sobe(t, FECHA, FECHA + .22)) * some(t))), FIM)

    # fitas que nascem no antebraço, sobem em volta da mão e se enroscam na chama; outras vêm de longe e entram
    def fita(nome, pontos, larg, atraso, tipo):
        n = len(pontos)
        ls = []
        for i in range(n):
            d = (pontos[min(n - 1, i + 1)] - pontos[max(0, i - 1)]).normalized()
            f = d.cross(V((0, -1, .15)))
            ls.append(f.normalized() if f.length > .05 else V((1, 0, 0)))
        for i in range(1, n):                                # sem viradas bruscas
            if ls[i].dot(ls[i - 1]) < 0:
                ls[i] = -ls[i]
        for _ in range(3):
            ls = [(ls[max(0, i - 1)] + ls[i] * 2 + ls[min(n - 1, i + 1)]).normalized() for i in range(n)]
        w = [larg * (.25 + .75 * math.sin(math.pi * i / (n - 1)) ** .7) for i in range(n)]
        o = faixa(nome, pontos, w, ls, cor=(atraso, r.random(), tipo, 1))
        anima(o, lambda t: (V(), Quaternion((0, 0, 1), .5 * (t - 1)), 1 - .75 * sobe(t, FECHA, SOLTA)), FIM)
    for i in range(6):                                       # do antebraço (atrás e abaixo da palma) para a chama
        f0, volta = PI2 * i / 6, r.uniform(1.5, 2.1)
        ps = []
        for k in range(72):
            x = k / 71
            raio = (.062 + .035 * math.sin(math.pi * x)) * (1 - .45 * sobe(x, .75, 1)) * (1 + .5 * sobe(x, .35, .6) * (1 - sobe(x, .7, 1)))
            cx = V((.04, .20, -.20)) * (1 - x) ** 1.6 + V((0, 0, .22)) * x ** 2 + V((0, .0, -.10)) * (4 * x * (1 - x)) * .5
            a = f0 + PI2 * volta * x
            ps.append(cx + V((math.cos(a) * raio, math.sin(a) * raio * .8, math.sin(a) * raio * .25)))
        fita('Fita_braco%d' % i, ps, r.uniform(.009, .017), .06 * i, 0.)
    for i in range(7):                                       # do escuro em volta para dentro do fogo
        f0, alto, longe = PI2 * i / 7 + r.uniform(-.2, .2), r.uniform(-.35, .55), r.uniform(.7, 1.15)
        ps = []
        for k in range(80):
            x = k / 79
            raio = longe * (1 - x) ** 1.35 + .03
            a = f0 + 3.6 * x ** 1.2
            w = noise.noise_vector(V((x * 3, i * 3.1, .5))) * .10 * math.sin(math.pi * x)
            ps.append(V((math.cos(a) * raio, math.sin(a) * raio * .75, alto * (1 - x) ** 1.2)) + w)
        fita('Fita_vem%d' % i, ps, r.uniform(.008, .020), .075 * i, 1.)

    # o empurrão: três coroas de letras que se abrem na frente da palma
    for i, (tam, longe, dura) in enumerate(((.62, .10, .50), (.95, .38, .60), (1.35, .80, .72))):
        o = anel('Anel_tiro%d' % i, 1., 1., .085, em_pe=.35, n=96, cor=(.3 * i, r.random(), 1, 1))
        t0 = SOLTA + .015 + .035 * i
        anima(o, lambda t, tam=tam, longe=longe, t0=t0, dura=dura, i=i: (V((0, -longe * (1 - math.exp(-max(0, t - t0) * 9)) - .02, -.05)), Quaternion((0, 1, 0), (1.6 if i % 2 else -1.6) * t),
              max(.0005, tam * .5 * (1 - math.exp(-max(0, t - t0) * 9)) if t < t0 + dura else .0005)), FIM)

    pulsa = lambda t: 1 + .16 * math.sin(t * 23) * math.sin(t * 9.7)
    comando('fogo', lambda t: sobe(t, NASCE, ABRE + .1) * (1 - .35 * sobe(t, FECHA, 1.86)) * (1 - sobe(t, SOLTA - .03, SOLTA + .06)) * pulsa(t), FIM)
    comando('fogo_tam', lambda t: (.18 + .82 * salta((t - NASCE) / .5)) * (1 - .52 * sobe(t, FECHA, 1.86)), FIM)
    comando('luz', lambda t: .9 * sobe(t, NASCE - .05, ABRE) * (1 - .15 * sobe(t, FECHA, 1.86)) * pulsa(t) * (1 - sobe(t, SOLTA, SOLTA + .2)) + 2.6 * math.exp(-max(0, t - SOLTA) * 8) * (t >= SOLTA - .02), FIM)
    comando('aneis', lambda t: sobe(t, ABRE, ABRE + .25) * (1 + 1.3 * sobe(t, FECHA, SOLTA - .05)) * some(t), FIM)
    comando('tiro', lambda t: (t >= SOLTA) * math.exp(-max(0, t - SOLTA) * 4.5) * 1.6, FIM)
    comando('fita_ponta', lambda t: 1.5 * sobe(t, NASCE - .30, ABRE + .55) + .7 * sobe(t, FECHA, SOLTA), FIM)       # até onde a fita já apareceu
    comando('fita_cauda', lambda t: 1.0 * sobe(t, ABRE + .35, FECHA + .15) * .55 + 1.7 * sobe(t, FECHA, SOLTA + .02), FIM)  # e até onde já se apagou
    comando('brasas', lambda t: sobe(t, NASCE, ABRE) * (1 - sobe(t, SOLTA - .02, SOLTA + .03)), FIM)
    comando('calor', lambda t: sobe(t, NASCE + .1, ABRE + .2) * (1 - .7 * sobe(t, SOLTA, SOLTA + .8)) * (1 - sobe(t, 3.0, 3.5)), FIM)      # a pele ainda acesa depois
    comando('fumo', lambda t: sobe(t, SOLTA + .10, SOLTA + .30) * (1 - sobe(t, 2.9, 3.4)), FIM)
    grava('chama_mao')


# ---------------------------------------------------------------- em voo (laço de 1 s; o voo é para -Y)
def voo():
    comeca()
    r = random.Random(8)
    for i in range(3):
        o = anel('Anel_v%d' % i, .20 + .035 * i, .15 + .02 * i, .028, em_pe=.3, n=80, cor=(r.random(), r.random(), 0, 1))
        g0 = Quaternion((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)), r.uniform(.4, 1.3))
        eixo = V((r.uniform(-.4, .4), 1, r.uniform(-.4, .4))).normalized()
        anima(o, lambda t, g0=g0, eixo=eixo, i=i: (V(), Quaternion(eixo, PI2 * t * (1 if i % 2 else -1)) @ g0, 1.), 1.)
    for i in range(5):
        f0, vol, ab = PI2 * i / 5, r.uniform(.9, 1.5), r.uniform(.10, .19)
        ps, ls = [], []
        for k in range(70):
            x = k / 69
            a = f0 + PI2 * vol * x
            raio = ab * (math.sin(math.pi * min(1, x * 1.25 + .12)) ** .8) + .012
            ps.append(V((math.cos(a) * raio, 1.75 * x - .10, math.sin(a) * raio)))
            ls.append(V((-math.sin(a), 0, math.cos(a))))
        o = faixa('Fita_v%d' % i, ps, [r.uniform(.012, .022) * (1 - .85 * k / 69) for k in range(70)], ls, cor=(0, r.random(), .5, 1))
        anima(o, lambda t: (V(), Quaternion((0, 1, 0), PI2 * t), 1.), 1.)
    grava('chama_voo')


# ---------------------------------------------------------------- onde bate (origem no chão)
def estouro():
    comeca()
    r = random.Random(21)
    dura = 2.6
    chao = [(-1, -1, 0), (1, -1, 0), (1, 1, 0), (-1, 1, 0)]
    uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
    sai = lambda t, k: 1 - math.exp(-t * k)
    s = malha('Selo_chao', chao, uv, [(0, 1, 2, 3)], (.2, 0, 0, 1))
    anima(s, lambda t: (V((0, 0, .03)), Quaternion((0, 0, 1), .9 * sai(t, 3) + .12 * t), .15 + 1.75 * sai(t, 8)), dura)
    for i, (ra, al, k) in enumerate(((2.5, .10, 6.), (1.7, .42, 7.), (1.15, .85, 6.), (3.3, .05, 4.))):      # coroas que se abrem rente ao chão e no ar
        o = anel('Anel_e%d' % i, 1, 1, .075 if i < 3 else .04, em_pe=.75, n=128, cor=(.2 * i, r.random(), 0, 1))
        dt = Quaternion((r.uniform(-1, 1), r.uniform(-1, 1), 0), r.uniform(.06, .22) if i in (1, 2) else 0) @ Quaternion((1, 0, 0), math.pi / 2)
        anima(o, lambda t, ra=ra, al=al, k=k, dt=dt, i=i: (V((0, 0, .05 + al * sai(t, 5))), Quaternion((0, 0, 1), (.7 if i % 2 else -.7) * t) @ dt, .05 + ra * sai(t, k)), dura)
    for i in range(11):                                      # fitas que rodam para cima, em redemoinho
        f0, vol, alto, ra = PI2 * i / 11 + r.uniform(-.2, .2), r.uniform(.45, .9), r.uniform(1.1, 2.7), r.uniform(.35, .75)
        ps, ls = [], []
        for k in range(80):
            x = k / 79
            a = f0 + PI2 * vol * x
            raio = ra * (1.15 - .75 * x + .9 * x ** 3)
            ps.append(V((math.cos(a) * raio, math.sin(a) * raio, alto * x ** 1.25 + .03)))
            ls.append((V((0, 0, 1)) * .8 + V((math.cos(a), math.sin(a), 0)) * .6).normalized())
        w = r.uniform(.030, .075)
        o = faixa('Fita_e%d' % i, ps, [w * math.sin(math.pi * min(1, .06 + k / 79 * .94)) ** .6 for k in range(80)], ls, cor=(r.uniform(0, .25), r.random(), .5, 1))
        anima(o, lambda t: (V(), Quaternion((0, 0, 1), 1.5 * sai(t, 2.2)), (.55 + .75 * sai(t, 4),) * 2 + (.75 + .35 * sai(t, 3),)), dura)
    for i in range(26):                                      # pedras arrancadas: voam, batem e rolam
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
        o = bpy.context.object
        o.name = 'Pedra_%d' % i
        sem = V((i * 3.7, i * 1.3, 0))
        for v in o.data.vertices:
            v.co *= .72 + .55 * noise.noise(v.co * 1.1 + sem) + .22 * noise.noise(v.co * 2.7 + sem)
        o.data.shade_flat()
        o.rotation_mode = 'QUATERNION'
        tam = r.uniform(.022, .075) * (1.4 if i < 5 else 1)
        a, vh, vz = r.uniform(0, PI2), r.uniform(1.2, 4.2), r.uniform(2.2, 6.0)
        p, v, eixo, w, g = V((math.cos(a) * .3, math.sin(a) * .3, .05)), V((math.cos(a) * vh, math.sin(a) * vh, vz)), V((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized(), r.uniform(6, 16), Quaternion()
        linha = []
        for q in range(round(dura * QPS) + 1):
            linha.append((p.copy(), g.copy()))
            for _ in range(8):
                h = 1 / QPS / 8
                v.z -= 9.8 * h
                p = p + v * h
                g = Quaternion(eixo, w * h) @ g
                if p.z < tam * .7 and v.z < 0:
                    p.z = tam * .7
                    v = V((v.x * .55, v.y * .55, -v.z * .30 if v.z < -.6 else 0))
                    w *= .5
        esc = V((r.uniform(.7, 1.3), r.uniform(.7, 1.2), r.uniform(.6, 1.))) * tam
        anima(o, lambda t, linha=linha, esc=esc: (*linha[min(len(linha) - 1, round(t * QPS))], tuple(esc)), dura)
    comando('selo', lambda t: sobe(t, 0, .06) * (1.5 * math.exp(-t * 2.2) + .25 * (1 - sobe(t, 1.2, 2.4))), dura)
    comando('aneis', lambda t: sobe(t, 0, .04) * math.exp(-t * 2.6) * 1.5, dura)
    comando('fita_ponta', lambda t: 1.45 * sai(t, 4.2), dura)
    comando('fita_cauda', lambda t: 1.6 * sobe(t, .18, 1.25), dura)
    comando('luz', lambda t: 3.2 * math.exp(-t * 6) + .9 * (1 - sobe(t, .5, 2.2)) * (1 + .25 * math.sin(t * 31) * math.sin(t * 12)), dura)
    comando('clarao', lambda t: math.exp(-t * 13), dura)
    comando('marca', lambda t: sobe(t, 0, .1) * (1 - .8 * sobe(t, .4, 2.5)), dura)
    grava('chama_estouro')


if __name__ == '__main__':
    mao()
    voo()
    estouro()
