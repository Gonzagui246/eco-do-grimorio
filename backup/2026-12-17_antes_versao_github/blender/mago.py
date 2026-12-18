# Eco do Grimório — mago v2 (camadas + esqueleto + animações)
# Uso: blender --background --python mago.py   (gera models/mago.glb, models/mago.js e blender/mago.blend)
# Frente = -Y no Blender. Ações exportadas: idle, walk, cast, hit, die. Osso 'orb' = ponta do cajado.
import bpy, bmesh, math, os, base64
from mathutils import Vector, Matrix, Euler
D=os.path.dirname(os.path.abspath(__file__));OUT=os.path.join(D,'..','models')
bpy.ops.wm.read_factory_settings(use_empty=True)
col=bpy.context.scene.collection;bpy.context.scene.render.fps=30
def lin(h):
    h=h.lstrip('#');c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
MATS={}
def M(name,h,rough=.8,em=None,es=0,metal=0):
    if name in MATS:return MATS[name]
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*lin(h),1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    if em:b.inputs['Emission Color'].default_value=(*lin(em),1);b.inputs['Emission Strength'].default_value=es
    MATS[name]=m;return m
# ---------- paleta (clima azul-petróleo, orbe dourado) ----------
ROBE=M('Robe','#3550b0');ROBE2=M('RobeDark','#283c8c');CLOAK=M('Cloak','#a8323a');TRIM=M('Trim','#f0bf4c',.45,metal=.6)
SKIN=M('Skin','#f3c49c',.65);SKIN2=M('SkinDark','#e0a47e',.7);HAIR=M('Hair','#f4f2ec',.9);HAIR2=M('HairDark','#d6d8d4',.9)
LEATH=M('Leather','#6a3f22',.7);WOOD=M('Wood','#7a4c2a',.9);GOLD=M('Gold','#d9b25a',.3,metal=.9);GEM=M('Gem','#5fd3c0',.2,'#5fd3c0',1.5)
# materiais próprios de cada equipamento (o jogo mostra/esconde por nome)
COAT=M('CoatCloth','#a8323a');COATT=M('CoatTrim','#f0bf4c',.45,metal=.6);HAT=M('HatCloth','#283c8c');HATT=M('HatTrim','#f0bf4c',.45,metal=.6)
BOOT=M('BootLeather','#6a3f22',.7);RINGG=M('RingGold','#d9b25a',.3,metal=.9);RINGE=M('RingGem','#5fd3c0',.2,'#5fd3c0',1.5);CLAW=M('StaffClaw','#7a4c2a',.9);SBAND=M('StaffBand','#d9b25a',.3,metal=.9)
EYE=M('Eye','#e8efe9',.3);IRIS=M('Iris','#2a6fd0',.2);ORB=M('Orb','#ffcf6a',.2,'#ffc04a',4)
PARTS=[]  # (obj, weightfn)
def addpart(o,w):PARTS.append((o,w));return o
def newobj(name,bm,mat):
    me=bpy.data.meshes.new(name);bm.to_mesh(me);bm.free();o=bpy.data.objects.new(name,me);col.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons:p.use_smooth=True
    return o
def lathe(name,prof,mat,seg=32,fold=None,a0=0,arc=2*math.pi,closed=True,loc=(0,0,0),sc=(1,1,1),trim=None):
    bm=bmesh.new();rings=[];n=seg if closed else seg+1
    for (r,z) in prof:
        ring=[]
        for i in range(n):
            th=a0+arc*i/seg;rr=r+(fold(th,z) if fold else 0)
            ring.append(bm.verts.new((loc[0]+rr*math.cos(th)*sc[0],loc[1]+rr*math.sin(th)*sc[1],loc[2]+z*sc[2])))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for i in range(seg):
            j=(i+1)%n;f=bm.faces.new((a[i],a[j],b[j],b[i]))
            if trim and trim(i,seg):f.material_index=1
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
    o=newobj(name,bm,mat);fixn(o)
    if trim:o.data.materials.append(TRIM)
    return o
def fixn(o):
    bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces);cen=sum((v.co for v in bm.verts),Vector())/max(1,len(bm.verts));bm.normal_update()
    if sum(1 for f in bm.faces if (f.calc_center_median()-cen).dot(f.normal)>0)*2<len(bm.faces):bmesh.ops.reverse_faces(bm,faces=bm.faces)
    bm.to_mesh(o.data);bm.free()
def tube(name,pts,r0,r1,mat,sides=6):
    bm=bmesh.new();rings=[];N=len(pts)
    for k,p in enumerate(pts):
        p=Vector(p);t=(Vector(pts[min(k+1,N-1)])-Vector(pts[max(k-1,0)])).normalized()
        a=t.cross(Vector((0,0,1)) if abs(t.z)<.9 else Vector((1,0,0))).normalized();b=t.cross(a)
        r=r0+(r1-r0)*k/(N-1);ring=[]
        for i in range(sides):
            th=2*math.pi*i/sides;ring.append(bm.verts.new(p+(a*math.cos(th)+b*math.sin(th))*r))
        rings.append(ring)
    for A,B in zip(rings,rings[1:]):
        for i in range(sides):bm.faces.new((A[i],A[(i+1)%sides],B[(i+1)%sides],B[i]))
    tip=bm.verts.new(Vector(pts[-1])+(Vector(pts[-1])-Vector(pts[-2])).normalized()*r1*2)
    for i in range(sides):bm.faces.new((rings[-1][i],rings[-1][(i+1)%sides],tip))
    o=newobj(name,bm,mat);return o
def sphere(name,mat,loc,r,sc=(1,1,1),seg=20,ring=12,rot=(0,0,0)):
    bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=ring,radius=r)
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1)),verts=bm.verts)
    return newobj(name,bm,mat)
def torus(name,mat,loc,R,r,rot=(0,0,0),seg=24,ss=8):
    bm=bmesh.new();vs=[]
    for i in range(seg):
        a=2*math.pi*i/seg;row=[]
        for j in range(ss):
            b=2*math.pi*j/ss;row.append(bm.verts.new(((R+r*math.cos(b))*math.cos(a),(R+r*math.cos(b))*math.sin(a),r*math.sin(b))))
        vs.append(row)
    for i in range(seg):
        for j in range(ss):bm.faces.new((vs[i][j],vs[(i+1)%seg][j],vs[(i+1)%seg][(j+1)%ss],vs[i][(j+1)%ss]))
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4(),verts=bm.verts);o=newobj(name,bm,mat);fixn(o);return o
def box(name,mat,loc,sc,rot=(0,0,0)):
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1)),verts=bm.verts)
    o=newobj(name,bm,mat);[setattr(p,'use_smooth',False) for p in o.data.polygons];return o
cl=lambda x,a=0,b=1:max(a,min(b,x))
# ---------- esqueleto ----------
arm=bpy.data.armatures.new('Rig');RIG=bpy.data.objects.new('Wizard',arm);col.objects.link(RIG)
bpy.context.view_layer.objects.active=RIG;bpy.ops.object.mode_set(mode='EDIT')
BONES={}
def bone(n,h,t,p=None,roll=0):
    b=arm.edit_bones.new(n);b.head=h;b.tail=t;b.roll=roll
    if p:b.parent=arm.edit_bones[p];b.use_connect=False
    BONES[n]=(Vector(h),Vector(t))
bone('root',(0,0,0),(0,0,.3))
bone('hips',(0,0,.95),(0,0,1.2),'root');bone('spine',(0,0,1.2),(0,0,1.5),'hips');bone('chest',(0,0,1.5),(0,0,1.78),'spine')
bone('neck',(0,0,1.78),(0,0,1.9),'chest');bone('head',(0,0,1.9),(0,0,2.3),'neck')
bone('hat',(0,0,2.2),(0,0,2.75),'head');bone('hatTip',(0,.05,2.75),(0,.35,3.1),'hat')
bone('beard',(0,-.28,1.82),(0,-.36,1.2),'head')
for s,n in((1,'R'),(-1,'L')):
    bone('upperarm.'+n,(s*.5,0,1.66),(s*.64,-.04,1.22),'chest');bone('forearm.'+n,(s*.64,-.04,1.22),(s*.68,-.2,.88),'upperarm.'+n)
    bone('hand.'+n,(s*.68,-.2,.88),(s*.7,-.26,.72),'forearm.'+n)
    bone('leg.'+n,(s*.2,0,.95),(s*.2,0,.1),'hips')
bone('staff',(.7,-.28,.8),(.7,-.28,1.3),'hand.R');bone('orb',(.7,-.28,2.25),(.7,-.28,2.45),'staff')
bone('cape1',(0,.3,1.72),(0,.42,1.0),'chest');bone('cape2',(0,.42,1.0),(0,.55,.2),'cape1')
bpy.ops.object.mode_set(mode='OBJECT')
def rigid(b):return lambda co:{b:1}
# ---------- corpo: túnica interna (pernas e quadril) ----------
def wrobe(co):
    z=co.z
    if z>1.25:return {'spine':1}
    if z>.95:k=(z-.95)/.3;return {'spine':k,'hips':1-k}
    k=cl((.95-z)/.6);side='leg.R' if co.x>0 else 'leg.L';ax=cl(abs(co.x)/.35)
    return {'hips':1-k*ax*.9,side:k*ax*.9}
addpart(lathe('Robe',[(0.72,.02),(0.7,.12),(0.62,.5),(0.52,.9),(0.46,1.25),(0.44,1.5),(0.32,1.66),(0,1.7)],ROBE,seg=56,
    fold=lambda th,z:.035*max(0,1-z/1.2)*math.sin(th*12)+.012*math.sin(th*29)*max(0,1-z/.5)),wrobe)
# sobretudo aberto na frente (camada externa) com barra bordada
def wcloak(co):
    w=wrobe(co);back=cl((co.y+.1)/.6)
    if co.z<1.5 and back>0:
        k=cl((1.5-co.z)/1.3);c2=cl((1.0-co.z)/.8)
        for key in list(w):w[key]*=1-back*.8
        w['cape1']=w.get('cape1',0)+back*.8*(1-c2);w['cape2']=w.get('cape2',0)+back*.8*c2
    return w
CA=-math.pi/2+.42;ARC=2*math.pi-.84
addpart(lathe('Cloak',[(0.82,.0),(0.8,.1),(0.72,.5),(0.62,.95),(0.56,1.3),(0.54,1.52),(0.44,1.68),(0.3,1.76)],COAT,seg=48,a0=CA,arc=ARC,closed=False,
    fold=lambda th,z:.05*max(0,1-z/1.3)*math.sin(th*9)+.02,trim=lambda i,seg:i<3 or i>seg-4),wcloak)
addpart(lathe('CloakHem',[(0.84,.0),(0.86,.05),(0.85,.12),(0.82,.13)],COATT,seg=48,a0=CA,arc=ARC,closed=False,fold=lambda th,z:.05*math.sin(th*9)+.02),wcloak)
# manto curto dos ombros (terceira camada)
addpart(lathe('Mantle',[(0.2,1.86),(0.38,1.8),(0.5,1.66),(0.55,1.5),(0.54,1.44)],COAT,seg=40,fold=lambda th,z:.03*math.sin(th*8)*cl((1.7-z)/.3),
    trim=lambda i,seg:False),rigid('chest'))
addpart(lathe('MantleHem',[(0.54,1.48),(0.57,1.44),(0.54,1.41)],COATT,seg=40,fold=lambda th,z:.03*math.sin(th*8)),rigid('chest'))
addpart(torus('Belt',LEATH,(0,0,1.18),.47,.06,seg=40),rigid('hips'))
addpart(box('Buckle',GOLD,(0,-.53,1.18),(.16,.05,.13)),rigid('hips'))
addpart(sphere('Pouch',LEATH,(-.36,-.33,1.05),.13,(1,.7,1.2)),rigid('hips'))
for s,n in((1,'R'),(-1,'L')):
    addpart(sphere('Boot'+n,BOOT,(s*.2,-.12,.08),.13,(1,1.7,.75)),rigid('leg.'+n))
# ---------- braços: manga interna + manga em sino + mão com dedos e anéis ----------
for s,n in((1,'R'),(-1,'L')):
    h,t=BONES['upperarm.'+n];ft=BONES['forearm.'+n][1];hd=BONES['hand.'+n]
    addpart(tube('Sleeve'+n,[h,(h+t)/2,t],.17,.15,ROBE,10),rigid('upperarm.'+n))
    a=Vector(t);b=Vector(ft);d=(b-a)
    pts=[a,a+d*.4,a+d*.8,a+d*1.0];addpart(tube('Bell'+n,pts,.16,.27,COAT,14),rigid('forearm.'+n))
    addpart(torus('Cuff'+n,COATT,tuple(a+d*.97),.26,.03,rot=(math.atan2(d.y,-d.z),0,0)),rigid('forearm.'+n))
    hp=Vector(hd[0])+Vector((0,-.02,-.08))
    addpart(sphere('Palm'+n,SKIN,tuple(hp),.09,(1,.6,1.1)),rigid('hand.'+n))
    for k in range(4):
        fx=s*(-.045+k*.03);base=hp+Vector((fx,-.03,-.07))
        addpart(tube('Finger%s%d'%(n,k),[base,base+Vector((0,-.03,-.07)),base+Vector((0,-.06,-.12))],.02,.016,SKIN,6),rigid('hand.'+n))
    tb=hp+Vector((-s*.08,-.05,0));addpart(tube('Thumb'+n,[tb,tb+Vector((-s*.03,-.06,-.04))],.024,.018,SKIN,6),rigid('hand.'+n))
    rp=hp+Vector((s*.015,-.05,-.1));addpart(torus('Ring'+n,RINGG,tuple(rp),.024,.008,rot=(math.pi/2,0,0),seg=12,ss=6),rigid('hand.'+n))
    addpart(sphere('RingGem'+n,RINGE,tuple(rp+Vector((0,-.02,0))),.014,seg=8,ring=6),rigid('hand.'+n))
# ---------- cabeça ----------
HC=Vector((0,0,2.0))
def P(x,y,z):return tuple(HC+Vector((x,y,z)))
addpart(sphere('Face',SKIN,P(0,0,0),.3,(1,1.02,1.1),seg=28,ring=18),rigid('head'))
addpart(sphere('BrowRidge',SKIN2,P(0,-.22,.1),.16,(1.7,.6,.45)),rigid('head'))
addpart(tube('Nose',[P(0,-.27,.07),P(0,-.33,-.02),P(0,-.35,-.08)],.045,.06,SKIN2,8),rigid('head'))
for s in(-1,1):
    addpart(sphere('Cheek%d'%s,SKIN,P(s*.13,-.22,-.06),.09,(1,.7,.8)),rigid('head'))
    addpart(sphere('Ear%d'%s,SKIN2,P(s*.3,.02,0),.08,(.4,.8,1.3)),rigid('head'))
    addpart(sphere('Eye%d'%s,EYE,P(s*.1,-.255,.03),.042,seg=12,ring=8),rigid('head'))
    addpart(sphere('Iris%d'%s,IRIS,P(s*.1,-.29,.03),.025,seg=10,ring=6),rigid('head'))
    for k in range(4):  # sobrancelhas espessas em mechas
        x0=s*(.04+k*.04);addpart(tube('Brow%d%d'%(s,k),[P(x0,-.27,.12),P(x0+s*.04,-.28,.14+.01*k),P(x0+s*.08,-.26,.12+.015*k)],.018,.008,HAIR,5),rigid('head'))
    for k in range(5):  # cabelo longo dos lados
        x=s*(.24+.02*k);y=-.02+.05*k
        addpart(tube('Lock%d%d'%(s,k),[P(x,y,.12),P(x+s*.06,y+.02,-.15),P(x+s*.08,y+.05,-.45),P(x+s*.06,y+.08,-.75)],.05,.015,HAIR2 if k%2 else HAIR,6),
            lambda co:{'head':cl((co.z-1.5)/.5),'chest':1-cl((co.z-1.5)/.5)})
def wbeard(co):k=cl((1.95-co.z)/.5);return {'head':1-k,'beard':k}
for k in range(9):  # bigode
    s=-1 if k<5 else 1;j=k if k<5 else k-5;x=s*(.02+.035*j)
    addpart(tube('Stache%d'%k,[P(x*.6,-.32,-.1),P(x*1.5,-.33,-.16),P(x*2.4,-.29,-.28)],.03,.01,HAIR,5),rigid('head'))
import random;random.seed(7)
for k in range(26):  # barba em mechas, cai sobre o peito
    a=-1.25+2.5*k/25;x=math.sin(a)*.2;y=-.2-math.cos(a)*.1;L=.75+.35*math.cos(a*1.3)+random.uniform(-.08,.08)
    pts=[P(x,y,-.12)];
    for j in range(1,5):
        t=j/4;pts.append(P(x*(1-.3*t)+random.uniform(-.02,.02),y-.36*min(1,t/.3)-.02*t,-.12-L*t))
    addpart(tube('Beard%d'%k,pts,.055,.012,HAIR if k%3 else HAIR2,6),wbeard)
# ---------- chapéu de pano caído ----------
def wh(co):return {'hat':1}
addpart(lathe('Brim',[(0.3,.0),(0.5,-.02),(0.68,-.06),(0.8,-.13),(0.82,-.17)],HAT,seg=56,loc=tuple(HC+Vector((0,0,.2))),
    fold=lambda th,z:.04*math.sin(th*5)+(-.03*max(0,-math.sin(th))*cl(-z/.15))),wh)
addpart(lathe('HatBand',[(0.31,.0),(0.32,.08),(0.3,.1)],HATT,seg=40,loc=tuple(HC+Vector((0,0,.2)))),wh)
addpart(lathe('Crown',[(0.31,.08),(0.28,.3),(0.22,.5),(0.16,.62),(0,.66)],HAT,seg=40,loc=tuple(HC+Vector((0,0,.2))),fold=lambda th,z:.015*math.sin(th*6)),wh)
tp=Vector((0,0,2.75))
def wtip(co):k=cl((co.z-2.78)/.2);return {'hat':1-k,'hatTip':k}
addpart(tube('HatTip',[tp+Vector((0,0,-.05)),tp+Vector((0,.06,.18)),tp+Vector((0,.2,.34)),tp+Vector((0,.38,.4))],.16,.02,HAT,14),wtip)
# ---------- cajado retorcido com garra ----------
sb=Vector((.7,-.28,-.1));pts=[sb+Vector((.015*math.sin(i*1.7),.015*math.cos(i*1.3),i*.2)) for i in range(12)]
addpart(tube('Shaft',pts,.045,.035,WOOD,8),rigid('staff'))
for k in range(4):
    a=k*math.pi/2+.4;b=Vector((.7,-.28,2.12))
    addpart(tube('Claw%d'%k,[b,b+Vector((math.cos(a)*.12,math.sin(a)*.12,.1)),b+Vector((math.cos(a)*.1,math.sin(a)*.1,.25)),b+Vector((math.cos(a)*.03,math.sin(a)*.03,.33))],.025,.01,CLAW,6),rigid('staff'))
addpart(torus('StaffBand',SBAND,(.7,-.28,2.05),.05,.018,seg=16,ss=6),rigid('staff'))
orb=sphere('Orb',ORB,(.7,-.28,2.3),.12,seg=20,ring=14)
addpart(orb,rigid('orb'))
# ---------- juntar e pesar ----------
for o,wf in PARTS:
    for v in o.data.vertices:
        for b,w in wf(o.matrix_world@v.co).items():
            if w<=0:continue
            vg=o.vertex_groups.get(b) or o.vertex_groups.new(name=b);vg.add([v.index],w,'ADD')
body=[o for o,_ in PARTS if o is not orb]
bpy.ops.object.select_all(action='DESELECT')
for o in body:o.select_set(True)
bpy.context.view_layer.objects.active=body[0];bpy.ops.object.join();BODY=bpy.context.active_object;BODY.name='WizardBody'
for o in(BODY,orb):
    o.parent=RIG;m=o.modifiers.new('rig','ARMATURE');m.object=RIG
# ---------- animações ----------
pb=RIG.pose.bones
for b in pb:b.rotation_mode='XYZ'
def act(name,length,keys,loop=True):
    a=bpy.data.actions.new(name);a.use_fake_user=True;RIG.animation_data_create();RIG.animation_data.action=a
    for b in pb:b.rotation_euler=(0,0,0);b.location=(0,0,0)
    for f in sorted(keys):
        for b in pb:b.rotation_euler=(0,0,0);b.location=(0,0,0)
        for bn,v in keys[f].items():
            if bn.endswith('@loc'):pb[bn[:-4]].location=v
            else:pb[bn].rotation_euler=v
        for b in pb:b.keyframe_insert('rotation_euler',frame=f);b.keyframe_insert('location',frame=f)
    return a
S=math.sin
def idle(f):
    t=f/60*2*math.pi;return {'spine':(.02*S(t),0,0),'chest':(.02*S(t),0,0),'head':(-.02*S(t+1),.03*S(t*.5),0),'cape1':(.04*S(t+.5),0,0),'cape2':(.03*S(t+1.2),0,0),
     'beard':(.04*S(t+1.5),0,.02*S(t*.5)),'hatTip':(.08*S(t+.8),0,.05*S(t*.5)),'upperarm.L':(.03*S(t),0,-.05),'upperarm.R':(-.35,0,.05),'forearm.R':(-.5,0,0),
     'forearm.L':(-.15+.03*S(t),0,0),'hips@loc':(0,.008*S(t*2),0)}
def walk(f):
    t=f/24*2*math.pi;return {'leg.R':(.4*S(t),0,0),'leg.L':(-.4*S(t),0,0),'hips':(0,0,.06*S(t)),'spine':(.08,0,-.04*S(t)),'chest':(0,0,-.05*S(t)),
     'root@loc':(0,.04*abs(S(t)),0),'upperarm.L':(-.35*S(t),0,-.08),'forearm.L':(-.3,0,0),'upperarm.R':(-.35+.12*S(t),0,.05),'forearm.R':(-.5,0,0),
     'cape1':(.3+.08*S(t*2),0,.04*S(t)),'cape2':(.15+.1*S(t*2+1),0,0),'beard':(.12+.06*S(t*2),0,.04*S(t)),'hatTip':(.2+.1*S(t*2+.5),0,.06*S(t)),'head':(-.05,0,.03*S(t))}
act('idle',60,{f:idle(f) for f in range(0,61,6)})
act('walk',24,{f:walk(f) for f in range(0,25,3)})
base=idle(0)
def mix(d,**k):
    e=dict(base);e.update(d);return e
act('cast',18,{0:base,5:mix({'upperarm.R':(-1.35,0,.25),'forearm.R':(-.3,0,0),'chest':(-.12,0,.2),'upperarm.L':(-.9,0,-.3),'forearm.L':(-.6,0,0),'head':(.05,0,.1),'cape1':(.2,0,0)}),
    9:mix({'upperarm.R':(-1.9,0,.1),'forearm.R':(-.1,0,0),'chest':(.12,0,-.1),'spine':(.08,0,0),'upperarm.L':(-1.2,0,-.2),'forearm.L':(-.2,0,0),'beard':(.25,0,0),'hatTip':(.3,0,0)}),18:base})
act('hit',12,{0:base,3:mix({'chest':(-.25,0,.1),'head':(-.3,0,0),'spine':(-.1,0,0),'cape1':(-.2,0,0),'beard':(-.2,0,0)}),12:base})
act('die',30,{0:base,10:mix({'spine':(.3,0,0),'chest':(.3,0,0),'head':(.4,0,0),'leg.R':(.3,0,0),'leg.L':(.3,0,0),'root@loc':(0,-.3,0)}),
    30:mix({'root':(1.45,0,0),'root@loc':(0,.3,-.6),'spine':(.2,0,0),'head':(.2,0,0),'upperarm.R':(-2.4,0,.4),'upperarm.L':(-2.4,0,-.4),'hatTip':(.6,0,0)})},loop=False)
RIG.animation_data.action=bpy.data.actions['idle']
for b in pb:b.rotation_euler=(0,0,0);b.location=(0,0,0)
# ---------- exportar ----------
os.makedirs(OUT,exist_ok=True);glb=os.path.join(OUT,'mago.glb')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=glb,export_format='GLB',export_yup=True,export_apply=False,export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_force_sampling=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(D,'mago.blend'))
open(os.path.join(OUT,'mago.js'),'w').write("window.MAGO_GLB='"+base64.b64encode(open(glb,'rb').read()).decode()+"';\n")
print('OK mago v2:',len(BODY.data.polygons),'faces,',len(bpy.data.actions),'acoes')
