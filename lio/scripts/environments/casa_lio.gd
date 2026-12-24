## Casa do Lio: interior e esconderijo sob o piso (Cena 4).
## A malha e a luz rebatida vêm de blender/casa/exporta.py; aqui entram luzes, chamas e colisões.
## Medidas em metros, com a sala centrada na origem; a porta fica em z = -3.
extends Node3D

const PASTA := "res://assets/environments/casa/"
const COR_FOGO := Color(1.0, 0.60, 0.31)
const COR_VELA := Color(1.0, 0.62, 0.32)
const COR_LUA := Color(0.42, 0.62, 1.0)
const LAREIRA := Vector3(-2.42, 0.46, -1.72)
const DOBRADICA := Vector3(1.77, 0, -3.13)
const ABERTURA := 54.0              ## graus em que a porta foi modelada, meio aberta para fora
const CAMADA_VIVA := 2     ## camada visual do Lio e dos inimigos: recebe as luzes de preenchimento
const SOMBRA_LEVE := preload("res://scripts/systems/sombra_leve.gd")

var _dados: Dictionary
var _materiais: MateriaisCenario
var _fogo: OmniLight3D
var _frio: OmniLight3D
var _preenche: OmniLight3D
var _tempo := 0.0
var forca_fogo := 1.0               ## 1 = fogo alto; perto de 0,4 = quase só brasa
var forca_velas := 1.0
var _labaredas: Array[Node3D] = []
var _velas: Array[Node3D] = []      ## chama e luz de cada vela, aos pares
var _velas_agora := 1.0
var _faiscas: Array[GPUParticles3D] = []
var _som_fogo: AudioStreamPlayer3D
var _soltas: Node3D                 ## tábuas já arrancadas (Cena 4)
var _tampa: Node3D                  ## as mesmas tábuas no lugar
var _borda: Node3D
var _porta: MeshInstance3D
var _folha_porta: StaticBody3D
var _graus := ABERTURA              ## 0 = fechada
var _bate_vento := 0.0              ## 1 = solta, balançando
var _rangeu := false
var _guardada := false              ## a sombra do fogo está parada
var _folhas: Array[Node] = []       ## o que faz a sombra das ervas penduradas
var _pecas: Array[Node] = []


func _ready() -> void:
	_dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "casa.json"))
	_materiais = MateriaisCenario.new(_dados.materiais)
	_malhas()
	_luzes()
	_chamas()
	_colisoes()
	_som_fogo = Sons.ambiente("fogo", self, LAREIRA, -6.0, 9.0)


func direcao_da_lua() -> Vector3:
	var d: Array = _dados.lua
	return Vector3(d[0], d[1], d[2])


# ------------------------------------------------------------------ malha e materiais

func _malhas() -> void:
	var casa: Node3D = load(PASTA + "casa.glb").instantiate()
	add_child(casa)
	if MateriaisCenario.leve:
		for m: MeshInstance3D in casa.find_children("*", "MeshInstance3D", true, false):
			m.mesh = Leveza.simplificar(m.mesh, 0.05 if m.name in ["casa_paredes", "casa_telhado"] else 0.012)
	_materiais.vestir(casa)
	_soltas = casa.find_child("tabuas_soltas")
	_porta = casa.find_child("porta")
	_tampa = load(PASTA + "tampa.glb").instantiate()
	add_child(_tampa)
	_materiais.vestir(_tampa)
	for m: MeshInstance3D in casa.find_children("*", "MeshInstance3D", true, false) + _tampa.find_children("*", "MeshInstance3D", true, false):
		m.layers = Mundo.CAMADA_CASA
		if m.name in ["casa_objetos", "casa_escaneados"]:
			m.visibility_range_end = 20.0 if not MateriaisCenario.leve else 10.0
	SOMBRA_LEVE.trocar(casa, PASTA + "sombra.dat")
	_folhas = casa.find_children("SombraFolhas", "", true, false)
	_pecas = casa.find_children("*", "MeshInstance3D")


## Aberto como na Cena 4, ou com as tábuas ainda no lugar.
func esconderijo(aberto: bool) -> void:
	_soltas.visible = aberto
	_tampa.visible = not aberto
	_borda.process_mode = Node.PROCESS_MODE_INHERIT if aberto else Node.PROCESS_MODE_DISABLED


## Abre ou fecha a porta: 0 = fechada, 54 = como ela costuma ficar.
func porta(graus: float, s := 0.0) -> void:
	_bate_vento = 0.0
	if s > 0.0:
		create_tween().tween_method(_gira_porta, _graus, graus, s).set_trans(Tween.TRANS_SINE)
	else:
		_gira_porta(graus)
	_corpo_da_porta(graus)


## Escancarada e solta: o vento a leva e traz.
func porta_ao_vento() -> void:
	porta(66.0)
	_bate_vento = 1.0


func _gira_porta(graus: float) -> void:
	_graus = graus
	_porta.rotation.y = deg_to_rad(ABERTURA - graus)


## Aberta, o corpo é mais curto que a folha: o Lio batia de frente na ponta e parava. Fechada, tapa o vão inteiro.
func _corpo_da_porta(graus: float) -> void:
	var meio := 0.26 if graus > 20.0 else 0.58
	var a := deg_to_rad(graus)
	(_folha_porta.get_child(0) as CollisionShape3D).shape.size.x = meio * 2.0
	_folha_porta.position = DOBRADICA + Vector3(-cos(a), 0, -sin(a)) * meio + Vector3(0, 1.0, 0)
	_folha_porta.rotation.y = -a


## Modo leve: sem sombra no Lio, o fogo o alcançaria através da parede.
func aquecer_lio(sim: bool) -> void:
	if _preenche.visible == sim:         # mexer na luz refaz a sombra guardada: só quando muda
		return
	_fogo.light_cull_mask = Mundo.CAMADA_CASA | (CAMADA_VIVA if sim else 0)
	_preenche.visible = sim


## Com o Lio e a câmera lá fora, a sombra do fogo é desenhada uma vez e guardada: ele para de balançar, e o Lio deixa de contar para ela.
func de_fora(sim: bool) -> void:
	if _guardada == sim:
		return
	_guardada = sim
	_fogo.light_cull_mask = 0xFFFFFFFF & ~CAMADA_VIVA if sim else 0xFFFFFFFF
	_fogo.position = LAREIRA
	for f: Node3D in _folhas:            # folha balança, e o que balança manda refazer a sombra
		f.visible = not sim
	for m: MeshInstance3D in _pecas:     # pela porta e pela janela, de longe, basta a malha mais simples
		m.lod_bias = 0.25 if sim else 1.0


func avivar(forca: float, s: float) -> void:
	create_tween().tween_property(self, "forca_fogo", forca, s).set_trans(Tween.TRANS_SINE)


# ------------------------------------------------------------------ luz

func _omni(p: Vector3, cor: Color, energia: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.omni_attenuation = 2.0
	l.shadow_enabled = sombra
	l.light_volumetric_fog_energy = 1.0 if sombra else 0.0      # sem sombra ela acenderia a névoa do outro lado da parede
	add_child(l)
	return l


func _luzes() -> void:
	_fogo = _omni(LAREIRA, COR_FOGO, MateriaisCenario.FOGO, 11.0, true)
	_fogo.omni_attenuation = 1.3      # menos que o real, para a boca da lareira não estourar
	_fogo.light_size = 0.10
	_fogo.shadow_bias = 0.03
	_fogo.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_MATA | Mundo.CAMADA_FORA)
	_fogo.shadow_blur = 1.6
	if MateriaisCenario.leve:         # nada que se move faz sombra: ela é desenhada uma vez e guardada
		_fogo.light_cull_mask = Mundo.CAMADA_CASA | CAMADA_VIVA
		_fogo.distance_fade_enabled = true
		_fogo.distance_fade_begin = 14.0
		_fogo.distance_fade_length = 4.0
		_fogo.distance_fade_shadow = 14.0
	# rebatida quente que o Lio receberia das paredes (o cenário já tem a sua, calculada)
	_preenche = _omni(Vector3(-0.6, 1.9, 0.2), Color(1.0, 0.62, 0.36), 2.2, 6.5)
	_preenche.omni_attenuation = 0.8
	_preenche.light_specular = 0.2
	_preenche.light_cull_mask = CAMADA_VIVA
	var cova := _omni(Vector3(0.56, 0.30, 0.50), Color(1.0, 0.72, 0.45), 0.10, 1.0)     # o que há no esconderijo precisa ser visto
	cova.omni_attenuation = 0.8
	var fria := _omni(Vector3(1.2, 1.7, -2.7), COR_LUA, 1.1, 4.0)
	fria.omni_attenuation = 1.0
	fria.light_cull_mask = CAMADA_VIVA
	# com a lareira morta, o fim de tarde azul que entra pela porta e pela janela
	_frio = _omni(Vector3(0.4, 1.9, -1.9), Color(0.40, 0.60, 1.0), 0.0, 7.0)
	_frio.omni_attenuation = 0.9
	_frio.light_specular = 0.15
	_frio.light_cull_mask = Mundo.CAMADA_CASA | CAMADA_VIVA


# ------------------------------------------------------------------ fogo e velas

func _chama(p: Vector3, tam: Vector2, vela: bool, forca: float, sem: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	q.center_offset = Vector3(0, tam.y * 0.5, 0)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0 if vela else 0.0)
	s.set_shader_parameter("forca", forca)
	s.set_shader_parameter("semente", sem)
	q.material = s
	m.mesh = q
	m.position = p
	m.extra_cull_margin = 0.3
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _chamas() -> void:
	for i in 5:
		var a: Array = [[-2.62, 0.0, 0.46, 0.52], [-2.68, 0.13, 0.34, 0.38], [-2.66, -0.15, 0.36, 0.42], [-2.52, 0.07, 0.24, 0.28], [-2.54, -0.10, 0.22, 0.24]][i]
		_labaredas.append(_chama(Vector3(a[0], 0.10, -1.72 + a[1]), Vector2(a[2], a[3] * 1.12), false, 2.9, i * 4.7))
	for c: Array in _dados.chamas:
		var p := Vector3(c[0], c[1], c[2])
		_velas.append(_chama(p - Vector3(0, 0.006, 0), Vector2(0.026, 0.052), true, 5.0, p.z * 9.0))
		var l := _omni(p + Vector3(0, 0.06, 0), COR_VELA, MateriaisCenario.VELAS * 0.15, 2.6)
		l.light_cull_mask = CAMADA_VIVA
		_velas.append(l)
	_faiscas.append(Efeitos.particulas(LAREIRA + Vector3(0, -0.2, 0), 14, 2.2, Vector2(0.010, 0.010), Color(1.0, 0.55, 0.18), Color(1.0, 0.22, 0.04, 0.0), 0.75, 0.16, 5.0, Vector3(0.25, 0.5, 0)))
	add_child(_faiscas[0])
	# poeira no facho de luz da porta e brilho quente no ar
	add_child(Efeitos.particulas(Vector3(0.6, 1.2, -1.6), 46, 9.0, Vector2(0.006, 0.006), Color(0.55, 0.70, 1.0, 0.5), Color(0.5, 0.6, 0.9, 0.0), 0.05, 1.3, 0.9, Vector3.ZERO))


func _process(dt: float) -> void:
	_tempo += dt
	_aplicar_velas()
	if _bate_vento > 0.0:
		var vai := sin(_tempo * 0.95) + 0.35 * sin(_tempo * 2.3 + 1.0)
		_gira_porta(64.0 + 15.0 * vai)
		if (vai > 0.9) != _rangeu:                 # range quando muda de rumo
			_rangeu = not _rangeu
			if _rangeu:
				Sons.tocar("porta", DOBRADICA + Vector3(0, 1.0, -0.5), -9.0, randf_range(0.9, 1.1))
	_som_fogo.volume_db = linear_to_db(clampf(forca_fogo * 0.5, 0.0001, 0.5))
	_faiscas[0].emitting = forca_fogo > 0.15
	for l in _labaredas:
		l.visible = forca_fogo > 0.02
		l.scale = Vector3(lerpf(0.75, 1.0, forca_fogo), maxf(forca_fogo, 0.01), 1.0)
	var k := 1.0 + 0.09 * sin(_tempo * 9.0) * sin(_tempo * 5.3) + 0.05 * sin(_tempo * 23.0) + 0.06 * sin(_tempo * 2.1)
	k *= forca_fogo
	_fogo.light_energy = MateriaisCenario.FOGO * k
	if not MateriaisCenario.leve and not _guardada:              # a sombra que dança custa redesenhar tudo a cada quadro
		_fogo.position = LAREIRA + Vector3(0, 0.012 * sin(_tempo * 7.0), 0.015 * sin(_tempo * 5.1))
	_preenche.light_energy = 2.2 * k
	_frio.light_energy = (0.55 if not MateriaisCenario.leve else 1.1) * clampf(1.0 - forca_fogo * 2.5, 0.0, 1.0)
	_frio.visible = _frio.light_energy > 0.0
	RenderingServer.global_shader_parameter_set("casa_fogo", k)


## A luz das velas guardada na malha acompanha as chamas.
func _aplicar_velas() -> void:
	if is_equal_approx(_velas_agora, forca_velas):
		return
	_velas_agora = forca_velas
	for n: String in _dados.materiais:
		var m := _materiais.material(n)
		if not m.has_meta("f_vela"):
			var v: Variant = m.get_shader_parameter("f_vela")
			m.set_meta("f_vela", v if v != null else 0.0)
		m.set_shader_parameter("f_vela", m.get_meta("f_vela") * forca_velas)
		if n == "cera":                    # apagada, a cera não pode ser a coisa mais clara da sala
			if not m.has_meta("tinta"):
				m.set_meta("tinta", m.get_shader_parameter("tinta"))
			m.set_shader_parameter("tinta", m.get_meta("tinta") * lerpf(0.32, 1.0, forca_velas))
	for i in range(0, _velas.size(), 2):
		_velas[i].visible = forca_velas > 0.02
		_velas[i].scale = Vector3.ONE * maxf(forca_velas, 0.01)
		(_velas[i + 1] as OmniLight3D).light_energy = MateriaisCenario.VELAS * 0.15 * forca_velas


## Uma batida da pederneira: chuva de faíscas na boca da lareira.
func faiscar(pega: bool) -> void:
	var p := Efeitos.particulas(LAREIRA + Vector3(0.28, 0.12, 0.02), 26 if pega else 14, 0.55, Vector2(0.007, 0.007), Color(1.0, 0.80, 0.42), Color(1.0, 0.35, 0.06, 0.0), 1.3, 0.03, 9.0, Vector3(-1.0, -4.0, 0))
	p.one_shot = true
	p.explosiveness = 0.95
	p.finished.connect(p.queue_free)
	add_child(p)
	var l := _omni(LAREIRA + Vector3(0.30, 0.10, 0), Color(1.0, 0.72, 0.42), 1.6 if pega else 0.9, 3.0)
	var t := create_tween()
	t.tween_property(l, "light_energy", 0.0, 0.16)
	t.tween_callback(l.queue_free)


# ------------------------------------------------------------------ colisões

## Caixa pelos limites (x0, x1, y0, y1, z0, z1).
func _caixa(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, giro := Vector3.ZERO) -> StaticBody3D:
	var c := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = BoxShape3D.new()
	f.shape.size = Vector3(x1 - x0, y1 - y0, z1 - z0)
	c.add_child(f)
	c.position = Vector3(x0 + x1, y0 + y1, z0 + z1) * 0.5
	c.rotation = giro
	add_child(c)
	return c


func _colisoes() -> void:
	# piso e degrau da porta
	_caixa(-3.4, 3.4, -0.4, 0.0, -3.42, 3.4)
	_caixa(0.6, 1.9, -0.13, -0.03, -4.15, -3.35, Vector3(0.14, 0, 0))
	# paredes, com o vão da porta
	_caixa(-3.4, 0.60, 0, 3.2, -3.4, -2.92)
	_caixa(1.78, 3.4, 0, 3.2, -3.4, -2.92)
	_caixa(0.60, 1.78, 2.1, 3.2, -3.4, -2.92)
	_caixa(-3.4, 3.4, 0, 3.2, 2.92, 3.4)
	_caixa(-3.4, -2.90, 0, 4.4, -3.4, 3.4)
	_caixa(2.90, 3.4, 0, 4.4, -3.4, 3.4)
	# telhado (duas águas) e vigas que atravessam a sala, para a câmera não sair por cima
	var inc := atan2(1.75, 3.0)
	for s: float in [-1.0, 1.0]:
		_caixa(-3.4, 3.4, 3.33, 3.53, s * 1.5 - 1.8, s * 1.5 + 1.8, Vector3(inc * s, 0, 0))
	for x in [-2.0, 0.42, 2.25]:
		_caixa(x - 0.11, x + 0.11, 2.61, 2.86, -3, 3)
	# lareira, mesa, banco, pergaminhos em pé
	_caixa(-3.0, -2.36, 0, 1.35, -2.44, -1.00)
	_caixa(-3.0, -1.98, 0, 0.45, -2.46, -0.98)
	_caixa(-2.92, -2.18, 0, 0.80, -0.14, 1.74)
	_caixa(-1.96, -1.62, 0, 0.46, 0.28, 1.24)
	_caixa(-2.92, -2.58, 0, 0.66, 1.90, 2.24)
	# baú, cesto, estante, potão, jarro
	_caixa(-1.52, -0.52, 0, 0.75, -2.72, -2.10, Vector3(0, deg_to_rad(-14), 0))
	_caixa(-2.46, -2.02, 0, 0.5, -2.62, -2.22)
	_caixa(2.48, 3.0, 0, 2.2, -2.68, -0.86)
	_caixa(1.98, 2.62, 0, 0.62, -0.74, -0.10)
	_caixa(2.24, 2.48, 0, 0.36, -2.94, -2.70)
	# cama, barril, balde, lenha
	_caixa(1.98, 2.92, 0, 0.66, 0.82, 2.86)
	_caixa(-0.70, 0.0, 0, 0.95, 2.18, 2.9)
	_caixa(0.24, 0.60, 0, 0.36, 2.42, 2.8)
	_caixa(-2.72, -1.72, 0, 0.5, 2.32, 2.95)
	# borda do esconderijo: o Lio para na beira em vez de cair
	var b: Array = _dados.furo
	_borda = _caixa(b[0] - 0.02, b[1] + 0.02, 0, 0.30, -b[3] - 0.02, -b[2] + 0.02)
	_folha_porta = _caixa(-0.26, 0.26, 0, 2.05, -0.045, 0.045)
	_corpo_da_porta(_graus)
