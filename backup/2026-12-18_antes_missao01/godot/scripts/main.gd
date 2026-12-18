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
	get_viewport().scaling_3d_scale = [0.7, 0.85, 1.0][Game.quality]
	world = preload("res://scripts/bosque.gd").new()
	world.name = "Bosque"
	add_child(world)
	world.build()
	player = preload("res://scripts/player.gd").new()
	player.world = world
	add_child(player)
	player.global_position = world.spawn
	pip = preload("res://scripts/pip.gd").new()
	pip.world = world
	add_child(pip)
	for e in [["gosma", Vector2(9, 62)], ["gosma", Vector2(-3, 30)], ["gosma", Vector2(42, 26)], ["gosma", Vector2(46, 36)],
			["gosma_roxa", Vector2(-8, 84)], ["gosma", Vector2(4, -30)], ["gosma_roxa", Vector2(-40, 30)]]:
		spawn_enemy(e[0], e[1])
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	menu = preload("res://scripts/menu.gd").new()
	menu.world = world
	add_child(menu)
	world.say.connect(hud.say)
	if Game.shot_mode:
		_shots()
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		hud.say("Lio acorda no fundo da cratera. O cajado está partido e o chapéu sumiu. Uma luzinha azul pisca: é Pip. «Siga-me até Brumafolha!»")

func spawn_enemy(kind: String, p: Vector2) -> void:
	var e := preload("res://scripts/enemy.gd").new()
	e.setup(kind, Vector3(p.x, world.hget(p.x, p.y) + 0.3, p.y), world)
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
	sun.directional_shadow_max_distance = 45.0 if Game.quality >= 2 else 30.0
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
		sm.material = world._glow_mat(c, 4.0)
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
	var shots := [
		["cratera", Vector2(-1, 93), 0.15, -0.38],
		["encosta", Vector2(8, 60), PI * 1.05, -0.25],
		["ponte", Vector2(17, 8), PI * 0.95, -0.22],
		["estelas", Vector2(-2, -28), PI, -0.3],
		["cogumelos", Vector2(36, 26), PI * 1.6, -0.2],
		["vila", Vector2(1, -84), 0.0, -0.2],
	]
	var times := []
	for s in shots:
		var p: Vector2 = s[1]
		player.global_position = Vector3(p.x, world.hget(p.x, p.y) + 0.2, p.y)
		player.yaw = s[2]; player.pitch = s[3]
		player.holder.rotation.y = s[2] + PI * 0.15
		player.pivot.global_position = player.global_position + Vector3(0, 1.75, 0)
		player.arm.spring_length = player.dist
		for i in 40:
			await get_tree().process_frame
		var t0 := Time.get_ticks_msec()
		for i in 30:
			await get_tree().process_frame
		times.append("%s %.1f fps" % [s[0], 30000.0 / maxf(1.0, Time.get_ticks_msec() - t0)])
		get_viewport().get_texture().get_image().save_png(dir.path_join("shot_%s.png" % s[0]))
	menu.open("feiticos")
	for i in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_menu.png"))
	menu.open("equipamento")
	for i in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(dir.path_join("shot_menu2.png"))
	var f := FileAccess.open(dir.path_join("fps.txt"), FileAccess.WRITE)
	f.store_string("\n".join(times) + "\n" + RenderingServer.get_video_adapter_name())
	get_tree().quit()
