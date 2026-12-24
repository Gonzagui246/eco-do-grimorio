class_name RostoNovo
## Rosto do Lio novo no jogo: pele, olhos, córnea e fios feitos a partir do modelo do Blender (lio/blender/rosto_jogo).
## `vestir` devolve o material quando a malha é uma das peças do rosto novo, e null quando não é.

const PASTA := "res://assets/characters/lio/rosto/"
const PERTO := 3.2                    ## até esta distância da câmera aparecem todos os fios

static var _guardados := {}


static func vestir(m: MeshInstance3D) -> ShaderMaterial:
	var nome := String(m.name)
	if not nome in ["LioCabeca", "LioOlho", "LioCornea", "LioPelo", "LioPeloPerto", "LioCilios"] or not e_novo(m):
		return null
	var mat: ShaderMaterial
	match nome:
		"LioCabeca":
			mat = _material("pele_lio", {"cor": "rosto_cor", "relevo": "rosto_normal", "mapa": "rosto_mapa"})
			Piscada.em(m)
			if MateriaisCenario.leve:
				m.lod_bias = 0.25             # troca antes pela malha mais simples
				mat.set_shader_parameter("barba", 1.0)        # menos fios: a pele por baixo fecha a barba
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
			elif nome == "LioPelo" and MateriaisCenario.leve:
				if not m.mesh.has_meta("leve"):
					m.mesh = Leveza.ralear(m.mesh, 3, 0.5)        # as sobrancelhas ficam inteiras
					m.mesh.set_meta("leve", true)
				mat.set_shader_parameter("engrossa", 2.5)
				mat.set_shader_parameter("ambiente", 1.3)     # no modo leve quase não há luz direta de costas: sem isto o cabelo vira uma mancha preta
	m.material_override = mat
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore:
		ajustar(arvore.root)
	return mat


## Com o alisamento em 4, o fio pode ter meio ponto da tela: cabelo, barba e sobrancelha ficam mais finos, como no Blender. A Fluidez chama quando muda o MSAA.
static func ajustar(janela: Viewport) -> void:
	if _guardados.has("fios_lio"):
		(_guardados["fios_lio"] as ShaderMaterial).set_shader_parameter("minimo_px", 0.5 if janela.msaa_3d >= Viewport.MSAA_4X else 0.95)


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
			mat.set_shader_parameter(k, load(PASTA + texturas[k] + ("_leve.png" if MateriaisCenario.leve else ".png")))
		_guardados[sombreador] = mat
	return _guardados[sombreador]
