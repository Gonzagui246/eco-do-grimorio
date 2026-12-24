## Mede o peso de alguns lugares: triângulos, desenhos e tempo por quadro. Uso: godot --path lio -- --mede [--fotos=<pasta>]
extends Node

const LUGARES := [["dentro", Vector3(0.55, 0, 1.6), Vector3(-0.35, 0, -1)], ["dentro2", Vector3(-0.7, 0, 0.5), Vector3(-1, 0, -0.9)], ["quintal", Vector3(-4.4, 0, -8.4), Vector3(0.8, 0, 0.9)], ["quintal_mata", Vector3(0.6, 0, -7.4), Vector3(-0.5, 0, -1)],
	["trilha", Vector3(1.4, 0, -13.6), Vector3(-0.1, 0, -1)], ["ponte", Vector3(-3.0, 0.3, -40.1), Vector3(0.6, 0, -0.7)], ["velho", Vector3(4.6, 0, -53.6), Vector3(0.1, 0, -1)]]


func _ready() -> void:
	var mundo: Mundo = get_parent()
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fotos="):
			pasta = a.trim_prefix("--fotos=") + "/"
	mundo.arredores.acender_velho(true)
	print("abriu em %.1f s" % (Time.get_ticks_msec() / 1000.0))
	var so := OS.get_environment("FOTO").split(",", false)
	for l: Array in LUGARES:
		if so and not l[0] in so:
			continue
		mundo.lio.teleportar(l[1] + Vector3(0, 0.05, 0), atan2(l[2].x, l[2].z))
		mundo.lio.camera.encaixar()
		for i in 4:
			await get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 2:
			await get_tree().process_frame
		t = Time.get_ticks_usec() - t
		var v := get_viewport().get_viewport_rid()
		var s := "%-13s" % l[0]
		for tipo in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
			s += "  tri %8d  desenhos %5d |" % [RenderingServer.viewport_get_render_info(v, tipo, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_render_info(v, tipo, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]
		print(s, "  %.0f ms" % (t / 2000.0))
		if pasta:
			get_viewport().get_texture().get_image().save_jpg(pasta + l[0] + ".jpg", 0.9)
	get_tree().quit()
