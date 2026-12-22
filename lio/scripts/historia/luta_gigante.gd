## O gigante de luz em combate: cercado no pátio do templo, o Lio se transforma e varre as criaturas de sombra.
extends Transformacao

const CERCO := [Vector3(3.0, 0, 3.4), Vector3(-4.6, 0, 1.4), Vector3(4.6, 0, -2.4), Vector3(-2.6, 0, -4.4)]
const VOLTAM := [Vector3(1.3, 0, 4.2), Vector3(-3.2, 0, 3.0), Vector3(4.6, 0, 1.0), Vector3(-5.2, 0, 0.2)]

var _sombras: Array[Caminhante] = []


func montar() -> void:
	super()
	for b: Node3D in mundo.jornada.bonecos:
		b.global_position.y -= 60.0
	for p: Vector3 in CERCO:
		var c := Caminhante.new()
		c.lio = _lio
		c.limites = func(_x: float, _z: float) -> float: return -5.0
		c.ronda = [_chao + p] as Array[Vector3]
		c.position = _chao + p + Vector3(0, 0.1, 0)
		mundo.add_child(c)
		_sombras.append(c)
	for n in mundo.find_children("*", "", true, false):
		if n is Painel:
			n.hide()


func _solta_sombras() -> void:
	for c in _sombras:
		if c.estado != Caminhante.E.MORTO:
			c._troca(Caminhante.E.PERSEGUE)


func _recoloca() -> void:
	for i in _sombras.size():
		var c := _sombras[i]
		c.global_position = _chao + VOLTAM[i] + Vector3(0, 0.1, 0)
		c.velocity = Vector3.ZERO
		c.reset_physics_interpolation()
	_solta_sombras()


func _lanca(p: Vector3, raio: float, alto: float, onda: float, runas := 0.0) -> void:
	var pai: Node3D = _lio.get_parent()
	EfeitosGolpe.coluna(pai, p, raio, alto, GiganteLuz.COR, 0.9)
	EfeitosGolpe.onda(pai, p, onda, GiganteLuz.COR, 1.0, runas)


func _esmaga(c: Caminhante) -> void:
	c.levar_golpe("golpe_forte", _chao, 9999, {})


func plano_luta() -> void:
	# 1. cercado: as sombras fecham o círculo e a luz sobe nele
	_solta_sombras()
	_filma(Vector3(4.3, 1.75, 5.6), Vector3(0, 1.25, 0), Vector3(3.5, 1.45, 4.7), Vector3(0, 1.35, 0), 2.2, 50, 46)
	_lio.animador.tocar("feitico")
	_aneis.position = _chao + Vector3(0, 1.22, 0.30)
	_aneis.abre = 0.2
	var t := create_tween().set_parallel()
	t.tween_property(_aneis, "forca", 1.2, 0.7).set_delay(0.5)
	t.tween_property(_aneis, "abre", 1.4, 1.5).set_delay(0.5).set_trans(Tween.TRANS_BACK)
	t.tween_property(_aneis, "ritmo", 6.0, 1.8)
	_param(_aura, "forca", 0.0, 2.2, 1.6, 0.3)
	_param(_selo, "forca", 0.0, 1.4, 0.7, 0.6)
	_param(_selo, "t", 0.0, 0.5, 1.5, 0.6)
	await _espera(1.95)
	create_tween().tween_property(_clarao, "color:a", 1.0, 0.2)
	await _espera(0.22)
	# 2. de baixo: o clarão joga todos para longe e o gigante sobe
	_aneis.forca = 0.0
	create_tween().tween_property(_clarao, "color:a", 0.0, 0.5)
	_filma(Vector3(-3.6, 0.45, 7.4), Vector3(0, 1.8, 0), Vector3(-2.4, 0.8, 8.6), Vector3(0, 4.2, 0), 2.2, 60, 70)
	for c in _sombras:
		c.levar_golpe("voz", _chao, 5, {"empurra": 7.0, "ergue": 3.2})
	EfeitosGolpe.onda(_lio.get_parent(), _chao, 6.0, GiganteLuz.COR, 1.0, 1.0)
	_gigante.visible = true
	_gigante.tocar("solto_parado", 0.0)
	_aura.set_shader_parameter("forca", 1.6)
	_lio.set_physics_process(false)
	_lio.animador.tocar("fogo_circulo")
	create_tween().tween_property(_lio, "global_position:y", _chao.y + 4.3, 1.5).set_trans(Tween.TRANS_SINE)
	t = create_tween().set_parallel()
	t.tween_property(_gigante, "surge", 1.0, 1.4)
	t.tween_property(_gigante, "abre", 1.0, 1.3).set_delay(1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _espera(2.7)
	# 3. por trás das criaturas: a palma desce numa coluna de luz e a chuva pega as outras
	_recoloca()
	_filma(Vector3(4.4, 1.3, 9.4), Vector3(-0.4, 2.9, 0), Vector3(3.2, 1.1, 8.6), Vector3(-0.6, 2.7, 0), 2.9, 64, 60)
	_gigante.tocar("fogo_palma", 0.15, 1.5)
	await _espera(0.75)
	_lanca(_sombras[0].global_position, 1.0, 13.0, 3.0, 1.0)
	_esmaga(_sombras[0])
	await _espera(0.65)
	for i in 9:
		var alvo: Caminhante = _sombras[1 + i % 2]
		var p := alvo.global_position if i in [2, 5] else _chao + Vector3(5.5 * sin(i * 2.4), 0, 1.2 + 3.4 * cos(i * 1.7))
		_lanca(p, 0.22, 11.0, 1.3)
		if i in [2, 5]:
			_esmaga(alvo)
		await _espera(0.13)
	await _espera(0.45)
	# 4. aberto: o círculo de runas explode, a última se desfaz e a luz volta para dentro dele
	_filma(Vector3(-1.4, 1.5, 12.6), Vector3(0, 3.6, 0), Vector3(-0.8, 1.2, 11.0), Vector3(0, 3.4, 0), 3.0, 62, 58)
	_gigante.tocar("fogo_circulo", 0.2, 1.3)
	await _espera(0.7)
	var pai: Node3D = _lio.get_parent()
	EfeitosGolpe.onda(pai, _chao, 8.5, GiganteLuz.COR, 1.0, 1.0)
	EfeitosGolpe.pilares(pai, _chao, 7.0, GiganteLuz.COR, 14)
	EfeitosGolpe.coluna(pai, _chao, 3.0, 16.0, GiganteLuz.COR, 1.3)
	_esmaga(_sombras[3])
	_faiscas(_chao, 260, 5.0, 2.6, 3.0)
	await _espera(1.1)
	t = create_tween().set_parallel()
	t.tween_property(_gigante, "forca", 0.0, 1.0)
	t.tween_property(_lio, "global_position:y", _chao.y, 1.1).set_trans(Tween.TRANS_SINE)
	_param(_selo, "forca", 1.4, 0.0, 1.1)
	await _espera(1.5)
