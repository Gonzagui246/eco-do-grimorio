# Monta o capítulo: céu e luz, bosque, Lio, Pip, criaturas, HUD e o Grimório (menu de tela cheia).
# Modo foto (para conferência): godot --path . -- --shot=<pasta>  tira prints de vários pontos e fecha.
extends Node3D

var world: Node3D
var player: CharacterBody3D
var pip: Node3D
var hud: CanvasLayer
var menu: CanvasLayer
var env: Environment
var sun: DirectionalLight3D
var near_it: Dictionary = {}
var area_t := 0.0
var orbs: Array = []

func _ready() -> void:
	_environment()
	get_viewport().scaling_3d_scale = [0.7, 1.0, 1.0][Game.quality]
	world = preload("res://scripts/bosque.gd").new()
	world.name = "Bosque"
	add_child(world)
	var tela := _tela_carregando()
	world.carregando.connect(func(etapa: String, f: float):
		tela.get_node("Texto").text = etapa + "..."
		tela.get_node("Barra").value = f)
	await world.build()
	var normal: bool = not (Game.shot_mode or Game.teste)
	var continuar := false
	if normal and Game.tem_save():
		continuar = OS.get_cmdline_user_args().has("--continuar") or await _escolher_inicio(tela)
		if not continuar:
			Game.guardar_copia()
	if continuar:
		continuar = Game.carregar()
	tela.get_parent().queue_free()
	player = preload("res://scenes/player.tscn").instantiate()
	player.world = world
	add_child(player)
	player.global_position = world.spawn
	player.camera.yaw = 0.15   # olhando para a saída da cratera
	if continuar:
		world.restaurar()
		player.global_position = Game.pos_salva
		player.camera.yaw = Game.yaw_salvo
	player.camera.encaixar()
	pip = preload("res://scripts/pip.gd").new()
	pip.world = world
	add_child(pip)
	for e in [["gosma", Vector2(9, 62)], ["gosma", Vector2(32, 57)], ["gosma", Vector2(38, 67)], ["gosma", Vector2(40, 58)], ["gosma", Vector2(-3, 30)], ["gosma", Vector2(42, 26)], ["gosma", Vector2(46, 36)],
			["gosma_roxa", Vector2(-8, 84)], ["gosma", Vector2(4, -30)], ["gosma_roxa", Vector2(-40, 30)]]:
		spawn_enemy(e[0], e[1])
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	menu = preload("res://scripts/menu.gd").new()
	menu.world = world
	add_child(menu)
	world.say.connect(hud.say)
	if OS.get_cmdline_user_args().has("--perfil"):
		add_child(load("res://testes/perfil.gd").new())
	elif Game.shot_mode:
		_shots()
	elif Game.teste:
		add_child(load("res://testes/teste_missao01.gd").new())
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if continuar:
			hud.say("O grimório se abre na última página escrita. Lio respira fundo e segue viagem.")
			return
		hud.say("Lio acorda no fundo da cratera. Morvath levou o chapéu, o manto e as botas, e o cajado se partiu. Na palma da mão resta só uma fagulha. Uma luzinha azul pisca: é Pip. «Siga-me até Brumafolha!»")

func _tela_carregando() -> Control:
	var cl := CanvasLayer.new(); cl.layer = 20; add_child(cl)
	var r := ColorRect.new(); r.color = Color(0.07, 0.045, 0.055); r.set_anchors_preset(Control.PRESET_FULL_RECT); cl.add_child(r)
	var tx := UIStyle.label("", 18, UIStyle.INK_DIM); tx.name = "Texto"; tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tx.set_anchors_preset(Control.PRESET_CENTER); tx.position = Vector2(-200, 24); tx.size = Vector2(400, 30); r.add_child(tx)
	var b := ProgressBar.new(); b.name = "Barra"; b.max_value = 1.0; b.show_percentage = false
	b.add_theme_stylebox_override("background", UIStyle.box(UIStyle.WOOD2, UIStyle.GOLD_DIM, 1, 6, 0)); b.add_theme_stylebox_override("fill", UIStyle.box(UIStyle.GOLD, UIStyle.GOLD, 0, 6, 0))
	b.set_anchors_preset(Control.PRESET_CENTER); b.position = Vector2(-160, 0); b.size = Vector2(320, 14); r.add_child(b)
	var ti := UIStyle.label("Eco do Grimório", 34, UIStyle.GOLD); ti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ti.set_anchors_preset(Control.PRESET_CENTER); ti.position = Vector2(-300, -70); ti.size = Vector2(600, 50); r.add_child(ti)
	return r

# Só aparece quando existe um jogo salvo. Devolve true para continuar e false para começar de novo.
func _escolher_inicio(tela: Control) -> bool:
	tela.get_node("Barra").visible = false
	tela.get_node("Texto").visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12)
	v.set_anchors_preset(Control.PRESET_CENTER); v.position = Vector2(-130, 10); v.custom_minimum_size = Vector2(260, 0); tela.add_child(v)
	var escolha := [-1]
	for o in [["Continuar", 1], ["Novo jogo", 0]]:
		var b := UIStyle.button(o[0], 20); b.custom_minimum_size = Vector2(260, 50)
		b.pressed.connect(func(): escolha[0] = o[1])
		v.add_child(b)
	v.get_child(0).grab_focus()
	while escolha[0] < 0:
		await get_tree().process_frame
	return escolha[0] == 1

func spawn_enemy(kind: String, p: Vector2) -> void:
	var e := preload("res://scenes/gosma.tscn").instantiate()
	e.setup(load("res://resources/inimigos/%s.tres" % kind), Vector3(p.x, world.hget(p.x, p.y) + 0.3, p.y), world)
	add_child(e)

func _environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.24, 0.5, 0.92)
	sm.sky_horizon_color = Color(0.78, 0.86, 0.95)
	sm.ground_horizon_color = Color(0.72, 0.8, 0.85)
	sm.ground_bottom_color = Color(0.35, 0.42, 0.4)
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.86)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.98
	env.tonemap_white = 5.0
	env.glow_enabled = Game.quality >= 1
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.86, 0.95)
	env.fog_density = 0.005
	env.fog_sun_scatter = 0.25
	env.fog_sky_affect = 0.2
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new(); we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-140), 0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.35
	sun.shadow_enabled = Game.quality >= 1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Game.quality >= 2 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0 if Game.quality >= 2 else 24.0
	sun.shadow_blur = 1.2
	add_child(sun)

func _process(dt: float) -> void:
	if not player:
		return
	# grama se afasta do mago
	for gm in world.grass_mats:
		gm.set_shader_parameter("player_pos", player.global_position)
	# área atual
	area_t -= dt
	if area_t <= 0.0:
		area_t = 0.5
		Game.set_area(world.area_at(player.global_position))
		if Game.area == "Portão de Brumafolha":
			Game.complete("acordar")
	# interação mais próxima
	var best: Dictionary = {}
	var bd := 99.0
	for it in world.interactables:
		if not it.ativo:
			continue
		var d: float = player.global_position.distance_to(it.pos)
		if d < it.raio and d < bd:
			bd = d; best = it
	near_it = best
	hud.prompt(best.texto if best else "")
	_update_orbs(dt)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("interagir") and near_it and not get_tree().paused:
		near_it.acao.call()

# ---------------- orbes (estilo recompensa: voam até o Lio) ----------------
func spawn_orbs(p: Vector3, n: int, green: bool) -> void:
	for i in n:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.24; sm.radial_segments = 8; sm.rings = 4
		var c := Color(1.0, 0.25, 0.2) if not (green and i == 0) else Color(0.3, 1.0, 0.4)
		sm.material = world._glow_mat(c, 4.0).duplicate()
		var m: StandardMaterial3D = sm.material
		m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; m.albedo_texture = null
		mi.mesh = sm
		mi.position = p
		add_child(mi)
		orbs.append({"n": mi, "v": Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)), "t": 0.0, "green": green and i == 0})

func _update_orbs(dt: float) -> void:
	for o in orbs.duplicate():
		o.t += dt
		var n: Node3D = o.n
		var target := player.global_position + Vector3(0, 1.2, 0)
		if o.t < 0.5:
			o.v.y -= 9.0 * dt
			n.position += o.v * dt
		else:
			n.position = n.position.lerp(target, minf(1.0, dt * (4.0 + o.t * 6.0)))
			if n.position.distance_to(target) < 0.4:
				if o.green:
					Game.heal(8)
				else:
					Game.orbs += 1
					Game.stats_changed.emit()
				n.queue_free()
				orbs.erase(o)

func hitstop(t: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(t, true, false, true).timeout
	Engine.time_scale = 1.0

# ---------------- modo foto ----------------
func _shots() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			dir = a.substr(7)
	await get_tree().create_timer(3.0).timeout
	# nome, posição, direção da câmera, inclinação, mirando
	var shots := [
		["cratera", Vector2(2, 92), 0.15, -0.18, false],
		["mira", Vector2(10, 72), 0.0, -0.06, true],
		["ruinas_entrada", Vector2(18, 66), -PI / 2, -0.08, false],
		["ruinas_patio", Vector2(29, 62), -PI / 2, -0.12, false],
		["ponte", Vector2(17, 8), PI * 0.1, -0.16, false],
		["vila", Vector2(1, -84), 0.0, -0.12, false],
	]
	var times := []
	for s in shots:
		var p: Vector2 = s[1]
		player.global_position = Vector3(p.x, world.hget(p.x, p.y) + 0.2, p.y)
		player.camera.yaw = s[2]; player.camera.pitch = s[3]
		player.holder.rotation.y = s[2]
		player.velocity = Vector3.ZERO
		player.camera.encaixar()
		Game.teste = s[4]      # deixa o botão de mira valer sem mouse capturado
		if s[4]: Input.action_press("mirar")
		else: Input.action_release("mirar")
		for i in 40:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		for i in 30:
			await get_tree().process_frame
		times.append("%s %.1f fps" % [s[0], 30000.0 / maxf(1.0, Time.get_ticks_msec() - t0)])
		get_viewport().get_texture().get_image().save_png(dir.path_join("shot_%s.png" % s[0]))
	# combate de verdade, com as gosmas acordadas: projétil e explosão
	Game.shot_mode = false; Game.teste = true
	player.global_position = world._gp(34, 62, 0.2); player.camera.yaw = -PI / 2; player.camera.pitch = -0.2; player.camera.encaixar()
	Input.action_press("mirar")
	await get_tree().create_timer(0.8).timeout
	player._start_cast(Game.spells.arcano)
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_projetil.png"))
	Input.action_release("mirar")
	Game.desbloquear("explosao")
	await get_tree().create_timer(1.0).timeout
	player._livre(); Game.hp = Game.hp_max; player.invuln = 99.0
	player._start_cast(Game.spells.explosao)
	await get_tree().create_timer(0.42).timeout
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_explosao.png"))
	for parte in ["inimigos soltos", "inimigos e tiros"]:
		var q := []
		var tc := Time.get_ticks_usec()
		while Time.get_ticks_usec() - tc < 5000000:
			if parte == "inimigos e tiros" and player.state == "move": player._start_cast(Game.spells.arcano)
			Game.mp = Game.mp_max
			var t1 := Time.get_ticks_usec()
			await get_tree().process_frame
			q.append((Time.get_ticks_usec() - t1) / 1000.0)
		var n := q.size(); q.sort()
		times.append("combate, %s: %.1f fps, quadro mediano %.0f ms, pior %.0f ms" % [parte, n / 5.0, q[n / 2], q[-1]])
	player.invuln = 0.0
	Game.shot_mode = true; Game.teste = false
	menu.open("feiticos")
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_menu.png"))
	Game.vestir_peca("Luvas")
	menu.open("equipamento")
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_menu2.png"))
	menu.root.visible = false
	_escolher_inicio(_tela_carregando())
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_inicio.png"))
	var f := FileAccess.open(dir.path_join("fps.txt"), FileAccess.WRITE)
	f.store_string("\n".join(times) + "\n" + RenderingServer.get_video_adapter_name())
	get_tree().quit()
