"""Finalização da cutscene: névoa com volume, halo do lampião, bafo, poeira do golpe, brilho, cor e grão. Só numpy + o próprio Blender.
blender -b --python finaliza.py -- pasta=<saida do final.py> destino=<pasta dos quadros prontos> quadros=1-120"""
import sys,os,json,math,time,numpy as np,bpy
T0=time.time(); BATE=40; LAMP=np.array([-.86,.30,.21]); JANELA=np.array([-2.90,8.21,1.34])                    # lampião no chão e meio da janela
def le(p,c):
    i=bpy.data.images.load(p,check_existing=False); i.colorspace_settings.name='Non-Color'; w,h=i.size; n=i.channels; a=np.empty(w*h*n,np.float32); i.pixels.foreach_get(a); bpy.data.images.remove(i); return a.reshape(h,w,n)[::-1,:,:c].copy()
def grava(p,a):
    h,w=a.shape[:2]; i=bpy.data.images.new('s',w,h,alpha=False,float_buffer=False); b=np.ones((h,w,4),np.float32); b[...,:3]=a; i.colorspace_settings.name='sRGB'; i.pixels.foreach_set(b[::-1].ravel()); i.filepath_raw=p; i.file_format='PNG'; i.save(); bpy.data.images.remove(i)
def reduz(a,k): h,w=a.shape[0]//k*k,a.shape[1]//k*k; return a[:h,:w].reshape(h//k,k,w//k,k,-1).mean((1,3))
def amplia(a,H,W):
    h,w=a.shape[:2]; y=np.clip((np.arange(H)+.5)*h/H-.5,0,h-1); x=np.clip((np.arange(W)+.5)*w/W-.5,0,w-1); y0=np.minimum(y.astype(int),h-2 if h>1 else 0); x0=np.minimum(x.astype(int),w-2 if w>1 else 0); fy=(y-y0)[:,None,None].astype(np.float32); fx=(x-x0)[None,:,None].astype(np.float32); A=a[y0]*(1-fy)+a[y0+1]*fy; return A[:,x0]*(1-fx)+A[:,x0+1]*fx
def borra(a,r):
    """três médias móveis = quase gaussiana"""
    for _ in range(3):
        for ax in(0,1):
            k=int(r); p=[(0,0)]*a.ndim; p[ax]=(k+1,k); b=np.cumsum(np.pad(a,p,'edge'),ax,dtype=np.float64); n=a.shape[ax]; a=((np.take(b,range(2*k+1,2*k+1+n),ax)-np.take(b,range(0,n),ax))/(2*k+1)).astype(np.float32)
    return a
_t=np.random.default_rng(99).random((64,64,64)).astype(np.float32)
def ruido3(p):
    i=np.floor(p).astype(np.int32); f=(p-i).astype(np.float32); f=f*f*(3-2*f); i&=63; j=(i+1)&63; x,y,z=f[...,0],f[...,1],f[...,2]; g=lambda a,b,c:_t[a,b,c]
    return ((g(i[...,0],i[...,1],i[...,2])*(1-x)+g(j[...,0],i[...,1],i[...,2])*x)*(1-y)+(g(i[...,0],j[...,1],i[...,2])*(1-x)+g(j[...,0],j[...,1],i[...,2])*x)*y)*(1-z)+((g(i[...,0],i[...,1],j[...,2])*(1-x)+g(j[...,0],i[...,1],j[...,2])*x)*(1-y)+(g(i[...,0],j[...,1],j[...,2])*(1-x)+g(j[...,0],j[...,1],j[...,2])*x)*y)*z
def fbm(p,o=3): s=0; a=.5; t=0
def fbm(p,o=3):
    s=0.; a=1.; t=0.
    for k in range(o): s=s+a*ruido3(p*(2.03**k)+k*17.3); t+=a; a*=.5
    return s/t
MA=np.array([[.842479062253094,.0423282422610123,.0423756549057051],[.0784335999999992,.878468636469772,.0784336],[.0792237451477643,.0791661274605434,.879142973793104]],np.float32)
MI=np.array([[1.19687900512017,-.0528968517574562,-.0529716355144438],[-.0980208811401368,1.15190312990417,-.0980434501171241],[-.0990297440797205,-.0989611768448433,1.15107367264116]],np.float32)
def agx(c,pot=1.12,sat=1.12):
    v=np.clip(c,0,None)@MA; v=(np.clip(np.log2(np.maximum(v,1e-10)),-12.47393,4.026069)+12.47393)/16.5; x2=v*v; x4=x2*x2; v=15.5*x4*x2-40.14*x4*v+31.96*x4-6.868*x2*v+.4298*x2+.1191*v-.00232; v=np.clip(v,0,1)**pot; l=(v@np.array([.2126,.7152,.0722],np.float32))[...,None]; v=l+(v-l)*sat; return np.clip(v@MI,0,1)
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def raios(J,H,W):
    c=np.array(J['cam'],np.float32); w,h=J['res']; t=J['sensor']/2/J['lente']; x=((np.arange(W)+.5)/W*2-1)*t; y=(1-(np.arange(H)+.5)/H*2)*t*h/w; X,Y=np.meshgrid(x,y); d=np.stack([X,Y,-np.ones_like(X)],-1); d/=np.linalg.norm(d,axis=-1,keepdims=True); return c[:3,3],(d@c[:3,:3].T).astype(np.float32)
def projeta(J,p):
    c=np.array(J['cam']); q=(np.asarray(p)-c[:3,3])@c[:3,:3]; w,h=J['res']; t=J['sensor']/2/J['lente']; z=-q[...,2]; return np.stack([(q[...,0]/z/t+1)/2*w,(1-q[...,1]/z/(t*h/w))/2*h],-1),z,w/(2*t)
def limpa_nevoa(N,C):
    """a profundidade das folhas sai granulada; média com os vizinhos de cor e distância parecidas"""
    L=np.log2(np.maximum(C@np.array([.3,.55,.15],np.float32),1e-4))[...,None]; H,W=N.shape[:2]; P=lambda a:np.pad(a,((2,2),(2,2),(0,0)),'edge'); n,l=P(N),P(L); S=np.zeros_like(N); T=np.zeros_like(N)
    for dy in range(-2,3):
        for dx in range(-2,3):
            a=n[2+dy:2+dy+H,2+dx:2+dx+W]; b=l[2+dy:2+dy+H,2+dx:2+dx+W]; w=np.exp(-(dx*dx+dy*dy)/4.5-(np.abs(b-L)/.9)**2-((a-N)/(.10+.35*N))**2)*(a<.95); S+=w*a; T+=w
    return np.where(N<.93,S/np.maximum(T,1e-6),N)
def fatia(V,D,NP,LONGE,H,W):
    """lê um volume baixo (altura, largura, fatias) na resolução cheia, na profundidade de cada pixel"""
    h,w=V.shape[:2]; y=np.clip((np.arange(H)+.5)*h/H-.5,0,h-1.001); x=np.clip((np.arange(W)+.5)*w/W-.5,0,w-1.001); y0,x0=y.astype(int),x.astype(int); fy=(y-y0).astype(np.float32)[:,None]; fx=(x-x0).astype(np.float32)[None,:]; u=np.clip(NP*(D/LONGE)**(1/1.7),0,NP-.001); k=u.astype(int); fu=(u-k).astype(np.float32); Y,X=y0[:,None],x0[None,:]; g=lambda a,b,c:V[Y+a,X+b,k+c]
    q=lambda c:(g(0,0,c)*(1-fx)+g(0,1,c)*fx)*(1-fy)+(g(1,0,c)*(1-fx)+g(1,1,c)*fx)*fy
    return q(0)*(1-fu)+q(1)*fu
def quadro(f,pa,TODOS,op):
    J=TODOS[f]; mix=op.get('mix'); o_=lambda k,v:float(op.get(k,v))
    if mix:                                                                 # mistura das luzes guardadas em separado: nome:peso ou nome:r/g/b
        C=0.
        for x in mix.split(','): a,b=x.split(':'); b=[float(v) for v in b.split('/')]; C=C+le(f'{pa}/{f:04d}_luz_{a}.exr',3)*np.array(b if len(b)==3 else b*3,np.float32)
        C=np.maximum(C,0)
    else: C=le(f'{pa}/{f:04d}_cor.exr',3)
    N=limpa_nevoa(le(f'{pa}/{f:04d}_nevoa.exr',1),C); H,W=C.shape[:2]; s=(f-1)/24; k=4 if W>1000 else 2; n=reduz(N,k); h,w=n.shape[:2]; H,W=h*k,w*k; C,N=C[:H,:W],N[:H,:W]; cam,dr=raios(J,h,w); ini,prof=J['nevoa']; D=n[...,0]*prof+ini*(n[...,0]>0); DC=N[...,0]*prof+ini*smooth(0,.01,N[...,0]); C=C*(1-(1-o_('ceu',1.))*smooth(.86,1.,N)); ceu=n[...,0]>.995; rg=np.random.default_rng(1000+f)
    # névoa: soma da densidade ao longo do raio, em fatias; rala perto, mais grossa rente ao chão e entre as árvores
    NP=20; LONGE=95.; vento=np.array([.32,-.10,.03])*s; V=np.zeros((h,w,NP+1),np.float32); dens=o_('nevoa',1.); jit=(rg.random((h,w)).astype(np.float32)-.5)*.6
    for i in range(NP):
        a0,a1=(i/NP)**1.7*LONGE,((i+1)/NP)**1.7*LONGE; a=a0+(a1-a0)*(.5+jit); p=cam+dr*a[...,None]; z=p[...,2]; rho=(o_('ralo',.0065)+o_('rente',.040)*np.exp(-np.clip(z,-1,30)/.9)+o_('banco',.018)*np.exp(-np.clip(z,-1,60)/9.)*smooth(9.,24.,p[...,1]))*smooth(1.5,9.,a); rho=rho*(.18+1.64*smooth(.30,.72,fbm(np.stack([p[...,0]*.30,p[...,1]*.30,z*.75],-1)+np.array([40.,40.,7.])-vento*np.array([.9,.9,1.]),3))); V[...,i+1]=V[...,i]+rho*(a1-a0)*dens
    TR=np.exp(-fatia(V,DC,NP,LONGE,H,W))[...,None]; L=np.array([.62,.66,.40]); L/=np.linalg.norm(L); fr=np.clip(dr@L,0,1)[...,None]; cor=o_('claro',1.)*(np.array([.022,.034,.044])+np.array([.046,.052,.060])*fr**4+np.array([.024,.034,.043])*smooth(-.1,.5,dr[...,2])[...,None]); FG=amplia(cor.astype(np.float32),H,W)*(1-TR)
    # halo do lampião e da janela no ar úmido
    _,DR=raios(J,H,W); fl=1+.10*math.sin(s*9)*math.sin(s*5.3)+.05*math.sin(s*23)
    for q,forca in((LAMP,.0030*fl*o_('halo',1.)),(JANELA,.0045*o_('halo',1.))):
        v=q-cam; t0=DR@v.astype(np.float32); hh=np.sqrt(np.maximum((v@v)-t0*t0,4e-4)); halo=(np.arctan((np.minimum(DC,40)-t0)/hh)+np.arctan(t0/hh))/hh; FG=FG+np.minimum(halo,40.)[...,None]*forca*np.array([1.,.42,.12],np.float32)
    C=C*TR+FG
    # bafo, poeira e ciscos no ar
    G=np.zeros((h,w,3),np.float32); Aa=np.zeros((h,w),np.float32); yy,xx=np.mgrid[0:h,0:w].astype(np.float32); Dp=np.where(ceu,200,D)
    def mancha(p,raio,alfa,cor,sem,estica=1.):
        nonlocal G,Aa
        q,z,e=projeta(J,p); 
        if z<.25: return
        x,y=q/k; r=max(raio*e/z/k,1.2); x0,x1,y0,y1=int(max(x-r*1.6,0)),int(min(x+r*1.6+2,w)),int(max(y-r*1.6,0)),int(min(y+r*1.6+2,h))
        if x1<=x0 or y1<=y0: return
        X=(xx[y0:y1,x0:x1]-x)/r; Y=(yy[y0:y1,x0:x1]-y)/r*estica; d2=X*X+Y*Y; nn=fbm(np.stack([X*1.25+sem*3.1,Y*1.25+sem*1.7+s*.5,np.full_like(X,sem*.77+s*.6)],-1)+20,3); a=alfa*np.exp(-d2*1.9)*smooth(.30,.70,nn); a=a*(smooth(-.06,.10,Dp[y0:y1,x0:x1]-z)); G[y0:y1,x0:x1]=G[y0:y1,x0:x1]*(1-a[...,None])+np.asarray(cor,np.float32)*a[...,None]; Aa[y0:y1,x0:x1]=1-(1-Aa[y0:y1,x0:x1])*(1-a)
    # bafo: sopros que saem da boca, somam densidade e são rasgados por um ruído que anda junto com eles
    q=np.random.default_rng(5); bf=o_('bafo',.7); VA=np.zeros((h,w),np.float32); zb=None
    for t0f,dur,npf,forca,vel in((4,9,8,.16,.50),(42,7,14,.42,1.15),(64,20,26,.36,.70),(103,16,18,.30,.62)):
        for i in range(npf):
            nasce=t0f+dur*(i+q.random())/npf; dv=q.normal(0,.09,3); vd=20+q.uniform(-4,10); id_=f-nasce
            if id_<=0 or id_>vd: continue
            Jn=TODOS.get(int(round(nasce))) or TODOS.get(min(TODOS,key=lambda g:abs(g-nasce))); a=id_/24; b=np.array(Jn['boca']); ru=np.array(Jn['rumo'])+dv; pt=b+ru*(.012+vel*.34*(1-math.exp(-a*3.0)))+np.array([.06*a,-.02*a,.07*a+.06*a*a]); p2,z,e=projeta(J,pt)
            if z<.25: continue
            x,y=p2/k; r=max((.016+.088*a**.72)*e/z/k,1.); d2=((xx-x)**2+(yy-y)**2)/(r*r); VA+=bf*forca*min(id_/2.5,1)*(1-id_/vd)**1.6*np.exp(-d2*2.2)*smooth(-.05,.08,Dp-z); zb=z if zb is None else min(zb,z)
    if zb is not None:
        e=J['res'][0]/(J['sensor']/J['lente'])/k; u=(xx-w/2)*zb/e; v=(yy-h/2)*zb/e; o1=fbm(np.stack([u*9.+s*.9,v*9.+s*2.1,np.full_like(u,s*1.1)],-1)+30,3); o2=fbm(np.stack([u*21.+o1*3.+s*1.6,v*21.+o1*3.+s*3.4,np.full_like(u,s*1.9)],-1)+30,3); a=(1-np.exp(-VA*(.25+1.9*smooth(.36,.68,.55*o1+.45*o2)))); cv=np.array([.115,.128,.158],np.float32)*o_('claro',1.); G=G*(1-a[...,None])+cv*a[...,None]; Aa=1-(1-Aa)*(1-a)
    for i in range(26):                                                     # poeira e lascas finas no baque
        id_=f-BATE+.5-q.uniform(0,2); an=q.uniform(0,6.283); v=q.uniform(.3,1.5); sm=q.uniform(0,50); zz=q.uniform(.38,.62); vz=q.uniform(.1,.7); vd=q.uniform(14,34)
        if 0<id_<vd: a=id_/24; R=v*.5*(1-math.exp(-a*3)); mancha(np.array([R*math.cos(an),R*math.sin(an),zz+vz*.3*(1-math.exp(-a*3))-.05*a]),.05+.20*a,.085*(1-id_/vd)**1.4,(.24,.215,.19),sm)
    q=np.random.default_rng(8); P=np.column_stack([q.uniform(-4,5,150),q.uniform(-3.4,5,150),q.uniform(.1,3.4,150)]); vv=np.column_stack([q.normal(.16,.07,150),q.normal(-.05,.05,150),q.normal(-.07,.05,150)]); fa=q.uniform(0,6.28,150)
    for p,v,x in zip(P,vv,fa):
        p=p+v*s+np.array([.03*math.sin(s*1.3+x),0,.03*math.sin(s*1.7+x*2)]); qq,z,e=projeta(J,p)
        if z<.5: continue
        coc=abs(1/J['foco']-1/z)*(J['lente']/1000)**2/J['abertura']/(J['sensor']/1000)*J['res'][0]*.5; r=math.hypot(.0016*e/z,coc)/k; r=max(r,.55); xx0,yy0=qq/k; a0,a1,b0,b1=int(xx0-r*2-1),int(xx0+r*2+2),int(yy0-r*2-1),int(yy0+r*2+2)
        if a0<0 or b0<0 or a1>=w or b1>=h: continue
        d=np.hypot(xx[b0:b1,a0:a1]-xx0,yy[b0:b1,a0:a1]-yy0)/r; al=.26*min(1,(.0016*e/z/k)**2*3/(r*r)+.02)*(1-smooth(.7,1.4,d))*(Dp[b0:b1,a0:a1]>z); G[b0:b1,a0:a1]=G[b0:b1,a0:a1]*(1-al[...,None])+np.array([.42,.46,.55])*al[...,None]; Aa[b0:b1,a0:a1]=1-(1-Aa[b0:b1,a0:a1])*(1-al)
    G=borra(G,1); Aa=borra(Aa[...,None],1); C=C*(1-amplia(Aa,H,W))+amplia(G,H,W)
    # brilho das partes claras, vinheta, cor de filme e grão
    b=np.maximum(reduz(C,k)-.45,0); b=np.minimum(b,6); C=C+amplia(borra(b,3)*.10+borra(b,14)*.07,H,W); Y,X=np.mgrid[0:H,0:W]; vi=1-.30*smooth(.45,1.25,np.hypot((X/W-.5)*2*.95,(Y/H-.5)*2*.72))[...,None]; ex=o_('ex',1.5); O=agx(C*vi*ex*np.array([.94,1.02,1.03],np.float32),o_('pot',1.32),o_('sat',1.22)); L=(O@np.array([.2126,.7152,.0722]))[...,None]; O=O+(np.array([-.010,.0,.014])*(1-L)+np.array([.010,.002,-.012])*L)*smooth(.02,.25,L); O=O+(rg.normal(0,1,(H,W,1))*.010+rg.normal(0,1,(H,W,3))*.004)*(1-.5*L); return np.clip(O,0,1).astype(np.float32)
if __name__=='__main__':
    ar=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]; op=dict(a.split('=',1) for a in ar); pa,de=op['pasta'],op['destino']; os.makedirs(de,exist_ok=True); TODOS={int(x[:4]):json.load(open(os.path.join(pa,x))) for x in os.listdir(pa) if x.endswith('.json') and x[:4].isdigit()}; q=op.get('quadros','1-120'); Fs=[f for p in q.split(',') for f in range(int(p.split('-')[0]),int(p.split('-')[-1])+1)]
    for f in Fs:
        if f in TODOS and os.path.exists(f'{pa}/{f:04d}_cor.exr'): o=quadro(f,pa,TODOS,op); H,W=o.shape[:2]; t=round(W*9/16); b=(t-H)//2; O=np.zeros((t,W,3),np.float32); O[b:b+H]=o; grava(f'{de}/{f:04d}.png',O if op.get('barras','1')=='1' else o); print('LN',f,round(time.time()-T0,1),flush=True)
