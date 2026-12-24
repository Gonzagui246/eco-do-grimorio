# versão leve do cabelo e da barba para a tela, cores da visão rápida e conferência em Workbench.  uso: tela_v4.py <entrada> <saida>
from lio import *; import cv2
from scipy.ndimage import map_coordinates
bpy.ops.wm.open_mainfile(filepath=RAIZ+sys.argv[1]); S=bpy.context.scene; r2=np.random.default_rng(1)
# poda: fio que atravessava o pano termina no pano (na pose de apresentação)
S.frame_set(S.frame_current); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); arm=bpy.data.objects['Esqueleto']; ae=arm.evaluated_get(dg); aw=np.array(ae.matrix_world); PB=np.array(ae.pose.bones['Head'].matrix); BL=np.array(arm.data.bones['Head'].matrix_local); HW=aw@PB@np.linalg.inv(BL)@np.linalg.inv(np.array(arm.matrix_world))@np.array(MT)
VV,FF,b0=[],[],0
for n_ in ('Capuz','GolaTras'):
    e_=bpy.data.objects[n_].evaluated_get(dg); m_=e_.to_mesh(); x=cos_(m_); M_=np.array(e_.matrix_world); VV.append(x@M_[:3,:3].T+M_[:3,3]); FF+=[tuple(i+b0 for i in f.vertices) for f in m_.polygons]; b0+=len(x)
VV=np.concatenate(VV); bp=BVHTree.FromPolygons(VV.tolist(),FF); topo=VV[:,2].max()+.004
for nome in ('Barba','Cabelo'):
    c=bpy.data.objects[nome].data; ps=np.zeros(len(c.points)*3,'f'); c.attributes['position'].data.foreach_get('vector',ps); ps=ps.reshape(-1,3).astype(float); w_=ps@HW[:3,:3].T+HW[:3,3]; of=np.zeros(len(c.curves)+1,'i'); c.curve_offset_data.foreach_get('value',of); nc=0; mn=np.minimum.reduceat(w_[:,2],of[:-1])
    for i in np.where(mn<topo)[0]:
        q=w_[of[i]:of[i+1]]; k=len(q)
        for j in range(k-1):
            if min(q[j,2],q[j+1,2])>topo: continue
            d_=q[j+1]-q[j]; l_=np.linalg.norm(d_)
            if l_<1e-7: continue
            h=bp.ray_cast(V(q[j]),V(d_/l_),l_)
            if h[0] is not None:
                fr=max(.06,(j+h[3]/l_)/(k-1)-.02); t_=np.linspace(0,1,k)*fr*(k-1); a_=np.minimum(t_.astype(int),k-2); u_=(t_-a_)[:,None]; P_=ps[of[i]:of[i+1]].copy(); ps[of[i]:of[i+1]]=P_[a_]*(1-u_)+P_[a_+1]*u_; nc+=1; break
    c.attributes['position'].data.foreach_set('vector',ps.astype('f').ravel()); c.update_tag(); print('OK poda',nome,nc,'de',len(mn))
for nome,qt,mult in (('Cabelo',8200,4.6),('Barba',5200,3.6)):
    h=bpy.data.objects[nome]; c=h.data; ps=np.zeros(len(c.points)*3,'f'); c.attributes['position'].data.foreach_get('vector',ps); ps=ps.reshape(-1,3); ra=np.zeros(len(c.points),'f'); c.attributes['radius'].data.foreach_get('value',ra)
    of=np.zeros(len(c.curves)+1,'i'); c.curve_offset_data.foreach_get('value',of); tam=np.diff(of); w=np.where(tam>=9,1.,.12); e=np.sort(r2.choice(len(tam),qt,replace=False,p=w/w.sum())); idx=[of[i]+np.unique(np.linspace(0,tam[i]-1,min(tam[i],11 if nome=='Cabelo' else 7)).round().astype(int)) for i in e]; tm=[len(i) for i in idx]; idx=np.concatenate(idx)
    d=bpy.data.hair_curves.new(nome+'_tela'); d.add_curves(tm); d.attributes['position'].data.foreach_set('vector',ps[idx].ravel()); (d.attributes.get('radius') or d.attributes.new('radius','FLOAT','POINT')).data.foreach_set('value',ra[idx]*mult)
    t=bpy.data.objects[nome+'_tela']; velho=t.data; d.materials.append(velho.materials[0]); t.data=d; bpy.data.hair_curves.remove(velho); t.name=nome+'_tela'; t.hide_render=True; t.hide_viewport=False; h.hide_viewport=True; h.hide_render=False; print('OK',nome,len(tam),'tela',len(tm))
# rosto na visão rápida com as texturas novas
o=bpy.data.objects['Cabeca']; me=o.data; nv=len(me.vertices)
def vuv(n): lv=np.zeros(len(me.loops),'i'); me.loops.foreach_get('vertex_index',lv); u=np.zeros(len(me.loops)*2,'f'); me.uv_layers[n].data.foreach_get('uv',u); r=np.zeros((nv,2)); r[lv]=u.reshape(-1,2); return r
def atr(n): w=np.zeros(nv,'f'); me.attributes[n].data.foreach_get('value',w); return w[:,None].astype(float)
def amostra(p,uv): im=cv2.GaussianBlur(cv2.imread(RAIZ+p),(0,0),3); h,w=im.shape[:2]; return (im[np.clip((1-uv[:,1])*h,0,h-1).astype(int),np.clip(uv[:,0]*w,0,w-1).astype(int)][:,::-1]/255.)**2.2
w,vi,co=atr('peso'),atr('visto'),atr('couro'); c=amostra('pele_cor_v4e.png',vuv('espelho'))*(1-w)+amostra('pele_cor_v4.png',vuv('arte'))*w; c=c*[.8,.78,.77]; c=np.array([.4,.2,.13])*(1-vi)+c*vi; c=c*(1-.95*co)+np.array([.022,.016,.012])*.95*co
a=me.color_attributes['tela']; a.data.foreach_set('color',np.c_[np.clip(c,0,1),np.ones(nv)].astype('f').ravel()); me.color_attributes.active_color=a
am=bpy.data.objects['Amarra']; a=am.data.color_attributes.new('tela','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.tile([.03,.016,.009,1],len(am.data.vertices)).astype('f')); am.data.color_attributes.active_color=a
S.camera=bpy.data.objects['Camera rosto']; S.cycles.samples=32; bpy.data.orphans_purge(do_recursive=True); print('OK falta empacotar',[i.name for i in bpy.data.images if i.source=='FILE' and not i.packed_file],'ações',len(bpy.data.actions)); bpy.ops.wm.save_as_mainfile(filepath=RAIZ+sys.argv[2],compress=True)
S.render.engine='BLENDER_WORKBENCH'; S.display.shading.light='STUDIO'; S.display.shading.color_type='VERTEX'
for x in S.objects: x.hide_render=x.hide_viewport or x.name=='Chao'
S.view_settings.view_transform='Standard'; S.view_settings.look='None'; S.render.resolution_x=620; S.render.resolution_y=700; S.render.filepath='/tmp/vt_w4.png'; bpy.ops.render.render(write_still=True)
