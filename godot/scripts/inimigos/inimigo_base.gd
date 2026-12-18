# Base de todos os inimigos: vida, postura (atordoamento), reações a golpes, voo, queda, parede e morte.
# Um tipo novo estende este script e sobrescreve _montar, _atacar, _animar, _defende e _ao_morrer.
# Estados: idle, chase, ataque, hurt, ar, caido, tonto, pego (na finalização), dead.
class_name InimigoBase
extends CharacterBody3D

signal morreu(inimigo: InimigoBase)

@export var dados: InimigoData

var world: Node3D
var cerebro := CerebroInimigo.new()
var state := "idle"
var t := 0.0              # tempo no estado atual
var cool := 1.0
var knock := Vector3.ZERO
var home := Vector3.ZERO
var rumo := Vector3.ZERO  # vetor no chão até o jogador
var dist := 999.0
var vida: Atributo
var postura := 0.0        # o que falta para ficar tonto
var desperto := false     # já sabe onde o Lio está (ondas)
var fonte := ""           # o que deu o último golpe: decide o prêmio
var _postura_t := 0.0
var _flutua := 0.0
var _bateu := false       # uma batida de parede por empurrão
var _sentido := 1.0
var _barra: MeshInstance3D
var _barra_p: MeshInstance3D
var _barra_t := 0.0
var _estrelas: Label3D

func setup(d: InimigoData, pos: Vector3, w: Node3D) -> void:
	dados = d; home = pos; position = pos; world = w

func _ready() -> void:
	add_to_group("inimigo")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	vida = Atributo.new(); add_child(vida); vida.iniciar(dados.vida)
	vida.esgotou.connect(_morrer)
	postura = dados.postura
	_sentido = 1.0 if randf() < 0.5 else -1.0
	cool = randf_range(0.4, 1.4)
	_montar()
	_criar_barras()

# ---------- para sobrescrever ----------
func _montar() -> void: pass
func _atacar(_dt: float) -> void: pass                       # chamado enquanto state == "ataque"
func _animar(_dt: float, _vel: Vector3) -> void: pass
func _ao_morrer() -> void: pass
func _piscar() -> void: pass
func _defende(_i: Impacto) -> bool: return false             # true = o golpe foi barrado
func _firme() -> bool: return false                          # true = termina o ataque mesmo apanhando
func _bateu_na_parede() -> void: pass

# ---------- máquina de estados ----------
func mudar(s: String) -> void:
	state = s; t = 0.0

func fim_ataque() -> void:
	cool = dados.recarga * randf_range(0.8, 1.3)
	mudar("chase")

func _physics_process(dt: float) -> void:
	if Game.shot_mode or Game.cena or state == "dead" or state == "pego":
		return
	t += dt
	cool = maxf(0.0, cool - dt)
	_sentir()
	_postura_t -= dt
	if _postura_t <= 0.0 and state != "tonto":
		postura = minf(dados.postura, postura + dt * dados.postura * 0.25)
	var vel := Vector3.ZERO
	var gravidade := 20.0
	match state:
		"idle":
			if desperto or _percebe():
				mudar("chase")
		"chase":
			var o := cerebro.decidir(_percepcao())
			if o.acao == "atacar" and Fichas.pegar(self, dados.papel):
				mudar("ataque")
			elif o.acao == "mover":
				vel = o.dir * o.vel * dados.velocidade
		"ataque":
			_atacar(dt)
		"hurt":
			if t > dados.tempo_reacao:
				mudar("chase")
		"ar":
			_flutua -= dt
			if _flutua > 0.0: gravidade = 4.0
			if is_on_floor() and t > 0.12:
				_cair()
		"caido":
			if t > 1.0:
				mudar("chase")
		"tonto":
			if t > dados.tempo_tonto:
				postura = dados.postura
				mudar("chase")
	if state == "dead":
		return
	_animar(dt, vel)
	_mostrar_barras(dt)
	knock = knock.lerp(Vector3.ZERO, minf(1.0, dt * (1.5 if state == "ar" else 5.0)))
	velocity.x = vel.x + knock.x; velocity.z = vel.z + knock.z
	velocity.y = -1.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - gravidade * dt
	move_and_slide()
	_conferir_batidas()
	if global_position.y < -30.0:
		global_position = home

func _percepcao() -> Dictionary:
	return {"papel": dados.papel, "dist": dist - dados.corpo, "rumo": rumo, "pronto": cool <= 0.0, "ficha_livre": Fichas.livre(dados.papel),
		"alcance_ataque": dados.alcance_ataque, "distancia_cerco": dados.distancia_cerco, "ve_jogador": _ve_jogador() if dados.papel == "longe" else true,
		"vida": vida.fracao(), "postura": postura / dados.postura, "sentido": _sentido, "estado_jogador": Game.player.state if Game.player else ""}

func _sentir() -> void:
	var pl: Node3D = Game.player
	if pl and pl.state != "dead":
		rumo = pl.global_position - global_position; rumo.y = 0; dist = rumo.length()
	else:
		rumo = Vector3.ZERO; dist = 999.0

func _percebe() -> bool:
	return dist < dados.alcance_perto or (dist < dados.alcance_visao and _ve_jogador())

func _ve_jogador() -> bool:
	if Game.player == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.1, 0), Game.player.global_position + Vector3(0, 1.3, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

# ---------- apanhar ----------
func receber(i: Impacto) -> void:
	if state == "dead" or state == "pego":
		return
	desperto = true
	_barra_t = 4.0; _postura_t = 2.5
	if _defende(i):
		_baixar_postura(i.postura * 0.4)
		return
	fonte = i.fonte
	var p := global_position - i.de; p.y = 0
	p = p.normalized() if p.length() > 0.05 else Vector3.FORWARD
	var tonto := state == "tonto"
	Som.em(self, "golpe_pesado" if i.reacao != Impacto.Reacao.LEVE else "golpe_leve", global_position, -5.0)
	_piscar()
	vida.tirar(i.dano * (1.5 if tonto else 1.0))
	if state == "dead":
		return
	_baixar_postura(i.postura)
	if state == "tonto" or dados.pesado:
		return
	if state == "ar":
		_reagir_no_ar(i, p)
		return
	knock = p * i.empurrao
	_bateu = false
	match i.reacao:
		Impacto.Reacao.LANCA: _lancar(9.0)
		Impacto.Reacao.DERRUBA, Impacto.Reacao.CRAVA: _lancar(4.5)
		Impacto.Reacao.EMPURRA: mudar("hurt")
		_:
			if not (state == "ataque" and _firme()) and state != "caido":
				mudar("hurt")

func _reagir_no_ar(i: Impacto, p: Vector3) -> void:
	match i.reacao:
		Impacto.Reacao.CRAVA:
			velocity.y = -26.0; _flutua = 0.0; knock = Vector3.ZERO
		Impacto.Reacao.EMPURRA, Impacto.Reacao.DERRUBA:
			knock = p * i.empurrao; _bateu = false
		_:                          # cada golpe no ar segura o inimigo mais um pouco
			velocity.y = 2.4; _flutua = 0.35; knock = Vector3.ZERO

func _baixar_postura(v: float) -> void:
	if state == "tonto":
		return
	postura -= v
	if postura <= 0.0 and state != "ar":      # no ar, fica tonto quando cair
		_atordoar()

func _atordoar() -> void:
	postura = 0.0
	knock = Vector3.ZERO
	mudar("tonto")
	Som.em(self, "tonto", global_position, -3.0)

func _lancar(vy: float) -> void:
	velocity.y = vy
	global_position.y += 0.08
	mudar("ar")

func _cair() -> void:
	_flutua = 0.0
	if postura <= 0.0: _atordoar()
	else: mudar("caido")

# Parede, cristais e outros inimigos também machucam quem foi arremessado.
func _conferir_batidas() -> void:
	var antes := global_position
	global_position = world.conter(global_position, dados.corpo * 0.5)
	var barrado := antes.distance_to(global_position) > 0.02
	var forca := Vector2(knock.x, knock.z).length()
	for k in get_slide_collision_count():
		if get_slide_collision(k).get_collider() is StaticBody3D and absf(get_slide_collision(k).get_normal().y) < 0.5:
			barrado = true
	if state == "ataque" and barrado and not _perto_de_cristal():
		_bateu_na_parede()
	if state == "dead" or forca < 3.0:
		return
	for c in world.perigos:
		if Vector2(global_position.x - c.pos.x, global_position.z - c.pos.z).length() < c.raio + dados.corpo:
			knock = Vector3.ZERO
			Som.em(self, "golpe_pesado", global_position)
			fonte = "ambiente"
			vida.tirar(26.0 if dados.pesado else 999.0)
			if dados.pesado and state != "dead": _atordoar()
			return
	if _bateu or forca < 5.0:
		return
	for k in get_slide_collision_count():
		var o := get_slide_collision(k).get_collider()
		if o is InimigoBase and o.state != "dead" and o.state != "ar":
			_bateu = true
			o.receber(Impacto.novo(5.0, 8.0, global_position, forca * 0.6, Impacto.Reacao.EMPURRA, "ambiente"))
			return
	if barrado:
		_bateu = true
		knock = Vector3.ZERO
		receber(Impacto.novo(6.0, 10.0, global_position, 0.0, Impacto.Reacao.LEVE, "ambiente"))

func _perto_de_cristal() -> bool:
	for c in world.perigos:
		if Vector2(global_position.x - c.pos.x, global_position.z - c.pos.z).length() < c.raio + dados.corpo + 0.1:
			return true
	return false

# ---------- finalização ----------
func pegar() -> void:
	mudar("pego")
	_mostrar_estrelas(false)

func soltar() -> void:
	postura = dados.postura
	mudar("chase")

func sentir_golpe() -> void:
	_piscar()

func finalizar() -> void:
	fonte = "finalizacao"
	vida.tirar(99999.0)

# ---------- morte ----------
func _morrer() -> void:
	mudar("dead")
	collision_layer = 0
	_barra.visible = false; _barra_p.visible = false
	_mostrar_estrelas(false)
	remove_from_group("inimigo")
	Game.kill(dados.id)
	if dados.item != "":
		Game.add_item(dados.item)
	var extra: String = {"finalizacao": "vida", "ar": "mana", "ambiente": "orbes", "devolvida": "orbes", "estouro": "orbes"}.get(fonte, "")
	get_parent().spawn_orbs(global_position + Vector3(0, 0.8, 0), dados.orbes, extra)
	_ao_morrer()
	morreu.emit(self)
	await get_tree().create_timer(1.0, false).timeout
	queue_free()

# ---------- barras e aviso de tonto ----------
func _criar_barras() -> void:
	_barra = _quad(Vector2(1.1, 0.1), Color(0.95, 0.28, 0.26), 0.0)
	_barra_p = _quad(Vector2(1.1, 0.05), Color(1.0, 0.85, 0.4), -0.1)
	_estrelas = Label3D.new()
	_estrelas.text = "E"; _estrelas.font_size = 72; _estrelas.outline_size = 22; _estrelas.pixel_size = 0.007
	_estrelas.modulate = Color(1.0, 0.85, 0.35); _estrelas.outline_modulate = Color(0.1, 0.05, 0.04)
	_estrelas.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _estrelas.no_depth_test = true
	_estrelas.position.y = dados.altura + 0.75; _estrelas.visible = false
	add_child(_estrelas)

func _quad(tam: Vector2, cor: Color, dy: float) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = tam
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = cor; m.no_depth_test = true
	q.material = m; b.mesh = q; b.position.y = dados.altura + 0.4 + dy; b.visible = false
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b

func _mostrar_barras(dt: float) -> void:
	_barra_t -= dt
	var v := _barra_t > 0.0 and not dados.pesado       # o mini-chefe usa a barra grande do HUD
	_barra.visible = v; _barra_p.visible = v and state != "tonto"
	if v:
		(_barra.mesh as QuadMesh).size.x = maxf(0.02, 1.1 * vida.fracao())
		(_barra_p.mesh as QuadMesh).size.x = maxf(0.02, 1.1 * clampf(postura / dados.postura, 0.0, 1.0))
	_mostrar_estrelas(state == "tonto")

func _mostrar_estrelas(sim: bool) -> void:
	_estrelas.visible = sim
	if sim:
		_estrelas.scale = Vector3.ONE * (1.0 + 0.15 * sin(t * 9.0))
