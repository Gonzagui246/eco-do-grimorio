## Grava o corpo de sombra do Lio no formato do jogo, a partir dos arquivos que o sombra.py deixou.
## Uso: godot --headless --path lio -s res://blender/roupa_jogo/fontes/faz_sombra.gd -- /tmp/sombra.npz
extends SceneTree


func _init() -> void:
	var de: String = OS.get_cmdline_user_args()[0]
	var p := FileAccess.get_file_as_bytes(de + ".p").to_float32_array()
	var pontos := PackedVector3Array()
	for i in range(0, p.size(), 3):
		pontos.append(Vector3(p[i], p[i + 1], p[i + 2]))
	var f := FileAccess.get_file_as_bytes(de + ".f").to_int32_array()
	for i in range(0, f.size(), 3):                          # o Godot conta a frente no sentido do relógio
		var b := f[i + 1]
		f[i + 1] = f[i + 2]
		f[i + 2] = b
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pontos
	a[Mesh.ARRAY_INDEX] = f
	a[Mesh.ARRAY_BONES] = FileAccess.get_file_as_bytes(de + ".j").to_int32_array()
	a[Mesh.ARRAY_WEIGHTS] = FileAccess.get_file_as_bytes(de + ".w").to_float32_array()
	var m := ArrayMesh.new()
	m.resource_name = "LioSombra"
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	print("gravou ", ResourceSaver.save(m, "res://assets/characters/lio/roupa/sombra_lio.res", ResourceSaver.FLAG_COMPRESS), "  ", f.size() / 3, " triângulos, caixa ", m.get_aabb())
	quit()
