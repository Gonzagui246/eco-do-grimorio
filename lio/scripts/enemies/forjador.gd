## O mestre do Fogo: o ferreiro que fechou a aldeia para segurar a praga e queimou junto com ela.
## Por cima da criatura comum: ferro em brasa, fendas de fogo que correm pelo chão, brasas que chovem e uma segunda metade mais furiosa.
class_name Forjador
extends Caminhante

signal enfureceu

const COR := Color(1.0, 0.45, 0.14)
const RAIO := 3.7                       ## até onde queima quando ele se levanta

var furioso := false
var _quente := StandardMaterial3D.new()
var _ferro := StandardMaterial3D.new()
var _calor := 0.35                      ## brilho do ferro: sobe quando ele prepara um golpe
var _dobrou_ha := 9.0                   ## segundos desde a última vez que um golpe o fez parar
var _armou := false
var _acabou := false


func _init() -> void:
	tipo = "forjador"


func _ready() -> void:
	super()
	_ferro.albedo_color = Color(0.115, 0.105, 0.100)
	_ferro.metallic = 0.85
	_ferro.roughness = 0.52
	_ferro.metallic_specular = 0.5
	var r := preload("res://assets/efeitos/casca.jpg")
	_ferro.roughness_texture = r
	_ferro.normal_enabled = true
	_ferro.normal_texture = Regiao.ondas(0.06, 3.0)
	_ferro.normal_scale = 0.5
	_ferro.uv1_triplanar = true
	_ferro.uv1_scale = Vector3.ONE * 2.6
	_quente.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_quente.albedo_color = Color(1.0, 0.34, 0.07) * 4.0
	for m: MeshInstance3D in _visual.find_children("Ferro*", "MeshInstance3D", true, false):
		m.material_override = _quente if m.name.begins_with("FerroQuente") else _ferro
	_luz.light_color = Color(1.0, 0.46, 0.14)
	add_to_group("mestre")
	var b := _no_osso("RightHand")
	var f := Efeitos.chamas(10 if MateriaisCenario.leve else 34, 0.7, Vector2(0.22, 0.34), 0.5, 0.18, 0.40)
	b.add_child(f)
	f.position = Vector3(0, 0.1, 0.9)
	var brasas := Efeitos.particulas(Vector3(0, 1.4, 0), 30, 1.9, Vector2(0.018, 0.018), Color(1.0, 0.62, 0.24), Color(1.0, 0.22, 0.04, 0.0), 1.2, 0.5, 4.0, Vector3(0, 0.5, 0))
	brasas.local_coords = false
	add_child(brasas)


func _process(dt: float) -> void:
	_dobrou_ha += dt
	var quer := 0.35 + (0.35 if furioso else 0.0)
	# tonto, o ferro esfria; um instante antes de se levantar ele acende e o chão avisa
	var levanta := estado == E.ATORDOADO and _t > Diretor.entre(3.4, 2.2) - 0.8
	if levanta and not _armou:
		EfeitosGolpe.selo(get_parent(), global_position, RAIO, COR, 0.0, 0.9, 0.30)
		Sons.tocar("fogo_junta", global_position, 2.0, 0.8)
	_armou = levanta
	if levanta:
		quer = 1.5
	elif estado in [E.GOLPE, E.PODER]:
		quer = 1.3
	elif estado == E.ATORDOADO:
		quer = 0.12
	elif estado == E.MORTO:
		quer = 0.0 if _acabou else 0.16 + 0.06 * sin(Time.get_ticks_msec() * 0.0021)      # o que ainda resta lá dentro
	_calor = move_toward(_calor, quer, dt * 1.6)
	var t := Time.get_ticks_msec() / 1000.0
	_quente.albedo_color = Color(1.0, 0.30 + 0.16 * _calor, 0.06 + 0.10 * _calor) * (0.4 + 5.2 * _calor) * (0.92 + 0.08 * sin(t * 13.0))


func levar_golpe(golpe: String, de_onde: Vector3, dano: int, como := {}) -> void:
	super(golpe, de_onde, dano, como)
	if not furioso and estado != E.MORTO and vida < ficha.vida * 0.55:
		furioso = true
		_enfurece()


## A meia vida o ferro volta a fechar e o chão responde.
func _enfurece() -> void:
	enfureceu.emit()
	_postura = ficha.postura
	_casca = ficha.casca * 0.7
	if _placas:
		_placas.visible = true
	_descanso_poder = 1.2
	Sons.tocar("criatura_grito", global_position + Vector3.UP * 2.0, 6.0, 0.6)
	EfeitosGolpe.onda(get_parent(), global_position, 6.0, Color(1.0, 0.45, 0.14), 1.0)
	EfeitosGolpe.coluna(get_parent(), global_position, 1.2, 8.0, Color(1.0, 0.45, 0.14), 0.9)
	EfeitosGolpe.poeira(get_parent(), global_position, 2.4, 22, 4.0)
	lio.camera.tremer(0.10)


## Um golpe só o faz parar de quatro em quatro segundos; no resto ele segue em frente.
func _aguenta() -> bool:
	if _dobrou_ha > 4.0:
		_dobrou_ha = 0.0
		return false
	return true


## Levanta de uma vez e queima o que estiver em volta.
func _voltou_a_si() -> void:
	var pai := get_parent()
	EfeitosGolpe.onda(pai, global_position, RAIO, COR.darkened(0.45), 1.0)
	Feitico.roda(pai, Transform3D(Basis(), global_position + Vector3.UP * 0.4), Vector2(0.6, RAIO), 0.9, "chama", 0.7, 4, {"inclina": 5.0, "deita": 0.8})
	Feitico.redemoinho(pai, Transform3D(Basis(), global_position), Vector2(1.0, 1.9), Vector2(0.0, 3.6), 0.9, 0.6, "chama", 0.8, 4, {"janela": 0.7})
	EfeitosGolpe.marca(pai, global_position, RAIO * 0.7, COR.darkened(0.3), 1.0, 18.0)
	Sons.tocar("chao_bate", global_position, 5.0, 0.7)
	lio.camera.tremer(0.08)
	if _ate_lio().length() < RAIO:
		(lio.get_node("CombatComponent") as CombatComponent).apanhar(roundi(12 * ficha.dano), global_position, {"derruba": true})


## Ele não some como os outros: cai sobre um joelho, de cabeça erguida, e espera a história.
func _morrer() -> void:
	if estado == E.MORTO:
		return
	_troca(E.MORTO)
	_larga()
	Diretor.matou()
	Progresso.ganhar(ficha.experiencia)
	for i: Array in ficha.deixa:
		Progresso.guardar(i[0])
	remove_from_group("alvo")
	collision_layer = 0
	collision_mask = 1
	_queima = 0.0
	_fogo.emitting = false
	_anim.stop(true)
	_toca("morte", 0.10)
	Sons.tocar("criatura_morte", global_position + Vector3.UP * 1.5, 2.0, 0.7)
	morreu.emit()
	await get_tree().create_timer(_anim.get_animation("morte").length * 0.48, false).timeout
	if _anim.current_animation == "morte":
		_anim.pause()


## Ajoelhado de uma vez, para a cena.
func ajoelhar(olha: float) -> void:
	estado = E.MORTO
	velocity = Vector3.ZERO
	_tranco = Vector3.ZERO
	_rumo = olha
	_girar_corpo()
	_anim.play("morte")
	_anim.seek(_anim.current_animation_length * 0.45, true)
	_anim.pause()


## A cabeça cai e o corpo vira cinza; o ferro vai junto.
func desfazer(s := 2.8) -> void:
	_acabou = true
	_anim.play()
	var t := create_tween()
	t.tween_interval(0.7)
	t.tween_callback(func() -> void:
		_solta(fumaca(52, 0.6), global_position + Vector3.UP * 0.7, 5.0)
		for f in _fumacas:
			f.emitting = false)
	t.tween_method(func(k: float) -> void:
		_pele.set_shader_parameter("sumindo", k)
		if _pele_placas:
			_pele_placas.set_shader_parameter("sumindo", k)
		for m: MeshInstance3D in _visual.find_children("Ferro*", "MeshInstance3D", true, false):
			m.transparency = k, 0.0, 1.0, s)
	t.tween_callback(queue_free)


func _ritmo() -> float:
	return super() * (1.14 if furioso else 1.0)


func _poder_proprio(p: String, dano: int) -> void:
	match p:
		"fenda":
			var d := _ate_lio().normalized()
			FendaFogo.criar(get_parent(), global_position + _frente() * 1.2, d, lio, dano)
			if furioso:
				for a: float in [-0.45, 0.45]:
					FendaFogo.criar(get_parent(), global_position + _frente() * 1.2, d.rotated(Vector3.UP, a), lio, dano)
		"chuva":
			ChuvaBrasas.criar(get_parent(), global_position + Vector3.UP * 2.4, lio, dano, 5 if not furioso else 8, limites)


# ------------------------------------------------------------------ fenda

## O chão racha em fila na direção do Lio, e cada racha cospe fogo.
class FendaFogo extends Node3D:
	const PASSO := 1.25
	var _d: Vector3
	var _lio: PlayerController
	var _dano := 20
	var _n := 0
	var _t := 0.0
	var _feriu := false

	static func criar(pai: Node, p: Vector3, d: Vector3, quem: PlayerController, dano: int) -> void:
		var f := FendaFogo.new()
		f._d = Vector3(d.x, 0, d.z).normalized()
		f._lio = quem
		f._dano = dano
		f.position = p
		pai.add_child(f)

	func _ready() -> void:
		Sons.tocar("chao_bate", global_position, 2.0, 0.7)
		EfeitosGolpe.poeira(get_parent(), global_position, 1.0, 14, 3.0)

	func _physics_process(dt: float) -> void:
		_t -= dt
		if _t > 0.0:
			return
		_t = 0.085
		_n += 1
		if _n > 9:
			queue_free()
			return
		var p := Feitico.chao(self, global_position + _d * PASSO * _n)
		var cor := Color(1.0, 0.45, 0.14)
		EfeitosGolpe.marca(get_parent(), p, 0.9, cor, 1.0, 14.0)
		EfeitosGolpe.coluna(get_parent(), p, 0.42, 2.8, cor, 0.55)
		EfeitosGolpe.faiscas(get_parent(), p + Vector3.UP * 0.3, Vector3.UP, cor, 26, 7.0, 0.016, 30.0)
		EfeitosGolpe.entulho(get_parent(), p, 3, 3.6, 0.07)
		if _n % 3 == 1:
			EfeitosGolpe.clarao(get_parent(), p + Vector3.UP, cor, 2.6, 4.0, 0.35)
			Sons.tocar("fogo_bate", p, -3.0, 1.1)
		var v := _lio.global_position - p
		if not _feriu and Vector2(v.x, v.z).length() < 1.05 and absf(v.y) < 1.6:
			_feriu = (_lio.get_node("CombatComponent") as CombatComponent).apanhar(_dano, p - _d, {"derruba": true})


# ------------------------------------------------------------------ brasas

## Pedaços de ferro em brasa que sobem, avisam onde vão cair e deixam fogo no chão.
class ChuvaBrasas extends Node3D:
	static func criar(pai: Node, de: Vector3, quem: PlayerController, dano: int, quantas: int, limites: Callable) -> void:
		for i in quantas:
			var b := Brasa.new()
			var p := quem.global_position + quem.velocity * 0.55 if i == 0 else quem.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(1.6, 5.0)
			if limites.is_valid() and limites.call(p.x, p.z) > 0.0:
				p = quem.global_position
			b.de = de
			b.ate = p
			b.lio = quem
			b.dano = dano
			b.espera = 0.10 * i
			pai.add_child(b)
		Sons.tocar("incendio", de, 0.0, 1.3)


class Brasa extends Node3D:
	const VOO := 1.25
	var de: Vector3
	var ate: Vector3
	var lio: PlayerController
	var dano := 12
	var espera := 0.0
	var _t := 0.0
	var _m := MeshInstance3D.new()
	var _rastro: GPUParticles3D
	var _avisou := false

	func _ready() -> void:
		position = de
		var e := SphereMesh.new()
		e.radius = 0.11
		e.height = 0.20
		e.radial_segments = 8
		e.rings = 5
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.albedo_color = Color(1.0, 0.42, 0.10) * 4.0
		e.material = s
		_m.mesh = e
		_m.visible = false
		add_child(_m)
		_rastro = Efeitos.chamas(14, 0.45, Vector2(0.24, 0.34), 0.3, 0.06, 0.42)
		_rastro.emitting = false
		add_child(_rastro)

	func _physics_process(dt: float) -> void:
		espera -= dt
		if espera > 0.0:
			return
		if not _avisou:
			_avisou = true
			_m.visible = true
			_rastro.emitting = true
			ate = Feitico.chao(self, ate)
			EfeitosGolpe.selo(get_parent(), ate, 1.1, Color(1.0, 0.42, 0.12), 0.0, VOO, 1.0)
		_t += dt / VOO
		position = de.lerp(ate, _t) + Vector3.UP * sin(PI * _t) * 3.6
		if _t < 1.0:
			return
		var cor := Color(1.0, 0.45, 0.14)
		EfeitosGolpe.clarao(get_parent(), ate + Vector3.UP * 0.4, cor, 1.8, 3.4, 0.3)
		EfeitosGolpe.faiscas(get_parent(), ate, Vector3.UP, cor, 24, 5.0, 0.015, 60.0)
		EfeitosGolpe.marca(get_parent(), ate, 0.8, cor, 1.0, 10.0)
		FogoNoChao.criar(get_parent(), ate, 0.7)
		Sons.tocar("fogo_bate", ate, -4.0, 1.2)
		var v := lio.global_position - ate
		if Vector2(v.x, v.z).length() < 1.15 and absf(v.y) < 1.5:
			(lio.get_node("CombatComponent") as CombatComponent).apanhar(dano, ate + Vector3(0.01, 0, 0))
		queue_free()
