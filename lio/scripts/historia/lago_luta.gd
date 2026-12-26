## O lago e a cabana. A luz o conduz até a margem e apaga, e a água devolve quem ficou nela. Três candeias de um poste seguram os afogados:
## cada par aceso faz a água recuar e mostra um caminho de pedra, primeiro o da ilha, depois o da enseada, que leva à cabana de quem estudava as letras.
## Cada candeia acesa guarda a lembrança de uma mulher que a apagou ao passar. A última porta só se fecha do jeito dela: apagar e correr.
class_name LagoLuta
extends Node

const DX := 1200.0
## Poucos, e cada luta com um motivo: na praia ele aprende o que são; no pesqueiro guardam a candeia; no fim, o mais velho tenta apagar a última.
const PRAIA := [["afogado"], ["afogado_lama", "afogado"]]
const PESCA := [["afogado_lama", "afogado"]]
const ULTIMA := [["afogado_velho", "afogado"]]
const VOLTAM := [[19.6, 36.4, "afogado"], [21.6, 40.4, "afogado_lama"], [21.0, 45.6, "afogado"]]     ## onde ficam os que se erguem depois, na beira da luz
const FECHA := 13.0                     ## segundos até a água cobrir a enseada
const NO_BAU := {"lago": {"itens": [["erva", 1]], "experiencia": 60}, "cabana": {"itens": [["pocao", 1], ["erva", 2]]}}

var cap: Capitulo1
var _mapa: RegiaoMapa
var _molhados: Array[Caminhante] = []
var _gota := 0.0
var _na_agua := false
var _travas := {}                       ## o que a água cobre: nome -> corpo que não deixa passar
var _disse := {}
var _voltaram: Array[Caminhante] = []
var _sobe: Tween                         ## a água mudando de altura
var _guia: Vagalumes
var correndo := false                   ## a candeia da praia está apagada e a água sobe

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


## Ponto do mapa do Blender (leste, norte, altura) no mundo.
static func p(x: float, y: float, h := 0.0) -> Vector3:
	return Vector3(x + DX, h, -y)


## Entra no cenário e o deixa como a partida estava.
func _entra() -> void:
	mundo.preparar("lago")
	_mapa = await cap.passar_para("lago")
	mundo.largar("mata")
	lio.cajado_visivel(true)
	mundo.atmosfera.mudar("noite")
	if _travas.is_empty():
		_travas.vau = _trava(p(12.6, 53.4), p(16, 53.4), 4.5)
		await get_tree().physics_frame
		_alisa()
		_travas.enseada = _trava(p(8.0, 61.4), p(13.5, 66.2), 7.0)
		for n: String in _mapa.baus:
			cap.bau(_mapa.baus[n], NO_BAU[n])
		var barco := cap.coisa("barco_inacabado", _mapa.lugares.barcos + Vector3(1.1, 0.9, 0.2), 1.6, "")
		barco.ativo = true
	for n: String in _mapa.candeias:
		if (cap.feito("candeia_" + n) or cap.etapa > Capitulo1.Etapa.LAGO) and not (n == "praia" and _passou()):
			_mapa.candeias[n].acender(0.0)
	_agua(0.0)


## As quinas das lajes da enseada prendiam o pé no meio da corrida: um piso invisível e manso passa rente ao topo delas.
func _alisa() -> void:
	var c := Curve3D.new()
	for q in _trecho(p(3.6, 55.6), p(15.4, 67.4)):
		c.add_point(q * Vector3(1, 0, 1))
	var n := int(c.get_baked_length() / 0.5)
	var topo: Array[float] = []
	for i in n + 1:
		var h := -INF
		for k in range(-3, 4):
			var s := clampf(i * 0.5 + k * 0.2, 0.0, c.get_baked_length())
			var lado := (c.sample_baked(s + 0.3) - c.sample_baked(maxf(s - 0.3, 0.0))).normalized().cross(Vector3.UP)
			for x: float in [-0.75, -0.5, -0.25, 0.0, 0.25, 0.5, 0.75]:
				h = maxf(h, cap.no_chao(c.sample_baked(s) + lado * x).y)
		topo.append(h)
	var manso := topo.duplicate()
	for i in n + 1:
		var soma := 0.0
		for k in range(-2, 3):
			soma += topo[clampi(i + k, 0, n)]
		manso[i] = soma / 5.0
	for i in n:
		var a := c.sample_baked(i * 0.5) + Vector3(0, manso[i] - 0.13, 0)
		var b := c.sample_baked(i * 0.5 + 0.5) + Vector3(0, manso[i + 1] - 0.13, 0)
		var f := BoxShape3D.new()
		f.size = Vector3(1.9, 0.3, a.distance_to(b) + 0.12)
		_mapa._corpo(f, Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5))


## Do outro lado: a candeia da praia ficou apagada e a água fechou atrás dele.
func _passou() -> bool:
	return cap.feito("travessia") or cap.etapa > Capitulo1.Etapa.LAGO


func _fecha_a_enseada() -> void:
	if not is_instance_valid(_travas.get("enseada")):
		_travas.enseada = _trava(p(8.0, 61.4), p(13.5, 66.2), 7.0)


func _trava(onde: Vector3, para: Vector3, larga: float) -> StaticBody3D:
	var f := BoxShape3D.new()
	f.size = Vector3(larga, 5.0, 0.4)
	var c := _mapa._corpo(f, Transform3D(Basis.looking_at((para - onde) * Vector3(1, 0, 1), Vector3.UP), onde))
	return c


func _acesas() -> int:
	return _mapa.candeias.values().filter(func(c: Candeia) -> bool: return c.acesa).size()


## A água vai para a altura que as candeias mandam.
func _agua(s: float) -> void:
	var n := _acesas()
	var y: float = _mapa.agua_baixa[1] if n >= 3 else _mapa.agua_baixa[0] if n == 2 else _mapa._lista("lago")[0][1]
	if _sobe:
		_sobe.kill()
	if s > 0.0:
		_sobe = create_tween()
		_sobe.tween_property(_mapa.lago, "position:y", y, s).set_trans(Tween.TRANS_SINE)
	else:
		_mapa.lago.position.y = y
	if n >= 2:
		_abre("vau")


func _abre(qual: String) -> void:
	if is_instance_valid(_travas.get(qual)):
		_travas[qual].queue_free()
	_travas[qual] = null


# ------------------------------------------------------------------ o lago

func lago(_retomou: bool) -> void:
	await _entra()
	var l := _mapa.lugares
	if cap.feito("travessia"):
		cap.volta_ao_jogo("noite", cap.no_chao(l.outro_lado + Vector3.UP) + Vector3(0, 0.1, 0), Vector3(1, 0, -0.6))
		return
	if cap.feito("praia"):
		cap.volta_ao_jogo("noite", cap.no_chao(l.praia + Vector3(-3, 1, 0)), Vector3(1, 0, 0))
	else:
		cap.volta_ao_jogo("noite", l.entrada + Vector3(0, 0.15, 0), Vector3(0.2, 0, -1))
		await _chega(l)
		await _apaga(l)
		await _luta_da_praia(l)
		cap.marcar("praia")
		mundo.atmosfera.mudar("noite", 14.0)
		await cap.espera(1.4)
		cap.pensar("nao_eram_bichos")
		await cap.espera(3.6)
	_ajuda(l)
	if not cap.feito("velho"):
		await _candeias(l)
		await _ultima(l)
		cap.marcar("velho")
	await _porta(l)


func _trecho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	var c: PackedVector3Array = _mapa.caminhos.trilha
	var a := 0
	var b := 0
	for i in c.size():
		if c[i].distance_to(de) < c[a].distance_to(de):
			a = i
		if c[i].distance_to(ate) < c[b].distance_to(ate):
			b = i
	return c.slice(a, b + 1)


func _chega(l: Dictionary) -> void:
	cap.acender_luz(l.entrada + Vector3(0.4, 1.6, -4.5))
	cap.luz.conduzir(_trecho(l.entrada, l.praia))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.mirante) < 4.0)
	cap.pensar("lago")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.praia) < 7.0)


## A luz vai até o fim do píer e some. O silêncio chega antes deles.
func _apaga(l: Dictionary) -> void:
	var lago_ := _mapa.lago
	cap.luz.passear([l.pier + Vector3(0.5, 1.7, 0), l.pier_fim + Vector3(-0.8, 1.5, 0), l.pier_fim + Vector3(1.8, 0.9, 0)] as Array[Vector3], 4.2)
	await cap.espera(4.3)
	cap.luz.apagar(0.9)
	lago_.anel(l.pier_fim + Vector3(1.8, 0, 0), 1.6)
	Sons.tocar("estranho", l.pier_fim, 4.0)
	Sons.ate(cap.som_da_noite, -60.0, 0.8)
	mundo.atmosfera.mudar("luar", 6.0)
	create_tween().tween_property(lago_, "sombra", 1.0, 5.0)
	await cap.espera(1.6)
	cap.pensar("calou")
	for i in 9:
		lago_.anel(p([16.5, 17.2, 16.0][i % 3], [34.0, 43.0, 48.0][i % 3]) + Vector3(randf_range(-1.6, 1.0), 0, randf_range(-1.0, 1.0)), 0.6 + 0.12 * i)
		await cap.espera(0.42)


func _luta_da_praia(l: Dictionary) -> void:
	var disse := [false]
	_na_agua = true
	cap.combate.golpeou.connect(func(_g: String, _n: int) -> void:
		for c in _molhados:
			if is_instance_valid(c) and c._casca > 0.0 and cap.combate.arma == "cajado" and lio.global_position.distance_to(c.global_position) < 3.2 and not disse[0]:
				disse[0] = true
				cap.pensar("resvala")
				tela.licao("Trocar de arma", "1  cajado\n2  mãos", "")
				cap.ate(func() -> bool: return cap.combate.arma == "maos" or not _na_agua, tela.fecha_licao))
	await _luta(PRAIA, l.praia + Vector3(-2.0, 0, 0), Vector3(1, 0, 0), [[16.5, 34.0], [17.2, 43.0], [16.0, 48.5]])


## Uma luta à beira da água: `de_onde` são pontos do mapa, já no fundo.
func _luta(ondas: Array, volta: Vector3, olha: Vector3, de_onde: Array) -> void:
	var b := Batalha.criar(cap, cap.no_chao(volta + Vector3.UP), olha)
	b.chega = _sai_da_agua
	_na_agua = true
	await b.lutar(ondas, de_onde.map(func(q: Array) -> Vector3: return cap.no_chao(p(q[0], q[1], 0.0))))
	_na_agua = false
	_molhados.clear()


func _sai_da_agua(c: Caminhante, k: int) -> void:
	_molhados.append(c)
	await cap.espera(0.5 + 0.9 * k)
	if not is_instance_valid(c):
		return
	for i in 3:
		_mapa.lago.anel(c.global_position, 1.8 - 0.4 * i)
		await cap.espera(0.18)
	Sons.tocar("riacho", c.global_position, 2.0, 1.3)


func _process(dt: float) -> void:
	if not _na_agua or not _mapa:
		return
	_gota -= dt
	if _gota > 0.0:
		return
	_gota = 0.34
	for c in _molhados:
		if is_instance_valid(c) and _mapa.lago.funda(c.global_position) > 0.05 and c.velocity.length() > 0.3:
			_mapa.lago.anel(c.global_position, 0.75)


# ------------------------------------------------------------------ as candeias

func _candeias(l: Dictionary) -> void:
	for n: String in _mapa.candeias:
		if not _mapa.candeias[n].acesa:
			_poste(n)
	if not cap.feito("azeite"):
		_casa_de_barcos(l)
	cap.coisa("pedra_nomes", l.pedra_nomes, 1.7, "")
	_avisa("vau_fundo", l.vau, "vau")
	_avisa("enseada_funda", l.enseada, "enseada")
	if not cap.feito("pesca"):
		_emboscada(l)
	_guia = Vagalumes.new()
	_guia.lio = lio
	_mapa.add_child(_guia)
	var mostra := ""
	while _acesas() < 3 or cena.ativa:
		var agora := _proxima() if not cena.ativa and not cap.batalha else mostra
		if agora != mostra:
			mostra = agora
			_mostra_o_caminho(agora)
		await get_tree().physics_frame
	# com as três acesas o caminho dele é de volta: a passagem da enseada sai da praia
	cap.objetivo("voltar_praia")
	_guia.guiar(_ate_la("praia", l.praia), _pisa)


## O que falta agora, numa ordem só: o azeite, a praia, o pesqueiro e, com a água baixa, a ilha.
func _proxima() -> String:
	if not cap.feito("azeite"):
		return "barcos"
	for n: String in ["praia", "pesca", "ilha"]:
		if not _mapa.candeias[n].acesa:
			return n
	return ""


## Os vaga-lumes se juntam no caminho até lá, e o objetivo diz o nome do lugar.
func _mostra_o_caminho(para: String) -> void:
	if para == "":
		return
	cap.objetivo("candeia_" + para)
	var fim: Vector3 = _mapa.lugares.azeite if para == "barcos" else _mapa.lugares["candeia_" + para]
	_guia.guiar(_ate_la(para, fim), _pisa)


## Do lugar em que ele está até o fim do ramo `para`, sempre por cima das trilhas: volta pelo ramo dele, segue a trilha e entra no outro.
func _ate_la(para: String, fim: Vector3) -> PackedVector3Array:
	var t: PackedVector3Array = _mapa.caminhos.trilha
	var aqui := lio.global_position
	var ramo := ""
	var perto := _no(t, aqui)
	for n: String in ["pesca", "barcos", "ilha"]:
		var c: PackedVector3Array = _mapa.caminhos[n]
		var k := _no(c, aqui)
		if c[k].distance_to(aqui) < (t[perto].distance_to(aqui) if ramo == "" else _mapa.caminhos[ramo][_no(_mapa.caminhos[ramo], aqui)].distance_to(aqui)):
			ramo = n
	var pontos := PackedVector3Array([aqui])
	if ramo == para:
		var c: PackedVector3Array = _mapa.caminhos[para]
		pontos.append_array(c.slice(_no(c, aqui)))
	else:
		var de := perto
		if ramo != "":
			var c: PackedVector3Array = _mapa.caminhos[ramo].slice(0, _no(_mapa.caminhos[ramo], aqui) + 1)
			c.reverse()
			pontos.append_array(c)
			de = _no(t, c[-1])
		var ate: int = _no(t, _mapa.caminhos[para][0] if _mapa.caminhos.has(para) else fim)
		var meio := t.slice(mini(de, ate), maxi(de, ate) + 1)
		if de > ate:
			meio.reverse()
		pontos.append_array(meio)
		if _mapa.caminhos.has(para):
			pontos.append_array(_mapa.caminhos[para])
	pontos.append(fim)
	return pontos


func _no(c: PackedVector3Array, q: Vector3) -> int:
	var k := 0
	for i in c.size():
		if c[i].distance_squared_to(q) < c[k].distance_squared_to(q):
			k = i
	return k


## Com a primeira acesa, ele procura com os olhos a seguinte: do outro lado da água, o poste do pesqueiro.
func _olha_a_seguinte() -> void:
	var de := lio.global_position
	var c := (_mapa.candeias.pesca as Candeia).global_position
	var v := ((c - de) * Vector3(1, 0, 1)).normalized()
	cena.comeca()
	cena.plano(de - v * 2.4 + v.cross(Vector3.UP) * 0.9 + Vector3(0, 2.1, 0), c, c - v * 13.0 + Vector3(0, 2.0, 0), c - Vector3(0, 0.4, 0), 6.0, 46, 30)
	await cena.espera(5.0)
	cena.termina()


func _casa_de_barcos(l: Dictionary) -> void:
	var folha := cap.coisa("folha_candeias", l.folha_candeias, 1.5, "alcancar", "Ler o bilhete")
	folha.usado.connect(func() -> void:
		if not folha.ativo or not lio.controlavel:
			return
		folha.ativo = false
		lio.controlavel = false
		cap.calar()
		await Folha.abrir(cap, "candeias").fechou
		lio.controlavel = true
		cap.pensar("li_candeias"))
	var azeite := cap.coisa("azeite", l.azeite, 1.5, "alcancar", "Pegar o azeite")
	azeite.usado.connect(func() -> void:
		if not azeite.ativo:
			return
		azeite.ativo = false
		cap.marcar("azeite"))


func _poste(n: String) -> void:
	var c: Candeia = _mapa.candeias[n]
	var i := cap.coisa("candeia_" + n, _mapa.lugares["candeia_" + n] + Vector3(0, 1.3, 0), 1.7, "alcancar", "Acender" if cap.feito("azeite") else "Examinar")
	i.usado.connect(func() -> void:
		if c.acesa or cap.batalha or cena.ativa:
			return
		if not cap.feito("azeite"):
			cap.pensar("candeia_seca")
			return
		i.ativo = false
		await _acende(n))
	cap.ate(func() -> bool: return cap.feito("azeite"), func() -> void:
		if is_instance_valid(i):
			i.acao = "Acender")


## Duas pancadas na pederneira e o pavio pega. Com duas acesas a água recua, e a câmera mostra onde.
func _acende(n: String) -> void:
	var c: Candeia = _mapa.candeias[n]
	for k in 2:
		Sons.tocar("pederneira", c.global_position, -3.0, randf_range(0.94, 1.06))
		EfeitosGolpe.faiscas(mundo, c.global_position, Vector3.UP, Color(1.0, 0.50, 0.16), 7, 1.5, 0.005, 60.0)
		await cap.espera(0.55)
	c.acender()
	cap.marcar("candeia_" + n)
	await cap.espera(1.8)
	if _acesas() == 1:
		_lembra(n)
	match _acesas():
		1:
			cap.pensar("praia_acesa")
			if n == "praia" and not cap.batalha:
				await cap.espera(2.6)
				cap.pensar("falta_pesca")
				await _olha_a_seguinte()
		2:
			await _agua_recua("vau", p(5.0, 47.0, 4.2), p(20.0, 52.0, -0.7), p(8.0, 49.4, 3.4), p(24.0, 49.5, -0.6))
			cap.pensar("agua_baixou")
			_lembra(n)
		3:
			await _agua_recua("enseada", p(2.0, 54.0, 4.0), p(10.0, 63.5, -1.0), p(4.0, 56.6, 3.0), p(12.0, 65.0, -0.9))
			_lembra(n)


func _agua_recua(_qual: String, de: Vector3, olha: Vector3, ate: Vector3, olha2: Vector3) -> void:
	var antes := cap.batalha
	if antes:
		_agua(5.0)
		return
	cena.comeca()
	Sons.tocar("riacho", _mapa.lago.global_position, 4.0, 0.7)
	cena.plano(de, olha, ate, olha2, 6.4, 50, 44)
	await cena.espera(0.8)
	_agua(4.6)
	await cena.espera(5.4)
	cena.termina()


## Diz uma vez por que não dá para passar.
func _avisa(frase: String, onde: Vector3, trava: String) -> void:
	cap.ate(func() -> bool: return _travas.get(trava) == null or (lio.global_position.distance_to(onde) < 3.0 and not cap.batalha), func() -> void:
		if _travas.get(trava) != null and not _disse.has(frase) and _acesas() < 3:
			_disse[frase] = true
			cap.pensar(frase))


## No pesqueiro a água é rasa e eles vêm por dois lados.
func _emboscada(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.pesca) < 6.0 and not cap.batalha and not cena.ativa)
	await _luta(PESCA, l.pesca + Vector3(-1.0, 0, 0.6), Vector3(0.2, 0, -1), [[41.5, 24.0], [50.5, 26.0], [46.0, 26.5]])
	cap.marcar("pesca")


# ------------------------------------------------------------------ sem água, eles não têm onde ficar

func _ultima(l: Dictionary) -> void:
	await cap.ate(func() -> bool: return lio.global_position.x < p(10.0, 0).x and lio.global_position.distance_to(l.praia) < 14.0 or cap._perto(l.enseada, 5.0))
	cap.objetivo("")
	_guia.apagar()
	mundo.atmosfera.mudar("luar", 3.0)
	create_tween().tween_property(_mapa.lago, "sombra", 1.0, 3.0)
	cap.pensar("sem_onde")
	await cap.espera(2.0)
	await _luta(ULTIMA, l.praia + Vector3(-3.0, 0, 0), Vector3(1, 0, 0), [[17.0, 40.0], [16.5, 33.0], [16.0, 48.0]])
	mundo.atmosfera.mudar("noite", 10.0)
	await cap.espera(1.2)
	cap.pensar("velho_caiu")
	await cap.espera(2.4)


# ------------------------------------------------------------------ a mulher que apagava as candeias

## Por onde ela seguiu depois de apagar cada uma.
func _rota(n: String) -> PackedVector3Array:
	var l := _mapa.lugares
	match n:
		"pesca":
			return PackedVector3Array([l.candeia_pesca + Vector3(-1.0, 0, 0.9), p(41.0, 27.0), p(35.5, 36.0), p(32.4, 43.6)])
		"ilha":
			return PackedVector3Array([l.candeia_ilha + Vector3(-1.0, 0, 0.7), p(24.0, 49.5), p(16.0, 53.0), l.vau + Vector3(-1.5, 0, 0.6), p(8.8, 46.6)])
	return PackedVector3Array([l.candeia_praia + Vector3(-0.9, 0, 0.9), p(6.6, 49.0), p(6.0, 59.5), p(9.6, 63.0), l.outro_lado, l.outro_lado + Vector3(4.5, 0, -4.5)])


## O chão, ou a água por cima dele: ela corre onde então havia passagem.
func _pisa(q: Vector3) -> Vector3:
	var c := cap.no_chao(Vector3(q.x, 1.0, q.z))
	c.y = maxf(c.y, _mapa.lago.altura() - 0.12)
	return c


func _dela(onde: Vector3) -> Array:
	var ela: Node3D = load("res://assets/characters/sonho/mae_breu.glb").instantiate()
	var luz := ShaderMaterial.new()
	luz.shader = load("res://shaders/mago_luz.gdshader")
	luz.set_shader_parameter("cor", GiganteLuz.COR)
	luz.set_shader_parameter("ruido", GiganteLuz._ruido())
	luz.set_shader_parameter("aura", 1.0)
	luz.set_shader_parameter("forca", 0.0)
	for m: MeshInstance3D in ela.find_children("*", "MeshInstance3D", true, false):
		m.material_override = luz
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(ela)
	ela.global_position = onde
	var anda: AnimationPlayer = ela.find_child("AnimationPlayer")
	anda.get_animation("correr").loop_mode = Animation.LOOP_LINEAR
	return [ela, luz, anda]


func _brilha(luz: ShaderMaterial, de: float, para: float, s: float) -> Tween:
	var t := create_tween()
	t.tween_method(func(k: float) -> void: luz.set_shader_parameter("forca", k), de, para, s)
	return t


## A lembrança da candeia: a mulher de luz a apaga e corre, com alguma coisa atrás dela debaixo da água. O jogador continua solto.
func _lembra(n: String) -> void:
	if _disse.get("lembra_" + n, false):
		return
	_disse["lembra_" + n] = true
	var mapa := _mapa
	var c: Candeia = mapa.candeias[n]
	var rota := _rota(n)
	var d: Array = _dela(_pisa(rota[0]))
	var ela: Node3D = d[0]
	var para := c.global_position - ela.global_position
	ela.rotation.y = atan2(para.x, para.z)
	d[2].play("alcanca")
	Sons.tocar("luz_surge", ela.global_position, -8.0, 1.2)
	_brilha(d[1], 0.0, 1.5, 0.9)
	await cap.espera(1.3)
	c.lembrar(3.4)
	await cap.espera(0.7)
	d[2].play("correr", 0.25)
	var curva := Curve3D.new()
	for i in rota.size():
		var tan := (rota[mini(i + 1, rota.size() - 1)] - rota[maxi(i - 1, 0)]) / 6.0
		curva.add_point(rota[i] * Vector3(1, 0, 1), -tan * Vector3(1, 0, 1), tan * Vector3(1, 0, 1))
	var tudo := curva.get_baked_length()
	var s := 0.0
	var anel := 0.0
	var some := false
	while s < tudo and mapa == _mapa:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		s += 5.2 * dt
		anel -= dt
		var aqui := _pisa(curva.sample_baked(minf(s, tudo), true))
		var rumo := aqui - ela.global_position
		ela.global_position = Vector3(aqui.x, lerpf(ela.global_position.y, aqui.y, 0.25), aqui.z)
		if Vector2(rumo.x, rumo.z).length() > 0.01:
			ela.rotation.y = lerp_angle(ela.rotation.y, atan2(rumo.x, rumo.z), 0.15)
		if anel <= 0.0:
			anel = 0.26
			mapa.lago.anel(aqui, 0.5)
			# o que vinha atrás; na praia ele para no meio, porque a água já tinha fechado
			var atras := s - 5.5
			if atras > 0.0 and (n != "praia" or atras < tudo * 0.45):
				mapa.lago.anel(curva.sample_baked(atras, true) + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)), 1.5)
		if not some and s > tudo - 4.0:
			some = true
			_brilha(d[1], 1.5, 0.0, 0.8)
	ela.queue_free()
	_disse["lembra_" + n] = false


# ------------------------------------------------------------------ a porta: apagar e correr

func _porta(l: Dictionary) -> void:
	_fecha_a_enseada()
	_abre("vau")
	var c: Candeia = _mapa.candeias.praia
	create_tween().tween_property(_mapa.lago, "sombra", 1.0, 3.0)
	_erguem()
	await cap.espera(1.2)
	cap.pensar("voltaram")
	cap.objetivo("apagar_e_correr")
	_avisa_a_porta(l)
	var i := cap.coisa("candeia_praia", l.candeia_praia + Vector3(0, 1.3, 0), 1.7, "alcancar", "Apagar")
	while true:
		await i.usado
		i.ativo = false
		await cap.espera(0.5)
		if await _corre(l, c):
			break
		i.ativo = true
	cap.objetivo("")
	cap.marcar("travessia")
	await _fechou(l)


func _erguem() -> void:
	for d: Array in VOLTAM:
		var c := Caminhante.new()
		c.tipo = d[2]
		c.lio = lio
		mundo.add_child(c)
		c.remove_from_group("alvo")
		c.remove_from_group("criatura")
		c.collision_layer = 0
		c.set_physics_process(false)
		c.set_meta("casa", cap.no_chao(p(d[0], d[1], 0.0)))
		c.global_position = c.get_meta("casa") - Vector3(0, 2.6, 0)
		_voltaram.append(c)
		_vigia(c)


## Fica na beira da luz, virado para ele. Se ele chega perto, afunda; com a candeia apagada, vem.
func _vigia(c: Caminhante) -> void:
	var fundo := 2.6
	var anel := 0.0
	var andando := false
	while is_instance_valid(c) and _mapa:
		await get_tree().physics_frame
		if not is_instance_valid(c) or not _mapa:
			return
		var dt := get_physics_process_delta_time()
		var d := (lio.global_position - c.global_position) * Vector3(1, 0, 1)
		var onde := c.global_position
		if correndo:
			var q := onde + d.normalized() * minf(2.8 * dt, maxf(d.length() - 1.0, 0.0))
			onde = Vector3(q.x, 0, q.z)
		var chao := cap.no_chao(Vector3(onde.x, 0.6, onde.z)).y
		# a água por cima da cabeça o leva de volta
		var some := not correndo and d.length() < 5.0 or correndo and _mapa.lago.altura() - chao > 1.25
		fundo = move_toward(fundo, 2.6 if some else 0.0, 1.5 * dt)
		c.global_position = Vector3(onde.x, chao - fundo, onde.z)
		c._rumo = lerp_angle(c._rumo, atan2(d.x, d.z), 0.06)
		c._girar_corpo()
		if andando != correndo:
			andando = correndo
			c._toca("andar" if andando else "parado", 0.3, 1.5 if andando else 1.0)
		anel -= dt
		if anel <= 0.0:
			anel = 0.4 if correndo else 1.7
			if fundo < 2.5:
				_mapa.lago.anel(c.global_position, 0.9)


## Diz por que não vai, cada vez que ele tenta passar com a candeia acesa.
func _avisa_a_porta(l: Dictionary) -> void:
	while _mapa and not cap.feito("travessia"):
		await cap.espera(0.3)
		if _mapa and not correndo and lio.controlavel and lio.global_position.distance_to(l.enseada) < 3.2:
			cap.pensar("atras_de_mim")
			await cap.espera(14.0)


## A candeia apaga, a água volta e eles vêm. true = ele chegou ao outro lado antes de a enseada fechar.
func _corre(l: Dictionary, c: Candeia) -> bool:
	c.apagar(1.2)
	_abre("enseada")
	correndo = true
	cap.luz.passear([l.enseada + Vector3(0, 2.0, 0), l.outro_lado + Vector3(0, 1.7, 0)] as Array[Vector3], 4.0)
	Sons.tocar("riacho", l.enseada, 5.0, 0.7)
	Sons.tocar("estranho", l.pier_fim, 0.0)
	_agua(FECHA)
	var t := 0.0
	var pegou := false
	while t < FECHA and not cap._perto(l.outro_lado, 3.4) and not pegou:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		pegou = t > 2.0 and _voltaram.any(func(k: Caminhante) -> bool: return ((k.global_position - lio.global_position) * Vector3(1, 0, 1)).length() < 1.5 and k.global_position.y > lio.global_position.y - 0.8)
	if cap._perto(l.outro_lado, 3.4):
		return true
	# ele não chega ao fundo: acorda na praia, com a candeia acesa de novo
	lio.controlavel = false
	Sons.tocar("criatura_grito" if pegou else "riacho", lio.global_position, 0.0)
	tela.escurecer(1.0, 0.5)
	await cap.espera(1.1)
	correndo = false
	for k in _voltaram.size():
		_voltaram[k].global_position = _voltaram[k].get_meta("casa") - Vector3(0, 2.6, 0)
	c.acender(0.0)
	_agua(0.3)
	_fecha_a_enseada()
	cap.volta_ao_jogo("noite", cap.no_chao(l.praia + Vector3(-1.0, 1, 0)), Vector3(1, 0, -0.2))
	cap.pensar("de_novo")
	return false


## Do outro lado: a água cobre as pedras e o que vinha atrás; ela, por um instante, também olha para trás.
func _fechou(l: Dictionary) -> void:
	_fecha_a_enseada()
	_agua(5.0)
	await cap.espera(0.5)
	cena.comeca()
	if is_instance_valid(cap.luz):
		cap.luz.apagar(0.6)                        # quem ilumina aqui é ela
	var d: Array = _dela(_pisa(l.outro_lado + Vector3(0.1, 0, -1.5)))
	var ela: Node3D = d[0]
	ela.rotation.y = atan2(-7.0, 9.0)
	d[2].play("beira")
	cena.plano(p(19.4, 71.0, 2.2), p(9.0, 61.6, -0.6), p(18.3, 70.2, 1.9), p(8.6, 60.8, -0.5), 6.5, 50, 45)
	_brilha(d[1], 0.0, 1.3, 1.4)
	for i in 4:
		await cena.espera(0.7)
		_mapa.lago.anel(p(8.0 + 0.5 * i, 58.5 + 0.7 * i), 1.6 - 0.35 * i)
	await cena.espera(1.6)
	cap.pensar("fechou_a_porta")
	await cena.espera(2.0)
	_brilha(d[1], 1.3, 0.0, 1.0)
	await cena.espera(1.0)
	ela.queue_free()
	cena.termina()
	correndo = false
	for c in _voltaram:
		c.queue_free()
	_voltaram.clear()
	create_tween().tween_property(_mapa.lago, "sombra", 0.0, 6.0)
	await cap.espera(1.5)


# ------------------------------------------------------------------ a luz ajuda

## O que falta fazer: [onde, fala].
func _o_que_falta(l: Dictionary) -> Array:
	if cap.feito("velho"):
		return [l.candeia_praia + Vector3(-0.8, 2.0, 0.6), "ajuda_apagar"]
	if not cap.feito("azeite"):
		return [l.azeite + Vector3(0, 0.9, 0.6), "ajuda_azeite"]
	for n: String in ["praia", "pesca", "ilha"]:
		if not _mapa.candeias[n].acesa:
			return [l["candeia_" + n] + Vector3(-0.8, 2.0, 0.6), "ajuda_candeias"]
	return [l.praia + Vector3(0, 1.8, 0), ""]


## Ela volta fraca depois da primeira luta. Deixa procurar; se ele demora, comenta; se ainda assim para, vai até o lugar, espera e volta.
func _ajuda(l: Dictionary) -> void:
	cap.acender_luz(lio.global_position + Vector3(1.1, 2.0, 0.9))
	Sons.tocar("luz_surge", lio.global_position, -8.0)
	await cap.espera(2.1)
	create_tween().tween_property(cap.luz, "forca", 0.45, 1.5).set_trans(Tween.TRANS_SINE)
	if not cap.feito("candeia_praia") and not cap.batalha:
		cap._voz("ajuda_candeias")
	var sem := 0.0
	var parado := 0.0
	var falou := false
	var conta := ""
	var antes := lio.global_position
	while _mapa and not cap.feito("travessia"):
		await cap.espera(0.5)
		if not _mapa or correndo or cap.batalha or cena.ativa or not lio.controlavel:
			parado = 0.0
			continue
		var agora := "%s %s %d" % [cap.feito("azeite"), cap.feito("velho"), _acesas()]
		if agora != conta:
			conta = agora
			sem = 0.0
			falou = false
		sem += 0.5
		parado = parado + 0.5 if lio.global_position.distance_to(antes) < 0.25 else 0.0
		antes = lio.global_position
		var falta := _o_que_falta(l)
		if sem > 45.0 and not falou:
			falou = true
			if falta[1] != "":
				cap._voz(falta[1])
			if cap.feito("velho"):
				_lembra("praia")
		elif sem > 75.0 and parado >= 8.0:
			await cap.espera(cap.templo._voa(falta[0]))
			var ate := Time.get_ticks_msec() + 14000
			await cap.ate(func() -> bool: return lio.global_position.distance_to(falta[0]) < 4.0 or Time.get_ticks_msec() > ate or correndo)
			sem = 30.0
			falou = not cap.feito("velho")
			parado = 0.0
		elif cap.luz.global_position.distance_to(lio.global_position) > 5.0:
			await cap.espera(cap.templo._voa(lio.global_position + Vector3(1.1, 2.0, 0.9)))


# ------------------------------------------------------------------ a cabana

func cabana(retomou: bool) -> void:
	if retomou:
		await _entra()
		var o: Vector3 = _mapa.lugares.outro_lado
		cap.volta_ao_jogo("noite", cap.no_chao(o + Vector3.UP) + Vector3(0, 0.1, 0), Vector3(1, 0, -0.6))
	mundo.preparar("carvoaria")
	var l := _mapa.lugares
	if not is_instance_valid(cap.luz) or cap.luz.forca < 0.2:
		cap.acender_luz(lio.global_position + Vector3(2.5, 1.6, -3.0))
	cap.objetivo("cabana")
	cap.luz.conduzir(_trecho(l.outro_lado, l.porta + Vector3(-4.0, 0, 3.0)))
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.porta) < 9.5)
	# ela entra primeiro, e a casa responde
	cap.luz.passear([l.porta + Vector3(0.0, 1.5, 1.6), l.porta + Vector3(0.05, 1.45, -0.4), l.manual + Vector3(-0.8, 0.75, 0.3)] as Array[Vector3], 4.4)
	await cap.espera(3.2)
	_mapa.velas.acender(true, 4.2)                 # uma a uma, da porta para o fundo
	Sons.tocar("luz_surge", l.manual, -10.0, 1.2)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.cabana) < 2.6)
	cap.pensar("outra_casa")
	cap.objetivo("vasculhar")
	cap.coisa("estante", l.cabana + Vector3(-0.4, 1.2, -1.75), 1.5)
	cap.coisa("lareira_fria", l.cabana + Vector3(-2.4, 0.5, -0.35), 1.5, "abaixar")
	var copia := cap.coisa("copia_carta", l.cabana + Vector3(0.45, 1.05, -1.75), 1.5, "alcancar", "Ler o papel dobrado")
	copia.usado.connect(func() -> void:
		if not copia.ativo:
			return
		copia.ativo = false
		lio.controlavel = false
		cap.calar()
		await Folha.abrir(cap, "copia_carta").fechou
		lio.controlavel = true
		cap.pensar("li_copia"))
	var manual := cap.coisa("manual", l.manual, 1.6, "", "Ler")
	await manual.usado
	manual.ativo = false
	cap.calar()
	lio.controlavel = false
	var f := Folha.abrir(cap, "manual")
	await f.fechou
	lio.controlavel = true
	cap.pensar("li_manual")
	await cap.espera(4.4)
	cap._voz("ajudar", "voz_2")
	await cap.espera(3.2)
	cap.luz.passear([l.manual + Vector3(-0.8, 1.0, 1.0), l.porta + Vector3(0.05, 1.5, 0.2), l.porta + Vector3(-1.8, 1.7, 2.6)] as Array[Vector3], 3.6)
	await cap.espera(3.0)
	cap.objetivo("subir")
	cap.luz.conduzir(_trecho(l.porta + Vector3(-5.0, 0, 1.0), l.saida))
	await cap.ate(func() -> bool: return lio.global_position.z < l.saida.z + 3.0)
	await _larga_o_lago()


## Atrás da cabana a trilha segue para a carvoaria.
func _larga_o_lago() -> void:
	lio.controlavel = false
	tela.escurecer(1.0, 0.9)
	await cap.espera(1.0)
	for n: String in cap._coisas.keys():
		if is_instance_valid(cap._coisas[n]) and absf(cap._coisas[n].global_position.x - DX) < 200.0:
			cap._coisas[n].queue_free()
			cap._coisas.erase(n)
	_mapa = null
	_travas.clear()
