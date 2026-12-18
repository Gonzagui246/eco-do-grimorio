# Estado do jogo (autoload "Game"): atributos do Lio, feitiços, habilidades, bestiário, espólios,
# equipamentos, missões, controles, save e o "toonificador" de modelos importados.
extends Node

signal stats_changed
signal toast(text: String)
signal area_changed(nome: String)
signal quest_changed

const SAVE_PATH := "user://eco_grimorio_save.json"
const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

var hp := 40.0
var hp_max := 40.0
var mp := 16.0
var mp_max := 16.0
var gold := 0
var orbs := 0          # orbes vermelhos: compram níveis no painel de feitiços/habilidades
var area := ""
var player: Node3D
var quality := 2       # 0 baixa, 1 média, 2 alta
var shot_mode := false

var spells := {
	"faisca": {"nome": "Faísca", "elemento": "Fogo", "nivel": 1, "max": 5, "custo": 3.0, "dano": 10.0,
		"aprendido": true, "cor": Color(1.0, 0.55, 0.2), "tecla": "1",
		"desc": "Uma brasa que voa reto. Queima espinheiros e acende pedras rúnicas.",
		"niveis": ["Brasa simples", "Brasa maior (+30% dano)", "Explode em área pequena", "Duas brasas", "Brasa do Núcleo: deixa chamas no chão"]},
	"gota": {"nome": "Gota da Lua", "elemento": "Água", "nivel": 0, "max": 5, "custo": 4.0, "dano": 8.0,
		"aprendido": false, "cor": Color(0.35, 0.75, 1.0), "tecla": "2",
		"desc": "Volta com o 2º fragmento do cajado. Apaga chamas, faz plantas crescerem e cura um pouco.",
		"niveis": ["Jato d'água", "Cura 5 de vida ao acertar", "Congela poças", "Onda que empurra", "Chuva curativa"]},
	"raiz": {"nome": "Raiz Viva", "elemento": "Terra", "nivel": 0, "max": 5, "custo": 6.0, "dano": 14.0,
		"aprendido": false, "cor": Color(0.55, 0.85, 0.3), "tecla": "3",
		"desc": "Presente do Ancião Raiz. Ergue pilares e prende criaturas.",
		"niveis": ["Pilar de terra", "Prende por 2 s", "Pilares em linha", "Escudo de casca", "Floresta súbita"]},
	"sopro": {"nome": "Sopro do Vale", "elemento": "Vento", "nivel": 0, "max": 5, "custo": 5.0, "dano": 6.0,
		"aprendido": false, "cor": Color(0.85, 1.0, 0.95), "tecla": "4",
		"desc": "Afasta névoa, gira moinhos e empurra inimigos.",
		"niveis": ["Rajada", "Empurra mais longe", "Tornado pequeno", "Salto com vento", "Furacão"]},
}
var current_spell := "faisca"

var skills := {
	"golpe": {"nome": "Golpe de Cajado", "nivel": 1, "max": 5, "desc": "Combo de 3 golpes (clique esquerdo). Não gasta mana e devolve um pouco.", "custo": [0, 3, 5, 8, 12]},
	"esquiva": {"nome": "Passo Etéreo", "nivel": 1, "max": 3, "desc": "Esquiva rápida (Espaço) com invencibilidade curta.", "custo": [0, 4, 8]},
	"foco": {"nome": "Foco do Grimório", "nivel": 0, "max": 3, "desc": "Cada feitiço que acerta recupera mana.", "custo": [3, 6, 10]},
	"eco": {"nome": "Eco", "nivel": 0, "max": 3, "desc": "O grimório repete o último feitiço de graça a cada 6 lançamentos.", "custo": [5, 9, 14]},
}

const BEASTS := {
	"gosma": {"nome": "Gosma do Musgo", "tipo": "Criatura do bosque", "fraqueza": "Fogo",
		"desc": "Gelatina de seiva que ficou agressiva com a magia derramada por Morvath. Pula e esmaga em área: saia do círculo laranja."},
	"gosma_roxa": {"nome": "Gosma Corrompida", "tipo": "Corrompida", "fraqueza": "Fogo",
		"desc": "Uma gosma que bebeu a seiva roxa da cratera. Mais forte, deixa poças que ferem."},
	"cogumelo": {"nome": "Cogumelo Bufante", "tipo": "Criatura do bosque", "fraqueza": "Fogo",
		"desc": "Dorme entre os cogumelos-luz. Acordado, solta uma nuvem de esporos."},
	"lobo": {"nome": "Lobo Sombrio", "tipo": "Fera", "fraqueza": "Água",
		"desc": "Investe em linha reta e desvia de magias lentas. Ataque quando ele parar."},
}
var bestiary := {}     # id -> abatidos

var loot := {}         # id -> {nome, qtd, desc, tipo}
const ITEMS := {
	"cogumelo_luz": {"nome": "Cogumelo-luz", "tipo": "Ingrediente", "desc": "Brilha no escuro. Mestra Aurélia precisa de 5 para o antídoto."},
	"seiva": {"nome": "Seiva de Gosma", "tipo": "Material", "desc": "Pegajosa. Tico compra por bom preço."},
	"seiva_roxa": {"nome": "Seiva Roxa", "tipo": "Material", "desc": "Fria ao toque. Cheira a tempestade."},
	"flor_azul": {"nome": "Flor-do-orvalho", "tipo": "Ingrediente", "desc": "Recupera mana em poções."},
	"pagina": {"nome": "Página Solta", "tipo": "Relíquia", "desc": "Uma página do Grimório Primordial. O grimório de Lio vibra perto dela."},
	"fragmento": {"nome": "Fragmento do Núcleo", "tipo": "Chave", "desc": "Pedaço do Núcleo do Cajado. Cada um devolve força ao cajado."},
}

var equipment := {
	"cabeca": {"nome": "—", "desc": "Sem chapéu: Morvath o levou."},
	"manto": {"nome": "Túnica gasta", "desc": "Defesa 1."},
	"botas": {"nome": "—", "desc": "Descalço."},
	"cajado": {"nome": "Cajado Partido", "desc": "Núcleo quebrado: 0/3 fragmentos."},
	"reliquia": {"nome": "—", "desc": "Encontre relíquias em segredos e baús."},
	"grimorio": {"nome": "Grimório que Ecoa", "desc": "Guarda cada feitiço lançado. Ainda quase vazio."},
}

var quests := [
	{"id": "acordar", "titulo": "A Noite da Lua Partida", "desc": "Siga Pip para fora da cratera e chegue à vila de Brumafolha.", "feito": false, "principal": true},
	{"id": "estelas", "titulo": "As Pedras que Sussurram", "desc": "Na clareira das estelas, acenda as pedras rúnicas na ordem da charada.", "feito": false, "principal": false},
	{"id": "cogumelos", "titulo": "Luz para o Antídoto", "desc": "Junte cogumelos-luz na clareira a leste (0/5).", "feito": false, "principal": false},
]

var discovered := {}   # áreas descobertas (para o mapa)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	if gpu.contains("intel") or gpu.contains("angle") or OS.get_processor_count() <= 4:
		quality = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot"):
			shot_mode = true
		if a.begins_with("--q="):
			quality = int(a.substr(4))

# ---------------- controles ----------------
func _setup_input() -> void:
	_bind("mover_frente", [KEY_W, KEY_UP])
	_bind("mover_tras", [KEY_S, KEY_DOWN])
	_bind("mover_esq", [KEY_A, KEY_LEFT])
	_bind("mover_dir", [KEY_D, KEY_RIGHT])
	_bind("andar", [KEY_CTRL])
	_bind("esquiva", [KEY_SPACE, KEY_SHIFT])
	_bind("golpe", [], [MOUSE_BUTTON_LEFT])
	_bind("conjurar", [KEY_Q], [MOUSE_BUTTON_RIGHT])
	_bind("interagir", [KEY_E, KEY_F])
	_bind("grimorio", [KEY_TAB, KEY_I])
	_bind("mapa", [KEY_M])
	_bind("pausa", [KEY_ESCAPE])
	_bind("feitico_1", [KEY_1])
	_bind("feitico_2", [KEY_2])
	_bind("feitico_3", [KEY_3])
	_bind("feitico_4", [KEY_4])
	_bind("tela_cheia", [KEY_F11])

func _bind(action: String, keys: Array, mouse: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for m in mouse:
		var mb := InputEventMouseButton.new()
		mb.button_index = m
		InputMap.action_add_event(action, mb)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("tela_cheia"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

# ---------------- atributos ----------------
func damage(v: float) -> void:
	hp = max(0.0, hp - v)
	stats_changed.emit()

func heal(v: float) -> void:
	hp = min(hp_max, hp + v)
	stats_changed.emit()

func use_mana(v: float) -> bool:
	if mp < v:
		toast.emit("Mana insuficiente")
		return false
	mp -= v
	stats_changed.emit()
	return true

func add_mana(v: float) -> void:
	mp = min(mp_max, mp + v)
	stats_changed.emit()

func add_item(id: String, qtd := 1) -> void:
	var it: Dictionary = ITEMS.get(id, {"nome": id, "tipo": "?", "desc": ""})
	if not loot.has(id):
		loot[id] = {"nome": it.nome, "tipo": it.tipo, "desc": it.desc, "qtd": 0}
	loot[id].qtd += qtd
	toast.emit("+%d %s" % [qtd, it.nome])
	if id == "cogumelo_luz":
		var q := quest("cogumelos")
		var n: int = loot[id].qtd
		q.desc = "Junte cogumelos-luz na clareira a leste (%d/5)." % min(n, 5)
		if n >= 5 and not q.feito:
			q.feito = true
			toast.emit("Missão cumprida: Luz para o Antídoto")
		quest_changed.emit()
	stats_changed.emit()

func kill(id: String) -> void:
	var first := not bestiary.has(id)
	bestiary[id] = bestiary.get(id, 0) + 1
	if first:
		toast.emit("Bestiário: %s" % BEASTS[id].nome)

func quest(id: String) -> Dictionary:
	for q in quests:
		if q.id == id:
			return q
	return {}

func complete(id: String) -> void:
	var q := quest(id)
	if q and not q.feito:
		q.feito = true
		toast.emit("Missão cumprida: %s" % q.titulo)
		quest_changed.emit()

func set_area(nome: String) -> void:
	if nome == area:
		return
	area = nome
	discovered[nome] = true
	area_changed.emit(nome)

func upgrade_spell(id: String) -> bool:
	var s: Dictionary = spells[id]
	var cost: int = 2 + s.nivel * 2
	if not s.aprendido or s.nivel >= s.max or orbs < cost:
		return false
	orbs -= cost
	s.nivel += 1
	s.dano *= 1.3
	stats_changed.emit()
	return true

func upgrade_skill(id: String) -> bool:
	var s: Dictionary = skills[id]
	if s.nivel >= s.max:
		return false
	var cost: int = s.custo[s.nivel]
	if orbs < cost:
		return false
	orbs -= cost
	s.nivel += 1
	stats_changed.emit()
	return true

# ---------------- save ----------------
func save_game() -> void:
	var d := {"hp": hp, "hp_max": hp_max, "mp": mp, "mp_max": mp_max, "gold": gold, "orbs": orbs,
		"spells": spells, "skills": skills, "bestiary": bestiary, "loot": loot, "quests": quests,
		"discovered": discovered, "pos": [player.global_position.x, player.global_position.y, player.global_position.z] if player else []}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	toast.emit("Jogo salvo")

# ---------------- materiais toon ----------------
var _mat_cache := {}
var _toon2: Shader

func toon_double() -> Shader:
	if _toon2 == null:
		_toon2 = Shader.new()
		_toon2.code = TOON.code.replace("cull_back", "cull_disabled")
	return _toon2

func toonify(root: Node, outline_w := 0.0, wind_names := true) -> void:
	for mi in _meshes(root):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			mi.set_surface_override_material(i, toon_from(src, outline_w, wind_names))

func toon_from(src: Material, outline_w := 0.0, wind_names := true) -> Material:
	var nm := src.resource_name if src else "x"
	var key := "%s|%s|%s" % [nm, outline_w, wind_names]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = toon_double() if (nm.begins_with("Flor") or nm == "FolhaFeto" or nm.begins_with("Grama")) else TOON
	var col := Color.WHITE
	var em := Color.BLACK
	var ee := 0.0
	if src is BaseMaterial3D:
		col = src.albedo_color
		if src.emission_enabled:
			em = src.emission
			ee = src.emission_energy_multiplier
	m.set_shader_parameter("albedo", col)
	m.set_shader_parameter("emission_color", em)
	m.set_shader_parameter("emission_energy", ee * 1.6)
	var wind := 0.0
	if wind_names and nm.begins_with("Folha"):
		wind = 1.0
		m.set_shader_parameter("translucent", 1.0)
		m.set_shader_parameter("rim_strength", 0.45)
	m.set_shader_parameter("wind", wind)
	if nm.begins_with("Folha") or nm.begins_with("Flor"):
		m.render_priority = 0
	if outline_w > 0.0 and ee < 0.5:
		var o := ShaderMaterial.new()
		o.shader = OUTLINE
		o.set_shader_parameter("width", outline_w)
		o.set_shader_parameter("wind", wind)
		var dark := col.darkened(0.78)
		dark = dark.lerp(Color(0.12, 0.06, 0.14), 0.5)
		o.set_shader_parameter("color", dark)
		m.next_pass = o
	_mat_cache[key] = m
	return m

func _meshes(n: Node, out: Array = []) -> Array:
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		_meshes(c, out)
	return out
