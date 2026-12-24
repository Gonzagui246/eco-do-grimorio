## Uma peça de conjuração vinda pronta do Blender (assets/conjuracoes/*.glb): o Godot só toca, dá a luz e lê os comandos.
## O nome de cada malha escolhe o material (Anel_, Fio_, Selo_, Fita_, Asa_, Raio_, Pedra_, Agua_, Gota_, Onda_); a escala X de cada Ctl_ é um número por quadro.
class_name PecaConjurada
extends Node3D

enum Qualidade { BAIXA, ULTRA }

const PASTA := "res://assets/conjuracoes/"
const TIPOS := {"Anel": 0, "Fio": 1, "Selo": 2, "Fita": 3, "Asa": 3, "Raio": 3}
const SEPARADOS := {"Anel_tiro": "tiro", "Fio_placa": "fenda", "Fio_fenda": "fenda"}      ## peças com brilho próprio, fora do prefixo

## O jogo escolhe pelo renderizador; o menu de qualidade, quando existir, muda aqui.
static var qualidade := Qualidade.BAIXA if RenderingServer.get_current_rendering_method() == "gl_compatibility" else Qualidade.ULTRA

var arquivo := ""
var cor := Color(1.0, 0.42, 0.10)
var laco := false
var comeco := 0.0                       ## segundo da animação em que ela entra
var ritmo := 1.0
var t := 0.0                            ## segundo atual da animação do Blender
var materiais := {}                     ## prefixo -> ShaderMaterial (ou o nome em SEPARADOS)
var _toca: AnimationPlayer
var _nome := ""
var _ctl := {}


static func ultra() -> bool:
	return qualidade == Qualidade.ULTRA


func montar(qual: String, de := 0.0, vel := 1.0, repete := false) -> void:
	arquivo = qual
	comeco = de
	ritmo = vel
	laco = repete
	t = de
	var cena: Node3D = load(PASTA + qual + ".glb").instantiate()
	add_child(cena)
	_toca = cena.find_child("AnimationPlayer", true, false)
	_nome = _toca.get_animation_list()[0]
	if repete:
		_toca.get_animation(_nome).loop_mode = Animation.LOOP_LINEAR
	for n: Node in cena.find_children("Ctl_*", "Node3D", true, false):
		_ctl[String(n.name).trim_prefix("Ctl_")] = n
	var i := 0
	for m: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var p := String(m.name).get_slice("_", 0)
		m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if p == "Pedra":
			var placa := String(m.name).begins_with("Pedra_placa")
			m.material_override = _pedra(placa)
			m.visible = placa or ultra() or i % 3 == 0
			i += 1
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 1.0
		var chave := p
		for q: String in SEPARADOS:
			if String(m.name).begins_with(q):
				chave = SEPARADOS[q]
		m.material_override = _material(chave, p)
		# a versão leve guarda a forma e larga a repetição: metade das fitas e dos fios
		if not ultra() and chave in ["Fita", "Fio", "Asa", "Raio", "Gota", "Onda"]:
			m.visible = i % 2 == 0
			i += 1
	_toca.play(_nome)
	_toca.pause()
	ir(de)


func _material(chave: String, p: String) -> ShaderMaterial:
	if p in ["Agua", "Gota"]:
		return _agua(p)
	if not materiais.has(chave):
		var s := ShaderMaterial.new()
		if p == "Onda":
			s.shader = preload("res://shaders/ar_som.gdshader")
			s.render_priority = -20         # antes das luzes, que não aparecem na imagem que o ar entorta
			s.set_shader_parameter("cor", cor)
			s.set_shader_parameter("ruido", Caminhante.ruido())
			materiais[chave] = s
			return s
		s.shader = preload("res://shaders/magia_linha.gdshader")
		s.set_shader_parameter("tipo", TIPOS[p])
		s.set_shader_parameter("cor", cor)
		if cor.b > cor.r:                   # nas magias frias o miolo do traço é branco, não de brasa
			s.set_shader_parameter("miolo", cor.lerp(Color.WHITE, 0.6))
		s.set_shader_parameter("letras", preload("res://assets/conjuracoes/letras.png"))
		s.set_shader_parameter("selo", preload("res://assets/conjuracoes/selo.png"))
		s.set_shader_parameter("detalhe", 1.0 if ultra() else 0.0)
		materiais[chave] = s
	return materiais[chave]


func _agua(p: String) -> ShaderMaterial:
	if not materiais.has(p):
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/agua_magica.gdshader")
		s.render_priority = -10
		s.set_shader_parameter("cor", cor)
		s.set_shader_parameter("ruido", Caminhante.ruido())
		s.set_shader_parameter("detalhe", 1.0 if ultra() else 0.0)
		s.set_shader_parameter("gota", 1.0 if p == "Gota" else 0.0)
		materiais[p] = s
	return materiais[p]


## Pedra solta e placa do chão: rocha escaneada, projetada pelos três lados para não esticar.
static var _pedras := {}

func _pedra(placa: bool) -> StandardMaterial3D:
	if not _pedras.has(placa):
		var m := StandardMaterial3D.new()
		var d := "res://assets/environments/texturas/%s/" % ("stony_dirt_path_1k" if placa else "rock_surface_1k")
		m.albedo_texture = load(d + "cor.jpg")
		m.albedo_color = Color(1.25, 1.2, 1.15) if placa else Color(0.9, 0.88, 0.85)
		m.normal_enabled = true
		m.normal_texture = load(d + "normal.jpg")
		m.normal_scale = 1.3
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (0.55 if placa else 0.8)
		m.roughness = 0.95
		_pedras[placa] = m
	return _pedras[placa]


## O valor de um comando agora.
func ctl(n: String) -> float:
	return maxf(0.0, (_ctl[n] as Node3D).scale.x - 0.001) if _ctl.has(n) else 0.0


func dura() -> float:
	return _toca.get_animation(_nome).length


func ir(quando: float) -> void:
	t = fmod(quando, dura()) if laco else minf(quando, dura())
	_toca.seek(t, true)
	for s: ShaderMaterial in materiais.values():
		s.set_shader_parameter("relogio", quando)


## Avança; devolve falso quando a animação acabou.
func passa(dt: float) -> bool:
	ir(t + dt * ritmo)
	return laco or t < dura() - 0.001


func luz(chave: String, forca: float) -> void:
	if materiais.has(chave):
		materiais[chave].set_shader_parameter("forca", forca)


func fita(ponta: float, cauda: float, chave := "Fita") -> void:
	if materiais.has(chave):
		materiais[chave].set_shader_parameter("ponta", ponta)
		materiais[chave].set_shader_parameter("cauda", cauda)
