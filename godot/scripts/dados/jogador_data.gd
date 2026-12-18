# Dados de base do Lio (resources/jogador.tres).
class_name JogadorData
extends Resource

@export_group("Atributos")
@export var vida := 60.0
@export var mana := 30.0
@export var regen_mana := 0.8                ## por segundo; o grosso volta acertando golpes
@export var atraso_regen := 1.0              ## segundos sem gastar até voltar a regenerar

@export_group("Movimento")
@export var vel_andar := 2.4
@export var vel_correr := 6.2
@export var vel_mirando := 2.8
@export var vel_conjurando := 1.6
@export var gravidade := 22.0
@export var pulo := 8.2
@export var tolerancia_pulo := 0.12          ## pula mesmo um instante após sair da borda

@export_group("Esquiva")
@export var esquiva_vel := 13.0
@export var esquiva_duracao := 0.45
@export var esquiva_invulneravel := 0.36
@export var esquiva_recarga := 0.25

@export_group("Cajado")
@export var golpe_dano := 6.0
@export var golpe_alcance := 2.7
