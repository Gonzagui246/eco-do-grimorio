## Lembrete dos controles, que some sozinho.
extends CanvasLayer


func _ready() -> void:
	var l := Label.new()
	l.text = "WASD andar   ·   Mouse olhar   ·   Shift disparar   ·   Ctrl andar devagar   ·   C agachar   ·   Botão direito foco"
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -64
	l.offset_bottom = -28
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Color(0.82, 0.80, 0.74, 0.85))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	add_child(l)
	var t := create_tween()
	t.tween_interval(11.0)
	t.tween_property(l, "modulate:a", 0.0, 1.6)
	t.tween_callback(queue_free)
