## Cena 3: ele corta raízes, mexe o caldeirão, prova, faz careta e come sozinho, com um segundo lugar posto para ninguém.
## Começa e termina com a tela escura e a câmera das cenas; o jogo segue para a noite livre em casa (inverno.gd, descanso).
## Os lugares das peças saem das mãos do Lio nos gestos: `SONDA=cortar_raiz,mexer_colher,comer_colher godot --headless --path lio -- --cena=comida`.
## O Lio vai mudar: com o modelo novo, medir de novo com a SONDA, acertar as constantes abaixo e a pega da faca, e rever as câmeras com CAMERAS (testes/filma_cena.gd).
class_name CenaComida
extends RefCounted

const BANCO := Vector3(-1.90, -0.01, 0.55)                 ## sentado no banco, de frente para a mesa; 3 cm abaixo do chão, para a faca chegar à raiz
const DIANTE_DO_CALDEIRAO := Vector3(-1.65, 0.02, -1.72)   ## ajoelhado diante da lareira
const RUMO := -PI / 2                                      ## olhando para -x: a mesa e a lareira ficam nessa parede
const CALDEIRAO := Vector3(-2.30, 0.48, -1.75)             ## fundo do caldeirão, puxado para fora do arco no braço de ferro
const TABUA := Vector3(-2.35, 0.762, 0.470)                ## em cima da mesa; a faca desce perto da origem das raízes
const TIGELA := Vector3(-2.37, 0.762, 0.51)                ## a dele, onde a colher desce
const TIGELA_DELA := Vector3(-2.36, 0.762, 1.02)           ## em cima do pano; a mão esquerda para a um palmo dela


## A colher presa entre o polegar e o indicador, no lugar que blender/cozinha/mesa.py calcula para os gestos dela.
static func colher() -> Node3D:
	var c := PecasLenha.criar("colher")
	c.transform = Transform3D(Basis(Quaternion(-0.4264, -0.4423, -0.6381, 0.4641)), Vector3(-0.0165, 0.0450, -0.0065))
	return c


static func tocar(cap: Capitulo1) -> void:
	var mundo := cap.mundo
	var lio := cap.lio
	var cena := cap.cena
	var tela := cap.tela
	var coisas := Node3D.new()
	coisas.name = "Comida"
	mundo.add_child(coisas)
	var poe := func(nome: String, onde: Vector3, giro: float) -> MeshInstance3D:
		var p := PecasLenha.criar(nome)
		coisas.add_child(p)
		p.global_transform = Transform3D(Basis(Vector3.UP, giro), onde)
		return p
	cena.comeca()
	lio.set_physics_process(false)
	lio.cajado_visivel(false)
	mundo.casa.forca_fogo = 1.0
	mundo.casa.forca_velas = 1.0
	mundo.atmosfera.mudar("noite", 50.0)
	var foco := CameraAttributesPractical.new()
	foco.dof_blur_far_enabled = true
	foco.dof_blur_amount = 0.06
	cena.cam.attributes = foco

	# 1. Bem perto, do outro lado da mesa: as mãos cortando raízes na tábua, com o fogo batendo nelas.
	var tabua: MeshInstance3D = poe.call("tabua", TABUA, 0.0)
	var raizes: MeshInstance3D = poe.call("raizes", TABUA, 0.0)
	var faca := PecasLenha.criar("faca")
	lio.na_mao(faca)
	# a lâmina (o -z da peça) vai na linha da mão, para a frente, com o fio para baixo e a ponta caída até a raiz; a mão fica no cabo
	faca.transform = Transform3D(Basis(Vector3(1, 0, 0), 0.38) * Basis(Vector3(0, 0, 1), -0.26) * Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)), Vector3(0, 0.035, 0))
	lio.teleportar(BANCO, RUMO)
	lio.sentar(true)
	foco.dof_blur_far_distance = 0.7
	foco.dof_blur_far_transition = 0.8
	cena.plano(Vector3(-2.60, 1.06, -0.02), Vector3(-2.34, 0.82, 0.47), Vector3(-2.60, 1.01, 0.04), Vector3(-2.34, 0.82, 0.48), 4.4, 38, 35)
	tela.escurecer(0.0, 0.9)
	await cena.espera(0.25)
	lio.animador.tocar("cortar_raiz")
	await cena.espera(lio.animador.duracao("cortar_raiz") - 0.55)      # as mãos ainda na tábua quando a tela escurece
	tela.escurecer(1.0, 0.4)
	await cena.espera(0.5)

	# 2. De baixo, junto da pedra, com o caldeirão na frente: ele mexe, prova e faz careta. O vapor passa na luz do fogo, com o azul da janela atrás.
	tabua.queue_free()
	raizes.queue_free()
	var caldeirao: MeshInstance3D = poe.call("caldeirao", CALDEIRAO, 0.0)
	caldeirao.add_child(Efeitos.vapor(Vector3(0, 0.16, 0), 0.44, 0.62, 0.42))
	caldeirao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # o fogo fica bem embaixo dele: a sombra apagava o rosto do Lio
	mundo.casa.forca_fogo = 0.55              # de tão perto, o fogo alto estoura a testa dele
	lio.na_mao(colher())
	lio.teleportar(DIANTE_DO_CALDEIRAO, RUMO)
	lio.animador.tocar("mexer_colher")
	foco.dof_blur_far_distance = 1.1
	foco.dof_blur_far_transition = 1.4
	foco.dof_blur_near_enabled = true         # a pedra da boca da lareira, quase na lente
	foco.dof_blur_near_distance = 0.45
	foco.dof_blur_near_transition = 0.25
	cena.plano(Vector3(-2.25, 0.88, -0.85), Vector3(-2.11, 0.91, -1.73), Vector3(-2.21, 0.81, -0.93), Vector3(-2.07, 1.00, -1.73), 7.4, 48, 46)
	await cena.espera(0.3)
	tela.escurecer(0.0, 0.4)
	await cena.espera(lio.animador.duracao("mexer_colher") - 0.95)
	tela.escurecer(1.0, 0.4)
	await cena.espera(0.45)

	# 3. Aberto, do lado da porta: a mesa com dois lugares, o vazio na frente e o fogo no fundo. Ele senta sozinho.
	cena.cam.attributes = null
	mundo.casa.forca_fogo = 1.0
	poe.call("tigela_cheia", TIGELA, 0.4).add_child(Efeitos.vapor(Vector3(0, 0.06, 0), 0.17, 0.36, 0.34))
	poe.call("tigela", TIGELA_DELA, 2.2)
	lio.animador.soltar()
	lio.teleportar(BANCO, RUMO)
	lio.sentar(true)
	cena.plano(Vector3(-0.92, 1.52, 2.78), Vector3(-2.13, 0.90, 0.52), Vector3(-1.12, 1.42, 2.52), Vector3(-2.15, 0.88, 0.58), 6.0, 41, 39)
	await cena.espera(0.35)
	tela.escurecer(0.0, 0.5)
	await cena.espera(3.0)

	# 4. Perto da mesa: a primeira colherada.
	lio.animador.tocar("comer_colher")
	var come := lio.animador.duracao("comer_colher")
	await cena.espera(1.6)
	cena.cam.attributes = foco
	foco.dof_blur_far_distance = 1.5
	foco.dof_blur_far_transition = 1.5
	# e, de perto, a vela da ponta da mesa, quase na lente
	foco.dof_blur_near_distance = 0.6
	foco.dof_blur_near_transition = 0.3
	cena.plano(Vector3(-2.80, 1.23, -0.40), Vector3(-2.16, 1.03, 0.60), Vector3(-2.79, 1.21, -0.32), Vector3(-2.16, 1.03, 0.60), 3.6, 41, 39)
	await cena.espera(3.4)

	# 5. De perfil, com o lugar vazio em primeiro plano: olha para ele, estica a mão para a outra tigela e desiste.
	foco.dof_blur_near_enabled = false
	cena.plano(Vector3(-1.98, 1.04, 1.70), Vector3(-2.20, 1.00, 0.62), Vector3(-1.92, 1.06, 1.82), Vector3(-2.21, 0.99, 0.64), come - 5.0 + 1.2, 42, 40)
	await cena.espera(come * 0.80 - 5.0)
	await cena.fala(cap.textos.cena_comida.sal[0], 0.2)

	# 6. A câmera recua devagar até caber o lugar vazio inteiro. Escurece.
	cena.plano(Vector3(-1.92, 1.06, 1.82), Vector3(-2.21, 0.99, 0.64), Vector3(-1.45, 1.42, 2.62), Vector3(-2.14, 0.88, 0.58), 7.0, 40, 41)
	await cena.espera(3.6)
	tela.escurecer(1.0, 2.2)
	await cena.espera(2.6)
	tela.escurecer(1.0, 0.0)
	cena.cam.attributes = null
	lio.animador.soltar()
	lio.na_mao(null)
	lio.sentar(false)
	lio.set_physics_process(true)
	coisas.queue_free()
	cena.termina()

