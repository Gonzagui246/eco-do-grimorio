class_name RostoNovo
## Rosto do Lio novo no jogo: pele, olhos, córnea e fios feitos a partir do modelo do Blender (lio/blender/rosto_jogo).
## `vestir` devolve o material quando a malha é uma das peças do rosto novo, e null quando não é.

const PASTA := "res://assets/characters/lio/rosto/"
const PERTO := 3.2                    ## até esta distância da câmera aparecem todos os fios

static var _guardados := {}


static func vestir(m: MeshInstance3D) -> ShaderMaterial:
	var nome := String(m.name)
	if not nome in ["LioCabeca", "LioOlho", "LioCornea", "LioPelo", "LioPeloPerto"] or not e_novo(m):
		return null
	var mat: ShaderMaterial
	match nome:
		"LioCabeca":
			mat = _material("pele_lio", {"cor": "rosto_cor", "relevo": "rosto_normal", "mapa": "rosto_mapa"})
		"LioOlho":
			mat = _material("olho_lio", {"cor": "olho_cor"})
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"LioCornea":
			mat = _material("cornea_lio", {})
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_:
			mat = _material("fios_lio", {})
			m.lod_bias = 100.0                # simplificar a malha arrancaria fios inteiros
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if nome == "LioPeloPerto":
				m.visible = not MateriaisCenario.leve
				m.visibility_range_end = PERTO
	m.material_override = mat
	return mat


## As peças novas têm cor por vértice; os olhos antigos não têm. O cabelo só é novo ao lado da cabeça nova.
static func e_novo(m: MeshInstance3D) -> bool:
	if not m.mesh or not m.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
		return false
	return m.name != "LioPelo" or m.get_parent().has_node("LioCabeca")


static func _material(sombreador: String, texturas: Dictionary) -> ShaderMaterial:
	if not _guardados.has(sombreador):
		var mat := ShaderMaterial.new()
		mat.resource_name = sombreador
		mat.shader = load("res://shaders/%s.gdshader" % sombreador)
		for k: String in texturas:
			mat.set_shader_parameter(k, load(PASTA + texturas[k] + ".png"))
		_guardados[sombreador] = mat
	return _guardados[sombreador]
