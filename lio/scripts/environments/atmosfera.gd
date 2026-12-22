## Céu, névoa e luz do sol ou da lua. Uma hora do dia passa para a outra aos poucos.
class_name Atmosfera
extends Node3D

## ceu/longe: luz calculada que o céu dá aos cenários e às árvores distantes; vivo: luz ambiente do Lio.
const HORAS := {
	"entardecer": {
		"topo": Color(0.20, 0.25, 0.31), "horizonte": Color(0.46, 0.49, 0.52), "nevoa": Color(0.40, 0.43, 0.46), "fim": 46.0,
		"astro": Color(1.0, 0.86, 0.72), "energia": 2.1, "ceu": Vector3(5.6, 5.9, 6.2), "longe": Vector3(0.52, 0.56, 0.58),
		"vivo": Color(0.66, 0.70, 0.76), "vivo_e": 0.75, "saturacao": 0.88, "bancos": Color(0.46, 0.49, 0.52)},
	"crepusculo": {
		"topo": Color(0.085, 0.115, 0.165), "horizonte": Color(0.25, 0.30, 0.37), "nevoa": Color(0.225, 0.28, 0.35), "fim": 38.0,
		"astro": Color(0.70, 0.74, 0.95), "energia": 0.9, "ceu": Vector3(2.5, 2.95, 3.6), "longe": Vector3(0.24, 0.30, 0.38),
		"vivo": Color(0.56, 0.62, 0.74), "vivo_e": 0.6, "saturacao": 0.90, "bancos": Color(0.25, 0.30, 0.38)},
	"noite": {
		"topo": Color(0.030, 0.052, 0.095), "horizonte": Color(0.150, 0.240, 0.345), "nevoa": Color(0.150, 0.240, 0.345), "fim": 30.0,
		"astro": Color(0.42, 0.62, 1.0), "energia": 1.05, "ceu": Vector3(1.18, 1.97, 3.28), "longe": Vector3(0.10, 0.17, 0.27),
		"vivo": Color(0.50, 0.56, 0.68), "vivo_e": 0.45, "saturacao": 0.95, "bancos": Color(0.16, 0.24, 0.34)},
}

var hora := "noite"
var ambiente := Environment.new()
var astro := DirectionalLight3D.new()
var bancos: Array[StandardMaterial3D] = []      ## névoa baixa, pintada junto com o céu
var _ceu := ProceduralSkyMaterial.new()
var _atual: Dictionary


func _init(direcao: Vector3) -> void:
	_ceu.sky_curve = 0.22
	_ceu.sun_angle_max = 0.0
	var e := ambiente
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = _ceu
	# o cenário ignora a luz ambiente (já calculada); ela só atinge o Lio
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.5
	e.ssao_enabled = true
	e.ssao_radius = 0.5
	e.ssao_intensity = 1.6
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
	e.adjustment_enabled = true
	e.adjustment_contrast = 1.0
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	astro.basis = Basis.looking_at(direcao)
	astro.light_angular_distance = 1.0
	astro.shadow_enabled = true
	astro.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_CASA        # quem tapa a lua é a casa por fora
	astro.directional_shadow_max_distance = 26.0
	astro.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	astro.directional_shadow_blend_splits = true
	add_child(astro)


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
	_ceu.sky_top_color = h.topo
	_ceu.sky_horizon_color = h.horizonte
	_ceu.ground_horizon_color = h.horizonte
	_ceu.ground_bottom_color = h.topo
	ambiente.ambient_light_color = h.vivo
	ambiente.ambient_light_energy = h.vivo_e
	ambiente.fog_light_color = h.nevoa
	ambiente.fog_depth_end = h.fim
	ambiente.adjustment_saturation = h.saturacao
	astro.light_color = h.astro
	astro.light_energy = h.energia
	for b in bancos:
		b.albedo_color = Color(h.bancos, b.albedo_color.a)
	RenderingServer.global_shader_parameter_set("luz_ceu", h.ceu)
	RenderingServer.global_shader_parameter_set("luz_longe", h.longe)
