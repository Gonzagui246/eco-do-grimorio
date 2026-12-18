# Bruto de Raiz, mini-chefe: soco em área, varrida e investida. Se a investida bate no paredão, ele fica tonto.
extends InimigoBase

var boneco: Boneco
var golpe := "soco"
var fase := 0.0
var deu := false
var corre := Vector3.ZERO
var _n := 0
var anel: MeshInstance3D

func _montar() -> void:
	boneco = Boneco.new(); add_child(boneco)
	boneco.montar("Bruto", {"Corpo": Vector3.ZERO, "BracoE": Vector3(-1.1, 2.35, 0), "BracoD": Vector3(1.1, 2.35, 0), "PernaE": Vector3(-0.45, 1.0, 0), "PernaD": Vector3(0.45, 1.0, 0)})
	anel = world.anel_aviso(dados.raio_golpe); add_child(anel)

func _percepcao() -> Dictionary:
	var p := super()
	p.alcance_ataque = 11.0 if _proximo() == "investida" else dados.alcance_ataque
	return p

func _proximo() -> String:
	var ordem := ["soco", "varrida", "investida"] if vida.fracao() > 0.5 else ["varrida", "investida", "soco", "investida"]
	return ordem[_n % ordem.size()]

func mudar(s: String) -> void:
	if s == "ataque":
		golpe = _proximo(); _n += 1; deu = false
	if anel: anel.visible = false
	super(s)

func _aviso_atual() -> float:
	return {"soco": 1.0, "varrida": 0.6, "investida": 0.9}[golpe] * (1.0 if vida.fracao() > 0.5 else 0.8)

func _atacar(dt: float) -> void:
	var a := _aviso_atual()
	if t < a:
		_virar(rumo, dt * 6.0)
		corre = _frente()
		anel.visible = golpe == "soco"
		anel.scale = Vector3(t / a, 1, t / a)
		return
	anel.visible = false
	match golpe:
		"soco":
			if not deu:
				deu = true
				_tremer()
				if dist < dados.raio_golpe + 0.3 and Game.player.global_position.y - global_position.y < 0.9:
					Game.player.hurt(dados.dano, global_position)
			if t > a + 0.8: fim_ataque()
		"varrida":
			if t < a + 0.25:
				knock = corre * 3.0
				if not deu and dist < dados.alcance_ataque + 1.0 and _frente().dot(rumo.normalized()) > 0.0:
					deu = true
					Game.player.hurt(dados.dano * 0.8, global_position)
			elif t > a + 0.7: fim_ataque()
		"investida":
			if t < a + 1.5:
				knock = corre * 11.0
				if not deu and dist < dados.corpo + 1.0:
					deu = true
					Game.player.hurt(dados.dano, global_position)
			elif t > a + 2.0: fim_ataque()

func _bateu_na_parede() -> void:
	if golpe == "investida" and t > _aviso_atual() + 0.1:
		_tremer()
		fonte = "ambiente"
		vida.tirar(12.0)
		if state != "dead": _atordoar()

func _tremer() -> void:
	Som.em(self, "golpe_pesado", global_position, 4.0)
	world.estouro(global_position + _frente() + Vector3(0, 0.3, 0), Color(0.85, 0.7, 0.5), 30, 7.0)
	Game.player.camera.tremor = 0.7

# Só morre na finalização se já estiver fraco; antes disso ela arranca um bom pedaço da vida.
func finalizar() -> void:
	fonte = "finalizacao"
	vida.tirar(99999.0 if vida.fracao() < 0.45 else dados.vida * 0.35)
	if state != "dead": soltar()

func _animar(dt: float, vel: Vector3) -> void:
	var a := _aviso_atual()
	boneco.pintar(dt, state == "ataque" and t < a)
	_corpo_mole(dt)
	var k := dt * 10.0
	var anda := vel.length() > 0.2 or (state == "ataque" and golpe == "investida" and t > a)
	fase += dt * (14.0 if state == "ataque" else 6.0)
	var p := sin(fase) * 0.5 if anda else 0.0
	boneco.ir("PernaE", Vector3(p, 0, 0), k); boneco.ir("PernaD", Vector3(-p, 0, 0), k)
	var e := Vector3(-p * 0.5, 0, -0.1); var d := Vector3(p * 0.5, 0, 0.1); var c := Vector3(0.04 * sin(fase * 0.4), 0, 0)
	if state == "ataque":
		var antes := t < a
		match golpe:
			"soco": e.x = 2.8 if antes else 0.7; d.x = e.x; c.x = 0.2 if antes else -0.4
			"varrida": d = Vector3(0.6, 0, 1.3) if antes else Vector3(1.5, -0.9, 0); c.y = -0.5 if antes else 0.6
			"investida": e.x = -0.8; d.x = -0.8; c.x = 0.1 if antes else -0.45
		k *= 1.8
	elif state == "tonto":
		e.x = 0.5; d.x = 0.5; c.x = -0.3
	boneco.ir("BracoE", e, k); boneco.ir("BracoD", d, k); boneco.ir("Corpo", c, k)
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
