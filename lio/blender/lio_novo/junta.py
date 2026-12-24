# junta as peças da roupa v5 no Lio da v4.  uso: junta.py <saida.blend> <peca,peca,...>
from traje import *; import time; T0=time.time(); SAIDA=sys.argv[1]; PECAS=sys.argv[2].split(',')
bpy.ops.wm.open_mainfile(filepath=RAIZ+'Lio_cutscene_v4.blend'); S=bpy.context.scene; arm=bpy.data.objects['Esqueleto']; PBn=arm.pose.bones
for n,m in zip(OS,CB['BS']): PBn[n].matrix_basis=Matrix(m)
S.frame_set(1); S.frame_start=1; bpy.context.view_layer.update()
dif=max(np.abs(np.array(PBn[n].matrix)@np.linalg.inv(np.array(arm.data.bones[n].matrix_local))-DM[i]).max() for i,n in enumerate(OS)); print('pose bate:',round(dif,6))
ANTES={o.name for o in bpy.data.objects}; col=bpy.data.collections['Lio corpo e roupa']; TIRA=dict(capuz=('Capuz','CapuzFiapos','GolaTras'),tronco=('LioTecido','TecidoFiapos','LioTraje'),cintura=('LioCouro',),maos=('LioPele',))
for p in PECAS:                                                  # sai a roupa antiga e o material dela, para não herdar o tecido velho
    for n in TIRA.get(p.split('.')[0],()):
        o=bpy.data.objects.get(n)
        if o: bpy.data.objects.remove(o)
bpy.data.orphans_purge(do_recursive=True); print('ficou de antes:',[m.name for m in bpy.data.materials])
for p in PECAS:
    for n in TIRA.get(p.split('.')[0],()):
        o=bpy.data.objects.get(n)
        if o: bpy.data.objects.remove(o)
    with bpy.data.libraries.load(RAIZ+f'pt_{p}.blend') as (a,b): b.objects=[n for n in a.objects]
    for o in b.objects:
        if o is None: continue
        if o.type=='ARMATURE': bpy.data.objects.remove(o); continue
        col.objects.link(o); 
        for m in o.modifiers:
            if m.type=='ARMATURE': m.object=arm
        if o.parent: o.parent=arm
if len(sys.argv)>3 and sys.argv[3]=='leve':                    # só para conferir a roupa: sem cabelo e barba
    for o in list(bpy.data.objects):
        if o.type in('CURVES','CURVE') or any(k in o.name for k in('Cabelo','Barba','Fiapo','Mecha','Coque','Sobranc','Cilio','Pelos ')): bpy.data.objects.remove(o)
LZR=70.; ESC=1.07                                                        # proporção da arte: cabeça um pouco maior em relação ao corpo
hb=arm.data.bones['Head']; p0=np.array(hb.head_local); pw=np.array(PBn['Head'].matrix)[:3,3]; PRESO=('Cabeca','Olho','Cornea','Caruncula')
for o in list(bpy.data.objects):
    if o.name.startswith('LinhaUmida'): bpy.data.objects.remove(o); continue
    if o.type=='MESH' and o.name.split('.')[0] in PRESO:
        gi=o.vertex_groups['Head'].index; me=o.data; w=np.array([sum(g.weight for g in v.groups if g.group==gi)/max(sum(g.weight for g in v.groups),1e-6) for v in me.vertices]); M=np.array(arm.matrix_world.inverted()@o.matrix_world); Mi=np.linalg.inv(M); c=cos_(me); q=(np.c_[c,np.ones(len(c))]@M.T)[:,:3]; q=q+(q-p0)*(ESC-1)*w[:,None]; c=(np.c_[q,np.ones(len(q))]@Mi.T)[:,:3]
        if me.shape_keys:
            for k in me.shape_keys.key_blocks: k0=np.zeros(len(me.vertices)*3,'f'); k.data.foreach_get('co',k0); k0=k0.reshape(-1,3); q=(np.c_[k0,np.ones(len(k0))]@M.T)[:,:3]; q=q+(q-p0)*(ESC-1)*w[:,None]; k.data.foreach_set('co',((np.c_[q,np.ones(len(q))]@Mi.T)[:,:3]).astype('f').ravel())
        me.vertices.foreach_set('co',c.astype('f').ravel()); me.update()
    elif o.parent is arm and o.parent_bone=='Head' and o.type in('CURVES','MESH'):
        M=np.array(arm.matrix_world@PBn['Head'].matrix@Matrix.Translation((0,arm.data.bones['Head'].length,0))@o.matrix_parent_inverse@o.matrix_basis); Mi=np.linalg.inv(M)   # o cabelo fica oculto na tela, então a matriz é calculada aqui
        if o.type=='CURVES': at=o.data.attributes['position'].data; c=np.zeros(len(at)*3,'f'); at.foreach_get('vector',c)
        else: at=o.data.vertices; c=np.zeros(len(at)*3,'f'); at.foreach_get('co',c)
        q=(np.c_[c.reshape(-1,3),np.ones(len(at))]@M.T)[:,:3]; q=pw+(q-pw)*ESC; c=(np.c_[q,np.ones(len(q))]@Mi.T)[:,:3].astype('f').ravel(); at.foreach_set('vector' if o.type=='CURVES' else 'co',c); o.data.update_tag()
for m in list(bpy.data.materials):                               # materiais repetidos entre as peças
    b=m.name.rsplit('.',1)
    if len(b)==2 and b[1].isdigit() and b[0] in bpy.data.materials: m.user_remap(bpy.data.materials[b[0]])
for m in list(bpy.data.images):                                  # a mesma textura só uma vez
    b=m.name.rsplit('.',1)
    if len(b)==2 and b[1].isdigit():
        g=[i for i in bpy.data.images if i is not m and i.name.rsplit('.',1)[0 if i.name.rsplit('.',1)[-1].isdigit() else slice(None)]==b[0]] if False else [i for i in bpy.data.images if i is not m and (i.name==b[0] or (i.name.rsplit('.',1)[0]==b[0] and i.name.rsplit('.',1)[-1].isdigit()))]
        if g and tuple(g[0].size)==tuple(m.size) and g[0].colorspace_settings.name==m.colorspace_settings.name: m.user_remap(g[0])
# a saia se apoia nas pernas quando ele anda, senta ou corre
ix=[i for i,n in enumerate(OS) if n in('Hips','LeftUpperLeg','RightUpperLeg','LeftLowerLeg','RightLowerLeg')]; F4=[f for f in FC]; A3=np.array([list(f)[:3] for f in F4]); ok=(BW[A3][:,:,ix].sum(-1).min(1)>.6)&(CBv[A3][:,:,2].min(1)>.12); Fc=[f for f,k in zip(F4,ok) if k]; us=np.unique(np.concatenate([np.array(f) for f in Fc])); mp=np.full(len(CBv),-1); mp[us]=np.arange(len(us)); Wc=quant(BW[us]); cl=malha('ColisorPernas',volta(CBv[us],Wc),[tuple(int(mp[i]) for i in f) for f in Fc],S); poe_pesos(cl,Wc,arm); cl.hide_render=True; cl.hide_viewport=False; cl.display_type='WIRE'; cl.hide_set(True); col.objects.link(cl); S.collection.objects.unlink(cl)
for n,of in dict(Forro=.0082,ForroFios=.0088,SaiaFrente=.0160,SaiaTras=.0160,SaiaFrenteFios=.0168,SaiaTrasFios=.0168,Galao2=.0195,Galao3=.0195,TiraPonteira=.0215,TiraCostura=.0225,Ponteira=.0215,TiraCurta=.0215).items():
    o=bpy.data.objects.get(n)
    if not o: continue
    m=o.modifiers.new('Apoia nas pernas','SHRINKWRAP'); m.target=cl; m.wrap_method='NEAREST_SURFACEPOINT'; m.wrap_mode='OUTSIDE'; m.offset=of; i=[x.name for x in o.modifiers].index('Esqueleto')+1; bpy.context.view_layer.objects.active=o; o.modifiers.move(len(o.modifiers)-1,i)
for o in bpy.data.objects:                                      # malhas já finas não precisam ser subdivididas no render
    for m in o.modifiers:
        if m.type=='SUBSURF' and o.name!='Capuz' and o.type=='MESH' and len(o.data.polygons)>15000 and any(x.type=='ARMATURE' for x in o.modifiers) and o.name not in ANTES: m.render_levels=0
def fundo_mat():
    N=Nos('FundoEstudio'); g=N.n('NewGeometry'); s=N.n('SeparateXYZ'); N.l(g.outputs['Position'],s.inputs[0]); r=N.mat('SQRT',N.mat('ADD',N.mat('MULTIPLY',s.outputs[0],s.outputs[0]),N.mat('MULTIPLY',s.outputs[1],s.outputs[1]))); a=N.mat('ADD',r,N.mat('MULTIPLY',s.outputs[2],1.2)); n=N.ruido(g.outputs['Position'],1.4,4); N.aj(Base_Color=N.mix(N.faixa(a,.6,4.2),N.mix(n,(.050,.052,.058,1),(.064,.066,.072,1)),(.0075,.0076,.0082,1)),Roughness=.75,Specular_IOR_Level=.2); return N.m
# fundo sem emenda (o chão sobe em curva atrás) e uma luz larga para a roupa
ch=bpy.data.objects.get('Chao')
if ch:
    y=np.r_[np.linspace(-5,2.4,30),2.4+1.6*np.sin(np.linspace(0,np.pi/2,24))[1:],np.full(8,4.0)]; z=np.r_[np.zeros(30),1.6*(1-np.cos(np.linspace(0,np.pi/2,24)))[1:],np.linspace(1.6,6,9)[1:]]; x=np.linspace(-7,7,40); g=np.stack([np.broadcast_to(x[None],(len(y),40)),np.repeat(y[:,None],40,1),np.repeat(z[:,None],40,1)],-1); f=malha('Fundo',g.reshape(-1,3),[tuple(int(a) for a in q) for q in grade(len(y),40,False)],S); f.data.materials.append(fundo_mat()); f.data.polygons.foreach_set('use_smooth',np.ones(len(f.data.polygons),bool)); cc=ch.users_collection[0]; bpy.data.objects.remove(ch); cc.objects.link(f); S.collection.objects.unlink(f) if f.name in S.collection.objects and cc is not S.collection else None
    l=bpy.data.lights.new('Luz da roupa','AREA'); l.energy=LZR; l.shape='DISK'; l.size=.85; l.color=(1,.945,.88); k=bpy.data.objects.new('a.005',l); cc.objects.link(k); k.location=(-2.35,-2.15,1.75); k.rotation_euler=(V((0,0,.60))-V(k.location)).to_track_quat('-Z','Y').to_euler()
# POSTURA DA ARTE: braços mais abertos, antebraço quase a prumo e pés um pouco mais afastados
def gira_osso(nome,graus,eixo):
    p=PBn[nome]; bpy.context.view_layer.update(); M=p.matrix.copy(); c=M.to_translation(); p.matrix=Matrix.Translation(c)@Matrix.Rotation(np.radians(graus),4,eixo)@Matrix.Translation(-c)@M; bpy.context.view_layer.update()
for L,s in(('Left',1),('Right',-1)):
    gira_osso(L+'UpperArm',-13.*s,'Y'); gira_osso(L+'LowerArm',8.*s,'Y'); gira_osso(L+'UpperLeg',-1.8*s,'Y'); gira_osso(L+'Foot',1.8*s,'Y')
# rosto virado para quem olha, como na arte, e mãos soltas, com os dedos meio fechados
gira_osso('Neck',-7.,'Z') if 'Neck' in PBn else print('sem Neck',[n for n in OS if 'eck' in n or 'Head' in n]); gira_osso('Head',-13.,'Z'); gira_osso('Head',3.5,'X')
onde=lambda n:np.array(PBn[n].matrix)[:3,3]
for L,s in(('Left',1),('Right',-1)):
    lat=nor(onde(L+'IndexProximal')-onde(L+'LittleProximal')); ax=nor(onde(L+'MiddleProximal')-onde(L+'Hand')); do=nor(np.cross(ax,lat)); do=do*np.sign(do[0]*s)
    for f,an in dict(Index=(10,24,12),Middle=(15,28,15),Ring=(20,31,16),Little=(23,31,16)).items():
        for j,a in zip(('Proximal','Intermediate','Distal'),an):
            n=L+f+j; b=PBn[n]; d=nor(np.array(b.matrix)[:3,1]); k=nor(np.cross(d,-do)); gira_osso(n,a,V(k))
    n=L+'ThumbProximal'; d=nor(np.array(PBn[n].matrix)[:3,1]); alvo=nor(onde(L+'IndexIntermediate')-onde(n)); gira_osso(n,9.,V(nor(np.cross(d,alvo))))
# VERSÃO DE TELA: fiapos só no render; cor aproximada de cada tecido no modo Solid
COR=dict(CapuzLio=(.17,.11,.075),TunicaLio=(.17,.13,.10),ForroLio=(.11,.10,.10),CamisaLio=(.12,.15,.19),FaixaLio=(.26,.20,.145),CintoLio=(.13,.075,.047),AlcaLio=(.14,.08,.05),CouroVermelho=(.17,.095,.06),CouroEscuro=(.10,.056,.037),SacoLio=(.45,.34,.21),CordaLio=(.42,.32,.21),FaixaBraco=(.28,.21,.155),PunhoEscuro=(.18,.14,.11),FaixaPerna=(.19,.15,.115),CalcaLio=(.03,.025,.021),BotaLio=(.09,.064,.05),SolaLio=(.06,.042,.03),GalaoLio=(.10,.062,.044),PeleMao=(.55,.32,.23),LataoLio=(.45,.33,.15),FerroLio=(.2,.18,.15),VidroVerde=(.02,.10,.05),OssoLio=(.6,.5,.36),Rolha=(.3,.19,.1),MalhaEscura=(.012,.01,.009))
for m in bpy.data.materials:
    b=m.name.split('.')[0]
    if b in COR: m.diffuse_color=(*COR[b],1); m.roughness=.85
for o in bpy.data.objects:
    if o.name not in ANTES and o.type=='MESH' and any(k in o.name for k in('Fios','Pelos')): o.hide_viewport=True
def le_at(me,n,k=1):                                             # cor por ponto de cada pano, para a visão rápida parecer com o render
    x=me.attributes.get(n)
    if x is None or x.domain!='POINT': return None
    b=np.zeros(len(me.vertices)*k,'f'); x.data.foreach_get('vector' if k==3 else 'value',b); return b.reshape(-1,3) if k==3 else b
for o in bpy.data.objects:
    if o.name in ANTES or o.type!='MESH' or o.name in('Fundo','ColisorPernas') or not o.data.materials or not o.data.materials[0]: continue
    me=o.data
    if len(me.color_attributes): me.color_attributes.active_color=me.color_attributes[0]; continue
    c=np.array(COR.get(o.data.materials[0].name.split('.')[0],(.12,.09,.07)))[None]*np.ones((len(me.vertices),1)); q,fu,ba,re=le_at(me,'quina'),le_at(me,'fundo'),le_at(me,'barra'),le_at(me,'rest',3)
    if re is not None: s=np.sin(re[:,0]*61+2*np.sin(re[:,2]*37))*np.sin(re[:,2]*53+1.7*np.sin(re[:,1]*41))+.6*np.sin(re[:,1]*97+re[:,2]*71)*np.sin(re[:,0]*113); c*=(1+.16*s)[:,None]
    if fu is not None: c*=(1+.42*fu)[:,None]
    if q is not None: c*=(1+np.where(q>0,.45,.60)*q)[:,None]
    if ba is not None: c*=(1+.55*np.exp(-(ba/.006)**2))[:,None]
    k=me.color_attributes.new('tela','FLOAT_COLOR','POINT'); k.data.foreach_set('color',np.c_[np.clip(c,.002,1),np.ones(len(c))].astype('f').ravel()); me.color_attributes.active_color=k
# abre olhando pela câmera do corpo, com as cores por ponto
S.camera=bpy.data.objects['Camera corpo']; S.render.resolution_x,S.render.resolution_y=930,1605; S.cycles.samples=48
for sc in bpy.data.screens:
    for a in sc.areas:
        if a.type=='VIEW_3D':
            p=a.spaces.active; p.shading.color_type='VERTEX'; p.shading.show_cavity=True; p.shading.cavity_type='BOTH'; p.overlay.show_bones=False; p.overlay.show_extras=False; p.overlay.show_floor=False; p.overlay.show_axis_x=False; p.overlay.show_axis_y=False
            if p.region_3d: p.region_3d.view_perspective='CAMERA'
bpy.data.objects['Fundo'].hide_viewport=True
for i in bpy.data.images:
    if i.filepath and not i.packed_file:
        try: i.pack()
        except Exception as e: print('nao guardou',i.name,e)
FINAL=SAIDA.startswith('Lio_')
bpy.data.orphans_purge(do_recursive=True); bpy.ops.wm.save_as_mainfile(filepath=RAIZ+SAIDA,compress=FINAL); print('OK',len(bpy.data.objects),round(time.time()-T0,1),'s')
