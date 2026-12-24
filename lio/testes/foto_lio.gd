## Estúdio de retrato: fotografa o Lio de frente, de perfil, de costas e o rosto de perto, com luz neutra ou com a luz da casa.
## Uso: godot --path lio res://testes/FotoLio.tscn -- --saida=<pasta>      (FOTO=rosto,frente escolhe; GESTO=nome@0.4 congela um gesto; LUZ=quente|neutra)
extends Node3D

const VISTAS := {
	# nome: [ponto de onde olha (x, y, z com o Lio olhando para +Z), alvo, campo]
	"frente": [Vector3(0.0, 1.05, 4.2), Vector3(0, 0.93, 0), 28.0],
	"frente34": [Vector3(2.6, 1.15, 3.3), Vector3(0, 0.93, 0), 28.0],
	"perfil": [Vector3(4.2, 1.05, 0.0), Vector3(0, 0.93, 0), 28.0],
	"costas": [Vector3(0.0, 1.10, -4.2), Vector3(0, 0.93, 0), 28.0],
	"costas34": [Vector3(-2.6, 1.35, -3.3), Vector3(0, 0.93, 0), 28.0],
	"rosto": [Vector3(0.0, 1.66, 1.35), Vector3(0, 1.62, 0.05), 22.0],
	"rosto34": [Vector3(0.85, 1.68, 1.05), Vector3(0, 1.62, 0.05), 22.0],
	"rostoperfil": [Vector3(1.35, 1.66, 0.05), Vector3(0, 1.62, 0.03), 22.0],
	"nuca": [Vector3(-0.5, 1.72, -1.25), Vector3(0, 1.58, 0.0), 24.0],
	"busto": [Vector3(0.55, 1.55, 1.75), Vector3(0, 1.42, 0.0), 30.0],
}

var lio: PlayerController
var _cam := Camera3D.new()


func _ready() -> void:
	get_window().unfocusable = true
	get_window().mode = Window.MODE_WINDOWED
	get_window().position = Vector2i(-4000, 0)
	var quente := OS.get_environment("LUZ") == "quente"
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.055, 0.057, 0.062) if not quente else Color(0.02, 0.022, 0.028)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.70, 0.76, 0.88)
	e.ambient_light_energy = 0.30 if not quente else 0.10
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.ssao_enabled = true
	amb.environment = e
	add_child(amb)
	for l: Array in ([[Vector3(2.2, 3.0, 2.6), Color(1.0, 0.95, 0.88), 7.0], [Vector3(-3.0, 2.2, 1.4), Color(0.70, 0.80, 1.0), 2.2], [Vector3(-1.2, 2.8, -3.0), Color(0.85, 0.92, 1.0), 6.0], [Vector3(2.4, 2.4, -2.4), Color(0.9, 0.95, 1.0), 3.0]] if not quente
			else [[Vector3(1.0, 1.35, 1.1), Color(1.0, 0.55, 0.22), 5.0], [Vector3(-3.0, 2.4, -1.6), Color(0.45, 0.62, 1.0), 4.0]]):
		var s := SpotLight3D.new()
		s.position = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		s.spot_range = 12.0
		s.spot_angle = 48.0
		s.light_size = 0.35
		s.shadow_enabled = true
		s.shadow_blur = 1.5
		add_child(s)
		s.look_at(Vector3(0, 1.1, 0))
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	chao.add_child(forma)
	var malha := MeshInstance3D.new()
	malha.mesh = PlaneMesh.new()
	(malha.mesh as PlaneMesh).size = Vector2(40, 40)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.13, 0.13, 0.13)
	m.roughness = 0.8
	malha.material_override = m
	chao.add_child(malha)
	add_child(chao)
	lio = load("res://scenes/player/Player.tscn").instantiate()
	add_child(lio)
	lio.teleportar(Vector3(0, 0.02, 0), 0.0)
	lio.camera.set_process_unhandled_input(false)
	lio.controlavel = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.has_environment("PREVIA"):
		_previa()
	add_child(_cam)
	_cam.make_current()
	if OS.get_environment("SEM_CAJADO") == "1":
		lio.cajado_visivel(false)
	var pasta := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=") + "/"
	await _espera(1.2)
	var gesto := OS.get_environment("GESTO")
	if gesto:
		lio.animador.tocar(gesto.get_slice("@", 0))
		await _espera(lio.animador.duracao(gesto.get_slice("@", 0)) * gesto.get_slice("@", 1).to_float())
		process_mode = PROCESS_MODE_ALWAYS
		get_tree().paused = true
	var fecha := OS.get_environment("PISCA").split(",")        # PISCA=0,0.5,1: uma foto com os olhos do Lio novo fechados até cada ponto
	var pisca: Piscada = lio.find_child("Piscada", true, false) if fecha[0] else null
	if pisca:
		pisca.set_process(false)
	var so := OS.get_environment("FOTO")
	for n: String in VISTAS:
		if so and not n in so.split(","):
			continue
		var v: Array = VISTAS[n]
		_cam.position = v[0]
		_cam.look_at(v[1])
		_cam.fov = v[2]
		for q in fecha:
			if pisca:
				pisca.mostrar(q.to_float())
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(pasta + n + ("_" + q if q else "") + ".png")
	get_tree().quit()


## PREVIA=1: veste no Lio as malhas de previa.glb (lio_rosto.py --previa), sem exportar as animações de novo.
func _previa() -> void:
	var nova: Node = load("res://assets/characters/lio/previa.glb").instantiate()
	var modelo: Node3D = null
	for m: MeshInstance3D in lio.find_children("Lio*", "MeshInstance3D", true, false):
		var n: MeshInstance3D = nova.find_child(m.name, true, false)
		if n:
			m.mesh = n.mesh
			m.skin = n.skin
			print("previa: ", m.name, "  ", m.mesh.surface_get_array_len(0), " vértices")
		var p := m.get_parent()
		while p and not p.has_method("vestir"):
			p = p.get_parent()
		modelo = p
	var junto: MeshInstance3D = lio.find_child("LioTecido", true, false)
	for n: MeshInstance3D in nova.find_children("Lio*", "MeshInstance3D", true, false):
		if not lio.find_child(n.name, true, false):           # peça que o Lio antigo não tinha
			var m: MeshInstance3D = junto.duplicate()
			m.name = n.name
			m.mesh = n.mesh
			m.skin = n.skin
			junto.get_parent().add_child(m)
	junto.get_parent().add_child(SaiaColide.new())
	modelo.vestir()


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
