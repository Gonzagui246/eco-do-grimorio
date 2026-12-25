## O jogo no celular: a mesma história em modo leve, com botões na tela (toque.gd) e cada lugar baixado quando chega a vez dele.
## No PC: godot --rendering-method gl_compatibility --path lio res://celular/Celular.tscn
extends Mundo

const E := Capitulo1.Etapa
const LUGAR := {E.LAREIRA: "breu", E.DESCANSO: "breu", E.SONHO: "breu", E.TREINO: "mata", E.PARTIDA: "mata", E.LEBRE: "mata", E.FOGUEIRA: "mata", E.LAGO: "lago", E.CABANA: "lago",
	E.CARVOARIA: "carvoaria", E.TEMPLO: "montanha", E.ALDEIA: "aldeia", E.MESTRE: "aldeia"}
const SEM_ESPERA := [E.LAREIRA, E.DESCANSO, E.TREINO]        ## aqui o lugar seguinte só começa a vir

var baixando := {}                      ## lugar -> HTTPRequest
var _sem_casa := false


func _init() -> void:
	Interface.toque = true


func _ready() -> void:
	PreparaConjuracoes._feito = PecaConjurada.qualidade       # as magias do resto do jogo não vêm no pacote
	super()
	for p: Node in capitulo.tela.get_children():
		if p is Painel:
			p.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)       # embaixo fica o polegar
			p.offset_bottom = 150
			p.offset_left = 16
	var toque := Toque.new()
	toque.mundo = self
	add_child(toque)
	for k in 3:
		await get_tree().process_frame
	print("CELULAR PRONTO")                 # a página tira a capa quando lê isto


# ------------------------------------------------------------------ os lugares, que chegam aos poucos

func antes_da_etapa(e: int) -> void:
	var nome: String = LUGAR.get(e, "")
	if nome != "":
		preparar(nome)
		if not pronto(nome) and not e in SEM_ESPERA:
			lio.controlavel = false
			capitulo.tela.escurecer(1.0, 0.5)
			while not pronto(nome):
				await get_tree().process_frame
			lio.controlavel = true
	if LUGAR.has(e + 1) and pronto(nome):
		preparar(LUGAR[e + 1])


func preparar(nome: String) -> void:
	if mapas.has(nome) or baixando.has(nome) or Regiao.recorte.has(nome):
		return
	if ResourceLoader.exists("res://regioes/%s.scn" % nome):
		Regiao.recorte[nome] = "res://regioes/%s.scn" % nome
	elif OS.has_feature("web"):
		_baixa(nome)


func pronto(nome: String) -> bool:
	return not baixando.has(nome)


func _baixa(nome: String) -> void:
	var h := HTTPRequest.new()
	h.process_mode = Node.PROCESS_MODE_ALWAYS
	h.download_chunk_size = 4 << 20         # o de fábrica anda 64 KB por quadro: um lugar levaria minutos
	h.download_file = "/tmp/%s.scn" % nome
	add_child(h)
	baixando[nome] = h
	var de: String = JavaScriptBridge.eval("new URL('lugar_%s.bin', document.baseURI).href" % nome)
	while true:
		if h.request(de) == OK:
			var r: Array = await h.request_completed
			if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
				break
		await get_tree().create_timer(3.0).timeout          # a internet caiu: tenta de novo
	Regiao.recorte[nome] = h.download_file
	h.queue_free()
	baixando.erase(nome)


func ir_para(nome: String) -> RegiaoMapa:
	var r := super(nome)
	var veio: String = Regiao.recorte.get(nome, "")
	if veio.begins_with("/tmp/"):           # já está montado: o arquivo só ocuparia memória
		DirAccess.remove_absolute(veio)
		Regiao.recorte.erase(nome)
	return r


## Da mata em diante ninguém volta para casa: as malhas dela saem da memória.
func _fica_so(qual: Regiao) -> void:
	super(qual)
	if _sem_casa or qual == arredores or qual == mapas.get("breu"):
		return
	_sem_casa = true
	for n: Node3D in [arredores, casa]:
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.mesh = null
		for m: MultiMeshInstance3D in n.find_children("*", "MultiMeshInstance3D", true, false):
			m.multimesh = null
