## O que o fogo do Lio muda no cenário: raízes que se encolhem, braseiros que acendem e resina que leva a chama de um lugar a outro.
## Todos entram no grupo "alvo" (os feitiços os acham) e no grupo "so_magia" (os punhos e o cajado não os miram).
class_name CoisasDoFogo
extends RefCounted


static func queima(como: Dictionary) -> bool:
	return como.get("poder", "") == "chama" and como.get("feitico", false)


static func marcar(n: Node) -> void:
	n.add_to_group("alvo")
	n.add_to_group("so_magia")


# ------------------------------------------------------------------ raízes

## Raízes roxas atravessadas numa passagem. `malha` é a peça movel_raizes_* que veio do Blender.
class Raizes extends Node3D:
	signal abriu
	signal resistiu

	var nome := ""
	var aberta := false
	var _mat := ShaderMaterial.new()
	var _malha: MeshInstance3D
	var _corpo := StaticBody3D.new()
	var _tam: Vector2
	var _luz := OmniLight3D.new()
	var _resistiu := false

	func _init(qual: String, malha: MeshInstance3D, giro: float, tam: Vector2) -> void:
		nome = qual
		_malha = malha
		_tam = tam
		position = malha.position
		_mat.shader = load("res://shaders/raiz_roxa.gdshader")
		for t: String in ["cor", "normal", "orm"]:
			_mat.set_shader_parameter(t, load("res://assets/environments/texturas/pine_bark_1k/%s.jpg" % t))
		_mat.set_shader_parameter("ruido", Caminhante.ruido())
		malha.material_override = _mat
		var f := BoxShape3D.new()
		f.size = Vector3(tam.x, tam.y + 1.2, 0.8)
		var s := CollisionShape3D.new()
		s.shape = f
		s.position.y = tam.y * 0.5
		_corpo.add_child(s)
		_corpo.rotation.y = giro
		add_child(_corpo)
		_luz.light_color = Color(0.55, 0.20, 1.0)
		_luz.omni_range = 3.4 + tam.x * 0.3
		_luz.light_energy = 0.55
		_luz.position.y = tam.y * 0.5
		_luz.distance_fade_enabled = true
		_luz.distance_fade_begin = 26.0
		add_child(_luz)
		CoisasDoFogo.marcar(self)

	func levar_golpe(_golpe: String, de: Vector3, _dano: int, como := {}) -> void:
		if aberta:
			return
		if CoisasDoFogo.queima(como):
			queimar()
			return
		create_tween().tween_method(func(k: float) -> void: _mat.set_shader_parameter("pulsa", k), 1.0, 0.0, 0.8)
		Sons.tocar("espinho", global_position, -8.0, 0.8)
		EfeitosGolpe.faiscas(get_parent(), global_position + Vector3.UP, (de - global_position).normalized(), Color(0.6, 0.25, 1.0), 14, 2.4)
		if not _resistiu:
			_resistiu = true
			resistiu.emit()

	func queimar(s := 2.6) -> void:
		if aberta:
			return
		aberta = true
		remove_from_group("alvo")
		Sons.tocar("incendio", global_position, -2.0, 1.1)
		_luz.light_color = Color(1.0, 0.5, 0.16)
		var g := Efeitos.chamas(20 if MateriaisCenario.leve else 70, 0.8, Vector2(0.36, 0.52), 1.1, 0.2, 0.42)
		var m: ParticleProcessMaterial = g.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(_tam.x * 0.48, _tam.y * 0.5, 0.25)
		g.position.y = _tam.y * 0.5
		g.rotation.y = _corpo.rotation.y
		add_child(g)
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			_mat.set_shader_parameter("queima", k)
			_luz.light_energy = 5.0 * sin(PI * minf(1.0, k * 1.1)) * randf_range(0.85, 1.1), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(s * 0.62, false).timeout
		for f: CollisionShape3D in _corpo.get_children():
			f.set_deferred("disabled", true)
		g.emitting = false
		EfeitosGolpe.poeira(get_parent(), global_position, _tam.x * 0.5, 16)
		abriu.emit()
		await get_tree().create_timer(s * 0.5 + 0.6, false).timeout
		_malha.visible = false
		_luz.visible = false
		g.queue_free()

	## Diante da brasa de um fogão elas não queimam: encolhem, e entram na terra.
	func recuar(s := 2.0) -> void:
		if aberta:
			return
		aberta = true
		remove_from_group("alvo")
		EfeitosGolpe.poeira(get_parent(), global_position, _tam.x * 0.5, 14)
		var t := create_tween().set_parallel()
		t.tween_method(func(k: float) -> void: _mat.set_shader_parameter("pulsa", k), 1.0, 0.0, s)
		t.tween_property(_malha, "position:y", _malha.position.y - _tam.y - 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(_luz, "light_energy", 0.0, s)
		await get_tree().create_timer(s * 0.7, false).timeout
		for f: CollisionShape3D in _corpo.get_children():
			f.set_deferred("disabled", true)
		abriu.emit()
		await get_tree().create_timer(s * 0.4, false).timeout
		_malha.visible = false
		_luz.visible = false

	func sumir() -> void:
		aberta = true
		remove_from_group("alvo")
		_malha.visible = false
		_luz.visible = false
		for f: CollisionShape3D in _corpo.get_children():
			f.set_deferred("disabled", true)


# ------------------------------------------------------------------ braseiros

## Bacia de ferro sobre um pedestal com um gesto entalhado (as piras do templo não têm nenhum). Acende com fogo; quem manda apagar é a história.
class Braseiro extends Node3D:
	signal acendeu(nome: String)
	signal falhou                               ## sem resina: o fogo lambe a bacia e morre

	var nome := ""
	var aceso := false
	var seca := false
	var _tentou := false
	var _fogo := Fogueira.new()
	var _risco := StandardMaterial3D.new()

	func _init(qual: String, p: Vector3, giro: float) -> void:
		nome = qual
		position = p
		_fogo.position.y = -0.04
		_fogo.scale = Vector3.ONE * 0.85
		add_child(_fogo)
		CoisasDoFogo.marcar(self)
		if qual.begins_with("pira"):
			return
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.46, 0.58)
		_risco.albedo_texture = load("res://assets/escritos/gesto_%s.png" % qual)
		_risco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_risco.albedo_color = Color(0.02, 0.018, 0.016, 0.92)
		_risco.roughness = 1.0
		_risco.emission_enabled = true
		_risco.emission_texture = _risco.albedo_texture
		_risco.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_risco.emission = Color(1.0, 0.42, 0.12)
		_risco.emission_energy_multiplier = 0.0
		q.material = _risco
		m.mesh = q
		m.rotation.y = giro
		m.position = Vector3(0, -0.62, 0) + Vector3(sin(giro), 0, cos(giro)) * 0.285
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

	func levar_golpe(_golpe: String, _de: Vector3, _dano: int, como := {}) -> void:
		if aceso or _tentou or not CoisasDoFogo.queima(como):
			return
		if seca:
			_tentou = true
			_fogo.acender(0.2)
			await get_tree().create_timer(1.1, false).timeout
			_fogo.apagar(0.5)
			_tentou = false
			falhou.emit()
			return
		acender()
		acendeu.emit(nome)

	func acender(s := 0.8) -> void:
		aceso = true
		_fogo.acender(s)
		create_tween().tween_property(_risco, "emission_energy_multiplier", 5.0, s * 1.6)
		if s > 0.1:
			Sons.tocar("fogo_lanca", global_position, -6.0, 1.15)

	func apagar() -> void:
		aceso = false
		_fogo.apagar(0.5)
		create_tween().tween_property(_risco, "emission_energy_multiplier", 0.0, 0.8)
		Sons.tocar("fervura", global_position, -4.0, 1.3)
		EfeitosGolpe.poeira(get_parent(), global_position, 0.4, 10)


# ------------------------------------------------------------------ resina

## Fio de resina que escorreu de um barril. Pega fogo onde for tocado e a chama corre até as pontas.
class Resina extends Node3D:
	signal chegou                               ## o fogo alcançou o fim do fio
	signal pegou

	const VELOCIDADE := 4.2
	var nome := ""
	var acesa := false
	var gastou := false                     ## o fogo já chegou à ponta
	var _pts := PackedVector3Array()
	var _s := PackedFloat32Array()              ## metros desde o começo em cada ponto
	var _mat := ShaderMaterial.new()
	var _de := 0.0
	var _ate := 0.0
	var _frentes: Array[GPUParticles3D] = []
	var _luzes: Array[OmniLight3D] = []
	var _parou := 0.0

	func _init(qual: String, pontos: PackedVector3Array) -> void:
		nome = qual
		_pts = pontos
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var m := 0.0
		var r := RandomNumberGenerator.new()
		r.seed = qual.hash()
		for i in pontos.size():
			if i > 0:
				m += pontos[i].distance_to(pontos[i - 1])
			_s.append(m)
			var d := (pontos[mini(i + 1, pontos.size() - 1)] - pontos[maxi(i - 1, 0)]).normalized()
			var l := d.cross(Vector3.UP).normalized() * (0.20 + 0.07 * sin(m * 2.3) + r.randf_range(-0.02, 0.02)) * (1.7 if i < 4 else 1.0)
			for k in 2:
				st.set_uv(Vector2(m, float(k)))
				st.set_normal(Vector3.UP)
				st.add_vertex(pontos[i] + l * (1.0 if k == 0 else -1.0) + Vector3(0, 0.012, 0))
		_mat.shader = load("res://shaders/resina.gdshader")
		_mat.set_shader_parameter("ruido", Caminhante.ruido())
		var v := MeshInstance3D.new()
		v.mesh = st.commit()
		v.material_override = _mat
		v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(v)

	## Os pontos que o feitiço enxerga, a cada metro e pouco.
	func _ready() -> void:
		var falta := 0.0
		for i in _pts.size():
			if i == 0 or _s[i] - falta > 1.1:
				falta = _s[i]
				var p := Gota.new()
				p.dona = self
				p.position = _pts[i]
				add_child(p)

	func incendiar(onde: Vector3) -> void:
		if acesa:
			return
		acesa = true
		var melhor := 0
		for i in _pts.size():
			if _pts[i].distance_squared_to(onde) < _pts[melhor].distance_squared_to(onde):
				melhor = i
		_de = _s[melhor]
		_ate = _de + 0.01
		for i in 2:
			var g := Efeitos.chamas(10 if MateriaisCenario.leve else 34, 0.9, Vector2(0.30, 0.46), 0.8, 0.16, 0.42)
			g.position = _pts[melhor]
			add_child(g)
			_frentes.append(g)
			var l := OmniLight3D.new()
			l.light_color = Fogueira.COR
			l.omni_range = 6.0
			l.position = _pts[melhor] + Vector3(0, 0.6, 0)
			add_child(l)
			_luzes.append(l)
		Sons.tocar("incendio", _pts[melhor], -4.0, 1.25)
		pegou.emit()

	## Já queimado de antes: só a marca preta.
	func gasta() -> void:
		acesa = true
		gastou = true
		_parou = 9.0
		_mat.set_shader_parameter("de", -1.0)
		_mat.set_shader_parameter("ate", 999.0)
		_mat.set_shader_parameter("esfria", 1.0)
		set_process(false)

	func _em(m: float) -> Vector3:
		var i := clampi(_s.bsearch(m), 1, _s.size() - 1)
		return _pts[i - 1].lerp(_pts[i], clampf((m - _s[i - 1]) / maxf(0.001, _s[i] - _s[i - 1]), 0.0, 1.0))

	func _process(dt: float) -> void:
		if not acesa:
			return
		var fim := _s[_s.size() - 1]
		var antes := _ate
		_de = maxf(0.0, _de - VELOCIDADE * dt)
		_ate = minf(fim, _ate + VELOCIDADE * dt)
		_mat.set_shader_parameter("de", _de - 0.01)
		_mat.set_shader_parameter("ate", _ate)
		_frentes[0].position = _em(_de) + Vector3(0, 0.1, 0)
		_frentes[1].position = _em(_ate) + Vector3(0, 0.1, 0)
		for i in 2:
			_luzes[i].position = _frentes[i].position + Vector3(0, 0.6, 0)
			_luzes[i].light_energy = 2.4 * randf_range(0.8, 1.15) * smoothstep(2.6, 1.0, _parou)
		if antes < fim and _ate >= fim:
			gastou = true
			chegou.emit()
		if _de <= 0.0 and _ate >= fim:
			_parou += dt
			_mat.set_shader_parameter("esfria", clampf(_parou / 4.0, 0.0, 1.0))
			for g in _frentes:
				g.emitting = _parou < 1.4
			if _parou > 4.2:
				for n: Node in _frentes + _luzes:
					n.queue_free()
				_frentes.clear()
				_luzes.clear()
				set_process(false)


class Gota extends Node3D:
	var dona: Resina

	func _ready() -> void:
		CoisasDoFogo.marcar(self)

	func levar_golpe(_golpe: String, _de: Vector3, _dano: int, como := {}) -> void:
		if CoisasDoFogo.queima(como):
			dona.incendiar(global_position)
			remove_from_group("alvo")


# ------------------------------------------------------------------ fogo velho

## Fogo que ainda come uma ruína: labaredas, brasas que sobem, fumaça grossa e uma luz barata.
class FogoRuina extends Node3D:
	var forca := 1.0
	var _luz := OmniLight3D.new()
	var _tam := 1.0
	var _t := randf() * 20.0
	var _mats: Array[ShaderMaterial] = []
	var _brasas_mat: StandardMaterial3D
	var _claro: StandardMaterial3D
	var _claro_cor := Color.WHITE
	var _frio := 0.0
	var _estala: AudioStreamPlayer3D        # o som do fogo de verdade
	var _sopra: AudioStreamPlayer3D         # o do fogo tomado

	func _init(p: Vector3, tam: float, fumaca := true, sombra := false) -> void:
		position = p
		_tam = tam
		var r := RandomNumberGenerator.new()
		r.seed = int(p.x * 31.0 + p.z * 17.0)
		for i in 5 if not MateriaisCenario.leve else 2:
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(r.randf_range(0.7, 1.15), r.randf_range(0.9, 1.7)) * tam
			q.center_offset.y = q.size.y * 0.5
			var s := ShaderMaterial.new()
			s.shader = load("res://shaders/chama.gdshader")
			s.set_shader_parameter("semente", r.randf() * 40.0)
			s.set_shader_parameter("forca", 1.9)
			_mats.append(s)
			q.material = s
			m.mesh = q
			m.position = Vector3(r.randf_range(-0.8, 0.8), 0.0, r.randf_range(-0.8, 0.8)) * tam
			m.extra_cull_margin = 0.6
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visibility_range_end = 95.0
			add_child(m)
		var b := Efeitos.particulas(Vector3(0, 0.6 * tam, 0), 22 if not MateriaisCenario.leve else 8, 3.6, Vector2(0.022, 0.022), Color(1.0, 0.62, 0.24), Color(1.0, 0.25, 0.05, 0.0), 1.6 * tam, 0.7 * tam, 3.5, Vector3(0.25, 0.7, 0.10))
		_brasas_mat = (b.draw_pass_1 as QuadMesh).material as StandardMaterial3D
		add_child(b)
		if fumaca and not MateriaisCenario.leve:
			var f := Efeitos.particulas(Vector3(0, 2.2 * tam, 0), 16, 9.0, Vector2(3.4, 3.4) * tam, Color(0.05, 0.045, 0.045, 0.30), Color(0.07, 0.075, 0.085, 0.0), 1.5, 0.7 * tam, 1.0, Vector3(0.16, 0.16, 0.06))
			((f.draw_pass_1 as QuadMesh).material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			f.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(20, 26, 20))
			add_child(f)
		_luz.light_color = Fogueira.COR
		_luz.omni_range = 4.0 + 6.5 * tam
		_luz.omni_attenuation = 1.3
		_luz.position.y = 0.9 * tam
		_luz.light_volumetric_fog_energy = 1.6
		_luz.shadow_enabled = sombra and not MateriaisCenario.leve
		_luz.shadow_caster_mask = 0xFFFFF & ~Mundo.CAMADA_MATA
		_luz.distance_fade_enabled = true
		_luz.distance_fade_begin = 60.0 + 40.0 * tam
		_luz.distance_fade_length = 14.0
		add_child(_luz)
		if tam > 0.6:
			_brilho(tam, r)

	## Clarão na fumaça, para se ver de longe: some quando se chega perto.
	func _brilho(tam: float, r: RandomNumberGenerator) -> void:
		var m := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(13.0, 9.0) * tam
		var s := StandardMaterial3D.new()
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		s.albedo_texture = Efeitos.bolinha(true)
		s.albedo_color = Color(1.0, 0.36, 0.10) * r.randf_range(0.30, 0.42)
		_claro = s
		_claro_cor = s.albedo_color
		s.disable_fog = true
		s.disable_receive_shadows = true
		s.proximity_fade_enabled = not MateriaisCenario.leve
		s.proximity_fade_distance = 3.0
		s.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		s.distance_fade_min_distance = 10.0
		s.distance_fade_max_distance = 55.0
		q.material = s
		m.mesh = q
		m.position = Vector3(0, 2.2 * tam, 0)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

	## 1 = o fogo tomado: roxo, escuro, quase sem luz. 0 = fogo de verdade.
	func frio(k: float) -> void:
		_frio = k
		for s in _mats:
			s.set_shader_parameter("frio", k)
		_luz.light_color = Fogueira.COR.lerp(Color(0.46, 0.20, 1.0), k)
		if _brasas_mat:
			_brasas_mat.albedo_color = Color.WHITE.lerp(Color(0.35, 0.32, 3.2), k)
		if _claro:
			_claro.albedo_color = _claro_cor.lerp(Color(0.10, 0.03, 0.26), k)
		if _estala:
			_estala.volume_db = linear_to_db(maxf(1.0 - k, 0.001)) - 5.0
			_sopra.volume_db = linear_to_db(maxf(k, 0.001)) - 7.0

	## Dá voz ao fogo. O tomado não estala: sopra.
	func com_som() -> void:
		var h := Vector3(0, 0.8, 0)
		_estala = Sons.ambiente("fogo", self, h, -5.0, 12.0 + 8.0 * _tam)
		_sopra = Sons.ambiente("fogo_frio", self, h, -80.0, 12.0 + 8.0 * _tam)
		_estala.pitch_scale = randf_range(0.9, 1.1)      # vizinhos não estalam juntos
		_sopra.pitch_scale = randf_range(0.9, 1.1)

	func _process(dt: float) -> void:
		_t += dt
		_luz.light_energy = (1.0 - 0.45 * _frio) * 3.0 * _tam * forca * (0.82 + 0.10 * sin(_t * 9.1) + 0.08 * sin(_t * 23.7 + 1.3))
