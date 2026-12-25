## O que o Lio sente durante a luta: vida, concentração, poder aceso, sequência de golpes e a vida de cada criatura.
## Só aparece quando importa; andando em paz a tela fica limpa.
class_name Painel
extends Control

const VIDA := Color(0.78, 0.16, 0.11)
const X := 62.0

var lio: PlayerController
var _combate: CombatComponent
var _visto := 0.0
var _vida := 1.0                        ## a que está desenhada
var _atraso := 1.0                      ## a parte clara, que demora a descer
var _carga := 0.0                       ## o aro do especial
var _ar := 1.0                          ## o fôlego desenhado
var _ar_visto := 0.0
var _ar_nega := 0.0
var _nega := 0.0                        ## pisca quando o feitiço ainda não voltou
var _voltou := 0.0                      ## clarão curto quando ele volta
var _cheio := 1.0
var _golpe := ""
var _golpe_t := 0.0
var _xp := 0
var _xp_t := 0.0
var _mexeu := 0.0
var _inimigos := {}                     ## id -> [vida desenhada, atraso, visto]
var _normal: Font = load(Interface.FONTE % "500-normal")
var _italico: Font = load(Interface.FONTE % "500-italic")
var _runas: Texture2D = AneisMagia.RUNAS


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combate = lio.get_node("CombatComponent")
	_combate.magia.ainda_nao.connect(func() -> void: _nega = 1.0)
	_combate.trocou_de_arma.connect(func(_a: String) -> void: _mexeu = 2.5)
	lio.folego.faltou.connect(func() -> void: _ar_nega = 1.0)
	_combate.golpeou.connect(func(g: String, n: int) -> void:
		if n > 0:
			_golpe = Golpes.FICHAS[g].nome
			_golpe_t = 2.2)
	Progresso.ganhou_experiencia.connect(func(n: int) -> void:
		_xp = (_xp if _xp_t > 0.0 else 0) + n
		_xp_t = 3.5)
	Progresso.mudou.connect(func() -> void: _mexeu = 3.0)


func _process(dt: float) -> void:
	var de_relogio := dt / maxf(Engine.time_scale, 0.01)
	var luta := is_instance_valid(_combate.alvo) or _combate.vida < _combate.VIDA - 0.5 or _mexeu > 0.0
	var pode: bool = lio.controlavel and (_combate.liberado.golpe or Progresso.poder != "" or Progresso.maos) or lio.estados.atual == PlayerStateMachine.State.DEAD
	_visto = move_toward(_visto, 1.0 if pode and (luta or Progresso.prova) else 0.0, de_relogio * 2.5)
	_vida = lerpf(_vida, _combate.vida / _combate.VIDA, 1.0 - exp(-14.0 * de_relogio))
	_atraso = maxf(_vida, move_toward(_atraso, _vida, de_relogio * 0.28))
	_nega = move_toward(_nega, 0.0, de_relogio * 1.6)
	_voltou = move_toward(_voltou, 0.0, de_relogio * 2.2)
	var f := _combate.magia.qual()
	var k := _combate.magia.pronto(f) if f != "" else 0.0
	if k >= 1.0 and _cheio < 1.0:
		_voltou = 1.0
	_cheio = k
	var ar := lio.folego.ar / lio.dados.folego
	_ar = lerpf(_ar, ar, 1.0 - exp(-16.0 * de_relogio))
	_ar_visto = move_toward(_ar_visto, 1.0 if lio.controlavel and lio.escala < 1.1 and (ar < 0.72 or _ar_visto > 0.0 and ar < 0.995) else 0.0, de_relogio * 3.0)
	_ar_nega = move_toward(_ar_nega, 0.0, de_relogio * 1.4)
	_carga = lerpf(_carga, _combate.especial.carga / 100.0, 1.0 - exp(-9.0 * de_relogio))
	_golpe_t -= de_relogio
	_xp_t -= de_relogio
	_mexeu -= de_relogio
	queue_redraw()


## Barra com as pontas em bico, como risco de pena.
func _barra(p: Vector2, larg: float, alto: float, cheio: float, cor: Color) -> void:
	if cheio <= 0.002:
		return
	var h := alto * 0.5
	var w := larg * clampf(cheio, 0.0, 1.0)
	if w < 1.0:                             # quase vazia: não dá um desenho
		return
	var bico := minf(h * 1.6, w * 0.48)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, h), p + Vector2(bico, 0), p + Vector2(w - bico, 0), p + Vector2(w, h), p + Vector2(w - bico, alto), p + Vector2(bico, alto)]), cor)


func _letra(f: Font, p: Vector2, texto: String, tam: int, cor: Color, lado := HORIZONTAL_ALIGNMENT_LEFT, larg := -1.0) -> void:
	draw_string_outline(f, p + Vector2(0, 1), texto, lado, larg, tam, 6, Color(0, 0, 0, 0.55 * cor.a))
	draw_string(f, p, texto, lado, larg, tam, cor)


func _draw() -> void:
	_inimigos_na_tela()
	_folego()
	if _visto < 0.01:
		return
	var a := smoothstep(0.0, 1.0, _visto)
	var y := size.y - 92.0
	var maos := _combate.arma == "maos"
	var p: Dictionary = (Poderes.MAOS if Progresso.maos else {}) if maos else Poderes.FICHAS.get(Progresso.poder, {})
	var cor: Color = p.get("cor", Interface.OURO)
	# medalhão com a arma que está na mão: os punhos, a runa acesa ou só a madeira
	var c := Vector2(X + 34, y + 16)
	draw_circle(c, 37, Color(0.02, 0.022, 0.03, 0.62 * a))
	for i in 3:
		draw_arc(c, [37.0, 33.5, 26.0][i], 0, TAU, 64, Color(cor.lerp(Interface.CLARO, 0.35), [0.9, 0.35, 0.25][i] * a), [1.8, 1.0, 1.0][i], true)
	_faixa_de_runas(c, 29.7, 6.0, Color(cor, 0.75 * a))
	_simbolo("maos" if maos else Progresso.poder if p else "cajado", c, 14.0, Color(cor.lerp(Color.WHITE, 0.35), a))
	if Progresso.especial:
		_aro_do_especial(c, a)
	# vida e concentração
	var x := X + 84
	var larg := 250.0 * _combate.VIDA / Progresso.VIDA_BASE
	_barra(Vector2(x - 2, y - 2), larg + 4, 15, 1.0, Color(0.02, 0.02, 0.025, 0.70 * a))
	_barra(Vector2(x, y), larg, 11, _atraso, Color(0.93, 0.80, 0.62, 0.85 * a))
	var bate := 0.18 * maxf(0.0, sin(Time.get_ticks_msec() * 0.008)) if _vida < 0.3 else 0.0
	_barra(Vector2(x, y), larg, 11, _vida, Color(VIDA.lightened(bate), a))
	_barra(Vector2(x + 4, y + 2), larg - 8, 2.5, _vida, Color(1.0, 0.62, 0.50, 0.35 * a))
	# o Feitiço da arma que está na mão
	var f := _combate.magia.qual()
	if f != "":
		_mostrador(Vector2(x + 18, y + 40), f, cor, a)
	if not maos and Progresso.poderes.size() > 1:
		for i in Progresso.poderes.size():
			var este := Progresso.poderes[i] == Progresso.poder
			var cp: Color = Poderes.FICHAS[Progresso.poderes[i]].cor
			_simbolo(Progresso.poderes[i], Vector2(X + 34 + (i - (Progresso.poderes.size() - 1) * 0.5) * 24, y + 72), 7.5 if este else 5.0, Color(cp.lerp(Color.WHITE, 0.3 if este else 0.0), (1.0 if este else 0.45) * a))
	var xi := x + larg + 18
	for i: Array in [["erva", "R", "erva %d"], ["pocao", "T", "poção %d"]]:
		if Progresso.tem(i[0]) > 0:
			var t: String = i[2] % Progresso.tem(i[0])
			_letra(_normal, Vector2(xi, y + 12), "" if Interface.toque else i[1], 17, Color(Interface.OURO, a))
			_letra(_normal, Vector2(xi + 16, y + 12), t, 17, Color(Interface.CLARO, 0.85 * a))
			xi += 16 + _normal.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18
	if _xp_t > 0.0:
		_letra(_italico, Vector2(x, y - 16), "+%d de experiência" % _xp, 21, Color(Interface.OURO, a * minf(1.0, _xp_t)))
	# a sequência
	var n := _combate.acertos_seguidos
	if _golpe_t > 0.0 and n > 0:
		var g := a * minf(1.0, _golpe_t * 1.4)
		var dx := size.x - 420.0
		_letra(_italico, Vector2(dx, size.y * 0.27), _golpe, 32, Color(Interface.CLARO, g), HORIZONTAL_ALIGNMENT_RIGHT, 350)
		if n > 1:
			var pulo := 1.0 + 0.22 * maxf(0.0, _golpe_t - 2.0) / 0.2
			_letra(_normal, Vector2(dx, size.y * 0.27 + 42), "%d golpes seguidos" % n, int(22 * pulo), Color(cor.lerp(Interface.OURO, 0.5), g), HORIZONTAL_ALIGNMENT_RIGHT, 350)


## O Feitiço: a tecla dentro do círculo, a recarga em volta e o nome ao lado.
func _mostrador(c: Vector2, f: String, cor: Color, a: float) -> void:
	var k := _cheio
	var pronto := k >= 1.0
	var nega := _nega * absf(sin(_nega * 14.0))
	var r := 15.0
	draw_circle(c, r + 2, Color(0.02, 0.022, 0.03, 0.66 * a))
	if pronto:
		draw_circle(c, r - 2, Color(cor, (0.30 + 0.5 * _voltou) * a))
	draw_arc(c, r, 0, TAU, 40, Color(Interface.CLARO, 0.18 * a), 2.0, true)
	draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * minf(k, 0.9999), 40, Color(cor.lerp(Color(1, 0.15, 0.08), nega), (1.0 if pronto else 0.75) * a), 2.6, true)
	if _voltou > 0.0:
		draw_arc(c, r + 10.0 * (1.0 - _voltou), 0, TAU, 40, Color(cor.lerp(Color.WHITE, 0.4), _voltou * a), 2.0, true)
	if pronto:
		_letra(_normal, c + Vector2(-20, 6), "" if Interface.toque else "F", 17, Color(Interface.CLARO, a), HORIZONTAL_ALIGNMENT_CENTER, 40)
	else:
		_letra(_normal, c + Vector2(-20, 6), str(ceili(_combate.magia.recargas.get(f, 0.0))), 16, Color(Interface.CLARO, 0.75 * a), HORIZONTAL_ALIGNMENT_CENTER, 40)
	_letra(_italico, c + Vector2(24, 6), _combate.magia.ficha(f).nome, 19, Color(cor.lerp(Interface.CLARO, 0.6), (0.95 if pronto else 0.5) * a))


## O ar que resta: uma linha clara, só quando começa a faltar. Fica vermelha quando ele tenta e não consegue.
func _folego() -> void:
	if _ar_visto < 0.01:
		return
	var a := smoothstep(0.0, 1.0, _ar_visto)
	var p := Vector2(X + 84, size.y - 104.0)
	var cor := Color(0.80, 0.88, 0.82) if not lio.folego.esgotado else Color(0.86, 0.52, 0.34)
	cor = cor.lerp(Color(1.0, 0.18, 0.12), _ar_nega * absf(cos(_ar_nega * 11.0)))
	_barra(p - Vector2(2, 2), 194, 8, 1.0, Color(0.02, 0.02, 0.025, 0.62 * a))
	_barra(p, 190, 4, _ar, Color(cor, 0.95 * a))
	var m := p.x + 190 * lio.dados.folego_minimo / lio.dados.folego
	if lio.folego.esgotado:                 # até onde precisa encher para ele aguentar de novo
		draw_line(Vector2(m, p.y - 3), Vector2(m, p.y + 7), Color(Interface.CLARO, 0.7 * a), 1.0)


## O aro dourado em volta do medalhão: enche lutando e escorre enquanto ele é gigante.
func _aro_do_especial(c: Vector2, a: float) -> void:
	var e := _combate.especial
	var pronto := e.carga >= 100.0 or e.ativo
	var pulsa := (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)) if pronto else 0.0
	draw_arc(c, 44.0, 0, TAU, 72, Color(0.02, 0.022, 0.03, 0.62 * a), 8.0, true)
	if _carga > 0.004:
		var ouro := GiganteLuz.COR.lerp(Color.WHITE, 0.15 + 0.35 * pulsa)
		draw_arc(c, 44.0, -PI * 0.5, -PI * 0.5 + TAU * minf(_carga, 0.9999), 72, Color(ouro, 0.95 * a), 4.5, true)
		if pronto:
			draw_arc(c, 44.0, 0, TAU, 72, Color(GiganteLuz.COR, 0.22 * pulsa * a), 13.0, true)
	if pronto:
		var p := Vector2(X - 6, c.y - 62)
		for t: Array in ([["F", "juízo do céu", 118.0], ["X", "clarão", 0.0]] if e.ativo else [["X", Poderes.GIGANTE.mago.nome, 0.0]]):
			_letra(_normal, p, t[0], 19, Color(Interface.OURO, a))
			_letra(_italico, p + Vector2(18, 0), t[1], 22, Color(Interface.CLARO, (0.75 + 0.25 * pulsa) * a))
			p.x += t[2] + 18


func _faixa_de_runas(c: Vector2, r: float, alto: float, cor: Color) -> void:
	var gira := Time.get_ticks_msec() * 0.00012
	var partes := 40
	for i in partes:
		var a0 := TAU * i / partes + gira
		var a1 := TAU * (i + 1) / partes + gira
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for k: Array in [[a0, 1.0, 0.0], [a1, 1.0, 0.0], [a1, -1.0, 1.0], [a0, -1.0, 1.0]]:
			pts.append(c + Vector2(cos(k[0]), sin(k[0])) * (r + alto * 0.5 * k[1]))
			uv.append(Vector2(float(i + (1 if k[0] == a1 else 0)) / partes * 2.0, k[2]))
		draw_primitive(pts, PackedColorArray([cor, cor, cor, cor]), uv, _runas)


## O sinal de cada arte: chama, pedra no círculo, ondas e o sopro da voz.
func _simbolo(p: String, c: Vector2, r: float, cor: Color) -> void:
	desenha_simbolo(self, p, c, r, cor)


static func desenha_simbolo(n: CanvasItem, p: String, c: Vector2, r: float, cor: Color) -> void:
	var w := maxf(1.3, r * 0.16)
	match p:
		"cajado":
			n.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.45, r), c + Vector2(-r * 0.10, 0), c + Vector2(r * 0.12, -r * 0.45), c + Vector2(r * 0.55, -r)]), cor, w * 1.3, true)
			n.draw_line(c + Vector2(r * 0.12, -r * 0.45), c + Vector2(-r * 0.12, -r * 0.92), cor, w, true)
		"mago":
			n.draw_arc(c, r * 0.95, 0, TAU, 32, cor, w, true)
			n.draw_arc(c + Vector2(0, -r * 0.18), r * 0.20, 0, TAU, 16, cor, w, true)
			for i in 12:
				var d := Vector2.from_angle(TAU * i / 12.0)
				n.draw_line(c + d * r * 1.10, c + d * r * (1.42 if i % 2 == 0 else 1.25), cor, w, true)
			n.draw_polyline(PackedVector2Array([c + Vector2(-r * 0.46, r * 0.66), c + Vector2(-r * 0.24, r * 0.12), c + Vector2(r * 0.24, r * 0.12), c + Vector2(r * 0.46, r * 0.66)]), cor, w, true)
		"maos":
			# um punho fechado, de frente
			for i in 4:
				n.draw_arc(c + Vector2((i - 1.5) * r * 0.46, -r * 0.34), r * 0.24, PI, TAU, 10, cor, w, true)
				n.draw_line(c + Vector2((i - 1.5) * r * 0.46 - r * 0.23, -r * 0.34), c + Vector2((i - 1.5) * r * 0.46 - r * 0.23, r * 0.10), cor, w, true)
			n.draw_polyline(PackedVector2Array([c + Vector2(r * 0.92, -r * 0.34), c + Vector2(r * 0.92, r * 0.42), c + Vector2(r * 0.50, r * 0.95), c + Vector2(-r * 0.55, r * 0.95), c + Vector2(-r * 0.92, r * 0.40), c + Vector2(-r * 0.92, r * 0.10), c + Vector2(r * 0.30, r * 0.10), c + Vector2(r * 0.36, r * 0.42), c + Vector2(-r * 0.30, r * 0.46)]), cor, w, true)
		"chama":
			n.draw_polyline(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.55, -r * 0.10), c + Vector2(r * 0.50, r * 0.55), c + Vector2(0, r * 0.95), c + Vector2(-r * 0.50, r * 0.55), c + Vector2(-r * 0.48, 0), c + Vector2(-r * 0.12, -r * 0.35), c + Vector2(0, -r)]), cor, w, true)
			n.draw_polyline(PackedVector2Array([c + Vector2(0, r * 0.62), c + Vector2(r * 0.18, r * 0.22), c + Vector2(0, -r * 0.10), c + Vector2(-r * 0.18, r * 0.22), c + Vector2(0, r * 0.62)]), cor, w, true)
		"peso":
			n.draw_arc(c, r * 0.95, 0, TAU, 32, cor, w, true)
			n.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.42, -r * 0.35), c + Vector2(r * 0.42, -r * 0.35), c + Vector2(0, r * 0.55)]), cor)
		"travessia":
			for i in 3:
				var y := (i - 1) * r * 0.55
				n.draw_polyline(PackedVector2Array([c + Vector2(-r, y + r * 0.2), c + Vector2(-r * 0.4, y - r * 0.18), c + Vector2(r * 0.3, y + r * 0.2), c + Vector2(r, y - r * 0.18)]), cor, w, true)
		"voz":
			for i in 3:
				n.draw_arc(c + Vector2(-r * 0.8, 0), r * (0.6 + 0.52 * i), -0.85, 0.85, 14, cor, w, true)
			n.draw_circle(c + Vector2(-r * 0.8, 0), w * 1.1, cor)


func _inimigos_na_tela() -> void:
	var cam := get_viewport().get_camera_3d()
	if not cam or cam != lio.camera.cam:
		return
	for i: Node3D in get_tree().get_nodes_in_group("criatura"):
		if i.is_in_group("mestre"):          # o dele fica no pé da tela (barra_mestre.gd)
			continue
		var id := i.get_instance_id()
		var cheia: float = maxf(0.0, i.vida / i.ficha.vida)
		if not _inimigos.has(id):
			_inimigos[id] = [cheia, cheia, 0.0]
		var e: Array = _inimigos[id]
		e[0] = lerpf(e[0], cheia, 0.25)
		e[1] = maxf(e[0], e[1] - 0.006)
		var d := i.global_position.distance_to(lio.global_position)
		e[2] = move_toward(e[2], 1.0 if i.acordada and d < 13.0 else 0.0, 0.05)
		var topo: Vector3 = i.global_position + Vector3.UP * (2.12 * i.ficha.tamanho)
		if e[2] <= 0.0 or cam.is_position_behind(topo):
			continue
		var p := cam.unproject_position(topo)
		var l := clampf(560.0 / maxf(cam.global_position.distance_to(topo), 1.0), 70.0, 150.0)
		var a: float = e[2]
		p.x -= l * 0.5
		p.y = maxf(p.y, 70.0)
		_barra(p - Vector2(2, 2), l + 4, 10, 1.0, Color(0.02, 0.02, 0.025, 0.7 * a))
		_barra(p, l, 6, e[1], Color(0.95, 0.85, 0.75, 0.8 * a))
		_barra(p, l, 6, e[0], Color((i.ficha.cor as Color).darkened(0.15), a))
		_barra(p + Vector2(l * 0.1, 10), l * 0.8, 3, i.guarda, Color(0.62, 0.66, 0.70, 0.95 * a) if i._casca > 0.0 else Color(0.92, 0.88, 0.80, 0.65 * a))
		if d < 7.0:
			_letra(_italico, p + Vector2(-60, -8), i.ficha.nome, 17, Color(Interface.CLARO, 0.8 * a), HORIZONTAL_ALIGNMENT_CENTER, l + 120)
