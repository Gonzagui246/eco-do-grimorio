# Gosma do Musgo (e a versão corrompida): pula atrás do Lio, avisa o golpe com um círculo laranja e esmaga em área.
extends CharacterBody3D

var kind := "gosma"
var hp := 32.0
var hp_max := 32.0
var dmg := 6.0
var home := Vector3.ZERO
var world: Node3D
var body: Node3D
var mats: Array = []
var ring: MeshInstance3D
var state := "idle"
var t := 0.0
var cool := 1.0
var flash := 0.0
var knock := Vector3.ZERO
var wander := Vector3.ZERO
var base_col := Color(0.45, 0.82, 0.3)

func setup(k: String, pos: Vector3, w: Node3D) -> void:
	kind = k; home = pos; position = pos; world = w
	if k == "gosma_roxa":
		hp_max = 55.0; dmg = 9.0; base_col = Color(0.62, 0.3, 0.85)
	hp = hp_max

func _ready() -> void:
	add_to_group("inimigo")
	collision_layer = 4
	collision_mask = 1 | 2
	var cs := CollisionShape3D.new(); var sp := SphereShape3D.new(); sp.radius = 0.7
	cs.shape = sp; cs.position.y = 0.7; add_child(cs)
	body = Node3D.new(); add_child(body)
	# corpo gelatinoso + miolo + olhos + folhinha na cabeça
	_part(_sphere(0.75, 1.15), Vector3(0, 0.55, 0), base_col, 0.03)
	_part(_sphere(0.36, 0.5), Vector3(0, 0.45, 0.05), base_col.lightened(0.35), 0.0)
	for s in [-1, 1]:
		_part(_sphere(0.16, 0.28), Vector3(s * 0.24, 0.78, -0.58), Color(1, 1, 1), 0.012)
		_part(_sphere(0.08, 0.15), Vector3(s * 0.24, 0.78, -0.7), Color(0.08, 0.05, 0.1), 0.0)
	var leaf := _part(_sphere(0.22, 0.1), Vector3(0.1, 1.15, 0), Color(0.35, 0.7, 0.25) if kind == "gosma" else Color(0.9, 0.4, 1.0), 0.01)
	leaf.rotation.z = 0.5
	# círculo de aviso
	ring = MeshInstance3D.new()
	var cy := CylinderMesh.new(); cy.top_radius = 2.6; cy.bottom_radius = 2.6; cy.height = 0.04; cy.radial_segments = 32
	var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(1, 0.5, 0.1, 0.35)
	rm.emission_enabled = true; rm.emission = Color(1, 0.45, 0.1); rm.emission_energy_multiplier = 1.5
	cy.material = rm; ring.mesh = cy; ring.visible = false; ring.position.y = 0.08
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	wander = home

func _sphere(r: float, h: float) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = h; s.radial_segments = 20; s.rings = 12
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
	body.add_child(mi)
	return mi

func _physics_process(dt: float) -> void:
	if Game.shot_mode:
		return
	t += dt
	cool = maxf(0.0, cool - dt)
	flash = maxf(0.0, flash - dt * 5.0)
	for m in mats:
		m.set_shader_parameter("hit_flash", flash)
	var pl: Node3D = Game.player
	var to := Vector3.ZERO
	var d := 999.0
	if pl and pl.state != "dead":
		to = pl.global_position - global_position; to.y = 0; d = to.length()
	var hv := Vector3.ZERO
	var bounce := 0.0
	match state:
		"idle":
			if global_position.distance_to(wander) < 1.0 or randf() < 0.003:
				wander = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			var w := wander - global_position; w.y = 0
			hv = w.normalized() * 1.0 if w.length() > 0.5 else Vector3.ZERO
			bounce = 0.5
			if d < 13.0:
				state = "chase"
		"chase":
			hv = to.normalized() * 2.6
			bounce = 1.0
			if d > 20.0:
				state = "idle"
			elif d < 2.6 and cool <= 0.0:
				state = "windup"; t = 0.0; ring.visible = true; ring.scale = Vector3(0.2, 1, 0.2)
		"windup":
			ring.scale = Vector3.ONE * lerpf(0.2, 1.0, minf(1.0, t / 0.75))
			body.scale = Vector3(1.0 + t * 0.35, 1.0 - t * 0.35, 1.0 + t * 0.35)
			if t > 0.8:
				state = "slam"; t = 0.0
		"slam":
			body.position.y = sin(minf(1.0, t / 0.35) * PI) * 1.4
			body.scale = Vector3(0.85, 1.25, 0.85)
			if t > 0.35:
				ring.visible = false
				body.position.y = 0; body.scale = Vector3.ONE
				if d < 2.8 and pl:
					pl.hurt(dmg, global_position)
				_dust()
				state = "chase"; cool = 1.8
		"dead":
			return
	if state in ["idle", "chase"]:
		var ph := t * 6.0
		body.position.y = absf(sin(ph)) * 0.35 * bounce
		body.scale = Vector3(1.0 + 0.08 * cos(ph * 2.0), 1.0 - 0.08 * cos(ph * 2.0), 1.0 + 0.08 * cos(ph * 2.0))
	if hv.length() > 0.1:
		var a := atan2(-hv.x, -hv.z)
		body.rotation.y = lerp_angle(body.rotation.y, a, minf(1.0, dt * 6.0))
	elif state == "windup" and d < 99.0:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-to.x, -to.z), minf(1.0, dt * 8.0))
	knock = knock.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
	velocity.x = hv.x + knock.x; velocity.z = hv.z + knock.z
	velocity.y = -1.0 if is_on_floor() else velocity.y - 20.0 * dt
	move_and_slide()

func hurt(v: float, from: Vector3, force := 3.0) -> void:
	if state == "dead":
		return
	hp -= v
	flash = 1.0
	var p := global_position - from; p.y = 0
	knock = p.normalized() * force
	if state == "idle":
		state = "chase"
	if hp <= 0.0:
		_die()

func _dust() -> void:
	var b := CPUParticles3D.new(); b.one_shot = true; b.amount = 20; b.lifetime = 0.6; b.explosiveness = 1.0
	b.direction = Vector3.UP; b.spread = 80; b.initial_velocity_min = 2; b.initial_velocity_max = 4; b.gravity = Vector3(0, -6, 0)
	var q := QuadMesh.new(); q.size = Vector2(0.4, 0.4); q.material = world._glow_mat(Color(0.9, 0.8, 0.6), 0.6)
	b.mesh = q; b.position.y = 0.2
	add_child(b); b.emitting = true

func _die() -> void:
	state = "dead"
	ring.visible = false
	collision_layer = 0
	Game.kill(kind)
	Game.add_item("seiva_roxa" if kind == "gosma_roxa" else "seiva")
	var n := 3 if kind == "gosma" else 5
	get_parent().spawn_orbs(global_position + Vector3(0, 0.8, 0), n, randf() < 0.4)
	var b := CPUParticles3D.new(); b.one_shot = true; b.amount = 30; b.lifetime = 0.7; b.explosiveness = 1.0
	b.spread = 180; b.initial_velocity_min = 3; b.initial_velocity_max = 6; b.gravity = Vector3(0, -12, 0)
	var q := QuadMesh.new(); q.size = Vector2(0.3, 0.3); q.material = world._glow_mat(base_col.lightened(0.3), 2.0)
	b.mesh = q; b.position.y = 0.6
	add_child(b); b.emitting = true
	var tw := create_tween(); tw.tween_property(body, "scale", Vector3(1.6, 0.05, 1.6), 0.25)
	await get_tree().create_timer(1.0).timeout
	queue_free()
