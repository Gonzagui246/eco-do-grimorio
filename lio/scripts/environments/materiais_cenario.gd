## Cria os materiais dos cenários a partir do JSON gravado pelo Blender e os aplica nas malhas pelo nome.
class_name MateriaisCenario
extends RefCounted

const TEXTURAS := "res://assets/environments/texturas/"
const FOGO := 2.7           ## energia da lareira, a mesma da luz em casa_lio.gd
const VELAS := 1.9
const REBATIDA := 3.0       ## realce da luz indireta
const COR_FOGO := Vector3(1.0, 0.60, 0.31)
const COR_VELA := Vector3(1.0, 0.62, 0.32)
## Plantas: recorte pela transparência, duas faces e vento (metros por metro de altura).
const FOLHAGEM := {"nettle_plant": 0.05, "fern_02": 0.05, "grass_medium_01": 0.10, "shrub_02": 0.035, "galho": 0.004,
	"periwinkle_plant": 0.03, "weed_plant_02": 0.05, "capim": 0.13, "junco": 0.05, "hera": 0.012}

## O que fica ao ar livre cria musgo.
const MUSGO := {"muro": 0.75, "telha": 0.6, "caiado": 0.35, "viga": 0.25, "entulho": 0.75, "tronco": 0.65, "carvalho": 0.8, "palha": 0.55, "rock_moss_set_02": 0.4, "dead_tree_trunk": 0.6, "tree_stump_01": 0.5,
	"laje": 0.45, "rock_moss_set_01": 0.55, "root_cluster_01": 0.7, "pine_roots_a": 0.35, "pine_roots_b": 0.35, "dead_tree_trunk_02": 0.8, "tabuas": 0.0}

static var leve := RenderingServer.get_current_rendering_method() == "gl_compatibility"

var musgo := MUSGO          ## cada região pode acrescentar os seus
var _dados: Dictionary
var _feitos := {}
var _fora: bool


func _init(dados: Dictionary, ao_ar_livre := false) -> void:
	_dados = dados
	_fora = ao_ar_livre


## Troca os materiais de todas as malhas dentro do nó.
func vestir(raiz: Node) -> void:
	for m: MeshInstance3D in raiz.find_children("*", "MeshInstance3D", true, false):
		vestir_malha(m.mesh)


func vestir_malha(m: Mesh) -> void:
	for i in m.get_surface_count():
		m.surface_set_material(i, material(m.surface_get_material(i).resource_name))


func material(nome: String) -> ShaderMaterial:
	if _feitos.has(nome):
		return _feitos[nome]
	var d: Dictionary = _dados[nome]
	var m := ShaderMaterial.new()
	_feitos[nome] = m
	m.resource_name = nome
	m.shader = Leveza.shader("res://shaders/%s.gdshader" % ("folhagem" if FOLHAGEM.has(nome) else "cogumelo" if nome == "cogumelo" else "cenario"), _fora)
	texturas(m, d.tex)
	m.set_shader_parameter("fora", 1.0 if _fora else 0.0)
	m.set_shader_parameter("tinta", Vector3(d.cor[0], d.cor[1], d.cor[2]))
	m.set_shader_parameter("aspereza", d.aspereza)
	m.set_shader_parameter("metal", d.metal)
	# o ganho 4 vem do Blender (exporta.py)
	m.set_shader_parameter("f_fogo", FOGO / 4.0 * REBATIDA * (2.5 if leve else 1.0))
	m.set_shader_parameter("f_vela", VELAS * (1.8 if leve else 1.0))
	m.set_shader_parameter("cor_fogo", COR_FOGO)
	m.set_shader_parameter("cor_vela", COR_VELA)
	if leve:                     # este modo soma as luzes de outro jeito e escurece as sombras
		m.set_shader_parameter("minima", Vector3(0.26, 0.27, 0.30))
	if FOLHAGEM.has(nome):
		m.set_shader_parameter("vento", FOLHAGEM[nome])
		m.set_shader_parameter("contraluz", 0.35)
	elif musgo.has(nome):
		m.set_shader_parameter("musgo", musgo[nome])
	match nome:
		"tabuas", "galho":       # quinas finas do telhado e agulhas cintilavam
			m.set_shader_parameter("brilho", 0.0)
		"brasa":
			m.set_shader_parameter("brasa", 5.0)
		"cera":
			m.set_shader_parameter("f_vela", 2.5 * VELAS)
	return m


func texturas(m: ShaderMaterial, pasta: String, fim := "") -> void:
	if pasta == "":
		return
	for par in [["cor", "cor"], ["relevo", "normal"], ["orm", "orm"], ["alfa", "alfa"]]:
		for ext in [".jpg", ".png"]:
			var a: String = TEXTURAS + pasta + "/" + par[1] + ext
			if ResourceLoader.exists(a):
				m.set_shader_parameter(par[0] + fim, load(a))


func dados(nome: String) -> Dictionary:
	return _dados[nome]
