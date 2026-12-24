## O templo dos magos: as pinturas estão quebradas e os pedaços, caídos pelo pátio e pela nave. Montadas as três, o lugar lembra o que viu.
## O Lio não aprende nada aqui e sai sem poder nenhum: só vê, escuta e segue a luz.
class_name Templo
extends Node

const GESTO := {"mural_cajado": "fogo_peito", "mural_capuz": "fogo_circulo", "mural_perdido": "fogo_palma"}      ## o corpo dele repete o que vê
const MAGOS := [[Vector3(-3.6, 0, -0.6), 0.9], [Vector3(3.8, 0, -0.9), -0.9], [Vector3(-5.8, 0, 1.8), 1.2], [Vector3(6.0, 0, 1.6), -1.2]]
const DO_MEIO := Vector3(0.0, 0, -3.4)       ## onde fica o que não se deixou tomar
const DO_CAPUZ := Vector3(3.6, 0, -5.8)
const ROXO := Color(0.40, 0.10, 1.0)

var cap: Capitulo1
var mural: MuralPartido
var achados: Array[String] = []         ## pedaços que a luz já ergueu e ainda não estão na parede
var vistos: Array[String] = []          ## pinturas inteiras outra vez
var seguindo := false                   ## a visão acabou e a luz o espera
var _magos: Array[GiganteLuz] = []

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
	_quebra(j)
	await cap.ate(func() -> bool: return lio.global_position.z < -128.0)
	cap.pensar("subida")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.patio) < 7.5)
	cap.pensar("templo")
	await _paredes(l)
	await _visao(l)
	await _segue(l)


## Os pedaços no chão e as três pinturas à espera deles.
func _quebra(j: Jornada) -> void:
	mural = MuralPartido.new()
	j.add_child(mural)
	mural.montar(j)
	for n: String in MuralPartido.PECAS:
		var chao := cap.no_chao(MuralPartido.PECAS[n].chao)
		mural.cair(n, chao)
		var i := cap.coisa("pedaco_" + n, chao + Vector3(0, 0.3, 0), 1.7, "abaixar", "Erguer")
		i.usado.connect(func() -> void:
			if not i.ativo:
				return
			i.ativo = false
			await _ergue(n))


## Ele só chega a tocar: quem levanta o pedaço é a luz.
func _ergue(n: String) -> void:
	var m := mural.peca(n)
	cap.luz.falar()
	Sons.tocar("luz_surge", m.global_position, -10.0, 1.4)
	EfeitosGolpe.faiscas(mundo, m.global_position, Vector3.UP, LuzGuia.COR, 24, 1.4, 0.010, 70.0)
	var t := create_tween()
	t.tween_property(m, "position", m.position + Vector3(0, 1.15, 0), 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(m, "rotation", Vector3(-0.3, m.rotation.y + 0.8, 0.0), 0.9)
	var de := m.position + Vector3(0, 1.15, 0)
	t.tween_method(func(k: float) -> void:
		m.global_position = de.lerp(cap.luz.global_position, k)
		m.scale = Vector3.ONE * maxf(0.03, 1.0 - k), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	m.visible = false
	achados.append(n)
	if achados.size() + mural.no_lugar.size() == 1:
		cap.pensar("pedaco")


func _paredes(l: Dictionary) -> void:
	cap.objetivo("murais")
	for p: String in MuralPartido.PAINEIS:
		var onde: Vector3 = l[p]
		var i := cap.coisa("ver_" + p, Vector3(onde.x, cap.no_chao(Vector3(onde.x, 11.4, onde.z + 1.2)).y + 1.2, onde.z), 2.6, "", "Olhar a pintura")
		i.usado.connect(func() -> void:
			if p in vistos or cena.ativa or Montagem.aberta or not lio.controlavel:
				return
			if achados.is_empty():
				cap.pensar("mural_quebrado")
				return
			cap.calar()
			var m := Montagem.abrir(cap, mural, p, achados)
			await m.saiu
			achados.assign(achados.filter(func(n: String) -> bool: return not n in mural.no_lugar))
			if not mural.completo(p):
				cap.pensar("falta_pedaco")
				return
			i.ativo = false
			await _olha(onde, GESTO[p], p)
			vistos.append(p))
	cap.coisa("mural_circulo", l.mural_circulo - Vector3(0, 0.8, 0), 2.2, "")
	_mostra(l)
	await cap.ate(func() -> bool: return vistos.size() == 3 and not cena.ativa)
	cap._coisas.mural_circulo.ativo = false
	await cap.espera(0.6)


## A luz não aponta: ronda o que falta, e quem reparar nela acha.
func _mostra(l: Dictionary) -> void:
	var antes := Vector3.INF
	while vistos.size() < 3:
		await cap.espera(1.0)
		if Montagem.aberta or cena.ativa:
			antes = Vector3.INF
			continue
		var melhor := Vector3.INF
		for n: String in MuralPartido.PECAS:
			var i: Interagivel = cap._coisas["pedaco_" + n]
			if i.ativo and i.global_position.distance_to(lio.global_position) < melhor.distance_to(lio.global_position):
				melhor = i.global_position + Vector3(0, 1.5, 0)
		if melhor == Vector3.INF:
			for p: String in MuralPartido.PAINEIS:
				if not p in vistos and l[p].distance_to(lio.global_position) < melhor.distance_to(lio.global_position):
					melhor = l[p] + Vector3(0, 1.0, 1.3)
		if melhor != Vector3.INF and melhor.distance_to(antes) > 0.5:
			antes = melhor
			var aqui := cap.luz.global_position
			var alto := (aqui + melhor) * 0.5
			alto.y = maxf(aqui.y, melhor.y) + 0.5
			cap.luz.passear([alto, melhor] as Array[Vector3], clampf(aqui.distance_to(melhor) * 0.28, 1.2, 5.0))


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
	cap.luz.passear([onde + Vector3(2.3, 1.5, 2.2)] as Array[Vector3], 1.4)
	acesa.global_position = onde + fora * 1.7 + Vector3(0.7, 0.7, 0)
	create_tween().tween_property(acesa, "light_energy", 2.6, 1.8)
	cena.plano(onde + fora * 4.3 + Vector3(0.9, 0.05, 0), onde + Vector3(0, 0.05, 0), onde + fora * 3.5 + Vector3(0.6, 0.2, 0), onde + Vector3(0, 0.22, 0), 7.0, 50, 44)
	await cena.espera(1.1)
	lio.animador.tocar(gesto)
	for t: String in cap.textos.pensamentos[pensa]:
		await cena.fala(t, 0.4)
	cena.termina()
	var some := create_tween()
	some.tween_property(acesa, "light_energy", 0.0, 2.5)
	some.tween_callback(acesa.queue_free)

## As três inteiras: o círculo da parede do fundo acende, e o pátio volta a ser o que era numa noite antiga.
func _visao(l: Dictionary) -> void:
	cena.comeca()
	cap.objetivo("")
	var c: Vector3 = l.mural_circulo
	cap.luz.passear([c + Vector3(0.0, 0.6, 1.6), c + Vector3(0, 0.15, 0.35)] as Array[Vector3], 3.0)
	lio.teleportar(cap.no_chao(c + Vector3(1.7, -1.0, 3.4)), PI + 0.45)
	cena.plano(c + Vector3(2.6, -0.5, 5.2), c + Vector3(0.1, -0.2, 0), c + Vector3(1.4, -0.3, 4.3), c + Vector3(0, -0.05, 0), 5.2, 48, 42)
	mural.acende(2.2, 2.6)
	var roda := OmniLight3D.new()
	roda.light_color = LuzGuia.COR
	roda.omni_range = 9.0
	roda.light_energy = 0.0
	mundo.add_child(roda)
	roda.global_position = c + Vector3(0, 0.1, 0.9)
	create_tween().tween_property(roda, "light_energy", 7.0, 3.4)
	Sons.tocar("travessia", c, -6.0, 0.7)
	await cena.espera(3.4)
	EfeitosGolpe.clarao(mundo, c + Vector3(0, 0, 0.5), LuzGuia.COR, 7.0, 9.0, 0.9)
	await cena.espera(0.5)
	tela.escurecer(1.0, 0.6)
	await cena.espera(0.9)
	roda.queue_free()
	cap.luz.apagar(0.1)
	# o pátio, naquela noite: quatro em roda, e um voltado para eles
	for b in mundo.jornada.bonecos:
		b.visible = false
	var chao := func(p: Vector3) -> Vector3: return cap.no_chao(l.patio + p + Vector3.UP * 1.5)
	for i in MAGOS.size():
		_magos.append(_vulto(chao.call(MAGOS[i][0]), MAGOS[i][1] + PI, 1.35, 0.55))
	var meio := _vulto(chao.call(DO_MEIO), 0.0, 1.75, 0.9)
	var aqui: Vector3 = chao.call(DO_MEIO)
	lio.teleportar(chao.call(Vector3(-0.4, 0, 3.6)), PI)
	for g in _magos + [meio]:
		create_tween().tween_property(g, "surge", 1.0, 1.8)
	Sons.musica("quietude", -9.0, 2.0)
	cena.plano(l.patio + Vector3(-5.6, 1.35, 7.0), l.patio + Vector3(0.4, 1.4, -2.0), l.patio + Vector3(-3.6, 1.7, 7.4), l.patio + Vector3(0.4, 1.5, -2.4), 9.5, 52, 45)
	tela.escurecer(0.0, 1.4)
	await cena.espera(1.8)
	await cena.fala(cap.textos.pensamentos.visao[0], 0.2)
	# os três gestos das paredes, um depois do outro, todos juntos
	for n: String in ["fogo_peito", "fogo_circulo", "fogo_palma"]:
		for g in _magos + [meio]:
			g.tocar(n, 0.3)
		await cena.espera(lio.animador.duracao(n) + 0.05)
	# por trás do Lio: o do meio ergue a mão, e a dele sobe junto
	for g in _magos + [meio]:
		g.tocar("solto_parado", 0.5)
	cena.plano(lio.global_position + Vector3(1.15, 1.75, 1.9), aqui + Vector3(0, 1.9, 0), lio.global_position + Vector3(0.95, 1.60, 1.5), aqui + Vector3(0, 2.0, 0), 6.5, 40, 35)
	await cena.espera(1.0)
	meio.tocar("fogo_palma", 0.3)
	lio.animador.tocar("fogo_palma")
	await cena.fala(cap.textos.pensamentos.visao[1], 0.6)
	# o do capuz chega por trás e leva um por um
	var capuz := _vulto(chao.call(DO_CAPUZ), -0.5, 1.85, 0.0, ROXO)
	capuz.surge = 1.0
	create_tween().tween_property(capuz, "forca", 0.75, 1.2)
	Sons.musica("", 0, 1.0)
	Sons.tocar("sombra_passo", capuz.global_position, 4.0, 0.5)
	cena.plano(l.patio + Vector3(-6.6, 1.2, 4.6), l.patio + Vector3(1.2, 1.6, -3.6), l.patio + Vector3(-5.6, 1.1, 5.0), l.patio + Vector3(1.4, 1.7, -3.8), 7.0, 50, 44)
	await cena.espera(1.6)
	capuz.tocar("fogo_circulo", 0.3)
	for g in _magos:
		create_tween().tween_property(g, "forca", 0.0, 0.5)
		EfeitosGolpe.faiscas(mundo, g.global_position + Vector3.UP * 1.3, (capuz.global_position - g.global_position).normalized() + Vector3.UP * 0.2, ROXO, 40, 6.0, 0.016, 22.0)
		Sons.tocar("sombra_estoura", g.global_position, -3.0, 0.8)
		await cena.espera(0.62)
	# o do meio abre as asas, e a luz dele se fecha num ponto antes que a tomem
	meio.tocar("feitico", 0.25)
	create_tween().tween_property(meio, "abre", 1.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(meio, "asas", 1.0, 0.8)
	create_tween().tween_property(meio, "forca", 2.2, 1.6)
	Sons.tocar("luz_surge", aqui, 4.0, 0.8)
	cena.plano(aqui + Vector3(-2.8, 0.6, 6.4), aqui + Vector3(0.3, 2.5, 0), aqui + Vector3(-2.1, 0.7, 5.4), aqui + Vector3(0.2, 2.3, 0), 3.6, 56, 48)
	await cena.espera(2.0)
	EfeitosGolpe.clarao(mundo, aqui + Vector3.UP * 1.6, LuzGuia.COR, 11.0, 14.0, 1.1)
	EfeitosGolpe.onda(mundo, aqui, 8.0, LuzGuia.COR, 1.0)
	create_tween().tween_property(capuz, "forca", 0.0, 0.3)
	create_tween().tween_property(meio, "scale", Vector3.ONE * 0.05, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(meio, "position", aqui + Vector3.UP * 1.55, 0.5)
	await cena.espera(0.5)
	tela.escurecer(1.0, 0.25)
	await cena.espera(0.9)
	for g in _magos + [meio, capuz]:
		g.queue_free()
	_magos.clear()
	# o pátio de hoje, vazio; no lugar dele, na mesma altura, está ela
	cap.luz.colocar(aqui + Vector3.UP * 1.55)
	cap.luz.acender(0.6)
	lio.animador.soltar()
	for b in mundo.jornada.bonecos:
		b.visible = b.global_position.distance_to(l.patio) > 4.5      # os do meio da roda não ficam entre ele e a luz
	var p := lio.global_position
	cena.plano(p + Vector3(1.0, 1.70, 2.1), aqui + Vector3(0, 1.45, 0), p + Vector3(0.8, 1.68, 1.7), aqui + Vector3(0, 1.5, 0), 9.0, 42, 38)
	tela.escurecer(0.0, 1.2)
	await cena.espera(2.4)
	var luz: Dictionary = cap.textos.luz
	var pensa: Array = cap.textos.pensamentos.visao
	await cena.fala(pensa[2], 0.4)
	cap.luz.falar()
	await cena.fala(luz.quem_era, 0.5, true)
	cena.acompanha(lio, Vector3(0, 1.52, 0), p + Vector3(0.85, 1.55, -1.6), p + Vector3(0.62, 1.58, -1.35), 7.0, 36, 32)
	await cena.fala(pensa[3], 0.3)
	cap.luz.falar()
	await cena.fala(luz.os_outros, 0.4, true)
	cena.plano(p + Vector3(-1.2, 1.5, 1.7), aqui + Vector3(0, 1.5, 0), p + Vector3(-0.9, 1.55, 1.2), aqui + Vector3(0, 1.55, 0), 9.0, 44, 38)
	cap.luz.falar()
	await cena.fala(luz.o_fogo, 0.4, true)
	cap.luz.falar()
	await cena.fala(luz.venha_comigo, 0.5, true)
	cena.acompanha(lio, Vector3(0, 1.55, 0), p + Vector3(-0.75, 1.6, -1.35), p + Vector3(-0.62, 1.6, -1.2), 5.0, 32, 29)
	await cena.fala(pensa[4], 0.6)
	cena.termina()
	lio.camera.yaw = 0.0


## Corpo de luz de quem já esteve aqui.
func _vulto(onde: Vector3, giro: float, escala: float, forca: float, cor := Color.TRANSPARENT) -> GiganteLuz:
	var g := GiganteLuz.new()
	mundo.add_child(g)
	g.montar(lio, escala)
	g.asas = 0.0
	g.forca = forca
	g.position = onde
	g.rotation.y = giro
	g.tocar("solto_parado", 0.0)
	if cor.a > 0.0:
		g._corpo.set_shader_parameter("cor", cor)
		g._pena.set_shader_parameter("cor", cor)
		g._luz.light_color = cor
	return g


## Ela pediu que ele a seguisse, e espera na beira do pátio.
func _segue(l: Dictionary) -> void:
	seguindo = true
	cap.objetivo("luz")
	cap.luz.passear([l.patio + Vector3(-3.0, 1.9, -1.6), l.patio + Vector3(-7.6, 1.8, 0.6)] as Array[Vector3], 5.0)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.patio + Vector3(-6.4, 0, 0.6)) < 2.2)
	cap.objetivo("")
	cena.comeca()
	cap.luz.passear([l.patio + Vector3(-8.6, 2.0, 1.0), l.patio + Vector3(-10.4, 1.9, 1.6)] as Array[Vector3], 6.0)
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
