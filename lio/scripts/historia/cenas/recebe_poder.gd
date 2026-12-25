## Um mago entrega o que era dele. O fogo sai das mãos dele, dá a volta no Lio, sobe pelas rachas do cajado e acende o corpo.
## Serve aos cinco: muda a cor, a fita e o texto.
class_name RecebePoder
extends Node3D

const DEVAGAR := 0.42                   ## o mundo quase para

var cena: Cutscene
var lio: PlayerController
var combate: CombatComponent
var cor := Color(1.0, 0.45, 0.14)       ## por fora
var miolo := Color(1.0, 0.80, 0.42)     ## por dentro
var fita := "chama"
var poder := "chama"
var _aura := ShaderMaterial.new()
var _rachas := ShaderMaterial.new()
var _vestidos: Array[MeshInstance3D] = []
var _corpo: MagiaNoCorpo


func _init() -> void:
	_aura.shader = preload("res://shaders/mago_luz.gdshader")
	_aura.set_shader_parameter("aura", 1.0)
	_aura.set_shader_parameter("forca", 0.0)
	_aura.set_shader_parameter("ruido", GiganteLuz._ruido())
	_rachas.shader = preload("res://shaders/rachas_do_cajado.gdshader")
	_rachas.set_shader_parameter("sobe", 0.0)
	_rachas.set_shader_parameter("forca", 1.0)
	_rachas.set_shader_parameter("ruido", Caminhante.ruido())


func _exit_tree() -> void:
	_limpa()


## `sai` diz, a cada quadro, de onde o fogo parte. Termina com o poder no Lio e o tempo de volta.
func viver(sai: Callable) -> void:
	_aura.set_shader_parameter("cor", cor)
	_rachas.set_shader_parameter("cor", cor)
	_rachas.set_shader_parameter("miolo", miolo)
	for n in lio.get_children():
		if n is MagiaNoCorpo:
			_corpo = n
	var brasa := _brasa()
	combate.set_process(false)              # quem cuida da velocidade do tempo é esta cena
	Engine.time_scale = DEVAGAR
	var pe := lio.global_position
	var de: Vector3 = sai.call()
	Sons.tocar("fogo_lanca", de, -4.0, 0.7)
	# sai das mãos dele e dá uma volta e meia no Lio
	var eixo := atan2(de.x - pe.x, de.z - pe.z)
	var longe := Vector2(de.x - pe.x, de.z - pe.z).length()
	await _leva(1.5, func(k: float) -> void:
		var r := lerpf(longe, 0.42, smoothstep(0.0, 0.62, k))
		var a := eixo + TAU * 1.5 * k * k
		var y := lerpf(de.y - pe.y, 0.25, smoothstep(0.1, 1.0, k)) + sin(k * PI) * 0.35
		brasa.global_position = pe + Vector3(sin(a) * r, y, cos(a) * r))
	# entra pela ponta de baixo e sobe
	var cajado: Node3D = lio.get_node("Equipment/Staff/Cajado")
	_veste(cajado, _rachas)
	Sons.tocar("fogo_junta", pe, 0.0, 0.8)
	await _leva(0.9, func(k: float) -> void:
		var baixo := cajado.global_transform * Vector3(0.0, -0.85, 0.0)
		var cima := cajado.global_transform * RunasDoCajado.NO_ALTO
		_rachas.set_shader_parameter("pe", baixo)
		_rachas.set_shader_parameter("alto", cima)
		_rachas.set_shader_parameter("sobe", k * 1.15)
		brasa.global_position = brasa.global_position.lerp(baixo.lerp(cima, k), minf(1.0, 0.12 + k)))
	brasa.queue_free()
	# e do cajado para o corpo: as veias, os olhos, a borda da roupa
	var alto := combate.magia.ponta()
	EfeitosGolpe.clarao(get_parent(), alto, miolo, 2.4, 3.0, 0.5)
	EfeitosGolpe.faiscas(get_parent(), alto, Vector3.UP, cor, 40, 3.6, 0.010, 80.0)
	Feitico.redemoinho(get_parent(), Transform3D(Basis(), pe), Vector2(1.5, 0.35), Vector2(0.0, 3.0), 1.5, 0.55, fita, 1.3, 6, {"janela": 0.6})
	EfeitosGolpe.onda(get_parent(), pe, 3.4, cor, 1.0)
	EfeitosGolpe.marca(get_parent(), pe, 1.4, cor, 1.0, 40.0)
	Sons.tocar("titulo", Vector3.INF, -4.0)
	Progresso.receber_poder(poder)
	Progresso.salvar()
	_veste(lio.visual, _aura)
	if _corpo:
		_corpo.parado = 1.35
	await _leva(0.8, func(k: float) -> void: _aura.set_shader_parameter("forca", 1.5 * k))
	_respira()
	Engine.time_scale = 1.0
	combate.set_process(true)


## O que ficou aceso no corpo esfria; no cajado sobra só o aro.
func assenta(s: float) -> void:
	if _corpo:
		_corpo.parado = -1.0
	var t := create_tween().set_parallel()
	t.tween_property(_aura, "shader_parameter/forca", 0.0, s)
	t.tween_property(_rachas, "shader_parameter/forca", 0.0, s)
	t.chain().tween_callback(queue_free)


func _leva(s: float, cada: Callable) -> void:
	var t := 0.0
	while t < s and not cena.pulou:
		await get_tree().process_frame
		t += get_process_delta_time()
		cada.call(clampf(t / s, 0.0, 1.0))


func _brasa() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = 7.0
	l.light_energy = 4.0
	add_child(l)
	var fora := Efeitos.chamas(46, 0.55, Vector2(0.20, 0.30), 0.3, 0.05, 0.6, Vector3(0, 0.8, 0))
	l.add_child(fora)
	var dentro := Efeitos.chamas(20, 0.30, Vector2(0.12, 0.17), 0.15, 0.02, 0.9, Vector3(0, 0.5, 0))
	(dentro.draw_pass_1.surface_get_material(0) as ShaderMaterial).set_shader_parameter("branco", 1.0)
	l.add_child(dentro)
	return l


func _veste(em: Node, m: ShaderMaterial) -> void:
	for v: MeshInstance3D in em.find_children("*", "MeshInstance3D", true, false):
		if not v.material_overlay:
			v.material_overlay = m
			_vestidos.append(v)


## Ele solta o ar, e saem faíscas.
func _respira() -> void:
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var g := Efeitos.particulas(boca(lio) + f * 0.12, 22, 1.4, Vector2(0.010, 0.010), miolo, Color(cor, 0.0), 0.35, 0.03, 5.0, f * 0.9 + Vector3.UP * 0.35)
	Efeitos.uma_vez(get_parent(), g, 2.0)


static func boca(quem: PlayerController) -> Vector3:
	var e: Skeleton3D = quem.visual.find_child("Skeleton3D", true, false)
	return (e.global_transform * e.get_bone_global_pose(e.find_bone("Head"))).origin + Vector3.UP * 0.03


func _limpa() -> void:
	for v in _vestidos:
		if is_instance_valid(v):
			v.material_overlay = null
	_vestidos.clear()
