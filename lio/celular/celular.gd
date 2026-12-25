## Prova para celular: a praça do Carvalhal, o Lio e umas criaturas, com botões na tela. Só para saber se o aparelho aguenta;
## não faz parte da história nem mexe na partida guardada. No PC: godot --rendering-method gl_compatibility --path lio res://celular/Celular.tscn
extends Node3D

const COMECO := Vector3(800, 0.6, -71)
const ONDAS := [["caminhante"], ["vulto", "caminhante_casca"], ["caminhante", "vulto", "caminhante_casca"]]
const DE_ONDE := [Vector3(794, 0.6, -90), Vector3(808, 0.6, -88), Vector3(800.5, 0.6, -92)]
const RAIO := 13.4

var lio: PlayerController
var combate: CombatComponent
var mapa: RegiaoMapa
var toque: Toque
var vivos: Array[Caminhante] = []
var _onda := 0


func _ready() -> void:
	Regiao.recorte = "res://celular/gerado/"
	Progresso.entrar_na_prova(true)         # nada daqui é salvo
	_moldes()
	var ar := Atmosfera.new(Vector3(0.35, -0.8, -0.5).normalized())
	add_child(ar)
	mapa = RegiaoMapa.new()
	add_child(mapa)
	mapa.montar("aldeia", ar)
	mapa._area.assign([PackedFloat32Array([800, -80, 800, -80, RAIO])])
	ar.mudar("cinzas")
	ar.ficar_dentro(0.0, 0.0)
	mapa.cinza(0.6)
	lio = load("res://scenes/player/Player.tscn").instantiate()
	lio.position = COMECO
	add_child(lio)
	for m: VisualInstance3D in lio.find_children("*", "VisualInstance3D", true, false):
		if m is Light3D:
			continue
		m.layers |= Mundo.CAMADA_VIVA
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if m is MeshInstance3D and m.mesh is ArrayMesh and not m.name.begins_with("LioPelo"):
			m.mesh = Leveza.simplificar(m.mesh, 0.0062)
	SombraSimples.para(lio, 0.55)
	add_child(LuzDoLio.criar(lio, ar))
	mapa.lio = lio
	combate = lio.get_node("CombatComponent")
	for g: String in combate.liberado:
		combate.liberar(g)
	combate.caiu.connect(_caiu)
	add_child(Leveza.new())
	toque = Toque.new()
	toque.jogo = self
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	camada.add_child(toque)
	lio.teleportar(COMECO, PI)
	lio.camera.yaw = 0.0
	lio.camera.encaixar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE      # no celular não há mouse para prender
	for k in 3:
		await get_tree().process_frame
	print("CELULAR PRONTO")                 # a página tira a capa quando lê isto
	set_physics_process(OS.has_environment("ROBO"))
	await get_tree().create_timer(4.0).timeout
	_vem()


## ROBO=1: luta sozinho, para monta.py ver tudo o que a cena carrega.
func _physics_process(_dt: float) -> void:
	var perto: Caminhante = null
	for c in vivos:
		if is_instance_valid(c) and c.estado != Caminhante.E.MORTO:
			perto = c
			break
	toque._andar(Vector2.ZERO)
	if not perto:
		return
	var d := perto.global_position - lio.global_position
	lio.camera.yaw = atan2(-d.x, -d.z)
	if d.length() > 1.8:
		toque._andar(Vector2(0, -1.5))
	elif Engine.get_physics_frames() % 14 == 0:
		combate.pedir(["golpe", "golpe", "golpe_forte", "esquivar"].pick_random())
	if combate.vida < 40.0:
		combate.usar_erva()


## As árvores repetidas usam os moldes da mata da casa; aqui só eles são carregados.
func _moldes() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/environments/arredores/arredores.json"))
	var mat := MateriaisCenario.new(d.materiais, true)
	var tudo: Node3D = load(Regiao.recorte + "moldes.scn").instantiate()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		mat.vestir_malha(m.mesh)
		Regiao.moldes[String(m.name)] = m.mesh
	tudo.free()


func _vem() -> void:
	vivos.clear()
	Diretor.recomecar()
	var tipos: Array = ONDAS[_onda % ONDAS.size()]
	for k in tipos.size():
		var c := Caminhante.new()
		c.tipo = tipos[k]
		c.lio = lio
		c.limites = func(x: float, z: float) -> float: return Vector2(x - 800.0, z + 80.0).length() - RAIO
		c.position = DE_ONDE[k]
		c.morreu.connect(_morreu)
		add_child(c)
		vivos.append(c)
		get_tree().create_timer(0.8 + 0.9 * k, false).timeout.connect(func() -> void:
			if is_instance_valid(c) and c.estado != Caminhante.E.MORTO and not c.acordada:
				c._acorda())


func _morreu() -> void:
	if vivos.any(func(c: Variant) -> bool: return is_instance_valid(c) and c.estado != Caminhante.E.MORTO):
		return
	_onda += 1
	await get_tree().create_timer(4.0).timeout
	_vem()


func _caiu() -> void:
	await get_tree().create_timer(2.6).timeout
	for c in vivos:
		if is_instance_valid(c):
			c.queue_free()
	combate.reviver()
	Progresso.pertences["erva"] = 5
	lio.teleportar(COMECO, PI)
	lio.camera.yaw = 0.0
	await get_tree().create_timer(2.0).timeout
	_vem()
