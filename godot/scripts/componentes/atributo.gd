# Componente de atributo com máximo, valor atual e regeneração: serve para vida e mana de qualquer personagem.
class_name Atributo
extends Node

signal mudou(atual: float, maximo: float)
signal esgotou

var maximo := 10.0
var atual := 10.0
var regen := 0.0
var atraso := 0.0
var _espera := 0.0

func iniciar(mx: float, rg := 0.0, at := 0.0) -> void:
	maximo = mx; atual = mx; regen = rg; atraso = at
	mudou.emit(atual, maximo)

func definir(v: float) -> void:
	var antes := atual
	atual = clampf(v, 0.0, maximo)
	if atual == antes:
		return
	mudou.emit(atual, maximo)
	if atual <= 0.0:
		esgotou.emit()

func somar(v: float) -> void:
	definir(atual + v)

func tirar(v: float) -> void:
	_espera = atraso
	definir(atual - v)

func gastar(v: float) -> bool:
	if atual < v:
		return false
	tirar(v)
	return true

func fracao() -> float:
	return atual / maxf(maximo, 0.001)

func _process(dt: float) -> void:
	if regen <= 0.0 or atual >= maximo:
		return
	_espera -= dt
	if _espera <= 0.0:
		somar(regen * dt)
