# v6: rosto sem a claridade da luz da roupa, testa detalhada, pescoço com pele e cabelo em mechas marcadas.
# No Blender, sem instalar nada: blender -b --python rosto_v6.py -- <Lio_cutscene_v5.blend> <saida.blend>   (caminhos completos; as texturas *_v6*.png e bracos_v6.npz ficam ao lado deste arquivo)
import bpy,sys,time,numpy as np
from mathutils import Matrix
if '--' in sys.argv: sys.argv=sys.argv[:1]+sys.argv[sys.argv.index('--')+1:]
try: from scipy.spatial import cKDTree
except ImportError:                                                    # o Python do Blender não traz o scipy
    from mathutils.kdtree import KDTree
    class cKDTree:
        def __init__(s,P):
            s.P=np.asarray(P,float); s.t=None
            if s.P.shape[1]==3: s.t=KDTree(len(s.P)); [s.t.insert(p,i) for i,p in enumerate(s.P.tolist())]; s.t.balance()
        def query(s,Q,k=1):
            Q=np.asarray(Q,float)
            if s.t is not None and k==1: f=s.t.find; r=[f(q)[1:] for q in Q.tolist()]; return np.array([x[1] for x in r]),np.array([x[0] for x in r])
            if s.t is not None:
                d=np.zeros((len(Q),k),'f'); i=np.zeros((len(Q),k),'i')
                for j,q in enumerate(Q.tolist()): r=s.t.find_n(q,k); i[j]=[x[1] for x in r]; d[j]=[x[2] for x in r]
                return d,i
            d=np.zeros(len(Q)); i=np.zeros(len(Q),int); p2=(s.P**2).sum(1)
            for a in range(0,len(Q),4000): q=Q[a:a+4000]; D=(q**2).sum(1)[:,None]+p2[None]-2*q@s.P.T; i[a:a+4000]=D.argmin(1); d[a:a+4000]=np.sqrt(np.maximum(D.min(1),0))
            return d,i
import os; RAIZ=os.path.join(os.path.dirname(os.path.abspath(__file__)),''); T0=time.time(); bpy.ops.wm.open_mainfile(filepath=os.path.abspath(sys.argv[1])); S=bpy.context.scene; arm=bpy.data.objects['Esqueleto']; R=np.random.default_rng(61)
sm=lambda v:np.clip(v,0,1)**2*(3-2*np.clip(v,0,1)); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
# olhar reto: tira a inclinação do rosto para baixo
PBn=arm.pose.bones; bpy.context.view_layer.update(); p=PBn['Head']; Mh=p.matrix.copy(); q0=Mh.to_translation(); p.matrix=Matrix.Translation(q0)@Matrix.Rotation(np.radians(-3.),4,'X')@Matrix.Translation(-q0)@Mh; bpy.context.view_layer.update(); GIRO=Matrix.Rotation(np.radians(-20.),4,'Z')
# ---------------- luz: a da roupa deixa de bater na cabeça; o rosto ganha as suas, mais fracas
CAB=[o for o in bpy.data.objects if o.type in('MESH','CURVES') and (o.parent_bone=='Head' or o.name.split('.')[0] in('Cabeca','Olho','Cornea','Caruncula'))]
def grupo(nome,estado):
    c=bpy.data.collections.new(nome); [c.objects.link(o) for o in CAB]
    for k in c.collection_objects: k.light_linking.link_state=estado
    return c
fora,so=grupo('Luz: tudo menos a cabeca','EXCLUDE'),grupo('Luz: so a cabeca','INCLUDE'); LK=bpy.data.collections['Luzes e camera']
for n,novo,en in(('a','a.008',185.),('a.001','a.006',20.),('a.002','a.009',12.),('a.003','a.010',9.),('a.004','a.007',15.),('a.005',None,0)):
    o=bpy.data.objects[n]; o.light_linking.receiver_collection=fora
    if novo: l=o.data.copy(); l.name=novo+' rosto'; l.energy=en; k=bpy.data.objects.new(novo,l); LK.objects.link(k); k.matrix_world=Matrix.Translation((0,-.05,0))@GIRO@Matrix.Translation((0,.05,0))@o.matrix_world; k.light_linking.receiver_collection=so
# ---------------- pele
m=bpy.data.materials['PeleLio']; t=m.node_tree; bs=next(n for n in t.nodes if n.type=='BSDF_PRINCIPLED')
for n in t.nodes:
    if n.type=='TEX_IMAGE' and n.image and 'v4' in n.image.name and ('cor' in n.image.name or 'relevo' in n.image.name): i=bpy.data.images.load(RAIZ+n.image.name.split('.png')[0].replace('v4','v6')+'.png'); i.colorspace_settings.name=n.image.colorspace_settings.name; n.image=i; i.pack()
def no(tipo,**k):
    n=t.nodes.new('ShaderNode'+tipo); [setattr(n,a,b) for a,b in k.items()]; return n
def liga(a,b): t.links.new(a,b)
def mist(modo,f,a,b):
    n=no('Mix',data_type='RGBA',blend_type=modo); (liga(f,n.inputs[0]) if hasattr(f,'links') or hasattr(f,'is_linked') else setattr(n.inputs[0],'default_value',f)); liga(a,n.inputs[6]); (liga(b,n.inputs[7]) if hasattr(b,'is_linked') else setattr(n.inputs[7],'default_value',b)); return n.outputs[2]
def conta(op,a,b=None):
    n=no('Math',operation=op)
    for i,x in enumerate((a,b)):
        if x is not None: (liga(x,n.inputs[i]) if hasattr(x,'is_linked') else setattr(n.inputs[i],'default_value',x))
    return n.outputs[0]
def faixa(x,a,b,c=0.,d=1.): n=no('MapRange',interpolation_type='SMOOTHSTEP'); liga(x,n.inputs[0]); [setattr(n.inputs[i+1],'default_value',v) for i,v in enumerate((a,b,c,d))]; return n.outputs[0]
re=no('Attribute',attribute_name='rest').outputs['Vector']; vi=conta('SUBTRACT',1.,no('Attribute',attribute_name='visto').outputs['Fac'])
def ruido(esc,det=4,rug=.6,mp=None):
    v=re
    if mp: q=no('Mapping'); q.inputs['Scale'].default_value=mp; liga(re,q.inputs[0]); v=q.outputs[0]
    n=no('TexNoise'); n.inputs['Scale'].default_value=esc; n.inputs['Detail'].default_value=det; n.inputs['Roughness'].default_value=rug; liga(v,n.inputs['Vector']); return n.outputs[0]
cor=bs.inputs['Base Color'].links[0].from_socket; cor=mist('MULTIPLY',1.,cor,(.925,.885,.855,1))
pe=mist('MIX',faixa(ruido(38,5),.34,.68),cor,cor); pc=mist('MULTIPLY',1.,cor,(.80,.66,.60,1)); cor2=mist('MIX',faixa(ruido(38,5),.40,.72,0,.75),cor,pc); pd=mist('MULTIPLY',1.,cor2,(.74,.70,.66,1)); cor2=mist('MIX',faixa(ruido(260,3),.55,.75,0,.55),cor2,pd); cor2=mist('MULTIPLY',1.,cor2,(.80,.79,.80,1)); cor=mist('MIX',vi,cor,cor2); liga(cor,bs.inputs['Base Color'])
nm=bs.inputs['Normal'].links[0].from_socket
def relevo(alt,dist,forca,ant): b=no('Bump'); b.inputs['Distance'].default_value=dist; (liga(forca,b.inputs['Strength']) if hasattr(forca,'is_linked') else setattr(b.inputs['Strength'],'default_value',forca)); liga(alt,b.inputs['Height']); liga(ant,b.inputs['Normal']); return b.outputs[0]
vo=no('TexVoronoi'); vo.feature='F1'; vo.inputs['Scale'].default_value=820; liga(re,vo.inputs['Vector'])
for alt,d_,f_ in((faixa(vo.outputs['Distance'],0,.55),.00026,.55),(ruido(1.,5,.6,(26,26,210)),.0016,.42),(ruido(190,4,.65),.0007,.5)): nm=relevo(alt,d_,conta('MULTIPLY',vi,f_),nm)
liga(nm,bs.inputs['Normal'])
me=bpy.data.objects['Cabeca'].data; nv=len(me.vertices); co=np.zeros(nv,'f'); me.attributes['couro'].data.foreach_get('value',co); re_=np.zeros(nv*3,'f'); me.attributes['rest'].data.foreach_get('vector',re_); re_=re_.reshape(-1,3); d_,_i=cKDTree(re_[co<.5]).query(re_); fr_=sm((-.02-re_[:,1])/.05); co=np.minimum(co,sm((d_-.0015)/(.004+.012*fr_))); me.attributes['couro'].data.foreach_set('value',co.astype('f'))      # a pele aparece entre as primeiras raízes, em vez de uma faixa escura
print('OK pele',round(time.time()-T0,1))
# ---------------- cabelo
def le(o):
    c=o.data; n=len(c.points); p=np.zeros(n*3,'f'); c.attributes['position'].data.foreach_get('vector',p); r=np.zeros(n,'f'); c.attributes['radius'].data.foreach_get('value',r); e=np.zeros(n,'f'); c.attributes['mel'].data.foreach_get('value',e); of=np.zeros(len(c.curves)+1,'i'); c.curve_offset_data.foreach_get('value',of); s=np.diff(of); q=np.r_[0,np.where(np.diff(s))[0]+1,len(s)]
    hb=arm.data.bones['Head']; M=np.array(arm.matrix_world@hb.matrix_local@Matrix.Translation((0,hb.length,0))@o.matrix_parent_inverse@o.matrix_basis); p=p.reshape(-1,3)@M[:3,:3].T+M[:3,3]; L=[]
    for a,b in zip(q[:-1],q[1:]): k=s[a]; j=slice(of[a],of[b]); L.append([p[j].reshape(b-a,k,3).astype(float),r[j].reshape(b-a,k).astype(float),e[j].reshape(b-a,k)[:,0].astype(float)])
    return L,M
def escreve(o,L,M,nome):
    Mi=np.linalg.inv(M); c=bpy.data.hair_curves.new(nome); c.add_curves([x[0].shape[1] for x in L for _ in range(len(x[0]))]); P=np.concatenate([x[0].reshape(-1,3) for x in L]); P=P@Mi[:3,:3].T+Mi[:3,3]; c.attributes['position'].data.foreach_set('vector',P.astype('f').ravel()); (c.attributes.get('radius') or c.attributes.new('radius','FLOAT','POINT')).data.foreach_set('value',np.concatenate([x[1].ravel() for x in L]).astype('f')); c.attributes.new('mel','FLOAT','POINT').data.foreach_set('value',np.concatenate([np.repeat(x[2],x[0].shape[1]) for x in L]).astype('f')); mt=o.data.materials[0]; v=o.data; c.materials.append(mt); o.data=c; bpy.data.hair_curves.remove(v)
def mecha(P,nc,f0,f1,ini=.22,js=(.3,.65)):                            # cada fio se junta ao fio-guia da sua mecha
    n,k,_=P.shape; nc=int(min(nc,n)); g=R.choice(n,nc,replace=False); F=np.concatenate([P[:,int(j*(k-1))] for j in js],1); _,i=cKDTree(F[g]).query(F); c=R.uniform(f0,f1,nc)[i][:,None]*sm(np.linspace(0,1,k)/ini)[None]; return P+(P[g][i]-P)*c[...,None],i,nc
def tom(nc,claro,medio=.24):                                          # um tom por mecha: escuro, médio ou grisalho
    u=R.uniform(0,1,nc); return np.where(u<claro,R.uniform(.05,.27,nc),np.where(u<claro+medio,R.uniform(.36,.58,nc),R.uniform(.70,1.,nc)))
def corta(P,fr): n,k,_=P.shape; s=np.linspace(0,1,k)[None]*np.clip(fr,.05,1)[:,None]*(k-1); i=np.minimum(s.astype(int),k-2); w=(s-i)[...,None]; I=np.arange(n)[:,None]; return P[I,i]*(1-w)+P[I,i+1]*w
def onda(P,i,nc,amp,fr=(1.,2.6),pot=1.):                              # a mecha inteira ondula junta
    k=P.shape[1]; t_=np.linspace(0,1,k)[None]; T=nor(np.gradient(P,axis=1)); a=nor(R.normal(0,1,(nc,3)))[i][:,None]; a=nor(a-(a*T).sum(-1,keepdims=True)*T); f,p=R.uniform(*fr,nc)[i][:,None],R.uniform(0,6.28,nc)[i][:,None]; A=np.abs(R.normal(0,amp,nc))[i][:,None]; return P+a*((np.sin(6.283*f*t_+p)-np.sin(p))*A*np.clip(t_*3,0,1)**pot)[...,None]
o=bpy.data.objects['Cabelo']; L,M=le(o); print('lotes',[x[0].shape[:2] for x in L]); pres,pen,sol=L[0],L[1],L[2]; CE=pres[0][:,0].mean(0); lar=np.abs(pres[0][:,0,0]-CE[0]).max(); frente=pres[0][:,0,1].min()
# a divisão atrás: o cabelo preso nasce rente ao couro (antes formava um degrau) e o solto sai logo abaixo dele
hd=bpy.data.objects['Cabeca']; hv=np.zeros(len(hd.data.vertices)*3,'f'); hd.data.vertices.foreach_get('co',hv); hn=np.zeros_like(hv); hd.data.vertices.foreach_get('normal',hn); Wh=np.array(hd.matrix_world); hv=hv.reshape(-1,3)@Wh[:3,:3].T+Wh[:3,3]; hn=nor(hn.reshape(-1,3)@Wh[:3,:3].T); TK=cKDTree(hv)
def altura(P): _,i=TK.query(P.reshape(-1,3)); n=hn[i].reshape(P.shape); return ((P-hv[i].reshape(P.shape))*n).sum(-1),n
def assenta(P,w,hm,esc):
    h,n=altura(P); l=np.concatenate([np.zeros((len(P),1)),np.cumsum(np.linalg.norm(np.diff(P,axis=1),axis=-1),1)],1); s=np.linspace(0,1,P.shape[1])[None]; d=np.maximum(h-hm[:,None]*(1-np.exp(-l/esc)),0)*w[:,None]*(1-sm((s-.62)/.34)); return P-n*d[...,None]
def beira(p,k=420): t_=cKDTree(p); d,i=t_.query(p,k=k); return np.linalg.norm(p[i].mean(1)-p,axis=1)/d.mean(1)      # perto de 0 no meio do couro cabeludo; ~.6 na borda do cabelo
def azim(p): return np.arctan2(p[:,0]-CE[0],CE[1]-p[:,1])              # 0 na testa, ±pi na nuca
def desce(G,q,dr,ate,cai):                                            # copia os fios q com a raiz deslocada sobre a pele na direção dr; recusa o que cair na orelha
    P=G[0][q].copy(); k=P.shape[1]; _,n_=altura(P[:,0]); dr=np.broadcast_to(np.array(dr,float),n_.shape); dr=nor(dr-n_*(n_*dr).sum(1,keepdims=True)); de=dr*R.uniform(0,1,len(q))[:,None]**.8*ate+R.normal(0,.0011,(len(q),3)); s=np.linspace(0,1,k)[None,:,None]; x0=np.abs(P[:,0,0]-CE[0]); P=P+de[:,None]*np.exp(-s*cai); h,n=altura(P[:,:1]); P=P-(n*(h+.0004)[...,None])*np.exp(-s*9.); ok=(np.abs(n[:,0,0])>.72)&(np.abs(P[:,0,0]-CE[0])<x0+.0035)&(np.abs(h[:,0])<.004) if ate>.0095 else np.ones(len(q),bool); return [P[ok],G[1][q][ok]*.88,np.clip(G[2][q][ok]*.9,.02,1)]
junta_=lambda A,B:[np.concatenate([x,y]) for x,y in zip(A,B)]
bq=beira(pres[0][:,0]); az_=azim(pres[0][:,0]); dl,_=cKDTree(sol[0][:,0]).query(pres[0][:,0]); junto=np.maximum(1-sm((dl-.004)/.030),sm((bq-.18)/.26)*sm((np.abs(az_)-1.15)/.35)); pres[0]=assenta(pres[0],junto,R.uniform(.0035,.0085,len(dl)),.016)
irr=sum(np.sin(az_*f+p)*a for f,p,a in((9,.4,.035),(17,2.1,.035),(31,1.2,.03),(53,.3,.02))); den=1-(1-sm((.60+irr-bq)/.46))*sm((1.75-np.abs(az_))/.35); fica=R.uniform(0,1,len(bq))<.16+.84*den; pres[1]=pres[1]*(.72+.28*den)[:,None]
p0=pres[0][:,0]; q=np.where((bq>.24)&(dl>.010)&(np.abs(p0[:,0]-CE[0])>.052)&(p0[:,1]>-.075)&(p0[:,2]<1.775))[0]; n0=len(p0); E1=desce(pres,R.choice(q,7000),(0,.15,-1),.019,2.4); pres=[x[fica] for x in pres]; junto=np.r_[junto[fica],np.full(len(E1[0]),.9)]; pres=junta_(pres,E1)      # cobre a pele raspada por cima da orelha
s0_=sol[0][:,0]; dt,_=cKDTree(p0).query(s0_); q=np.where(dt<.012)[0]; q=R.choice(q,min(4200,2*len(q))); E2=desce(sol,q,(0,0,1),.0085,5.); q=np.where((np.abs(s0_[:,0]-CE[0])>.058)&(s0_[:,1]<.012))[0]; E3=desce(sol,R.choice(q,3600),(0,-1,.25),.014,3.); sol=junta_(junta_(sol,E2),E3)
print('OK linha do cabelo: ficam',fica.sum(),'de',n0,'| orelha +',len(E1[0]),len(E3[0]),'| divisão +',len(E2[0]))
f2=R.uniform(0,1,len(pen[0]))<.46; pen=[x[f2] for x in pen]; pen[0]=corta(pen[0],R.uniform(.35,1.25,len(pen[0]))); pen[2]=np.clip(pen[2]*.7,.2,.8)
P=pres[0]; P,i1,n1=mecha(P,900,.12,.42,.30); P,i2,n2=mecha(P,len(P)/12,.80,.97,.20); up=nor(P-CE); t_=np.linspace(0,1,P.shape[1])[None]; P=P+up*(1-.85*junto)[:,None,None]*(np.sin(np.pi*t_**.85)*(R.gamma(1.25,.00085,n2)[i2]+R.gamma(1.1,.0008,n1)[i1])[:,None])[...,None]; P=P+(onda(P,i2,n2,.0017,(1.1,3.))-P)*(1-.8*junto)[:,None,None]; rz=P[np.unique(i2,return_index=True)[1],0]; tem=np.clip(np.abs(rz[:,0]-CE[0])/lar,0,1); cl=np.clip(.11+.10*tem-.10*np.clip((CE[1]-.02-rz[:,1])/.05,0,1)*tem+R.normal(0,.05,n2),.03,.5); me=tom(n2,cl)[i2]+R.normal(0,.045,len(P)); so_=R.uniform(0,1,len(P))<.10; me[so_]=R.uniform(.05,1.,so_.sum()); gs=R.uniform(0,1,len(P))<.035; me[gs]=R.uniform(.02,.16,gs.sum()); P[gs]=P[gs]+up[gs]*(np.sin(np.pi*t_[0]**.8)*.0011)[None,:,None]; L[0]=[P,pres[1]*np.where(gs,1.45,1.16)[:,None],np.clip(me,.02,1)]
L[1]=[pen[0],pen[1]*1.02,np.clip(pen[2]*.92,.3,1)]
P=sol[0]; P,i1,n1=mecha(P,240,.20,.55,.35); P,i2,n2=mecha(P,len(P)/11,.80,.97,.22); P=onda(P,i2,n2,.0042,(1.,2.6),1.3); me=tom(n2,.20)[i2]+R.normal(0,.045,len(P)); L[2]=[P,sol[1]*1.22,np.clip(me,.02,1)]
for j in range(3,len(L)):
    P,r,e=L[j]; n,k,_=P.shape
    if n<40: t_=np.linspace(0,1,k)[None,:,None]; P=corta(P,R.uniform(.72,1.05,n)); P=P+R.normal(0,.0024,(n,1,3))*t_**1.3*np.array([1,.25,.5])+np.sin(t_*R.uniform(3,7,n)[:,None,None]+R.uniform(0,6,n)[:,None,None])*R.normal(0,.0011,(n,1,3))*np.array([1,.2,.3])*t_; L[j]=[P,r*1.6,np.clip(e*.4+.40,.25,.9)]; continue        # fios que caem na testa
    if k==16:                                                        # pontas do coque: tufos grossos viram muitas pontas finas e curvas
        P,i2,n2=mecha(P,n/9,.72,.95,.35); T=nor(P[:,-1]-P[:,0]); Lc=np.linalg.norm(P[:,-1]-P[:,0],axis=1); a=nor(np.cross(T,nor(R.normal(0,1,(n2,3)))[i2])); t_=np.linspace(0,1,k)[None]; fz=np.sign(R.normal(0,1,n2))*R.uniform(.30,.95,n2); P=P+a[:,None]*((t_**2*fz[i2][:,None]+np.sin(t_*R.uniform(3,8,n2)[i2][:,None])*t_*R.normal(0,.14,n2)[i2][:,None])*Lc[:,None])[...,None]+np.array([0,0,-1.])*(t_**2.2*(R.uniform(.05,.75,n2)[i2]*Lc)[:,None])[...,None]; P=corta(P,np.clip(np.minimum(R.uniform(.38,.86,n2),R.uniform(.026,.052,n2)/np.maximum(np.array([Lc[i2==q].max() if (i2==q).any() else 1. for q in range(n2)]),1e-4))[i2]*R.uniform(.72,1.,n),.12,1)); L[j]=[P,r*1.15,np.clip(tom(n2,.22)[i2]+R.normal(0,.05,n),.02,1)]; continue
    if n>4000 or k in(22,26): P,i2,n2=mecha(P,n/11,.70,.95,.2); P=onda(P,i2,n2,.0008); L[j]=[P,r*1.2,np.clip(tom(n2,.18)[i2]+R.normal(0,.05,n),.02,1)]; continue
    L[j]=[P,r*1.35,e]
# mechinhas e fios que escapam: têmporas, orelhas e contorno do topo
def escapa(base,ns,js,Lg,mm,sobe,cai,raio,claro):
    B=base[0]; i=R.choice(len(B),ns,p=base[3]/base[3].sum()); k=B.shape[1]; j=np.clip((R.uniform(*js,ns)*(k-1)).astype(int),1,k-2); p=B[i,j]; T=nor(B[i,j+1]-B[i,j-1]); ou=nor(p-CE-np.array([0,0,.01])); g=np.array([0,0,-1.]); l=R.uniform(*Lg,ns)[:,None]; rd=R.normal(0,1,(ns,3)); q=[]
    for z in range(ns):
        n=int(R.integers(*mm)); e=R.normal(0,1,(n,3))*.0005; w=R.normal(0,.10,(n,3))*l[z]; a=p[z]-T[z]*.004; b=p[z]+T[z]*l[z]*.36+ou[z]*l[z]*.20*sobe; c=p[z]+T[z]*l[z]*.66+ou[z]*l[z]*.50*sobe+g*l[z]*.12*cai+rd[z]*l[z]*.08; d=p[z]+T[z]*l[z]*.74+ou[z]*l[z]*.50*sobe+g*l[z]*.62*cai+rd[z]*l[z]*.24; u=np.linspace(0,1,18)[None,:,None]; q.append(((a+e)[:,None]*(1-u)**3+3*(b+e)[:,None]*u*(1-u)**2+3*(c+e*1.5+w*.4)[:,None]*u**2*(1-u)+(d+w)[:,None]*u**3,np.full(n,z)))
    P=np.concatenate([x[0] for x in q]); z=np.concatenate([x[1] for x in q]); r=R.uniform(*raio,len(P))[:,None]*(1-.75*np.linspace(0,1,18)[None]**2); L.append([P,np.broadcast_to(r,P.shape[:2]).copy(),np.clip(tom(ns,claro)[z]+R.normal(0,.05,len(P)),.02,1)])
def peso(X,f): return np.clip(f(X),1e-6,None)
p0,s0=L[0][0],L[2][0]; ax=lambda X:np.abs(X[:,8,0]-CE[0])/lar
escapa([p0,0,0,peso(p0,lambda X:np.clip((ax(X)-.55)/.3,0,1)*np.clip((CE[2]+.05-X[:,8,2])/.06,0,1))],34,(.10,.45),(.030,.075),(3,8),1.1,1.15,(.000040,.000062),.25)
escapa([s0,0,0,peso(s0,lambda X:np.clip((ax(X)-.35)/.4,.05,1))],46,(.20,.75),(.020,.050),(3,8),.72,1.05,(.000040,.000062),.25)
escapa([p0,0,0,np.ones(len(p0))],70,(.15,.80),(.020,.050),(1,4),.75,.45,(.000036,.000054),.25)
escapa([p0,0,0,np.ones(len(p0))],1500,(.08,.85),(.010,.038),(1,2),.55,.35,(.000028,.000042),.30)
ap=0
for j,(P,r,e) in enumerate(L):                                       # apara o fio que foge demais do contorno da cabeça (menos o coque)
    if P.shape[1]==16: continue
    n,k,_=P.shape; rr=np.hypot(P[...,0]-CE[0],(P[...,1]-CE[1])*.88); fo=rr>(lar+R.uniform(.016,.040,n))[:,None]; fo&=P[...,2]<CE[2]+.055; tem_=fo.any(1); f=np.where(tem_,np.maximum(fo.argmax(1),3)/(k-1),1.); ap+=tem_.sum()
    if tem_.any(): P=P.copy(); P[tem_]=corta(P[tem_],f[tem_]); L[j][0]=P
print('OK aparados',ap,'largura',round(float(lar),3))
# ---------------- costas (v6b): sem o degrau reto embaixo do coque. Sorteio à parte, para a frente ficar igual à v6
R1_=R; R=np.random.default_rng(62)
S_=L[2][0]; d4,_=cKDTree(L[0][0][:,0]).query(S_[:,0]); k=S_.shape[1]; s=np.linspace(0,1,k)[None,:,None]; j_=np.where((d4<.020)&(S_[:,0,1]>-.03))[0]; Q=S_[j_]; h,n=altura(Q[:,:6]); n=n.mean(1); n=nor(n)[:,None]; S_[j_]=Q+n*(.0046*(1-sm((d4[j_]-.006)/.014)))[:,None,None]*(sm(s/.07)*(1-sm((s-.16)/.42)))      # o solto ganha volume logo na raiz
h=altura(S_[:,8:9])[0][:,0]; g=np.where((d4<.011)&(S_[:,0,1]>-.02)&(h>np.percentile(h[d4<.011],52)))[0]; W=[]; me=[]                 # mechas que nascem acima da divisão e caem por cima dela
for b in R.choice(g,230):
    m_=int(R.integers(7,21)); B=np.repeat(S_[b][None],m_,0); _,n_=altura(B[:1,0]); up_=nor(np.array([[0,0,1.]])-n_*n_[:,2:3]); lat=np.cross(n_,up_); de=up_*R.uniform(.007,.027)+lat*R.normal(0,.006); u=np.linspace(0,1,k)[None,:,None]; B=B+de[:,None]*np.exp(-u*3.4)+(lat[:,None]*R.normal(0,.0021,(m_,1,1))+n_[:,None]*R.uniform(-.0006,.0022,(m_,1,1)))*(1-.55*sm((u-.45)/.5)); W.append(B); me.append(np.clip(tom(1,.24)[0]+R.normal(0,.05,m_),.02,1))
P=np.concatenate(W); me=np.concatenate(me); h,n=altura(P[:,:16]); al=(.0030+.0072*sm(np.linspace(0,1,k)[:16]/.10))[None]; P[:,:16]+=n*np.maximum(al-h,0)[...,None]; P[:,1:-1]=.25*P[:,:-2]+.5*P[:,1:-1]+.25*P[:,2:]; P=corta(P,R.uniform(.42,.96,len(P))); L.append([P,R.uniform(.000036,.000056,len(P))[:,None]*(1-.7*np.linspace(0,1,k)[None]**2),me])
W=[]; me=[]; u=np.linspace(0,1,24)[None,:,None]                       # rabo do coque caído para trás, como na arte de costas
for _ in range(118):
    m_=int(R.integers(7,20)); a=np.array([.016+R.normal(0,.0105),R.uniform(.026,.047),R.uniform(1.820,1.846)]); dx=R.normal(0,.021)+(a[0]-.016)*1.2; zf=R.uniform(1.726,1.802); yf=.0585+R.uniform(0,.017)-.10*dx*dx/.017; b=a+np.array([dx*.10,R.uniform(.012,.030),R.uniform(.002,.018)]); c=np.array([a[0]+dx*.62+R.normal(0,.004),yf+R.uniform(.000,.013),R.uniform(1.792,1.820)]); d=np.array([a[0]+dx+R.normal(0,.004),yf,zf]); e=R.normal(0,1,(m_,3)); B=(a+e*.0016)[:,None]*(1-u)**3+3*(b+e*.0015)[:,None]*u*(1-u)**2+3*(c+e*.0012)[:,None]*u**2*(1-u)+(d+e*.0005)[:,None]*u**3; f_,p_=R.uniform(5,11),R.uniform(0,6.28); B=B+np.array([1.,.45,0])*((np.sin(u*f_+p_)-np.sin(p_)*(1-u))*sm(u/.35)*R.normal(0,.0042)); W.append(B); me.append(np.clip(tom(1,.24,.16)[0]+R.normal(0,.05,m_),.02,1))
P=np.concatenate(W); P=corta(P,R.uniform(.62,1.,len(P))); L.append([P,R.uniform(.000040,.000064,len(P))[:,None]*(1-.72*np.linspace(0,1,24)[None]**2),np.concatenate(me)]); print('OK costas',len(L[-2][0]),len(L[-1][0])); R=R1_
mt=o.data.materials[0]
for k in mt.node_tree.nodes:
    if k.type=='VALTORGB':
        for e in k.color_ramp.elements: e.color={0:(.36,.345,.32,1),35:(.066,.057,.050,1),60:(.0150,.0118,.0098,1),100:(.0050,.0040,.0034,1)}[int(round(e.position*100))]
    if k.type=='BSDF_HAIR_PRINCIPLED': k.inputs['Roughness'].default_value=.23; k.inputs['Radial Roughness'].default_value=.38
escreve(o,L,M,'CabeloV6'); print('OK cabelo',sum(len(x[0]) for x in L),round(time.time()-T0,1))
# versão leve do cabelo para a tela
ps=np.concatenate([x[0].reshape(-1,3) for x in L]); Mi=np.linalg.inv(M); ps=ps@Mi[:3,:3].T+Mi[:3,3]; ra=np.concatenate([x[1].ravel() for x in L]); ta=np.concatenate([np.full(len(x[0]),x[0].shape[1]) for x in L]); of=np.r_[0,np.cumsum(ta)]; w=np.where(ta>=14,1.,.12); nv_=len(L[-2][0])+len(L[-1][0]); w=w[:-nv_]; e=np.sort(np.r_[R.choice(len(w),8600,replace=False,p=w/w.sum()),len(w)+np.random.default_rng(63).choice(nv_,420,replace=False)]); idx=[of[i]+np.unique(np.linspace(0,ta[i]-1,min(ta[i],11)).round().astype(int)) for i in e]; tm=[len(x) for x in idx]; idx=np.concatenate(idx); d=bpy.data.hair_curves.new('Cabelo_tela'); d.add_curves(tm); d.attributes['position'].data.foreach_set('vector',ps[idx].astype('f').ravel()); (d.attributes.get('radius') or d.attributes.new('radius','FLOAT','POINT')).data.foreach_set('value',(ra[idx]*3.6).astype('f')); tl=bpy.data.objects['Cabelo_tela']; d.materials.append(tl.data.materials[0]); v=tl.data; tl.data=d; bpy.data.hair_curves.remove(v)
# ---------------- barba: mesmo desenho; só o tom passa a ser por mecha, com os fios um pouco mais juntos
o=bpy.data.objects['Barba']; L,M=le(o)
for j,x in enumerate(L):
    P,r,e=x; n,k,_=P.shape
    if k in(11,14) and n>1000: P,i2,n2=mecha(P,n/7,.35,.72,.45,(.4,.9)); L[j]=[P,r*1.12,np.clip(.45*e+.55*tom(n2,.17,.26)[i2]+R.normal(0,.04,n),.02,1)]
for k in o.data.materials[0].node_tree.nodes:
    if k.type=='VALTORGB':
        for e in k.color_ramp.elements: e.color={0:(.34,.32,.29,1),35:(.060,.051,.044,1),60:(.0145,.0114,.0095,1),100:(.0048,.0039,.0033,1)}[int(round(e.position*100))]
escreve(o,L,M,'BarbaV6'); print('OK barba',round(time.time()-T0,1))
# ---------------- faixas dos braços mais largas (sem o vão que aparecia no braço direito)
if os.path.exists(RAIZ+'bracos_v6.npz'):
    z=np.load(RAIZ+'bracos_v6.npz')
    for n in z.files:
        o=bpy.data.objects[n]; v=z[n].astype('f')
        if len(v)==len(o.data.vertices): o.data.vertices.foreach_set('co',v.ravel()); o.data.update()
        else: print('!! faixa com outra contagem',n)
    print('OK faixas',len(z.files))
# ---------------- calça: mais justa por dentro da saia, para não furar o pano quando a coxa sobe (conjuração da voz)
for nome in('CalcaBase','CalcaLeft','CalcaRight'):
    o=bpy.data.objects[nome]; v=np.zeros(len(o.data.vertices)*3,'f'); o.data.vertices.foreach_get('co',v); W=np.array(o.matrix_world); p=v.reshape(-1,3)@W[:3,:3].T+W[:3,3]; am=arm.matrix_world; seg=[(np.array(am@b.head_local),np.array(am@b.tail_local)) for b in(arm.data.bones['LeftUpperLeg' if 'LeftUpperLeg' in arm.data.bones else 'UpperLeg.L'],arm.data.bones['RightUpperLeg' if 'RightUpperLeg' in arm.data.bones else 'UpperLeg.R'])]; cp=[]
    for a,b in seg: u=np.clip(((p-a)@(b-a))/((b-a)@(b-a)),-.35,1)[:,None]; cp.append(a+(b-a)*u)
    ds=[np.linalg.norm(p-c,axis=1) for c in cp]; c=np.where((ds[0]<ds[1])[:,None],cp[0],cp[1]); r_=np.minimum(*ds); d=np.minimum(.030*sm((p[:,2]-.68)/.16),.42*r_); p=p+nor(c-p)*d[:,None]; Wi=np.linalg.inv(W); o.data.vertices.foreach_set('co',(p@Wi[:3,:3].T+Wi[:3,3]).astype('f').ravel()); o.data.update()
print('OK calça')
k=bpy.data.objects['Camera rosto']; dz=np.array([np.sin(np.radians(-6)),-np.cos(np.radians(-6)),np.tan(np.radians(3))]); dz/=np.linalg.norm(dz); k.parent=None; k.constraints.clear(); from mathutils import Vector as V; k.matrix_world=Matrix.Translation(V((-.004,-.075,1.700))+V(dz)*1.42)@V(dz).to_track_quat('Z','Y').to_matrix().to_4x4(); k.data.lens=118; k.data.dof.use_dof=False      # camera do rosto
bpy.data.orphans_purge(do_recursive=True); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[2]),compress=os.path.basename(sys.argv[2]).startswith('Lio_')); print('OK salvo',len(bpy.data.actions),round(time.time()-T0,1))
