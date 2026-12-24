# Vistas do Lio novo, com a luz girando junto da câmera.
# No Blender: blender -b --python vistas.py -- <escala> <amostras> <vistas,separadas,por,virgula> <arquivo.blend, caminho completo> - <começo do nome das imagens>
# Exemplo de vistas: rosto, rostof (de frente), rostol (de lado), rostoc (de costas), frente, costas, arte (busto), cinto, mao. Usa a placa de vídeo se houver.
import bpy,sys,os,numpy as np
if '--' in sys.argv: sys.argv=sys.argv[:1]+sys.argv[sys.argv.index('--')+1:]
from mathutils import Vector as V, Matrix as Mx
e=float(sys.argv[1]); am=int(sys.argv[2]); vs=sys.argv[3].split(','); bpy.ops.wm.open_mainfile(filepath=sys.argv[4]); S=bpy.context.scene;
pr=bpy.context.preferences.addons['cycles'].preferences
for tipo in ('OPTIX','CUDA'):
    try: pr.compute_device_type=tipo; pr.get_devices()
    except Exception: continue
    if any(d.type==tipo for d in pr.devices):
        for d in pr.devices: d.use=d.type==tipo
        S.cycles.device='GPU'; print('placa',tipo); break
S.cycles.samples=am; S.render.use_persistent_data=True
if len(sys.argv)>5:
    for n in [k for k in sys.argv[5].split(',') if k!='-']: bpy.data.objects[n].hide_render=True
P=sys.argv[6] if len(sys.argv)>6 else '/tmp/w_'
# nome: azimute, elevação, lente, alvo (m), distância, largura, altura
VV={'rostol':(82,5,118,(0,-.05,1.700),1.5,1200,1400),'rosto':(8,3,118,(-.004,-.075,1.700),1.42,1200,1400),'rostof':(-20,2,118,(-.004,-.075,1.700),1.42,1200,1400),'rostoc':(150,8,118,(0,-.03,1.700),1.5,1200,1400),'mangac':(-35,4,190,(-.22,-.05,1.36),2.0,1000,1000),'mangae':(20,4,190,(.22,-.05,1.36),2.0,1000,1000),'mao':(-70,5,190,(-.25,-.14,.90),1.9,1000,1000),'maoe':(60,5,190,(.25,-.14,.90),1.9,1000,1000),'bolsa':(128,8,170,(.17,.09,.99),2.0,1000,1000),'bolsaf':(55,6,170,(.13,-.12,.99),2.0,1000,1000),'bolsad':(-62,6,170,(-.14,-.12,.97),2.0,1000,1000),'frente':(-20,2,62,(0,0,.93),4.1,620,1070),'reto':(0,2,62,(0,0,.93),4.1,620,1070),'lado':(-90,2,62,(0,0,.93),4.1,620,1070),'costas':(158,2,62,(0,0,.93),4.1,620,1070),'ladod':(88,2,62,(0,0,.93),4.1,620,1070),
'peito':(-20,4,95,(0,0,1.33),2.4,1200,1000),'capuzc':(158,8,95,(0,0,1.38),2.4,1200,1000),'capuzl':(-75,6,95,(0,0,1.38),2.4,1200,1000),'arte':(-3,3,72,(.0,.0,1.50),1.75,1120,1300),'cinto':(-15,2,120,(0,0,1.02),2.4,1300,1000),'cintoc':(165,2,120,(0,0,1.02),2.4,1300,1000),'cintol':(-88,2,120,(0,0,1.02),2.4,1000,1100),
'saia':(-15,2,95,(0,0,.62),2.6,1200,1100),'saiac':(165,2,95,(0,0,.62),2.6,1200,1100),'braco':(-55,4,130,(-.28,-.02,1.10),2.2,900,1200),'bracod':(40,4,130,(.28,-.02,1.10),2.2,900,1200),'perna':(-25,6,120,(0,0,.27),2.6,1200,1100),'bota':(-35,18,170,(-.12,-.05,.09),2.4,1200,900)}
LZ=[(o,o.matrix_world.copy()) for o in S.objects if o.type=='LIGHT' and o.name.split('.')[0]=='a']
BR=bpy.data.objects['Brilho do olho']; BR.hide_render=True; BR.data.size=.15; BR.data.energy=5.5; gz=np.array(Mx.Rotation(np.radians(-20),3,'Z')@V((0,-.993,-.10))); dg=bpy.context.evaluated_depsgraph_get(); oc=[]      # olhar
for o in bpy.data.objects:
    if o.name.split('.')[0]=='Olho': e_=o.evaluated_get(dg); m_=e_.to_mesh(); x_=np.zeros(len(m_.vertices)*3,'f'); m_.vertices.foreach_get('co',x_); oc.append(np.array(e_.matrix_world@V(x_.reshape(-1,3).mean(0))))
pt=V(np.mean(oc,0)); print('olhos em',pt)
for nome in vs:
    az,el,lente,al,di,w,h=VV[nome]; al=V(al); d=V((np.sin(np.radians(az)),-np.cos(np.radians(az)),np.tan(np.radians(el)))).normalized(); c=bpy.data.cameras.new(nome); k=bpy.data.objects.new(nome,c); S.collection.objects.link(k); k.location=al+d*di; k.rotation_euler=d.to_track_quat('Z','Y').to_euler(); c.lens=lente; S.camera=k
    if nome.startswith('rosto') or nome in('frente','arte'):
        BR.hide_render=False; vw=np.array((k.location-pt).normalized()); dr=np.cross([0,0,1],gz); dr/=np.linalg.norm(dr); nn=gz+np.tan(np.radians(5))*np.cross(gz,dr)+np.tan(np.radians(9))*dr; nn/=np.linalg.norm(nn); rf=V(2*(nn@vw)*nn-vw); BR.location=pt+rf*1.35; BR.rotation_euler=rf.to_track_quat('Z','Y').to_euler()
    else: BR.hide_render=True
    gira=Mx.Rotation(np.radians(az+20),4,'Z')
    for o,m0 in LZ: o.matrix_world=gira@m0
    if bpy.data.objects.get('Fundo'): bpy.data.objects['Fundo'].matrix_world=gira
    S.render.resolution_x=int(w*e); S.render.resolution_y=int(h*e); S.render.filepath=f'{P}{nome}.png'
    if os.environ.get('BORDA'): bx=[float(q) for q in os.environ['BORDA'].split(',')]; S.render.use_border=S.render.use_crop_to_border=True; S.render.border_min_x,S.render.border_max_x,S.render.border_min_y,S.render.border_max_y=bx      # só um pedaço: x0,x1,y0,y1 (0 a 1, y de baixo para cima)
    bpy.ops.render.render(write_still=True)
