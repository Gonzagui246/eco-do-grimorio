## Estúdio claro e aberto para filmar o Lio se movendo, com as mesmas teclas do jogo. Sem cenário na frente, dá para julgar o corpo.
## Uso: godot --write-movie saida.avi --fixed-fps 60 res://testes/FilmaAndar.tscn        (LADO=1: câmera de lado; senão, a do jogo)
extends Node3D

var lio: PlayerController
var _cam := Camera3D.new()
var _foco := Vector3.ZERO
## teclas e segundos
const GUARDA := [
	[[], 0.8], [["GUARDA"], 2.2], [["mover_frente"], 1.8], [[], 1.0], [["PUXA"], 2.2],
	[["mover_frente", "ANDA"], 1.0], [["mover_frente", "ANDA", "GUARDA"], 1.8], [["mover_frente"], 1.2], [["mover_frente", "PUXA"], 1.8], [[], 1.4]]
const ROTEIRO := [
	[[], 1.6], [["mover_frente", "ANDA"], 2.2], [[], 0.9],
	[["mover_frente"], 2.0], [[], 1.0],
	[["mover_frente"], 1.0], [["mover_dir"], 1.1], [["mover_tras"], 1.1], [["mover_frente"], 1.4],
	[["mover_frente", "disparar"], 2.0], [[], 1.2],
	[["mover_dir", "esquivar"], 0.7], [["mover_esq", "esquivar"], 0.7], [["esquivar"], 0.9], [["mover_frente", "esquivar"], 1.1], [[], 0.4],
	[["golpe"], 0.42], [["golpe"], 0.44], [["golpe"], 1.0], [["golpe_forte"], 1.3], [[], 7.5]]
## em volta de um alvo, olhando para ele: frente, lados e costas
const FOCO := [
	[["foco"], 0.6], [["foco", "mover_frente"], 1.2], [["foco", "mover_dir"], 1.5], [["foco", "mover_esq"], 1.8], [["foco", "mover_tras"], 1.5],
	[["foco", "mover_frente", "mover_dir"], 1.2], [["foco", "mover_tras", "mover_esq"], 1.2], [["foco"], 1.0]]


func _ready() -> void:
	# longe da vista e sem foco: não rouba o teclado nem o mouse de quem está no PC
	get_window().unfocusable = true
	get_window().mode = Window.MODE_WINDOWED
	get_window().position = Vector2i(-4000, 0)
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.47, 0.52)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.78, 0.88)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = e
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 40, 0)
	sol.light_energy = 1.5
	sol.shadow_enabled = true
	add_child(sol)
	var chao := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	chao.add_child(forma)
	var malha := MeshInstance3D.new()
	malha.mesh = PlaneMesh.new()
	(malha.mesh as PlaneMesh).size = Vector2(120, 120)
	# riscos de 1 em 1 metro: se o pé escorregar, aparece
	var sh := Shader.new()
	sh.code = "shader_type spatial; varying vec3 p; void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=abs(fract(p.xz-0.5)-0.5)/fwidth(p.xz); float l=1.0-clamp(min(g.x,g.y),0.0,1.0); ALBEDO=mix(vec3(0.34,0.35,0.34),vec3(0.20,0.21,0.21),l*0.8); ROUGHNESS=0.95;}"
	var m := ShaderMaterial.new()
	m.shader = sh
	malha.material_override = m
	chao.add_child(malha)
	add_child(chao)
	lio = load("res://scenes/player/Player.tscn").instantiate()
	add_child(lio)
	lio.teleportar(Vector3(0, 0.02, 0), PI)
	lio.camera.set_process_unhandled_input(false)        # o mouse de quem está no PC não entra no filme
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if OS.get_environment("LADO") == "1":
		add_child(_cam)
		_cam.fov = 34
		_cam.make_current()
	await _espera(0.5)
	var luta: CombatComponent = lio.get_node("CombatComponent")
	for g: String in luta.liberado:
		luta.liberar(g)
	for passo: Array in {"1": GUARDA, "foco": FOCO}.get(OS.get_environment("GESTO"), ROTEIRO):
		if "GUARDA" in passo[0] or "PUXA" in passo[0]:
			lio.guardar_cajado("GUARDA" in passo[0])
		if "ANDA" in passo[0]:
			lio._andar_travado = true
		for t: String in passo[0]:
			if t in ["golpe", "golpe_forte", "esquivar"]:
				await _espera(0.05)             # a direção da esquiva sai do que já está apertado
				luta.pedir(t)
			elif not t in ["ANDA", "GUARDA", "PUXA"]:
				Input.action_press(t)
		await _espera(passo[1])
		for t: String in passo[0]:
			if not t in ["ANDA", "GUARDA", "PUXA", "golpe", "golpe_forte", "esquivar"]:
				Input.action_release(t)
		lio._andar_travado = false
	get_tree().quit()


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame


func _process(dt: float) -> void:
	if lio == null or not _cam.is_inside_tree():
		return
	_foco = _foco.lerp(lio.get_global_transform_interpolated().origin, 1.0 - exp(-14.0 * dt))
	_cam.position = _foco + (Vector3(-2.7, 1.5, 2.6) if OS.get_environment("GESTO") == "1" else Vector3(6.2, 1.35, 0.6))
	_cam.look_at(_foco + Vector3(0, 0.92, 0))
