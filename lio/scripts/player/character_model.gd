## Acabamento dos materiais que o GLB não carrega: pele, cabelo e tecido.
extends Node3D


func _ready() -> void:
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.extra_cull_margin = 0.6
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:
				_ajustar(mat)
				if MateriaisCenario.leve and mat.resource_name in ["LioPelo", "LioTecido"]:        # sem sombra no corpo, o brilho virava pontos na imagem pequena
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
					mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED


func _ajustar(mat: StandardMaterial3D) -> void:
	match mat.resource_name:
		"LioPele":
			mat.subsurf_scatter_enabled = true
			mat.subsurf_scatter_strength = 0.07
			mat.subsurf_scatter_skin_mode = true
		"LioPelo":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.50
			mat.metallic_specular = 0.35
		"LioTecido":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic_specular = 0.25
