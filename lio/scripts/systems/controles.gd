## Teclas do jogo, num lugar só. Teclado + mouse e controle.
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
	"foco": [JOY_AXIS_TRIGGER_LEFT, 1.0],
}
const BOTOES := {
	"disparar": JOY_BUTTON_LEFT_STICK, "agachar": JOY_BUTTON_B, "interagir": JOY_BUTTON_Y, "golpe": JOY_BUTTON_X,
	"golpe_forte": JOY_BUTTON_RIGHT_SHOULDER, "feitico": JOY_BUTTON_LEFT_SHOULDER, "esquivar": JOY_BUTTON_A, "pular_cena": JOY_BUTTON_START,
}
const MOUSE := {"foco": MOUSE_BUTTON_RIGHT, "golpe": MOUSE_BUTTON_LEFT, "golpe_forte": MOUSE_BUTTON_MIDDLE}


static func registrar() -> void:
	for a in TECLAS.keys() + EIXOS.keys() + BOTOES.keys():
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
