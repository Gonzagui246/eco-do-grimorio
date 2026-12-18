# Eco do Grimório — peças do Bosque Murmurante para o jogo Godot
# Uso: blender --background --python bosque.py   (gera godot/assets/models/bosque.glb e blender/bosque.blend)
# Cada peça é um objeto "P_<Nome>" com a base na origem (Z para cima no Blender, Y para cima no Godot).
# Materiais: Folha* balançam ao vento; Grama* é a grama; *Brilho / Runa* / Cristal* emitem luz; o resto é toon normal.
# A cor por vértice ("Col") guarda luz/sombra pintada (oclusão e variação), multiplicada pela cor do material no jogo.
import bpy, bmesh, math, os, random
from mathutils import Vector as V, Matrix, Euler, noise
D = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.join(D, '..', 'godot', 'assets', 'models')
random.seed(11); PI = math.pi; S = math.sin; C = math.cos
bpy.ops.wm.read_factory_settings(use_empty=True)
col = bpy.context.scene.collection
cl = lambda x, a=0, b=1: max(a, min(b, x))
def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c]
MATS = {}
def M(name, h, em=0):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*lin(h), 1); b.inputs['Roughness'].default_value = .9
    if em: b.inputs['Emission Color'].default_value = (*lin(h), 1); b.inputs['Emission Strength'].default_value = em
    MATS[name] = m; return m
FOLHA = M('Folha', '#5fb341'); FOLHA2 = M('FolhaClara', '#8fd14f'); FOLHAP = M('FolhaPinho', '#2f7d5a'); FOLHAO = M('FolhaOuro', '#f0a92e')
FOLHAR = M('FolhaRosa', '#e57bb0'); FETO = M('FolhaFeto', '#4fa83f'); GRAMA = M('Grama', '#79c447')
CASCA = M('Casca', '#6e4a34'); CASCAB = M('CascaClara', '#e8e0cf'); MADEIRA = M('Madeira', '#a8703f'); MADEIRAC = M('MadeiraCorte', '#e2b778')
PEDRA = M('Pedra', '#7d8796'); PEDRA2 = M('PedraQuente', '#a08d7c'); MUSGO = M('Musgo', '#6aaa3a')
FLOR1 = M('FlorRosa', '#ff7fb6'); FLOR2 = M('FlorAmarela', '#ffd23f'); FLOR3 = M('FlorAzul', '#6fb6ff'); MIOLO = M('FlorMiolo', '#ffb830')
COG = M('CogumeloBrilho', '#5fe7ff', 2.2); COGP = M('CogumeloPe', '#f2ead8'); COGV = M('CogumeloVermelho', '#e8463c'); PINTA = M('Pinta', '#fff6e8')
RUNA = M('RunaBrilho', '#7fe9ff', 3.0); CRIST = M('CristalRoxo', '#a84cf5', 0.7); RAIZ = M('RaizRoxa', '#5a2c6e'); VEIA = M('VeiaBrilho', '#e070ff', 2.5)
FERRO = M('Ferro', '#4a4a55'); CORDA = M('Corda', '#c9a66b'); TELHA = M('Telha', '#c4563a'); PAREDE = M('Parede', '#f1e3c4'); BAGA = M('Baga', '#d8326a')

PARTS = []
def mesh(bm, mat, smooth=True):
    me = bpy.data.meshes.new('m'); bm.normal_update(); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new('m', me); col.objects.link(o); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = smooth
    PARTS.append(o); return o
def frames(pts):
    pts = [V(p) for p in pts]; t = [(pts[min(i+1, len(pts)-1)]-pts[max(i-1, 0)]).normalized() for i in range(len(pts))]
    a = t[0].cross(V((0, 1, 0)) if abs(t[0].y) < .9 else V((1, 0, 0))).normalized(); out = []
    for p, k in zip(pts, t):
        a = (a-k*a.dot(k)).normalized(); out.append((p, a, k.cross(a)))
    return out
def tube(pts, rs, mat, n=8, bump=0, seed=0, cap=True, smooth=True):
    if not hasattr(rs, '__len__'): rs = [rs]*len(pts)
    bm = bmesh.new(); R = []
    for k, ((p, a, b), r) in enumerate(zip(frames(pts), rs)):
        ring = []
        for i in range(n):
            th = 2*PI*i/n; d = a*C(th)+b*S(th)
            rr = r*(1+bump*noise.noise(V((C(th)*2, S(th)*2, k*.7+seed))))
            ring.append(bm.verts.new(p+d*rr))
        R.append(ring)
    for A, B in zip(R, R[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i+1) % n], B[(i+1) % n], B[i]))
    if cap: bm.faces.new(list(reversed(R[0]))); bm.faces.new(R[-1])
    return mesh(bm, mat, smooth)
def blob(c, r, mat, sub=2, amp=.18, freq=1.6, seed=0, smooth=True, flat_bottom=None):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub+1, radius=1)
    for v in bm.verts:
        d = v.co.normalized(); k = 1+amp*noise.noise(d*freq+V((seed, seed*.7, seed*1.3)))
        p = V((d.x*r[0], d.y*r[1], d.z*r[2]))*k
        if flat_bottom is not None and p.z < flat_bottom: p.z = flat_bottom+(p.z-flat_bottom)*.25
        v.co = V(c)+p
    return mesh(bm, mat, smooth)
def box(c, s, mat, rot=(0, 0, 0), smooth=False, bevel=0):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(c)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*s, 1)), verts=bm.verts)
    if bevel: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect='EDGES')
    return mesh(bm, mat, smooth)
def lathe(prof, mat, c=(0, 0, 0), n=12, smooth=True):
    bm = bmesh.new(); R = [[bm.verts.new(V(c)+V((r*C(2*PI*i/n), r*S(2*PI*i/n), z))) for i in range(n)] for r, z in prof]
    for A, B in zip(R, R[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i+1) % n], B[(i+1) % n], B[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return mesh(bm, mat, smooth)
def tri_strip(quads, mat):   # lista de (a,b,c[,d]) em coordenadas: folhas e lâminas (dupla face no jogo)
    bm = bmesh.new()
    for q in quads: bm.faces.new([bm.verts.new(V(p)) for p in q])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return mesh(bm, mat, True)

def paint(o, base_z=0, top_z=1, ao=.45):
    """luz pintada: escurece embaixo e no 'miolo', clareia no alto e nas bordas viradas para cima"""
    me = o.data; at = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); me.color_attributes.active_color = at
    mn = [m.name for m in me.materials]
    cen = sum((v.co for v in me.vertices), V())/max(1, len(me.vertices))
    for p in me.polygons:
        m = mn[p.material_index]
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index]; co = v.co; n = v.normal if p.use_smooth else p.normal
            h = cl((co.z-base_z)/max(.01, top_z-base_z))
            if m.startswith('Folha'):
                out = cl(.5+.5*(co-cen).normalized().dot(n)) if (co-cen).length > 1e-4 else .5
                f = (1-ao)+ao*(.35*h+.4*out+.25*cl(n.z*.5+.5))
                f *= 1+.08*noise.noise(co*2.3)
            elif m.startswith('Grama'):
                f = .45+.75*h
            elif m in ('Casca', 'CascaClara', 'Madeira'):
                f = .55+.45*h
                if m == 'CascaClara':
                    s = noise.noise(V((co.x*3, co.y*3, co.z*5)))
                    if s > .35: f *= .35
            elif m in ('Pedra', 'PedraQuente'):
                f = (.62+.38*cl(n.z*.5+.5))*(1+.12*noise.noise(co*3.1))
            else:
                f = .8+.2*cl(n.z*.5+.5)
            f = cl(f, 0, 1.3); at.data[li].color = (f, f, f, 1)

def piece(name, top=None):
    """junta PARTS na peça P_<name> com a base na origem"""
    global PARTS
    bpy.ops.object.select_all(action='DESELECT')
    for o in PARTS: o.select_set(True)
    bpy.context.view_layer.objects.active = PARTS[0]; bpy.ops.object.join(); o = bpy.context.active_object
    o.name = 'P_'+name; o.data.name = 'P_'+name
    zs = [v.co.z for v in o.data.vertices]; paint(o, min(zs), top or max(zs))
    PARTS = []; return o

def canopy(c, R, mat, mat2, n, seed, sub_big=2):
    """copa em cachos: uma bola grande + bolinhas por cima, com folhas claras no topo"""
    for i in range(n):
        a = i*2.39996+seed; h = .5-(i+.5)/n
        d = V((C(a)*math.sqrt(1-h*h*3 if h*h*3 < 1 else 0), S(a)*math.sqrt(1-h*h*3 if h*h*3 < 1 else 0), h))
        p = V(c)+V((d.x*R*.75, d.y*R*.75, d.z*R*.9)); r = R*random.uniform(.42, .58)
        blob(p, (r, r, r*.82), mat if p.z < c[2]+R*.25 else mat2, sub_big if r > .9 else 1, .22, 1.4, seed+i)
    blob(c, (R*.8, R*.8, R*.66), mat, sub_big, .2, 1.2, seed+50)

# ===================== ÁRVORES =====================
def carvalho(name, seed, mat=FOLHA, mat2=FOLHA2, H=3.4, R=2.3):
    random.seed(seed)
    lean = V((random.uniform(-.3, .3), random.uniform(-.3, .3), 0))
    pts = [V((0, 0, -.4)), V((0, 0, .5)), lean*.4+V((0, 0, 1.4)), lean*.8+V((0, 0, 2.4)), lean+V((0, 0, H))]
    tube(pts, [.62, .46, .36, .31, .26], CASCA, 10, .12, seed)
    for k in range(5):   # raízes
        a = k*2*PI/5+seed; d = V((C(a), S(a), 0))
        tube([d*.15+V((0, 0, .7)), d*.55+V((0, 0, .25)), d*1.05+V((0, 0, -.1))], [.2, .15, .05], CASCA, 6, .1, seed+k)
    top = lean+V((0, 0, H))
    for k in range(4):   # galhos
        a = k*PI/2+.6+seed; d = V((C(a), S(a), 0))
        tube([lean*.8+V((0, 0, 2.2+k*.25)), lean*.9+d*.9+V((0, 0, 3.0+k*.2)), lean+d*1.6+V((0, 0, 3.6+k*.15))], [.16, .11, .06], CASCA, 6)
    canopy(top+V((0, 0, R*.62)), R, mat, mat2, 9, seed)
    return piece(name)

def pinheiro(name, seed, H=7.5):
    random.seed(seed)
    tube([V((0, 0, -.3)), V((0, 0, H*.5)), V((0, 0, H))], [.32, .2, .05], CASCA, 8, .08, seed)
    tiers = 5
    for t in range(tiers):
        z0 = 1.3+t*(H-1.6)/tiers; r = 2.1*(1-t/tiers)+.45; h = 2.2-t*.18; n = 14
        bm = bmesh.new(); tip = bm.verts.new(V((0, 0, z0+h)))
        ring = []; inner = []
        for i in range(n):
            a = 2*PI*i/n+t*.4; rr = r*(1 if i % 2 == 0 else .74)*(1+random.uniform(-.08, .08))
            ring.append(bm.verts.new(V((C(a)*rr, S(a)*rr, z0-.25*(1 if i % 2 == 0 else 0)))))
            inner.append(bm.verts.new(V((C(a)*rr*.45, S(a)*rr*.45, z0+.25))))
        for i in range(n):
            j = (i+1) % n
            bm.faces.new((ring[i], ring[j], tip)); bm.faces.new((ring[j], ring[i], inner[i], inner[j]))
        mesh(bm, FOLHAP, False)
    return piece(name)

def betula(name, seed, mat=FOLHAO, mat2=FOLHA2):
    random.seed(seed)
    tube([V((0, 0, -.3)), V((.1, 0, 2)), V((-.05, .1, 4)), V((.05, 0, 5.4))], [.24, .2, .16, .1], CASCAB, 8, .05, seed)
    for k in range(3):
        a = k*2.1+seed; d = V((C(a), S(a), 0))
        tube([V((0, 0, 3+k*.5)), d*.8+V((0, 0, 3.8+k*.5))], [.08, .03], CASCAB, 5)
    canopy(V((0, 0, 5.2)), 1.55, mat, mat2, 6, seed)
    blob(V((0, 0, 6.5)), (.9, .9, .8), mat2, 2, .2, 1.4, seed+9)
    return piece(name)

def salgueiro(name, seed):   # árvore-anciã com copa larga e cipós (marco da trilha)
    random.seed(seed)
    tube([V((0, 0, -.5)), V((.2, 0, 1.2)), V((-.1, .2, 2.6)), V((.2, .1, 4.2))], [1.0, .8, .65, .5], CASCA, 12, .18, seed)
    for k in range(7):
        a = k*2*PI/7; d = V((C(a), S(a), 0))
        tube([d*.3+V((0, 0, 1.2)), d*1.1+V((0, 0, .4)), d*2.0+V((0, 0, -.15))], [.35, .22, .07], CASCA, 7, .12, seed+k)
    for k in range(5):
        a = k*2*PI/5+.4; d = V((C(a), S(a), 0))
        tube([V((.1, .1, 3.6)), d*1.8+V((0, 0, 5)), d*3.2+V((0, 0, 5.6))], [.3, .2, .1], CASCA, 7)
    canopy(V((0, 0, 6.6)), 3.6, FOLHA, FOLHA2, 12, seed)
    for k in range(16):   # cipós pendurados
        a = k*2.39996; r = random.uniform(2.2, 3.6); p = V((C(a)*r, S(a)*r, 5.6))
        L = random.uniform(1.5, 3.2)
        tube([p, p+V((.05, 0, -L*.5)), p+V((0, .05, -L))], [.05, .04, .02], FOLHA2, 4, cap=False)
    return piece(name)

# ===================== ARBUSTOS, PLANTAS =====================
def arbusto(name, seed, mat=FOLHA, mat2=FOLHA2, flores=None, s=1.0):
    random.seed(seed)
    for i in range(6):
        a = i*2.1+seed; r = random.uniform(.35, .6)*s; p = V((C(a)*.45*s, S(a)*.45*s, r*.6))
        blob(p, (r, r, r*.85), mat if i % 2 else mat2, 2, .25, 1.8, seed+i, flat_bottom=0)
    blob(V((0, 0, .55*s)), (.6*s, .6*s, .55*s), mat2, 2, .22, 1.6, seed+20, flat_bottom=0)
    if flores:
        for i in range(10):
            a = i*2.39996; h = random.uniform(.3, .9); d = V((C(a)*math.sqrt(1-h*h), S(a)*math.sqrt(1-h*h), h))
            p = V((0, 0, .45*s))+V((d.x*.95*s, d.y*.95*s, d.z*.8*s))
            blob(p, (.07, .07, .06), flores, 1, .1, 2, i, smooth=True)
    return piece(name)

def samambaia(name, seed):
    random.seed(seed); q = []
    for f in range(8):
        a = f*2*PI/8+random.uniform(-.2, .2); d = V((C(a), S(a), 0)); side = V((-d.y, d.x, 0)); L = random.uniform(.8, 1.2)
        pts = [d*(L*t)+V((0, 0, .9*S(t*PI*.8)*L*.7)) for t in [i/8 for i in range(9)]]
        for i in range(8):
            p, pn = pts[i], pts[i+1]; w = .18*S((i+.5)/8*PI)*L
            q.append((p, pn, pn+side*w*.6+V((0, 0, -.03)), p+side*w))
            q.append((p, p-side*w, pn-side*w*.6+V((0, 0, -.03)), pn))
    tri_strip(q, FETO); return piece(name)

def flores(name, seed, mat):
    random.seed(seed); q = []
    for k in range(7):
        a = k*2.39996; r = random.uniform(0, .35); b = V((C(a)*r, S(a)*r, 0)); h = random.uniform(.3, .55)
        tube([b, b+V((0, .02, h))], .012, GRAMA, 4, cap=False)
        c = b+V((0, .02, h))
        for p in range(5):
            t = 2*PI*p/5+k; e = V((C(t), S(t), .35)).normalized(); s = V((-e.y, e.x, 0))
            q.append((c, c+e*.09+s*.04, c+e*.13, c+e*.09-s*.04))
        blob(c+V((0, 0, .01)), (.03, .03, .025), MIOLO, 1, 0, 1, k)
    tri_strip(q, mat); return piece(name)

def grama(name, seed, n=9, H=.5):
    random.seed(seed); q = []
    for k in range(n):
        a = random.uniform(0, 2*PI); r = random.uniform(0, .22); b = V((C(a)*r, S(a)*r, 0)); h = random.uniform(.6, 1)*H
        t = random.uniform(0, 2*PI); s = V((C(t), S(t), 0))*.035; lean = V((C(a), S(a), 0))*h*.35
        m = b+lean*.35+V((0, 0, h*.55))
        q.append((b-s, b+s, m+s*.6, m-s*.6)); q.append((m-s*.6, m+s*.6, b+lean+V((0, 0, h))))
    tri_strip(q, GRAMA); return piece(name, H)

def cogumelos(name, seed, cap=COG, big=1.0):
    random.seed(seed)
    for k in range(5):
        a = k*2.39996; r = random.uniform(0, .3)*big; b = V((C(a)*r, S(a)*r, 0)); h = random.uniform(.15, .38)*big; R = h*random.uniform(.55, .8)
        tube([b, b+V((0, 0, h*.5)), b+V((.02, 0, h))], [R*.3, R*.24, R*.22], COGP, 7)
        lathe([(R*.25, h-.01), (R, h+R*.05), (R*.92, h+R*.35), (R*.6, h+R*.6), (0.001, h+R*.68)], cap, b, 12)
        for i in range(4 if cap is COGV else 0):
            t = i*1.7; blob(b+V((C(t)*R*.55, S(t)*R*.55, h+R*.45)), (R*.13, R*.13, R*.06), PINTA, 1, 0, 1, i)
    return piece(name)

# ===================== PEDRAS =====================
def pedra(name, seed, s=(1.2, .9, .7), mat=PEDRA, musgo=True):
    random.seed(seed)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
    for v in bm.verts:
        d = v.co.normalized(); k = 1+.22*noise.noise(d*1.3+V((seed, 0, 0)))+.06*noise.noise(d*4+V((0, seed, 0)))
        p = V((d.x*s[0], d.y*s[1], d.z*s[2]))*k
        if p.z < -.1*s[2]: p.z = -.1*s[2]+(p.z+.1*s[2])*.3
        v.co = p+V((0, 0, s[2]*.35))
    bm.normal_update()
    me = bpy.data.meshes.new('m'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('m', me); col.objects.link(o)
    me.materials.append(mat); me.materials.append(MUSGO)
    for p in me.polygons:
        p.use_smooth = True
        if musgo and p.normal.z > .55 and noise.noise(p.center*1.2) > -.35: p.material_index = 1
    PARTS.append(o); return piece(name)

def estela(name, seed):   # pedra rúnica do enigma
    random.seed(seed)
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((.75, .4, 2.4, 1)), verts=bm.verts)
    for v in bm.verts:
        if v.co.z > 0: v.co.x *= .8; v.co.y *= .85
        v.co.z += 1.1
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.08, segments=2, affect='EDGES')
    for v in bm.verts: v.co += V((noise.noise(v.co*2)*.04, noise.noise(v.co*2+V((5, 0, 0)))*.04, 0))
    mesh(bm, PEDRA, False)
    f = -.205; segs = [[(0, 1.9), (.2, 1.6), (0, 1.3), (-.2, 1.6), (0, 1.9)], [(0, 1.15), (0, .55)], [(-.18, .9), (.18, .75)], [(-.15, .45), (.15, .45)]]
    for sg in segs: tube([V((x, f, z)) for x, z in sg], .022, RUNA, 4)
    blob(V((0, 0, 2.3)), (.3, .25, .12), MUSGO, 1, .2, 2, seed)
    return piece(name)

# ===================== MADEIRA, PONTE, CERCA, VILA =====================
def tronco(name, seed):
    random.seed(seed)
    tube([V((-2, 0, .38)), V((0, .1, .42)), V((2, 0, .36))], [.4, .42, .38], CASCA, 10, .1, seed)
    for x in (-2.02, 2.02): lathe([(.0, 0), (.34, 0)], MADEIRAC, (0, 0, 0), 10)   # cortes (ajustados abaixo)
    o1, o2 = PARTS[-2], PARTS[-1]
    for o, x in ((o1, -2.03), (o2, 2.03)):
        for v in o.data.vertices: v.co = V((x, v.co.y, v.co.x+.38))
    for k in range(4): blob(V((-1.4+k*.9, .05, .78)), (.35, .3, .12), MUSGO, 1, .25, 2, k)
    for k in range(3):
        b = V((-.8+k*.7, -.36, .45)); lathe([(.02, 0), (.14, .02), (.12, .08), (0.001, .1)], COGV if k == 1 else COG, b, 8)
    tube([V((.6, 0, .7)), V((1, .3, 1.3)), V((1.2, .35, 1.6))], [.1, .06, .02], CASCA, 6)
    return piece(name)

def ponte(name):
    L = 11; n = 18; W = 2.6
    arc = lambda t: V((0, (t-.5)*L, .9*S(t*PI)))
    for i in range(n):
        t = (i+.5)/n; p = arc(t); a = math.atan2(.9*PI*C(t*PI), L)
        box(p+V((random.uniform(-.05, .05), 0, 0)), (W+random.uniform(-.1, .1), L/n*.88, .14), MADEIRA, (a, 0, random.uniform(-.03, .03)), bevel=.02)
    for s in (-1, 1):
        for i in range(5):
            t = i/4; p = arc(t)+V((s*W*.5, 0, 0)); tube([p+V((0, 0, -1.2)), p+V((0, 0, 1.0))], .13, CASCA, 6)
        tube([arc(i/12)+V((s*W*.5, 0, .95)) for i in range(13)], .07, MADEIRA, 6)
        tube([arc(i/12)+V((s*W*.5, 0, .45)) for i in range(13)], .05, CORDA, 5)
    for s in (-1, 1): box(V((0, s*L*.52, -.1)), (W+.6, 1.2, .3), PEDRA2, bevel=.08)
    return piece(name)

def cerca(name, seed):
    random.seed(seed)
    for x in (-1.5, 0, 1.5): tube([V((x, 0, -.2)), V((x+random.uniform(-.05, .05), 0, 1.1))], .08, MADEIRA, 6)
    for z in (.45, .85): box(V((0, 0, z+random.uniform(-.04, .04))), (3.2, .08, .14), MADEIRA, (0, random.uniform(-.04, .04), 0), bevel=.02)
    return piece(name)

def casa(name, seed, cor=PAREDE):
    random.seed(seed)
    box(V((0, 0, .3)), (6.2, 5.2, .6), PEDRA2, bevel=.1)
    box(V((0, 0, 2.1)), (5.6, 4.6, 3.0), cor, bevel=.05)
    for x in (-2.75, 2.75):
        for y in (-2.25, 2.25): box(V((x, y, 2.1)), (.3, .3, 3.1), MADEIRA)
    for z in (.7, 3.55): box(V((0, -2.33, z)), (5.8, .18, .22), MADEIRA)
    bm = bmesh.new()   # telhado em duas águas, com beiral
    a = [bm.verts.new(V(p)) for p in ((-3.4, -3.0, 3.4), (3.4, -3.0, 3.4), (3.4, 0, 6.0), (-3.4, 0, 6.0), (-3.4, 3.0, 3.4), (3.4, 3.0, 3.4))]
    for f in ((0, 1, 2, 3), (3, 2, 5, 4)): bm.faces.new([a[i] for i in f])
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.25); mesh(bm, TELHA, False)
    bm = bmesh.new(); t = [bm.verts.new(V(p)) for p in ((-2.8, -2.3, 3.6), (-2.8, 2.3, 3.6), (-2.8, 0, 5.7))]; bm.faces.new(t)
    t2 = [bm.verts.new(V(p)) for p in ((2.8, 2.3, 3.6), (2.8, -2.3, 3.6), (2.8, 0, 5.7))]; bm.faces.new(t2); mesh(bm, cor, False)
    box(V((.8, -2.36, 1.6)), (1.1, .12, 2.0), MADEIRA, bevel=.03)
    for x in (-1.6,): box(V((x, -2.36, 2.3)), (1.0, .1, .9), RUNA if seed % 2 else MADEIRAC)
    tube([V((2, 1.2, 4.5)), V((2, 1.2, 6.6))], .32, PEDRA, 6);
    return piece(name)

# ===================== CRATERA, CORRUPÇÃO, FRAGMENTOS =====================
def cristais(name, seed, mat=CRIST, s=1.0):
    random.seed(seed)
    for k in range(6):
        a = k*2.39996; r = random.uniform(0, .5)*s; b = V((C(a)*r, S(a)*r, -.1)); h = random.uniform(.6, 1.6)*s; w = h*.18
        d = (V((C(a)*.5, S(a)*.5, 1))).normalized()
        bm = bmesh.new(); base = []; top = []
        for i in range(6):
            t = 2*PI*i/6; e = V((C(t), S(t), 0))*w; base.append(bm.verts.new(b+e)); top.append(bm.verts.new(b+e*.85+d*h))
        tip = bm.verts.new(b+d*(h+w*1.6))
        for i in range(6):
            j = (i+1) % 6; bm.faces.new((base[i], base[j], top[j], top[i])); bm.faces.new((top[i], top[j], tip))
        mesh(bm, mat, False)
    return piece(name)

def raiz_roxa(name, seed):
    random.seed(seed)
    for k in range(4):
        a = k*1.6+seed; d = V((C(a), S(a), 0)); L = random.uniform(2, 3.5)
        pts = [d*(-L*.5)+V((0, 0, -.3)), d*(-L*.2)+V((0, 0, .9)), d*(L*.15)+V((0, 0, 1.3)), d*(L*.5)+V((0, 0, -.3))]
        tube(pts, [.35, .25, .2, .3], RAIZ, 8, .15, k)
        tube([p+V((0, 0, .18)) for p in pts[1:3]], .05, VEIA, 4)
    return piece(name)

def fragmento(name):   # pedaço do Núcleo do Cajado
    tube([V((0, 0, 0)), V((.05, 0, .45)), V((0, .03, .9))], [.06, .055, .05], MADEIRA, 6)
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, .03, 1.05))@Matrix.Diagonal((.16, .16, .24, 1)), verts=bm.verts); mesh(bm, RUNA, False)
    for k in range(3):
        a = k*2.1; d = V((C(a), S(a), 0)); tube([V((0, .03, .85))+d*.05, V((0, .03, 1.05))+d*.2, V((0, .03, 1.3))+d*.08], [.035, .025, .005], MADEIRA, 5)
    return piece(name)

def fogueira(name):
    for k in range(9):
        a = k*2*PI/9; blob(V((C(a)*.75, S(a)*.75, .1)), (.22, .2, .16), PEDRA, 1, .2, 2, k, False)
    for k in range(4):
        a = k*PI/4+.3; d = V((C(a), S(a), 0)); tube([d*-.55+V((0, 0, .12)), d*.55+V((0, 0, .3))], .08, CASCA, 6)
    return piece(name)

def lampiao(name):   # poste com lanterna (vila / trilha)
    tube([V((0, 0, -.2)), V((0, 0, 2.6)), V((.15, 0, 2.9)), V((.6, 0, 2.9))], [.1, .08, .07, .06], MADEIRA, 6)
    box(V((.6, 0, 2.55)), (.3, .3, .4), RUNA if False else M('LuzQuente', '#ffcf6a', 3.0), bevel=.03)
    box(V((.6, 0, 2.8)), (.4, .4, .08), FERRO); box(V((.6, 0, 2.3)), (.36, .36, .06), FERRO)
    return piece(name)

# ---------- gerar ----------
carvalho('Carvalho', 1); carvalho('Carvalho2', 5, H=3.0, R=2.0); carvalho('CarvalhoRosa', 9, FOLHAR, FOLHA2, 3.2, 2.1)
pinheiro('Pinheiro', 3); pinheiro('Pinheiro2', 8, 9.5)
betula('Betula', 4); betula('Betula2', 12, FOLHA2, FOLHAO)
salgueiro('Anciao', 21)
arbusto('Arbusto', 2); arbusto('ArbustoFlor', 6, FOLHA, FOLHA2, FLOR1); arbusto('ArbustoBaga', 7, FOLHAP, FOLHA, BAGA, .8)
samambaia('Samambaia', 3); flores('FlorRosa', 1, FLOR1); flores('FlorAmarela', 2, FLOR2); flores('FlorAzul', 3, FLOR3)
grama('Grama', 1); grama('GramaAlta', 2, 12, .85)
cogumelos('CogumelosLuz', 4); cogumelos('CogumelosVermelhos', 5, COGV, .8)
pedra('Pedra', 1); pedra('Pedra2', 2, (2.2, 1.6, 1.4)); pedra('PedraAlta', 3, (.9, .8, 2.0), PEDRA2); pedra('Seixo', 4, (.45, .35, .25), PEDRA, False)
estela('Estela', 1); tronco('Tronco', 1); ponte('Ponte'); cerca('Cerca', 1); casa('Casa', 1); casa('Casa2', 2, M('ParedeAzul', '#cfe3f2'))
cristais('CristaisRoxos', 1); raiz_roxa('RaizRoxa', 1); fragmento('Fragmento'); fogueira('Fogueira'); lampiao('Lampiao')

# espalha as peças numa grade só para o .blend ficar legível (o jogo usa cada peça na origem)
objs = [o for o in bpy.data.objects if o.name.startswith('P_')]
os.makedirs(OUT, exist_ok=True); bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, 'bosque.glb'), export_format='GLB', export_yup=True, export_vertex_color='ACTIVE', export_apply=True)
for i, o in enumerate(objs): o.location = ((i % 8)*9, (i//8)*9, 0)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(D, 'bosque.blend'))
print('OK bosque:', len(objs), 'pecas', sum(len(o.data.polygons) for o in objs), 'faces', round(os.path.getsize(os.path.join(OUT, 'bosque.glb'))/1024), 'KB')
for o in objs: print('  ', o.name, len(o.data.polygons))
