# Dados de uma magia. Para criar outra: duplique um .tres em resources/magias e ponha o id em Game.ORDEM_MAGIAS.
class_name MagiaData
extends Resource

enum Tipo { PROJETIL, AREA }

@export var id := ""
@export var nome := ""
@export var nome_curto := ""
@export var elemento := "Arcano"
@export var tipo := Tipo.PROJETIL
@export var cor := Color(0.6, 0.5, 1.0)
@export_multiline var desc := ""
@export_multiline var origem := ""          ## onde é desbloqueada (mostrado no Grimório)
@export var niveis: PackedStringArray = []

@export_group("Combate")
@export var custo := 2.0
@export var dano := 5.0
@export var recarga := 0.4
@export var alcance := 20.0                  ## metros que o projétil percorre
@export var velocidade := 18.0
@export var raio := 0.0                      ## raio da área, em metros (só AREA)
@export var empurrao := 3.0
@export var postura := 5.0                   ## quanto atordoa
@export var dano_por_nivel := 1.3            ## multiplicador por nível
@export var raio_por_nivel := 0.5            ## metros a mais por nível

@export_group("Apresentação")
@export var anim := "cast_mao"
@export var anim_velocidade := 1.5
@export var tempo_disparo := 0.18            ## segundos até a magia sair
@export var duracao := 0.4                   ## segundos até o Lio ficar livre
@export_range(0.0, 1.0) var potencia := 0.2  ## força visual no nível 1 (0 = fagulha, 1 = plena)
@export var som_lancar := "arcano"
@export var som_impacto := "impacto"

@export_group("Progressão")
@export var aprendido := false
@export var nivel := 0
@export var nivel_max := 5

func dano_atual() -> float:
	return dano * pow(dano_por_nivel, maxi(nivel - 1, 0))

func raio_atual() -> float:
	return raio + raio_por_nivel * maxi(nivel - 1, 0)

func potencia_atual() -> float:
	return lerpf(potencia, 1.0, float(maxi(nivel - 1, 0)) / maxi(nivel_max - 1, 1))
