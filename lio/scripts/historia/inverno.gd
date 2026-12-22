## Abertura do Capítulo 1, antes do sonho: partir a lenha, levá-la ao galpão, acender a lareira e ter a casa para si.
class_name Inverno
extends Node

const BATE := 0.60                      ## fração do gesto "rachar" em que o machado encontra a madeira
const FAGULHAS := [0.30, 0.48, 0.655]   ## o mesmo para as batidas da pederneira no gesto "acender"
const LONGE_DO_CEPO := 0.90             ## do cepo aos pés do Lio, na distância em que a lâmina cai no meio da tora
const TOPO := 0.44                      ## altura do cepo
const ACHAS := 3                        ## quantas o jogador racha, além da primeira
const DIANTE_DO_FOGO := Vector3(-1.52, 0.02, -1.72)
const BRASEIRO := Vector3(-2.60, 0.17, -1.72)

var cap: Capitulo1
var _machado: MeshInstance3D
var _acha: Node3D                       ## a tora em pé no cepo
var _metades: Array[RigidBody3D] = []
var _no_fogo: Array[Node3D] = []
var _lampiao: Node3D
var _espera_golpe := false

signal _golpe_pedido

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela
@onready var cepo: Vector3 = mundo.arredores.lugares.cepo + Vector3(0, TOPO, 0)


# ------------------------------------------------------------------ cena 1: a lenha

func lenha() -> void:
	mundo.atmosfera.mudar("entardecer")
	mundo.arredores.limite_z = -10.5
	mundo.arredores.acender_velho(false)
	mundo.arredores.acender_lampiao(true)
	_casa_apagada()
	lio.cajado_visivel(false)
	_lampiao_no_chao()
	_machado = PecasLenha.criar("machado")
	lio.na_mao(_machado)
	lio.estados.trocar(PlayerStateMachine.State.INTERACT, true)
	lio.teleportar(_chao(cepo + Vector3(-LONGE_DO_CEPO, 0, 0)), PI / 2)
	await _primeira_machadada()
	lio.camera.yaw += 0.75              # de lado, para as costas dele não esconderem o cepo
	lio.camera.pitch = deg_to_rad(-13)
	lio.camera.encaixar()
	tela.licao("Partir a lenha", "Botão esquerdo do mouse", "0/%d" % ACHAS)
	for i in ACHAS:
		_espera_golpe = true
		await _golpe_pedido
		_espera_golpe = false
		await _golpe()
		tela.contar("%d/%d" % [i + 1, ACHAS])
		if i < ACHAS - 1:
			await _pega_outra()
	tela.fecha_licao()
	await _crava_o_machado()
	lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
	await _leva_ao_galpao()


## No escuro só se ouve o machado; a imagem abre na terceira batida.
func _primeira_machadada() -> void:
	cena.comeca()
	tela.escurecer(1.0, 0.0)
	_poe_acha()
	await cena.espera(1.6)
	Sons.tocar("machadada", cepo, -9.0, 0.96)
	await cena.espera(2.3)
	Sons.tocar("machadada", cepo, -6.0, 1.02)
	await cena.espera(0.9)
	cena.plano(cepo + Vector3(1.75, 0.42, -0.72), cepo + Vector3(-0.40, 0.24, 0.02), cepo + Vector3(2.15, 0.55, -0.98), cepo + Vector3(-0.40, 0.32, 0), 8.0, 54, 50)
	tela.escurecer(0.0, 0.5)
	await _golpe()
	await cena.fala(cap.textos.pensamentos.inverno[0], 0.3)
	# de longe: a casa sem fumaça, o galpão, um homem só
	cena.plano(cepo + Vector3(-3.5, 0.95, -1.5), cepo + Vector3(1.6, 0.75, 0.3), cepo + Vector3(-3.3, 1.05, -1.9), cepo + Vector3(1.8, 0.8, 0.3), 8.0, 56, 52)
	_poe_acha()
	await cena.fala(cap.textos.pensamentos.inverno[1], 0.1)
	await cena.fala(cap.textos.pensamentos.inverno[2], 0.6)
	cena.termina()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("golpe") or e.is_action_pressed("interagir"):
		pede_golpe()


func pede_golpe() -> void:
	if _espera_golpe and lio.controlavel:
		_golpe_pedido.emit()


## Em pé no cepo, com a fenda voltada para a lâmina.
func _poe_acha() -> void:
	if _acha:
		_acha.queue_free()
	_acha = Node3D.new()
	for n: String in ["metade_a", "metade_b"]:
		_acha.add_child(PecasLenha.criar(n))
	mundo.add_child(_acha)
	_acha.global_transform = Transform3D(Basis(Vector3.UP, PI / 2 + randf_range(-0.12, 0.12)), cepo - Vector3(0, 0.02, 0))


## O lampião que ele traz para enxergar o cepo no fim da tarde.
func _lampiao_no_chao() -> void:
	_lampiao = PecasLenha.criar("lampiao")
	mundo.add_child(_lampiao)
	_lampiao.global_position = _chao(cepo + Vector3(0.34, 0, 0.66)) - Vector3(0, 0.03, 0)
	var l := OmniLight3D.new()
	l.position = Vector3(0, 0.17, 0)
	l.light_color = Color(1.0, 0.58, 0.28)
	l.light_energy = 1.7
	l.light_volumetric_fog_energy = 0.6
	l.omni_range = 5.0
	l.omni_attenuation = 1.25
	l.light_cull_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
	l.shadow_enabled = not MateriaisCenario.leve
	l.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_MATA
	_lampiao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lampiao.add_child(l)


func _golpe() -> void:
	var s := lio.animador.duracao("rachar")
	lio.animador.tocar("rachar")
	Sons.tocar("assobio_forte", cepo, -10.0, 0.9, s * (BATE - 0.10))
	await cap.espera(s * BATE)
	Sons.tocar("machadada", cepo, 0.0, randf_range(0.93, 1.06))
	lio.camera.tremer(0.018)
	_racha()
	await cap.espera(s * (1.0 - BATE) - 0.1)


## A tora vira dois corpos soltos, cada um para um lado.
func _racha() -> void:
	for m: MeshInstance3D in _acha.get_children():
		var lado := 1.0 if m.name == "metade_a" else -1.0
		var b := RigidBody3D.new()
		b.collision_layer = 0
		b.collision_mask = 1
		b.mass = 1.6
		b.angular_damp = 1.2
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = Vector3(0.085, 0.35, 0.17)
		f.position = Vector3(0.046 * lado, 0.185, 0)
		b.add_child(f)
		mundo.add_child(b)
		b.global_transform = m.global_transform
		m.reparent(b)
		var fora := b.global_basis.x * lado
		b.linear_velocity = fora * randf_range(1.3, 1.9) + Vector3(randf_range(0.0, 0.5), 0.9, 0)
		b.angular_velocity = fora.cross(Vector3.UP) * randf_range(-4.5, -2.5)
		_metades.append(b)
	_acha.queue_free()
	_acha = null
	var lascas := Efeitos.particulas(cepo + Vector3(0, 0.12, 0), 16, 0.7, Vector2(0.012, 0.012), Color(0.42, 0.30, 0.18, 0.9), Color(0.30, 0.22, 0.14, 0.0), 2.2, 0.05, 0.5, Vector3(0, -7.0, 0))
	lascas.one_shot = true
	lascas.explosiveness = 0.95
	lascas.finished.connect(lascas.queue_free)
	mundo.add_child(lascas)


## Abaixa, volta com outra tora na mão esquerda e a põe em pé.
func _pega_outra() -> void:
	var s := lio.animador.duracao("abaixar")
	lio.animador.tocar("abaixar")
	await cap.espera(s * 0.45)
	_poe_acha()
	var fim := _acha.global_transform
	var mao := BoneAttachment3D.new()
	mao.bone_name = "LeftHand"
	lio.visual.find_child("Skeleton3D", true, false).add_child(mao)
	var t := 0.0
	while t < s * 0.47:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k := smoothstep(s * 0.20, s * 0.44, t)
		var na_mao := Transform3D(fim.basis * Basis(Vector3.RIGHT, 0.5), mao.global_position - Vector3(0, 0.20, 0))
		_acha.global_transform = na_mao.interpolate_with(fim, k)
	_acha.global_transform = fim
	Sons.tocar("madeira_2", cepo, -16.0, 1.3)
	mao.queue_free()


func _crava_o_machado() -> void:
	var s := lio.animador.duracao("rachar")
	lio.animador.tocar("rachar")
	await cap.espera(s * BATE)
	Sons.tocar("madeira_3", cepo, -2.0, 0.8)
	lio.camera.tremer(0.012)
	_machado.reparent(mundo)
	lio.na_mao(null)
	var a := _machado.global_transform * _machado.get_aabb()
	_machado.global_position.y += cepo.y - 0.055 - a.position.y
	await cap.espera(s * (1.0 - BATE))


## A braçada, o galpão e a parte que volta com ele.
func _leva_ao_galpao() -> void:
	cap.objetivo("juntar")
	var juntar := cap.coisa("juntar", cepo + Vector3(0, -0.2, 0), 1.7, "abaixar", "Juntar a lenha")
	await juntar.usado
	juntar.ativo = false
	Sons.tocar("lenha", cepo, -4.0)
	for m in _metades:
		m.queue_free()
	_metades.clear()
	lio.carregar(PecasLenha.criar("bracada"))
	await cap.espera(0.8)
	cap.objetivo("galpao")
	var vaga: Vector3 = mundo.arredores.lugares.vaga
	var empilhar := cap.coisa("empilhar", vaga + Vector3(0, 0.5, 0), 1.7, "abaixar", "Empilhar a lenha")
	await empilhar.usado
	empilhar.ativo = false
	Sons.tocar("lenha", vaga, -3.0, 0.94)
	_pilha_no_galpao()
	lio.carregar(PecasLenha.feixe())
	await cap.espera(1.4)


func _pilha_no_galpao() -> void:
	var p := PecasLenha.criar("bracada")
	mundo.add_child(p)
	p.global_transform = Transform3D(Basis(Vector3.UP, 0.06), mundo.arredores.lugares.vaga + Vector3(0, 0.09, 0))


# ------------------------------------------------------------------ cena 2: a lareira

func _casa_apagada() -> void:
	mundo.casa.forca_fogo = 0.0
	mundo.casa.forca_velas = 0.0


func lareira(retomou: bool) -> void:
	mundo.arredores.limite_z = -10.5
	_casa_apagada()
	if retomou:
		lio.cajado_visivel(false)
		mundo.arredores.acender_lampiao(true)
		_lampiao_no_chao()
		_pilha_no_galpao()
		lio.carregar(PecasLenha.feixe())
		cap.volta_ao_jogo("entardecer", Vector3(4.5, 0.12, -3.1), Vector3(-0.4, 0, -1))
	cap.pensar("esta_fica")
	cap.objetivo("lareira")
	mundo.atmosfera.mudar("crepusculo", 50.0)
	var por := cap.coisa("por_lenha", Vector3(-2.35, 0.55, -1.72), 1.6, "abaixar", "Pôr a lenha")
	cap.ate(func() -> bool: return Mundo.na_casa(lio.global_position, -0.7) or etapa_passou(), func() -> void: cap.pensar("casa_fria"))
	await por.usado
	por.ativo = false
	Sons.tocar("lenha", por.global_position, -6.0)
	lio.carregar(null)
	_lenha_no_fogo()
	await cap.espera(1.4)
	var acender := cap.coisa("acender", Vector3(-2.35, 0.55, -1.72), 1.6, "", "Acender o fogo")
	await acender.usado
	acender.ativo = false
	await _acende()


func etapa_passou() -> bool:
	return cap.etapa != Capitulo1.Etapa.LAREIRA


func _lenha_no_fogo() -> void:
	for a: Array in [[-0.07, 0.0, 0.02, 0.16], [0.05, 0.0, -0.01, -0.12], [-0.02, 0.085, 0.0, 0.42]]:
		var m := PecasLenha.criar("metade_a")
		for i in m.mesh.get_surface_count():        # a um palmo da luz do fogo, a madeira clara estouraria
			var mat: StandardMaterial3D = m.mesh.surface_get_material(i).duplicate()
			mat.albedo_color = mat.albedo_color.darkened(0.72)
			m.set_surface_override_material(i, mat)
		mundo.add_child(m)
		m.global_transform = Transform3D(Basis(Vector3.UP, a[3]) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.6), BRASEIRO + Vector3(a[0], a[1], a[2])).translated_local(Vector3(0, -0.185, 0))
		_no_fogo.append(m)


## Três batidas: as duas primeiras não pegam; na terceira a casa inteira muda de cor.
func _acende() -> void:
	cena.comeca()
	cap.objetivo("")
	lio.teleportar(DIANTE_DO_FOGO, -PI / 2)
	lio.animador.tocar("acender")
	var s := lio.animador.duracao("acender")
	cena.plano(Vector3(-1.62, 0.92, -0.05), Vector3(-2.02, 0.66, -1.70), Vector3(-1.72, 0.84, -0.20), Vector3(-2.08, 0.62, -1.70), 5.0, 58, 52)
	var t := 0.0
	for i in 3:
		await cena.espera(s * FAGULHAS[i] - t)
		t = s * FAGULHAS[i]
		if not cena.pulou:
			Sons.tocar("pederneira", BRASEIRO, -3.0, randf_range(0.94, 1.06))
			mundo.casa.faiscar(i == 2)
	mundo.casa.avivar(0.22, 1.2)
	await cena.espera(1.5)
	# o canto oposto da sala: o azul recua e tudo ganha cor
	mundo.casa.avivar(1.0, 4.5)
	create_tween().tween_property(mundo.casa, "forca_velas", 1.0, 3.0).set_delay(2.2)
	cena.plano(Vector3(2.30, 1.55, 2.45), Vector3(-1.35, 1.05, -1.6), Vector3(1.85, 1.50, 1.95), Vector3(-1.5, 1.0, -1.6), 9.0, 58, 52)
	await cena.espera(4.6)
	await cena.fala(cap.textos.pensamentos.mora_alguem[0], 1.0)
	tela.escurecer(1.0, 1.2)
	await cena.espera(1.4)
	mundo.casa.forca_fogo = 1.0
	mundo.casa.forca_velas = 1.0
	cena.termina()
	await CenaComida.tocar(cap)


# ------------------------------------------------------------------ cena 4: a casa para si

func descanso() -> void:
	mundo.arredores.limite_z = -10.5
	mundo.arredores.acender_lampiao(true)
	mundo.casa.forca_fogo = 0.85
	mundo.casa.forca_velas = 1.0
	lio.cajado_visivel(false)
	if _lampiao:
		_lampiao.queue_free()
		_lampiao = null
	if _no_fogo.is_empty():
		_lenha_no_fogo()
	cap.volta_ao_jogo("noite", Vector3(-0.7, 0.02, 0.3), Vector3(1, 0, 0.4))
	Sons.ate(cap.som_da_noite, -26.0, 4.0)
	cap.examinaveis(["escritos", "bau", "lareira", "boneco_pequeno"])
	cap.objetivo("descanso")
	var cama := cap.coisa("antes_de_dormir", Vector3(2.30, 0.70, 1.80), 1.5, "", "Dormir")
	cap.ate(func() -> bool: return Vector2(lio.global_position.x - 0.56, lio.global_position.z - 0.5).length() < 0.42 or cap.etapa != Capitulo1.Etapa.DESCANSO, _tabua_range)
	await cama.usado
	cama.ativo = false
	cap.objetivo("")
	cap.examinaveis([])
	lio.controlavel = false
	await cap.espera(1.2)
	tela.escurecer(1.0, 2.0)
	await cap.espera(2.8)
	for m in _no_fogo:
		m.queue_free()
	_no_fogo.clear()


## A tábua que esconde o que ele só vai achar no fim do capítulo.
func _tabua_range() -> void:
	if cap.etapa == Capitulo1.Etapa.DESCANSO:
		Sons.tocar("rangido", lio.global_position, 0.0)
		cap.pensar("tabua")


func _chao(p: Vector3) -> Vector3:
	var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 3.0, 1)
	var h := mundo.get_world_3d().direct_space_state.intersect_ray(r)
	return h.position + Vector3(0, 0.02, 0) if h else p
