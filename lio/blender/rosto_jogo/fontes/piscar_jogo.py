# Leva a piscada feita no Blender (../../cutscenes/lenha/piscar.py) para as malhas do jogo: duas formas, olho meio fechado e fechado.
# Uso: python piscar_jogo.py <Lio_cutscene.blend> <piscar.npz> <saida: ../piscar.npz>
import bpy,sys,os,numpy as np
AQ=os.path.dirname(os.path.abspath(__file__)); nor=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9); Y=lambda v:np.stack([v[...,0],v[...,2],-v[...,1]],-1)
bpy.ops.wm.open_mainfile(filepath=sys.argv[1]); D=np.load(sys.argv[2]); C=np.load(os.path.join(AQ,'..','cabeca.npz')); F=np.load(os.path.join(AQ,'..','fios.npz'))
m=bpy.data.objects['Cabeca'].data; v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); v=v.reshape(-1,3).astype(float); p=C['LioCabeca.p'].astype(float); tri=C['LioCabeca.i'].astype(np.int64)
# cada vértice do jogo é um vértice do Blender (há alguns repetidos na costura da textura)
from mathutils.kdtree import KDTree
k=KDTree(len(v)); [k.insert(x,i) for i,x in enumerate(Y(v).tolist())]; k.balance(); q=[k.find(x) for x in p.tolist()]; de=np.array([a[1] for a in q]); print('LN distância máxima',max(a[2] for a in q))
def normais(P):
    a=np.zeros_like(P); f=np.cross(P[tri[:,1]]-P[tri[:,0]],P[tri[:,2]]-P[tri[:,0]]); [np.add.at(a,tri[:,j],f) for j in range(3)]; s=np.zeros((len(v),3)); np.add.at(s,de,a); return nor(s[de])
n0=normais(p); dp,dn=[],[]
for passo in(3,7): w=v.copy(); w[D['i']]=D['p'][passo]; P=Y(w)[de]; dp.append(P-Y(v)[de]); dn.append(normais(P)-n0)
dp,dn=np.array(dp),np.array(dn); i=np.flatnonzero((np.abs(dp).max((0,2))>1e-6)|(np.abs(dn).max((0,2))>2e-3)); print('LN vértices que mexem',len(i),'maior passo mm',np.linalg.norm(dp[1],axis=1).max()*1000)
c=bpy.data.objects['Cilios'].data; a=np.empty(len(c.points)*3,np.float32); c.attributes['position'].data.foreach_get('vector',a); a=a.reshape(320,-1,3); K=D['cil'].reshape(8,320,-1,3); g=F['Cilios0_p'].shape[1]; t=np.linspace(0,a.shape[1]-1,g); b=np.minimum(t.astype(int),a.shape[1]-2); f=(t-b)[None,:,None]; R=lambda x:x[:,b]*(1-f)+x[:,b+1]*f
raiz=F['Cilios0_p'][:,0]/65535.*F['esc']+F['mn']; r0=a[:,0]*1.06+np.array([0,-.0014,.8522]); d=np.linalg.norm(raiz-r0,axis=1); print('LN cílios: distância da raiz',d.max())
np.savez_compressed(sys.argv[3],i=i.astype(np.int32),p=dp[:,i].astype(np.float32),n=dn[:,i].astype(np.float32),cil=np.array([Y(R(K[s]-a)*1.06) for s in(3,7)]).astype(np.float32)); print('LN',os.path.getsize(sys.argv[3])//1024,'KB')
