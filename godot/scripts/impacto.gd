# Um golpe chegando em alguém: o que tira e como o corpo reage.
class_name Impacto
extends RefCounted

enum Reacao { LEVE, EMPURRA, LANCA, DERRUBA, CRAVA }

var dano := 0.0
var postura := 0.0
var de := Vector3.ZERO         # de onde veio
var empurrao := 0.0
var reacao := Reacao.LEVE
var fonte := "golpe"           # golpe, ar, magia, ambiente, finalizacao, devolvida, estouro

static func novo(d: float, p: float, origem: Vector3, forca: float, r: Reacao, f := "golpe") -> Impacto:
	var i := Impacto.new()
	i.dano = d; i.postura = p; i.de = origem; i.empurrao = forca; i.reacao = r; i.fonte = f
	return i
