## Números da movimentação do Lio. Ajuste no arquivo resources/player/movimento_lio.tres, sem mexer no código.
class_name MovementData
extends Resource

@export_group("Velocidades (m/s)")
@export var andar := 1.5
@export var correr := 3.7
@export var disparar := 6.0
@export var agachado := 1.15
@export var foco := 1.75

@export_group("Peso")
@export var aceleracao := 20.0         ## m/s²: quanto maior, mais leve ele parece
@export var freio := 21.0
@export var giro := 14.0               ## rad/s parado ou andando
@export var giro_disparado := 7.5      ## rad/s correndo no máximo
@export var inclinacao := 6.5          ## graus que o corpo deita nas curvas
@export var gravidade := 20.0

@export_group("Meia-volta e parada")
@export var angulo_meia_volta := 150.0 ## graus entre o movimento e o comando
@export var tempo_meia_volta := 0.30
@export var velocidade_parada := 2.9   ## a partir daqui ele freia com o corpo; qualquer comando interrompe
@export var velocidade_minima := 4.4   ## abaixo disso não há meia-volta: ele só vira

@export_group("Corpo")
@export var altura_em_pe := 1.82
@export var altura_agachado := 1.30
