## Mãos, pesado. Tudo se fecha no peito e estoura em volta do corpo: ondas de fita larga, terra arrancada, capim queimado.
extends RefCounted

const COR := Color(1.0, 0.56, 0.16)


static func juntar(m: MagicComponent, nivel: int) -> void:
	var lio := m.lio
	var l: float = Feitico.por(Feitico.LARGURA, nivel)
	Feitico.junta(lio, Transform3D(Basis(), Vector3.UP * 1.25), 2.4 + 0.5 * nivel, 1.2, 0.40 * l, "maos", 0.62, 4 + 2 * nivel)
	Feitico.redemoinho(lio, Transform3D(), Vector2(1.5, 0.35), Vector2(0.05, 1.3), 0.9, 0.34 * l, "maos", 0.62, 2 + nivel, {"janela": 0.5, "forca": 0.7})
	var luz := OmniLight3D.new()
	luz.light_color = COR
	luz.omni_range = 7.0
	luz.position.y = 1.3
	lio.add_child(luz)
	var t := luz.create_tween()
	t.tween_property(luz, "light_energy", 5.0, 0.55).from(0.0)
	t.tween_property(luz, "light_energy", 0.0, 0.25)
	t.tween_callback(luz.queue_free)
	EfeitosGolpe.poeira(lio.get_parent(), lio.global_position, 1.8, 10, -1.4)


static func soltar(m: MagicComponent, nivel: int) -> void:
	for i in nivel:
		Feitico.depois(m.lio, [0.0, 0.17, 0.38][i], func() -> void: _onda(m, nivel, i))


static func _onda(m: MagicComponent, nivel: int, vez: int) -> void:
	var lio := m.lio
	var pai: Node3D = lio.get_parent()
	var p := lio.global_position
	var raio: float = [3.6, 4.7, 6.0][vez]
	var l: float = [0.85, 1.10, 1.40][vez]
	var alto := Transform3D(Basis(), p + Vector3.UP * 1.05)
	Feitico.roda(pai, alto, Vector2(0.4, raio), 1.05 * l, "maos", 0.84 + 0.10 * vez, Feitico.quantas(nivel), {"inclina": 24.0})
	Feitico.roda(pai, Transform3D(Basis(), p + Vector3.UP * 0.25), Vector2(0.5, raio * 1.12), 0.85 * l, "maos", 0.74, 3, {"inclina": 3.0, "deita": 0.9})
	Feitico.redemoinho(pai, Transform3D(Basis(), p), Vector2(0.7, 1.9 * l), Vector2(0.0, 3.4 * l), 0.8, 0.62 * l, "maos", 0.94, 2 + nivel, {"janela": 0.7})
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.3, COR, 5.0 * l, 4.8, 0.42)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP * 1.0, Vector3.UP, COR, 110, 10.0 * l, 0.014, 88.0)
	EfeitosGolpe.ar(pai, p + Vector3.UP, 8.0 * l, COR, 0.55, 1.6)
	EfeitosGolpe.onda(pai, p, raio * 0.7, COR, 1.0)
	EfeitosGolpe.poeira(pai, p, raio * 0.5, 16, 4.0)
	EfeitosGolpe.entulho(pai, p, 7 + 3 * vez, 4.6 + vez, 0.09)
	Sopro.bater(p, raio * 1.9, 1.6)
	if vez == nivel - 1:
		EfeitosGolpe.marca(pai, p, raio * 0.72, COR, 1.0, 30.0)
		Sopro.queimar(p, raio * 0.8)
	if vez == 2:
		EfeitosGolpe.coluna(pai, p, 1.3, 13.0, COR, 0.9)
		Feitico.redemoinho(pai, Transform3D(Basis(), p), Vector2(1.4, 2.6), Vector2(0.0, 9.0), 1.6, 1.1, "maos", 1.28, 5)
	Sons.tocar("fogo_bate", p, 4.0, 0.85 - 0.08 * vez)
	Sons.tocar("chao_bate", p, 0.0, 0.8)
	lio.camera.tremer(0.07 + 0.025 * vez)
	lio.camera.empurrar(-0.18)
	Feitico.ferir(m, "explosao", p, raio, 28.0 * Feitico.por(Feitico.DANO, nivel) / (1.0 + 0.4 * (nivel - 1)), {"postura": 2.6, "empurra": 6.5, "ergue": 4.0 if vez == nivel - 1 else 1.2})
