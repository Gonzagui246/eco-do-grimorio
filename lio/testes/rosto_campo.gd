## Retratos do rosto dentro do Campo de prova: a luz do jogo e a mesma cena com luz neutra.
## godot --path lio -- --prova --anda --rosto [--lio-novo] --album=<pasta>
extends Node

var campo: CampoProva


func _ready() -> void:
	var lio := campo.lio
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--album="):
			pasta = a.trim_prefix("--album=") + "/"
	lio.teleportar(CampoProva.COMECO + Vector3(0, 0, -7), PI)
	for i in 150:
		await get_tree().physics_frame
	var modelo: Node = lio.visual.get_node("CharacterModel")
	for m: MeshInstance3D in modelo.find_children("Lio*", "MeshInstance3D", true, false):
		var t := 0
		for s in m.mesh.get_surface_count():
			t += m.mesh.surface_get_array_index_len(s) / 3
		print("MALHA %s: %d triângulos" % [m.name, t])
		var mat := m.mesh.surface_get_material(0) as StandardMaterial3D
		if mat and m.name.begins_with("LioPele") or mat and m.name.begins_with("LioOlho"):
			for x: Array in [["cor", mat.albedo_texture], ["normal", mat.normal_texture], ["aspereza", mat.roughness_texture], ["ao", mat.ao_texture]]:
				print("  %s: %s" % [x[0], "%s %dx%d %s" % [x[1].resource_path, x[1].get_width(), x[1].get_height(), x[1].get_class()] if x[1] else "nenhum"])
			print("  normal_ligado=%s normal_scale=%.2f roughness=%.2f specular=%.2f sss=%s forca=%.2f pele=%s transmitancia=%s contraluz=%s" % [mat.normal_enabled, mat.normal_scale, mat.roughness, mat.metallic_specular, mat.subsurf_scatter_enabled, mat.subsurf_scatter_strength, mat.subsurf_scatter_skin_mode, mat.subsurf_scatter_transmittance_enabled, mat.backlight_enabled])
	for f: Node in get_tree().root.find_children("*", "Fluidez", true, false):
		print("FLUIDEZ no jogo: escala %.2f, placa %.1f ms" % [get_viewport().scaling_3d_scale, f.tempo_da_placa])
		f.set_process(false)
	get_viewport().scaling_3d_scale = 1.0
	lio.set_physics_process(false)          # parado: na foto passada a cabeça saiu do quadro
	var amb := lio.get_viewport().world_3d.environment
	print("AMBIENTE tonemap=%d exposicao=%.2f ambiente=%s energia=%.2f nevoa=%s volumetrica=%s ajuste=%s contraste=%.2f saturacao=%.2f" % [amb.tonemap_mode, amb.tonemap_exposure, amb.ambient_light_color, amb.ambient_light_energy, amb.fog_enabled, amb.volumetric_fog_enabled, amb.adjustment_enabled, amb.adjustment_contrast, amb.adjustment_saturation])
	print("TELA %s escala3d=%.2f msaa=%d taa=%s fxaa=%d" % [get_viewport().get_visible_rect().size, get_viewport().scaling_3d_scale, get_viewport().msaa_3d, get_viewport().use_taa, get_viewport().screen_space_aa])
	var esq: Skeleton3D = lio.visual.find_child("Skeleton3D", true, false)
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.near = 0.03
	add_child(cam)
	for luz: String in ["campo", "neutra"]:
		if luz == "neutra":
			for l: Light3D in get_tree().root.find_children("*", "Light3D", true, false):
				l.visible = false
			var e := Environment.new()
			e.background_mode = Environment.BG_COLOR
			e.background_color = Color(0.09, 0.09, 0.1)
			e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			e.ambient_light_color = Color(0.85, 0.9, 1.0)
			e.ambient_light_energy = 0.35
			e.tonemap_mode = Environment.TONE_MAPPER_AGX
			cam.environment = e
		for g: float in [35.0, 0.0, 90.0, 160.0]:
			var c := (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Head"))).origin + Vector3.UP * 0.08
			var r := lio.rumo + deg_to_rad(g)
			cam.global_position = c + Vector3(sin(r), 0.03, cos(r))
			cam.look_at(c)
			cam.make_current()
			if luz == "neutra" and g == 35.0:
				for k: Array in [[1.0, 1.0, 1.4, 5.0], [-1.3, 0.5, 1.0, 1.6], [-0.8, 1.2, -1.2, 5.0]]:
					var s := SpotLight3D.new()
					add_child(s)
					var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
					var d := Vector3(f.z, 0, -f.x)
					s.global_position = c + d * k[0] * 1.6 + Vector3.UP * k[1] * 1.3 + f * k[2] * 1.6
					s.look_at(c)
					s.light_energy = k[3]
					s.light_size = 0.4
					s.spot_range = 8.0
					s.spot_angle = 30.0
					s.shadow_enabled = true
			for i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			c = (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("Head"))).origin + Vector3.UP * 0.08
			cam.global_position = c + Vector3(sin(r), 0.03, cos(r))
			cam.look_at(c)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var h := im.get_height()
			im = im.get_region(Rect2i((im.get_width() - h) / 2, 0, h, h))
			im.save_png("%srosto_%s_%d.png" % [pasta, luz, g])
	print("FIM")
	get_tree().quit()
