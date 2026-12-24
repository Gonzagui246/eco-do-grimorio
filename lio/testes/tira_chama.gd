## Tira de quadros de uma conjuração no Lio do jogo, para conferir o corpo e as mãos. ANIM=chama INSTANTES=0.4,0.9 SAIDA=/tmp/t.png LADOS=60,-20 PERTO=1 godot --path . res://testes/TiraChama.tscn
extends Node3D

const T := Vector2i(300, 380)


func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = T
	var a := WorldEnvironment.new()
	a.environment = Environment.new()
	a.environment.background_mode = Environment.BG_COLOR
	a.environment.background_color = Color(0.20, 0.22, 0.25)
	a.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	a.environment.ambient_light_energy = 0.7
	add_child(a)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sol)
	var lio: Node3D = load("res://scenes/player/Player.tscn").instantiate()
	lio.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(lio)
	(lio.get_node("VisualRoot/AnimationTree") as AnimationTree).active = false
	var modelo: Node3D = lio.get_node("VisualRoot/CharacterModel")
	var ap: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
	var qual := OS.get_environment("ANIM")
	var fonte: Node = load("res://assets/conjuracoes/conjuras_lio.glb").instantiate()
	var an: Animation = (fonte.find_child("AnimationPlayer", true, false) as AnimationPlayer).get_animation(qual)
	print(an.length, " ", an.track_get_path(0), " x ", ap.get_animation("guarda").track_get_path(0))
	var b := AnimationLibrary.new()
	b.add_animation(qual, an)
	ap.add_animation_library("c", b)
	ap.process_mode = Node.PROCESS_MODE_ALWAYS
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	var perto := OS.get_environment("PERTO") != ""
	cam.fov = 14 if perto else 30
	var ts := OS.get_environment("INSTANTES").split_floats(",")
	var lados := OS.get_environment("LADOS").split_floats(",")
	var folha := Image.create(T.x * ts.size(), T.y * lados.size(), false, Image.FORMAT_RGB8)
	var esq: Skeleton3D = modelo.find_child("Skeleton3D", true, false)
	ap.play("c/" + qual)
	ap.pause()
	for i in ts.size():
		ap.seek(ts[i], true)
		for l in lados.size():
			var r := deg_to_rad(lados[l])
			var alvo := Vector3(0, 0.95, 0.1)
			if perto:
				alvo = (esq.global_transform * esq.get_bone_global_pose(esq.find_bone("LeftMiddleProximal"))).origin
			cam.look_at_from_position(alvo + Vector3(sin(r) * 3.9, 0.35, cos(r) * 3.9), alvo)
			for k in 3:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(T.x, T.y)
			folha.blit_rect(im, Rect2i(Vector2i.ZERO, T), Vector2i(T.x * i, T.y * l))
	folha.save_png(OS.get_environment("SAIDA"))
	get_tree().quit()
