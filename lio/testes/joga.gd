## Joga o capítulo como gente, para gravar em vídeo: a câmera gira aos poucos, ele lê os papéis, olha em volta e luta variando os golpes.
## ETAPA=0 ULTIMA=3 godot --path lio --write-movie x.avi --fixed-fps 30 -- --historia --joga
extends "res://testes/teste_historia.gd"

const PLANOS := {"cajado": ["LLL", "LLL", "LP", "LLP", "P", "PL", "PLL", "LPP"], "maos": ["LLL", "LLL", "LP", "LLP", "PL", "PLL", "LPP", "P"]}
const TECLA := {"L": "golpe", "P": "golpe_forte"}

var _yaw := INF
var _vel := 0.0                         ## radianos por segundo da câmera
var _pitch := deg_to_rad(-9.0)
var _meu := false                       ## neste quadro a luta já disse para onde andar e olhar
var _vai := Vector3.ZERO
var _olha := 0.0
var _depressa := false                  ## em luta e na mira a câmera responde mais rápido
var _papel: Node
var _pagina := -1
var _lendo := 0.0
var _plano := ""
var _ha := 0.0                          ## segundos desde o último botão
var _respira := 0.0
var _lado := 1.0
var _relogio := 0.0
var _espiada := 0.0                     ## ele olha para o lado de vez em quando
var _proxima_espiada := 5.0


func _physics_process(dt: float) -> void:
	_relogio += dt
	_ha += dt
	_respira -= dt
	for a in ["mover_esq", "mover_dir", "mover_frente", "mover_tras"]:
		Input.action_release(a)
	var livre := lio.controlavel and not cap.cena.ativa and Folha.aberta == null and Exame.aberto == null and Montagem.aberta == null
	if _yaw == INF or not livre and absf(angle_difference(_yaw, lio.camera.yaw)) > 0.02 or absf(angle_difference(_yaw, lio.camera.yaw)) > 0.6:
		_yaw = lio.camera.yaw               # a história mexeu na câmera
		_vel = 0.0
	_meu = false
	_depressa = false
	var pulou := cap.cena.pulou
	super(dt)
	if _terminou:
		return
	if cap.cena.ativa and not _pula:
		cap.cena.pulou = pulou               # gravando, o filme do sonho passa inteiro
	if not _meu:
		_olha = lio.camera.yaw
		_vai = Basis(Vector3.UP, _olha) * Vector3.FORWARD if Input.is_action_pressed("mover_frente") else Vector3.ZERO
	var mirando := Input.is_action_pressed("foco")
	_depressa = _depressa or mirando
	if livre:
		if not _depressa:
			_espia(dt)
		var falta := angle_difference(_yaw, _olha + (_espiada if not _depressa else 0.0))
		if not _depressa:
			falta -= clampf(falta, -0.10, 0.10)
		var rapido := 7.5 if mirando else 5.0 if _depressa else 1.9
		_vel = lerpf(_vel, clampf(falta * rapido, -rapido * 0.8, rapido * 0.8), 1.0 - exp(-(16.0 if _depressa else 6.0) * dt))
		_yaw = wrapf(_yaw + _vel * dt, -PI, PI)
		_pitch = lio.camera.pitch if mirando else lerpf(_pitch, deg_to_rad((1.5 if SonhoBreu.agora else -9.0) + 2.6 * sin(_relogio * 0.31) + 1.4 * sin(_relogio * 0.83)), 1.0 - exp(-2.5 * dt))
	else:
		_yaw = lio.camera.yaw
	if SonhoBreu.agora and SonhoBreu.agora.guiando > 0.0:
		_yaw = lio.camera.yaw
		_vel = 0.0
	lio.camera.yaw = _yaw
	if livre and not mirando:
		lio.camera.pitch = _pitch
	Input.action_release("mover_frente")
	if _vai.length() > 0.05:
		var l := Basis(Vector3.UP, -_yaw) * _vai
		for par: Array in [["mover_dir", l.x], ["mover_esq", -l.x], ["mover_tras", l.z], ["mover_frente", -l.z]]:
			if par[1] > 0.01:
				Input.action_press(par[0], minf(par[1], 1.0))


## Andando, de vez em quando ele olha o lugar.
func _espia(dt: float) -> void:
	_proxima_espiada -= dt
	if _proxima_espiada < 0.0:
		var t := create_tween()
		var para := randf_range(0.35, 0.65) * (1.0 if randf() < 0.5 else -1.0)
		t.tween_property(self, "_espiada", para, 0.9).set_trans(Tween.TRANS_SINE)
		t.tween_interval(randf_range(0.5, 1.1))
		t.tween_property(self, "_espiada", 0.0, 1.0).set_trans(Tween.TRANS_SINE)
		_proxima_espiada = randf_range(7.0, 13.0)


## O tempo de ler cada página, ou de girar a peça na mão.
func _le() -> void:
	var o: Node = Exame.aberto if Exame.aberto else Folha.aberta
	var pag: int = Folha.aberta._pagina if Folha.aberta and not Exame.aberto else 0
	if o != _papel or pag != _pagina:
		_papel = o
		_pagina = pag
		_lendo = 2.6 if Exame.aberto else 4.6 if pag == 0 else 3.6
	_lendo -= get_physics_process_delta_time()
	if _lendo > 0.0 and not (Folha.aberta and Folha.aberta.qual == "mapa"):
		_soltar()
		return
	super()


## Só solta o feitiço depois que a câmera chegou no alvo.
func _magia(arma: String, acao: String, onde: Vector3) -> void:
	var v := onde - lio.global_position
	var q := atan2(-v.x, -v.z)
	_depressa = true
	if absf(angle_difference(_yaw, q)) > 0.10:
		_soltar()
		lio.camera.yaw = q
		return
	super(arma, acao, onde)


func _lutar() -> void:
	_meu = true
	_depressa = true
	_vai = Vector3.ZERO
	_olha = lio.camera.yaw
	var alvo: Caminhante = null
	var perto := 0
	for m: Caminhante in get_tree().get_nodes_in_group("criatura"):
		if m.estado == Caminhante.E.MORTO:
			continue
		var q := m.global_position.distance_to(lio.global_position)
		perto += int(q < 4.2)
		if alvo == null or q < alvo.global_position.distance_to(lio.global_position):
			alvo = m
	if not alvo:
		return
	var d := alvo.global_position - lio.global_position
	d.y = 0.0
	var longe := d.length()
	var f := d.normalized()
	var de_lado := f.cross(Vector3.UP) * _lado
	var comb: CombatComponent = cap.combate
	_olha = atan2(-d.x, -d.z) + 0.16 * _lado
	var quer := "maos" if alvo._casca > 0.0 else "cajado"
	if comb.arma != quer and _acao <= 0.0 and _ha > 0.5 and _plano == "":
		_aperta("arma_" + quer)
		_acao = 0.7
		_ha = 0.0
		return
	if comb.vida < 42 and _acao <= 0.0 and Progresso.pertences.get("erva", 0) > 0 and longe > 2.2:
		_aperta("erva")
		_acao = 1.4
		return
	var avisa: bool = (alvo.estado == Caminhante.E.GOLPE and alvo._avisou or alvo is Forjador and (alvo as Forjador)._armou) and longe < 4.2
	if avisa and not _viu_golpe and randf() < 0.86:
		_lado = 1.0 if randf() < 0.5 else -1.0
		_vai = f.cross(Vector3.UP) * _lado
		_aperta("esquivar")
		_plano = ["L", "LLL"].pick_random()
		_acao = 0.42
		_ha = 0.0
	_viu_golpe = avisa
	if _acao > 0.0 and _ha < 0.2:
		return
	var da_arma: Dictionary = Poderes.da_arma(comb.arma)
	var pronto := func(qual: String) -> bool: return comb.magia.qual(qual) != "" and da_arma.has(qual) and comb.magia.recargas.get(da_arma[qual], 0.0) <= 0.0
	if _plano == "" and _respira <= 0.0 and _ha > 0.5 and lio.estados.livre():
		if pronto.call("pesado") and (longe < 3.2 and (perto > 1 or alvo.ficha.tamanho > 1.1) if comb.arma == "maos" else longe > 2.6 and longe < 8.0):
			_aperta("feitico_pesado")
			_ha = 0.0
			_respira = 1.1
			return
		if pronto.call("leve") and longe < (3.6 if comb.arma == "maos" else 7.0) and randf() < 0.6:
			_aperta("feitico")
			_ha = 0.0
			_respira = 0.6
			return
	var alcanca := 2.3 if comb.arma == "maos" else 2.9
	if longe > alcanca:
		_vai = f
		if longe > 4.0:
			_plano = ""
		return
	if _respira > 0.0:
		_vai = de_lado * 0.9 + f * (0.25 if longe > 2.0 else -0.35)
		return
	if _plano == "":
		_plano = PLANOS[comb.arma].pick_random()
	if comb._pedido == "" and _ha > 0.24:
		_aperta(TECLA[_plano[0]])
		_ha = 0.0
		_plano = _plano.substr(1)
		if _plano == "":
			_respira = randf_range(0.7, 1.3)
			if randf() < 0.4:
				_lado = -_lado
