## Uma luta da história: põe os monstros em ondas, espera o fim e, se o Lio cair, recomeça a mesma onda.
class_name Batalha
extends Node

signal _acabou(venceu: bool)

var cap: Capitulo1
var vivos: Array[Caminhante] = []
var onde := Vector3.ZERO                ## onde o Lio se levanta depois de cair
var olha := Vector3.FORWARD
var limites := Callable()
var chega := Callable()                 ## recebe cada monstro que entra: (criatura, número dele na onda)
var ao_renascer := Callable()
var _caidas := 0                        ## quantas vezes o Lio já caiu nesta onda
var _tinha := {}                        ## ervas, poções e raízes no começo da onda: quem cai recomeça com elas


static func criar(c: Capitulo1, volta_a: Vector3, olhando: Vector3, lim := Callable()) -> Batalha:
	var b := Batalha.new()
	b.cap = c
	b.onde = volta_a
	b.olha = olhando
	b.limites = lim
	c.add_child(b)
	return b


## Cada onda é uma lista de tipos (fichas_monstros.gd); `de_onde`, os pontos por onde eles entram.
func lutar(ondas: Array, de_onde: Array) -> void:
	cap.batalha = self
	cap.combate.caiu.connect(_caiu)
	Diretor.recomecar()
	Sons.ate(cap.som_da_noite, -60.0, 1.0)
	var i := 0
	while i < ondas.size():
		for n: String in ["erva", "pocao", "raiz"]:
			_tinha[n] = Progresso.pertences.get(n, 0)
		_poe(ondas[i], de_onde)
		var venceu: bool = await _acabou
		if venceu:
			i += 1
			_caidas = 0
			if i < ondas.size():
				await cap.espera(1.5)
		else:
			_caidas += 1
			await _renasce()
	cap.combate.caiu.disconnect(_caiu)
	cap.batalha = null
	Sons.ate(cap.som_da_noite, -22.0, 6.0)
	queue_free()


func _poe(tipos: Array, de_onde: Array) -> void:
	vivos.clear()
	for k in tipos.size():
		var c: Caminhante = Forjador.new() if tipos[k] == "forjador" else Caminhante.new()
		c.tipo = tipos[k]
		c.lio = cap.lio
		c.limites = limites
		c.position = de_onde[k % de_onde.size()] + Vector3(0, 0.15, 0) + Vector3(0.9, 0, 0.6) * (k / de_onde.size())
		c.morreu.connect(_morreu)
		cap.mundo.add_child(c)
		_cansa(c)
		vivos.append(c)
		if chega.is_valid():
			chega.call(c, k)
		_vem(c, 0.5 + 0.9 * k)


## Quem cai não vence por insistência: a cada queda na mesma onda eles voltam um pouco mais gastos, sem aviso na tela.
func _cansa(c: Caminhante) -> void:
	if _caidas == 0:
		return
	c.ficha = c.ficha.duplicate()
	c.ficha.vida *= maxf(0.64, 1.0 - 0.12 * _caidas)
	c.ficha.dano *= maxf(0.76, 1.0 - 0.08 * _caidas)
	c.vida = c.ficha.vida


## Ele já sabe onde o Lio está: não fica farejando no meio de uma luta marcada.
func _vem(c: Caminhante, s: float) -> void:
	await cap.espera(s)
	if is_instance_valid(c) and not c.acordada and c.estado != Caminhante.E.MORTO:
		c._acorda()


## Um tranco forte pode jogar alguém para trás de uma parede, onde o Lio não alcança: ele volta por onde entrou.
func _physics_process(_dt: float) -> void:
	if not limites.is_valid() or Engine.get_physics_frames() % 60 != 0:
		return
	for c in vivos:
		if is_instance_valid(c) and c.estado != Caminhante.E.MORTO and c.acordada and limites.call(c.global_position.x, c.global_position.z) > 1.5:
			c.global_position = cap.no_chao(onde + olha.normalized() * 4.0 + Vector3.UP * 0.5) + Vector3.UP * 0.1
			c.velocity = Vector3.ZERO


func _morreu() -> void:
	for c in vivos:
		if is_instance_valid(c) and c.estado != Caminhante.E.MORTO:
			return
	_acabou.emit(true)


func _caiu() -> void:
	_acabou.emit(false)


func _renasce() -> void:
	await cap.espera(1.5)
	cap.tela.escurecer(1.0, 1.0)
	await cap.espera(1.3)
	for c in vivos:
		if is_instance_valid(c):
			c.queue_free()
	vivos.clear()
	Diretor.recomecar()
	cap.combate.reviver()
	for n: String in _tinha:
		Progresso.pertences[n] = maxi(_tinha[n], Progresso.pertences.get(n, 0))
	Progresso.pertences["erva"] = maxi(2, Progresso.pertences.get("erva", 0))      # quem chegou sem nada não fica preso na luta
	Progresso.mudou.emit()
	if ao_renascer.is_valid():
		ao_renascer.call()
	cap.volta_ao_jogo(cap.mundo.atmosfera.hora, onde, olha)
	await cap.espera(1.4)
