## Peso, leve. O ar desaba em cima do alvo: uma coluna de fitas azuis cai, achata e prende quem está embaixo.
extends RefCounted

const COR := Color(0.22, 0.48, 1.0)


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.roda(m.lio, Transform3D(Basis(), Vector3.UP * 1.9), Vector2(1.3, 0.8), 0.36 * Feitico.por(Feitico.LARGURA, nivel), "peso", 0.36, 2 + nivel, {"inclina": 10.0, "deita": 0.8})


static func soltar(m: MagicComponent, nivel: int) -> void:
	var p := Feitico.chao(m.lio, m.no_chao(9.0))
	for i in (2 if nivel == 3 else 1):
		Feitico.depois(m.lio, 0.36 * i, func() -> void: _cai(m, nivel, p, i))


static func _cai(m: MagicComponent, nivel: int, p: Vector3, vez: int) -> void:
	var pai: Node3D = m.lio.get_parent()
	var l: float = Feitico.por(Feitico.LARGURA, nivel)
	var raio: float = Feitico.por([1.5, 2.3, 3.0], nivel)
	Feitico.redemoinho(pai, Transform3D(Basis(), p), Vector2(raio * 1.25, raio * 0.75), Vector2(6.0, 0.05), 0.55, 0.95 * l, "peso", 0.39, 4 + nivel, {"janela": 0.9})
	Sons.tocar("assobio_forte", p, 0.0, 0.6)
	await m.get_tree().create_timer(0.13, false, true).timeout
	if not is_instance_valid(m):
		return
	EfeitosGolpe.marca(pai, p, raio * 1.15, COR, 1.0, 22.0)
	Feitico.roda(pai, Transform3D(Basis(), p + Vector3.UP * 0.18), Vector2(raio * 0.4, raio * 1.7), 0.85 * l, "peso", 0.65, Feitico.quantas(nivel), {"inclina": 4.0, "deita": 0.85})
	EfeitosGolpe.selo(pai, p, raio * 1.1, COR, 1.0, 0.9, 1.2)
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 0.7, COR, 3.6 * l, 4.2, 0.35)
	EfeitosGolpe.ar(pai, p + Vector3.UP * 0.6, 6.0 * l, COR, 0.45, 1.6)
	EfeitosGolpe.onda(pai, p, raio, COR, 1.0)
	EfeitosGolpe.poeira(pai, p, raio, 18, 4.2)
	EfeitosGolpe.torroes(pai, p, raio * 0.8, 24, 4.4)
	EfeitosGolpe.entulho(pai, p, 4 + 3 * nivel, 4.0)
	Sopro.bater(p, raio * 2.2, 1.5)
	Sons.tocar("peso_bate", p, 4.0, 1.1 - 0.15 * vez)
	m.lio.camera.tremer(0.06 + 0.015 * nivel)
	Feitico.ferir(m, "mao_pesada", p, raio, 26.0 * Feitico.por(Feitico.DANO, nivel) / (1.0 if nivel < 3 else 1.5), {"postura": 2.4, "tonteia": true, "prende": 0.9})
