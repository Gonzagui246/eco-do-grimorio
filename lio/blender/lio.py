"""Lio — A Verdade Esquecida: gera o personagem completo (malha, texturas, esqueleto, animações).

Uso no PC:   blender --background --python lio.py          (ou construir_lio.bat)
Saída:       ../assets/characters/lio/lio.glb  e  lio.blend
Opções depois de "--":  --rascunho (texturas menores)   --sem-textura   --so-animacao (reaproveita lio.blend)
       --reusa=Tecido,Couro (não assa de novo essas texturas)
"""
import os
import sys
import time

import bpy

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, AQUI)
SAIDA = os.path.join(AQUI, '..', 'assets', 'characters', 'lio')
TEX = os.path.join(AQUI, 'texturas')
BLEND = os.path.join(AQUI, 'lio.blend')
ARGS = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []

REUSA = next((a.split('=')[1].split(',') for a in ARGS if a.startswith('--reusa=')), [])


def esqueleto(L, W, saia):
    a = bpy.data.armatures.new('Esqueleto')
    o = bpy.data.objects.new('Esqueleto', a)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode='EDIT')
    r = a.edit_bones.new('Root')
    r.head, r.tail = (0, 0, 0), (0, 0, .15)
    r.use_deform = False
    import lio_animacao
    for n, p, x, y in [(n, L.PAI[n], L.A[n], L.B[n]) for n in L.OSSOS] + W.ossos_saia(saia) + lio_animacao.ossos_extra():
        b = a.edit_bones.new(n)
        b.head, b.tail = x, y
        b.parent = a.edit_bones[p or 'Root']
        b.use_deform = n != 'Cajado'
    bpy.ops.object.mode_set(mode='OBJECT')
    o.show_in_front = True
    return o


def modela():
    import lio_modelo as L
    import lio_pelos as H
    import lio_roupas as W
    import lio_textura as T
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rec = T.receitas()
    M = {n: r.m for n, r in rec.items()}
    for n in ('Olho', 'Pelo'):
        M[n] = bpy.data.materials.new(n)
    todo = L.da_base('CorpoTodo', 'body')
    cab, maos = L.corpo(M)
    T.mascara_pelo(cab)
    maos.data.color_attributes.new('pelo', 'FLOAT_COLOR', 'POINT')
    for d in maos.data.color_attributes['pelo'].data:
        d.color = (0, 0, 0, 1)
    olhos = L.olhos(M)
    pecas = W.roupas(M, todo)
    pelos = H.pelos(M, cab, [pecas[k] for k in ('tunica', 'cachecol', 'volta0', 'volta1')])
    ade = H.adereco(M)
    for o in ade.values():
        if o.data.materials[0].name in W.TECIDO:
            W.fecha_marcas(o)
    pecas.update(ade)
    bpy.data.objects.remove(todo)
    arm = esqueleto(L, W, pecas['saia'])
    print('modelagem %.0fs' % (time.time() - t0))

    grupos = {'Pele': [cab, maos], 'Tecido': [], 'Couro': []}
    for o in pecas.values():
        grupos['Tecido' if o.data.materials[0].name in W.TECIDO else 'Couro'].append(o)
    os.makedirs(TEX, exist_ok=True)
    escala = {'Pele': lambda o: (lambda p: 1.75 if o is cab and p.center.y < -.06 and p.center.z > 1.57 else 1.) if o is cab else .85}
    finais = {}
    for g, objs in grupos.items():
        T.desdobra(objs, escala=escala.get(g))
        if g in REUSA:
            finais[g] = T.reusa(g, TEX)
        elif '--sem-textura' not in ARGS:
            for p in pelos:
                p.hide_render = True
            finais[g] = T.assa(g, objs, rec, 1024 if '--rascunho' in ARGS else 2048, TEX, extras=('alfa',) if g == 'Tecido' else ())
            for p in pelos:
                p.hide_render = False
            print('atlas %s %.0fs' % (g, time.time() - t0))
    fios, olho = os.path.join(TEX, 'fios.png'), os.path.join(TEX, 'olho.jpg')
    T.textura_fios(fios)
    T.textura_olho(olho)
    finais['Pelo'] = T.final('LioPelo', {'cor': fios}, True, .62)
    finais['Olho'] = T.final('LioOlho', {'cor': olho}, False, .12)

    # junta por material: cada grupo vira uma malha (uma chamada de desenho)
    for g, objs in list(grupos.items()) + [('Pelo', pelos), ('Olho', olhos)]:
        if g not in finais:
            continue
        for o in objs:
            for uv in list(o.data.uv_layers):
                if g in grupos and uv.name != 'Atlas':
                    o.data.uv_layers.remove(uv)
            o.data.uv_layers[0].name = 'UVMap'
            for at in list(o.data.color_attributes):
                o.data.color_attributes.remove(at)
            o.data.materials.clear()
            o.data.materials.append(finais[g])
            for at in ('borda',):
                if o.data.attributes.get(at):
                    o.data.attributes.remove(o.data.attributes[at])
        j = L.une(objs, 'Lio' + g)
        j.parent = arm
        j.modifiers.new('Esqueleto', 'ARMATURE').object = arm
    for me in list(bpy.data.meshes) + list(bpy.data.materials) + list(bpy.data.images):
        if me.users == 0:
            (bpy.data.meshes if isinstance(me, bpy.types.Mesh) else bpy.data.materials if isinstance(me, bpy.types.Material) else bpy.data.images).remove(me)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    print('pronto %.0fs' % (time.time() - t0))


def exporta():
    os.makedirs(SAIDA, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(SAIDA, 'lio.glb'), export_format='GLB', export_yup=True, export_apply=False,
        export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True, export_optimize_animation_size=True,
        export_image_format='AUTO', export_tangents=True, export_skins=True, export_all_influences=False, export_def_bones=False,
        export_rest_position_armature=True)
    import lio_enxuga
    lio_enxuga.enxuga(os.path.join(SAIDA, 'lio.glb'))
    print('lio.glb %.1f MB' % (os.path.getsize(os.path.join(SAIDA, 'lio.glb')) / 1e6))


if __name__ == '__main__':
    if '--so-animacao' in ARGS:
        bpy.ops.wm.open_mainfile(filepath=BLEND)
    else:
        modela()
    if '--sem-animacao' not in ARGS:
        import lio_animacao
        lio_animacao.cria(bpy.data.objects['Esqueleto'])
        bpy.ops.wm.save_as_mainfile(filepath=BLEND)
        exporta()
