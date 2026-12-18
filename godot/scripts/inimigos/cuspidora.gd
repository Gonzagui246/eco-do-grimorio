# Cuspidora: flor enraizada que cospe sementes de longe. A semente pode ser devolvida com um golpe.
extends InimigoBase

var boneco: Boneco
var cuspiu := false
var fase := 0.0

func _montar() -> void:
	boneco = Boneco.new(); add_child(boneco)
	boneco.montar("Cuspidora", {"Corpo": Vector3.ZERO, "Cabeca": Vector3(0, 1.05, 0)})
	fase = randf() * TAU

func _atacar(dt: float) -> void:
	_virar(rumo, dt * 6.0)
	if t < dados.aviso:
		cuspiu = false
	elif not cuspiu:
		cuspiu = true
		Som.em(self, "gosma_dano", global_position, -2.0)
		var s := preload("res://scripts/inimigos/semente.gd").new()
		s.setup(boneco.p.Cabeca.global_position + _frente() * 0.7, Game.player.global_position + Vector3(0, 1.1, 0), dados.dano, world, self)
		get_parent().add_child(s)
	elif t > dados.aviso + 0.6:
		fim_ataque()

func _animar(dt: float, _vel: Vector3) -> void:
	fase += dt * 2.5
	boneco.pintar(dt, state == "ataque" and t < dados.aviso)
	_corpo_mole(dt)
	var r := Vector3(0.08 * sin(fase), 0, 0.1 * cos(fase))
	var esc := 1.0
	if state == "ataque":
		r.x = 0.5 if t < dados.aviso else -0.45
		esc = 1.0 + 0.3 * clampf(t / dados.aviso, 0.0, 1.0) if t < dados.aviso else 0.9
	elif state == "hurt":
		r.x = 0.6
	boneco.ir("Cabeca", r, dt * 12.0)
	boneco.p.Cabeca.scale = boneco.p.Cabeca.scale.lerp(Vector3.ONE * esc, minf(1.0, dt * 10.0))
	if state == "chase":
		_virar(rumo, dt * 4.0)

func _virar(d: Vector3, k: float) -> void:
	if d.length() > 0.05:
		boneco.rotation.y = lerp_angle(boneco.rotation.y, atan2(-d.x, -d.z), minf(1.0, k))

func _frente() -> Vector3:
	return -Basis(Vector3.UP, boneco.rotation.y).z

func _piscar() -> void:
	boneco.flash = 1.0

func _ao_morrer() -> void:
	world.estouro(global_position + Vector3(0, dados.altura * 0.5, 0), Color(0.8, 0.6, 0.35), 24, 5.0)
	create_tween().tween_property(boneco, "scale", Vector3(1.2, 0.05, 1.2), 0.3)

# tombado, no ar e tonto são iguais para todos os bonecos
func _corpo_mole(dt: float) -> void:
	var alvo := 0.0
	if state == "ar": alvo = 1.2
	elif state == "caido": alvo = 1.45 if t < 0.65 else 0.0
	boneco.rotation.x = lerpf(boneco.rotation.x, alvo, minf(1.0, dt * 12.0))
	boneco.rotation.z = 0.14 * sin(t * 5.0) if state == "tonto" else lerpf(boneco.rotation.z, 0.0, minf(1.0, dt * 10.0))
