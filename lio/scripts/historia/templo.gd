## O templo dos magos de luz: as pinturas mostram dois gestos, o livro da cabana mostra o terceiro, e quem já morreu ensina a ordem.
## Os gestos ficam nas teclas 1, 2 e 3, fora da ordem: só as paredes dizem qual vem primeiro.
class_name Templo
extends Node

const GESTOS := {"arma_cajado": "palma", "arma_maos": "peito", "gesto_3": "circulo"}      ## tecla -> gesto
const ORDEM := ["peito", "circulo", "palma"]
const APAGA := 12.0                     ## segundos para abafar o fogo do boneco
const MAGOS := [[Vector3(-3.4, 0, -1.6), 0.6], [Vector3(3.6, 0, -1.9), -0.5], [Vector3(-5.6, 0, 1.6), 1.1], [Vector3(5.9, 0, 1.4), -1.0], [Vector3(0.3, 0, -3.6), 0.05]]

signal _fez(certo: bool)

var cap: Capitulo1
var _magos: Array[GiganteLuz] = []
var _ensina := false
var _pode := false
var _feitos: Array[String] = []
var _ocupado := false
var _bonecos: Array[BonecoTreino] = []
var _respira := 0.0

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


func templo(retomou: bool) -> void:
	if retomou:
		cap.na_jornada("templo", 96)
	var j := mundo.jornada
	var l := j.lugares
	mundo.atmosfera.mudar("templo", 0.0 if retomou else 24.0)
	if not is_instance_valid(cap.luz) or cap.luz.forca < 0.2:
		cap.acender_luz(lio.global_position + Vector3(0.5, 1.6, -4.0))
	cap.objetivo("subir")
	j.luz = cap.luz
	cap.luz.conduzir(j.curva)
	if _bonecos.is_empty():
		for i in j.bonecos.size():
			var b := BonecoTreino.new()
			j.add_child(b)
			b.preparar(j.bonecos[i], 1.08)
			_bonecos.append(b)
	await cap.ate(func() -> bool: return lio.global_position.z < -128.0)
	cap.pensar("subida")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.patio) < 7.5)
	cap.pensar("templo")
	cap.luz.passear([l.patio + Vector3(0, 1.8, -3.0), l.templo + Vector3(0, 2.2, 2.0), l.altar + Vector3(0.0, 1.3, 0.4)] as Array[Vector3], 7.0)
	await _paredes(l)
	await _visoes(l)
	await _aprende(l)
	await _apaga_o_fogo()
	await _despede(l)


## Dois gestos nas paredes; o terceiro, só no livro.
func _paredes(l: Dictionary) -> void:
	cap.objetivo("murais")
	var vistos := {}
	for a: Array in [["mural_cajado", "fogo_peito"], ["mural_capuz", "fogo_circulo"], ["mural_perdido", ""]]:
		var onde: Vector3 = l[a[0]]
		var i := cap.coisa("ver_" + a[0], Vector3(onde.x, lio.global_position.y + 1.2, onde.z), 2.6, "", "Olhar a pintura")
		i.usado.connect(func() -> void:
			if vistos.has(a[0]) or cena.ativa:
				return
			vistos[a[0]] = true
			i.ativo = false
			await _olha(onde, a[1], a[0]))
	cap.coisa("mural_circulo", l.mural_circulo - Vector3(0, 0.8, 0), 2.6, "")
	await cap.ate(func() -> bool: return vistos.size() >= 3 and not cena.ativa)
	await cap.espera(0.6)


## Diante da pintura, o corpo dele repete o que vê.
func _olha(onde: Vector3, gesto: String, pensa: String) -> void:
	cena.comeca()
	var fora := Vector3(0, 0, 1.0)
	var pe := cap.no_chao(Vector3(onde.x - 0.95, lio.global_position.y + 1.0, onde.z) + fora * 1.9)
	lio.teleportar(pe, atan2(onde.x - pe.x, onde.z - pe.z))
	var acesa := OmniLight3D.new()              ## a pintura responde: clareia devagar enquanto ele olha
	acesa.light_color = LuzGuia.COR
	acesa.omni_range = 5.0
	acesa.light_energy = 0.0
	acesa.light_volumetric_fog_energy = 0.2
	mundo.add_child(acesa)
	acesa.global_position = onde + fora * 1.7 + Vector3(0.7, 0.7, 0)
	create_tween().tween_property(acesa, "light_energy", 2.6, 1.8)
	cena.plano(onde + fora * 4.3 + Vector3(0.9, 0.05, 0), onde + Vector3(0, 0.05, 0), onde + fora * 3.5 + Vector3(0.6, 0.2, 0), onde + Vector3(0, 0.22, 0), 7.0, 50, 44)
	await cena.espera(1.1)
	if gesto != "":
		lio.animador.tocar(gesto)
	for t: String in cap.textos.pensamentos[pensa]:
		await cena.fala(t, 0.4)
	cena.termina()
	var some := create_tween()
	some.tween_property(acesa, "light_energy", 0.0, 2.5)
	some.tween_callback(acesa.queue_free)


## Quem já esteve aqui: cinco corpos de luz que aparecem quando ele respira.
func _visoes(l: Dictionary) -> void:
	cap.luz.passear([l.templo + Vector3(0, 2.4, 3.0), l.patio + Vector3(0.0, 1.9, -4.2)] as Array[Vector3], 4.0)
	await cap.espera(3.0)
	cap._voz("concentre", "voz_2")
	cap.objetivo("concentrar")
	tela.licao("Respirar", "segure o botão direito, no pátio", "")
	cap.combate.travado = true
	_respira = 0.0
	while _respira < 2.6:
		await get_tree().physics_frame
		var pode := Input.is_action_pressed("foco") and lio.controlavel and lio.global_position.distance_to(l.patio) < 9.5
		_respira = maxf(0.0, _respira + get_physics_process_delta_time() * (1.0 if pode else -1.4))
		lio.camera.aperto = smoothstep(0.0, 2.6, _respira)
	tela.fecha_licao()
	cap.objetivo("")
	Sons.tocar("travessia", l.patio, -8.0, 0.8)
	for i in MAGOS.size():
		var g := GiganteLuz.new()
		mundo.add_child(g)
		g.montar(lio, 1.02)
		g.asas = 0.0
		g.forca = 0.62
		g.position = cap.no_chao(l.patio + MAGOS[i][0] + Vector3.UP * 1.5)
		g.rotation.y = MAGOS[i][1] + PI
		g.tocar("solto_parado", 0.0)
		_magos.append(g)
		create_tween().tween_property(g, "surge", 1.0, 1.6).set_delay(0.35 * i)
	_ensina = true
	_repetem()
	await cap.espera(2.6)
	cena.comeca()
	lio.camera.aperto = 0.0
	var p := lio.global_position
	cena.plano(l.patio + Vector3(-6.4, 1.5, 5.4), l.patio + Vector3(0.6, 1.3, -1.8), l.patio + Vector3(-4.6, 1.7, 6.0), l.patio + Vector3(0.8, 1.4, -1.8), 9.0, 52, 46)
	await cena.fala(cap.textos.pensamentos.como_pode[0], 0.4)
	cap.luz.falar()
	await cena.fala(cap.textos.luz.potencia, 0.4, true)
	cena.acompanha(lio, Vector3(0, 1.5, 0), p + Vector3(1.4, 1.5, -1.7), p + Vector3(1.0, 1.6, -1.5), 6.0, 40, 34)
	lio.virar_para(l.patio + Vector3(0, 0, -6))
	await cena.fala(cap.textos.pensamentos.eu_consigo[0], 0.4)
	cap.luz.falar()
	await cena.fala(cap.textos.luz.somente, 0.6, true)
	cena.termina()


## Os magos fazem os três gestos, sempre na mesma ordem, um depois do outro.
func _repetem() -> void:
	while _ensina and not _magos.is_empty():
		for n: String in ["fogo_peito", "fogo_circulo", "fogo_palma"]:
			for k in _magos.size():
				if is_instance_valid(_magos[k]):
					_magos[k].tocar(n, 0.3)
			await cap.espera(lio.animador.duracao(n) + 0.1)
		for g in _magos:
			if is_instance_valid(g):
				g.tocar("solto_parado", 0.5)
		await cap.espera(2.2)


## 1, 2 e 3 são os gestos, fora da ordem. Certo da primeira vez, sai só uma faísca; da segunda, sai tudo.
func _aprende(l: Dictionary) -> void:
	cap.objetivo("gestos")
	tela.licao("Conjurar", "1  mão aberta\n2  mão no peito\n3  mãos em círculo", "")
	var certas := 0
	_feitos.clear()
	_pode = true
	while certas < 2:
		var certo: bool = await _fez
		if certo:
			certas += 1
			if certas == 1:
				cap.pensar("quase")
				BolaRapida.piscar(mundo, _mao())
				Sons.tocar("fogo_junta", lio.global_position, -4.0, 1.3)
		else:
			_fumaca()
			lio.animador.tocar("queimou")
			cap.pensar("queimou")
	_pode = false
	tela.fecha_licao()
	cap.objetivo("")
	await _o_primeiro_fogo(l)


## O meio das duas palmas, um pouco à frente delas.
func _mao() -> Vector3:
	var e: Skeleton3D = lio.visual.find_children("*", "Skeleton3D", true, false)[0]
	var p := Vector3.ZERO
	for n: String in ["LeftHand", "RightHand"]:
		p += (e.global_transform * e.get_bone_global_pose(e.find_bone(n))).origin * 0.5
	return p + Vector3(sin(lio.rumo), 0, cos(lio.rumo)) * 0.24


func _fumaca() -> void:
	var f := Caminhante.fumaca(18, 0.12)
	Efeitos.uma_vez(mundo, f, 1.6)
	f.global_position = _mao()
	Sons.tocar("sombra_estoura", lio.global_position, -14.0, 1.6)


func _unhandled_input(e: InputEvent) -> void:
	if not _pode or _ocupado or not lio.controlavel:
		return
	for a: String in GESTOS:
		if e.is_action_pressed(a):
			gesto(GESTOS[a])


func gesto(g: String) -> void:
	if _ocupado or not _pode:
		return
	_ocupado = true
	var nome := "fogo_" + g
	lio.animador.tocar(nome)
	var s := lio.animador.duracao(nome)
	Sons.tocar("respira", lio.global_position, -8.0, 0.9 + 0.12 * _feitos.size())
	await cap.espera(s * 0.72)
	_feitos.append(g)
	var n := _feitos.size()
	_ocupado = false
	if ORDEM[n - 1] != g:
		_feitos.clear()
		_fez.emit(false)
	elif n == ORDEM.size():
		_feitos.clear()
		_fez.emit(true)


## O fogo sai pelas mãos dele, com uma cor que ninguém explica.
func _o_primeiro_fogo(l: Dictionary) -> void:
	var b := _bonecos[1]
	cena.comeca()
	_ensina = false
	var alvo := b.global_position
	var pe := cap.no_chao(alvo + Vector3(5.0, 1.0, -0.6))
	lio.teleportar(pe, atan2(alvo.x - pe.x, alvo.z - pe.z))
	var f := (alvo - pe).normalized()
	var r := f.cross(Vector3.UP)
	cena.plano(pe + f * 1.9 + r * 0.7 + Vector3(0, 1.35, 0), pe + Vector3(0, 1.35, 0), pe + f * 1.5 + r * 0.5 + Vector3(0, 1.4, 0), pe + Vector3(0, 1.4, 0), 3.2, 40, 34)
	lio.animador.tocar("feitico")
	var s := lio.animador.duracao("feitico")
	var bola := BolaFogo.new()
	mundo.add_child(bola)
	var clarao := OmniLight3D.new()
	clarao.light_color = Color(1.0, 0.66, 0.24)
	clarao.omni_range = 7.0
	clarao.light_energy = 0.0
	mundo.add_child(clarao)
	Sons.tocar("fogo_junta", pe, -2.0)
	var t := 0.0
	var virou := false
	while t < s * 0.70:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := smoothstep(0.1, 1.0, t / (s * 0.70))
		bola.forca = k
		bola.abre = 0.5 + 1.5 * k
		bola.scale = Vector3.ONE * (0.6 + 1.1 * k)
		bola.global_position = _mao()
		clarao.global_position = bola.global_position
		clarao.light_energy = 4.5 * k * (0.9 + 0.1 * sin(t * 31.0))
		if not virou and t > s * 0.44:
			virou = true
			cena.plano(pe - f * 2.5 - r * 1.15 + Vector3(0, 1.75, 0), alvo + Vector3(0, 1.15, 0), pe - f * 2.9 - r * 1.3 + Vector3(0, 1.95, 0), alvo + Vector3(0, 1.15, 0), 4.0, 52, 47)
	clarao.queue_free()
	bola.queue_free()
	lio.camera.tremer(0.03)
	Sons.tocar("fogo_lanca", pe, 2.0)
	FeiticoFogo.lancar(mundo, _mao(), alvo + Vector3(0, 1.1, 0), lio, b, 1.7, 10)
	await cena.espera(0.75)
	_queima(b)
	for g in _magos:
		create_tween().tween_property(g, "forca", 0.0, 1.6)
	await cena.espera(1.2)
	cap.luz.falar()
	await cena.fala(cap.textos.luz.conseguiu, 0.2, true)
	for g in _magos:
		g.queue_free()
	_magos.clear()
	cena.termina()
	lio.camera.yaw = atan2(-f.x, -f.z)


var _chamas: Array[Node] = []
var _fogo := 0.0


func _queima(b: BonecoTreino) -> void:
	for i in 3:
		var c := Efeitos.chamas(26, 0.8, Vector2(0.30, 0.50), 0.9, 0.22, 0.32)
		b.add_child(c)
		c.position = Vector3(0, 0.5 + 0.55 * i, 0)
		_chamas.append(c)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.58, 0.20)
	l.omni_range = 8.0
	l.light_energy = 2.6
	l.position = Vector3(0, 1.4, 0.4)
	b.add_child(l)
	_chamas.append(l)


func _apaga_o_fogo() -> void:
	var b := _bonecos[1]
	cap.objetivo("apagar")
	_fogo = 1.0
	cap.pensar("apaga")
	var i := cap.coisa("abafar", b.global_position + Vector3(0, 0.9, 0), 1.9, "", "Abafar o fogo")
	var vezes := [0]
	i.usado.connect(func() -> void:
		if _ocupado:
			return
		_ocupado = true
		i.ativo = false
		lio.animador.tocar("abafa")
		await cap.espera(lio.animador.duracao("abafa") * 0.42)
		vezes[0] += 1
		_fogo = 1.0 - vezes[0] / 3.0
		Sons.tocar("sombra_estoura", b.global_position, -12.0, 1.5)
		for c in _chamas:
			if c is GPUParticles3D:
				c.amount_ratio = maxf(0.05, _fogo)
			elif c is OmniLight3D:
				c.light_energy = 2.6 * _fogo
		await cap.espera(lio.animador.duracao("abafa") * 0.40)
		_ocupado = false
		i.ativo = vezes[0] < 3)
	var t := 0.0
	while vezes[0] < 3:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t > APAGA and vezes[0] == 0:
			t = 0.0
			cap.pensar("apaga")
	i.ativo = false
	for c in _chamas:
		if c is GPUParticles3D:
			c.emitting = false
		else:
			c.queue_free()
	_chamas.clear()
	cap.objetivo("")


## Ele já tem nas mãos o que não sabe explicar.
func _despede(l: Dictionary) -> void:
	cap.combate.travado = false
	Progresso.maos = true
	Progresso.salvar()
	await cap.espera(1.0)
	cap.pensar("saiu_de_mim")
	await cap.espera(6.0)
	var lic := func(qual: String) -> void:
		var t: Array = cap.textos.licoes[qual]
		tela.licao(t[0], t[1], t[2])
		if not lio.luta_com_as_maos():
			lio.guardar_cajado(true)
		var esperou := 0.0
		var m := cap.combate.magia
		while not (lio.estados.atual == PlayerStateMachine.State.CAST and m._qual == qual) and esperou < 25.0:
			await get_tree().physics_frame
			esperou += get_physics_process_delta_time()
		tela.fecha_licao()
	await lic.call("rajada")
	await cap.espera(1.6)
	await lic.call("explosao")
	await cap.espera(2.4)
	cena.comeca()
	cap.luz.passear([l.patio + Vector3(-6.0, 2.6, 0.5), l.patio + Vector3(-9.4, 3.4, 1.4)] as Array[Vector3], 5.0)
	cap.luz.apagar(5.0)
	# lá embaixo, atrás das árvores, alguma coisa ainda queima
	var brilho := OmniLight3D.new()
	brilho.light_color = Color(1.0, 0.42, 0.12)
	brilho.omni_range = 34.0
	brilho.light_energy = 0.0
	brilho.light_volumetric_fog_energy = 5.0
	mundo.add_child(brilho)
	brilho.global_position = l.patio + Vector3(-24.0, 2.0, 5.0)
	create_tween().tween_property(brilho, "light_energy", 7.0, 3.0)
	lio.teleportar(cap.no_chao(l.patio + Vector3(-6.6, 1.0, 0.6)), -PI / 2)
	cena.plano(l.patio + Vector3(-3.2, 1.75, 2.0), l.patio + Vector3(-12.0, 2.2, 0.6), l.patio + Vector3(-3.7, 1.85, 1.7), l.patio + Vector3(-12.0, 2.5, 0.8), 9.0, 54, 48)
	await cena.espera(2.2)
	for t: String in cap.textos.pensamentos.fumaca:
		await cena.fala(t, 0.4)
	tela.escurecer(1.0, 1.4)
	await cena.espera(1.6)
	Sons.tocar("titulo", Vector3.INF, -6.0)
	tela.titulo(cap.textos.capitulo_1[0], cap.textos.capitulo_1[1], 6.0)
	await cena.espera(6.2)
	cena.termina()


## Um clarão curto na palma: quase.
class BolaRapida:
	static func piscar(pai: Node3D, p: Vector3) -> void:
		EfeitosGolpe.clarao(pai, p, BolaFogo.COR, 0.5, 2.2, 0.35)
		EfeitosGolpe.faiscas(pai, p, Vector3.UP, Color(1.0, 0.70, 0.28), 22, 2.6, 0.018, 70.0)
