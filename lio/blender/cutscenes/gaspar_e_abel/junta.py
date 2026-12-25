"""junta o render de metade dos quadros com a magia de todos.  junta.py base magia saida
base: camada=base, quadros ímpares (1,3,5...). magia: camada=magia, todos. Os quadros pares da base nascem do movimento entre os vizinhos."""
import sys,os,glob,json,shutil,numpy as np,cv2,OpenEXR
from concurrent.futures import ThreadPoolExecutor
ba,mg,sa=sys.argv[1:4]; os.makedirs(sa,exist_ok=True); cv2.setNumThreads(1)
def le(p):
    F=OpenEXR.File(p); c={x.name():x for x in F.parts}; I=np.array(c['ViewLayer.Combined'].channels['ViewLayer.Combined'].pixels)[...,:4].astype(np.float32); m=c.get('ViewLayer.Mist'); return I,None if m is None else np.array(m.channels['ViewLayer.Mist.Z'].pixels).astype(np.float32)
def cinza(I): return (np.clip(np.maximum(I[...,:3],0).mean(-1)/(np.maximum(I[...,:3],0).mean(-1)+.18),0,1)*255).astype(np.uint8)
def meio(a,b):
    (A,da),(B,db)=a,b; H,W=da.shape; o=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM); ga,gb=cinza(A),cinza(B); f=o.calc(ga,gb,None); g=o.calc(gb,ga,None); x,y=np.meshgrid(np.arange(W,dtype=np.float32),np.arange(H,dtype=np.float32))
    w=lambda I,k:cv2.remap(I,x-k[...,0]*.5,y-k[...,1]*.5,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    return (w(A,f)+w(B,g))/2,(w(da,f)+w(db,g))/2
def faz(f):
    q=lambda d,k:f'{d}/q_{k:04d}.exr'; alvo=q(sa,f)
    if os.path.exists(alvo): return
    if os.path.exists(q(ba,f)): I,d=le(q(ba,f))
    elif os.path.exists(q(ba,f-1)) and os.path.exists(q(ba,f+1)): I,d=meio(le(q(ba,f-1)),le(q(ba,f+1)))
    elif os.path.exists(q(ba,f-1)): I,d=le(q(ba,f-1))                    # último quadro
    else: print('falta a base do quadro',f); return
    M,dm=le(q(mg,f)); d=np.where(M[...,3]>.12,np.minimum(d,dm),d).astype(np.float32);          # os fios ficam na frente da fumaça
    I=I[...,:3]*(1-M[...,3:])+M[...,:3]
    OpenEXR.File([OpenEXR.Part({},{'ViewLayer.Combined':np.ascontiguousarray(I.astype(np.float16))},'ViewLayer.Combined'),OpenEXR.Part({},{'ViewLayer.Mist.Z':np.ascontiguousarray(d)},'ViewLayer.Mist')]).write(alvo+'.tmp'); os.replace(alvo+'.tmp',alvo); shutil.copy(f'{mg}/q_{f:04d}.json',f'{sa}/q_{f:04d}.json')
with ThreadPoolExecutor(4) as x: list(x.map(faz,sorted(int(p[-8:-4]) for p in glob.glob(mg+'/q_*.exr'))))
