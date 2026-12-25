## Cena 8: o senhor. `recebe` é a chegada, com ele já na cadeira; depois se joga dentro da casa até o Lio se sentar, e `tocar` é a conversa.
## As falas estão em textos/capitulo1.json (conversa): [quem, o que diz, plano, gesto do senhor]. Sem plano, a câmera segue no mesmo movimento.
## Os planos vêm daqui, nas medidas da sala. Começa com a tela escura e a câmera das cenas ligada; termina com a tela escura e o controle devolvido.
class_name CenaConversa
extends RefCounted

const BANQUINHO := Vector3(-1.02, 0.05, 0.52)   ## na sala dele, de frente para a cadeira de balanço

## Câmera e alvo no começo, câmera e alvo no fim, campo no começo e no fim, e o foco (longe, transição; 0 = tudo nítido).
const PLANOS := {
	"ombro_dele": [Vector3(-0.36, 1.23, -1.47), Vector3(-0.74, 1.20, 1.30), Vector3(-0.41, 1.22, -1.42), Vector3(-0.72, 1.21, 1.30), 48, 46, 0.0, 0.0],
	"mao": [Vector3(-0.80, 0.96, -0.30), Vector3(-1.19, 0.73, -0.96), Vector3(-0.84, 0.92, -0.38), Vector3(-1.19, 0.74, -0.96), 31, 28, 1.0, 0.7],
	"vulto": [Vector3(0.86, 1.04, -0.98), Vector3(-0.88, 1.00, -0.98), Vector3(0.70, 1.05, -0.98), Vector3(-0.88, 1.01, -0.98), 38, 35, 2.0, 1.5],
	"parede": [Vector3(-0.30, 1.34, -0.42), Vector3(-1.26, 1.34, 1.9), Vector3(-0.44, 1.36, 0.02), Vector3(-1.32, 1.38, 1.9), 44, 41, 0.0, 0.0],
	"parede_perto": [Vector3(-1.36, 1.40, 0.72), Vector3(-1.42, 1.40, 1.87), Vector3(-1.40, 1.40, 0.80), Vector3(-1.42, 1.40, 1.87), 45, 44, 0.0, 0.0],
	"parede_volta": [Vector3(-1.44, 1.40, 0.82), Vector3(-1.42, 1.40, 1.87), Vector3(-1.40, 1.40, 0.72), Vector3(-1.42, 1.40, 1.87), 45, 46, 0.0, 0.0],
	"parede_fim": [Vector3(-0.48, 1.36, 0.00), Vector3(-1.34, 1.38, 1.9), Vector3(-0.38, 1.35, -0.30), Vector3(-1.28, 1.36, 1.9), 42, 44, 0.0, 0.0],
	"da_porta": [Vector3(-0.52, 1.30, 0.02), Vector3(-0.12, 1.56, 1.30), Vector3(-0.50, 1.32, 0.10), Vector3(-0.12, 1.57, 1.30), 34, 31, 1.7, 1.0],
	"tigela": [Vector3(0.52, 0.98, 0.42), Vector3(-0.46, 0.84, -0.52), Vector3(0.44, 0.94, 0.34), Vector3(-0.46, 0.85, -0.52), 43, 40, 0.0, 0.0],
	"mesa": [Vector3(1.42, 1.30, 0.32), Vector3(-0.95, 0.88, -0.28), Vector3(1.10, 1.22, 0.22), Vector3(-0.96, 0.90, -0.28), 44, 41, 0.0, 0.0],
	"rosto": [Vector3(-0.56, 1.16, -0.02), Vector3(-0.90, 1.10, -0.92), Vector3(-0.62, 1.14, -0.10), Vector3(-0.90, 1.10, -0.92), 28, 24, 1.1, 0.8],
	"lio": [Vector3(-0.44, 1.26, -1.20), Vector3(-1.02, 1.05, 0.50), Vector3(-0.50, 1.24, -1.00), Vector3(-1.02, 1.07, 0.50), 30, 27, 2.0, 1.0],
	"colher": [Vector3(-0.68, 1.12, -0.66), Vector3(-1.00, 1.13, 0.36), Vector3(-0.72, 1.12, -0.54), Vector3(-1.00, 1.15, 0.36), 36, 31, 1.4, 0.8],
	"ombro_do_lio": [Vector3(-0.56, 1.30, 1.24), Vector3(-0.92, 1.03, -0.80), Vector3(-0.60, 1.28, 1.12), Vector3(-0.92, 1.03, -0.80), 31, 28, 0.0, 0.0],
	"lio_perto": [Vector3(-0.64, 1.13, -0.46), Vector3(-1.02, 1.10, 0.48), Vector3(-0.68, 1.13, -0.36), Vector3(-1.02, 1.10, 0.48), 25, 22, 1.2, 0.8],
	"outro_lado": [Vector3(0.70, 1.12, 0.78), Vector3(-0.98, 0.98, -0.20), Vector3(0.52, 1.10, 0.62), Vector3(-0.98, 0.98, -0.22), 42, 39, 0.0, 0.0],
	"inclina": [Vector3(-0.66, 1.08, 0.12), Vector3(-0.95, 1.05, -0.80), Vector3(-0.74, 1.08, -0.06), Vector3(-0.96, 1.04, -0.76), 27, 22, 1.0, 0.7],
	"lio_olhos": [Vector3(-0.78, 1.12, -0.34), Vector3(-1.02, 1.12, 0.48), Vector3(-0.84, 1.12, -0.22), Vector3(-1.02, 1.12, 0.48), 21, 17, 0.95, 0.6],
	"olhos": [Vector3(-0.78, 1.10, -0.10), Vector3(-0.96, 1.05, -0.76), Vector3(-0.80, 1.09, -0.16), Vector3(-0.96, 1.05, -0.76), 21, 18, 0.95, 0.6],
	"volta_1": [Vector3(0.10, 1.22, -0.82), Vector3(-0.98, 1.06, 0.36), Vector3(-0.08, 1.20, -0.62), Vector3(-1.00, 1.08, 0.42), 36, 33, 2.0, 1.0],
	"volta_2": [Vector3(-0.08, 1.18, -0.44), Vector3(-1.02, 1.07, 0.44), Vector3(-0.02, 1.16, 0.06), Vector3(-1.02, 1.08, 0.46), 33, 30, 1.8, 1.0],
	"encosto": [Vector3(-0.30, 1.30, 0.62), Vector3(-0.86, 0.98, -1.06), Vector3(-0.36, 1.28, 0.50), Vector3(-0.84, 1.02, -1.08), 27, 25, 0.0, 0.0],
	"maos": [Vector3(-0.64, 1.10, -0.50), Vector3(-1.02, 1.12, 0.42), Vector3(-0.72, 0.92, -0.44), Vector3(-1.02, 0.62, 0.08), 29, 31, 1.4, 0.8],
	"vazia": [Vector3(-0.25, 1.36, 1.35), Vector3(-0.70, 0.80, -1.10), Vector3(-0.30, 1.32, 1.12), Vector3(-0.72, 0.78, -1.10), 46, 41, 0.0, 0.0],
	"fumega": [Vector3(0.85, 1.25, 0.39), Vector3(-0.80, 0.62, -0.86), Vector3(0.55, 1.05, 0.14), Vector3(-0.80, 0.62, -0.90), 46, 38, 0.0, 0.0]}
const RESPIRO := 0.40                           ## antes de cada fala
## Silêncio a mais depois de uma fala, pelo plano em que ela está: tempo de olhar para o rosto de quem ouviu.
const DEPOIS := {"parede_fim": 1.6, "lio_perto": 0.7, "lio_olhos": 1.3, "colher": 0.3}


static func _plano(cap: Capitulo1, nome: String, s: float) -> void:
	var sala: CasaVelho = cap.mundo.arredores.velho
	var p: Array = PLANOS[nome]
	cap.cena.plano(sala.to_global(p[0]), sala.to_global(p[1]), sala.to_global(p[2]), sala.to_global(p[3]), s, p[4], p[5])
	var foco: CameraAttributesPractical = null
	if p[6] > 0.0:
		foco = CameraAttributesPractical.new()
		foco.dof_blur_far_enabled = true
		foco.dof_blur_amount = 0.07
		foco.dof_blur_far_distance = p[6]
		foco.dof_blur_far_transition = p[7]
	cap.cena.cam.attributes = foco


static func _troca(f: Array) -> bool:
	return f.size() > 2 and f[2] != ""


## Diz as falas, uma a uma, com o plano e o gesto de cada uma. O quinto dado, se houver, é o passo do teatro de sombras. `ao_mudar` recebe o plano que acabou de entrar.
static func _falas(cap: Capitulo1, falas: Array, ao_mudar := Callable()) -> void:
	var cena := cap.cena
	var ele := (cap.mundo.arredores.velho as CasaVelho).senhor
	var plano := ""
	for i in falas.size():
		var f: Array = falas[i]
		if cena.pulou:
			return
		if _troca(f):
			plano = f[2]
			var s := 0.0
			var j := i
			while j < falas.size() and (j == i or not _troca(falas[j])):
				s += RESPIRO + Interface.leitura(falas[j][1]) + 0.85 + DEPOIS.get(plano, 0.0)
				j += 1
			_plano(cap, plano, s + 0.4)
			if ao_mudar.is_valid():
				ao_mudar.call(plano)
		if f.size() > 3 and f[3] != "" and f[3] != ele.gesto():
			ele.faz(f[3], 0.8, {"debruca": "perto", "oferece": "quieto"}.get(f[3], ""))
		if f.size() > 4:
			_teatro(cap).passo(f[4], RESPIRO + Interface.leitura(f[1]) + 0.85 + DEPOIS.get(plano, 0.0))
		if i == 0:
			cap.tela.escurecer(0.0, 1.2)
			await cena.espera(0.8)
		await cena.espera(RESPIRO)
		await cena.fala(f[1], DEPOIS.get(plano, 0.0), false, f[0] == "senhor")


## O Lio entrou. A cadeira range, e tem alguém nela.
static func recebe(cap: Capitulo1) -> void:
	var sala: CasaVelho = cap.mundo.arredores.velho
	sala.senhor.volta()
	sala.senhor.alvo = cap.lio
	cap.lio.teleportar(sala.to_global(Vector3(-0.12, 0.02, 1.30)), PI)
	await _falas(cap, cap.textos.conversa.entrada)
	sala.senhor.faz("quieto")
	cap.cena.cam.attributes = null


static func tocar(cap: Capitulo1) -> void:
	var mundo := cap.mundo
	var lio := cap.lio
	var cena := cap.cena
	var tela := cap.tela
	var sala: CasaVelho = mundo.arredores.velho
	var ele := sala.senhor
	var falas: Array = cap.textos.conversa.fogo
	lio.set_physics_process(false)
	lio.teleportar(sala.to_global(BANQUINHO), PI)
	lio.sentar(true)
	ele.volta()
	ele.alvo = lio
	# a última fala fica para as mãos: a casa morre enquanto ele pergunta
	var ultima: Array = falas[-1]
	await _falas(cap, falas.slice(0, -1), func(plano: String) -> void: _ao_mudar(cap, plano))
	_apaga_o_teatro(cap, 0.0)
	ele.faz("quieto", 0.8)
	mundo.arredores.acender_velho(false, 3.2)
	Sons.tocar("respira", sala.to_global(Vector3(0, 1, 1.9)), -12.0, 0.6)
	_plano(cap, "maos", 0.5 + Interface.leitura(ultima[1]) + 0.85 + 0.5 + 0.3)
	await cena.espera(0.5)
	await cena.fala(ultima[1], 0.5)
	mundo.arredores.acender_velho(false)
	ele.some()
	ele.fumega(true)
	# ele levanta a cabeça: a casa está morta há anos, e a cadeira ainda balança
	_plano(cap, "vazia", 6.0)
	Sons.tocar("rangido", sala.to_global(Senhor.LUGAR), -6.0)
	await cena.espera(4.6)
	# o mesmo quadro da mesa posta, quando ele entrou
	_plano(cap, "fumega", 5.5)
	await cena.espera(3.8)
	tela.escurecer(1.0, 1.0)
	await cena.espera(1.4)
	tela.escurecer(1.0, 0.0)
	_guarda_a_tigela(cap)
	cena.cam.attributes = null
	lio.sentar(false)
	lio.set_physics_process(true)
	cena.termina()


## O que acontece junto com certos planos: o fogo baixa enquanto a parede conta a lenda, e a colher do Lio para no ar.
static func _ao_mudar(cap: Capitulo1, plano: String) -> void:
	var sala: CasaVelho = cap.mundo.arredores.velho
	match plano:
		"parede":
			sala.acender_ate(0.62, 1.5)
		"parede_fim":
			sala.acender_ate(0.30, 2.6)
		"vulto":
			_apaga_o_teatro(cap, 0.9)
			sala.acender_ate(0.52, 1.6)
		"colher":
			sala.acender_ate(1.0, 2.5)
			_colherada(cap)
		"rosto", "lio", "ombro_do_lio":
			_guarda_a_tigela(cap)


## A lenda na parede: nasce na primeira fala que pede e some quando ele diz quem não cumpriu.
static func _teatro(cap: Capitulo1) -> TeatroSombras:
	var sala: CasaVelho = cap.mundo.arredores.velho
	var t := sala.get_node_or_null("TeatroSombras") as TeatroSombras
	if not t:
		t = TeatroSombras.criar(sala)
		t.name = "TeatroSombras"
	return t


static func _apaga_o_teatro(cap: Capitulo1, s: float) -> void:
	var t := cap.mundo.arredores.velho.get_node_or_null("TeatroSombras") as TeatroSombras
	if t:
		t.apagar(maxf(s, 0.05))


static func _colherada(cap: Capitulo1) -> void:
	var lio := cap.lio
	lio.na_mao(PecasLenha.criar("colher"))
	lio.sentar(true)
	var tigela := PecasLenha.criar("tigela_cheia")
	tigela.name = "TigelaNaMao"
	tigela.add_child(Efeitos.vapor(Vector3(0, 0.06, 0), 0.15, 0.30, 0.30))
	cap.mundo.arredores.velho.add_child(tigela)
	tigela.position = BANQUINHO + Vector3(-0.02, 0.755, -0.45)       # a mão esquerda chega aqui no gesto de comer
	var a := lio.animador
	a.tocar("comer")
	await cap.espera(0.85)                      # a colher já saiu do caldo e ainda não chegou à boca
	if tigela.is_inside_tree():
		cap.create_tween().tween_property(a, "ritmo", 0.012, 0.30)


static func _guarda_a_tigela(cap: Capitulo1) -> void:
	var t := cap.mundo.arredores.velho.get_node_or_null("TigelaNaMao")
	if not t:
		return
	t.free()
	cap.lio.animador.ritmo = 1.0
	cap.lio.animador.soltar()
	cap.lio.na_mao(null)
	cap.lio.sentar(true)
