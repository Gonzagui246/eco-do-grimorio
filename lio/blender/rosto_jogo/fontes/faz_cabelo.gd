## Grava o cabelo da distância de jogo, a partir dos arquivos que o cabelo_longe.py deixou.
## Uso: godot --headless --path lio -s res://blender/rosto_jogo/fontes/faz_cabelo.gd -- /tmp/cabelo
extends SceneTree


func _init() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _tres(_num(de + ".p"))
	a[Mesh.ARRAY_NORMAL] = _tres(_num(de + ".n"))
	a[Mesh.ARRAY_TANGENT] = _num(de + ".t")
	a[Mesh.ARRAY_TEX_UV] = _dois(_num(de + ".uv"))
	a[Mesh.ARRAY_TEX_UV2] = _dois(_num(de + ".u2"))
	var c := _num(de + ".cor")
	var cores := PackedColorArray()
	for i in range(0, c.size(), 4):
		cores.append(Color(c[i], c[i + 1], c[i + 2], c[i + 3]))
	a[Mesh.ARRAY_COLOR] = cores
	a[Mesh.ARRAY_BONES] = FileAccess.get_file_as_bytes(de + ".j").to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = _num(de + ".w")
	a[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(de + ".f").to_int32_array()
	var m := ArrayMesh.new()
	m.resource_name = "LioPeloLonge"
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("gravou ", ResourceSaver.save(m, "res://assets/characters/lio/rosto/cabelo_longe.res", ResourceSaver.FLAG_COMPRESS), "  caixa ", m.get_aabb())
	quit()


func _num(arquivo: String) -> PackedFloat32Array:
	return FileAccess.get_file_as_bytes(arquivo).to_float32_array()


func _dois(p: PackedFloat32Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in range(0, p.size(), 2):
		r.append(Vector2(p[i], p[i + 1]))
	return r


func _tres(p: PackedFloat32Array) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in range(0, p.size(), 3):
		r.append(Vector3(p[i], p[i + 1], p[i + 2]))
	return r
