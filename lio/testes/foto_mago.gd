## O Mago de Luz parado, num palco leve, para afinar os três níveis sem carregar o mundo.
## NIVEIS=1,2,3 CAMS=frente,jogo,lado ABRE=1 PASTA=/tmp/x godot --path . res://testes/FotoMago.tscn
extends "res://testes/palco_chama.gd"

const CAMERAS := {
	"frente": [Vector3(0.6, 1.9, 10.2), Vector3(0, 2.7, 0), 48.0],
	"lado": [Vector3(5.6, 2.4, 5.0), Vector3(0, 2.4, 0), 52.0],
	"jogo": [Vector3(1.5, 3.9, -7.4), Vector3(-0.1, 2.5, 3.0), 62.0],
	"perto": [Vector3(1.4, 2.6, 5.4), Vector3(0, 2.3, 0), 46.0],
}


func _ready() -> void:
	_luzes()
	_mata()
	_lio = load("res://scenes/player/Player.tscn").instantiate()
	add_child(_lio)
	for i in 3:
		await get_tree().process_frame
	_lio.controlavel = false
	_lio.set_physics_process(false)        # o palco não tem chão que o segure
	_lio.global_position = Vector3.ZERO
	_lio.velocity = Vector3.ZERO
	_lio.visual.scale = Vector3.ONE * EspecialLuz.TAMANHO
	_lio.camera.set_process(false)
	_lio.cajado_visivel(true)
	_lio.escala = EspecialLuz.TAMANHO
	add_child(_cam)
	_cam.make_current()
	var mago := MagoCeleste.new()
	_lio.visual.add_child(mago)
	mago.montar(_lio.visual.get_node("CharacterModel").find_child("Skeleton3D", true, false))
	var madeira: Node3D = _lio.get_node("Equipment/Staff/Cajado")
	var ouro := MeshInstance3D.new()
	ouro.mesh = MagoCeleste.peca("CajadoCeleste")
	ouro.material_override = MagoCeleste.material()
	ouro.transform = madeira.transform
	madeira.add_sibling(ouro)
	madeira.hide()
	for m: MeshInstance3D in _lio.visual.get_node("CharacterModel").find_children("*", "MeshInstance3D", true, true):
		m.hide()
	var pasta := OS.get_environment("PASTA") if OS.has_environment("PASTA") else "/tmp"
	for n in OS.get_environment("NIVEIS").split(",") if OS.has_environment("NIVEIS") else ["1", "2", "3"]:
		mago.por_nivel(int(n))
		mago.surge = 1.0
		mago.abre = float(OS.get_environment("ABRE")) if OS.has_environment("ABRE") else 1.0
		mago.rodas.abre = 1.0
		for i in 8:
			await get_tree().process_frame
		for c in OS.get_environment("CAMS").split(",") if OS.has_environment("CAMS") else ["frente"]:
			mago.some_perto = 5.5 if c == "jogo" else 0.0
			mago.veu = EspecialLuz.VEU if c == "jogo" else 0.0
			_cam.position = CAMERAS[c][0]
			_cam.look_at(CAMERAS[c][1])
			_cam.fov = CAMERAS[c][2]
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/mago%s_%s.png" % [pasta, n, c])
			print("pe ", _lio.global_position, " visual ", _lio.visual.global_transform, " cabeca ", mago._cabeca.global_position)
			print("foto ", n, " ", c)
	get_tree().quit()


func _process(_dt: float) -> void:
	pass
