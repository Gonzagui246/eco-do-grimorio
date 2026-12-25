"""névoa em camadas, brilho, cor, vinheta e grão. acaba.py entrada saida quadros [exposicao]"""
import sys,os,json,glob,math,numpy as np,OpenEXR,cv2,bpy
en,sa=sys.argv[1:3]; ex=float(sys.argv[3]) if len(sys.argv)>3 else 1.25; os.makedirs(sa,exist_ok=True); S=bpy.context.scene; S.view_settings.view_transform='AgX'; S.view_settings.look='AgX - Medium High Contrast'; S.render.image_settings.file_format='PNG'; S.render.image_settings.color_mode='RGB'
r=np.random.default_rng(2); T=[cv2.GaussianBlur(np.pad(r.random((h,h*3)).astype(np.float32),4,mode='wrap'),(0,0),1.)[4:-4,4:-4] for h in(12,26,56)]; T=[np.pad(t,((0,1),(0,1)),mode='wrap') for t in T]
def nevoa(H,W,s,z):
    y,x=np.mgrid[0:H,0:W].astype(np.float32); o=np.zeros((H,W),np.float32); a=.55
    for k,t in enumerate(T): h,w=t.shape; h-=1; w-=1; u=(x/H*h*z*.5+s*(.22,-.35,.8)[k]*(1+k*.4))%w; v=(y/H*h*.95*z+.3*s*k)%h; o+=a*cv2.remap(t,u.astype(np.float32),v.astype(np.float32),cv2.INTER_LINEAR); a*=.55
    o=np.clip((o-.32)/.5,0,1); return o*o*(3-2*o)
def fbm(u,v,z):
    o=np.zeros_like(u); a=.5
    for k in range(5): t=T2[k]; o+=a*cv2.remap(t,((u*2**k+z*(.6+.5*k)+3*k)%1*256).astype(np.float32),((v*2**k-z*(.35+.6*k)+7*k)%1*256).astype(np.float32),cv2.INTER_LINEAR); a*=.55
    return o
T2=[]
for k in range(5): q=cv2.GaussianBlur(np.pad(r.normal(0,1,(256,256)).astype(np.float32),64,mode='wrap'),(0,0),22)[64:-64,64:-64]; q/=q.std(); T2.append(np.pad(q,((0,1),(0,1)),mode='wrap'))
def fumaca(I,D,en,f,H,W):
    """fumaça escura que nasce na palma de Abel e escorre; as mãos e a roupa ficam na frente"""
    J=json.load(open(f'{en}/q_{f:04d}.json')); k=J['k']; h,w=H//2,W//2; y,x=np.mgrid[0:h,0:w].astype(np.float32); m=1/(J['esc']*w); X=(x-J['c'][0]*w)*m; Y=(y-(1-J['c'][1])*h)*m; den=np.zeros((h,w),np.float32)      # metros em volta da palma
    N0,N1,N2=J['nasc']
    for j in range(int((min(f,N2)-N0)/1.75)+2):
        nasc=N0+j*1.75; idade=(f-nasc)/24
        if not 0<idade<1.7: continue
        g=np.random.default_rng(900+j); kk=max(0,1-max(0,min(1,(nasc-N1)/(N2-N1))))*(1 if nasc<N2+1 else 0); a=g.uniform(0,6.28); px=.035*math.cos(a)+(-.05+.06*g.normal())*idade; py=.035*math.sin(a)+.05*g.normal()*idade+.13*idade**2; R=.028+.062*idade; den+=kk*math.sin(math.pi*min(idade/1.7,1)**.6)*np.exp(-((X-px)**2+(Y-py)**2)/(2*R*R))
    s=f/24; u,v=X*1.15,Y*1.15; z=s*.075; wx=fbm(u+.3,v,z)*.055; wy=fbm(u,v+.6,z)*.055; n=fbm(u+wx,v+wy,z*1.4); t=np.clip(den*.62*(.62+.62*n),0,1.6); t=1-np.exp(-2.1*np.clip(t-.10,0,2)); n2=fbm(u*1.7-wy,v*1.7+wx,z*1.9); borda=np.clip(t*(1-t)*4,0,1)*np.clip(.25+.75*n2,0,1.4)
    lt=np.exp(-(X*X+Y*Y)/(2*.075**2)); t=cv2.resize(t.astype(np.float32),(W,H)); borda=cv2.resize(borda.astype(np.float32),(W,H)); lt=cv2.resize(lt.astype(np.float32),(W,H)); fr=np.clip((D-J_DIST(J)-.5)/1.2,0,1); op=t*(.30+.66*fr); roxo=np.array((.20,.055,.62),np.float32); breu=np.array((.006,.004,.012),np.float32)
    bri=np.clip(I.max(-1)-.8,0,1)*(1-fr); op=op*(1-bri); return I*(1-op[...,None])+(breu+roxo*(borda*(.22+1.2*lt*k)+.35*lt*k*t)[...,None])*op[...,None]
def J_DIST(J): return J['longe']+.05                          # longe: da câmera mais afastada até as mãos (cena.py)
for p in sorted(glob.glob(en+'/q_*.exr')):
    f=int(p[-8:-4]); alvo=f'{sa}/p_{f:04d}.png'
    if os.path.exists(alvo) and '--tudo' not in sys.argv: continue
    JF=json.load(open(f'{en}/q_{f:04d}.json')); F=OpenEXR.File(p); ch={x.name():x for x in F.parts}; I=np.array(ch['ViewLayer.Combined'].channels['ViewLayer.Combined'].pixels)[...,:3].astype(np.float32); d=np.array(ch['ViewLayer.Mist'].channels['ViewLayer.Mist.Z'].pixels).astype(np.float32); H,W=d.shape; s=f/24; D0=cv2.GaussianBlur(cv2.medianBlur(d,3),(0,0),H/1100)*400+3; d=3+np.clip(cv2.GaussianBlur(cv2.medianBlur(d,5),(0,0),H/900),0,1)*400
    x=np.linspace(0,1,W,dtype=np.float32)[None,:]; y=np.linspace(0,1,H,dtype=np.float32)[:,None]; t=np.clip((x-.36)/.30,0,1); t=t*t*(3-2*t); cor=np.array((.62,.36,.17),np.float32)*(1-t)[...,None]+np.array((.075,.075,.17),np.float32)*t[...,None]
    n=nevoa(H,W,s,1.); baixo=np.clip((y-.35)/.6,0,1); den=.012+.05*baixo; q=1-np.exp(-np.maximum(d-JF['longe']-.85,0)*den*(.45+1.1*n)); lo=np.clip((d-30)/60,0,1); q=q*(1-lo+lo*(.10+.80*np.clip((y-.05)/.42,0,1)**1.6))*.88; I=I*(1-q[...,None])+cor*q[...,None]*(.55+.6*n[...,None])
    I=fumaca(I,D0,en,f,H,W) if JF['k']>0 or f>JF['nasc'][2] else I
    g=np.maximum(I-1.1,0); g=np.minimum(g,14); B=sum(cv2.GaussianBlur(g,(0,0),H*k)*w for k,w in((.006,.35),(.022,.30),(.07,.28),(.16,.18))); I=I+B*.75
    I*=(1-.42*((x-.5)**2*1.5+(y-.5)**2*1.1)[...,None]*2)*ex; I*=1+np.random.default_rng(f).normal(0,.022,(H,W,1)).astype(np.float32)
    A=np.ones((H,W,4),np.float32); A[...,:3]=np.maximum(I,0)[::1]; im=bpy.data.images.new('x',W,H,float_buffer=True); im.colorspace_settings.name='Linear Rec.709'; im.pixels.foreach_set(A[::-1].ravel()); im.save_render(alvo,scene=S); bpy.data.images.remove(im)
