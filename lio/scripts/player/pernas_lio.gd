## O que a animação gravada não sabe: para onde as pernas vão quando o tronco encara outra coisa, a altura do chão embaixo de cada pé
## e o tranco de um golpe no corpo.
class_name PernasLio
extends SkeletonModifier3D

const VIRA := 1.45                      ## quanto o quadril gira em relação ao tronco, em radianos
const SOBE := 0.36                      ## até onde um pé se acerta para cima ou para baixo, em metros
const MOLA := 170.0
const AMORTECE := 15.0

var lio: PlayerController
var de_costas := false                  ## andando para trás: as pernas fazem a passada de recuo
var _quadril := 0.0
var _peso := 0.0                        ## 1 = os pés procuram o chão
var _baixa := 0.0
var _pes := {"Left": {"chao": 0.0, "agora": 0.0, "normal": Vector3.UP, "inclina": Vector3.UP}, "Right": {"chao": 0.0, "agora": 0.0, "normal": Vector3.UP, "inclina": Vector3.UP}}
var _osso := {}
var _tranco := Vector2.ZERO             ## [à frente, de lado], em radianos
var _tranco_v := Vector2.ZERO


## Um golpe chegou de um lado: o tronco cede e volta. `d` = para onde ele empurra, no mundo.
func abalar(d: Vector3, forca: float) -> void:
	var l := Basis(Vector3.UP, lio.rumo).inverse() * d
	_tranco_v += Vector2(l.z, -l.x) * forca


func _i(nome: String) -> int:
	if not _osso.has(nome):
		_osso[nome] = get_skeleton().find_bone(nome)
	return _osso[nome]


func _physics_process(dt: float) -> void:
	if not lio:
		return
	# quadril: em foco o tronco olha para o alvo e as pernas seguem o caminho
	var quer := 0.0
	var v := lio.velocidade_plana()
	if lio.estados.livre() and lio.em_foco() and v > 0.25 and not lio.agachado:
		var l := Basis(Vector3.UP, lio.rumo).inverse() * lio.velocity
		var a := atan2(l.x, l.z)
		if absf(a) > (1.35 if de_costas else 1.92):
			de_costas = true
			a = wrapf(a + PI, -PI, PI)
		else:
			de_costas = false
		quer = clampf(a, -VIRA, VIRA)
	elif v < 0.25 or not lio.em_foco():
		de_costas = false
	_quadril = lerpf(_quadril, quer, 1.0 - exp(-11.0 * dt))
	# chão embaixo de cada pé
	var e := get_skeleton()
	var piso := lio.global_position.y
	var espaco := lio.get_world_3d().direct_space_state
	var pode := lio.is_on_floor() and lio.escala < 1.1 and lio.animador.machado < 0.3 and not lio.estados.atual in [PlayerStateMachine.State.DODGE, PlayerStateMachine.State.DEAD]
	_peso = move_toward(_peso, 1.0 if pode else 0.0, dt * 6.0)
	for lado: String in _pes:
		var f: Dictionary = _pes[lado]
		if pode:
			var p := e.global_transform * e.get_bone_global_pose(_i(lado + "Foot")).origin
			var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, piso + 0.55, p.z), Vector3(p.x, piso - 0.55, p.z), 1, [lio.get_rid()])
			var h := espaco.intersect_ray(r)
			if h and h.normal.y > 0.6:
				f.chao = clampf(h.position.y - piso, -SOBE, SOBE)
				f.normal = h.normal
			else:
				f.chao = 0.0
				f.normal = Vector3.UP
		f.agora = lerpf(f.agora, f.chao, 1.0 - exp(-16.0 * dt))
		f.inclina = (f.inclina as Vector3).lerp(f.normal, 1.0 - exp(-12.0 * dt)).normalized()
	_baixa = lerpf(_baixa, minf(0.0, minf(_pes.Left.agora, _pes.Right.agora)), 1.0 - exp(-14.0 * dt))
	# mola do tranco
	_tranco_v += (-_tranco * MOLA - _tranco_v * AMORTECE) * dt
	_tranco += _tranco_v * dt
	_tranco = _tranco.limit_length(0.6)


func _process_modification() -> void:
	if not lio:
		return
	var e := get_skeleton()
	if absf(_quadril) > 0.004:
		_gira(e, "Hips", Basis(Vector3.UP, _quadril))
		_gira(e, "Spine", Basis(Vector3.UP, -_quadril * 0.55))
		_gira(e, "Chest", Basis(Vector3.UP, -_quadril * 0.45))
	if _tranco.length() > 0.003:
		var b := Basis(Vector3.RIGHT, _tranco.x) * Basis(Vector3.BACK, _tranco.y)
		_gira(e, "Spine", Basis.IDENTITY.slerp(b.orthonormalized(), 0.55))
		_gira(e, "UpperChest", Basis.IDENTITY.slerp(b.orthonormalized(), 0.45))
		_gira(e, "Head", Basis.IDENTITY.slerp(b.orthonormalized().inverse(), 0.35))
	if _peso > 0.01 and (absf(_pes.Left.agora) > 0.006 or absf(_pes.Right.agora) > 0.006):
		_assenta(e)


func _gira(e: Skeleton3D, osso: String, b: Basis) -> void:
	var t := e.get_bone_global_pose(_i(osso))
	t.basis = b * t.basis
	e.set_bone_global_pose(_i(osso), t)


## Abaixa o quadril até o pé mais baixo alcançar o chão e dobra cada perna até o lugar dela.
func _assenta(e: Skeleton3D) -> void:
	var alvo := {}
	for lado: String in _pes:
		var t := e.get_bone_global_pose(_i(lado + "Foot"))
		t.origin.y += _pes[lado].agora * _peso
		var n: Vector3 = Basis(Vector3.UP, lio.rumo).inverse() * (_pes[lado].inclina as Vector3)
		var solto := smoothstep(0.24, 0.12, e.get_bone_global_pose(_i(lado + "Foot")).origin.y)       # pé no ar não se inclina
		t.basis = Basis(Quaternion(Vector3.UP, Vector3.UP.lerp(n, 0.85 * _peso * solto).normalized())) * t.basis
		alvo[lado] = t
	var q := e.get_bone_global_pose(_i("Hips"))
	q.origin.y += _baixa * _peso
	e.set_bone_global_pose(_i("Hips"), q)
	for lado: String in _pes:
		_perna(e, lado, alvo[lado])


func _perna(e: Skeleton3D, lado: String, alvo: Transform3D) -> void:
	var coxa := _i(lado + "UpperLeg")
	var canela := _i(lado + "LowerLeg")
	var pe := _i(lado + "Foot")
	var a := e.get_bone_global_pose(coxa)
	var b := e.get_bone_global_pose(canela)
	var c := e.get_bone_global_pose(pe)
	var la := a.origin.distance_to(b.origin)
	var lb := b.origin.distance_to(c.origin)
	var ate := alvo.origin - a.origin
	var d := clampf(ate.length(), absf(la - lb) + 0.02, (la + lb) * 0.998)
	var dir := ate.normalized()
	var dobra := (b.origin - a.origin) - dir * (b.origin - a.origin).dot(dir)
	if dobra.length() < 0.012:
		dobra = Vector3.BACK - dir * Vector3.BACK.dot(dir)      # joelho para a frente do corpo
	dobra = dobra.normalized()
	var co := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var joelho := a.origin + dir * la * co + dobra * la * sqrt(1.0 - co * co)
	a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (joelho - a.origin).normalized())) * a.basis
	e.set_bone_global_pose(coxa, a)
	b = e.get_bone_global_pose(canela)
	c = e.get_bone_global_pose(pe)
	b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (a.origin + dir * d - b.origin).normalized())) * b.basis
	e.set_bone_global_pose(canela, b)
	c = e.get_bone_global_pose(pe)
	c.basis = alvo.basis
	e.set_bone_global_pose(pe, c)
