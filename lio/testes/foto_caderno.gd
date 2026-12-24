## Fotografa as abas do caderno e confere a regra dos golpes. Uso: godot --path lio res://testes/FotoCaderno.tscn -- --saida=<pasta>
extends Node

var pasta := "user://"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--saida="):
			pasta = a.trim_prefix("--saida=") + "/"
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	_vai.call_deferred()


func _vai() -> void:
	var raiz := get_tree().root
	get_parent().remove_child(self)
	raiz.add_child(self)
	get_tree().change_scene_to_file("res://scenes/environments/Capitulo1.tscn")
	await _espera(2.0)
	var mundo: Mundo = get_tree().current_scene
	mundo.menu.hide()
	Progresso.novo_jogo()
	# a regra: a experiência entra aos poucos e o nível abre os combos
	Progresso.experiencia = 400
	assert(not Progresso.sabe("LLP", "cajado") and Golpes.proximo("LL", "P", 1)[0] == "golpe_forte")
	assert(not Progresso.por("cajado", 100) and Progresso.falta_para("cajado") == 200 and Progresso.experiencia == 300)
	assert(Progresso.por("cajado", 999) and Progresso.nivel_da("cajado") == 2 and Progresso.experiencia == 100)
	assert(Progresso.sabe("LLP", "cajado") and not Progresso.sabe("LPP", "cajado") and Golpes.proximo("LL", "P", 2)[0] == "giro")
	# quem já tinha comprado golpes recebe de volta
	Progresso._ler({"golpes": {"giro": true, "ascende": true}, "niveis": {"rajada": 2, "ruptura": 1}, "experiencia": 10})
	assert(Progresso.experiencia == 350 and Progresso.nivel_da("maos") == 2 and Progresso.nivel_da("cajado") == 1)
	Progresso.niveis = {"cajado": 2}
	Progresso.posto = {"cajado": 420}
	Progresso.maos = true
	Progresso.especial = true
	Progresso.receber_poder("chama")
	Progresso.pertences = {"erva": 3, "pocao": 1, "cinza": 30, "runa_vida": 1, "retrato": 1, "boneca": 1, "cachimbo": 1}
	assert(Progresso.fortalecer("chama") and Progresso.tem("cinza") == 5 and Progresso.forca_da("chama") == 2)
	Progresso.escritos.assign(["criaturas", "carta", "nomes", "diario", "mapa", "candeias", "manual"])
	Progresso.experiencia = 340
	print("regras: tudo certo")
	get_viewport().disable_3d = true          # o mundo atrás do caderno não aparece; sem ele a foto sai depressa
	mundo._abrir_caderno()
	var c := mundo.caderno
	for q: Array in [["poder", "cajado"], ["poder", "LLP"], ["poder", "maos"], ["poder", "chama"], ["poder", "voz"], ["poder", "mago"], ["traje", "tunica"], ["traje", "botas"], ["diario", "diario"], ["diario", "boneca"], ["diario", "cachimbo"], ["pertences", "erva"]]:
		if c._aba != q[0] or not c._nos.has(q[1]):
			c._abrir_aba(q[0])
		c._nos[q[1]].grab_focus()
		await _espera(1.6)
		await _foto("%s_%s" % q)
	c._agir()
	get_tree().quit()


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta + nome + ".png")
