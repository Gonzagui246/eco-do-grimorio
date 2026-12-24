## Toca cada conjuração uma vez num mundo à parte, que ninguém vê, para a placa de vídeo já conhecer tudo na hora do ataque.
## O que é lido e compilado aqui fica guardado até o jogo fechar; sem isto, o primeiro uso de cada feitiço trava o quadro.
class_name PreparaConjuracoes
extends SubViewport

signal pronto

const LONGE := Vector3(6000, 0, 6000)   ## o Sopro mexe no capim do jogo inteiro: que seja longe dele
const PECAS := ["peso_mao", "cheia_mao", "voz_mao", "chama_mao", "chama_voo", "chama_estouro", "peso_campo", "cheia_onda", "cheia_quebra", "voz_grito", "mago_sobe"]
const FOLHAS := ["mao", "voo", "estouro", "poeira"]

static var _guarda := {}                ## recursos vivos: sem quem os segure, o Godot os joga fora ao fim de cada feitiço
static var _feito := -1                 ## qualidade já preparada

var lio: PlayerController               ## de quem se copia o corpo que vira o mago de luz
var _centro := Node3D.new()


static func criar(pai: Node, quem: PlayerController) -> PreparaConjuracoes:
	var p := PreparaConjuracoes.new()
	p.lio = quem
	pai.add_child(p)
	return p


static func precisa() -> bool:
	return _feito != PecaConjurada.qualidade and DisplayServer.get_name() != "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	own_world_3d = true
	size = Vector2i(96, 96)
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var janela := get_tree().root           # as mesmas opções do jogo: cada combinação é compilada à parte
	msaa_3d = janela.msaa_3d
	screen_space_aa = janela.screen_space_aa
	use_taa = janela.use_taa
	positional_shadow_atlas_size = 1024
	_centro.position = LONGE
	add_child(_centro)
	var cam := Camera3D.new()
	cam.environment = janela.world_3d.environment if janela.world_3d else null
	_centro.add_child(cam)
	cam.look_at_from_position(LONGE + Vector3(0, 5, -11), LONGE + Vector3(0, 1, 2))
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	chao.add_child(f)
	var m := MeshInstance3D.new()
	m.mesh = PlaneMesh.new()
	(m.mesh as PlaneMesh).size = Vector2(30, 30)
	chao.add_child(m)
	_centro.add_child(chao)
	_prepara()


func _prepara() -> void:
	var qual := PecaConjurada.qualidade
	await _le(qual == PecaConjurada.Qualidade.ULTRA)
	for p: String in PECAS.slice(0, 4):
		var c := PecaConjurada.new()
		c.montar(p, 0.7)
		_centro.add_child(c)
		await _passa(2)
	_centro.add_child(MaoConjurada.po_de_luz(Color.WHITE, 8, 1.0, 0.3, 0.1))
	_centro.add_child(ChamaConjurada.brasas(8, 1.0, 0.3, 0.1, Vector3.UP))
	for f: String in ["mao", "voo"]:
		var fogo := FogoFolha.new()
		fogo.montar(f, 0.4, ChamaConjurada.COR)
		_centro.add_child(fogo)
		await _passa(2)
	ChamaEstouro.criar(_centro, Vector3.UP)
	await _passa(4)
	PesoCampo.criar(_centro, Vector3.ZERO, PesoCampo.RAIO, 6.0)
	await _espera(0.6)
	CheiaQuebra.criar(_centro, Vector3.ZERO)
	await _passa(4)
	var agua := PecaConjurada.new()
	agua.montar("cheia_onda", 0.7)
	_centro.add_child(agua)
	await _passa(2)
	VozGrito.criar(_centro, Vector3.UP * 1.4, 0.0, Vector3.BACK)
	await _espera(0.5)
	_mago()
	await _passa(3)
	MagoSobe.criar(_centro, _centro, MagoSobe.SOLTA - 0.1)
	await _espera(0.6)
	_feito = qual
	pronto.emit()
	queue_free()


## O corpo de luz e a luz que cobre o Lio, já visíveis: escondidos, a placa só os conheceria na hora de virar.
func _mago() -> void:
	var g := GiganteLuz.new()
	_centro.add_child(g)
	g.montar(lio, 1.0, true)
	g.surge = 1.0
	g.abre = 1.0
	var corpo: Node3D = lio.visual.get_node("CharacterModel").duplicate()
	_centro.add_child(corpo)
	var aura := ShaderMaterial.new()
	aura.shader = load("res://shaders/mago_luz.gdshader")
	aura.set_shader_parameter("cor", GiganteLuz.COR)
	aura.set_shader_parameter("aura", 1.0)
	aura.set_shader_parameter("forca", 1.0)
	aura.set_shader_parameter("ruido", GiganteLuz._ruido())
	_guarda["mago"] = [aura, load("res://assets/characters/luz/mago_luz.glb"), load("res://shaders/pena_luz.gdshader")]
	for m: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = aura


## Lê os arquivos em segundo plano, sem parar a tela.
func _le(ultra: bool) -> void:
	var quais: Array[String] = []
	for p: String in PECAS:
		quais.append(PecaConjurada.PASTA + p + ".glb")
	for f: String in FOLHAS:
		quais.append(PecaConjurada.PASTA + "fogo_" + f + (".png" if ultra else "_leve.png"))
		if ultra:
			quais.append(PecaConjurada.PASTA + "fogo_" + f + "_mov.png")
	for q in quais:
		ResourceLoader.load_threaded_request(q)
	for q in quais:
		while ResourceLoader.load_threaded_get_status(q) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		_guarda[q] = ResourceLoader.load_threaded_get(q)


func _passa(quadros: int) -> void:
	for i in quadros:
		_segura()
		await get_tree().process_frame


func _espera(s: float) -> void:
	var ate := Time.get_ticks_msec() + s * 1000.0
	while Time.get_ticks_msec() < ate:
		await _passa(1)


## Os shaders das partículas e dos materiais comuns vivem enquanto alguém usa um igual.
func _segura() -> void:
	for n: Node in _centro.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g.material_override:
			_segura_um(g.material_override)
		if g is GPUParticles3D:
			_segura_um(g.process_material)
			if g.draw_pass_1 and g.draw_pass_1.get_surface_count() > 0:
				_segura_um(g.draw_pass_1.surface_get_material(0))


func _segura_um(m: Material) -> void:
	if m:
		_guarda[m.get_instance_id()] = m
