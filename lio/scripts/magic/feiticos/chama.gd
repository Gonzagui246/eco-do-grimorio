## Chama, pesado: a conjuração inteira vem do Blender (blender/conjuracoes/); daqui só sai a hora de acender e a de lançar.
extends RefCounted

const COMECO := 0.55                    ## os mesmos de lio_conjuras.py: a versão de luta entra com a mão já subindo
const RITMO := 1.5


static func juntar(m: MagicComponent, _nivel: int) -> void:
	var visual: Node3D = m.lio.get_node("VisualRoot")
	var c := ChamaConjurada.acender(m.lio.get_parent(), visual, visual.find_child("Skeleton3D", true, false), COMECO, RITMO)
	m.lio.estados.mudou.connect(c.mudou_o_estado)


static func soltar(m: MagicComponent, nivel: int) -> void:
	var f := Feitico.frente(m.lio)
	var de := m.lio.global_position + Vector3.UP * 1.30 + f * 0.95
	var v := ChamaVoo.lancar(m.lio.get_parent(), de, m.ponto, m.lio, m.mira, 40.0 * Feitico.por(Feitico.DANO, nivel))
	v.tamanho = Feitico.por([1.0, 1.25, 1.5], nivel)
	m.lio.camera.tremer(0.035)
	m.lio.camera.empurrar(-0.10)
