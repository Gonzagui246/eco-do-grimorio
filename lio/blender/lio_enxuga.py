"""Emagrece o lio.glb sem mudar o que se vê: o cabelo fio a fio tem 300 mil vértices, e pesos, cores e mapas cabem em números curtos.

Uso: python lio_enxuga.py lio.glb   (o lio.py chama sozinho ao exportar)
"""
import json
import os
import struct
import sys

import numpy as np

TIPOS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
LADOS = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def enxuga(arq):
    b = open(arq, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    dados = b[28 + n:]
    vistas, usa = j['bufferViews'], {}
    for i, a in enumerate(j['accessors']):
        usa.setdefault(a.get('bufferView'), []).append(i)
    novas = {}

    def le(i):
        a = j['accessors'][i]
        v = vistas[a['bufferView']]
        if a.get('byteOffset') or v.get('byteStride') or len(usa[a['bufferView']]) != 1:
            return None
        o = v.get('byteOffset', 0)
        return np.frombuffer(dados[o:o + v['byteLength']], TIPOS[a['componentType']])[:a['count'] * LADOS[a['type']]].reshape(a['count'], -1)

    def poe(i, m, comp, tipo, norm):
        a = j['accessors'][i]
        a.update(componentType=comp, type=tipo)
        for k in ('min', 'max'):
            a.pop(k, None)
        if norm:
            a['normalized'] = True
        novas[a['bufferView']] = m.tobytes()

    feitos = set()
    for malha in j['meshes']:
        for p in malha['primitives']:
            at = p['attributes']
            for nome, i in at.items():
                if i in feitos:
                    continue
                feitos.add(i)
                m = le(i)
                if m is None or m.dtype != np.float32:
                    continue
                if nome.startswith('WEIGHTS'):
                    q = np.floor(m / np.maximum(m.sum(1, keepdims=True), 1e-9) * 255 + .5).astype(np.int32)
                    q[np.arange(len(q)), q.argmax(1)] += 255 - q.sum(1)
                    poe(i, q.clip(0, 255).astype(np.uint8), 5121, 'VEC4', True)
                elif nome.startswith('COLOR'):
                    q = np.concatenate([m[:, :3], np.ones((len(m), 1), np.float32)], 1)
                    poe(i, (q.clip(0, 1) * 255 + .5).astype(np.uint8), 5121, 'VEC4', True)
                elif nome.startswith('TEXCOORD') and m.min() >= 0 and m.max() <= 1:
                    poe(i, (m * 65535 + .5).astype(np.uint16), 5123, 'VEC2', True)
                elif 'Pelo' in malha['name'] and nome in ('NORMAL', 'TANGENT'):          # menos casas: comprime melhor no git
                    novas[j['accessors'][i]['bufferView']] = (np.round(m * 512) / 512).astype(np.float32).tobytes()
                elif 'Pelo' in malha['name'] and nome == 'POSITION':
                    q = (np.round(m * 65536) / 65536).astype(np.float32)
                    j['accessors'][i].update(min=q.min(0).tolist(), max=q.max(0).tolist())
                    novas[j['accessors'][i]['bufferView']] = q.tobytes()
    saida = bytearray()
    for i, v in enumerate(vistas):
        o = v.get('byteOffset', 0)
        q = novas.get(i, dados[o:o + v['byteLength']])
        saida += b'\0' * (-len(saida) % 4)
        v['byteOffset'], v['byteLength'] = len(saida), len(q)
        saida += q
    saida += b'\0' * (-len(saida) % 4)
    j['buffers'][0]['byteLength'] = len(saida)
    t = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
    t += b' ' * (-len(t) % 4)
    with open(arq, 'wb') as f:
        f.write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(saida)))
        f.write(struct.pack('<I4s', len(t), b'JSON') + t)
        f.write(struct.pack('<I4s', len(saida), b'BIN\0') + saida)
    print('%s: %.1f -> %.1f MB' % (os.path.basename(arq), len(b) / 1e6, os.path.getsize(arq) / 1e6))


if __name__ == '__main__':
    enxuga(sys.argv[1])
