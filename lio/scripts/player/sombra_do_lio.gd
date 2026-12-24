extends MeshInstance3D
## Corpo simples que faz a sombra do Lio novo no lugar das peças detalhadas: 33 mil triângulos em vez de 540 mil em cada luz.
## De perto, as peças detalhadas voltam a fazer a própria sombra (dobras, cinto, capuz). Receita em lio/blender/roupa_jogo.

const ARQUIVO := "res://assets/characters/lio/roupa/sombra_lio.res"
const PERTO := 1.4                    ## distância da câmera em que as peças detalhadas voltam a fazer sombra

var _pecas: Array[MeshInstance3D] = []


## Chame depois de vestir as peças: põe, refaz ou tira o corpo de sombra conforme a roupa que o Lio usa.
static func em(corpo: Node) -> void:
	var tecido := corpo.find_child("LioTecido", true, false) as MeshInstance3D
	if not tecido or MateriaisCenario.leve or not ResourceLoader.exists(ARQUIVO):      # no modo leve ele não faz sombra de verdade
		return
	var s: MeshInstance3D = tecido.get_parent().get_node_or_null("LioSombra")
	if s:
		s._detalhada(true)
		s._pecas.clear()
	if not RoupaNova.e_nova(tecido):
		if s:
			s.queue_free()
		return
	if not s:
		s = new()
		s.name = "LioSombra"
		s.mesh = load(ARQUIVO)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		s.layers = Mundo.CAMADA_VIVA         # só ela: a luz que não ilumina os vivos não refaz a sombra por causa dele
		s.extra_cull_margin = tecido.extra_cull_margin
		tecido.get_parent().add_child(s)
	s.skin = tecido.skin
	s.skeleton = tecido.skeleton
	for m: MeshInstance3D in tecido.get_parent().find_children("Lio*", "MeshInstance3D", false, false):
		if m != s and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
			s._pecas.append(m)
	s._detalhada(false)


func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or not _pecas:
		return
	var d := cam.global_position.distance_to((get_parent() as Node3D).global_position + Vector3.UP * 1.3)
	if visible and d < PERTO:
		_detalhada(true)
	elif not visible and d > PERTO + 0.2:
		_detalhada(false)


func _detalhada(sim: bool) -> void:
	visible = not sim
	for m in _pecas:
		if is_instance_valid(m):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sim else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
