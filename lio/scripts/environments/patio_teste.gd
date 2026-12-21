## Ruína ao anoitecer para experimentar o Lio e a câmera: espaço aberto, corredor estreito,
## escada, passagem baixa e colunas. É provisória: a casa do Lio vem na etapa 6.
extends Node3D

const PASSAGEM := Vector3(8.5, 0, -3.0)      ## passagem baixa (só agachado)
const CORREDOR := Vector3(-8.6, 0, -2.0)
const ESCADA := Vector3(0, 0, -7.0)

var _pedra: StandardMaterial3D
var _chao: StandardMaterial3D
var _madeira: StandardMaterial3D
var _rnd := RandomNumberGenerator.new()
var _fogo: OmniLight3D
var _tempo := 0.0


func _ready() -> void:
	_rnd.seed = 21
	_materiais()
	_ambiente()
	_construir()
	_braseiro(Vector3(3.1, 0, 1.2))
	if not " ".join(OS.get_cmdline_user_args()).contains("--fotos"):
		_dica()
	if "--teste" in OS.get_cmdline_user_args():
		add_child(load("res://testes/teste_etapas_1_2.gd").new())
	elif " ".join(OS.get_cmdline_user_args()).contains("--fotos"):
		add_child(load("res://testes/fotos.gd").new())


func _ruido(freq: float, sem: int, normal := false, forca := 6.0, cores: Gradient = null) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = sem
	n.frequency = freq
	n.fractal_octaves = 6
	n.fractal_gain = 0.58
	var t := NoiseTexture2D.new()
	t.width = 1024
	t.height = 1024
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	t.as_normal_map = normal
	t.bump_strength = forca
	t.color_ramp = cores
	return t


func _mat(a: Color, b: Color, c: Color, freq: float, forca: float, esc: float, rug: float, sem: int) -> StandardMaterial3D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.18, 0.5, 0.82])
	g.colors = PackedColorArray([a, b, c])
	var m := StandardMaterial3D.new()
	m.albedo_texture = _ruido(freq, sem, false, 1.0, g)
	m.normal_enabled = true
	m.normal_texture = _ruido(freq * 1.7, sem + 1, true, forca)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * esc
	m.roughness = rug
	return m


func _materiais() -> void:
	_pedra = _mat(Color(0.045, 0.047, 0.05), Color(0.13, 0.13, 0.128), Color(0.23, 0.225, 0.21), 0.012, 9.0, 0.42, 0.88, 3)
	_chao = _mat(Color(0.030, 0.027, 0.023), Color(0.075, 0.064, 0.050), Color(0.125, 0.115, 0.088), 0.010, 5.0, 0.17, 0.95, 8)
	_madeira = _mat(Color(0.028, 0.019, 0.013), Color(0.085, 0.056, 0.036), Color(0.15, 0.105, 0.07), 0.02, 7.0, 0.8, 0.85, 12)
	_madeira.uv1_scale = Vector3(3.0, 0.5, 3.0)


func _ambiente() -> void:
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.050, 0.060, 0.078)
	ceu.sky_horizon_color = Color(0.21, 0.235, 0.26)
	ceu.ground_horizon_color = Color(0.12, 0.14, 0.16)
	ceu.ground_bottom_color = Color(0.02, 0.022, 0.025)
	ceu.sun_angle_max = 6.0
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = ceu
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 2.3
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.25
	e.ssao_enabled = true
	e.ssao_intensity = 2.2
	e.ssil_enabled = false
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.fog_enabled = true
	e.fog_light_color = Color(0.15, 0.172, 0.195)
	e.fog_density = 0.005
	e.fog_sky_affect = 0.4
	e.volumetric_fog_enabled = true
	e.volumetric_fog_density = 0.005
	e.volumetric_fog_albedo = Color(0.75, 0.82, 0.9)
	e.volumetric_fog_length = 40.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.0
	e.adjustment_contrast = 1.06
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var lua := DirectionalLight3D.new()
	lua.rotation_degrees = Vector3(-34, 118, 0)
	lua.light_color = Color(0.74, 0.83, 1.0)
	lua.light_energy = 1.9
	lua.light_angular_distance = 1.2
	lua.shadow_enabled = true
	lua.directional_shadow_max_distance = 45.0
	add_child(lua)


func _bloco(p: Vector3, t: Vector3, mat: Material, giro := 0.0, solido := true, torto := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = t
	m.mesh = b
	m.material_override = mat
	m.position = p
	m.rotation = Vector3(_rnd.randf_range(-torto, torto), giro, _rnd.randf_range(-torto, torto))
	add_child(m)
	if solido:
		_colisao(p, t, m.rotation)
	return m


func _colisao(p: Vector3, t: Vector3, r := Vector3.ZERO) -> void:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = t
	c.add_child(f)
	c.position = p
	c.rotation = r
	add_child(c)


## Parede de blocos irregulares ao longo de X ou Z; o topo é quebrado.
func _parede(de: Vector3, ate: Vector3, alt: float, esp := 0.5, quebra := 0.35) -> void:
	var d := ate - de
	var giro := atan2(-d.z, d.x)
	var n := int(ceil(d.length() / 0.85))
	var fiadas := int(round(alt / 0.42))
	for j in fiadas:
		for i in n + 1:
			if j >= fiadas - 2 and _rnd.randf() < quebra * (j - fiadas + 3):
				continue
			var x := (i + (0.5 if j % 2 else 0.0)) * 0.85
			if x > d.length() + 0.1:
				continue
			_bloco(de + d.normalized() * x + Vector3.UP * (0.21 + j * 0.42), Vector3(0.835 + _rnd.randf_range(-0.03, 0.01), 0.405, esp + _rnd.randf_range(-0.05, 0.05)), _pedra, giro, false, 0.012)
	# miolo: fecha as frestas entre os blocos
	_bloco((de + ate) * 0.5 + Vector3.UP * (alt - 0.9) * 0.5, Vector3(d.length() + 0.7, alt - 0.9, esp - 0.14), _pedra, giro, false)
	_colisao((de + ate) * 0.5 + Vector3.UP * alt * 0.5, Vector3(d.length() + 0.85, alt, esp), Vector3(0, giro, 0))


func _construir() -> void:
	_bloco(Vector3(0, -0.25, 0), Vector3(60, 0.5, 60), _chao)
	# calçamento gasto até a escada
	for i in 15:
		for j in 4:
			if _rnd.randf() < 0.22:
				continue
			var t := Vector3(_rnd.randf_range(0.70, 0.90), 0.06, _rnd.randf_range(0.80, 1.02))
			_bloco(Vector3((j - 1.5) * 0.92 + _rnd.randf_range(-0.05, 0.05), _rnd.randf_range(-0.014, 0.0), 8.2 - i * 1.05), t, _pedra, _rnd.randf_range(-0.06, 0.06), false, 0.012)
	# limites
	_parede(Vector3(-11, 0, -14), Vector3(11, 0, -14), 4.2)
	_parede(Vector3(-11, 0, -14), Vector3(-11, 0, 10), 3.8)
	_parede(Vector3(11, 0, 10), Vector3(11, 0, -14), 3.8)
	_parede(Vector3(-11, 0, 10), Vector3(-3, 0, 10), 3.0, 0.5, 0.6)
	_parede(Vector3(3, 0, 10), Vector3(11, 0, 10), 3.0, 0.5, 0.6)
	_parede(Vector3(-3, 0, 14), Vector3(3, 0, 14), 3.4)
	_colisao(Vector3(-3.2, 2, 12), Vector3(0.4, 4, 4.4))
	_colisao(Vector3(3.2, 2, 12), Vector3(0.4, 4, 4.4))
	# corredor estreito à esquerda (testa a câmera apertada)
	_parede(CORREDOR + Vector3(1.0, 0, 4.0), CORREDOR + Vector3(1.0, 0, -4.0), 3.2)
	# passagem baixa à direita
	_parede(PASSAGEM + Vector3(-1.05, 0, 1.4), PASSAGEM + Vector3(-1.05, 0, -1.4), 2.6)
	_bloco(PASSAGEM + Vector3(0.65, 1.75, 0), Vector3(3.0, 0.7, 2.6), _pedra, 0.0, true, 0.0)
	# colunas
	for p in [Vector3(-3.6, 0, 2.6), Vector3(3.6, 0, -2.4), Vector3(-3.6, 0, -2.4)]:
		_bloco(p + Vector3(0, 0.18, 0), Vector3(1.0, 0.36, 1.0), _pedra)
		for i in (6 if p.x < 0 else 4):
			_bloco(p + Vector3(0, 0.66 + i * 0.6, 0), Vector3(0.64, 0.585, 0.64), _pedra, _rnd.randf_range(-0.05, 0.05), true, 0.006)
	# escada até um patamar; por baixo há uma rampa lisa, para o pé não travar nos degraus
	var n := 9
	for i in n:
		_bloco(ESCADA + Vector3(0, 0.09 + i * 0.18, -i * 0.34), Vector3(3.2, 0.18, 0.36), _pedra, 0.0, false)
		_bloco(ESCADA + Vector3(0, i * 0.09, -i * 0.34), Vector3(3.1, i * 0.18, 0.34), _pedra, 0.0, false)
	var sobe := Vector3(0, n * 0.18, -n * 0.34)
	_colisao(ESCADA + sobe * 0.5 + Vector3(0, -0.10, 0.17) , Vector3(3.2, 0.2, sobe.length()), Vector3(atan2(sobe.y, -sobe.z), 0, 0))
	_bloco(ESCADA + sobe + Vector3(0, -sobe.y * 0.5, -1.72), Vector3(6.4, sobe.y, 3.8), _pedra)
	# vigas caídas e entulho
	_bloco(Vector3(-5.6, 1.35, -4.6), Vector3(0.26, 4.6, 0.26), _madeira, 0.4, false).rotation.x = 1.12
	_bloco(Vector3(6.4, 1.7, 4.6), Vector3(0.24, 4.2, 0.24), _madeira, 0.0, false).rotation.z = 0.72
	for i in 70:
		var p := Vector3(_rnd.randf_range(-10, 10), 0, _rnd.randf_range(-13, 9))
		if absf(p.x) < 2.2 and p.z > -8.0 or absf(p.x - PASSAGEM.x) < 1.6 and absf(p.z - PASSAGEM.z) < 3.0:
			continue
		var t := _rnd.randf_range(0.06, 0.26)
		_bloco(p + Vector3.UP * t * 0.25, Vector3(t * 1.4, t * 0.8, t), _pedra, _rnd.randf() * TAU, false, 0.5)


func _braseiro(p: Vector3) -> void:
	for i in 7:
		var a := TAU * i / 7.0
		_bloco(p + Vector3(cos(a) * 0.36, 0.09, sin(a) * 0.36), Vector3(0.26, 0.2, 0.18), _pedra, -a + PI / 2, false, 0.15)
	for i in 5:
		var l := _bloco(p + Vector3(0, 0.17, 0), Vector3(0.075, 0.62, 0.075), _madeira, i * 1.3, false)
		l.rotation = Vector3(1.05, i * 1.27, 0)
	_colisao(p + Vector3.UP * 0.2, Vector3(0.8, 0.5, 0.8))
	_fogo = OmniLight3D.new()
	_fogo.position = p + Vector3.UP * 0.65
	_fogo.light_color = Color(1.0, 0.64, 0.34)
	_fogo.light_energy = 4.6
	_fogo.omni_range = 9.0
	_fogo.omni_attenuation = 1.3
	_fogo.light_size = 0.15
	_fogo.shadow_enabled = true
	add_child(_fogo)
	add_child(_particulas(p + Vector3.UP * 0.22, 34, 0.75, Vector2(0.34, 0.46), Color(1.0, 0.42, 0.10), Color(0.8, 0.10, 0.02, 0.0), 1.1, 0.16, 2.2))
	add_child(_particulas(p + Vector3.UP * 0.4, 16, 2.4, Vector2(0.018, 0.018), Color(1.0, 0.6, 0.2), Color(1.0, 0.25, 0.05, 0.0), 0.9, 0.22, 6.0))


func _particulas(p: Vector3, n: int, vida: float, tam: Vector2, c0: Color, c1: Color, vel: float, raio: float, brilho: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.position = p
	g.amount = n
	g.lifetime = vida
	g.preprocess = vida
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = raio
	m.direction = Vector3.UP
	m.spread = 12.0
	m.initial_velocity_min = vel * 0.6
	m.initial_velocity_max = vel
	m.gravity = Vector3(0, 0.6, 0)
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.35))
	curva.add_point(Vector2(0.25, 1.0))
	curva.add_point(Vector2(1, 0.12))
	var ct := CurveTexture.new()
	ct.curve = curva
	m.scale_curve = ct
	var gr := Gradient.new()
	gr.colors = PackedColorArray([c0, c1])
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
	mat.albedo_color = Color(brilho, brilho, brilho) * 0.4
	var rt := GradientTexture2D.new()
	rt.fill = GradientTexture2D.FILL_RADIAL
	rt.fill_from = Vector2(0.5, 0.5)
	rt.fill_to = Vector2(0.5, 0.0)
	rt.gradient = Gradient.new()
	rt.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	mat.albedo_texture = rt
	q.material = mat
	g.draw_pass_1 = q
	return g


func _process(dt: float) -> void:
	_tempo += dt
	_fogo.light_energy = 4.6 + 0.5 * sin(_tempo * 9.0) * sin(_tempo * 5.3) + 0.25 * sin(_tempo * 23.0)


func _dica() -> void:
	var c := CanvasLayer.new()
	var l := Label.new()
	l.text = "WASD andar   ·   Mouse olhar   ·   Shift disparar   ·   Ctrl andar devagar   ·   C agachar   ·   Botão direito foco"
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -64
	l.offset_bottom = -28
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(0.82, 0.80, 0.74, 0.85))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	c.add_child(l)
	add_child(c)
	var t := create_tween()
	t.tween_interval(11.0)
	t.tween_property(l, "modulate:a", 0.0, 1.6)
	t.tween_callback(c.queue_free)
