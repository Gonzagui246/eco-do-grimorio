"""Piscada do Lio: a pálpebra de cima desce girando em volta do olho e a de baixo sobe um pouco. Grava as posições em 8 passos.
python piscar.py <Lio_cutscene.blend> <piscar.npz>"""
import bpy,sys,math,numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
smooth=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1)); P=8
bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
def me(n): o=bpy.data.objects[n]; m=o.data; v=np.empty(len(m.vertices)*3,np.float32); m.vertices.foreach_get('co',v); return v.reshape(-1,3).astype(float),[tuple(p.vertices) for p in m.polygons]
H,Hf=me('Cabeca'); bv=BVHTree.FromPolygons(H.tolist(),Hf); cil=bpy.data.objects['Cilios'].data; cp=np.empty(len(cil.points)*3,np.float32); cil.attributes['position'].data.foreach_get('vector',cp); cp=cp.reshape(-1,3).astype(float); ESC,DES=1.06,np.array([0,-.0014,.8522]); CP=cp*ESC+DES; ini=np.array([c.first_point_index for c in cil.curves]); tam=np.array([c.points_length for c in cil.curves])
idx=[]; passos=[]; CN=np.repeat(CP[None],P+1,0)
for s in('','.001'):
    O,_=me('Olho'+s); C,_=me('Cornea'+s); x=np.linalg.lstsq(np.column_stack([2*O,np.ones(len(O))]),(O*O).sum(1),rcond=None)[0]; c=x[:3]; r=math.sqrt(x[3]+c@c); S=np.concatenate([O,C])-c; Sr=np.linalg.norm(S,axis=1); Sd=S/Sr[:,None]
    def casca(d):                                                           # raio do olho (com a córnea) na direção d
        o=np.empty(len(d))
        for i in range(0,len(d),2000): k=d[i:i+2000]@Sd.T; j=np.argpartition(-k,6,1)[:,:6]; o[i:i+2000]=np.take_along_axis(np.broadcast_to(Sr,k.shape),j,1).max(1)
        return o
    # abertura do olho: ângulo da borda de cima e da de baixo em cada fatia
    xs=np.linspace(-1.05,1.05,85)*r; up=np.full(len(xs),np.nan); lo=up.copy()
    for i,x0 in enumerate(xs):
        R0=math.sqrt(max(r*r-x0*x0,0)); livre=[]
        for a in np.arange(-45,31,.5):
            t=math.radians(a); d=V((0,-math.cos(t),math.sin(t))); h=bv.ray_cast(V(c)+V((x0,0,0))+d*max(R0*.98,.001),d,r*.8); livre.append(h[0] is None)
        L=np.array(livre); k=np.flatnonzero(L)
        if len(k)>3 and R0>.004: g=np.split(k,np.flatnonzero(np.diff(k)>1)+1); g=max(g,key=len); lo[i],up[i]=-45+.5*g[0],-45+.5*g[-1]
    ok=np.isfinite(up)&(np.nan_to_num(lo)<-5); m=len(xs)//2; e=m-np.argmin(ok[m::-1]) if not ok[:m+1].all() else -1; d=m+np.argmin(ok[m:]) if not ok[m:].all() else len(xs); ok[:e+1]=False; ok[d:]=False; a,b=xs[ok].min(),xs[ok].max(); mei=np.interp(xs,xs[ok],((up+lo)/2)[ok]); up=np.where(ok,up,mei); lo=np.where(ok,lo,mei); ker=np.array([1,2,3,2,1])/9; sua=lambda y:np.convolve(np.pad(y,2,'edge'),ker,'valid'); up,lo=sua(up),sua(lo); print('LN',s,'abertura de',round(a/r,2),'a',round(b/r,2),'altura max',(up-lo).max().round(1),'graus')
    sel=np.flatnonzero(np.linalg.norm(H-c,axis=1)<2.3*r); p=H[sel]-c; X=p[:,0]; al=np.degrees(np.arctan2(p[:,2],-p[:,1])); R=np.hypot(p[:,1],p[:,2]); ro=np.linalg.norm(p,axis=1); U=np.interp(X,xs,up); Lw=np.interp(X,xs,lo); gap=np.maximum(U-Lw,0)*smooth(a-.003,a+.0002,X)*(1-smooth(b-.0002,b+.003,X)); cima=al>(U+Lw)/2
    perto=(1-smooth(1.30*r,2.05*r,ro))*(p[:,1]<.004); sa=np.where(cima,al-U,Lw-al); w=np.where(cima,1-smooth(3.,34.,sa),1-smooth(2.,24.,sa))*perto; ang=np.where(cima,-gap*.90-1.6*smooth(0,2.,gap),gap*.10)*w
    rs0=casca(p/ro[:,None]); folga=ro-rs0; Y=[]
    def gira(q,ang,folga,cola):
        t=np.radians(ang); y,z=q[:,1],q[:,2]; n=np.column_stack([q[:,0],y*np.cos(t)+z*np.sin(t),-y*np.sin(t)+z*np.cos(t)]); ro=np.linalg.norm(n,axis=1); d=n/ro[:,None]; rs=casca(d); alvo=rs+np.maximum(folga,.00012); return d*(ro*(1-cola)+alvo*cola)[:,None]
    cola=(1-smooth(.0022,.0060,folga))*np.clip(np.abs(ang)/2,0,1)
    for k in range(1,P+1): Y.append(c+gira(p,ang*k/P,folga,cola))
    mv=np.abs(np.array(Y)-H[sel]).max((0,2))>2e-6; idx.append(sel[mv]); passos.append(np.array(Y)[:,mv]); print('LN',s,'vértices',mv.sum(),'maior passo mm',(np.linalg.norm(Y[-1]-H[sel],axis=1).max()*1000).round(2))
    q=CP-c; per=np.linalg.norm(q[ini],axis=1)<1.8*r
    for i in np.flatnonzero(per):
        f=slice(ini[i],ini[i]+tam[i]); q0=q[ini[i]]; a0=np.degrees(np.arctan2(q0[2],-q0[1])); u,l=np.interp(q0[0],xs,up),np.interp(q0[0],xs,lo); g=max(u-l,0); an=(-g*.90-1.6*float(smooth(0,2.,g))) if a0>(u+l)/2 else g*.10; d0=q0/np.linalg.norm(q0); fo=np.linalg.norm(q0)-casca(d0[None])[0]
        for k in range(1,P+1):
            t=math.radians(an*k/P); y,z=q[f][:,1],q[f][:,2]; n=np.column_stack([q[f][:,0],y*math.cos(t)+z*math.sin(t),-y*math.sin(t)+z*math.cos(t)]); d=n[0]/np.linalg.norm(n[0]); n=n+d*(casca(d[None])[0]+fo-np.linalg.norm(n[0])); CN[k,f]=c+n
np.savez_compressed(sys.argv[2],i=np.concatenate(idx),p=np.concatenate(passos,1).astype(np.float32),cil=((CN[1:]-DES)/ESC).astype(np.float32)); print('LN salvo',len(np.concatenate(idx)),CN.shape)
