# Pip, o espírito-lanterna: flutua perto do Lio e, quando ele anda, vai à frente pela trilha até o objetivo.
extends Node3D

var world: Node3D
var light: OmniLight3D
var t := 0.0
var path: Array = []

func _ready() -> void:
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = 0.08; sm.height = 0.16
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.6, 2.2, 2.6)
	sm.material = m; core.mesh = sm; add_child(core)
	var halo := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.42, 0.42)
	q.material = world._glow_mat(Color(0.45, 0.8, 1.0), 1.6); halo.mesh = q; add_child(halo)
	light = OmniLight3D.new(); light.light_color = Color(0.5, 0.82, 1.0); light.light_energy = 1.4; light.omni_range = 4.5
	add_child(light)
	var tr := CPUParticles3D.new(); tr.amount = 30; tr.lifetime = 0.8; tr.local_coords = false
	tr.spread = 180; tr.initial_velocity_min = 0.05; tr.initial_velocity_max = 0.3; tr.gravity = Vector3(0, -0.3, 0)
	var q2 := QuadMesh.new(); q2.size = Vector2(0.07, 0.07); q2.material = world._glow_mat(Color(0.6, 0.9, 1.0), 3.0)
	tr.mesh = q2
	var cr := Curve.new(); cr.add_point(Vector2(0, 1)); cr.add_point(Vector2(1, 0)); tr.scale_amount_curve = cr
	add_child(tr)
	path = world.paths[0].pts

func _target_point(p: Vector3) -> Vector3:
	# ponto da trilha principal um pouco à frente do Lio (rumo a Brumafolha)
	var best := 0
	var bd := 1e9
	for i in path.size():
		var d: float = Vector2(p.x, p.z).distance_to(path[i])
		if d < bd:
			bd = d; best = i
	var nxt: Vector2 = path[min(best + 1, path.size() - 1)]
	return Vector3(nxt.x, 0, nxt.y)

func _process(dt: float) -> void:
	t += dt
	var pl: Node3D = Game.player
	if not pl:
		return
	var pp := pl.global_position
	var goal: Vector3
	var moving: bool = Vector2(pl.velocity.x, pl.velocity.z).length() > 1.0
	if pl.state in ["cast", "golpe", "final"] or world.arena:
		# na luta, Pip espera do lado esquerdo, fora do caminho
		goal = pp - Basis(Vector3.UP, pl.camera.yaw).x * 1.6 + Vector3(0, 1.9, 0) + pl.camera.frente() * 0.8
	elif moving and not Game.quest("acordar").feito:
		var tp := _target_point(pp)
		var d := tp - pp; d.y = 0
		goal = pp + d.normalized() * 4.5 + Vector3(0, 2.4, 0)
	else:
		goal = pp + Vector3(cos(t * 0.7) * 1.2, 2.3 + sin(t * 1.3) * 0.2, sin(t * 0.7) * 1.2)
	goal.y = maxf(goal.y, world.hget(goal.x, goal.z) + 1.4)
	global_position = global_position.lerp(goal + Vector3(0, sin(t * 3.0) * 0.12, 0), minf(1.0, dt * 2.5))
	light.light_energy = 1.3 + 0.25 * sin(t * 5.0)
