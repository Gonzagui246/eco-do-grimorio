# Sistema de magia do Lio: confere mana e recarga, e transforma os dados (MagiaData) em projétil ou área.
class_name Conjurador
extends Node

signal lancou(m: MagiaData)

const PROJETIL := preload("res://scenes/projetil.tscn")
const EXPLOSAO := preload("res://scenes/explosao.tscn")

var dono: CharacterBody3D
var mundo: Node3D
var recargas := {}        # id -> segundos que faltam
var _lancados := 0

func preparar(d: CharacterBody3D, w: Node3D) -> void:
	dono = d; mundo = w

func _physics_process(dt: float) -> void:
	for id in recargas.keys():
		recargas[id] -= dt
		if recargas[id] <= 0.0:
			recargas.erase(id)

func falta(m: MagiaData) -> float:
	return recargas.get(m.id, 0.0) / maxf(m.recarga, 0.01)

# Paga a mana e começa a recarga. Devolve false se não dá para lançar.
func iniciar(m: MagiaData) -> bool:
	if not m.aprendido or recargas.has(m.id):
		return false
	if not Game.use_mana(Game.custo(m)):
		recargas[m.id] = 0.3       # evita repetir o aviso a cada quadro
		Som.em(dono, "falha", dono.global_position, -8.0)
		return false
	recargas[m.id] = m.recarga
	return true

# Golpe recebido antes de soltar: a magia não saiu, então a mana volta e a recarga fica curta.
func cancelar(m: MagiaData) -> void:
	Game.add_mana(Game.custo(m))
	recargas[m.id] = 0.3

# Solta a magia. origem = mão (ou cajado); ponto = onde a mira aponta.
func disparar(m: MagiaData, origem: Vector3, ponto: Vector3) -> void:
	_soltar(m, origem, ponto)
	lancou.emit(m)
	_lancados += 1
	if Game.skills.eco.nivel > 0 and _lancados % (8 - 2 * int(Game.skills.eco.nivel)) == 0:
		await get_tree().create_timer(0.2, false).timeout
		if is_instance_valid(dono):
			_soltar(m, origem, ponto)

func _soltar(m: MagiaData, origem: Vector3, ponto: Vector3) -> void:
	match m.tipo:
		MagiaData.Tipo.PROJETIL:
			var peito := dono.global_position + Vector3(0, 1.2, 0)
			# mão enfiada numa parede: o projétil sai do peito e bate nela, em vez de nascer do outro lado
			var q := PhysicsRayQueryParameters3D.create(peito, origem, 1)
			var preso := not dono.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
			var de := peito if preso else origem
			var d := ((origem if preso else ponto) - de).normalized()
			var p := PROJETIL.instantiate()
			p.setup(de, d, m, mundo)
			dono.get_parent().add_child(p)
		MagiaData.Tipo.AREA:
			var e := EXPLOSAO.instantiate()
			e.setup(dono.global_position, m, mundo)
			dono.get_parent().add_child(e)
	Som.em(dono, m.som_lancar, origem, lerpf(-9.0, 0.0, m.potencia_atual()))
