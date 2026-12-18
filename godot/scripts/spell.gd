# Projétil de magia: voa reto, para no primeiro obstáculo e fere o inimigo que acertar.
# O tamanho, o brilho e o rastro vêm de MagiaData.potencia_atual(): no começo é só uma fagulha que falha.
extends Node3D

var dir := Vector3.FORWARD
var magia: MagiaData
var world: Node3D
var andou := 0.0
var done := false
var t := 0.0
var nucleo: MeshInstance3D
var light: OmniLight3D
var pot := 0.2

func setup(from: Vector3, d: Vector3, m: MagiaData, w: Node3D) -> void:
	position = from; dir = d; magia = m; world = w; pot = m.potencia_atual()

func _ready() -> void:
	nucleo = MeshInstance3D.new()
	var r := lerpf(0.055, 0.18, pot)
	var sm := SphereMesh.new(); sm.radius = r; sm.height = r * 2.0; sm.radial_segments = 10; sm.rings = 6
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = magia.cor.lightened(0.5); m.emission_enabled = true; m.emission = magia.cor; m.emission_energy_multiplier = lerpf(1.5, 4.5, pot)
	sm.material = m; nucleo.mesh = sm; add_child(nucleo)
	if pot > 0.45:
		light = OmniLight3D.new(); light.light_color = magia.cor; light.light_energy = 2.4 * pot; light.omni_range = 5.0
		add_child(light)
	var tr := CPUParticles3D.new(); tr.amount = int(lerpf(12, 44, pot)); tr.lifetime = lerpf(0.28, 0.5, pot); tr.local_coords = false
	tr.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; tr.emission_sphere_radius = 0.06
	tr.spread = 180; tr.initial_velocity_min = 0.2; tr.initial_velocity_max = 0.8; tr.gravity = Vector3(0, 1.2, 0)
	var q := QuadMesh.new(); q.size = Vector2.ONE * lerpf(0.13, 0.36, pot); q.material = world._glow_mat(magia.cor, lerpf(1.6, 3.8, pot))
	tr.mesh = q; tr.scale_amount_curve = _some()
	add_child(tr)

func _some() -> Curve:
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
	return c

func _physics_process(dt: float) -> void:
	if done:
		return
	t += dt
	var passo := minf(magia.velocidade * dt, magia.alcance - andou)
	var to := position + dir * passo
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(position, to, 1 | 4))
	if hit:
		_acertar(hit.collider)
		_explode(hit.position, true)
		return
	position = to
	andou += passo
	# magia fraca treme e pisca (só o visual; a trajetória é reta)
	var fr := 1.0 - pot
	nucleo.position = Vector3(sin(t * 31.0), cos(t * 23.0), 0) * 0.05 * fr
	nucleo.scale = Vector3.ONE * (1.0 + 0.45 * fr * sin(t * 47.0))
	if andou >= magia.alcance - 0.01:
		_explode(position, false)

func _acertar(col: Object) -> void:
	if col.is_in_group("inimigo"):
		col.receber(Impacto.novo(magia.dano_atual(), magia.postura, position - dir, magia.empurrao, Impacto.Reacao.LEVE, "magia"))
		if Game.skills.foco.nivel > 0:
			Game.add_mana(Game.skills.foco.nivel * 1.0)
	elif col.has_meta("estela"):
		world.estela_hit(col.get_meta("estela"), magia.elemento)

func _explode(p: Vector3, bateu: bool) -> void:
	done = true
	position = p
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
		if c is CPUParticles3D:
			c.emitting = false
	if bateu:
		Som.em(self, magia.som_impacto, p, lerpf(-9.0, -1.0, pot))
	var b := CPUParticles3D.new(); b.one_shot = true; b.amount = int(lerpf(8, 34, pot)) if bateu else 5; b.lifetime = 0.5; b.explosiveness = 1.0
	b.spread = 180; b.initial_velocity_min = lerpf(1.2, 3.0, pot); b.initial_velocity_max = lerpf(2.6, 7.0, pot); b.gravity = Vector3(0, -7, 0)
	var q := QuadMesh.new(); q.size = Vector2.ONE * lerpf(0.11, 0.24, pot); q.material = world._glow_mat(magia.cor, 3.0)
	b.mesh = q; b.scale_amount_curve = _some()
	add_child(b); b.emitting = true
	if light:
		light.light_energy = 5.0 * pot; light.omni_range = 7.0
		create_tween().tween_property(light, "light_energy", 0.0, 0.35)
	await get_tree().create_timer(0.8, false).timeout
	queue_free()
