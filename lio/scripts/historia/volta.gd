## Depois da conversa (cenas/conversa.gd): a casa do senhor vazia, a volta ao amanhecer, o que o avô escondeu debaixo do piso e a partida com o mapa.
class_name Volta
extends Node

const PORTA := Vector3(4.95, 0, -58.0)          ## vão da porta do senhor
const BANCO := Vector3(-1.80, 0.03, 0.78)       ## em casa, junto da mesa
## As folhas na sala do senhor (medidas dela): onde estão, como estão deitadas, o desenho que se vê de longe, o gesto para pegar e o rótulo.
const FOLHAS := {
	"nomes": [Vector3(6.198, 1.47, -0.62), Vector3(0, 0, 0), "nomes", "alcancar", "Ler o papel na parede"],
	"curral": [Vector3(3.36, 0.880, 1.46), Vector3(0, 0.12, 0), "diario_1", "alcancar", "Ler o papel na mesa"],
	"criaturas": [Vector3(-0.83, 0.47, -1.08), Vector3(0, 3.6, 0), "criaturas", "abaixar", "Ler o papel na cadeira"],
	"carta": [Vector3(-1.70, 0.86, -1.655), Vector3(0, 0, 0), "diario_4", "alcancar", "Abrir o relógio"]}
## O que está no buraco: onde, o rótulo, o nome na tela e, visto de perto, a distância e a posição (em graus).
const ACHADOS := {
	"embrulho": [Vector3(0.62, -0.135, 0.52), "Pegar o embrulho", "Um embrulho", 2.45, Vector3(0, 0, 64)],
	"retrato": [Vector3(0.80, -0.105, 0.30), "Pegar o retrato", "Um retrato", 0.84, Vector3.ZERO],
	"diario": [Vector3(0.45, -0.125, 0.80), "Pegar o caderno", "Um caderno", 0.84, Vector3(78, -14, 0)]}

var cap: Capitulo1
var _luz: OmniLight3D                           ## da vela que ele leva
var _chama: MeshInstance3D
var _vela: Node3D
var _apaga := 1.0
var _tempo := 0.0

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela
@onready var sala: CasaVelho = mundo.arredores.velho


# ------------------------------------------------------------------ a vela na mão

## Acende a vela que está em `castical` ou, sem ele, uma na mão do Lio.
func _acende_vela(castical: Node3D = null) -> void:
	_vela = castical if castical else PecasLenha.criar("vela")
	if not castical:
		lio.empunhar(_vela)
	_apaga = 1.0
	_chama = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.030, 0.062)
	q.center_offset = Vector3(0, 0.029, 0)
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0)
	s.set_shader_parameter("forca", 5.0)
	q.material = s
	_chama.mesh = q
	_chama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chama.top_level = true
	_vela.add_child(_chama)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.64, 0.33)
	_luz.omni_range = 5.5
	_luz.omni_attenuation = 1.15
	_luz.light_size = 0.02
	_luz.shadow_enabled = not MateriaisCenario.leve
	_luz.shadow_bias = 0.03
	_luz.shadow_blur = 1.4
	_luz.shadow_caster_mask = 0xFFFFF & ~(1 | Mundo.CAMADA_VIVA | Mundo.CAMADA_MATA)      # nem ele nem o castiçal tapam a própria luz
	_luz.light_volumetric_fog_energy = 0.4
	mundo.add_child(_luz)
	_luz.global_position = _vela.global_transform * Vector3(0, 0.24, 0)


func _apaga_vela() -> void:
	if not is_instance_valid(_luz):
		return
	_luz.queue_free()
	lio.empunhar(null)


func _process(dt: float) -> void:
	if not is_instance_valid(_luz) or not is_instance_valid(_vela):
		return
	_tempo += dt
	var topo := _vela.global_transform * Vector3(0, 0.150, 0)
	_chama.global_position = topo
	_chama.scale = Vector3.ONE * maxf(_apaga, 0.01)
	# a luz segue a mão com um pequeno atraso e treme sozinha
	_luz.global_position = _luz.global_position.lerp(topo + Vector3(0, 0.09, 0), 1.0 - exp(-9.0 * dt))
	var k := 1.0 + 0.08 * sin(_tempo * 8.7) * sin(_tempo * 5.3) + 0.05 * sin(_tempo * 19.0) + 0.05 * sin(_tempo * 2.3)
	_luz.light_energy = (1.9 if not MateriaisCenario.leve else 2.6) * k * _apaga


# ------------------------------------------------------------------ papéis

func _le(nome: String) -> void:
	lio.controlavel = false
	cap.calar()
	await Folha.abrir(cap, nome).fechou
	lio.controlavel = true


## A folha no mundo: o papel e, um fio de cabelo acima, a tinta.
func _papel(nome: String) -> Node3D:
	var d: Array = FOLHAS[nome]
	var p := PecasLenha.criar("folha")
	var tinta := PecasLenha.criar("folha")
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(Folha.DESENHOS + d[2] + ".png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	tinta.material_override = m
	tinta.position.y = 0.0008
	tinta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(tinta)
	sala.add_child(p)
	var b := Basis.from_euler(d[1])
	if nome == "nomes":                 # presa na parede, de frente para a sala
		b = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)) * Basis(Vector3.UP, 0.05)
	elif nome == "carta":               # em pé, atrás do pêndulo
		b = Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.12)
	p.transform = Transform3D(b.scaled(Vector3.ONE * (0.72 if nome == "carta" else 1.0)), d[0])
	if nome == "criaturas":
		sala.senhor.pousa(p)
	return p


# ------------------------------------------------------------------ cena 9: a casa vazia

## Uma parede no vão da porta do senhor; quem pede a tira depois.
func fecha_porta() -> StaticBody3D:
	var fecho := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(1.3, 2.4, 0.10)
	fecho.add_child(f)
	mundo.add_child(fecho)
	fecho.global_position = PORTA + Vector3(0, 1.0, -0.22)
	return fecho


## A casa morreu enquanto ele olhava. Ele se levanta, chama e toca a cadeira, que ainda balança.
func _procura_o_senhor() -> void:
	cena.comeca()
	tela.escurecer(1.0, 0.0)
	mundo.atmosfera.mudar("noite")
	var perto := sala.to_global(Vector3(-0.42, 0.02, -0.34))
	var cadeira := sala.to_global(Senhor.LUGAR)
	lio.teleportar(sala.to_global(Vector3(-0.72, 0.02, 0.42)), PI)
	lio.caminho = [perto]
	cena.plano(sala.to_global(Vector3(2.30, 1.55, 1.25)), sala.to_global(Vector3(-0.65, 1.12, -0.35)), sala.to_global(Vector3(1.95, 1.50, 0.95)), sala.to_global(Vector3(-0.70, 1.05, -0.50)), 7.0, 48, 43)
	tela.escurecer(0.0, 0.8)
	await cena.espera(0.7)
	await cena.fala(cap.textos.pensamentos.senhor_vazio[0], 0.5)
	lio.virar_para(cadeira)
	lio.animador.tocar("alcancar")
	await cena.espera(0.5)
	cena.plano(sala.to_global(Vector3(-1.62, 1.52, 0.38)), sala.to_global(Vector3(-0.60, 1.02, -0.65)), sala.to_global(Vector3(-1.52, 1.46, 0.26)), sala.to_global(Vector3(-0.66, 0.98, -0.72)), 9.0, 58, 52)
	await cena.fala(cap.textos.pensamentos.senhor_vazio[1], 0.5)
	await cena.fala(cap.textos.pensamentos.senhor_vazio[2], 0.7)
	lio.caminho.clear()
	cena.termina()
	cap.volta_ao_jogo("noite", sala.to_global(Vector3(-0.10, 0.02, 0.10)), Vector3(1, 0, -0.2))
	cap.pensar("senhor_vazio_depois")


func casa_vazia() -> void:
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(false)
	mundo.arredores.limite_z = -INF
	mundo.casa.porta(3.0)
	sala.senhor.some(6.0)                      # a cadeira ainda balança, e a sopa dele ainda fumega
	sala.senhor.fumega(true)
	var fecho := fecha_porta()                 # até saber quem morava ali, ele não sai
	var papeis := {}
	for n: String in FOLHAS:
		papeis[n] = _papel(n)
	_acende_vela()
	Sons.ate(cap.som_da_noite, -34.0, 1.0)
	await _procura_o_senhor()
	cap.objetivo("quem_morava")
	var lidas := [0]
	for n: String in ["nomes", "curral", "criaturas"]:
		_folha_na_sala(n, papeis[n], lidas)
	var insistiu := -9.0
	while lidas[0] < 3:
		if lio.controlavel and _tempo - insistiu > 9.0 and cap._perto(PORTA, 0.95):
			insistiu = _tempo
			cap.pensar("ainda_nao")
		await get_tree().physics_frame
	# o relógio parado bate uma vez
	await cap.espera(4.5)
	Sons.tocar("madeira_2", sala.to_global(FOLHAS.carta[0]), 2.0, 0.6)
	cap.pensar("relogio")
	var r := cap.coisa("relogio_carta", sala.to_global(FOLHAS.carta[0]), 2.1, "alcancar", FOLHAS.carta[4])
	await r.usado
	r.ativo = false
	# atrás do pêndulo
	cena.comeca()
	cena.plano(sala.to_global(Vector3(-1.10, 1.22, -0.62)), sala.to_global(Vector3(-1.72, 0.98, -1.68)), sala.to_global(Vector3(-1.24, 1.14, -0.86)), sala.to_global(Vector3(-1.72, 0.92, -1.68)), 4.0, 42, 36)
	await cena.espera(2.4)
	cena.termina()
	papeis.carta.queue_free()
	await _le("carta")
	cap.pensar("li_carta")
	cap.objetivo("para_casa")
	fecho.queue_free()
	var sai := cap.coisa("sair", PORTA + Vector3(0, 1.1, -0.30), 1.6, "", "Sair")
	await sai.usado
	sai.ativo = false
	lio.controlavel = false
	create_tween().tween_property(self, "_apaga", 0.0, 0.7)
	tela.escurecer(1.0, 1.6)
	await cap.espera(1.9)
	sala.senhor.fumega(false)
	_apaga_vela()
	for n: String in papeis:
		if is_instance_valid(papeis[n]):
			papeis[n].queue_free()


func _folha_na_sala(nome: String, papel: Node3D, lidas: Array) -> void:
	var i := cap.coisa("folha_" + nome, sala.to_global(FOLHAS[nome][0]), 1.65, FOLHAS[nome][3], FOLHAS[nome][4])
	await i.usado
	i.ativo = false
	if nome != "nomes":                 # a da parede fica onde ele a pregou
		papel.queue_free()
	await _le(nome)
	cap.pensar("li_" + nome)
	lidas[0] += 1


# ------------------------------------------------------------------ cena 10: o que a casa guardava

func volta() -> void:
	var a := mundo.arredores
	a.limite_z = -26.3
	a.acender_velho(false)
	a.acender_lampiao(false)
	mundo.casa.forca_fogo = 0.22
	mundo.casa.forca_velas = 0.0
	mundo.casa.esconderijo(true)
	mundo.casa.porta_ao_vento()
	var dia := _dia_pela_porta()
	lio.cajado_visivel(false)
	var machado := _machado_no_cepo()
	var achados := _enche_o_buraco()
	var i := 0
	for k in a.curva.size():
		if absf(a.curva[k].z + 21.5) < absf(a.curva[i].z + 21.5):
			i = k
	cap.volta_ao_jogo("amanhecer", a.curva[i] + Vector3(0, 0.05, 0), (a.curva[i - 3] - a.curva[i]) * Vector3(1, 0, 1))
	Sons.ate(cap.som_da_noite, -40.0, 3.0)
	cap.objetivo("para_casa")
	cap.pegadas()
	cap.poe_o_cachimbo()
	await cap.espera(1.4)
	cap.pensar("amanhece")
	await cap.ate(func() -> bool: return lio.global_position.z > -17.2)
	Sons.tocar("estranho", lio.global_position + Vector3(0, 0, 8), -8.0)
	cap.pensar("rastro")
	await cap.ate(func() -> bool: return lio.global_position.z > -10.2)
	cap.pensar("porta_aberta")
	cap.objetivo("machado")
	var pega := cap.coisa("machado", machado.global_position + Vector3(0, 0.1, 0), 1.9, "abaixar", "Pegar o machado")
	await pega.usado
	pega.ativo = false
	machado.queue_free()
	Sons.tocar("madeira_3", lio.global_position, -4.0, 1.1)
	lio.empunhar(PecasLenha.criar("machado"))
	cap.pensar("quem_esta_ai")
	cap.objetivo("entrar_devagar")
	await cap.ate(func() -> bool: return Mundo.na_casa(lio.global_position, -0.7))
	cap.pensar("nada_levado")
	cap.objetivo("o_que_mudou")
	var tabuas := cap.coisa("tabuas", Vector3(0.62, 0.05, 0.54), 1.6, "abaixar", "Olhar as tábuas")
	await tabuas.usado
	tabuas.ativo = false
	lio.empunhar(null)
	var largado := PecasLenha.criar("machado")
	mundo.add_child(largado)
	largado.global_transform = Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, PI / 2), Vector3(1.35, 0.035, 1.15))
	# do outro lado do buraco, contra a claridade da porta
	cena.comeca()
	cap.objetivo("")
	lio.teleportar(Vector3(0.62, 0.02, -0.46), 0.0)
	lio.animador.tocar("abaixar")
	cena.plano(Vector3(0.02, 1.02, 2.50), Vector3(0.64, 0.68, -0.30), Vector3(0.12, 0.96, 2.32), Vector3(0.64, 0.64, -0.30), 4.2, 56, 53)
	await cena.fala(cap.textos.pensamentos.de_baixo[0], 0.4)
	cena.plano(Vector3(0.50, 1.32, 1.30), Vector3(0.63, -0.12, 0.50), Vector3(0.54, 1.02, 1.12), Vector3(0.63, -0.12, 0.52), 4.2, 44, 40)
	await cena.fala(cap.textos.pensamentos.de_baixo[1], 0.8)
	cena.termina()
	cap.objetivo("ver_buraco")
	var vistos := [0]
	for n: String in ACHADOS:
		_achado(n, achados[n], vistos)
	await cap.ate(func() -> bool: return vistos[0] >= 3)
	cap.objetivo("mesa")
	var mesa := cap.coisa("mesa", Vector3(-2.15, 0.80, 0.80), 1.6, "", "Sentar e ler")
	await mesa.usado
	mesa.ativo = false
	cap.objetivo("")
	await _na_mesa()
	largado.queue_free()
	dia.queue_free()


## O dia entra baixo pela porta aberta e bate no buraco; quem o recorta no chão é a própria porta, balançando.
func _dia_pela_porta() -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = Color(0.86, 0.92, 1.0)
	l.light_energy = 2.9
	l.light_specular = 0.3
	l.spot_range = 13.0
	l.spot_attenuation = 0.2
	l.spot_angle = 15.0 if not MateriaisCenario.leve else 7.0
	l.spot_angle_attenuation = 0.6
	l.light_size = 0.10
	l.shadow_enabled = not MateriaisCenario.leve
	l.shadow_blur = 1.5
	l.shadow_caster_mask = 1 | Mundo.CAMADA_CASA | Mundo.CAMADA_VIVA
	l.light_cull_mask = 1 | Mundo.CAMADA_CASA | Mundo.CAMADA_VIVA
	mundo.add_child(l)
	l.look_at_from_position(Vector3(1.93, 3.75, -8.56), Vector3(0.62, 0.0, 0.54))
	# o que o chão claro devolve para a sala
	var volta_da_luz := OmniLight3D.new()
	volta_da_luz.light_color = Color(0.70, 0.80, 0.95)
	volta_da_luz.light_energy = 0.55
	volta_da_luz.light_specular = 0.1
	volta_da_luz.omni_range = 4.6
	volta_da_luz.omni_attenuation = 0.8
	volta_da_luz.light_volumetric_fog_energy = 0.0
	volta_da_luz.light_cull_mask = l.light_cull_mask
	l.add_child(volta_da_luz)
	volta_da_luz.global_position = Vector3(0.75, 0.45, -0.60)
	return l


func _machado_no_cepo() -> Node3D:
	var m := PecasLenha.criar("machado")
	mundo.add_child(m)
	# a cabeça enterrada no topo do cepo, o cabo subindo para o lado de quem chega
	var cabo := Vector3(-0.72, 0.62, -0.32).normalized()
	var y := -cabo
	var z := y.cross(Vector3.UP).normalized()
	m.global_transform = Transform3D(Basis(y.cross(z), y, z), cap.inverno.cepo + cabo * 0.42 + Vector3(0, 0.035, 0))
	return m


func _enche_o_buraco() -> Dictionary:
	var d := {}
	for n: String in ACHADOS:
		d[n] = PecasLenha.criar(n)
		mundo.casa.add_child(d[n])
		d[n].position = ACHADOS[n][0]
	d.embrulho.basis = Basis(Vector3.UP, 0.62) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.8)
	d.retrato.basis = Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, deg_to_rad(-68))
	d.diario.basis = Basis(Vector3.UP, 0.45)
	return d


## Pega, olha de perto e guarda.
func _achado(nome: String, peca: Node3D, vistos: Array) -> void:
	var d: Array = ACHADOS[nome]
	var i := cap.coisa("achado_" + nome, peca.global_position, 1.7, "abaixar", d[1])
	await i.usado
	i.ativo = false
	peca.queue_free()
	lio.controlavel = false
	cap.objetivo("")
	cap.pensar(nome + "_perto")
	await Exame.abrir(cap, PecasLenha.criar(nome), d[2], d[3], d[4]).fechou
	if nome == "embrulho":              # desenrola o pano
		var pau: Node3D = preload("res://assets/characters/lio/cajado.glb").instantiate()
		cap.pensar("cajado_perto")
		await Exame.abrir(cap, pau, "Um cajado partido", 2.1, Vector3(0, 0, 64)).fechou
		lio.cajado_visivel(true)
	lio.controlavel = true
	vistos[0] += 1


## À mesa: o diário, a folha do senhor ao lado e, dentro da capa, o mapa.
func _na_mesa() -> void:
	var casa := mundo.casa
	var na_mesa: Array[Node3D] = []
	for a: Array in [["retrato", Vector3(-2.74, 0.905, 0.52), Basis(Vector3.UP, PI / 2 - 0.35) * Basis(Vector3.RIGHT, -0.16)], ["diario", Vector3(-2.42, 0.797, 0.78), Basis(Vector3.UP, PI / 2 + 0.1)],
			["folha", Vector3(-2.40, 0.768, 1.07), Basis(Vector3.UP, PI / 2 - 0.25)], ["vela", Vector3(-2.66, 0.842, 1.02), Basis()]]:
		var p := PecasLenha.criar(a[0])
		casa.add_child(p)
		p.transform = Transform3D(a[2], a[1])
		na_mesa.append(p)
	cena.comeca()                                 # o cajado fica fora do quadro: nada aqui o junta ao retrato
	tela.escurecer(1.0, 0.7)
	await cena.espera(0.9)
	lio.cajado_visivel(false)
	lio.set_physics_process(false)
	lio.teleportar(BANCO, -PI / 2)
	lio.sentar(true)
	_acende_vela(na_mesa[3])
	cena.plano(Vector3(-0.98, 1.62, 1.62), Vector3(-2.40, 0.86, 0.72), Vector3(-1.12, 1.56, 1.46), Vector3(-2.42, 0.86, 0.74), 9.0, 42, 36)
	tela.escurecer(0.0, 1.0)
	await cena.espera(2.6)
	await Folha.abrir(cap, "diario").fechou
	# a vela no rosto dele; lá atrás, a porta aberta
	cena.plano(Vector3(-2.72, 1.18, 0.40), Vector3(-1.72, 1.13, 0.80), Vector3(-2.62, 1.18, 0.48), Vector3(-1.72, 1.15, 0.80), 16.0, 38, 32)
	await cena.espera(1.0)
	for t: String in cap.textos.pensamentos.li_diario:
		await cena.fala(t, 0.5)
	cena.plano(Vector3(-1.95, 1.22, 1.16), Vector3(-2.42, 0.80, 0.78), Vector3(-2.05, 1.14, 1.08), Vector3(-2.42, 0.80, 0.78), 7.0, 38, 34)
	await cena.fala(cap.textos.pensamentos.capa_grossa[0], 0.5)
	await Folha.abrir(cap, "mapa").fechou
	# a vela se apaga sozinha e o dia entra pela porta
	mundo.atmosfera.mudar("tarde", 7.0)
	create_tween().tween_property(self, "_apaga", 0.0, 0.9)
	cena.plano(Vector3(-2.78, 1.42, 1.52), Vector3(0.9, 1.05, -2.6), Vector3(-2.70, 1.46, 1.36), Vector3(1.0, 1.10, -2.8), 13.0, 50, 44)
	await cena.espera(2.0)
	for t: String in cap.textos.pensamentos.quem_tinha_de_ir:
		await cena.fala(t, 0.8)
	tela.escurecer(1.0, 1.8)
	await cena.espera(2.2)
	tela.escurecer(1.0, 0.0)
	if is_instance_valid(_luz):
		_luz.queue_free()
	for p in na_mesa:
		p.queue_free()
	Progresso.guardar("retrato")                  # o diário e o retrato vão com ele
	lio.sentar(false)
	lio.set_physics_process(true)
	cena.termina()


# ------------------------------------------------------------------ a partida

## Ele apaga o fogo, sai e vai fechar a casa; a mão para no meio.
func despedida(retomou: bool) -> void:
	mundo.arredores.limite_z = -26.3
	mundo.casa.esconderijo(false)
	mundo.casa.porta(54.0)
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(false)
	mundo.casa.forca_fogo = 0.22
	lio.cajado_visivel(true)
	cap.volta_ao_jogo("tarde", Vector3(-0.9, 0.02, 0.2), Vector3(-1, 0, -0.8))
	if not retomou:
		cap.pensar("vou_eu")
	var casa := mundo.casa
	cap.objetivo("despedida")
	cap._coisas.lareira.ativo = false
	var fogo := cap.coisa("espalhar_brasas", Vector3(-2.35, 0.55, -1.72), 1.7, "abaixar", "Espalhar as brasas")
	await fogo.usado
	fogo.ativo = false
	Sons.tocar("fervura", Vector3(-2.35, 0.4, -1.72), -10.0, 0.8)
	var t := create_tween().set_parallel()
	t.tween_property(casa, "forca_fogo", 0.0, 2.6)
	t.tween_property(casa, "forca_velas", 0.0, 1.6).set_delay(1.4)
	cap.objetivo("fechar_casa")
	await cap.ate(func() -> bool: return lio.global_position.z < -3.7)
	var porta := cap.coisa("encostar_porta", Vector3(1.25, 1.1, -3.25), 1.7, "", "Fechar a porta")
	await porta.usado
	porta.ativo = false
	cap.objetivo("")
	cena.comeca()
	lio.teleportar(cap.no_chao(Vector3(1.02, 0.6, -3.92)), 0.12)
	cena.plano(Vector3(2.30, 1.50, -4.95), Vector3(1.10, 1.22, -3.50), Vector3(2.12, 1.46, -4.72), Vector3(1.10, 1.24, -3.50), 6.5, 40, 35)
	await cena.espera(0.4)
	lio.animador.tocar("alcancar")
	Sons.tocar("porta", Vector3(1.2, 1, -3), -8.0, 0.9)
	casa.porta(15.0, 1.5)
	await cena.espera(2.3)
	await cena.fala(cap.textos.pensamentos.porta_encostada[0], 0.8)
	lio.camera.yaw = 0.0
	cena.termina()


func partida(retomou: bool) -> void:
	mundo.arredores.limite_z = -26.3
	if retomou:
		lio.cajado_visivel(true)
		cap.volta_ao_jogo("tarde", Vector3(-1.2, 0.1, -9.4), Vector3(1, 0, -0.6))
	mundo.casa.porta(15.0)
	mundo.casa.forca_fogo = 0.0
	mundo.casa.forca_velas = 0.0
	mundo.preparar("mata")
	cap.objetivo("partir")
	var portao := cap.coisa("portao", mundo.arredores.lugares.portao + Vector3(0, 1.1, 0), 2.3, "", "Partir")
	await portao.usado
	portao.ativo = false
	cap.objetivo("")
	cena.comeca()
	tela.escurecer(1.0, 1.4)
	await cap.espera(1.5)
	var f := Folha.abrir(cap, "mapa", 5.0, 0.36)
	await cap.espera(1.0)
	while not mundo.pronto("mata"):
		await get_tree().process_frame
	var j := cap.cacada.entrar("tarde")
	await get_tree().physics_frame
	lio.teleportar(j.lugares.entrada + Vector3(0, 0.1, 0), atan2(j.curva[6].x - j.curva[0].x, j.curva[6].z - j.curva[0].z))
	await cap.espera(4.6)
	f.fechar()
	await f.fechou
	cena.termina()
	tela.escurecer(0.0, 2.0)
	cap.objetivo("trilha_nova")
	await cap.espera(2.0)
	cap.pensar("longe_de_casa")
	await cap.espera(4.0)

