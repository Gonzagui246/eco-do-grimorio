# HUD discreto: vida/mana, orbes, barra de feitiços, minimapa, nome da área, avisos, falas e "E — interagir".
extends CanvasLayer

var bars: Control
var spellbar: HBoxContainer
var area_lbl: Label
var toasts: VBoxContainer
var prompt_lbl: Label
var dlg: PanelContainer
var dlg_lbl: Label
var dlg_t := 0.0
var mini: Control
var mira: Control
var _recarregando := false
var _mini_t := 0.0
var _mira_modo := -1      # 0 escondida, 1 ponto, 2 mirando, 3 sobre inimigo
var slots := []           # [Control, MagiaData]

func _ready() -> void:
	layer = 5
	var root := Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	# vida e mana
	bars = Control.new(); bars.position = Vector2(22, 20); bars.size = Vector2(330, 74)
	bars.draw.connect(_draw_bars); root.add_child(bars)
	# barra de feitiços
	spellbar = HBoxContainer.new()
	spellbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	spellbar.position = Vector2(-216, -116); spellbar.add_theme_constant_override("separation", 10)
	root.add_child(spellbar)
	# nome da área
	area_lbl = UIStyle.label("", 26, UIStyle.INK)
	area_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP); area_lbl.position = Vector2(-300, 28); area_lbl.size = Vector2(600, 40)
	area_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; area_lbl.modulate.a = 0.0
	root.add_child(area_lbl)
	# avisos
	toasts = VBoxContainer.new(); toasts.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toasts.position = Vector2(-330, 230); toasts.size = Vector2(310, 200); toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	root.add_child(toasts)
	# prompt
	prompt_lbl = UIStyle.label("", 18)
	prompt_lbl.set_anchors_preset(Control.PRESET_CENTER); prompt_lbl.position = Vector2(-200, 90); prompt_lbl.size = Vector2(400, 30)
	prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(prompt_lbl)
	# fala
	dlg = PanelContainer.new(); dlg.add_theme_stylebox_override("panel", UIStyle.box(Color(0.12, 0.08, 0.07, 0.88), UIStyle.GOLD, 2, 14, 6))
	dlg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); dlg.position = Vector2(-380, -210); dlg.custom_minimum_size = Vector2(760, 0)
	dlg_lbl = UIStyle.label("", 18); dlg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dlg_lbl.custom_minimum_size = Vector2(730, 0)
	dlg.add_child(dlg_lbl); dlg.visible = false
	root.add_child(dlg)
	# minimapa
	mini = Control.new(); mini.set_anchors_preset(Control.PRESET_TOP_RIGHT); mini.position = Vector2(-196, 18); mini.size = Vector2(176, 176)
	mini.draw.connect(_draw_mini); root.add_child(mini)
	# dicas de controle (pequenas, canto)
	var tip := UIStyle.label("WASD mover · Ctrl andar · Espaço pular · Shift esquivar · Botão direito mirar · Botão esquerdo magia · Q explosão · E interagir · Tab Grimório", 12, UIStyle.INK_DIM)
	tip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); tip.position = Vector2(18, -28)
	root.add_child(tip)
	# mira no centro
	mira = Control.new(); mira.set_anchors_preset(Control.PRESET_CENTER); mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.draw.connect(_draw_mira); root.add_child(mira)
	Game.vida.mudou.connect(func(_a, _b): bars.queue_redraw())
	Game.mana.mudou.connect(func(_a, _b): bars.queue_redraw())
	Game.stats_changed.connect(_refresh)
	Game.toast.connect(_toast)
	Game.area_changed.connect(_area)
	_refresh()

func _refresh() -> void:
	bars.queue_redraw()
	for c in spellbar.get_children():
		c.queue_free()
	slots.clear()
	for i in Game.ORDEM_MAGIAS.size():
		var id: String = Game.ORDEM_MAGIAS[i]
		var s: MagiaData = Game.spells[id]
		var slot := Control.new(); slot.custom_minimum_size = Vector2(64, 78)
		var tecla := "Q" if s.tipo == MagiaData.Tipo.AREA else str(i + 1)
		slot.draw.connect(_draw_slot.bind(slot, s, id == Game.current_spell, tecla))
		spellbar.add_child(slot)
		slots.append([slot, s])

func _draw_bars() -> void:
	var b := bars
	# medalhão do grimório
	b.draw_circle(Vector2(34, 36), 34, Color(0.12, 0.07, 0.06, 0.9))
	b.draw_arc(Vector2(34, 36), 33, 0, TAU, 48, UIStyle.GOLD, 3, true)
	b.draw_arc(Vector2(34, 36), 26, -PI / 2, -PI / 2 + TAU * Game.mp / Game.mp_max, 40, Color(0.35, 0.7, 1.0), 4, true)
	b.draw_string(ThemeDB.fallback_font, Vector2(16, 44), "%d" % Game.orbs, HORIZONTAL_ALIGNMENT_CENTER, 36, 20, Color(1, 0.45, 0.35))
	# barras
	_bar(b, Vector2(76, 16), 240, 16, Game.hp / Game.hp_max, Color(0.92, 0.25, 0.28), Color(1, 0.55, 0.45))
	_bar(b, Vector2(76, 42), 190, 11, Game.mp / Game.mp_max, Color(0.25, 0.55, 1.0), Color(0.55, 0.85, 1.0))
	b.draw_string(ThemeDB.fallback_font, Vector2(80, 29), "%d / %d" % [Game.hp, Game.hp_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.9))
	b.draw_string(ThemeDB.fallback_font, Vector2(80, 53), "%d / %d" % [Game.mp, Game.mp_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.9))

func _bar(c: Control, p: Vector2, w: float, h: float, k: float, col: Color, hi: Color) -> void:
	c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0.1, 0.06, 0.05, 0.9))
	c.draw_rect(Rect2(p - Vector2(3, 3), Vector2(w + 6, h + 6)), UIStyle.GOLD_DIM, false, 2)
	c.draw_rect(Rect2(p, Vector2(w * clampf(k, 0, 1), h)), col)
	c.draw_rect(Rect2(p, Vector2(w * clampf(k, 0, 1), h * 0.4)), hi)

func _draw_slot(slot: Control, s: MagiaData, sel: bool, tecla: String) -> void:
	var c := Vector2(32, 32)
	slot.draw_circle(c, 30, Color(0.12, 0.07, 0.06, 0.88))
	if s.aprendido:
		# o brilho do ícone cresce com a força da magia
		slot.draw_circle(c, 22, s.cor.darkened(0.45 * (1.0 - s.potencia_atual()) + 0.15))
		slot.draw_circle(c - Vector2(4, 5), 5.0 + 6.0 * s.potencia_atual(), s.cor.lightened(0.45))
		var f: float = Game.player.conjurador.falta(s) if Game.player else 0.0
		if f > 0.02:   # recarga: fatia escura que vai sumindo
			var pts := PackedVector2Array([c])
			for k in 25:
				pts.append(c + Vector2.from_angle(-PI / 2 - TAU * f * k / 24.0) * 22)
			slot.draw_colored_polygon(pts, Color(0.05, 0.03, 0.05, 0.75))
		slot.draw_string_outline(ThemeDB.fallback_font, Vector2(-10, 78), s.nome_curto, HORIZONTAL_ALIGNMENT_CENTER, 84, 14, 5, UIStyle.WOOD2)
		slot.draw_string(ThemeDB.fallback_font, Vector2(-10, 78), s.nome_curto, HORIZONTAL_ALIGNMENT_CENTER, 84, 14, UIStyle.INK)
	else:
		slot.draw_circle(c, 22, Color(0.25, 0.22, 0.22))
		slot.draw_string(ThemeDB.fallback_font, Vector2(16, 39), "?", HORIZONTAL_ALIGNMENT_CENTER, 32, 20, UIStyle.INK_DIM)
	slot.draw_arc(c, 30, 0, TAU, 40, UIStyle.GOLD if sel else UIStyle.GOLD_DIM, 4 if sel else 2, true)
	slot.draw_string_outline(ThemeDB.fallback_font, Vector2(0, 14), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, UIStyle.WOOD2)
	slot.draw_string(ThemeDB.fallback_font, Vector2(0, 14), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIStyle.INK)

# ponto discreto; ao mirar abre quatro traços, que ficam vermelhos sobre um inimigo
func _draw_mira() -> void:
	if _mira_modo <= 0:
		return
	var cor := [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.9), Color(1, 0.35, 0.3, 1)][_mira_modo] as Color
	if _mira_modo >= 2:
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			mira.draw_line(d * 7, d * 14, Color(0, 0, 0, 0.5), 4.0)
			mira.draw_line(d * 7, d * 14, cor, 2.0)
	mira.draw_circle(Vector2.ZERO, 3.0, Color(0, 0, 0, 0.4))
	mira.draw_circle(Vector2.ZERO, 2.0, cor)

func _draw_mini() -> void:
	var w: Node3D = get_parent().world
	if not w or not w.map_img or not Game.player:
		return
	if not mini.has_meta("tex"):
		mini.set_meta("tex", ImageTexture.create_from_image(w.map_img))
	var tex: Texture2D = mini.get_meta("tex")
	var p: Vector3 = Game.player.global_position
	var c := Vector2(88, 88)
	var zoom := 1.6
	var src := Rect2(Vector2(p.x + 120, p.z + 120) - Vector2(55, 55), Vector2(110, 110))
	mini.draw_circle(c, 88, Color(0.1, 0.06, 0.05, 0.9))
	# recorte redondo: polígono com a textura do mapa
	var pts := PackedVector2Array(); var uvs := PackedVector2Array()
	for k in 48:
		var u := Vector2.from_angle(TAU * k / 48.0)
		pts.append(c + u * 86)
		uvs.append((src.get_center() + u * 55) / tex.get_size())
	mini.draw_polygon(pts, PackedColorArray([Color(1, 1, 1, 0.92)]), uvs, tex)
	mini.draw_arc(c, 87, 0, TAU, 64, UIStyle.GOLD, 4, true)
	var yaw: float = Game.player.holder.rotation.y
	var f := Vector2(-sin(yaw), -cos(yaw))
	var r := Vector2(f.y, -f.x)
	mini.draw_colored_polygon(PackedVector2Array([c + f * 10, c - f * 6 + r * 6, c - f * 6 - r * 6]), Color(1, 0.9, 0.5))
	# Pip/objetivo: portão de Brumafolha
	var goal := Vector2(0, -90) - Vector2(p.x, p.z)
	var gp := c + goal * zoom
	if goal.length() * zoom > 80:
		gp = c + goal.normalized() * 80
	mini.draw_circle(gp, 5, Color(0.5, 0.85, 1.0))
	mini.draw_string(ThemeDB.fallback_font, Vector2(82, 14), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UIStyle.GOLD)

func _process(dt: float) -> void:
	# redesenhar o HUD todo quadro custava 1/3 do tempo neste PC: minimapa 8x por segundo, mira só quando muda
	_mini_t -= dt
	if _mini_t <= 0.0:
		_mini_t = 0.125
		mini.queue_redraw()
	var m := 0
	if Game.player and Game.player.state != "dead":
		m = 1
		if Game.player.mirando:
			var a = Game.player.camera.mira().alvo
			m = 3 if a and a.is_in_group("inimigo") else 2
	if m != _mira_modo:
		_mira_modo = m
		mira.queue_redraw()
	if Game.player and not Game.player.conjurador.recargas.is_empty():
		_recarregando = true
	if _recarregando:
		_recarregando = not Game.player.conjurador.recargas.is_empty()
		for s in slots:
			s[0].queue_redraw()
	if dlg.visible:
		dlg_t -= dt
		if dlg_t <= 0.0:
			dlg.visible = false

func say(t: String) -> void:
	dlg_lbl.text = t
	dlg.visible = true
	dlg_t = 6.0 + t.length() * 0.03

func prompt(t: String) -> void:
	prompt_lbl.text = ("E — " + t) if t != "" else ""

func _toast(t: String) -> void:
	var p := PanelContainer.new()
	var sb := UIStyle.box(Color(0.12, 0.08, 0.07, 0.85), UIStyle.GOLD_DIM, 1, 10, 0); sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(UIStyle.label(t, 15))
	toasts.add_child(p)
	var tw := create_tween(); tw.tween_interval(3.0); tw.tween_property(p, "modulate:a", 0.0, 0.6); tw.tween_callback(p.queue_free)

func _area(n: String) -> void:
	area_lbl.text = n
	var tw := create_tween()
	tw.tween_property(area_lbl, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.5)
	tw.tween_property(area_lbl, "modulate:a", 0.0, 1.2)
