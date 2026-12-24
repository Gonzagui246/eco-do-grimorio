## Cena 8: a conversa com o senhor. Por enquanto em legendas, com a câmera no Lio, no fogo e na mesa; do senhor só se tem a voz.
## Começa com a tela escura e a câmera das cenas ligada; termina com a tela escura e o controle devolvido.
class_name CenaConversa
extends RefCounted

const BANQUINHO := Vector3(-1.02, 0.05, 0.52)   ## na sala dele, de frente para a cadeira de balanço


static func tocar(cap: Capitulo1) -> void:
	var mundo := cap.mundo
	var lio := cap.lio
	var cena := cap.cena
	var tela := cap.tela
	var sala: CasaVelho = mundo.arredores.velho
	var f: Array = cap.textos.conversa
	lio.set_physics_process(false)
	lio.teleportar(sala.to_global(BANQUINHO), PI)
	lio.sentar(true)
	var g := func(p: Vector3) -> Vector3: return sala.to_global(p)
	# o que se vê é o Lio, o fogo e a mesa; de quem fala só se tem a voz
	var planos := [
		[Vector3(-0.55, 1.28, -1.25), Vector3(-1.00, 1.02, 0.50), Vector3(-0.62, 1.24, -1.00), Vector3(-1.00, 1.04, 0.50), 13.0, 40, 36],
		[Vector3(0.62, 0.98, 0.42), Vector3(-0.12, 0.60, -0.28), Vector3(0.42, 0.90, 0.30), Vector3(-0.14, 0.62, -0.28), 14.0, 40, 36],
		[Vector3(-0.30, 1.16, -0.50), Vector3(-1.02, 1.08, 0.52), Vector3(-0.42, 1.18, -0.28), Vector3(-1.02, 1.10, 0.52), 13.0, 34, 28],
		[Vector3(-0.72, 0.66, -0.20), Vector3(-1.95, 0.50, -0.60), Vector3(-0.90, 0.62, -0.25), Vector3(-1.95, 0.48, -0.60), 12.0, 40, 36],
		[Vector3(-0.52, 1.20, -0.62), Vector3(-1.02, 1.08, 0.52), Vector3(-0.70, 1.20, -0.28), Vector3(-1.02, 1.10, 0.52), 16.0, 34, 27],
		[Vector3(-0.26, 1.02, -0.78), Vector3(-1.00, 0.90, 0.46), Vector3(-0.42, 1.00, -0.50), Vector3(-1.01, 0.88, 0.46), 9.0, 37, 33]]
	var i := 0
	for fala: Array in f:
		if fala[0] == "corta":
			var p: Array = planos[i]
			i += 1
			cena.plano(g.call(p[0]), g.call(p[1]), g.call(p[2]), g.call(p[3]), p[4], p[5], p[6])
			if i == 1:
				tela.escurecer(0.0, 1.0)
			await cena.espera(0.7)
		else:
			await cena.fala(fala[1], 0.0, false, fala[0] == "senhor")
	# ele abaixa a cabeça; quando a levanta, a casa está morta há anos
	mundo.arredores.acender_velho(false, 1.2)
	await cena.espera(1.6)
	mundo.arredores.acender_velho(false)
	await cena.fala(cap.textos.pensamentos.conheceu[0], 0.4)
	cena.plano(g.call(Vector3(-1.42, 1.36, 1.35)), g.call(Vector3(-0.80, 0.78, -1.10)), g.call(Vector3(-1.32, 1.34, 1.10)), g.call(Vector3(-0.80, 0.76, -1.10)), 7.0, 46, 40)
	Sons.tocar("rangido", g.call(Vector3(-0.8, 0.5, -1.1)), -6.0)
	await cena.espera(3.2)
	tela.escurecer(1.0, 1.0)
	await cena.espera(1.4)
	tela.escurecer(1.0, 0.0)
	lio.sentar(false)
	lio.set_physics_process(true)
	cena.termina()
