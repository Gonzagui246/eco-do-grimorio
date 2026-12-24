# Versão do jogo do Lio novo: reduz as malhas, assa os materiais na placa e transforma cabelo, barba e franjas em fitas.
# Uso: blender -b --factory-startup --python jogo.py -- <modelo.blend> <pasta de trabalho> [escala das texturas, 1.0] [fios]
# Com 'fios' no fim refaz só cabelo, barba e sobrancelhas (fios.glb); o junta_glb.py usa esse arquivo no lugar dos fios de malhas.glb.
# Sai: malhas.glb (sem imagens), as texturas JPG e lio_leve.blend. Depois: junta_glb.py põe tudo no esqueleto e nas animações do lio.glb.
import bpy, os, sys, time, numpy as np
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
a_ = sys.argv[sys.argv.index('--') + 1:]
MODELO, PASTA = a_[0], a_[1]
ESC = float(a_[2]) if len(a_) > 2 else 1.0
SO_FIOS = 'fios' in a_[3:]
os.makedirs(PASTA, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=MODELO, use_scripts=False)
S, D = bpy.context.scene, bpy.data
S.render.engine = 'CYCLES'
pr = bpy.context.preferences.addons['cycles'].preferences
for tipo in ('OPTIX', 'CUDA'):
    try:
        pr.compute_device_type = tipo; pr.refresh_devices()
    except Exception:
        continue
    if any(d.type == tipo for d in pr.devices):
        for d in pr.devices: d.use = d.type == tipo
        S.cycles.device = 'GPU'; break
rnd = np.random.default_rng(7)
T0 = time.time()
diz = lambda *a: print('INFO %.0fs' % (time.time() - T0), *a, flush=True)
LR = lambda *n: [k + l for k in n for l in ('Left', 'Right')]

# grupo: (lado da textura, folga entre ilhas em px, [(lote, triângulos, densidade na textura, peças, costuras que só vão para a textura)])
GRUPOS = {
    'LioPele': (4096, [('Cabeca', 26000, 1.7, ['Cabeca'], []), ('Maos', 10000, 1.0, LR('Mao'), [])]),
    'LioOlho': (1024, [('Olhos', 2200, 1.0, ['Olho', 'Olho.001'], []), ('Caruncula', 300, .5, ['Caruncula', 'Caruncula.001'], [])]),
    'LioCachecol': (2048, [('Capuz', 11000, 1.0, ['Capuz'], ['CapuzCostura'])]),
    'LioTecido': (4096, [
        ('Tunica', 6500, 1.1, ['Tunica'], []), ('Curtas', 5000, 1.1, LR('Curta'), LR('Curta') and ['CurtaLeftCostura', 'CurtaRightCostura']),
        ('SaiaFrente', 4000, 1.1, ['SaiaFrente'], []), ('SaiaTras', 7000, 1.0, ['SaiaTras'], []), ('Forro', 5000, .7, ['Forro'], []),
        ('Camisa', 5500, 1.0, ['CamisaPeito'] + LR('Manga'), []), ('Calcas', 5000, .8, LR('Calca'), []), ('CalcaBase', 1064, .4, ['CalcaBase'], []),
        ('FaixaA', 3500, 1.0, ['FaixaA'], []), ('FaixaB', 3500, 1.0, ['FaixaB'], []), ('FaixaBraco', 3500, 1.1, LR('FaixaBraco'), []),
        ('Punhos', 3000, 1.0, LR('Pulso', 'Cotovelo'), []), ('FaixaPe', 2200, 1.0, LR('FaixaPe'), []), ('FaixaPerna', 5000, 1.0, LR('FaixaPerna'), []),
        ('SacoLinho', 1800, 1.1, ['SacoLinho'], [])]),
    'LioTraje': (2048, [
        ('Cinto', 1200, 1.0, ['Cinto'], ['CintoCostura']), ('Alca', 1800, 1.0, ['Alca', 'AlcaPonta'], ['AlcaCostura', 'AlcaPontaCostura']),
        ('Argolas', 900, 1.0, ['AlcaPassador0', 'AlcaPassador1', 'ArgolaPassante', 'AlcaRebite0', 'ArgolaD'], []),
        ('Tiras', 800, 1.0, ['TiraCurta', 'TiraPonteira', 'Ponteira'], ['TiraCostura']), ('Galoes', 2200, 1.3, ['Galao0', 'Galao1', 'Galao2', 'Galao3'], []),
        ('Cordas', 7000, 1.0, ['Cordas'], []), ('Cordoes', 900, .8, ['BolsasCordoes'], []),
        ('Frasco', 2200, 1.0, ['Frasco', 'FrascoRolha'] + ['FrascoTira' + k for k in 'ABCDE'], []), ('Pingentes', 700, 1.0, ['PingenteA', 'PingenteB', 'PingenteCordao'], []),
        ('Amarra', 300, .8, ['Amarra'], [])]),
    'LioCouro': (2048, [
        ('Botas', 6000, 1.0, LR('Bota'), []), ('Solas', 1000, .6, LR('Sola'), ['SolaLeftCostura', 'SolaRightCostura']),
        ('Correias', 600, 1.0, LR('Correia'), ['CorreiaLeftCostura', 'CorreiaRightCostura']), ('Fivelas', 500, .8, LR('Fivela', 'FivelaPino'), []),
        ('Bolsa', 1200, 1.0, ['BolsaAlca'], ['BolsaAlcaCosturaLado']), ('BolsaAba', 800, 1.0, ['BolsaAlcaAba', 'BolsaAlcaBotao', 'BolsaAlcaFecho', 'BolsaAlcaPassador'], ['BolsaAlcaCostura']),
        ('BolsaCordao', 1800, 1.0, ['BolsaCordao'], []), ('Caixa', 1000, 1.0, ['CaixaDireita'], ['CaixaDireitaCosturaLado']),
        ('CaixaAba', 900, 1.0, ['CaixaDireita' + k for k in ('Aba', 'Botao', 'Fecho', 'Laco0', 'Laco1', 'Passador')], ['CaixaDireitaCostura'])]),
}
# franjas: objeto -> (lote de onde vem a cor, quantos fios, largura em m)
FRANJAS = {'CapuzFios': ('Capuz', 800, .0011), 'CurtaLeftFios': ('Curtas', 260, .0010), 'CurtaRightFios': ('Curtas', 260, .0010), 'SaiaFrenteFios': ('SaiaFrente', 200, .0010),
           'SaiaTrasFios': ('SaiaTras', 420, .0010), 'ForroFios': ('Forro', 220, .0010), 'CordasBorlas': ('Cordas', 420, .0013), 'PulsoLeftFios': ('Punhos', 60, .0008), 'PulsoRightFios': ('Punhos', 60, .0008),
           'FaixaPernaLeftFios': ('FaixaPerna', 90, .0008), 'FaixaPernaRightFios': ('FaixaPerna', 90, .0008), 'FaixaBracoLeftFios': ('FaixaBraco', 60, .0008), 'FaixaBracoRightFios': ('FaixaBraco', 60, .0008)}
# fios: curva -> (quantos, pontos por fio, largura em m)
FIOS = {'Cabelo': (9200, 12, .00092), 'Barba': (8600, 5, .00062), 'Sobrancelha': (900, 4, .00026), 'Cilios': (320, 4, .00013)}

if SO_FIOS: GRUPOS, FRANJAS = {}, {}
arm = D.objects['Esqueleto']
arm.data.pose_position = 'REST'
for o in D.objects:
    o.hide_render = True; o.hide_viewport = False
    if o.name in bpy.context.view_layer.objects: o.hide_set(False)   # objeto oculto na tela não tem a posição calculada (é o caso do cabelo)
bpy.context.view_layer.update()
usados = {n for g in GRUPOS.values() for l in g[1] for n in l[3] + l[4]} | set(FRANJAS) | set(FIOS)
diz('fora da versão do jogo:', [o.name for o in D.objects if o.type in ('MESH', 'CURVES') and o.name not in usados])
col = D.collections.new('Jogo'); S.collection.children.link(col)


def ativa(o, *outros):
    bpy.ops.object.select_all(action='DESELECT')
    for k in (o, *outros): k.hide_set(False); k.hide_viewport = False; k.select_set(True)
    bpy.context.view_layer.objects.active = o


def aplicada(o, nome):
    """Cópia da malha no repouso, em coordenadas do mundo e presa ao osso do pai quando não tem pesos."""
    n = D.objects.new(nome, o.data.copy()); col.objects.link(n)
    n.data.transform(o.matrix_world)
    for g in o.vertex_groups: n.vertex_groups.new(name=g.name)
    if not o.vertex_groups:
        osso = o.parent_bone or 'Head'
        n.vertex_groups.new(name=osso).add(range(len(n.data.vertices)), 1.0, 'REPLACE')
    return n


tri = lambda o: sum(len(p.vertices) - 2 for p in o.data.polygons)
def coords(m, q='vertices', k='co', n=3):
    x = np.empty(len(getattr(m, q)) * n, np.float32); getattr(m, q).foreach_get(k, x); return x.reshape(-1, n)


def area_uv(me, uv):
    me.calc_loop_triangles()
    t = np.array([l.loops[:] for l in me.loop_triangles]); u = uv[t]
    a, b = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]
    return np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]).sum() / 2


def desdobra(o, tecido):
    me = o.data
    velha = next((k.name for k in me.uv_layers if k.name == 'UV'), None)
    nova = me.uv_layers.new(name='jogo')
    if tecido and velha:
        x = coords(me.uv_layers['UV'], 'data', 'uv', 2); me.uv_layers['jogo'].data.foreach_set('uv', x.ravel())
    me.uv_layers.active = me.uv_layers['jogo']; me.uv_layers['jogo'].active_render = True
    ativa(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    ruim = True
    if tecido and velha:
        S.tool_settings.use_uv_select_sync = False
        bpy.ops.uv.select_all(action='DESELECT'); bpy.ops.uv.select_overlap()
        import bmesh
        bm = bmesh.from_edit_mesh(me)
        try:
            n = sum(all(l.uv_select_vert for l in f.loops) for f in bm.faces)
        except AttributeError:
            k = bm.loops.layers.uv.active; n = sum(all(l[k].select for l in f.loops) for f in bm.faces)
        ruim = n > .06 * len(bm.faces)
        diz('  uv própria', o.name, 'sobrepostas', n, 'de', len(bm.faces), '-> refaz' if ruim else '')
    if ruim:
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=np.radians(66 if 'Cabeca' in o.name or 'Olhos' in o.name else 84), island_margin=.001)
    bpy.ops.object.mode_set(mode='OBJECT')


def material_assado(nome):
    m = D.materials.new(nome); m.use_nodes = True; return m


def prepara_emissao(m):
    """Deixa pronto o desvio da cor (e da rugosidade com o metal) para a emissão."""
    t = m.node_tree; out = next(n for n in t.nodes if n.type == 'OUTPUT_MATERIAL' and n.is_active_output)
    p = next((n for n in t.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if not p: return None
    def fonte(ent, alvo):
        if ent.links: t.links.new(ent.links[0].from_socket, alvo)
        elif hasattr(ent.default_value, '__len__'): alvo.default_value = tuple(ent.default_value)[:4]
        else: alvo.default_value = ent.default_value
    c = t.nodes.new('ShaderNodeEmission'); fonte(p.inputs['Base Color'], c.inputs['Color'])
    j = t.nodes.new('ShaderNodeCombineColor'); j.inputs[0].default_value = 1
    fonte(p.inputs['Roughness'], j.inputs[1]); fonte(p.inputs['Metallic'], j.inputs[2])
    r = t.nodes.new('ShaderNodeEmission'); t.links.new(j.outputs[0], r.inputs['Color'])
    return {'cor': c.outputs[0], 'orm': r.outputs[0], 'normal': p.outputs[0], 'saida': out.inputs['Surface'], 't': t}


DESVIO = {}
def passe(objs, qual):
    for o in objs:
        for m in o.data.materials:
            if m.name not in DESVIO: DESVIO[m.name] = prepara_emissao(m)
            d = DESVIO[m.name]
            if d: d['t'].links.new(d[qual], d['saida'])


B = S.render.bake
B.use_selected_to_active = True; B.use_clear = False; B.margin_type = 'EXTEND'; B.normal_space = 'TANGENT'; B.use_cage = False
S.cycles.use_denoising = False
FINAIS, LOTES = {}, {}
for grupo, (lado, lotes) in GRUPOS.items():
    lado = int(lado * ESC); mat = material_assado(grupo); nt = mat.node_tree; ims = {}
    for q in ('cor', 'normal', 'orm'):
        im = D.images.new(grupo + '_' + q, lado, lado, alpha=False); im.colorspace_settings.name = 'sRGB' if q == 'cor' else 'Non-Color'
        im.generated_color = {'cor': (.1, .08, .06, 1), 'normal': (.5, .5, 1, 1), 'orm': (1, .9, 0, 1)}[q]
        n = nt.nodes.new('ShaderNodeTexImage'); n.image = im; ims[q] = (im, n)
    altos, baixos = {}, []
    for nome, alvo, dens, pecas, costuras in lotes:
        falta = [k for k in pecas + costuras if k not in D.objects]
        if falta: diz('FALTA', falta)
        pecas, costuras = [k for k in pecas if k in D.objects], [k for k in costuras if k in D.objects]
        altos[nome] = [aplicada(D.objects[k], 'alto_' + k) for k in pecas + costuras]
        razao = alvo / sum(tri(D.objects[k]) for k in pecas); partes = []; fila = 0.
        for k in pecas:
            b = aplicada(D.objects[k], 'baixo_' + k)
            if grupo == 'LioOlho' and k.startswith('Olho'):           # só a frente do olho aparece
                import bmesh
                bm = bmesh.new(); bm.from_mesh(b.data); ys = [v.co.y for v in bm.verts]; corte = min(ys) + .62 * (max(ys) - min(ys))
                bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > corte], context='VERTS'); bm.to_mesh(b.data); bm.free()
            if razao < 1:
                d = b.modifiers.new('d', 'DECIMATE'); d.ratio = max(razao, 60 / max(tri(b), 60)); d.use_collapse_triangulate = True
                ativa(b); bpy.ops.object.modifier_apply(modifier='d')
            if 'UV' in b.data.uv_layers:                              # cada peça num lugar: as duas mangas usam o mesmo desenho
                x = coords(b.data.uv_layers['UV'], 'data', 'uv', 2); esc_ = np.sqrt(sum(p.area for p in b.data.polygons) / max(area_uv(b.data, x), 1e-12))
                x = (x - x.min(0)) * esc_; x[:, 0] += fila; fila = x[:, 0].max() + .02; b.data.uv_layers['UV'].data.foreach_set('uv', x.astype(np.float32).ravel())
            partes.append(b)
        ativa(*partes)
        if len(partes) > 1: bpy.ops.object.join()
        b = partes[0]; b.name = 'leve_' + nome
        b.data.polygons.foreach_set('use_smooth', np.ones(len(b.data.polygons), bool))
        if 'sharp_face' in b.data.attributes: b.data.attributes.remove(b.data.attributes['sharp_face'])
        desdobra(b, all('UV' in D.objects[k].data.uv_layers for k in pecas))
        x = coords(b.data.uv_layers['jogo'], 'data', 'uv', 2)
        a3 = sum(p.area for p in b.data.polygons)
        x = (x - x.min(0)) * (dens * np.sqrt(a3 / max(area_uv(b.data, x), 1e-12)))
        b.data.uv_layers['jogo'].data.foreach_set('uv', x.astype(np.float32).ravel())
        for k in [k.name for k in b.data.uv_layers if k.name != 'jogo']: b.data.uv_layers.remove(b.data.uv_layers[k])
        b.data.materials.clear(); b.data.materials.append(mat); b.data.polygons.foreach_set('material_index', np.zeros(len(b.data.polygons), np.int32))
        LOTES[nome] = b; baixos.append(b)
    ativa(*baixos); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    for folga in (8, 5, 3, 2):
        bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method='FRACTION', margin=folga / lado); bpy.ops.object.mode_set(mode='OBJECT')
        fim = max(coords(b.data.uv_layers['jogo'], 'data', 'uv', 2).max() for b in baixos)
        if fim <= 1.001: break
        bpy.ops.object.mode_set(mode='EDIT')
    if bpy.context.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
    diz(grupo, 'folga', folga, 'fim', round(float(fim), 3)); assert fim <= 1.001, 'ilhas fora da textura'
    B.margin = max(1, folga // 2)
    for (nome, _, _, _, _), b in zip(lotes, baixos):
        b.hide_render = False
        for h in altos[nome]: h.hide_render = False
        B.cage_extrusion, B.max_ray_distance = (.0015, .004) if nome in ('Olhos', 'Caruncula') else (.003, .009)
        ativa(b, *altos[nome])
        for q in ('cor', 'orm', 'normal'):
            passe(altos[nome], q); nt.nodes.active = ims[q][1]; S.cycles.samples = 4 if q == 'normal' else 8
            bpy.ops.object.bake(type='NORMAL' if q == 'normal' else 'EMIT')
        for h in [b, *altos[nome]]: h.hide_render = True
    diz(grupo, {b.name: tri(b) for b in baixos}, 'uso da textura %.0f%%' % (100 * sum(area_uv(b.data, coords(b.data.uv_layers['jogo'], 'data', 'uv', 2)) for b in baixos)))
    FINAIS[grupo] = (baixos, mat, ims, lado)
    for l in altos.values():
        for h in l: D.objects.remove(h)

# ---------------------------------------------------------------- sombra dos cantos, com o corpo inteiro à volta
B.use_selected_to_active = False; S.cycles.samples = 48
S.world = S.world or D.worlds.new('w'); S.world.light_settings.distance = .09
todos = [b for f in FINAIS.values() for b in f[0]]
for b in todos: b.hide_render = False
AO = {}
for grupo, (baixos, mat, ims, lado) in FINAIS.items():
    im = D.images.new(grupo + '_ao', lado // 2, lado // 2, alpha=False); im.colorspace_settings.name = 'Non-Color'; im.generated_color = (1, 1, 1, 1)
    n = mat.node_tree.nodes.new('ShaderNodeTexImage'); n.image = im; mat.node_tree.nodes.active = n; B.margin = 3
    for b in baixos: ativa(b); bpy.ops.object.bake(type='AO')
    p = np.empty((lado // 2) ** 2 * 4, np.float32); im.pixels.foreach_get(p); p = p.reshape(lado // 2, lado // 2, 4)[..., 0].repeat(2, 0).repeat(2, 1)
    o = ims['orm'][0]; q = np.empty(lado * lado * 4, np.float32); o.pixels.foreach_get(q); q = q.reshape(lado, lado, 4); q[..., 0] = .25 + .75 * np.clip(p, 0, 1); o.pixels.foreach_set(q.ravel())
    for k, (i, _) in ims.items():
        i.filepath_raw = os.path.join(PASTA, '%s_%s.jpg' % (grupo, k)); i.file_format = 'JPEG'; i.save(quality=93)
diz('texturas gravadas')


# ---------------------------------------------------------------- franjas
def malha(nome, P, F, pesos, nomes):
    me = D.meshes.new(nome); me.from_pydata(P.tolist(), [], F); o = D.objects.new(nome, me); col.objects.link(o)
    gs = [o.vertex_groups.new(name=k) for k in nomes]
    for i, w in enumerate(pesos):
        for g, x in w: gs[g].add([i], x, 'REPLACE')
    me.polygons.foreach_set('use_smooth', np.ones(len(me.polygons), bool)); return o


for nome, (lote, quantos, larg) in FRANJAS.items():
    o = D.objects.get(nome)
    if not o: diz('FALTA', nome); continue
    X = coords(o.data); n = len(X); e = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get('vertices', e); e = e.reshape(-1, 2); r = np.arange(n)
    while True:
        k = r.copy(); m = np.minimum(r[e[:, 0]], r[e[:, 1]]); np.minimum.at(k, e[:, 0], m); np.minimum.at(k, e[:, 1], m); k = k[k]
        if (k == r).all(): break
        r = k
    ini, ct = np.unique(r, return_counts=True); lados = 4 if nome == 'CordasBorlas' else 3
    ini, ct = ini[ct > 15], ct[ct > 15]                                # os de 15 pontos são só penugem
    esc = rnd.permutation(len(ini))[:quantos]
    b = LOTES[lote]; bv = BVHTree.FromPolygons([v.co for v in b.data.vertices], [p.vertices[:] for p in b.data.polygons]); uvl = b.data.uv_layers['jogo'].data
    P, F, W, U = [], [], [], []
    for s in esc:
        i0, c = ini[s], ct[s]; an = X[i0:i0 + c - c % lados].reshape(-1, lados, 3).mean(1); m = len(an); ids = [0, m // 2, m - 1]
        q = an[ids]
        d0, dm = bv.find_nearest(V(q[0])), bv.find_nearest(V(q[2]))
        if dm[3] is not None and dm[3] < d0[3]: q, ids, d0 = q[::-1], ids[::-1], dm
        if d0[0] is None: continue
        d = q[2] - q[0]; l = np.cross(d, np.array(d0[1])); k = np.linalg.norm(l)
        if k < 1e-7: continue
        l = l / k; g = len(P)
        for a, w in ((0, 1), (1, .8)): P += [q[a] - l * larg * w / 2, q[a] + l * larg * w / 2]
        P.append(q[2]); F += [(g, g + 1, g + 3, g + 2), (g + 2, g + 3, g + 4)]
        ws = [[(x.group, x.weight) for x in o.data.vertices[int(i0 + a * lados)].groups] for a in ids]
        W += [ws[0], ws[0], ws[1], ws[1], ws[2]]
        uv = np.mean([uvl[z].uv[:] for z in b.data.polygons[d0[2]].loop_indices], 0); t = 1.5 / 4096
        U += [uv + (-t, -t), uv + (t, -t), uv + (-t, 0), uv + (t, 0), uv + (0, t)]
    f = malha('franja_' + nome, np.array(P), F, W, [g.name for g in o.vertex_groups]); lv = coords(f.data, 'loops', 'vertex_index', 1).astype(int)[:, 0] if False else np.array([l.vertex_index for l in f.data.loops])
    f.data.uv_layers.new(name='jogo').data.foreach_set('uv', np.array(U, np.float32)[lv].ravel())
    f.data.materials.append(b.data.materials[0]); next(v for v in FINAIS.values() if b in v[0])[0].append(f)
diz('franjas prontas')

# ---------------------------------------------------------------- cabelo, barba, sobrancelhas e cílios
cab = LOTES.get('Cabeca') or aplicada(D.objects['Cabeca'], 'cab'); bv = BVHTree.FromPolygons([v.co for v in cab.data.vertices], [p.vertices[:] for p in cab.data.polygons])
P, N, F, UV, C, LG = [], [], [], [], [], []
for nome, (quantos, pts, larg) in FIOS.items():
    o = D.objects[nome]; c = o.data; X = np.empty(len(c.points) * 3, np.float32); c.attributes['position'].data.foreach_get('vector', X); X = X.reshape(-1, 3)
    M = np.array(o.matrix_world); X = X @ M[:3, :3].T + M[:3, 3]
    mel = np.empty(len(X), np.float32); c.attributes['mel'].data.foreach_get('value', mel)
    ini = np.array([k.first_point_index for k in c.curves]); ct = np.array([k.points_length for k in c.curves])
    comp = np.array([np.linalg.norm(X[i + n - 1] - X[i]) for i, n in zip(ini, ct)])
    assert X[:, 2].min() > 1.2, nome + ' fora da cabeça'
    esc = rnd.choice(len(ini), min(quantos, len(ini)), replace=False, p=(comp + .3 * comp.mean()) / (comp + .3 * comp.mean()).sum())
    for s in esc:
        f = np.linspace(0, ct[s] - 1, pts); i = np.floor(f).astype(int).clip(0, ct[s] - 2); q = X[ini[s] + i] * (1 - (f - i))[:, None] + X[ini[s] + i + 1] * (f - i)[:, None]
        t = np.gradient(q, axis=0); nn, fu = [], []
        for k in q:
            h, hn, _, dist = bv.find_nearest(V(k)); v = np.array(V(k) - h); fora = v @ np.array(hn)
            nn.append(np.array(hn) if fora < .004 else v / np.linalg.norm(v)); fu.append(np.clip(.35 + fora / .022, .3, 1))
        nn = np.array(nn); l = np.cross(t, nn); l /= np.maximum(np.linalg.norm(l, axis=1, keepdims=True), 1e-9); g = len(P); w0 = larg * rnd.uniform(.75, 1.25)
        me_ = float(mel[ini[s] + ct[s] // 2]); u = np.linspace(0, 1, pts)
        for k in range(pts):
            w = w0 * (1 - .7 * u[k] ** 2.2)
            for lado in (-.5, .5):
                P.append(q[k] + l[k] * w * lado); N.append(nn[k]); UV.append((lado + .5, u[k])); LG.append(min(1, w / .002))
                C.append((np.clip(.42 + (.75 - me_) * .8, 0, 1), np.clip(.06 + (.55 - me_) * 1.1, 0, .6), fu[k] if nome in ('Cabelo', 'Barba') else .8, 1))
        F += [(g + 2 * k, g + 2 * k + 1, g + 2 * k + 3, g + 2 * k + 2) for k in range(pts - 1)]
    diz('fios', nome, len(esc))
pel = malha('LioPelo', np.array(P), F, [[(0, 1.0)]] * len(P), ['Head']); lv = np.array([l.vertex_index for l in pel.data.loops])
pel.data.uv_layers.new(name='UVMap').data.foreach_set('uv', np.array(UV, np.float32)[lv].ravel())
pel.data.uv_layers.new(name='Largura').data.foreach_set('uv', np.column_stack([LG, np.zeros(len(LG))]).astype(np.float32)[lv].ravel())
pel.data.color_attributes.new('fio', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', np.array(C, np.float32).ravel())
pel.data.normals_split_custom_set_from_vertices([tuple(k) for k in N]); pel.data.materials.append(D.materials.new('LioPelo'))

# ---------------------------------------------------------------- junta e exporta
prontos = [pel]
for grupo, (baixos, mat, ims, _) in FINAIS.items():
    ativa(*baixos); bpy.ops.object.join(); b = baixos[0]; b.name = grupo; b.data.name = grupo; prontos.append(b)
    for k in list(b.data.color_attributes): b.data.color_attributes.remove(k)
    mat.node_tree.nodes.clear()
for b in prontos:
    b.parent = arm; b.modifiers.new('Esqueleto', 'ARMATURE').object = arm; diz(b.name, 'triângulos', tri(b), 'vértices', len(b.data.vertices))
diz('TOTAL malha', sum(tri(b) for b in prontos if b is not pel), 'fios', tri(pel))
ativa(arm, *prontos)
bpy.ops.export_scene.gltf(filepath=os.path.join(PASTA, 'fios.glb' if SO_FIOS else 'malhas.glb'), export_format='GLB', use_selection=True, export_yup=True, export_animations=False, export_tangents=True, export_skins=True,
                          export_all_influences=False, export_def_bones=False, export_rest_position_armature=True, export_image_format='NONE', export_vertex_color='ACTIVE', export_all_vertex_colors=True)
if not SO_FIOS:
    for o in [o for o in D.objects if o not in prontos and o is not arm]: D.objects.remove(o)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(PASTA, 'lio_leve.blend'))
diz('PRONTO')
