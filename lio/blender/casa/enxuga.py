"""Enxuga um .glb de mapa sem mudar o que se vê: arredonda posição (1 mm), direção e desenho da textura, e usa índices curtos onde cabem.
O arquivo fica menor e, compactado no git, menos da metade. Uso: python enxuga.py arquivo.glb   (regiao.py chama sozinho)"""
import json
import struct
import sys

import numpy as np

PASSO = {'POSITION': 1 / 1024, 'NORMAL': 1 / 256, 'TEXCOORD_0': 1 / 2048, 'TEXCOORD_1': 1 / 2048}
TAM = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
QUANTOS = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def enxuga(caminho):
    dados = open(caminho, 'rb').read()
    n = struct.unpack('<I', dados[12:16])[0]
    g = json.loads(dados[20:20 + n])
    bruto = memoryview(dados)[20 + n + 8:]
    papel = {}
    for m in g['meshes']:
        for p in m['primitives']:
            for a, i in p['attributes'].items():
                papel[i] = a
            papel[p['indices']] = 'IND'
    novo = bytearray()
    vistas = []
    for i, ac in enumerate(g['accessors']):
        v = g['bufferViews'][ac['bufferView']]
        if v.get('byteStride') or ac.get('byteOffset'):
            raise SystemExit('formato inesperado em ' + caminho)
        quanto = ac['count'] * TAM[ac['componentType']] * QUANTOS[ac['type']]
        pedaco = bruto[v.get('byteOffset', 0):v.get('byteOffset', 0) + quanto]
        o = papel.get(i, '')
        if o in PASSO and ac['componentType'] == 5126:
            x = np.frombuffer(pedaco, np.float32)
            x = (np.round(x / PASSO[o]) * PASSO[o]).astype(np.float32) + np.float32(0)          # sem -0
            if 'min' in ac:
                t = x.reshape(-1, QUANTOS[ac['type']])
                ac['min'], ac['max'] = [float(k) for k in t.min(0)], [float(k) for k in t.max(0)]
            pedaco = x.tobytes()
        elif o == 'IND' and ac['componentType'] == 5125:
            x = np.frombuffer(pedaco, np.uint32)
            if len(x) and x.max() < 65535:
                pedaco = x.astype(np.uint16).tobytes()
                ac['componentType'] = 5123
        while len(novo) % 4:
            novo.append(0)
        nova = {'buffer': 0, 'byteOffset': len(novo), 'byteLength': len(pedaco)}
        if 'target' in v:
            nova['target'] = v['target']
        novo += pedaco
        vistas.append(nova)
        ac['bufferView'] = i
    while len(novo) % 4:
        novo.append(0)
    g['bufferViews'] = vistas
    g['buffers'] = [{'byteLength': len(novo)}]
    t = json.dumps(g, separators=(',', ':'), ensure_ascii=False).encode('utf-8')
    t += b' ' * (-len(t) % 4)
    with open(caminho, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(t) + 8 + len(novo)))
        f.write(struct.pack('<I4s', len(t), b'JSON') + t)
        f.write(struct.pack('<I4s', len(novo), b'BIN\0') + novo)
    print('enxuto: %.1f MB -> %.1f MB' % (len(dados) / 1e6, (28 + len(t) + len(novo)) / 1e6))


if __name__ == '__main__':
    for c in sys.argv[1:]:
        enxuga(c)
