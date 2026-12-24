# Atuação do Lio na cena da lenha: junta os gestos do jogo numa ação contínua de 120 quadros e põe respiração, olhar e peso por cima.
import bpy,math,numpy as np
from mathutils import Vector as V, Matrix as M, Quaternion as Q, Euler
smooth=lambda a,b,x: (lambda t:t*t*(3-2*t))(min(max((x-a)/(b-a),0),1))
def canais(nome):
    a=bpy.data.actions[nome]; cb=a.layers[0].strips[0].channelbag(a.slots[0]); r={}
    for f in cb.fcurves:
        if not f.data_path.startswith('pose.bones["'): continue
        b=f.data_path.split('"')[1]; p=f.data_path.rsplit('.',1)[1]; r.setdefault(b,{}).setdefault(p,{})[f.array_index]=f
    return r
def pose(c,t):
    r={}
    for b,d in c.items():
        q=Q([d['rotation_quaternion'][i].evaluate(t) if i in d.get('rotation_quaternion',{}) else (1,0,0,0)[i] for i in range(4)]).normalized()
        l=V([d['location'][i].evaluate(t) if i in d.get('location',{}) else 0. for i in range(3)]); r[b]=[q,l]
    return r
def mistura(a,b,w):
    r={}
    for k in a: qa,la=a[k]; qb,lb=b.get(k,a[k]); r[k]=[qa.slerp(qb,w) if qa.dot(qb)>=0 else qa.slerp(-qb,w),la.lerp(lb,w)]
    return r
from bisect import bisect_right
def pchip(K,x):
    """curva suave que passa pelos nós sem ondular"""
    X=[k[0] for k in K]; Y=[k[1] for k in K]; n=len(X)
    if x<=X[0]: return Y[0]
    if x>=X[-1]: return Y[-1]
    h=[X[i+1]-X[i] for i in range(n-1)]; d=[(Y[i+1]-Y[i])/h[i] for i in range(n-1)]; m=[d[0]]+[0 if d[i-1]*d[i]<=0 else 3*(h[i-1]+h[i])/((2*h[i]+h[i-1])/d[i-1]+(h[i]+2*h[i-1])/d[i]) for i in range(1,n-1)]+[d[-1]]
    i=bisect_right(X,x)-1; t=(x-X[i])/h[i]; a,b=Y[i],Y[i+1]; return a*(2*t**3-3*t*t+1)+h[i]*m[i]*(t**3-2*t*t+t)+b*(-2*t**3+3*t*t)+h[i]*m[i+1]*(t**3-t*t)
N=120; BATE=40                                                            # quadros da tomada e quadro em que o machado encontra a tora
TEMPO=[(1,2.2),(7,4.6),(15,11.),(24,17.6),(30,20.2),(33.5,21.2),(BATE,27.2),(BATE+1.4,27.93),(BATE+2.5,28.02)]
C1=M(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))                            # Blender -> eixos do osso no jogo
def gira(pb,q):                                                          # gira o osso no espaço da armadura, em torno da própria raiz
    m=pb.matrix.copy(); p=m.translation.copy(); r=(q@m.to_quaternion()).to_matrix().to_4x4(); r.translation=p; pb.matrix=r
def braco(A,lado,alvo,up,polo=None):
    """leva a mão até a matriz alvo (espaço da armadura), dobrando o cotovelo no plano em que ele já estava, ou para o lado de `polo`"""
    P=A.pose.bones; a,b,h=P[lado+'UpperArm'],P[lado+'LowerArm'],P[lado+'Hand']; s=a.head.copy(); e0=b.head.copy(); w0=h.head.copy(); l1=(e0-s).length; l2=(w0-e0).length; w=alvo.translation; d=w-s; D=min(d.length,(l1+l2)*.995); d=d.normalized(); x=(l1*l1-l2*l2+D*D)/(2*D); y=math.sqrt(max(l1*l1-x*x,1e-9))
    pl=polo if polo is not None else e0-s; n=pl-d*pl.dot(d); n=(n.normalized() if n.length>1e-4 else V((0,0,-1))); e=s+d*x+n*y
    gira(a,(e0-s).rotation_difference(e-s)); up(); e1=b.head.copy(); gira(b,(h.head-e1).rotation_difference(s+d*D-e1)); up(); m=alvo.copy(); m.translation=h.head; h.matrix=m; up()
def atua(A,forca_topo=0.):
    """grava a ação 'lenha' e devolve as matrizes do machado, quadro a quadro, no espaço da armadura"""
    S=bpy.context.scene; up=bpy.context.view_layer.update; P=A.pose.bones; R=canais('rachar'); PR=canais('machado_pronto'); mach=[]; saida={b.name:[] for b in P}; fixo=None; relE=relD=None
    for pb in P: pb.rotation_mode='QUATERNION'
    for f in range(1,N+1):
        t=pchip(TEMPO,f); s=(f-1)/24
        k=f-(BATE+2.5)
        if k>0: t=28.02+pchip([(0,0),(5,1.1),(14,3.2),(34,7.9),(52,9.1),(80,9.4)],k)                    # solta o peso e se ergue devagar
        p=pose(R,t)
        for b,(q,l) in p.items():
            if b in P: P[b].rotation_quaternion=q; P[b].location=l
        up()
        # respiração: curta antes do golpe, funda depois
        fundo=smooth(BATE+4,BATE+16,f); w=.35*(1-smooth(26,34,f))+1.*fundo; fase=2*math.pi*(s*.62 if f<BATE else (f-BATE-8)/24*.60); ar=math.sin(fase)*w
        for b,g in(('Spine',-.55),('Chest',-1.1),('UpperChest',-1.0)): gira(P[b],Q((1,0,0),math.radians(g*ar))); up()
        for lado in('Left','Right'): gira(P[lado+'Shoulder'],Q((0,1,0),math.radians((1.6 if lado=='Left' else -1.6)*ar*-1))); up()
        if fixo is None:
            m=P['Cajado'].matrix@C1
            if f>=BATE+2: fixo=m.copy(); relE=fixo.inverted()@P['LeftHand'].matrix; relD=fixo.inverted()@P['RightHand'].matrix
        if fixo is not None:
            j=(f-(BATE+2)); m=fixo@M.Rotation(math.radians(.9*math.exp(-j*.42)*math.sin(j*2.3)),4,'X')
            des=M.Translation(m.to_3x3()@V((0,0,-1)).normalized()*(.12*smooth(8,34,j)))                       # a mão direita escorrega pelo cabo
            braco(A,'Left',m@relE,up); braco(A,'Right',des@m@relD,up)
        mach.append(m.copy())
        for pb in P: saida[pb.name].append((pb.matrix_basis.to_quaternion(),pb.location.copy()))
    return duas_maos(A,mach,saida)
ESP=M.Diagonal((-1,1,1,1)); POLO=V((.5,.25,-.85)); PEGA=-.235; MEIO=-.002      # espelho; para onde o cotovelo esquerdo dobra; ponto do cabo em que a mão esquerda segura; meio do cabo
PERTO=[(1,(.06,.06,.03)),(10,(.06,.06,.02)),(16,(.02,.03,.0)),(22,(.05,.06,-.02)),(27,(.08,.10,-.05)),(31,(.08,.10,-.05)),(34,(.055,.07,-.03)),(37.5,(0,0,0)),(120,(0,0,0))]      # o machado vem um pouco para o meio do corpo, para as duas mãos alcançarem
def duas_maos(A,mach,saida):
    """a mão esquerda segura o cabo de verdade: a pegada é o espelho da direita, o ombro avança para alcançar e o punho gira em volta do cabo até ficar reto com o antebraço"""
    P=A.pose.bones; up=bpy.context.view_layer.update; k=[]; novo=[]
    def poe(i):
        for b,L in saida.items(): P[b].rotation_quaternion,P[b].location=L[i]
        up()
    poe(0); rD=mach[0].inverted()@P['RightHand'].matrix; rE=ESP@rD@ESP; T=lambda v:M.Translation(V(v))
    pega=lambda X,g:X@T((0,MEIO,PEGA))@M.Rotation(g,4,'Z')@T((0,-MEIO,0))@rE
    for i in range(N):
        poe(i); f=i+1; des=V([pchip([(a,b[j]) for a,b in PERTO],f) for j in range(3)]); X=T(des)@mach[i]; dir_=mach[i].inverted()@P['RightHand'].matrix; c=P['LeftShoulder'].head.copy(); s=P['LeftUpperArm'].head.copy(); g=X@V((0,MEIO,PEGA)); l=(P['LeftLowerArm'].head-s).length; mel=None
        q=(s-c).rotation_difference(g-c); q=Q(q.axis,min(q.angle,math.radians(17*smooth(.47,.60,(g-s).length)))); s=c+q@(s-c)
        for a in range(0,360,3):                                             # procura o giro em que o punho dobra menos
            H=pega(X,math.radians(a)); w=H.translation; d=w-s; r=d.length; D_=min(r,l*1.99); d=d/r; n=POLO-d*POLO.dot(d); e=s+d*D_/2+n.normalized()*math.sqrt(max(l*l-D_*D_/4,1e-9)); m=(w-e).angle(H.to_3x3()@V((0,1,0))); cu=m*m+(max(r-l*1.97,0)*40)**2
            if mel is None or cu<mel[0]: mel=(cu,math.radians(a),m,r)
        k.append(mel); novo.append((X,dir_,q))
    g=np.unwrap([x[1] for x in k]); x=np.arange(N); g=np.array([np.average(g,weights=np.exp(-.5*((x-i)/1.6)**2)) for i in range(N)]); pior=(0,0)
    for i in range(N):
        poe(i); X,dir_,q=novo[i]; gira(P['LeftShoulder'],q); up(); braco(A,'Right',X@dir_,up); H=pega(X,g[i]); braco(A,'Left',H,up,POLO); er=(P['LeftHand'].matrix.translation-H.translation).length; pior=max(pior,(er,i+1)); mach[i]=X
        for pb in P: saida[pb.name][i]=(pb.matrix_basis.to_quaternion(),pb.location.copy())
        if i%4==0: print('LN f%3d giro %4.0f punho dobra %3.0f° alcance %.3f ombro %2.0f°'%(i+1,math.degrees(g[i])%360,math.degrees(k[i][2]),k[i][3],math.degrees(q.angle)))
    print('LN pior distância da mão esquerda ao cabo: %.4f m no quadro %d'%pior); return mach,saida
def grava(A,saida,nome='lenha'):
    a=bpy.data.actions.new(nome); A.animation_data_create(); A.animation_data.action=a; sl=a.slots.new('OBJECT',A.name); A.animation_data.action_slot=sl; cb=a.layers.new('c').strips.new(type='KEYFRAME').channelbag(sl,ensure=True)
    for b,L in saida.items():
        ant=None; qs=[]
        for q,_ in L: q=q.copy(); q=(-q if ant is not None and q.dot(ant)<0 else q); qs.append(q); ant=q
        for pr,k,g in(('rotation_quaternion',4,lambda i,j:qs[i][j]),('location',3,lambda i,j:L[i][1][j])):
            for j in range(k):
                fc=cb.fcurves.new(f'pose.bones["{b}"].{pr}',index=j); fc.keyframe_points.add(len(L)); fc.keyframe_points.foreach_set('co',[v for i in range(len(L)) for v in(i+1,g(i,j))]); fc.update()
    return a
