# v6: testa com rugas, poros, manchas e veia leve, por cima das texturas da v4 (cor e relevo), no espaço da arte 559x960 (x4 na textura)
import cv2,numpy as np
from scipy.interpolate import splprep,splev
from scipy.ndimage import gaussian_filter1d
rg=np.random.default_rng(11); X0,X1,Y0,Y1=120*4,352*4,205*4,352*4; h,w=Y1-Y0,X1-X0; yy,xx=np.mgrid[0:h,0:w].astype('f'); gx,gy=xx/4+120,yy/4+205
G=lambda x,s:cv2.GaussianBlur(x,(0,0),s)
def ruido(s,sy=None): n=cv2.GaussianBlur(rg.normal(0,1,(h,w)).astype('f'),(0,0),sigmaX=s,sigmaY=sy or s); return n/n.std()
def linha(P,n=420):
    P=np.array(P,float); t,_=splprep(P.T,s=len(P)*.4,k=min(3,len(P)-1)); q=np.stack(splev(np.linspace(0,1,n),t),1); q[:,1]+=gaussian_filter1d(rg.normal(0,1,n),26)*2.6+gaussian_filter1d(rg.normal(0,1,n),9)*1.1+gaussian_filter1d(rg.normal(0,1,n),2.5)*.28; return (q-[120,205])*4
def ruga(P,f,larg=2.2,ombro=15.,quebra=.35):
    # sulco estreito com as dobras de pele levantadas dos dois lados; f = força; some nas pontas
    q=linha(P); n=len(q); s=np.linspace(0,1,n); a=np.clip(np.minimum(s/.16,(1-s)/.16),0,1)**.8*(1-quebra*np.clip(gaussian_filter1d(rg.normal(0,1,n),16)*4.2,0,1)); k=4; hh,ww=h//k,w//k; Q=q/k; Y,X=np.mgrid[0:hh,0:ww]; from scipy.spatial import cKDTree
    d_,i=cKDTree(q).query(np.stack([xx.ravel(),yy.ravel()],1),distance_upper_bound=60); ok=np.isfinite(d_); i=np.where(ok,i,0); A=np.where(ok,a[i],0).reshape(h,w); d=np.where(ok,d_,60).reshape(h,w); tg=np.gradient(q,axis=0); nr=np.stack([-tg[:,1],tg[:,0]],1); nr/=np.linalg.norm(nr,axis=1,keepdims=True)+1e-9; sd=(((np.stack([xx.ravel(),yy.ravel()],1)-q[i])*nr[i]).sum(1)).reshape(h,w)
    fim=np.exp(-(np.abs(d-np.abs(sd))/5.)**2); g1=np.exp(-(sd/larg)**2); g2=np.exp(-(sd/(larg*3.4))**2); do=np.exp(-((sd-ombro)/(ombro*.62))**2)*.85+np.exp(-((sd+ombro)/(ombro*.62))**2); return (f*A*fim*(-g1-.55*g2+.58*do)).astype('f'),(f*A*fim*(g1+.35*g2)).astype('f')
RUGAS=[(((138,269),(165,270),(190,268.5),(206,267.5),(226,268),(246,266),(263,265),(280,268),(293,273),(306,278)),1.),(((136,286),(163,287),(190,285),(215,285.5),(240,285),(262,284),(285,284.5),(304,287),(320,292)),.95),(((156,303),(186,304),(212,302.5),(240,301),(266,302.5),(292,307),(314,314)),.62),(((160,251),(196,249),(228,250.5),(254,248),(278,252)),.50),(((150,277),(172,278.5),(196,277)),.42),(((232,276.5),(250,275),(268,277.5),(284,280)),.45),(((228,317),(246,311),(270,309),(296,314),(316,322)),.40),(((150,318),(172,312),(196,313)),.36),(((176,236),(204,234.5),(236,236)),.26),(((250,293),(272,293.5),(296,297)),.36),
 (((204,308),(202.5,322),(204.5,336),(208,349)),.85),(((222,306),(224.5,320),(225,335),(222,349)),.85),(((213,316),(213.5,328),(214,340)),.34)]
R=np.zeros((h,w),'f'); C=np.zeros((h,w),'f')
for P,f in RUGAS: a,b=ruga(P,f); R+=a; C=np.maximum(C,b)
fin=np.zeros((h,w),'f')                                               # rede de riscos miúdos, quase deitados
for _ in range(210):
    x,y=rg.uniform(8,w-8),rg.uniform(60,h-20); l=rg.uniform(14,62); an=rg.normal(0,.22) if rg.uniform()<.72 else rg.normal(1.2,.5)*rg.choice([-1,1]); t=np.linspace(-.5,.5,10); px=x+np.cos(an)*l*t; py=y+np.sin(an)*l*t+np.cumsum(rg.normal(0,.7,10)); f=rg.uniform(.25,1.)
    for j in range(9): cv2.line(fin,(int(px[j]*8),int(py[j]*8)),(int(px[j+1]*8),int(py[j+1]*8)),float(f*np.sin(np.pi*(j+.6)/9.2)),1,cv2.LINE_AA,3)
fin=G(fin,.9)*1.5; por=np.zeros((h,w),'f')
for y in np.arange(3,h-3,6.4):
    for x in np.arange(3,w-3,6.4): r=rg.uniform(.65,1.55); cv2.ellipse(por,(int((x+rg.normal(0,2.3))*8),int((y+rg.normal(0,2.3))*8)),(int(r*1.15*8),int(r*.8*8)),rg.uniform(-25,25),0,360,float(rg.uniform(.25,1.)),-1,cv2.LINE_AA,3)
por=G(por,.75); vb=(linha(((322,238),(314,252),(319,268),(311,284),(316,300),(309,318)))); ve=np.zeros((h,w),np.uint8); cv2.polylines(ve,[np.int32(vb*8)],False,255,9,cv2.LINE_AA,3); vb=linha(((314,252),(300,258),(292,250))); cv2.polylines(ve,[np.int32(vb*8)],False,190,6,cv2.LINE_AA,3); ve=G(ve.astype('f')/255,4.2)
gr=ruido(1.25)-.8*ruido(3.1); gr/=gr.std(); m1,m2,m3=ruido(34),ruido(12),ruido(5,3.4)
sar=np.zeros((h,w),'f')                                               # sardas e manchinhas de sol
for _ in range(34): r=rg.gamma(3.,.95); cv2.ellipse(sar,(int(rg.uniform(20,w-10)*8),int(rg.uniform(70,h-60)*8)),(int(r*1.2*8),int(r*8)),rg.uniform(0,180),0,360,float(rg.uniform(.25,1.)),-1,cv2.LINE_AA,3)
sar=G(sar,1.6)
sm=lambda v:np.clip(v,0,1)**2*(3-2*np.clip(v,0,1)); reg=sm((gx-124)/10)*sm((348-gx)/9)*sm((gy-214)/12)*sm((346-gy)/20); reg=reg*(1-sm((gy-318)/10)*(1-np.exp(-((gx-213)/17)**2)))
Y=slice(Y0,Y1); X=slice(X0,X1)
for e in ('','e'):
    c=cv2.imread(f'pele_cor_v4{e}.png'); r=cv2.imread(f'pele_relevo_v4{e}.png',0); L,A,B=cv2.split(cv2.cvtColor(c[Y,X].astype('f')/255,cv2.COLOR_BGR2LAB)); R0=(r[Y,X].astype('f')-128)/6
    # tira a claridade que veio pintada na arte (manchas largas de luz) e deixa a cor da testa por igual
    pz=reg+1e-3; pl=lambda x,s: G(x*pz,s)/G(pz,s)
    for q_,f_ in ((L,.86),(A,.80),(B,.86)): bx=pl(q_.copy(),30); q_-=reg*f_*(bx-np.average(bx,weights=reg))
    L=L+reg*(-3.9*C-1.5*np.clip(-R,0,1)*2-3.4*fin-3.4*por+.9*gr+1.5*m1+1.7*m2+.9*m3-8.5*sar-2.0*ve); A=A+reg*(2.2*C+1.2*fin+.8*por+1.5*np.maximum(m1,-.35)+1.3*np.maximum(m2,-.5)+.6*m3+2.0*sar-1.3*ve); B=B+reg*(.6*C-.5*m1+.5*m2+2.2*sar-2.4*ve)
    R1=R0*.75+reg*(13.0*R-4.6*fin-4.6*por+1.0*gr+1.2*m3+4.6*ve+1.8*m2)
    c[Y,X]=(np.clip(cv2.cvtColor(np.dstack([L,A,B]).astype('f'),cv2.COLOR_LAB2BGR),0,1)*255).round().astype(np.uint8); r[Y,X]=np.clip(128+(R0*(1-reg)+R1*reg)*6,0,255).astype(np.uint8); cv2.imwrite(f'pele_cor_v6{e}.png',c); cv2.imwrite(f'pele_relevo_v6{e}.png',r)
    if not e: cv2.imwrite('/tmp/t6.jpg',np.hstack([c[Y,X],cv2.cvtColor(r[Y,X],cv2.COLOR_GRAY2BGR)]))
print('OK testa')
