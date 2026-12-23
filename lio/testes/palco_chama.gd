## Palco leve para afinar conjurações sem carregar o mundo: clareira à noite, o Lio do jogo e uma criatura parada.
## FOTOS=0.9,1.4,2.02 CAMS=perto,voo PASTA=/tmp/x BAIXA=1 godot --path . --fixed-fps 30 res://testes/PalcoChama.tscn
## Sem FOTOS, grava o plano CAMS inteiro (use com --write-movie). ATE=segundos. DE=segundo em que a imagem começa a valer (o início do filme sai em rascunho; corte na montagem).
extends Node3D

const LONGE := 7.6

var _cam := Camera3D.new()
var _lio: Node3D
var _toca: AnimationPlayer
var _t := 0.0
var _plano := "perto"


func _ready() -> void:
	if OS.has_environment("BAIXA"):
		PecaConjurada.qualidade = PecaConjurada.Qualidade.BAIXA
	_luzes()
	_mata()
	_lio = load("res://scenes/player/Player.tscn").instantiate()
	add_child(_lio)
	_lio.process_mode = Node.PROCESS_MODE_DISABLED
	(_lio.get_node("VisualRoot/AnimationTree") as AnimationTree).active = false
	for n: Node in _lio.find_children("*", "CanvasLayer", true, false):
		n.queue_free()
	var modelo: Node3D = _lio.get_node("VisualRoot/CharacterModel")
	_toca = modelo.find_child("AnimationPlayer", true, false)
	_toca.process_mode = Node.PROCESS_MODE_ALWAYS
	_toca.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	(_toca as AnimationMixer).active = true
	var alvo := Node3D.new()
	alvo.position = Vector3(0.2, 0, LONGE)
	add_child(alvo)
	var corpo: Node3D = load("res://assets/characters/criaturas/caminhante.glb").instantiate()
	corpo.rotation.y = PI
	alvo.add_child(corpo)
	var ap: AnimationPlayer = corpo.find_child("AnimationPlayer", true, false)
	for n in ap.get_animation_list():
		if n in ["parado"]:
			ap.play(n)
			break
	var c := StaticBody3D.new()
	c.collision_layer = 4
	var f := CollisionShape3D.new()
	f.shape = CapsuleShape3D.new()
	(f.shape as CapsuleShape3D).radius = 0.35
	(f.shape as CapsuleShape3D).height = 1.9
	f.position.y = 0.95
	c.add_child(f)
	alvo.add_child(c)
	add_child(_cam)
	_cam.make_current()
	for i in 3:
		await get_tree().physics_frame
	var ch: PlayerAnimator = _lio.get_node("VisualRoot/AnimationTree")
	if not _toca.has_animation("chama"):
		ch._conjuracoes(_toca)
	_toca.play("chama")
	var vis: Node3D = _lio.get_node("VisualRoot")
	var planos := OS.get_environment("CAMS").split(",") if OS.has_environment("CAMS") else PackedStringArray(["perto"])
	_plano = planos[0]
	var conj := ChamaConjurada.criar(self, vis, vis.find_child("Skeleton3D", true, false))
	conj.soltou.connect(func(de: Vector3, _r: Vector3) -> void:
		var v := ChamaVoo.lancar(self, de, alvo.global_position + Vector3.UP * 1.1, null, alvo)
		v.bateu.connect(func(_p: Vector3, _n: Vector3) -> void: ap.play("morte", 0.08)))
	_t = 0.0
	if not OS.has_environment("FOTOS"):
		var de := float(OS.get_environment("DE"))
		while _t < float(OS.get_environment("ATE")):
			get_viewport().scaling_3d_scale = 1.0 if _t >= de - 0.2 else 0.1          # o que vem antes do corte sai em rascunho
			await get_tree().process_frame
		get_tree().quit()
		return
	for x in OS.get_environment("FOTOS").split(","):
		get_viewport().scaling_3d_scale = 0.1
		while _t < float(x):
			await get_tree().process_frame
		get_viewport().scaling_3d_scale = 1.0
		Engine.time_scale = 0.001
		for p in planos:
			_plano = p
			_enquadra()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [OS.get_environment("PASTA"), p, x], 0.92)
		Engine.time_scale = 1.0
	get_tree().quit()


func _process(dt: float) -> void:
	_t += dt
	if _toca:
		_toca.advance(dt)
	_enquadra()


func _enquadra() -> void:
	var p: Vector3
	var a: Vector3
	match _plano:
		"perto":
			var k := smoothstep(0.0, 1.6, _t)
			var g := smoothstep(1.55, 2.2, _t)
			p = Vector3(2.05, 1.40, 1.55).lerp(Vector3(1.62, 1.46, 1.22), k).lerp(Vector3(2.25, 1.40, 1.25), g)
			a = Vector3(0.08, 1.25, 0.12).lerp(Vector3(0.10, 1.43, 0.26), k).lerp(Vector3(0.05, 1.28, 0.75), g)
			_cam.fov = lerpf(44.0, 48.0, g)
		"voo":
			var g := smoothstep(1.7, 2.7, _t)
			p = Vector3(-1.55, 1.75, -1.9).lerp(Vector3(-2.7, 1.35, 1.6), g)
			a = Vector3(0.2, 1.35, 1.5).lerp(Vector3(0.1, 1.15, LONGE), g)
			_cam.fov = lerpf(50.0, 46.0, g)
		"impacto":
			p = Vector3(-4.6, 1.5, LONGE - 2.6)
			a = Vector3(0.0, 1.35, LONGE)
			_cam.fov = 46.0
	_cam.look_at_from_position(p + Vector3(sin(_t * 1.7), sin(_t * 1.3 + 1.0), 0) * 0.008, a)


func _luzes() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.018, 0.028, 0.040)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.36, 0.50, 0.68)
	e.ambient_light_energy = 0.16
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.ssao_enabled = true
	e.ssao_radius = 0.5
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.036, 0.058, 0.075)
	e.fog_density = 0.85
	e.fog_depth_begin = 5.0
	e.fog_depth_end = 26.0
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.018
	e.volumetric_fog_albedo = Color(0.65, 0.75, 0.85)
	e.volumetric_fog_length = 30.0
	e.volumetric_fog_ambient_inject = 0.0
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var lua := DirectionalLight3D.new()
	lua.rotation_degrees = Vector3(-48, 145, 0)
	lua.light_color = Color(0.55, 0.72, 1.0)
	lua.light_energy = 0.55
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 26.0
	add_child(lua)


func _mat(pasta: String, uv: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var d := "res://assets/environments/texturas/" + pasta + "/"
	for arq in ResourceLoader.list_directory(d):
		var n := arq.to_lower()
		if n.contains("diff") or n.contains("cor") or n.contains("albedo"):
			m.albedo_texture = load(d + arq)
		elif n.contains("nor"):
			m.normal_enabled = true
			m.normal_texture = load(d + arq)
			m.normal_scale = 1.4
	m.uv1_scale = uv
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.roughness = 0.92
	return m


func _mata() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	var ruido := FastNoiseLite.new()
	ruido.frequency = 0.22
	var pl := PlaneMesh.new()
	pl.size = Vector2(44, 44)
	pl.subdivide_width = 180
	pl.subdivide_depth = 180
	var arr := pl.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var longe := smoothstep(2.0, 6.0, absf(v[i].x))
		v[i].y = ruido.get_noise_2d(v[i].x * 3.0, v[i].z * 3.0) * 0.05 + longe * (0.35 + 0.5 * ruido.get_noise_2d(v[i].x, v[i].z))
		if Vector2(v[i].x, v[i].z).length() < 1.6:
			v[i].y *= smoothstep(0.6, 1.6, Vector2(v[i].x, v[i].z).length())
	arr[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	st.generate_tangents()
	var chao := MeshInstance3D.new()
	chao.mesh = st.commit()
	chao.material_override = _mat("forest_leaves_03_1k", Vector3.ONE * 0.45)
	add_child(chao)
	chao.create_trimesh_collision()
	var casca := _mat("jolcham_oak_bark_01_1k", Vector3.ONE * 0.6)
	for i in 34:
		var lado := -1.0 if i % 2 else 1.0
		var x := lado * r.randf_range(3.4, 12.0)
		var z := r.randf_range(-6.0, 20.0)
		if x < 0.0 and z < 9.5 and x > -5.6:            # deixa a câmera passar
			x -= 3.5
		var raio := r.randf_range(0.18, 0.46)
		var c := CylinderMesh.new()
		c.top_radius = raio * 0.6
		c.bottom_radius = raio * 1.25
		c.height = 11.0
		c.rings = 24
		c.radial_segments = 24
		var a := c.get_mesh_arrays()
		var w: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in w.size():
			var fora := Vector3(w[k].x, 0, w[k].z)
			w[k] += fora * ruido.get_noise_3d(w[k].x * 9.0 + i * 7.0, w[k].y * 1.6, w[k].z * 9.0) * 0.55 + fora * 0.9 * exp(-(w[k].y + 5.5) * 2.6)
			w[k].x += sin(w[k].y * 0.4 + i) * 0.14
		a[Mesh.ARRAY_VERTEX] = w
		var s2 := SurfaceTool.new()
		s2.create_from_arrays(a)
		s2.generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = s2.commit()
		m.material_override = casca
		m.position = Vector3(x, 5.6, z)
		add_child(m)
