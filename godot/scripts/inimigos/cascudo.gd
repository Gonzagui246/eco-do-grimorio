# Cascudo: o escudo barra golpe leve e projétil pela frente. Golpe pesado, giro ou explosão arrebentam o escudo.
extends InimigoBase

var boneco: Boneco
var escudo := true
var fase := 0.0
var deu := false

func _montar() -> void:
	boneco = Boneco.new(); add_child(boneco)
	boneco.montar("Cascudo", {"Corpo": Vector3.ZERO, "BracoE": Vector3(-0.5, 1.3, 0), "BracoD": Vector3(0.5, 1.3, 0), "PernaE": Vector3(-0.2, 0.5, 0), "PernaD": Vector3(0.2, 0.5, 0), "Escudo": Vector3(-0.3, 0.95, -0.62)})

func _defende(i: Impacto) -> bool:
	if not escudo or state in ["tonto", "ar", "caido"]:
		return false
	var de := i.de - global_position; de.y = 0
	if i.reacao == Impacto.Reacao.LEVE:
		if _frente().dot(de.normalized()) < 0.1:
			return false            # pelas costas o escudo não ajuda
		Som.em(self, "escudo", global_position, -3.0)
		world.estouro(boneco.p.Escudo.global_position, Color(1.0, 0.85, 0.5), 6, 3.0)
		return true
	escudo = false
	var e: Node3D = boneco.p.Escudo
	boneco.p.erase("Escudo")
	world.estouro(e.global_position, Color(0.9, 0.7, 0.4), 18, 5.0)
	Som.em(self, "escudo", global_position)
	var tw := create_tween().set_parallel()
	tw.tween_property(e, "position", e.position + Vector3(0.6, 1.2, -0.6), 0.25)
	tw.tween_property(e, "rotation", Vector3(2, 1, 4), 0.5)
	tw.tween_property(e, "scale", Vector3.ONE * 0.01, 0.5)
	tw.chain().tween_callback(e.queue_free)
	knock = -_frente() * 4.0
	mudar("hurt")
	return true

func _firme() -> bool:
	return t > dados.aviso * 0.7

# aviso (recua o ombro) -> trombada
func _atacar(dt: float) -> void:
	if t < dados.aviso:
		_virar(rumo, dt * 8.0)
		deu = false
	elif t < dados.aviso + 0.28:
		knock = _frente() * 8.0
		if not deu and dist < dados.raio_golpe + dados.corpo and _frente().dot(rumo.normalized()) > 0.3:
			deu = true
			Game.player.hurt(dados.dano, global_position)
	elif t > dados.aviso + 0.7:
		fim_ataque()

func _animar(dt: float, vel: Vector3) -> void:
	boneco.pintar(dt, state == "ataque" and t < dados.aviso)
	_corpo_mole(dt)
	var k := dt * 14.0
	var anda := vel.length() > 0.2
	fase += dt * 9.0
	var p := sin(fase) * 0.6 if anda else 0.0
	boneco.ir("PernaE", Vector3(p, 0, 0), k); boneco.ir("PernaD", Vector3(-p, 0, 0), k)
	var braco := -p * 0.6
	if state == "ataque":
		braco = -0.9 if t < dados.aviso else 1.5
		boneco.ir("Corpo", Vector3(0.25 if t < dados.aviso else -0.35, 0, 0), k)
	else:
		boneco.ir("Corpo", Vector3(0.3 if state == "hurt" else 0.0, 0, 0.05 * sin(fase * 0.5)), k)
	boneco.ir("BracoD", Vector3(braco, 0, 0), k)
	boneco.ir("BracoE", Vector3(1.0 if escudo else -braco, 0, 0), k)
	if state == "chase":
		_virar(rumo, dt * 7.0)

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
