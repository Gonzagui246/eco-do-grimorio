"""Cenário da cutscene da lenha: a casa de pedra e palha da arte dele, o quintal, a pilha de lenha e o cepo.
Referencial: origem no pé do cepo, câmera olhando para +Y. Uso: python cenario.py <saida.blend> [partes]"""
import os,sys,math,time
os.environ.setdefault('LIO_POLYHAVEN','/home/user/lenha/fontes'); sys.path.insert(0,'/home/user/wt_jogo/lio/blender/casa')
import bpy,numpy as np
from scipy.spatial import Voronoi
bpy.ops.wm.read_factory_settings(use_empty=True)
import base
from base import Malha,peca,cano,ruido,suave,eixos,pedra,MATERIAIS
T0=time.time(); diz=lambda *a:print('LN',round(time.time()-T0,1),*a,flush=True)
r=np.random.default_rng(7)
MATERIAIS.update({'pa':('rock_boulder_dry','1k',(.33,.34,.36),1.,0.),'pb':('rock_surface','1k',(.62,.70,.80),1.,0.),'pc':('rock_08','1k',(.42,.45,.48),1.,0.),'junta':('forest_ground_04','1k',(.20,.20,.20),1.,0.),'palha2':('thatch_roof_angled','1k',(.55,.50,.42),1.,0.),
 'tabua':('weathered_brown_planks','2k',(.42,.44,.46),1.,0.),'trave':('rough_wood','2k',(.40,.37,.35),1.,0.),'claro':('rough_wood','2k',(1.25,.92,.62),1.,0.),'escuro':('forest_ground_04','1k',(.02,.02,.022),1.,0.),'casca2':('pine_bark','1k',(.42,.40,.40),1.,0.),'metal':('rust_coarse_01','1k',(.10,.10,.11),.7,.8)})
base.FAIXAS['tabua'],base.METROS['tabua']=base.FAIXAS['tabuas'],base.METROS['tabuas']
AC=math.radians(25); C0=np.array([-5.1,7.3,0.]); RC=np.array([[math.cos(AC),-math.sin(AC),0],[math.sin(AC),math.cos(AC),0],[0,0,1.]])
mundo=lambda P:np.asarray(P,float)@RC.T+C0                               # casa -> cena
LARG,FUNDO,BEIRAL,CUME=6.4,4.8,2.42,4.80
# ------------------------------------------------ pedras de campo: células de Voronoi arredondadas
def recorta(P,n,c):
    """corta o polígono pelo semiplano n·p<=c"""
    d=P@n-c; o=[]
    for i in range(len(P)):
        a,b=i,(i+1)%len(P)
        if d[a]<=0: o.append(P[a])
        if d[a]*d[b]<0: o.append(P[a]+(P[b]-P[a])*d[a]/(d[a]-d[b]))
    return np.array(o)
def redonda(P,k):
    for w in(.13,.24): P=np.concatenate([np.stack([P*(1-w)+np.roll(P,-1,0)*w,P*w+np.roll(P,-1,0)*(1-w)],1).reshape(-1,2)])
    d=np.linalg.norm(np.roll(P,-1,0)-P,axis=1); s=np.concatenate([[0],np.cumsum(d)]); t=np.linspace(0,s[-1],k,endpoint=False); Q=np.vstack([P,P[:1]]); return np.column_stack([np.interp(t,s,Q[:,i]) for i in(0,1)])
def pedras(M,o,eu,ev,W,H,area=.050,furos=(),topo=None,esp=.10,k=16,base_escura=.35,saliente=.028,mats=('pa','pa','pb','pc')):
    o,eu,ev=(np.asarray(x,float) for x in(o,eu,ev)); n=np.cross(eu,ev); f=1.5; n0=int(W*H/area); p=np.column_stack([r.uniform(-.1,W+.1,n0),r.uniform(-.1,H+.1,n0)]); p[:,0]/=f
    for _ in range(3):
        g=np.vstack([p,p*[-1,1]-[.2/f,0],p*[-1,1]+[2*(W+.1)/f,0],p*[1,-1]-[0,.2],p*[1,-1]+[0,2*(H+.1)]]); v=Voronoi(g); c=[]
        for i in range(len(p)): q=v.vertices[v.regions[v.point_region[i]]]; c.append(q)
        p=np.array([.62*x+.38*q.mean(0) for x,q in zip(p,c)])
    cont=0
    for q in c:
        q=q*[f,1]; a=q.mean(0); q=q[np.argsort(np.arctan2(*(q-a).T[::-1]))]
        fora=False
        for u0,u1,v0,v1 in furos:
            if u0<a[0]<u1 and v0<a[1]<v1: fora=True; break
            lados=[(a[0]-u1,np.array([-1.,0]),-u1),(u0-a[0],np.array([1.,0]),u0),(a[1]-v1,np.array([0,-1.]),-v1),(v0-a[1],np.array([0,1.]),v0)]; g,nn,cc=max(lados,key=lambda x:x[0]); q=recorta(q,nn,cc)
            if len(q)<3: fora=True; break
        if fora: continue
        for nn,cc in((np.array([-1.,0]),0),(np.array([1.,0]),W),(np.array([0,-1.]),0),(np.array([0,1.]),H if topo is None else topo(a[0]))):
            q=recorta(q,nn,cc)
            if len(q)<3: break
        if len(q)<3: continue
        A=.5*abs(np.sum(q[:,0]*np.roll(q[:,1],-1)-q[:,1]*np.roll(q[:,0],-1)))
        if A<.0025: continue
        a=q.mean(0); e=math.sqrt(A); q=a+(q-a)*(1-r.uniform(.005,.013)/(e*.5)); q=redonda(q,k); a=q.mean(0); alto=min(.30*e,esp*.62)*r.uniform(.75,1.25); sai=r.uniform(-saliente,saliente); s=int(r.integers(1<<20)); tilt=r.normal(0,.10,2)
        an=[(1.0,-esp),(1.,-.012),(.975,alto*.50),(.90,alto*.88),(.66,alto*1.0),(.32,alto*1.03)]; R=[]
        for w,h in an:
            u=a+(q-a)*w; hh=np.full(k,h+sai)+((u-a)@tilt if h>-.02 else 0); z=np.column_stack([u,np.zeros(k)]); b=ruido(z+s%97,.09,s,2)*.011+ruido(z+s%89,.30,s+1,2)*.012; R.append(np.column_stack([u,hh+(b if h>-.05 else 0)]))
        R=np.vstack(R+[np.array([[a[0],a[1],alto*1.03+sai]])]); L=len(an); i,j=np.meshgrid(np.arange(L-1),np.arange(k),indexing='ij'); i,j=i.ravel(),j.ravel(); F=np.column_stack([i*k+j,i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j]); m=(L-1)*k; J=np.arange(k); F=np.vstack([F,np.column_stack([m+J,m+(J+1)%k,np.full(k,L*k),np.full(k,L*k)])])
        X=o+R[:,:1]*eu+R[:,1:2]*ev+R[:,2:]*n; t=.50+r.uniform(-.17,.13)-base_escura*.30*(1-suave(.0,.8,np.array(X[:,2])))
        M.junta(X,R[:,:2]/r.uniform(.6,1.1)+r.uniform(0,1,2),F,mats[int(r.integers(len(mats)))],t); cont+=1
    return cont
def fundo(M,o,eu,ev,W,H,furos=(),mat='junta',rec=.045,passo=.10):
    base.grade(M,o,eu,ev,int(W/passo),int(H/passo),W,H,mat,lambda P,U:-rec+ruido(P,.12,5,2)*.012,1.2,(.1,.2),furos,.5)
viga=lambda M,a,b,w,h,mat='trave',**k: peca(M,a,b,w,h,mat,**{**dict(chanfro=.02,bruto=.012,torto=.018,tinta=.46+r.uniform(-.09,.09),passo=.09),**k})
def tabua(M,a,b,w,h,**k): peca(M,a,b,w,h,'tabua',**{**dict(chanfro=.005,nx=3,ny=1,torto=.007,bruto=.005,tinta=.48+r.uniform(-.13,.13),quebra=(.02,.03)),**k})
class Gira:
    """malha escrita no referencial da casa e gravada no da cena"""
    def __init__(s): s.M=Malha()
    def junta(s,v,uv,f,mat,tinta=.5): s.M.junta(mundo(v),uv,f,mat,tinta)
PORTA=(3.62,4.62,0.,2.0); JANELA=(2.02,2.74,.98,1.70)
def paredes():
    M=Gira(); X,Y,Z=np.eye(3); g=.10; furos=[(PORTA[0]-g,PORTA[1]+g,-1,PORTA[3]+.16),(JANELA[0]-g,JANELA[1]+g,JANELA[2]-g,JANELA[3]+.15)]; furos=[(a,b,c+.25 if c>0 else c,d+.25) for a,b,c,d in furos]
    n=pedras(M,(0,0,-.25),X,Z,LARG,BEIRAL+.25,furos=furos,k=18); fundo(M,(0,0,-.25),X,Z,LARG,BEIRAL+.25,furos)
    n+=pedras(M,(0,FUNDO,-.25),-Y,Z,FUNDO,BEIRAL+.30,area=.055); fundo(M,(0,FUNDO,-.25),-Y,Z,FUNDO,BEIRAL+.30)
    n+=pedras(M,(LARG,0,-.25),Y,Z,FUNDO,BEIRAL+.30,area=.07,k=12); fundo(M,(LARG,0,-.25),Y,Z,FUNDO,BEIRAL+.30)
    for x,s in((0,1),(LARG,-1)):                                           # cunhais
        z,k=-.25,0
        while z<BEIRAL-.05:
            h=r.uniform(.20,.31); t=(.50,.30) if k%2 else (.30,.48); pedra(M,(x+s*(t[0]/2-.045),t[1]/2-.045,z+h/2),(*t,h*1.02),mat=('pa','pb','pc')[int(r.integers(3))],bruto=.06,lascas=8,n=8,tinta=.5+r.uniform(-.13,.12)); z+=h; k+=1
    # porta: tábuas em pé, travessas e a diagonal; batentes e verga
    a,b,_,h=PORTA; x=a+.02
    base.grade(M,(a-.1,.16,0),X,Z,4,8,b-a+.2,h+.1,'escuro',lambda P,U:0*U[:,0],1.,tinta=.3)
    while x<b-.03: w=min(r.uniform(.15,.21),b-.01-x); tabua(M,(x+w/2,.07,.03),(x+w/2+r.uniform(-.004,.004),.07,h-.02),w-.008,.04,cima=(0,-1,0),tinta=.42+r.uniform(-.10,.10)); x+=w
    for z in(.30,1.62): tabua(M,(a+.04,.03,z),(b-.04,.03,z+.02),.15,.035,cima=(0,-1,0),tinta=.42)
    tabua(M,(a+.10,.028,.38),(b-.10,.028,1.56),.13,.03,cima=(0,-1,0),tinta=.40)
    for z in(.30,1.62): peca(M,(a-.02,.005,z+.005),(a+.42,.005,z+.012),.05,.012,'metal',cima=(0,-1,0),chanfro=.004,nx=1,ny=1,tinta=.5)
    cano(M,[(b-.14+.045*math.cos(q),-.03,1.0+.055*math.sin(q)) for q in np.linspace(0,2*np.pi,15)],.009,'metal',6,.6,liso=1,fecha=False)
    for x in(a-.08,b+.08): viga(M,(x,-.01,-.1),(x,-.01,h+.02),.17,.20)
    viga(M,(a-.34,-.03,h+.12),(b+.34,-.03,h+.14),.24,.21,quebra=(.04,.03))
    pedra(M,((a+b)/2,-.32,-.03),(1.25,.52,.17),mat='pa',n=11,bruto=.05,lascas=8,tinta=.48); pedra(M,((a+b)/2+.12,-.72,-.075),(.95,.38,.13),mat='pc',n=10,bruto=.06,lascas=8,tinta=.46)
    # janela: quatro vidros escuros
    a,b,c,d=JANELA
    for x in(a-.045,b+.045): viga(M,(x,.0,c-.02),(x,.0,d+.02),.10,.17)
    viga(M,(a-.26,-.03,d+.10),(b+.26,-.03,d+.11),.22,.18,quebra=(.03,.03)); viga(M,(a-.18,-.06,c-.075),(b+.18,-.06,c-.07),.24,.11)
    viga(M,((a+b)/2,.05,c),((a+b)/2,.05,d),.045,.05); viga(M,(a,.05,(c+d)/2),(b,.05,(c+d)/2),.045,.05)
    base.grade(M,(a,.085,c),X,Z,8,8,b-a,d-c,'vidro_velho',lambda P,U:ruido(P,.2,4,1)*.004,1.,tinta=.5)
    # banco, toco e varas encostadas
    for k in range(3): tabua(M,(5.0,-.32-k*.13,.44),(6.25,-.33-k*.13,.45),.125,.045)
    for x in(5.12,6.1):
        for y in(-.27,-.62): viga(M,(x,y,-.1),(x,y+.0,.43),.07,.07)
    for x,dx,h in((3.18,.10,1.55),(3.05,-.06,1.75),(1.55,.12,1.9)): cano(M,[(x,-.42,-.05),(x+dx*.5,-.25,h*.5),(x+dx,-.10,h)],[.020,.018,.015],'trave',8,.5,metros=.5,liso=3)
    o=M.M.objeto('CasaParedes'); diz('paredes',n,'pedras',len(o.data.polygons)); return o
# ------------------------------------------------ fios (palha, musgo, capim) como curvas
def fios(nome,P,R,cor,mat):
    """P (n,k,3), R (n,k), cor (n,3)"""
    n,k=P.shape[:2]; c=bpy.data.hair_curves.new(nome); c.add_curves([k]*n); c.attributes['position'].data.foreach_set('vector',P.astype(np.float32).ravel()); a=c.attributes.get('radius') or c.attributes.new('radius','FLOAT','POINT'); a.data.foreach_set('value',np.broadcast_to(R,(n,k)).astype(np.float32).ravel())
    a=c.attributes.new('cor','FLOAT_COLOR','CURVE'); a.data.foreach_set('color',np.column_stack([cor,np.ones(n)]).astype(np.float32).ravel()); c.materials.append(mat); o=bpy.data.objects.new(nome,c); bpy.context.scene.collection.objects.link(o); return o
def mat_fio(nome='Fio',asp=.8):
    m=bpy.data.materials.get(nome)
    if m: return m
    m=bpy.data.materials.new(nome); m.use_nodes=True; n=m.node_tree.nodes; b=n['Principled BSDF']; a=n.new('ShaderNodeAttribute'); a.attribute_name='cor'; m.node_tree.links.new(a.outputs['Color'],b.inputs['Base Color']); b.inputs['Roughness'].default_value=asp; b.inputs['Specular IOR Level'].default_value=.25; return m
# ------------------------------------------------ telhado: palha com musgo, lascas à mostra, varas cruzadas na cumeeira
BE,FR=.42,.45                                                            # beiral e sobra nas empenas
INC=math.atan2(CUME-BEIRAL,FUNDO/2)
def agua(lado):
    """origem na cumeeira, direção da água e normal; lado -1 = frente"""
    d=np.array([0,lado*math.cos(INC),-math.sin(INC)]); n=np.array([0,lado*math.sin(INC),math.cos(INC)]); return np.array([-FR,FUNDO/2,CUME+.02]),d,n
COMPR=LARG+2*FR; DESCE=(FUNDO/2+BE)/math.cos(INC)
sela=lambda u:-.16*np.sin(np.pi*np.clip(u/COMPR,0,1))**1.3
def falha(u,v):
    """1 = palha inteira, 0 = lascas à mostra"""
    p=np.column_stack([u,v,0*u]); a=1-((u-4.55)/1.55)**2-((v-1.62)/.92)**2+.55*ruido(p,.55,41,3); b=1-((u-1.35)/.5)**2-((v-2.35)/.42)**2+.5*ruido(p,.4,43,2); return 1-suave(-.05,.22,np.maximum(a,b))
def buraco(u,v): p=np.column_stack([u,v,0*u]); return (1-((u-4.05)/.40)**2-((v-1.25)/.30)**2+.5*ruido(p,.2,47,2))>0
def telhado():
    M=Gira(); X=np.array([1.,0,0]); Ps,Rs,Cs=[],[],[]
    for lado in(-1,1):
        o,d,n=agua(lado); alto=lambda u,v:.05+sela(u)+.035*ruido(np.column_stack([u,v,0*u+lado]),1.1,88,2)
        if lado<0:                                                       # lascas velhas por baixo, só onde aparecem
            q=DESCE
            while q>.1:
                s=-r.uniform(0,.1)
                while s<COMPR:
                    w=r.uniform(.12,.24); c=.27*r.uniform(1.6,2.0); m=s+w/2; f=float(falha(np.array([m]),np.array([q-c*.4]))[0])
                    if f<.9 and not buraco(np.array([m]),np.array([q-c*.5]))[0] and r.random()>.06:
                        h=float(alto(np.array([m]),np.array([q]))[0]); a=o+X*m+d*max(q-c,0)+n*(h+.004); b=o+X*(m+r.normal(0,.02))+d*(q+r.uniform(-.06,.08))+n*(h+.045+r.uniform(0,.05)*(r.random()<.25)); tabua(M,a,b,w*.97,.020,cima=n+X*r.normal(0,.05),tinta=.42+r.uniform(-.14,.14),quebra=(0,.09 if r.random()<.6 else .02))
                    s+=w
                q-=.27*r.uniform(.92,1.06)
            for v in(.62,.98,1.34,1.70,2.06): viga(M,o+X*3.0+d*v+n*-.02,o+X*5.9+d*v+n*-.02,.055,.05,tinta=.36)       # ripas no buraco
            for u in np.arange(3.1,5.9,.55): viga(M,o+X*u+d*.1+n*-.09,o+X*u+d*2.6+n*-.09,.09,.10,tinta=.34)
        # manta de palha: superfície grossa com calombos, borda desfiada no beiral
        nu,nv=int(COMPR/.05),int((DESCE+.25)/.05); u,v=np.meshgrid(np.linspace(0,COMPR,nu+1),np.linspace(0,1,nv+1),indexing='ij'); u,v=u.ravel(),v.ravel(); bei=DESCE+.10*ruido(np.column_stack([u,0*u,0*u+lado]),.5,61,3)+.03*ruido(np.column_stack([u,0*u,0*u]),.09,62,2); vv=v*bei; f=falha(u,vv) if lado<0 else np.ones(len(u))
        gr=(.22*suave(0,.10,1-v)+.02)*(.72+.45*ruido(np.column_stack([u,vv,0*u+lado]),.75,63,3))*suave(0,.35,np.minimum(u,COMPR-u)+.25); gr=np.maximum(gr,.03)*f-.10*(1-f); h=alto(u,vv)+gr+.018*ruido(np.column_stack([u*2.2,vv*.7,0*u]),.10,64,2)*f
        P=o+u[:,None]*X+vv[:,None]*d+h[:,None]*n; i,j=np.meshgrid(np.arange(nu),np.arange(nv),indexing='ij'); A=(i*(nv+1)+j).ravel(); F=np.column_stack([A,A+nv+1,A+nv+2,A+1]); F=F if lado>0 else F[:,::-1]; F=F[(f[F]>.02).any(1)]
        musgo=suave(-.02,.45,ruido(np.column_stack([u,vv,0*u+3*lado]),.9,71,3)+.25*(1-v)); M.junta(P,np.column_stack([u,vv])/1.1,F,'palha2',.42+.10*ruido(np.column_stack([u,vv,0*u]),.3,72,2)-.10*musgo)
        # saia do beiral
        b0=np.flatnonzero(np.isclose(v,1)); q=P[b0]; q2=q-n*.17+d*(-.05); m=len(b0); J=np.arange(m-1); G=np.column_stack([J,J+1,m+J+1,m+J]); M.junta(np.vstack([q,q2]),np.column_stack([np.r_[u[b0],u[b0]],np.r_[0*u[b0],0*u[b0]+.2]])/1.1,G if lado>0 else G[:,::-1],'palha2',.30); M.junta(np.vstack([q,q2]),np.column_stack([np.r_[u[b0],u[b0]],np.r_[0*u[b0],0*u[b0]+.2]])/1.1,G[:,::-1] if lado>0 else G,'palha2',.30)
        # fios de palha
        k=5; N=52000 if lado<0 else 6000; uu=r.uniform(0,COMPR,N); v0=np.sqrt(r.uniform(0,1,N))*.0+r.uniform(-.02,1.,N); bb=np.interp(uu,u[b0],bei[b0]); L=r.uniform(.14,.42,N); vs=v0*bb; ff=falha(uu,vs) if lado<0 else np.ones(N); ok=ff>r.uniform(.15,.75,N); uu,L,vs,bb=uu[ok],L[ok],vs[ok],bb[ok]; N=len(uu)
        t=np.linspace(0,1,k); de=r.normal(0,.10,N); pts=np.zeros((N,k,3)); sob=r.uniform(.004,.030,N); solto=(r.random(N)<.06)
        for a in range(k):
            ua=uu+de*L*t[a]+(.03*np.sin(6*t[a]+uu*40))*L; va=vs+L*t[a]; iu=np.clip(np.round(ua/COMPR*nu).astype(int),0,nu); iv=np.clip(np.round(np.clip(va/bb,0,1)*nv).astype(int),0,nv); hh=h[iu*(nv+1)+iv]; passa=np.maximum(va-bb,0); pts[:,a]=o+ua[:,None]*X+(va-passa*.35)[:,None]*d+(hh+sob*(.35+t[a])+solto*.09*t[a]**2-passa*.75)[:,None]*n
        mu=suave(.0,.42,ruido(np.column_stack([uu,vs,0*uu+3*lado]),.9,71,3)+.10+.22*(1-vs/bb)+r.normal(0,.10,N)); seca=np.array([.190,.142,.082]); cinza=np.array([.120,.106,.086]); verde=np.array([.070,.085,.026]); w=r.uniform(0,1,N)[:,None]; c=(seca*w+cinza*(1-w))*r.uniform(.55,1.35,N)[:,None]; c=c*(1-.85*mu[:,None])+verde*r.uniform(.6,1.4,N)[:,None]*.85*mu[:,None]; esc=.45+.55*suave(0,.35,1-vs/bb)[:,None]; c=c*(1-.35*(1-esc)); Ps.append(pts); Rs.append(np.outer(r.uniform(.0016,.0034,N),[1,1,.9,.7,.35])); Cs.append(c)
        # tufos de musgo
        N=26000 if lado<0 else 2000; uu=r.uniform(0,COMPR,N); vs=r.uniform(0,.98,N)*DESCE; mu=ruido(np.column_stack([uu,vs,0*uu+3*lado]),.9,71,3)+.22*(1-vs/DESCE)+.35*ruido(np.column_stack([uu,vs,0*uu]),.16,75,2); ok=(mu>.20)&((falha(uu,vs)>.4) if lado<0 else True); uu,vs=uu[ok],vs[ok]; N=len(uu); iu=np.round(uu/COMPR*nu).astype(int); iv=np.clip(np.round(vs/DESCE*nv).astype(int),0,nv); p0=o+uu[:,None]*X+vs[:,None]*d+(h[iu*(nv+1)+iv])[:,None]*n; dr=n+r.normal(0,.55,(N,3)); dr/=np.linalg.norm(dr,axis=1)[:,None]; L=r.uniform(.02,.055,N)
        pts=p0[:,None]+dr[:,None]*(L[:,None]*t[None])[...,None]; Ps.append(pts); Rs.append(np.outer(r.uniform(.0018,.0032,N),[1,1,1,.8,.4])); Cs.append(np.array([.058,.080,.022])*r.uniform(.5,1.7,N)[:,None]+r.uniform(0,.02,(N,1)))
        # varas que seguram a palha
        for v in(.42,1.05): viga(M,o+X*.1+d*v+n*(.05+.24+sela(np.array([.5]))[0]),o+X*(COMPR-.1)+d*(v+.04)+n*(.05+.24+sela(np.array([COMPR-.5]))[0]-.0),.045,.045,torto=.05,tinta=.40) if False else None
    # cumeeira: palha dobrada e varas em X
    k=14; uu=np.linspace(0,COMPR,int(COMPR/.05)+1); a=np.linspace(-1.05,1.05,k); P=[]
    for x in uu:
        rr=.25+.05*float(ruido(np.array([[x,0,0]]),.42,81,3)[0]); z0=CUME+.10+float(sela(np.array([x]))[0]); P+=[[x-FR,FUNDO/2+rr*1.15*math.sin(q),z0+rr*(math.cos(q)-.35)+.012*float(ruido(np.array([[x*3,q,0]]),.12,82,2)[0])] for q in a]
    P=np.array(P); i,j=np.meshgrid(np.arange(len(uu)-1),np.arange(k-1),indexing='ij'); A=(i*k+j).ravel(); M.junta(P,np.column_stack([P[:,0],np.tile(a,len(uu))*.4]),np.column_stack([A,A+k,A+k+1,A+1]),'palha2',.40)
    N=9000; x=r.uniform(0,COMPR,N); s0=np.sign(r.uniform(-1,1,N)); t=np.linspace(0,1,5); L=r.uniform(.5,1.0,N); pts=np.zeros((N,5,3)); z0=CUME+.10+sela(x)
    for q in range(5): an=s0*(.05+L*t[q]); rr=.275+.05*ruido(np.column_stack([x,0*x,0*x]),.42,81,3)+r.uniform(-.005,.05,N)*(.3+t[q]); pts[:,q]=np.column_stack([x-FR+r.normal(0,.01,N)*q,FUNDO/2+rr*1.19*np.sin(an),z0+rr*(np.cos(an)-.35)])
    w=r.uniform(0,1,N)[:,None]; mu=suave(.0,.4,ruido(np.column_stack([x,0*x,0*x]),.8,83,2)+r.normal(0,.1,N))[:,None]; Ps.append(pts); Rs.append(np.outer(r.uniform(.0016,.0034,N),[1,1,1,.8,.4])); Cs.append((np.array([.175,.132,.080])*w+np.array([.110,.098,.082])*(1-w))*r.uniform(.6,1.3,N)[:,None]*(1-.7*mu)+np.array([.055,.075,.024])*.7*mu)
    x=.32
    while x<COMPR-.2:
        z=CUME+.10+float(sela(np.array([x]))[0]); 
        for s in(-1,1):
            dy=np.array([s*r.uniform(.16,.34),s*1.,1.05+r.uniform(-.08,.12)]); dy/=np.linalg.norm(dy); c=np.array([x-FR+s*.035,FUNDO/2,z+.30]); e0,e1=c-dy*r.uniform(.72,.95),c+dy*r.uniform(.24,.42); cano(M,[e0,(e0+e1)/2+r.normal(0,.012,3),e1],[.046,.042,.030],'trave',9,.52+r.uniform(-.1,.1),metros=.5,liso=4)
        x+=r.uniform(.62,.78)
    # tábuas das empenas, cruzadas no alto
    for x in(-FR-.02,LARG+FR+.02):
        for lado in(-1,1): o,d,n=agua(lado); a=np.array([x,FUNDO/2,CUME+.24]); viga(M,a-d*.42,a+d*(DESCE+.12),.055,.23,cima=n,quebra=(.05,.08),tinta=.40)
    o=M.M.objeto('CasaTelhado'); f=fios('CasaPalha',np.concatenate([mundo(p.reshape(-1,3)).reshape(p.shape) for p in Ps]),np.concatenate(Rs),np.concatenate(Cs),mat_fio()); diz('telhado',len(o.data.polygons),'fios',len(f.data.curves))
def empenas():
    M=Gira()
    for x,s in((-.03,-1),(LARG+.03,1)):
        y=-.05
        while y<FUNDO+.05:
            w=r.uniform(.15,.24); m=y+w/2; h=CUME-abs(m-FUNDO/2)*(CUME-BEIRAL)/(FUNDO/2)
            if h>BEIRAL+.08 and not(s<0 and abs(m-FUNDO/2)<.24): tabua(M,(x,m,BEIRAL-.02+r.uniform(-.05,.03)),(x+r.uniform(-.01,.01),m,h),w-.006,.032,cima=(1,0,0),tinta=.42+r.uniform(-.12,.10))
            elif h>BEIRAL+.08: tabua(M,(x,m,BEIRAL-.02),(x,m,3.02),w-.006,.032,cima=(1,0,0)); tabua(M,(x,m,3.52),(x,m,h),w-.006,.032,cima=(1,0,0))
            y+=w
        viga(M,(x+s*.04,-.25,BEIRAL+.02),(x+s*.04,FUNDO+.25,BEIRAL+.02),.17,.18)
    base.grade(M,(-.0,FUNDO/2+.3,2.95),(0,-1,0),(0,0,1),4,4,.6,.65,'escuro',lambda P,U:0*U[:,0],1.,tinta=.3)
    for y in(-.26,.26): viga(M,(-.06,FUNDO/2+y,2.98),(-.06,FUNDO/2+y,3.56),.07,.08)
    for z in(3.0,3.54): viga(M,(-.07,FUNDO/2-.32,z),(-.07,FUNDO/2+.32,z),.08,.08)
    viga(M,(-.05,FUNDO/2,3.02),(-.05,FUNDO/2,3.5),.035,.04)
    # chaminé atrás da cumeeira
    cx,cy,la,pr=1.62,FUNDO/2+.62,.92,.80
    for o,eu,W in(((cx-la/2,cy-pr/2,3.5),(1,0,0),la),((cx+la/2,cy-pr/2,3.5),(0,1,0),pr),((cx+la/2,cy+pr/2,3.5),(-1,0,0),la),((cx-la/2,cy+pr/2,3.5),(0,-1,0),pr)): pedras(M,o,eu,(0,0,1),W,2.05,area=.034,base_escura=-.1,k=14); fundo(M,o,eu,(0,0,1),W,2.05)
    for k in range(16):
        a=2*math.pi*k/16; c=np.array([cx+.50*np.sign(math.cos(a))*abs(math.cos(a))**.35,cy+.44*np.sign(math.sin(a))*abs(math.sin(a))**.35,5.57+r.uniform(-.02,.03)]); pedra(M,c,(.27,.25,.15),mat=('pa','pc')[k%2],n=7,bruto=.08,lascas=7,tinta=.44+r.uniform(-.1,.1))
    base.grade(M,(cx-.36,cy-.30,5.55),(1,0,0),(0,1,0),4,4,.72,.6,'escuro',lambda P,U:0*U[:,0],1.,tinta=.1)
    # puxado de lenha na empena da esquerda
    for y in(.35,1.7,3.0): viga(M,(-1.55,y,-.1),(-1.53,y,1.42),.11,.11); viga(M,(-1.75,y,1.40),(0,y,1.95),.09,.10)
    y=.05
    while y<3.3: w=r.uniform(.16,.26); tabua(M,(.05,y+w/2,2.05+r.uniform(-.01,.02)),(-1.95+r.uniform(-.08,.08),y+w/2,1.42+r.uniform(-.01,.02)),w*1.08,.03,cima=(0,0,1),tinta=.38+r.uniform(-.1,.1)); y+=w
    for z in np.arange(.18,1.35,.21): tabua(M,(-1.62,.22,z),(-.10,.24,z+r.uniform(-.02,.02)),.185,.03,cima=(0,-1,0),tinta=.42+r.uniform(-.1,.1)) if z<.95 else None
    for lin in range(7):
        for col in range(9): c=np.array([-1.35+col*.145+(lin%2)*.07,.55,.05+lin*.135]); cano(M,[c,c+[0,.6,0]],[.070,.070],'casca2',9,.5,metros=.4,liso=1); pedra(M,c+[0,-.012,0],(.128,.03,.128),mat='claro',n=5,bruto=.03,tinta=.42)
    o=M.M.objeto('CasaEmpenas'); diz('empenas',len(o.data.polygons))
# ------------------------------------------------ chão, cepo, lenha, folhas, capim, cerca
MATERIAIS.update({'topo':('*cera','1k',(.30,.215,.14),1.,0.),'chao':('forest_ground_04','1k',(.5,.5,.5),1.,0.),'folha2':('*cera','1k',(1.,1.,1.),.9,0.)})
trilha_x=lambda y:1.35+.40*y+.55*np.sin(y*.33)
def na_trilha(x,y): d=np.abs(x-trilha_x(y))/(1.15+.02*np.maximum(y,0)); return 1-suave(.55,1.25,d+.25*ruido(np.column_stack([x,y,0*x]),.8,91,2))
def chao_z(x,y):
    x,y=np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float)); p=np.column_stack([x,y,0*x]); d=np.hypot(x-.1,y-.2); k=suave(.7,3.2,d); t=na_trilha(x,y); return k*(.10*ruido(p,3.2,92,2)+.030*ruido(p,.7,93,2))+.010*ruido(p,.16,94,2)-.055*t*k-.02*t*k*np.cos((x-trilha_x(y))*5.2)+suave(12,30,np.hypot(x,y))*(.7*ruido(p,9.,95,2)+.4)
def chao():
    nx,ny=340,420; u=np.linspace(-1,1,nx+1); v=np.linspace(-.62,1,ny+1); fx=lambda u,m,k:m*np.sinh(k*u)/np.sinh(k); gx,gy=np.meshgrid(fx(u,20,3.),fx(v,42,3.2),indexing='ij'); x,y=gx.ravel(),gy.ravel(); z=chao_z(x,y); i,j=np.meshgrid(np.arange(nx),np.arange(ny),indexing='ij'); A=(i*(ny+1)+j).ravel(); M=Malha(); M.junta(np.column_stack([x,y,z]),np.column_stack([x,y])/1.7,np.column_stack([A,A+ny+1,A+ny+2,A+1]),'chao',.5); o=M.objeto('Chao'); me=o.data; p=np.column_stack([x,y,0*x]); t=na_trilha(x,y)
    casa=np.linalg.inv(RC)@(np.column_stack([x,y,0*x])-C0).T; perto=1-suave(.0,2.2,np.maximum(np.maximum(-casa[0],casa[0]-LARG),np.maximum(-casa[1],casa[1]-FUNDO))); A2={'trilha':np.clip(t+.45*(1-suave(.5,1.9,np.hypot(x-.1,y-.1))),0,1),'folhas':np.clip(.75+.5*ruido(p,1.1,96,3)-.75*t-.5*(1-suave(.5,1.8,np.hypot(x,y))),0,1),'gelo':np.clip(.5+.8*ruido(p,.8,97,3)-.3*perto,0,1),'poca':np.clip(t*(suave(.05,.35,ruido(p*[1,.55,1],.75,98,2)+.12*np.cos((x-trilha_x(y))*5.2))),0,1)}
    for k,a in A2.items(): me.attributes.new(k,'FLOAT','POINT').data.foreach_set('value',a.astype(np.float32))
    diz('chão',len(me.polygons)); return o
def rolico(M,p0,p1,r0,mat='casca2',seg=36,passo=.05,semente=1,sulco=.10,topo='topo',tinta=.5):
    """tora roliça com casca de verdade e topos com anéis"""
    p0,p1=np.asarray(p0,float),np.asarray(p1,float); c=np.linalg.norm(p1-p0); ex,ey,ez=eixos(p1-p0); k=max(3,int(c/passo)+1); a=np.linspace(0,2*np.pi,seg+1); t=np.linspace(0,1,k); T,AA=np.meshgrid(t,a,indexing='ij'); q=np.column_stack([np.cos(AA.ravel())*1.6,np.sin(AA.ravel())*1.6,T.ravel()*c*1.6]); f=1+sulco*(.6*np.abs(ruido(q*[2.2,2.2,.55],.5,semente,3))*-1+.25+.5*ruido(q,.9,semente+5,2)*.5); R=r0*f; X=p0+(R*np.cos(AA.ravel()))[:,None]*ex+(R*np.sin(AA.ravel()))[:,None]*ey+(T.ravel()*c)[:,None]*ez; U=np.column_stack([AA.ravel()*r0/.42,T.ravel()*c/.42]); i,j=np.meshgrid(np.arange(k-1),np.arange(seg),indexing='ij'); A=(i*(seg+1)+j).ravel(); M.junta(X,U,np.column_stack([A,A+1,A+seg+2,A+seg+1]),mat,tinta)
    for e,s in((0,-1),(k-1,1)):
        an=X[e*(seg+1):e*(seg+1)+seg]; ce=an.mean(0); P=[an]+[ce+(an-ce)*w+s*ez*.004*(1-w) for w in(.9,.6,.3)]; V=np.vstack(P+[[ce+s*ez*.003]]); L=len(P); J=np.arange(seg); F=np.vstack([np.column_stack([l*seg+J,l*seg+(J+1)%seg,(l+1)*seg+(J+1)%seg,(l+1)*seg+J]) for l in range(L-1)]+[np.column_stack([(L-1)*seg+J,(L-1)*seg+(J+1)%seg,np.full(seg,L*seg),np.full(seg,L*seg)])]); W=(V-ce)@np.column_stack([ex,ey]); M.junta(V,W,F if s>0 else F[:,[1,0,3,2]],topo,tinta)
def cunha(M,o,R,raio,alt,a0,a1,semente,claro='claro',fibra=.010,n=17,nz=15,tinta=.5):
    """acha rachada: casca de a0 a a1 (rad) e duas faces de madeira clara com fibras; o = pé do miolo, R = base 3x3 (z = comprimento)"""
    R=np.asarray(R,float); o=np.asarray(o,float); poe=lambda P:P@R+o; t=np.linspace(a0,a1,n); z=np.linspace(0,alt,nz); T,H=np.meshgrid(t,z,indexing='ij'); T,H=T.ravel(),H.ravel(); q=np.column_stack([np.cos(T)*1.6,np.sin(T)*1.6,H*1.4]); rr=raio*(1+.06*ruido(q,.8,semente,2)-.07*np.abs(ruido(q*[2.4,2.4,.6],.45,semente+3,2))); X=np.column_stack([rr*np.cos(T),rr*np.sin(T),H]); i,j=np.meshgrid(np.arange(n-1),np.arange(nz-1),indexing='ij'); A=(i*nz+j).ravel(); F=np.column_stack([A,A+nz,A+nz+1,A+1]); M.junta(poe(X),np.column_stack([T*raio,H])/.40,F,'casca2',tinta); bordas=[]
    for lado,ang in((0,a0),(1,a1)):
        s=np.linspace(0,1,13); Sg,H2=np.meshgrid(s,z,indexing='ij'); Sg,H2=Sg.ravel(),H2.ravel(); e=X.reshape(n,nz,3)[0 if lado==0 else -1]; rb=np.hypot(e[:,0],e[:,1]); d=np.array([math.cos(ang),math.sin(ang),0]); nn=np.array([-math.sin(ang),math.cos(ang),0])*(-1 if lado==0 else 1); L=Sg*np.interp(H2,z,rb); fb=(fibra*ruido(np.column_stack([L*26,H2*2.0,0*L+lado*7]),.5,semente+11,3)+fibra*.8*ruido(np.column_stack([L*6,H2*3,0*L+lado*7]),.5,semente+13,2))*suave(0,.12,Sg)*suave(0,.12,1-Sg); P=L[:,None]*d+fb[:,None]*nn+np.column_stack([0*L,0*L,H2]); B=(np.meshgrid(np.arange(12),np.arange(nz-1),indexing='ij')); C=(B[0]*nz+B[1]).ravel(); G=np.column_stack([C,C+nz,C+nz+1,C+1]); M.junta(poe(P),np.column_stack([L+semente*.13,H2])/.55,G if lado==0 else G[:,::-1],claro,tinta+.04*ruido(P,.1,semente,2)); bordas.append(P.reshape(13,nz,3))
    for k,s in((0,-1),(nz-1,1)):
        an=np.vstack([bordas[0][:,k],X.reshape(n,nz,3)[1:-1,k],bordas[1][::-1,k][:-1]]); ce=an.mean(0); m=len(an); V=np.vstack([an,ce+(an-ce)*.5,[ce]]); J=np.arange(m); F=np.vstack([np.column_stack([J,(J+1)%m,m+(J+1)%m,m+J]),np.column_stack([m+J,m+(J+1)%m,np.full(m,2*m),np.full(m,2*m)])]); M.junta(poe(V),V[:,:2],F if s>0 else F[:,[1,0,3,2]],'topo',tinta)
def euler(rx,ry,rz):
    c,s=np.cos,np.sin; X=np.array([[1,0,0],[0,c(rx),-s(rx)],[0,s(rx),c(rx)]]); Y=np.array([[c(ry),0,s(ry)],[0,1,0],[-s(ry),0,c(ry)]]); Z=np.array([[c(rz),-s(rz),0],[s(rz),c(rz),0],[0,0,1]]); return (Z@Y@X).T
CEPO_ALTO,CEPO_RAIO=.40,.29
def cepo():
    M=Malha(); seg,k=150,26; a=np.linspace(0,2*np.pi,seg+1); t=np.linspace(0,1,k); T,A=np.meshgrid(t,a,indexing='ij'); T,A=T.ravel(),A.ravel(); q=np.column_stack([np.cos(A)*1.8,np.sin(A)*1.8,T*.8]); fur=-np.abs(ruido(q*[2.6,2.6,.5],.42,301,3)); R=CEPO_RAIO*(1+.035*ruido(q,1.6,303,2)+.085*fur+.02+.10*(1-suave(0,.35,T))**2-.012*suave(.93,1,T)); z=-.06+T*(CEPO_ALTO+.06)+.006*ruido(q,.5,305,2)*suave(.9,1,T); M.junta(np.column_stack([R*np.cos(A),R*np.sin(A),z]),np.column_stack([A*CEPO_RAIO/.45,z/.45]),(lambda i:np.column_stack([i,i+1,i+seg+2,i+seg+1]))((np.arange(k-1)[:,None]*(seg+1)+np.arange(seg)).ravel()),'casca2',.5+.10*fur)
    # topo: anéis no material; rachaduras e cortes de machado na malha
    m=46; w=np.linspace(1,0,m)**.8; bx,by,bz=(R*np.cos(A)).reshape(k,-1)[-1],(R*np.sin(A)).reshape(k,-1)[-1],z.reshape(k,-1)[-1]; W,J=np.meshgrid(w,np.arange(seg+1),indexing='ij'); x,y=(W*bx[J]).ravel(),(W*by[J]).ravel(); zz=(W*bz[J]+(1-W)*CEPO_ALTO).ravel(); an=np.arctan2(y,x); rr=np.hypot(x,y); h=.0035*ruido(np.column_stack([x,y,0*x]),.05,310,3)-.004*suave(.85,1,W.ravel())
    for g in range(7): c=r.uniform(-np.pi,np.pi); d=np.abs(np.angle(np.exp(1j*(an-c-.18*ruido(np.column_stack([rr*12,0*rr+g,0*rr]),.7,320+g,2)))))*rr; h-=.016*np.exp(-(d/.0035)**2)*suave(.03,.10,rr)*r.uniform(.4,1.)
    for g in range(17): c=r.uniform(0,np.pi); px,py=r.normal(0,.085,2); u=(x-px)*np.cos(c)+(y-py)*np.sin(c); v=-(x-px)*np.sin(c)+(y-py)*np.cos(c); h-=r.uniform(.006,.016)*np.exp(-(v/.0032)**2)*suave(0,.02,.055-np.abs(u))
    M.junta(np.column_stack([x,y,zz+h]),np.column_stack([x,y]),(lambda i:np.column_stack([i,i+1,i+seg+2,i+seg+1]))((np.arange(m-1)[:,None]*(seg+1)+np.arange(seg)).ravel()),'topo',.5+suave(0,.012,-h)*-.25); o=M.objeto('Cepo'); diz('cepo',len(o.data.polygons)); return o
def tora():
    """as duas metades que se separam no golpe; origem no pé do miolo"""
    for nome,a0,a1,s in(('metade_a',-np.pi/2,np.pi/2,5),('metade_b',np.pi/2,3*np.pi/2,7)): M=Malha(); cunha(M,(0,0,0),np.eye(3),.105,.37,a0,a1,s,n=35,nz=31,fibra=.009); M.objeto(nome)
def pilha():
    M=Malha(); q=np.random.default_rng(5); cx,cy=-1.72,1.15; comp=.42; dirp=math.radians(-28); L=np.array([math.cos(dirp),math.sin(dirp),0]); E=np.array([-math.sin(dirp),math.cos(dirp),0]); n=0       # L: ao longo da pilha, E: comprimento das achas
    for lin in range(5):
        for col in range(10-lin*2+(lin>2)):
            p=np.array([cx,cy,0])+L*((col-(9-lin*2)/2)*.185+q.uniform(-.02,.02))+E*q.uniform(-.06,.06); z=float(chao_z(p[0],p[1])[0])+.075+lin*.135; g=q.uniform(0,6.28); ab=q.choice([1.35,1.8,2.4,3.1]); ez=E*(1 if q.random()<.5 else -1)+q.normal(0,.06,3); ez/=np.linalg.norm(ez); ex=np.cross([0,0,1],ez); ex/=np.linalg.norm(ex); ey=np.cross(ez,ex); R0=np.array([ex,ey,ez]); o=np.array([p[0],p[1],z])-ez*comp/2
            if q.random()<.22 and lin<3: rolico(M,o,o+ez*comp,q.uniform(.075,.095),seg=26,semente=int(q.integers(999)))
            else: ce=.055; ga=g+ab/2; o=o-(ex*math.cos(ga)+ey*math.sin(ga))*ce; cunha(M,o,R0,q.uniform(.105,.135),comp*q.uniform(.92,1.05),g,g+ab,int(q.integers(999)),n=11,nz=9,tinta=.5+q.uniform(-.12,.08))
            n+=1
    for p,d,rr in(((-2.75,.95,.10),(.35,1.05,.02),.125),((-2.55,1.25,.31),(.25,1.1,-.03),.11),((-3.05,1.3,.09),(.2,1.1,0),.10)): rolico(M,p,np.array(p)+d,rr,semente=int(q.integers(999)),seg=40)
    for p,g,ab,t in(((-.62,-.30,.045),.3,2.4,.8),((.42,-.42,.05),1.2,2.9,2.2),((-.95,.25,.05),2.,2.2,-.5),((.72,-.05,.045),.2,2.,1.4)): R0=np.array([[math.sin(t),-math.cos(t),0],[0,0,1],[-math.cos(t),-math.sin(t),0]]); R0[2]=np.cross(R0[0],R0[1]); cunha(M,np.array(p)+[0,0,float(chao_z(p[0],p[1])[0])],R0,.11,.36,g,g+ab,int(q.integers(999)),n=13,nz=11)
    o=M.objeto('Pilha'); diz('pilha',n,len(o.data.polygons))
def miudos():
    q=np.random.default_rng(11); M=Malha()
    # cavacos em volta do cepo
    for _ in range(430):
        d=abs(q.normal(0,.42))+.30; a=q.uniform(0,6.283); x,y=d*math.cos(a),d*math.sin(a)*.95; z=float(chao_z(x,y)[0])+q.uniform(.004,.016); c=q.uniform(.018,.055); t=q.uniform(0,6.283); b=np.array([math.cos(t),math.sin(t),q.normal(0,.22)])*c; peca(M,np.array([x,y,z])-b,np.array([x,y,z])+b,q.uniform(.010,.034),q.uniform(.003,.008),'claro',passo=.03,chanfro=.001,nx=2,ny=1,torto=.003,bruto=.002,tinta=q.uniform(.34,.60),quebra=(.012,.012))
    # gravetos
    for _ in range(230):
        x,y=q.uniform(-6,7),q.uniform(-3,9); z=float(chao_z(x,y)[0])+.006; c=q.uniform(.08,.38); t=q.uniform(0,6.283); b=np.array([math.cos(t),math.sin(t),q.normal(0,.05)])*c; cano(M,[np.array([x,y,z])-b,np.array([x,y,z+q.uniform(0,.02)])+[q.normal(0,.02),q.normal(0,.02),0],np.array([x,y,z])+b],[.006,.005,.002],'casca2',5,q.uniform(.3,.55),liso=2)
    # tronco caído à direita e cerca
    rolico(M,(2.35,1.35,.10),(4.9,2.55,.20),.135,semente=77,seg=40,sulco=.16)
    for a,b,rr in(((3.0,1.70,.2),(2.75,2.25,.75),.03),((3.7,1.98,.25),(4.0,1.45,.62),.026),((4.3,2.25,.25),(4.35,2.8,.9),.028)): cano(M,[a,(np.array(a)+b)/2+q.normal(0,.05,3),b],[rr,rr*.7,rr*.3],'casca2',8,.45,liso=3)
    ps=[(3.3,6.6),(4.9,8.0),(6.5,9.5),(8.2,11.0),(9.9,12.6),(1.75,8.9)]
    for k,(x,y) in enumerate(ps): z=float(chao_z(x,y)[0]); viga(M,(x,y,z-.2),(x+q.normal(0,.04),y,z+1.0+q.uniform(-.1,.15)),.10,.10,torto=.03,quebra=(0,.08))
    for a,b in zip(ps[:4],ps[1:5]):
        for h in(.42,.80): za,zb=float(chao_z(*a)[0]),float(chao_z(*b)[0]); viga(M,(a[0]-.1,a[1]-.09,za+h+q.uniform(-.05,.05)),(b[0]+.1,b[1]-.09,zb+h+q.uniform(-.08,.08)),.07,.09,torto=.05,bruto=.02)
    # pedras soltas
    for _ in range(90): x,y=q.uniform(-7,8),q.uniform(-3.5,12); s=q.uniform(.03,.14)*(1+(q.random()<.12)*1.6); pedra(M,(x,y,float(chao_z(x,y)[0])+s*.12),(s*1.3,s,s*.7),mat=('pa','pc')[int(q.integers(2))],n=6,bruto=.10,lascas=5,tinta=q.uniform(.34,.55))
    o=M.objeto('Miudos'); diz('miúdos',len(o.data.polygons))
    # folhas secas: lâminas dobradas
    N=15000; x=q.normal(.5,4.6,N); y=q.uniform(-4.2,13,N); t=na_trilha(x,y); d=np.hypot(x,y); p=np.column_stack([x,y,0*x]); ok=(q.random(N)<np.clip(.85+.6*ruido(p,1.1,96,3)-.70*t,.06,1))&(d>.38); x,y=x[ok],y[ok]; N=len(x); z=chao_z(x,y); a=q.uniform(0,6.283,N); c=q.uniform(.022,.055,N); w=c*q.uniform(.45,.75,N); inc=q.normal(0,.28,(N,2)); dob=q.uniform(.1,.9,N); cu=q.uniform(-.5,.8,N); V=[]; G=[(-1,0,0),(-.35,-1,1),(-.35,0,0),(-.35,1,1),(.45,-.85,1),(.45,0,0),(.45,.85,1),(1.1,0,0)]
    for l,s,b in G: X=l*c; Y=s*w*.5; Z=b*dob*w*.35+cu*c*.35*(l*l); X2=X; Z2=Z+X*inc[:,0]+Y*inc[:,1]+.010+np.abs(inc[:,0])*c*.6; V.append(np.column_stack([x+X2*np.cos(a)-Y*np.sin(a),y+X2*np.sin(a)+Y*np.cos(a),z+Z2]))
    V=np.stack(V,1).reshape(-1,3); F0=np.array([(0,1,2,2),(0,2,3,3),(1,4,5,2),(2,5,6,3),(4,7,5,5),(5,7,6,6)]); F=(np.arange(N)[:,None,None]*8+F0).reshape(-1,4); me=bpy.data.meshes.new('Folhas'); tri=F[:,2]==F[:,3]; L=[tuple(f[:3]) if k else tuple(f) for f,k in zip(F.tolist(),tri)]; me.from_pydata(V.tolist(),[],L); pal=np.array([[.115,.062,.028],[.075,.045,.026],[.155,.090,.038],[.050,.036,.026],[.12,.095,.05]]); cc=pal[q.integers(0,5,N)]*q.uniform(.5,1.35,N)[:,None]; at=me.attributes.new('cor','FLOAT_COLOR','POINT'); at.data.foreach_set('color',np.repeat(np.column_stack([cc,np.ones(N)]),8,0).astype(np.float32).ravel()); me.materials.append(mat_fio('Folha',.75)); o=bpy.data.objects.new('Folhas',me); bpy.context.scene.collection.objects.link(o); diz('folhas',N)
def capim():
    q=np.random.default_rng(13); Ps,Rs,Cs=[],[],[]; k=6; t=np.linspace(0,1,k); x=np.r_[q.uniform(-7,9,1500),q.normal(-3,1.3,240),q.uniform(-2.5,3.5,160)]; y=np.r_[q.uniform(-3.8,12,1500),q.normal(3.8,1.5,240),q.uniform(-3.4,-1.5,160)]; tr=na_trilha(x,y); d=np.hypot(x-.15,y-.1); ok=(tr<.28)&(d>1.15)&(ruido(np.column_stack([x,y,0*x]),1.5,99,2)>-.18); x,y=x[ok],y[ok]
    for a,b in zip(x,y):
        n=int(q.uniform(22,60)); L=q.uniform(.10,.34)*(1.25 if b>2 else .8); s=q.normal(0,.055,(n,2)); px,py=a+s[:,0],b+s[:,1]; z=chao_z(px,py); an=np.arctan2(s[:,1],s[:,0])+q.normal(0,.6,n); ab=q.uniform(.15,1.1,n); l=L*q.uniform(.45,1.15,n); P=np.zeros((n,k,3))
        for i in range(k): h=l*(t[i]-.28*ab*t[i]**2.2); f=l*ab*.75*t[i]**1.9; P[:,i]=np.column_stack([px+f*np.cos(an),py+f*np.sin(an),z+h-.01])
        Ps.append(P); Rs.append(np.outer(q.uniform(.0010,.0021,n),[1,1,.9,.75,.5,.15])); w=q.uniform(0,1,(n,1)); g=q.uniform(0,1); Cs.append((np.array([.155,.125,.070])*w+np.array([.085,.075,.045])*(1-w))*(1-.55*g)+np.array([.058,.072,.028])*.55*g*q.uniform(.7,1.3,(n,1)))
    f=fios('Capim',np.concatenate(Ps),np.concatenate(Rs),np.concatenate(Cs),mat_fio()); diz('capim',len(x),'tufos',len(f.data.curves))
def mata():
    """abetos de verdade (Poly Haven, CC0) repetidos; a trilha e o quintal ficam livres"""
    q=np.random.default_rng(21); PH='/home/user/ph/'; mol=[]
    for a,ls in(('fir_tree_01','abc'),('fir_sapling_medium','abc')):
        with bpy.data.libraries.load(PH+a+'/'+a+'_1k.blend') as (de,pa): pa.objects=[f'{a}_{l}_LOD1' for l in ls]
        mol+=[(o.name,o) for o in pa.objects]
    for m in {m for _,o in mol for m in o.data.materials}:
        nm0=m.name.split('.')[0]; ar='fir_sapling_medium' if nm0.startswith('fir_sap') else 'fir_tree_01'; pe=nm0[len(ar)+1:]; pe={'dead_branches':'bark','branches_dead':'branches'}.get(pe,pe); T={k:(bpy.data.images.load(PH+ar+'/textures/'+ar+'_'+pe+k+'_1k.png',check_existing=True) if os.path.exists(PH+ar+'/textures/'+ar+'_'+pe+k+'_1k.png') else None) for k in('_diff','_alpha','_nor_gl','_rough')}; m.use_nodes=True; n=m.node_tree.nodes; n.clear(); L=m.node_tree.links.new; out=n.new('ShaderNodeOutputMaterial'); b=n.new('ShaderNodeBsdfPrincipled'); L(b.outputs[0],out.inputs[0]); b.inputs['Specular IOR Level'].default_value=.3
        def tex(i,cor): x=n.new('ShaderNodeTexImage'); x.image=i; i.colorspace_settings.name='sRGB' if cor else 'Non-Color'; return x.outputs[0]
        folha=T['_alpha'] is not None; mu=n.new('ShaderNodeVectorMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=(.62,.70,.62) if folha else (.55,.55,.58); L(tex(T['_diff'],True),mu.inputs[0]); L(mu.outputs[0],b.inputs['Base Color'])
        if T['_rough']: L(tex(T['_rough'],False),b.inputs['Roughness'])
        if T['_nor_gl']: nm=n.new('ShaderNodeNormalMap'); L(tex(T['_nor_gl'],False),nm.inputs[1]); L(nm.outputs[0],b.inputs['Normal'])
        if folha: L(tex(T['_alpha'],False),b.inputs['Alpha'])
        diz('material',m.name,{k:bool(v) for k,v in T.items()})
    g=[o for n,o in mol if n.startswith('fir_tree')]; pq=[o for n,o in mol if n.startswith('fir_sap')]; pos=[]
    def poe(o,x,y,e,inc=.0): p=bpy.data.objects.new('Abeto',o.data); p.location=(x,y,float(chao_z(x,y)[0])-.08); p.scale=(e,e,e*q.uniform(.95,1.12)); p.rotation_euler=(q.normal(0,.02)+inc,q.normal(0,.02),q.uniform(0,6.283)); bpy.context.scene.collection.objects.link(p); pos.append((x,y))
    livre=lambda x,y,d:all((x-a)**2+(y-b)**2>d*d for a,b in pos)
    def fora_casa(x,y): c=np.linalg.inv(RC)@(np.array([x,y,0])-C0); return not(-3.2<c[0]<LARG+1.6 and -4.5<c[1]<FUNDO+1.8)
    for x,y,k,e in((-7.4,3.0,0,1.15),(6.1,4.3,1,1.3),(8.6,7.8,0,1.1),(4.6,14.5,2,1.2),(-9.8,8.5,2,1.1),(11.5,3.2,2,1.2)): poe(g[k],x,y,e)
    for _ in range(4000):
        if len(pos)>150: break
        y=q.uniform(9,48); x=q.uniform(-.95,1.05)*(9+y*.75)+trilha_x(0)*.5
        if abs(x-trilha_x(y))<2.6+.06*y or not fora_casa(x,y) or not livre(x,y,2.3+.03*y): continue
        if q.random()<.74: poe(g[int(q.integers(3))],x,y,q.uniform(.85,1.35))
        else: poe(pq[int(q.integers(3))],x,y,q.uniform(.5,1.05))
    for x,y,e in((3.0,11.5,.45),(-8.2,5.6,.5),(7.2,5.9,.4),(5.4,10.6,.55),(9.4,5.2,.6)): poe(pq[int(q.integers(3))],x,y,e)
    diz('mata',len(pos),'faces dos moldes',sum(len(o.data.polygons) for _,o in mol)); [bpy.data.objects.remove(o) for _,o in mol]
# ------------------------------------------------ acabamento dos materiais
def acabamento():
    def no(m,t,**k):
        x=m.node_tree.nodes.new(t)
        for a,v in k.items(): setattr(x,a,v)
        return x
    def conta(m,op,a,b=0.,c=None,clamp=False):
        x=no(m,'ShaderNodeMath',operation=op,use_clamp=clamp)
        for i,v in enumerate((a,b) if c is None else (a,b,c)): (m.node_tree.links.new(v,x.inputs[i]) if hasattr(v,'is_linked') else setattr(x.inputs[i],'default_value',v))
        return x.outputs[0]
    def faixa(m,v,a,b): x=no(m,'ShaderNodeMapRange',interpolation_type='SMOOTHSTEP'); m.node_tree.links.new(v,x.inputs[0]); x.inputs[1].default_value=a; x.inputs[2].default_value=b; return x.outputs[0]
    def mix(m,f,a,b):
        x=no(m,'ShaderNodeMix',data_type='RGBA'); S=[i for i in x.inputs if i.enabled]
        for i,v in zip(S,(f,a,b)): (m.node_tree.links.new(v,i) if hasattr(v,'is_linked') else setattr(i,'default_value',v if not isinstance(v,tuple) else (*v,1)))
        return next(o for o in x.outputs if o.enabled)
    def ruidoso(m,e,det=5,vec=None,rug=.55): x=no(m,'ShaderNodeTexNoise'); x.inputs['Scale'].default_value=e; x.inputs['Detail'].default_value=det; x.inputs['Roughness'].default_value=rug; (m.node_tree.links.new(vec,x.inputs[0]) if vec else None); return x.outputs[0]
    pr=lambda m:next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'); de=lambda i:i.links[0].from_socket if i.is_linked else i.default_value
    liga=lambda m,a,b:m.node_tree.links.new(a,b)
    for nome in('pa','pb','pc','junta','trave','tabua','casca2'):                    # musgo no que olha para cima e no pé das paredes
        m=bpy.data.materials.get(nome)
        if not m: continue
        b=pr(m); geo=no(m,'ShaderNodeNewGeometry'); sp=no(m,'ShaderNodeSeparateXYZ'); liga(m,geo.outputs['Normal'],sp.inputs[0]); ps=no(m,'ShaderNodeSeparateXYZ'); liga(m,geo.outputs['Position'],ps.inputs[0]); n1=ruidoso(m,1.7,6,geo.outputs['Position']); n2=ruidoso(m,38.,3,geo.outputs['Position'])
        k={'pa':.55,'pb':.55,'pc':.6,'junta':.9,'trave':.35,'tabua':.30,'casca2':.45}[nome]; cima=faixa(m,sp.outputs[2],.15,.95); pe=conta(m,'SUBTRACT',1.,faixa(m,ps.outputs[2],.0,1.1)); f=conta(m,'MULTIPLY',conta(m,'MULTIPLY',conta(m,'ADD',cima,conta(m,'MULTIPLY',pe,.55)),faixa(m,n1,.44,.66)),conta(m,'MULTIPLY',faixa(m,n2,.30,.62),k),clamp=True); c=de(b.inputs['Base Color']); liga(m,mix(m,f,c,(.052,.064,.022)),b.inputs['Base Color'])
    # topo das toras: anéis, raios e escurecido na borda
    m=bpy.data.materials.get('topo')
    if m:
        b=pr(m); uv=no(m,'ShaderNodeUVMap'); dn=ruidoso(m,9.,4,uv.outputs[0]); ln=no(m,'ShaderNodeVectorMath',operation='LENGTH'); liga(m,uv.outputs[0],ln.inputs[0]); rr=conta(m,'ADD',ln.outputs['Value'],conta(m,'MULTIPLY',conta(m,'SUBTRACT',dn,.5),.030)); an=conta(m,'MULTIPLY_ADD',conta(m,'SINE',conta(m,'MULTIPLY',rr,1150.)),.5,.5); an2=conta(m,'MULTIPLY_ADD',conta(m,'SINE',conta(m,'MULTIPLY',rr,270.)),.5,.5); fi=ruidoso(m,160.,4,uv.outputs[0]); su=ruidoso(m,6.5,5,uv.outputs[0]); at=no(m,'ShaderNodeAttribute',attribute_name='tinta')
        c=mix(m,conta(m,'ADD',conta(m,'MULTIPLY',an,.55),conta(m,'MULTIPLY',an2,.35)),(.300,.205,.120),(.150,.092,.050)); c=mix(m,faixa(m,su,.42,.70),c,(.105,.080,.058)); x=no(m,'ShaderNodeVectorMath',operation='SCALE'); liga(m,c,x.inputs[0]); liga(m,conta(m,'MULTIPLY',conta(m,'MULTIPLY_ADD',at.outputs['Fac'],1.9,.02),conta(m,'MULTIPLY_ADD',fi,.7,.65)),x.inputs['Scale']); liga(m,x.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.78; bu=no(m,'ShaderNodeBump'); bu.inputs['Strength'].default_value=.35; bu.inputs['Distance'].default_value=.002; liga(m,conta(m,'ADD',an,fi),bu.inputs['Height']); liga(m,bu.outputs[0],b.inputs['Normal'])
    # chão: barro, trilha pisada, folhas, geada e poças
    m=bpy.data.materials.get('chao')
    if m:
        n=m.node_tree.nodes; n.clear(); out=no(m,'ShaderNodeOutputMaterial'); b=no(m,'ShaderNodeBsdfPrincipled'); liga(m,b.outputs[0],out.inputs[0]); uv=no(m,'ShaderNodeUVMap'); geo=no(m,'ShaderNodeNewGeometry'); at={k:no(m,'ShaderNodeAttribute',attribute_name=k).outputs['Fac'] for k in('trilha','folhas','gelo','poca')}
        def tx(t,q,esc,cor): v=no(m,'ShaderNodeVectorMath',operation='SCALE'); liga(m,uv.outputs[0],v.inputs[0]); v.inputs['Scale'].default_value=esc; x=no(m,'ShaderNodeTexImage'); x.image=bpy.data.images.load(os.path.join(base.FONTES,'texturas',t,q+'.jpg'),check_existing=True); x.image.colorspace_settings.name='sRGB' if cor else 'Non-Color'; liga(m,v.outputs[0],x.inputs[0]); return x.outputs[0]
        def pinta(c,k): x=no(m,'ShaderNodeVectorMath',operation='MULTIPLY'); liga(m,c,x.inputs[0]); x.inputs[1].default_value=k; return x.outputs[0]
        T=('forest_ground_04_1k','stony_dirt_path_1k','forest_leaves_03_1k'); C=[pinta(tx(T[0],'cor',1.,True),(.36,.35,.34)),pinta(tx(T[1],'cor',.9,True),(.62,.60,.60)),pinta(tx(T[2],'cor',1.25,True),(.78,.62,.52))]; N=[tx(t,'normal',e,False) for t,e in zip(T,(1.,.9,1.25))]; O=[tx(t,'orm',e,False) for t,e in zip(T,(1.,.9,1.25))]; big=ruidoso(m,1.3,5,geo.outputs['Position']); f1=faixa(m,conta(m,'ADD',at['trilha'],conta(m,'MULTIPLY',conta(m,'SUBTRACT',big,.5),.7)),.30,.70); f2=faixa(m,conta(m,'ADD',at['folhas'],conta(m,'MULTIPLY',conta(m,'SUBTRACT',ruidoso(m,7.,5,geo.outputs['Position']),.5),1.1)),.45,.75)
        c=mix(m,f2,mix(m,f1,C[0],C[1]),C[2]); nn=mix(m,f2,mix(m,f1,N[0],N[1]),N[2]); oo=mix(m,f2,mix(m,f1,O[0],O[1]),O[2]); s=no(m,'ShaderNodeSeparateColor'); liga(m,oo,s.inputs[0]); esc=no(m,'ShaderNodeVectorMath',operation='SCALE'); liga(m,c,esc.inputs[0]); liga(m,conta(m,'MULTIPLY_ADD',big,.9,.42),esc.inputs['Scale']); molh=faixa(m,at['poca'],.25,.80); umido=conta(m,'MULTIPLY',faixa(m,at['poca'],.0,.45),.55); ge=conta(m,'MULTIPLY',conta(m,'MULTIPLY',faixa(m,conta(m,'ADD',at['gelo'],conta(m,'MULTIPLY',conta(m,'SUBTRACT',ruidoso(m,24.,6,geo.outputs['Position'],.7),.5),1.6)),.62,1.05),.62),conta(m,'SUBTRACT',1.,molh))
        c2=mix(m,conta(m,'MAXIMUM',molh,umido),esc.outputs[0],(.014,.012,.011)); c3=mix(m,ge,c2,(.44,.48,.55)); liga(m,c3,b.inputs['Base Color']); liga(m,conta(m,'MULTIPLY',conta(m,'MULTIPLY',s.outputs[1],.95),conta(m,'SUBTRACT',1.,conta(m,'MULTIPLY',conta(m,'MAXIMUM',molh,conta(m,'MULTIPLY',umido,.8)),.94))),b.inputs['Roughness']); nm=no(m,'ShaderNodeNormalMap'); liga(m,nn,nm.inputs[1]); liga(m,conta(m,'MULTIPLY',conta(m,'SUBTRACT',1.,molh),1.1),nm.inputs[0]); liga(m,nm.outputs[0],b.inputs['Normal']); b.inputs['Specular IOR Level'].default_value=.45
    m=bpy.data.materials.get('vidro_velho')
    if m: b=pr(m); b.inputs['Roughness'].default_value=.12; b.inputs['Specular IOR Level'].default_value=.6
def quintal(): chao(); cepo(); tora(); pilha(); miudos(); capim()
MATERIAIS['vidro_velho']=('*cera','1k',(.012,.014,.018),.25,0.)
if __name__=='__main__':
    dst=sys.argv[1]; quais=sys.argv[2].split(',') if len(sys.argv)>2 else ['paredes','telhado','empenas','quintal','mata','acabamento']; [globals()[q]() for q in quais]; bpy.ops.wm.save_as_mainfile(filepath=dst); diz('salvo')
