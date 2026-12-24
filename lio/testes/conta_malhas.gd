## Quem mais pesa em triângulos: conta o que cada peça desenha na tela e na sombra de cada luz, com a mesma regra de detalhe do Godot 4.8.
## Não usa a placa de vídeo, então serve em qualquer PC e leva segundos.
## Uso: godot --headless --fixed-fps 60 --path lio res://testes/ContaMalhas.tscn      (ONDE=x,z,graus leva o Lio a outro lugar; REGIAO=jornada ou aldeia abre outro mapa; PREVIA=1 veste previa.glb; LINHAS=30)
extends Node

const TOLERA := 2.0 / 1920.0          ## a mesma de Fluidez.ao_ar_livre, numa janela de 1920

var mundo: Mundo
var _cam: Camera3D


func _ready() -> void:
	PreparaConjuracoes._feito = PecaConjurada.qualidade
	mundo = load("res://scenes/environments/Capitulo1.tscn").instantiate()
	add_child(mundo)
	await _espera(0.6)
	mundo.menu.escolheu.emit("campo")
	mundo.menu.hide()
	await _espera(2.0)
	if OS.has_environment("PREVIA"):
		load("res://testes/foto_noite.gd").new()._previa(mundo.lio)
	for c in mundo.find_children("*", "Caminhante", true, false):
		c.queue_free()
	mundo.lio.teleportar(CampoProva.COMECO, 0.0)
	if OS.has_environment("REGIAO"):
		regiao(mundo, OS.get_environment("REGIAO"))
	if OS.has_environment("ONDE"):
		var p := OS.get_environment("ONDE").split_floats(",")
		mundo.lio.teleportar(Vector3(p[0], mundo.lio.global_position.y + 0.5, p[1]), deg_to_rad(p[2]) if p.size() > 2 else 0.0)
	mundo.lio.camera.encaixar()
	await _espera(0.8)
	_cam = get_viewport().get_camera_3d()
	print("Lio em %s, câmera a %.1f m" % [mundo.lio.global_position, _cam.global_position.distance_to(mundo.lio.global_position + Vector3.UP * 1.3)])

	var tela := {}
	var planos := _cam.get_frustum()
	var pecas := mundo.find_children("*", "GeometryInstance3D", true, false).filter(func(g: GeometryInstance3D) -> bool: return g.is_visible_in_tree() and _alcanca(g))
	for g: GeometryInstance3D in pecas:
		if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and _toca(_caixa(g), planos):
			_soma(tela, g, 1)
	_mostra("NA TELA", tela)

	var sombra := {}
	for l: Light3D in mundo.find_children("*", "Light3D", true, false):
		if not l.is_visible_in_tree() or not l.shadow_enabled:
			continue
		if l.distance_fade_enabled and l.global_position.distance_to(_cam.global_position) > l.distance_fade_shadow + l.distance_fade_length:
			continue
		var lados := _lados(l)
		var desta := {}
		for g: GeometryInstance3D in pecas:
			if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or not g.layers & l.shadow_caster_mask & 0xFFFFF:
				continue
			var vezes := 0
			if l is DirectionalLight3D:               # por alto: os dois recortes da lua pegam tudo o que está por perto
				vezes = int(_longe(g) < l.directional_shadow_max_distance * l.directional_shadow_split_1) + int(_longe(g) < l.directional_shadow_max_distance)
			for lado: Array in lados:
				vezes += int(_toca(_caixa(g), lado))
			if vezes:
				_soma(desta, g, vezes)
				_soma(sombra, g, vezes)
		_mostra("SOMBRA de %s, a %.0f m" % [mundo.get_path_to(l), l.global_position.distance_to(mundo.lio.global_position)], desta, 5)
	_mostra("SOMBRAS, todas as luzes", sombra)
	get_tree().quit()


func _mostra(titulo: String, soma: Dictionary, n := int(OS.get_environment("LINHAS")) if OS.has_environment("LINHAS") else 20) -> void:
	var tudo := 0
	var linhas := []
	for nome: String in soma:
		tudo += soma[nome]
		linhas.append([soma[nome], nome])
	linhas.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("%6d mil triângulos  %s" % [tudo / 1000, titulo])
	for l: Array in linhas.slice(0, n):
		print("          %6d mil  %s" % [l[0] / 1000, l[1]])


func _soma(em: Dictionary, g: GeometryInstance3D, vezes: int) -> void:
	var dono: Node = g.get_parent() if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and g.get_parent() is MeshInstance3D else g
	var nome := String(dono.name)
	if mundo.lio.is_ancestor_of(g):
		nome = "Lio: " + nome
	elif g is MultiMeshInstance3D:
		nome = "cópias de " + String(g.multimesh.mesh.resource_name)
	em[nome] = em.get(nome, 0) + _triangulos(g) * vezes


func _triangulos(g: GeometryInstance3D) -> int:
	var malha: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D else null
	if not malha:
		return 0
	var d := maxf(_longe(g) * _cam.get_camera_projection().get_lod_multiplier(), 0.00001)
	var n := 0
	for i in malha.get_surface_count():
		var s := RenderingServer.mesh_get_surface(malha.get_rid(), i)
		var k: int = s.get("index_count", s.vertex_count)
		for l: Dictionary in s.get("lods", []):
			if l.edge_length * g.lod_bias / d > TOLERA:
				break
			k = l.index_data.size() / (4 if s.vertex_count > 65536 else 2)
		n += k / 3
	return n * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)


func _caixa(g: GeometryInstance3D) -> AABB:
	return g.global_transform * g.get_aabb()


## Da câmera até a caixa da peça; com a câmera dentro da caixa dá zero, e aí a malha vai sempre inteira.
func _longe(g: GeometryInstance3D) -> float:
	var c := _caixa(g)
	return _cam.global_position.distance_to(_cam.global_position.clamp(c.position, c.end))


func _alcanca(g: GeometryInstance3D) -> bool:
	var d := (g.global_transform * g.get_aabb().get_center()).distance_to(get_viewport().get_camera_3d().global_position)
	return g.visibility_range_end <= 0.0 or d < g.visibility_range_end + g.visibility_range_end_margin


func _lados(l: Light3D) -> Array:
	if l is SpotLight3D:
		return [_tronco(l.global_transform, l.spot_angle * 2.0, l.spot_range)]
	var r := []
	if l is OmniLight3D:
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			r.append(_tronco(l.global_transform * Transform3D(Basis.looking_at(d, Vector3.UP if d.y == 0.0 else Vector3.BACK), Vector3.ZERO), 90.0, l.omni_range))
	return r


func _tronco(t: Transform3D, campo: float, alcance: float) -> Array:
	var p := Projection.create_perspective(campo, 1.0, 0.025, alcance)
	var r := []
	for i in 6:
		r.append(t * p.get_projection_plane(i))
	return r


func _toca(c: AABB, planos: Array) -> bool:
	for p: Plane in planos:
		if p.distance_to(c.get_support(-p.normal)) > 0.0:
			return false
	return true


## Abre outro mapa, com o Lio na entrada.
static func regiao(onde: Mundo, nome: String) -> void:
	if nome == "jornada":
		onde.ir_para_jornada()
	else:
		onde.ir_para(nome)
	onde.lio.teleportar(onde.regiao.lugares.entrada + Vector3(0, 0.15, 0), atan2(-0.35, 1.0))


func _espera(s: float) -> void:
	for i in int(s * Engine.physics_ticks_per_second):
		await get_tree().physics_frame
