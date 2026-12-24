## Palco claro para julgar golpes e conjurações, sem cenário na frente.
## LANCES=maos:LLL,chama:LLP,maos:F2,sem:LLL  VISTA=90 (graus: 0 = de frente, 90 = o lado esquerdo dele, 180 = de costas)  godot res://testes/Prova.tscn --write-movie x.avi
extends Node3D

const BOTAO := {"L": "golpe", "P": "golpe_forte", "1": "arma_cajado", "2": "arma_maos", "E": "esquivar"}

var lio: PlayerController
var combate: CombatComponent
var bicho: Caminhante
var cam := Camera3D.new()
var _quadro := 0


func _ready() -> void:
	_palco()
	lio = preload("res://scenes/player/Player.tscn").instantiate()
	add_child(lio)
	combate = lio.get_node("CombatComponent")
	for g: String in combate.liberado:
		combate.liberar(g)
	Progresso.entrar_na_prova(true)
	Diretor.recomecar()
	cam.fov = 40.0
	add_child(cam)
	for i in 6:
		await get_tree().physics_frame
	cam.make_current()
	bicho = Caminhante.new()
	bicho.tipo = OS.get_environment("TIPO") if OS.has_environment("TIPO") else "caminhante"
	bicho.lio = lio
	bicho.position = Vector3(0, 0.1, -9)
	add_child(bicho)
	get_tree().physics_frame.connect(func() -> void:
		if is_instance_valid(bicho):
			bicho._descanso = 9.0             # só apanha
			bicho._descanso_poder = 9.0
			bicho.vida = bicho.ficha.vida)
	for l in OS.get_environment("LANCES").split(","):
		await _lance(l.split(":")[0], l.split(":")[1])
	print("FIM %.2f" % (_quadro / 30.0))
	get_tree().quit()


func _process(_dt: float) -> void:
	_quadro += 1
	if not lio:
		return
	var v := deg_to_rad(float(OS.get_environment("VISTA")) if OS.has_environment("VISTA") else 90.0)
	var o := lio.get_global_transform_interpolated().origin
	var alvo := Vector3(o.x, 1.05, o.z - 0.9)
	alvo = alvo if _quadro < 12 else (cam.get_meta("alvo") as Vector3).lerp(alvo, 0.16)
	cam.set_meta("alvo", alvo)
	cam.global_position = alvo + Vector3(-sin(v), 0.13, -cos(v)) * (6.6 if v < 2.6 else 5.4)
	cam.look_at(alvo)


func _lance(runa: String, botoes: String) -> void:
	var magia := botoes.left(1) in ["F", "G"]
	Progresso.poder = "" if runa in ["maos", "sem"] else runa
	for f: String in Poderes.FEITICOS:
		Progresso.niveis[f] = int(botoes.right(1)) if magia and botoes.length() == 2 else 1
	Progresso.mudou.emit()
	combate.magia.recargas.clear()
	combate.vida = combate.VIDA
	lio.estados.trocar(PlayerStateMachine.State.IDLE, true)
	lio.cajado_costas.ja(runa == "maos")
	lio.teleportar(Vector3(0, 0.02, 0), PI)
	bicho.vida = bicho.ficha.vida
	bicho._postura = 200.0
	bicho._seguidos = -99
	bicho._casca = 0.0 if bicho.tipo == "caminhante" else bicho._casca
	bicho.global_position = Vector3(0.1, 0.05, -(3.6 if magia else 2.7))
	bicho.velocity = Vector3.ZERO
	bicho._rumo = 0.0
	bicho._troca(Caminhante.E.ESPREITA)
	lio.camera.yaw = 0.0
	for i in 36:
		bicho.global_position = Vector3(0.1, 0.05, -(3.6 if magia else 2.7))
		await get_tree().physics_frame
	print("LANCE %s:%s %.2f" % [runa, botoes, _quadro / 30.0])
	if magia:
		combate.magia.pedir(Poderes.da_arma(combate.arma)["feitico" if botoes[0] == "F" else "sopro"])
	else:
		for b in botoes:
			var g := combate._golpe
			combate.pedir(BOTAO[b])
			for q in 200:
				if combate._golpe != g and combate._golpe != "":
					break
				if combate._golpe == "" and combate._pedido == "":
					combate.pedir(BOTAO[b])
				await get_tree().physics_frame
	for i in 20:
		await get_tree().physics_frame
	for q in 300:
		if lio.estados.livre():
			break
		await get_tree().physics_frame
	for i in (50 if magia else 24):
		await get_tree().physics_frame


func _palco() -> void:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 64:
			var c := 0.30 if (x < 32) == (y < 32) else 0.36
			im.set_pixel(x, y, Color(c, c, c * 1.02))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.uv1_scale = Vector3(40, 40, 1)
	m.roughness = 0.9
	var chao := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(80, 80)
	chao.mesh = p
	chao.material_override = m
	add_child(chao)
	var b := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var cx := BoxShape3D.new()
	cx.size = Vector3(80, 1, 80)
	f.shape = cx
	f.position.y = -0.5
	b.add_child(f)
	add_child(b)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.22, 0.25)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.95)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.glow_enabled = true
	e.glow_intensity = 0.5
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	for r: Vector3 in [Vector3(-42, 40, 0), Vector3(-30, -140, 0)]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = r
		s.light_energy = 1.5 if r.y > 0 else 0.8
		s.shadow_enabled = r.y > 0
		add_child(s)
