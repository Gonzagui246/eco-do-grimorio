## O lago e a cabana: a luz o conduz até a margem, apaga, e a água devolve quem ficou nela; depois, a casa de quem estudava as letras.
class_name LagoLuta
extends Node

const MARGEM := [Vector3(413.6, -2.3, -73.4), Vector3(413.8, -2.3, -78.6), Vector3(414.4, -2.3, -76.0)]     ## de onde eles se levantam, já no fundo
const ONDAS := [["afogado"], ["afogado_lama", "afogado"]]

var cap: Capitulo1
var _molhados: Array[Caminhante] = []
var _gota := 0.0
var _na_agua := false

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena
@onready var tela: Interface = cap.tela


func lago(retomou: bool) -> void:
	if retomou:
		cap.na_jornada("noite", 40)
	var j := mundo.jornada
	var l := j.lugares
	mundo.atmosfera.mudar("noite")
	if not is_instance_valid(cap.luz):
		cap.acender_luz(lio.global_position + Vector3(-1.0, 1.6, -5.0))
	cap.objetivo("luz")
	j.luz = cap.luz
	cap.luz.conduzir(j.curva)
	await cap.ate(func() -> bool: return lio.global_position.z < -66.0)
	cap.pensar("lago")
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.praia) < 5.6)
	cap.objetivo("")
	await _apaga(l)
	await _luta(l)
	await _volta(l)


## A luz vai até o fim do píer e some. O silêncio chega antes deles.
func _apaga(l: Dictionary) -> void:
	var j := mundo.jornada
	cap.luz.passear([l.pier + Vector3(0.5, 1.7, 0), l.pier_fim + Vector3(-0.8, 1.5, 0), l.pier_fim + Vector3(1.8, 0.9, 0)] as Array[Vector3], 4.2)
	await cap.espera(4.3)
	j.luz = null
	cap.luz.apagar(0.9)
	j.lago.anel(l.pier_fim + Vector3(1.8, 0, 0), 1.6)
	Sons.tocar("estranho", l.pier_fim, 4.0)
	Sons.ate(cap.som_da_noite, -60.0, 0.8)
	mundo.atmosfera.mudar("luar", 6.0)
	create_tween().tween_property(j.lago, "sombra", 1.0, 5.0)
	await cap.espera(1.6)
	cap.pensar("calou")
	for i in 9:
		j.lago.anel(MARGEM[i % 3] + Vector3(randf_range(-1.6, 1.0), 0, randf_range(-1.0, 1.0)), 0.6 + 0.12 * i)
		await cap.espera(0.42)


func _luta(l: Dictionary) -> void:
	var b := Batalha.criar(cap, cap.no_chao(l.praia + Vector3(-1.2, 1.0, 1.5)), Vector3(1, 0, 0))
	b.chega = _sai_da_agua
	_na_agua = true
	var disse := [false]
	cap.combate.golpeou.connect(func(_g: String, _n: int) -> void:
		for c in _molhados:
			if is_instance_valid(c) and c._casca > 0.0 and cap.combate.arma == "cajado" and lio.global_position.distance_to(c.global_position) < 3.2 and not disse[0]:
				disse[0] = true
				cap.pensar("resvala")
				tela.licao("Trocar de arma", "1  cajado\n2  mãos", "")
				cap.ate(func() -> bool: return cap.combate.arma == "maos" or not _na_agua, tela.fecha_licao))
	await b.lutar(ONDAS, MARGEM)
	_na_agua = false
	_molhados.clear()


func _sai_da_agua(c: Caminhante, k: int) -> void:
	_molhados.append(c)
	await cap.espera(0.5 + 0.9 * k)
	if not is_instance_valid(c):
		return
	for i in 3:
		mundo.jornada.lago.anel(c.global_position, 1.8 - 0.4 * i)
		await cap.espera(0.18)
	Sons.tocar("riacho", c.global_position, 2.0, 1.3)


func _process(dt: float) -> void:
	if not _na_agua:
		return
	_gota -= dt
	if _gota > 0.0:
		return
	_gota = 0.34
	var lago_: Lago = mundo.jornada.lago
	for c in _molhados:
		if is_instance_valid(c) and lago_.funda(c.global_position) > 0.05 and c.velocity.length() > 0.3:
			lago_.anel(c.global_position, 0.75)


func _volta(l: Dictionary) -> void:
	var j := mundo.jornada
	mundo.atmosfera.mudar("noite", 14.0)
	create_tween().tween_property(j.lago, "sombra", 0.0, 6.0)
	await cap.espera(1.4)
	cap.pensar("nao_eram_bichos")
	await cap.espera(2.6)
	cap.luz.colocar(l.pier + Vector3(1.0, 1.4, 0))
	cap.luz.acender(2.0)
	Sons.tocar("luz_surge", l.pier, -8.0)
	await cap.espera(2.0)


# ------------------------------------------------------------------ a cabana

func cabana(retomou: bool) -> void:
	if retomou:
		cap.na_jornada("noite", 60)
	var j := mundo.jornada
	var l := j.lugares
	if not is_instance_valid(cap.luz) or cap.luz.forca < 0.2:
		cap.acender_luz(lio.global_position + Vector3(0.5, 1.6, -4.0))
	cap.objetivo("cabana")
	j.luz = cap.luz
	cap.luz.conduzir(j.curva)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.porta) < 9.5)
	# ela entra primeiro, e a casa responde
	cap.luz.passear([l.porta + Vector3(0.0, 1.5, 1.6), l.porta + Vector3(0.05, 1.45, -0.4), l.manual + Vector3(-0.8, 0.75, 0.3)] as Array[Vector3], 4.4)
	await cap.espera(3.2)
	j.acender_velas(true, 4.2)                     # uma a uma, da porta para o fundo
	Sons.tocar("luz_surge", l.manual, -10.0, 1.2)
	await cap.ate(func() -> bool: return lio.global_position.distance_to(l.cabana) < 2.6)
	cap.pensar("outra_casa")
	cap.objetivo("vasculhar")
	cap.coisa("estante", l.cabana + Vector3(-0.4, 1.2, -1.75), 1.5)
	cap.coisa("lareira_fria", l.cabana + Vector3(-2.4, 0.5, -0.35), 1.5, "abaixar")
	var copia := cap.coisa("copia_carta", l.cabana + Vector3(0.45, 1.05, -1.75), 1.5, "alcancar", "Ler o papel dobrado")
	copia.usado.connect(func() -> void:
		if not copia.ativo:
			return
		copia.ativo = false
		lio.controlavel = false
		cap.calar()
		await Folha.abrir(cap, "copia_carta").fechou
		lio.controlavel = true
		cap.pensar("li_copia"))
	var bau := cap.coisa("bau_cabana", l.bau, 1.5, "abaixar", "Abrir")
	bau.usado.connect(func() -> void:
		if bau.ativo:
			bau.ativo = false
			Sons.tocar("rangido", l.bau, -4.0, 1.2)
			cap.guardar("erva", 3))
	var manual := cap.coisa("manual", l.manual, 1.6, "", "Ler")
	await manual.usado
	manual.ativo = false
	cap.calar()
	lio.controlavel = false
	var f := Folha.abrir(cap, "manual")
	await f.fechou
	lio.controlavel = true
	cap.pensar("li_manual")
	await cap.espera(4.4)
	cap._voz("ajudar", "voz_2")
	await cap.espera(3.2)
	cap.luz.passear([l.manual + Vector3(-0.8, 1.0, 1.0), l.porta + Vector3(0.05, 1.5, 0.2), l.porta + Vector3(-1.8, 1.7, 2.6)] as Array[Vector3], 3.6)
	await cap.espera(3.0)
