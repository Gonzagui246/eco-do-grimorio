## Mãos, leve. As palmas empurram e um sopro de fogo curto, com fios de ouro por dentro, abre a guarda de quem estiver na frente.
extends RefCounted

const COR := Color(1.0, 0.56, 0.16)


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.junta(m.lio, Transform3D(Basis(), Vector3(0, 1.25, 0.35).rotated(Vector3.UP, m.lio.rumo)), 1.1, 0.7, 0.24 * Feitico.por(Feitico.LARGURA, nivel), "maos", 0.30, 3 + nivel)


static func soltar(m: MagicComponent, nivel: int) -> void:
	var f := Feitico.frente(m.lio)
	for i in nivel:
		var vira: float = [0.0, 0.0, 0.0][i] if nivel < 3 else [0.0, 26.0, -26.0][i]
		Feitico.depois(m.lio, 0.13 * i, func() -> void: _sopro(m, nivel, f.rotated(Vector3.UP, deg_to_rad(vira)), i))


static func _sopro(m: MagicComponent, nivel: int, d: Vector3, vez: int) -> void:
	var lio := m.lio
	var pai: Node3D = lio.get_parent()
	var longe: float = Feitico.por([4.4, 5.4, 6.4], nivel) + 0.5 * vez
	var l: float = Feitico.por(Feitico.LARGURA, nivel)
	var o := lio.global_position + Vector3.UP * 1.25 + d * 0.55
	Feitico.jato(pai, o, o + d * longe * 0.86 + Vector3.UP * 0.15, Vector2(0.10, 0.85 + 0.25 * l), 1.15 if vez % 2 == 0 else -1.15, 0.62 * l, "maos", 0.62, Feitico.quantas(nivel))
	Feitico.choque(pai, o + d * 0.35, d, Vector2(0.25, 1.35 * l), 0.42 * l, "maos", 0.46, 3)
	Feitico.choque(pai, o + d * longe * 0.62, d, Vector2(0.5, 1.9 * l), 0.45 * l, "maos", 0.57, 3, {"espera": 0.07})
	EfeitosGolpe.clarao(pai, o + d * 0.4, COR, 2.6 * l, 3.6, 0.30)
	EfeitosGolpe.faiscas(pai, o, d, COR, 60, 13.0, 0.013, 24.0)
	EfeitosGolpe.ar(pai, o + d * 1.4, 3.6 * l, COR, 0.4, 1.3)
	var chao := Feitico.chao(lio, lio.global_position + d * 1.7)
	EfeitosGolpe.poeira(pai, chao, 0.9, 12, 2.6)
	Sopro.bater(chao, longe, 1.0)
	for k in (nivel if nivel > 1 else 1):
		EfeitosGolpe.marca(pai, Feitico.chao(lio, lio.global_position + d * (1.6 + 1.5 * k)), 0.85 + 0.25 * nivel, COR, 0.4 if nivel < 3 else 1.0, 18.0)
	Sopro.queimar(chao + d * 0.8, 1.6 + 0.4 * nivel)
	Sons.tocar("fogo_lanca", o, 2.0, 1.15 + 0.08 * vez)
	lio.camera.tremer(0.030 + 0.012 * nivel)
	lio.camera.empurrar(-0.08)
	Feitico.ferir(m, "rajada", lio.global_position, longe, 15.0 * Feitico.por(Feitico.DANO, nivel) / (1.0 + 0.45 * (nivel - 1)), {"postura": 4.2, "empurra": 5.5, "tonteia": nivel >= 2 and vez == 1}, d, 38.0)
