## Toca os sons de assets/audio: efeitos soltos no espaço, ambientes em repetição e música que troca devagar.
extends Node

const PASTA := "res://assets/audio/"

var _musica: AudioStreamPlayer
var _nome_musica := ""


## Na luta, muitos sons batem juntos: o limitador segura o pico para não estourar a caixa de som.
func _enter_tree() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:
		var l := AudioEffectHardLimiter.new()
		l.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, l)


func som(nome: String, repete := false) -> AudioStream:
	var s: AudioStreamWAV = load(PASTA + nome + ".wav")
	if repete:
		s = s.duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
	return s


## Efeito num ponto do mundo; Vector3.INF = sem lugar (interface, vozes na cabeça).
func tocar(nome: String, onde := Vector3.INF, volume := 0.0, tom := 1.0, espera := 0.0) -> void:
	if espera > 0.0:
		await get_tree().create_timer(espera, false).timeout
	var p: Node
	if onde == Vector3.INF:
		p = AudioStreamPlayer.new()
	else:
		p = AudioStreamPlayer3D.new()
		p.unit_size = 5.0
		p.max_distance = 60.0
	p.stream = som(nome)
	p.volume_db = volume
	p.pitch_scale = tom
	p.finished.connect(p.queue_free)
	get_tree().current_scene.add_child(p)
	if onde != Vector3.INF:
		p.global_position = onde
	p.play()


## Som contínuo preso a um lugar.
func ambiente(nome: String, pai: Node3D, onde: Vector3, volume := 0.0, alcance := 14.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = som(nome, true)
	p.position = onde
	p.volume_db = volume
	p.unit_size = 2.5
	p.max_distance = alcance
	p.autoplay = true
	pai.add_child(p)
	return p


## Som contínuo de fundo, sem lugar. Comece com volume baixo e use `ate` para subir.
func fundo(nome: String, volume := 0.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = som(nome, true)
	p.volume_db = volume
	p.autoplay = true
	get_tree().current_scene.add_child(p)
	return p


func ate(p: Node, volume: float, s: float) -> void:
	create_tween().tween_property(p, "volume_db", volume, s)


## Troca a música em `s` segundos; "" = silêncio.
func musica(nome: String, volume := -12.0, s := 4.0) -> void:
	if nome == _nome_musica:
		return
	_nome_musica = nome
	if is_instance_valid(_musica):
		var velha := _musica
		var t := create_tween()
		t.tween_property(velha, "volume_db", -60.0, s)
		t.tween_callback(velha.queue_free)
	_musica = null
	if nome != "":
		_musica = AudioStreamPlayer.new()
		_musica.stream = som(nome, true)
		_musica.volume_db = -50.0
		add_child(_musica)
		_musica.play()
		create_tween().tween_property(_musica, "volume_db", volume, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
