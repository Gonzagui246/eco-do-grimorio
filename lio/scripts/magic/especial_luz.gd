## O especial. O Lio conjura como qualquer outro poder, cresce e passa a ser o mago gigante de luz, com o cajado aceso.
## Quem joga continua com os mesmos botões: andar, golpear e esquivar valem para o gigante, com mais alcance e mais peso.
## A barra enche lutando e desce enquanto ele é gigante. F chama a chuva de luz; o botão do especial, de novo, solta o clarão e encerra.
class_name EspecialLuz
extends Node

signal mudou(gigante: bool)

enum F { COMUM, PREPARA, CRESCE, GIGANTE, ENCOLHE }

const COR := GiganteLuz.COR
const TAMANHO := 3.4                    ## vezes o tamanho do Lio
const DURA := 18.0                      ## segundos com a barra cheia
const POR_ACERTO := 5.0
const RITMO := 0.84                     ## os gestos dele são um pouco mais lentos
const ALCANCE := 2.3                    ## vezes o alcance dos golpes do Lio
const DANO := 2.6
const TRONCOS := 1 << 4                  ## camada só dos troncos: o gigante e a câmera dele passam por entre as árvores
const ASAS := 0.36                      ## abertura das asas ao andar; num golpe elas se abrem

var carga := 0.0                        ## 0 a 100
var fase := F.COMUM
var ativo: bool:                        ## quem joga está com o gigante
	get: return fase == F.CRESCE or fase == F.GIGANTE
var combate: CombatComponent
var lio: PlayerController
var _gigante: GiganteLuz
var _aneis := AneisMagia.new()
var _aura := ShaderMaterial.new()
var _madeira_de_luz := ShaderMaterial.new()
var _cajado: Node3D
var _malhas: Array[Node] = []           ## o corpo do Lio e o cajado de madeira
var _tween: Tween


func _ready() -> void:
	lio = combate.lio
	combate.golpeou.connect(func(_g: String, n: int) -> void: ganhar(POR_ACERTO * mini(n, 3)))
	combate.esquiva_perfeita.connect(func() -> void: ganhar(10.0))
	combate.apanhou.connect(func(d: int) -> void: ganhar(d * 0.3))
	combate.magia.conjurou.connect(func(q: String) -> void:
		if not Poderes.GIGANTE.has(q):
			ganhar(5.0))
	Progresso.mudou.connect(_montar)
	_montar.call_deferred()


func _exit_tree() -> void:
	EfeitosGolpe.sem_ar = false
	_abre_caminho(0.0)


## 0 a 1: as penas, o corpo e as folhas perto da câmera se apagam para não tapar a luta.
func _abre_caminho(k: float) -> void:
	RenderingServer.global_shader_parameter_set("folha_abre", 7.0 * k)
	if _gigante:
		_gigante._pena.set_shader_parameter("some_perto", 9.0 * k)
		_gigante._corpo.set_shader_parameter("some_perto", 4.0 * k)
		_madeira_de_luz.set_shader_parameter("some_perto", 4.0 * k)


func _solta_troncos(sim: bool) -> void:
	for b: StaticBody3D in get_tree().get_nodes_in_group("tronco"):
		b.collision_layer = TRONCOS if sim else 1


## O corpo de luz fica pronto e escondido desde que o Lio tem o poder, para a primeira vez não engasgar.
func _montar() -> void:
	if _gigante or not Progresso.especial or not lio.is_node_ready():
		return
	_malhas = _pecas(lio.visual.get_node("CharacterModel"), true)          # só o que veio do modelo, sem os brilhos presos às mãos
	_gigante = GiganteLuz.new()
	lio.visual.add_child(_gigante)
	_gigante.montar(lio, TAMANHO, true)
	_gigante.asas = 0.55
	var madeira: Node3D = lio.get_node("Equipment/Staff/Cajado")
	_cajado = madeira.duplicate()
	_cajado.name = "CajadoLuz"
	madeira.add_sibling(_cajado)
	for m: ShaderMaterial in [_aura, _madeira_de_luz]:
		m.shader = load("res://shaders/mago_luz.gdshader")
		m.set_shader_parameter("cor", COR)
		m.set_shader_parameter("aura", 1.0)
		m.set_shader_parameter("forca", 0.0)
		m.set_shader_parameter("ruido", GiganteLuz._ruido())
	for m in _pecas(_cajado, false):
		m.material_override = _madeira_de_luz
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_malhas.append_array(_pecas(madeira, true))
	lio.add_child(_aneis)
	_aneis.position.y = 1.2
	_aneis.montar(COR, 1.0, 6, 8, 5)
	_mostra(false)
	lio.animador.pisou.connect(_pisada)


func _pecas(n: Node, do_modelo: bool) -> Array[Node]:
	var r := n.find_children("*", "MeshInstance3D", true, do_modelo)
	if n is MeshInstance3D:
		r.append(n)
	return r


func _mostra(sim: bool) -> void:
	_gigante.visible = sim
	_gigante.set_process(sim)
	_cajado.visible = sim


func ganhar(quanto: float) -> void:
	if not Progresso.especial or fase != F.COMUM or carga >= 100.0:
		return
	carga = minf(100.0, carga + quanto)
	if carga >= 100.0:
		Sons.tocar("luz_presenca", Vector3.INF, -8.0, 1.2)


## O botão: comum, ele se transforma; gigante, solta o clarão que encerra.
func pedir() -> void:
	if not Progresso.especial or fase in [F.PREPARA, F.CRESCE, F.ENCOLHE]:
		return
	if fase == F.GIGANTE:
		combate.magia.pedir("clarao")
	elif carga >= 100.0 and _cabe():
		combate.magia.pedir("mago")
	else:
		Sons.tocar("aviso", Vector3.INF, -18.0, 0.6)


## Debaixo de um teto ele não tem como crescer.
func _cabe() -> bool:
	var o := lio.global_position
	var r := PhysicsRayQueryParameters3D.create(o + Vector3.UP * 1.9, o + Vector3.UP * 1.9 * TAMANHO, 1, [lio.get_rid()])
	return lio.get_world_3d().direct_space_state.intersect_ray(r).is_empty()


## Instante em que a conjuração solta: quem chama é o MagicComponent.
func soltar(qual: String) -> void:
	match qual:
		"mago": _virar()
		"chuva": ChuvaLuz.cair(lio)
		"clarao": _clarao()


func _novo_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	return _tween


func _brilha(m: ShaderMaterial) -> Callable:
	return func(v: float) -> void: m.set_shader_parameter("forca", v)


## O começo da conjuração: os anéis fecham sobre ele e a luz sobe pela roupa.
func preparar() -> void:
	fase = F.PREPARA
	lio.cajado_costas.ja(false)
	for m: MeshInstance3D in _malhas:
		m.material_overlay = _aura
	_aneis.ritmo = 5.0
	var t := _novo_tween()
	t.tween_method(_brilha(_aura), 0.0, 1.7, 0.55)
	t.tween_property(_aneis, "forca", 1.2, 0.30)
	t.tween_property(_aneis, "abre", 0.75, 0.55).from(2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	EfeitosGolpe.selo(lio.get_parent(), lio.global_position, 2.8, COR, 1.0, 1.5)


## O Lio cresce: o corpo sobe com a luz, que o cobre dos pés à cabeça, e a onda joga longe quem estava em volta.
func _virar() -> void:
	fase = F.CRESCE
	EfeitosGolpe.sem_ar = true
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	EfeitosGolpe.onda(pai, p, 6.0, COR, 1.0, 1.0)
	EfeitosGolpe.coluna(pai, p, 1.6, 14.0, COR, 1.1)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.5, COR, 5.0, 9.0, 0.5)
	_fere(p, 7.0, 18, {"empurra": 7.0, "ergue": 3.4})
	Sons.tocar("luz_surge", p, 5.0, 0.8)
	Sons.tocar("voz_grita", p, 0.0, 0.62)
	lio.camera.tremer(0.09)
	lio.camera.empurrar(-0.18)
	combate.rastro.acender()
	lio.estados.ritmo = RITMO
	lio.animador.ritmo = RITMO
	_mostra(true)
	_gigante.surge = 0.0
	_gigante.abre = 0.0
	_gigante.forca = 1.0
	_solta_troncos(true)
	var t := _novo_tween()
	t.tween_property(lio, "escala", TAMANHO, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_gigante, "surge", 1.0, 0.95)
	t.tween_property(_gigante, "abre", 1.0, 0.9).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(lio, "virou_luz", 1.0, 0.45).set_delay(0.35)
	t.tween_method(_brilha(_aura), 1.7, 2.6, 0.4)
	t.tween_method(_brilha(_madeira_de_luz), 0.0, 1.5, 0.7)
	t.tween_property(_aneis, "abre", 4.2, 0.6).set_ease(Tween.EASE_OUT)
	t.tween_property(_aneis, "forca", 0.0, 0.6)
	t.chain().tween_callback(func() -> void:
		fase = F.GIGANTE
		for m: MeshInstance3D in _malhas:
			m.visible = false
		_novo_tween().tween_method(_abre_caminho, 0.05, 1.0, 0.9))
	mudou.emit(true)


## O cajado finca no chão e a luz toda sai de uma vez; depois ele volta ao tamanho dele.
func _clarao() -> void:
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	EfeitosGolpe.onda(pai, p, 10.0, COR, 1.0, 1.0)
	EfeitosGolpe.pilares(pai, p, 8.5, COR, 14 if not MateriaisCenario.leve else 7)
	EfeitosGolpe.coluna(pai, p, 3.0, 18.0, COR, 1.4)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 2.5, COR, 11.0, 12.0, 0.7)
	_fere(p, 11.5, 170, {"empurra": 8.0, "ergue": 5.0})
	Sons.tocar("luz_surge", p, 6.0, 0.65)
	Sons.tocar("chao_bate", p, 5.0, 0.6)
	lio.camera.tremer(0.15)
	lio.camera.empurrar(-0.22)
	carga = 0.0
	get_tree().create_timer(0.45, false).timeout.connect(desfazer)


func _fere(p: Vector3, raio: float, dano: int, como: Dictionary) -> void:
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - p
		if Vector2(v.x, v.z).length() < raio and absf(v.y) < 4.0:
			a.levar_golpe("voz", p, dano, como)


## Encolhe até o tamanho do Lio e a luz escorre para o chão.
func desfazer() -> void:
	if not ativo:
		return
	fase = F.ENCOLHE
	carga = 0.0
	for m: MeshInstance3D in _malhas:
		m.visible = true
	var pai: Node3D = lio.get_parent()
	EfeitosGolpe.faiscas(pai, lio.global_position + Vector3.UP * 3.0, Vector3.DOWN, COR, 110, 3.5, 0.014, 80.0)
	EfeitosGolpe.selo(pai, lio.global_position, 3.0, COR, 0.6, 1.2, 0.7)
	Sons.tocar("alma", lio.global_position + Vector3.UP * 1.5, 0.0, 0.8)
	lio.estados.ritmo = 1.0
	lio.animador.ritmo = 1.0
	combate.rastro.acender()
	var t := _novo_tween()
	t.tween_property(lio, "escala", 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	t.tween_property(lio, "virou_luz", 0.0, 0.35).set_delay(0.15)
	t.tween_property(_gigante, "abre", 0.0, 0.6)
	t.tween_property(_gigante, "forca", 0.0, 0.6).set_delay(0.15)
	t.tween_method(_brilha(_madeira_de_luz), 1.5, 0.0, 0.6)
	t.tween_method(_brilha(_aura), 2.6, 0.0, 1.3)
	t.chain().tween_callback(func() -> void:
		fase = F.COMUM
		EfeitosGolpe.sem_ar = false
		_abre_caminho(0.0)
		_solta_troncos(false)
		_mostra(false)
		for m: MeshInstance3D in _malhas:
			m.material_overlay = null)
	mudou.emit(false)


## Volta ao normal na hora, sem efeito (troca de cena, recomeço).
func cancelar() -> void:
	if fase == F.COMUM:
		return
	if _tween:
		_tween.kill()
	fase = F.COMUM
	EfeitosGolpe.sem_ar = false
	_abre_caminho(0.0)
	_solta_troncos(false)
	lio.escala = 1.0
	lio.virou_luz = 0.0
	lio.estados.ritmo = 1.0
	lio.animador.ritmo = 1.0
	_aneis.forca = 0.0
	_mostra(false)
	for m: MeshInstance3D in _malhas:
		m.visible = true
		m.material_overlay = null
	combate.rastro.acender()
	mudou.emit(false)


## Um golpe no gigante não o derruba: gasta um pouco da luz.
func levar(dano: int, de_onde: Vector3) -> void:
	if fase != F.GIGANTE:
		return
	carga = maxf(0.0, carga - dano * 0.35)
	var d := de_onde - lio.global_position
	d.y = 0.0
	EfeitosGolpe.faisca(lio.get_parent(), lio.global_position + d.normalized() * 1.3 + Vector3.UP * 1.4, d.normalized(), COR, 0.7, 1.0)
	Sons.tocar("impacto", lio.global_position + Vector3.UP * 2.0, -6.0, 0.7)


func _pisada(_forca: float) -> void:
	if fase != F.GIGANTE:
		return
	var p := lio.global_position
	EfeitosGolpe.poeira(lio.get_parent(), p, 0.9, 6, 1.3)
	EfeitosGolpe.selo(lio.get_parent(), p, 1.7, COR, 0.0, 0.8, 0.55)
	Sons.tocar("chao_bate", p, -9.0, 0.68)
	lio.camera.tremer(0.018)


func _physics_process(dt: float) -> void:
	var s := lio.estados.atual
	if fase == F.PREPARA and s != PlayerStateMachine.State.CAST:
		cancelar()                          # algo interrompeu a conjuração
	if fase != F.GIGANTE:
		return
	if lio.controlavel:
		carga = maxf(0.0, carga - 100.0 / DURA * dt)
	var age := s in [PlayerStateMachine.State.ATTACK_LIGHT, PlayerStateMachine.State.ATTACK_HEAVY, PlayerStateMachine.State.CAST, PlayerStateMachine.State.DODGE]
	_gigante.abre = move_toward(_gigante.abre, 0.75 if age else ASAS, dt * (2.6 if age else 1.1))
	# a luz falha quando está para acabar
	_gigante.forca = 1.0 - 0.35 * smoothstep(18.0, 0.0, carga) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02))
	if carga <= 0.0 and lio.estados.livre():
		desfazer()
