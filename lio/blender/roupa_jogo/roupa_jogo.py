# Põe a roupa nova (malhas tiradas do modelo do Blender) num GLB do Lio que já tem esqueleto e animações.
# Uso: python roupa_jogo.py <base.glb> <saida.glb>      Só precisa do numpy; serve o Python que vem com o Blender:
#      blender --background --python roupa_jogo.py -- <base.glb> <saida.glb>
# Troca LioCachecol (capuz, túnica e saia), LioTecido (camisa, calça, forro e faixas), LioCouro (couro, bolsas e botas) e LioTraje (cordas e ferragens) e cria LioFiapos e LioFiaposPerto (franjas, costuras e penugem).
# As texturas ficam fora do GLB, em assets/characters/lio/roupa; quem as liga é o scripts/player/roupa_nova.gd.
import sys,os,numpy as np
AQUI=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,os.path.join(os.path.dirname(AQUI),'rosto_jogo'))
from rosto_jogo import abre,le,grava,Y
def enxerta(base,saida):
    J,B=abre(base); Z=np.load(os.path.join(AQUI,'roupa.npz')); nomes=[str(x) for x in Z['nomes']]; juntas=[J['nodes'][k]['name'] for k in J['skins'][0]['joints']]; de=np.array([juntas.index(str(x)) for x in Z['ossos']],np.uint8)
    def ac(x,ct,tp,alvo=34962,norm=False):
        x=np.ascontiguousarray(x)
        while len(B)%4: B.append(0)
        J['bufferViews'].append(dict(buffer=0,byteOffset=len(B),byteLength=x.nbytes,target=alvo)); B.extend(x.tobytes()); e=dict(bufferView=len(J['bufferViews'])-1,componentType=ct,count=len(x) if tp!='SCALAR' else x.size,type=tp)
        if norm: e['normalized']=True
        if tp=='VEC3' and ct==5126: e['min'],e['max']=x.min(0).tolist(),x.max(0).tolist()
        J['accessors'].append(e); return len(J['accessors'])-1
    molde=next(i for i,n in enumerate(J['nodes']) if 'mesh' in n and n['name']=='LioTecido'); dono=next((n for n in J['nodes'] if molde in n.get('children',[])),None)
    for n in nomes:
        g=lambda k:Z[f'{n}.{k}']; at=dict(POSITION=ac(Y(g('p')),5126,'VEC3'),NORMAL=ac(Y(g('n')/32767.),5126,'VEC3')); t=g('t')/32767.; at['TANGENT']=ac(np.c_[Y(t[:,:3]),np.where(t[:,3:]<0,-1.,1.)].astype(np.float32),5126,'VEC4')
        uv=g('uv').astype(np.float32); uv2=g('uv2').astype(np.float32)
        if n in('LioCachecol','LioTecido','LioCouro'): uv[:,1]=1-uv[:,1]; uv2[:,1]=-uv2[:,1]        # no GLB a textura começa em cima
        at['TEXCOORD_0']=ac(uv,5126,'VEC2'); at['TEXCOORD_1']=ac(uv2,5126,'VEC2'); at['COLOR_0']=ac(g('cor'),5121,'VEC4',norm=True); w=g('W'); j=de[g('J')]; j[w==0]=0; at['JOINTS_0']=ac(j,5121,'VEC4'); at['WEIGHTS_0']=ac(w,5121,'VEC4',norm=True)
        J['materials'].append(dict(name=n,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[.2,.15,.11,1.],metallicFactor=0.,roughnessFactor=.9))); m=dict(name=n,primitives=[dict(attributes=at,indices=ac(g('i').astype(np.uint32).reshape(-1),5125,'SCALAR',34963),material=len(J['materials'])-1)]); ja=next((x for x in J['nodes'] if x['name']==n and 'mesh' in x),None)
        if ja: J['meshes'][ja['mesh']]=m
        else: J['meshes'].append(m); J['nodes'].append(dict(name=n,mesh=len(J['meshes'])-1,skin=0)); (dono['children'] if dono else J['scenes'][0]['nodes']).append(len(J['nodes'])-1)
        print(n,len(g('i')),'triângulos',len(g('p')),'vértices')
    # materiais, texturas e imagens que sobraram da roupa antiga saem do arquivo
    um=sorted({p['material'] for m in J['meshes'] for p in m['primitives'] if 'material' in p}); mm={k:i for i,k in enumerate(um)}; J['materials']=[J['materials'][k] for k in um]
    for m in J['meshes']:
        for p in m['primitives']:
            if 'material' in p: p['material']=mm[p['material']]
    def refs(x):
        if isinstance(x,dict):
            for k,v in x.items():
                if k.endswith('Texture') and isinstance(v,dict) and 'index' in v: yield v
                yield from refs(v)
    rs=[r for m in J['materials'] for r in refs(m)]; ut=sorted({r['index'] for r in rs}); tm={k:i for i,k in enumerate(ut)}
    for r in rs: r['index']=tm[r['index']]
    J['textures']=[J['textures'][k] for k in ut]; ui=sorted({t['source'] for t in J['textures']}); im={k:i for i,k in enumerate(ui)}; J['images']=[J['images'][k] for k in ui]
    for t in J['textures']: t['source']=im[t['source']]
    for k in('textures','images'):
        if not J[k]: J.pop(k)
    if 'SEM_ANIMACAO' in os.environ: J.pop('animations',None)
    grava(J,B,saida)
if __name__=='__main__': enxerta(*(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:])[:2])
