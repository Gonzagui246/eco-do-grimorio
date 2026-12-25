## Um achado visto de perto: o jogador o gira com o mouse, com a vela de um lado e a noite do outro.
class_name Exame
extends CanvasLayer

signal fechou

static var aberto: Exame                ## o que está na tela agora

var peca: Node3D
var nome := ""
var perto := 0.5                        ## distância da câmera, em metros
var solto := false                      ## fechado pela história: não espera o jogador
var _eixo := Node3D.new()
var _giro := Vector2.ZERO
var _vai := Vector2(0.35, 0.0)
var _mexeu := false
var _t := 0.0
var _saindo := false
var _palco: SubViewportContainer
var _fundo := ColorRect.new()
var _nome: Label
var _dica: Label


## `inicio` é a posição em que a peça aparece, em graus.
static func abrir(pai: Node, coisa: Node3D, titulo: String, distancia: float, inicio := Vector3.ZERO) -> Exame:
	var e := Exame.new()
	e.peca = coisa
	e.nome = titulo
	e.perto = distancia
	coisa.rotation_degrees = inicio
	pai.add_child(e)
	aberto = e
	return e


func _ready() -> void:
	layer = 4                               # por baixo das legendas: ele pensa alto enquanto olha
	_fundo.color = Color(0.008, 0.008, 0.012, 0.0)
	_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fundo)
	_palco = SubViewportContainer.new()
	_palco.stretch = true
	_palco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.modulate.a = 0.0
	add_child(_palco)
	var v := SubViewport.new()
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_palco.add_child(v)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.40, 0.48, 0.65)
	amb.environment.ambient_light_energy = 0.45
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	v.add_child(amb)
	for l: Array in [[Vector3(0.75, 0.45, 0.85), Color(1.0, 0.66, 0.36), 2.4], [Vector3(-0.9, 0.6, -0.35), Color(0.45, 0.62, 1.0), 2.2], [Vector3(-0.3, -0.5, 0.9), Color(1.0, 0.72, 0.45), 0.35]]:
		var o := OmniLight3D.new()
		o.position = l[0] * perto * 1.6
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = perto * 6.0
		v.add_child(o)
	var cam := Camera3D.new()
	cam.fov = 32
	cam.near = 0.02
	v.add_child(cam)
	cam.position = Vector3(0, 0, perto)
	v.add_child(_eixo)
	_eixo.add_child(peca)
	_nome = _letra(40, "500-normal", Interface.CLARO)
	_nome.text = nome
	_nome.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_nome.offset_top = 54
	_dica = _letra(21, "400-normal", Color(Interface.CLARO, 0.72))
	_dica.text = "Arraste para girar" if Interface.toque else "Mova o mouse para girar          E  continuar"
	_dica.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_dica.offset_top = 108
	var t := create_tween().set_parallel()
	t.tween_property(_fundo, "color:a", 0.86, 0.5)
	t.tween_property(_palco, "modulate:a", 1.0, 0.5)
	for l: Label in [_nome, _dica]:
		l.modulate.a = 0.0
		t.tween_property(l, "modulate:a", 1.0, 0.6)


func _letra(tam: int, fonte: String, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load(Interface.FONTE % fonte))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _input(e: InputEvent) -> void:
	if _saindo:
		return
	if e is InputEventMouseMotion:
		_mexeu = true
		_vai = e.relative * 0.22
	elif e.is_action_pressed("interagir") or e.is_action_pressed("golpe"):
		avancar()
	elif not e is InputEventKey:
		return
	get_viewport().set_input_as_handled()


func avancar() -> void:
	if _t > 0.7 and not solto:
		fechar()


func fechar() -> void:
	if _saindo:
		return
	_saindo = true
	var t := create_tween().set_parallel()
	for c: CanvasItem in get_children():
		t.tween_property(c, "modulate:a", 0.0, 0.3)
	await t.finished
	if aberto == self:
		aberto = null
	fechou.emit()
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	var j := Input.get_vector("olhar_esq", "olhar_dir", "olhar_cima", "olhar_baixo")
	if j.length() > 0.1:
		_mexeu = true
		_vai = j * 2.4
	_giro += _vai * dt * 60.0
	_vai = _vai.lerp(Vector2.ZERO if _mexeu else Vector2(0.35, 0.0), 1.0 - exp(-7.0 * dt))
	_giro.y = clampf(_giro.y, -75.0, 75.0)
	_eixo.rotation_degrees = Vector3(_giro.y, _giro.x, 0.0)
