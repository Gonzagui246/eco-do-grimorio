## Modo leve (jogar_lio.bat leve), para PC com vídeo integrado. No modo normal nada daqui é usado.
## Reduz a resolução só da cena 3D (menus e legendas continuam nítidos) e a ajusta sozinho pelos quadros por segundo.
class_name Leveza
extends Node

const LINHAS := 480.0               ## altura da imagem 3D ao começar
const LINHAS_MIN := 340.0
const LINHAS_MAX := 720.0
const FPS_BAIXO := 27.0             ## abaixo disto a imagem 3D diminui
const FPS_FOLGA := 48.0             ## acima disto ela pode crescer
const ERRO_LOD := 4.0               ## tolerância, em pontos da tela, para trocar malha detalhada por simples

static var _shaders := {}

var linhas := LINHAS
var _tempo := 0.0
var _quadros := 0
var _folga := 0
var _relato := 0.0


## O mesmo shader com LEVE definido; `fora` também define FORA (luz calculada por vértice).
static func shader(caminho: String, ao_ar_livre := false) -> Shader:
	if not MateriaisCenario.leve:
		return load(caminho)
	var chave := caminho + str(ao_ar_livre)
	if not _shaders.has(chave):
		var s := Shader.new()
		s.code = "#define LEVE\n" + ("#define FORA\n" if ao_ar_livre else "") + (load(caminho) as Shader).code
		_shaders[chave] = s
	return _shaders[chave]


## Fica com uma fita a cada tantas: o cabelo do Lio é feito fio a fio, e juntar vértices partiria os fios.
## `inteiro`: as fitas com UV2.y daqui para cima ficam todas.
static func ralear(m: Mesh, a_cada: int, inteiro := 2.0) -> ArrayMesh:
	var saida := ArrayMesh.new()
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var uv2 := PackedVector2Array()
		if inteiro <= 1.0:
			uv2 = a[Mesh.ARRAY_TEX_UV2]
		var fica := PackedInt32Array()
		var fio := 0
		var na_raiz := false
		for t in range(0, ind.size(), 3):
			var raiz := minf(uv[ind[t]].y, minf(uv[ind[t + 1]].y, uv[ind[t + 2]].y)) < 0.001
			if raiz and not na_raiz:
				fio += 1
			na_raiz = raiz
			if fio % a_cada == 0 or (uv2 and uv2[ind[t]].y >= inteiro):
				fica.append_array(ind.slice(t, t + 3))
		a[Mesh.ARRAY_INDEX] = fica
		saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		saida.surface_set_material(s, m.surface_get_material(s))
	return saida


## Copia da malha que já começa na versão simplificada cujo desvio não passa de `erro` metros.
## O Godot só troca de versão pela distância até a caixa da malha, e nas malhas grandes a câmera está sempre dentro dela.
## `so`: quais superfícies copiar (vazio = todas).
static func simplificar(m: Mesh, erro: float, so: Array = []) -> Mesh:
	var nova := ArrayMesh.new()
	nova.resource_name = m.resource_name
	for i: int in so if so else range(m.get_surface_count()):
		var d := RenderingServer.mesh_get_surface(m.get_rid(), i)
		var a := m.surface_get_arrays(i)
		var lods := {}
		for l: Dictionary in d.get("lods", []):
			var bytes: PackedByteArray = l.index_data
			var ind: PackedInt32Array
			if d.vertex_count > 65536:
				ind = bytes.to_int32_array()
			else:
				ind.resize(bytes.size() / 2)
				for k in ind.size():
					ind[k] = bytes.decode_u16(k * 2)
			if l.edge_length <= erro:
				a[Mesh.ARRAY_INDEX] = ind
			else:
				lods[l.edge_length] = ind
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, m.surface_get_format(i) & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS))
		nova.surface_set_material(-1 + nova.get_surface_count(), m.surface_get_material(i))
	return nova


func _ready() -> void:
	name = "Leveza"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v := get_viewport()
	v.msaa_3d = Viewport.MSAA_DISABLED
	v.mesh_lod_threshold = ERRO_LOD
	v.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
	v.size_changed.connect(_aplicar)
	_aplicar()


func _aplicar() -> void:
	var alto := float(get_window().size.y)
	get_viewport().scaling_3d_scale = clampf(linhas / maxf(alto, 1.0), 0.25, 1.0)


func _process(dt: float) -> void:
	_tempo += dt
	_quadros += 1
	_relato += dt
	if _tempo < 2.0:
		return
	var fps := _quadros / _tempo
	_tempo = 0.0
	_quadros = 0
	if _relato > 20.0:                  # fica no registro do jogo, para saber como cada PC se sai
		_relato = 0.0
		print("leve: %.0f quadros por segundo, imagem 3D com %d linhas" % [fps, linhas])
	var antes := linhas
	if fps < FPS_BAIXO:
		linhas = maxf(LINHAS_MIN, linhas - 40.0)
		_folga = 0
	elif fps > FPS_FOLGA:
		_folga += 1
		if _folga >= 4:                 # só cresce depois de um bom tempo de folga, para não ficar indo e voltando
			linhas = minf(LINHAS_MAX, linhas + 40.0)
			_folga = 0
	else:
		_folga = 0
	if linhas != antes:
		_aplicar()
