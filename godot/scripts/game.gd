# Estado do jogo (autoload "Game"): atributos do Lio, feitiços, habilidades, bestiário, espólios,
# equipamentos, missões, controles, save e o "toonificador" de modelos importados.
extends Node

signal stats_changed
signal toast(text: String)
signal area_changed(nome: String)
signal quest_changed
signal roupa_mudou
signal magia_aprendida(m: MagiaData)

const SAVE_PATH := "user://eco_grimorio_save.json"
const TOON := preload("res://shaders/toon.gdshader")
const OUTLINE := preload("res://shaders/outline.gdshader")

# Vida e mana são componentes (Atributo); hp/mp são atalhos para o resto do jogo.
var vida := Atributo.new()
var mana := Atributo.new()
var hp: float:
	get: return vida.atual
	set(v): vida.definir(v)
var hp_max: float:
	get: return vida.maximo
var mp: float:
	get: return mana.atual
	set(v): mana.definir(v)
var mp_max: float:
	get: return mana.maximo
var gold := 0
var orbs := 0          # orbes vermelhos: compram níveis no painel de feitiços/habilidades
var area := ""
var player: Node3D
var quality := 2       # 0 baixa, 1 média, 2 alta
var shot_mode := false
var teste := false      # --teste: roda testes/teste_fase1.gd e fecha
var cena := false       # cutscene: inimigos esperam
var vistos := []        # cenas já vistas (não repetem ao morrer)

# Magias: dados em resources/magias. A ordem aqui é a das teclas 1 a 6.
const ORDEM_MAGIAS := ["arcano", "explosao", "faisca", "gota", "raiz", "sopro"]
var spells := {}                    # id -> MagiaData (cópia: nível e aprendizado mudam durante o jogo)
var current_spell := "arcano"       # projétil do R

var skills := {
	"golpe": {"nome": "Lâmina de Luz", "nivel": 1, "max": 5, "desc": "Os golpes de mão (botões esquerdo e direito). Cada nível aumenta o dano em 12%. Acertar devolve mana.", "custo": [0, 3, 5, 8, 12]},
	"esquiva": {"nome": "Passo Etéreo", "nivel": 1, "max": 3, "desc": "Esquiva rápida (Shift) com invencibilidade curta. Cada nível aumenta a invencibilidade.", "custo": [0, 4, 8]},
	"foco": {"nome": "Foco do Grimório", "nivel": 0, "max": 3, "desc": "Cada feitiço que acerta recupera mana.", "custo": [3, 6, 10]},
	"eco": {"nome": "Eco", "nivel": 0, "max": 3, "desc": "O grimório repete o último feitiço de graça a cada 6 lançamentos (4 no nível 2, 2 no nível 3).", "custo": [5, 9, 14]},
}

const BEASTS := {
	"gosma": {"nome": "Gosma do Musgo", "tipo": "Criatura do bosque", "fraqueza": "Combos no ar",
		"desc": "Gelatina de seiva que ficou agressiva com a magia derramada por Morvath. Pula e esmaga em área: saia do círculo laranja."},
	"gosma_roxa": {"nome": "Gosma Corrompida", "tipo": "Corrompida", "fraqueza": "As próprias explosões",
		"desc": "Uma gosma que bebeu a seiva roxa da cratera. Explode ao morrer e fere quem estiver perto, inclusive as outras. A finalização não deixa explodir."},
	"cascudo": {"nome": "Cascudo", "tipo": "Guarda do bosque", "fraqueza": "Golpe pesado",
		"desc": "Casca viva com um escudo de tronco. O escudo barra golpes leves e projéteis pela frente. Um golpe pesado, o giro ou a explosão arrebentam o escudo."},
	"cuspidora": {"nome": "Cuspidora", "tipo": "Planta carnívora", "fraqueza": "A própria semente",
		"desc": "Fica enraizada e cospe sementes de longe. Um golpe na hora certa manda a semente de volta."},
	"bruto": {"nome": "Bruto de Raiz", "tipo": "Filho do Ancião", "fraqueza": "Paredões e cristais",
		"desc": "Golpes leves não o fazem recuar. Quando investe, não consegue parar: deixe que ele bata na pedra."},
}
var bestiary := {}     # id -> abatidos

var loot := {}         # id -> {nome, qtd, desc, tipo}
const ITEMS := {
	"cogumelo_luz": {"nome": "Cogumelo-luz", "tipo": "Ingrediente", "desc": "Brilha no escuro. Mestra Aurélia precisa de 5 para o antídoto."},
	"seiva": {"nome": "Seiva de Gosma", "tipo": "Material", "desc": "Pegajosa. Tico compra por bom preço."},
	"seiva_roxa": {"nome": "Seiva Roxa", "tipo": "Material", "desc": "Fria ao toque. Cheira a tempestade."},
	"flor_azul": {"nome": "Flor-do-orvalho", "tipo": "Ingrediente", "desc": "Recupera mana em poções."},
	"pagina": {"nome": "Página Solta", "tipo": "Relíquia", "desc": "Uma página do Grimório Primordial. O grimório de Lio vibra perto dela."},
	"casca": {"nome": "Casca Viva", "tipo": "Material", "desc": "Ainda se mexe um pouco. Tico vai querer."},
	"petala": {"nome": "Pétala de Cuspidora", "tipo": "Material", "desc": "Macia por fora, cheia de dentes por dentro."},
	"raiz_viva": {"nome": "Raiz do Ancião", "tipo": "Relíquia", "desc": "Pulsa devagar, como um coração. O Ancião Raiz ainda está vivo."},
	"diario_coletor": {"nome": "Diário do Coletor", "tipo": "Documento", "desc": "«Terceiro dia. A vila inteira tosse. Mestra Aurélia pede mais cogumelos-luz. Vi um homem de manto escuro na cratera, com o aprendiz dele nos braços. Ele chorava.»"},
	"pedra_vigia": {"nome": "Inscrição do Vigia", "tipo": "Documento", "desc": "«O Vigia jurou guardar o Grimório com o amigo Morvath. Um dos dois quis ler a última página.» O resto foi raspado com uma lâmina."},
	"fragmento": {"nome": "Fragmento do Núcleo", "tipo": "Chave", "desc": "Pedaço do Núcleo do Cajado. Cada um devolve força ao cajado."},
}

var equipment := {
	"cabeca": {"nome": "—", "desc": "Sem chapéu: Morvath o levou."},
	"manto": {"nome": "Túnica gasta", "desc": "Defesa 1."},
	"botas": {"nome": "—", "desc": "Descalço."},
	"luvas": {"nome": "—", "desc": "Mãos nuas. Os coletores de cogumelos-luz usavam boas luvas."},
	"cajado": {"nome": "—", "desc": "Partiu-se na queda (0/3 fragmentos). Por ora, a magia sai da mão."},
	"reliquia": {"nome": "—", "desc": "Encontre relíquias em segredos e baús."},
	"grimorio": {"nome": "Grimório que Ecoa", "desc": "Guarda cada feitiço lançado. Ainda quase vazio."},
}

# Peças que o Lio está usando. Começa só de túnica: cada peça volta numa fase.
var vestido := {"Chapeu": false, "Casaco": false, "Botas": false, "Luvas": false, "Cajado": false}

var quests := [
	{"id": "acordar", "titulo": "A Noite da Lua Partida", "desc": "Siga Pip para fora da cratera e chegue à vila de Brumafolha.", "feito": false, "principal": true},
	{"id": "vigia", "titulo": "O Altar do Vigia", "desc": "Limpe o pátio das ruínas e toque o altar. Ele abre a saída norte.", "feito": false, "principal": false},
	{"id": "coletor", "titulo": "O Coletor que Não Voltou", "desc": "Uma trilha estreita sai da Encosta das Samambaias. Alguém acampou por lá.", "feito": false, "principal": false},
]

var discovered := {}   # áreas descobertas (para o mapa)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_ligar_autosave()
	var base: JogadorData = load("res://resources/jogador.tres")
	for a in [vida, mana]:
		a.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(a)
	vida.iniciar(base.vida)
	mana.iniciar(base.mana, base.regen_mana, base.atraso_regen)
	for id in ORDEM_MAGIAS:
		spells[id] = load("res://resources/magias/%s.tres" % id).duplicate()
	var gpu := RenderingServer.get_video_adapter_name().to_lower()
	if gpu.contains("intel") or gpu.contains("angle") or OS.get_processor_count() <= 4:
		quality = 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot") or a == "--perfil":
			shot_mode = true
			arquivo = "user://foto_save.json"      # o modo foto também nunca mexe no jogo salvo de verdade
		if a == "--teste":
			teste = true
			arquivo = "user://teste_save.json"     # nunca mexe no jogo salvo de verdade
		if a.begins_with("--save="):      # outro arquivo de save, para testes
			arquivo = a.substr(7)
		if a.begins_with("--q="):
			quality = int(a.substr(4))

# ---------------- controles ----------------
func _setup_input() -> void:
	_bind("mover_frente", [KEY_W, KEY_UP])
	_bind("mover_tras", [KEY_S, KEY_DOWN])
	_bind("mover_esq", [KEY_A, KEY_LEFT])
	_bind("mover_dir", [KEY_D, KEY_RIGHT])
	_bind("andar", [KEY_CTRL])
	_bind("pular", [KEY_SPACE])
	_bind("esquiva", [KEY_SHIFT])
	_bind("leve", [], [MOUSE_BUTTON_LEFT])
	_bind("pesado", [], [MOUSE_BUTTON_RIGHT])
	_bind("magia", [KEY_R])
	_bind("explosao", [KEY_Q])
	_bind("interagir", [KEY_E])
	_bind("grimorio", [KEY_TAB, KEY_I])
	_bind("mapa", [KEY_M])
	_bind("pausa", [KEY_ESCAPE])
	for i in ORDEM_MAGIAS.size():
		_bind("feitico_%d" % (i + 1), [KEY_1 + i])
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
	vida.tirar(v)

func heal(v: float) -> void:
	vida.somar(v)

func use_mana(v: float) -> bool:
	if mana.gastar(v):
		return true
	toast.emit("Mana insuficiente")
	return false

func add_mana(v: float) -> void:
	mana.somar(v)

# ---------------- progressão: magias e roupas voltam ao longo das fases ----------------
func desbloquear(id: String) -> void:
	var m: MagiaData = spells[id]
	if m.aprendido:
		return
	m.aprendido = true
	m.nivel = maxi(m.nivel, 1)
	toast.emit("Nova magia: %s" % m.nome)
	magia_aprendida.emit(m)
	stats_changed.emit()

# Peça -> [espaço no equipamento, nome, descrição]
const PECAS := {"Luvas": ["luvas", "Luvas do Coletor", "Couro costurado com fio de cogumelo-luz. As magias gastam 10% menos mana."]}

func vestir_peca(nome: String) -> void:
	vestido[nome] = true
	_anotar_peca(nome)
	if PECAS.has(nome):
		toast.emit("Equipado: %s" % PECAS[nome][1])
	roupa_mudou.emit()

func _anotar_peca(nome: String) -> void:
	if PECAS.has(nome):
		equipment[PECAS[nome][0]] = {"nome": PECAS[nome][1], "desc": PECAS[nome][2]}

# Mana que a magia gasta de verdade, com o que o Lio está vestindo.
func custo(m: MagiaData) -> float:
	return m.custo * (0.9 if vestido.Luvas else 1.0)

# Mostra no modelo só as peças que o Lio tem.
func vestir(modelo: Node) -> void:
	var v := vestido.duplicate()
	v["SemCasaco"] = not vestido.Casaco
	v["Orb"] = vestido.Cajado
	for nome in v:
		var n := modelo.find_child(nome, true, false)
		if n:
			n.visible = v[nome]

func add_item(id: String, qtd := 1) -> void:
	var it: Dictionary = ITEMS.get(id, {"nome": id, "tipo": "?", "desc": ""})
	if not loot.has(id):
		loot[id] = {"nome": it.nome, "tipo": it.tipo, "desc": it.desc, "qtd": 0}
	loot[id].qtd += qtd
	toast.emit("+%d %s" % [qtd, it.nome])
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
	var s: MagiaData = spells[id]
	var cost := 2 + s.nivel * 2
	if not s.aprendido or s.nivel >= s.nivel_max or orbs < cost:
		return false
	orbs -= cost
	s.nivel += 1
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
# Salva sozinho 2 s depois de algo importante, a cada minuto e ao fechar a janela.
var colhidos := []              # cogumelos já colhidos (índice em Bosque.cog_nodes)
var passo_salvo := 0            # encontros da fase já vencidos
var pos_salva := Vector3.ZERO
var yaw_salvo := 0.0
var arquivo := SAVE_PATH
var _salvar_em := 60.0

func _ligar_autosave() -> void:
	area_changed.connect(func(_n): _marcar())
	quest_changed.connect(_marcar)
	roupa_mudou.connect(_marcar)
	stats_changed.connect(_marcar)

func _marcar() -> void:
	_salvar_em = minf(_salvar_em, 2.0)

func _process(dt: float) -> void:
	if not player or shot_mode or teste or get_tree().paused:
		return
	_salvar_em -= dt
	if _salvar_em <= 0.0:
		save_game(false)

func _notification(o: int) -> void:
	if o == NOTIFICATION_WM_CLOSE_REQUEST and player and not shot_mode and not teste:
		save_game(false)

func tem_save() -> bool:
	return not _ler_save().is_empty()

func _ler_save() -> Dictionary:
	if not FileAccess.file_exists(arquivo):
		return {}
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(arquivo)) != OK:
		return {}
	var d = j.data
	return d if d is Dictionary and d.get("versao", 0) == 2 else {}

# "Novo jogo" guarda o anterior em .bak em vez de apagar.
func guardar_copia() -> void:
	if not FileAccess.file_exists(arquivo): return
	DirAccess.copy_absolute(arquivo, arquivo + ".bak")

func save_game(avisar := true) -> void:
	_salvar_em = 60.0
	if not player or player.state == "dead":      # morto não salva: vale o último ponto bom
		return
	var mg := {}; var hb := {}; var ms := {}; var itens := {}
	for id in spells: mg[id] = {"nivel": spells[id].nivel, "aprendido": spells[id].aprendido}
	for id in skills: hb[id] = skills[id].nivel
	for q in quests: ms[q.id] = {"feito": q.feito, "desc": q.desc}
	for id in loot: itens[id] = loot[id].qtd
	var p := player.global_position
	var d := {"versao": 2, "passo": player.world.roteiro.passo, "vistos": vistos, "hp": hp, "mp": mp, "gold": gold, "orbs": orbs, "magia": current_spell, "magias": mg, "habilidades": hb,
		"missoes": ms, "itens": itens, "bestiario": bestiary, "vestido": vestido, "descobertos": discovered, "colhidos": colhidos,
		"pos": [p.x, p.y, p.z], "yaw": player.camera.yaw}
	# grava ao lado e troca: se faltar luz no meio, o save antigo continua inteiro
	var f := FileAccess.open(arquivo + ".tmp", FileAccess.WRITE)
	if f == null:
		toast.emit("Não foi possível salvar o jogo")
		return
	f.store_string(JSON.stringify(d, "", false))
	f.close()
	if DirAccess.rename_absolute(arquivo + ".tmp", arquivo) != OK:
		toast.emit("Não foi possível salvar o jogo")
	elif avisar:
		toast.emit("Jogo salvo")

# O JSON devolve todo número como decimal, por isso os int().
func carregar() -> bool:
	var d := _ler_save()
	if d.is_empty():
		return false
	gold = int(d.gold); orbs = int(d.orbs)
	for id in d.magias:
		if spells.has(id):
			spells[id].nivel = int(d.magias[id].nivel); spells[id].aprendido = d.magias[id].aprendido
	if spells.has(d.magia):
		current_spell = d.magia
	for id in d.habilidades:
		if skills.has(id): skills[id].nivel = int(d.habilidades[id])
	for id in d.missoes:
		var q := quest(id)
		if q:
			q.feito = d.missoes[id].feito; q.desc = d.missoes[id].desc
	loot.clear()
	for id in d.itens:
		var it: Dictionary = ITEMS.get(id, {"nome": id, "tipo": "?", "desc": ""})
		loot[id] = {"nome": it.nome, "tipo": it.tipo, "desc": it.desc, "qtd": int(d.itens[id])}
	bestiary.clear()
	for id in d.bestiario: bestiary[id] = int(d.bestiario[id])
	discovered = d.descobertos
	colhidos = d.colhidos.map(func(x): return int(x))
	passo_salvo = int(d.passo); vistos = d.vistos
	for nome in d.vestido:
		if vestido.has(nome):
			vestido[nome] = d.vestido[nome]
			if vestido[nome]: _anotar_peca(nome)
	hp = d.hp; mp = d.mp
	pos_salva = Vector3(d.pos[0], d.pos[1] + 0.2, d.pos[2]); yaw_salvo = d.yaw
	roupa_mudou.emit(); quest_changed.emit(); stats_changed.emit()
	return true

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
		mi.mesh = fundir(mesh, outline_w, wind_names)

# Junta as superfícies que só diferem na cor: a cor do material vai para os vértices e sobra uma por tipo
# (comum, folha, dupla face) mais as que brilham. O mago cai de ~25 materiais para poucos desenhos por quadro.
var _fundidas := {}

func fundir(mesh: Mesh, outline_w := 0.0, wind_names := true) -> Mesh:
	var chave := "%d|%s|%s" % [mesh.get_rid().get_id(), outline_w, wind_names]
	if _fundidas.has(chave):
		return _fundidas[chave].nova
	var grupos := {}
	for i in mesh.get_surface_count():
		var src := mesh.surface_get_material(i)
		var nm := src.resource_name if src else "x"
		var brilha: bool = src is BaseMaterial3D and src.emission_enabled
		var dupla := nm.begins_with("Flor") or nm == "FolhaFeto" or nm.begins_with("Grama")
		var k := nm if brilha else "%s|%s" % [dupla, wind_names and nm.begins_with("Folha")]
		if not grupos.has(k):
			grupos[k] = {"src": src, "brilha": brilha, "v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "i": PackedInt32Array(), "b": PackedInt32Array(), "w": PackedFloat32Array()}
		var g: Dictionary = grupos[k]
		var a := mesh.surface_get_arrays(i)
		var base: int = g.v.size()
		var n: int = a[Mesh.ARRAY_VERTEX].size()
		g.v.append_array(a[Mesh.ARRAY_VERTEX]); g.n.append_array(a[Mesh.ARRAY_NORMAL])
		var col := Color.WHITE
		if src is BaseMaterial3D and not brilha:
			col = src.albedo_color
		var cs := PackedColorArray(); cs.resize(n); cs.fill(Color.WHITE)
		if a[Mesh.ARRAY_COLOR] != null:
			cs = a[Mesh.ARRAY_COLOR]
		if not brilha:
			for j in n:
				var c := cs[j]
				cs[j] = Color(sqrt(c.r * col.r), sqrt(c.g * col.g), sqrt(c.b * col.b))
		g.c.append_array(cs)
		for x in a[Mesh.ARRAY_INDEX]:
			g.i.append(base + x)
		if a[Mesh.ARRAY_BONES] != null:
			g.b.append_array(a[Mesh.ARRAY_BONES]); g.w.append_array(a[Mesh.ARRAY_WEIGHTS])
	var nova := ArrayMesh.new()
	for k in grupos:
		var g: Dictionary = grupos[k]
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v; arr[Mesh.ARRAY_NORMAL] = g.n; arr[Mesh.ARRAY_COLOR] = g.c; arr[Mesh.ARRAY_INDEX] = g.i
		if g.b.size() > 0:
			arr[Mesh.ARRAY_BONES] = g.b; arr[Mesh.ARRAY_WEIGHTS] = g.w
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var m := toon_from(g.src, outline_w, wind_names) as ShaderMaterial
		if not g.brilha:
			m = m.duplicate()
			m.set_shader_parameter("albedo", Color.WHITE); m.set_shader_parameter("vcol", 2.0)
			if m.next_pass:
				m.next_pass = m.next_pass.duplicate()
				m.next_pass.set_shader_parameter("color", Color(0.1, 0.055, 0.11))
		nova.surface_set_material(nova.get_surface_count() - 1, m)
	if not mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]:
		nova = _com_lods(nova)
	_fundidas[chave] = {"nova": nova, "original": mesh}   # guarda a original para o id não ser reaproveitado
	return nova

# Refaz as versões simplificadas para longe (LOD), que se perdem ao juntar superfícies.
func _com_lods(m: ArrayMesh) -> ArrayMesh:
	var im := ImporterMesh.new()
	for i in m.get_surface_count():
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(i), [], {}, m.surface_get_material(i))
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()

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
