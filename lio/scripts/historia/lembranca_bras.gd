## A fumaça que sai da forja vira o pátio do templo, na noite em que Brás esperou. Lio desce a trilha, olha para trás, e vê o que Brás
## nunca soube: o muro esconde a fogueira, e as mãos dele já queimavam antes de ela existir.
class_name LembrancaBras
extends Node

const ROXO := Color(0.52, 0.16, 1.0)
const FUMACA := Color(1.0, 0.52, 0.24)
const VOLTA := -127.5                   ## até onde ele desce

var cap: Capitulo1
var descendo := false                   ## a parte em que se joga
var _m: RegiaoMapa

@onready var mundo: Mundo = cap.mundo
@onready var lio: PlayerController = cap.lio
@onready var cena: Cutscene = cap.cena


func _alguem(onde: Vector3, giro: float, escala: float, cor: Color, forca := 0.6) -> GiganteLuz:
	var g := GiganteLuz.new()
	mundo.add_child(g)
	g.montar(lio, escala)
	g.asas = 0.0
	g.forca = forca
	g.surge = 1.0
	g.position = onde
	g.rotation.y = giro
	g._halo.visible = false
	g._corpo.set_shader_parameter("cor", cor)
	g._luz.light_color = cor
	g._luz.omni_range = 3.2
	g.tocar("solto_parado", 0.0)
	return g


func viver() -> void:
	cap.objetivo("")
	_m = await cap.passar_para("montanha")
	mundo.atmosfera.mudar("templo")
	var restos := Templo.restos(_m)
	var lenha: Vector3 = restos.get_meta("fogo")
	var fogo := Fogueira.new()
	mundo.add_child(fogo)
	fogo.position = lenha
	fogo.forca = 1.0
	var patio: Vector3 = _m.lugares.patio
	lio.cajado_visivel(true)
	lio.teleportar(cap.no_chao(Vector3(1994.2, patio.y + 1.0, -147.2)), -PI / 2.0)
	var bras := _alguem(cap.no_chao(lenha + Vector3(0.2, 1.0, -1.5)), 0.0, 1.14, FUMACA)
	cena.comeca()
	cena.plano(Vector3(1994.6, patio.y + 1.9, -149.6), lenha + Vector3(0, 0.8, 0), Vector3(1993.6, patio.y + 1.8, -149.2), lenha + Vector3(0.2, 0.8, 0), 9.0, 52, 46)
	tela.escurecer(0.0, 1.4)
	await cena.espera(2.4)
	# o homem de capuz vem reto pela trilha, sem procurar
	var capuz := _alguem(cap.no_chao(Vector3(2000, patio.y + 1.0, -139.5)), PI, 1.5, ROXO, 0.75)
	create_tween().tween_property(capuz, "position", cap.no_chao(Vector3(1992.4, patio.y + 1.0, -146.8)), 4.2)
	await cena.fala(cap.textos.pensamentos.lembranca[0], 0.6)
	cena.plano(Vector3(1989.6, patio.y + 2.1, -149.6), Vector3(1996.0, patio.y + 1.2, -143.4), Vector3(1989.2, patio.y + 2.0, -149.8), Vector3(1993.2, patio.y + 1.3, -146.0), 4.0, 52, 48)
	await cena.espera(3.2)
	create_tween().tween_property(capuz, "forca", 0.0, 0.8)
	await cena.fala(cap.textos.pensamentos.lembranca[1], 0.5)
	cena.termina()
	lio.camera.yaw = PI
	cap.objetivo("trilha")
	descendo = true
	lio.controlavel = true
	await cap.ate(func() -> bool: return lio.global_position.z > VOLTA)
	descendo = false
	cap.objetivo("")
	await _olha_para_tras(patio, lenha)
	await _as_maos(patio, lenha, bras, fogo)
	tela.escurecer(1.0, 0.7)
	await cap.espera(0.9)
	cena.termina()
	for x: Node in [bras, capuz, fogo]:
		x.queue_free()
	await cap.passar_para("aldeia")
	mundo.atmosfera.mudar("cinzas")
	mundo.largar("montanha")


func _olha_para_tras(patio: Vector3, lenha: Vector3) -> void:
	cena.comeca()
	var eu := lio.global_position
	lio.virar_para(lenha, true)
	cena.plano(eu + Vector3(1.0, 1.75, 2.6), Vector3(lenha.x + 5.0, patio.y + 1.0, lenha.z), eu + Vector3(0.8, 1.7, 2.1), Vector3(lenha.x + 3.0, patio.y + 1.2, lenha.z), 7.0, 46, 36)
	await cena.espera(1.6)
	await cena.fala(cap.textos.pensamentos.lembranca[2], 1.0)
	cena.plano(eu + Vector3(-0.3, 1.7, -0.6), lenha + Vector3(0.6, 1.4, 0), eu + Vector3(-0.3, 1.7, -0.8), lenha + Vector3(0.6, 1.4, 0), 3.5, 24, 20)
	await cena.espera(2.6)


## A mesma noite, um pouco antes: a lenha ainda apagada, e as mãos dele já em brasa.
func _as_maos(patio: Vector3, lenha: Vector3, bras: GiganteLuz, fogo: Fogueira) -> void:
	tela.escurecer(1.0, 0.4)
	await cena.espera(0.5)
	fogo.forca = 0.0
	bras.tocar("solto_parado", 0.0)
	bras.forca = 0.35
	var esq: Skeleton3D
	for s: Skeleton3D in bras.find_children("*", "Skeleton3D", true, false):
		esq = s
	var maos: Array[OmniLight3D] = []
	for o: String in ["LeftHand", "RightHand"]:
		var preso := BoneAttachment3D.new()
		preso.bone_name = o
		esq.add_child(preso)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.30, 0.10)
		l.omni_range = 2.2
		l.light_energy = 0.0
		preso.add_child(l)
		var f := Efeitos.particulas(Vector3.ZERO, 26, 0.8, Vector2(0.035, 0.035), Color(1.0, 0.42, 0.14), Color(ROXO, 0.0), 0.3, 0.05, 4.0, Vector3(0.02, 0.5, 0.02))
		preso.add_child(f)
		maos.append(l)
	var c := bras.global_position
	cena.plano(c + Vector3(1.3, 1.5, 2.3), c + Vector3(0, 1.15, 0.2), c + Vector3(0.8, 1.45, 1.6), c + Vector3(0, 1.2, 0.25), 9.0, 42, 34)
	tela.escurecer(0.0, 0.7)
	bras.tocar("fogo_palma", 0.4, 0.55)
	for l in maos:
		create_tween().tween_property(l, "light_energy", 3.0, 1.6)
	await cena.espera(2.2)
	await cena.fala(cap.textos.pensamentos.lembranca[3], 0.6)
	# só então ele encosta a mão na lenha, e o fogo nasce com o roxo dentro
	cena.plano(c + Vector3(2.4, 1.3, 2.9), lenha + Vector3(0, 0.5, 0), c + Vector3(2.1, 1.2, 2.6), lenha + Vector3(0, 0.6, 0), 6.0, 44, 40)
	fogo.acender(1.2)
	var r := OmniLight3D.new()
	r.light_color = ROXO
	r.omni_range = 5.0
	r.light_energy = 0.0
	fogo.add_child(r)
	r.position.y = 0.5
	create_tween().tween_property(r, "light_energy", 4.0, 2.0)
	await cena.espera(1.4)
	await cena.fala(cap.textos.pensamentos.lembranca[4], 1.0)


@onready var tela: Interface = cap.tela
