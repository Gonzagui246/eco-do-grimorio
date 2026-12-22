## O que cada impacto faz no mundo: faíscas, clarão, ar que se entorta, chão que racha, poeira e pedra solta.
## Tudo recebe a cor do poder e `magia` (0 = pancada de madeira, 1 = poder aceso).
class_name EfeitosGolpe
extends RefCounted

static var _pedra: ArrayMesh
static var sem_ar := false              ## com o gigante em cena: a imagem que o ar entorta não tem as coisas de luz, e elas sumiriam ali dentro


static func _menos(n: int) -> int:
	return maxi(3, n / 3) if MateriaisCenario.leve else n


## Clarão que se apaga, com a luz dele. `tam` em metros.
static func clarao(pai: Node, p: Vector3, cor: Color, tam: float, luz: float, dura := 0.35) -> void:
	var m := MeshInstance3D.new()
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/luz.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("cor", cor)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	q.material = s
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = 3.0 + tam * 2.6
	l.light_volumetric_fog_energy = 0.7
	m.add_child(l)
	pai.add_child(m)
	var t := m.create_tween()
	t.tween_method(func(k: float) -> void:
		s.set_shader_parameter("forca", k * k * 0.8)
		l.light_energy = luz * k * k
		m.scale = Vector3.ONE * (1.25 - 0.4 * k), 1.0, 0.0, dura)
	t.tween_callback(m.queue_free)


## Anel de ar que entorta a imagem. Não aparece no modo leve.
static func ar(pai: Node, p: Vector3, tam: float, cor: Color, dura := 0.45, forca := 1.0) -> void:
	if MateriaisCenario.leve or sem_ar:
		return
	var m := MeshInstance3D.new()
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/ar.gdshader")
	s.set_shader_parameter("cor", cor)
	s.set_shader_parameter("forca", forca)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	q.material = s
	m.mesh = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p
	pai.add_child(m)
	var t := m.create_tween()
	t.tween_method(func(k: float) -> void: s.set_shader_parameter("t", k), 0.02, 1.0, dura)
	t.tween_callback(m.queue_free)


## Faíscas compridas que voam para `d` e quicam para o chão.
static func faiscas(pai: Node, p: Vector3, d: Vector3, cor: Color, n: int, vel: float, tam := 0.012, abre := 55.0) -> void:
	var g := Efeitos.particulas(p, _menos(n), 0.65, Vector2(tam, tam * 7.0), cor.lerp(Color.WHITE, 0.45), Color(cor, 0.0), vel, 0.06, 7.0, Vector3(0, -9.0, 0))
	var m: ParticleProcessMaterial = g.process_material
	m.direction = d
	m.spread = abre
	m.turbulence_enabled = false
	m.damping_min = 1.0
	m.damping_max = 4.0
	g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	((g.draw_pass_1 as QuadMesh).material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	Efeitos.uma_vez(pai, g, 1.0)


## Um golpe pegou: lascas de luz para trás, um clarão curto e o ar que treme.
static func faisca(pai: Node, p: Vector3, d: Vector3, cor: Color, forca: float, magia: float) -> void:
	var quente := cor if magia > 0.0 else Color(1.0, 0.86, 0.66)
	faiscas(pai, p, (d + Vector3.UP * 0.5).normalized(), quente, int((16 + 30 * magia) * forca), 4.0 + 5.0 * forca)
	clarao(pai, p, quente, (0.7 + 0.9 * magia) * forca, (0.8 + 3.5 * magia) * forca, 0.16 + 0.10 * magia)
	if forca > 0.85:
		ar(pai, p, 1.5 * forca, cor, 0.30, 0.35 + 0.65 * magia)


## Malha que acompanha o relevo em volta de `c`, com UV de -1 a 1.
static func tapete(mundo: World3D, c: Vector3, raio: float, partes := 14) -> ArrayMesh:
	var e := mundo.direct_space_state
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in partes + 1:
		for i in partes + 1:
			var q := Vector2(i, j) / partes * 2.0 - Vector2.ONE
			var p := c + Vector3(q.x, 0, q.y) * raio
			var h := e.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 1.6, 1))
			v.append(Vector3(q.x * raio, (h.position.y - c.y if h else 0.0) + 0.035, q.y * raio))
			u.append(q)
			if i < partes and j < partes:
				var k := j * (partes + 1) + i
				idx.append_array([k, k + 1, k + partes + 1, k + 1, k + partes + 2, k + partes + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Marca acesa no chão. Devolve a malha; o material tem `t`, `forca` e `aberto` para quem quiser segurar o selo aberto.
static func selo(pai: Node3D, c: Vector3, raio: float, cor: Color, simbolos: float, dura: float, forca := 1.0, segura := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/selo.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("runas", AneisMagia.RUNAS)
	s.set_shader_parameter("cor", cor)
	s.set_shader_parameter("simbolos", simbolos)
	s.set_shader_parameter("forca", forca)
	m.mesh = tapete(pai.get_world_3d(), c, raio)
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = c
	pai.add_child(m)
	if not segura:
		var t := m.create_tween()
		t.tween_method(func(k: float) -> void: s.set_shader_parameter("t", k), 0.0, 1.0, dura)
		t.tween_callback(m.queue_free)
	return m


## Poeira clara que se abre rente ao chão.
static func poeira(pai: Node, p: Vector3, raio: float, n: int, vel := 1.6) -> void:
	var g := Caminhante.fumaca(_menos(n), raio * 0.35)
	var m: ParticleProcessMaterial = g.process_material
	m.direction = Vector3.UP
	m.spread = 88.0
	m.initial_velocity_min = vel * 0.5
	m.initial_velocity_max = vel * 1.6
	m.damping_min = 1.6
	m.damping_max = 3.2
	m.scale_min = 0.8
	m.scale_max = 1.9
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	gr.colors = PackedColorArray([Color(0.15, 0.15, 0.16, 0.0), Color(0.15, 0.15, 0.16, 0.42), Color(0.18, 0.18, 0.20, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	((g.draw_pass_1 as QuadMesh).material as ShaderMaterial).set_shader_parameter("aceso", 0.0)
	g.lifetime = 1.5
	g.position = p + Vector3.UP * 0.15
	Efeitos.uma_vez(pai, g, 2.2)


## Pedra bruta: um dado de 20 lados amassado, igual para todas.
static func pedra() -> ArrayMesh:
	if _pedra:
		return _pedra
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 6
	e.rings = 3
	var a := e.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i: int in a[Mesh.ARRAY_INDEX]:
		var p := v[i]
		st.add_vertex(p * (0.72 + 0.34 * absf(sin(p.x * 7.0 + p.y * 3.0) * cos(p.z * 5.0 + p.y * 2.0))) * Vector3(1.0, 0.72, 0.86))
	st.generate_normals()
	_pedra = st.commit()
	return _pedra


static func material_pedra() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.115, 0.11)
	m.roughness = 0.95
	return m


## Pedras e torrões que pulam do chão.
static func torroes(pai: Node, p: Vector3, raio: float, n: int, vel: float) -> void:
	var g := Efeitos.particulas(p + Vector3.UP * 0.05, _menos(n), 1.3, Vector2.ONE, Color.WHITE, Color.WHITE, vel, raio * 0.5, 1.0, Vector3(0, -10.5, 0))
	var m: ParticleProcessMaterial = g.process_material
	m.turbulence_enabled = false
	m.color_ramp = null
	m.spread = 40.0
	m.scale_min = 0.018
	m.scale_max = 0.065
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.particle_flag_rotate_y = true
	var malha := pedra().duplicate() as ArrayMesh
	malha.surface_set_material(0, material_pedra())
	g.draw_pass_1 = malha
	Efeitos.uma_vez(pai, g, 1.6)


## Pancada no chão: onda de luz, rachaduras, poeira e pedra.
static func onda(pai: Node3D, p: Vector3, raio: float, cor: Color, magia: float, simbolos := 0.0) -> void:
	poeira(pai, p, raio, int(8 + raio * 6), 1.0 + raio * 0.6)
	torroes(pai, p, raio * 0.6, int(10 + raio * 9), 2.0 + raio * 0.7)
	if magia > 0.0:
		selo(pai, p, raio, cor, simbolos, 1.1 + 0.5 * simbolos, 1.0)
		clarao(pai, p + Vector3.UP * 0.35, cor, raio * 1.1, 2.0 + raio, 0.40)
		faiscas(pai, p + Vector3.UP * 0.1, Vector3.UP, cor, int(20 + raio * 16), 3.0 + raio * 1.6, 0.013, 75.0)
		ar(pai, p + Vector3.UP * 0.5, raio * 2.4, cor, 0.5)


## Colunas curtas de luz que rompem o chão num círculo.
static func pilares(pai: Node3D, c: Vector3, raio: float, cor: Color, quantos := 8) -> void:
	for i in quantos:
		var a := TAU * i / quantos + 0.3
		var p := c + Vector3(sin(a), 0, cos(a)) * raio * 0.72
		coluna(pai, p, 0.16, 2.2 + 0.7 * sin(i * 2.4), cor, 0.55, 0.03 * i)
		if i % 2 == 0:
			torroes(pai, p, 0.25, 9, 3.6)


static func coluna(pai: Node, p: Vector3, raio: float, alto: float, cor: Color, dura: float, espera := 0.0, corre := 1.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = raio * 0.8
	cil.bottom_radius = raio
	cil.height = alto
	cil.cap_top = false
	cil.cap_bottom = false
	cil.radial_segments = 20 if raio < 1.0 else 48
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/coluna.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("cor", cor)
	s.set_shader_parameter("corre", corre)
	s.set_shader_parameter("forca", 0.0)
	m.mesh = cil
	m.material_override = s
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = p + Vector3.UP * alto * 0.5
	pai.add_child(m)
	if dura > 0.0:
		var t := m.create_tween()
		t.tween_interval(maxf(0.001, espera))
		t.tween_method(func(k: float) -> void:
			var f := smoothstep(0.0, 0.12, k) * pow(1.0 - k, 1.5)
			s.set_shader_parameter("forca", 3.2 * f)
			m.scale = Vector3(1.0 - 0.6 * k, 0.4 + 0.6 * smoothstep(0.0, 0.2, k), 1.0 - 0.6 * k), 0.0, 1.0, dura)
		t.tween_callback(m.queue_free)
	return m


## O efeito próprio de cada golpe, acerte ou não. `tam` = quantas vezes maior que o do Lio (o gigante).
static func do_golpe(lio: PlayerController, g: Dictionary, frente: Vector3, cor: Color, magia: float, tam := 1.0) -> void:
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	match g.efeito:
		"onda":
			onda(pai, p + frente * (1.35 if g.raio < 2.5 else 0.7) * tam, g.raio * tam, cor, magia, 1.0 if tam > 1.0 else 0.0)
			Sons.tocar("chao_bate", p, -2.0 if g.raio * tam > 2.0 else -8.0, (1.0 if g.raio > 2.0 else 1.3) / sqrt(tam))
		"runas":
			onda(pai, p, g.raio * tam, cor, magia, 1.0)
			if magia > 0.0:
				pilares(pai, p, g.raio * tam, cor, 9 if not MateriaisCenario.leve else 5)
			Sons.tocar("chao_bate", p, 0.0, 0.85 / sqrt(tam))
			if magia > 0.0:
				Sons.tocar("selo", p, -3.0)
		"sobe":
			torroes(pai, p + frente * 1.2 * tam, 0.4 * tam, 16, 4.6)
			poeira(pai, p + frente * 1.1 * tam, 0.6 * tam, 7, 1.0)
			if magia > 0.0:
				faiscas(pai, p + frente * 1.2 * tam + Vector3.UP * 0.3, Vector3.UP, cor, 60, 9.0 * sqrt(tam), 0.014, 18.0)
				coluna(pai, p + frente * 1.3 * tam, 0.30 * tam, 3.0 * tam, cor, 0.5)
		"ponta":
			if magia > 0.0:
				var o := p + Vector3.UP * 1.15 * tam + frente * 1.5 * tam
				faiscas(pai, o, frente, cor, 34, 13.0, 0.011 * sqrt(tam), 9.0)
				clarao(pai, o + frente * 0.5, cor, 0.9 * tam, 2.4, 0.16)
		"palma":
			var o := p + Vector3.UP * 1.2 * tam + frente * 0.9 * tam
			var fogo := Efeitos.chamas(_menos(46), 0.55, Vector2(0.45, 0.80) * tam, 8.5 * sqrt(tam), 0.15 * tam, 0.36, Vector3(0, 1.5, 0))
			(fogo.process_material as ParticleProcessMaterial).direction = frente
			(fogo.process_material as ParticleProcessMaterial).spread = 24.0
			(fogo.process_material as ParticleProcessMaterial).damping_min = 8.0
			(fogo.process_material as ParticleProcessMaterial).damping_max = 12.0
			fogo.position = o
			Efeitos.uma_vez(pai, fogo, 1.0)
			faiscas(pai, o, frente, BolaFogo.COR, 60, 12.0, 0.013, 26.0)
			clarao(pai, o, BolaFogo.COR, 1.9 * tam, 7.0, 0.30)
			ar(pai, o + frente * 0.4, 2.8, BolaFogo.COR, 0.4)
		"":
			# até os cortes simples do gigante riscam o chão
			if tam > 1.0:
				onda(pai, p + frente * 1.75 * tam, 0.95 * tam, cor, magia)
				Sons.tocar("chao_bate", p, -8.0, 0.8)


## A esquiva deixa o chão riscado; com magia, fitas e brasas ficam no lugar de onde ele saiu.
static func esquiva(lio: PlayerController, cor: Color, magia: float) -> void:
	var pai := lio.get_parent()
	poeira(pai, lio.global_position, 0.5, 6, 0.9)
	if magia <= 0.0:
		return
	var b := Node3D.new()
	b.position.y = lio.escala
	b.scale = Vector3.ONE * lio.escala
	lio.add_child(b)
	var f := FitasLuz.new()
	f.montar(cor, 6, 0.014)
	f.comprimento = 0.15
	f.volta = 0.26
	f.saida = 0.30
	b.add_child(f)
	var brasas := Efeitos.particulas(Vector3.ZERO, _menos(50), 0.8, Vector2(0.016, 0.016), cor.lerp(Color.WHITE, 0.3), Color(cor, 0.0), 0.5, 0.35, 6.0, Vector3(0, 0.7, 0))
	brasas.local_coords = false
	brasas.preprocess = 0.0
	b.add_child(brasas)
	var t := b.create_tween()
	t.tween_method(func(k: float) -> void: f.forca = 1.5 * sin(PI * k), 0.05, 1.0, 0.75)
	t.parallel().tween_callback(func() -> void: brasas.emitting = false).set_delay(0.35)
	t.tween_interval(0.6)
	t.tween_callback(b.queue_free)
