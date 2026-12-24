class_name RoupaNova
## Roupa do Lio novo no jogo: pano, couro, cordas e franjas feitos a partir do modelo do Blender (lio/blender/roupa_jogo).
## `vestir` devolve o material quando a malha é uma das peças novas, e null quando não é.

const PASTA := "res://assets/characters/lio/roupa/"
const PERTO := 1.4                    ## até esta distância da câmera aparece a penugem do pano; dali em diante o fio já não cabe num ponto da tela

const FOLHAS := {"LioCachecol": "cachecol", "LioTecido": "tecido", "LioCouro": "couro"}

## O reflexo do Godot sai mais forte que o do Blender; medido com a mesma luz e a mesma câmera.
const BRILHO := {"LioCachecol": 0.9, "LioTecido": 1.0, "LioCouro": 0.76}

static var _guardados := {}


static func vestir(m: MeshInstance3D) -> ShaderMaterial:
	var nome := String(m.name)
	if not (nome in FOLHAS or nome in ["LioTraje", "LioFiapos", "LioFiaposPerto"]):
		return null
	if not e_nova(m):
		if m.material_override in _guardados.values():        # voltou para a roupa antiga
			m.material_override = null
		return null
	var mat: ShaderMaterial
	if nome in FOLHAS:
		mat = _material(nome, "roupa_lio")
		if not mat.get_shader_parameter("cor"):
			var fim := "_leve.png" if MateriaisCenario.leve else ".png"
			for k: String in ["cor", "mapa"]:
				mat.set_shader_parameter(k, load(PASTA + FOLHAS[nome] + "_" + k + fim))
			mat.set_shader_parameter("relevo", load(PASTA + FOLHAS[nome] + "_normal" + fim))
			mat.set_shader_parameter("brilho", BRILHO[nome])
			if MateriaisCenario.leve:
				mat.set_shader_parameter("trama_cor", 0.0)
			else:
				mat.set_shader_parameter("tramas", load(PASTA + "tramas.png"))
		if MateriaisCenario.leve:
			m.lod_bias = 0.25                 # troca antes pela malha mais simples
	elif nome == "LioTraje":
		mat = _material(nome, "corda_lio")
	else:
		mat = _material("LioFiapos", "fiapo_lio")
		m.lod_bias = 100.0                # simplificar a malha arrancaria fios inteiros
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if nome == "LioFiaposPerto":
			m.visible = not MateriaisCenario.leve
			m.visibility_range_end = PERTO
		elif MateriaisCenario.leve:
			if not m.mesh.has_meta("leve"):
				m.mesh = Leveza.ralear(m.mesh, 3)
				m.mesh.set_meta("leve", true)
			mat.set_shader_parameter("engrossa", 2.0)
	m.material_override = mat
	var arvore := Engine.get_main_loop() as SceneTree
	if arvore:
		ajustar(arvore.root)
	return mat


## Quantas amostras o MSAA da tela tem é o que diz até onde um fio pode afinar. A Fluidez chama quando muda o MSAA.
static func ajustar(janela: Viewport) -> void:
	if _guardados.has("LioFiapos"):
		(_guardados["LioFiapos"] as ShaderMaterial).set_shader_parameter("amostras", float(1 << janela.msaa_3d))


## As peças novas têm cor e segunda UV; as antigas não têm.
static func e_nova(m: MeshInstance3D) -> bool:
	if not m.mesh:
		return false
	var f: int = m.mesh.surface_get_format(0)
	return (f & Mesh.ARRAY_FORMAT_COLOR) != 0 and (f & Mesh.ARRAY_FORMAT_TEX_UV2) != 0


static func _material(chave: String, sombreador: String) -> ShaderMaterial:
	if not _guardados.has(chave):
		var mat := ShaderMaterial.new()
		mat.resource_name = chave
		mat.shader = load("res://shaders/%s.gdshader" % sombreador)
		_guardados[chave] = mat
	return _guardados[chave]
