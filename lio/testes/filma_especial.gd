## Joga sozinho uma luta com o mago gigante no pátio do templo, com a câmera e a tela do jogo, para gravar com --write-movie.
## godot --path lio --fixed-fps 24 --write-movie q.png -- --especial     QUADRO=s,s grava só essas fotos em /tmp/trf/esp_<s>.png
extends Node

const DE_ONDE := [Vector3(-0.6, 0, -4.4), Vector3(3.4, 0, -6.2), Vector3(-4.0, 0, -6.6), Vector3(0.8, 0, -8.6)]

var mundo: Mundo
var lio: PlayerController
var combate: CombatComponent
var _chao: Vector3
var _sombras: Array[Caminhante] = []
var _t := 0.0


func _ready() -> void:
	mundo = get_parent()
	lio = mundo.lio
	combate = lio.get_node("CombatComponent")
	mundo.ir_para_jornada()
	mundo.atmosfera.mudar("templo")
	Progresso.entrar_na_prova(true)
	for g: String in combate.liberado:
		combate.liberar(g)
	combate.magia.liberado = true
	_chao = mundo.jornada.lugares.patio + Vector3(0, 0.05, 2.6)
	for b: Node3D in mundo.jornada.bonecos:
		b.global_position.y -= 60.0
	lio.controlavel = true
	lio.cajado_visivel(true)
	lio.teleportar(_chao, PI)
	lio.camera.cam.make_current()
	for p: Vector3 in DE_ONDE:
		var c := Caminhante.new()
		c.lio = lio
		c.limites = func(_x: float, _z: float) -> float: return -5.0
		c.ronda = [_chao + p] as Array[Vector3]
		c.position = _chao + p + Vector3(0, 0.1, 0)
		mundo.add_child(c)
		_sombras.append(c)
	var tela := CanvasLayer.new()
	add_child(tela)
	var painel := Painel.new()
	painel.lio = lio
	tela.add_child(painel)
	Diretor.recomecar()
	Diretor.forca = 0.35
	for i in 4:
		await get_tree().physics_frame
	for c in _sombras:
		c._rumo = 0.0
		c._suspeita = 1.0
		c._troca(Caminhante.E.PERSEGUE)
	combate.especial.carga = 100.0
	print("COMECO ", Engine.get_frames_drawn())
	if OS.has_environment("QUADRO"):
		_fotografa(OS.get_environment("QUADRO").split(","))
	else:
		get_viewport().scaling_3d_scale = 0.8
	await _luta()
	print("FIM %.1f s" % _t)
	get_tree().quit()


func _process(dt: float) -> void:
	_t += dt
	# a câmera procura quem está de pé, como faria quem joga
	var meio := Vector3.ZERO
	var n := 0
	for c in _sombras:
		if is_instance_valid(c) and c.estado != Caminhante.E.MORTO:
			meio += c.global_position
			n += 1
	if n == 0:
		return
	var d := meio / n - lio.global_position
	if Vector2(d.x, d.z).length() > 1.0:
		lio.camera.yaw = lerp_angle(lio.camera.yaw, atan2(d.x, d.z) + PI + 0.22, 1.0 - exp(-1.6 * dt))
	lio.camera.pitch = lerpf(lio.camera.pitch, deg_to_rad(-13.0 if combate.especial.ativo else -8.0), 1.0 - exp(-2.0 * dt))


func _fotografa(quando: PackedStringArray) -> void:
	for x in quando:
		get_viewport().scaling_3d_scale = 0.12
		while _t < float(x):
			await get_tree().process_frame
		get_viewport().scaling_3d_scale = 1.0
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/trf/esp_%s.png" % x)
	get_tree().quit()


func _livre() -> void:
	var limite := _t + 3.0
	while _t < limite and not (lio.estados.livre() and combate.magia._espera <= 0.0):
		await get_tree().physics_frame


func _aperta(s: String) -> void:
	for i in s.length():
		var g := combate._golpe
		var limite := _t + 2.0
		combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
		while _t < limite and (combate._golpe == g or combate._golpe == ""):
			if combate._golpe == "" and combate._pedido == "":
				combate.pedir({"L": "golpe", "P": "golpe_forte"}[s[i]])
			await get_tree().physics_frame


func _anda(s: float) -> void:
	Input.action_press("mover_frente")
	await get_tree().create_timer(s, false).timeout
	Input.action_release("mover_frente")


func _luta() -> void:
	_t = 0.0
	await _anda(0.5)
	await _aperta("LL")
	await _livre()
	combate.especial.pedir()
	while combate.especial.fase != EspecialLuz.F.GIGANTE:
		await get_tree().physics_frame
	await _livre()
	await _anda(0.7)
	await _aperta("LLL")
	await _livre()
	combate.magia.pedir("")
	await get_tree().create_timer(1.5, false).timeout
	await _livre()
	await _aperta("PP")
	await _livre()
	combate.especial.pedir()
	while combate.especial.fase != EspecialLuz.F.COMUM:
		await get_tree().physics_frame
	await get_tree().create_timer(0.9, false).timeout
