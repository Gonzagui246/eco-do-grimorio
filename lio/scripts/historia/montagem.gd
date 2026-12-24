## Diante de uma pintura quebrada: os pedaços que ele achou flutuam em volta dela, erguidos pela luz, e a mão os leva, vira e encaixa.
## Todos os pedaços vêm, mesmo os de outra parede: é a cor do manto e o desenho que dizem de quem é cada um.
class_name Montagem
extends Node3D

signal saiu

const LONGE := 3.75                     ## da câmera à parede
const PEGA := 0.42
const VIRA := deg_to_rad(15.0)

static var aberta: Montagem

var cap: Capitulo1
var mural: MuralPartido
var painel := ""
var mao := Vector2(0.75, 1.5)           ## em metros, a partir do canto da pintura
var na_mao := ""
var giros := {}
var onde := {}                          ## pedaço solto -> lugar em que flutua
var _canto: Vector3
var _vagas: Array[Vector2] = []         ## colunas dos dois lados da pintura, as de perto primeiro
var _cam := Camera3D.new()
var _ponto := MeshInstance3D.new()
var _t := 0.0
var _saindo := false


static func abrir(c: Capitulo1, m: MuralPartido, qual: String, achados: Array) -> Montagem:
	var o := Montagem.new()
	o.cap = c
	o.mural = m
	o.painel = qual
	o._canto = MuralPartido.PAINEIS[qual].canto
	for longe in 3:
		for y: float in [1.5, 0.55, 2.45]:
			o._vagas.append_array([Vector2(-0.55 - 0.85 * longe, y), Vector2(2.05 + 0.85 * longe, y)])
	var i := 0
	for n: String in achados:
		o.onde[n] = o._vagas[i]
		o.giros[n] = [2.1, -1.4, 2.8, -2.4, 1.2, -0.9, 1.8][i % 7]
		i += 1
	c.mundo.add_child(o)
	return o


func _ready() -> void:
	aberta = self
	var lio := cap.lio
	lio.controlavel = false
	lio.caminho.clear()
	lio.virar_para(_canto + Vector3(0.75, 0, 0))
	# é o olhar dele que chega perto da pintura: ele não sai de onde está, e o corpo não tapa os pedaços
	var dele := lio.camera.cam
	_cam.fov = dele.fov
	_cam.near = 0.05
	add_child(_cam)
	_cam.global_transform = dele.global_transform
	_cam.make_current()
	var perto := Transform3D(Basis(), _canto + Vector3(0.75, 1.45, LONGE)).looking_at(_canto + Vector3(0.75, 1.42, 0))
	var vai := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	vai.tween_property(_cam, "global_transform", perto, 0.9)
	vai.tween_property(_cam, "fov", 50.0 if onde.size() <= 6 else 56.0 if onde.size() <= 12 else 64.0, 0.9)
	vai.tween_callback(lio.visual.hide).set_delay(0.35)
	cap.tela.cinema(true, 0.5, false)
	cap.luz.passear([_canto + Vector3(0.75, 4.1, 1.7)] as Array[Vector3], 1.6)
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.albedo_texture = Efeitos.bolinha(true)
	s.albedo_color = LuzGuia.COR * 0.8
	s.no_depth_test = true
	q.material = s
	_ponto.mesh = q
	add_child(_ponto)
	for n: String in onde:
		var m := mural.peca(n)
		m.visible = true
		m.position = cap.luz.global_position
		m.scale = Vector3.ONE * 0.05
		create_tween().tween_property(m, "scale", Vector3.ONE, 1.0).set_trans(Tween.TRANS_SINE)
	Sons.tocar("luz_surge", _canto, -12.0, 1.3)
	cap.tela.licao("Montar", "mouse leva, botão esquerdo pega e solta, roda vira", "C sai")


func _unhandled_input(e: InputEvent) -> void:
	if _saindo:
		return
	if e is InputEventMouseMotion:
		mover(Vector2(e.relative.x, -e.relative.y) * 0.0022)
	elif e.is_action_pressed("golpe") or e.is_action_pressed("interagir"):
		pegar_ou_soltar()
	elif e.is_action_pressed("poder_seguinte") or e.is_action_pressed("golpe_forte"):
		girar(1)
	elif e.is_action_pressed("poder_anterior") or e.is_action_pressed("feitico"):
		girar(-1)
	elif e.is_action_pressed("agachar") or e.is_action_pressed("esquivar"):
		fechar()
	else:
		return
	get_viewport().set_input_as_handled()


func mover(d: Vector2) -> void:
	mao = (mao + d).clamp(Vector2(-2.6, -0.25), Vector2(4.1, 3.1))


## O pedaço debaixo da mão.
func debaixo() -> String:
	var melhor := ""
	var perto := PEGA
	for n: String in onde:
		var d := mao.distance_to(onde[n])
		if d < perto:
			perto = d
			melhor = n
	return melhor


func pegar_ou_soltar() -> void:
	if na_mao == "":
		na_mao = debaixo()
		if na_mao != "":
			Sons.tocar("mexe", _canto, -8.0, 1.2)
		return
	var n := na_mao
	na_mao = ""
	onde[n] = mao
	if MuralPartido.PECAS[n].painel == painel and mao.distance_to(MuralPartido.centro(n)) < 0.24 and absf(angle_difference(giros[n], 0.0)) < deg_to_rad(27.0):
		_encaixa(n)
	elif mao.x > 0.1 and mao.x < 1.4:                # contra a parede, no lugar errado: não cola e escorrega para o lado
		Sons.tocar("rebate", _canto, -16.0, 0.6)
		onde[n] = _vaga_livre(n)


func _vaga_livre(n: String) -> Vector2:
	var livres := _vagas.filter(func(v: Vector2) -> bool: return onde.keys().all(func(o: String) -> bool: return o == n or v.distance_to(onde[o]) > 0.6))
	livres.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(mao) < b.distance_to(mao))
	return livres[0] if livres else Vector2(-0.55, 1.5)


func girar(n: int) -> void:
	if na_mao != "":
		giros[na_mao] = wrapf(giros[na_mao] - VIRA * n, -PI, PI)


func _encaixa(n: String) -> void:
	onde.erase(n)
	mural.encaixar(n)
	cap.luz.falar()
	if mural.completo(painel):
		_saindo = true
		await cap.espera(1.5)
		_acaba()


func fechar() -> void:
	if _t > 0.8 and not _saindo:
		_acaba()


func _acaba() -> void:
	_saindo = true
	for n: String in onde:
		mural.peca(n).visible = false
	aberta = null
	cap.lio.visual.show()
	cap.tela.fecha_licao()
	cap.tela.cinema(false)
	cap.lio.controlavel = true
	cap.lio.camera.encaixar()
	cap.lio.camera.cam.make_current()
	saiu.emit()
	queue_free()


func _process(dt: float) -> void:
	_t += dt
	if _saindo:
		return
	var j := Input.get_vector("mover_esq", "mover_dir", "mover_tras", "mover_frente") + Input.get_vector("olhar_esq", "olhar_dir", "olhar_baixo", "olhar_cima")
	mover(j * 1.5 * dt)
	var k := 1.0 - exp(-9.0 * dt)
	var sob := debaixo()
	var i := 0
	for n: String in onde:
		i += 1
		var m := mural.peca(n)
		var p: Vector2 = mao if n == na_mao else onde[n]
		var fundo := 0.10 if n == na_mao else 0.16 if n == sob and na_mao == "" else 0.06
		var boia := 0.0 if n == na_mao else 1.0
		var para := _canto + Vector3(p.x, p.y + 0.012 * boia * sin(_t * 1.3 + i * 1.7), fundo)
		m.position = m.position.lerp(para, k)
		var b := Basis(Vector3.BACK, giros[n]) * Basis(Vector3.UP, 0.07 * boia * sin(_t * 0.9 + i))
		var q := m.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), k)
		m.basis = Basis(q).scaled(m.scale)
	_ponto.position = _canto + Vector3(mao.x, mao.y, 0.24)
	_ponto.visible = na_mao == ""
