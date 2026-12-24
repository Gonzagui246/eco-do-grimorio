## O trailer: planos curtos dentro do cenário do jogo, com câmera de cinema (lente, foco, câmera na mão).
## Filmar:  godot --path lio --fixed-fps 30 --resolution 1920x1080 --write-movie q.avi -- --trailer        (PLANOS=casa,campo filma só esses)
## Provar:  FOTO_PASTA=<pasta> godot --path lio --fixed-fps 30 --resolution 960x540 -- --trailer           (três fotos de cada plano)
## Cada plano escreve "PLANO nome primeiro último", os quadros do vídeo entre os quais ele está; o resto é preparação e sai no corte.
extends Node

const ORDEM := ["casa", "lenha", "lareira", "campo_frente", "campo", "luz", "templo", "fogo", "aldeia", "sombras", "puxa", "maos", "cajado", "feitico_maos", "feitico_cajado", "forja", "mestre", "gigante"]
## Demonstração das armas: arma, runa, botões, nível, segundos, ângulo da câmera (0 = costas dele, -90 = lado), distância dela, distância do inimigo.
const LUTAS := {
	"c1": ["cajado", "chama", "LLL", 1, 2.5, 14, 4.3, 2.4], "c2": ["cajado", "chama", "LLL", 1, 2.5, -88, 4.6, 2.4],
	"c3": ["cajado", "chama", "PLL", 1, 3.6, -80, 4.8, 2.6], "c4": ["cajado", "chama", "LPP", 1, 3.0, -52, 4.8, 2.3],
	"c5": ["cajado", "chama", "F", 1, 1.6, 16, 4.4, 5.0], "c6": ["cajado", "chama", "G", 1, 2.0, -62, 5.4, 5.4],
	"m1": ["maos", "", "LLL", 1, 2.1, 16, 3.9, 1.9], "m2": ["maos", "", "LLL", 1, 2.1, -88, 4.0, 1.9],
	"m3": ["maos", "", "LPP", 1, 2.6, -70, 4.4, 1.9], "m4": ["maos", "", "F", 1, 1.4, -78, 4.4, 2.8],
	"m5": ["maos", "", "G", 1, 1.9, -48, 5.2, 2.3], "m6": ["maos", "", "G", 1, 1.9, 14, 5.0, 2.3],
}
const PRE := 30                          ## quadros de preparação: a névoa e a luz assentam com a câmera já no lugar

var mundo: Mundo
var lio: PlayerController
var combate: CombatComponent
var mapa: RegiaoMapa
var cam := Camera3D.new()
var foco := CameraAttributesPractical.new()
var _pasta := ""
var _bichos: Array[Caminhante] = []
var _soltos: Array[Node] = []            ## o que cada plano põe no mundo e some no fim dele
var _trauma := 0.0
var _relogio := 0.0
var _lento := 1.0                        ## câmera lenta do plano: 0.5 é metade da velocidade
var _macio := Vector3.INF                ## alvo da câmera, amaciado


func _ready() -> void:
	mundo = get_parent()
	lio = mundo.lio
	combate = lio.get_node("CombatComponent")
	process_priority = 100               # a câmera anda depois de todo mundo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pasta = OS.get_environment("FOTO_PASTA")
	cam.near = 0.05
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.attributes = foco
	add_child(cam)
	cam.make_current()
	Progresso.entrar_na_prova(true)
	for g: String in combate.liberado:
		combate.liberar(g)
	combate.golpeou.connect(func(_g: String, n: int) -> void: _trauma = minf(1.0, _trauma + (0.5 if n > 0 else 0.0)))
	await _quadros(6)
	var quais := OS.get_environment("PLANOS").split(",", false)
	for nome: String in quais if not quais.is_empty() else PackedStringArray(ORDEM):
		if LUTAS.has(nome):
			await _uma_luta(nome)
		else:
			await call("_" + nome)
		_limpa()
	get_tree().quit()


func _process(dt: float) -> void:
	_relogio += dt
	_trauma = maxf(0.0, _trauma - 2.4 * dt)
	if _lento < 1.0 and Engine.time_scale > _lento:
		Engine.time_scale = _lento           # a pausa dos golpes devolve a velocidade normal; aqui não
	for c in _bichos:
		if is_instance_valid(c) and c.estado != Caminhante.E.PODER:
			c._descanso = 9.0                # no filme elas cercam e apanham; só batem quando o plano manda
			c._descanso_poder = 9.0
			Diretor._atacando[lio.get_instance_id()] = true          # a vez é sempre de outro
			if c.estado == Caminhante.E.GOLPE:
				c._troca(Caminhante.E.ESPREITA)


# ------------------------------------------------------------------ câmera

func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _macia(k: float) -> float:
	return lerpf(k, k * k * (3.0 - 2.0 * k), 0.7)


func _poe(p: Vector3, a: Vector3, campo: float) -> void:
	cam.global_position = p
	cam.look_at(a)
	cam.fov = campo
	var s := _relogio
	var t := _trauma * _trauma
	cam.rotate_object_local(Vector3.RIGHT, sin(s * 0.9) * 0.0022 + sin(s * 2.3) * 0.0008 + t * 0.022 * sin(s * 47.0))
	cam.rotate_object_local(Vector3.UP, sin(s * 0.7 + 1.0) * 0.0026 + t * 0.018 * sin(s * 39.0 + 2.0))
	cam.rotate_object_local(Vector3.BACK, t * 0.014 * sin(s * 31.0 + 4.0))


## Foco como o de uma lente: nítido até `longe` depois do assunto; `perto` borra o que ficar entre a câmera e ele.
func _foca(dist: float, longe := 1.2, quanto := 0.08, perto := 0.0) -> void:
	foco.dof_blur_far_enabled = quanto > 0.0
	foco.dof_blur_far_distance = dist + longe
	foco.dof_blur_far_transition = maxf(0.6, longe * 2.2)
	foco.dof_blur_near_enabled = perto > 0.0
	foco.dof_blur_near_distance = perto
	foco.dof_blur_near_transition = perto * 0.5
	foco.dof_blur_amount = quanto


## O coração de cada plano: `poe(k)` recebe de 0 a 1 e põe a câmera; `acao` começa junto com o plano.
func _grava(nome: String, s: float, poe: Callable, acao := Callable(), pre := PRE) -> void:
	_macio = Vector3.INF
	for i in pre:
		poe.call(0.0)
		await get_tree().process_frame
	if acao.is_valid():
		acao.call()
	var ini := Engine.get_frames_drawn()
	var n := int(s * 30.0)
	for i in n:
		poe.call(_macia(float(i) / n))
		if _pasta != "" and i in [int(n * 0.12), int(n * 0.5), int(n * 0.9)]:
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.save_jpg("%s/%s_%d.jpg" % [_pasta, nome, i], 0.9)
		await get_tree().process_frame
	print("PLANO %s %d %d" % [nome, ini, Engine.get_frames_drawn()])


## De (posição, alvo) até (posição, alvo), como no cinema: devagar e sem parar.
func _filma(nome: String, s: float, p0: Vector3, a0: Vector3, p1: Vector3, a1: Vector3, c0: float, c1: float, acao := Callable()) -> void:
	await _grava(nome, s, func(k: float) -> void: _poe(p0.lerp(p1, k), a0.lerp(a1, k), lerpf(c0, c1, k)), acao)


## Acompanha o Lio: as distâncias são medidas nele (x para a direita dele, y para cima, z para trás), e o alvo também.
func _segue(nome: String, s: float, d0: Vector3, d1: Vector3, olha: Vector3, c0: float, c1: float, rumo: float, acao := Callable()) -> void:
	var b := Basis(Vector3.UP, rumo + PI)
	await _grava(nome, s, func(k: float) -> void:
		var o := lio.get_global_transform_interpolated().origin
		_macio = o if _macio == Vector3.INF else _macio.lerp(o, 0.16)
		_poe(_macio + b * d0.lerp(d1, k), _macio + b * olha, lerpf(c0, c1, k)), acao)


## Gira em volta da luta. O ângulo 0 é atrás do Lio, 90 à direita dele, 180 atrás do inimigo.
func _orbita(nome: String, s: float, ang: Vector2, dist: Vector2, alto: Vector2, campo: Vector2, olha_alto: float, acao: Callable, peso := 0.42) -> void:
	var eixo := [0.0]
	await _grava(nome, s, func(k: float) -> void:
		var o := lio.get_global_transform_interpolated().origin
		var m := o
		if not _bichos.is_empty() and is_instance_valid(_bichos[0]):
			var q := _bichos[0].get_global_transform_interpolated().origin
			var limite := (q - o).limit_length(4.0)
			m = o + limite * peso
			if k == 0.0:
				eixo[0] = atan2(q.x - o.x, q.z - o.z)
		_macio = m if _macio == Vector3.INF else _macio.lerp(m, 0.13)
		var a: float = eixo[0] + PI - deg_to_rad(lerpf(ang.x, ang.y, k))
		var p := _macio + Vector3(sin(a), 0, cos(a)) * lerpf(dist.x, dist.y, k) + Vector3.UP * lerpf(alto.x, alto.y, k)
		_poe(p, _macio + Vector3.UP * olha_alto, lerpf(campo.x, campo.y, k)), acao)


# ------------------------------------------------------------------ montar

func _limpa() -> void:
	for n in _soltos:
		if is_instance_valid(n):
			n.queue_free()
	_soltos.clear()
	for c in _bichos:
		if is_instance_valid(c):
			c.queue_free()
	_bichos.clear()
	combate.alvo = null
	lio.caminho.clear()
	lio.na_mao(null)
	lio.visual.show()
	lio.set_physics_process(true)
	_lento = 1.0
	Engine.time_scale = 1.0


func _solto(n: Node3D, p := Vector3.INF) -> Node3D:
	mundo.add_child(n)
	if p != Vector3.INF:
		n.global_position = p
	_soltos.append(n)
	return n


## Tudo no capricho: num filme não importa quanto cada quadro demora.
func _capricha() -> void:
	var j := get_tree().root
	j.msaa_3d = Viewport.MSAA_4X
	j.mesh_lod_threshold = 0.5
	j.scaling_3d_scale = 1.0
	mundo.atmosfera.ambiente.ssao_enabled = true


func _em_casa(hora: String) -> void:
	mundo.voltar_para_casa()
	mundo.atmosfera.mudar(hora)
	_capricha()


func _na_jornada(hora: String) -> Dictionary:
	mundo.ir_para_jornada()
	mundo.atmosfera.mudar(hora)
	mundo.jornada.fogueira.forca = 1.0
	mundo.jornada.acender_velas(true)
	_capricha()
	return mundo.jornada.lugares


func _na_aldeia() -> void:
	mapa = mundo.ir_para("aldeia")
	mundo.atmosfera.mudar("cinzas")
	mapa.cinza()
	_capricha()


func _chao(p: Vector3, de := 3.0) -> Vector3:
	var h := mundo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * de, p + Vector3.DOWN * 12.0, 1, [lio.get_rid()]))
	return h.position if h else p


## Ponto da aldeia em metros do mapa dela (x leste, y norte), já no chão.
func _a(x: float, y: float, alto := 0.0, de := 5.0) -> Vector3:
	return _chao(Vector3(x + 800.0, 1.5, -y), de) + Vector3.UP * alto


func _lio_em(p: Vector3, para: Vector3, com_cajado := true) -> void:
	lio.controlavel = false
	lio.teleportar(p + Vector3.UP * 0.04, atan2(para.x - p.x, para.z - p.z))
	lio.camera.yaw = lio.rumo + PI
	lio.camera.pitch = 0.0
	lio.camera.encaixar()
	lio.cajado_visivel(com_cajado)
	if com_cajado:
		lio.cajado_costas.ja(false)
	cam.make_current()


func _bicho(tipo: String, p: Vector3, parado := false) -> Caminhante:
	var c: Caminhante = Forjador.new() if tipo == "forjador" else Caminhante.new()
	if tipo != "forjador":
		c.tipo = tipo
	c.lio = lio
	c.limites = func(_x: float, _z: float) -> float: return -5.0
	c.ronda = [p] as Array[Vector3]
	c.position = p + Vector3.UP * 0.06
	mundo.add_child(c)
	var d := lio.global_position - p
	c._rumo = atan2(d.x, d.z)
	c._suspeita = 1.0
	c._troca(Caminhante.E.PERSEGUE)
	c.vida = 1e5
	c._seguidos = -99
	c._descanso = 9.0
	c._descanso_poder = 99.0
	if parado:
		c.set_physics_process(false)
	_bichos.append(c)
	return c


func _arma(qual: String, runa := "chama", nivel := 3) -> void:
	lio.controlavel = true
	lio.cajado_costas.ja(qual == "maos")
	Progresso.poder = runa
	for f: String in Poderes.FEITICOS:
		Progresso.niveis[f] = nivel
	Progresso.mudou.emit()
	combate.magia.recargas.clear()
	combate.vida = combate.VIDA
	Diretor.recomecar()
	Diretor.forca = 0.3


func _aperta(s: String) -> void:
	for i in s.length():
		if s[i] in ["F", "G"]:
			combate.magia.pedir(Poderes.da_arma(combate.arma)["feitico" if s[i] == "F" else "sopro"])
			return
		var g := combate._golpe
		var b: String = "golpe" if s[i] == "L" else "golpe_forte"
		combate.pedir(b)
		for q in 200:
			if combate._golpe != g and combate._golpe != "":
				break
			if combate._golpe == "" and combate._pedido == "":
				combate.pedir(b)
			await get_tree().physics_frame


# ------------------------------------------------------------------ os planos

func _casa() -> void:
	_em_casa("noite")
	mundo.casa.porta(8.0)
	_lio_em(Vector3(0.2, 0.05, -1.2), Vector3(0.2, 0, -4.0), false)
	_foca(12.0, 12.0, 0.03)
	await _filma("casa", 5.0, Vector3(-4.4, 1.15, -15.4), Vector3(0.4, 2.0, -3.0), Vector3(-2.8, 1.45, -12.4), Vector3(0.6, 1.75, -3.0), 44, 40)


## Força: a tora aberta de uma vez.
func _lenha() -> void:
	_em_casa("entardecer")
	var cepo: Vector3 = mundo.arredores.lugares.cepo + Vector3(0, 0.0, 0)
	var de := _chao(cepo + Vector3(-0.95, 0, 0.0))
	_lio_em(de, cepo, false)
	lio.na_mao(PecasLenha.criar("machado"))
	var acha := Node3D.new()
	for n: String in ["metade_a", "metade_b"]:
		acha.add_child(PecasLenha.criar(n))
	_solto(acha)
	acha.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(cepo.x, _chao(cepo).y - 0.02, cepo.z))
	# o lampião que ele deixa no chão, como na história
	var lampiao := OmniLight3D.new()
	lampiao.light_color = Color(1.0, 0.58, 0.28)
	lampiao.light_energy = 3.2
	lampiao.light_volumetric_fog_energy = 0.8
	lampiao.omni_range = 6.0
	lampiao.shadow_enabled = true
	_solto(lampiao, cepo + Vector3(0.55, 0.45, 0.95))
	_foca(2.0, 1.6, 0.07)
	var s := lio.animador.duracao("rachar")
	var racha := func() -> void:
		lio.animador.tocar("rachar")
		await get_tree().create_timer(s * 0.60, false).timeout
		_trauma = 0.75
		Sons.tocar("machadada", cepo)
		for m: Node3D in acha.get_children():
			var lado := 1.0 if m.name == "metade_a" else -1.0
			var t := m.create_tween().set_parallel()
			t.tween_property(m, "position", m.position + Vector3(0.62 * lado, -0.36, 0.22), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(m, "rotation:z", -1.5 * lado, 0.42)
		var lascas := Efeitos.particulas(cepo + Vector3(0, 0.6, 0), 22, 0.7, Vector2(0.014, 0.014), Color(0.52, 0.38, 0.22, 0.9), Color(0.30, 0.22, 0.14, 0.0), 2.6, 0.05, 0.5, Vector3(0, -7.0, 0))
		lascas.one_shot = true
		lascas.explosiveness = 0.95
		_solto(lascas)
	await _filma("lenha", minf(s + 0.3, 2.8), cepo + Vector3(1.15, 1.30, -1.60), cepo + Vector3(-0.55, 1.20, 0), cepo + Vector3(0.95, 1.15, -1.45), cepo + Vector3(-0.45, 1.02, 0), 40, 38, racha)


func _lareira() -> void:
	_em_casa("noite")
	mundo.casa.porta(0.0)
	var p := Vector3(-0.90, 0.0, -0.90)
	_lio_em(p, p + Vector3(-0.68, 0, 0.73), false)       # a luz do fogo pega metade do rosto
	_foca(1.25, 0.45, 0.10)
	var r := p + Vector3(0, 1.63, 0)
	await _filma("lareira", 3.8, p + Vector3(-0.30, 1.50, 1.42), r + Vector3(0.03, -0.05, 0), p + Vector3(-0.34, 1.56, 1.20), r + Vector3(0.02, -0.01, 0), 32, 27)


func _campo() -> void:
	var l := _na_jornada("entardecer")
	var de := _chao(l.campo + Vector3(-3, 0, 10))
	var ate: Vector3 = l.campo + Vector3(1.5, 0, -8)
	_lio_em(de, ate)
	lio.caminho = [ate] as Array[Vector3]
	_foca(3.0, 14.0, 0.04)
	await _segue("campo", 4.0, Vector3(0.9, 1.05, 2.4), Vector3(1.5, 1.75, 3.6), Vector3(-0.3, 1.45, -3.0), 42, 46, lio.rumo)


func _campo_frente() -> void:
	var l := _na_jornada("entardecer")
	var de := _chao(l.campo + Vector3(-3, 0, 10))
	var ate: Vector3 = l.campo + Vector3(1.5, 0, -8)
	_lio_em(de, ate)
	lio.caminho = [ate] as Array[Vector3]
	_foca(2.4, 1.0, 0.09)
	await _segue("campo_frente", 3.0, Vector3(-0.85, 1.40, -2.5), Vector3(-0.55, 1.50, -2.1), Vector3(0.05, 1.42, 0.0), 32, 28, lio.rumo)


func _luz() -> void:
	_em_casa("noite")
	var de := _chao(Vector3(1.4, 0.4, -13.6))
	var ate := _chao(Vector3(-1.6, 0.4, -23.0))
	_lio_em(de, ate)
	var g := LuzGuia.new()
	_solto(g)
	g.lio = lio
	g.forca = 1.0
	var m := de.lerp(ate, 0.42) + Vector3(0.2, 1.75, 0)
	g.colocar(m)
	_foca(3.2, 9.0, 0.05)
	await _segue("luz", 4.4, Vector3(0.75, 1.20, 2.3), Vector3(1.15, 1.60, 3.1), Vector3(-0.15, 1.45, -2.0), 42, 46, lio.rumo, func() -> void:
		lio.caminho = [ate] as Array[Vector3]
		g.passear([m, de.lerp(ate, 0.75) + Vector3(0.5, 2.0, 0), ate + Vector3(0.0, 2.1, -1.5)] as Array[Vector3], 5.0))


func _lago() -> void:
	var l := _na_jornada("luar")
	var p: Vector3 = l.pier_fim + Vector3(-1.5, 0.1, 0.05)
	_lio_em(p, p + Vector3(5, 0, 0))
	_foca(5.0, 16.0, 0.04)
	await _filma("lago", 4.2, l.pier_fim + Vector3(-7.4, 1.35, 1.5), l.pier_fim + Vector3(2.0, 1.25, -0.2), l.pier_fim + Vector3(-5.6, 1.75, 1.0), l.pier_fim + Vector3(3.0, 1.35, -0.3), 40, 43)


func _templo() -> void:
	var l := _na_jornada("templo")
	var de: Vector3 = _chao(l.patio + Vector3(-0.3, 0, 5.4))
	_lio_em(de, l.templo)
	_foca(6.0, 40.0, 0.0)
	lio.caminho = [_chao(l.patio + Vector3(0.0, 0, -1.0))] as Array[Vector3]
	await _filma("templo", 4.2, l.patio + Vector3(-2.9, 0.65, 9.0), l.templo + Vector3(0.6, 3.2, 0), l.patio + Vector3(-2.2, 2.0, 7.6), l.templo + Vector3(0.6, 3.6, 0), 54, 58)


## O primeiro feitiço: fogo com um dourado que ninguém explica.
func _fogo() -> void:
	var l := _na_jornada("templo")
	var b: Node3D = mundo.jornada.bonecos[1]
	var alvo := b.global_position
	var pe := _chao(alvo + Vector3(5.0, 1.0, -0.6))
	_lio_em(pe, alvo, false)
	var f := Vector3(sin(lio.rumo), 0, cos(lio.rumo))
	var r := f.cross(Vector3.UP)
	var bola := BolaFogo.new()
	_solto(bola)
	bola.forca = 0.0
	var clarao := OmniLight3D.new()
	clarao.light_color = Color(1.0, 0.66, 0.24)
	clarao.omni_range = 7.0
	clarao.light_energy = 0.0
	_solto(clarao)
	var s := lio.animador.duracao("feitico")
	var e: Skeleton3D = lio.visual.find_children("*", "Skeleton3D", true, false)[0]
	_foca(1.8, 0.7, 0.09)
	var junta := func() -> void:
		lio.animador.tocar("feitico")
		var t := 0.0
		while t < s * 0.92 and is_instance_valid(bola):
			await get_tree().process_frame
			t += get_process_delta_time()
			var k := smoothstep(0.06, 1.0, t / (s * 0.92))
			var m := Vector3.ZERO
			for n: String in ["LeftHand", "RightHand"]:
				m += (e.global_transform * e.get_bone_global_pose(e.find_bone(n))).origin * 0.5
			if is_instance_valid(bola):
				bola.forca = k
				bola.abre = 0.5 + 1.5 * k
				bola.scale = Vector3.ONE * (0.6 + 1.1 * k)
				bola.global_position = m + f * 0.24
				clarao.global_position = bola.global_position
				clarao.light_energy = 4.5 * k * (0.9 + 0.1 * sin(t * 31.0))
	await _filma("fogo", 3.0, pe + f * 1.75 + r * 1.35 + Vector3(0, 1.36, 0), pe + Vector3(0, 1.36, 0), pe + f * 1.45 + r * 1.20 + Vector3(0, 1.44, 0), pe + Vector3(0, 1.44, 0) + f * 0.1, 38, 33, junta)


func _aldeia() -> void:
	_na_aldeia()
	mundo.atmosfera.mudar("cinzas_alto")
	await _quadros(4)
	var de := _a(7.6, 14.4, 0.0, 16.0)
	_lio_em(de, _a(2.0, 80.0))
	_foca(3.0, 60.0, 0.0)
	await _filma("aldeia", 4.4, Vector3(809.2, 14.2, -12.1), Vector3(803.0, 6.0, -60.0), Vector3(810.0, 15.4, -10.6), Vector3(803.0, 4.6, -60.0), 42, 46)


func _praca(tipos: Array, longe: float) -> void:
	_na_aldeia()
	await _quadros(4)
	_lio_em(_a(0.0, 78.0), _a(0.0, 84.0))
	for i in tipos.size():
		if tipos[i] == "":
			continue
		_bicho(tipos[i], _a([0.0, -3.2, 3.6, 0.8][i], 78.0 + longe + [0.0, 2.2, 2.8, 5.0][i]))
	await _quadros(2)


func _uma_luta(nome: String) -> void:
	var x: Array = LUTAS[nome]
	await _praca(["caminhante", "", "vulto"], x[7])
	var luz: OmniLight3D = _solto(OmniLight3D.new())          # para o corpo se ler na noite da aldeia
	luz.omni_range = 14.0
	luz.light_energy = 2.6
	luz.light_color = Color(0.86, 0.90, 1.0)
	luz.shadow_enabled = true
	luz.light_volumetric_fog_energy = 0.0
	luz.position = lio.global_position + Vector3(0, 3.2, 0) + Vector3(-sin(deg_to_rad(x[5] - 24.0)), 0, 0) * -4.0 + Vector3(0, 0, 3.4 * cos(deg_to_rad(x[5])))
	_arma(x[0], x[1], x[3])
	_foca(5.0, 9.0, 0.0)
	await _orbita(nome, x[4], Vector2(x[5], x[5]), Vector2(x[6], x[6]), Vector2(1.45, 1.45), Vector2(46, 46), 1.15, func() -> void: _aperta(x[2]), 0.36)


## Elas saem da névoa, devagar, na direção de quem olha.
func _sombras() -> void:
	_na_aldeia()
	await _quadros(4)
	_lio_em(_a(0.4, 70.6), _a(0.0, 84.0))
	lio.visual.hide()
	for q: Array in [["bruto", 0.8, 91.0], ["caminhante", -1.6, 88.5], ["caminhante_velho", 2.8, 89.5], ["vulto", -3.6, 92.0]]:
		_bicho(q[0], _a(q[1], q[2]))
	_foca(7.0, 6.0, 0.04, 1.2)
	await _filma("sombras", 2.4, _a(0.2, 73.0, 0.55), _a(0.0, 82.0, 1.35), _a(0.0, 72.6, 0.62), _a(0.0, 80.0, 1.55), 36, 40)


## A mão vai às costas e volta com o cajado.
func _puxa() -> void:
	_na_aldeia()
	await _quadros(4)
	_lio_em(_a(0.0, 78.0), _a(0.0, 84.0))
	_arma("maos")
	lio.controlavel = false
	_foca(1.7, 0.8, 0.09)
	var o := lio.global_position
	await _filma("puxa", 1.7, o + Vector3(1.05, 1.62, 1.45), o + Vector3(0.10, 1.42, 0), o + Vector3(1.35, 1.48, 1.15), o + Vector3(0.10, 1.30, 0), 38, 42, func() -> void: lio.guardar_cajado(false))


func _maos() -> void:
	await _praca(["caminhante_casca", "", "caminhante"], 1.9)
	_arma("maos")
	_foca(3.0, 3.0, 0.05)
	await _orbita("maos", 3.2, Vector2(-62, -100), Vector2(3.3, 3.0), Vector2(0.85, 1.2), Vector2(42, 41), 1.05, func() -> void: _aperta("LLLP"), 0.24)


func _cajado() -> void:
	await _praca(["caminhante", "vulto"], 2.0)
	_arma("cajado", "chama", 1)
	_foca(3.4, 3.4, 0.05)
	await _orbita("cajado", 2.6, Vector2(-38, -86), Vector2(3.4, 3.0), Vector2(0.75, 1.3), Vector2(46, 44), 1.2, func() -> void: _aperta("LLP"))


func _feitico_maos() -> void:
	await _praca(["caminhante", "caminhante_velho", "vulto"], 2.0)
	_arma("maos")
	_foca(6.0, 10.0, 0.0)
	await _orbita("feitico_maos", 2.2, Vector2(-34, -52), Vector2(4.4, 5.2), Vector2(0.55, 1.1), Vector2(52, 54), 1.45, func() -> void:
		_lento = 0.6
		_aperta("G"), 0.25)


func _feitico_cajado() -> void:
	await _praca(["bruto", "caminhante", "caminhante_velho"], 5.6)
	_arma("cajado")
	_foca(6.0, 12.0, 0.0)
	await _orbita("feitico_cajado", 3.0, Vector2(24, 48), Vector2(4.2, 5.4), Vector2(0.8, 1.7), Vector2(54, 56), 1.7, func() -> void:
		_lento = 0.7
		_aperta("G"), 0.4)


## O mestre do Fogo sai contra a luz da fornalha.
func _forja() -> void:
	_na_aldeia()
	await _quadros(4)
	for a: Array in [["porta_e", -1.0], ["porta_d", 1.0]]:
		mapa.moveis[a[0]].rotation.y = deg_to_rad(104.0) * a[1]
	_lio_em(_a(0.0, 70.0), _a(0.0, 84.0))
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.14)
	luz.omni_range = 16.0
	luz.light_energy = 6.0
	luz.light_volumetric_fog_energy = 3.0
	_solto(luz, Vector3(803.0, 2.0, -101.5))
	var c := _bicho("forjador", Vector3(803.0, 0.45, -101.0), true)
	c.position = Vector3(803.0, 0.40, -101.0)
	c._rumo = 0.0
	c._girar_corpo()
	c._toca("andar", 0.0, 0.62)
	_foca(6.0, 12.0, 0.0)
	await _filma("forja", 3.7, Vector3(801.4, 0.55, -95.0), Vector3(803.0, 1.9, -101.5), Vector3(800.9, 0.62, -92.4), Vector3(802.8, 2.1, -96.0), 44, 40, func() -> void:
		create_tween().tween_property(c, "position", Vector3(802.7, 0.14, -95.6), 4.6))


func _mestre() -> void:
	_na_aldeia()
	await _quadros(4)
	_lio_em(_a(-0.5, 75.0), _a(0.5, 82.0))
	var c := _bicho("forjador", _a(0.6, 82.6))
	var brasa := OmniLight3D.new()              # o clarão das casas em volta
	brasa.light_color = Color(1.0, 0.50, 0.20)
	brasa.light_energy = 3.0
	brasa.omni_range = 11.0
	_solto(brasa, _a(4.6, 77.0, 2.6))
	await _quadros(8)
	_arma("cajado")
	_foca(7.0, 14.0, 0.0)
	await _orbita("mestre", 5.4, Vector2(46, 74), Vector2(4.6, 5.8), Vector2(0.65, 1.3), Vector2(50, 54), 1.6, func() -> void:
		c._larga()
		c._poder = "fenda"
		c._bateu = false
		c._anim.stop(true)
		c._toca("esmaga", 0.1, 1.0)
		c._troca(Caminhante.E.PODER)
		await get_tree().create_timer(1.35, false).timeout
		Input.action_press("mover_esq")
		combate.pedir("esquivar")
		await get_tree().create_timer(0.25, false).timeout
		Input.action_release("mover_esq")
		await get_tree().create_timer(0.65, false).timeout
		lio.virar_para(c.global_position, true)
		_lento = 0.7
		_aperta("G"), 0.5)


func _gigante() -> void:
	_na_jornada("templo")
	var c := Transformacao.new()
	c.mundo = mundo
	mundo.add_child(c)
	_soltos.append(c)
	c.montar()
	c.cam.make_current()
	await _quadros(PRE)
	for q: String in ["b", "c"]:
		var ini := Engine.get_frames_drawn()
		if _pasta != "":
			_espia("gigante_" + q, [0.8, 2.6, 5.4])
		await c.call("plano_" + q)
		print("PLANO gigante_%s %d %d" % [q, ini, Engine.get_frames_drawn()])


func _espia(nome: String, quando: Array) -> void:
	for s: float in quando:
		get_tree().create_timer(s).timeout.connect(func() -> void:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [_pasta, nome, int(s * 30)], 0.9))
