## Primeiro trecho do Capítulo 1: junta a casa do Lio, os arredores, a hora do dia e a história.
class_name Mundo
extends Node3D

# Cada luz com sombra redesenha tudo o que alcança; as camadas dizem quem entra na sombra de qual luz.
const CAMADA_MATA := 4     ## árvores e arbustos: sombra só da lua e da luz guia
const CAMADA_FORA := 8     ## casa por fora e construções: sombra das luzes de fora
const CAMADA_CASA := 16    ## interior da casa do Lio: sombra das luzes de dentro
const CAMADA_VIVA := 2     ## camada visual do Lio e dos inimigos: recebe as luzes de preenchimento

@onready var lio: PlayerController = $Player
@onready var casa: Node3D = $Casa
var arredores := Arredores.new()
var _contato := -1.0                ## quanto do sombreado de contato está ligado
var jornada: Jornada                ## a segunda região; só existe depois que a história a abre
var mapas := {}                     ## as regiões seguintes (regiao_mapa.gd), pelo nome
var regiao: Regiao                  ## onde o Lio está agora
var atmosfera: Atmosfera
var capitulo := Capitulo1.new()
var menu := Menu.new()
static var _volta_as_cenas := false     ## ao recarregar, abre direto a lista de cenas

## Os trechos que a tela inicial oferece para testar: nome, etapa e o que já foi feito nela.
const CENAS := [
	["A lenha", Capitulo1.Etapa.LENHA, []],
	["A lareira", Capitulo1.Etapa.LAREIRA, []],
	["O sonho", Capitulo1.Etapa.SONHO, []],
	["A luz na noite", Capitulo1.Etapa.LUZ, []],
	["A casa vazia do senhor", Capitulo1.Etapa.CASA_VAZIA, []],
	["O embrulho debaixo do piso", Capitulo1.Etapa.VOLTA, []],
	["A manhã e o rastro", Capitulo1.Etapa.MANHA, []],
	["O treino nos bonecos", Capitulo1.Etapa.TREINO, []],
	["A partida", Capitulo1.Etapa.PARTIDA, []],
	["A mata: a caça da lebre", Capitulo1.Etapa.LEBRE, []],
	["A mata: a trilha e a fogueira", Capitulo1.Etapa.FOGUEIRA, []],
	["A mata: a vigília", Capitulo1.Etapa.FOGUEIRA, ["fogo"]],
	["O lago: a primeira luta", Capitulo1.Etapa.LAGO, []],
	["O lago: as três candeias", Capitulo1.Etapa.LAGO, ["praia"]],
	["A cabana", Capitulo1.Etapa.CABANA, []],
	["A carvoaria: as medas e a fumaça", Capitulo1.Etapa.CARVOARIA, []],
	["A carvoaria: a meda grande", Capitulo1.Etapa.CARVOARIA, ["chegou", "oeste", "leste"]],
	["A montanha: a subida", Capitulo1.Etapa.TEMPLO, []],
	["O templo: as três pinturas", Capitulo1.Etapa.TEMPLO, ["patamar_1", "patamar_2"]],
	["A aldeia: a chegada", Capitulo1.Etapa.ALDEIA, []],
	["A aldeia: a praça", Capitulo1.Etapa.ALDEIA, ["clareira"]],
	["A aldeia: as três casas", Capitulo1.Etapa.ALDEIA, ["clareira", "praca"]],
	["O Forjador", Capitulo1.Etapa.MESTRE, []],
]
## Depois de cada etapa: o que se leu e o que se guardou, para o caderno não abrir vazio no meio do capítulo.
const ACHADOS := [
	[Capitulo1.Etapa.CASA_VAZIA, ["nomes", "curral", "criaturas", "carta"], []],
	[Capitulo1.Etapa.VOLTA, ["diario", "mapa"], ["retrato"]],
	[Capitulo1.Etapa.MANHA, [], ["cachimbo"]],
	[Capitulo1.Etapa.FOGUEIRA, ["folha_cacador"], []],
	[Capitulo1.Etapa.LAGO, ["candeias"], []],
	[Capitulo1.Etapa.CABANA, ["copia_carta", "manual"], []],
	[Capitulo1.Etapa.CARVOARIA, ["folha_respiros"], []],
	[Capitulo1.Etapa.TEMPLO, ["folha_subida"], []],
	[Capitulo1.Etapa.ALDEIA, ["desenho_menina"], ["boneca"]],
]
var caderno: Caderno
var em_jogo := false


func _ready() -> void:
	add_child(Leveza.new() if MateriaisCenario.leve else Fluidez.new())
	atmosfera = Atmosfera.new(casa.direcao_da_lua())
	add_child(atmosfera)
	add_child(arredores)
	arredores.montar(atmosfera)
	_fica_so(arredores)
	atmosfera.mudar("noite")
	_ar_da_casa()
	for m: VisualInstance3D in lio.find_children("*", "VisualInstance3D", true, false):
		if not m is Light3D:
			m.layers |= CAMADA_VIVA
			if MateriaisCenario.leve:           # sem isto a sombra da lareira seria refeita a cada passo dele
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if m is MeshInstance3D and m.mesh is ArrayMesh and not m.name.begins_with("LioPelo"):
					m.mesh = Leveza.simplificar(m.mesh, 0.0062)
	for m: MeshInstance3D in lio.get_node("Equipment/Staff/Cajado").find_children("*", "MeshInstance3D", true, false):
		m.layers = CAMADA_VIVA              # só ela: a luz que não ilumina os vivos não refaz a sombra por causa do cajado
	if MateriaisCenario.leve:
		SombraSimples.para(lio, 0.55)
	add_child(LuzDoLio.criar(lio, atmosfera))
	lio.camera.exploracao = load("res://resources/camera/casa.tres")
	lio.camera.encaixar()
	var args := " ".join(OS.get_cmdline_user_args())
	if args.contains("--campo"):
		casa.esconderijo(false)
		capitulo.mundo = self
		add_child(capitulo)
		add_child(load("res://testes/teste_campo.gd").new())
		return
	if args.contains("--luta"):
		casa.esconderijo(false)
		capitulo.mundo = self
		add_child(capitulo)
		add_child(load("res://testes/filma_luta.gd").new())
		return
	if args.contains("--chama"):
		casa.esconderijo(false)
		capitulo.mundo = self
		add_child(capitulo)
		add_child(load("res://testes/filma_chama.gd").new())
		return
	if args.contains("--mede"):
		casa.esconderijo(false)
		add_child(load("res://testes/mede.gd").new())
		return
	if args.contains("--transforma"):
		add_child(load("res://testes/filma_transformacao.gd").new())
		return
	if args.contains("--especial"):
		add_child(load("res://testes/filma_especial.gd").new())
		return
	if args.contains("--trailer"):
		casa.esconderijo(false)
		add_child(load("res://testes/trailer.gd").new())
		return
	if args.contains("--regiao="):
		casa.esconderijo(false)
		add_child(load("res://testes/fotos_regiao.gd").new())
		return
	if args.contains("--jornada"):
		casa.esconderijo(false)
		add_child(load("res://testes/fotos_jornada.gd").new())
		return
	if args.contains("--fotos"):
		add_child(load("res://testes/fotos_casa.gd").new())
		return
	if args.contains("--teste"):
		casa.esconderijo(true)
		add_child(load("res://testes/teste_casa.gd").new())
		return
	casa.esconderijo(false)
	if args.contains("--sonho"):
		add_child(load("res://testes/filma_sonho.gd").new())
		return
	capitulo.mundo = self
	add_child(capitulo)
	if args.contains("--cena="):
		add_child(load("res://testes/filma_cena.gd").new())
		return
	add_child(menu)
	if args.contains("--prova"):
		_direto_a_prova(args.contains("--anda"))
		return
	if args.contains("--historia"):
		add_child(load("res://testes/joga.gd" if args.contains("--joga") else "res://testes/teste_historia.gd").new())
	else:
		if PreparaConjuracoes.precisa():
			add_child(PreparaConjuracoes.new())
		_inicio()


## Começa a ler o mapa da jornada em segundo plano, para a troca de região não travar o jogo.
func preparar_jornada() -> void:
	if not jornada:
		ResourceLoader.load_threaded_request("res://assets/environments/jornada/jornada.glb")


## Leva o jogo para a jornada (ou de volta para os arredores da casa). Chame com a tela escura: montar leva um instante.
func ir_para_jornada() -> void:
	if not jornada:
		jornada = Jornada.new()
		add_child(jornada)
		jornada.montar(atmosfera)
	_fica_so(jornada)


## As regiões depois do templo: "aldeia", "moinho"... `preparar` lê o mapa em segundo plano antes da hora.
func preparar(nome: String) -> void:
	if not mapas.has(nome):
		ResourceLoader.load_threaded_request("res://assets/environments/%s/%s.glb" % [nome, nome])


## Já dá para entrar sem espera?
func pronto(nome: String) -> bool:
	return mapas.has(nome) or ResourceLoader.load_threaded_get_status("res://assets/environments/%s/%s.glb" % [nome, nome]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## No celular, espera baixar o lugar em que a etapa se passa.
func antes_da_etapa(_e: int) -> void:
	pass


func ir_para(nome: String) -> RegiaoMapa:
	if not mapas.has(nome):
		var r := RegiaoMapa.new()
		mapas[nome] = r
		add_child(r)
		r.montar(nome, atmosfera)
	_fica_so(mapas[nome])
	return mapas[nome]


## Tira da memória uma região que não volta mais.
func largar(nome: String) -> void:
	if mapas.has(nome):
		var dele: Array = mapas[nome].luares
		atmosfera.luares = atmosfera.luares.filter(func(l: SpotLight3D) -> bool: return l not in dele)
		mapas[nome].queue_free()
		mapas.erase(nome)


func voltar_para_casa() -> void:
	_fica_so(arredores)


## Uma região por vez: a outra some da tela, do som e da física.
func _fica_so(qual: Regiao) -> void:
	regiao = qual
	for r: Regiao in [arredores, jornada] + mapas.values():
		if r:
			r.lio = lio if r == qual else null
			r.visible = r == qual
			r.process_mode = Node.PROCESS_MODE_INHERIT if r == qual else Node.PROCESS_MODE_DISABLED
	Fluidez.ao_ar_livre(qual != arredores, get_tree().root, atmosfera.ambiente)
	_contato = -1.0
	casa.visible = qual == arredores
	casa.process_mode = Node.PROCESS_MODE_INHERIT if qual == arredores else Node.PROCESS_MODE_DISABLED


## A névoa fica lá fora: dentro das duas casas o ar continua limpo.
func _ar_da_casa() -> void:
	if MateriaisCenario.leve:
		return
	for a: Array in [[Vector3(0, 1.6, 0), Vector3(6.6, 4.2, 6.4)], [arredores.velho.position + Vector3(0, 1.6, 0), Vector3(5.2, 4.0, 4.6)]]:
		var v := FogVolume.new()
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		v.position = a[0]
		v.size = a[1]
		var m := FogMaterial.new()
		m.density = -1.0
		m.edge_fade = 0.05
		v.material = m
		add_child(v)


## Entre as paredes da casa do Lio; `folga` empurra a da frente para fora.
static func na_casa(p: Vector3, folga := 0.0) -> bool:
	return p.z > -3.3 - folga and absf(p.x) < 3.3


## Dentro da casa do Lio ou da casa do velho.
func _abrigado(p: Vector3) -> bool:
	return na_casa(p) or arredores.velho.contem(p)


func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if MateriaisCenario.leve:
		casa.aquecer_lio(na_casa(lio.global_position))
		arredores.casca.visible = cam == null or not na_casa(cam.global_position, -0.4)
	elif cam:
		casa.de_fora(not na_casa(lio.global_position, 1.2) and not na_casa(cam.global_position, 0.6))
	var visto := atmosfera.visto if cam == null else 1.0 if _abrigado(cam.global_position) else 0.0
	atmosfera.ficar_dentro(
		move_toward(atmosfera.dentro, 1.0 if _abrigado(lio.global_position) else 0.0, dt * 0.9),
		move_toward(atmosfera.visto, visto, dt * 1.5))
	if regiao == arredores and not MateriaisCenario.leve and _contato != atmosfera.visto:       # no quintal o sombreado de contato pesa e não se vê: a luz guardada na malha já traz a sombra dos cantos
		_contato = atmosfera.visto
		atmosfera.ambiente.ssao_enabled = atmosfera.visto > 0.01
		atmosfera.ambiente.ssao_intensity = Atmosfera.CONTATO * atmosfera.visto
		get_tree().root.mesh_lod_threshold = 1.0 if atmosfera.visto > 0.01 else 2.0


## Sem passar pela tela inicial (--prova). Com --anda o Lio se mexe sozinho e é fotografado (testes/anda_campo.gd).
func _direto_a_prova(anda: bool) -> void:
	lio.controlavel = false
	if PreparaConjuracoes.precisa():
		var p := PreparaConjuracoes.new()
		add_child(p)
		await p.pronto
	em_jogo = true
	var c := CampoProva.new()
	c.capitulo = capitulo
	add_child(c)
	if anda:
		var t: Node = load("res://testes/rosto_campo.gd" if OS.get_cmdline_user_args().has("--rosto") else "res://testes/anda_campo.gd").new()
		t.campo = c
		add_child(t)


## Tela inicial sobre a vista da casa ao entardecer.
func _inicio() -> void:
	Progresso.ensaiar(false)
	lio.controlavel = false
	Progresso.entrar_na_prova(false)
	atmosfera.mudar("entardecer")
	casa.forca_fogo = 0.6
	var cena := capitulo.cena
	cena.ativa = true
	cena.plano(Vector3(-2.2, 1.5, -14.5), Vector3(-1.4, 1.9, -3), Vector3(0.6, 1.6, -13.6), Vector3(-0.9, 1.9, -3), 60.0, 48, 48)
	Sons.musica("quietude", -14.0, 3.0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--etapa="):
			await _direto(a.trim_prefix("--etapa=").to_int())
			get_tree().quit()
			return
	if _volta_as_cenas:
		_volta_as_cenas = false
		_escolhe_a_cena()
		return
	var salvo := Capitulo1.etapa_salva()
	var o := {"novo": "Novo jogo", "cenas": "Testar uma cena", "campo": "Campo de prova", "sair": "Sair"}
	if salvo > 0:
		o = {"continuar": "Continuar", "novo": "Novo jogo", "cenas": "Testar uma cena", "campo": "Campo de prova", "sair": "Sair"}
	if Interface.toque:                     # no navegador não há de onde sair
		o.erase("campo")
		o.erase("sair")
	menu.abrir("Lio", "A Verdade Esquecida", o)
	var e: String = await menu.escolheu
	if e == "sair":
		get_tree().quit()
		return
	if e == "cenas":
		_escolhe_a_cena()
		return
	capitulo.tela.escurecer(1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	cena.ativa = false
	em_jogo = true
	if e == "campo":
		var c := CampoProva.new()
		c.capitulo = capitulo
		add_child(c)
		return
	if e == "novo":
		Progresso.novo_jogo()
	await capitulo.jogar(salvo if e == "continuar" else 0)
	Progresso.reabrir()


## A lista de trechos do capítulo, para abrir qualquer um sem jogar os de antes.
func _escolhe_a_cena() -> void:
	var o := {}
	for i in CENAS.size():
		o[str(i)] = CENAS[i][0]
	o["voltar"] = "Voltar"
	menu.abrir("Testar uma cena", "A sua partida salva não muda. Do trecho escolhido, a história segue em frente.", o, false, 2)
	var e: String = await menu.escolheu
	if e == "voltar":
		Progresso.reabrir()
		return
	var c: Array = CENAS[int(e)]
	capitulo.tela.escurecer(1.0, 0.8)
	await get_tree().create_timer(0.9).timeout
	await _direto(c[1], c[2])
	_volta_as_cenas = true
	Progresso.reabrir()


## Abre o jogo já num trecho do capítulo (--etapa=12 é o lago), sem tocar na partida de quem joga.
func _direto(n: int, marcos := []) -> void:
	capitulo.cena.ativa = false
	em_jogo = true
	Progresso.ensaiar(true)
	Progresso.novo_jogo()
	Progresso.maos = n > Capitulo1.Etapa.TEMPLO
	if n >= Capitulo1.Etapa.LAGO:            # o que quem jogou até ali costuma ter
		Progresso.guardar("erva", 3)
		Progresso.guardar("pocao", 1)
		Progresso.ganhar(400)
	for a: Array in ACHADOS:                 # os papéis e os objetos que já estariam com ele
		if n > a[0]:
			Progresso.escritos.append_array(a[1])
			for o: String in a[2]:
				Progresso.guardar(o)
	capitulo.comecar_em(clampi(n, 0, Capitulo1.Etapa.FIM - 1), marcos)
	await capitulo.jogar(capitulo.etapa)


func _unhandled_input(e: InputEvent) -> void:
	if em_jogo and e.is_action_pressed("soltar_mouse"):
		_pausa()
	elif em_jogo and e.is_action_pressed("caderno") and lio.controlavel:
		_abrir_caderno()


func _abrir_caderno() -> void:
	if not caderno:
		caderno = Caderno.new()
		caderno.lio = lio
		add_child(caderno)
	get_tree().paused = true
	caderno.abrir()
	await caderno.fechou
	get_tree().paused = false


func _pausa() -> void:
	get_tree().paused = true
	var opcoes := {"voltar": "Voltar ao jogo", "caderno": "Caderno", "menu": "Tela inicial", "sair": "Sair"}
	if Progresso.ensaio:
		opcoes = {"voltar": "Voltar ao jogo", "caderno": "Caderno", "cenas": "Testar outra cena", "menu": "Tela inicial", "sair": "Sair"}
	if Interface.toque:
		opcoes.erase("sair")
	menu.abrir("Pausa", "", opcoes, true)
	var o: String = await menu.escolheu
	get_tree().paused = false
	if o == "caderno":
		_abrir_caderno()
	elif o == "menu" or o == "cenas":
		_volta_as_cenas = o == "cenas"
		Progresso.reabrir()
	elif o == "sair":
		get_tree().quit()
