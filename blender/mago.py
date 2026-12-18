# Eco do Grimório — mago v4 (v3 arredondado por subdivisão + grimório no cinto + run/attack/dodge; v3 era facetado, a partir de contexto/referencias/mago_referencia_guilherme.png)
# v4.1: roupas em objetos separados (Corpo, SemCasaco, Casaco, Botas, Chapeu, Cajado, Orb) para o jogo vestir o Lio aos poucos; animações mira, cast_mao, nova, jump e fall.
# Uso: blender --background --python mago.py   (gera godot/assets/models/mago.glb e blender/mago.blend)
# Frente = -Y. +X = direita de quem olha. Nomes de materiais e ossos iguais aos que o jogo usa (applyLook/buildWizGLB).
import bpy, bmesh, math, os, random, base64
from mathutils import Vector as V, Matrix, Euler
D=os.path.dirname(os.path.abspath(__file__));OUT=os.path.join(D,'..','models')
random.seed(4);PI=math.pi;S=math.sin;C=math.cos
bpy.ops.wm.read_factory_settings(use_empty=True)
col=bpy.context.scene.collection;bpy.context.scene.render.fps=30
cl=lambda x,a=0,b=1:max(a,min(b,x))
def lin(h):
    h=h.lstrip('#');c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return [x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in c]
def M(name,h,rough=.8,em=0,metal=0):
    m=bpy.data.materials.new(name);m.use_nodes=True;b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*lin(h),1);b.inputs['Roughness'].default_value=rough;b.inputs['Metallic'].default_value=metal
    if em:b.inputs['Emission Color'].default_value=(*lin(h),1);b.inputs['Emission Strength'].default_value=em
    return m
ROBE=M('Robe','#3f57a6');COAT=M('CoatCloth','#ad2f38');COATD=M('CoatInner','#7a1f2b');COATB=M('CoatBlue','#3f57a6')
CT=M('CoatTrim','#e2ac3a',.5);CT2=M('CoatTrimDark','#bd8227',.6);CR=M('CoatRune','#ffe08a',.5)
HAT=M('HatCloth','#4560b4');HT=M('HatTrim','#e6b23e',.5)
SKIN=M('Skin','#f0ba96',.7);SKIN2=M('SkinDark','#e09a7c',.7);HAIR=M('Hair','#dfe2e3',.9);HAIR2=M('HairDark','#c3c9cf',.9)
EYE=M('Eye','#f4f4f2',.4);IRIS=M('Iris','#27407f',.3);LEATH=M('Leather','#6b4128',.8);GOLD=M('Gold','#e2ac3a',.45)
BOOT=M('BootLeather','#57382a',.8);WOOD=M('Wood','#80522f',.9);CLAW=M('StaffClaw','#80522f',.9);WRAP=M('StaffBand','#b79a72',.9)
STRAP=M('CoatStrap','#6b4128',.8);ORB=M('Orb','#ffdf9a',.2,.45);GLASS=M('PotionGlass','#9fd0e0',.2);LIQ=M('PotionGem','#ffd65a',.3,.8);PAPER=M('Paper','#e8d5a8',.9)
GRP=[None]   # v4.1: grupo de roupa da peça (None = decide pelo material)
def grupo(m):return GRP[0] or ('Casaco' if m.name.startswith('Coat') else 'Botas' if m.name.startswith('Boot') else 'Corpo')
PARTS=[];SUB=[True]   # v4: peças com SUB ficam arredondadas (subdivisão + sombreado suave)
GRUNE=M('GrimRune','#7fe9ff',.3,2.5);GCOVER=M('GrimCover','#5a2f6e',.7);GLOVE=M('GloveLeather','#7a4a2b',.8);GLOVET=M('GloveTrim','#e2ac3a',.5)
def obj(bm,mat,w,flat=True,fix=True):
    if fix:bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    me=bpy.data.meshes.new('m');bm.to_mesh(me);bm.free();o=bpy.data.objects.new('m',me);col.objects.link(o);me.materials.append(mat)
    for p in me.polygons:p.use_smooth=not flat
    o['sub']=SUB[0];o['grp']=grupo(mat);PARTS.append((o,w if callable(w) else (lambda co,b=w:{b:1})));return o
def subdiv(o):
    m=o.modifiers.new('s','SUBSURF');m.levels=1;m.render_levels=1;m.boundary_smooth='PRESERVE_CORNERS'
    e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());me=bpy.data.meshes.new_from_object(e);o.modifiers.clear();old=o.data;o.data=me;bpy.data.meshes.remove(old)
    for p in me.polygons:p.use_smooth=True
def loft(rings,mat,w,cap=True):
    bm=bmesh.new();R=[[bm.verts.new(p) for p in r] for r in rings];n=len(R[0])
    for a,b in zip(R,R[1:]):
        for i in range(n):bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    if cap:bm.faces.new(R[0]);bm.faces.new(R[-1])
    bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5);return obj(bm,mat,w)
def frames(pts):
    pts=[V(p) for p in pts];t=[(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized() for i in range(len(pts))]
    a=t[0].cross(V((0,1,0)) if abs(t[0].y)<.9 else V((1,0,0))).normalized();out=[]
    for p,k in zip(pts,t):
        a=(a-k*a.dot(k)).normalized();out.append((p,a,k.cross(a)))
    return out
def tube(pts,rs,mat,w,n=6,tw=0,cap=True):
    if not hasattr(rs,'__len__'):rs=[rs]*len(pts)
    return loft([[p+(a*C(2*PI*i/n+tw*k)+b*S(2*PI*i/n+tw*k))*r for i in range(n)] for k,((p,a,b),r) in enumerate(zip(frames(pts),rs))],mat,w,cap)
def lock(pts,ws,ds,out,mat,w):  # mecha facetada: seção de 6 lados, quina na frente
    rings=[];F=frames(pts)
    for (p,_,_),i,wd,dp in zip(F,range(99),ws,ds):
        t=(V(pts[min(i+1,len(pts)-1)])-V(pts[max(i-1,0)])).normalized();o=V(out);o=(o-t*o.dot(t)).normalized();s=t.cross(o)
        rings.append([p-s*wd,p-s*wd*.45+o*dp*.75,p+s*wd*.12+o*dp,p+s*wd*.6+o*dp*.6,p+s*wd,p-o*dp*.6])
    return loft(rings,mat,w)
def ell(loc,r,mat,w,seg=10,ring=7,rot=(0,0,0)):
    bm=bmesh.new();bmesh.ops.create_uvsphere(bm,u_segments=seg,v_segments=ring,radius=1)
    bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*r,1)),verts=bm.verts);return obj(bm,mat,w)
def box(loc,sc,mat,w,rot=(0,0,0)):
    bm=bmesh.new();bmesh.ops.create_cube(bm,size=1);bmesh.ops.transform(bm,matrix=Matrix.Translation(loc)@Euler(rot).to_matrix().to_4x4()@Matrix.Diagonal((*sc,1)),verts=bm.verts);return obj(bm,mat,w)
class Surf:  # superfície de revolução elíptica; th=-pi/2 é a frente
    def __init__(s,prof,sy=.82,fold=None,c=(0,0)):s.p=sorted(prof,key=lambda q:q[1]);s.sy=sy;s.f=fold;s.c=c
    def r(s,z):
        p=s.p
        if z<=p[0][1]:return p[0][0]
        for (r0,z0),(r1,z1) in zip(p,p[1:]):
            if z<=z1:return r0+(r1-r0)*(z-z0)/(z1-z0)
        return p[-1][0]
    def pt(s,th,z,o=0):
        r=s.r(z)+(s.f(th,z) if s.f else 0)+o;return V((s.c[0]+r*C(th),s.c[1]+r*s.sy*S(th),z))
    def fx(s,x,z):return -PI/2+math.asin(cl(x/s.r(z),-1,1))   # ângulo na frente para um x dado
def patch(sf,u0,u1,zs,nu,off,mat,w,th=.02,inner=None,zf=None):
    g=lambda o:[[sf.pt(u0(z)+(u1(z)-u0(z))*i/nu,zf(i/nu,z) if zf else z,o) for i in range(nu+1)] for z in zs]
    A,B=g(off),g(off-th);bm=bmesh.new();a=[[bm.verts.new(p) for p in r] for r in A];b=[[bm.verts.new(p) for p in r] for r in B];m=len(zs)-1
    for j in range(m):
        for i in range(nu):
            bm.faces.new((a[j][i],a[j][i+1],a[j+1][i+1],a[j+1][i]));f=bm.faces.new((b[j][i],b[j+1][i],b[j+1][i+1],b[j][i+1]))
            if inner:f.material_index=1
    for j in range(m):bm.faces.new((a[j][0],a[j+1][0],b[j+1][0],b[j][0]));bm.faces.new((a[j][nu],b[j][nu],b[j+1][nu],a[j+1][nu]))
    for i in range(nu):bm.faces.new((a[0][i],b[0][i],b[0][i+1],a[0][i+1]));bm.faces.new((a[m][i],a[m][i+1],b[m][i+1],b[m][i]))
    o=obj(bm,mat,w)
    if inner:o.data.materials.append(inner)
    return o
def lines(segs,r,mat,w):
    SUB[0]=False
    for s in segs:tube(s,r,mat,w,4)
    SUB[0]=True
# ---------- esqueleto ----------
arm=bpy.data.armatures.new('Rig');RIG=bpy.data.objects.new('Wizard',arm);col.objects.link(RIG)
bpy.context.view_layer.objects.active=RIG;bpy.ops.object.mode_set(mode='EDIT')
B={}
def bone(n,h,t,p=None):
    b=arm.edit_bones.new(n);b.head=h;b.tail=t
    if p:b.parent=arm.edit_bones[p]
    B[n]=(V(h),V(t))
SH={'R':V((.4,.02,1.53)),'L':V((-.4,.02,1.53))};EL={'R':V((.62,.0,1.3)),'L':V((-.6,.0,1.28))};WR={'R':V((.53,-.36,1.2)),'L':V((-.72,-.14,1.0))}
GRIP=V((.46,-.5,1.22));AX=V((.34,.14,1.2)).normalized()
st=lambda z:GRIP+AX*((z-GRIP.z)/AX.z)   # ponto do cajado na altura z
bone('root',(0,0,0),(0,0,.3));bone('hips',(0,0,.95),(0,0,1.15),'root');bone('spine',(0,0,1.15),(0,0,1.4),'hips');bone('chest',(0,0,1.4),(0,0,1.72),'spine')
bone('neck',(0,0,1.72),(0,0,1.82),'chest');bone('head',(0,0,1.82),(0,0,2.2),'neck');bone('hat',(0,0,2.14),(0,0,2.55),'head');bone('hatTip',(0,.02,2.55),(0,.12,2.85),'hat')
bone('beard',(0,-.25,1.84),(0,-.46,1.2),'head')
for n,s in(('R',1),('L',-1)):
    bone('upperarm.'+n,SH[n],EL[n],'chest');bone('forearm.'+n,EL[n],WR[n],'upperarm.'+n);bone('hand.'+n,WR[n],WR[n]+(WR[n]-EL[n]).normalized()*.16,'forearm.'+n)
    bone('leg.'+n,(s*.17,0,.95),(s*.17,0,.08),'hips')
bone('staff',GRIP,GRIP+AX*.4,'hand.R');bone('orb',st(2.3),st(2.5),'staff')
bone('cape1',(0,.34,1.66),(0,.46,1.0),'chest');bone('cape2',(0,.46,1.0),(0,.58,.15),'cape1')
bpy.ops.object.mode_set(mode='OBJECT')
# ---------- túnica ----------
def wbody(co):
    z=co.z
    if z>1.4:k=cl((z-1.4)/.15);return {'chest':k,'spine':1-k}
    if z>.95:k=cl((z-.95)/.3);return {'spine':k,'hips':1-k}
    k=cl((.95-z)/.6)*cl(abs(co.x)/.3)*.85;return {'hips':1-k,'leg.R' if co.x>0 else 'leg.L':k}
full=(lambda z:0),(lambda z:2*PI)
RS=Surf([(.53,.07),(.5,.25),(.44,.65),(.36,1.02),(.36,1.14),(.41,1.35),(.42,1.52),(.3,1.68),(.15,1.8)],fold=lambda t,z:.022*C(t*12)*cl((1-z)/.5))
N=24
loft([[RS.pt(2*PI*i/N,z) for i in range(N)] for z in(.07,.25,.65,1.02,1.14,1.35,1.52,1.68,1.8)],ROBE,wbody)
# cinto, fivela, tira inclinada, poção e pergaminho
for z0,h,t,m in((1.05,.09,0,LEATH),):
    patch(RS,*full,(z0,z0+h),24,.035,m,'hips',.05)
bx=RS.pt(-PI/2,1.095,.05).y
for x,z,w,h in((0,.055,.17,.025),(0,-.055,.17,.025),(-.075,0,.025,.13),(.075,0,.025,.13)):box((x,bx-.01,1.095+z),(w,.035,h),GOLD,'hips')
patch(RS,*full,(0,1),24,.05,LEATH,'hips',.03,zf=lambda i,z:.98+.06*C(i*2*PI+.6)+z*.055)
p=RS.pt(RS.fx(-.2,.92),.92,.2)   # poção
ell(p,(.062,.062,.07),GLASS,'hips',8,6);ell(p-V((0,.012,.018)),(.058,.058,.045),LIQ,'hips',8,5);tube([p+V((0,0,.05)),p+V((0,0,.11))],.024,GLASS,'hips',6);tube([p+V((0,0,.1)),p+V((0,0,.145))],.03,LEATH,'hips',6)
q=RS.pt(RS.fx(.17,.95),.95,.19);tube([q+V((-.06,0,-.05)),q+V((.06,0,.05))],.04,PAPER,'hips',7);tube([q+V((-.012,0,-.01)),q+V((.012,0,.01))],.045,LEATH,'hips',7)
# tabardo
def tab(hw,z0,tip,off,m):
    zs=(tip,tip+.14,.5,.75,z0);W=lambda z:hw*(cl((z-tip)/.14)*.999+.001);patch(RS,lambda z:RS.fx(-W(z),z),lambda z:RS.fx(W(z),z),zs,2,off,m,wbody,.02)
tab(.165,1.04,.2,.045,CT);tab(.137,1.04,.235,.055,COATB)
F=lambda x,z,o:RS.pt(RS.fx(x,z),z,o)
for s in(-1,1):lines([[F(s*(.085+.02*(i%2)),.95-i*.05,.062) for i in range(11)]],.0065,CR,wbody)
lines([[F(-.05,.42,.062),F(0,.36,.062),F(.05,.42,.062)],[F(0,.5,.062),F(0,.36,.062)]],.0065,CR,wbody)
# ---------- casaco vermelho aberto ----------
GRP[0]='Casaco'
CS=Surf([(.68,.1),(.62,.4),(.53,.8),(.45,1.12),(.46,1.35),(.48,1.55),(.4,1.68),(.22,1.8)],sy=.84,fold=lambda t,z:.02*C(t*14)*cl((1.2-z)/.6))
def wcoat(co):
    w=wbody(co);back=cl((co.y-.05)/.4)*cl((1.45-co.z)/.4)*.8
    if back>0:
        c2=cl((1.05-co.z)/.6);w={k:v*(1-back) for k,v in w.items()};w['cape1']=back*(1-c2);w['cape2']=back*c2
    return w
xo=lambda z:.15+.05*cl((1-z)/.9);Z=(.1,.25,.45,.65,.85,1.02,1.12,1.25,1.4,1.55,1.66,1.74)
e0=lambda d:(lambda z:CS.fx(xo(z)+d,z));e1=lambda d:(lambda z:-PI-CS.fx(xo(z)+d,z)+0*z)
R0=lambda z:CS.fx(xo(z),z);R1=lambda z:2*PI-PI-CS.fx(xo(z),z)   # volta por trás até o lado esquerdo
patch(CS,R0,R1,Z,30,.03,COAT,wcoat,.03,COATD)
patch(CS,R0,R1,(.075,.165),30,.045,CT,wcoat,.06)
def side(s,x0,x1,z):a,b=CS.fx(s*(xo(z)+x0),z),CS.fx(s*(xo(z)+x1),z);return (a,b) if a<b else (b,a)
for s in(-1,1):   # faixa dourada com runas
    for x0,x1,o,m in((-.012,.135,.05,CT2),(-.018,.014,.062,CT),(.112,.143,.062,CT)):
        patch(CS,lambda z:side(s,x0,x1,z)[0],lambda z:side(s,x0,x1,z)[1],Z,1,o,m,wcoat,.035)
    G=lambda x,z:CS.pt(CS.fx(s*(xo(z)+.063+x),z),z,.056)
    for k in range(11):
        z=.25+k*.125;a=.026;b=.042
        if k%3==0:L=[[G(-a,z),G(0,z+b),G(a,z),G(0,z-b),G(-a,z)]]
        elif k%3==1:L=[[G(-a,z+b),G(a,z-b)],[G(a,z+b),G(-a,z-b)]]
        else:L=[[G(0,z+b),G(0,z-b)],[G(-a,z+.015),G(0,z-.012),G(a,z+.015)]]
        lines(L,.0065,CR,wcoat)
# v4: o Grimório que ecoa, preso ao cinto por corrente (lado esquerdo, -X), e bolsa de couro (lado +X)
def acessorios(SF):
    th=-PI/2-.95;nb=V((C(th),S(th)*.84,0)).normalized();tb=V((-nb.y,nb.x,0));gc=SF.pt(th,.82,.1)
    rz=math.atan2(nb.y,nb.x);SUB[0]=False
    box(gc,(.07,.19,.25),PAPER,'hips',(0,.08,rz))
    for k in(-1,1):box(gc+nb*k*.042,(.022,.205,.265),GCOVER,'hips',(0,.08,rz))
    box(gc-tb*.1,(.1,.018,.265),GCOVER,'hips',(0,.08,rz))
    for a_ in(-1,1):
        for b_ in(-1,1):box(gc+nb*.05+tb*a_*.09+V((0,0,b_*.115)),(.012,.04,.04),GOLD,'hips',(0,.08,rz))
    fc=gc+nb*.056
    lines([[fc+V((0,0,.07)),fc+tb*.055,fc-V((0,0,.07)),fc-tb*.055,fc+V((0,0,.07))],[fc+V((0,0,.035)),fc-V((0,0,.035))],[fc+tb*.03,fc-tb*.03]],.007,GRUNE,'hips')
    SUB[0]=True
    for i in range(6):   # corrente
        t=i/5;p0=SF.pt(th+.12,1.1,.05).lerp(gc+V((0,0,.13))+nb*.02,t)+V((0,0,-.025*S(t*PI)))
        ell(p0,(.016,.016,.022),GOLD,'hips',6,4,(0,0,rz+(PI/2 if i%2 else 0)))
    pc=SF.pt(-PI/2+.95,.86,.1)
    ell(pc,(.085,.06,.095),LEATH,'hips',10,7);ell(pc+V((0,0,.06))+V((C(.35),S(.35),0))*.012,(.09,.065,.04),STRAP,'hips',10,5);ell(pc+V((C(.35),S(.35)*.82,0))*.065+V((0,0,.03)),(.018,.012,.018),GOLD,'hips',6,4)
acessorios(CS);GRP[0]='SemCasaco';acessorios(RS);GRP[0]='Casaco'
# capa das costas
KS=Surf([(.8,.1),(.72,.45),(.62,.85),(.53,1.2),(.48,1.5),(.4,1.68)],sy=.8,fold=lambda t,z:.025*C(t*13)*cl((1.5-z)/.8),c=(0,.06))
def wcape(co):
    if co.z>1.2:k=cl((1.66-co.z)/.4);return {'chest':1-k,'cape1':k}
    k=cl((1.2-co.z)/.5);return {'cape1':1-k,'cape2':k}
KZ=(.1,.3,.55,.8,1.05,1.3,1.5,1.66);k0=lambda z:.12+.3*cl((z-.1)/1.5);k1=lambda z:PI-k0(z)
patch(KS,k0,k1,KZ,14,.03,COAT,wcape,.025,COATD);patch(KS,k0,k1,(.07,.17),14,.042,CT,wcape,.05)
patch(KS,lambda z:k0(z)-.02,lambda z:k0(z)+.075,KZ,1,.045,CT,wcape,.05);patch(KS,lambda z:k1(z)-.075,lambda z:k1(z)+.02,KZ,1,.045,CT,wcape,.05)
KF=lambda t,z,o:KS.pt(PI/2+t,z,o)
tubez=[KF(-.75+i*.1875,1.5-.14*C((-.75+i*.1875)*1.9),.045) for i in range(9)];tube(tubez,.011,CT2,'chest',5)
for t in(-.5,0,.5):
    c=KF(t,1.5-.14*C(t*1.9),.05);bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=0 or 1,radius=1);bmesh.ops.transform(bm,matrix=Matrix.Translation(c)@Matrix.Diagonal((.055,.03,.038,1)),verts=bm.verts);obj(bm,CT,'chest')
# gola drapeada, ombreiras azuis e broches
def sheet(f,us,ks,off,mat,w,th):   # folha f(u,k,afastamento) com espessura
    bm=bmesh.new();a,b=[[[bm.verts.new(f(u,k,o)) for u in us] for k in ks] for o in(off,off-th)];m,n=len(ks)-1,len(us)-1
    for j in range(m):
        for i in range(n):bm.faces.new((a[j][i],a[j][i+1],a[j+1][i+1],a[j+1][i]));bm.faces.new((b[j][i],b[j+1][i],b[j+1][i+1],b[j][i+1]))
        bm.faces.new((a[j][0],a[j+1][0],b[j+1][0],b[j][0]));bm.faces.new((a[j][n],b[j][n],b[j+1][n],a[j+1][n]))
    for i in range(n):bm.faces.new((a[0][i],b[0][i],b[0][i+1],a[0][i+1]));bm.faces.new((a[m][i],a[m][i+1],b[m][i+1],b[m][i]))
    return obj(bm,mat,w)
def gola(u,k,o):   # k=0 pescoço, k=1 borda; borda desce nos broches e nas costas, sobe nos ombros
    t=-PI/2+.5+u*(2*PI-1.0);sd=abs(C(t))**1.3;fr=cl(-S(t));n=V((.19*C(t),.02+.19*S(t)*(1-.1*fr),1.86-.07*fr))
    R=.44+.11*sd;e=V((R*C(t),R*.86*S(t),1.5+.12*sd));q=n.lerp(e,k)+V((0,0,.055*S(k*PI)*(.6+.6*sd)));d=V((C(t)*.6,S(t)*.75,.65)).normalized()
    return q+d*(o+.012*C(u*2*PI*11+k*1.2)*S(min(1,k*1.1)*PI*.8))
US=[i/34 for i in range(35)]
sheet(gola,US,(0,.2,.42,.65,.85,1),.035,COAT,'chest',.05);sheet(gola,US,(.89,1.01),.047,CT,'chest',.07)
for n,s in(('R',1),('L',-1)):
    AS=lambda t,k:V((s*(.3+.33*k),.02+C(t)*(.2+.05*k),1.72-.2*k*k-.02*k+S(t)*(.02+.13*(1-k*.3))-.04))
    def wsh(co,n=n):k=cl((abs(co.x)-.42)/.25)*.55;return {'chest':1-k,'upperarm.'+n:k}
    def cap(k0,k1,grow,m,thick=.02):
        bm=bmesh.new();rows=[]
        for g in(grow,grow-thick):
            rows.append([[bm.verts.new(V((s*(.26+.37*k),.0+C(t)*(.2+.045*k+g),1.53-.17*k*k+S(t)*(.125+.03*k+g))) ) for t in [(-.08+1.16*i/8)*PI for i in range(9)]] for k in(k0,(k0+k1)/2,k1)])
        a,b=rows
        for j in range(2):
            for i in range(8):bm.faces.new((a[j][i],a[j][i+1],a[j+1][i+1],a[j+1][i]));bm.faces.new((b[j][i],b[j+1][i],b[j+1][i+1],b[j][i+1]))
        for j in(0,2):
            for i in range(8):bm.faces.new((a[j][i],b[j][i],b[j][i+1],a[j][i+1]))
        for i in(0,8):
            for j in range(2):bm.faces.new((a[j][i],a[j+1][i],b[j+1][i],b[j][i]))
        obj(bm,m,wsh)
    cap(0,.95,.03,COATB);cap(.86,1.02,.045,CT,.045)
    cq=lambda t,k,g=.04:V((s*(.26+.37*k),C(t)*(.2+.045*k+g),1.53-.17*k*k+S(t)*(.125+.03*k+g)))
    lines([[cq(PI*(.95-.06*i),.55+.16*S(i*1.5)) for i in range(8)]],.008,CR,wsh)
    c=CS.pt(CS.fx(s*.235,1.53),1.53,.12);tube([c,c+V((0,-.035,0))],[.07,.062],CT,'chest',8);tube([c+V((0,-.03,0)),c+V((0,-.055,0))],[.042,.03],HT,'chest',8)
    lines([[c+V((-s*.02,.02,-.05)),V((s*.1,-.42,1.4)),V((s*.02,-.4,1.3))]],.022,STRAP,'chest')
GRP[0]=None
# ---------- braços ----------
for n,s in(('R',1),('L',-1)):
    a,e,w=SH[n],EL[n],WR[n]
    def warm(co,a=a,e=e,w=w,n=n):
        d=(w-e).normalized()-(a-e).normalized();t=cl((co-e).dot(d.normalized())/.16*.5+.5);return {'upperarm.'+n:1-t,'forearm.'+n:t}
    u=(w-e).normalized();P=[a+V((-s*.08,0,.02)),a,(a+e)/2,e+(a-e)*.15,e+u*.07,e+u*.2,w-u*.05]
    tube(P,[.1,.135,.145,.14,.15,.175,.2],ROBE,warm,10,cap=False)
    fa='forearm.'+n;tube([w-u*.17,w-u*.02],[.193,.232],COAT,fa,10,cap=False);tube([w-u*.03,w-u*.12],[.222,.07],COATD,fa,10)
    for d,r in((-.18,.205),(-.015,.238)):tube([w+u*(d-.018),w+u*(d+.018)],[r-.004,r+.006],CT,fa,10,cap=False)
    fr=frames([w-u*.12,w-u*.06]);lines([[fr[0][0]+u*(.028+.026*(i%2))+(fr[0][1]*C(i*PI/10)+fr[0][2]*S(i*PI/10))*(.216 if i%2 else .212) for i in range(21)]],.007,CR,fa)
    H='hand.'+n;k0h=len(PARTS);tube([w-u*.12,w+u*.04],[.055,.05],SKIN,H,7)
    if n=='L':
        h=w+u*.1;f=V((.15,-.25,-.95)).normalized();sd=V((.35,-.9,.3));sd=(sd-f*sd.dot(f)).normalized();lock([w,h,h+f*.05],[.045,.07,.06],[.035,.04,.035],u.cross(sd),SKIN,H)
        for k in range(4):b=h+f*.04+sd*(.05-.033*k);L=(.1,.12,.115,.09)[k];tube([b,b+f*L*.55+V((.008,0,0)),b+f*L+V((.03,0,0))],[.025,.024,.016],SKIN,H,6)
        b=h+sd*.055;tube([b-f*.04,b+sd*.035+f*.02,b+sd*.04+f*.075],[.026,.023,.014],SKIN,H,5)
        b=h+f*.065+sd*.017;tube([b-f*.01,b+f*.01],.026,M('RingGold','#e2ac3a',.4),H,6)
    if n=='L':
        for o,_ in PARTS[k0h:]:
            for v in o.data.vertices:v.co=w+(v.co-w)*1.3
    else:
        x=AX.cross(V((0,-1,0))).normalized();y=AX.cross(x)
        bk=(w-GRIP);bk=(bk-AX*bk.dot(AX)).normalized();b1=AX.cross(bk);b1=b1 if b1.y<0 else -b1
        g=lambda t,r,h:GRIP+AX*h+(bk*C(t*PI)+b1*S(t*PI))*r
        for k in range(4):   # quatro dedos em blocos, fechados no cajado
            h=.078-.051*k;e=(.0,.012,.008,-.006)[k];tube([g(.02,.085,h),g(.3,.092+e,h),g(.62,.085+e,h),g(.95,.074,h),g(1.2,.062,h)],[.03,.033,.032,.029,.02],SKIN,H,6)
        lock([GRIP+bk*.07-AX*.105,GRIP+bk*.085-AX*.04,GRIP+bk*.085+AX*.05,GRIP+bk*.07+AX*.11],[.06,.078,.078,.055],[.04,.055,.055,.04],bk,SKIN,H)
        tube([w-u*.02,GRIP+bk*.1],[.058,.068],SKIN,H,7);tube([g(0,.08,.1),g(.28,.09,.128),g(.6,.08,.122),g(.8,.07,.11)],[.034,.034,.029,.018],SKIN,H,6)
    GRP[0]='Luvas'   # luva = a própria mão, um pouco maior, com punho e debrum dourado
    for o,_ in PARTS[k0h:]:
        if o.data.materials[0]!=SKIN:continue
        bm=bmesh.new();bm.from_mesh(o.data);bm.normal_update()
        for v,nn in [(v,v.normal.copy()) for v in bm.verts]:v.co+=nn*.013
        obj(bm,GLOVE,H)
    k=1.3 if n=='L' else 1
    tube([w-u*.13*k,w-u*.02*k,w+u*.03*k],[.085*k,.078*k,.066*k],GLOVE,H,8);tube([w-u*.14*k,w-u*.115*k],[.092*k,.092*k],GLOVET,H,8)
    GRP[0]=None
# ---------- botas e pés ----------
for n,s in(('R',1),('L',-1)):
    for g,m in((0,SKIN2),(.018,BOOT)):loft([[V((s*.19+x*(wd+g),y,z)) for x,z in((-1,0),(1,0),(.85,h+g),(-.85,h+g))] for y,wd,h in((.12+g,.06,.12),(-.05,.085,.16),(-.28,.09,.1),(-.4-g,.055,.05))],m,'leg.'+n)
# ---------- cabeça ----------
HC=V((0,0,2.02));P=lambda x,y,z:HC+V((x,y,z));hd='head'
tube([P(0,.02,-.32),P(0,.0,-.15)],[.12,.12],SKIN,'neck',8)
HR=[(-.27,.1,.1,-.06),(-.2,.17,.185,-.035),(-.08,.215,.225,-.01),(.03,.228,.235,0),(.12,.232,.24,.0),(.2,.2,.21,.01),(.26,.13,.14,.01),(.29,.05,.05,.01)]
loft([[P(rx*C(2*PI*(i+.5)/14),cy+ry*S(2*PI*(i+.5)/14),z) for i in range(14)] for z,rx,ry,cy in HR],SKIN,hd)
lock([P(-.15,-.185,.075),P(-.06,-.225,.07),P(0,-.232,.06),P(.06,-.225,.07),P(.15,-.185,.075)],[.03,.035,.03,.035,.03],[.02,.035,.03,.035,.02],(0,-1,0),SKIN,hd)   # testa
loft([[P(-a,y0,z),P(0,y1,z),P(a,y0,z),P(0,-.15,z)] for z,a,y0,y1 in((.07,.026,-.225,-.255),(0,.042,-.225,-.305),(-.055,.07,-.215,-.355),(-.09,.05,-.215,-.325))],SKIN2,hd)   # nariz
for s in(-1,1):
    ell(P(s*.093,-.203,.018),(.046,.032,.03),EYE,hd,10,7);ell(P(s*.09,-.232,.018),(.023,.012,.024),IRIS,hd,8,6)
    lock([P(s*.035,-.222,.037),P(s*.093,-.236,.049),P(s*.145,-.192,.034)],[.015,.018,.013],[.014,.016,.012],(0,-1,0),SKIN,hd)  # pálpebra
    lock([P(s*.045,-.205,-.015),P(s*.095,-.213,-.022),P(s*.145,-.18,-.01)],[.012,.013,.01],[.012,.014,.01],(0,-1,0),SKIN2,hd)
    lock([P(s*.03,-.245,.075),P(s*.085,-.257,.1),P(s*.14,-.225,.115),P(s*.185,-.17,.09)],[.018,.027,.025,.006],[.02,.026,.024,.008],(0,-1,.2),HAIR,hd)  # sobrancelha
    ell(P(s*.235,.0,.01),(.026,.045,.065),SKIN2,hd,7,6,(0,s*.2,0))
def whair(co):k=cl((co.z-1.62)/.28);return {'head':k,'chest':1-k}
for j in range(11):   # cabelo: ferradura atrás das orelhas
    t=PI/2+(j-5)/5*1.5;R=.225;x,y=C(t),S(t);L=.5+.07*S(j*2.1)-.05*abs(j-5)/5;m=HAIR2 if j%3==1 else HAIR
    lock([P(x*R*.96,y*R,.115),P(x*(R+.035),y*(R+.035)+.01,-.02),P(x*(R+.08),y*(R+.1)+.03,-.2),P(x*(R+.1),y*(R+.2)+.04,-.36),P(x*(R+.07),y*(R+.23)+.05,-.08-L)],[.035,.078,.095,.075,.006],[.018,.04,.045,.035,.005],(x,y,0),m,whair)
for s in(-1,1):
    for x,y,zb,wd in((.215,-.06,-.3,.045),(.2,-.12,-.2,.04)):lock([P(s*(x-.005),y+.02,.05),P(s*(x+.02),y,-.08),P(s*(x+.015),y-.02,-.18),P(s*x,y-.03,zb)],[.02,wd,wd*.8,.005],[.015,.03,.03,.005],(s,-.4,0),HAIR2,hd)
def wbeard(co):k=cl((1.9-co.z)/.35);return {'head':1-k,'beard':k}
BP=lambda x,z:V((x,(-.2-.27*cl((1.92-z)/.22)**.8+.02*cl((1.4-z)/.4))+abs(x)*.55,z))   # superfície da barba
lock([BP(0,1.86)+V((0,.05,0)),BP(0,1.76),BP(0,1.6),BP(0,1.4),BP(0,1.2),BP(0,1.03)],[.17,.2,.185,.14,.08,.01],[.05,.07,.075,.065,.045,.01],(0,-1,0),HAIR,wbeard)
for k,(x0,x1,z0,z1,wd) in enumerate(((-.17,-.15,1.9,1.45,.055),(.17,.15,1.9,1.42,.055),(-.12,-.11,1.88,1.28,.06),(.12,.105,1.88,1.3,.06),(-.065,-.06,1.86,1.12,.058),(.07,.045,1.86,1.1,.058),(0,0,1.85,.97,.06),(-.19,-.2,1.94,1.6,.045),(.19,.2,1.94,1.6,.045))):
    q=[BP(x0+(x1-x0)*t,z0+(z1-z0)*t)+V((.012*S(k*2+t*5),-.05-.014*(k%3),0)) for t in(0,.22,.5,.78,1)];lock(q,[wd*.6,wd,wd*.95,wd*.6,.004],[.03,.045,.045,.03,.004],(.35*(-1)**k*.5,-1,0),HAIR2 if k in(2,5,7) else HAIR,wbeard)
for s in(-1,1):   # bigode
    lock([P(s*.004,-.33,-.11),P(s*.07,-.37,-.12),P(s*.16,-.36,-.165),P(s*.25,-.32,-.245),P(s*.32,-.28,-.36)],[.03,.058,.062,.042,.004],[.05,.08,.08,.05,.004],(0,-1,.25),HAIR,hd)
lock([P(-.045,-.25,-.15),P(0,-.262,-.153),P(.045,-.25,-.15)],[.008,.014,.008],[.01,.014,.01],(0,-1,0),SKIN2,hd)
# ---------- chapéu ----------
GRP[0]='Chapeu'
HZ=2.125
HP=[(.0,.262,0,0),(.1,.255,0,0),(.26,.215,0,.005),(.42,.168,.004,.012),(.54,.122,.018,.02),(.62,.085,.045,.03),(.675,.052,.09,.04),(.69,.02,.135,.045)]
def hp(th,z,o=0):
    for (z0,r0,x0,y0),(z1,r1,x1,y1) in zip(HP,HP[1:]):
        if z<=z1:k=(z-z0)/(z1-z0);r=r0+(r1-r0)*k+o;return V((x0+(x1-x0)*k+r*C(th),y0+(y1-y0)*k+r*S(th),HZ+z))
def whe(co):k=cl((co.z-HZ-.42)/.16);return {'hat':1-k,'hatTip':k}
n=12;loft([[hp(2*PI*i/n+.13,z) for i in range(n)] for z,_,_,_ in HP],HAT,whe)
def disk(r0,r1,z0,z1,th,m,dr=.018):
    n=20;f=lambda r,i,z:V((r*C(2*PI*i/n),r*S(2*PI*i/n),HZ+z+(dr*C(4*PI*i/n+.5)*(r/.62)**2)));loft([[f(r0,i,z0+th) for i in range(n)],[f((r0+r1)/2,i,(z0+z1)/2+th*.9) for i in range(n)],[f(r1,i,z1+th*.5) for i in range(n)],[f(r1,i,z1-th*.5) for i in range(n)],[f((r0+r1)/2,i,(z0+z1)/2-th*.2) for i in range(n)],[f(r0,i,z0-th*.2) for i in range(n)]],m,'hat',False)
disk(.2,.71,.045,-.035,.035,HAT);disk(.7,.728,-.034,-.038,.026,HT)
loft([[V((r*C(2*PI*i/n+.13),r*S(2*PI*i/n+.13),HZ+z)) for i in range(n)] for r,z in((.25,.02),(.288,.025),(.28,.115),(.24,.12))],HT,'hat')
def star(th,z,r):
    c=hp(th,z,.012);u=(hp(th+.05,z,.012)-hp(th-.05,z,.012)).normalized();v=(hp(th,z+.02,.012)-hp(th,z-.02,.012)).normalized();nn=u.cross(v)
    bm=bmesh.new();ring=[bm.verts.new(c+(u*S(i*PI/5)+v*C(i*PI/5))*(r if i%2==0 else r*.42)) for i in range(10)];t=bm.verts.new(c+nn*.012)
    for i in range(10):bm.faces.new((ring[i],ring[(i+1)%10],t))
    bm.normal_update()
    if sum((f.normal.dot(nn) for f in bm.faces))<0:bmesh.ops.reverse_faces(bm,faces=bm.faces)
    SUB[0]=False;obj(bm,HT,whe,fix=False);SUB[0]=True
for base in(-PI/2-.1,PI/2+.1,PI-.0):   # constelações
    con=[(-.42,.17),(-.3,.25),(-.5,.36),(-.36,.47)],[(.02,.22),(.3,.19),(.45,.27),(.2,.34),(.12,.4),(.34,.43),(.22,.52)]
    for c in con:
        c=[(base+t*(1 if z<.4 else 1.25),z) for t,z in c]
        for t,z in c:star(t,z,.019)
        for (t0,z0),(t1,z1) in zip(c,c[1:]):lines([[hp(t0+(t1-t0)*i/4,z0+(z1-z0)*i/4,.004) for i in range(5)]],.0022,HT,whe)
# ---------- cajado ----------
GRP[0]='Cajado'
sx=AX.cross(V((0,1,0))).normalized();sy=AX.cross(sx)
def wood(ph,amp,r0,r1,z0,z1,n=15,fr=5.2,m=WOOD):
    q=[];rs=[]
    for i in range(n):t=i/(n-1);z=z0+(z1-z0)*t;a=ph+fr*t*PI;q.append(st(z)+(sx*C(a)+sy*S(a))*amp*(.35+.65*t));rs.append(r0+(r1-r0)*t)
    return tube(q,rs,m,'staff',6)
wood(0,.012,.03,.036,-.02,1.55,12,2.2);wood(0,.026,.03,.032,1.45,2.06);wood(PI,.026,.028,.032,1.4,2.06)
wood(0,.006,.047,.047,1.04,1.42,8,1,WRAP)
for i in range(5):z=1.08+i*.075;tube([st(z)+(sx*C(a)+sy*S(a))*.048+AX*.008*a for a in [j*PI/4 for j in range(9)]],.006,LEATH,'staff',4)
OC=st(2.3)
for a,h in((.3,.12),(2.6,.07),(4.4,.09)):d=sx*C(a)+sy*S(a);tube([st(2.02)+d*.015,st(2.1)+d*.04,st(2.1+h)+d*.06],[.032,.024,.004],WOOD,'staff',5)
for k in range(5):   # galhos abraçando o cristal
    a=k*2*PI/5+.3;d=sx*C(a)+sy*S(a);e=AX.cross(d);h=(1,.8,1.15,.75,.95)[k]
    tube([OC-AX*.3+d*.015,OC-AX*.21+d*.09,OC-AX*.1+d*.17+e*.02,OC+AX*.05+d*.185+e*.06,OC+AX*(.05+.12*h)+d*.135+e*.1,OC+AX*(.05+.19*h)+d*.05+e*.1],[.042,.04,.037,.031,.022,.004],CLAW,'staff',5)
bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=1,radius=1)
q=V((0,0,1)).rotation_difference(AX).to_matrix().to_4x4();bmesh.ops.transform(bm,matrix=Matrix.Translation(OC)@q@Matrix.Diagonal((.125,.125,.155,1)),verts=bm.verts);orb=obj(bm,ORB,'orb');orb.name='Orb'
# ---------- juntar e pesar ----------
for o,wf in PARTS:
    if o.get('sub'):subdiv(o)
GN=['Corpo','SemCasaco','Casaco','Botas','Chapeu','Cajado','Luvas']
for o,_ in PARTS:   # guarda o grupo em cada face para separar depois de pintar
    k=GN.index(o['grp']);at=o.data.attributes.new('grp','INT','FACE')
    for d in at.data:d.value=k
for o,wf in PARTS:
    for v in o.data.vertices:
        for b,w in wf(v.co).items():
            if w>1e-4:(o.vertex_groups.get(b) or o.vertex_groups.new(name=b)).add([v.index],w,'ADD')
body=[o for o,_ in PARTS if o is not orb];bpy.ops.object.select_all(action='DESELECT')
for o in body:o.select_set(True)
bpy.context.view_layer.objects.active=body[0];bpy.ops.object.join();BODY=bpy.context.active_object;BODY.name='WizardBody'
from mathutils.bvhtree import BVHTree
def pintar(o):
    me=o.data;mn=[m.name for m in me.materials];eq=lambda p:mn[p.material_index].startswith(('Coat','Hat','Boot','Glove'))
    vs=[v.co.copy() for v in me.vertices];full_=BVHTree.FromPolygons(vs,[list(p.vertices) for p in me.polygons]);base_=BVHTree.FromPolygons(vs,[list(p.vertices) for p in me.polygons if not eq(p)])
    rays=[]
    for i in range(22):z=1-(i+.5)/22;a=i*2.39996;q=math.sqrt(1-z*z);rays.append(V((q*C(a),q*S(a),z)))
    at=me.color_attributes.new('Pintura','FLOAT_COLOR','CORNER');me.color_attributes.active_color=at
    for p in me.polygons:
        n=p.normal;m=mn[p.material_index];T=full_ if eq(p) else base_;Q=V((0,0,1)).rotation_difference(n);dirs=[Q@d for d in rays]
        amp=.05 if 'Trim' in m or m=='Gold' else .015 if 'Skin' in m else .03;v=1+random.uniform(-amp,amp);v*=1+.10*n.z
        for li in p.loop_indices:
            c=vs[me.loops[li].vertex_index];o_=c.lerp(p.center,.2)+n*.008;k=0
            for d in dirs:
                h=T.ray_cast(o_,d,.32)
                if h[0] is None:k+=1
                else:k+=.75*(h[3]/.32)
            ao=cl(k/len(dirs))**1.25;g=1-.22*cl((1.1-c.z)/1.0) if m in('Robe','CoatCloth','CoatBlue') else 1
            f=v*g;sh=(.86,.68,.62) if 'Skin' in m else (.62,.65,.70) if 'Hair' in m else (.95,.95,.97) if m in('Eye','Iris') else (.72,.58,.45) if 'Trim' in m or 'Rune' in m else (.42,.30,.42);at.data[li].color=[cl((sh[j]+(1-sh[j])*ao)*f,0,1) for j in range(3)]+[1]
pintar(BODY)
PECAS=[]
for k,nome in enumerate(GN):   # um objeto por grupo de roupa
    me=BODY.data.copy();o=BODY.copy();o.data=me;o.name=nome;me.name=nome;col.objects.link(o)
    bm=bmesh.new();bm.from_mesh(me);l=bm.faces.layers.int['grp']
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f[l]!=k],context='FACES');bm.to_mesh(me);bm.free()
    us=sorted({p.material_index for p in me.polygons});ms=[me.materials[i] for i in us];ix=[us.index(p.material_index) for p in me.polygons]
    me.materials.clear()
    for m in ms:me.materials.append(m)
    for p,i in zip(me.polygons,ix):p.material_index=i
    me.attributes.remove(me.attributes['grp']);PECAS.append(o)
bpy.data.objects.remove(BODY)
for o in PECAS+[orb]:o.parent=RIG;m=o.modifiers.new('rig','ARMATURE');m.object=RIG
# ---------- animações (rotações nos eixos do mundo: x<0 leva membros para a frente) ----------
pb=RIG.pose.bones
for b in pb:b.rotation_mode='QUATERNION'
REST={b.name:b.bone.matrix_local.to_3x3() for b in pb}
def act(name,keys):
    a=bpy.data.actions.new(name);a.use_fake_user=True;RIG.animation_data_create();RIG.animation_data.action=a
    for f in sorted(keys):
        for b in pb:
            r=REST[b.name];b.rotation_quaternion=(r.inverted()@Euler(keys[f].get(b.name,(0,0,0))).to_matrix()@r).to_quaternion();b.location=r.inverted()@V(keys[f].get(b.name+'@loc',(0,0,0)))
            b.keyframe_insert('rotation_quaternion',frame=f);b.keyframe_insert('location',frame=f)
def idle(f):
    t=f/60*2*PI;return {'spine':(.015*S(t),0,0),'chest':(.02*S(t),0,0),'head':(-.02*S(t+1),0,.04*S(t)),'cape1':(.02+.02*S(t+.5),0,0),'cape2':(.03*S(t+1.2),0,0),'beard':(-.03+.03*S(t+1.5),0,0),
     'hatTip':(.05*S(t+.8),.04*S(t),0),'upperarm.L':(.03*S(t),.04+.02*S(t),0),'forearm.L':(-.05+.04*S(t),0,0),'upperarm.R':(.02*S(t),0,0),'hips@loc':(0,0,.006*S(t*2))}
def walk(f):
    t=f/24*2*PI;return {'leg.R':(.42*S(t),0,0),'leg.L':(-.42*S(t),0,0),'hips':(0,0,.06*S(t)),'spine':(.07,0,-.05*S(t)),'chest':(.02,0,-.05*S(t)),'root@loc':(0,0,.035*abs(S(t))),
     'upperarm.L':(.45*S(t),.05,0),'forearm.L':(-.25+.1*S(t),0,0),'upperarm.R':(-.12*S(t),0,0),'cape1':(.16+.05*S(t*2),0,.04*S(t)),'cape2':(.14+.08*S(t*2+1),0,0),'beard':(-.04+.05*S(t*2),0,.03*S(t)),'hatTip':(-.12+.06*S(t*2+.5),0,0),'head':(-.06,0,.03*S(t))}
act('idle',{f:idle(f) for f in range(0,61,6)});act('walk',{f:walk(f) for f in range(0,25,3)});base=idle(0)
def mix(d):e=dict(base);e.update(d);return e
act('cast',{0:base,5:mix({'upperarm.R':(.25,0,.2),'chest':(-.1,0,.22),'upperarm.L':(-.5,.2,0),'cape1':(.12,0,0)}),9:mix({'upperarm.R':(-.75,0,-.15),'forearm.R':(-.15,0,0),'hand.R':(.5,0,0),'chest':(.13,0,-.18),'spine':(.08,0,0),'upperarm.L':(-1.0,.25,0),'forearm.L':(-.35,0,0),'beard':(-.12,0,0),'cape1':(.22,0,0),'hatTip':(-.2,0,0)}),18:base})
def run(f):
    t=f/16*2*PI;return {'leg.R':(.75*S(t),0,0),'leg.L':(-.75*S(t),0,0),'hips':(0,0,.1*S(t)),'spine':(.2,0,-.08*S(t)),'chest':(.06,0,-.08*S(t)),'root@loc':(0,0,.06*abs(S(t))),
     'upperarm.L':(.7*S(t),.1,0),'forearm.L':(-.6+.2*S(t),0,0),'upperarm.R':(-.2*S(t)-.15,0,0),'cape1':(.45+.08*S(t*2),0,.05*S(t)),'cape2':(.35+.12*S(t*2+1),0,0),'beard':(.1+.08*S(t*2),0,.05*S(t)),'hatTip':(.25+.1*S(t*2+.5),0,0),'head':(-.15,0,.04*S(t))}
act('run',{f:run(f) for f in range(0,17,2)})
act('attack',{0:base,5:mix({'upperarm.R':(.6,0,.7),'forearm.R':(-.3,0,0),'chest':(-.05,0,.45),'spine':(0,0,.2),'upperarm.L':(-.3,.3,0),'cape1':(.1,0,-.1)}),
    9:mix({'upperarm.R':(-1.2,0,-.5),'forearm.R':(-.1,0,0),'hand.R':(.4,0,0),'chest':(.2,0,-.45),'spine':(.12,0,-.2),'upperarm.L':(.3,.3,0),'beard':(.1,0,-.15),'cape1':(.3,0,.2),'hatTip':(.2,0,.15)}),
    13:mix({'upperarm.R':(-1.0,0,-.45),'chest':(.15,0,-.35),'spine':(.1,0,-.15),'cape1':(.2,0,.1)}),22:base})
act('dodge',{0:base,4:mix({'spine':(.5,0,0),'chest':(.2,0,0),'root@loc':(0,0,-.22),'leg.R':(-.7,0,0),'leg.L':(.5,0,0),'upperarm.L':(-.6,.4,0),'upperarm.R':(-.4,0,0),'cape1':(.7,0,0),'cape2':(.6,0,0),'hatTip':(.5,0,0),'beard':(.4,0,0)}),
    10:mix({'spine':(.35,0,0),'root@loc':(0,0,-.12),'leg.R':(-.3,0,0),'leg.L':(.3,0,0),'cape1':(.5,0,0),'cape2':(.4,0,0)}),16:base})
act('hit',{0:base,3:mix({'chest':(-.22,0,.1),'head':(-.2,0,0),'spine':(-.1,0,0),'beard':(-.2,0,0),'upperarm.L':(-.35,.2,0)}),12:base})
act('die',{0:base,10:mix({'spine':(.3,0,0),'chest':(.25,0,0),'head':(.35,0,0),'root@loc':(0,0,-.2)}),30:mix({'root':(-1.5,0,0),'root@loc':(0,.2,.35),'head':(.2,0,0),'upperarm.L':(-.3,.7,0)})})
# v4.1: magia pela mão esquerda, magia em área, mira e pulo
act('mira',{f:mix({'upperarm.L':(-1.15+.03*S(f/60*2*PI),.1,.2),'forearm.L':(-.45,0,0),'chest':(.03+.015*S(f/60*2*PI),0,.12),'head':(0,0,-.06)}) for f in range(0,61,10)})
act('cast_mao',{0:base,4:mix({'upperarm.L':(.25,.25,0),'forearm.L':(-1.1,0,0),'chest':(-.08,0,-.25),'spine':(0,0,-.08)}),
    8:mix({'upperarm.L':(-1.4,.05,.3),'forearm.L':(-.2,0,0),'chest':(.14,0,.28),'spine':(.08,0,.08),'beard':(-.12,0,0),'cape1':(.2,0,0)}),13:mix({'upperarm.L':(-1.25,.08,.25),'forearm.L':(-.3,0,0),'chest':(.1,0,.2)}),20:base})
act('nova',{0:base,8:mix({'upperarm.L':(-2.3,.35,0),'forearm.L':(-.3,0,0),'upperarm.R':(-1.5,-.35,0),'chest':(-.22,0,0),'head':(-.25,0,0),'root@loc':(0,0,.04)}),
    12:mix({'upperarm.L':(-.5,1.0,0),'upperarm.R':(-.4,-.8,0),'chest':(.35,0,0),'spine':(.25,0,0),'root@loc':(0,0,-.14),'leg.R':(-.3,0,0),'leg.L':(.25,0,0),'cape1':(.5,0,0),'cape2':(.4,0,0),'beard':(.25,0,0)}),
    17:mix({'upperarm.L':(-.45,.9,0),'upperarm.R':(-.35,-.7,0),'chest':(.28,0,0),'spine':(.2,0,0),'root@loc':(0,0,-.1),'cape1':(.4,0,0)}),28:base})
def ar(k):return mix({'leg.R':(-.65,0,0),'leg.L':(.35,0,0),'spine':(.1,0,0),'upperarm.L':(-.5,.6+k,0),'upperarm.R':(-.2,-.25-k,0),'cape1':(.45+k,0,0),'cape2':(.4+k,0,0),'beard':(-.2,0,0),'hatTip':(-.3,0,0)})
act('jump',{0:base,2:mix({'spine':(.25,0,0),'leg.R':(-.2,0,0),'root@loc':(0,0,-.1)}),6:ar(0),14:ar(.1)})
act('fall',{0:ar(.1),6:ar(.22),12:ar(.1)})
# v4.2: combate corpo a corpo (golpes com a lâmina de luz da mão) e finalização
act('golpe1',{0:base,3:mix({'upperarm.L':(-.9,.9,-.5),'forearm.L':(-.5,0,0),'chest':(0,0,-.5),'spine':(.05,0,-.2)}),6:mix({'upperarm.L':(-1.4,-.1,.8),'forearm.L':(-.1,0,0),'chest':(.12,0,.5),'spine':(.12,0,.25),'leg.L':(-.35,0,0),'leg.R':(.3,0,0),'beard':(0,0,.2),'cape1':(.2,0,0)}),10:mix({'upperarm.L':(-1.1,-.15,.9),'chest':(.1,0,.5),'spine':(.1,0,.2),'leg.L':(-.3,0,0),'leg.R':(.25,0,0)}),17:base})
act('golpe2',{0:mix({'chest':(.1,0,.4),'leg.L':(-.3,0,0)}),3:mix({'upperarm.R':(-.9,-.9,.5),'forearm.R':(-.5,0,0),'chest':(0,0,.55),'spine':(.05,0,.2)}),6:mix({'upperarm.R':(-1.4,.1,-.8),'forearm.R':(-.1,0,0),'chest':(.12,0,-.5),'spine':(.12,0,-.25),'leg.R':(-.4,0,0),'leg.L':(.3,0,0),'beard':(0,0,-.2),'cape1':(.2,0,0)}),10:mix({'upperarm.R':(-1.1,.15,-.9),'chest':(.1,0,-.45),'spine':(.1,0,-.2),'leg.R':(-.35,0,0),'leg.L':(.25,0,0)}),17:base})
act('golpe3',{0:base,4:mix({'upperarm.L':(.3,.4,0),'forearm.L':(-1.3,0,0),'upperarm.R':(.3,-.4,0),'forearm.R':(-1.3,0,0),'chest':(-.15,0,0),'root@loc':(0,0,-.1)}),8:mix({'upperarm.L':(-1.5,.05,.1),'upperarm.R':(-1.5,-.05,-.1),'chest':(.3,0,0),'spine':(.25,0,0),'leg.L':(-.6,0,0),'leg.R':(.5,0,0),'root@loc':(0,0,-.1),'beard':(-.2,0,0),'cape1':(.5,0,0)}),13:mix({'upperarm.L':(-1.4,.1,.1),'upperarm.R':(-1.4,-.1,-.1),'chest':(.22,0,0),'spine':(.2,0,0),'leg.L':(-.5,0,0),'leg.R':(.4,0,0),'root@loc':(0,0,-.08)}),22:base})
act('pesado',{0:base,6:mix({'upperarm.L':(-2.8,.15,0),'upperarm.R':(-2.8,-.15,0),'forearm.L':(-.4,0,0),'forearm.R':(-.4,0,0),'chest':(-.28,0,0),'head':(-.2,0,0),'root@loc':(0,0,.06)}),10:mix({'upperarm.L':(-.7,.1,.1),'upperarm.R':(-.7,-.1,-.1),'chest':(.5,0,0),'spine':(.4,0,0),'root@loc':(0,0,-.2),'leg.L':(-.6,0,0),'leg.R':(.5,0,0),'cape1':(.6,0,0),'beard':(.35,0,0)}),16:mix({'upperarm.L':(-.65,.1,.1),'upperarm.R':(-.65,-.1,-.1),'chest':(.45,0,0),'spine':(.35,0,0),'root@loc':(0,0,-.17),'leg.L':(-.5,0,0),'leg.R':(.4,0,0),'cape1':(.4,0,0)}),26:base})
act('lancar',{0:base,4:mix({'upperarm.L':(.4,.2,0),'forearm.L':(-.5,0,0),'chest':(.35,0,-.3),'spine':(.2,0,-.1),'root@loc':(0,0,-.22),'leg.L':(-.3,0,0),'leg.R':(.3,0,0)}),8:mix({'upperarm.L':(-2.9,0,.1),'chest':(-.25,0,.25),'spine':(-.1,0,0),'head':(-.3,0,0),'root@loc':(0,0,.14),'upperarm.R':(.4,-.3,0),'cape1':(.1,0,0)}),13:mix({'upperarm.L':(-2.7,.05,.1),'chest':(-.2,0,.2),'root@loc':(0,0,.05)}),20:base})
act('giro',{0:base,3:mix({'upperarm.L':(-.3,1.3,0),'upperarm.R':(-.3,-1.3,0),'root@loc':(0,0,-.14),'chest':(.15,0,0),'cape1':(.5,0,0),'cape2':(.5,0,0)}),13:mix({'upperarm.L':(-.3,1.35,0),'upperarm.R':(-.3,-1.35,0),'root@loc':(0,0,-.14),'chest':(.15,0,0),'cape1':(.7,0,0),'cape2':(.6,0,0)}),20:base})
act('finalizar',{0:base,4:mix({'upperarm.L':(-1.5,.1,.2),'chest':(.2,0,.3),'spine':(.15,0,0),'leg.L':(-.4,0,0),'leg.R':(.3,0,0)}),8:mix({'upperarm.L':(-1.0,.2,.2),'forearm.L':(-.8,0,0),'upperarm.R':(.5,-.4,0),'forearm.R':(-1.0,0,0),'chest':(-.1,0,-.45)}),12:mix({'upperarm.R':(-1.55,0,-.2),'upperarm.L':(-.9,.3,.2),'forearm.L':(-.8,0,0),'chest':(.3,0,.5),'spine':(.25,0,.1),'leg.R':(-.6,0,0),'leg.L':(.4,0,0),'cape1':(.5,0,0)}),20:mix({'upperarm.R':(-1.4,0,-.2),'chest':(.22,0,.4),'spine':(.2,0,.1),'leg.R':(-.5,0,0),'leg.L':(.3,0,0)}),28:base})
RIG.animation_data.action=bpy.data.actions['idle']
for b in pb:b.rotation_quaternion=(1,0,0,0);b.location=(0,0,0)
OUT=os.path.join(D,'..','godot','assets','models')   # v4 vai para o jogo Godot
os.makedirs(OUT,exist_ok=True);bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,'mago.glb'),export_format='GLB',export_yup=True,export_animations=True,export_animation_mode='ACTIONS',export_skins=True,export_vertex_color='ACTIVE',export_force_sampling=True)
for m in {m for o in PECAS for m in o.data.materials}:   # so para o render: cor lisa x pintura
    t=m.node_tree;b=t.nodes['Principled BSDF'];a=t.nodes.new('ShaderNodeVertexColor');a.layer_name='Pintura';x=t.nodes.new('ShaderNodeVectorMath');x.operation='MULTIPLY'
    x.inputs[0].default_value=tuple(b.inputs['Base Color'].default_value)[:3];t.links.new(a.outputs['Color'],x.inputs[1]);t.links.new(x.outputs[0],b.inputs['Base Color'])
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(D,'mago.blend'))
print('OK mago v4:',{o.name:len(o.data.polygons) for o in PECAS},'faces',round(os.path.getsize(os.path.join(OUT,'mago.glb'))/1024),'KB')
