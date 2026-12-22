## A cena em que a luz entra no Lio e ele se torna o mago gigante de luz, no pátio do templo.
## Três planos: a luz chega ao peito; os anéis abrem e o chão responde; o gigante se ergue com as asas.
class_name Transformacao
extends Node3D

const DURA := {"a": 3.2, "b": 3.6, "c": 6.6}

var mundo: Mundo
var cam := Camera3D.new()
var _lio: PlayerController
var _chao: Vector3
var _luz := LuzGuia.new()
var _aneis := AneisMagia.new()
var _selo := ShaderMaterial.new()
var _aura := ShaderMaterial.new()
var _gigante := GiganteLuz.new()
var _clarao := ColorRect.new()
var _malhas: Array[Node]


func montar() -> void:
	_lio = mundo.lio
	_chao = mundo.jornada.lugares.patio + Vector3(0, 0.02, -2.0)
	_lio.controlavel = false
	_lio.cajado_visivel(false)
	_lio.teleportar(_chao, 0.0)
	add_child(cam)
	cam.near = 0.05
	cam.make_current()
	_luz.lio = null
	add_child(_luz)
	add_child(_aneis)
	_aneis.montar(GiganteLuz.COR, 1.0, 6, 8, 5)
	var chao := MeshInstance3D.new()
	chao.mesh = _disco(4.6)
	_selo.shader = load("res://shaders/selo.gdshader")
	_selo.set_shader_parameter("cor", GiganteLuz.COR)
	_selo.set_shader_parameter("simbolos", 1.0)
	_selo.set_shader_parameter("runas", AneisMagia.RUNAS)
	_selo.set_shader_parameter("forca", 0.0)
	chao.material_override = _selo
	chao.position = _chao + Vector3(0, 0.10, 0)
	add_child(chao)
	_aura.shader = load("res://shaders/mago_luz.gdshader")
	_aura.set_shader_parameter("cor", GiganteLuz.COR)
	_aura.set_shader_parameter("aura", 1.0)
	_aura.set_shader_parameter("forca", 0.0)
	_aura.set_shader_parameter("ruido", GiganteLuz._ruido())
	_malhas = _lio.visual.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in _malhas:
		m.material_overlay = _aura
	_gigante.position = _chao
	_gigante.visible = false
	add_child(_gigante)
	_gigante.montar(_lio)
	var tela := CanvasLayer.new()
	tela.layer = 4
	add_child(tela)
	_clarao.color = Color(1.0, 0.86, 0.60, 0.0)
	_clarao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(_clarao)


## Quadrado no chão com UV de -1 a 1, como o selo.gdshader pede.
static func _disco(raio: float) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-raio, 0, -raio), Vector3(raio, 0, -raio), Vector3(raio, 0, raio), Vector3(-raio, 0, raio)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _param(m: ShaderMaterial, nome: String, de: float, ate: float, s: float, espera := 0.0) -> void:
	create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter(nome, v), de, ate, s).set_delay(espera).set_trans(Tween.TRANS_SINE)


func _filma(de: Vector3, olha: Vector3, ate: Vector3, olha2: Vector3, s: float, campo: float, campo2: float) -> void:
	create_tween().tween_method(func(k: float) -> void:
		cam.position = _chao + de.lerp(ate, k)
		cam.look_at(_chao + olha.lerp(olha2, k))
		cam.fov = lerpf(campo, campo2, k), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _faiscas(p: Vector3, n: int, raio: float, sobe: float, vida := 2.2, tam := 0.016) -> GPUParticles3D:
	var g := Efeitos.particulas(p, n, vida, Vector2(tam, tam), Color(1.0, 0.76, 0.40), Color(1.0, 0.42, 0.10, 0.0), 0.5, raio, 4.0, Vector3(0, sobe, 0))
	g.preprocess = 0.0
	add_child(g)
	return g


## A luz vem de trás dele e entra no peito, que se acende por dentro.
func plano_a() -> void:
	_filma(Vector3(0.62, 1.44, 1.75), Vector3(0.05, 1.42, 0), Vector3(0.38, 1.46, 1.12), Vector3(0.02, 1.46, 0), DURA.a, 38, 34)
	_luz.forca = 1.0
	_luz.colocar(_chao + Vector3(-1.5, 2.1, -1.8))
	_luz.passear([_chao + Vector3(-0.75, 1.75, 0.35), _chao + Vector3(-0.05, 1.38, 0.34)] as Array[Vector3], 1.9)
	await _espera(0.25)
	_lio.animador.tocar("fogo_peito")
	await _espera(1.45)
	_luz.apagar(0.5)
	Sons.tocar("luz_surge", _chao, 0.0, 0.8)
	_param(_aura, "forca", 0.0, 0.7, 1.3)
	_faiscas(_chao + Vector3(0, 1.2, -0.25), 70, 0.45, 0.7, 2.2, 0.006)
	await _espera(DURA.a - 1.70)


## Os anéis nascem das mãos, as runas correm pelas pedras do pátio e tudo se fecha num clarão.
func plano_b() -> void:
	_luz.forca = 0.0
	_aura.set_shader_parameter("forca", 0.7)
	_filma(Vector3(-1.5, 0.45, 3.5), Vector3(0, 1.15, 0), Vector3(-0.7, 0.55, 2.9), Vector3(0, 1.30, 0), DURA.b, 48, 54)
	_lio.animador.tocar("feitico")
	_aneis.position = _chao + Vector3(0, 1.22, 0.30)
	_aneis.abre = 0.2
	var t := create_tween().set_parallel()
	t.tween_property(_aneis, "forca", 1.2, 1.2).set_delay(0.5)
	t.tween_property(_aneis, "abre", 1.5, 2.6).set_delay(0.5).set_trans(Tween.TRANS_BACK)
	t.tween_property(_aneis, "ritmo", 6.0, 3.0)
	_param(_selo, "forca", 0.0, 1.4, 1.0, 0.6)
	_param(_selo, "t", 0.0, 0.55, 3.0, 0.6)
	_param(_aura, "forca", 0.7, 2.6, 2.0, 1.2)
	_faiscas(_chao, 160, 2.4, 1.6)
	Sons.tocar("selo", _chao, 0.0)
	Sons.tocar("aprende", _chao, -2.0, 0.8, 0.8)
	await _espera(DURA.b - 0.55)
	create_tween().tween_property(_clarao, "color:a", 1.0, 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	await _espera(0.55)


## De baixo: o corpo de luz se ergue em volta dele, a auréola acende e as asas abrem por cima do templo.
func plano_c() -> void:
	_aneis.forca = 0.0
	_luz.forca = 0.0
	_clarao.color.a = 1.0
	create_tween().tween_property(_clarao, "color:a", 0.0, 0.9)
	_filma(Vector3(-4.0, 0.5, 6.6), Vector3(0, 2.2, 0), Vector3(-1.9, 1.1, 8.0), Vector3(0, 4.3, 0), DURA.c * 0.62, 56, 70)
	_gigante.visible = true
	_gigante.tocar("solto_parado", 0.0)
	_aura.set_shader_parameter("forca", 1.6)
	_lio.set_physics_process(false)
	_lio.animador.tocar("fogo_circulo")
	create_tween().tween_property(_lio, "global_position:y", _chao.y + 4.3, 2.8).set_trans(Tween.TRANS_SINE)
	var t := create_tween().set_parallel()
	t.tween_property(_gigante, "surge", 1.0, 2.3).set_delay(0.2)
	t.tween_property(_gigante, "abre", 1.0, 2.2).set_delay(1.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_param(_selo, "forca", 1.4, 0.7, 3.0)
	_param(_selo, "t", 0.55, 0.62, 4.0)
	_faiscas(_chao, 260, 3.6, 2.4, 3.0)
	Sons.tocar("titulo", Vector3.INF, -2.0)
	await _espera(2.0)
	_gigante.tocar("fogo_circulo", 0.6, 0.62)
	Sons.tocar("luz_surge", Vector3.INF, 2.0, 0.6)
	await _espera(DURA.c - 2.0)


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout
