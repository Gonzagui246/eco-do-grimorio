## Modo leve (jogar_lio.bat leve), para PC com vídeo integrado. No modo normal nada daqui é usado.
## Reduz a resolução só da cena 3D (menus e legendas continuam nítidos) e a ajusta sozinho pelos quadros por segundo.
class_name Leveza
extends Node

const LINHAS := 480.0               ## altura da imagem 3D ao começar
const LINHAS_MIN := [340.0, 300.0, 250.0]      ## por aperto
const LINHAS_MAX := 720.0
const FPS_BAIXO := 27.0             ## abaixo disto a imagem 3D diminui
const FPS_FOLGA := 48.0             ## acima disto ela pode crescer
const ERRO_LOD := [4.0, 7.0, 11.0]  ## por aperto: tolerância, em pontos da tela, para trocar malha detalhada por simples
const MALHA := [1.0, 2.2, 3.6]      ## por aperto: quantas vezes mais grosseiras as malhas do cenário podem ser
const PLANTAS := [1.0, 0.7, 0.45]   ## por aperto: fração da distância em que o mato ainda é desenhado
const PACIENCIA := 4                ## quantas medidas ruins seguidas, já na menor imagem, até apertar mais
const GUARDA := "user://leveza.cfg"

## 0 = o modo leve de sempre; 1 e 2 cortam mais. Sobe sozinho no PC que não dá conta e fica guardado para a próxima vez.
## APERTO=0..2 no ambiente força um deles.
static var aperto := _guardado()

static var _shaders := {}

var linhas := LINHAS
var _tempo := 0.0
var _quadros := 0
var _folga := 0
var _sofre := 0
var _relato := 0.0


static func _guardado() -> int:
	if OS.has_environment("APERTO"):
		return clampi(OS.get_environment("APERTO").to_int(), 0, 2)
	var c := ConfigFile.new()
	return clampi(int(c.get_value("leve", "aperto", 0)), 0, 2) if c.load(GUARDA) == OK else 0


## O desvio aceito numa malha de cenário, já com o aperto deste PC. Vale para o que ainda vai ser montado.
static func erro(e: float) -> float:
	return e * MALHA[aperto]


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
	get_tree().node_added.connect(_mato)
	for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		_mato(n)
	v.mesh_lod_threshold = ERRO_LOD[aperto]
	v.anisotropic_filtering_level = Viewport.ANISOTROPY_2X
	v.size_changed.connect(_aplicar)
	_aplicar()


## O mato entra na árvore já com a distância dele; aqui ela encurta conforme o aperto. As árvores ficam: a névoa as fecha.
func _mato(n: Node) -> void:
	var m := n as MultiMeshInstance3D
	if not m or m.layers == Mundo.CAMADA_MATA or m.visibility_range_end <= 0.0:
		return
	if not m.has_meta("alcance"):
		m.set_meta("alcance", m.visibility_range_end)
	m.visibility_range_end = float(m.get_meta("alcance")) * PLANTAS[aperto]


func _apertar(para: int) -> void:
	aperto = para
	_sofre = 0
	_folga = 0
	get_viewport().mesh_lod_threshold = ERRO_LOD[aperto]
	for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
		_mato(n)
	print("leve: aperto %d" % aperto)
	if not OS.has_environment("APERTO"):
		var c := ConfigFile.new()
		c.set_value("leve", "aperto", aperto)
		c.save(GUARDA)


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
		print("leve: %.0f quadros por segundo, imagem 3D com %d linhas, aperto %d" % [fps, linhas, aperto])
	var antes := linhas
	if fps < FPS_BAIXO:
		_sofre = _sofre + 1 if linhas <= LINHAS_MIN[aperto] else 0
		linhas = maxf(LINHAS_MIN[aperto], linhas - 40.0)
		_folga = 0
		if _sofre >= PACIENCIA and aperto < 2:
			_apertar(aperto + 1)
	elif fps > FPS_FOLGA:
		_sofre = 0
		_folga += 1
		if _folga >= 4:                 # só cresce depois de um bom tempo de folga, para não ficar indo e voltando
			if linhas >= LINHAS_MAX and aperto > 0:
				_apertar(aperto - 1)
			linhas = minf(LINHAS_MAX, linhas + 40.0)
			_folga = 0
	else:
		_sofre = 0
		_folga = 0
	if linhas != antes:
		_aplicar()
