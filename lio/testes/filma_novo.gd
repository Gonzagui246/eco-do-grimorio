## Filme curto do Lio no Campo de prova, com a luz do jogo: chegando, rosto de perto, correndo, golpes e as quatro conjurações.
## Uso: godot --path lio --resolution 1920x1080 --fixed-fps 30 res://testes/FilmaNovo.tscn -- --saida=<pasta>
## Grava 0001.png, 0002.png... (junte com blender/cutscenes/lenha/video.py, fps=30).
## SO=rosto,peso escolhe os planos. FOTOS=0.5,1.2-1.6 grava só esses segundos (ou trechos) de cada plano. PREVIA=1 veste previa.glb.
## Sem MODO, a imagem sai inteira e alisada em 4; MODO=fsr1 e MODO=fsr2 filmam com a imagem reduzida e ampliada, como na hora de jogar.
extends Node

## o tempo de cada plano, em segundos de filme (a câmera lenta dos golpes não encurta nada)
const PLANOS := {"chega": 3.2, "rosto": 3.2, "corre": 2.6, "jogo": 3.0, "golpes": 4.4, "chama": 3.2, "peso": 3.4, "cheia": 3.2, "voz": 3.0}
const MAGIAS := {"chama": ["chama", 5.6, 0.62], "peso": ["peso", 4.6, 0.75], "cheia": ["travessia", 5.2, 0.7], "voz": ["voz", 4.4, 0.7]}   ## runa, distância, giro da câmera

var mundo: Mundo
var lio: PlayerController
var combate: CombatComponent
var _bicho: Caminhante
var _cam := Camera3D.new()
var _segue := Callable()                 ## onde a câmera do plano fica a cada quadro
var _pasta := "user://"
var _fotos: PackedStringArray
var _plano := ""
var _t := -1.0                           ## tempo do plano; menor que zero = ainda não está valendo
var _n := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			_pasta = a.trim_prefix("--saida=") + "/"
	_fotos = OS.get_environment("FOTOS").split(",", false)
	_desenha(false)
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(1.0)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(2.0)
	lio = mundo.lio
	combate = lio.get_node("CombatComponent")
	if OS.has_environment("PREVIA"):
		load("res://testes/foto_noite.gd").new()._previa(lio)
	_bicho = Caminhante.new()
	_bicho.lio = lio
	_bicho.limites = mundo.arredores.fora
	_bicho.position = Vector3(0.4, 0.15, -16.0)
	mundo.add_child(_bicho)
	(mundo.find_children("*", "CampoProva", true, false)[0] as CampoProva).criaturas.append(_bicho)      # assim nenhuma outra vem
	Diretor.forca = 0.3
	mundo.capitulo.tela.escurecer(0.0, 0.0)
	mundo.capitulo.tela.hide()
	var v := get_viewport()
	for f in get_tree().root.find_children("Fluidez", "", true, false):
		f.set_process(false)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 1.0
	v.msaa_3d = Viewport.MSAA_4X
	if OS.get_environment("MODO") == "fsr1":
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		v.scaling_3d_scale = 0.62
	elif OS.get_environment("MODO") == "fsr2":
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		v.scaling_3d_scale = 0.62
		v.msaa_3d = Viewport.MSAA_DISABLED
	RoupaNova.ajustar(v)
	RostoNovo.ajustar(v)
	add_child(_cam)
	_cam.near = 0.05
	process_priority = 100                                # depois do Lio e da câmera do jogo
	RenderingServer.frame_post_draw.connect(_grava)
	var so := OS.get_environment("SO").split(",", false)
	for p: String in PLANOS:
		if so.is_empty() or p in so:
			_plano = p
			await call("_" + p) if has_method("_" + p) else await _magia(p)
	print("FILME pronto: ", _n, " quadros")
	get_tree().quit()


# ---------- planos ----------

## Ele vem pela trilha, da mata para a casa; a câmera recua na frente dele.
func _chega() -> void:
	_some(true)
	lio.teleportar(Vector3(1.0, 0.05, -12.4), 0.0)
	lio.controlavel = false
	lio.caminho = [Vector3(1.1, 0, -5.6)] as Array[Vector3]
	_segue = func(t: float) -> void:
		var c := _cabeca()
		_cam.fov = 32.0
		_cam.global_position = c + Vector3(0.52 - 0.08 * t, 0.02, 1.75 - 0.14 * t)
		_cam.look_at(c + Vector3(0.0, -0.13 + 0.02 * t, 0.0))
	await _roda(1.0)


## Parado, respirando, com a câmera chegando perto. Pisca no meio.
func _rosto() -> void:
	_some(true)
	lio.controlavel = false
	lio.caminho = []
	lio.teleportar(Vector3(1.2, 0.05, -5.9), 0.35)
	var pisca: Piscada = lio.find_child("Piscada", true, false)
	if pisca:
		pisca._espera = 1.6 + 1.1
		pisca._t = 0.0
	_segue = func(t: float) -> void:
		var c := _cabeca()
		var d := Vector3(0, 0, 1).rotated(Vector3.UP, 0.35 + 0.62 - 0.10 * t)
		_cam.fov = 25.0
		_cam.global_position = c + d * (1.02 - 0.07 * t) + Vector3.UP * 0.02
		_cam.look_at(c + Vector3(0, -0.012, 0))
	await _roda(1.6)


## Correndo da mata para a casa, com a câmera indo na frente dele.
func _corre() -> void:
	_some(true)
	lio.controlavel = true
	lio.teleportar(Vector3(0.7, 0.05, -18.5), 0.0)
	lio.camera.yaw = PI
	Input.action_press("mover_frente")
	_segue = func(t: float) -> void:
		var c := lio.get_global_transform_interpolated().origin + Vector3.UP * 1.15
		_cam.fov = 40.0
		_cam.global_position = c + Vector3(1.45 - 0.25 * t, 0.12, 2.5 + 0.12 * t)
		_cam.look_at(c + Vector3(0.05, 0.02, 0.0))
	await _roda(0.7)
	Input.action_release("mover_frente")


## Como se vê jogando: a câmera do jogo nas costas dele, correndo e virando.
func _jogo() -> void:
	_some(true)
	lio.controlavel = true
	lio.teleportar(Vector3(0.9, 0.05, -5.6), PI)
	lio.camera.encaixar()
	Input.action_press("mover_frente")
	_segue = func(t: float) -> void:
		lio.camera.yaw = 0.55 * smoothstep(0.6, 2.6, t)
		lio.camera.pitch = deg_to_rad(-9)
	lio.camera.cam.make_current()
	await _roda(0.4)
	Input.action_release("mover_frente")


func _golpes() -> void:
	await _poe(1.9, "chama", 0.62)
	_segue = _do_jogo.bind(0.62)
	await _roda(0.4, _aperta.bind("LLL"))


func _magia(nome: String) -> void:
	var m: Array = MAGIAS[nome]
	await _poe(m[1], m[0], m[2])
	_segue = _do_jogo.bind(m[2])
	combate.magia.recargas.clear()
	await _roda(0.4, combate.magia.pedir.bind("pesado"))


# ---------- peças ----------

## Fora da hora o jogo anda sem desenhar o cenário, nem quando o motor desenha por conta própria.
func _desenha(sim: bool) -> void:
	RenderingServer.render_loop_enabled = sim
	get_viewport().disable_3d = not sim


func _some(sim: bool) -> void:
	_bicho.visible = not sim
	_bicho.process_mode = Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT
	if sim:
		_bicho.global_position = Vector3(0.4, -40.0, -30.0)


## Lio e a criatura frente a frente na clareira, com a runa pedida no cajado.
func _poe(longe: float, runa: String, giro: float) -> void:
	_some(false)
	Input.action_release("mover_frente")
	lio.controlavel = true
	Progresso.poder = runa
	for f: String in Poderes.FEITICOS:
		Progresso.niveis[f] = 1
	Progresso.mudou.emit()
	lio.cajado_costas.ja(false)
	lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
	lio.teleportar(Vector3(0.6, 0.05, -8.2), PI)
	_bicho.vida = _bicho.ficha.vida * 0.8
	_bicho._larga()
	_bicho._queima = 0.0
	_bicho._postura = 60.0
	_bicho._troca(Caminhante.E.ESPREITA)
	_bicho.velocity = Vector3.ZERO
	combate.vida = combate.VIDA
	for i in 40:
		_bicho.global_position = lio.global_position + Vector3(0, 0.05, -longe)
		_bicho._descanso = 9.0
		_bicho._descanso_poder = 9.0
		_do_jogo(0.0, giro)
		lio.camera.encaixar()
		await get_tree().physics_frame


func _do_jogo(_quando: float, giro: float) -> void:
	lio.camera.yaw = lio.rumo + PI + giro if _t < 0.0 else lerp_angle(lio.camera.yaw, lio.rumo + PI + giro, 0.04)
	lio.camera.pitch = deg_to_rad(-8)
	if not lio.camera.cam.current:
		lio.camera.cam.make_current()


## Deixa o corpo assentar por `antes` segundos (o fim disso já desenhando, para a névoa se acertar) e grava o plano inteiro.
func _roda(antes: float, ao_comecar := Callable()) -> void:
	if not _plano in ["jogo", "golpes"] and not _plano in MAGIAS:
		_cam.make_current()
	await _espera(antes - 0.35)
	_desenha(_fotos.is_empty())
	await _espera(0.35)
	_t = 0.0
	if ao_comecar.is_valid():
		ao_comecar.call()
	for i in int(PLANOS[_plano] * 30.0):
		await get_tree().process_frame
	_t = -1.0
	_segue = Callable()
	_desenha(false)


func _cabeca() -> Vector3:
	var e: Skeleton3D = lio.find_children("*", "Skeleton3D", true, false)[0]
	return (e.global_transform * e.get_bone_global_pose(e.find_bone("Head"))).origin + Vector3.UP * 0.05


func _process(_dt: float) -> void:
	if not _segue.is_valid():
		return
	_segue.call(maxf(_t, 0.0))
	_bicho._descanso = 9.0                # no filme ele só apanha
	_bicho._descanso_poder = 9.0
	if _t < 0.0:
		return
	var vale := _fotos.is_empty()
	for f in _fotos:
		var p := f.split("-")
		vale = vale or (_t > p[0].to_float() - 0.017 and _t < p[-1].to_float() + 0.017)
	_desenha(vale)
	_t += 1.0 / 30.0


func _grava() -> void:
	if _t < 0.0 or not RenderingServer.render_loop_enabled:
		return
	_n += 1
	var nome := "%04d" % _n if _fotos.is_empty() else "%s_%.2f" % [_plano, _t - 1.0 / 30.0]
	get_viewport().get_texture().get_image().save_png(_pasta + nome + ".png")
	if _n % 30 == 0 or _fotos:
		print("FILME ", _plano, " ", nome)


func _aperta(s: String) -> void:
	for i in s.length():
		var g := combate._golpe
		combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
		for q in 240:
			if combate._golpe != g and combate._golpe != "":
				break
			if combate._golpe == "" and combate._pedido == "":
				combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
			await get_tree().physics_frame


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
