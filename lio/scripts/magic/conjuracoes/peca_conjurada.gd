## Uma peça de conjuração vinda pronta do Blender (assets/conjuracoes/*.glb): o Godot só toca, dá a luz e lê os comandos.
## O nome de cada malha escolhe o material (Anel_, Fio_, Selo_, Fita_, Pedra_); a escala X de cada Ctl_ é um número por quadro.
class_name PecaConjurada
extends Node3D

enum Qualidade { BAIXA, ULTRA }

const PASTA := "res://assets/conjuracoes/"
const TIPOS := {"Anel": 0, "Fio": 1, "Selo": 2, "Fita": 3}

## O jogo escolhe pelo renderizador; o menu de qualidade, quando existir, muda aqui.
static var qualidade := Qualidade.BAIXA if RenderingServer.get_current_rendering_method() == "gl_compatibility" else Qualidade.ULTRA

var arquivo := ""
var cor := Color(1.0, 0.42, 0.10)
var laco := false
var comeco := 0.0                       ## segundo da animação em que ela entra
var ritmo := 1.0
var t := 0.0                            ## segundo atual da animação do Blender
var materiais := {}                     ## prefixo -> ShaderMaterial (e "tiro" para os anéis do empurrão)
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
			m.material_override = EfeitosGolpe.material_pedra()
			m.visible = ultra() or i % 3 == 0
			i += 1
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 1.0
		var chave := "tiro" if String(m.name).begins_with("Anel_tiro") else p
		m.material_override = _material(chave, p)
		# a versão leve guarda a forma e larga a repetição: metade das fitas e dos fios
		if not ultra() and p in ["Fita", "Fio"]:
			m.visible = i % 2 == 0
			i += 1
	_toca.play(_nome)
	_toca.pause()
	ir(de)


func _material(chave: String, p: String) -> ShaderMaterial:
	if not materiais.has(chave):
		var s := ShaderMaterial.new()
		s.shader = preload("res://shaders/magia_linha.gdshader")
		s.set_shader_parameter("tipo", TIPOS[p])
		s.set_shader_parameter("cor", cor)
		s.set_shader_parameter("letras", preload("res://assets/conjuracoes/letras.png"))
		s.set_shader_parameter("selo", preload("res://assets/conjuracoes/selo.png"))
		s.set_shader_parameter("detalhe", 1.0 if ultra() else 0.0)
		materiais[chave] = s
	return materiais[chave]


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


func fita(ponta: float, cauda: float) -> void:
	if materiais.has("Fita"):
		materiais.Fita.set_shader_parameter("ponta", ponta)
		materiais.Fita.set_shader_parameter("cauda", cauda)
