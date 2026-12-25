## Brás, o mago do fogo. Tomaram o dele: na primeira metade o ferro é preto e o que arde é roxo e não aquece.
## A meia vida o fogo que é dele volta, branco e ouro, e ele luta para o devolver. Fendas que correm pelo chão e brasas que chovem.
class_name Forjador
extends Caminhante

signal enfureceu

const TOMADO := Color(0.52, 0.16, 1.0)
const BRANCO := Color(1.0, 0.80, 0.46)
const RAIO := 3.7                       ## até onde queima quando ele se levanta

var furioso := false
var _quente := StandardMaterial3D.new()
var _ferro := StandardMaterial3D.new()
var _calor := 0.35                      ## brilho do ferro: sobe quando ele prepara um golpe
var _dobrou_ha := 9.0                   ## segundos desde a última vez que um golpe o fez parar
var _armou := false
var _acabou := false
var _vira := 0.0                        ## 0 = o fogo tomado, 1 = o dele
var _mao_mat: ShaderMaterial
var _brasas_mat: StandardMaterial3D
var _maos: MaosNoPeito


func _init() -> void:
	tipo = "forjador"


func _ready() -> void:
	super()
	_ferro.albedo_color = Color(0.040, 0.040, 0.048)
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
	_quente.albedo_color = TOMADO
	for m: MeshInstance3D in _visual.find_children("Ferro*", "MeshInstance3D", true, false):
		m.material_override = _quente if m.name.begins_with("FerroQuente") else _ferro
	add_to_group("mestre")
	var b := _no_osso("RightHand")
	var f := Efeitos.chamas(10 if MateriaisCenario.leve else 34, 0.7, Vector2(0.22, 0.34), 0.5, 0.18, 0.40)
	_mao_mat = (f.draw_pass_1 as QuadMesh).material
	b.add_child(f)
	f.position = Vector3(0, 0.1, 0.9)
	var brasas := Efeitos.particulas(Vector3(0, 1.4, 0), 30, 1.9, Vector2(0.018, 0.018), Color(1.0, 1.0, 1.0), Color(0.8, 0.5, 0.6, 0.0), 1.2, 0.5, 4.0, Vector3(0, 0.5, 0))
	brasas.local_coords = false
	_brasas_mat = (brasas.draw_pass_1 as QuadMesh).material
	add_child(brasas)
	ficha = ficha.duplicate()
	_colore()


## A cor do que ele tem agora por dentro.
func cor() -> Color:
	return TOMADO.lerp(BRANCO, _vira)


func _fita() -> String:
	return "luz" if _vira > 0.5 else "sombra"


func _colore() -> void:
	ficha.cor = cor()
	_mao_mat.set_shader_parameter("frio", 1.0 - _vira)
	_mao_mat.set_shader_parameter("branco", _vira)
	_brasas_mat.albedo_color = cor() * lerpf(2.0, 1.2, _vira)


func _process(dt: float) -> void:
	_dobrou_ha += dt
	if furioso and _vira < 1.0:
		_vira = minf(1.0, _vira + dt * 1.4)
		_colore()
	var quer := 0.35 + (0.35 if furioso else 0.0)
	# tonto, o ferro esfria; um instante antes de se levantar ele acende e o chão avisa
	var levanta := estado == E.ATORDOADO and _t > Diretor.entre(3.4, 2.2) - 0.8
	if levanta and not _armou:
		EfeitosGolpe.selo(get_parent(), global_position, RAIO, cor(), 0.0, 0.9, 0.30)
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
	var tomado := Color(0.30 + 0.16 * _calor, 0.06 + 0.10 * _calor, 1.0) * (0.15 + 2.6 * _calor)
	var dele := Color(1.0, 0.62 + 0.16 * _calor, 0.24 + 0.28 * _calor) * (0.4 + 5.2 * _calor)
	_quente.albedo_color = tomado.lerp(dele, _vira) * (0.92 + 0.08 * sin(t * 13.0))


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
	EfeitosGolpe.onda(get_parent(), global_position, 6.0, BRANCO, 1.0)
	EfeitosGolpe.coluna(get_parent(), global_position, 1.2, 8.0, BRANCO, 0.9)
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
	EfeitosGolpe.onda(pai, global_position, RAIO, cor().darkened(0.45), 1.0)
	Feitico.roda(pai, Transform3D(Basis(), global_position + Vector3.UP * 0.4), Vector2(0.6, RAIO), 0.9, _fita(), 0.7, 4, {"inclina": 5.0, "deita": 0.8})
	Feitico.redemoinho(pai, Transform3D(Basis(), global_position), Vector2(1.0, 1.9), Vector2(0.0, 3.6), 0.9, 0.6, _fita(), 0.8, 4, {"janela": 0.7})
	EfeitosGolpe.marca(pai, global_position, RAIO * 0.7, cor().darkened(0.3), 1.0, 18.0)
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
	furioso = true
	_vira = 1.0
	_colore()
	velocity = Vector3.ZERO
	_tranco = Vector3.ZERO
	_rumo = olha
	_girar_corpo()
	_anim.play("morte")
	_anim.seek(_anim.current_animation_length * 0.45, true)
	_anim.pause()


## Leva as duas mãos ao peito (k = 1) e, com `puxa`, as traz para a frente com o que tirou de lá.
func maos_no_peito(k: float, puxa: float, s: float) -> void:
	if not _maos:
		_maos = MaosNoPeito.new()
		_esqueleto.add_child(_maos)
	var t := create_tween().set_parallel()
	t.tween_property(_maos, "k", k, s).set_trans(Tween.TRANS_SINE)
	t.tween_property(_maos, "puxa", puxa, s).set_trans(Tween.TRANS_SINE)


## O martelo que o fogo tinha soldado na mão se solta e cai deitado no chão, ao lado dele.
func solta_martelo(chao: float) -> void:
	var mao := _esqueleto.find_bone("RightHand")
	var m := Node3D.new()
	var caixa := AABB()
	for f: MeshInstance3D in _visual.find_children("Ferro*", "MeshInstance3D", true, false):
		var pega := {}
		for i in f.skin.get_bind_count():
			var o := f.skin.get_bind_bone(i)
			if o < 0:
				o = _esqueleto.find_bone(f.skin.get_bind_name(i))
			if o == mao:
				pega[i] = f.skin.get_bind_pose(i)
		var fica := ArrayMesh.new()
		for s in f.mesh.get_surface_count():
			var a := f.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ossos: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var n := ossos.size() / v.size()
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var dentro := PackedInt32Array()
			var fora := PackedInt32Array()
			for t in range(0, idx.size(), 3):
				var b := idx[t] * n
				var qual := -1
				for j in n:
					if pesos[b + j] > 0.5:
						qual = ossos[b + j]
				if pega.has(qual):
					dentro.append_array(idx.slice(t, t + 3))
				else:
					fora.append_array(idx.slice(t, t + 3))
			if not fora.is_empty():
				a[Mesh.ARRAY_INDEX] = fora
				fica.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			if dentro.is_empty():
				continue
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var normais: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			for i in dentro:
				var k := -1
				for j in n:
					if pesos[i * n + j] > 0.5:
						k = ossos[i * n + j]
				var x: Transform3D = pega.get(k, pega.values()[0])
				st.set_normal((x.basis * normais[i]).normalized())
				st.add_vertex(x * v[i])
			var q := MeshInstance3D.new()
			q.mesh = st.commit()
			q.material_override = f.material_override
			caixa = q.mesh.get_aabb() if caixa.size == Vector3.ZERO else caixa.merge(q.mesh.get_aabb())
			m.add_child(q)
		if m.get_child_count() > 0:
			f.mesh = fica
	if m.get_child_count() == 0:
		m.free()
		return
	get_parent().add_child(m)
	m.global_transform = _esqueleto.global_transform * _esqueleto.get_bone_global_pose(mao)
	# deitado: o eixo mais fino da caixa vira a altura
	var fino := caixa.size.min_axis_index()
	var de := m.global_basis.orthonormalized()
	var alto: Vector3 = de[fino]
	var para := Vector3.UP if alto.y >= 0.0 else Vector3.DOWN
	var fim := Basis(Quaternion(alto, para)) * m.global_basis
	var meio := m.global_transform * caixa.get_center()
	meio.y = chao + caixa.size[fino] * 0.5 * m.global_basis.get_scale().x
	var t := m.create_tween()
	t.tween_property(m, "global_transform", Transform3D(fim, meio - fim * caixa.get_center()), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Sons.tocar("peso_bate", m.global_position, 1.0, 0.8)
		EfeitosGolpe.poeira(m.get_parent(), Vector3(meio.x, chao, meio.z), 0.6, 10, 1.4)
		lio.camera.tremer(0.03))


## Entre as duas mãos, no mundo.
func entre_as_maos() -> Vector3:
	return (_esqueleto.global_transform * _maos.alvo()) if _maos else global_position + Vector3.UP * 1.2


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
			FendaFogo.criar(get_parent(), global_position + _frente() * 1.2, d, lio, dano, cor())
			if furioso:
				for a: float in [-0.45, 0.45]:
					FendaFogo.criar(get_parent(), global_position + _frente() * 1.2, d.rotated(Vector3.UP, a), lio, dano, cor())
		"chuva":
			ChuvaBrasas.criar(get_parent(), global_position + Vector3.UP * 2.4, lio, dano, 5 if not furioso else 8, limites, _vira)


# ------------------------------------------------------------------ mãos

class MaosNoPeito extends SkeletonModifier3D:
	var k := 0.0
	var puxa := 0.0

	func alvo() -> Vector3:
		var e := get_skeleton()
		var c := e.get_bone_global_pose(e.find_bone("Chest"))
		return c.origin + Vector3(0, 0.02 + 0.10 * puxa, 0.24 + 0.24 * puxa)

	## A animação está parada: sem isto o esqueleto não refaz a pose.
	func _process(_dt: float) -> void:
		var e := get_skeleton()
		e.set_bone_pose_position(0, e.get_bone_pose_position(0))

	func _process_modification_with_delta(_dt: float) -> void:
		var e := get_skeleton()
		var a := alvo()
		for l: String in ["Left", "Right"]:
			var de := 1.0 if l == "Left" else -1.0
			_braco(e, l, a + Vector3(de * 0.10, 0, 0), Vector3(de * 0.7, -0.6, -0.1))

	func _braco(e: Skeleton3D, l: String, quer: Vector3, fora: Vector3) -> void:
		var ia := e.find_bone(l + "UpperArm")
		var ib := e.find_bone(l + "LowerArm")
		var ic := e.find_bone(l + "Hand")
		var a := e.get_bone_global_pose(ia)
		var b := e.get_bone_global_pose(ib)
		var c := e.get_bone_global_pose(ic)
		var la := a.origin.distance_to(b.origin)
		var lb := b.origin.distance_to(c.origin)
		var ate := c.origin.lerp(quer, k) - a.origin
		var d := clampf(ate.length(), absf(la - lb) + 0.02, (la + lb) * 0.998)
		var dir := ate.normalized()
		var natural := (b.origin - a.origin).normalized()
		var lado := natural.lerp(fora.normalized(), k)
		lado = (lado - dir * lado.dot(dir)).normalized()
		var co := clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
		var cotovelo := a.origin + dir * la * co + lado * la * sqrt(1.0 - co * co)
		a.basis = Basis(Quaternion((b.origin - a.origin).normalized(), (cotovelo - a.origin).normalized())) * a.basis
		e.set_bone_global_pose(ia, a)
		b = e.get_bone_global_pose(ib)
		c = e.get_bone_global_pose(ic)
		b.basis = Basis(Quaternion((c.origin - b.origin).normalized(), (a.origin + dir * d - b.origin).normalized())) * b.basis
		e.set_bone_global_pose(ib, b)


# ------------------------------------------------------------------ fenda

## O chão racha em fila na direção do Lio, e cada racha cospe fogo.
class FendaFogo extends Node3D:
	const PASSO := 1.25
	var _d: Vector3
	var _lio: PlayerController
	var _dano := 20
	var _cor := TOMADO
	var _n := 0
	var _t := 0.0
	var _feriu := false

	static func criar(pai: Node, p: Vector3, d: Vector3, quem: PlayerController, dano: int, cor: Color) -> void:
		var f := FendaFogo.new()
		f._cor = cor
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
		var cor := _cor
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
	static func criar(pai: Node, de: Vector3, quem: PlayerController, dano: int, quantas: int, limites: Callable, vira: float) -> void:
		for i in quantas:
			var b := Brasa.new()
			var p := quem.global_position + quem.velocity * 0.55 if i == 0 else quem.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(1.6, 5.0)
			if limites.is_valid() and limites.call(p.x, p.z) > 0.0:
				p = quem.global_position
			b.de = de
			b.ate = p
			b.lio = quem
			b.dano = dano
			b.vira = vira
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
	var vira := 0.0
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
		s.albedo_color = TOMADO.lerp(BRANCO, vira) * lerpf(2.4, 4.0, vira)
		e.material = s
		_m.mesh = e
		_m.visible = false
		add_child(_m)
		_rastro = Efeitos.chamas(14, 0.45, Vector2(0.24, 0.34), 0.3, 0.06, 0.42)
		var ms: ShaderMaterial = (_rastro.draw_pass_1 as QuadMesh).material
		ms.set_shader_parameter("frio", 1.0 - vira)
		ms.set_shader_parameter("branco", vira)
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
			EfeitosGolpe.selo(get_parent(), ate, 1.1, TOMADO.lerp(BRANCO, vira), 0.0, VOO, 1.0)
		_t += dt / VOO
		position = de.lerp(ate, _t) + Vector3.UP * sin(PI * _t) * 3.6
		if _t < 1.0:
			return
		var cor := TOMADO.lerp(BRANCO, vira)
		EfeitosGolpe.clarao(get_parent(), ate + Vector3.UP * 0.4, cor, 1.8, 3.4, 0.3)
		EfeitosGolpe.faiscas(get_parent(), ate, Vector3.UP, cor, 24, 5.0, 0.015, 60.0)
		EfeitosGolpe.marca(get_parent(), ate, 0.8, cor, 1.0, 10.0)
		FogoNoChao.criar(get_parent(), ate, 0.7, 1.0 - vira, vira)
		Sons.tocar("fogo_bate", ate, -4.0, 1.2)
		var v := lio.global_position - ate
		if Vector2(v.x, v.z).length() < 1.15 and absf(v.y) < 1.5:
			(lio.get_node("CombatComponent") as CombatComponent).apanhar(dano, ate + Vector3(0.01, 0, 0))
		queue_free()
