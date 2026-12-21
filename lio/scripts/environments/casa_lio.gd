## Casa do Lio à noite: interior, esconderijo sob o piso (Cena 4) e a clareira na frente.
## A malha e a luz rebatida vêm de blender/casa/exporta.py; aqui entram materiais, luzes, chamas, colisões e floresta.
## Medidas em metros, com a sala centrada na origem; a porta fica em z = -3.
extends Node3D

const PASTA := "res://assets/environments/casa/"
const COR_FOGO := Color(1.0, 0.60, 0.31)
const COR_VELA := Color(1.0, 0.62, 0.32)
const COR_LUA := Color(0.42, 0.62, 1.0)
const LAREIRA := Vector3(-2.42, 0.46, -1.72)
const CAMADA_VIVA := 2     ## camada visual do Lio e dos inimigos: recebe as luzes de preenchimento

@export var energia_fogo := 2.7
@export var energia_velas := 1.9
@export var energia_lua := 1.05
@export var rebatida := 3.0        ## realce da luz indireta

var _dados: Dictionary
var _fogo: OmniLight3D
var _preenche: OmniLight3D
var _tempo := 0.0
var _leve := RenderingServer.get_current_rendering_method() == "gl_compatibility"


func _ready() -> void:
	_dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "casa.json"))
	_malhas()
	_ambiente()
	_luzes()
	_chamas()
	_floresta()
	_colisoes()
	var lio := get_node_or_null("Player")
	if lio:
		for m: VisualInstance3D in lio.find_children("*", "VisualInstance3D", true, false):
			if not m is Light3D:
				m.layers |= CAMADA_VIVA
		lio.camera.exploracao = load("res://resources/camera/casa.tres")
		lio.camera.encaixar()
	var args := " ".join(OS.get_cmdline_user_args())
	if args.contains("--fotos"):
		add_child(load("res://testes/fotos_casa.gd").new())
	elif args.contains("--teste"):
		add_child(load("res://testes/teste_casa.gd").new())
	else:
		add_child(load("res://scripts/ui/dica_controles.gd").new())


# ------------------------------------------------------------------ malha e materiais

func _malhas() -> void:
	var casa: Node3D = load(PASTA + "casa.glb").instantiate()
	add_child(casa)
	var feitos := {}
	for m: MeshInstance3D in casa.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var nome := m.mesh.surface_get_material(i).resource_name
			if not feitos.has(nome):
				feitos[nome] = _material(nome)
			m.set_surface_override_material(i, feitos[nome])
		if m.name == "fora_objetos":
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m.name == "fora_chao":
			var c := StaticBody3D.new()
			var f := CollisionShape3D.new()
			f.shape = m.mesh.create_trimesh_shape()
			c.add_child(f)
			add_child(c)


func _material(nome: String) -> ShaderMaterial:
	var d: Dictionary = _dados.materiais[nome]
	var m := ShaderMaterial.new()
	var dir: String = PASTA + "texturas/" + d.tex + "/"
	var folha: bool = nome in ["nettle_plant", "fern_02", "grass_medium_01"]
	m.shader = load("res://shaders/folhagem.gdshader" if folha else "res://shaders/cenario.gdshader")
	if d.tex != "":
		for par in [["cor", "cor"], ["relevo", "normal"], ["orm", "orm"], ["alfa", "alfa"]]:
			for ext in [".jpg", ".png"]:
				if ResourceLoader.exists(dir + par[1] + ext):
					m.set_shader_parameter(par[0], load(dir + par[1] + ext))
	m.set_shader_parameter("tinta", Vector3(d.cor[0], d.cor[1], d.cor[2]))
	m.set_shader_parameter("aspereza", d.aspereza)
	m.set_shader_parameter("metal", d.metal)
	# os ganhos 4 e 2 vêm do exporta.py
	m.set_shader_parameter("f_fogo", energia_fogo / 4.0 * rebatida)
	m.set_shader_parameter("f_vela", energia_velas)
	m.set_shader_parameter("f_noite", energia_lua / 0.48 / 2.0 * rebatida)
	m.set_shader_parameter("cor_fogo", _v(COR_FOGO))
	m.set_shader_parameter("cor_vela", _v(COR_VELA))
	if _leve:                    # este modo soma as luzes de outro jeito e escurece as sombras
		m.set_shader_parameter("minima", Vector3(0.26, 0.27, 0.30))
		m.set_shader_parameter("f_fogo", energia_fogo / 4.0 * rebatida * 2.5)
		m.set_shader_parameter("f_vela", energia_velas * 1.8)
	if nome == "tabuas":         # quinas finas do telhado cintilavam
		m.set_shader_parameter("brilho", 0.0)
	if nome == "brasa":
		m.set_shader_parameter("brasa", 5.0)
	if nome == "cera":
		m.set_shader_parameter("f_vela", 2.5 * energia_velas)
	return m


func _v(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


# ------------------------------------------------------------------ luz

func _ambiente() -> void:
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.030, 0.052, 0.095)
	ceu.sky_horizon_color = Color(0.150, 0.240, 0.345)
	ceu.ground_horizon_color = Color(0.150, 0.240, 0.345)
	ceu.ground_bottom_color = Color(0.03, 0.05, 0.08)
	ceu.sky_curve = 0.22
	ceu.sun_angle_max = 0.0
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ceu
	# o cenário ignora a luz ambiente (já calculada); ela só atinge o Lio
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.50, 0.56, 0.68)
	e.ambient_light_energy = 0.45
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.ssao_enabled = true
	e.ssao_radius = 0.5
	e.ssao_intensity = 1.6
	e.ssao_light_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_light_color = Color(0.150, 0.240, 0.345)
	e.fog_density = 1.0
	e.fog_depth_begin = 5.5
	e.fog_depth_end = 30.0
	e.fog_depth_curve = 0.75
	e.fog_sky_affect = 0.75
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.0
	e.adjustment_saturation = 0.95
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)


func _omni(p: Vector3, cor: Color, energia: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 2.0
	l.shadow_enabled = sombra
	add_child(l)
	return l


func _luzes() -> void:
	_fogo = _omni(LAREIRA, COR_FOGO, energia_fogo, 11.0, true)
	_fogo.omni_attenuation = 1.3      # menos que o real, para a boca da lareira não estourar
	_fogo.light_size = 0.10
	_fogo.shadow_bias = 0.03
	_fogo.shadow_blur = 1.6
	var lua := DirectionalLight3D.new()
	var d: Array = _dados.lua
	lua.basis = Basis.looking_at(Vector3(d[0], d[1], d[2]))
	lua.light_color = COR_LUA
	lua.light_energy = energia_lua
	lua.light_angular_distance = 1.0
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 22.0
	lua.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	lua.directional_shadow_blend_splits = true
	add_child(lua)
	# rebatida quente que o Lio receberia das paredes (o cenário já tem a sua, calculada)
	_preenche = _omni(Vector3(-0.6, 1.9, 0.2), Color(1.0, 0.62, 0.36), 2.2, 6.5)
	_preenche.omni_attenuation = 0.8
	_preenche.light_specular = 0.2
	_preenche.light_cull_mask = CAMADA_VIVA
	var cova := _omni(Vector3(0.56, 0.30, 0.50), Color(1.0, 0.72, 0.45), 0.10, 1.0)     # o que há no esconderijo precisa ser visto
	cova.omni_attenuation = 0.8
	var fria := _omni(Vector3(1.2, 1.7, -2.7), COR_LUA, 1.1, 4.0)
	fria.omni_attenuation = 1.0
	fria.light_cull_mask = CAMADA_VIVA


# ------------------------------------------------------------------ fogo e velas

func _cartao(p: Vector3, tam: Vector2, vela: bool, forca: float, sem: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	q.center_offset = Vector3(0, tam.y * 0.5, 0)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0 if vela else 0.0)
	s.set_shader_parameter("forca", forca)
	s.set_shader_parameter("semente", sem)
	q.material = s
	m.mesh = q
	m.position = p
	m.extra_cull_margin = 0.3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _chamas() -> void:
	for i in 5:
		var a: Array = [[-2.62, 0.0, 0.46, 0.52], [-2.68, 0.13, 0.34, 0.38], [-2.66, -0.15, 0.36, 0.42], [-2.52, 0.07, 0.24, 0.28], [-2.54, -0.10, 0.22, 0.24]][i]
		_cartao(Vector3(a[0], 0.10, -1.72 + a[1]), Vector2(a[2], a[3]), false, 1.25, i * 4.7)
	for c: Array in _dados.chamas:
		var p := Vector3(c[0], c[1], c[2])
		_cartao(p - Vector3(0, 0.006, 0), Vector2(0.026, 0.052), true, 5.0, p.z * 9.0)
		var l := _omni(p + Vector3(0, 0.06, 0), COR_VELA, energia_velas * 0.15, 2.6)
		l.light_cull_mask = CAMADA_VIVA
	add_child(_particulas(LAREIRA + Vector3(0, -0.2, 0), 14, 2.2, Vector2(0.010, 0.010), Color(1.0, 0.55, 0.18), Color(1.0, 0.22, 0.04, 0.0), 0.75, 0.16, 5.0, Vector3(0.25, 0.5, 0)))
	# poeira no facho de luz da porta e brilho quente no ar
	add_child(_particulas(Vector3(0.6, 1.2, -1.6), 46, 9.0, Vector2(0.006, 0.006), Color(0.55, 0.70, 1.0, 0.5), Color(0.5, 0.6, 0.9, 0.0), 0.05, 1.3, 0.9, Vector3.ZERO))


func _particulas(p: Vector3, n: int, vida: float, tam: Vector2, c0: Color, c1: Color, vel: float, raio: float, brilho: float, puxa: Vector3) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.position = p
	g.amount = n
	g.lifetime = vida
	g.preprocess = vida
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = raio
	m.direction = Vector3.UP
	m.spread = 35.0
	m.initial_velocity_min = vel * 0.4
	m.initial_velocity_max = vel
	m.gravity = puxa
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.5
	m.turbulence_noise_scale = 1.4
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	gr.colors = PackedColorArray([Color(c0, 0.0), c0, c1])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	g.process_material = m
	var q := QuadMesh.new()
	q.size = tam
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(brilho, brilho, brilho)
	mat.albedo_texture = _bolinha()
	q.material = mat
	g.draw_pass_1 = q
	return g


func _bolinha() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	return t


func _process(dt: float) -> void:
	_tempo += dt
	var k := 1.0 + 0.09 * sin(_tempo * 9.0) * sin(_tempo * 5.3) + 0.05 * sin(_tempo * 23.0) + 0.06 * sin(_tempo * 2.1)
	_fogo.light_energy = energia_fogo * k
	if not _leve:              # a sombra que dança custa redesenhar tudo a cada quadro
		_fogo.position = LAREIRA + Vector3(0, 0.012 * sin(_tempo * 7.0), 0.015 * sin(_tempo * 5.1))
	_preenche.light_energy = 2.2 * k
	RenderingServer.global_shader_parameter_set("casa_fogo", k)


# ------------------------------------------------------------------ floresta e névoa

func _floresta() -> void:
	var st := [SurfaceTool.new(), SurfaceTool.new()]
	for s: SurfaceTool in st:
		s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Array in _dados.pinheiros:
		var s: SurfaceTool = st[int(p[5])]
		var alto: float = p[3]
		for k in 2:
			var d := Vector3(cos(p[4] + k * PI * 0.5), 0, sin(p[4] + k * PI * 0.5)) * alto * 0.25
			var o := Vector3(p[0], p[1], p[2])
			var v := [o - d, o + d, o + d + Vector3.UP * alto, o - d + Vector3.UP * alto]
			var u := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
			for i in [0, 1, 2, 0, 2, 3]:
				s.set_uv(u[i])
				s.set_normal(Vector3.UP)
				s.add_vertex(v[i])
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = st[i].commit()
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/pinheiro.gdshader")
		mat.set_shader_parameter("cor", load(PASTA + "pinheiro_%d.png" % i))
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	# bancos de névoa baixos
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 12:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(r.randf_range(6, 11), r.randf_range(1.4, 2.6))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		mat.albedo_texture = _bolinha()
		mat.albedo_color = Color(0.16, 0.24, 0.34, r.randf_range(0.22, 0.42))
		mat.disable_fog = true
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 0.8
		mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		mat.distance_fade_min_distance = 2.0
		mat.distance_fade_max_distance = 6.0
		q.material = mat
		m.mesh = q
		m.position = Vector3(r.randf_range(-8, 9), r.randf_range(0.2, 0.8), -r.randf_range(8, 17))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		var t := create_tween().set_loops()
		var x := m.position.x
		t.tween_property(m, "position:x", x + 1.6, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "position:x", x, r.randf_range(14, 22)).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ colisões

## Caixa pelos limites (x0, x1, y0, y1, z0, z1).
func _caixa(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, giro := Vector3.ZERO) -> void:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	c.add_child(f)
	c.position = Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	c.rotation = giro
	add_child(c)


func _colisoes() -> void:
	# piso e degrau da porta
	_caixa(-3.4, 3.4, -0.4, 0.0, -3.42, 3.4)
	_caixa(0.6, 1.9, -0.13, -0.03, -4.15, -3.35, Vector3(0.14, 0, 0))
	# paredes, com o vão da porta
	_caixa(-3.4, 0.60, 0, 3.2, -3.4, -2.92)
	_caixa(1.78, 3.4, 0, 3.2, -3.4, -2.92)
	_caixa(0.60, 1.78, 2.1, 3.2, -3.4, -2.92)
	_caixa(-3.4, 3.4, 0, 3.2, 2.92, 3.4)
	_caixa(-3.4, -2.90, 0, 4.4, -3.4, 3.4)
	_caixa(2.90, 3.4, 0, 4.4, -3.4, 3.4)
	# telhado (duas águas) e vigas que atravessam a sala, para a câmera não sair por cima
	var inc := atan2(1.75, 3.0)
	for s: float in [-1.0, 1.0]:
		_caixa(-3.4, 3.4, 3.33, 3.53, s * 1.5 - 1.8, s * 1.5 + 1.8, Vector3(inc * s, 0, 0))
	for x in [-2.0, 0.42, 2.25]:
		_caixa(x - 0.11, x + 0.11, 2.61, 2.86, -3, 3)
	# lareira, mesa, banco, pergaminhos em pé
	_caixa(-3.0, -2.36, 0, 1.35, -2.44, -1.00)
	_caixa(-3.0, -1.98, 0, 0.45, -2.46, -0.98)
	_caixa(-2.92, -2.18, 0, 0.80, -0.14, 1.74)
	_caixa(-1.96, -1.62, 0, 0.46, 0.28, 1.24)
	_caixa(-2.92, -2.58, 0, 0.66, 1.90, 2.24)
	# baú, cesto, estante, potão, jarro
	_caixa(-1.52, -0.52, 0, 0.75, -2.72, -2.10, Vector3(0, deg_to_rad(-14), 0))
	_caixa(-2.46, -2.02, 0, 0.5, -2.62, -2.22)
	_caixa(2.48, 3.0, 0, 2.2, -2.68, -0.86)
	_caixa(1.98, 2.62, 0, 0.62, -0.74, -0.10)
	_caixa(2.24, 2.48, 0, 0.36, -2.94, -2.70)
	# cama, barril, balde, lenha
	_caixa(1.98, 2.92, 0, 0.66, 0.82, 2.86)
	_caixa(-0.70, 0.0, 0, 0.95, 2.18, 2.9)
	_caixa(0.24, 0.60, 0, 0.36, 2.42, 2.8)
	_caixa(-2.72, -1.72, 0, 0.5, 2.32, 2.95)
	# borda do esconderijo: o Lio para na beira em vez de cair
	var b: Array = _dados.furo
	_caixa(b[0] - 0.02, b[1] + 0.02, 0, 0.30, -b[3] - 0.02, -b[2] + 0.02)
	# folha da porta, entreaberta para fora (um pouco menor que a visível, para a passagem não prender)
	var a := deg_to_rad(54)
	var c := Vector3(1.77, 1.0, -3.13) + Vector3(-cos(a), 0, -sin(a)) * 0.40
	_caixa(c.x - 0.40, c.x + 0.40, 0, 2.05, c.z - 0.045, c.z + 0.045, Vector3(0, -a, 0))
	# limites da clareira e o que há nela
	_caixa(-6.2, -6.0, -1, 5, -12, 4)
	_caixa(6.0, 6.2, -1, 5, -12, 4)
	_caixa(-6, 6, -1, 5, -9.2, -9.0)
	_caixa(-6, -3.4, -1, 5, -3.2, -3.0)
	_caixa(3.4, 6, -1, 5, -3.2, -3.0)
	_caixa(2.7, 3.9, -1, 0.6, -5.7, -4.7)
	_caixa(-2.4, -1.0, -1, 0.6, -7.2, -6.0)
	_caixa(2.5, 3.5, -1, 0.45, -7.5, -6.5)
	_caixa(-4.0, -0.4, -1, 0.35, -5.2, -4.8, Vector3(0, 0.35, 0))
	_caixa(-5.2, -3.6, -1, 0.6, -5.9, -4.9)
