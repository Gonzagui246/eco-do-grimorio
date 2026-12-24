extends Node3D
# Retrato do rosto novo com a luz do Blender (LUZ=estudio) ou parecida com a do jogo (LUZ=noite). FOTO=rosto,rostol,rostof,rostoc
const V := {"rosto": [28.0, 3.0, Vector3(-0.004, -0.075, 1.700), 1.42], "rostol": [102.0, 5.0, Vector3(0, -0.05, 1.700), 1.5], "rostof": [0.0, 2.0, Vector3(-0.004, -0.075, 1.700), 1.42], "rostoc": [170.0, 8.0, Vector3(0, -0.03, 1.700), 1.5]}
func y(v: Vector3) -> Vector3: return Vector3(v.x, v.z, -v.y)
func tex(n: String) -> ImageTexture:
	var i := Image.load_from_file("res://" + n); i.generate_mipmaps(n.contains("normal")); return ImageTexture.create_from_image(i)
func sh(n: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); var s := Shader.new(); s.code = FileAccess.get_file_as_string("res://shaders/" + n + ".gdshader"); m.shader = s
	for k in p: m.set_shader_parameter(k, p[k])
	return m
func _ready() -> void:
	var t0 := Time.get_ticks_msec(); var d := GLTFDocument.new(); var st := GLTFState.new(); print("glb ", d.append_from_file("res://cab.glb", st)); var c: Node3D = d.generate_scene(st); add_child(c)
	var E := OS.get_environment; var par := {}
	for q in E.call("PELO").split(",", false): par[q.get_slice("=", 0)] = float(q.get_slice("=", 1))
	var pp := {"cor": tex("cab_cor.png"), "relevo": tex("cab_normal.png"), "mapa": tex("cab_mapa.png")}
	for q in E.call("PELE").split(",", false): pp[q.get_slice("=", 0)] = float(q.get_slice("=", 1))
	var M := {"LioCabeca": sh("pele_lio", pp), "LioOlho": sh("olho_lio", {"cor": tex("olho_cor.png")}), "LioCornea": sh("cornea_lio"), "LioPelo": sh("fios_lio", par), "LioPeloPerto": sh("fios_lio", par)}
	for m: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if M.has(String(m.name)): m.material_override = M[String(m.name)]
		else: var s := StandardMaterial3D.new(); s.albedo_color = Color(0.10, 0.06, 0.04); s.roughness = 0.7; m.material_override = s
		if String(m.name).begins_with("LioPelo"): m.lod_bias = 100.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if E.call("SOMBRA") == "1" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if E.call("SEM").contains(String(m.name)): m.visible = false
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; add_child(w); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.004, 0.004, 0.005); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true; e.ssao_radius = 0.06; e.ssao_intensity = 1.2
	var noite: bool = E.call("LUZ") == "noite"; var piv := Node3D.new(); add_child(piv)
	# posição (Blender), direção, watts, cor, tamanho
	var L := [[Vector3(1.057, -3.287, 2.925), Vector3(-0.275, 0.867, -0.416), 185.0, Color(1.0, 0.93, 0.86), 1.47], [Vector3(-2.907, -0.056, 2.295), Vector3(0.951, 0.017, -0.307), 20.0, Color(0.75, 0.85, 1.0), 1.05], [Vector3(-0.646, 2.473, 2.61), Vector3(0.232, -0.867, -0.441), 12.0, Color(0.75, 0.86, 1.0), 1.26], [Vector3(2.44, 1.127, 2.82), Vector3(-0.794, -0.37, -0.482), 9.0, Color(1.0, 0.93, 0.88), 1.26], [Vector3(-1.132, -3.16, 1.14), Vector3(0.341, 0.938, 0.062), 15.0, Color(0.9, 0.93, 1.0), 2.9]]
	if not noite:
		e.tonemap_exposure = float(E.call("EXPO")) if E.call("EXPO") else 1.0; e.ambient_light_color = Color(0.5, 0.52, 0.56); e.ambient_light_energy = 0.05
		for l in L:
			var s := SpotLight3D.new(); s.position = y(l[0]); piv.add_child(s); s.look_at(y(l[0] + l[1])); s.light_energy = l[2] / (PI * PI); s.light_color = l[3]; s.light_size = l[4] * 0.35; s.spot_range = 9.0; s.spot_angle = 30.0; s.spot_attenuation = 2.0; s.spot_angle_attenuation = 0.2; s.shadow_enabled = l[2] > 10; s.shadow_blur = 1.5; s.light_specular = 1.0
	else:
		e.tonemap_exposure = 1.5; e.ambient_light_color = Color(0.5, 0.56, 0.68); e.ambient_light_energy = 0.16
		e.adjustment_enabled = true; e.adjustment_saturation = 0.85
	var cam := Camera3D.new(); add_child(cam); cam.fov = rad_to_deg(2 * atan(18.0 / 118.0)); cam.near = 0.05; cam.make_current(); print("montado ", Time.get_ticks_msec() - t0)
	for n in (E.call("FOTO") if E.call("FOTO") else "rosto").split(","):
		var a: float = deg_to_rad(V[n][0]); var k := Vector3(sin(a), -cos(a), tan(deg_to_rad(V[n][1]))).normalized(); cam.position = y(V[n][2] + k * V[n][3]); cam.look_at(y(V[n][2])); piv.rotation.y = deg_to_rad(V[n][0] + 20.0)
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(E.call("SAIDA") + n + ".png"); print(n, " ", Time.get_ticks_msec() - t0)
	get_tree().quit()
