## Teclas do jogo, num lugar só. Teclado + mouse e controle.
## No controle, R1 e R2 são os golpes; com L1 seguro (`segura_magia`) eles viram os dois feitiços da arma que está na mão.
class_name Controles
extends RefCounted

const TECLAS := {
	"mover_frente": [KEY_W, KEY_UP],
	"mover_tras": [KEY_S, KEY_DOWN],
	"mover_esq": [KEY_A, KEY_LEFT],
	"mover_dir": [KEY_D, KEY_RIGHT],
	"disparar": [KEY_SHIFT],
	"andar": [KEY_CTRL],
	"agachar": [KEY_C],
	"interagir": [KEY_E],
	"golpe_forte": [KEY_Q],
	"feitico": [KEY_F],
	"feitico_pesado": [KEY_G],
	"especial": [KEY_X],
	"arma_cajado": [KEY_1],
	"arma_maos": [KEY_2],
	"gesto_3": [KEY_3],
	"erva": [KEY_R],
	"pocao": [KEY_T],
	"caderno": [KEY_TAB],
	"esquivar": [KEY_SPACE],
	"pular_cena": [KEY_ENTER],
	"soltar_mouse": [KEY_ESCAPE],
	"tela_cheia": [KEY_F11],
}
const EIXOS := {
	"mover_frente": [JOY_AXIS_LEFT_Y, -1.0], "mover_tras": [JOY_AXIS_LEFT_Y, 1.0],
	"mover_esq": [JOY_AXIS_LEFT_X, -1.0], "mover_dir": [JOY_AXIS_LEFT_X, 1.0],
	"olhar_cima": [JOY_AXIS_RIGHT_Y, -1.0], "olhar_baixo": [JOY_AXIS_RIGHT_Y, 1.0],
	"olhar_esq": [JOY_AXIS_RIGHT_X, -1.0], "olhar_dir": [JOY_AXIS_RIGHT_X, 1.0],
	"foco": [JOY_AXIS_TRIGGER_LEFT, 1.0], "golpe_forte": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
}
const BOTOES := {
	"disparar": JOY_BUTTON_LEFT_STICK, "agachar": JOY_BUTTON_B, "interagir": JOY_BUTTON_Y, "golpe": JOY_BUTTON_RIGHT_SHOULDER,
	"segura_magia": JOY_BUTTON_LEFT_SHOULDER, "especial": JOY_BUTTON_RIGHT_STICK, "esquivar": JOY_BUTTON_A, "soltar_mouse": JOY_BUTTON_START, "pular_cena": JOY_BUTTON_X,
	"caderno": JOY_BUTTON_BACK, "erva": JOY_BUTTON_DPAD_DOWN, "arma_cajado": JOY_BUTTON_DPAD_RIGHT, "arma_maos": JOY_BUTTON_DPAD_LEFT, "poder_seguinte": JOY_BUTTON_DPAD_UP, "gesto_3": JOY_BUTTON_DPAD_UP,
}
const MOUSE := {"foco": MOUSE_BUTTON_RIGHT, "golpe": MOUSE_BUTTON_LEFT, "golpe_forte": MOUSE_BUTTON_MIDDLE,
	"poder_anterior": MOUSE_BUTTON_WHEEL_UP, "poder_seguinte": MOUSE_BUTTON_WHEEL_DOWN}


static func registrar() -> void:
	for a in TECLAS.keys() + EIXOS.keys() + BOTOES.keys() + MOUSE.keys():
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.18)
	if InputMap.action_get_events("foco").size() > 1:
		return
	for a in TECLAS:
		for t in TECLAS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = t
			InputMap.action_add_event(a, e)
	for a in EIXOS:
		var e := InputEventJoypadMotion.new()
		e.axis = EIXOS[a][0]
		e.axis_value = EIXOS[a][1]
		InputMap.action_add_event(a, e)
	for a in BOTOES:
		var e := InputEventJoypadButton.new()
		e.button_index = BOTOES[a]
		InputMap.action_add_event(a, e)
	for a in MOUSE:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE[a]
		InputMap.action_add_event(a, e)


## Os controles como aparecem na pausa: [o que faz, teclado e mouse, controle].
const NA_PAUSA := [
	["Andar", "W A S D", "analógico esquerdo"],
	["Olhar", "mouse", "analógico direito"],
	["Disparar", "Shift", "L3"],
	["Andar devagar", "Ctrl", "analógico de leve"],
	["Esquivar", "Espaço + direção", "A + direção"],
	["Agachar", "C", "B"],
	["Encarar", "botão direito", "L2"],
	["Golpe rápido", "botão esquerdo", "R1"],
	["Golpe forte", "Q ou botão do meio", "R2"],
	["Feitiço leve", "F", "L1 + R1"],
	["Feitiço pesado", "G", "L1 + R2"],
	["Puxar o cajado", "1", "direcional para a direita"],
	["Guardar o cajado, mãos livres", "2", "direcional para a esquerda"],
	["Trocar a runa", "roda do mouse", "direcional para cima"],
	["Mago de Luz", "X", "R3"],
	["Mastigar erva", "R", "direcional para baixo"],
	["Mexer, pegar, abrir", "E", "Y"],
	["Caderno", "Tab", "Back"],
]
