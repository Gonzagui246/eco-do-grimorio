# Dados de um tipo de inimigo (resources/inimigos/*.tres).
class_name InimigoData
extends Resource

@export var id := "gosma"                    ## mesmo id do bestiário (Game.BEASTS)
@export var vida := 20.0
@export var dano := 6.0
@export var velocidade := 2.8
@export var cor := Color(0.45, 0.82, 0.3)

@export_group("Percepção")
@export var alcance_visao := 13.0
@export var alcance_perto := 4.5             ## percebe mesmo sem linha de visão
@export var alcance_desistir := 22.0
@export var raio_patrulha := 0.0             ## 0 = fica parado até perceber o jogador

@export_group("Ataque")
@export var alcance_ataque := 2.6
@export var raio_golpe := 2.7
@export var aviso := 0.8                     ## segundos de aviso antes do golpe
@export var recarga := 1.8
@export var tempo_reacao := 0.22             ## atordoamento ao levar dano

@export_group("Recompensa")
@export var item := "seiva"
@export var orbes := 3
