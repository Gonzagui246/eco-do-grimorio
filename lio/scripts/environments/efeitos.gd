## Peças visuais usadas em mais de um cenário: partículas e pontos de luz macios.
class_name Efeitos
extends RefCounted


static func particulas(p: Vector3, n: int, vida: float, tam: Vector2, c0: Color, c1: Color, vel: float, raio: float, brilho: float, puxa: Vector3) -> GPUParticles3D:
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
	mat.albedo_texture = bolinha()
	q.material = mat
	g.draw_pass_1 = q
	return g


## Vapor de panela ou tigela: dois cartões de fios que sobem a partir de `p`.
static func vapor(p: Vector3, larg: float, alto: float, forca := 0.30) -> Node3D:
	var v := Node3D.new()
	v.position = p
	for i in 2:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(larg, alto * (1.0 - 0.22 * i))
		q.center_offset = Vector3(0, q.size.y * 0.5, 0)
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/vapor.gdshader")
		s.set_shader_parameter("semente", 0.37 + i * 1.9 + p.x)
		s.set_shader_parameter("forca", forca)
		q.material = s
		m.mesh = q
		m.position = Vector3(larg * 0.12 * (i * 2 - 1), 0, 0)
		m.extra_cull_margin = 0.3
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.add_child(m)
	return v


## Línguas de fogo que sobem e se desfazem.
static func chamas(n: int, vida: float, tam: Vector2, vel: float, raio: float, brilho := 1.0, puxa := Vector3(0, 2.0, 0)) -> GPUParticles3D:
	var g := particulas(Vector3.ZERO, n, vida, tam, Color.WHITE, Color.WHITE, vel, raio, 1.0, puxa)
	g.local_coords = false
	g.preprocess = 0.0
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/lingua.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("brilho", brilho)
	(g.draw_pass_1 as QuadMesh).material = s
	return g


## Solta uma vez as partículas `g` em `pai` (na posição que elas já têm) e as apaga depois de `dura` segundos.
static func uma_vez(pai: Node, g: GPUParticles3D, dura: float) -> void:
	g.one_shot = true
	g.explosiveness = maxf(g.explosiveness, 0.92)
	g.preprocess = 0.0
	g.local_coords = false
	pai.add_child(g)
	g.emitting = true
	pai.get_tree().create_timer(dura, false).timeout.connect(func() -> void:
		if is_instance_valid(g):
			g.queue_free())


static var _bolas := {}

## Ponto de luz macio; `quente` concentra o brilho no meio.
static func bolinha(quente := false) -> GradientTexture2D:
	if _bolas.has(quente):
		return _bolas[quente]
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.gradient = Gradient.new()
	t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	if quente:
		t.gradient.offsets = PackedFloat32Array([0.0, 0.10, 0.28, 0.55, 1.0])
		t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0.06), Color(1, 1, 1, 0)])
	_bolas[quente] = t
	return t
