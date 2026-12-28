"""Os dois rapazes: corpo (base MakeHuman do projeto), túnica, capa com capuz, atuação e pano simulado."""
import bpy,bmesh,math,numpy as np,os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from plano import *
from mathutils import Matrix as M,Vector as V,Quaternion as Q
AQUI=os.path.dirname(os.path.abspath(__file__)); DD=os.path.join(os.environ.get('DADOS',os.path.join(AQUI,'dados')),'')
PRE=56                                                    # quadros de assentamento do pano antes; N (quadros de ação) vem do plano.py
def link(n,d): o=bpy.data.objects.new(n,d); bpy.context.scene.collection.objects.link(o); return o
def malha(n,v,f): me=bpy.data.meshes.new(n); me.from_pydata([tuple(map(float,x)) for x in v],[],[tuple(map(int,q)) for q in f]); me.update(); return link(n,me)
def corpo(nome):
    D=np.load(DD+'base_lio.npz'); g=D['grupo']; ng=list(D['nomes_grupo']); fica=[ng.index(x) for x in('body','helper-l-eye','helper-r-eye','helper-upper-teeth','helper-lower-teeth')]
    sel=np.isin(g,fica); q=D['quads'][sel]; us=np.unique(q); mp=-np.ones(len(D['v']),int); mp[us]=np.arange(len(us)); o=malha(nome+'_corpo',D['v'][us],mp[q]); W=D['pesos'][us].astype(float)
    ol=np.isin(g[sel],[ng.index('helper-l-eye'),ng.index('helper-r-eye')]); o.data.polygons.foreach_set('material_index',ol.astype(np.int32)); o.data.polygons.foreach_set('use_smooth',np.ones(len(q),bool))
    a=bpy.data.armatures.new(nome+'_osso'); A=link(nome+'_osso',a); bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='EDIT')
    for n,x,y in zip(D['osso'],D['a'],D['b']): b=a.edit_bones.new(str(n)); b.head=x; b.tail=y
    for n,p in zip(D['osso'],D['pai']):
        if str(p): a.edit_bones[str(n)].parent=a.edit_bones[str(p)]
    bpy.ops.object.mode_set(mode='OBJECT')
    for k,n in enumerate(D['osso']):
        vg=o.vertex_groups.new(name=str(n)); w=W[:,k]
        for i in np.nonzero(w>1e-3)[0]: vg.add([int(i)],float(w[i]),'REPLACE')
    m=o.modifiers.new('A','ARMATURE'); m.object=A; o.parent=A
    return o,A,D
def tubo(C,R,n=40):
    """anéis: centros C, raios (rx,ry) e eixo ao longo da linha"""
    vs=[];fs=[]
    for i,c in enumerate(C):
        d=(C[min(i+1,len(C)-1)]-C[max(i-1,0)]).normalized(); x=V((0,-1,0)).cross(d) if abs(d.y)<.8 else V((1,0,0)); x.normalize(); y=d.cross(x)
        for k in range(n): t=2*math.pi*k/n; vs.append(c+x*math.cos(t)*R[i][0]+y*math.sin(t)*R[i][1])
    for i in range(len(C)-1):
        for k in range(n): fs.append((i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k))
    fs.append(tuple(range(n))[::-1]); fs.append(tuple((len(C)-1)*n+k for k in range(n))); return vs,fs
def junta(nome,partes,voxel):
    vs=[];fs=[]
    for v,f in partes: b=len(vs); vs+=list(v); fs+=[tuple(i+b for i in q) for q in f]
    o=malha(nome,vs,fs); m=o.modifiers.new('r','REMESH'); m.mode='VOXEL'; m.voxel_size=voxel; m2=o.modifiers.new('s','SMOOTH'); m2.iterations=4; aplica(o); return o
def aplica(o):
    dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data=me; me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
def corta(o,fora):
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm,geom=[f for f in bm.faces if fora(f.calc_center_median(),f.normal)],context='FACES')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    for _ in range(14):                                     # alisa a beirada cortada
        nv={v:sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary),V())/2 for v in bm.verts if sum(e.is_boundary for e in v.link_edges)==2}
        for v,c in nv.items(): v.co=v.co.lerp(c,.6)
    bmesh.ops.smooth_vert(bm,verts=bm.verts,factor=.3,use_axis_x=True,use_axis_y=True,use_axis_z=True); bm.to_mesh(o.data); bm.free()
def guarda_rest(o):
    v=np.empty(len(o.data.vertices)*3,np.float32); o.data.vertices.foreach_get('co',v); o.data.attributes.new('rest','FLOAT_VECTOR','POINT').data.foreach_set('vector',v); return v.reshape(-1,3)
def pesa(o,corpo):
    """copia os pesos do corpo (ponto mais perto)"""
    from mathutils.kdtree import KDTree
    vs=corpo.data.vertices; k=KDTree(len(vs)); [k.insert(x.co,x.index) for x in vs]; k.balance(); nomes=[g.name for g in corpo.vertex_groups]; [o.vertex_groups.new(name=n) for n in nomes]
    for x in o.data.vertices:
        ac={}; T=0
        for c,i,d in k.find_n(x.co,6):
            p=1/(d+.01)
            for g in vs[i].groups: ac[g.group]=ac.get(g.group,0)+p*g.weight; T+=p*g.weight
        for g,w in ac.items():
            if w/T>.01: o.vertex_groups[g].add([x.index],w/T,'REPLACE')
def roupa(nome,co,A,D,voxel=.016):
    J={str(o):(V(a),V(b)) for o,a,b in zip(D['osso'],D['a'],D['b'])}
    # túnica: tronco que aperta na cintura e abre até o chão; mangas largas
    C=[V((0,y,z)) for z,y in((1.53,-.01),(1.47,-.012),(1.38,-.015),(1.25,-.02),(1.10,-.012),(1.04,-.01),(.9,-.01),(.6,-.01),(.3,0),(.06,0))]; R=[(.10,.09),(.19,.13),(.225,.17),(.215,.175),(.185,.15),(.185,.15),(.235,.20),(.29,.26),(.35,.32),(.40,.38)]
    ps=[tubo(C,R,48)]
    for L in('Left','Right'):
        s,e=J[L+'UpperArm']; h=J[L+'LowerArm'][1]; s0=J[L+'Shoulder'][1]; s0=s0.lerp(s,.3); f=(h-e).normalized(); ps.append(tubo([s0,s.lerp(e,.25),s.lerp(e,.7),e,e.lerp(h,.4),e.lerp(h,.75),h-f*.005,h+f*.05],[(.085,.085),(.095,.095),(.088,.088),(.088,.088),(.095,.095),(.112,.112),(.128,.128),(.13,.13)],28))
    t=junta(nome+'_tunica',ps,voxel); hs=[(J[L+'LowerArm'][0],J[L+'LowerArm'][1]) for L in('Left','Right')]
    def fora(c,n):
        if c.z<.075 or c.z>1.515 and abs(c.x)<.12: return True
        return any((c-h).dot((h-e).normalized())>.008 and abs(c.x)>.35 for e,h in hs)
    corta(t,fora); r=guarda_rest(t); pesa(t,co); vg=t.vertex_groups.new(name='preso')
    for i,(x,y,z) in enumerate(r):
        w=max(smooth(1.44,1.50,z)*(abs(x)<.21),.9*max(0,1-abs(z-1.07)/.035)*(abs(x)<.3)); vg.add([i],float(w),'REPLACE')
    # capa com capuz
    cab=V((0,-.02,1.715)); ce=[]
    C=[V((0,y,z)) for z,y in((1.60,.0),(1.53,.0),(1.47,-.005),(1.38,-.01),(1.27,-.012),(1.16,-.01))]; R=[(.125,.13),(.17,.155),(.26,.20),(.33,.245),(.38,.275),(.41,.30)]; ce.append(tubo(C,R,48))
    bm=bmesh.new(); bmesh.ops.create_uvsphere(bm,u_segments=40,v_segments=26,radius=1.)
    for v in bm.verts:
        c=v.co; tras=max(c.y,0); v.co=V((c.x*.148,c.y*.185+.05*tras*max(c.z,0)+.02,c.z*.188+(.03*tras)))+cab
    ce.append(([v.co.copy() for v in bm.verts],[tuple(v.index for v in f.verts) for f in bm.faces])); bm.free()
    c=junta(nome+'_capa',ce,voxel*.85)
    def fora(p,n):
        if p.z<1.175: return True
        zc=1.70; u=p.x/.098; v=(p.z-zc)/.128; return p.y<-.085-.03*(p.z-1.70)/.1 and u*u+v*v<1
    corta(c,fora); r=guarda_rest(c); pesa(c,co); vg=c.vertex_groups.new(name='preso')
    for i,(x,y,z) in enumerate(r): w=max(smooth(1.80,1.89,z)*.75,.6*smooth(.03,.0,0)*0,.7*(z>1.60)*smooth(-.075,-.11,y) if y<0 else 0,.35*smooth(1.47,1.52,z)*(z<1.58)); vg.add([i],float(w),'REPLACE')
    for o,massa in((t,.35),(c,.4)):
        o.parent=A; m=o.modifiers.new('A','ARMATURE'); m.object=A; m=o.modifiers.new('Pano','CLOTH'); s=m.settings; s.quality=8; s.mass=massa; s.tension_stiffness=s.compression_stiffness=22; s.shear_stiffness=12; s.bending_stiffness=.6; s.tension_damping=s.compression_damping=8; s.air_damping=1.6; s.vertex_group_mass='preso'; s.pin_stiffness=1.; k=m.collision_settings; k.distance_min=.006; k.collision_quality=3; k.use_self_collision=False; k.friction=6
        m.point_cache.frame_start=1-PRE; m.point_cache.frame_end=N
    m=t.modifiers.new('Col','COLLISION'); t.collision.thickness_outer=.008; t.collision.cloth_friction=6
    m=co.modifiers.new('Col','COLLISION'); co.collision.thickness_outer=.006; co.collision.cloth_friction=8
    return t,c
# ---------------------------------------------------------------- atuação
def dirq(A,b): bn=A.data.bones[b]; return (bn.tail_local-bn.head_local).normalized()
class Pose:
    """giros no espaço do personagem (rosto para -Y), do pai para o filho"""
    def __init__(s,A): s.A=A; s.g={}
    def total(s,b): p=A_par(s.A,b); return (s.total(p) if p else Q())@Q() if b not in s.g else s.g[b]
    def poe(s,b,g): s.g[b]=g                                # giro total (não relativo) desejado para o osso
    def aponta(s,b,d,giro=0): r=dirq(s.A,b); p=A_par(s.A,b); base=s.total(p) if p else Q(); q=(base@r).rotation_difference(V(d).normalized())@base; s.g[b]=Q(V(d).normalized(),giro)@q
    def soma(s,b,q): p=A_par(s.A,b); s.g[b]=q@(s.total(p) if p else Q())
    def grava(s,f,raiz=V()):
        for pb in s.A.pose.bones:
            b=pb.name; p=A_par(s.A,b); G=s.total(b); P=s.total(p) if p else Q(); R=s.A.data.bones[b].matrix_local.to_quaternion(); pb.rotation_mode='QUATERNION'; q=R.inverted()@(P.inverted()@G)@R
            if hasattr(s.A,'_') : pass
            pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=f)
            if b=='Hips': pb.location=R.inverted()@raiz; pb.keyframe_insert('location',frame=f)
def A_par(A,b): p=A.data.bones[b].parent; return p.name if p else None
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
def rot(e,g): return Q(e,math.radians(g))
def palma(A,L):
    """normal da palma e linha dos dedos no descanso"""
    b=A.data.bones; w=b[L+'Hand'].head_local; i=b[L+'IndexProximal'].head_local; m=b[L+'LittleProximal'].head_local; k=b[L+'MiddleProximal'].head_local; d=(k-w).normalized(); n=(i-w).cross(m-w).normalized(); n=n if L=='Right' else -n; return d,(n-d*n.dot(d)).normalized()
def base3(d,n): d=d.normalized(); n=(n-d*n.dot(d)).normalized(); return M((d,n,d.cross(n))).transposed()
_PF=[]
def perfil(z):
    """centro (x,y) e raio do cajado na altura z, no espaço do modelo"""
    if not _PF:
        import json,struct
        b=open(DD+'cajado.glb','rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); a=j['accessors'][j['meshes'][0]['primitives'][0]['attributes']['POSITION']]; w=j['bufferViews'][a['bufferView']]; v=np.frombuffer(b,np.float32,a['count']*3,28+n+w.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3); _PF.append(np.c_[v[:,0],-v[:,2],v[:,1]])
    v=_PF[0]; s=v[abs(v[:,2]-z)<.03]; c=(np.percentile(s[:,:2],4,0)+np.percentile(s[:,:2],96,0))/2; return c,float(np.median(np.linalg.norm(s[:,:2]-c,axis=1)))
def onde(P,b,raiz):
    """posição da cabeça do osso na pose atual"""
    p=A_par(P.A,b); h=P.A.data.bones[b].head_local
    return h+raiz if p is None else onde(P,p,raiz)+P.total(p)@(h-P.A.data.bones[p].head_local)
def braco(P,L,alvo,raiz):
    """dobra o braço para o pulso chegar no alvo, com o cotovelo para baixo e um pouco para fora"""
    B=P.A.data.bones; sx=-1 if L=='Right' else 1; o=onde(P,L+'UpperArm',raiz); a=(B[L+'LowerArm'].head_local-B[L+'UpperArm'].head_local).length; b=(B[L+'Hand'].head_local-B[L+'LowerArm'].head_local).length
    v=alvo-o; d=min(v.length,(a+b)*.995); e=v.normalized(); polo=V((sx*.45,.25,-1)); polo=(polo-e*polo.dot(e)).normalized(); c=(a*a+d*d-b*b)/(2*a*d); cot=o+e*a*c+polo*a*math.sqrt(max(0,1-c*c)); P.aponta(L+'UpperArm',cot-o); P.aponta(L+'LowerArm',o+e*d-cot); return v.length-d
DEDOS=('Index','Middle','Ring','Little')
def fecha_mao(A,L,r):
    """giros dos dedos (no descanso da mão) que envolvem um cabo de raio r: cada junta fecha até encostar. Devolve os giros, a direção dos dedos, a da palma e o centro do cabo em relação ao pulso"""
    B=A.data.bones; d,n=palma(A,L); w=B[L+'Hand'].head_local; b=d.cross(n); cima=(B[L+'IndexProximal'].head_local-B[L+'LittleProximal'].head_local); cima=(b if cima.dot(b)>0 else -b); c=d*.083+n*(r+.016); G={}; ang={}
    dist=lambda p:((p-c)-b*(p-c).dot(b)).length
    for k,dd in enumerate(DEDOS):
        s=dirq(A,L+dd+'Proximal'); q=s.rotation_difference(s-b*s.dot(b)*.8); p=B[L+dd+'Proximal'].head_local-w      # tira o leque: os dedos fecham juntos
        for j,lim,g in(('Proximal',88,.0105),('Intermediate',105,.0095),('Distal',75,.0085)):
            o=B[L+dd+j]; s=o.tail_local-o.head_local; m=None
            for t in range(-4,lim+1,2):
                x=Q(b,math.radians(t))@q
                if dd=='Little' and t>ang[j]+6: break     # o mínimo acompanha o anelar, senão passa por baixo do cabo
                if min(dist(p+x@s),dist(p+x@s*.6))<=r+g: break
                m=x; ang[j]=t
            q=m or x; G[dd+j]=q.copy(); p=p+q@s
    for j,v in(('Metacarpal',d*.30+n*.78+cima*.42),('Proximal',d*.55+n*.80+cima*.10),('Distal',d*.96+n*.05-cima*.12)): G['Thumb'+j]=dirq(A,L+'Thumb'+j).rotation_difference(v.normalized())
    return G,d,n,c
def atua_cajado(A,quem,f0=1-PRE):
    """em pé, com uma ou duas mãos no cajado, que fica no centro da roda. pega=[a,b]: a mão sai do lado do corpo e segura"""
    L,O=('Right','Left') if quem==0 else ('Left','Right'); lado=1 if quem==0 else -1; olhar=GENTE[quem].get('olhar','frente'); at=ATRASO[quem]; g=M.Rotation(math.radians(-90 if quem==0 else 90),3,'Z'); mao={}
    for i,H in enumerate((L,O)[:MAOS[quem]]):
        sx=-1 if H=='Right' else 1; z=altura_mao(quem,i); c,r=perfil(z-ALT_CAJADO); alvo=g@V((c[0]-GENTE[quem]['x'],c[1],0)); alvo.z=z; G,d,n,cc=fecha_mao(A,H,r)
        dh=V((-sx*.38,-.92,.04)); nh=V((-sx*.92,-.38,0)); q=(base3(dh,nh)@base3(d,n).inverted()).to_quaternion(); mao[H]=(sx,G,q,alvo-q@cc,q@n)
    ph=np.random.default_rng(3+quem).uniform(0,6.28,20); pior=0
    for f in range(f0,N+1):
        s=f/24; P=Pose(A); kp=1. if not PEGA[quem] else min(max((f-PEGA[quem][0]-at)/(PEGA[quem][1]-PEGA[quem][0]),0),1); e=smooth(f0+4,f0+40,f); resp=math.sin(s*1.9+quem*1.7); raiz=V((0,0,-.003*resp)); k=smooth(0,.8,kp)
        olha=smooth(OLHA[0]+at*1.2,OLHA[1]+at,f)*(1-smooth(OLHA[2]+at,OLHA[3]+at,f)); bx={'frente':3,'baixo':19,'longe':7}[olhar]; vira=(24 if olhar=='longe' else 0)+24*olha
        P.soma('Hips',rot(X,1.*e)); P.soma('Spine',rot(X,2.5*e*k)); P.soma('Chest',rot(X,.6*resp)); P.soma('UpperChest',rot(X,.9*resp+2*e*k)@(rot(Z,-lado*-5*e*k) if MAOS[quem]==1 else Q()))
        P.soma('Neck',rot(X,(bx*.4)*e)@rot(Z,lado*vira*.35*e)); P.soma('Head',rot(Z,lado*vira*.65*e)@rot(X,bx*.6*e+.5*math.sin(s*.8+ph[1])))
        for H in(L,O):
            sx=-1 if H=='Right' else 1; d,n=palma(A,H); B=A.data.bones; r0=dirq(A,H+'UpperArm'); P.aponta(H+'UpperArm',r0.lerp(V((sx*.18,.04,-.8)),e).normalized()); P.aponta(H+'LowerArm',dirq(A,H+'LowerArm').lerp(V((sx*.05,-.28,-.95)),e).normalized())
            qs=P.total(H+'LowerArm').slerp((base3(V((0,-.12,-.99)),V((-sx,-.1,0)))@base3(d,n).inverted()).to_quaternion(),e); solto=onde(P,H+'Hand',raiz); q=qs; km=0; G=None
            if H in mao:
                _,G,qh,alvo,nw=mao[H]; km=min(e,k); q=qs.slerp(qh,smooth(.15,.95,km)); p=solto.lerp(alvo,km)-nw*.09*math.sin(math.pi*km)*(1 if PEGA[quem] else 0)+V((0,-.05,0))*math.sin(math.pi*km); P.soma(H+'Shoulder',rot(Z,-sx*-4*km)@rot(X,-3*km)); falta=braco(P,H,p,raiz); pior=max(pior,falta if km==1 else 0)
            P.poe(H+'LowerArmTwist',P.total(H+'LowerArm').slerp(q,.5)); P.poe(H+'Hand',q); kd=smooth(.72,1,kp)*e if H in mao else 0; b=d.cross(n); abre=math.sin(math.pi*km)*(1 if H in mao else 0)
            for i,dd in enumerate(DEDOS):
                t=0
                for j,z in(('Proximal',.9),('Intermediate',1.2),('Distal',.7)): t+=(24+4*i)*e*z*(1-.8*abre)+1.5*math.sin(s*1.3+ph[i+4])*(1-kd); x=Q(b,math.radians(t)); x=x.slerp(G[dd+j],kd) if G else x; P.poe(H+dd+j,q@x)
            if G:
                for j in('Metacarpal','Proximal','Distal'): P.poe(H+'Thumb'+j,q@Q().slerp(G['Thumb'+j],kd))
        P.grava(f,raiz)
    if pior>.004: print(f'AVISO: a mão não alcança o cajado por {pior*100:.1f} cm; aproxime a pessoa',flush=True)
def atua(A,quem,f0=1-PRE):
    """quem=0 Gaspar (levanta a direita), 1 Abel (levanta a esquerda). L é o braço da magia"""
    if MAOS[quem]: return atua_cajado(A,quem,f0)
    L,O=('Right','Left') if quem==0 else ('Left','Right'); sx=-1 if L=='Right' else 1; r=np.random.default_rng(3+quem); ph=r.uniform(0,6.28,60)
    dr,nr=palma(A,L); B0=base3(dr,nr); do,no=palma(A,O); Bo=base3(do,no)
    for f in range(f0,N+1):
        at=ATRASO[quem]; e=smooth(ERGUE[0]+at*(ERGUE[0]>0),ERGUE[1]+at*(ERGUE[0]>0),f); solto=ERGUE[0]>0; s=f/24; P=Pose(A)                                             # Abel decide um instante depois
        cai=smooth(CAI[0]+at,CAI[1]+at,f); olha=smooth(OLHA[0]+at*1.2,OLHA[1]+at,f)*(1-smooth(OLHA[2]+at,OLHA[3]+at,f)); e,cai=(smooth(f0+8,f0+45,f),max(cai,1-e)) if solto else (e,cai); tens=(1-cai)*smooth(ERGUE[1],ERGUE[1]+14,f); resp=math.sin(s*2.1+quem*1.7)
        tr=lambda a,k: tens*a*(math.sin(s*37+ph[k])*.55+math.sin(s*23.3+ph[k+9])*.45+.5*math.sin(s*9+ph[k+17]))
        P.soma('Hips',rot(X,1.5*e*(1-cai))); P.soma('Spine',rot(X,-1+2.2*tens+4*cai*e)); P.soma('Chest',rot(X,.6*resp)); P.soma('UpperChest',rot(X,1.0*resp+3*cai*e)@rot(Z,sx*-5*e*(1-cai)))
        lado=(1 if quem==0 else -1); P.soma('Neck',rot(X,3*e+5*cai)@rot(Z,lado*9*olha)); P.soma('Head',rot(Z,lado*24*olha)@rot(X,(4+13*cai)*e+3*olha))
        # braço da magia
        ub=V((sx*.62,-.02,-.78)); uh=V((sx*.20,-.80,-.42)); ud=V((sx*.17,.02,-1)); u=ub.lerp(uh,e).lerp(ud,cai) if cai==0 else uh.lerp(V((sx*.24,-.42,-.86)),smooth(0,.55,cai)).lerp(ud,smooth(.4,1,cai)); u=(ub.lerp(u,e) if solto else u).normalized()
        lb=dirq(A,L+'LowerArm'); lh=V((sx*-.10,-.80,.60)); ld=V((sx*.02,-.30,-.95)); l=lb.lerp(lh,e) if cai==0 else lh.lerp(V((sx*-.05,-.90,-.10)),smooth(0,.5,cai)).lerp(ld,smooth(.35,1,cai)); l=(lb.lerp(l,e) if solto else l).normalized()
        u=(u+V((tr(.008,0),0,tr(.010,1)))).normalized(); l=(l+V((tr(.018,2),0,tr(.022,3)))).normalized()
        P.soma(L+'Shoulder',rot(X,-5*e*(1-cai))); P.aponta(L+'UpperArm',u); P.aponta(L+'LowerArm',l)
        # mão: dedos para cima e palma para o outro; depois cai solta
        dh=V((sx*-.03,.10,.99)); nh=V((0,-.99,.10)); dd=V((0,-.22,-.97)); nd=V((sx*-1,-.12,0)); q0=P.total(L+'LowerArm'); qh=(base3(dh,nh)@B0.inverted()).to_quaternion(); qd=(base3(dd,nd)@B0.inverted()).to_quaternion(); qm=(base3(V((sx*-.05,-.93,.22)),V((sx*-.25,-.2,-.95)))@B0.inverted()).to_quaternion()
        q=q0.slerp(qh,e) if cai==0 else qh.slerp(qm,smooth(0,.5,cai)).slerp(qd,smooth(.42,1,cai)); q=q0.slerp(q,e) if solto else q; q=rot(X,tr(2.6,4))@rot(Y,tr(2.2,5))@q; P.poe(L+'LowerArmTwist',P.total(L+'LowerArm').slerp(q,.45)); P.poe(L+'Hand',q)
        for k,dd_ in enumerate(('Index','Middle','Ring','Little')):
            ei=(B0.col[2]).copy(); ei=q@ei; ab=(k-1.4)*-6*(1-cai)*e; fl=(-6+3*k)*(1-cai)+(20+7*k)*cai+tr(4.5,6+k); sg=1
            pr=q
            for j,z in(('Proximal',1.),('Intermediate',1.25),('Distal',.7)):
                pr=Q(ei,math.radians(DOBRA*fl*z))@(Q(q@nr,math.radians(ab*DOBRA*-1)) if j=='Proximal' else Q())@pr; P.poe(L+dd_+j,pr.copy())
        # outro braço: solto, punho meio fechado que abre
        P.aponta(O+'UpperArm',V((-sx*(.62-.44*e),-.02+.06*e,-.8)).normalized()); P.aponta(O+'LowerArm',dirq(A,O+'LowerArm').lerp(V((-sx*.05,-.28,-.95)),e).normalized())
        q=P.total(O+'LowerArm').slerp((base3(V((0,-.12,-.99)),V((sx,-.1,0)))@Bo.inverted()).to_quaternion(),e); P.poe(O+'Hand',q)
        for k,dd_ in enumerate(('Index','Middle','Ring','Little')):
            pr=q; fl=(58-34*cai)*e+tr(3,20+k)
            for j,z in(('Proximal',.9),('Intermediate',1.2),('Distal',.7)): pr=Q(q@Bo.col[2],math.radians(DOBRA*fl*z))@pr; P.poe(O+dd_+j,pr.copy())
        P.grava(f,V((0,0,-.004*resp-.012*cai)))
DOBRA=1.
