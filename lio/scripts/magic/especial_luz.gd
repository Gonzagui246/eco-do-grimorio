## O especial. O céu se abre sobre o Lio, ele cresce até o dobro das sombras e vira o mago de luz, com o cajado aceso.
## O nível (Progresso.nivel_da("mago")) muda a luz dele, as rodas de escrita que giram em volta e o Juízo do céu.
## Quem joga continua com os mesmos botões: andar, golpear e esquivar valem para o gigante, com mais alcance e mais peso.
## A barra enche lutando e desce enquanto ele é gigante. F chama o Juízo do céu; o botão do especial, de novo, solta o clarão e encerra.
class_name EspecialLuz
extends Node

signal mudou(gigante: bool)

enum F { COMUM, PREPARA, CRESCE, GIGANTE, ENCOLHE }

const COR := GiganteLuz.COR
const CORES: Array[Color] = [Color(1.0, 0.66, 0.24), Color(1.0, 0.68, 0.14), Color(1.0, 0.70, 0.09)]     ## por nível: do dourado manso ao amarelo do sol
const BRILHO := [0.85, 1.15, 1.6]
const TAMANHO := 2.2                    ## vezes o tamanho do Lio: o dobro das sombras
const DURA := 18.0                      ## segundos com a barra cheia
const POR_ACERTO := 5.0
const RITMO := 0.84                     ## os gestos dele são um pouco mais lentos
const COMECO := 0.36                    ## os mesmos de lio_conjuras.py
const PRESSA := 1.35                    ## a transformação corre mais do que nas cenas
const ALCANCE := 1.75                   ## vezes o alcance dos golpes do Lio
const DANO := [2.2, 2.7, 3.4]           ## vezes o dano dos golpes do Lio
const PORTE := 0.70                     ## e o tamanho delas: inteiras só na chegada e nas magias, para não tapar a luta
const FILME_LONGE := 9.5                ## de onde a chegada dele é vista
const TRONCOS := 1 << 4                  ## camada só dos troncos: o gigante e a câmera dele passam por entre as árvores
const VEU := 0.55                       ## quanto as asas se desfazem para a luta aparecer por trás
const ASAS := 0.86                      ## abertura das asas ao andar; num golpe elas se abrem

var carga := 0.0                        ## 0 a 100
var nivel: int:
	get: return Progresso.nivel_da("mago")
var fase := F.COMUM
var ativo: bool:                        ## quem joga está com o gigante
	get: return fase == F.CRESCE or fase == F.GIGANTE
var combate: CombatComponent
var lio: PlayerController
var _gigante: MagoCeleste
var _sobe: MagoSobe                     ## a luz que o cobre e estoura, vinda do Blender
var _aura := ShaderMaterial.new()
var _ouro_do_cajado: ShaderMaterial
var _cajado: MeshInstance3D
var _malhas: Array[Node] = []           ## o corpo do Lio e o cajado de madeira
var _tween: Tween
var _filme: Camera3D                    ## a câmera da chegada, enquanto ela dura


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
		_gigante.some_perto = 5.5 * k
		_gigante.veu = VEU * k
		_ouro_do_cajado.set_shader_parameter("some_perto", 3.0 * k)


func _solta_troncos(sim: bool) -> void:
	for b: StaticBody3D in get_tree().get_nodes_in_group("tronco"):
		b.collision_layer = TRONCOS if sim else 1


## O corpo de luz fica pronto e escondido desde que o Lio tem o poder, para a primeira vez não engasgar.
func _montar() -> void:
	if _gigante or not Progresso.especial or not lio.is_node_ready():
		return
	_malhas = _pecas(lio.visual.get_node("CharacterModel"), true)          # só o que veio do modelo, sem os brilhos presos às mãos
	_gigante = MagoCeleste.new()
	lio.visual.add_child(_gigante)
	_gigante.montar(lio.visual.get_node("CharacterModel").find_child("Skeleton3D", true, false))
	var madeira: Node3D = lio.get_node("Equipment/Staff/Cajado")
	_cajado = MeshInstance3D.new()
	_cajado.name = "CajadoLuz"
	_cajado.mesh = MagoCeleste.peca("CajadoCeleste")
	_cajado.transform = madeira.transform
	_ouro_do_cajado = MagoCeleste.material()
	_cajado.material_override = _ouro_do_cajado
	_cajado.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	madeira.add_sibling(_cajado)
	var brilho := MeshInstance3D.new()          # a estrela da ponta acende o ar em volta
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	brilho.mesh = q
	brilho.position = Vector3(0.018, 0.66, 0)
	var s := ShaderMaterial.new()
	s.shader = preload("res://shaders/luz.gdshader")
	s.set_shader_parameter("ruido", Caminhante.ruido())
	s.set_shader_parameter("cor", COR)
	s.set_shader_parameter("forca", 0.55)
	brilho.material_override = s
	brilho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cajado.add_child(brilho)
	_aura.shader = load("res://shaders/mago_luz.gdshader")
	_aura.set_shader_parameter("cor", COR)
	_aura.set_shader_parameter("aura", 1.0)
	_aura.set_shader_parameter("forca", 0.0)
	_aura.set_shader_parameter("ruido", GiganteLuz._ruido())
	_malhas.append_array(_pecas(madeira, true))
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
		"juizo": JuizoDoCeu.cair(lio, nivel)
		"clarao": _clarao()


func _novo_tween() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	return _tween


func _brilha(m: ShaderMaterial) -> Callable:
	return func(v: float) -> void: m.set_shader_parameter("forca", v)


## O começo da conjuração: a luz sobe do chão em andares, fecha-se nele e acende a roupa.
func preparar() -> void:
	fase = F.PREPARA
	lio.cajado_costas.ja(false)
	for m: MeshInstance3D in _malhas:
		m.material_overlay = _aura
	_novo_tween().tween_method(_brilha(_aura), 0.0, 1.7, 0.85)
	_sobe = MagoSobe.criar(lio.get_parent(), lio.visual, COMECO, PRESSA)
	_gigante.por_nivel(nivel)
	_ouro_do_cajado.set_shader_parameter("quente", [0.0, 0.45, 1.0][nivel - 1])
	get_tree().create_timer(0.30, false).timeout.connect(func() -> void:          # o raio chega junto com o estouro
		if fase == F.PREPARA:
			JuizoDoCeu.apresentar(lio, nivel))


## O Lio cresce: o corpo sobe com a luz, que o cobre dos pés à cabeça, e a onda joga longe quem estava em volta.
func _virar() -> void:
	fase = F.CRESCE
	_filma_a_chegada()
	EfeitosGolpe.sem_ar = true
	var p := lio.global_position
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
	_gigante.porte = 1.0
	_gigante.forca = 1.0
	_gigante.rodas.abre = 0.0
	_solta_troncos(true)
	var t := _novo_tween()
	t.tween_property(lio, "escala", TAMANHO, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_gigante, "surge", 1.0, 0.95)
	t.tween_property(_gigante, "abre", 1.0, 0.9).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_gigante.rodas, "abre", 1.0, 1.7).set_delay(0.45).set_trans(Tween.TRANS_SINE)
	t.tween_property(lio, "virou_luz", 1.0, 0.45).set_delay(0.35)
	t.tween_method(_brilha(_aura), 1.7, 2.6, 0.4)
	t.tween_method(_brilha(_ouro_do_cajado), 0.0, 1.15, 0.7)
	t.chain().tween_callback(func() -> void:
		fase = F.GIGANTE
		_acaba_o_filme()
		for m: MeshInstance3D in _malhas:
			m.visible = false
		_novo_tween().tween_method(_abre_caminho, 0.05, 1.0, 0.9))
	mudou.emit(true)


## A chegada é vista de frente e de baixo: a câmera sai de perto dos pés dele e recua enquanto ele cresce e abre as asas.
func _filma_a_chegada() -> void:
	if not lio.controlavel:
		return
	var p := lio.global_position
	var olha := p + Vector3.UP * 2.3
	var melhor := Vector3.ZERO
	var longe := 0.0
	for g: float in [24.0, -24.0, 58.0, -58.0, 100.0, -100.0, 150.0]:          # a primeira direção sem parede na frente
		var d := Vector3(sin(lio.rumo + deg_to_rad(g)), 0.0, cos(lio.rumo + deg_to_rad(g)))
		var livre := FILME_LONGE
		for v: float in [-0.12, 0.03, 0.18]:                    # todo o caminho que ela faz, não só o meio
			var r := PhysicsRayQueryParameters3D.create(olha, olha + d.rotated(Vector3.UP, v) * FILME_LONGE, 1, [lio.get_rid()])
			var h := lio.get_world_3d().direct_space_state.intersect_ray(r)
			if h:
				livre = minf(livre, (h.position - olha).length() - 0.5)
		if livre > longe + 0.6:
			longe = livre
			melhor = d
		if longe > FILME_LONGE - 0.7:
			break
	if longe < 4.5:                         # apertado demais: fica a câmera de sempre
		return
	_filme = Camera3D.new()
	_filme.fov = 58.0
	_filme.near = 1.6                       # galho ou folha encostada na câmera não tapa a chegada
	_filme.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lio.get_parent().add_child(_filme)
	var anda := func(k: float) -> void:
		if is_instance_valid(_filme):
			var d := melhor.rotated(Vector3.UP, lerpf(-0.10, 0.16, k)) * longe * lerpf(0.60, 1.0, smoothstep(0.0, 1.0, k))
			_filme.look_at_from_position(p + d + Vector3.UP * lerpf(0.55, 1.5, k), p + Vector3.UP * lerpf(1.5, 2.75, smoothstep(0.0, 0.7, k)))
	anda.call(0.0)
	_filme.make_current()
	RenderingServer.global_shader_parameter_set("folha_abre", 5.6)
	lio.controlavel = false
	_filme.create_tween().tween_method(anda, 0.0, 1.0, 2.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


func _acaba_o_filme() -> void:
	if not is_instance_valid(_filme):
		return
	_filme.queue_free()
	_filme = null
	lio.camera.cam.make_current()
	lio.controlavel = true


## O cajado finca no chão e a luz toda sai de uma vez; depois ele volta ao tamanho dele.
func _clarao() -> void:
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	EfeitosGolpe.onda(pai, p, 7.0 + 1.5 * nivel, CORES[nivel - 1], 1.0, 1.0)
	EfeitosGolpe.pilares(pai, p, 6.0 + 1.2 * nivel, CORES[nivel - 1], 14 if not MateriaisCenario.leve else 7)
	EfeitosGolpe.coluna(pai, p, 3.0, 18.0, CORES[nivel - 1], 1.4)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 2.5, CORES[nivel - 1], 11.0, 12.0, 0.7)
	_fere(p, 8.0 + 1.5 * nivel, 130 + 40 * nivel, {"empurra": 8.0, "ergue": 5.0})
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
	t.tween_property(_gigante.rodas, "abre", 0.0, 0.7)
	t.tween_property(_gigante, "forca", 0.0, 0.6).set_delay(0.15)
	t.tween_method(_brilha(_ouro_do_cajado), 1.15, 0.0, 0.6)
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
	_acaba_o_filme()
	EfeitosGolpe.sem_ar = false
	_abre_caminho(0.0)
	_solta_troncos(false)
	lio.escala = 1.0
	lio.virou_luz = 0.0
	lio.estados.ritmo = 1.0
	lio.animador.ritmo = 1.0
	if is_instance_valid(_sobe):
		_sobe.queue_free()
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
	_gigante.abre = move_toward(_gigante.abre, 1.0 if age else ASAS, dt * (2.6 if age else 1.1))
	_gigante.porte = move_toward(_gigante.porte, 1.0 if s == PlayerStateMachine.State.CAST else PORTE, dt * 1.2)
	# a luz falha quando está para acabar
	_gigante.forca = 1.0 - 0.35 * smoothstep(18.0, 0.0, carga) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02))
	if carga <= 0.0 and lio.estados.livre():
		desfazer()
