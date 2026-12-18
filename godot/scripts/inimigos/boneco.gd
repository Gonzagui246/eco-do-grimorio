# Corpo de monstro feito de peças (inimigos.glb), animado por código: cada peça gira na própria junta.
class_name Boneco
extends Node3D

static var _malhas := {}
static var _claro: StandardMaterial3D
static var _aviso: StandardMaterial3D

var p := {}                # nome da peça -> MeshInstance3D
var flash := 0.0
var _com := ""

static func malha(nome: String) -> Mesh:
	if _malhas.is_empty():
		var sc: Node = load("res://assets/models/inimigos.glb").instantiate()
		for mi in Game._meshes(sc):
			_malhas[String(mi.name).substr(2)] = Game.fundir(mi.mesh, 0.022, false)
		sc.free()
		_claro = _cobrir(Color(1, 1, 1, 0.75)); _aviso = _cobrir(Color(1.0, 0.45, 0.1, 0.38))
	return _malhas[nome]

static func _cobrir(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = c
	return m

# pecas: nome -> posição da junta
func montar(prefixo: String, pecas: Dictionary) -> void:
	for nome in pecas:
		var mi := MeshInstance3D.new(); mi.mesh = malha(prefixo + "_" + nome); mi.position = pecas[nome]
		mi.visibility_range_end = 60.0
		if nome != "Corpo":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi); p[nome] = mi

# branco ao apanhar, laranja avisando o ataque
func pintar(dt: float, avisando: bool) -> void:
	flash = maxf(0.0, flash - dt * 7.0)
	var q := "claro" if flash > 0.0 else ("aviso" if avisando else "")
	if q == _com:
		return
	_com = q
	for k in p:
		p[k].material_overlay = {"claro": _claro, "aviso": _aviso}.get(q)

func ir(nome: String, rot: Vector3, k: float) -> void:
	if p.has(nome):
		p[nome].rotation = p[nome].rotation.lerp(rot, minf(1.0, k))
