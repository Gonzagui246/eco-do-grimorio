# Eco do Grimório — gera o mago (Lio) no Blender e exporta models/mago.glb
# Uso: blender --background --python mago.py   (ou rode no Text Editor do Blender)
# Frente do personagem = -Y no Blender (vira +Z no jogo). Nós nomeados são animados pelo jogo:
# Wizard > Body > (Cape, ArmL, ArmR, Head > Hat > HatTip), Staff > Orb
import bpy, bmesh, math, os
from mathutils import Vector
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models')
bpy.ops.wm.read_factory_settings(use_empty=True)
col=bpy.context.scene.collection
def lin(h):
    h=h.lstrip('#');c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
MATS={}
def M(name,h,rough=.75,em=None,es=0):
    if name in MATS:return MATS[name]
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*lin(h),1);b.inputs['Roughness'].default_value=rough
    if em:b.inputs['Emission Color'].default_value=(*lin(em),1);b.inputs['Emission Strength'].default_value=es
    MATS[name]=m;return m
def empty(name,parent=None,loc=(0,0,0)):
    o=bpy.data.objects.new(name,None);col.objects.link(o);o.parent=parent;o.location=loc;return o
def fin(o,name,mat,parent,loc,rot,scale,smooth,subd):
    o.name=name;o.data.name=name;o.data.materials.clear();o.data.materials.append(mat)
    o.parent=parent;o.location=loc;o.rotation_euler=rot;o.scale=scale
    for p in o.data.polygons:p.use_smooth=smooth
    if subd:
        m=o.modifiers.new('sub','SUBSURF');m.levels=subd;m.render_levels=subd
    return o
def prim(kind,name,mat,parent,loc=(0,0,0),rot=(0,0,0),scale=(1,1,1),smooth=True,subd=0,**kw):
    getattr(bpy.ops.mesh,'primitive_'+kind+'_add')(**kw);o=bpy.context.active_object
    return fin(o,name,mat,parent,loc,rot,scale,smooth,subd)
def lathe(name,prof,mat,parent,loc=(0,0,0),seg=32,fold=None,a0=0,arc=2*math.pi,closed=True,smooth=True,subd=0,solid=0):
    me=bpy.data.meshes.new(name);bm=bmesh.new();rings=[]
    n=seg if closed else seg+1
    for (r,z) in prof:
        ring=[]
        for i in range(n):
            th=a0+arc*i/seg;rr=r+(fold(th,z) if fold else 0)
            ring.append(bm.verts.new((rr*math.cos(th),rr*math.sin(th),z)))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for i in range(seg):
            j=(i+1)%n
            bm.faces.new((a[i],a[j],b[j],b[i]))
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    cen=sum((v.co for v in bm.verts),Vector())/len(bm.verts);bm.normal_update()
    if sum(1 for f in bm.faces if (f.calc_center_median()-cen).dot(f.normal)>0)*2<len(bm.faces):
        bmesh.ops.reverse_faces(bm,faces=bm.faces)  # garante normais para fora
    bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(name,me);col.objects.link(o)
    o=fin(o,name,mat,parent,loc,(0,0,0),(1,1,1),smooth,subd)
    if solid:
        s=o.modifiers.new('sol','SOLIDIFY');s.thickness=solid
        o.modifiers.move(len(o.modifiers)-1,0)
    return o

robe=M('Robe','#2b3c9c');dark=M('RobeDark','#1c2766');gold=M('Gold','#f2c14e',.35)
skin=M('Skin','#f4c9a0',.6);nose=M('Nose','#e9a582',.6);hair=M('Beard','#f5f1e8',.9)
cape=M('Cape','#a12f2f');capein=M('CapeIn','#6e1d24');wood=M('Wood','#6b4423',.9);leather=M('Leather','#5e3519')
eyew=M('EyeWhite','#ffffff',.3);pupil=M('Pupil','#1d1a2e',.2);orbm=M('Orb','#ffd35c',.2,'#ffd35c',2)

W=empty('Wizard');B=empty('Body',W)
# manto com dobras
lathe('Robe',[(0.88,0),(0.84,.12),(0.74,.5),(0.6,.9),(0.5,1.25),(0.45,1.5),(0.34,1.64),(0,1.67)],robe,B,seg=48,
      fold=lambda th,z:.04*max(0,1-z/1.25)*math.sin(th*10)+.015*math.sin(th*23)*max(0,1-z/.6))
lathe('RobeHem',[(0.86,.02),(0.93,.06),(0.92,.14),(0.84,.16)],gold,B,seg=48,fold=lambda th,z:.04*math.sin(th*10))
lathe('RobeFront',[(0.79,.18),(0.66,.82),(0.52,1.24),(0.46,1.48)],gold,B,seg=8,a0=-math.pi/2-.11,arc=.22,closed=False,solid=.02,
      fold=lambda th,z:.035*max(0,1-z/1.25)*math.sin(th*10)+.012)
prim('torus','Belt',leather,B,loc=(0,0,1.2),major_radius=.49,minor_radius=.075,major_segments=40,minor_segments=10)
prim('cube','Buckle',gold,B,loc=(0,-.55,1.2),scale=(.11,.03,.09),smooth=False)
prim('cube','BuckleIn',leather,B,loc=(0,-.575,1.2),scale=(.06,.012,.045),smooth=False)
prim('uv_sphere','Torso',robe,B,loc=(0,0,1.5),scale=(1,.86,.72),radius=.52,segments=32,ring_count=16)
prim('torus','Collar',gold,B,loc=(0,0,1.74),major_radius=.3,minor_radius=.06,major_segments=32,minor_segments=10)
for s in(-1,1):
    prim('uv_sphere','Pauldron'+('R' if s>0 else 'L'),dark,B,loc=(s*.47,0,1.64),scale=(1,1,.68),radius=.24,segments=24,ring_count=12)
    prim('torus','PauldronRim'+('R' if s>0 else 'L'),gold,B,loc=(s*.5,0,1.58),rot=(0,s*1.15,0),major_radius=.21,minor_radius=.03,major_segments=28,minor_segments=8)
# capa (meia casca nas costas = +Y)
C=empty('Cape',B,(0,.1,1.74))
lathe('CapeCloth',[(0.4,0),(0.5,-.25),(0.68,-.8),(0.86,-1.35),(0.95,-1.68)],cape,C,seg=24,a0=.18,arc=math.pi-.36,closed=False,solid=.035,
      fold=lambda th,z:.06*min(1,-z/1.2)*math.sin(th*7))
prim('torus','CapeClasp',gold,C,loc=(0,-.12,-.02),rot=(math.pi/2,0,0),major_radius=.07,minor_radius=.025,major_segments=16,minor_segments=6)
# bracos (pivo no ombro, pendurados para baixo)
for s in(-1,1):
    A=empty('ArmR' if s>0 else 'ArmL',B,(s*.52,0,1.6))
    lathe('Sleeve'+('R' if s>0 else 'L'),[(0.14,0),(0.16,-.2),(0.21,-.48),(0.29,-.72),(0.27,-.76),(0.18,-.74)],robe,A,seg=28,
          fold=lambda th,z:.02*math.sin(th*6)*min(1,-z/.7))
    prim('torus','Cuff'+('R' if s>0 else 'L'),gold,A,loc=(0,0,-.72),major_radius=.27,minor_radius=.04,major_segments=28,minor_segments=8)
    prim('uv_sphere','Hand'+('R' if s>0 else 'L'),skin,A,loc=(0,-.02,-.84),scale=(1,.85,1.15),radius=.12,segments=20,ring_count=12)
    prim('uv_sphere','Thumb'+('R' if s>0 else 'L'),skin,A,loc=(-s*.08,-.08,-.8),scale=(.7,.7,1.1),radius=.05,segments=12,ring_count=8)
# cabeca
H=empty('Head',B,(0,0,1.98))
prim('uv_sphere','Face',skin,H,radius=.34,segments=32,ring_count=20)
prim('uv_sphere','NoseM',nose,H,loc=(0,-.33,-.03),scale=(1,1,1.1),radius=.075,segments=16,ring_count=10)
for s in(-1,1):
    t='R' if s>0 else 'L'
    prim('uv_sphere','Ear'+t,skin,H,loc=(s*.33,.02,0),scale=(.45,.8,1.2),radius=.09,segments=12,ring_count=8)
    prim('uv_sphere','Eye'+t,eyew,H,loc=(s*.12,-.285,.06),radius=.07,segments=16,ring_count=10)
    prim('uv_sphere','Pupil'+t,pupil,H,loc=(s*.12,-.34,.06),radius=.042,segments=12,ring_count=8)
    prim('uv_sphere','Glint'+t,eyew,H,loc=(s*.12+.015,-.375,.08),radius=.012,segments=8,ring_count=6)
    prim('cube','Brow'+t,hair,H,loc=(s*.13,-.29,.165),rot=(0,s*.28,0),scale=(.085,.03,.028),subd=1)
    prim('uv_sphere','Stache'+t,hair,H,loc=(s*.11,-.31,-.11),rot=(0,s*.45,0),scale=(1.7,.65,.7),radius=.085,segments=16,ring_count=10)
    prim('uv_sphere','Side'+t,hair,H,loc=(s*.32,.06,-.04),scale=(.5,1,1.1),radius=.17,segments=16,ring_count=10)
lathe('BeardM',[(0.02,0),(.21,-.01),(.27,-.13),(.24,-.38),(.15,-.6),(.06,-.76),(0,-.82)],hair,H,loc=(0,-.24,-.13),seg=32,
      fold=lambda th,z:.018*math.sin(th*12))
bpy.data.objects['BeardM'].scale=(1,.68,1);bpy.data.objects['BeardM'].rotation_euler=(-.3,0,0)
# chapeu
HT=empty('Hat',H,(0,0,.2))
lathe('Brim',[(0.36,.07),(0.55,.04),(0.72,.03),(0.79,.07),(0.77,.1),(0.6,.07),(0.4,.09)],dark,HT,seg=48,fold=lambda th,z:.025*math.sin(th*5))
lathe('HatBand',[(0.39,.04),(0.41,.08),(0.4,.2),(0.37,.22)],gold,HT,seg=40)
lathe('Crown',[(0.38,.18),(0.33,.38),(0.27,.55),(0.22,.62),(0,.63)],robe,HT,seg=40,fold=lambda th,z:.012*math.sin(th*7))
T=empty('HatTip',HT,(0,0,.58))
lathe('Tip1',[(0.23,0),(0.19,.2),(0.15,.36),(0,.37)],robe,T,seg=32)
T2=empty('HatTip2',T,(0,0,.34));T2.rotation_euler=(-.55,0,0)
lathe('Tip2',[(0.155,0),(0.11,.18),(0.06,.34),(0.0,.44)],robe,T2,seg=28)
T3=empty('HatTip3',T2,(0,0,.4));T3.rotation_euler=(-.6,0,0)
lathe('Tip3',[(0.065,0),(0.035,.15),(0,.24)],robe,T3,seg=20)
prim('ico_sphere','TipStar',gold,T3,loc=(0,0,.27),radius=.07,subdivisions=1,smooth=False)
prim('ico_sphere','HatStar',gold,HT,loc=(0,-.42,.13),scale=(1,.35,1),radius=.1,subdivisions=1,smooth=False)
# cajado (pivo na altura da mao)
S=empty('Staff',W,(.74,-.32,1.2))
lathe('Shaft',[(0.05,-1.2),(0.06,-.6),(0.055,0),(0.06,.6),(0.07,1.25),(0.085,1.36),(0,1.4)],wood,S,seg=12,
      fold=lambda th,z:.012*math.sin(th*3+z*9))
for z in(-.4,.35,.95):prim('uv_sphere','Knot%d'%int(z*10),wood,S,loc=(.04,0,z),radius=.045,segments=10,ring_count=6)
for z in(.05,1.1):prim('torus','Wrap%d'%int(z*10),gold,S,loc=(0,0,z),major_radius=.07,minor_radius=.024,major_segments=20,minor_segments=6)
for a in(0,2.1,4.2):
    b=prim('cylinder','Prong%d'%int(a*10),wood,S,loc=(.1*math.cos(a),.1*math.sin(a),1.52),rot=(.42*math.sin(a),-.42*math.cos(a),0),radius=.025,depth=.42,vertices=8)
prim('ico_sphere','Orb',orbm,S,loc=(0,0,1.62),scale=(1,1,1.6),radius=.17,subdivisions=1,smooth=False)

# ---------- animações (o jogo toca com THREE.AnimationMixer) ----------
# Cada clipe vira uma faixa NLA com o mesmo nome em todos os nós -> uma animação glTF.
# Valores escritos no espaço do jogo (three.js: Y para cima, frente = +Z, Euler XYZ).
# Idle e Walk são laços; Cast, Hit e Vitoria são tocados por cima (aditivos: o quadro 0 = pose base).
from mathutils import Matrix
scn=bpy.context.scene;scn.render.fps=30
P=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def q3(x=0,y=0,z=0):
    R=Matrix.Rotation(x,3,'X')@Matrix.Rotation(y,3,'Y')@Matrix.Rotation(z,3,'Z')
    return (P@R@P.transposed()).to_quaternion()
def v3(x=0,y=0,z=0):return Vector((x,-z,y))
NOS=('Body','ArmL','ArmR','Head','Cape','HatTip','Staff')
OB={n:bpy.data.objects[n] for n in NOS}
REST={n:(o.location.copy(),o.scale.copy()) for n,o in OB.items()}
BASE={'ArmR':(-.75,0,.38),'ArmL':(-.15,0,-.38)}
for o in OB.values():o.rotation_mode='QUATERNION'
def pose(n,rot=None,pos=(0,0,0),scl=(1,1,1),prev=None):
    o=OB[n];l,s=REST[n];q=q3(*(rot if rot is not None else BASE.get(n,(0,0,0))))
    if prev is not None and prev.dot(q)<0:q.negate()
    o.rotation_quaternion=q;o.location=l+v3(*pos);o.scale=(s[0]*scl[0],s[1]*scl[2],s[2]*scl[1]);return q
def clip(nome,dados):
    for n,keys in dados.items():
        o=OB[n]
        if o.animation_data is None:o.animation_data_create()
        o.animation_data.action=None;prev=None
        for t,kw in keys:
            prev=pose(n,prev=prev,**kw);f=round(t*30)
            for p in('rotation_quaternion','location','scale'):o.keyframe_insert(p,frame=f)
        act=o.animation_data.action;act.name=nome+'_'+n
        tr=o.animation_data.nla_tracks.new();tr.name=nome
        st=tr.strips.new(nome,0,act)
        if hasattr(st,'action_slot') and st.action_slot is None and len(getattr(act,'slots',[])):st.action_slot=act.slots[0]
        o.animation_data.action=None
def B(n,dx=0,dy=0,dz=0):
    b=BASE.get(n,(0,0,0));return(b[0]+dx,b[1]+dy,b[2]+dz)
clip('Idle',{
 'Body':[(0,{}),(1,{'rot':(.02,0,0),'scl':(1,1.02,1)}),(2,{})],
 'Head':[(0,{}),(1,{'rot':(.05,.06,0)}),(2,{})],
 'ArmL':[(0,{}),(1,{'rot':B('ArmL',-.08,0,-.04)}),(2,{})],
 'ArmR':[(0,{}),(1,{'rot':B('ArmR',-.05)}),(2,{})],
 'Cape':[(0,{'rot':(.06,0,0)}),(1,{'rot':(.12,0,.03)}),(2,{'rot':(.06,0,0)})],
 'HatTip':[(0,{}),(.5,{'rot':(.06,0,.05)}),(1,{}),(1.5,{'rot':(-.04,0,-.05)}),(2,{})],
 'Staff':[(0,{}),(1,{'rot':(.03,0,0),'pos':(0,.04,0)}),(2,{})]})
clip('Walk',{
 'Body':[(0,{'rot':(.12,0,.05)}),(.2,{'rot':(.14,0,0),'pos':(0,.1,0)}),(.4,{'rot':(.12,0,-.05)}),(.6,{'rot':(.14,0,0),'pos':(0,.1,0)}),(.8,{'rot':(.12,0,.05)})],
 'Head':[(0,{'rot':(-.06,0,-.03)}),(.2,{'rot':(-.02,0,0)}),(.4,{'rot':(-.06,0,.03)}),(.6,{'rot':(-.02,0,0)}),(.8,{'rot':(-.06,0,-.03)})],
 'ArmL':[(0,{'rot':B('ArmL',.45)}),(.4,{'rot':B('ArmL',-.45)}),(.8,{'rot':B('ArmL',.45)})],
 'ArmR':[(0,{'rot':B('ArmR',-.1)}),(.4,{'rot':B('ArmR',.1)}),(.8,{'rot':B('ArmR',-.1)})],
 'Cape':[(0,{'rot':(.38,0,.04)}),(.2,{'rot':(.3,0,0)}),(.4,{'rot':(.38,0,-.04)}),(.6,{'rot':(.3,0,0)}),(.8,{'rot':(.38,0,.04)})],
 'HatTip':[(0,{'rot':(-.2,0,.06)}),(.2,{'rot':(-.12,0,0)}),(.4,{'rot':(-.2,0,-.06)}),(.6,{'rot':(-.12,0,0)}),(.8,{'rot':(-.2,0,.06)})],
 'Staff':[(0,{'rot':(.08,0,0)}),(.2,{'rot':(.02,0,0),'pos':(0,.08,0)}),(.4,{'rot':(-.04,0,0)}),(.6,{'rot':(.02,0,0),'pos':(0,.08,0)}),(.8,{'rot':(.08,0,0)})]})
clip('Cast',{
 'Body':[(0,{}),(.12,{'rot':(-.1,0,0)}),(.3,{'rot':(.15,0,0)}),(.55,{})],
 'Head':[(0,{}),(.12,{'rot':(-.15,0,0)}),(.3,{'rot':(.05,0,0)}),(.55,{})],
 'ArmR':[(0,{}),(.15,{'rot':(-1.75,0,.3)}),(.3,{'rot':(-1.9,0,.3)}),(.55,{})],
 'Staff':[(0,{}),(.15,{'rot':(.7,0,0),'pos':(0,.25,.1)}),(.3,{'rot':(1.0,0,0),'pos':(0,.3,.15)}),(.55,{})],
 'Cape':[(0,{'rot':(.06,0,0)}),(.3,{'rot':(.3,0,0)}),(.55,{'rot':(.06,0,0)})],
 'HatTip':[(0,{}),(.3,{'rot':(-.2,0,0)}),(.55,{})]})
clip('Hit',{
 'Body':[(0,{}),(.08,{'rot':(-.3,0,.08)}),(.4,{})],
 'Head':[(0,{}),(.08,{'rot':(-.3,0,0)}),(.4,{})],
 'ArmL':[(0,{}),(.08,{'rot':(-.9,0,-.7)}),(.4,{})],
 'Cape':[(0,{'rot':(.06,0,0)}),(.1,{'rot':(.45,0,0)}),(.4,{'rot':(.06,0,0)})],
 'HatTip':[(0,{}),(.1,{'rot':(.35,0,0)}),(.4,{})]})
clip('Vitoria',{
 'Body':[(0,{}),(.3,{'pos':(0,.5,0),'scl':(.96,1.06,.96)}),(.55,{'scl':(1.05,.93,1.05)}),(.75,{}),(1.2,{})],
 'ArmR':[(0,{}),(.3,{'rot':(-2.7,0,.2)}),(.95,{'rot':(-2.7,0,.2)}),(1.2,{})],
 'Staff':[(0,{}),(.3,{'pos':(-.1,1.1,-.25)}),(.95,{'pos':(-.1,1.1,-.25)}),(1.2,{})],
 'Head':[(0,{}),(.3,{'rot':(-.25,0,0)}),(.95,{'rot':(-.25,0,0)}),(1.2,{})],
 'HatTip':[(0,{}),(.3,{'rot':(.4,0,0)}),(.55,{'rot':(-.3,0,0)}),(.8,{'rot':(.1,0,0)}),(1.2,{})]})
for n in NOS:pose(n)  # deixa a pose base como repouso
NCLIPS=len({t.name for o in OB.values() for t in o.animation_data.nla_tracks})

bpy.ops.object.select_all(action='SELECT')
os.makedirs(OUT,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'mago.glb'),export_format='GLB',export_apply=True,export_yup=True,use_selection=False,
                          export_animations=True,export_animation_mode='NLA_TRACKS')
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),'mago.blend'))
tris=sum(len(o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh().loop_triangles) if False else 0 for o in [])
import base64
open(os.path.join(OUT,'mago.js'),'w').write("window.MAGO_GLB='"+base64.b64encode(open(os.path.join(OUT,'mago.glb'),'rb').read()).decode()+"';\n")
print('OK', len([o for o in bpy.data.objects if o.type=='MESH']),'malhas,',NCLIPS,'animacoes')
