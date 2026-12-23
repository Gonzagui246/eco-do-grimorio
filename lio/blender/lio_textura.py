"""Materiais PBR do Lio: receitas procedurais assadas em três atlas (pele, tecido, couro) + fios + olho."""
import math
import os

import bpy
import numpy as np

try:
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:                             # o Python do Blender vem sem o Pillow: instala ao lado dos scripts
    import subprocess
    import sys
    _libs = os.path.join(os.path.dirname(os.path.abspath(__file__)), '.libs')
    sys.path.insert(0, _libs)
    try:
        from PIL import Image, ImageDraw, ImageFilter
    except ImportError:
        _py = os.path.join(sys.prefix, 'bin', 'python.exe' if os.name == 'nt' else 'python3')
        subprocess.check_call([_py, '-m', 'pip', 'install', '--target', _libs, 'pillow'])
        from PIL import Image, ImageDraw, ImageFilter

import lio_modelo as L
import lio_pelos as H

AQUI = os.path.dirname(os.path.abspath(__file__))
OZ = H.OLHO_Z
TEX = os.path.join(AQUI, 'texturas')


class R:
    """Atalhos para montar nós de material."""
    def __init__(s, nome):
        s.m = bpy.data.materials.get(nome) or bpy.data.materials.new(nome)
        s.m.use_nodes = True
        s.t = s.m.node_tree
        s.t.nodes.clear()
        s.pos = s.no('ShaderNodeNewGeometry').outputs['Position']

    def no(s, tipo, ent=(), **k):
        n = s.t.nodes.new(tipo)
        for a, b in k.items():
            setattr(n, a, b)
        for i, v in (ent.items() if isinstance(ent, dict) else enumerate(ent)):
            if v is None:
                continue
            if isinstance(v, bpy.types.NodeSocket):
                s.t.links.new(v, n.inputs[i])
            else:
                n.inputs[i].default_value = v
        return n

    def mat(s, op, *a):
        return s.no('ShaderNodeMath', a, operation=op).outputs[0]

    def estica(s, x, y, z):
        return s.no('ShaderNodeVectorMath', (s.pos, (x, y, z)), operation='MULTIPLY').outputs[0]

    def ruido(s, esc, det=4, rug=.55, vec=None, dist=0):
        return s.no('ShaderNodeTexNoise', {'Vector': vec or s.pos, 'Scale': esc, 'Detail': det, 'Roughness': rug, 'Distortion': dist}).outputs[0]

    def faixa(s, v, a, b, c=0., d=1.):
        return s.no('ShaderNodeMapRange', {0: v, 1: a, 2: b, 3: c, 4: d}, interpolation_type='SMOOTHSTEP').outputs[0]

    def cor(s, fac, a, b, modo='MIX'):
        n = s.t.nodes.new('ShaderNodeMix')
        n.data_type, n.blend_type = 'RGBA', modo
        for i, v in ((0, fac), (6, a), (7, b)):
            if isinstance(v, bpy.types.NodeSocket):
                s.t.links.new(v, n.inputs[i])
            else:
                n.inputs[i].default_value = (*v, 1) if i else v
        return n.outputs[2]

    def eixo(s, e):
        return s.no('ShaderNodeSeparateXYZ', (s.pos,)).outputs[e]

    def ao(s, dist=.04):
        n = s.no('ShaderNodeAmbientOcclusion', samples=6)
        n.inputs['Distance'].default_value = dist
        return n.outputs['AO']

    def ponta(s, a=.5, b=.56):
        return s.faixa(s.no('ShaderNodeNewGeometry').outputs['Pointiness'], a, b)

    def relevo(s, h, forca, dist, sobre=None):
        n = s.no('ShaderNodeBump', {'Strength': forca, 'Distance': dist, 'Height': h})
        if sobre:
            s.t.links.new(sobre, n.inputs['Normal'])
        return n.outputs[0]

    def fim(s, cor, rug, metal=0., normal=None):
        s.cor_, s.rug_, s.met_ = cor, rug, metal
        s.alfa_ = getattr(s, 'alfa_', None)
        s.bsdf = s.no('ShaderNodeBsdfDiffuse')
        if normal:
            s.t.links.new(normal, s.bsdf.inputs['Normal'])
        s.emi = s.no('ShaderNodeEmission')
        s.saida = s.no('ShaderNodeOutputMaterial')
        s.img = s.no('ShaderNodeTexImage')
        s.t.nodes.active = s.img
        s.orm = s.no('ShaderNodeCombineColor', (s.faixa(s.ao(.10), .15, .95, .35, 1.), rug, metal)).outputs[0]
        return s

    def passe(s, qual, img):
        s.img.image = img
        for l in list(s.saida.inputs[0].links) + list(s.emi.inputs[0].links):
            s.t.links.remove(l)
        if qual == 'normal':
            s.t.links.new(s.bsdf.outputs[0], s.saida.inputs[0])
        else:
            f = {'cor': s.cor_, 'orm': s.orm, 'alfa': s.alfa_, 'brilho': getattr(s, 'brilho_', None)}[qual]
            if f is None:
                s.emi.inputs[0].default_value = (1, 1, 1, 1) if qual == 'alfa' else (0, 0, 0, 1)
            else:
                s.t.links.new(f, s.emi.inputs[0])
            s.t.links.new(s.emi.outputs[0], s.saida.inputs[0])


def rasgo(r, fundo=.075, furos=True):
    """Transparência da barra: rasgos verticais, fios soltos e alguns furos. Lê o atributo 'borda' (0..20 cm)."""
    d = r.mat('MULTIPLY', r.no('ShaderNodeAttribute', attribute_name='borda').outputs['Fac'], .20)
    larg = r.faixa(r.ruido(11, 3, .55, r.estica(1, 1, .10)), .44, .74)
    dente = r.faixa(r.ruido(62, 3, .65, r.estica(1, 1, .10)), .35, .75, 0, .024)
    lim = r.mat('ADD', r.mat('MULTIPLY', r.mat('POWER', larg, 1.6), fundo), r.mat('ADD', dente, .001))
    a = r.mat('GREATER_THAN', d, lim)
    if furos:
        fz = r.mat('GREATER_THAN', r.ruido(21, 4, .6, r.estica(1, 1, .45)), r.faixa(d, .02, .19, .665, .83))
        a = r.mat('MULTIPLY', a, r.mat('SUBTRACT', 1, fz))
    r.alfa_ = a
    return r.faixa(r.mat('SUBTRACT', d, lim), 0, .012, 1, 0)           # 1 perto do rasgo (fibra clara)


def pano(nome, clara, escura, suja, esc_fio, lama=(.0, .0), rug=.92, trama=.35, desbota=.5, fundo=0., dobra=.0):
    r = R(nome)
    fibra = rasgo(r, fundo) if fundo else None
    g = r.ruido(5, 6, .62)
    c = r.cor(r.faixa(g, .33, .68), escura, clara)
    c = r.cor(r.faixa(r.ruido(9, 6, .7, r.estica(1, 1, .35)), .50, .74, 0, .70), c, suja)              # manchas escorridas
    c = r.cor(r.faixa(r.ruido(36, 5, .75), .54, .76, 0, .45), c, tuple(x * .45 for x in escura))
    c = r.cor(r.mat('MULTIPLY', r.ponta(.505, .57), desbota), c, tuple(min(1, x * 1.8 + .02) for x in clara))
    if lama[1]:
        h = r.mat('ADD', r.eixo(2), r.faixa(r.ruido(12, 6, .72), .25, .75, -.16, .16))
        c = r.cor(r.faixa(h, lama[1], lama[0], 0, .88), c, (.078, .057, .038))
        c = r.cor(r.mat('MULTIPLY', r.faixa(h, lama[1] - .12, lama[0] - .06, 0, .7), r.faixa(r.ruido(48, 5, .7), .4, .62)), c, (.030, .022, .015))
    fio = r.mat('ADD', r.ruido(esc_fio, 2, .5, r.estica(1, 1, .14)), r.ruido(esc_fio, 2, .5, r.estica(.14, .14, 1)))
    c = r.cor(r.faixa(fio, .75, 1.25, .45, 0), c, (.0, .0, .0))
    n = r.relevo(r.ruido(60, 3, .6), .25, .002)
    if dobra:
        n = r.relevo(r.ruido(17, 4, .55, r.estica(1, 1, .22), .6), dobra, .012, n)
    if fibra:
        c = r.cor(r.mat('MULTIPLY', fibra, .6), c, tuple(min(1, x * 2.0 + .03) for x in clara))
    c = r.cor(r.faixa(r.ao(.035), .35, .95, .65, 0), c, (.012, .010, .008))
    return r.fim(c, r.faixa(g, .3, .7, rug, rug - .08), 0., r.relevo(fio, trama, .0012, n))


def papel():
    r = R('Papel')
    g = r.ruido(24, 6, .7)
    uv = r.no('ShaderNodeUVMap', uv_map='Faixa').outputs[0]
    s = r.no('ShaderNodeSeparateXYZ', (uv,))
    u, v = s.outputs[0], s.outputs[1]
    c = r.cor(r.faixa(g, .3, .7), (.255, .185, .105), (.40, .315, .20))
    c = r.cor(r.faixa(r.ruido(70, 5, .75), .56, .72, 0, .7), c, (.10, .062, .034))
    tr = r.no('ShaderNodeVectorMath', (r.no('ShaderNodeVectorMath', (uv, (3.2, 9, 1)), operation='MULTIPLY').outputs[0], (3, 7, 0)), operation='ADD').outputs[0]
    risc = r.faixa(r.mat('ABSOLUTE', r.mat('SUBTRACT', r.ruido(1.7, 2, .5, tr, 1.8), .5)), .045, .025)
    dentro = r.mat('MULTIPLY', r.mat('MULTIPLY', r.faixa(u, .16, .24), r.faixa(u, .84, .76)), r.mat('MULTIPLY', r.faixa(v, .10, .15), r.faixa(v, .92, .87)))
    c = r.cor(r.mat('MULTIPLY', r.mat('MULTIPLY', risc, dentro), .85), c, (.060, .028, .016))
    borda = r.mat('MINIMUM', r.mat('MINIMUM', u, r.mat('SUBTRACT', 1, u)), r.mat('MINIMUM', v, r.mat('SUBTRACT', 1, v)))
    c = r.cor(r.faixa(borda, 0, .10, .75, 0), c, (.075, .045, .026))
    return r.fim(c, .9, 0., r.relevo(g, .35, .002))


def corda_mat():
    r = R('Corda')
    f = r.ruido(520, 3, .6, r.estica(1, 1, .3))
    g = r.ruido(30, 5, .65)
    c = r.cor(r.faixa(g, .3, .7), (.115, .080, .046), (.235, .175, .108))
    c = r.cor(r.faixa(f, .55, .35, 0, .6), c, (.045, .030, .018))
    c = r.cor(r.faixa(r.ao(.008), .35, .95, .85, 0), c, (.018, .012, .007))
    return r.fim(c, .93, 0., r.relevo(f, .5, .0012))


def couro(nome, clara, escura, gasto=.8, costura=False, lama=None, rug=.62):
    r = R(nome)
    g = r.ruido(7, 6, .65)
    c = r.cor(r.faixa(g, .32, .70), escura, clara)
    c = r.cor(r.faixa(r.ruido(38, 6, .75), .55, .78, 0, .6), c, tuple(x * .35 for x in escura))
    risco = r.faixa(r.ruido(26, 3, .55, r.estica(1, 1, 7), .6), .640, .665)
    risco2 = r.faixa(r.ruido(19, 3, .55, r.estica(6, 1, 1.3), .8), .655, .680)
    risco = r.mat('MULTIPLY', r.mat('MAXIMUM', risco, risco2), .55)
    borda = r.mat('MULTIPLY', r.ponta(.52, .60), r.faixa(r.ruido(45, 5, .7), .35, .62, .25, 1.))
    uso = r.mat('MULTIPLY', r.mat('MAXIMUM', risco, borda), gasto)
    c = r.cor(uso, c, tuple(min(1, x * 2.3 + .03) for x in clara))
    grao = r.no('ShaderNodeTexVoronoi', {'Vector': r.pos, 'Scale': 330}, feature='F1').outputs[0]
    ruga = r.ruido(55, 5, .65, None, 1.2)
    n = r.relevo(ruga, .35, .0028)
    n = r.relevo(grao, .30, .0010, n)
    if costura:                                                                      # costuras nos lados do peito e no meio das costas
        x = r.mat('ABSOLUTE', r.eixo(0))
        for alvo, cond in ((.112, None), (.0, 'costas')):
            d = r.mat('ABSOLUTE', r.mat('SUBTRACT', x, alvo))
            sulco = r.faixa(d, .0005, .0026, 0, 1)
            ponto = r.mat('MULTIPLY', r.faixa(r.mat('ABSOLUTE', r.mat('SUBTRACT', d, .0065)), .0004, .0015, 1, 0),
                          r.faixa(r.mat('SINE', r.mat('MULTIPLY', r.eixo(2), 620)), -.1, .3))
            if cond:
                tras = r.faixa(r.eixo(1), -.01, 0)
                ponto = r.mat('MULTIPLY', ponto, tras)
                sulco = r.mat('MAXIMUM', sulco, r.mat('SUBTRACT', 1, tras))
            n = r.relevo(sulco, .7, .0025, n)
            n = r.relevo(ponto, .8, .0015, n)
            c = r.cor(r.mat('SUBTRACT', 1, sulco), c, (.012, .008, .005))
            c = r.cor(ponto, c, (.20, .15, .095))
    if lama:
        h = r.mat('ADD', r.eixo(2), r.faixa(r.ruido(17, 5, .7), .3, .7, -.05, .05))
        c = r.cor(r.faixa(h, lama[1], lama[0], 0, .9), c, (.055, .042, .030))
    c = r.cor(r.faixa(r.ao(.03), .3, .95, .75, 0), c, (.010, .007, .005))
    ru = r.mat('ADD', r.faixa(g, .3, .7, rug, rug - .14), r.mat('MULTIPLY', uso, .18))
    return r.fim(c, ru, 0., n)


def pele():
    r = R('Pele')
    im = bpy.data.images.load(os.path.join(AQUI, 'dados', 'pele_base.png'), check_existing=True)
    c = r.no('ShaderNodeTexImage', {'Vector': r.no('ShaderNodeUVMap', uv_map='UVMap').outputs[0]}, image=im, interpolation='Cubic').outputs[0]
    c = r.no('ShaderNodeHueSaturation', {'Hue': .5, 'Saturation': .96, 'Value': .80, 'Color': c}).outputs[0]
    c = r.cor(.55, c, (.62, .42, .33), 'MULTIPLY')
    c = r.cor(.35, c, (.33, .185, .125))
    c = r.cor(r.faixa(r.ruido(17, 5, .65), .42, .72, 0, .40), c, (.30, .125, .085))                   # pele queimada de sol e frio
    c = r.cor(r.faixa(r.ruido(95, 4, .7), .60, .74, 0, .45), c, (.17, .085, .055))                     # manchas da idade
    x, y, z = r.mat('ABSOLUTE', r.eixo(0)), r.eixo(1), r.eixo(2)
    cab = r.faixa(z, 1.52, 1.56)
    frente = r.faixa(y, -.085, -.115)
    # olheiras
    dx = r.mat('DIVIDE', r.mat('SUBTRACT', x, .032), .026)
    dz = r.mat('DIVIDE', r.mat('SUBTRACT', z, OZ - .010), .014)
    ol = r.faixa(r.mat('ADD', r.mat('MULTIPLY', dx, dx), r.mat('MULTIPLY', dz, dz)), 1.1, .1, 0, .50)
    c = r.cor(r.mat('MULTIPLY', ol, frente), c, (.16, .062, .055))
    # nariz e maçãs avermelhados
    na = r.mat('MULTIPLY', r.faixa(y, -.150, -.172, 0, .35), r.faixa(z, OZ - .055, OZ - .035))
    c = r.cor(na, c, (.45, .15, .11))
    # sombra da barba e couro cabeludo: pintados por vértice (máscara calculada na malha)
    mb = r.no('ShaderNodeAttribute', attribute_name='pelo').outputs['Color']
    sep = r.no('ShaderNodeSeparateColor', (mb,))
    fina = r.faixa(r.ruido(420, 2, .6), .35, .65, .55, 1.)
    c = r.cor(r.mat('MULTIPLY', sep.outputs[0], r.mat('MULTIPLY', fina, .92)), c, (.062, .054, .047))
    c = r.cor(r.mat('MULTIPLY', sep.outputs[1], .88), c, (.125, .115, .105))
    # cicatriz antiga na maçã esquerda do rosto
    a = r.mat('ADD', r.mat('SUBTRACT', r.eixo(0), .050), r.mat('MULTIPLY', r.mat('SUBTRACT', z, OZ - .030), .55))
    a = r.mat('ADD', a, r.faixa(r.ruido(60, 2), .3, .7, -.0015, .0015))
    cic = r.mat('MULTIPLY', r.faixa(r.mat('ABSOLUTE', a), .0022, .0005), r.mat('MULTIPLY', r.faixa(z, OZ - .055, OZ - .048), r.faixa(z, OZ - .010, OZ - .018)))
    cic = r.mat('MULTIPLY', cic, frente)
    c = r.cor(r.mat('MULTIPLY', cic, .7), c, (.52, .30, .25))
    # sujeira nas mãos, no pescoço e nas dobras
    maos = r.mat('SUBTRACT', 1, cab)
    suj = r.mat('MULTIPLY', r.faixa(r.ruido(30, 6, .7), .42, .66), r.mat('ADD', .16, r.mat('MULTIPLY', maos, .5)))
    c = r.cor(suj, c, (.060, .042, .030))
    c = r.cor(r.faixa(r.ao(.012), .35, .95, .60, 0), c, (.085, .034, .024))
    # rugas: testa (horizontais), pés de galinha, poros
    wt = r.mat('ADD', r.mat('MULTIPLY', r.mat('SUBTRACT', z, OZ + .030), 560), r.mat('MULTIPLY', r.ruido(26, 3), 7))
    tst = r.mat('MULTIPLY', r.mat('POWER', r.mat('ABSOLUTE', r.mat('SINE', r.mat('MULTIPLY', wt, .5))), .45),
                r.mat('MULTIPLY', r.faixa(z, OZ + .034, OZ + .044), r.mat('MULTIPLY', r.faixa(z, OZ + .078, OZ + .064), r.faixa(x, .058, .036))))
    tst = r.mat('MULTIPLY', tst, frente)
    ang = r.mat('ARCTAN2', r.mat('SUBTRACT', z, OZ), r.mat('SUBTRACT', x, .036))
    pg = r.mat('MULTIPLY', r.mat('POWER', r.mat('ABSOLUTE', r.mat('SINE', r.mat('ADD', r.mat('MULTIPLY', ang, 7), r.ruido(40, 2)))), .5),
               r.mat('MULTIPLY', r.faixa(x, .050, .056), r.mat('MULTIPLY', r.faixa(x, .078, .064), r.faixa(r.mat('ABSOLUTE', r.mat('SUBTRACT', z, OZ - .002)), .022, .012))))
    poro = r.no('ShaderNodeTexVoronoi', {'Vector': r.pos, 'Scale': 620}, feature='F1').outputs[0]
    n = r.relevo(tst, .85, .0020)
    n = r.relevo(pg, .75, .0015, n)
    n = r.relevo(r.ruido(130, 4, .65), .30, .0012, n)
    n = r.relevo(poro, .22, .0006, n)
    n = r.relevo(cic, .6, .0009, n)
    ru = r.mat('ADD', r.faixa(r.ruido(70, 4), .35, .65, .50, .62), r.mat('MULTIPLY', r.mat('ADD', sep.outputs[0], sep.outputs[1]), .22))
    return r.fim(c, ru, 0., n)


def metal():
    r = R('Metal')
    g = r.ruido(90, 6, .7)
    fer = r.faixa(g, .48, .64)
    c = r.cor(fer, (.215, .150, .078), (.060, .052, .034))
    n = r.relevo(r.ruido(260, 4, .7), .4, .0008)
    return r.fim(c, r.faixa(g, .4, .7, .42, .88), r.faixa(g, .48, .64, .95, .1), n)


def madeira(nome='Madeira', eixo=2, clara=(.150, .095, .056), escura=(.030, .019, .012), velha=.55):
    r = R(nome)
    e = [1, 1, 1]
    e[eixo] = .07
    v = r.estica(*e)
    f = r.ruido(95, 6, .65, v, .7)
    g = r.ruido(6, 5, .6)
    c = r.cor(r.faixa(f, .32, .68), escura, clara)
    c = r.cor(r.faixa(g, .40, .70, 0, velha), c, (.130, .115, .095))                                    # madeira acinzentada pelo tempo
    racha = r.faixa(r.ruido(38, 4, .6, r.estica(*[1 if i != eixo else .045 for i in range(3)]), .4), .33, .375)
    c = r.cor(r.mat('SUBTRACT', 1, racha), c, (.008, .005, .004))
    c = r.cor(r.mat('MULTIPLY', r.ponta(.53, .62), .5), c, (.25, .18, .12))
    c = r.cor(r.faixa(r.ao(.025), .3, .95, .7, 0), c, (.008, .006, .004))
    n = r.relevo(f, .5, .0022)
    n = r.relevo(racha, .9, .0035, n)
    return r.fim(c, r.faixa(f, .3, .7, .88, .66), 0., n)


def receitas():
    os.makedirs(TEX, exist_ok=True)
    marrom, marrom2 = (.098, .072, .049), (.040, .029, .020)
    return {
        'Pele': pele(),
        'Pano': pano('Pano', (.052, .049, .046), (.021, .020, .020), (.044, .034, .025), 330, (.42, .72), trama=.6, desbota=.6, fundo=.075, dobra=.35),
        'Marrom': pano('Marrom', marrom, marrom2, (.028, .021, .016), 300, (.42, .80), trama=.7, desbota=.65, fundo=.085, dobra=.35),
        'Cachecol': pano('Cachecol', (.138, .098, .064), (.058, .041, .028), (.040, .029, .020), 210, trama=.9, desbota=.6, fundo=.035, dobra=.45),
        'La': pano('La', (.034, .032, .030), (.015, .014, .014), (.030, .023, .017), 300, (.34, .60), trama=.5, dobra=.3),
        'Gola': pano('Gola', (.080, .060, .042), (.034, .026, .019), (.028, .021, .015), 300, trama=.6),
        'Faixa': pano('Faixa', (.118, .086, .058), (.050, .037, .026), (.036, .026, .018), 300, trama=.7, desbota=.7),
        'Erva': pano('Erva', (.085, .100, .042), (.032, .044, .018), (.070, .058, .028), 420, trama=.3),
        'Corda': corda_mat(), 'Papel': papel(),
        'Couro': couro('Couro', (.125, .066, .034), (.050, .027, .016), .85),
        'CouroEscuro': couro('CouroEscuro', (.080, .043, .024), (.030, .017, .011), .8, rug=.55),
        'CouroBota': couro('CouroBota', (.100, .070, .046), (.043, .030, .021), .8, False, (.03, .16), .82),
        'Metal': metal(),
    }


def mascara_pelo(o):
    """Cor por vértice: R = barba por fazer, G = couro cabeludo."""
    kz = H.TOPO - OZ
    at = o.data.color_attributes.new('pelo', 'FLOAT_COLOR', 'POINT')
    for i, v in enumerate(o.data.vertices):
        p = v.co
        fi = H.azimute(p)
        h = (p.z - OZ) / kz - H.altura_cabelo(fi)
        g = L.rampa(h, -.05, .06) if not (fi < 100 and p.z < OZ + .01) and p.z > OZ - .10 else 0
        at.data[i].color = (H.zona_barba(p) if p.z < OZ else 0, g, 0, 1)


def desdobra(objs, camada='Atlas', margem=.004, escala=None):
    """Abre as peças em UV e empacota todas no mesmo atlas."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        nova = o.data.uv_layers.new(name=camada, do_init=False)
        o.data.uv_layers.active = nova
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002, area_weight=.2, scale_to_bounds=False)
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode='OBJECT')
    if escala:
        for o in objs:
            k = escala(o)
            if callable(k):
                for p in o.data.polygons:
                    f = k(p)
                    for li in p.loop_indices:
                        o.data.uv_layers[camada].data[li].uv *= f
            elif k != 1:
                d = o.data.uv_layers[camada].data
                for u in d:
                    u.uv *= k
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=margem)
    bpy.ops.object.mode_set(mode='OBJECT')


def assa(nome, objs, rec, tam, pasta, amostras=3, extras=()):
    """Assa cor, normal e ORM das peças em imagens únicas; devolve o material final."""
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = amostras
    sc.cycles.use_denoising = False
    sc.render.bake.margin = 8
    usados = {m.name for o in objs for m in o.data.materials}
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    os.makedirs(pasta, exist_ok=True)
    arq = {}
    for q in ('cor', 'normal', 'orm') + tuple(extras):
        img = bpy.data.images.new('%s_%s' % (nome, q), tam, tam, float_buffer=False)
        img.colorspace_settings.name = 'sRGB' if q == 'cor' else 'Non-Color'
        for m in usados:
            rec[m].passe(q, img)
        sc.cycles.samples = 1 if q in ('normal', 'alfa') else amostras
        bpy.ops.object.bake(type='NORMAL' if q == 'normal' else 'EMIT', use_clear=True, uv_layer='Atlas')
        arq[q] = os.path.join(pasta, '%s_%s.jpg' % (nome, q))
        img.filepath_raw = arq[q].replace('.jpg', '.png')
        img.file_format = 'PNG'
        img.save()
        Image.open(img.filepath_raw).convert('RGB').save(arq[q], quality=93, subsampling=0)
        os.remove(img.filepath_raw)
    if 'alfa' in arq:
        cor = Image.open(arq['cor'])
        cor.putalpha(Image.open(arq['alfa']).convert('L'))
        os.remove(arq['alfa'])
        os.remove(arq['cor'])
        arq['cor'] = arq['cor'].replace('.jpg', '.png')
        cor.save(arq['cor'])
    return final('Lio' + nome, arq, 'alfa' in arq)


def reusa(nome, pasta):
    """Material final com as imagens já assadas (quando só cabelo, barba ou outro grupo mudou)."""
    alfa = os.path.exists(os.path.join(pasta, nome + '_cor.png'))
    arq = {q: os.path.join(pasta, '%s_%s.%s' % (nome, q, 'png' if alfa and q == 'cor' else 'jpg')) for q in ('cor', 'normal', 'orm')}
    return final('Lio' + nome, arq, alfa)


def final(nome, arq, alfa=False, rug=.6):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    t = m.node_tree
    b = next((n for n in t.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if not b:                                   # o Blender 5 cria o material vazio
        b = t.nodes.new('ShaderNodeBsdfPrincipled')
        t.links.new(b.outputs[0], t.nodes.new('ShaderNodeOutputMaterial').inputs['Surface'])

    def im(q, dados):
        n = t.nodes.new('ShaderNodeTexImage')
        n.image = bpy.data.images.load(arq[q])
        if dados:
            n.image.colorspace_settings.name = 'Non-Color'
        return n
    c = im('cor', False)
    t.links.new(c.outputs[0], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = rug
    if alfa:                                    # recorte nítido (alphaMode MASK no glTF)
        rec = t.nodes.new('ShaderNodeMath')
        rec.operation = 'GREATER_THAN'
        rec.inputs[1].default_value = .5
        t.links.new(c.outputs[1], rec.inputs[0])
        t.links.new(rec.outputs[0], b.inputs['Alpha'])
        m.surface_render_method = 'DITHERED'
        m.use_backface_culling = False
    if 'normal' in arq:
        n = t.nodes.new('ShaderNodeNormalMap')
        t.links.new(im('normal', True).outputs[0], n.inputs['Color'])
        t.links.new(n.outputs[0], b.inputs['Normal'])
    if 'orm' in arq:
        s = t.nodes.new('ShaderNodeSeparateColor')
        t.links.new(im('orm', True).outputs[0], s.inputs[0])
        t.links.new(s.outputs[1], b.inputs['Roughness'])
        t.links.new(s.outputs[2], b.inputs['Metallic'])
        g = bpy.data.node_groups.get('glTF Material Output') or bpy.data.node_groups.new('glTF Material Output', 'ShaderNodeTree')
        if not g.interface.items_tree:
            g.interface.new_socket('Occlusion', in_out='INPUT', socket_type='NodeSocketFloat')
        o = t.nodes.new('ShaderNodeGroup')
        o.node_tree = g
        t.links.new(s.outputs[0], o.inputs[0])
    return m


def textura_fios(caminho):
    """Atlas com 8 colunas de mechas: 0-4 cheias (cabelo), 5-7 ralas (barba e fios soltos)."""
    rnd = np.random.default_rng(3)
    W, H = 2048, 1024
    cor = Image.new('RGB', (W, H), (62, 55, 48))
    alfa = Image.new('L', (W, H), 0)
    dc, da = ImageDraw.Draw(cor), ImageDraw.Draw(alfa)
    lc = W // 8
    for col in range(8):
        cheio = col < 5
        for i in range(150 if cheio else 46):
            g = i / (150 if cheio else 46)
            x0 = col * lc + lc * rnd.uniform(.10, .90)
            fim = rnd.uniform(.70, 1.) if cheio else rnd.uniform(.55, 1.)
            cv, on, fa = rnd.normal(0, .10), rnd.uniform(.0, .03), rnd.uniform(0, 6.3)
            meio = col * lc + lc / 2
            pts = []
            for k in range(26):
                t = k / 25 * fim
                x = x0 + (cv * t * t + on * math.sin(t * 7 + fa)) * lc
                x += (meio - x) * .45 * t ** 3 * (1 if cheio else .3)
                pts.append((min((col + 1) * lc - 6, max(col * lc + 6, x)), t * H))
            tom = rnd.normal(1, .22) * (.55 + .6 * g)
            claro = rnd.random()
            base = np.array((150, 143, 133) if claro < .22 else (92, 84, 75) if claro < .62 else (52, 44, 37)) * tom
            c = tuple(int(min(255, max(8, v))) for v in base)
            la = int(rnd.choice([3, 4, 5])) if cheio else 4
            dc.line(pts, fill=c, width=la + 1)
            da.line(pts[:19], fill=255, width=la)
            da.line(pts[18:], fill=255, width=max(2, la - 2))
    a = np.asarray(alfa.resize((W // 2, H // 2), Image.LANCZOS)).astype(np.float32)
    c = cor.filter(ImageFilter.GaussianBlur(.8)).resize((W // 2, H // 2), Image.LANCZOS)
    y = np.linspace(0, 1, H // 2)[:, None]
    s = np.asarray(c).astype(np.float32) * (.55 + .45 * np.clip(y * 4, 0, 1))[..., None]             # raiz mais escura
    Image.merge('RGBA', [*Image.fromarray(s.clip(0, 255).astype(np.uint8)).split(), Image.fromarray(a.clip(0, 255).astype(np.uint8))]).save(caminho)


def textura_olho(caminho):
    n = 512
    y, x = np.mgrid[0:n, 0:n] / (n - 1) - .5
    r, g = np.hypot(x, y) / .8 * math.pi, np.arctan2(y, x)
    rnd = np.random.default_rng(5)
    fib = sum(np.sin(g * k + rnd.uniform(0, 6.3) + 2 * np.sin(r * 9 + k)) / k ** .5 for k in (9, 17, 29, 43, 61)) * .10
    ir = np.stack([.215 + 0 * r, .235 + 0 * r, .225 + 0 * r], -1) * (1 + fib[..., None] * 1.4) * (1.25 - r[..., None] * .9)
    ir = ir * (1 - .8 * np.clip((r - .42) / .08, 0, 1))[..., None]
    quente = np.exp(-((r - .24) / .07) ** 2)[..., None]
    ir = ir * (1 - quente * .5) + np.array([.26, .18, .09]) * quente * .5
    veia = np.clip(np.sin(g * 23 + np.sin(r * 13) * 2.2) - .93, 0, 1) * 7 * np.clip((r - .7) / .5, 0, 1)
    br = np.stack([.60 + 0 * r, .53 + 0 * r, .47 + 0 * r], -1) * (1.12 - .32 * r[..., None]) - veia[..., None] * np.array([.0, .16, .16])
    k = np.clip((r - .47) / .04, 0, 1)[..., None]
    c = ir * (1 - k) + br * k
    c *= np.clip((r - .17) / .025, .02, 1)[..., None]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(caminho, quality=94)
