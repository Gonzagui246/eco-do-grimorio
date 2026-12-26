## O templo dos magos: as pinturas estão quebradas e os pedaços, caídos pelo pátio e pela nave. Montadas as três, o lugar lembra o que viu.
## O Lio não aprende nada aqui e sai sem poder nenhum: só vê, escuta e segue a luz.
class_name Templo
extends Node

const NO_BAU := {
	"mirante": {"itens": [["erva", 2]], "experiencia": 60},
	"ermida": {"itens": [["pocao", 1], ["raiz", 1]], "experiencia": 90},
}
## As lutas da subida, em metros a partir do patamar: onde o Lio se levanta e por onde elas vêm.
const NA_SUBIDA := {
	"patamar_1": {"volta": Vector3(1.6, 0, 5.0), "ondas": [["vulto", "vulto"]], "de": [Vector3(1.4, 0, -6.0), Vector3(-3.4, 0, -4.0)]},
	"patamar_2": {"volta": Vector3(-3.4, 0, 5.4), "ondas": [["caminhante_casca", "vulto"]], "de": [Vector3(-1.4, 0, -7.0), Vector3(3.6, 0, -4.6)]},
}
const GESTO := {"mural_cajado": "fogo_peito", "mural_capuz": "fogo_circulo", "mural_perdido": "fogo_palma"}      ## o corpo dele repete o que vê
## Os cinco em roda, de costas uns para os outros: [ângulo a partir do norte, cor]. O lugar vazio é o do norte, por onde o Lio chega.
const MAGOS := [[60.0, Color(1.0, 0.42, 0.10)], [120.0, Color(0.25, 0.55, 1.0)], [180.0, Color(0.35, 0.90, 0.35)], [240.0, Color(0.85, 0.90, 1.0)], [300.0, Color(1.0, 0.25, 0.30)]]
const RODA := 3.3
const ROXO := Color(0.40, 0.10, 1.0)
## A laje alta do pátio e a viga em pé ao lado dela: caída, a viga vira a subida.
const LAJE := Vector3(2012.8, 0, -156.0)
const LAJE_ALTO := 1.8
const VIGA := Vector3(2008.3, 0, -156.0)
## O que a luz comenta sobre cada pedaço que falta; os outros estão à vista no pátio.
const AJUDA := {
	"mao_no_peito": "ajuda_nave", "cajado_quebrado": "ajuda_nave", "luz_da_mao": "ajuda_nave", "rosto_do_velho": "ajuda_virado",
	"barra_vermelha": "ajuda_fora", "ombro_esquerdo": "ajuda_fora", "braco_do_perdido": "ajuda_fora",
	"ombro_direito": "ajuda_beira", "manto_de_um_lado": "ajuda_beira", "cajado_de_baixo": "ajuda_alto", "capuz_sem_rosto": "ajuda_alto",
}

var cap: Capitulo1
var _mapa: RegiaoMapa
var _runas: RunasDoCaminho
var _bonecos: Array[BonecoTreino] = []
var mural: MuralPartido
var piras: Piras
var achados: Array[String] = []         ## pedaços que a luz já ergueu e ainda não estão na parede
var vistos: Array[String] = []          ## pinturas inteiras outra vez
var seguindo := false                   ## a visão acabou e a luz o espera
var viga_caida := false
var saindo := false                    ## ela já leva o Lio da nave para o pátio
var _alto := Node3D.new()               ## a laje, o resto de muro e a viga
var _viga: Node3D
var _roda: OmniLight3D
var _magos: Array[GiganteLuz] = []

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


## A montanha inteira é um cenário só: a subida com dois patamares, o mirante, a ermida, o pátio e o templo.
func _entra() -> void:
	mundo.preparar("montanha")
	_mapa = await cap.passar_para("montanha")
	restos(_mapa)
	mundo.largar("carvoaria")
	lio.cajado_visivel(true)
	if _runas:
		return
	_runas = RunasDoCaminho.new(_mapa._lista("runas").map(func(f: Array) -> Vector3: return _mapa.ponto(f)))
	_mapa.add_child(_runas)
	for i in _mapa.bonecos.size():
		var b := BonecoTreino.new()
		_mapa.add_child(b)
		b.preparar(_mapa.bonecos[i], 1.08)
		_bonecos.append(b)
	for n: String in _mapa.baus:
		cap.bau(_mapa.baus[n], NO_BAU[n])
	var papel := cap.coisa("folha_subida", _mapa.lugares.folha_subida, 1.7, "", "Ler")
	papel.usado.connect(func() -> void: await cap.aldeia._ler("folha_subida", "li_subida"))


func templo(_retomou: bool) -> void:
	await _entra()
	var l := _mapa.lugares
	var volta: Vector3 = l.entrada
	if cap.feito("piras"):
		volta = l.patio
	elif cap.feito("patamar_2"):
		volta = l.patamar_2
	elif cap.feito("patamar_1"):
		volta = l.patamar_1
	_runas.acender_ate(volta.z)
	var i := _indice(volta)
	var c := _mapa.curva
	cap.volta_ao_jogo("templo", cap.no_chao(volta + Vector3.UP), (c[mini(i + 3, c.size() - 1)] - c[i]) * Vector3(1, 0, 1))
	cap.acender_luz(c[mini(i + 3, c.size() - 1)] + Vector3(0, 1.6, 0))
	_runas.luz = cap.luz
	_quebra()
	piras = Piras.new()
	piras.templo = self
	add_child(piras)
	piras.montar()
	if not piras.pronto:
		await _sobe(l)
		await piras.resolver()
	await _paredes(l)
	await _roda_acesa(l)
	await _ate_o_patio(l)
	await _visao(l)
	await _segue(l)


func _indice(onde: Vector3) -> int:
	var c := _mapa.curva
	var i := 0
	for k in c.size():
		if c[k].distance_to(onde) < c[i].distance_to(onde):
			i = k
	return i


func _conduz(de: Vector3, ate: Vector3) -> void:
	cap.luz.conduzir(_mapa.curva.slice(_indice(de), _indice(ate) + 1))


## A trilha até o pátio. As sombras esperam nos dois patamares; o mirante e a ermida ficam fora do caminho, para quem procura.
func _sobe(l: Dictionary) -> void:
	cap.objetivo("")
	var de: Vector3 = l.entrada
	for n: String in ["patamar_1", "patamar_2"]:
		if cap.feito(n):
			de = l[n]
			continue
		_conduz(de, l[n])
		await cap.ate(func() -> bool: return lio.global_position.distance_to(l[n]) < 6.0)
		var s: Dictionary = NA_SUBIDA[n]
		var b := Batalha.criar(cap, cap.no_chao(l[n] + s.volta + Vector3.UP), -s.volta, _mapa.fora)
		await b.lutar(s.ondas, s.de.map(func(d: Vector3) -> Vector3: return cap.no_chao(l[n] + d + Vector3.UP)))
		cap.marcar(n)
		de = l[n]
		if n == "patamar_1":
			cap.pensar("degraus")
	_conduz(de, l.patio)
	await cap.ate(func() -> bool: return lio.global_position.z < -122.0)
	cap.pensar("subida")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.patio) < 14.5)
	cap.pensar("templo")


## Os pedaços no chão e as três pinturas à espera deles.
func _quebra() -> void:
	mural = MuralPartido.new()
	_mapa.add_child(mural)
	mural.montar(_mapa)
	_ergue_a_laje()
	for n: String in MuralPartido.PECAS:
		var chao := cap.no_chao(MuralPartido.PECAS[n].chao)
		if MuralPartido.PECAS[n].get("alto", false):
			chao.y = _alto.get_meta("topo")
		mural.cair(n, chao)
		var i := cap.coisa("pedaco_" + n, chao + Vector3(0, 0.3, 0), 1.7, "abaixar", "Erguer")
		i.usado.connect(func() -> void:
			if not i.ativo:
				return
			i.ativo = false
			await _ergue(n))


func _caixa(pai: Node3D, onde: Vector3, tam: Vector3, tex: String, cor: Color) -> StaticBody3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	var s := StandardMaterial3D.new()
	s.albedo_texture = load("res://assets/environments/texturas/%s/cor.jpg" % tex)
	s.albedo_color = cor
	s.uv1_triplanar = true
	s.uv1_scale = Vector3.ONE * 0.8
	s.roughness = 0.95
	b.material = s
	m.mesh = b
	m.position = onde
	pai.add_child(m)
	m.create_convex_collision()
	return m.get_child(0)


## Um pedaço do telhado ficou em pé como uma mesa alta; ao lado, uma viga encostada num resto de muro.
func _ergue_a_laje() -> void:
	_mapa.add_child(_alto)
	var y: float = _mapa.lugares.patio.y
	_alto.set_meta("topo", y + LAJE_ALTO)
	_alto.global_position = Vector3(0, y, 0)
	var pedra := Color(0.62, 0.60, 0.62)
	_caixa(_alto, LAJE + Vector3(0, LAJE_ALTO - 0.16, 0), Vector3(2.6, 0.32, 2.6), "old_stone_wall_2k", pedra)
	_caixa(_alto, LAJE + Vector3(0.05, (LAJE_ALTO - 0.32) / 2, 0.05), Vector3(2.2, LAJE_ALTO - 0.32, 2.2), "old_stone_wall_2k", pedra * 0.8)
	_caixa(_alto, VIGA + Vector3(-1.05, 1.15, -0.1), Vector3(0.6, 2.5, 1.0), "old_stone_wall_2k", pedra)
	# do lado oeste há um bloco caído de parede a parede: dá para passar por cima dele
	var degrau := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	var casca := ConvexPolygonShape3D.new()
	var pontos := PackedVector3Array()
	for x: float in [1990.2, 1991.45]:
		pontos.append_array([Vector3(x, 9.7, -168.9), Vector3(x, 10.04, -168.9), Vector3(x, 10.36, -169.72), Vector3(x, 10.36, -170.68), Vector3(x, 10.04, -171.5), Vector3(x, 9.7, -171.5)])
	casca.points = pontos
	forma.shape = casca
	degrau.add_child(forma)
	_mapa.add_child(degrau)
	degrau.global_position = Vector3.ZERO
	_viga = Node3D.new()
	_alto.add_child(_viga)
	_viga.position = VIGA + Vector3(0, -0.06, 0)
	_viga.rotation.z = deg_to_rad(101.0)
	var corpo := _caixa(_viga, Vector3(1.85, 0, 0), Vector3(4.0, 0.22, 0.85), "pine_bark_1k", Color(0.55, 0.48, 0.42))
	corpo.process_mode = Node.PROCESS_MODE_DISABLED          # em pé ela não segura ninguém; caída, vira chão
	var i := cap.coisa("viga", VIGA + Vector3(-0.3, y + 1.2, 0.75), 1.8, "alcancar", "Empurrar")
	i.usado.connect(func() -> void:
		if i.ativo:
			i.ativo = false
			await _empurra(corpo))


func _empurra(corpo: StaticBody3D) -> void:
	var y: float = _mapa.lugares.patio.y
	lio.controlavel = false
	lio.caminho.assign([VIGA + Vector3(-0.35, y, 0.95)])
	await cap.espera(0.7)
	lio.virar_para(VIGA + Vector3(1.5, y, 0.2))
	Sons.tocar("rangido", _viga.global_position + Vector3.UP, 0.0, 0.8)
	lio.animador.tocar("alcancar")
	# a borda de cima da laje é onde ela encosta
	var ang := atan2(LAJE_ALTO - 0.05, LAJE.x - 1.3 - VIGA.x)
	var t := create_tween()
	t.tween_property(_viga, "rotation:z", deg_to_rad(88.0), 0.9).set_trans(Tween.TRANS_SINE)
	t.tween_property(_viga, "rotation:z", ang, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	var bate := Vector3(LAJE.x - 1.3, y + LAJE_ALTO, LAJE.z)
	Sons.tocar("peso_bate", bate, 0.0, 0.9)
	EfeitosGolpe.poeira(mundo, bate, 1.2, 26)
	EfeitosGolpe.poeira(mundo, VIGA + Vector3(0, y, 0), 0.8, 14)
	corpo.process_mode = Node.PROCESS_MODE_INHERIT
	viga_caida = true
	lio.caminho.clear()
	lio.controlavel = true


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
	_conta()
	if achados.size() + mural.no_lugar.size() == 1:
		cap.pensar("pedaco")


## Quantos já foram erguidos; com todos na mão, falta montar.
func _conta() -> void:
	var tem := achados.size() + mural.no_lugar.size()
	var todos := MuralPartido.PECAS.size()
	tela.objetivo(cap.textos.objetivos.pedacos % [tem, todos] if tem < todos else cap.textos.objetivos.montar)


## Um brilho que respira em cima de cada pedaço ainda no chão: vê-se de longe, também o que caiu virado e o que está no alto.
func _brilhos() -> void:
	for n: String in MuralPartido.PECAS:
		var i: Interagivel = cap._coisas["pedaco_" + n]
		if not i.ativo:
			continue
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 0.9
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.albedo_texture = Efeitos.bolinha()
		m.albedo_color = LuzGuia.COR * 0.5
		m.disable_fog = true
		q.material = m
		b.mesh = q
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mapa.add_child(b)
		b.global_position = mural.peca(n).global_position + Vector3(0, 0.22, 0)
		var t := b.create_tween().set_loops()
		t.tween_property(m, "albedo_color", LuzGuia.COR * 1.5, 1.1).set_trans(Tween.TRANS_SINE)
		t.tween_property(m, "albedo_color", LuzGuia.COR * 0.35, 1.1).set_trans(Tween.TRANS_SINE)
		i.usado.connect(b.queue_free)


func _paredes(l: Dictionary) -> void:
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
	_brilhos()
	_conta()
	_mostra(l)
	await cap.ate(func() -> bool: return vistos.size() == 3 and not cena.ativa)
	cap.objetivo("")


## O que falta e está mais perto dele: [onde, o comentário dela].
func _o_que_falta(l: Dictionary) -> Array:
	var melhor := []
	var d := INF
	for n: String in MuralPartido.PECAS:
		var i: Interagivel = cap._coisas["pedaco_" + n]
		var onde := i.global_position + Vector3(0, 1.4, 0)
		if MuralPartido.PECAS[n].get("alto", false) and not viga_caida:
			onde = cap._coisas.viga.global_position + Vector3(0, 0.6, 0)
		if i.ativo and onde.distance_to(lio.global_position) < d:
			d = onde.distance_to(lio.global_position)
			melhor = [onde, AJUDA.get(n, "ajuda_patio")]
	if melhor.is_empty():
		for p: String in MuralPartido.PAINEIS:
			if not p in vistos and l[p].distance_to(lio.global_position) < d:
				d = l[p].distance_to(lio.global_position)
				melhor = [l[p] + Vector3(0, 1.0, 1.3), "ajuda_paredes"]
	return melhor


func _voa(ate: Vector3) -> float:
	var aqui := cap.luz.global_position
	var alto := (aqui + ate) * 0.5
	alto.y = maxf(aqui.y, ate.y) + clampf(aqui.distance_to(ate) * 0.12, 0.1, 2.5)
	var s := clampf(aqui.distance_to(ate) * 0.24, 1.2, 5.0)
	cap.luz.passear([alto, ate] as Array[Vector3], s)
	return s


## A luz fica ao lado dele e deixa procurar. Se ele demora, comenta; logo depois vai até o pedaço mais perto, espera por ele e volta.
func _mostra(l: Dictionary) -> void:
	var sem := 0.0                     # há quanto tempo ele não acha nada
	var falou := false
	var conta := -1
	while vistos.size() < 3:
		await cap.espera(0.5)
		if Montagem.aberta or cena.ativa or not lio.controlavel:
			continue
		var agora := achados.size() + mural.no_lugar.size() + vistos.size() * 20 + int(viga_caida)
		if agora != conta:
			conta = agora
			sem = 0.0
			falou = false
		sem += 0.5
		var falta := _o_que_falta(l)
		if falta.is_empty():
			continue
		if sem > 15.0 and not falou:
			falou = true
			cap._voz(falta[1])
		elif sem > 25.0:
			await cap.espera(_voa(falta[0]))
			var ate := Time.get_ticks_msec() + 14000
			await cap.ate(func() -> bool: return lio.global_position.distance_to(falta[0]) < 4.0 or Time.get_ticks_msec() > ate)
			sem = 15.0
		elif cap.luz.global_position.distance_to(lio.global_position) > 5.0:
			await cap.espera(_voa(lio.global_position + Vector3(1.1, 2.0, 0.9)))


## As três inteiras: a roda dos sete acende no fundo da nave, e ela espera por ele ali.
func _roda_acesa(l: Dictionary) -> void:
	var c: Vector3 = l.mural_circulo
	await cap.espera(0.6)
	_voa(c + Vector3(0, 0.15, 0.9))
	mural.acende(2.2, 2.6)
	_roda = OmniLight3D.new()
	_roda.light_color = LuzGuia.COR
	_roda.omni_range = 9.0
	_roda.light_energy = 0.0
	mundo.add_child(_roda)
	_roda.global_position = c + Vector3(0, 0.1, 0.9)
	create_tween().tween_property(_roda, "light_energy", 5.0, 3.4)
	Sons.tocar("travessia", c, -6.0, 0.7)
	var ate := Time.get_ticks_msec() + 30000
	while not cap._perto(c + Vector3(0, 0, 2.4), 3.2):
		await cap.espera(0.25)
		if Time.get_ticks_msec() > ate:
			ate += 60000
			cap._voz("ajuda_roda")
	await cap.pensar("mural_circulo")


## Ela sai devagar, ele vai atrás com as próprias pernas, e a noite cai no caminho.
func _ate_o_patio(l: Dictionary) -> void:
	var c := PackedVector3Array()
	for p: Vector2 in [Vector2(1998.6, -174.4), Vector2(2002, -173), Vector2(2004.5, -171), Vector2(2005.85, -170), Vector2(2005.85, -167.6), Vector2(2004, -166), Vector2(2000, -163), Vector2(2000, -156.6)]:
		c.append(cap.no_chao(Vector3(p.x, 11.4 if p.y < -165.0 else 10.6, p.y)))
	saindo = true
	cap.luz.conduzir(c)
	mundo.atmosfera.mudar("noite", 14.0)
	create_tween().tween_property(_roda, "light_energy", 0.0, 6.0)
	Sons.musica("quietude", -12.0, 6.0)
	await cap.ate(func() -> bool: return cap._perto(l.patio, 5.4))
	_roda.queue_free()


## Diante da pintura, o corpo dele repete o que vê.
func _olha(onde: Vector3, gesto: String, pensa: String) -> void:
	cena.comeca()
	var fora := Vector3(0, 0, 1.0)
	lio.virar_para(onde)
	var lado := 1.0 if lio.global_position.x < onde.x else -1.0        # a câmera fica do lado em que ele não está
	var acesa := OmniLight3D.new()              ## a pintura responde: clareia devagar enquanto ele olha
	acesa.light_color = LuzGuia.COR
	acesa.omni_range = 5.0
	acesa.light_energy = 0.0
	acesa.light_volumetric_fog_energy = 0.2
	mundo.add_child(acesa)
	cap.luz.passear([onde + Vector3(2.3 * lado, 1.5, 2.2)] as Array[Vector3], 1.4)
	acesa.global_position = onde + fora * 1.7 + Vector3(0.7 * lado, 0.7, 0)
	create_tween().tween_property(acesa, "light_energy", 2.6, 1.8)
	cena.plano(onde + fora * 4.3 + Vector3(1.1 * lado, 0.05, 0), onde + Vector3(0, 0.05, 0), onde + fora * 3.5 + Vector3(0.8 * lado, 0.2, 0), onde + Vector3(0, 0.22, 0), 7.0, 50, 44)
	await cena.espera(1.1)
	lio.animador.tocar(gesto)
	for t: String in cap.textos.pensamentos[pensa]:
		await cena.fala(t, 0.4)
	cena.termina()
	var some := create_tween()
	some.tween_property(acesa, "light_energy", 0.0, 2.5)
	some.tween_callback(acesa.queue_free)


## O pátio numa noite antiga: cinco em roda, cada um com a sua cor, e no meio o do cajado partido. Olham a mata.
func _visao(l: Dictionary) -> void:
	cena.comeca()
	var patio: Vector3 = l.patio
	var chao := func(p: Vector3) -> Vector3: return cap.no_chao(patio + p + Vector3.UP * 1.5)
	var na_roda := func(graus: float, raio: float) -> Vector3: return Vector3(sin(deg_to_rad(graus)), 0, -cos(deg_to_rad(graus))) * raio
	var p := lio.global_position
	lio.virar_para(patio)
	cap.luz.apagar(1.2)
	_alto.visible = false
	for b in _bonecos:
		b.visible = false
	for m: Array in MAGOS:
		var onde: Vector3 = na_roda.call(m[0], RODA)
		var g := _vulto(chao.call(onde), atan2(onde.x, onde.z), 1.35, 0.6, m[1])
		_magos.append(g)
	var meio := _vulto(chao.call(Vector3.ZERO), 0.0, 1.6, 0.9)
	_cajado_partido(meio)
	for g in _magos + [meio]:
		create_tween().tween_property(g, "surge", 1.0, 2.2)
	# 1. a roda, por cima do ombro dele
	var olha := patio - p
	olha = Vector3(olha.x, 0, olha.z).normalized()
	var lado := olha.cross(Vector3.UP)
	cena.plano(p - olha * 2.6 + lado * 1.3 + Vector3.UP * 2.0, patio + Vector3(0, 1.3, 0), p - olha * 1.7 + lado * 1.0 + Vector3.UP * 1.9, patio + Vector3(0, 1.5, 0), 9.0, 56, 48)
	await cena.espera(8.0)
	# 2. o grito vem de longe, e o Lio é o primeiro a virar a cabeça
	Sons.musica("", 0, 0.8)
	Sons.tocar("mae_longe", patio + Vector3(5, 1, 22), 4.0)
	lio.virar_para(patio + Vector3(9, 0, 14))
	cena.acompanha(lio, Vector3(0, 1.52, 0), p + olha * 1.5 + lado * 0.7 + Vector3.UP * 1.6, p + olha * 1.25 + lado * 0.6 + Vector3.UP * 1.58, 5.0, 38, 33)
	await cena.espera(0.9)
	for g in _magos + [meio]:
		create_tween().tween_property(g, "rotation:y", lerp_angle(g.rotation.y, 0.5, 0.35), 1.6).set_trans(Tween.TRANS_SINE)
	await cena.fala(cap.textos.pensamentos.visao[0], 0.3)
	# 3. a mulher do avental claro atravessa a roda; atrás dela, o do capuz
	var ela: Node3D = load("res://assets/characters/sonho/mae_breu.glb").instantiate()
	Sonho.vestir(ela, true)
	mundo.add_child(ela)
	var anda: AnimationPlayer = ela.find_child("AnimationPlayer")
	anda.get_animation("correr").loop_mode = Animation.LOOP_LINEAR
	anda.play("correr")
	_anda(ela, [Vector3(3, 0, 16.5), Vector3(1.65, 0, 2.9), Vector3(-0.95, 0, 1.1), Vector3(-3.3, 0, 0), Vector3(-7.5, 0, -1.0), Vector3(-9.5, 0, -4.0)].map(chao), 5.0)
	var capuz := _vulto(chao.call(Vector3(5.5, 0, 14)), PI, 1.75, 0.0, ROXO)
	capuz.surge = 1.0
	create_tween().tween_property(capuz, "forca", 0.8, 1.5)
	capuz.tocar("solto_andar", 0.2)
	var volta: Array = [Vector3(5.5, 0, 14), Vector3(5.4, 0, 6), Vector3(4.9, 0, 0)]
	for m: Array in MAGOS:
		volta.append(na_roda.call(m[0], RODA + 1.25))
	var anda_capuz := _anda(capuz, volta.slice(0, 4).map(chao), 3.0)
	Sons.tocar("mae_grita", patio + Vector3(2, 1.4, 8), 0.0)
	cena.acompanha(ela, Vector3(0, 1.1, 0), patio + Vector3(-5.8, 1.5, 6.4), patio + Vector3(-5.0, 1.4, 5.4), 5.0, 44, 40)
	await cena.espera(4.6)
	# 4. ninguém luta: ele passa por trás de cada um e só fecha a mão
	Sons.tocar("sombra_passo", capuz.global_position, 2.0, 0.5)
	cena.plano(patio + Vector3(-7.4, 2.6, 5.6), patio + Vector3(0.6, 1.3, -0.4), patio + Vector3(-6.4, 2.2, 6.6), patio + Vector3(-0.4, 1.3, -0.2), 15.0, 50, 44)
	if anda_capuz.is_running() and not cena.pulou:
		await cena.espera(0.8)
	for i in _magos.size():
		if cena.pulou:
			break
		var g := _magos[i]
		if i > 0:
			var aqui: Vector3 = volta[2 + i]
			var ali: Vector3 = volta[3 + i]
			capuz.tocar("solto_andar", 0.2)
			_anda(capuz, [aqui, (aqui + ali).normalized() * (RODA + 1.45), ali].map(chao), 2.9)
			await cena.espera(1.65)
		capuz.tocar("fogo_palma", 0.2, 1.4)
		await cena.espera(0.45)
		_pinta(g, MAGOS[i][1], ROXO, 0.7)
		create_tween().tween_property(g, "rotation:x", 0.16, 0.9).set_trans(Tween.TRANS_SINE)
		create_tween().tween_property(g, "forca", 0.42, 0.9)
		Sons.tocar("sombra_estoura", g.global_position, -10.0, 0.6)
		await cena.espera(0.45)
	# 5. a câmera vai com ela pela beira; lá atrás, fora de foco, a mão dele chega ao do meio e não passa
	anda.play("correr")
	_anda(ela, [Vector3(-9.2, 0, -6.5), Vector3(-9.8, 0, -1), Vector3(-9.6, 0, 4), Vector3(-9.8, 0, 8.5), Vector3(-10.5, 0, 12.5)].map(chao), 2.9)
	capuz.tocar("solto_andar", 0.1)
	var vai := _anda(capuz, [na_roda.call(300.0, RODA + 1.25), Vector3(-2.2, 0, -3.8), Vector3(-0.75, 0, -1.15)].map(chao), 2.6)
	vai.tween_callback(func() -> void: capuz.tocar("fogo_palma", 0.2, 0.8))
	var foco := CameraAttributesPractical.new()
	foco.dof_blur_far_enabled = true
	foco.dof_blur_far_distance = 6.0
	foco.dof_blur_far_transition = 4.0
	foco.dof_blur_amount = 0.07
	cena.cam.attributes = foco
	cena.plano(patio + Vector3(-13.4, 1.6, -5.6), patio + Vector3(-6.0, 1.25, -2.4), patio + Vector3(-13.4, 1.6, 1.4), patio + Vector3(-6.0, 1.25, 0.9), 6.4, 50, 46)
	await cena.espera(3.6)
	create_tween().tween_property(meio, "scale", Vector3.ONE * 0.04, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().tween_property(meio, "position:y", patio.y + 1.55, 0.9)
	await cena.espera(1.1)
	meio.visible = false
	await cena.espera(1.6)
	cena.cam.attributes = null
	ela.visible = false
	# 6. os cinco se viram e vão, cada um para um lado; o que era laranja passa por ele
	create_tween().tween_property(capuz, "forca", 0.0, 1.2)
	lio.virar_para(patio)
	var perto := p + olha * 1.0
	var rumos := [[MAGOS[0][0], perto - patio + Vector3(1.6, 0, 0), perto - patio + Vector3(-1.6, 0, 0.3), Vector3(-8.0, 0, -2.6), Vector3(-10.4, 0, 1.0)],
		[120.0, Vector3(9.5, 0, 2.6)], [180.0, Vector3(1.5, 0, 13.0)], [240.0, Vector3(-6.0, 0, 10.0)], [300.0, Vector3(-7.4, 0, -6.4)]]
	for i in _magos.size():
		var r: Array = rumos[i]
		var por: Array = [na_roda.call(r[0], RODA)] + r.slice(1)
		_magos[i].tocar("solto_andar", 0.4)
		_anda(_magos[i], por.map(chao), 1.9)
	cena.plano(p - olha * 2.3 - lado * 1.5 + Vector3.UP * 1.9, patio + Vector3(0, 1.1, 0), p - olha * 2.0 - lado * 1.4 + Vector3.UP * 1.8, patio + Vector3(-1.6, 1.2, 0), 5.0, 54, 50)
	await cena.espera(3.6)
	lio.virar_para(patio + Vector3(-10, 0, 1))
	cena.acompanha(lio, Vector3(0, 1.5, 0), p + Vector3(-1.9, 1.6, 1.1), p + Vector3(-1.6, 1.58, 0.9), 4.0, 38, 34)
	await cena.fala(cap.textos.pensamentos.visao[1], 0.9)
	# 7. o pátio de hoje, vazio; no lugar do que se fechou, na mesma altura, está ela
	if cena.pulou:
		tela.escurecer(1.0, 0.0)
	for g in _magos + [meio, capuz]:
		create_tween().tween_property(g, "forca", 0.0, 0.8)
	await cena.espera(0.9)
	for g: Node in _magos + [meio, capuz, ela]:
		g.queue_free()
	_magos.clear()
	_alto.visible = true
	for b in _bonecos:
		b.visible = true
	cap.luz.colocar(cap.no_chao(patio + Vector3.UP * 1.5) + Vector3.UP * 1.55)
	cap.luz.acender(0.8)
	lio.virar_para(patio)
	cena.plano(p - olha * 2.0 + lado * 1.0 + Vector3.UP * 1.75, patio + Vector3(0, 1.45, 0), p - olha * 1.7 + lado * 0.9 + Vector3.UP * 1.7, patio + Vector3(0, 1.5, 0), 6.0, 44, 40)
	tela.escurecer(0.0, 0.6)
	await cena.espera(2.2)
	cap.luz.falar()
	await cena.fala(cap.textos.luz.venha, 0.6, true)
	lio.camera.yaw = atan2(olha.x, olha.z) - PI
	cena.termina()


## Leva alguém da visão por estes pontos do chão, virado para onde vai.
func _anda(n: Node3D, pontos: Array, v: float) -> Tween:
	var c := Curve3D.new()
	for i in pontos.size():
		var tan: Vector3 = (pontos[mini(i + 1, pontos.size() - 1)] - pontos[maxi(i - 1, 0)]) / 6.0
		c.add_point(pontos[i], -tan, tan)
	var tudo := c.get_baked_length()
	n.global_position = pontos[0]
	var t := n.create_tween()
	var passo := func(s: float) -> void:
		var aqui := c.sample_baked(s, true)
		var d := c.sample_baked(minf(s + 0.3, tudo), true) - aqui
		n.global_position = aqui
		if Vector2(d.x, d.z).length() > 0.05:
			n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), 0.12)
	t.tween_method(passo, 0.0, tudo, tudo / v)
	return t


func _pinta(g: GiganteLuz, de: Color, para: Color, s: float) -> void:
	g.create_tween().tween_method(func(k: float) -> void: _cor(g, de.lerp(para, k)), 0.0, 1.0, s)


func _cor(g: GiganteLuz, cor: Color) -> void:
	for m: ShaderMaterial in [g._corpo, g._pena] + g._aneis:
		m.set_shader_parameter("cor", cor)
	g._luz.light_color = cor


## O cajado do dourado: metade na mão, partido na ponta.
func _cajado_partido(g: GiganteLuz) -> void:
	var esq: Skeleton3D = g.find_child("Skeleton3D", true, false)
	var mao := BoneAttachment3D.new()
	mao.bone_name = "RightHand"
	esq.add_child(mao)
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.004
	c.bottom_radius = 0.020
	c.height = 0.72
	c.radial_segments = 7
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.albedo_color = LuzGuia.COR * 1.5
	c.material = s
	m.mesh = c
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(m)
	# em pé, na altura da mão, sem herdar o giro dela
	var prende := func() -> void:
		if is_instance_valid(m) and mao.is_inside_tree():
			m.position = g.to_local(mao.global_position) + Vector3(0, 0.10, 0.03)
	get_tree().process_frame.connect(prende)
	m.tree_exiting.connect(func() -> void: get_tree().process_frame.disconnect(prende))


## Atrás de um resto de muro, na beira do pátio: a fogueira que Brás acendeu naquela noite. Da trilha não se vê. No meta "fogo", onde ela queima.
static func restos(mapa: RegiaoMapa) -> Node3D:
	if mapa.has_node("RestosDaFogueira"):
		return mapa.get_node("RestosDaFogueira")
	var r := Node3D.new()
	r.name = "RestosDaFogueira"
	mapa.add_child(r)
	r.global_position = Vector3(1988.8, mapa.lugares.patio.y, -146.6)
	r.set_meta("fogo", r.global_position + Vector3(0, 0.08, 0))
	var pecas := [[Vector3(0.6, 0.75, 2.1), Vector3(4.6, 1.5, 0.5), 0.0, "old_stone_wall_2k"], [Vector3(-1.2, 1.65, 2.1), Vector3(1.0, 0.5, 0.5), 0.0, "old_stone_wall_2k"],
		[Vector3(0, 0.02, 0), Vector3(1.5, 0.05, 1.4), 0.4, "burned_ground_01_1k"]]
	for i in 4:
		pecas.append([Vector3(0.22 * cos(i * 1.6), 0.10, 0.22 * sin(i * 1.6)), Vector3(0.62, 0.11, 0.11), i * 0.85, "pine_bark_1k"])
	for i in 9:
		pecas.append([Vector3(0.68 * cos(i * 0.7), 0.08, 0.68 * sin(i * 0.7)), Vector3(0.24, 0.20, 0.20), i * 1.3, "rock_08_1k"])
	for q: Array in pecas:
		var m := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = q[1]
		var s := StandardMaterial3D.new()
		s.albedo_texture = load("res://assets/environments/texturas/%s/cor.jpg" % q[3])
		s.albedo_color = Color(0.62, 0.60, 0.62) if q[3] != "pine_bark_1k" else Color(0.22, 0.20, 0.20)
		s.uv1_triplanar = true
		s.uv1_scale = Vector3.ONE * 0.8
		s.roughness = 0.95
		b.material = s
		m.mesh = b
		m.position = q[0]
		m.rotation.y = q[2]
		r.add_child(m)
		if q[3] == "old_stone_wall_2k":
			m.create_convex_collision()
	return r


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
		_cor(g, cor)
	return g


## Ela pediu que ele a seguisse, e espera na beira do pátio.
func _segue(l: Dictionary) -> void:
	seguindo = true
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
	lio.caminho.assign([l.patio + Vector3(-6.6, 0, 0.6), l.patio + Vector3(-6.9, 0, 0.6)])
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
