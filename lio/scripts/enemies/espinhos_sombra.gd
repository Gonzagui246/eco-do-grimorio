## Espinhos de sombra: correm pelo chão em linha até onde o Lio estava. O chão racha roxo antes de cada um sair.
class_name EspinhosSombra
extends Node3D

const PASSO := 0.95
const ENTRE := 0.075                    ## segundos entre um e o próximo
const AVISO := 0.26

var dano := 22
var cor := Color(0.70, 0.28, 1.0)
var _lio: PlayerController
var _pes: Array[Vector3] = []
var _corpos: Array[Node3D] = []
var _t := 0.0
var _feriu := false

static var _malha: ArrayMesh


static func criar(pai: Node3D, de: Vector3, lio: PlayerController, forca: int, c: Color) -> void:
	var e := EspinhosSombra.new()
	e._lio = lio
	e.dano = forca
	e.cor = c
	var d := lio.global_position - de
	d.y = 0.0
	var espaco := pai.get_world_3d().direct_space_state
	for i in clampi(int(d.length() / PASSO) + 3, 4, 11):
		var p := de + d.normalized() * PASSO * (i + 0.9) + d.normalized().cross(Vector3.UP) * 0.16 * (1 if i % 2 else -1)
		var h := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.5, p + Vector3.DOWN * 2.0, 1))
		if h:
			e._pes.append(h.position)
	pai.add_child(e)


## Garra de pedra negra: cone torto de poucas faces.
static func _espinho() -> ArrayMesh:
	if _malha:
		return _malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var aneis: Array[PackedVector3Array] = []
	for j in 7:
		var u := j / 6.0
		var a := PackedVector3Array()
		for i in 6:
			var g := TAU * i / 6 + u * 0.9
			var r := 0.15 * pow(1.0 - u, 0.85) * (1.0 + 0.25 * sin(i * 2.6 + j * 1.7))
			a.append(Vector3(cos(g) * r + 0.22 * u * u, u, sin(g) * r))
		aneis.append(a)
	for j in 6:
		for i in 6:
			var k := (i + 1) % 6
			for p: Vector3 in [aneis[j][i], aneis[j + 1][i], aneis[j][k], aneis[j][k], aneis[j + 1][i], aneis[j + 1][k]]:
				st.add_vertex(p)
	st.generate_normals()
	_malha = st.commit()
	return _malha


func _ready() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.030, 0.026, 0.036)
	mat.roughness = 0.42
	mat.emission_enabled = true
	mat.emission = cor
	mat.emission_energy_multiplier = 0.010
	mat.rim_enabled = true
	mat.rim = 0.7
	for i in _pes.size():
		var n := Node3D.new()
		n.position = _pes[i]
		n.rotation.y = randf() * TAU
		for j in 4:
			var m := MeshInstance3D.new()
			m.mesh = _espinho()
			m.material_override = mat
			m.scale = Vector3.ONE * [1.35, 0.85, 0.70, 0.55][j] * randf_range(0.85, 1.15)
			m.position = Vector3(0, 0, 0) if j == 0 else Vector3(cos(j * 2.1), 0, sin(j * 2.1)) * 0.20
			m.rotation = Vector3(sin(j * 2.1) * 0.35, j * 1.9, -cos(j * 2.1) * 0.35) if j else Vector3(0.1, 0, 0.1)
			m.layers |= Mundo.CAMADA_VIVA
			n.add_child(m)
		n.scale = Vector3(1, 0.001, 1)
		n.visible = false
		add_child(n)
		_corpos.append(n)


func _physics_process(dt: float) -> void:
	var antes := _t
	_t += dt
	for i in _corpos.size():
		var nasce := AVISO + i * ENTRE
		if antes <= i * ENTRE and _t > i * ENTRE:
			EfeitosGolpe.selo(get_parent(), _pes[i], 0.95, cor, 0.0, 0.8, 0.9)
		if antes <= nasce and _t > nasce:
			_corpos[i].visible = true
			Sons.tocar("espinho", _pes[i], -4.0, randf_range(0.9, 1.15))
			EfeitosGolpe.torroes(get_parent(), _pes[i], 0.35, 7, 3.6)
			EfeitosGolpe.faiscas(get_parent(), _pes[i], Vector3.UP, cor, 12, 5.0, 0.010, 30.0)
			_lio.camera.tremer(0.018)
		var k := _t - nasce
		if k > 0.0:
			var alto := (1.0 - pow(1.0 - clampf(k / 0.09, 0.0, 1.0), 3.0)) * smoothstep(1.5, 1.1, k)
			_corpos[i].scale = Vector3(1, maxf(alto, 0.001), 1)
			var d := _lio.global_position - _pes[i]
			if not _feriu and k < 0.16 and Vector2(d.x, d.z).length() < 0.80 and absf(d.y) < 1.2:
				_feriu = _lio.get_node("CombatComponent").apanhar(dano, _pes[i] - (_pes[-1] - _pes[0]).normalized())
	if _t > AVISO + _corpos.size() * ENTRE + 1.7:
		queue_free()
