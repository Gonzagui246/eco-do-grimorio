# Toca efeitos curtos no mundo: Som.em(no, "arcano", posicao). Arquivos em assets/audio (ferramentas/gerar_sons.py).
class_name Som

static var _cache := {}

static func em(no: Node, nome: String, pos: Vector3, volume := 0.0, variacao := 0.08) -> void:
	if nome == "" or not no.is_inside_tree():
		return
	if not _cache.has(nome):
		_cache[nome] = load("res://assets/audio/%s.wav" % nome)
	var p := AudioStreamPlayer3D.new()
	p.stream = _cache[nome]
	p.volume_db = volume
	p.unit_size = 9.0
	p.max_distance = 45.0
	p.pitch_scale = randf_range(1.0 - variacao, 1.0 + variacao)
	no.get_tree().current_scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()
