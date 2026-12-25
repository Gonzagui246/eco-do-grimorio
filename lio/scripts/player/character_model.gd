## Acabamento dos materiais que o GLB não carrega: pele, cabelo e tecido.
extends Node3D

const SOMBRA := preload("res://scripts/player/sombra_do_lio.gd")

const NOVO := "res://assets/characters/lio/lio_novo.glb"

## Quem é o Lio no jogo inteiro. Para voltar ao antigo (lio.glb, que continua guardado), basta pôr false aqui.
const USA_O_NOVO := true

## Para comparar sem mexer aqui: --lio-antigo ou --lio-novo na linha de comando, LIO=antigo ou LIO=novo no ambiente, F2 no Campo de prova.
static var novo := _quem()

static var _cena_nova: PackedScene     ## fica na memória: ler o arquivo de novo parava o jogo por 5 s

var _guardadas := {}                  ## malhas do Lio atual, para voltar
var _fios: ShaderMaterial             ## cabelo e barba fio a fio (fios.gdshader)
var _novas: Array[MeshInstance3D] = []
var _saia: SaiaColide                 ## só o Lio novo precisa
var _antes := Vector3.INF
var _vel := Vector3.ZERO
var _arrasto := Vector3.ZERO


static func _quem() -> bool:
	var args := OS.get_cmdline_user_args()
	if "--lio-antigo" in args or OS.get_environment("LIO") == "antigo":
		return false
	return USA_O_NOVO or "--lio-novo" in args or OS.get_environment("LIO") == "novo"


func _ready() -> void:
	if novo and _e_o_lio():
		trocar(true)
	else:
		vestir()


## O senhor da casa usa este mesmo roteiro, com outras malhas: ele fica como está.
func _e_o_lio() -> bool:
	var e: Skeleton3D = find_child("Skeleton3D", true, false)
	return e and e.find_bone("Saia0_0") >= 0 and find_child("LioTecido", true, false) != null


## Só as malhas mudam: os ossos e os gestos são os mesmos nos dois.
func trocar(para_novo: bool) -> void:
	# o lio_novo.glb não vai para o GitHub (é grande demais): sem ele, o jogo segue com o Lio antigo
	if para_novo and not _cena_nova and ResourceLoader.exists(NOVO):
		_cena_nova = load(NOVO)
	novo = para_novo and _cena_nova != null
	var outra: Node = _cena_nova.instantiate() if novo else null
	for m in _novas:
		m.free()
	_novas.clear()
	for m: MeshInstance3D in find_children("Lio*", "MeshInstance3D", true, false):
		if not _guardadas.has(m.name):
			_guardadas[m.name] = [m.mesh, m.skin]
		var n: MeshInstance3D = outra.find_child(m.name, true, false) if outra else null
		m.material_override = null
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		m.mesh = n.mesh if n else _guardadas[m.name][0]
		m.skin = n.skin if n else _guardadas[m.name][1]
	if outra:
		_pecas_a_mais(outra)
		outra.free()
	if novo and not _saia:
		_saia = SaiaColide.new()
		(find_child("Skeleton3D", true, false) as Skeleton3D).add_child(_saia)
	if _saia:
		_saia.active = novo
	vestir()


## Cabeça, córnea e fios de perto: peças que o Lio atual não tem.
func _pecas_a_mais(outra: Node) -> void:
	var junto: MeshInstance3D = find_child("LioTecido", true, false)
	for n: MeshInstance3D in outra.find_children("Lio*", "MeshInstance3D", true, false):
		if _guardadas.has(n.name):
			continue
		var m: MeshInstance3D = junto.duplicate()
		m.name = n.name
		m.mesh = n.mesh
		m.skin = n.skin
		junto.get_parent().add_child(m)
		_novas.append(m)


## Acerta o material de cada malha. O estúdio de fotos chama de novo depois de trocar as malhas pela prévia.
func vestir() -> void:
	RostoNovo.cabelo_longe(self)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		m.extra_cull_margin = 0.6
		var rosto := RostoNovo.vestir(m)
		if rosto:
			if m.name == "LioPelo":
				_fios = rosto
			continue
		if RoupaNova.vestir(m):
			continue
		if m.name.begins_with("LioPelo") and m.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
			_fio_a_fio(m)
			continue
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:
				_ajustar(mat)
				if MateriaisCenario.leve and mat.resource_name in ["LioTecido", "LioCachecol"]:        # sem sombra no corpo, o brilho virava pontos na imagem pequena
					mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
					mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	SOMBRA.em(self)


func _fio_a_fio(m: MeshInstance3D) -> void:
	_fios = ShaderMaterial.new()
	_fios.shader = load("res://shaders/fios.gdshader")
	m.material_override = _fios
	if _saia:                            # o Lio novo: cinza-escuro, fosco, com menos diferença entre um fio e outro
		_fios.set_shader_parameter("escuro", Color(0.17, 0.165, 0.16))
		_fios.set_shader_parameter("claro", Color(0.42, 0.41, 0.40))
		_fios.set_shader_parameter("cinza", Color(0.60, 0.595, 0.58))
		_fios.set_shader_parameter("brilho", 0.45)
	if MateriaisCenario.leve:
		if not m.mesh.has_meta("ralo"):      # no celular já vem assim (celular/recorta.gd)
			m.mesh = Leveza.ralear(m.mesh, 4)
		_fios.set_shader_parameter("engrossa", 2.4)
	m.lod_bias = 100.0                    # simplificar a malha arrancaria fios inteiros
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## As pontas ficam um pouco para trás quando ele arranca, vira ou para.
func _process(dt: float) -> void:
	if not _fios or dt <= 0.0:
		return
	var p := global_position + global_basis.z * 0.2           # o ponto à frente faz a virada também mexer o cabelo
	if _antes.distance_to(p) > 1.0:
		_antes = p
	var v := ((p - _antes) / dt).limit_length(8.0)
	_antes = p
	_vel = _vel.lerp(v, 1.0 - exp(-10.0 * dt))
	_arrasto = _arrasto.lerp((-_vel * 0.0055).limit_length(0.035), 1.0 - exp(-7.0 * dt))
	_fios.set_shader_parameter("arrasto", _arrasto)


func _ajustar(mat: StandardMaterial3D) -> void:
	match mat.resource_name:
		"LioPele":
			mat.subsurf_scatter_enabled = true
			mat.subsurf_scatter_strength = 0.07
			mat.subsurf_scatter_skin_mode = true
		"LioPelo":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.50
			mat.metallic_specular = 0.35
		"LioTecido":
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic_specular = 0.25
		"LioCachecol":                                  # a barra desfiada é recorte na textura
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.45
			mat.metallic_specular = 0.18
		"LioTraje":
			mat.metallic_specular = 0.38
		"LioCouro":                                     # couro velho e seco: sem o brilho branco da lua na bolsa
			mat.metallic_specular = 0.28
