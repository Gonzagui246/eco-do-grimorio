# Quanto da perna aparece por cima da saia, em cada movimento gravado por testes/PosesSaia.tscn.
# Uso (com o bpy ou o Python do Blender): mede_saia.py <poses.json> <Lio novo.glb>
# Olha de seis lados, com raios: conta onde a perna vem antes do lado de fora do pano. Perna que sai pela fenda da frente
# também entra na conta, por isso correndo o número nunca é zero; o que importa é ele não subir de uma versão para outra.
import json, os, struct, sys
import numpy as np
import bpy                                                   # abre o caminho do mathutils
from mathutils import Vector
from mathutils.bvhtree import BVHTree

AQUI = os.path.dirname(os.path.abspath(__file__))
D = np.load(os.path.join(AQUI, '..', 'roupa.npz'))
OSSOS = [str(x) for x in D['ossos']]


def presos(glb):
    with open(glb, 'rb') as f:
        f.read(12)
        n, _ = struct.unpack('<II', f.read(8)); J = json.loads(f.read(n))
        f.read(8); base = f.tell()
        s = J['skins'][0]; a = J['accessors'][s['inverseBindMatrices']]; v = J['bufferViews'][a['bufferView']]
        f.seek(base + v.get('byteOffset', 0) + a.get('byteOffset', 0))
        m = np.frombuffer(f.read(64 * a['count']), '<f4').reshape(-1, 4, 4).transpose(0, 2, 1)
    nomes = {J['nodes'][j]['name']: m[k] for k, j in enumerate(s['joints'])}
    return np.stack([nomes[o] for o in OSSOS])


def veste(pose, presas):
    p = D['LioTecido.p']; p = np.stack([p[:, 0], p[:, 2], -p[:, 1], np.ones(len(p))], 1)          # do eixo do Blender para o do jogo
    j = D['LioTecido.J']; w = D['LioTecido.W'].astype(float); w /= w.sum(1, keepdims=True)
    m = (pose @ presas)[:, :3]
    return sum(w[:, c:c + 1] * np.einsum('nij,nj->ni', m[j[:, c]], p) for c in range(4))


def olha(pose, presas, saia, perna, graus, n=64):
    q = veste(pose, presas).tolist()
    s = BVHTree.FromPolygons(q, saia); l = BVHTree.FromPolygons(q, perna)
    a = np.radians(graus); d = np.array([np.sin(a), 0.05, np.cos(a)]); d /= np.linalg.norm(d)
    r = np.array([np.cos(a), 0, -np.sin(a)]); u = np.cross(d, r)
    c = np.array([0, pose[OSSOS.index('Hips'), 1, 3] - 0.32, 0.0]); vistos = fora = 0
    for y in np.linspace(-0.42, 0.42, n):
        for x in np.linspace(-0.45, 0.45, n):
            o = Vector(c + r * x + u * y + d * 3)
            pano = s.ray_cast(o, Vector(-d))
            if pano[0] is None:
                continue
            vistos += 1
            pele = l.ray_cast(o, Vector(-d))
            fora += pele[0] is not None and 0.001 < pano[3] - pele[3] < 0.10 and pano[1].dot(Vector(d)) > 0
    return vistos, fora


q = json.load(open(sys.argv[1])); ordem = [q['ossos'].index(o) for o in OSSOS]; presas = presos(sys.argv[2])
j = D['LioTecido.J']; w = D['LioTecido.W'] / 255.0; tri = D['LioTecido.i'].astype(np.int64)
de = lambda f: ((np.array([f(o) for o in OSSOS])[j] * w).sum(1) > 0.5)[tri].all(1)
saia = tri[de(lambda o: o.startswith('Saia'))].tolist(); perna = tri[de(lambda o: 'Leg' in o or 'Foot' in o)].tolist()
for nome, quadros in q.items():
    if nome in ('ossos', 'repouso'):
        continue
    m = np.array(quadros)[:, ordem].reshape(-1, len(OSSOS), 3, 4)
    m = np.concatenate([m, np.broadcast_to([0, 0, 0, 1.0], (*m.shape[:2], 1, 4))], 2); conta = []
    for f in range(0, len(m), max(1, len(m) // 8)):
        r = [olha(m[f], presas, saia, perna, g) for g in (-30, 30, 90, -90, 150, -150)]
        conta.append(100 * sum(x[1] for x in r) / max(1, sum(x[0] for x in r)))
    print('%-14s média %.2f%%   pior quadro %.2f%%' % (nome, np.mean(conta), max(conta)), flush=True)
