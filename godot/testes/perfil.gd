# Mede o custo de cada efeito neste PC: liga e desliga um por vez e mostra o FPS.
# Rodar: godot --path godot --resolution 1280x720 -- --perfil
extends Node

var main: Node3D

func _ready() -> void:
	main = get_parent()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await get_tree().create_timer(3.0).timeout
	var p: CharacterBody3D = main.player
	p.global_position = main.world._gp(18, 66, 0.2)
	p.camera.yaw = -PI / 2; p.camera.pitch = -0.08; p.camera.encaixar()
	var vp := get_viewport(); var sc := vp.scaling_3d_scale
	await _medir("como está")
	main.sun.shadow_enabled = false; await _medir("sem sombra"); main.sun.shadow_enabled = true
	main.env.glow_enabled = false; await _medir("sem glow"); main.env.glow_enabled = true
	main.env.adjustment_enabled = false; await _medir("sem ajuste de cor"); main.env.adjustment_enabled = true
	vp.msaa_3d = Viewport.MSAA_DISABLED; await _medir("sem msaa"); vp.msaa_3d = Viewport.MSAA_2X
	vp.scaling_3d_scale = 0.6; await _medir("escala 0.6"); vp.scaling_3d_scale = sc
	var grama: Array = main.world.get_children().filter(func(n): return n is MultiMeshInstance3D and n.visibility_range_end < 40.0)
	for g in grama: g.visible = false
	await _medir("sem grama e miúdos")
	for g in grama: g.visible = true
	p.visible = false; await _medir("sem o mago"); p.visible = true
	var luzes: Array = main.find_children("*", "OmniLight3D", true, false)
	for l in luzes: l.visible = false
	await _medir("sem as %d luzes pontuais" % luzes.size())
	main.hud.visible = false; main.hud.set_process(false); await _medir("sem HUD"); main.hud.visible = true; main.hud.set_process(true)
	var ps: Array = main.find_children("*", "CPUParticles3D", true, false)
	for x in ps: x.visible = false
	await _medir("sem partículas")
	for x in ps: x.visible = true
	var mm: Array = main.world.get_children().filter(func(n): return n is MultiMeshInstance3D and n.visibility_range_end > 70.0)
	for g in mm: g.visible = false
	await _medir("sem árvores (%d grupos)" % mm.size())
	for g in mm: g.visible = true
	main.world.visible = true; await _medir("como está (de novo)")
	main.world.visible = false; await _medir("sem o cenário inteiro")
	get_tree().quit()

func _medir(nome: String) -> void:
	for i in 12: await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for i in 40: await get_tree().process_frame
	print("%-28s %.1f fps   scripts %.1f ms   física %.1f ms   %d desenhos   %d mil triângulos" % [nome, 40e6 / (Time.get_ticks_usec() - t), Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
