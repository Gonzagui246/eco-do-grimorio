## Travessia, pesado. Uma onda se levanta do nada, dobra para a frente, arrasta quem encontra e corta na saída.
## O que se vê está em conjuracoes/cheia_onda.gd; aqui, quem ela leva e quanto dói.
extends RefCounted

const COMECO := 0.42                    ## os mesmos de lio_conjuras.py
const RITMO := 1.5


static func juntar(m: MagicComponent, _nivel: int) -> void:
	MaoConjurada.na_luta("cheia", m, COMECO, RITMO)


static func soltar(m: MagicComponent, nivel: int) -> void:
	var lio := m.lio
	var d := m.para_o_alvo()
	var larg: float = Feitico.por([3.2, 5.0, 8.0], nivel)
	var o := CheiaOnda.criar(lio.get_parent(), Feitico.chao(lio, lio.global_position + d * 1.2), d, Feitico.por([9.0, 11.0, 13.0], nivel), larg, Feitico.por([1.5, 2.0, 3.0], nivel))
	var presos: Array = []
	o.andou.connect(func(passo: float) -> void: _leva(o, passo, nivel, presos))
	o.quebrou.connect(func(onde: Vector3) -> void: _corta(m, onde, d, nivel, presos))
	Sons.tocar("travessia", o.position, 4.0, 0.7)
	lio.camera.tremer(0.05)
	lio.camera.empurrar(-0.14)


static func _leva(o: CheiaOnda, passo: float, nivel: int, presos: Array) -> void:
	for a: Node3D in o.get_tree().get_nodes_in_group("alvo"):
		var v := o.global_basis.inverse() * (a.global_position - o.global_position)
		if absf(v.x) < o.larg * 0.5 + 0.3 and absf(v.z) < 1.3 and absf(v.y) < 2.6 and not a in presos:
			presos.append(a)
			if a.has_method("suspender"):
				a.suspender(maxf(0.1, (o.longe - o.andado) / CheiaOnda.VEL + 0.05), 0.7)
			a.levar_golpe("cheia", o.global_position - o.rumo, roundi(14.0 * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "poder": "travessia", "postura": 1.2})
	for a: Variant in presos:
		if is_instance_valid(a) and a is CharacterBody3D and a.is_in_group("alvo"):
			a.move_and_collide(o.rumo * passo * 0.92)


static func _corta(m: MagicComponent, onde: Vector3, d: Vector3, nivel: int, presos: Array) -> void:
	var pai: Node3D = m.lio.get_parent()
	for a: Variant in presos:
		if not is_instance_valid(a) or not a.is_in_group("alvo"):
			continue
		var p: Vector3 = a.global_position + Vector3.UP * 1.1
		for i in 2:
			var b := Basis(Vector3.UP, atan2(d.x, d.z)) * Basis(Vector3.BACK, [0.7, -0.6][i])
			FitaLarga.no(pai, Transform3D(b, p), FitaLarga.arco(Vector2.ONE * 1.5, -100, 100, 0, 0, Basis(), 0.9), Vector3(0.05, 0.55, 0.05), "travessia", {"dura": 0.34, "espera": 0.06 * i, "janela": 0.8, "forca": 1.3})
		EfeitosGolpe.faisca(pai, p, d, CheiaOnda.COR, 1.6, 1.0)
		a.levar_golpe("cheia", onde - d, roundi(34.0 * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "poder": "travessia", "postura": 1.4, "empurra": 4.0, "derruba": nivel >= 2})
		m.combate.acertou_feitico(1)
	Sons.tocar("corte_luz", onde, 2.0)
