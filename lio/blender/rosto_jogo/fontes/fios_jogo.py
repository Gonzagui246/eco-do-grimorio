# Dos fios do Blender (curvas) aos fios do jogo: escolhe os que aparecem, reamostra, calcula profundidade e normal. Saída: kit/fios.npz (compacto).
import numpy as np,time,sys
from scipy.ndimage import map_coordinates
T=time.time(); diz=lambda *a:print(round(time.time()-T,1),*a,flush=True); R=np.random.default_rng(7); P='/home/user/jogo3d/'
D=np.load(P+'fios/fios.npz'); C=np.load(P+'fios/campo.npz'); mn,H=C['mn'],float(C['H']); AO=C['ao'].astype(np.float32); NV=C['nrm'].astype(np.float32)
VV=np.load(P+'fios/volume.npz'); from scipy.ndimage import gaussian_filter as gf_; DEN=gf_(np.minimum(VV['cab']+VV['bar']+VV['sob'],600),1.4)
nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def am(v,p): q=((p-mn)/H-.5).reshape(-1,3).T; return map_coordinates(v,q,order=1,mode='nearest').reshape(p.shape[:-1])
# grupo: quantos fios, anéis, largura (vezes o fio real), quanto pesa aparecer
CFG={'Cabelo':(int(sys.argv[1]) if len(sys.argv)>1 else 34000,(6,8,11,14),2.0,1.1),'Barba':(int(sys.argv[2]) if len(sys.argv)>2 else 26000,(4,5,7),1.8,.9),'Sobrancelha':(2900,(6,),1.35,0),'Cilios':(320,(6,),1.6,0)}
# cor média em volta de cada ponto (grade de 4 mm): de longe o olho vê a mecha, não o fio
rx=np.array([0,.35,.6,1.]); LUM=lambda m:np.interp(m,rx,[.342,.0555,.0119,.0041]); H2=.004; N2=(np.array([.32,.36,.48])/H2).astype(int)+2
def media(p,m,q):
    from scipy.ndimage import gaussian_filter as gf
    s=np.zeros(N2,np.float32); w=np.zeros(N2,np.float32); j=tuple(((p-mn)/H2).astype(int).T); np.add.at(s,j,LUM(m).astype(np.float32)); np.add.at(w,j,1.); s,w=gf(s,.9),gf(w,.9)
    x=((q-mn)/H2-.5).reshape(-1,3).T; return (map_coordinates(s,x,order=1)/np.maximum(map_coordinates(w,x,order=1),1e-3)).reshape(q.shape[:-1])
out={}

def reamostra(p,r,m,i0,n,esc,A,LG):
    Pq,Wq,Mq=np.empty((len(esc),A,3),np.float32),np.empty((len(esc),A),np.float32),np.empty((len(esc),A),np.float32); t=np.linspace(0,1,A)
    for k in np.unique(n[esc]):
        s=np.flatnonzero(n[esc]==k); j=i0[esc[s]][:,None]+np.arange(k); q=p[j]; L=np.concatenate([np.zeros((len(s),1)),np.cumsum(np.linalg.norm(np.diff(q,axis=1),axis=2),1)],1); L/=np.maximum(L[:,-1:],1e-9)
        idx=np.array([np.interp(t,l,np.arange(k)) for l in L]); u=np.clip(idx.astype(int),0,k-2); w=(idx-u); l=np.arange(len(s))[:,None]
        Pq[s]=q[l,u]*(1-w)[...,None]+q[l,u+1]*w[...,None]; Wq[s]=(r[j][l,u]*(1-w)+r[j][l,u+1]*w)*2*LG; Mq[s]=m[j][l,u]*(1-w)+m[j][l,u+1]*w
    return Pq,Wq,Mq
for g,(K,AS,LG,pw) in CFG.items():
    p,r,m,n=D[g+'_p'],D[g+'_r'],D[g+'_m'],D[g+'_n']; f=np.cumsum(n); i0=f-n; a=am(AO,p)
    vis=np.add.reduceat(a,i0)/n
    if K<len(n):
        w=(.05+np.clip(vis/.30,0,1))**pw; esc=np.sort(np.argpartition(-(R.random(len(n))**(1/w)),K)[:K])
    else: esc=np.arange(len(n))
    # quantos anéis: o menor que não se afasta do fio mais que .5 mm
    ref=reamostra(p,r,m,i0,n,esc,61,LG)[0]; qual=np.full(len(esc),len(AS)-1)
    for k in range(len(AS)-2,-1,-1):
        A=AS[k]; x=np.linspace(0,A-1,61); u=np.clip(x.astype(int),0,A-2); q=reamostra(p,r,m,i0,n,esc,A,LG)[0]; e=np.linalg.norm(q[:,u]*(1-(x-u))[None,:,None]+q[:,u+1]*(x-u)[None,:,None]-ref,axis=2).max(1); qual[(e<(.0013 if g=='Cabelo' else .0006))&(qual==k+1)]=k
    for k,A in enumerate(AS):
        es=esc[qual==k]
        if not len(es): continue
        Pq,Wq,Mq=reamostra(p,r,m,i0,n,es,A,LG)
        dr=nor(np.concatenate([Pq[:,1:2]-Pq[:,:1],Pq[:,2:]-Pq[:,:-2],Pq[:,-1:]-Pq[:,-2:-1]],1)); nv=nor(np.stack([am(NV[...,c],Pq) for c in range(3)],-1)); ao=am(AO,Pq+nv*{'Cabelo':.0015,'Barba':.0028,'Sobrancelha':.0055,'Cilios':.004}[g])
        b=(nv*dr).sum(-1); c=nv-dr*b[...,None]; ruim=np.linalg.norm(c,axis=-1)<.05; alt=np.cross(dr,np.array([.3,.2,.93])); c[ruim]=alt[ruim]; c=nor(c)
        out[g+str(k)]=dict(p=Pq,w=Wq,m=Mq,ao=ao,b=b,n=c,c=media(p,m,Pq),k=1-np.exp(-am(DEN,Pq)*.010)); diz(g,len(n),'→',len(es),'fios de',A,'anéis | ao',np.percentile(ao,[5,50,95]).round(3),'| cor média',np.percentile(out[g+str(k)]['c'],[5,50,95]).round(3))
sv={}
for g,d in out.items():
    sv[g+'_p']=np.round((d['p']-mn)/(np.array([.32,.36,.48]))*65535).clip(0,65535).astype(np.uint16); sv[g+'_w']=np.round(np.clip(d['w']/.002,0,1)*65535).astype(np.uint16); sv[g+'_m']=np.round(np.clip(d['m'],0,1)*255).astype(np.uint8); sv[g+'_ao']=np.round(np.sqrt(np.clip(d['ao'],0,1))*255).astype(np.uint8); sv[g+'_n']=np.round(d['n']*127).astype(np.int8); sv[g+'_b']=np.round(d['b']*127).astype(np.int8); sv[g+'_k']=np.round(np.clip(d['k'],0,1)*255).astype(np.uint8); sv[g+'_c']=np.round(np.sqrt(np.clip(d['c']/.35,0,1))*255).astype(np.uint8)
np.savez_compressed(P+'kit/fios.npz',mn=mn,esc=np.array([.32,.36,.48]),**sv); import os; diz('kit/fios.npz %.1f MB'%(os.path.getsize(P+'kit/fios.npz')/1e6),'triângulos',sum(d['p'].shape[0]*(d['p'].shape[1]-1)*2 for d in out.values()))
