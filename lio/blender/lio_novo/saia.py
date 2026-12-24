# Encolhe a calça por baixo da saia na versão leve. Quem afasta o pano das pernas é o scripts/player/saia_colide.gd, com o jogo rodando.
# (Refazer os pesos do pano para imitar o colisor foi tentado e ficou pior: 6,6 mm de erro médio contra 5,6 mm.)
# Uso: blender -b --factory-startup --python saia.py -- <modelo detalhado.blend> <pasta com lio_leve.blend>      (regrava malhas.glb; lio_leve.blend fica como está)
import bpy, os, sys, time, numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
MODELO, PASTA = sys.argv[sys.argv.index('--') + 1:][:2]
T0 = time.time(); diz = lambda *a: print('INFO %.0fs' % (time.time() - T0), *a, flush=True)
bpy.ops.wm.open_mainfile(filepath=MODELO, use_scripts=False)
D, S = bpy.data, bpy.context.scene
NOMES = ['LioCachecol', 'LioCouro', 'LioOlho', 'LioPele', 'LioPelo', 'LioTecido', 'LioTraje']
with D.libraries.load(os.path.join(PASTA, 'lio_leve.blend')) as (de, para): para.objects = [n for n in de.objects if n in NOMES]
novos = {o.name.split('.')[0]: o for o in para.objects}
arm = D.objects['Esqueleto']
for o in novos.values():
    S.collection.objects.link(o); o.parent = arm
    for m in o.modifiers:
        if m.type == 'ARMATURE': m.object = arm
COLA = ['SaiaFrente', 'SaiaTras', 'Forro']
SEGUE = ['Galao2', 'Galao3', 'TiraCurta', 'TiraPonteira', 'Ponteira', 'SaiaFrenteFios', 'SaiaTrasFios', 'ForroFios', 'Cordas', 'CordasBorlas']
CALCA = ['CalcaLeft', 'CalcaRight', 'CalcaBase']
OUTROS = {'LioTecido': ['Tunica', 'CurtaLeft', 'CurtaRight', 'CamisaPeito', 'MangaLeft', 'MangaRight', 'FaixaA', 'FaixaB', 'FaixaBracoLeft', 'FaixaBracoRight', 'PulsoLeft', 'PulsoRight', 'CotoveloLeft', 'CotoveloRight',
                        'FaixaPeLeft', 'FaixaPeRight', 'FaixaPernaLeft', 'FaixaPernaRight', 'SacoLinho'],
          'LioTraje': ['Cinto', 'Alca', 'AlcaPonta', 'AlcaPassador0', 'AlcaPassador1', 'ArgolaPassante', 'AlcaRebite0', 'ArgolaD', 'Galao0', 'Galao1', 'BolsasCordoes', 'Frasco', 'FrascoRolha', 'FrascoTiraA', 'FrascoTiraB', 'FrascoTiraC',
                       'FrascoTiraD', 'FrascoTiraE', 'PingenteA', 'PingenteB', 'PingenteCordao', 'Amarra']}
ossos = [b.name for b in arm.data.bones]; io = {n: i for i, n in enumerate(ossos)}


def coords(m):
    x = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get('co', x); return x.reshape(-1, 3)


def pesos(o):
    W = np.zeros((len(o.data.vertices), len(ossos)), np.float32); g = [io.get(k.name, -1) for k in o.vertex_groups]
    for v in o.data.vertices:
        for x in v.groups:
            if g[x.group] >= 0: W[v.index, g[x.group]] = x.weight
    return W / np.maximum(W.sum(1, keepdims=True), 1e-9)


def pecas(o):
    n = len(o.data.vertices); e = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get('vertices', e); e = e.reshape(-1, 2); r = np.arange(n)
    while True:
        k = r.copy(); m = np.minimum(r[e[:, 0]], r[e[:, 1]]); np.minimum.at(k, e[:, 0], m); np.minimum.at(k, e[:, 1], m); k = k[k]
        if (k == r).all(): return r, e
        r = k


# de qual peça detalhada veio cada pedaço solto da malha leve
arv = {}
def arvore(n):
    if n not in arv: o = D.objects[n]; M = np.array(o.matrix_world) if not o.vertex_groups else np.eye(4); arv[n] = BVHTree.FromPolygons([V(M[:3, :3] @ np.array(v.co) + M[:3, 3]) for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])
    return arv[n]


dados = {}
for nome in ('LioTecido', 'LioTraje'):
    o = novos[nome]; X = coords(o.data); r, e = pecas(o); dono = np.empty(len(X), object)
    cand = [n for n in COLA + SEGUE + CALCA + OUTROS[nome] if n in D.objects]
    for k in np.unique(r):
        ids = np.flatnonzero(r == k); am = X[ids[np.linspace(0, len(ids) - 1, min(len(ids), 14)).astype(int)]]; caixa = []
        for n in cand:
            d = [arvore(n).find_nearest(V(p), .05)[3] for p in am]; caixa.append(np.mean([.05 if x is None else x for x in d]))
        dono[ids] = cand[int(np.argmin(caixa))]
    dados[nome] = (o, X, e, dono, pesos(o)); diz(nome, {n: int((dono == n).sum()) for n in cand if (dono == n).any()})

tec, X, E, dono, W0 = dados['LioTecido']
# ---------------------------------------------------------------- a coxa encolhe por baixo do pano, sumindo até o joelho
joelho = arm.data.bones['LeftLowerLeg'].head_local.z; ids = np.flatnonzero(np.isin(dono, CALCA)); nr = np.array([tec.data.vertices[int(i)].normal[:] for i in ids])
f = np.clip((X[ids, 2] - joelho - .02) / .14, 0, 1) ** 1.0; Y = X.copy(); Y[ids] -= nr * (.013 * f + .032 * np.clip((X[ids, 2] - .70) / .22, 0, 1))[:, None]; tec.data.vertices.foreach_set('co', Y.ravel()); tec.data.update()

arm.data.pose_position = 'REST'
for o in novos.values(): o.hide_viewport = False; o.hide_set(False)
arm.hide_viewport = False; arm.hide_set(False); bpy.context.view_layer.update(); bpy.ops.object.select_all(action='DESELECT')
for n, o in novos.items():
    if o.name != n:
        if n in D.objects: D.objects[n].name = n + '_velho'
        o.name = n
    o.select_set(True)
arm.select_set(True); bpy.context.view_layer.objects.active = arm
destino = os.path.join(PASTA, 'malhas.glb')
if os.path.exists(destino) and not os.path.exists(destino + '.antes'): os.replace(destino, destino + '.antes')
bpy.ops.export_scene.gltf(filepath=destino, export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_tangents=True, export_skins=True, export_all_influences=False,
                          export_def_bones=False, export_rest_position_armature=True, export_image_format='NONE', export_vertex_color='ACTIVE', export_all_vertex_colors=True)
diz('PRONTO')
