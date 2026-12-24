## Voz, leve. Uma batida seca no ar, como num sino: anéis largos que correm rente ao peito e cortam o que eles estiverem fazendo.
extends RefCounted

const COR := Color(1.0, 0.80, 0.42)


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.junta(m.lio, Transform3D(Basis(), Vector3.UP * 1.5), 1.2, 0.5, 0.22 * Feitico.por(Feitico.LARGURA, nivel), "voz", 0.28, 3)


static func soltar(m: MagicComponent, nivel: int) -> void:
	for i in nivel:
		Feitico.depois(m.lio, 0.15 * i, func() -> void: _bate(m, nivel, i))


static func _bate(m: MagicComponent, nivel: int, vez: int) -> void:
	var lio := m.lio
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	var raio: float = [5.0, 7.0, 9.0][vez]
	var alto := Transform3D(Basis(), p + Vector3.UP * 1.2)
	Feitico.roda(pai, alto, Vector2(0.4, raio), 0.62 + 0.18 * vez, "voz", 0.72 + 0.08 * vez, 4 + nivel, {"inclina": 5.0, "deita": 0.12})
	EfeitosGolpe.selo(pai, p, raio * 0.8, COR, 1.0, 0.8, 1.0)
	EfeitosGolpe.ar(pai, p + Vector3.UP * 1.2, raio * 1.6, COR, 0.5, 1.7)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.4, COR, 2.6, 3.2, 0.3)
	Sopro.bater(p, raio * 1.3, 1.3)
	Sons.tocar("voz_grita", p, 0.0, 1.5 - 0.15 * vez)
	lio.camera.tremer(0.035 + 0.01 * vez)
	Feitico.ferir(m, "sino", p, raio, 13.0 * Feitico.por(Feitico.DANO, nivel) / (1.0 + 0.5 * (nivel - 1)), {"postura": 1.6, "empurra": 2.4, "tonteia": vez == 0 or nivel == 3})
