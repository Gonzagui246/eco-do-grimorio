## Acabamento dos materiais que o GLB não carrega: pele, cabelo e tecido.
extends Node3D

const SOMBRA := preload("res://scripts/player/sombra_do_lio.gd")

var _fios: ShaderMaterial             ## cabelo e barba fio a fio (fios.gdshader)
var _antes := Vector3.INF
var _vel := Vector3.ZERO
var _arrasto := Vector3.ZERO


func _ready() -> void:
	vestir()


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
	if MateriaisCenario.leve:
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
