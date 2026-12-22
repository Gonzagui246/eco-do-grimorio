## Algo que o Lio pode examinar ou usar. Mostra uma marca discreta quando ele chega perto.
class_name Interagivel
extends Node3D

signal usado

@export var acao := "Examinar"
@export var alcance := 1.7
@export var gesto := "alcancar"         ## animação do Lio: alcancar, abaixar ou "" (nenhuma)
@export var ativo := true
var visto := false                      ## já examinado ao menos uma vez


static func criar(pai: Node, onde: Vector3, acao_ := "Examinar", alcance_ := 1.7, gesto_ := "alcancar") -> Interagivel:
	var i := Interagivel.new()
	i.acao = acao_
	i.alcance = alcance_
	i.gesto = gesto_
	i.position = onde
	pai.add_child(i)
	return i


func _ready() -> void:
	add_to_group("interagivel")
