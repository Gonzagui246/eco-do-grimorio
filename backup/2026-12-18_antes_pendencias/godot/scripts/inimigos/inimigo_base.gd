# Base de todos os inimigos: vida, percepção, perseguição, reação a dano e morte, com dados em InimigoData.
# Um tipo novo estende este script e sobrescreve _montar, _atacar, _animar e _ao_morrer.
# Estados: idle (parado ou patrulhando) -> chase -> ataque -> chase; hurt e dead interrompem.
class_name InimigoBase
extends CharacterBody3D

signal morreu(inimigo: InimigoBase)

@export var dados: InimigoData

var world: Node3D
var state := "idle"
var t := 0.0              # tempo no estado atual
var cool := 1.0
var knock := Vector3.ZERO
var home := Vector3.ZERO
var rumo := Vector3.ZERO  # vetor no chão até o jogador
var dist := 999.0
var vida: Atributo
var _patrulha := Vector3.ZERO
var _barra: MeshInstance3D
var _barra_t := 0.0

func setup(d: InimigoData, pos: Vector3, w: Node3D) -> void:
	dados = d; home = pos; position = pos; world = w

func _ready() -> void:
	add_to_group("inimigo")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	vida = Atributo.new(); add_child(vida); vida.iniciar(dados.vida)
	vida.esgotou.connect(_morrer)
	_patrulha = home
	_montar()
	_criar_barra()

# ---------- para sobrescrever ----------
func _montar() -> void: pass
func _atacar(_dt: float) -> void: pass                       # chamado enquanto state == "ataque"
func _animar(_dt: float, _vel: Vector3) -> void: pass
func _ao_morrer() -> void: pass

# ---------- máquina de estados ----------
func mudar(s: String) -> void:
	state = s; t = 0.0

func _physics_process(dt: float) -> void:
	if Game.shot_mode or state == "dead":
		return
	t += dt
	cool = maxf(0.0, cool - dt)
	_sentir()
	var vel := Vector3.ZERO
	match state:
		"idle":
			vel = _patrulhar()
			if _percebe():
				mudar("chase")
		"chase":
			if dist > dados.alcance_desistir:
				_patrulha = home
				mudar("idle")
			elif dist > dados.alcance_ataque * 0.8:
				vel = rumo.normalized() * dados.velocidade
			if dist < dados.alcance_ataque and cool <= 0.0:
				mudar("ataque")
		"ataque":
			_atacar(dt)
		"hurt":
			if t > dados.tempo_reacao:
				mudar("chase")
	if state == "dead":
		return
	_animar(dt, vel)
	_barra_t -= dt
	_barra.visible = _barra_t > 0.0
	knock = knock.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
	velocity.x = vel.x + knock.x; velocity.z = vel.z + knock.z
	velocity.y = -1.0 if is_on_floor() else velocity.y - 20.0 * dt
	move_and_slide()
	if global_position.y < -30.0:
		global_position = home

func _sentir() -> void:
	var pl: Node3D = Game.player
	if pl and pl.state != "dead":
		rumo = pl.global_position - global_position; rumo.y = 0; dist = rumo.length()
	else:
		rumo = Vector3.ZERO; dist = 999.0

func _percebe() -> bool:
	if dist < dados.alcance_perto:
		return true
	if dist > dados.alcance_visao:
		return false
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.1, 0), Game.player.global_position + Vector3(0, 1.3, 0), 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _patrulhar() -> Vector3:
	# depois de perder o jogador volta para casa; só passeia se os dados mandarem
	var v := _patrulha - global_position; v.y = 0
	if v.length() > 0.8 and t < 12.0:
		return v.normalized() * minf(1.2, dados.velocidade)
	if dados.raio_patrulha > 0.0 and randf() < 0.01:
		var r := dados.raio_patrulha
		_patrulha = home + Vector3(randf_range(-r, r), 0, randf_range(-r, r)); t = 0.0
	return Vector3.ZERO

# ---------- dano e morte ----------
func hurt(v: float, de: Vector3, forca := 3.0) -> void:
	if state == "dead":
		return
	var p := global_position - de; p.y = 0
	knock = p.normalized() * forca
	_barra_t = 4.0
	Som.em(self, "gosma_dano", global_position, -4.0)
	_piscar()
	vida.tirar(v)
	if state == "dead":
		return
	(_barra.mesh as QuadMesh).size.x = maxf(0.02, 1.1 * vida.fracao())
	if state != "ataque":      # quem já começou o golpe não é interrompido
		mudar("hurt")

func _piscar() -> void: pass

func _morrer() -> void:
	mudar("dead")
	collision_layer = 0
	_barra.visible = false
	remove_from_group("inimigo")
	Game.kill(dados.id)
	Game.add_item(dados.item)
	get_parent().spawn_orbs(global_position + Vector3(0, 0.8, 0), dados.orbes, randf() < 0.4)
	_ao_morrer()
	morreu.emit(self)
	await get_tree().create_timer(1.0, false).timeout
	queue_free()

func _criar_barra() -> void:
	_barra = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(1.1, 0.1)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.albedo_color = Color(0.95, 0.28, 0.26); m.no_depth_test = true
	q.material = m; _barra.mesh = q; _barra.position.y = 1.75; _barra.visible = false
	_barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_barra)
