# Fase 1 — Garganta da Cratera. Um caminho só, entre paredões:
# Cratera -> Encosta (com o esconderijo do coletor) -> Ruínas do Vigia -> Clareira do Bruto -> ponte -> portão de Brumafolha.
# Aqui ficam o terreno, os objetos e a lista de encontros. Quem conduz as ondas e as cenas é o Roteiro.
extends "res://scripts/bosque.gd"

const ENCOSTA := Vector2(11, 68)
const TOCA := Vector2(-8, 60)
const CLAREIRA := Vector2(4, 11)
const PORTAO := Vector2(4, -36)
const FOLGA := 1.1            # quanto dá para andar além da borda do caminho

var arena := {}               # {c, r} durante uma luta: ninguém sai do círculo
var portas := {}              # id -> Node3D

# Portas de raiz: id -> [posição, direção do caminho]
const PORTAS := {
	"cratera": [Vector2(3.3, 83), Vector2(4, -16)],
	"encosta": [Vector2(6.3, 76.3), Vector2(8, -14)],
	"toca": [Vector2(0.6, 63.4), Vector2(-12, -5)],
	"ruinas": [Vector2(21.2, 65.2), Vector2(12, -1)],
	"vigia": [Vector2(26.3, 51.5), Vector2(-2, -10)],
	"clareira": [Vector2(8.6, 22.8), Vector2(-6, -8)],
	"ponte": [Vector2(15.4, 4.2), Vector2(2, -6)],
}

# Encontros, na ordem. ondas: lista de grupos [tipo, posição relativa ao centro].
var encontros := [
	{"id": "cratera", "nome": "Cratera da Queda", "c": CRATER, "r": 14.0, "gatilho": 13.0, "entrada": "", "saidas": ["cratera"], "volta": Vector2(2, 92),
		"ondas": [
			{"dica": "Esquerdo, esquerdo, esquerdo: sequência de golpes.   Shift: esquiva.", "mobs": [["gosma", Vector2(3, -10)], ["gosma", Vector2(-4, -9)]]},
			{"dica": "Esquerdo, direito: lança ao ar. Continue batendo enquanto o inimigo flutua.", "mobs": [["gosma", Vector2(8, -6)], ["gosma", Vector2(-8, -5)], ["gosma", Vector2(0, 11)]]}],
		"fim": "As gosmas fugiam de alguma coisa. Pip aponta para a trilha: «Foi por ali que os pedaços do cajado voaram!»"},
	{"id": "encosta", "nome": "Encosta das Samambaias", "c": ENCOSTA, "r": 9.5, "gatilho": 7.5, "entrada": "encosta", "saidas": ["ruinas", "toca"], "volta": Vector2(4.6, 79),
		"ondas": [
			{"dica": "A Cuspidora ataca de longe. Bata na semente para devolver.", "mobs": [["cuspidora", Vector2(6, 5)], ["gosma", Vector2(4, -5)], ["gosma", Vector2(-5, 4)]]},
			{"dica": "O escudo do Cascudo barra golpes leves. Use o botão direito.", "mobs": [["cascudo", Vector2(5, -2)], ["gosma", Vector2(-5, -3)]]}],
		"fim": "As raízes se soltam. À esquerda, uma trilha estreita leva a uma barraca abandonada."},
	{"id": "ruinas", "nome": "Ruínas do Vigia", "c": RUINAS, "r": 12.8, "gatilho": 9.5, "entrada": "ruinas", "saidas": [], "volta": Vector2(18.5, 65.4),
		"cena": [[Vector3(-9, 6.5, 7), Vector3(-3, 4.0, 5), Vector3(8, 1.5, 0), 4.0, "O pátio do Vigia. As raízes roxas beberam a magia do altar e acordaram o que dormia debaixo das pedras."]],
		"ondas": [
			{"dica": "A gosma roxa explode ao morrer. Use isso contra as outras.", "mobs": [["gosma_roxa", Vector2(2, 0)], ["gosma", Vector2(4, 3)], ["gosma", Vector2(4, -4)], ["gosma", Vector2(-2, 8)]]},
			{"mobs": [["cascudo", Vector2(3, 5)], ["cascudo", Vector2(3, -5)], ["cuspidora", Vector2(8, -4)]]},
			{"dica": "Esquerdo, esquerdo, direito: giro que derruba todos em volta.", "mobs": [["cascudo", Vector2(5, 0)], ["gosma_roxa", Vector2(0, 6)], ["gosma", Vector2(-3, 5)], ["gosma", Vector2(2, -6)], ["cuspidora", Vector2(7, 5)]]}],
		"fim": "Silêncio. As runas do altar se acendem, chamando por Lio. A saída norte continua presa pelas raízes."},
	{"id": "bruto", "nome": "Clareira das Raízes", "c": CLAREIRA, "r": 12.0, "gatilho": 8.5, "entrada": "clareira", "saidas": ["ponte"], "volta": Vector2(12.5, 28),
		"cena": [[Vector3(7, 2.0, 8), Vector3(4, 1.4, 3.5), Vector3(0, 2.2, -5), 3.2, "As raízes do Ancião se torcem e tomam forma. O bosque inteiro parece gritar."]],
		"chefe": "bruto",
		"ondas": [
			{"dica": "Faça o Bruto investir contra o paredão ou os cristais. Tonto, ele aceita a finalização: E.", "mobs": [["bruto", Vector2(0, -5)]], "reforco": [["gosma", Vector2(-8, 2)], ["gosma", Vector2(7, 4)]]}],
		"fim": "O Bruto desaba e vira terra. No peito dele brilhava uma lasca do cajado. Lio ouve a própria voz saindo do grimório: «Mestre... por quê?»"},
]

func _init() -> void:
	paths = [
		{"w": 5.0, "pts": [Vector2(0, 96), Vector2(4, 80), Vector2(12, 66), Vector2(24, 65), Vector2(28, 61), Vector2(26, 50), Vector2(23, 40), Vector2(14, 30), Vector2(8, 22), Vector2(4, 11), Vector2(14, 6), Vector2(16, 2), Vector2(14, -12), Vector2(8, -24), PORTAO]},
		{"w": 3.4, "pts": [Vector2(8, 66), Vector2(-4, 61.5), TOCA]},
	]
	clearings = [
		{"c": RUINAS, "r": 13.0, "nome": "Ruínas do Vigia"},
		{"c": CRATER, "r": 15.0, "nome": "Cratera da Queda"},
		{"c": ENCOSTA, "r": 9.0, "nome": "Encosta das Samambaias"},
		{"c": TOCA, "r": 4.5, "nome": "Barraca do Coletor"},
		{"c": CLAREIRA, "r": 12.0, "nome": "Clareira das Raízes"},
		{"c": PORTAO, "r": 9.0, "nome": "Portão de Brumafolha"},
	]
	mata_ate = 30.0
	colide_ate = 1.5
	objetivo = PORTAO

# Paredões: o chão sobe quase reto logo depois da borda do caminho.
func _compute_fields() -> void:
	super()
	for i in H.size():
		if DOPEN[i] > 1.0:
			H[i] += smoothstep(1.0, 4.5, DOPEN[i]) * 7.0 * smoothstep(5.0, 9.0, DSTREAM[i])

func _dopen(x: float, z: float) -> float:
	var fx := clampf(x + HALF, 0.0, N - 1.001); var fz := clampf(z + HALF, 0.0, N - 1.001)
	var i := int(fx); var j := int(fz)
	var k := j * N + i
	return lerpf(lerpf(DOPEN[k], DOPEN[k + 1], fx - i), lerpf(DOPEN[k + N], DOPEN[k + N + 1], fx - i), fz - j)

# Segura qualquer corpo dentro do caminho e, durante a luta, dentro da arena.
func conter(p: Vector3, folga: float) -> Vector3:
	if arena:
		var d := Vector2(p.x, p.z) - arena.c as Vector2
		if d.length() > arena.r - folga:
			d = d.normalized() * (arena.r - folga)
			p.x = arena.c.x + d.x; p.z = arena.c.y + d.y
	var fora := _dopen(p.x, p.z) - (FOLGA - folga)
	if fora > 0.0:
		var g := Vector2(_dopen(p.x + 0.7, p.z) - _dopen(p.x - 0.7, p.z), _dopen(p.x, p.z + 0.7) - _dopen(p.x, p.z - 0.7))
		if g.length() > 0.01:
			g = g.normalized() * fora
			p.x -= g.x; p.z -= g.y
	return p

func renascer() -> void:
	roteiro.ao_renascer()

# ---------------- objetos ----------------
func _props() -> void:
	# cratera
	for i in 8:
		var a := i * TAU / 8.0 + 0.1
		if absf(wrapf(a - 4.9, -PI, PI)) < 0.35:      # deixa a saída livre
			continue
		cristal(Vector2(CRATER.x + cos(a) * 12.0, CRATER.y + sin(a) * 12.0), rng.randf_range(1.1, 1.7))
	for i in 3:
		var a := i * TAU / 3.0 + 0.6
		_single("RaizRoxa", _gp(CRATER.x + cos(a) * 14, CRATER.y + sin(a) * 14, -0.3), a, 1.2)
	_light(_gp(CRATER.x, CRATER.y, 2.5), Color(0.8, 0.55, 1.0), 0.7, 12.0, true)
	_particles(_gp(CRATER.x, CRATER.y, 1.0), Vector3(12, 2, 12), Color(0.85, 0.5, 1.0), 30)
	_single("Fragmento", _gp(CRATER.x - 2.5, CRATER.y - 1.0, -0.1), 0.4, 1.4).rotation = Vector3(0.35, 0.4, 0.2)
	# encosta
	cristal(ENCOSTA + Vector2(8, -5), 1.3)
	cristal(ENCOSTA + Vector2(-7.5, 4), 1.2)
	_single("CogumelosVermelhos", _gp(ENCOSTA.x + 5, ENCOSTA.y + 7.5), 0.0, 1.2)
	_particles(_gp(ENCOSTA.x, ENCOSTA.y, 1.5), Vector3(8, 2, 8), Color(1.0, 0.95, 0.5), 16)
	# barraca do coletor
	_single("Tronco", _gp(TOCA.x - 1.5, TOCA.y - 3.2), 0.3, 0.8, true)
	_single("CogumelosLuz", _gp(TOCA.x - 3.0, TOCA.y + 1.5), 0.6, 1.5)
	_single("CogumelosLuz", _gp(TOCA.x + 0.6, TOCA.y + 3.4), 2.0, 1.1)
	_single("Lampiao", _gp(TOCA.x + 1.4, TOCA.y - 2.4), 2.0, 0.9)
	_light(_gp(TOCA.x - 1, TOCA.y, 2.2), Color(0.45, 0.85, 1.0), 1.4, 8.0, true)
	interactables.append({"pos": _gp(TOCA.x - 2.0, TOCA.y, 0.8), "raio": 3.6, "texto": "Ler o diário do coletor", "acao": _ler_diario, "ativo": true, "id": "diario"})
	_ruinas()
	cristal(RUINAS + Vector2(-9.5, -6.5), 1.2)
	cristal(RUINAS + Vector2(1.5, 10.5), 1.3)
	cristal(RUINAS + Vector2(1.0, -9.5), 1.2)
	# caminho do meio
	_single("Estela", _gp(20.5, 41.5, -0.1), 1.2, 0.9, true)
	interactables.append({"pos": _gp(20.5, 41.5, 1.0), "raio": 2.8, "texto": "Ler a pedra do Vigia", "acao": _ler_pedra, "ativo": true, "id": "pedra"})
	_single("Lampiao", _gp(15.5, 27.5), 2.4, 1.0)
	_light(_gp(15.5, 27.5, 2.6), Color(1, 0.75, 0.4), 1.6, 9.0)
	# clareira do Bruto
	for a in [0.2, 1.9, 2.9, 3.9, 5.2]:
		cristal(CLAREIRA + Vector2(cos(a), sin(a)) * 10.6, 1.5)
	for a in [1.5, 2.4, 3.4, 4.4]:
		_single("RaizRoxa", _gp(CLAREIRA.x + cos(a) * 12.0, CLAREIRA.y + sin(a) * 12.0, -0.3), a, 1.6)
	_light(_gp(CLAREIRA.x, CLAREIRA.y, 4.0), Color(0.85, 0.5, 1.0), 0.8, 14.0, true)
	_particles(_gp(CLAREIRA.x, CLAREIRA.y, 1.5), Vector3(10, 2, 10), Color(0.85, 0.5, 1.0), 24)
	# ponte e portão
	var bp := Vector3(BRIDGE.x, base_h(BRIDGE.y) + 0.05, BRIDGE.y)
	_colisao_ponte(_single("Ponte", bp, atan2(2.0, 14.0), 1.0))
	for s in [-1, 1]:
		_single("Lampiao", _gp(PORTAO.x + s * 3.4, PORTAO.y + 6), PI if s > 0 else 0.0)
		_light(_gp(PORTAO.x + s * 2.8, PORTAO.y + 6, 2.6), Color(1, 0.75, 0.4), 1.8, 10.0, true)
		_single("Cerca", _gp(PORTAO.x + s * 6.5, PORTAO.y + 4), 0.0, 1.0)
	_single("Casa", _gp(PORTAO.x - 6, PORTAO.y - 5, -0.1), 0.5, 1.0, true)
	_single("Casa2", _gp(PORTAO.x + 6.5, PORTAO.y - 4, -0.1), -0.6, 1.0, true)
	for id in PORTAS:
		_porta(id, PORTAS[id][0], PORTAS[id][1])
	abrir("encosta", true); abrir("clareira", true)      # as entradas só fecham quando a luta começa

# Cristal que fere quem é arremessado nele.
func cristal(p: Vector2, s: float) -> void:
	_single("CristaisRoxos", _gp(p.x, p.y, -0.2), rng.randf() * TAU, s)
	_tree_collider(_gp(p.x, p.y, -0.5), 0.45 * s)
	perigos.append({"pos": _gp(p.x, p.y), "raio": 0.75 * s})

func _porta(id: String, p: Vector2, dir: Vector2) -> void:
	var n := Node3D.new()
	n.position = _gp(p.x, p.y, -0.3); n.rotation.y = atan2(dir.x, dir.y)
	add_child(n)
	for k in 5:
		var mi := MeshInstance3D.new(); mi.mesh = pieces["RaizRoxa"]
		mi.position = Vector3((k - 2) * 1.5, 0.0, 0.5 if k % 2 else -0.3)
		mi.rotation.y = k * 1.3; mi.scale = Vector3.ONE * (1.5 if k % 2 else 1.9)
		n.add_child(mi)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(10, 8, 1.4); cs.shape = b; cs.position.y = 3.0
	sb.add_child(cs); n.add_child(sb)
	n.set_meta("aberta", false)
	portas[id] = n

func abrir(id: String, ja := false) -> void: _mover_porta(id, true, ja)
func fechar(id: String, ja := false) -> void: _mover_porta(id, false, ja)

func _mover_porta(id: String, aberta: bool, ja: bool) -> void:
	if id == "" or portas[id].get_meta("aberta") == aberta:
		return
	var n: Node3D = portas[id]
	n.set_meta("aberta", aberta)
	n.find_children("*", "CollisionShape3D", true, false)[0].set_deferred("disabled", aberta)
	var y := _gp(n.position.x, n.position.z, -5.5 if aberta else -0.3).y
	if ja:
		n.position.y = y; n.visible = not aberta
		return
	n.visible = true
	Som.em(self, "porta", n.global_position, 2.0)
	var tw := create_tween()
	tw.tween_property(n, "position:y", y, 0.9 if aberta else 0.35)
	if aberta: tw.tween_callback(func(): n.visible = not n.get_meta("aberta"))

# ---------------- história nos objetos ----------------
func _tocar_altar() -> void:
	if roteiro.lutando or roteiro.passo < 3:
		say.emit("As runas tremem e se apagam. O altar não responde enquanto o pátio não estiver limpo.")
		return
	super()
	abrir("vigia")
	Game.save_game(false)

func _ler_diario() -> void:
	_usar("diario")
	Game.add_item("diario_coletor")
	Game.vestir_peca("Luvas")
	Game.complete("coletor")
	Som.em(self, "aprender", Game.player.global_position)
	say.emit("«Terceiro dia. A vila inteira tosse. Mestra Aurélia pede mais cogumelos-luz. Vi um homem de manto escuro na cratera, com o aprendiz dele nos braços. Ele chorava.» Ao lado do diário há um par de luvas.")

func _ler_pedra() -> void:
	_usar("pedra")
	Game.add_item("pedra_vigia")
	say.emit("«O Vigia jurou guardar o Grimório com o amigo Morvath. Um dos dois quis ler a última página.» O resto foi raspado com uma lâmina.")

func _usar(id: String) -> void:
	for it in interactables:
		if it.get("id", "") == id:
			it.ativo = false

# Põe o mundo como estava no save.
func restaurar() -> void:
	for par in [["altar", Game.spells.explosao.aprendido], ["diario", Game.loot.has("diario_coletor")], ["pedra", Game.loot.has("pedra_vigia")]]:
		if par[1]: _usar(par[0])
	if Game.spells.explosao.aprendido:
		abrir("vigia", true)
