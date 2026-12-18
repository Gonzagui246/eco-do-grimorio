# Prévia aproximada do mago v4 (o original ficou no PC da empresa).
# Parte do mago v3 (mago.py), arredonda as formas, põe o grimório no cinto e renderiza poses.
# Uso: blender --background --python mago_v4_previa.py -- <pasta_saida>   (não mexe em models/ nem em mago.blend)
import bpy, os, sys, math
AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else os.path.join(AQUI, 'previa_v4')
os.makedirs(SAIDA, exist_ok=True)
src = open(os.path.join(AQUI, 'mago.py'), encoding='utf-8').read()
src = src.replace("D=os.path.dirname(os.path.abspath(__file__));OUT=os.path.join(D,'..','models')", "D=SAIDA;OUT=SAIDA")
GRIMORIO = r'''
# ---------- v4: grimório no cinto (quadril esquerdo) ----------
BOOKC=M('BookCover','#7a2a3a',.7);BOOKG=M('BookGlow','#9fe3ff',.3,1.2)
gc=CS.pt(CS.fx(-.38,.98),.98,.09);nx=V((-.75,-.66,0)).normalized();tx=V((0,0,1)).cross(nx).normalized()
rot=(0,0,math.atan2(nx.y,nx.x)+PI/2)
box(gc,(.2,.06,.26),BOOKC,'hips',rot);box(gc+nx*.004,(.185,.064,.235),PAPER,'hips',rot)
box(gc+nx*.032,(.12,.006,.15),GOLD,'hips',rot);ell(gc+nx*.037,(.03,.012,.03),BOOKG,'hips',8,6)
for sx_ in(-1,1):
    for sz in(-1,1):box(gc+tx*sx_*.09+V((0,0,sz*.115))+nx*.03,(.035,.012,.035),GOLD,'hips',rot)
tube([gc+V((0,0,.16))-nx*.02,gc+V((0,0,.09))+nx*.04],.012,LEATH,'hips',5)
'''
src = src.replace("# ---------- juntar e pesar ----------", GRIMORIO + "# ---------- juntar e pesar ----------")
src = src.replace("pintar(BODY)", "pintar(BODY)\nfor p in BODY.data.polygons:p.use_smooth=True\nsd=BODY.modifiers.new('suave','SUBSURF');sd.levels=1;sd.render_levels=2")
exec(compile(src, 'mago.py', 'exec'), {'__file__': os.path.join(AQUI, 'mago.py'), 'SAIDA': SAIDA, '__name__': '__main__'})

# ---------- cena de render ----------
sc = bpy.context.scene
RIG = bpy.data.objects['Wizard']
try: sc.render.engine = 'BLENDER_EEVEE'
except Exception: sc.render.engine = 'CYCLES'
if sc.render.engine == 'CYCLES': sc.cycles.samples = 24
sc.render.resolution_x, sc.render.resolution_y = 900, 1100
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (.55, .68, .8, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .9
bpy.ops.mesh.primitive_circle_add(vertices=48, radius=1.6, fill_type='NGON')
chao = bpy.context.active_object; m = bpy.data.materials.new('chao'); m.use_nodes = True
m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.18, .32, .12, 1); chao.data.materials.append(m)
def luz(nome, tipo, e, loc, rot):
    d = bpy.data.lights.new(nome, tipo); d.energy = e; o = bpy.data.objects.new(nome, d); sc.collection.objects.link(o); o.location = loc; o.rotation_euler = rot
luz('sol', 'SUN', 3.2, (2, -3, 5), (math.radians(50), 0, math.radians(30)))
luz('contra', 'SUN', 1.5, (-2, 3, 4), (math.radians(-55), 0, math.radians(200)))
cd = bpy.data.cameras.new('cam'); cd.lens = 55; cam = bpy.data.objects.new('cam', cd); sc.collection.objects.link(cam); sc.camera = cam
def mirar(ang, alt=1.55, dist=5.6, alvo=(0, 0, 1.3)):
    a = math.radians(ang); cam.location = (dist * math.sin(a), -dist * math.cos(a), alt)
    d = (V(alvo) - cam.location); cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
from mathutils import Vector as V
POSES = [('1_frente', 'idle', 0, -30), ('2_costas', 'idle', 0, 160), ('3_correndo', 'walk', 6, -75), ('4_ataque', 'cast', 9, 20)]
for nome, acao, quadro, ang in POSES:
    RIG.animation_data.action = bpy.data.actions[acao]
    sc.frame_set(quadro); mirar(ang)
    sc.render.filepath = os.path.join(SAIDA, nome + '.png'); bpy.ops.render.render(write_still=True)
print('OK previa v4 em', SAIDA)
