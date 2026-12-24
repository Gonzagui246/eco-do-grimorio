## Tira de quadros das animações do Lio, para conferir poses sem abrir o jogo.
## Uso: ANIMA="andar,correr" N=8 SAIDA=/tmp/tira.png godot --path . res://testes/Tira.tscn   (LADO=graus da câmera)
extends Node3D

const LARG := 230
const ALTO := 300


func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = Vector2i(LARG, ALTO)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.30, 0.33, 0.37)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	amb.environment.ambient_light_energy = 0.9
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 35, 0)
	sol.light_energy = 1.6
	add_child(sol)
	var bicho := OS.get_environment("BICHO")          # BICHO=forjador mostra uma criatura no lugar do Lio
	var modelo: Node3D = load("res://assets/characters/criaturas/%s.glb" % bicho if bicho else "res://assets/characters/lio/lio.glb").instantiate()
	if not bicho:
		modelo.set_script(load("res://scripts/player/character_model.gd"))        # LIO=novo mostra o Lio novo
	add_child(modelo)
	if not bicho:
		var b := BoneAttachment3D.new()
		(modelo.find_child("Skeleton3D", true, false) as Skeleton3D).add_child(b)
		b.bone_name = "Cajado"
		b.add_child(load("res://assets/characters/lio/cajado.glb").instantiate())
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(3, 3)
	add_child(chao)
	var cam := Camera3D.new()
	cam.fov = 32
	var a := deg_to_rad(float(OS.get_environment("LADO")) if OS.get_environment("LADO") else 60.0)
	add_child(cam)
	cam.look_at_from_position(Vector3(sin(a) * 5.4, 1.5, cos(a) * 5.4), Vector3(0, 1.08, 0))
	var ap: AnimationPlayer = modelo.find_child("AnimationPlayer", true, false)
	var n := int(OS.get_environment("N")) if OS.get_environment("N") else 8
	var nomes := OS.get_environment("ANIMA").split(",")
	var folha := Image.create(LARG * n, ALTO * nomes.size(), false, Image.FORMAT_RGB8)
	for l in nomes.size():
		ap.play(nomes[l])
		ap.pause()
		var laco := ap.get_animation(nomes[l]).loop_mode != Animation.LOOP_NONE or n > 1 and nomes[l] in PlayerAnimator.CICLOS
		for i in n:
			ap.seek(ap.current_animation_length * i / (n if laco else maxi(1, n - 1)) * 0.999, true)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			if im.get_height() != ALTO:         # tela cheia ou janela com largura mínima
				im.resize(im.get_width() * ALTO / im.get_height(), ALTO)
			folha.blit_rect(im, Rect2i((im.get_width() - LARG) / 2, 0, LARG, ALTO), Vector2i(LARG * i, ALTO * l))
	folha.save_png(OS.get_environment("SAIDA"))
	get_tree().quit()
