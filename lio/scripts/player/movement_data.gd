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

@export_group("Fôlego")
@export var folego := 100.0            ## quanto ar cabe
@export var folego_passo := 30.0       ## esquiva curta, para os lados ou para trás: três seguidas e acabou
@export var folego_rolamento := 45.0   ## rolar para a frente: vai mais longe e cansa mais
@export var folego_corrida := 10.0     ## por segundo disparado
@export var folego_volta := 24.0       ## por segundo, descansando; correndo volta mais devagar
@export var folego_descanso := 0.9     ## segundos sem esforço até o ar começar a voltar
@export var folego_minimo := 35.0      ## depois de esgotar, só esquiva e dispara daqui para cima
@export var entre_esquivas := 0.28     ## segundos no chão entre uma esquiva e outra
@export var sem_ar := 0.80             ## quanto da corrida sobra quando ele está esgotado

@export_group("Corpo")
@export var altura_em_pe := 1.82
@export var altura_agachado := 1.30
