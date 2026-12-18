# Eco do Grimório — gera o cenário em camadas (árvores, pedras, cristais...) e exporta models/cenario.glb + cenario.js
# Uso: blender --background --python cenario.py
# Cada peça é um vazio "P_<Nome>" com as malhas dentro. O jogo instancia as peças pelo mapa.
# Materiais começando com "Folha" balançam ao vento no jogo; "Cristal"/"Brilho" brilham.
import bpy, bmesh, math, os, random, base64
from mathutils import Vector
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','models')
bpy.ops.wm.read_factory_settings(use_empty=True)
col=bpy.context.scene.collection
def lin(h):
    h=h.lstrip('#');c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
MATS={}
def M(name,h,rough=.8,em=None,es=0):
    if name in MATS:return MATS[name]
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*lin(h),1);b.inputs['Roughness'].default_value=rough
    if em:b.inputs['Emission Color'].default_value=(*lin(em),1);b.inputs['Emission Strength'].default_value=es
    MATS[name]=m;return m
def empty(name,parent=None,loc=(0,0,0)):
    o=bpy.data.objects.new(name,None);col.objects.link(o);o.parent=parent;o.location=loc;return o
def obj(name,bm,mat,parent,loc=(0,0,0),rot=(0,0,0),scale=(1,1,1),smooth=True):
    me=bpy.data.meshes.new(name);bm.normal_update();bm.to_mesh(me);bm.free()
    o=bpy.data.objects.new(name,me);col.objects.link(o);me.materials.append(mat)
    o.parent=parent;o.location=loc;o.rotation_euler=rot;o.scale=scale
    for p in me.polygons:p.use_smooth=smooth
    return o
def lathe(name,prof,mat,parent,loc=(0,0,0),rot=(0,0,0),seg=12,fold=None,smooth=True,bend=None):
    bm=bmesh.new();rings=[]
    for (r,z) in prof:
        ring=[]
        for i in range(seg):
            th=2*math.pi*i/seg;rr=r+(fold(th,z) if fold else 0)
            x,y=rr*math.cos(th),rr*math.sin(th)
            if bend:dx,dy=bend(z);x+=dx;y+=dy
            ring.append(bm.verts.new((x,y,z)))
        rings.append(ring)
    for a,b in zip(rings,rings[1:]):
        for i in range(seg):
            j=(i+1)%seg;bm.faces.new((a[i],a[j],b[j],b[i]))
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return obj(name,bm,mat,parent,loc,rot,smooth=smooth)
def blob(name,mat,parent,loc,r,scale=(1,1,1),amp=.2,sub=2,seed=0,floor=None,smooth=True,rot=(0,0,0)):
    bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r)
    R=random.Random(seed);ph=[R.uniform(0,6.3) for _ in range(6)]
    for v in bm.verts:
        n=v.co.normalized()
        d=1+amp*(math.sin(n.x*3.1+ph[0])*math.sin(n.y*2.7+ph[1])*math.sin(n.z*3.3+ph[2])*1.6
                 +.6*math.sin(n.x*7+ph[3])*math.sin(n.y*6.5+ph[4])*math.sin(n.z*7.3+ph[5]))
        v.co=v.co*d
        if floor is not None and v.co.z<floor:v.co.z=floor+(v.co.z-floor)*.12
    return obj(name,bm,mat,parent,loc,rot,scale,smooth)
def cone(name,mat,parent,loc,r1,r2,h,seg=8,rot=(0,0,0),smooth=False):
    bm=bmesh.new();bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r1,radius2=r2,depth=h)
    bmesh.ops.translate(bm,verts=bm.verts,vec=(0,0,h/2))
    return obj(name,bm,mat,parent,loc,rot,smooth=smooth)

tronco=M('Tronco','#5b3b23',.95);raiz=M('TroncoEscuro','#3f2816',.95)
folha=M('FolhaEscura','#2c5f37');folha2=M('FolhaClara','#4c8a43');folha3=M('FolhaLuz','#7fb257')
pinho=M('FolhaPinho','#1f4a35');pinho2=M('FolhaPinhoClaro','#2f6544')
pedra=M('Pedra','#6f6a62',.9);pedra2=M('PedraClara','#8d877c',.9);musgo=M('Musgo','#4d7a3a',.95)
neve=M('Neve','#eef4ff',.6);junco=M('FolhaJunco','#5e7f45');taboa=M('Taboa','#6b4426')
cristal=M('Cristal','#8fd3ff',.2,'#8fd3ff',1.5);cristal2=M('Cristal2','#c9a4ff',.2,'#c9a4ff',1.5)
espinho=M('Espinho','#3a2142',.6);veia=M('Brilho','#ff6fd8',.3,'#ff6fd8',3)
cogu=M('Cogumelo','#d9574a',.6);cogu2=M('CogumeloPe','#f0e2c8',.7);ponto=M('CogumeloPonto','#fff6e0',.6)
X=[0]
def peca(nome):
    p=empty('P_'+nome,None,(X[0],0,0));X[0]+=7;return p

# --- Árvore frondosa: raízes, tronco curvo, galhos e copa em 3 camadas ---
def arvore(nome,seed,h=2.6):
    R=random.Random(seed);p=peca(nome)
    lathe(nome+'_Tronco',[(.42,0),(.33,.3),(.27,.9),(.24,h*.7),(.2,h)],tronco,p,seg=10,
          fold=lambda th,z:.03*math.sin(th*5+z*3),bend=lambda z:(.12*math.sin(z*.9),0))
    for i in range(5):
        a=i/5*6.28+R.uniform(-.3,.3)
        cone(nome+'_Raiz%d'%i,raiz,p,(math.cos(a)*.25,math.sin(a)*.25,0),.16,.02,.9,seg=6,rot=(math.sin(a)*1.25,-math.cos(a)*1.25,0)).rotation_euler=(-math.sin(a)*1.2,math.cos(a)*1.2,0)
    for i in range(2):
        a=R.uniform(0,6.28)
        cone(nome+'_Galho%d'%i,tronco,p,(0,0,h*.62+i*.3),.09,.03,1.2,seg=6,rot=(math.sin(a)*.9,-math.cos(a)*.9,0))
    k=0
    for (rr,z,cnt,mat,sp) in((1.25,h+.5,4,folha,.9),(1.0,h+1.2,4,folha2,.8),(.7,h+1.9,2,folha3,.45)):
        for i in range(cnt):
            a=i/cnt*6.28+R.uniform(0,1)
            blob(nome+'_Copa%d'%k,mat,p,(math.cos(a)*sp,math.sin(a)*sp,z+R.uniform(-.2,.2)),rr*R.uniform(.85,1.1),
                 scale=(1,1,.8),amp=.22,sub=1,seed=seed*10+k,smooth=False);k+=1
    blob(nome+'_CopaMeio',folha,p,(0,0,h+.9),1.3,scale=(1,1,.85),amp=.2,sub=1,seed=seed*10+99,smooth=False)
arvore('Arvore',1);arvore('Arvore2',2,2.2)

# --- Pinheiro: camadas de saia serrilhadas ---
def pinheiro(nome,seed,com_neve=False):
    R=random.Random(seed);p=peca(nome)
    lathe(nome+'_Tronco',[(.3,0),(.22,.5),(.16,2.5),(.05,4.6)],tronco,p,seg=8)
    for i,(z,r,h) in enumerate(((1.0,1.9,1.9),(1.9,1.55,1.7),(2.7,1.2,1.5),(3.4,.85,1.3),(4.0,.5,1.1))):
        m=pinho if i%2==0 else pinho2
        lathe(nome+'_Saia%d'%i,[(r,z),(r*.92,z+.15),(r*.35,z+h*.7),(0,z+h)],m,p,seg=11,
              fold=lambda th,zz,r=r,z=z:(.16*r*abs(math.sin(th*5.5)))*max(0,1-(zz-z)/1.2),smooth=False)
        if com_neve:
            lathe(nome+'_Neve%d'%i,[(r*.62+.09,z+h*.42),(r*.42+.08,z+h*.62),(0,z+h+.07)],neve,p,seg=11,
                  fold=lambda th,zz,r=r:.05*r*math.sin(th*5.5),smooth=False)
pinheiro('Pinheiro',3);pinheiro('PinheiroNeve',4,True)

# --- Pedras com camada de musgo ou neve ---
def rocha(nome,seed,topo=None,mat=pedra):
    p=peca(nome)
    blob(nome+'_Base',mat,p,(0,0,.5),1.2,scale=(1.2,1,.75),amp=.28,sub=2,seed=seed,floor=-.5,smooth=False)
    blob(nome+'_Lasca',pedra2,p,(.9,.4,.25),.55,scale=(1,.8,.7),amp=.3,sub=1,seed=seed+7,floor=-.3,smooth=False)
    if topo:blob(nome+'_Topo',topo,p,(0,0,1.0),1.0,scale=(1.15,.95,.32),amp=.25,sub=2,seed=seed+3,smooth=False)
rocha('Pedra',5,musgo);rocha('PedraNeve',6,neve,pedra2);rocha('Pedra2',8)

# --- Arbusto ---
def arbusto(nome,seed):
    R=random.Random(seed);p=peca(nome)
    for i in range(4):
        a=i/4*6.28+R.uniform(0,1)
        blob(nome+'_%d'%i,folha2 if i%2 else folha,p,(math.cos(a)*.45,math.sin(a)*.45,.45),.6*R.uniform(.8,1.1),scale=(1,1,.8),amp=.22,seed=seed+i)
    blob(nome+'_Topo',folha3,p,(0,0,.85),.45,amp=.2,seed=seed+9)
arbusto('Arbusto',11)

# --- Junco e taboas (pântano) ---
def juncal(nome,seed):
    R=random.Random(seed);p=peca(nome)
    blob(nome+'_Lama',musgo,p,(0,0,0),1.1,scale=(1.3,1.3,.12),amp=.2,sub=1,seed=seed,smooth=False)
    for i in range(9):
        a=R.uniform(0,6.28);r=R.uniform(0,.8);h=R.uniform(1.6,3.0);lx,ly=math.cos(a)*r,math.sin(a)*r
        dx,dy=R.uniform(-.5,.5),R.uniform(-.5,.5)
        lathe(nome+'_Folha%d'%i,[(.06,0),(.05,h*.5),(.01,h)],junco,p,loc=(lx,ly,0),seg=4,bend=lambda z,dx=dx,dy=dy,h=h:(dx*(z/h)**2,dy*(z/h)**2))
        if i%3==0:
            lathe(nome+'_Taboa%d'%i,[(.0,h*.62),(.09,h*.66),(.1,h*.82),(0,h*.86)],taboa,p,loc=(lx+dx*.38,ly+dy*.38,0),seg=6)
juncal('Junco',21)

# --- Cristais (ruínas) ---
def cristais(nome,seed,mats):
    R=random.Random(seed);p=peca(nome)
    blob(nome+'_Base',pedra,p,(0,0,.1),.9,scale=(1.2,1.2,.4),amp=.3,sub=1,seed=seed,smooth=False)
    for i in range(6):
        a=R.uniform(0,6.28);r=0 if i==0 else R.uniform(.3,.8);h=3.2 if i==0 else R.uniform(1.0,2.2);w=.38 if i==0 else R.uniform(.15,.28)
        lathe(nome+'_Prisma%d'%i,[(w*.8,0),(w,h*.75),(0,h)],mats[i%len(mats)],p,loc=(math.cos(a)*r,math.sin(a)*r,0),seg=6,
              smooth=False).rotation_euler=(R.uniform(-.35,.35) if i else 0,R.uniform(-.35,.35) if i else 0,R.uniform(0,6))
cristais('Cristal',31,[cristal,cristal2])

# --- Espinhos (fenda abissal) com veias que brilham ---
def espinhos(nome,seed):
    R=random.Random(seed);p=peca(nome)
    for i in range(4):
        a=R.uniform(0,6.28);r=0 if i==0 else R.uniform(.5,1.0);h=4.2 if i==0 else R.uniform(1.6,2.8);w=.6 if i==0 else R.uniform(.25,.4)
        tw=R.uniform(.4,.9)
        o=lathe(nome+'_Ponta%d'%i,[(w,0),(w*.7,h*.4),(w*.3,h*.8),(0,h)],espinho,p,loc=(math.cos(a)*r,math.sin(a)*r,0),seg=5,smooth=False,
                bend=lambda z,h=h,tw=tw:(tw*math.sin(z/h*2.2),0))
        o.rotation_euler=(0,0,a)
    for i in range(5):  # estilhaços que brilham na base
        a=R.uniform(0,6.28);r=R.uniform(.5,1.3);h=R.uniform(.35,.8)
        lathe(nome+'_Brilho%d'%i,[(.1,0),(.12,h*.6),(0,h)],veia,p,loc=(math.cos(a)*r,math.sin(a)*r,0),seg=5,smooth=False).rotation_euler=(R.uniform(-.5,.5),R.uniform(-.5,.5),0)
espinhos('Espinho',41)

# --- Cogumelos (enfeite do bosque) ---
def cogumelos(nome,seed):
    R=random.Random(seed);p=peca(nome)
    for i in range(3):
        a=R.uniform(0,6.28);r=0 if i==0 else R.uniform(.35,.6);s=2.2 if i==0 else R.uniform(1.0,1.5);x,y=math.cos(a)*r,math.sin(a)*r
        lathe(nome+'_Pe%d'%i,[(.09*s,0),(.07*s,.4*s),(.08*s,.55*s)],cogu2,p,loc=(x,y,0),seg=8)
        lathe(nome+'_Chapeu%d'%i,[(.05*s,.5*s),(.34*s,.52*s),(.3*s,.66*s),(.18*s,.76*s),(0,.8*s)],cogu,p,loc=(x,y,0),seg=12)
        for j in range(4):
            b=j/4*6.28+i
            blob(nome+'_Ponto%d_%d'%(i,j),ponto,p,(x+math.cos(b)*.2*s,y+math.sin(b)*.2*s,.7*s),.04*s,amp=0,sub=1)
cogumelos('Cogumelos',51)

# --- Tronco caído com musgo ---
def tronco_caido(nome,seed):
    p=peca(nome)
    lathe(nome+'_Tora',[(0,-1.6),(.42,-1.58),(.45,0),(.4,1.55),(0,1.6)],tronco,p,loc=(0,0,.38),rot=(0,math.pi/2,0),seg=10,
          fold=lambda th,z:.03*math.sin(th*7))
    blob(nome+'_Musgo',musgo,p,(.3,0,.72),.5,scale=(1.8,.8,.3),amp=.3,sub=1,seed=seed,smooth=False)
tronco_caido('TroncoCaido',61)

NP=len([o for o in bpy.data.objects if o.name.startswith('P_')])
bpy.ops.object.select_all(action='SELECT')
os.makedirs(OUT,exist_ok=True)
glb=os.path.join(OUT,'cenario.glb')
bpy.ops.export_scene.gltf(filepath=glb,export_format='GLB',export_apply=True,export_yup=True,use_selection=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(os.path.dirname(os.path.abspath(__file__)),'cenario.blend'))
open(os.path.join(OUT,'cenario.js'),'w').write("window.CENARIO_GLB='"+base64.b64encode(open(glb,'rb').read()).decode()+"';\n")
print('OK', NP,'pecas,',len([o for o in bpy.data.objects if o.type=='MESH']),'malhas')
