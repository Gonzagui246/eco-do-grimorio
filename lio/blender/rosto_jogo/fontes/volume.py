# Volume do cabelo e da barba: densidade em grade, oclusão por direções e normal para fora. Só numpy/scipy.
import numpy as np,time
from scipy import ndimage as nd
T=time.time(); diz=lambda *a:print(round(time.time()-T,1),*a,flush=True)
D=np.load('/home/user/jogo3d/fios/fios.npz'); M=np.load('/home/user/jogo3d/fios/malhas.npz')
H=.0025; mn=np.array([-.15,-.21,1.45]); mx=np.array([.15,.12,1.91]); N=np.ceil((mx-mn)/H).astype(int)
def depoe(k):
    p,r,n=D[k+'_p'],D[k+'_r'],D[k+'_n']; f=np.cumsum(n); e=np.ones(len(p),bool); e[f-1]=False; i=np.flatnonzero(e); a,b=p[i],p[i+1]; L=np.linalg.norm(b-a,axis=1); d=r[i]+r[i+1]
    g=np.zeros(N,np.float32)
    for t in(.25,.75):
        q=((a*(1-t)+b*t)-mn)/H-.5; j=np.floor(q).astype(int); w=q-j
        for c in range(8):
            o=np.array([c&1,c>>1&1,c>>2&1]); u=j+o; ww=np.prod(np.where(o,w,1-w),1)*L*d*.5; ok=((u>=0)&(u<N)).all(1); np.add.at(g,tuple(u[ok].T),ww[ok].astype(np.float32))
    return g/H**3                                    # área projetada por volume = extinção (1/m)
g={k:depoe(k) for k in('Cabelo','Barba','Sobrancelha')}; diz('densidade',N,{k:(round(float(v.max())),round(float(v[v>5].mean()))) for k,v in g.items()})
# cabeça como sólido: superfície + preenchimento por fatias
v,t=M['Cabeca_v'],M['Cabeca_t']; s=np.zeros(N,bool); A=v[t]
for a in np.linspace(0,1,5):
    for b in np.linspace(0,1-a,5):
        q=A[:,0]*a+A[:,1]*b+A[:,2]*(1-a-b); j=((q-mn)/H).astype(int); ok=((j>=0)&(j<N)).all(1); s[tuple(j[ok].T)]=True
s=nd.binary_closing(s,iterations=5); ch=np.zeros_like(s)
for z in range(N[2]): ch[:,:,z]=nd.binary_fill_holes(s[:,:,z])
diz('cabeça sólida',ch.sum()*H**3*1e3,'litros')
np.savez_compressed('/home/user/jogo3d/fios/volume.npz',mn=mn,H=H,cab=g['Cabelo'],bar=g['Barba'],sob=g['Sobrancelha'],sol=ch)
# oclusão: transmitância média em 48 direções (peso maior para cima, de onde vem a luz do céu)
ext=g['Cabelo']+g['Barba']+g['Sobrancelha']+ch*1500.
def ao(ext,nd_=48,passo=1.5,alc=26):
    k=np.arange(nd_)+.5; ph=np.arccos(1-2*k/nd_); th=np.pi*(1+5**.5)*k; d=np.c_[np.cos(th)*np.sin(ph),np.sin(th)*np.sin(ph),np.cos(ph)]; som=np.zeros(ext.shape,np.float32); pw=0
    for x in d:
        ac=np.zeros(ext.shape,np.float32)
        for i in range(1,alc+1):
            ds=x*i*passo; ac+=nd.shift(ext,-ds,order=0,mode='constant') if i<4 else np.roll(ext,tuple(np.round(-ds).astype(int)),(0,1,2))
        w=.6+.4*x[2]; som+=np.exp(-ac*H*passo)*w; pw+=w
    return som/pw
o=ao(ext); diz('oclusão',np.percentile(o[g['Cabelo']>20],[5,50,95]).round(3))
b=nd.gaussian_filter(np.minimum(g['Cabelo']+g['Barba'],400)+ch*400.,3.2); G=np.stack(np.gradient(b),-1); G/=-np.maximum(np.linalg.norm(G,axis=-1,keepdims=True),1e-6)
np.savez('/home/user/jogo3d/fios/campo.npz',mn=mn,H=H,ao=o.astype(np.float16),nrm=G.astype(np.float16)); diz('pronto')
