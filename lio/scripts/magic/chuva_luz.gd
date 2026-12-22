## Chuva de luz, a magia do gigante: lanças de luz caem sobre cada criatura à vista e no chão em volta, uma atrás da outra.
class_name ChuvaLuz
extends Node3D

const LONGE := 18.0
const DANO := 46
const RAIO := 1.9
const QUEDA := 0.20                     ## segundos do céu ao chão
const ALTO := 13.0

static var _malha: CylinderMesh

var lio: PlayerController
var _fila: Array[Array] = []            ## [instante, alvo ou null, ponto]
var _t := 0.0
var _n := 0


static func cair(l: PlayerController) -> void:
	var c := ChuvaLuz.new()
	c.lio = l
	l.get_parent().add_child(c)


func _ready() -> void:
	var o := lio.global_position
	var alvos := get_tree().get_nodes_in_group("alvo").filter(func(a: Node3D) -> bool:
		return a.is_in_group("criatura") and a.global_position.distance_to(o) < LONGE)
	alvos.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(o) < b.global_position.distance_squared_to(o))
	var quando := 0.0
	for volta in 2:
		for a: Node3D in alvos:
			_fila.append([quando, a, Vector3.ZERO])
			quando += 0.11
	for i in (9 if not MateriaisCenario.leve else 4):
		var a := lio.rumo + (i % 2 * 2 - 1) * (0.25 + 0.33 * i)
		_fila.append([0.06 + 0.10 * i, null, o + Vector3(sin(a), 0, cos(a)) * (4.0 + fmod(i * 2.7, 5.0))])
	EfeitosGolpe.selo(lio.get_parent(), o, 5.0, EspecialLuz.COR, 1.0, 1.6)
	Sons.tocar("luz_surge", o, 1.0, 1.1)


func _physics_process(dt: float) -> void:
	_t += dt
	for f in _fila.duplicate():
		if _t >= f[0]:
			_fila.erase(f)
			_lanca(f[1], f[2])
	if _fila.is_empty() and _t > 3.0:
		queue_free()


func _lanca(alvo: Variant, p: Vector3) -> void:
	if is_instance_valid(alvo):
		p = alvo.global_position
	else:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 3.0, 1))
		if h:
			p = h.position
	if not _malha:
		_malha = CylinderMesh.new()
		_malha.top_radius = 0.10
		_malha.bottom_radius = 0.0
		_malha.height = 3.0
		_malha.radial_segments = 6
		_malha.rings = 1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.disable_fog = true
		mat.albedo_color = Color(2.6, 1.75, 0.55)
		_malha.material = mat
	var m := MeshInstance3D.new()
	m.mesh = _malha
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(m)
	var tomba := Vector3(sin(_n * 2.1), 0, cos(_n * 1.7)) * 0.16
	_n += 1
	m.global_position = p + Vector3.UP * ALTO + tomba * ALTO
	m.global_basis = Basis(Quaternion(Vector3.UP, (Vector3.UP + tomba).normalized()))
	var t := m.create_tween()
	t.tween_property(m, "global_position", p + (Vector3.UP + tomba) * 1.2, QUEDA).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(_bate.bind(p))
	t.tween_interval(0.55)
	t.tween_property(m, "scale", Vector3(0.01, 1.0, 0.01), 0.35)
	t.tween_callback(m.queue_free)


func _bate(p: Vector3) -> void:
	var pai: Node3D = lio.get_parent()
	EfeitosGolpe.coluna(pai, p, 0.20, 9.0, EspecialLuz.COR, 0.5)
	EfeitosGolpe.onda(pai, p, RAIO * 0.85, EspecialLuz.COR, 1.0)
	Sons.tocar("chao_bate", p, -5.0, randf_range(1.1, 1.4))
	lio.camera.tremer(0.022)
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - p
		if Vector2(v.x, v.z).length() < RAIO and absf(v.y) < 3.0:
			a.levar_golpe("voz", p + Vector3(0.01, 0, 0), DANO, {"postura": 1.4, "poder": "luz"})
