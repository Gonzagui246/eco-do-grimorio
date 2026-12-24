## Peso: um círculo onde o chão solta o que segurava. Placas, pedras e corpos sobem, ficam um instante no ar e desabam.
## O que se vê está em conjuracoes/peso_campo.gd; aqui, quem ele prende e quanto dói.
extends RefCounted

const RAIOS := [3.9, 5.0, 7.0]
const DANO := 48.0
const COMECO := 0.42                    ## os mesmos de lio_conjuras.py
const RITMO := 1.5


static func juntar(m: MagicComponent, _nivel: int) -> void:
	MaoConjurada.na_luta("peso", m, COMECO, RITMO)


static func soltar(m: MagicComponent, nivel: int) -> void:
	var lio := m.lio
	var p := Feitico.chao(lio, m.no_chao(13.0))
	var raio: float = Feitico.por(RAIOS, nivel)
	var c := PesoCampo.criar(lio.get_parent(), p, raio, RITMO)
	var presos: Array[Node3D] = []
	for a: Node3D in m.get_tree().get_nodes_in_group("criatura"):
		if a.is_in_group("alvo") and Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() < raio + 0.3:
			a.suspender(PesoCampo.CAI / RITMO + 0.05, 1.5)
			presos.append(a)
	c.caiu.connect(func() -> void: _desaba(m, p, raio, nivel, presos))


static func _desaba(m: MagicComponent, p: Vector3, raio: float, nivel: int, presos: Array[Node3D]) -> void:
	m.lio.camera.tremer(0.10 * smoothstep(20.0, 3.0, p.distance_to(m.lio.global_position)))
	for a: Variant in presos:
		if is_instance_valid(a) and a.is_in_group("alvo"):
			a.levar_golpe("peso", p + Vector3(0.01, 0, 0), roundi(DANO * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "postura": 2.2, "poder": "peso", "derruba": true})
			m.combate.acertou_feitico(1)
	for a: Node3D in m.get_tree().get_nodes_in_group("alvo"):
		if not a.is_in_group("criatura") and a.global_position.distance_to(p) < raio:
			a.levar_golpe("peso", p, roundi(DANO), {"arma": "cajado", "feitico": true})
