# Gosma do Musgo (e a corrompida): pula atrás do Lio, avisa o golpe com um círculo laranja e esmaga em área.
extends InimigoBase

var body: Node3D
var mats: Array = []
var ring: MeshInstance3D
var flash := 0.0
var fase := 0.0
var esmagou := false

func _montar() -> void:
	body = Node3D.new(); add_child(body)
	var c := dados.cor
	# corpo gelatinoso + miolo + olhos + folhinha na cabeça
	_part(_sphere(0.75, 1.15), Vector3(0, 0.55, 0), c, 0.03)
	_part(_sphere(0.36, 0.5), Vector3(0, 0.45, 0.05), c.lightened(0.35), 0.0)
	for s in [-1, 1]:
		_part(_sphere(0.16, 0.28), Vector3(s * 0.24, 0.78, -0.58), Color(1, 1, 1), 0.012)
		_part(_sphere(0.08, 0.15), Vector3(s * 0.24, 0.78, -0.7), Color(0.08, 0.05, 0.1), 0.0)
	var leaf := _part(_sphere(0.22, 0.1), Vector3(0.1, 1.15, 0), Color(0.35, 0.7, 0.25) if dados.id == "gosma" else Color(0.9, 0.4, 1.0), 0.01)
	leaf.rotation.z = 0.5
	# círculo de aviso, do tamanho real do golpe
	ring = MeshInstance3D.new()
	var cy := CylinderMesh.new(); cy.top_radius = dados.raio_golpe; cy.bottom_radius = dados.raio_golpe; cy.height = 0.04; cy.radial_segments = 32
	var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(1, 0.5, 0.1, 0.35)
	rm.emission_enabled = true; rm.emission = Color(1, 0.45, 0.1); rm.emission_energy_multiplier = 1.5
	cy.material = rm; ring.mesh = cy; ring.visible = false; ring.position.y = 0.08
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	fase = randf() * TAU

func _sphere(r: float, h: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = h; s.radial_segments = 18 if r > 0.5 else 10; s.rings = 10 if r > 0.5 else 6
	return s

func _part(mesh: Mesh, p: Vector3, c: Color, ow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.position = p
	var m := ShaderMaterial.new(); m.shader = Game.TOON
	m.set_shader_parameter("albedo", c); m.set_shader_parameter("vcol", 0.0); m.set_shader_parameter("rim_strength", 0.6)
	if ow > 0.0:
		var o := ShaderMaterial.new(); o.shader = Game.OUTLINE; o.set_shader_parameter("width", ow)
		o.set_shader_parameter("color", c.darkened(0.8))
		m.next_pass = o
	mi.material_override = m
	mats.append(m)
	mi.visibility_range_end = 50.0
	if body.get_child_count() > 0:      # só o corpo faz sombra
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	return mi

# aviso (incha e o círculo cresce) -> pulo -> esmaga
func _atacar(_dt: float) -> void:
	var a := dados.aviso
	if t <= a:
		ring.visible = true
		var k := lerpf(0.2, 1.0, t / a)
		ring.scale = Vector3(k, 1, k)
		body.scale = Vector3(1.0 + t * 0.35, 1.0 - t * 0.35, 1.0 + t * 0.35)
		esmagou = false
	elif t <= a + 0.35:
		body.position.y = sin((t - a) / 0.35 * PI) * 1.4
		body.scale = Vector3(0.85, 1.25, 0.85)
	elif not esmagou:
		esmagou = true
		ring.visible = false
		body.position.y = 0; body.scale = Vector3.ONE
		Som.em(self, "gosma_golpe", global_position, -2.0)
		_dust()
		# pular na hora certa também escapa do golpe
		if dist < dados.raio_golpe and Game.player.global_position.y - global_position.y < 0.9:
			Game.player.hurt(dados.dano, global_position)
		cool = dados.recarga
		mudar("chase")

func _animar(dt: float, vel: Vector3) -> void:
	if flash > 0.0:
		flash = maxf(0.0, flash - dt * 5.0)
		for m in mats:
			m.set_shader_parameter("hit_flash", flash)
	if state == "ataque":
		if rumo != Vector3.ZERO:
			_virar(rumo, dt * 8.0)
		return
	ring.visible = false
	fase += dt * (12.0 if vel != Vector3.ZERO else 3.0)
	var q := 0.08 if vel != Vector3.ZERO else 0.04
	if state == "hurt":
		q = 0.22
	body.position.y = absf(sin(fase * 0.5)) * (0.35 if vel != Vector3.ZERO else 0.0)
	body.scale = Vector3(1.0 + q * cos(fase), 1.0 - q * cos(fase), 1.0 + q * cos(fase))
	if vel.length() > 0.1:
		_virar(vel, dt * 6.0)

func _virar(d: Vector3, k: float) -> void:
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-d.x, -d.z), minf(1.0, k))

func _piscar() -> void:
	flash = 1.0

func _burst(n: int, cor: Color, e: float, tam: float, vel: float, y: float) -> void:
	var b := CPUParticles3D.new(); b.one_shot = true; b.amount = n; b.lifetime = 0.6; b.explosiveness = 1.0
	b.direction = Vector3.UP; b.spread = 85; b.initial_velocity_min = vel * 0.5; b.initial_velocity_max = vel; b.gravity = Vector3(0, -9, 0)
	var q := QuadMesh.new(); q.size = Vector2(tam, tam); q.material = world._glow_mat(cor, e)
	b.mesh = q; b.position.y = y
	b.finished.connect(b.queue_free)
	add_child(b); b.emitting = true

func _dust() -> void:
	_burst(20, Color(0.9, 0.8, 0.6), 0.6, 0.4, 4.0, 0.2)

func _ao_morrer() -> void:
	ring.visible = false
	Som.em(self, "gosma_morte", global_position)
	_burst(30, dados.cor.lightened(0.3), 2.0, 0.3, 6.0, 0.6)
	create_tween().tween_property(body, "scale", Vector3(1.6, 0.05, 1.6), 0.25)
