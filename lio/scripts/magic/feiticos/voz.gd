## Voz: um grito que sai do peito em anéis de letras e empurra o ar, a poeira e quem estiver na frente.
## O que se vê está em conjuracoes/voz_grito.gd; aqui, quem ele alcança e quanto dói.
extends Node

const ABRE := 40.0                      ## graus para cada lado
const DANO := 26.0
const COMECO := 0.38                    ## os mesmos de lio_conjuras.py
const RITMO := 1.45

var m: MagicComponent
var nivel := 1
var _de := Vector3.ZERO
var _d := Vector3.FORWARD
var _grito: VozGrito
var _feridos: Array[Node3D] = []


static func juntar(m: MagicComponent, _nivel: int) -> void:
	MaoConjurada.na_luta("voz", m, COMECO, RITMO)


static func soltar(m: MagicComponent, nivel: int) -> void:
	var lio := m.lio
	var n: Node = load("res://scripts/magic/feiticos/voz.gd").new()
	n.m = m
	n.nivel = nivel
	n._de = lio.global_position
	n._d = Feitico.frente(lio)
	n._grito = VozGrito.criar(lio.get_parent(), n._de + Vector3.UP * 1.42 + n._d * 0.45, n._de.y, n._d, Feitico.por([10.0, 13.0, 16.0], nivel))
	n._grito.add_child(n)                   # acaba junto com ele
	if nivel == 3:
		EfeitosGolpe.onda(lio.get_parent(), n._de, 4.0, VozGrito.COR, 1.0)
		EfeitosGolpe.entulho(lio.get_parent(), n._de + n._d * 2.0, 10, 5.0)
	Sons.tocar("voz_grita", n._de + Vector3.UP * 1.4, 5.0)
	lio.camera.tremer(0.07)
	lio.camera.empurrar(-0.16)


func _physics_process(_dt: float) -> void:
	for a: Node3D in get_tree().get_nodes_in_group("alvo"):
		var v := a.global_position - _de
		v.y = 0.0
		if not a in _feridos and v.length() < _grito.frente() + 0.5 and (rad_to_deg(v.angle_to(_d)) < ABRE or v.length() < 1.6):
			_feridos.append(a)
			a.levar_golpe("voz", _de, roundi(DANO * Feitico.por(Feitico.DANO, nivel)), {"arma": "cajado", "feitico": true, "postura": 1.0, "empurra": 8.0 * (1.0 - 0.6 * v.length() / _grito.longe), "poder": "voz", "tonteia": true})
