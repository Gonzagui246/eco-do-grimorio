## Céu, névoa e luz do sol ou da lua. Uma hora do dia passa para a outra aos poucos.
class_name Atmosfera
extends Node3D

## ceu/longe: luz calculada que o céu dá aos cenários e às árvores distantes; vivo: luz ambiente do Lio.
## leve: quanto a névoa clareia no modo leve, que não tem os feixes.
## fora: quanto da luz mínima (rgb) e do céu (a) sobra ao ar livre; ar: névoa que as luzes atravessam (densidade, cor e força da lua nela).
const CONTATO := 1.6                ## força do sombreado de contato dentro de casa
const HORAS := {
	"entardecer": {
		"topo": Color(0.115, 0.145, 0.175), "horizonte": Color(0.27, 0.30, 0.32), "nevoa": Color(0.165, 0.205, 0.235), "fim": 40.0, "leve": 1.5,
		"astro": Color(0.80, 0.89, 0.96), "energia": 1.1, "ceu": Vector3(5.6, 5.9, 6.2), "longe": Vector3(0.25, 0.28, 0.295),
		"vivo": Color(0.60, 0.67, 0.74), "vivo_e": 0.75, "saturacao": 0.88, "satur_fora": 0.78, "bancos": Color(0.27, 0.30, 0.32),
		"fora": Color(0.75, 0.80, 0.85, 0.50), "vivo_fora": 0.50, "ar": 0.015, "ar_cor": Color(0.78, 0.90, 1.0), "ar_astro": 0.9, "contraste": 1.10, "vinheta": 0.50, "luar": 1.6},
	# a mata depois de um dia de caminhada: ainda se vê longe entre os troncos
	"tarde": {
		"topo": Color(0.200, 0.240, 0.275), "horizonte": Color(0.46, 0.46, 0.44), "nevoa": Color(0.300, 0.330, 0.340), "fim": 78.0, "leve": 1.2,
		"astro": Color(1.0, 0.88, 0.70), "energia": 1.7, "ceu": Vector3(9.0, 9.3, 9.2), "longe": Vector3(0.36, 0.38, 0.38),
		"vivo": Color(0.70, 0.70, 0.68), "vivo_e": 0.9, "saturacao": 0.94, "satur_fora": 0.84, "bancos": Color(0.36, 0.38, 0.38),
		"fora": Color(1.05, 1.03, 0.98, 0.55), "vivo_fora": 0.62, "ar": 0.010, "ar_cor": Color(1.0, 0.95, 0.85), "ar_astro": 1.0, "contraste": 1.08, "vinheta": 0.40, "luar": 2.0},
	"crepusculo": {
		"topo": Color(0.040, 0.058, 0.080), "horizonte": Color(0.120, 0.155, 0.185), "nevoa": Color(0.100, 0.135, 0.160), "fim": 34.0, "leve": 2.3,
		"astro": Color(0.74, 0.84, 0.94), "energia": 0.65, "ceu": Vector3(2.5, 2.95, 3.6), "longe": Vector3(0.105, 0.135, 0.160),
		"vivo": Color(0.52, 0.60, 0.72), "vivo_e": 0.6, "saturacao": 0.90, "satur_fora": 0.80, "bancos": Color(0.13, 0.17, 0.20),
		"fora": Color(0.50, 0.55, 0.62, 0.42), "vivo_fora": 0.32, "ar": 0.028, "ar_cor": Color(0.86, 0.94, 1.0), "ar_astro": 1.2, "contraste": 1.05, "vinheta": 0.52, "luar": 1.6},
	"noite": {
		"topo": Color(0.010, 0.017, 0.026), "horizonte": Color(0.048, 0.074, 0.094), "nevoa": Color(0.036, 0.058, 0.075), "fim": 30.0, "leve": 3.4,
		"astro": Color(0.70, 0.84, 0.96), "energia": 0.62, "ceu": Vector3(1.18, 1.97, 3.28), "longe": Vector3(0.028, 0.045, 0.058),
		"vivo": Color(0.50, 0.56, 0.68), "vivo_e": 0.45, "saturacao": 0.95, "satur_fora": 0.85, "bancos": Color(0.050, 0.078, 0.098),
		"fora": Color(0.26, 0.31, 0.36, 0.34), "vivo_fora": 0.16, "ar": 0.034, "ar_cor": Color(0.84, 0.94, 1.0), "ar_astro": 1.1, "contraste": 1.0, "vinheta": 0.60, "luar": 1.7},
	# a lua sai de trás das nuvens: o que se levanta da água vira silhueta contra a névoa clara
	"luar": {
		"topo": Color(0.092, 0.134, 0.176), "horizonte": Color(0.120, 0.168, 0.215), "nevoa": Color(0.082, 0.124, 0.162), "fim": 46.0, "leve": 2.5,
		"astro": Color(0.76, 0.87, 1.0), "energia": 1.25, "ceu": Vector3(2.4, 3.4, 4.9), "longe": Vector3(0.066, 0.096, 0.124),
		"vivo": Color(0.52, 0.60, 0.74), "vivo_e": 0.66, "saturacao": 0.95, "satur_fora": 0.86, "bancos": Color(0.100, 0.145, 0.190),
		"fora": Color(0.50, 0.58, 0.67, 0.42), "vivo_fora": 0.30, "ar": 0.027, "ar_cor": Color(0.84, 0.94, 1.0), "ar_astro": 1.3, "contraste": 1.04, "vinheta": 0.50, "luar": 3.0},
	# a noite acabando: cinza-azulado, com um fio de claridade morna rente ao chão
	"amanhecer": {
		"topo": Color(0.165, 0.205, 0.250), "horizonte": Color(0.430, 0.425, 0.410), "nevoa": Color(0.255, 0.290, 0.320), "fim": 38.0, "leve": 1.4,
		"astro": Color(0.98, 0.88, 0.78), "energia": 1.0, "ceu": Vector3(7.4, 8.1, 9.0), "longe": Vector3(0.31, 0.34, 0.37),
		"vivo": Color(0.60, 0.67, 0.76), "vivo_e": 0.8, "saturacao": 0.88, "satur_fora": 0.76, "bancos": Color(0.38, 0.41, 0.44),
		"fora": Color(0.98, 1.04, 1.12, 0.62), "vivo_fora": 0.62, "ar": 0.022, "ar_cor": Color(0.96, 0.96, 0.96), "ar_astro": 1.2, "contraste": 1.08, "vinheta": 0.42, "luar": 1.7},
	# na montanha o ar é mais limpo: vê-se o templo inteiro contra o paredão
	"templo": {
		"topo": Color(0.018, 0.030, 0.050), "horizonte": Color(0.085, 0.125, 0.170), "nevoa": Color(0.058, 0.090, 0.124), "fim": 84.0, "leve": 2.4,
		"astro": Color(0.68, 0.82, 0.98), "energia": 0.70, "ceu": Vector3(1.75, 2.55, 3.75), "longe": Vector3(0.050, 0.075, 0.098),
		"vivo": Color(0.50, 0.58, 0.72), "vivo_e": 0.5, "saturacao": 0.95, "satur_fora": 0.88, "bancos": Color(0.070, 0.105, 0.140),
		"fora": Color(0.40, 0.48, 0.56, 0.40), "vivo_fora": 0.22, "ar": 0.016, "ar_cor": Color(0.80, 0.92, 1.0), "ar_astro": 1.0, "contraste": 1.02, "vinheta": 0.55, "luar": 1.5},
	# do alto da montanha o ar é limpo e se vê longe
	"cinzas_alto": {
		"topo": Color(0.026, 0.034, 0.050), "horizonte": Color(0.150, 0.118, 0.108), "nevoa": Color(0.066, 0.064, 0.076), "fim": 260.0, "leve": 2.0,
		"astro": Color(0.68, 0.80, 0.96), "energia": 0.62, "ceu": Vector3(2.1, 2.55, 3.45), "longe": Vector3(0.054, 0.066, 0.086),
		"vivo": Color(0.56, 0.58, 0.68), "vivo_e": 0.55, "saturacao": 0.98, "satur_fora": 0.94, "bancos": Color(0.085, 0.082, 0.092),
		"fora": Color(0.50, 0.54, 0.62, 0.46), "vivo_fora": 0.26, "ar": 0.006, "ar_cor": Color(0.96, 0.92, 0.90), "ar_astro": 0.6, "contraste": 1.04, "vinheta": 0.52, "luar": 1.7},
	# a aldeia queimada: noite azul em cima, e a fumaça baixa tingida pelo que ainda arde
	"cinzas": {
		"topo": Color(0.026, 0.034, 0.050), "horizonte": Color(0.150, 0.118, 0.108), "nevoa": Color(0.080, 0.074, 0.082), "fim": 128.0, "leve": 2.2,
		"astro": Color(0.68, 0.80, 0.96), "energia": 0.56, "ceu": Vector3(2.0, 2.45, 3.30), "longe": Vector3(0.054, 0.066, 0.086),
		"vivo": Color(0.56, 0.58, 0.68), "vivo_e": 0.55, "saturacao": 0.96, "satur_fora": 0.90, "bancos": Color(0.105, 0.098, 0.106),
		"fora": Color(0.42, 0.46, 0.54, 0.42), "vivo_fora": 0.24, "ar": 0.016, "ar_cor": Color(0.96, 0.92, 0.90), "ar_astro": 0.62, "contraste": 1.04, "vinheta": 0.54, "luar": 1.7},
}

var hora := "noite"
var ambiente := Environment.new()
var astro := DirectionalLight3D.new()
var luares: Array[SpotLight3D] = []             ## contraluz das clareiras (arredores.gd)
var bancos: Array[StandardMaterial3D] = []      ## névoa baixa, pintada junto com o céu
var _ceu := ProceduralSkyMaterial.new()
var _atual: Dictionary
var _vinheta := ColorRect.new()     ## bordas da tela mais escuras, abaixo das legendas
var dentro := 1.0                   ## 1 = Lio dentro de casa (luz de sempre), 0 = lá fora
var visto := 1.0                    ## o mesmo para a câmera: muda a cor e as bordas da imagem


func _init(direcao: Vector3) -> void:
	_ceu.sky_curve = 0.22
	_ceu.sun_angle_max = 0.0
	var e := ambiente
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.radiance_size = Sky.RADIANCE_SIZE_32       # nada reflete o céu, e ele é refeito enquanto a hora muda
	e.sky.sky_material = _ceu
	# o cenário ignora a luz ambiente (já calculada); ela só atinge o Lio
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.ssao_enabled = not MateriaisCenario.leve
	e.ssao_radius = 0.5
	e.ssao_intensity = CONTATO
	e.ssao_light_affect = 0.25
	e.glow_enabled = true
	e.glow_intensity = 0.55
	e.glow_bloom = 0.03
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	e.fog_mode = Environment.FOG_MODE_DEPTH
	e.fog_density = 1.0
	e.fog_depth_begin = 5.5
	e.fog_depth_curve = 0.75
	e.fog_sky_affect = 0.75
	if not MateriaisCenario.leve:
		# a lua desenha feixes ao passar pelas copas
		e.fog_density = 0.78
		e.volumetric_fog_enabled = true
		e.volumetric_fog_length = 44.0
		e.volumetric_fog_detail_spread = 1.6
		e.volumetric_fog_anisotropy = 0.55
		e.volumetric_fog_ambient_inject = 0.0
		e.volumetric_fog_sky_affect = 0.6
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.0
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var camada := CanvasLayer.new()
	camada.layer = 1
	add_child(camada)
	_vinheta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vinheta.material = ShaderMaterial.new()
	(_vinheta.material as ShaderMaterial).shader = load("res://shaders/vinheta.gdshader")
	camada.add_child(_vinheta)
	astro.basis = Basis.looking_at(direcao)
	astro.light_angular_distance = 1.0
	astro.shadow_enabled = not MateriaisCenario.leve        # redesenhava a mata e a casa inteiras
	if MateriaisCenario.leve:           # na imagem pequena o brilho viraria pontos brancos
		astro.light_specular = 0.08
	astro.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA        # quem tapa a lua é a casa por fora
	astro.directional_shadow_max_distance = 34.0
	astro.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	astro.directional_shadow_blend_splits = true
	add_child(astro)


## Aplica de novo a hora atual: para luzes e névoas que acabaram de nascer.
func repor() -> void:
	if not _atual.is_empty():
		aplicar(_atual)


## Muda a hora do dia em `s` segundos (0 = na hora).
func mudar(nova: String, s := 0.0) -> void:
	hora = nova
	var de := _atual
	var para: Dictionary = HORAS[nova]
	if s <= 0.0 or de.is_empty():
		aplicar(para)
		return
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var m := {}
		for c: String in para:
			m[c] = lerp(de[c], para[c], k)
		aplicar(m), 0.0, 1.0, s)


func aplicar(h: Dictionary) -> void:
	_atual = h
	var claro := 1.0 if not MateriaisCenario.leve else 2.1        # sem os feixes, o modo leve precisa de mais luz no ar
	_ceu.sky_top_color = h.topo
	_ceu.sky_horizon_color = h.horizonte
	_ceu.ground_horizon_color = h.horizonte
	_ceu.ground_bottom_color = h.topo
	ambiente.ambient_light_color = h.vivo
	ambiente.fog_light_color = h.nevoa * (1.0 if not MateriaisCenario.leve else h.leve)
	ambiente.fog_depth_end = h.fim
	astro.light_color = h.astro
	astro.light_energy = h.energia * (1.0 if not MateriaisCenario.leve else 0.9)
	for l in luares:
		l.light_energy = h.get("luar", 0.0)
		l.light_color = h.astro
		l.visible = l.light_energy > 0.0
	for b in bancos:
		b.albedo_color = Color(h.bancos, b.albedo_color.a)
	ambiente.volumetric_fog_density = h.get("ar", 0.0)
	ambiente.volumetric_fog_albedo = h.get("ar_cor", Color.WHITE)
	astro.light_volumetric_fog_energy = h.get("ar_astro", 1.0)
	_lugar()
	var f: Color = h.get("fora", Color.WHITE)
	RenderingServer.global_shader_parameter_set("ao_ar_livre", Vector4(f.r, f.g, f.b, f.a) * claro)
	RenderingServer.global_shader_parameter_set("luz_ceu", h.ceu)
	RenderingServer.global_shader_parameter_set("luz_longe", h.longe * claro)


## O Lio (e a câmera) entram ou saem de casa.
func ficar_dentro(quem: float, camera: float) -> void:
	if _atual.is_empty() or (is_equal_approx(quem, dentro) and is_equal_approx(camera, visto)):
		return
	dentro = quem
	visto = camera
	_lugar()


## O que muda entre dentro e fora de casa: luz do Lio, cor e bordas da imagem.
func _lugar() -> void:
	var h := _atual
	ambiente.ambient_light_energy = lerpf(h.vivo_fora * (1.0 if not MateriaisCenario.leve else 2.0), h.vivo_e, dentro)
	if MateriaisCenario.leve:           # sem sombra, a lua atravessaria o telhado
		astro.light_cull_mask = 0xFFFFF & ~(Mundo.CAMADA_CASA | (1 | Mundo.CAMADA_VIVA if dentro > 0.5 else 0))
	ambiente.adjustment_saturation = lerpf(h.satur_fora, h.saturacao, visto)
	ambiente.adjustment_contrast = lerpf(h.contraste, 1.0, visto)
	(_vinheta.material as ShaderMaterial).set_shader_parameter("forca", h.vinheta * (1.0 - 0.85 * visto))
