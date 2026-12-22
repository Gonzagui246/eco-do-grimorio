"""Os magos de luz que Lio vê treinando no pátio do templo (contexto/referencias/lio_templo_magos_de_luz_22-12.jpg).

Uso:   python mago_luz.py          (--foto grava /tmp/mago_*.png)
Saída: ../assets/characters/luz/mago_luz.glb

Corpo e esqueleto são os do Lio, então no jogo eles usam as animações do Lio: aqui não sai nenhuma.
Túnica até o chão, mangas abertas, estola e capuz fundo, sem rosto. Quem desenha é o mago_luz.gdshader:
a cor do vértice guarda R = borda bordada, G = parte de dentro (some), B = altura no corpo (0 no chão).
"""
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Vector as V

os.environ['LIO_CORPO'] = 'lio'
AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
import familia as F  # noqa: E402

L, A, B, OSSOS = F.L, F.A, F.B, F.OSSOS
rampa, ruido = L.rampa, L.ruido
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'luz', 'mago_luz.glb')


def manga(lado, alvo, mat):
    """Manga que começa justa no ombro e abre em sino no punho, com a ponta caída."""
    s = 1 if lado == 'Left' else -1
    o, c, m = A[lado + 'UpperArm'], A[lado + 'LowerArm'], A[lado + 'Hand']
    e = (m - c).normalized()
    pts = [o.lerp(c, t) for t in np.linspace(-.05, 1, 9)] + [c.lerp(m + e * .05, t) for t in np.linspace(.1, 1, 11)]
    n = 26
    vs, fs, w = [], [], []
    tot = len(pts) - 1
    for j, p in enumerate(pts):
        t = j / tot
        d = (pts[min(tot, j + 1)] - pts[max(0, j - 1)]).normalized()
        baixo = (V((0, 0, -1)) - d * -d.z).normalized()
        lado_ = d.cross(baixo)
        r = .078 + .010 * math.sin(t * 9) + .070 * rampa(t, .55, 1)
        for i in range(n):
            a = i / n * 2 * math.pi
            cai = max(0, math.cos(a)) * (.16 * rampa(t, .60, 1) ** 1.6)
            x = .010 * math.sin(a * 5 + 2 * t) * rampa(t, .3, 1) + .006 * ruido((math.cos(a) * 2, math.sin(a) * 2, t * 6), 1.4, 3 + s)
            q = p + (baixo * math.cos(a) + lado_ * math.sin(a)) * (r + x) + baixo * cai + d * (.05 * max(0, math.cos(a)) * rampa(t, .8, 1))
            vs.append(q)
            k = rampa(t, .30, .54)
            om = 1 - rampa(t, .0, .14)
            w.append({lado + 'LowerArm': k * (1 - om), lado + 'UpperArm': (1 - k) * (1 - om), lado + 'Shoulder': om})
    for j in range(tot):
        for i in range(n):
            fs.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    m_ = L.objeto('Manga', vs, fs, mat)
    L.pesa(m_, [{a: b for a, b in d.items() if b > .003} for d in w])
    return m_, n


def marca(o, r=None, g=None):
    """r e g são funções do ponto; B é sempre a altura."""
    me = o.data
    c = np.array([v.co for v in me.vertices])
    cor = np.zeros((len(c), 4), np.float32)
    cor[:, 3] = 1
    cor[:, 2] = np.clip(c[:, 2] / F.ALTO, 0, 1)
    for k, fn in ((0, r), (1, g)):
        if fn is not None:
            cor[:, k] = fn if isinstance(fn, np.ndarray) else [fn(p) for p in c]
    for a in list(me.color_attributes):
        me.color_attributes.remove(a)
    me.color_attributes.new('Cor', 'FLOAT_COLOR', 'POINT').data.foreach_set('color', cor.ravel())


def monta():
    mat = F.liso('MagoLuz', (1., .72, .35), .6)
    alvo = L.da_base('Alvo', 'body', None, lambda c, w: w[F.IT].sum() > .55)
    pesc, olho, alto = A['Neck'].z, A['LeftEye'].z, F.ALTO
    out = []
    # mãos: o único pedaço de corpo que aparece
    m = L.da_base('Maos', 'body', mat, lambda c, w: w[F.IM].sum() > .02)
    marca(m, lambda p: .35)
    out.append(m)
    # rosto só como penumbra no fundo do capuz
    r = L.da_base('Rosto', 'body', mat, lambda c, w: w[F.IH].sum() > .5 and c[2] > pesc)
    marca(r, None, lambda p: .72)
    out.append(r)
    # túnica fechada, do peito ao chão, com cauda
    t = F.queda('Tunica', mat, alvo, A['UpperChest'].z + .13, .02, 46, 128, lambda z, g: .024 + .012 * rampa(A['Hips'].z - z, -.1, .5), lambda z: 0, .021, .20, 2.3)
    F.pesa_queda(t, .62)
    marca(t, lambda p: float(rampa(p[2], .125, .085) * rampa(p[2], .03, .06)) + float(abs(abs(p[0]) - .085) < .012 and p[1] < 0 and p[2] < A['UpperChest'].z + .08))
    out.append(t)
    for lado in ('Left', 'Right'):
        o, n = manga(lado, alvo, mat)
        k = np.repeat(np.arange(len(o.data.vertices) // n), n) / (len(o.data.vertices) // n - 1)
        marca(o, ((k > .86) & (k < .97)).astype(np.float32))
        out.append(o)
    # sobreveste curta sobre os ombros, com o capuz na mesma peça
    abre = lambda z: (13 + 26 * rampa(z, pesc + .01, olho) - 38 * rampa(z, olho + .02, alto + .016)) if z > pesc else 13 * rampa(z, pesc - .16, pesc)

    def folga(z, g):
        frente = rampa(math.cos(g), .0, .75)
        if z > pesc - .02:
            return .034 + .012 * rampa(z, pesc, olho) + frente * .088 * rampa(z, pesc, olho)
        return .046
    c = F.queda('Capuz', mat, alvo, alto + .070, A['Chest'].z + .02, 44, 96, folga, abre, .012, .10, 5.1, .4, alto - .040)
    F.pesa_queda(c, .5)
    for v in c.data.vertices:
        if v.co.z < pesc and abs(v.co.x) > .13:
            for g in v.groups:
                g.weight *= .5
            n = 'LeftShoulder' if v.co.x > 0 else 'RightShoulder'
            (c.vertex_groups.get(n) or c.vertex_groups.new(name=n)).add([v.index], .5, 'REPLACE')
    nu, nv = 97, 44
    i = np.arange(len(c.data.vertices)) % nu
    j = np.arange(len(c.data.vertices)) // nu
    marca(c, (((i < 4) | (i > nu - 5) | (j > nv - 4)) & (j > 3)).astype(np.float32))
    out.append(c)
    # cinto de corda com as pontas soltas
    cz = V((0, A['Hips'].y, A['Hips'].z + .10))
    f = L.cinta('Cinto', cz, V((0, 0, 1)), .045, .010, L.arvore(t), mat)
    L.pesa(f, [{'Hips': .5, 'Spine': .5}] * len(f.data.vertices))
    marca(f, lambda p: 1.)
    out.append(f)
    return out


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pecas = monta()
    a = bpy.data.armatures.new('Esqueleto')
    arm = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail, r.use_deform = (0, 0, 0), (0, 0, .15), False
    for n in OSSOS:
        b = a.edit_bones.new(n)
        b.head, b.tail = A[n], B[n]
        b.parent = a.edit_bones[L.PAI[n] or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in list(bpy.data.objects):
        if o.type == 'MESH' and o not in pecas:
            bpy.data.objects.remove(o)
    j = L.une(pecas, 'MagoLuz')
    d = j.modifiers.new('d', 'DECIMATE')
    d.ratio = min(1, 9000 / max(1, len(j.data.polygons)))
    j.data.shade_smooth()
    j.parent = arm
    j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_yup=True, export_animations=False, export_apply=False, export_vertex_color='ACTIVE', export_all_vertex_colors=True, export_rest_position_armature=True)
    print('mago_luz.glb %.2f MB, %d faces' % (os.path.getsize(SAIDA) / 1e6, len(j.data.polygons)))
    if '--foto' in sys.argv:
        sc = bpy.context.scene
        sc.render.engine = 'BLENDER_WORKBENCH'
        sc.display.shading.light = 'STUDIO'
        sc.display.shading.show_cavity = True
        sc.render.resolution_x, sc.render.resolution_y = 460, 760
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
        sc.collection.objects.link(cam)
        sc.camera = cam
        cam.data.type, cam.data.ortho_scale = 'ORTHO', 2.0
        for n, g in (('a', 25), ('b', -70), ('c', 170)):
            g = math.radians(g)
            cam.location = (6 * math.sin(g), -6 * math.cos(g), 1.4)
            cam.rotation_euler = (math.radians(86), 0, g)
            sc.render.filepath = '/tmp/mago_%s.png' % n
            bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    main()
