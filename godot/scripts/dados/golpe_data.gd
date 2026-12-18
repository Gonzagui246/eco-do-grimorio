# Dados de um golpe (resources/golpes/*.tres). O combo é um grafo: segue_leve e segue_pesado dizem qual golpe vem depois.
class_name GolpeData
extends Resource

@export var id := ""
@export var nome := ""
@export var anim := "golpe1"
@export var anim_velocidade := 1.5
@export var som := "corte"

@export_group("Força")
@export var dano := 4.0
@export var postura := 4.0                   ## quanto enche o atordoamento do inimigo
@export var alcance := 2.8
@export var arco := 130.0                    ## graus, à frente do Lio (360 = em volta)
@export var empurrao := 2.0
@export var reacao := Impacto.Reacao.LEVE
@export var mana := 1.2                      ## devolvida por inimigo acertado

@export_group("Tempo (segundos)")
@export var acerta := 0.12                   ## quando o golpe pega
@export var emenda := 0.2                    ## a partir daqui o próximo golpe já sai
@export var duracao := 0.45
@export var pausa := 0.04                    ## congela no acerto, para dar peso

@export_group("Movimento")
@export var avanco := 3.0                    ## m/s para a frente sem alvo
@export var aereo := false
@export var sobe := 0.0                      ## impulso vertical do Lio
@export var mergulho := false                ## cai e acerta ao tocar o chão
@export var gira := false

@export_group("Combo")
@export var segue_leve := ""
@export var segue_pesado := ""
@export var inclinacao := 0.0                ## ângulo do rastro de luz
