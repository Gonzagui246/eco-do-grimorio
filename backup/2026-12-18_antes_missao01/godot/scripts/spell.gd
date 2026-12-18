# Projétil de feitiço: voa reto (pode errar), deixa rastro, explode com luz e faíscas.
extends Node3D

var dir := Vector3.FORWARD
var speed := 24.0
var life := 1.4
var color := Color(1, 0.55, 0.2)
var dmg := 10.0
var world: Node3D
var light: OmniLight3D
var done := false

func setup(from: Vector3, d: Vector3, c: Color, damage: float, w: Node3D) -> void:
	position = from; dir = d; color = c; dmg = damage; world = w

func _ready() -> void:
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.16; sm.height = 0.32; sm.radial_segments = 10; sm.rings = 6
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color.lightened(0.5); m.emission_enabled = true; m.emission = color; m.emission_energy_multiplier = 4.0
	sm.material = m; core.mesh = sm; add_child(core)
	light = OmniLight3D.new(); light.light_color = color; light.light_energy = 2.2; light.omni_range = 5.0
	add_child(light)
	var tr := CPUParticles3D.new(); tr.amount = 40; tr.lifetime = 0.45; tr.local_coords = false
	tr.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; tr.emission_sphere_radius = 0.1
	tr.spread = 180; tr.initial_velocity_min = 0.2; tr.initial_velocity_max = 0.8; tr.gravity = Vector3(0, 1.2, 0)
	var q := QuadMesh.new(); q.size = Vector2(0.3, 0.3); q.material = world._glow_mat(color, 3.5)
	tr.mesh = q
	var cr := Curve.new(); cr.add_point(Vector2(0, 1)); cr.add_point(Vector2(1, 0)); tr.scale_amount_curve = cr
	add_child(tr)

func _physics_process(dt: float) -> void:
	if done:
		return
	life -= dt
	var to := position + dir * speed * dt
	var q := PhysicsRayQueryParameters3D.create(position, to, 1 | 4)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		var col: Object = hit.collider
		if col.is_in_group("inimigo"):
			col.hurt(dmg, position - dir, 4.0)
			if Game.skills.foco.nivel > 0:
				Game.add_mana(Game.skills.foco.nivel * 1.0)
		elif col.has_meta("estela"):
			world.estela_hit(col.get_meta("estela"))
		_explode(hit.position)
		return
	position = to
	if life <= 0.0:
		_explode(position)

func _explode(p: Vector3) -> void:
	done = true
	position = p
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
		if c is CPUParticles3D:
			c.emitting = false
	var b := CPUParticles3D.new(); b.one_shot = true; b.amount = 28; b.lifetime = 0.6; b.explosiveness = 1.0
	b.spread = 180; b.initial_velocity_min = 3.0; b.initial_velocity_max = 7.0; b.gravity = Vector3(0, -9, 0)
	var q := QuadMesh.new(); q.size = Vector2(0.2, 0.2); q.material = world._glow_mat(color, 4.0)
	b.mesh = q
	var cr := Curve.new(); cr.add_point(Vector2(0, 1)); cr.add_point(Vector2(1, 0)); b.scale_amount_curve = cr
	add_child(b); b.emitting = true
	light.light_energy = 5.0; light.omni_range = 7.0
	var tw := create_tween(); tw.tween_property(light, "light_energy", 0.0, 0.35)
	await get_tree().create_timer(0.8).timeout
	queue_free()
