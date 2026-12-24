## A magia que sai com o último golpe de um combo (Golpes.MAGIA): da runa acesa no cajado, ou das mãos. O nível da arma diz quanto.
class_name Arremate
extends RefCounted

const DANO := [4.0, 11.0, 20.0]


static func soltar(c: CombatComponent, qual: String, acertou: bool) -> void:
	var runa := "maos" if c.arma == "maos" else Progresso.poder
	if runa == "" or not Progresso.tem_runa(runa) or c.especial.ativo:
		return
	var n := Progresso.nivel_da(c.arma)
	var f: String = Poderes.da_arma(c.arma).get(qual, "")
	if f != "":
		c.magia.soltar_no_combo(f, c._mirado if is_instance_valid(c._mirado) else null)
		return
	if n == 1 and not acertou:
		return
	var d := Feitico.frente(c.lio)
	var p := Feitico.chao(c.lio, c.lio.global_position + d * 1.6)
	match runa:
		"maos", "chama": _fogo(c, runa, n, p, d)
		"peso": _peso(c, n, p, d)
		"travessia": _agua(c, n, p, d)
		"voz": _voz(c, n, p, d)
	if n > 1:
		c.lio.camera.tremer(0.016 + 0.012 * n)


static func _fere(c: CombatComponent, runa: String, onde: Vector3, raio: float, n: int, como := {}, d := Vector3.ZERO, abre := 180.0, ja: Array = []) -> void:
	var de: Dictionary = Poderes.MAOS if runa == "maos" else Poderes.FICHAS[runa]
	Feitico.ferir(c.magia, de.feitico, onde, raio, Feitico.por(DANO, n), como, d, abre, ja)


static func _fogo(c: CombatComponent, runa: String, n: int, p: Vector3, d: Vector3) -> void:
	var pai := c.lio.get_parent()
	var cor: Color = Poderes.cor(c.arma)
	EfeitosGolpe.faiscas(pai, p + Vector3.UP, d + Vector3.UP * 0.6, cor, 12 + 14 * n, 3.0 + n, 0.016, 60.0)
	if n == 1:
		EfeitosGolpe.clarao(pai, p + Vector3.UP * 1.1, cor, 0.6, 2.0, 0.35)
		_fere(c, runa, p, 0.9, n)
		return
	Feitico.roda(pai, Transform3D(Basis(), p + Vector3.UP * 0.5), Vector2(0.4, 1.4 + 0.5 * n), 0.55 + 0.15 * n, runa, 0.6, Feitico.quantas(n - 1))
	EfeitosGolpe.marca(pai, p, 0.9 + 0.3 * n, cor, 0.6 if n == 2 else 1.0, 14.0)
	_fere(c, runa, p, 1.7 + 0.4 * n, n, {"postura": 1.2, "empurra": 2.0})
	if n < 3:
		return
	var ja: Array = []
	for r: float in [0.0, 24.0, -24.0]:
		var v := d.rotated(Vector3.UP, deg_to_rad(r))
		for i in 4:
			Feitico.depois(c.lio, 0.07 * (i + 1), func() -> void:
				var q := Feitico.chao(c.lio, p + v * 1.35 * (i + 1))
				EfeitosGolpe.coluna(pai, q, 0.26 + 0.05 * i, 1.7 + 0.5 * i, cor, 0.55)
				EfeitosGolpe.faiscas(pai, q, Vector3.UP, cor, 8, 4.0, 0.016, 30.0)
				_fere(c, runa, q, 0.9, 2, {"postura": 1.0, "ergue": 1.6}, Vector3.ZERO, 180.0, ja))


static func _peso(c: CombatComponent, n: int, p: Vector3, _d: Vector3) -> void:
	var pai := c.lio.get_parent()
	var cor: Color = Poderes.FICHAS.peso.cor
	EfeitosGolpe.onda(pai, p, 1.0 + 0.8 * n, cor, 1.0)
	EfeitosGolpe.poeira(pai, p, 0.6 + 0.4 * n, 8 * n)
	if n > 1:
		EfeitosGolpe.torroes(pai, p, 0.8 * n, 6 * n, 2.0 + n)
		EfeitosGolpe.marca(pai, p, 0.8 + 0.4 * n, cor, 1.0, 14.0)
		Feitico.redemoinho(pai, Transform3D(Basis(), p), Vector2(0.9 * n, 0.4), Vector2(2.0 + n, 0.1), 0.8, 0.40 * n, "peso", 0.6, Feitico.quantas(n - 1))
	_fere(c, "peso", p, [0.9, 2.2, 3.4][n - 1], n, {"postura": 1.0 + 0.5 * n, "ergue": 3.4 if n == 3 else 0.0})


static func _agua(c: CombatComponent, n: int, p: Vector3, d: Vector3) -> void:
	var pai := c.lio.get_parent()
	var o := c.lio.global_position + Vector3.UP * 1.1
	var longe: float = [2.6, 4.6, 7.5][n - 1]
	for r: float in [[0.0], [9.0, -9.0], [0.0, 22.0, -22.0]][n - 1]:
		var v := d.rotated(Vector3.UP, deg_to_rad(r))
		Feitico.jato(pai, o + v * 0.6, o + v * longe, Vector2(0.10, 0.30 + 0.12 * n), 0.5, 0.30 + 0.12 * n, "travessia", 0.45, Feitico.quantas(n) / 2 + 1)
	Feitico.depois(c.lio, 0.12, func() -> void: _fere(c, "travessia", c.lio.global_position if n > 1 else p, longe if n > 1 else 0.9, n, {"postura": 0.8}, d if n > 1 else Vector3.ZERO, [180.0, 20.0, 38.0][n - 1]))


static func _voz(c: CombatComponent, n: int, p: Vector3, d: Vector3) -> void:
	var pai := c.lio.get_parent()
	for i in n:
		Feitico.depois(c.lio, 0.13 * i, func() -> void:
			var raio := 1.1 + 1.1 * i
			Feitico.choque(pai, p + Vector3.UP * 1.1 + d * 0.5 * i, d, Vector2(0.3, raio), 0.30 + 0.10 * n, "voz", 0.5, 2 + n)
			_fere(c, "voz", p, raio, maxi(1, n - i), {"postura": 0.9, "empurra": 1.5 * n, "tonteia": n == 3 or i == 0}))
