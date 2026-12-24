## Nome e vida do mestre, no pé da tela: um fio fino que se gasta das pontas para o meio, com a casca por cima em brasa.
class_name BarraMestre
extends Control

const LARGURA := 560.0

var _quem: Caminhante
var _nome := Label.new()
var _vida := 1.0
var _atras := 1.0                   ## o que ele perdeu há pouco, em claro
var _casca := 1.0                   ## o que ainda segura: as placas ou, sem elas, a postura


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0


func seguir(c: Caminhante) -> void:
	_quem = c
	_vida = 1.0
	_atras = 1.0
	_nome.text = c.ficha.nome if not c.ficha.is_empty() else FichasMonstros.ficha(c.tipo).nome
	_nome.add_theme_font_override("font", load(Interface.FONTE % "500-normal"))
	_nome.add_theme_font_size_override("font_size", 25)
	_nome.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78))
	_nome.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	_nome.add_theme_constant_override("shadow_outline_size", 7)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not _nome.get_parent():
		add_child(_nome)
	create_tween().tween_property(self, "modulate:a", 1.0, 1.0)


func some() -> void:
	var t := create_tween()
	t.tween_interval(1.2)
	t.tween_property(self, "modulate:a", 0.0, 1.4)
	t.tween_callback(queue_free)


func _process(dt: float) -> void:
	if not is_instance_valid(_quem):
		return
	_vida = move_toward(_vida, clampf(_quem.vida / _quem.ficha.vida, 0.0, 1.0), dt * 2.0)
	_atras = maxf(_vida, move_toward(_atras, _vida, dt * 0.16))
	_casca = move_toward(_casca, _quem.guarda, dt * 2.0)
	_nome.size = Vector2(size.x, 34)
	_nome.position = Vector2(0, size.y - 92)
	queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y - 48)
	var l := LARGURA * 0.5
	draw_rect(Rect2(c.x - l - 2, c.y - 4, LARGURA + 4, 8), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(c.x - l * _atras, c.y - 2, LARGURA * _atras, 4), Color(0.86, 0.74, 0.55, 0.7))
	draw_rect(Rect2(c.x - l * _vida, c.y - 2, LARGURA * _vida, 4), Color(0.62, 0.10, 0.06))
	if _casca > 0.01:
		draw_rect(Rect2(c.x - l * _casca, c.y - 5, LARGURA * _casca, 2), Color(1.0, 0.52, 0.18, 0.95) if is_instance_valid(_quem) and _quem._casca > 0.0 else Color(0.90, 0.86, 0.78, 0.8))
	for s: float in [-1.0, 1.0]:
		var p := c + Vector2(s * (l + 12), 0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -6), p + Vector2(5, 0), p + Vector2(0, 6), p + Vector2(-5, 0)]), Color(0.80, 0.70, 0.52, 0.9))
