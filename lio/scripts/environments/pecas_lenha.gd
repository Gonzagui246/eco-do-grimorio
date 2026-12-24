## Peças soltas que o Lio pega: a lenha (blender/casa/lenha.py), a comida (comida.py) e o que ele encontra (achados.py).
class_name PecasLenha
extends RefCounted

const MODELOS := ["res://assets/environments/lenha/lenha.glb", "res://assets/environments/comida/comida.glb", "res://assets/environments/achados/achados.glb", "res://assets/environments/achados/artefatos.glb"]
const TEXTURAS := "res://assets/environments/texturas/"
## Textura, tinta (acima de 1 clareia) e, se for outra que não "cor", a imagem de cor.
const MATERIAIS := {"casca": ["pine_bark_1k", Color(0.62, 0.55, 0.50)], "viga": ["rough_wood_2k", Color(1.0, 0.80, 0.56)], "wooden_axe": ["ph_wooden_axe", Color(0.85, 0.82, 0.80)],
	"wooden_lantern_01": ["ph_wooden_lantern_01", Color(0.62, 0.58, 0.54)], "wooden_lantern_01_glass": ["ph_wooden_lantern_01_glass", Color(1.0, 0.78, 0.5, 0.18)],
	"ferro": ["rust_coarse_01_1k", Color(0.20, 0.19, 0.19)], "raiz": ["clay_plaster_1k", Color(0.95, 1.02, 1.05)], "raiz_dentro": ["clay_plaster_1k", Color(1.42, 1.68, 1.90)], "palha": ["hessian_230_1k", Color(0.36, 0.40, 0.20)], "caldo": ["clay_plaster_1k", Color(0.85, 0.72, 0.52)],
	"wooden_bowl_02": ["ph_wooden_bowl_02", Color(1.0, 1.0, 1.0), "cor_velha"], "tabua": ["rough_wood_2k", Color(1.0, 0.98, 0.90)], "wooden_spoon": ["ph_wooden_spoon", Color(0.85, 0.80, 0.74)], "fish_knife": ["ph_fish_knife", Color(0.85, 0.82, 0.80)],
	"tecido": ["hessian_230_1k", Color(1.02, 0.98, 0.92)], "corda": ["hessian_230_1k", Color(0.55, 0.40, 0.26)], "madeira": ["rough_wood_2k", Color(0.52, 0.42, 0.34)], "couro": ["brown_leather_1k", Color(0.42, 0.44, 0.45)],
	"papel": ["papel", Color(1.25, 1.2, 1.1)], "retrato": ["res://assets/escritos/retrato.jpg", Color(1.0, 1.0, 1.0)], "wooden_candlestick": ["ph_wooden_candlestick", Color(0.72, 0.66, 0.60)]}
const DE_METAL := ["wooden_axe", "fish_knife"]

static var _malhas := {}


## Nova peça: "metade_a", "metade_b", "bracada", "machado", "lampiao", "caldeirao", "tabua", "raizes", "tigela", "tigela_cheia", "colher", "faca",
## "vela", "folha", "embrulho", "retrato", "diario", "galho", "lanca", "gravetos", "boneca" ou "cachimbo".
static func criar(nome: String) -> MeshInstance3D:
	if _malhas.is_empty():
		for modelo: String in MODELOS:
			var raiz: Node3D = load(modelo).instantiate()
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
	m.albedo_color = d[1]
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	if nome in ["papel", "retrato"]:                # só a imagem, sem relevo
		m.albedo_texture = load(d[0] if nome == "retrato" else TEXTURAS + d[0] + "/cor.jpg")
		m.roughness = 0.55 if nome == "retrato" else 1.0
		return m
	m.albedo_texture = load(TEXTURAS + d[0] + "/%s.jpg" % (d[2] if d.size() > 2 else "cor"))
	m.normal_enabled = true
	m.normal_texture = load(TEXTURAS + d[0] + "/normal.jpg")
	m.roughness_texture = load(TEXTURAS + d[0] + "/orm.jpg")
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	if nome == "caldo":
		m.roughness_texture = null
		m.roughness = 0.34
	if nome in DE_METAL:
		m.metallic = 1.0
		m.metallic_texture = m.roughness_texture
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	if nome.ends_with("glass"):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(1.0, 0.5, 0.18)
		m.emission_energy_multiplier = 0.9
	return m


## O que ele guarda para a noite: três metades nos braços.
static func feixe() -> Node3D:
	var n := Node3D.new()
	for a: Array in [[-0.09, -0.01, 0.3], [0.08, 0.0, 2.4], [0.0, 0.10, 1.1]]:
		var m := criar("metade_a")
		m.transform = Transform3D(Basis(Vector3.UP, 0.05 * a[2]) * Basis(Vector3.FORWARD, PI / 2) * Basis(Vector3.UP, a[2]), Vector3(-0.185, a[1], a[0]))
		n.add_child(m)
	return n
