## Peças soltas da cena da lenha: metades de tora, braçada, machado e lampião. A malha vem de blender/casa/lenha.py.
class_name PecasLenha
extends RefCounted

const MODELO := "res://assets/environments/lenha/lenha.glb"
const TEXTURAS := "res://assets/environments/texturas/"
const MATERIAIS := {"casca": ["pine_bark_1k", Color(0.62, 0.55, 0.50)], "viga": ["rough_wood_2k", Color(1.0, 0.80, 0.56)], "wooden_axe": ["ph_wooden_axe", Color(0.85, 0.82, 0.80)],
	"wooden_lantern_01": ["ph_wooden_lantern_01", Color(0.62, 0.58, 0.54)], "wooden_lantern_01_glass": ["ph_wooden_lantern_01_glass", Color(1.0, 0.78, 0.5, 0.18)]}

static var _malhas := {}


## Nova peça: "metade_a", "metade_b", "bracada", "machado" ou "lampiao".
static func criar(nome: String) -> MeshInstance3D:
	if _malhas.is_empty():
		var raiz: Node3D = load(MODELO).instantiate()
		for m: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				m.mesh.surface_set_material(i, _material(m.mesh.surface_get_material(i).resource_name))
			_malhas[String(m.name)] = m.mesh
		raiz.free()
	var p := MeshInstance3D.new()
	p.name = nome
	p.mesh = _malhas[nome]
	p.layers = 1 | Mundo.CAMADA_VIVA
	if MateriaisCenario.leve:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func _material(nome: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var d: Array = MATERIAIS[nome]
	m.albedo_texture = load(TEXTURAS + d[0] + "/cor.jpg")
	m.albedo_color = d[1]
	m.normal_enabled = true
	m.normal_texture = load(TEXTURAS + d[0] + "/normal.jpg")
	m.roughness_texture = load(TEXTURAS + d[0] + "/orm.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if nome == "wooden_axe":
		m.metallic = 1.0
		m.metallic_texture = m.roughness_texture
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if nome.ends_with("glass"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.18)
		m.emission_energy_multiplier = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## O que ele guarda para a noite: três metades nos braços.
static func feixe() -> Node3D:
	var n := Node3D.new()
	for a: Array in [[-0.09, -0.01, 0.3], [0.08, 0.0, 2.4], [0.0, 0.10, 1.1]]:
		var m := criar("metade_a")
		m.transform = Transform3D(Basis(Vector3.UP, 0.05 * a[2]) * Basis(Vector3.FORWARD, PI / 2) * Basis(Vector3.UP, a[2]), Vector3(-0.185, a[1], a[0]))
		n.add_child(m)
	return n
