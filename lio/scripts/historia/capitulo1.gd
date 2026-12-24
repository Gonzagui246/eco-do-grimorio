## Capítulo 1: a lenha e a lareira (inverno.gd), o sonho com a mãe, a noite em que a luz o chama até a casa do velho,
## a casa vazia, o que o avô escondeu e a partida (volta.gd), com a manhã do rastro e do treino nos bonecos antes dela; depois, na estrada,
## a caça e a fogueira (cacada.gd), o lago e a cabana (lago_luta.gd), a carvoaria (carvoaria.gd), o templo (templo.gd) e a aldeia queimada com o seu mestre (aldeia.gd).
## Cada etapa é uma função que espera o jogador; o progresso fica salvo entre elas. Os textos estão em textos/capitulo1.json.
class_name Capitulo1
extends Node

signal etapa_mudou(etapa: int)

enum Etapa { LENHA, LAREIRA, DESCANSO, SONHO, LUZ, CASA_VAZIA, VOLTA, MANHA, TREINO, PARTIDA, LEBRE, FOGUEIRA, LAGO, CABANA, CARVOARIA, TEMPLO, ALDEIA, MESTRE, FIM }
const SALVO := "capitulo1_carvoaria.json" ## na pasta da partida (Progresso.arquivo); o nome muda quando a ordem das etapas muda
const SALVO_ANTES := "capitulo1_volta.json"     ## o de antes da carvoaria: a partida continua de onde estava
const TEXTOS := "res://textos/capitulo1.json"
const FILMES := "res://assets/filmes/"
const FIXAS := ["lareira", "escritos", "bau", "cama_cedo", "pele", "carvalho", "boneco_pequeno", "cavalinho", "chamine", "poco"]     ## o que existe no mundo o capítulo todo
const CAMA := Vector3(2.45, 0, 2.02)              ## quadril do Lio deitado; a cabeça fica para o fundo da casa

var mundo: Mundo
var tela := Interface.new()
var cena := Cutscene.new()
var luz: LuzGuia
var etapa := Etapa.LENHA
var inverno := Inverno.new()
var volta := Volta.new()
var cacada := Cacada.new()
var lago_luta := LagoLuta.new()
var carvoaria := Carvoaria.new()
var templo := Templo.new()
var aldeia := Aldeia.new()
var batalha: Batalha                     ## a luta marcada que está acontecendo
var textos: Dictionary
var _bonecos: Array[BonecoTreino] = []
var _coisas := {}                       ## nome -> Interagivel
var _marcos: Array[String] = []         ## o que já foi feito nesta etapa
var _falando := 0
var _avisou_limite := false
var _vento: AudioStreamPlayer
var som_da_noite: AudioStreamPlayer
@onready var lio: PlayerController = mundo.lio
@onready var combate: CombatComponent = lio.get_node("CombatComponent")


func _ready() -> void:
	textos = JSON.parse_string(FileAccess.get_file_as_string(TEXTOS))
	tela.lio = lio
	add_child(tela)
	cena.tela = tela
	cena.lio = lio
	add_child(cena)
	for parte: Node in [inverno, volta, cacada, lago_luta, carvoaria, templo, aldeia]:
		parte.set("cap", self)
		add_child(parte)
	combate.apanhou.connect(func(_d: int) -> void: tela.ferir(combate.vida / combate.VIDA))
	combate.caiu.connect(_caiu_fora_de_luta)
	for i in mundo.arredores.bonecos.size():
		var b := BonecoTreino.new()
		mundo.arredores.add_child(b)
		b.preparar(mundo.arredores.bonecos[i], [1.0, 1.0, 0.66][i])
		_bonecos.append(b)
	mundo.arredores.bateu_no_limite.connect(_no_limite)
	_vento = Sons.fundo("vento", -20.0)
	som_da_noite = Sons.fundo("noite", -60.0)
	_coisas_do_mundo()


static func etapa_salva() -> int:
	return clampi(int(_salvo().get("etapa", 0)), 0, Etapa.FIM - 1)


static func _salvo() -> Dictionary:
	for nome: String in [SALVO, SALVO_ANTES]:
		var onde := Progresso.arquivo(nome)
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(onde)) if FileAccess.file_exists(onde) else null
		if d is Dictionary:
			if nome == SALVO_ANTES and int(d.get("etapa", 0)) >= Etapa.CARVOARIA:
				d.etapa = int(d.etapa) + 1
			return d
	return {}


func _salvar(e: Etapa) -> void:
	etapa = e
	_grava()
	etapa_mudou.emit(e)


func _grava() -> void:
	var f := FileAccess.open(Progresso.arquivo(SALVO), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"etapa": etapa, "marcos": _marcos}))


## Num trecho comprido, guarda o que já foi feito: quem sai no meio volta dali.
func marcar(nome: String) -> void:
	if not feito(nome):
		_marcos.append(nome)
		_grava()


func feito(nome: String) -> bool:
	return nome in _marcos


func _marcos_salvos(e: int) -> void:
	_marcos.clear()
	var d := _salvo()
	if int(d.get("etapa", -1)) == e:
		_marcos.assign(d.get("marcos", []))


## Deixa anotado que a partida está nesta etapa, com estes marcos: quem testa uma cena entra por aqui.
func comecar_em(e: int, marcos: Array) -> void:
	etapa = e as Etapa
	_marcos.assign(marcos)
	_grava()


## Começa na etapa dada e segue até o fim.
func jogar(desde: int) -> void:
	_marcos_salvos(desde)
	for e in range(desde, Etapa.FIM):
		if e != desde:
			_marcos.clear()
		_salvar(e as Etapa)
		if e == Etapa.LAREIRA or e == Etapa.DESCANSO:
			mundo.preparar("sonho")
		examinaveis(_coisas.keys() if e >= Etapa.MANHA and e <= Etapa.PARTIDA else [])
		if e > Etapa.TREINO:
			for g: String in combate.liberado:
				combate.liberar(g)
		match e:
			Etapa.LENHA: await inverno.lenha()
			Etapa.LAREIRA: await inverno.lareira(desde == e)
			Etapa.DESCANSO: await inverno.descanso()
			Etapa.SONHO: await _sonho()
			Etapa.LUZ: await _noite_da_luz(desde == e)
			Etapa.CASA_VAZIA: await volta.casa_vazia()
			Etapa.VOLTA: await volta.volta()
			Etapa.MANHA: await _manha()
			Etapa.TREINO: await _treino(desde == e)
			Etapa.PARTIDA: await volta.partida(desde == e)
			Etapa.LEBRE: await cacada.caca(desde == e)
			Etapa.FOGUEIRA: await cacada.fogueira(desde == e)
			Etapa.LAGO: await lago_luta.lago(desde == e)
			Etapa.CABANA: await lago_luta.cabana(desde == e)
			Etapa.CARVOARIA: await carvoaria.carvoaria(desde == e)
			Etapa.TEMPLO: await templo.templo(desde == e)
			Etapa.ALDEIA: await aldeia.aldeia(desde == e)
			Etapa.MESTRE: await aldeia.mestre(desde == e)
	await _fim_do_trecho()
	etapa = Etapa.FIM
	etapa_mudou.emit(etapa)


# ------------------------------------------------------------------ falas

## Pensamento do Lio em legenda; um novo interrompe o anterior.
func pensar(chave: String) -> void:
	_falando += 1
	var minha := _falando
	for l: String in textos.pensamentos[chave]:
		tela.legenda(l)
		await espera(Interface.leitura(l) + 0.9)
		if minha != _falando:
			return


## Corta o que ele estiver dizendo: na hora de ler, a legenda ficaria por cima do papel.
func calar() -> void:
	_falando += 1
	tela.legenda("")


func objetivo(chave: String) -> void:
	tela.objetivo(textos.objetivos[chave] if chave != "" else "")


func _voz(chave: String, som := "voz_1") -> void:
	_falando += 1
	Sons.tocar(som, Vector3.INF, -7.0)
	luz.falar()
	tela.legenda(textos.luz[chave], 2.6, true)


func espera(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Espera a condição; com `depois`, serve para deixar algo combinado sem parar a história.
func ate(condicao: Callable, depois := Callable()) -> void:
	while not condicao.call():
		await get_tree().physics_frame
	if depois.is_valid():
		depois.call()


func _perto(p: Vector3, r: float) -> bool:
	return Vector2(lio.global_position.x - p.x, lio.global_position.z - p.z).length() < r


func _no_limite() -> void:
	if not _avisou_limite and not etapa in [Etapa.SONHO, Etapa.LUZ]:
		_avisou_limite = true
		pensar("longe")
		await espera(14.0)
		_avisou_limite = false


# ------------------------------------------------------------------ o que se pode examinar

func coisa(nome: String, onde: Vector3, alcance := 1.7, gesto := "alcancar", acao := "Examinar") -> Interagivel:
	var i := Interagivel.criar(mundo, onde, acao, alcance, gesto)
	_coisas[nome] = i
	i.usado.connect(func() -> void:
		if textos.pensamentos.has(nome):
			pensar(nome))
	return i


func _coisas_do_mundo() -> void:
	var l := mundo.arredores.lugares
	coisa("lareira", Vector3(-2.35, 0.55, -1.72), 1.6, "abaixar")
	coisa("escritos", Vector3(-2.45, 0.92, 0.75), 1.5)
	coisa("bau", Vector3(-1.02, 0.55, -2.35), 1.5, "abaixar")
	coisa("cama_cedo", Vector3(2.30, 0.70, 1.80), 1.5, "", "Descansar")
	coisa("pele", l.varal + Vector3(0, 1.15, 0), 1.6)
	coisa("carvalho", l.carvalho + Vector3(-1.0, 1.0, 0.55), 2.0)
	coisa("boneco_pequeno", _bonecos[2].position + Vector3(0, 0.85, 0), 1.3)
	coisa("cavalinho", l.cavalinho + Vector3(0, 0.15, 0), 1.3, "abaixar")
	coisa("chamine", l.ruina + Vector3(1.75, 1.2, -0.9), 1.5)
	coisa("poco", l.poco + Vector3(0, 0.95, 0), 1.9)


## Marcas de garra que vão da trilha até a ruína.
func _pegadas() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/environments/arredores/pegada.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.6
	mat.render_priority = 1
	var pontos := [Vector2(1.9, -15.6), Vector2(2.7, -16.5), Vector2(3.8, -16.9), Vector2(4.5, -17.7), Vector2(5.6, -18.0), Vector2(6.1, -18.9)]
	for i in pontos.size():
		var p: Vector2 = pontos[i]
		var d := (Vector2(6.4, -19.4) - p).normalized()
		var r := PhysicsRayQueryParameters3D.create(Vector3(p.x, 3, p.y), Vector3(p.x, -3, p.y), 1)
		var h := mundo.get_world_3d().direct_space_state.intersect_ray(r)
		if not h:
			continue
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.46, 0.46)
		m.mesh = q
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mundo.add_child(m)
		var n: Vector3 = h.normal
		var f := (Vector3(d.x, 0, d.y) - n * n.dot(Vector3(d.x, 0, d.y))).normalized()
		m.global_transform = Transform3D(Basis(f.cross(n), f, n), h.position + n * 0.012)


# ------------------------------------------------------------------ o sonho e o despertar

## Cada etapa deixa à vista só o que faz sentido examinar nela.
func examinaveis(nomes: Array) -> void:
	for n: String in _coisas:
		_coisas[n].ativo = n in nomes and n in FIXAS


## A fuga pela aldeia se joga; no oco do carvalho se vê pelos olhos do menino. Depois o Lio acorda de uma vez.
func _sonho() -> void:
	cena.comeca()
	tela.escurecer(1.0, 0.0)
	Sons.ate(_vento, -60.0, 0.1)
	await SonhoJogavel.tocar(self)
	mundo.voltar_para_casa()
	mundo.largar("sonho")
	mundo.atmosfera.mudar("noite")
	mundo.casa.forca_fogo = 0.42
	mundo.arredores.limite_z = -INF
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(true)
	lio.camera.cam.make_current()
	await _no_oco()
	await _acorda()


## A chegada ao carvalho e o oco, ao vivo: dá para olhar em volta, mas não para sair.
func _no_oco() -> void:
	var s := Sonho.new()
	s.mundo = mundo
	s.ao_vivo = true
	s.trecho(Sonho.CHEGA, Sonho.FIM)
	mundo.add_child(s)
	var falas: Array = textos.sonho.duplicate()
	tela.escurecer(0.0, 0.8)
	cena.pulou = false
	while not s.acabou and not cena.pulou:
		if falas and s.instante() >= falas[0][0]:
			var f: Array = falas.pop_front()
			tela.legenda(f[2], f[1])
		await get_tree().process_frame
	tela.escurecer(1.0, 0.0)
	s.desfaz()
	s.queue_free()
	mundo.atmosfera.mudar("noite")
	lio.camera.cam.make_current()


func _acorda() -> void:
	cena.pulou = false
	lio.set_physics_process(false)          # a colisão da cama o empurraria para cima
	lio.teleportar(CAMA, PI)
	lio.cajado_visivel(false)
	lio.animador.tocar("acordar")
	Sons.tocar("susto", Vector3.INF, -3.0, 1.0, 1.05)
	# brasas de um lado, luar do outro: só nele
	var luzes: Array[SpotLight3D] = [_luz_nele(Vector3(1.0, 1.15, 0.75), Color(1.0, 0.55, 0.26), 2.6), _luz_nele(Vector3(3.0, 2.1, 1.0), Color(0.50, 0.66, 1.0), 1.4)]
	# a câmera espera no escuro e ele entra no quadro de uma vez
	cena.plano(CAMA + Vector3(-0.42, 1.42, -1.05), CAMA + Vector3(-0.03, 1.36, -0.16), CAMA + Vector3(-0.50, 1.46, -1.22), CAMA + Vector3(-0.02, 1.40, -0.16), 7.0, 40, 36)
	await cena.espera(0.9)
	tela.escurecer(0.0, 0.25)
	Sons.ate(_vento, -20.0, 2.0)
	Sons.ate(som_da_noite, -22.0, 2.0)
	await cena.espera(1.5)
	tela.legenda(textos.pensamentos.sonho_de_novo[0], 3.8)
	await cena.espera(3.1)
	tela.escurecer(1.0, 0.4)
	await cena.espera(1.0)
	for l in luzes:
		l.queue_free()
	lio.set_physics_process(true)


func _luz_nele(de: Vector3, cor: Color, forca: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = cor
	l.light_energy = forca
	l.spot_range = 5.0
	l.spot_angle = 32.0
	l.light_cull_mask = Mundo.CAMADA_VIVA
	mundo.add_child(l)
	l.look_at_from_position(de, CAMA + Vector3(0, 1.35, -0.1))
	return l


# ------------------------------------------------------------------ a manhã seguinte

func _manha() -> void:
	mundo.atmosfera.mudar("entardecer")
	mundo.casa.forca_fogo = 0.5
	mundo.casa.forca_velas = 1.0
	mundo.casa.esconderijo(false)
	mundo.casa.porta(54.0)
	mundo.arredores.limite_z = -26.3
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(true)
	lio.cajado_visivel(true)
	lio.teleportar(Vector3(-0.9, 0.02, -0.7), deg_to_rad(-125))
	await get_tree().physics_frame
	await get_tree().physics_frame
	_pegadas()
	await _preambulo()
	_poe_o_cachimbo()
	objetivo("rastro")
	var rastro := coisa("rastro", Vector3(3.8, 0.05, -16.9), 2.0, "abaixar", "Examinar rastro")
	await rastro.usado
	rastro.ativo = false
	Sons.musica("", 0, 5.0)
	await espera(9.0)
	pensar("rastro_depois")
	objetivo("voltar_treino")


## Na ruína, perto do cavalinho: o primeiro artefato que vai para o diário.
func _poe_o_cachimbo() -> void:
	if Progresso.tem("cachimbo") > 0 or _coisas.has("cachimbo"):
		return
	var p := no_chao(mundo.arredores.lugares.cavalinho + Vector3(0.85, 0.6, 0.55))
	var m := PecasLenha.criar("cachimbo")
	mundo.arredores.add_child(m)
	m.global_transform = Transform3D(Basis(Vector3.UP, 0.8) * Basis(Vector3.RIGHT, 1.35), p + Vector3(0, 0.02, 0))
	var i := coisa("cachimbo", p + Vector3(0, 0.12, 0), 1.4, "abaixar", "Pegar")
	i.usado.connect(func() -> void:
		if not i.ativo:
			return
		i.ativo = false
		m.queue_free()
		guardar("cachimbo"))


## O bosque de dia e o que sobrou da aldeia, na voz do Lio.
func _preambulo() -> void:
	var l := mundo.arredores.lugares
	var t: Array = textos.preambulo
	tela.escurecer(1.0, 0.0)
	cena.comeca()
	Sons.musica("quietude", -11.0, 5.0)
	var r: Vector3 = l.ruina
	# a ruína dos vizinhos, tomada pelo mato
	cena.plano(r + Vector3(-5.8, 1.1, 4.6), r + Vector3(0.6, 1.2, -0.4), r + Vector3(-3.6, 1.3, 5.4), r + Vector3(0.8, 1.2, -0.2), 9.5, 46, 42)
	await cena.espera(0.8)
	tela.escurecer(0.0, 3.0)
	await cena.espera(1.8)
	await cena.fala(t[0], 1.2)
	# o poço
	var p: Vector3 = l.poco
	cena.plano(p + Vector3(3.4, 0.7, 2.2), p + Vector3(0, 0.9, 0), p + Vector3(2.3, 1.5, 2.6), p + Vector3(0, 0.7, 0), 9.0, 40, 38)
	await cena.fala(t[1], 1.0)
	# o cavalinho esquecido no chão
	var c: Vector3 = l.cavalinho
	cena.plano(c + Vector3(-0.75, 0.55, 0.9), c + Vector3(0.1, 0.02, 0), c + Vector3(-0.35, 0.36, 0.85), c + Vector3(0.05, 0.03, 0), 9.0, 34, 30)
	await cena.fala(t[2], 1.0)
	# a casa, com o Lio lá dentro
	cena.plano(Vector3(-2.6, 1.5, -12.5), Vector3(0.6, 1.5, -3), Vector3(-1.4, 1.6, -9.8), Vector3(0.7, 1.5, -3), 9.5, 50, 46)
	await cena.fala(t[3], 0.6)
	# junto do fogo
	cena.acompanha(lio, Vector3(0, 1.45, 0), Vector3(-2.0, 1.25, -2.75), Vector3(-1.75, 1.4, -2.55), 7.0, 44, 40)
	tela.escurecer(0.0, 2.0)
	await cena.espera(1.6)
	await cena.fala(textos.pensamentos.manha[0], 0.4)
	await cena.fala(textos.pensamentos.acordou[0], 0.4)
	cena.termina()


# ------------------------------------------------------------------ o treino

func _treino(retomou: bool) -> void:
	mundo.arredores.limite_z = -26.3
	if retomou:
		lio.cajado_visivel(true)
		mundo.casa.forca_fogo = 0.5
		volta_ao_jogo("entardecer", Vector3(-1.2, 0.1, -8.4), Vector3(-1, 0, 0.0))
		objetivo("voltar_treino")
	var meio := (_bonecos[0].position + _bonecos[1].position + _bonecos[2].position) / 3.0
	await ate(func() -> bool: return _perto(meio, 4.4) and lio.estados.livre())
	_coisas.boneco_pequeno.ativo = false
	# por cima do ombro do boneco, o Lio chega
	cena.comeca()
	var b := _bonecos[0].position
	lio.caminho = [b + (Vector3(1.0, 0, -0.3)) * 1.7]
	cena.acompanha(lio, Vector3(0, 1.3, 0), b + Vector3(-1.5, 1.75, 0.9), b + Vector3(-1.2, 1.6, 0.4), 6.5, 40, 36)
	await cena.fala(textos.pensamentos.antes_do_treino[0], 0.2)
	lio.caminho.clear()
	lio.virar_para(b)
	lio.camera.yaw = atan2(b.x - lio.global_position.x, b.z - lio.global_position.z) + PI
	cena.termina()
	objetivo("treino")
	await _licao_de_golpe("golpe", "golpe_3", 2, "golpe_ok")
	mundo.atmosfera.mudar("crepusculo", 45.0)
	await _licao_de_golpe("golpe_forte", "golpe_forte", 3, "forte_ok")
	await _licao_de_esquiva()
	await _licao_livre()
	await _licao_do_ritmo()
	pensar("treino_fim")
	_coisas.boneco_pequeno.ativo = true
	await espera(3.0)


func _abre_licao(qual: String) -> String:
	var t: Array = textos.licoes[qual]
	Sons.tocar("aviso", Vector3.INF, -10.0)
	tela.licao(t[0], t[1], t[2])
	return t[2]


func _licao_de_golpe(qual: String, conta: String, vezes: int, depois: String) -> void:
	combate.liberar(qual)
	var texto := _abre_licao(qual)
	var n := 0
	while n < vezes:
		var r: Array = await combate.golpeou
		if r[0] == conta and r[1] > 0:
			n += 1
			tela.contar("%s  %d/%d" % [texto, n, vezes])
	await espera(0.7)
	tela.fecha_licao()
	pensar(depois)
	await espera(3.2)


func _licao_de_esquiva() -> void:
	combate.liberar("esquivar")
	var texto := _abre_licao("esquivar")
	for n in 3:
		await combate.esquivou
		tela.contar("%s  %d/3" % [texto, n + 1])
	await espera(0.7)
	tela.fecha_licao()
	pensar("esquiva_ok")
	await espera(3.2)


func _licao_livre() -> void:
	var texto := _abre_licao("livre")
	var ultima := [-9999]
	var marca := func() -> void: ultima[0] = Time.get_ticks_msec()
	combate.esquivou.connect(marca)
	var n := 0
	while n < 2:
		var r: Array = await combate.golpeou
		if r[1] > 0 and Time.get_ticks_msec() - ultima[0] < 2500:
			ultima[0] = -9999
			n += 1
			tela.contar("%s  %d/2" % [texto, n])
	combate.esquivou.disconnect(marca)
	await espera(0.6)
	tela.fecha_licao()


## Acertar sem deixar o braço esfriar: a conta volta quando ele para.
func _licao_do_ritmo() -> void:
	pensar("sem_parar")
	var texto := _abre_licao("ritmo")
	var melhor := 0
	while melhor < 10:
		await combate.golpeou
		melhor = combate.acertos_seguidos
		tela.contar("%s  %d/10" % [texto, mini(melhor, 10)])
	await espera(0.6)
	tela.fecha_licao()


# ------------------------------------------------------------------ o fim deste trecho

func _fim_do_trecho() -> void:
	cena.comeca()
	tela.escurecer(1.0, 2.0)
	Sons.musica("", 0, 4.0)
	await espera(2.6)
	Sons.tocar("titulo", Vector3.INF, -6.0)
	tela.titulo(textos.fim[0], textos.fim[1], 8.0)
	await espera(8.4)
	cena.termina()
	lio.controlavel = false


# ------------------------------------------------------------------ a noite da luz

func _noite_da_luz(retomou: bool) -> void:
	objetivo("")
	luz = LuzGuia.new()
	luz.lio = lio
	mundo.add_child(luz)
	luz.colocar(Vector3(1.3, 1.4, -8.0))
	if retomou:
		tela.escurecer(1.0, 0.0)
		cena.comeca()
	await _a_luz_chama()
	await _seguir_a_luz()
	await _a_casa_do_velho()
	luz.queue_free()


func _a_luz_chama() -> void:
	mundo.atmosfera.mudar("noite")
	mundo.casa.forca_fogo = 0.42
	mundo.arredores.limite_z = -INF
	mundo.arredores.acender_lampiao(true)
	mundo.casa.porta(3.0)
	lio.teleportar(Vector3(1.25, 0.02, 1.35), deg_to_rad(-150))
	lio.cajado_visivel(false)
	Sons.ate(som_da_noite, -22.0, 0.5)
	# a casa quieta, as brasas; lá fora o lampião falha e apaga
	cena.plano(Vector3(-0.9, 0.55, -1.35), Vector3(-2.7, 0.35, -1.74), Vector3(-1.25, 0.50, -1.45), Vector3(-2.7, 0.35, -1.74), 5.0, 36, 34)
	tela.escurecer(0.0, 0.8)
	await cena.espera(2.6)
	Sons.tocar("estranho", Vector3(1.2, 1, -7), 4.0)
	Sons.ate(som_da_noite, -60.0, 1.2)            # os grilos se calam
	Sons.ate(_vento, -32.0, 1.2)
	await cena.espera(1.8)
	cena.plano(Vector3(0.2, 1.35, -9.4), Vector3(1.7, 1.75, -4.4), Vector3(0.5, 1.4, -8.7), Vector3(1.7, 1.75, -4.4), 5.0, 40, 38)
	await cena.espera(1.0)
	mundo.arredores.acender_lampiao(false, 1.6)
	await cena.espera(2.6)
	# a claridade entra pela porta
	luz.colocar(Vector3(1.25, 1.25, -6.2))
	luz.acender(3.5)
	Sons.tocar("luz_surge", Vector3.INF, -8.0)
	Sons.tocar("porta", Vector3(1.2, 1, -3), -8.0, 0.9, 1.0)
	mundo.casa.porta(58.0, 3.4)
	cena.plano(Vector3(-0.75, 1.15, 1.55), Vector3(1.15, 1.25, -3.0), Vector3(-0.55, 1.25, 0.95), Vector3(1.0, 1.25, -2.8), 9.0, 46, 42)
	luz.passear([Vector3(1.22, 1.35, -3.6), Vector3(0.95, 1.55, -1.9), Vector3(0.35, 1.45, -0.55)] as Array[Vector3], 7.5)
	await cena.espera(5.4)
	_voz("desperta")
	await cena.espera(3.4)
	# o Lio, já de pé, protege os olhos
	luz.colocar(Vector3(0.35, 1.45, -0.55))
	lio.virar_para(Vector3(0.35, 0, -0.55))
	cena.acompanha(lio, Vector3(0, 1.48, 0), Vector3(-0.15, 1.42, 0.05), Vector3(0.10, 1.50, 0.10), 6.5, 40, 34)
	lio.animador.tocar("proteger")
	await cena.espera(1.6)
	await cena.fala(textos.pensamentos.desperta[0], 1.0)
	# ela sai; ele decide
	luz.passear([Vector3(0.9, 1.6, -1.9), Vector3(1.22, 1.45, -3.5), Vector3(1.3, 1.6, -7.5)] as Array[Vector3], 5.5)
	cena.plano(Vector3(1.55, 1.75, 2.75), Vector3(0.95, 1.35, -1.5), Vector3(1.45, 1.7, 2.45), Vector3(1.15, 1.3, -3.0), 7.0, 50, 46)
	await cena.espera(1.2)
	lio.virar_para(Vector3(1.2, 0, -3.5))
	await cena.fala(textos.pensamentos.decide[0], 0.6)
	if cena.pulou:
		tela.escurecer(0.0, 0.8)
	luz.forca = 1.0
	luz.colocar(Vector3(1.3, 1.6, -7.5))
	await _titulo()
	lio.camera.yaw = 0.0
	lio.camera.pitch = deg_to_rad(-5)
	cena.termina()


## O Lio sai para a noite atrás da luz e o nome do jogo se acende sobre a mata.
func _titulo() -> void:
	cena.pulou = false
	lio.teleportar(Vector3(1.2, 0.02, -2.2), PI)
	lio.caminho = [Vector3(1.2, 0, -4.4), Vector3(1.25, 0, -6.6)]
	mundo.casa.porta(58.0)
	luz.passear([Vector3(1.6, 1.7, -11.5), Vector3(1.9, 1.8, -15.0)] as Array[Vector3], 9.0)
	cena.plano(Vector3(-1.5, 1.2, -5.2), Vector3(1.5, 1.7, -14.0), Vector3(-0.6, 2.9, -4.6), Vector3(1.3, 2.3, -15.0), 12.0, 52, 48)
	Sons.musica("chamado", -13.0, 6.0)
	await cena.espera(1.2)
	Sons.tocar("titulo", Vector3.INF, -5.0)
	var f := tela.filme(FILMES + "titulo.ogv", true)
	while f.is_playing() and not cena.pulou:
		await get_tree().process_frame
	tela.fechar_filme()
	luz.colocar(Vector3(1.9, 1.7, -12.0))


func _seguir_a_luz() -> void:
	var a := mundo.arredores
	objetivo("luz")
	ate(func() -> bool: return lio.global_position.z < -5.0, func() -> void: mundo.casa.porta(3.0, 1.2))       # é desta porta que ele se lembra na volta
	Sons.musica("chamado", -13.0, 8.0)
	Sons.ate(_vento, -20.0, 6.0)
	luz.conduzir(a.curva)
	await ate(func() -> bool: return lio.global_position.z < -11.0)
	pensar("floresta")
	await ate(func() -> bool: return lio.global_position.z < -20.5)
	_voz("caminho", "voz_2")
	await ate(func() -> bool: return _perto(a.lugares.tronco, 5.5))
	pensar("tronco")
	tela.licao("Agachar", "C", "")
	await ate(func() -> bool: return lio.global_position.z < a.lugares.tronco.z - 1.4)
	tela.fecha_licao()
	await ate(func() -> bool: return lio.global_position.z < a.lugares.tronco.z - 5.0)
	Sons.tocar("rosnado", lio.global_position + Vector3(-3, 1, 16), 6.0)
	await espera(1.6)
	pensar("rosnado")
	await ate(func() -> bool: return lio.global_position.z < -45.5)
	_voz("caminho", "voz_1")
	await ate(func() -> bool: return lio.global_position.z < -50.0)


func _a_casa_do_velho() -> void:
	var a := mundo.arredores
	var porta := Vector3(4.95, 0, -58.0)
	objetivo("")
	cena.comeca()
	lio.caminho = [Vector3(4.2, 0, -52.2)]
	# a luz atravessa a porta e a casa acende por dentro
	luz.passear([Vector3(4.6, 1.5, -55.0), Vector3(4.95, 1.4, -57.6), Vector3(4.9, 1.4, -60.2)] as Array[Vector3], 6.0)
	cena.plano(Vector3(2.6, 1.9, -48.8), Vector3(5.0, 1.7, -58), Vector3(3.2, 1.6, -50.2), Vector3(5.0, 1.6, -58), 9.0, 50, 42)
	await cena.espera(4.6)
	a.acender_velho(true, 2.2)
	Sons.tocar("luz_surge", porta, -6.0, 1.15)
	luz.apagar(2.0)
	await cena.fala(textos.pensamentos.casa_velha[0], 0.4)
	a.acender_velho(true)
	luz.forca = 0.0
	Sons.musica("", 0, 6.0)
	cena.termina()
	var bater := coisa("entrar", porta + Vector3(0, 1.1, 0.3), 2.0, "", "Entrar")
	await bater.usado
	bater.ativo = false
	cena.comeca()
	lio.teleportar(Vector3(4.75, a.curva[-1].y + 0.05, -55.3), PI)
	lio.caminho = [porta + Vector3(0, 0, 0.75)]
	# silhueta contra a porta
	cena.plano(Vector3(4.35, 1.35, -52.4), Vector3(4.95, 1.25, -58), Vector3(4.6, 1.45, -53.4), Vector3(4.95, 1.25, -58), 9.0, 40, 34)
	_voz("casa", "voz_2")
	await cena.espera(4.2)
	# por dentro: fogo alto, a mesa posta para dois e ninguém
	a.velho.senhor.some(0.0)
	lio.teleportar(porta + Vector3(-0.05, 0.03, -0.35), PI)
	lio.caminho = [porta + Vector3(-0.05, 0, -1.15)]
	cena.plano(Vector3(6.75, 1.70, -61.2), Vector3(4.4, 1.05, -58.6), Vector3(6.55, 1.60, -61.0), Vector3(4.3, 1.05, -58.9), 7.0, 58, 52)
	await cena.espera(2.2)
	await cena.fala(textos.pensamentos.chegou[0], 0.8)
	cena.plano(Vector3(5.85, 1.25, -59.75), Vector3(4.2, 0.62, -61.0), Vector3(5.55, 1.05, -60.0), Vector3(4.15, 0.62, -61.1), 8.0, 46, 40)
	await cena.espera(1.6)
	await cena.fala(textos.pensamentos.mesa_posta[0], 0.2)
	# a cadeira vazia começa a balançar; no corte, tem alguém nela
	a.velho.senhor.some(2.4)
	Sons.tocar("rangido", a.velho.to_global(Senhor.LUGAR), -5.0, 0.85)
	await cena.espera(1.7)
	await CenaConversa.recebe(self)
	cena.termina()
	await _a_sopa_esfria()
	await CenaConversa.tocar(self)


## O que se olha na casa viva, nas medidas da sala.
const VIVAS := {
	"vivo_senhor": [Vector3(-0.84, 1.02, -0.92), 1.35, "Olhar para ele"], "vivo_relogio": [Vector3(-1.70, 1.10, -1.66), 2.1, "Olhar o relógio"],
	"vivo_mapa": [Vector3(1.98, 0.85, -0.05), 1.6, "Olhar o mapa"], "vivo_roca": [Vector3(1.62, 0.80, 1.38), 1.6, "Tocar a lã"],
	"vivo_tigelas": [Vector3(-0.10, 0.62, -0.26), 1.2, "Olhar as tigelas"]}


## Ele espera na cadeira. Dá para andar pela casa viva e olhar tudo até aceitar o lugar diante do fogo.
func _a_sopa_esfria() -> void:
	var sala: CasaVelho = mundo.arredores.velho
	var fecho := volta.fecha_porta()
	objetivo("sentar")
	for n: String in VIVAS:
		coisa(n, sala.to_global(VIVAS[n][0]), VIVAS[n][1], "", VIVAS[n][2])
	var senta := coisa("sentar_senhor", sala.to_global(CenaConversa.BANQUINHO + Vector3(0, 0.45, 0)), 1.5, "", "Sentar")
	var sentou := [false]
	senta.usado.connect(func() -> void: sentou[0] = true, CONNECT_ONE_SHOT)
	var t := 0.0
	var chama := 16.0
	var insistiu := -9.0
	while not sentou[0]:
		t += get_physics_process_delta_time()
		if lio.controlavel and t - insistiu > 9.0 and _perto(Volta.PORTA, 0.95):
			insistiu = t
			pensar("vivo_porta")
		elif t > chama:
			chama = t + 28.0
			calar()
			sala.senhor.faz("oferece", 0.7, "quieto")
			tela.legenda(textos.conversa.demora, 0.0, false, true)
		await get_tree().physics_frame
	for n: String in VIVAS.keys() + ["sentar_senhor"]:
		_coisas[n].ativo = false
	calar()
	objetivo("")
	cena.comeca()
	lio.virar_para(sala.to_global(CenaConversa.BANQUINHO))
	tela.escurecer(1.0, 0.7)
	await cena.espera(0.9)
	tela.escurecer(1.0, 0.0)
	fecho.queue_free()


# ------------------------------------------------------------------ retomar

func volta_ao_jogo(hora: String, onde: Vector3, olha: Vector3) -> void:
	mundo.atmosfera.mudar(hora)
	lio.teleportar(onde, atan2(olha.x, olha.z))
	lio.controlavel = true
	lio.camera.cam.make_current()
	tela.escurecer(1.0, 0.0)
	tela.escurecer(0.0, 1.6)


## Passa para outro cenário com a tela escura. Quem chama já pediu mundo.preparar(nome); se ele ainda não chegou do disco, a tela mostra a espera.
func passar_para(nome: String) -> RegiaoMapa:
	lio.controlavel = false
	tela.escurecer(1.0, 0.9)
	await espera(1.0)
	mundo.preparar(nome)
	tela.carregando(true)
	while not mundo.pronto(nome):
		await get_tree().process_frame
	var r := mundo.ir_para(nome)
	await get_tree().physics_frame
	await get_tree().physics_frame
	tela.carregando(false)
	return r


## Retoma na estrada, no ponto dado da trilha.
func na_jornada(hora: String, indice: int) -> void:
	tela.escurecer(1.0, 0.0)
	mundo.ir_para_jornada()
	lio.cajado_visivel(true)
	var c := mundo.jornada.curva
	volta_ao_jogo(hora, c[indice] + Vector3(0, 0.15, 0), (c[indice + 2] - c[indice]) * Vector3(1, 0, 1))


## A luz volta a existir em `onde`.
func acender_luz(onde: Vector3, s := 1.2) -> void:
	if not is_instance_valid(luz):
		luz = LuzGuia.new()
		luz.lio = lio
		mundo.add_child(luz)
	luz.colocar(onde)
	luz.acender(s)


## O chão embaixo (ou logo acima) de um ponto.
func no_chao(p: Vector3) -> Vector3:
	var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.5, p + Vector3.DOWN * 8.0, 1, [lio.get_rid()])
	var h := mundo.get_world_3d().direct_space_state.intersect_ray(r)
	return h.position if h else p


## Uma marca colada no chão (rastro, pegada, sangue), com o alto da imagem apontado para `rumo`.
func marca_no_chao(p: Vector3, rumo: Vector3, tam: float, mat: Material) -> void:
	var h := mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 6.0, 1, [lio.get_rid()]))
	if not h:
		return
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	m.mesh = q
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mundo.add_child(m)
	var n: Vector3 = h.normal
	var f := (rumo - n * n.dot(rumo)).normalized()
	m.global_transform = Transform3D(Basis(f.cross(n), f, n), h.position + n * 0.012)


## Põe algo nos pertences e diz o que foi.
## A pedra se desfaz na mão e o risco sobe pelo braço.
func _runa_no_braco() -> void:
	Sons.tocar("alma", lio.global_position + Vector3.UP, -6.0)
	Efeitos.uma_vez(lio, Efeitos.particulas(Vector3(0.28, 1.0, 0.15), 70, 1.8, Vector2(0.016, 0.016), Color(0.62, 1.0, 0.70), Color(0.95, 0.85, 0.45, 0.0), 0.5, 0.10, 6.0, Vector3(-0.10, 0.75, 0)), 2.6)


func guardar(item: String, n := 1) -> void:
	var coube := Progresso.guardar(item, n)
	Sons.tocar("aprende", Vector3.INF, -14.0, 1.3)
	var p: Dictionary = Progresso.PERTENCES[item]
	var conta: String = " × %d" % coube if coube > 1 else ""
	if p.has("junta"):
		conta = ", %d de %d" % [(Progresso.tem(item) - 1) % int(p.junta) + 1, p.junta]
		_runa_no_braco()
	tela.licao(p.nome + conta, "Tab abre o caderno" if coube > 0 else "Não cabe mais", "")
	await espera(3.4)
	tela.fecha_licao()


## Um baú do cenário. O que há dentro sai uma vez só na partida; `antes` é o papel que se lê primeiro, se houver.
func bau(b: RegiaoMapa.Bau, dentro: Dictionary, antes := Callable()) -> void:
	var id := "%s/%s" % [mundo.regiao.name, b.nome]
	if id in Progresso.abertos:
		b.abrir(0.0)
		return
	var i := coisa("bau_" + b.nome, b.global_position, 1.6, "abaixar", "Abrir")
	i.usado.connect(func() -> void:
		if b.aberto:
			return
		i.ativo = false
		b.abrir()
		Progresso.abertos.append(id)
		await espera(0.9)
		if antes.is_valid():
			await antes.call()
		for it: Array in dentro.get("itens", []):
			await guardar(it[0], it[1])
		Progresso.salvar()
		if dentro.has("experiencia"):
			Progresso.ganhar(dentro.experiencia))


func _process(_dt: float) -> void:
	if mundo.em_jogo or etapa > Etapa.TREINO:
		tela.sangue(1.0 - combate.vida / combate.VIDA)


## Caiu sem ser numa luta marcada: levanta de onde pisava em paz.
func _caiu_fora_de_luta() -> void:
	if batalha or Progresso.prova:
		return
	var onde := lio.global_position
	await espera(1.5)
	tela.escurecer(1.0, 1.0)
	await espera(1.3)
	combate.reviver()
	volta_ao_jogo(mundo.atmosfera.hora, onde + Vector3(0, 0.1, 0), Vector3(-sin(lio.camera.yaw), 0, -cos(lio.camera.yaw)))
