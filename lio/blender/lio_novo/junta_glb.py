# Põe as malhas e texturas novas (jogo.py) no esqueleto e nas animações do lio.glb: ossos e gestos ficam idênticos aos do jogo.
# Uso: blender -b --factory-startup --python junta_glb.py -- <lio.glb atual> <pasta com malhas.glb e as texturas> <lio_novo.glb>
import json, os, struct, sys
import numpy as np
VELHO, PASTA, SAIDA = sys.argv[sys.argv.index('--') + 1:][:3]
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TIPOS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LADOS = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def abre(arq):
    b = open(arq, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def le(j, d, i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = np.dtype(TIPOS[a['componentType']]); k = LADOS[a['type']]
    o = v.get('byteOffset', 0) + a.get('byteOffset', 0); p = v.get('byteStride', t.itemsize * k)
    if p == t.itemsize * k: return np.frombuffer(d, t, a['count'] * k, o).reshape(a['count'], k)
    return np.lib.stride_tricks.as_strided(np.frombuffer(d, np.uint8)[o:], (a['count'], t.itemsize * k), (p, 1)).copy().view(t)


v, dv = abre(VELHO); n, dn = abre(os.path.join(PASTA, 'malhas.glb'))
saida, vistas, aces = bytearray(), [], []


def guarda(b, alvo=None):
    global saida
    saida += b'\0' * (-len(saida) % 4); w = {'buffer': 0, 'byteOffset': len(saida), 'byteLength': len(b)}
    if alvo: w['target'] = alvo
    saida += b; vistas.append(w); return len(vistas) - 1


def acessor(m, molde, alvo=None):
    a = {k: x for k, x in molde.items() if k not in ('bufferView', 'byteOffset')}
    a['bufferView'] = guarda(m.tobytes(), alvo); aces.append(a); return len(aces) - 1


feito = {}
def velho(i):
    if i not in feito: feito[i] = acessor(le(v, dv, i), v['accessors'][i])
    return feito[i]


for s in v['skins']: s['inverseBindMatrices'] = velho(s['inverseBindMatrices'])
for a in v['animations']:
    for s in a['samplers']: s['input'], s['output'] = velho(s['input']), velho(s['output'])
ordem = {v['nodes'][k]['name']: i for i, k in enumerate(v['skins'][0]['joints'])}
de_no = {x['name']: x['mesh'] for x in n['nodes'] if 'mesh' in x}
FIOS = os.path.join(PASTA, 'fios.glb'); solto = abre(FIOS) if os.path.exists(FIOS) else None
malhas, mats, imgs, tex = [], [], [], []


def imagem(arq):
    imgs.append({'name': os.path.splitext(os.path.basename(arq))[0].replace('LioPele_', 'Pele_').replace('Lio', ''), 'mimeType': 'image/jpeg', 'bufferView': guarda(open(arq, 'rb').read())})
    tex.append({'source': len(imgs) - 1, 'sampler': 0}); return {'index': len(tex) - 1}


for x in v['nodes']:
    if 'mesh' not in x: continue
    nome = x['name']; i_ = de_no.pop(nome); g, dg = n, dn
    if nome == 'LioPelo' and solto: g, dg = solto; i_ = next(k['mesh'] for k in g['nodes'] if k.get('name') == nome)
    lut = np.array([ordem[g['nodes'][k]['name']] for k in g['skins'][0]['joints']], np.uint8)
    m = g['meshes'][i_]; p = m['primitives'][0]; at = {}
    assert len(m['primitives']) == 1, nome
    for k, i in p['attributes'].items():
        q, molde = le(g, dg, i), dict(g['accessors'][i])
        if k == 'JOINTS_0': q = lut[q]; molde.update(componentType=5121)
        if k not in ('JOINTS_1', 'WEIGHTS_1'): at[k] = acessor(q, molde, 34962)
    mat = {'name': nome, 'doubleSided': nome != 'LioPele', 'pbrMetallicRoughness': {'metallicFactor': 0, 'roughnessFactor': .6}}
    if nome != 'LioPelo':
        arq = lambda q: os.path.join(PASTA, '%s_%s.jpg' % (nome, q)); orm = imagem(arq('orm'))
        mat['pbrMetallicRoughness'] = {'baseColorTexture': imagem(arq('cor')), 'metallicRoughnessTexture': orm, 'metallicFactor': 1, 'roughnessFactor': 1}
        mat['occlusionTexture'] = dict(orm); mat['normalTexture'] = imagem(arq('normal'))
    mats.append(mat)
    malhas.append({'name': nome, 'primitives': [{'attributes': at, 'indices': acessor(le(g, dg, p['indices']), g['accessors'][p['indices']], 34963), 'material': len(mats) - 1}]}); x['mesh'] = len(malhas) - 1
assert not de_no, de_no
v.update(meshes=malhas, materials=mats, images=imgs, textures=tex, samplers=[{'magFilter': 9729, 'minFilter': 9987}], accessors=aces, bufferViews=vistas, buffers=[{'byteLength': len(saida)}])
saida += b'\0' * (-len(saida) % 4); v['buffers'][0]['byteLength'] = len(saida)
t = json.dumps(v, separators=(',', ':'), ensure_ascii=False).encode(); t += b' ' * (-len(t) % 4)
with open(SAIDA, 'wb') as f: f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(saida)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(saida), b'BIN\0') + saida)
import lio_enxuga
lio_enxuga.enxuga(SAIDA)
print('INFO pronto', SAIDA, os.path.getsize(SAIDA), 'animações', len(v['animations']))
