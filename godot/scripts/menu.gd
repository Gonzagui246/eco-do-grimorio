# O Grimório: tudo numa tela cheia, em abas — Feitiços, Habilidades, Equipamento, Espólios, Bestiário, Mapa e Diário.
# Tab/I abre e fecha; M abre direto no mapa; Esc fecha. O jogo pausa enquanto está aberto.
extends CanvasLayer

var world: Node3D
var root: Control
var tabs_box: HBoxContainer
var body: HBoxContainer
var tab := "feiticos"
var sel := ""
var preview: SubViewport
var preview_model: Node3D

const TABS := [["feiticos", "Feitiços"], ["habilidades", "Habilidades"], ["equipamento", "Equipamento"], ["espolios", "Espólios"],
	["bestiario", "Bestiário"], ["mapa", "Mapa"], ["diario", "Diário"]]

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new(); bg.color = Color(0.05, 0.03, 0.04, 0.72); bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIStyle.box(UIStyle.WOOD, UIStyle.GOLD, 3, 18, 16))
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 40; frame.offset_top = 30; frame.offset_right = -40; frame.offset_bottom = -30
	root.add_child(frame)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12)
	frame.add_child(v)
	var top := HBoxContainer.new(); top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var title := UIStyle.label("✦ Grimório que Ecoa", 24, UIStyle.GOLD)
	title.custom_minimum_size = Vector2(250, 0)
	top.add_child(title)
	tabs_box = HBoxContainer.new(); tabs_box.add_theme_constant_override("separation", 6); tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tabs_box)
	for t in TABS:
		var b := UIStyle.button(t[1], 15)
		b.pressed.connect(open.bind(t[0]))
		b.set_meta("id", t[0])
		tabs_box.add_child(b)
	var salvar := UIStyle.button("Salvar", 14)
	salvar.pressed.connect(func(): Game.save_game(); salvar.text = "Salvo ✔"; get_tree().create_timer(1.5).timeout.connect(func(): salvar.text = "Salvar"))
	top.add_child(salvar)
	var close := UIStyle.button("Voltar ao jogo  ✕", 14)
	close.pressed.connect(close_menu)
	top.add_child(close)
	var sep := ColorRect.new(); sep.color = UIStyle.GOLD_DIM; sep.custom_minimum_size = Vector2(0, 2)
	v.add_child(sep)
	body = HBoxContainer.new(); body.size_flags_vertical = Control.SIZE_EXPAND_FILL; body.add_theme_constant_override("separation", 16)
	v.add_child(body)
	var foot := UIStyle.label("", 14, UIStyle.INK_DIM); foot.name = "Foot"
	v.add_child(foot)
	root.visible = false
	Game.stats_changed.connect(func(): if root.visible: _build())

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("grimorio"):
		if root.visible: close_menu()
		else: open(tab)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("mapa"):
		if root.visible and tab == "mapa": close_menu()
		else: open("mapa")
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pausa") and root.visible:
		close_menu()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("pausa"):
		open(tab)
		get_viewport().set_input_as_handled()

func open(t: String) -> void:
	if tab != t:
		sel = ""
	tab = t
	root.visible = true
	get_tree().paused = true
	if not Game.shot_mode:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()

func close_menu() -> void:
	root.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build() -> void:
	for b in tabs_box.get_children():
		var on: bool = b.get_meta("id") == tab
		b.add_theme_stylebox_override("normal", UIStyle.box(Color(0.42, 0.27, 0.14, 0.98) if on else UIStyle.WOOD2, UIStyle.GOLD if on else UIStyle.GOLD_DIM, 2 if on else 1, 10, 0))
		b.add_theme_color_override("font_color", UIStyle.INK if on else UIStyle.INK_DIM)
	for c in body.get_children():
		c.queue_free()
	preview = null
	var foot: Label = root.find_child("Foot", true, false)
	foot.text = "Orbes vermelhos: %d   ·   Ouro: %d   ·   Vida %d/%d   ·   Mana %d/%d   ·   Tab fecha · F11 tela cheia" % [Game.orbs, Game.gold, Game.hp, Game.hp_max, Game.mp, Game.mp_max]
	match tab:
		"feiticos": _list_detail(_spell_items(), _spell_detail)
		"habilidades": _list_detail(_skill_items(), _skill_detail)
		"equipamento": _equip()
		"espolios": _list_detail(_loot_items(), _loot_detail)
		"bestiario": _list_detail(_beast_items(), _beast_detail)
		"mapa": _map()
		"diario": _list_detail(_quest_items(), _quest_detail)

# ---------- moldes ----------
func _panel(minw := 0.0, expand := false) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color(0.1, 0.06, 0.05, 0.7), UIStyle.GOLD_DIM, 1, 14, 0))
	p.custom_minimum_size = Vector2(minw, 0)
	if expand:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(p)
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v

func _list_detail(items: Array, detail: Callable) -> void:
	var l := _panel(330)
	if items.is_empty():
		l.add_child(UIStyle.label("Nada por aqui ainda.", 16, UIStyle.INK_DIM))
	if sel == "" and not items.is_empty():
		sel = items[0][0]
	for it in items:
		var b := UIStyle.button(it[1], 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(300, 44)
		if it[0] == sel:
			b.add_theme_stylebox_override("normal", UIStyle.box(Color(0.42, 0.27, 0.14, 0.98), UIStyle.GOLD, 2, 10, 0))
			b.add_theme_color_override("font_color", UIStyle.INK)
		b.pressed.connect(func(): sel = it[0]; _build())
		l.add_child(b)
	var d := _panel(0, true)
	if sel != "":
		detail.call(d, sel)

func _h(v: VBoxContainer, t: String, size := 26) -> void:
	v.add_child(UIStyle.label(t, size, UIStyle.GOLD))

func _p(v: VBoxContainer, t: String, size := 17, col := UIStyle.INK) -> Label:
	var l := UIStyle.label(t, size, col, false)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(420, 0)
	v.add_child(l)
	return l

func _pips(v: VBoxContainer, n: int, mx: int, c: Color) -> void:
	var cr := Control.new(); cr.custom_minimum_size = Vector2(mx * 30, 26)
	cr.draw.connect(func():
		for i in mx:
			cr.draw_circle(Vector2(13 + i * 30, 13), 11, Color(0.15, 0.1, 0.08))
			cr.draw_arc(Vector2(13 + i * 30, 13), 11, 0, TAU, 24, UIStyle.GOLD_DIM, 2, true)
			if i < n:
				cr.draw_circle(Vector2(13 + i * 30, 13), 8, c))
	v.add_child(cr)

# ---------- feitiços ----------
func _spell_items() -> Array:
	var r := []
	for id in Game.spells:
		var s: MagiaData = Game.spells[id]
		r.append([id, ("%s   ·   nível %d" % [s.nome, s.nivel]) if s.aprendido else ("%s   ·   ???" % s.nome)])
	return r

func _spell_detail(v: VBoxContainer, id: String) -> void:
	var s: MagiaData = Game.spells[id]
	_h(v, s.nome)
	_p(v, "Elemento: %s   ·   %s   ·   Custo %d de mana   ·   Dano %d   ·   Recarga %.1f s" % [s.elemento, "Tecla Q ou %d" % (Game.ORDEM_MAGIAS.find(id) + 1) if s.tipo == MagiaData.Tipo.AREA else "Tecla %d escolhe, R lança" % (Game.ORDEM_MAGIAS.find(id) + 1), roundi(Game.custo(s)), s.dano_atual(), s.recarga], 15, UIStyle.INK_DIM)
	_pips(v, s.nivel, s.nivel_max, s.cor)
	_p(v, s.desc)
	if not s.aprendido:
		_h(v, "Onde encontrar", 18)
		_p(v, s.origem, 16)
		return
	_h(v, "Evolução", 18)
	for i in s.niveis.size():
		_p(v, ("✦ " if i < s.nivel else "· ") + "Nível %d — %s" % [i + 1, s.niveis[i]], 15, UIStyle.INK if i < s.nivel else UIStyle.INK_DIM)
	if s.aprendido:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10)
		if s.nivel < s.nivel_max:
			var b := UIStyle.button("Aprimorar (%d orbes)" % (2 + s.nivel * 2), 16)
			b.disabled = Game.orbs < 2 + s.nivel * 2
			b.pressed.connect(func(): Game.upgrade_spell(id))
			h.add_child(b)
		if s.tipo == MagiaData.Tipo.AREA:
			v.add_child(h)
			return
		var eq := UIStyle.button("Usar este feitiço" if Game.current_spell != id else "Em uso", 16)
		eq.pressed.connect(func(): Game.current_spell = id; Game.stats_changed.emit())
		h.add_child(eq)
		v.add_child(h)

# ---------- habilidades ----------
func _skill_items() -> Array:
	var r := []
	for id in Game.skills:
		r.append([id, "%s   ·   %d/%d" % [Game.skills[id].nome, Game.skills[id].nivel, Game.skills[id].max]])
	return r

func _skill_detail(v: VBoxContainer, id: String) -> void:
	var s: Dictionary = Game.skills[id]
	_h(v, s.nome)
	_pips(v, s.nivel, s.max, Color(1, 0.75, 0.3))
	_p(v, s.desc)
	if s.nivel < s.max:
		var c: int = s.custo[s.nivel]
		var b := UIStyle.button(("Aprender" if s.nivel == 0 else "Aprimorar") + " (%d orbes)" % c, 16)
		b.disabled = Game.orbs < c
		b.pressed.connect(func(): Game.upgrade_skill(id))
		v.add_child(b)
	else:
		_p(v, "Dominada.", 16, UIStyle.GOLD)

# ---------- equipamento (com o mago girando) ----------
func _equip() -> void:
	var pv := PanelContainer.new()
	pv.add_theme_stylebox_override("panel", UIStyle.box(Color(0.1, 0.06, 0.05, 0.7), UIStyle.GOLD_DIM, 1, 14, 0))
	pv.custom_minimum_size = Vector2(420, 0)
	body.add_child(pv)
	var svc := SubViewportContainer.new(); svc.stretch = true
	pv.add_child(svc)
	preview = SubViewport.new(); preview.own_world_3d = true; preview.transparent_bg = true; preview.msaa_3d = Viewport.MSAA_2X
	svc.add_child(preview)
	var holder := Node3D.new(); holder.process_mode = Node.PROCESS_MODE_ALWAYS
	preview.add_child(holder)
	var cam := Camera3D.new(); cam.position = Vector3(0, 1.25, 4.6); cam.fov = 38; cam.rotation.x = -0.06
	holder.add_child(cam)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.6, 0.5, 0); l.light_energy = 1.3
	holder.add_child(l)
	var l2 := OmniLight3D.new(); l2.position = Vector3(-2, 2, 2); l2.light_color = Color(0.5, 0.7, 1.0); l2.light_energy = 1.5; l2.omni_range = 8
	holder.add_child(l2)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.65, 0.6, 0.85); e.ambient_light_energy = 0.7; e.background_mode = Environment.BG_CLEAR_COLOR
	we.environment = e; holder.add_child(we)
	preview_model = load("res://assets/models/mago.glb").instantiate()
	preview_model.scale = Vector3.ONE * 0.62
	holder.add_child(preview_model)
	Game.toonify(preview_model, 0.012)
	Game.vestir(preview_model)
	var ap: AnimationPlayer = preview_model.find_child("AnimationPlayer", true, false)
	if ap:
		ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
		ap.play("idle")
	var d := _panel(0, true)
	_h(d, "Lio, aprendiz de Aurélia")
	_p(d, "Vida %d/%d   ·   Mana %d/%d" % [Game.hp, Game.hp_max, Game.mp, Game.mp_max], 15, UIStyle.INK_DIM)
	var names := {"cabeca": "Cabeça", "manto": "Manto", "botas": "Botas", "luvas": "Luvas", "cajado": "Cajado", "reliquia": "Relíquia", "grimorio": "Grimório"}
	for k in Game.equipment:
		var eq: Dictionary = Game.equipment[k]
		var row := PanelContainer.new()
		var sb := UIStyle.box(UIStyle.WOOD2, UIStyle.GOLD_DIM, 1, 10, 0); sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)
		var hb := VBoxContainer.new()
		hb.add_child(UIStyle.label("%s — %s" % [names[k], eq.nome], 17, UIStyle.INK))
		var dl := UIStyle.label(eq.desc, 14, UIStyle.INK_DIM, false); dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hb.add_child(dl)
		row.add_child(hb)
		d.add_child(row)

func _process(dt: float) -> void:
	if root.visible and preview_model and is_instance_valid(preview_model):
		preview_model.rotation.y += dt * 0.6

# ---------- espólios ----------
func _loot_items() -> Array:
	var r := []
	for id in Game.loot:
		r.append([id, "%s   ×%d" % [Game.loot[id].nome, Game.loot[id].qtd]])
	return r

func _loot_detail(v: VBoxContainer, id: String) -> void:
	var it: Dictionary = Game.loot[id]
	_h(v, it.nome)
	_p(v, it.tipo + "   ·   quantidade %d" % it.qtd, 15, UIStyle.INK_DIM)
	_p(v, it.desc)

# ---------- bestiário ----------
func _beast_items() -> Array:
	var r := []
	for id in Game.BEASTS:
		var n: int = Game.bestiary.get(id, 0)
		r.append([id, ("%s   ·   %d abatidos" % [Game.BEASTS[id].nome, n]) if n > 0 else "???"])
	return r

func _beast_detail(v: VBoxContainer, id: String) -> void:
	var b: Dictionary = Game.BEASTS[id]
	var n: int = Game.bestiary.get(id, 0)
	if n == 0:
		_h(v, "Criatura desconhecida")
		_p(v, "Derrote uma para o grimório registrar.", 16, UIStyle.INK_DIM)
		return
	_h(v, b.nome)
	_p(v, "%s   ·   Fraqueza: %s   ·   Abatidos: %d" % [b.tipo, b.fraqueza, n], 15, UIStyle.INK_DIM)
	_p(v, b.desc)
	_pips(v, mini(n, 10), 10, Color(1, 0.4, 0.35))
	_p(v, "Ao derrotar 10, o grimório revela um segredo desta criatura.", 14, UIStyle.INK_DIM)

# ---------- diário ----------
func _quest_items() -> Array:
	var r := []
	for q in Game.quests:
		r.append([q.id, ("✔ " if q.feito else ("★ " if q.principal else "· ")) + q.titulo])
	return r

func _quest_detail(v: VBoxContainer, id: String) -> void:
	var q := Game.quest(id)
	_h(v, q.titulo)
	_p(v, ("Missão principal" if q.principal else "Missão secundária") + ("   ·   cumprida" if q.feito else ""), 15, UIStyle.INK_DIM)
	_p(v, q.desc)

# ---------- mapa ----------
func _map() -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIStyle.box(Color(0.1, 0.06, 0.05, 0.7), UIStyle.GOLD_DIM, 1, 14, 0))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(p)
	var c := Control.new(); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_child(c)
	var tex := ImageTexture.create_from_image(world.map_img)
	c.draw.connect(func():
		var s: float = minf(c.size.x, c.size.y)
		var o := Vector2((c.size.x - s) * 0.5, (c.size.y - s) * 0.5)
		c.draw_texture_rect(tex, Rect2(o, Vector2(s, s)), false)
		c.draw_rect(Rect2(o, Vector2(s, s)), UIStyle.GOLD, false, 3)
		var k := s / 240.0
		var W := func(x: float, z: float) -> Vector2: return o + Vector2(x + 120, z + 120) * k
		for cl in world.clearings:
			var pos: Vector2 = W.call(cl.c.x, cl.c.y)
			var known: bool = Game.discovered.has(cl.nome)
			c.draw_circle(pos, 6, UIStyle.GOLD if known else Color(0.4, 0.35, 0.3))
			c.draw_string(ThemeDB.fallback_font, pos + Vector2(10, 5), cl.nome if known else "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UIStyle.INK if known else UIStyle.INK_DIM)
		if Game.player:
			var pp: Vector3 = Game.player.global_position
			var pc: Vector2 = W.call(pp.x, pp.z)
			c.draw_circle(pc, 9, Color(1, 0.9, 0.5))
			c.draw_arc(pc, 12, 0, TAU, 24, Color(0.15, 0.08, 0.05), 3, true)
		var g: Vector2 = W.call(world.objetivo.x, world.objetivo.y)
		c.draw_arc(g, 10 + 3 * sin(Time.get_ticks_msec() * 0.005), 0, TAU, 24, Color(0.5, 0.85, 1.0), 3, true)
		c.draw_string(ThemeDB.fallback_font, o + Vector2(12, 26), "Bosque Murmurante — N ↑", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UIStyle.GOLD))
	var side := _panel(300)
	_h(side, "Legenda", 20)
	_p(side, "● dourado: lugar descoberto", 15)
	_p(side, "● amarelo: Lio", 15)
	_p(side, "○ azul: para onde Pip aponta", 15)
	_h(side, "Objetivo", 20)
	var main := Game.quest("acordar")
	_p(side, main.desc, 15)
