## Mantém o jogo fluido na placa de vídeo: quando a cena pesa, a imagem 3D é desenhada com um pouco menos de pontos e ampliada (FSR).
## Menus, legendas e folhas continuam nítidos. Olha o tempo real da placa, e não os quadros por segundo, que a tela limita em 60.
class_name Fluidez
extends Node

const PASSOS := [1.0, 0.9, 0.8, 0.7, 0.62]
const APERTO := 15.2                ## milésimos de segundo por quadro: acima disto desce um passo (60 quadros = 16,6)
const FOLGA := 13.4                 ## só sobe se a conta do passo de cima ficar abaixo disto
const ESPERA := 0.5                 ## de quanto em quanto tempo decide
const CALMA := 2.5                  ## depois de mudar para menos, espera isto antes de tentar subir

var passo := 0
var tempo_da_placa := 0.0
var _soma := 0.0
var _n := 0
var _t := 0.0
var _desde := 0.0


func _ready() -> void:
	name = "Fluidez"
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.get_write_movie_path() != "" or DisplayServer.get_name() == "headless":
		set_process(false)
		return
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)


## Nas regiões abertas a luz do mapa já traz a sombra dos cantos: o sombreado de contato por tela e o alisamento em 4 custavam
## um terço do quadro sem diferença na foto (medido na aldeia: 18,4 ms contra 12,1). Em casa, com a câmera perto de tudo, ficam.
static func ao_ar_livre(sim: bool, janela: Window, ambiente: Environment) -> void:
	if MateriaisCenario.leve:
		return
	janela.msaa_3d = Viewport.MSAA_2X if sim else Viewport.MSAA_4X
	RoupaNova.ajustar(janela)
	RostoNovo.ajustar(janela)
	janela.mesh_lod_threshold = 2.0 if sim else 1.0
	ambiente.ssao_enabled = not sim


func _process(dt: float) -> void:
	_soma += RenderingServer.viewport_get_measured_render_time_gpu(get_tree().root.get_viewport_rid())
	_n += 1
	_t += dt
	_desde += dt
	if _t < ESPERA:
		return
	tempo_da_placa = _soma / _n
	_soma = 0.0
	_n = 0
	_t = 0.0
	if tempo_da_placa > APERTO and passo < PASSOS.size() - 1:
		# desce de uma vez até onde a conta fecha, para não ficar engasgando degrau por degrau
		while passo < PASSOS.size() - 1 and _previsto(passo) > APERTO - 0.8:
			passo += 1
		_aplicar()
	elif passo > 0 and _desde > CALMA and _previsto(passo - 1) < FOLGA:
		passo -= 1
		_aplicar()


## Quanto a placa levaria no passo `p`: parte do trabalho (sombras, malhas) não muda com o tamanho da imagem.
func _previsto(p: int) -> float:
	var r: float = PASSOS[p] / get_tree().root.scaling_3d_scale
	return tempo_da_placa * lerpf(1.0, r * r, 0.72)


func _aplicar() -> void:
	_desde = 0.0
	var v := get_tree().root
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if passo == 0 else Viewport.SCALING_3D_MODE_FSR
	v.scaling_3d_scale = PASSOS[passo]
