## Números da movimentação do Lio. Ajuste no arquivo resources/player/movimento_lio.tres, sem mexer no código.
class_name MovementData
extends Resource

@export_group("Velocidades (m/s)")
@export var andar := 1.5
@export var correr := 3.5
@export var disparar := 5.4
@export var agachado := 1.15
@export var foco := 1.45

@export_group("Peso")
@export var aceleracao := 9.0          ## m/s²: quanto maior, mais leve ele parece
@export var freio := 13.0
@export var giro := 8.5                ## rad/s parado ou andando
@export var giro_disparado := 4.2      ## rad/s correndo no máximo
@export var inclinacao := 5.0          ## graus que o corpo deita nas curvas
@export var gravidade := 20.0

@export_group("Meia-volta e parada")
@export var angulo_meia_volta := 130.0 ## graus entre o movimento e o comando
@export var tempo_meia_volta := 0.42
@export var velocidade_minima := 2.9   ## abaixo disso não há parada brusca nem meia-volta

@export_group("Corpo")
@export var altura_em_pe := 1.82
@export var altura_agachado := 1.30
