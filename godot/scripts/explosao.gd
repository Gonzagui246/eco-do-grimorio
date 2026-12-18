# Magia em área: fere quem está no raio (mais no centro), empurra e mostra um anel que se abre pelo chão.
# A força do efeito vem de MagiaData.potencia_atual(): no começo é um anel fino e falho.
extends Node3D

var magia: MagiaData
var mundo: Node3D

func setup(pos: Vector3, m: MagiaData, w: Node3D) -> void:
	position = pos; magia = m; mundo = w

func _ready() -> void:
	var r := magia.raio_atual()
	var p := magia.potencia_atual()
	_efeito(r, p)
	_ferir(r)
	Som.em(self, magia.som_impacto, global_position, lerpf(-6.0, 2.0, p))
	await get_tree().create_timer(1.2, false).timeout
	queue_free()

func _ferir(r: float) -> void:
	var espaco := get_world_3d().direct_space_state
	for e in get_tree().get_nodes_in_group("inimigo"):
		var d: float = global_position.distance_to(e.global_position)
		if d > r + 0.5:
			continue
		# parede no meio protege o inimigo
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.3, 0), e.global_position + Vector3(0, 1.0, 0), 1)
		if not espaco.intersect_ray(q).is_empty():
			continue
		e.receber(Impacto.novo(magia.dano_atual() * lerpf(1.0, 0.6, clampf(d / r, 0.0, 1.0)), magia.postura, global_position, magia.empurrao, Impacto.Reacao.DERRUBA, "magia"))

func _efeito(r: float, p: float) -> void:
	var anel := MeshInstance3D.new()
	var t := TorusMesh.new(); t.inner_radius = 1.0 - lerpf(0.05, 0.22, p); t.outer_radius = 1.0; t.rings = 36; t.ring_segments = 6
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(magia.cor, lerpf(0.55, 1.0, p)); m.emission_enabled = true; m.emission = magia.cor; m.emission_energy_multiplier = lerpf(1.0, 3.5, p)
	t.material = m; anel.mesh = t; anel.position.y = 0.35; anel.scale = Vector3(0.3, 1.0, 0.3)
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(anel)
	var tw := create_tween().set_parallel()
	tw.tween_property(anel, "scale", Vector3(r, 1.0 + 2.0 * p, r), 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.45).set_delay(0.12)
	tw.tween_property(m, "emission_energy_multiplier", 0.0, 0.45).set_delay(0.12)
	var b := CPUParticles3D.new(); b.one_shot = true; b.explosiveness = 0.95; b.amount = int(lerpf(16, 60, p)); b.lifetime = 0.55
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; b.emission_sphere_radius = 0.5
	b.direction = Vector3.UP; b.spread = 85; b.initial_velocity_min = r * 0.9; b.initial_velocity_max = r * 1.9; b.gravity = Vector3(0, -5, 0)
	var q := QuadMesh.new(); q.size = Vector2.ONE * lerpf(0.16, 0.4, p); q.material = mundo._glow_mat(magia.cor, lerpf(2.0, 4.0, p))
	b.mesh = q; b.position.y = 0.6
	var cr := Curve.new(); cr.add_point(Vector2(0, 1)); cr.add_point(Vector2(1, 0)); b.scale_amount_curve = cr
	add_child(b); b.emitting = true
	if p > 0.45:     # luz de verdade só quando a magia já é forte (cara no gráfico integrado)
		var l := OmniLight3D.new(); l.light_color = magia.cor; l.light_energy = 5.0 * p; l.omni_range = r * 1.6; l.position.y = 1.2
		add_child(l)
		tw.tween_property(l, "light_energy", 0.0, 0.5)
