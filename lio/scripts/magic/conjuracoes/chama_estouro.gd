## Onde a Chama bate: a explosão simulada, o selo que se abre no chão, coroas de letras, redemoinho de fitas, pedra arrancada e o fogo que fica.
class_name ChamaEstouro
extends Node3D

const FICA := 4.2                       ## segundos do fogo que sobra no chão

var tamanho := 1.0
var _alto := 1.0                        ## altura do estouro acima do chão
var _peca := PecaConjurada.new()
var _fogos: Array[FogoFolha] = []
var _restos: Array[FogoFolha] = []
var _luz := OmniLight3D.new()
var _nucleo := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _t := 0.0
var _viva := true


static func criar(pai: Node, p: Vector3, tam := 1.0) -> ChamaEstouro:
	var e := ChamaEstouro.new()
	e.tamanho = tam
	var h := (pai as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 3.0, 1))
	e.position = h.position if h else p
	e._alto = clampf(p.y - e.position.y, 0.2, 1.4)
	pai.add_child(e)
	return e


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var u := PecaConjurada.ultra()
	var cor := ChamaConjurada.COR
	var pai: Node3D = get_parent()
	_peca.cor = cor
	_peca.montar("chama_estouro")
	_peca.scale = Vector3.ONE * tamanho
	add_child(_peca)
	_mat.shader = preload("res://shaders/luz.gdshader")
	_mat.set_shader_parameter("ruido", Caminhante.ruido())
	_mat.set_shader_parameter("cor", cor)
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 4.2 * tamanho
	q.material = _mat
	_nucleo.mesh = q
	_nucleo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nucleo.position.y = _alto * 0.7
	add_child(_nucleo)
	# a mesma explosão, em tamanhos e momentos diferentes, para ter volume de qualquer lado
	for d: Array in ([[Vector3(0, 0, 0), 0.92, 2.0, 1.0], [Vector3(0.5, 0, -0.45), 0.62, 0.0, -1.0], [Vector3(-0.55, 0.15, 0.4), 0.55, -3.0, -1.0]] if u else [[Vector3.ZERO, 0.92, 2.0, 1.0]]):
		var f := FogoFolha.new()
		f.montar("estouro", d[1] * tamanho, cor)
		f.position = d[0] * tamanho + Vector3.UP * _alto * 0.35
		f.quadro = d[2]
		f.mat.set_shader_parameter("macio", 0.35)
		f.mat.set_shader_parameter("luz_fumo", Color(0.20, 0.22, 0.26))
		f.mat.set_shader_parameter("contraste", 1.7)
		add_child(f)
		f._cartoes[0].set_instance_shader_parameter("espelho", d[3])
		_fogos.append(f)
	_luz.light_color = Color(1.0, 0.48, 0.17)
	_luz.omni_range = 16.0 * sqrt(tamanho)
	_luz.omni_attenuation = 1.1
	_luz.shadow_enabled = u
	_luz.light_volumetric_fog_energy = 1.2
	_luz.position.y = 1.1
	add_child(_luz)
	for b: GPUParticles3D in [ChamaConjurada.brasas(320 if u else 60, 2.0, 6.5, 0.25, Vector3(0, -2.2, 0), 0.007), ChamaConjurada.brasas(140 if u else 24, 3.0, 1.8, 0.9, Vector3(0, 0.9, 0), 0.005)]:
		b.one_shot = true
		b.explosiveness = 0.92 if (b.process_material as ParticleProcessMaterial).gravity.y < 0.0 else 0.35
		(b.process_material as ParticleProcessMaterial).spread = 85.0
		b.position.y = _alto * 0.5
		add_child(b)
		b.emitting = true
	var a := randf() * TAU
	for i in (7 if u else 3):               # labaredas que sobram em volta
		var f := FogoFolha.new()
		f.montar("mao", randf_range(0.20, 0.42), cor)
		f.quadro = randf() * 60.0
		a += TAU / 7.0 * randf_range(1.6, 2.4)
		var p := global_position + Vector3(cos(a), 0, sin(a)) * randf_range(0.35, 1.25) * tamanho
		add_child(f)
		f.global_position = Feitico.chao(self, p) + Vector3.UP * 0.03
		f.mat.set_shader_parameter("macio", 0.05)
		_restos.append(f)
	EfeitosGolpe.ar(pai, position + Vector3.UP * _alto, 5.0 * tamanho, cor, 0.5, 1.4)
	EfeitosGolpe.poeira(pai, position, 1.4 * tamanho, 16, 3.0)
	EfeitosGolpe.marca(pai, position, 1.5 * tamanho, cor, 1.0, 22.0)
	Sopro.bater(position, 6.0 * tamanho, 1.2)
	Sopro.queimar(position, 1.9 * tamanho)
	Sons.tocar("fogo_bate", position, 5.0, randf_range(0.9, 1.0))
	var cam := get_viewport().get_camera_3d()
	var lio: PlayerController = get_tree().get_first_node_in_group("lio")
	if lio and cam:
		lio.camera.tremer(0.055 * tamanho * smoothstep(20.0, 3.0, cam.global_position.distance_to(position)))
	_process(0.0)


func _process(dt: float) -> void:
	_t += dt
	if _viva:
		_viva = _peca.passa(dt)
		_peca.luz("Selo", _peca.ctl("selo"))
		_peca.luz("Anel", _peca.ctl("aneis"))
		_peca.luz("Fita", 1.0)
		_peca.fita(_peca.ctl("fita_ponta"), _peca.ctl("fita_cauda"))
	elif _peca.visible:
		_peca.hide()
	_mat.set_shader_parameter("forca", _peca.ctl("clarao") * 0.8 if _viva else 0.0)
	_nucleo.visible = _viva
	for f in _fogos:
		f.tocar(dt * lerpf(0.62, 0.85, smoothstep(6.0, 22.0, f.quadro)))          # o fogo dura um pouco mais que na simulação
		f.visible = f.quadro >= 0.0 and not f.acabou()
		f.mat.set_shader_parameter("brilho", lerpf(1.9, 0.85, smoothstep(2.0, 11.0, f.quadro)))          # clarão, depois labareda
		f.mat.set_shader_parameter("fumo", 0.8 * smoothstep(54.0, 20.0, f.quadro))
	var fica := smoothstep(FICA, FICA - 1.6, _t)
	for i in _restos.size():
		_restos[i].tocar(dt, 0.35 + 0.65 * fica)
		var cresce := smoothstep(0.10 + 0.05 * i, 0.45 + 0.05 * i, _t)
		_restos[i].forca(cresce * fica)
		_restos[i].scale = Vector3.ONE * maxf(0.05, cresce * (0.45 + 0.55 * fica))
	_luz.light_energy = (4.2 * _peca.ctl("luz") if _viva else 0.0) + 1.3 * fica * smoothstep(0.1, 0.6, _t) * (0.85 + 0.15 * sin(_t * 23.0) * sin(_t * 7.0))
	if _t > FICA + 0.3:
		queue_free()
