## As peças pesadas do cenário não precisam aparecer inteiras nos mapas de sombra: elas deixam de fazer sombra, e uma malha simples,
## que a tela não mostra, faz no lugar. As malhas vêm de blender/sombras/sombras.py (sombra.dat, ao lado do GLB).
extends RefCounted


## Chame depois de acertar camadas e alcance das peças de `raiz`.
static func trocar(raiz: Node, arquivo: String) -> void:
	if MateriaisCenario.leve or not FileAccess.file_exists(arquivo):
		return
	var f := FileAccess.open(arquivo, FileAccess.READ)
	for p in f.get_32():
		var nome := f.get_buffer(32).get_string_from_ascii()
		var indices := f.get_32()
		var pedacos: Array[ArrayMesh] = []
		for k in f.get_32():
			var pontos := f.get_32()
			var quantos := f.get_32()
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(pontos * 12).to_vector3_array()
			a[Mesh.ARRAY_INDEX] = _vira(f.get_buffer(quantos * 4).to_int32_array())
			var malha := ArrayMesh.new()
			malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			pedacos.append(malha)
		var m := raiz.find_child(nome, true, false) as MeshInstance3D
		if m and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			_uma(m, indices, pedacos)


static func _uma(m: MeshInstance3D, indices: int, pedacos: Array[ArrayMesh]) -> void:
	var folhas := []
	var total := 0
	for i in m.mesh.get_surface_count():
		if MateriaisCenario.FOLHAGEM.has(m.mesh.surface_get_material(i).resource_name):
			folhas.append(i)
		else:
			total += m.mesh.surface_get_array_index_len(i)
	if total != indices:                    # o GLB mudou depois que as sombras foram feitas
		push_warning("sombra.dat antigo para %s: refaça com blender/sombras/sombras.py" % m.name)
		return
	for malha in pedacos:
		_por(m, malha, "Sombra")
	if folhas:                              # folha é recorte: a sombra dela continua sendo a da própria peça
		var so := ArrayMesh.new()
		for i: int in folhas:
			so.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.mesh.surface_get_arrays(i), [], {}, m.mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			so.surface_set_material(so.get_surface_count() - 1, m.mesh.surface_get_material(i))
		_por(m, so, "SombraFolhas")
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _por(m: MeshInstance3D, malha: ArrayMesh, nome: String) -> void:
	var s := MeshInstance3D.new()
	s.name = nome
	s.mesh = malha
	s.layers = m.layers
	s.visibility_range_end = m.visibility_range_end
	s.visibility_range_end_margin = m.visibility_range_end_margin
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	m.add_child(s)


## O Godot conta a frente do triângulo no sentido do relógio; o GLB, ao contrário.
static func _vira(i: PackedInt32Array) -> PackedInt32Array:
	i.reverse()
	return i
