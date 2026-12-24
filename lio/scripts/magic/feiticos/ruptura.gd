## Chama, pesado. O chão se abre em fila até o alvo: cada fenda cospe fogo e pedra, e a última estoura.
extends RefCounted

const COR := Color(1.0, 0.36, 0.06)


static func juntar(m: MagicComponent, nivel: int) -> void:
	Feitico.redemoinho(m.lio, Transform3D(), Vector2(0.9, 0.5), Vector2(0.1, 2.2), 1.3, 0.34 * Feitico.por(Feitico.LARGURA, nivel), "chama", 0.62, 2 + nivel, {"janela": 0.6})


static func soltar(m: MagicComponent, nivel: int) -> void:
	var f := m.para_o_alvo()
	var longe: float = Feitico.por([8.0, 10.5, 12.0], nivel)
	if is_instance_valid(m.mira):
		longe = clampf(Vector2(m.mira.global_position.x - m.lio.global_position.x, m.mira.global_position.z - m.lio.global_position.z).length(), 3.5, longe)
	Sons.tocar("chao_bate", m.lio.global_position, 2.0, 0.7)
	m.lio.camera.tremer(0.05)
	for r: float in ([0.0] if nivel < 3 else [0.0, 24.0, -24.0]):
		var d := f.rotated(Vector3.UP, deg_to_rad(r))
		var n := int(longe / 1.35)
		var ja: Array = []
		for i in n:
			var fim := i == n - 1
			var p := m.lio.global_position + d * (1.6 + (longe - 1.6) * i / maxf(1.0, n - 1.0))
			Feitico.depois(m.lio, 0.055 * i + (0.10 if fim else 0.0), func() -> void: _fenda(m, nivel, Feitico.chao(m.lio, p + d.rotated(Vector3.UP, PI * 0.5) * randf_range(-0.22, 0.22)), d, fim, r == 0.0, ja))


static func _fenda(m: MagicComponent, nivel: int, p: Vector3, d: Vector3, fim: bool, no_meio: bool, ja: Array) -> void:
	var pai: Node3D = m.lio.get_parent()
	var l: float = Feitico.por(Feitico.LARGURA, nivel) * (1.0 if no_meio else 0.8)
	if not fim:
		EfeitosGolpe.marca(pai, p, 0.95 * l, COR, 1.0, 20.0)
		Feitico.redemoinho(pai, Transform3D(Basis(d.rotated(Vector3.UP, PI * 0.5), 0.35), p), Vector2(0.15, 0.55 * l), Vector2(-0.2, 1.7 * l), 0.6, 0.52 * l, "chama", 0.53, 2, {"janela": 0.7})
		EfeitosGolpe.torroes(pai, p, 0.4, 10, 5.0)
		EfeitosGolpe.faiscas(pai, p + Vector3.UP * 0.2, Vector3.UP, COR, 22, 8.0, 0.012, 26.0)
		Sopro.bater(p, 1.8, 0.8)
		m.lio.camera.tremer(0.016)
		Feitico.ferir(m, "ruptura", p, 1.0 * l, 13.0 * Feitico.por(Feitico.DANO, nivel), {"postura": 1.2}, Vector3.ZERO, 180.0, ja)
		return
	var raio := 2.6 * l
	EfeitosGolpe.marca(pai, p, raio, COR, 1.0, 32.0)
	Sopro.queimar(p, raio)
	Sopro.bater(p, raio * 2.0, 1.5)
	Feitico.roda(pai, Transform3D(Basis(), p + Vector3.UP * 0.7), Vector2(0.4, raio * 1.15), 0.95 * l, "chama", 0.78, Feitico.quantas(nivel), {"inclina": 26.0})
	Feitico.redemoinho(pai, Transform3D(Basis(), p), Vector2(0.4, 1.5 * l), Vector2(-0.2, 4.6 * l), 1.1, 0.95 * l, "chama", 1.00, 3 + nivel, {"janela": 0.75})
	EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.2, COR, 5.0 * l, 4.8, 0.45)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP * 0.4, Vector3.UP, COR, 120, 12.0 * l, 0.015, 60.0)
	EfeitosGolpe.ar(pai, p + Vector3.UP, 7.0 * l, COR, 0.5, 1.4)
	EfeitosGolpe.onda(pai, p, raio, COR, 1.0)
	EfeitosGolpe.entulho(pai, p, 10, 5.6, 0.10)
	if nivel == 3 and no_meio:
		FogoNoChao.criar(pai, p, 2.0)
	Sons.tocar("fogo_bate", p, 5.0, 0.75)
	m.lio.camera.tremer(0.09 * smoothstep(20.0, 3.0, p.distance_to(m.lio.global_position)))
	Feitico.ferir(m, "ruptura", p, raio, 44.0 * Feitico.por(Feitico.DANO, nivel) * (1.0 if no_meio else 0.6), {"postura": 1.8, "ergue": 4.6, "empurra": 2.0})
