## O que todos os feitiços usam: acertar em volta ou na frente, achar o chão, esperar, e os desenhos de fita larga.
class_name Feitico
extends RefCounted

const FITAS := [3, 5, 8]                ## quantas fitas em cada nível
const LARGURA := [1.0, 1.4, 1.9]
const DANO := [1.0, 1.4, 1.9]


static func por(v: Array, nivel: int) -> Variant:
	return v[clampi(nivel, 1, 3) - 1]


static func quantas(nivel: int) -> int:
	return maxi(2, FITAS[clampi(nivel, 1, 3) - 1] / (2 if MateriaisCenario.leve else 1))


static func frente(lio: PlayerController) -> Vector3:
	return Vector3(sin(lio.rumo), 0, cos(lio.rumo))


static func chao(n: Node3D, p: Vector3) -> Vector3:
	var h := n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.6, p + Vector3.DOWN * 5.0, 1))
	return h.position if h else p


## Um lugar no mundo com a frente (+Z) para `d`.
static func virado(p: Vector3, d: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), p)


static func depois(n: Node, s: float, faz: Callable) -> void:
	if s <= 0.0:
		faz.call()
	else:
		n.get_tree().create_timer(s, false, true).timeout.connect(func() -> void:
			if is_instance_valid(n) and n.is_inside_tree():
				faz.call())


## Acerta quem estiver a menos de `raio` de `de`, dentro do leque de `abre` graus para cada lado de `d`. `ja` = quem já levou (é preenchido).
static func ferir(m: MagicComponent, qual: String, de: Vector3, raio: float, dano: float, como := {}, d := Vector3.ZERO, abre := 180.0, ja: Array = []) -> int:
	var n := 0
	var f: Dictionary = Poderes.FEITICOS[qual]
	como.arma = "maos" if f.arma == "maos" else "cajado"
	como.feitico = true
	dano *= m.vezes(qual)
	if not como.has("poder"):
		como.poder = "chama" if f.arma == "maos" else f.arma
	for a: Node3D in m.get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - de
		var alto := absf(v.y)
		v.y = 0.0
		if a in ja or v.length() > raio + 0.35 or alto > 3.2 or (d != Vector3.ZERO and v.length() > 0.9 and rad_to_deg(v.angle_to(d)) > abre):
			continue
		ja.append(a)
		a.levar_golpe(qual, de, roundi(dano), como)
		n += 1
	if n > 0:
		m.combate.acertou_feitico(n)
	return n


# ------------------------------------------------------------------ desenhos

## Fitas que rodam em volta de um ponto e se abrem de um raio ao outro. `inclina` = graus que cada uma pode tombar.
static func roda(pai: Node, onde: Transform3D, r: Vector2, larg: float, cor: String, dura: float, n: int, op := {}) -> void:
	var inclina: float = op.get("inclina", 14.0)
	var volta: float = op.get("volta", 230.0)
	var deita: float = op.get("deita", 0.45)
	var sobe: float = op.get("sobe", 0.0)
	var o := op.duplicate()
	for x: String in ["inclina", "volta", "deita", "sobe"]:
		o.erase(x)
	for i in n:
		var de := 360.0 * i / n + randf_range(-18, 18)
		var eixo := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var c := FitaLarga.arco(Vector2(0.80, 1.0), de, de + volta * randf_range(0.85, 1.1), 0.0, sobe / r.y, Basis(eixo, deg_to_rad(randf_range(-inclina, inclina))), clampf(deita + randf_range(-0.15, 0.15), 0.0, 1.0))
		o.dura = dura * randf_range(0.85, 1.1)
		o.abre = r * randf_range(0.88, 1.06)
		o.janela = op.get("janela", 0.95)
		FitaLarga.no(pai, onde, c, Vector3(0.18, 1.0, 0.10) * larg / r.y * randf_range(0.7, 1.15), cor, o)


## Fitas que sobem em espiral em volta de um eixo em pé.
static func redemoinho(pai: Node, onde: Transform3D, r: Vector2, alto: Vector2, voltas: float, larg: float, cor: String, dura: float, n: int, op := {}) -> void:
	for i in n:
		var c := FitaLarga.espiral(r * randf_range(0.85, 1.12), alto, voltas * randf_range(0.85, 1.15), 360.0 * i / n + randf_range(-20, 20), op.get("em_pe", true))
		var o := op.duplicate()
		o.erase("em_pe")
		o.dura = dura * randf_range(0.85, 1.15)
		o.espera = op.get("espera", 0.0) + randf() * 0.05
		FitaLarga.no(pai, onde, c, Vector3(0.35, 1.0, 0.12) * larg * randf_range(0.7, 1.2), cor, o)


## A magia que se junta: fitas vêm de fora, girando, e se fecham em `onde`.
static func junta(pai: Node, onde: Transform3D, raio: float, alto: float, larg: float, cor: String, dura: float, n: int) -> void:
	for i in n:
		var c := FitaLarga.espiral(Vector2(raio, 0.12) * randf_range(0.85, 1.15), Vector2(alto * randf_range(-1.0, 1.0), 0.0), 0.8, 360.0 * i / n + randf_range(-20, 20), false)
		FitaLarga.no(pai, onde, c, Vector3(0.05, 0.8, 0.30) * larg, cor, {"dura": dura * randf_range(0.8, 1.0), "espera": randf() * dura * 0.2, "janela": 0.5, "forca": 0.8})


## Fitas enroscadas num jato que sai de `de` até `ate`, abrindo em funil.
static func jato(pai: Node, de: Vector3, ate: Vector3, r: Vector2, voltas: float, larg: float, cor: String, dura: float, n: int, op := {}) -> void:
	for i in n:
		var c := FitaLarga.broca(Vector3.ZERO, ate - de, r * randf_range(0.8, 1.15), voltas * randf_range(0.8, 1.2), 360.0 * i / n + randf_range(-15, 15))
		var o := op.duplicate()
		o.dura = dura * randf_range(0.85, 1.1)
		o.janela = op.get("janela", 0.7)
		FitaLarga.no(pai, Transform3D(Basis(), de), c, Vector3(0.25, 0.9, 0.35) * larg * randf_range(0.75, 1.15), cor, o)


## Anel de choque virado para `d`: o que se vê de trás quando um soco ou um tiro estoura na frente.
static func choque(pai: Node, p: Vector3, d: Vector3, r: Vector2, larg: float, cor: String, dura: float, n := 3, op := {}) -> void:
	var b := Basis(Quaternion(Vector3.UP, d.normalized())) if d.normalized().dot(Vector3.UP) > -0.99 else Basis(Vector3.RIGHT, PI)
	var o := {"deita": 0.85, "inclina": 10.0}
	o.merge(op, true)
	roda(pai, Transform3D(b, p), r, larg, cor, dura, n, o)
