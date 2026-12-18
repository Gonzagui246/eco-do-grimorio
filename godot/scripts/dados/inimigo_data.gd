# Dados de um tipo de inimigo (resources/inimigos/*.tres).
class_name InimigoData
extends Resource

@export var id := "gosma"                    ## mesmo id do bestiário (Game.BEASTS)
@export var nome := "Gosma do Musgo"
@export_file("*.tscn") var cena := "res://scenes/gosma.tscn"
@export var vida := 20.0
@export var postura := 18.0                  ## golpes enchem; ao estourar fica tonto e aceita finalização
@export var tempo_tonto := 4.0
@export var corpo := 0.7                     ## raio do corpo
@export var altura := 1.3
@export var pesado := false                  ## não recua, não sobe ao ar e tem finalização de três botões
@export var dano := 6.0
@export var velocidade := 2.8
@export var cor := Color(0.45, 0.82, 0.3)

@export_group("Percepção")
@export_enum("corpo", "longe") var papel := "corpo"
@export var distancia_cerco := 5.0           ## onde espera a vez de atacar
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
