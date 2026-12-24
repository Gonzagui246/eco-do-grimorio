# Junta tudo num GLB da cabeça (sem esqueleto, para foto; ou com pesos por nome, para o enxerto). numpy + PIL.
import numpy as np,json,struct,io,sys,os
from PIL import Image
from scipy.ndimage import map_coordinates,gaussian_filter,zoom
P='/home/user/jogo3d/'; K=P+'kit/'; nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); Y=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1).astype(np.float32)
C=np.load(P+'fios/campo.npz'); mn,H=C['mn'],float(C['H']); AO=C['ao'].astype(np.float32)
am=lambda p:map_coordinates(AO,((p-mn)/H-.5).T,order=1,mode='nearest')
pecas={}
# cabeça
c=np.load(K+'cabeca.npz'); v,n=c['v'],c['n']; a=np.mean([am(v+n*d) for d in(.0025,.005,.009)],0); a=np.clip(a/.5,0,1); a[v[:,2]<1.56]=np.maximum(a[v[:,2]<1.56],.35)
VV=np.load(P+'fios/volume.npz'); DB=gaussian_filter(np.minimum(VV['bar'],500),1.2); kb=1-np.exp(-np.maximum(map_coordinates(DB,((v+n*.003-mn)/H-.5).T,order=1,mode='nearest'),map_coordinates(DB,((v+n*.006-mn)/H-.5).T,order=1,mode='nearest'))*.012)
pecas['LioCabeca']=dict(p=Y(v),n=Y(n),t=np.c_[Y(c['t'][:,:3]),c['t'][:,3]].astype(np.float32),uv=np.c_[c['uv'][:,0],1-c['uv'][:,1]],cor=np.c_[a,np.clip((1.605-v[:,2])/.05,0,1)*np.clip((.02-v[:,1])/.03,0,1),kb,np.ones(len(a))],i=c['i'],w=c['w'])
# olhos, carúncula e córnea
M=dict(np.load(P+'fios/malhas.npz'))
for nm in('Olho','Olho.001','Cornea','Cornea.001','Caruncula','Caruncula.001','Amarra'):          # no Blender algumas malhas estão com as faces ao contrário
    q=M[nm+'_v']-M[nm+'_v'].mean(0); t=M[nm+'_t']; vol=(q[t[:,0]]*np.cross(q[t[:,1]],q[t[:,2]])).sum()
    if vol<0: M[nm+'_t']=t[:,::-1].copy()
    A=np.zeros_like(q); f=np.cross(q[M[nm+'_t'][:,1]]-q[M[nm+'_t'][:,0]],q[M[nm+'_t'][:,2]]-q[M[nm+'_t'][:,0]]); [np.add.at(A,M[nm+'_t'][:,k],f) for k in range(3)]; M[nm+'_n']=nor(A)
O=np.load(K+'olhos.npz'); vs,ns,us,is_,cs=[],[],[],[],[]; k=0
for nm in('Olho','Olho.001'):
    q=M[nm+'_v']; vs.append(q); ns.append(M[nm+'_n']); us.append(np.c_[O[nm+'_uv'][:,0],1-O[nm+'_uv'][:,1]]); is_.append(M[nm+'_t']+k); k+=len(q)
for nm in('Caruncula','Caruncula.001'):
    q=M[nm+'_v']; vs.append(q); ns.append(M[nm+'_n']); us.append(np.tile([.004,.004],(len(q),1))); is_.append(M[nm+'_t']+k); k+=len(q)
v=np.concatenate(vs); n=np.concatenate(ns); a=np.ones(len(v)); L=np.array([O['Olho_c'],O['Olho.001_c']]); R=float(O['Olho_R'])
# sombra das pálpebras no globo: distância até a pele
from scipy.spatial import cKDTree
d,_=cKDTree(c['v']).query(v); a=np.clip((d-.0002)/.0042,0,1)**.8*.82+.18; a[k-816:]=.8
pecas['LioOlho']=dict(p=Y(v),n=Y(n),uv=np.concatenate(us),cor=np.c_[a,a,a,np.ones(len(a))],i=np.concatenate(is_))
v=np.concatenate([M['Cornea_v'],M['Cornea.001_v']]); n=np.concatenate([M['Cornea_n'],M['Cornea.001_n']]); d,_=cKDTree(c['v']).query(v); a=np.clip((d-.0002)/.003,0,1); fr=v[:,1]<(L[:,1].mean()+.2*R); T_=np.concatenate([M['Cornea_t'],M['Cornea.001_t']+len(M['Cornea_v'])]); T_=T_[fr[T_].all(1)]
pecas['LioCornea']=dict(p=Y(v),n=Y(n),uv=np.zeros((len(v),2)),cor=np.c_[a,a,a,np.ones(len(a))],i=T_)
v=M['Amarra_v']*1.06+np.array([0,-.0014,.8522]); pecas['LioAmarra']=dict(p=Y(v),n=Y(M['Amarra_n']),uv=np.zeros((len(v),2)),i=M['Amarra_t'])
np.savez_compressed(K+'cabeca_pronta.npz',**{f'{k}.{x}':(y.astype(np.float32) if y.dtype==np.float64 else y) for k,d in pecas.items() for x,y in d.items()})
import importlib.util as iu; m_=iu.spec_from_file_location('rj','/home/user/wt_jogo/lio/blender/rosto_jogo/rosto_jogo.py'); rj=iu.module_from_spec(m_); m_.loader.exec_module(rj); pecas.update(rj.fios(K+'fios.npz'))
def glb(pecas,arq,imagens={}):
    J=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=list(range(len(pecas))))],nodes=[],meshes=[],materials=[],accessors=[],bufferViews=[],buffers=[{}]); B=bytearray()
    def ac(x,ct,tp,alvo=34962,norm=False):
        while len(B)%4: B.append(0)
        J['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=x.nbytes,target=alvo)); B.extend(x.tobytes()); e=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(x) if tp!='SCALAR' else x.size,type=tp)
        if norm: e['normalized']=True
        if tp=='VEC3' and ct==5126: e['min'],e['max']=x.min(0).tolist(),x.max(0).tolist()
        J['accessors'].append(e); return len(J['accessors'])-1
    for k,d in pecas.items():
        at=dict(POSITION=ac(d['p'].astype(np.float32),5126,'VEC3'),NORMAL=ac(nor(d['n']).astype(np.float32),5126,'VEC3'))
        if 't' in d: at['TANGENT']=ac(d['t'].astype(np.float32),5126,'VEC4')
        at['TEXCOORD_0']=ac(np.round(np.clip(d['uv'],0,1)*65535).astype(np.uint16),5123,'VEC2',norm=True)
        if 'uv2' in d: at['TEXCOORD_1']=ac(np.round(np.clip(d['uv2'],0,1)*65535).astype(np.uint16),5123,'VEC2',norm=True)
        if 'cor' in d: at['COLOR_0']=ac(np.round(np.clip(d['cor'],0,1)*255).astype(np.uint8),5121,'VEC4',norm=True)
        J['materials'].append(dict(name=k)); J['meshes'].append(dict(name=k,primitives=[dict(attributes=at,indices=ac(d['i'].astype(np.uint32).reshape(-1),5125,'SCALAR',34963),material=len(J['materials'])-1)])); J['nodes'].append(dict(name=k,mesh=len(J['meshes'])-1))
    J['buffers'][0]['byteLength']=len(B); j=json.dumps(J).encode(); j+=b' '*(-len(j)%4); B+=b'\0'*(-len(B)%4)
    open(arq,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(B))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(B),0x004E4942)+bytes(B)); print(arq,round(os.path.getsize(arq)/1e6,1),'MB',{k:len(d['i']) for k,d in pecas.items()})
if __name__=='__main__':
    glb(pecas,P+'godot/cab.glb')
    # texturas
    sr=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.maximum(x,1e-9)**(1/2.4)-.055); u8=lambda x:(np.clip(x,0,1)*255+.5).astype(np.uint8)
    if not os.path.exists(P+'godot/cab_cor.png') or 'tex' in sys.argv:
        os.system(f'cp {P}cab_cor.png {P}cab_normal.png {P}godot/')
        r=np.load(P+'coz_rug.npy').astype(np.float32)[...,0]; e=np.load(P+'coz_esp.npy').astype(np.float32)[...,0]; s=np.load(P+'coz_sss.npy').astype(np.float32)[...,0]; f=r.shape[0]/e.shape[0]; e=zoom(e,f,order=1)[:r.shape[0],:r.shape[1]]; s=zoom(s,f,order=1)[:r.shape[0],:r.shape[1]]
        Image.fromarray(np.dstack([u8(r),u8(np.sqrt(np.clip(e,0,1)/2)),u8(s/.4)])).save(P+'godot/cab_mapa.png'); print('mapa',r.mean(),e.mean(),e.min(),e.max(),s.mean(),s.max())
        z=np.load(K+'olho_cor.npz'); x=z['px'].astype(np.float32).copy(); x[:24,:24]=z['car']; Image.fromarray(u8(sr(x))).save(P+'godot/olho_cor.png')
