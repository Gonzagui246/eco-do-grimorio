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
var roteiro := Roteiro.new()

func _ready() -> void:
	_environment()
	get_viewport().scaling_3d_scale = [0.7, 1.0, 1.0][Game.quality]
	world = preload("res://scripts/fases/fase1.gd").new()
	world.name = "Fase"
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
	if normal and not continuar:
		Game.guardar_copia()
	if continuar:
		continuar = Game.carregar()
	tela.get_parent().queue_free()
	roteiro.preparar(world, self)
	roteiro.comecar_em(Game.passo_salvo if continuar else 0)
	player = preload("res://scenes/player.tscn").instantiate()
	player.world = world
	add_child(player)
	player.global_position = world.spawn
	player.camera.yaw = 0.15   # olhando para a saída da cratera
	if continuar:
		world.restaurar()
		player.camera.yaw = Game.yaw_salvo
		Game.hp = Game.hp_max
	player.camera.encaixar()
	pip = preload("res://scripts/pip.gd").new()
	pip.world = world
	add_child(pip)
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	menu = preload("res://scripts/menu.gd").new()
	menu.world = world
	add_child(menu)
	world.say.connect(hud.say)
	player.combate.combo_mudou.connect(hud.combo)
	player.finalizacao.pedir_botao.connect(hud.botao)
	if OS.get_cmdline_user_args().has("--perfil"):
		add_child(load("res://testes/perfil.gd").new())
	elif Game.shot_mode:
		_shots()
	elif Game.teste:
		add_child(load("res://testes/teste_fase1.gd").new())
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if continuar:
			hud.say("O grimório se abre na última página escrita. Lio respira fundo e segue viagem.")
			add_child(roteiro)
			return
		add_child(roteiro)
		roteiro.abertura()
		return
	add_child(roteiro)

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

func spawn_enemy(kind: String, p: Vector2) -> InimigoBase:
	var d: InimigoData = load("res://resources/inimigos/%s.tres" % kind)
	var e: InimigoBase = load(d.cena).instantiate()
	e.setup(d, Vector3(p.x, world.hget(p.x, p.y) + 0.3, p.y), world)
	add_child(e)
	return e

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
	# interação mais próxima
	var best: Dictionary = {}
	var bd := 99.0
	for it in world.interactables:
		if not it.ativo:
			continue
		var d: float = player.global_position.distance_to(it.pos)
		if d < it.raio and d < bd:
			bd = d; best = it
	near_it = best if not world.arena else {}
	var fim: InimigoBase = player.finalizacao.candidato() if player.state in ["move", "golpe"] else null
	hud.prompt("Finalizar" if fim else (near_it.texto if near_it else ""))
	_update_orbs(dt)

func _unhandled_input(e: InputEvent) -> void:
	if not e.is_action_pressed("interagir") or get_tree().paused or not player or player.locked or player.state == "final":
		return
	if not player.finalizacao.tentar() and near_it:
		near_it.acao.call()

# ---------------- orbes (estilo recompensa: voam até o Lio) ----------------
# extra: prêmio pela forma de matar ("vida", "mana" ou "orbes")
func spawn_orbs(p: Vector3, n: int, extra: String) -> void:
	var lista := []
	for i in n + (3 if extra == "orbes" else 0): lista.append("orbe")
	if extra in ["vida", "mana"]: lista.append_array([extra, extra])
	for tipo in lista:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = 0.12; sm.height = 0.24; sm.radial_segments = 8; sm.rings = 4
		sm.material = _orbe_mat(tipo)
		mi.mesh = sm
		mi.position = p
		add_child(mi)
		orbs.append({"n": mi, "v": Vector3(randf_range(-3, 3), randf_range(3, 6), randf_range(-3, 3)), "t": 0.0, "tipo": tipo})

var _orbes_mat := {}
func _orbe_mat(tipo: String) -> Material:
	if not _orbes_mat.has(tipo):
		var c: Color = {"orbe": Color(1.0, 0.25, 0.2), "vida": Color(0.3, 1.0, 0.4), "mana": Color(0.35, 0.65, 1.0)}[tipo]
		var m: StandardMaterial3D = world._glow_mat(c, 4.0).duplicate()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED; m.albedo_texture = null
		_orbes_mat[tipo] = m
	return _orbes_mat[tipo]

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
				match o.tipo:
					"vida": Game.heal(5)
					"mana": Game.add_mana(5)
					_:
						Game.orbs += 1
						Game.stats_changed.emit()
				n.queue_free()
				orbs.erase(o)

func hitstop(t: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(t, true, false, true).timeout
	Engine.time_scale = 1.0

func camera_lenta(t: float) -> void:
	Engine.time_scale = 0.3
	await get_tree().create_timer(t, true, false, true).timeout
	Engine.time_scale = 1.0

# ---------------- modo foto ----------------
func _foto(dir: String, nome: String) -> void:
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_%s.png" % nome))

func _shots() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			dir = a.substr(7)
	await get_tree().create_timer(3.0).timeout
	# nome, posição, direção da câmera, inclinação
	var times := []
	for s in [["cratera", Vector2(2, 92), 0.15, -0.18], ["encosta", Vector2(6, 74), -0.6, -0.15], ["toca", Vector2(-4, 61), 1.3, -0.15], ["ruinas", Vector2(27, 63), -PI / 2, -0.12],
			["corredor", Vector2(24, 43), 0.5, -0.12], ["clareira", Vector2(7, 19), 0.3, -0.12], ["ponte", Vector2(15.6, 1.0), 0.14, -0.16], ["portao", Vector2(6, -25), 0.15, -0.1]]:
		player.global_position = world._gp(s[1].x, s[1].y, 0.2)
		player.camera.yaw = s[2]; player.camera.pitch = s[3]; player.holder.rotation.y = s[2]
		player.velocity = Vector3.ZERO
		player.camera.encaixar()
		for i in 40:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		for i in 30:
			await get_tree().process_frame
		times.append("%s %.1f fps" % [s[0], 30000.0 / maxf(1.0, Time.get_ticks_msec() - t0)])
		_foto(dir, s[0])
	# luta de verdade nas ruínas
	Game.shot_mode = false; Game.teste = true
	roteiro.passo = 2; Game.vistos.append("ruinas")
	player.invuln = 9999.0
	player.global_position = world._gp(30, 62, 0.2); player.camera.yaw = -PI / 2; player.camera.pitch = -0.28; player.camera.encaixar()
	await get_tree().create_timer(1.6).timeout
	for g in ["leve1", "leve2", "giro", "lancar", "ar1", "leve3"]:
		player.combate.iniciar(g, player.camera.frente())
		while player.combate.atual and not player.combate.acertou:
			await get_tree().process_frame
		for i in 3:
			await get_tree().process_frame
		_foto(dir, "golpe_" + g)
		await get_tree().create_timer(0.3).timeout
	var q := []
	var tc := Time.get_ticks_usec()
	while Time.get_ticks_usec() - tc < 8000000:
		if player.state == "move": player.combate.iniciar(["leve1", "leve2", "pesado", "giro"].pick_random(), player.camera.frente())
		var t1 := Time.get_ticks_usec()
		await get_tree().process_frame
		q.append((Time.get_ticks_usec() - t1) / 1000.0)
	q.sort()
	times.append("luta nas ruinas: %.1f fps, quadro mediano %.0f ms, pior %.0f ms" % [q.size() / 8.0, q[q.size() / 2], q[-1]])
	_foto(dir, "luta")
	roteiro.ao_renascer(); roteiro.passo = 3; Game.vistos.append("bruto")
	player.global_position = world._gp(5, 14, 0.2); player.camera.yaw = 0.1; player.camera.encaixar(); player._livre()
	await get_tree().create_timer(1.2).timeout
	_foto(dir, "bruto")
	for e in get_tree().get_nodes_in_group("inimigo"): e._atordoar()
	await get_tree().create_timer(0.6).timeout
	player.global_position = get_tree().get_first_node_in_group("inimigo").global_position + Vector3(0, 0, 2.2)
	player.finalizacao.tentar()
	await get_tree().create_timer(0.5).timeout
	_foto(dir, "finalizacao")
	Game.shot_mode = true; Game.teste = false
	roteiro.ao_renascer()
	await get_tree().create_timer(1.5).timeout
	# cenas de abertura e final, no tempo normal
	player.global_position = world._gp(2, 92, 0.2); player.camera.yaw = 0.15; player._livre()
	roteiro.abertura()
	for c in [["cena1", 2.5], ["cena2", 6.0], ["cena3", 3.4]]:
		await get_tree().create_timer(c[1]).timeout
		_foto(dir, c[0])
	await get_tree().create_timer(2.0).timeout
	player.global_position = world._gp(4, -30, 0.2)
	roteiro._final()
	await get_tree().create_timer(4.0).timeout
	_foto(dir, "cena4")
	await get_tree().create_timer(4.5).timeout
	_foto(dir, "fim")
	menu.open("feiticos")
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_menu.png"))
	menu.open("bestiario")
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
