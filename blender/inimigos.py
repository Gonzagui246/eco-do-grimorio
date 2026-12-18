# Eco do Grimório — monstros da Fase 1 em peças soltas (o jogo anima cada peça por código, sem esqueleto)
# Uso: blender --background --python inimigos.py [-- previa.png]   (gera godot/assets/models/inimigos.glb)
# Frente = +Y no Blender (-Z no Godot). Braços, pernas e escudo têm a origem na junta.
import os, sys
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'bosque.py'), encoding='utf-8').read()
exec(_src.split('# ---------- gerar ----------')[0])
random.seed(31)
OLHO = M('OlhoBrilho', '#ffc83a', 3.0); BOCA = M('Boca', '#4a1830'); ESPINHO = M('Espinho', '#e9dfc2'); ROCHA = M('PedraPunho', '#6f7583')

# ---- Cascudo: boneco de casca com escudo de tronco ----
lathe([(0, .42), (.3, .44), (.43, .7), (.46, 1.05), (.38, 1.4), (.28, 1.62), (0, 1.7)], CASCA, n=11)
for i in range(7):
    a = i*.9; tube([V((C(a)*.43, S(a)*.43, .6)), V((C(a)*.47, S(a)*.47, 1.0)), V((C(a)*.36, S(a)*.36, 1.45))], [.03, .05, .02], MADEIRA, 5)
for s in (-1, 1): blob((s*.15, .34, 1.3), (.085, .05, .1), OLHO, 1, 0); tube([V((s*.04, .4, 1.4)), V((s*.27, .34, 1.48))], .035, MADEIRA, 5)
box((0, .41, 1.08), (.3, .05, .05), BOCA, (0, 0, 0))
blob((0, 0, 1.72), (.44, .42, .16), MUSGO, 1, .3, 2.4, 2); tube([V((.1, 0, 1.75)), V((.18, -.05, 2.05)), V((.34, -.05, 2.2))], [.05, .035, .015], CASCA, 5); blob((.36, -.05, 2.24), (.12, .04, .08), FOLHA2, 1, .1)
piece('Cascudo_Corpo')
for n in 'ED':
    tube([V((0, 0, 0)), V((0, .05, -.3)), V((0, .16, -.58))], [.12, .1, .09], CASCA, 7); blob((0, .2, -.66), (.14, .14, .14), MADEIRA, 1, .25); piece('Cascudo_Braco'+n)
    tube([V((0, 0, 0)), V((0, 0, -.28)), V((0, .04, -.42))], [.14, .12, .15], CASCA, 7); blob((0, .1, -.42), (.16, .24, .08), MADEIRA, 1, .15); piece('Cascudo_Perna'+n)
R_ = .72
bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=R_, radius2=R_*.96, depth=.14); bmesh.ops.transform(bm, matrix=Matrix.Rotation(PI/2, 4, 'X'), verts=bm.verts); mesh(bm, MADEIRAC, False)
for k in range(3): tube([V((C(i*PI/8)*(.2+.17*k), .08, S(i*PI/8)*(.2+.17*k))) for i in range(17)], .014, MADEIRA, 4)
tube([V((C(i*PI/8)*R_, 0, S(i*PI/8)*R_)) for i in range(17)], .085, CASCA, 6)
box((0, .09, 0), (1.35, .05, .13), FERRO); blob((0, .12, 0), (.15, .1, .15), FERRO, 1, 0); blob((-.4, .06, .5), (.25, .1, .16), MUSGO, 1, .3)
piece('Cascudo_Escudo')

# ---- Cuspidora: flor carnívora enraizada ----
for i in range(6):
    a = i*PI/3; tube([V((0, 0, .1)), V((C(a)*.4, S(a)*.4, .12)), V((C(a)*.75, S(a)*.75, -.06))], [.1, .07, .02], CASCA, 5)
    b = a+.5; blob((C(b)*.5, S(b)*.5, .22), (.34, .17, .05), FOLHA2 if i % 2 else FOLHA, 1, .1)
tube([V((0, 0, 0)), V((.05, -.08, .4)), V((-.04, -.08, .8)), V((0, 0, 1.1))], [.17, .12, .1, .12], FOLHAP, 8)
piece('Cuspidora_Corpo')
blob((0, .04, .18), (.4, .38, .36), FOLHA, 2, .06)
for i in range(8):
    a = i*PI/4; blob((C(a)*.5, .2, .2+S(a)*.5), (.23, .07, .23), FLOR1 if i % 2 else COGV, 1, .08)
blob((0, .36, .2), (.28, .12, .27), BOCA, 1, 0)
for i in range(8):
    a = i*PI/4+.2; tube([V((C(a)*.27, .42, .2+S(a)*.27)), V((C(a)*.13, .52, .2+S(a)*.13))], [.045, .004], ESPINHO, 5)
for s in (-1, 1): blob((s*.17, .22, .58), (.07, .07, .08), OLHO, 1, 0)
piece('Cuspidora_Cabeca')

# ---- Bruto de Raiz: mini-chefe ----
blob((0, 0, 1.75), (.95, .78, .95), CASCA, 2, .22, 1.8, 3); blob((0, -.1, 2.35), (1.1, .75, .62), RAIZ, 2, .25, 1.7, 5)
for i in range(10):
    a = i*PI/5; tube([V((C(a)*.6, S(a)*.5, 1.0)), V((C(a)*.98, S(a)*.82, 1.7)), V((C(a+.3)*.9, S(a+.3)*.65, 2.4))], [.07, .12, .05], RAIZ if i % 2 else CASCA, 6)
for x, z, h in ((-.5, 2.6, .8), (0, 2.75, 1.15), (.5, 2.55, .7), (.2, 2.2, .6)): tube([V((x, -.45, z)), V((x*1.15, -.8, z+h*.55)), V((x*1.25, -1.0, z+h))], [.17, .13, .01], CRIST, 5, smooth=False)
blob((0, .55, 2.2), (.42, .4, .42), CASCA, 2, .15, 2, 7); tube([V((-.36, .86, 2.4)), V((0, .98, 2.32)), V((.36, .86, 2.4))], [.06, .09, .06], CASCA, 6)
for s in (-1, 1): blob((s*.17, .9, 2.24), (.085, .06, .07), OLHO, 1, 0); tube([V((s*.2, .85, 1.98)), V((s*.27, 1.02, 2.12))], [.05, .008], ESPINHO, 5); blob((s*.85, -.05, 2.78), (.5, .45, .2), MUSGO, 1, .3, 2, 3)
box((0, .9, 2.02), (.42, .08, .07), BOCA); tube([V((0, .74, 1.75)), V((.15, .84, 1.5)), V((-.1, .8, 1.3))], .04, VEIA, 5)
piece('Bruto_Corpo')
for n, s in (('E', -1), ('D', 1)):
    tube([V((0, 0, 0)), V((s*.22, .05, -.55)), V((s*.2, .25, -1.15)), V((s*.1, .4, -1.5))], [.32, .25, .3, .34], CASCA, 9, .2, 2); tube([V((s*.2, -.1, -.1)), V((s*.45, .1, -.8)), V((s*.25, .5, -1.4))], [.06, .1, .05], RAIZ, 6)
    blob((s*.1, .48, -1.72), (.46, .46, .42), ROCHA, 1, .3, 1.7, 3, False); piece('Bruto_Braco'+n)
    tube([V((0, 0, 0)), V((0, .05, -.45)), V((0, .05, -.9))], [.34, .28, .36], CASCA, 8, .2, 4); blob((0, .16, -.92), (.42, .5, .16), RAIZ, 1, .2); piece('Bruto_Perna'+n)

# ---- semente que a Cuspidora cospe ----
blob((0, 0, 0), (.2, .2, .2), BAGA, 1, .1)
for i in range(9):
    z = 1-(i+.5)*2/9; a = i*2.4; q = math.sqrt(1-z*z); d = V((q*C(a), q*S(a), z)); tube([d*.17, d*.32], [.05, .004], ESPINHO, 4)
piece('Semente')

objs = [o for o in bpy.data.objects if o.name.startswith('P_')]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'inimigos.glb'), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_apply=True)
print('OK inimigos:', {o.name: len(o.data.polygons) for o in objs})
if '--' in sys.argv:
    J = {'Cascudo': {'Corpo': (0, 0, 0), 'BracoE': (-.5, 0, 1.3), 'BracoD': (.5, 0, 1.3), 'PernaE': (-.2, 0, .5), 'PernaD': (.2, 0, .5), 'Escudo': (-.35, .62, .95)},
         'Cuspidora': {'Corpo': (0, 0, 0), 'Cabeca': (0, 0, 1.05)}, 'Bruto': {'Corpo': (0, 0, 0), 'BracoE': (-1.1, 0, 2.35), 'BracoD': (1.1, 0, 2.35), 'PernaE': (-.45, 0, 1.0), 'PernaD': (.45, 0, 1.0)}}
    X = {'Cascudo': 0, 'Cuspidora': 2.6, 'Bruto': 6}
    for o in objs:
        b = o.name[2:].split('_'); o.location = V((X[b[0]], 0, 0))+V(J[b[0]][b[1]]) if len(b) == 2 else V((9, 0, 1))
    for m in bpy.data.materials:
        if m.use_nodes and m.node_tree.nodes.get('Principled BSDF'):
            t = m.node_tree; b = t.nodes['Principled BSDF']; a = t.nodes.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; k = t.nodes.new('ShaderNodeVectorMath'); k.operation = 'MULTIPLY'
            k.inputs[0].default_value = tuple(b.inputs['Base Color'].default_value)[:3]; t.links.new(a.outputs['Color'], k.inputs[1]); t.links.new(k.outputs[0], b.inputs['Base Color'])
    sc = bpy.context.scene; w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .6, .7, 1)
    s = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); col.objects.link(s); s.data.energy = 3; s.rotation_euler = (-.9, 0, -.5)
    c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); col.objects.link(c); sc.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = 12
    c.location = (4.3, 30, 7); c.rotation_euler = (math.radians(79), 0, PI)
    sc.render.resolution_x = 1400; sc.render.resolution_y = 560; sc.view_settings.view_transform = 'Standard'; sc.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
