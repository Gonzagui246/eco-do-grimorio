# Eco do Grimório — peças das Ruínas do Vigia (Missão 01)
# Uso: blender --background --python ruinas.py   (gera godot/assets/models/ruinas.glb)
# Reaproveita os moldes, materiais e a pintura de bosque.py (tudo que vem antes de "# ---------- gerar").
import os
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bosque.py'), encoding='utf-8').read()
exec(_src.split('# ---------- gerar ----------')[0])
random.seed(23)
LAJE = M('PedraLaje', '#9aa0a8'); ANTIGA = M('PedraAntiga', '#8c8f9c')

def bloco(c, s, mat=None, giro=.04):   # bloco de pedra com quina gasta e leve desalinhamento
    r = lambda: random.uniform(-giro, giro)
    return box(V(c), s, mat or (ANTIGA if random.random() < .7 else PEDRA2), (r(), r(), r()), bevel=min(s)*.14)
def musgo(c, r): blob(V(c), r, MUSGO, 1, .3, 2.2, random.random()*9)
def hera(x, y, z0, z1, n=7):           # fio de hera descendo a pedra
    pts = [V((x+.06*S(i*1.9), y-.02, z0+(z1-z0)*i/(n-1))) for i in range(n)]
    tube(pts, .018, CASCA, 4)
    for p in pts: blob(p+V((random.uniform(-.1, .1), -.05, 0)), (.13, .05, .11), FOLHA, 0, .25, 3, random.random()*9)

def coluna(name, h, quebrada):
    bloco((0, 0, .15), (1.3, 1.3, .4), giro=0); bloco((0, 0, .42), (1.05, 1.05, .2), giro=0)
    z = .52; k = 0
    while z < h:
        d = min(.8, h-z); prof = [(0, z), (.43, z), (.45, z+.04), (.43, z+d-.04), (.41, z+d), (0, z+d)]
        lathe(prof, ANTIGA if k % 2 else PEDRA2, (random.uniform(-.03, .03), random.uniform(-.03, .03), 0), 12); z += d; k += 1
    if quebrada:
        blob((0.05, 0, h), (.4, .4, .22), ANTIGA, 1, .5, 2.4, 3, False); musgo((-.1, .05, h+.12), (.3, .28, .1))
    else:
        bloco((0, 0, h+.1), (1.1, 1.1, .22), giro=0); bloco((0, 0, h+.32), (1.35, 1.35, .24), giro=.02); musgo((.2, .1, h+.45), (.45, .4, .1))
    hera(.2, -.47, h*.95, .5); musgo((.5, -.4, .32), (.35, .3, .14))
    return piece(name)

def arco(name, vao=3.0, h=3.0):
    for s in (-1, 1):
        for k in range(4): bloco((s*(vao/2+.45), 0, .38+k*.75), (.9+.06*(k % 2), .95, .73))
        bloco((s*(vao/2+.45), 0, h+.12), (1.1, 1.12, .2), giro=0)
    n = 11
    for i in range(n):
        a = PI*(i+.5)/n; R = vao/2+.42; p = V((C(a)*R, 0, h+.2+S(a)*R))
        box(p, (.82, .9, .52), ANTIGA if i % 2 else PEDRA2, (0, -(a), 0), bevel=.06)
    R = vao/2+.42; box(V((0, -.47, h+.2+R)), (.4, .1, .5), ANTIGA, bevel=.04)
    tube([V((0, -.54, h+.4+R)), V((.12, -.54, h+.2+R)), V((0, -.54, h+R)), V((-.12, -.54, h+.2+R)), V((0, -.54, h+.4+R))], .025, RUNA, 4)
    hera(-vao/2-.3, -.5, h+.1, .4, 9); hera(vao/2+.6, -.5, h-.4, 1.2, 6); musgo((-.9, 0, h+R+.28), (.7, .4, .14)); musgo((vao/2+.5, .1, h+.3), (.5, .45, .12))
    return piece(name)

def parede(name, w=5, seed=1):         # trecho de muralha com topo caído em degraus
    random.seed(seed); hs = [4, 4, 3, 2, 3][:w]; hs = hs if seed % 2 else hs[::-1]
    for r in range(4):
        for i in range(w):
            if r < hs[i]:
                off = .22 if r % 2 else 0
                bloco((-w/2+.5+i*1.0+off-.1, 0, .36+r*.7), (.98, .8+random.uniform(-.06, .06), .68))
    for i in range(w):
        if random.random() < .7: musgo((-w/2+.5+i, 0, .7*hs[i]+.06), (.45, .36, .1))
    hera(-w/2+.8, -.44, 2.4, .5, 8); hera(.4, -.44, 1.8, .2, 6)
    return piece(name)

def entulho(name):
    for i in range(8):
        a = i*2.4; d = .25+i*.17; s = random.uniform(.35, .75)
        box(V((C(a)*d, S(a)*d, s*.3)), (s, s*.75, s*.65), ANTIGA if i % 2 else PEDRA2, (random.uniform(-.5, .5), random.uniform(-.5, .5), a), bevel=.06)
    musgo((.2, .2, .42), (.4, .35, .12)); musgo((-.6, -.3, .25), (.35, .3, .12))
    return piece(name)

def piso(name):                        # lajes gastas em círculo, com runa no meio
    for r, n in ((1.1, 6), (2.35, 11), (3.6, 17)):
        for i in range(n):
            if random.random() < .86:
                a = 2*PI*i/n+r; box(V((C(a)*r, S(a)*r, .02+random.uniform(-.03, .03))), (1.12, 2*PI*r/n*.9, .16), LAJE if random.random() < .6 else PEDRA2, (random.uniform(-.03, .03), random.uniform(-.03, .03), a), bevel=.04)
    lathe([(0, .12), (.5, .12), (.55, .05), (.55, -.05)], LAJE, n=12)
    return piece(name)

def altar(name):                       # altar do Vigia: guarda a Explosão Arcana
    bloco((0, 0, .15), (2.0, 1.5, .34), giro=0); bloco((0, 0, .72), (1.3, .95, .85), giro=0); bloco((0, 0, 1.24), (1.7, 1.25, .24), giro=0)
    for s in (-1, 1): tube([V((s*.35, -.5, .95)), V((s*.2, -.5, .72)), V((s*.35, -.5, .5))], .022, RUNA, 4)
    tube([V((0, -.5, .98)), V((.1, -.5, .72)), V((0, -.5, .46)), V((-.1, -.5, .72)), V((0, -.5, .98))], .022, RUNA, 4)
    box(V((0, 0, 1.4)), (.62, .46, .1), M('CapaLivro', '#5a2f6e'), bevel=.02)   # livro de pedra aberto
    for s in (-1, 1): box(V((s*.15, 0, 1.47)), (.29, .42, .06), PINTA, (0, s*.12, 0), bevel=.01)
    musgo((.7, .3, 1.35), (.35, .3, .09)); musgo((-.8, -.5, .32), (.35, .3, .1))
    for s in (-1, 1): blob((s*.65, -.3, 1.42), (.07, .07, .13), PINTA, 0, .1)
    return piece(name)

def estatua(name):                     # o Vigia: figura encapuzada, sem um braço
    bloco((0, 0, .25), (1.5, 1.5, .55), giro=0); bloco((0, 0, .62), (1.2, 1.2, .25), giro=0)
    lathe([(0, .7), (.56, .7), (.5, 1.2), (.4, 1.9), (.46, 2.4), (.42, 2.7), (.18, 2.9), (0, 2.92)], ANTIGA, n=14)
    blob((0, .02, 3.12), (.3, .32, .38), ANTIGA, 1, .1, 1.5, 2); blob((0, -.2, 3.08), (.17, .12, .22), FERRO, 1, .05)
    for s in (-1, 1): blob((s*.07, -.31, 3.12), (.03, .02, .035), RUNA, 0, 0)
    tube([V((.4, 0, 2.5)), V((.62, -.15, 2.1)), V((.45, -.5, 1.95))], [.17, .15, .12], ANTIGA, 8)
    tube([V((.45, -.55, .72)), V((.45, -.55, 3.3))], .06, PEDRA2, 6); blob((.45, -.55, 3.4), (.14, .14, .18), PEDRA2, 1, .2)
    blob((-.42, 0, 2.45), (.17, .16, .15), PEDRA2, 1, .5, 2, 5, False)
    musgo((.1, .15, 2.85), (.4, .3, .12)); musgo((-.3, .3, 3.3), (.2, .2, .1)); hera(-.2, -.48, 2.2, .8, 7)
    return piece(name)

coluna('Coluna', 4.2, False); coluna('ColunaQuebrada', 2.1, True); arco('ArcoRuina'); parede('ParedeRuina', 5, 1); parede('ParedeRuina2', 4, 2)
entulho('Entulho'); piso('PisoRuina'); altar('Altar'); estatua('EstatuaVigia')
objs = [o for o in bpy.data.objects if o.name.startswith('P_')]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'ruinas.glb'), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_apply=True)
print('OK ruinas:', len(objs), 'pecas', {o.name: len(o.data.polygons) for o in objs})
# prévia: peças lado a lado
import sys
if '--' in sys.argv:
    sc = bpy.context.scene; x = 0
    for o in objs: o.location = (x+o.dimensions.x/2, 0, 0); x += o.dimensions.x+.6
    for m in bpy.data.materials:
        if m.use_nodes and m.node_tree.nodes.get('Principled BSDF'):
            t = m.node_tree; b = t.nodes['Principled BSDF']; a = t.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; k = t.nodes.new('ShaderNodeVectorMath'); k.operation = 'MULTIPLY'
            k.inputs[0].default_value = tuple(b.inputs['Base Color'].default_value)[:3]; t.links.new(a.outputs['Color'], k.inputs[1]); t.links.new(k.outputs[0], b.inputs['Base Color'])
    w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .6, .7, 1)
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); col.objects.link(s); s.data.energy = 3; s.rotation_euler = (.9, 0, -.6)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); col.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = x+1
    c.location = (x/2, -30, 9); c.rotation_euler = (math.radians(77), 0, 0)
    sc.render.resolution_x = 1800; sc.render.resolution_y = 420; sc.view_settings.view_transform = 'Standard'; sc.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
