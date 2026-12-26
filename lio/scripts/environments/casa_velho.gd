## Casa do velho por dentro. A malha e a luz rebatida vêm de blender/casa/velho.py; as paredes de fora, de arredores.
## Sala do fogo centrada na origem, porta em z = +2,14; para +x vem o lado dos escritos, sem parede no meio. `acender` faz a casa existir; apagada, ela é só um cômodo morto.
class_name CasaVelho
extends Node3D

const PASTA := "res://assets/environments/velho/"
const COR_FOGO := Color(1.0, 0.60, 0.31)
const COR_VELA := Color(1.0, 0.62, 0.32)
const MEIA := Vector2(2.44, 2.14)
const FIM := 6.30                    ## a parede da direita
const SOMBRA_LEVE := preload("res://scripts/systems/sombra_leve.gd")

var forca := 0.0                    ## 0 = apagada, 1 = fogo e velas acesos
var senhor: Senhor                  ## ele e a cadeira de balanço
var _dados: Dictionary
var _materiais: MateriaisCenario
var _nomes: PackedStringArray
var _fogo := OmniLight3D.new()
var _luzes: Array[OmniLight3D] = []
var _chamas: Array[MeshInstance3D] = []
var _brasas: GPUParticles3D
var _poeira: GPUParticles3D
var _tempo := 0.0
var _ultima := -1.0
var _sobe: Tween


func _ready() -> void:
	_dados = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "velho.json"))
	_materiais = MateriaisCenario.new(_dados.materiais)
	_nomes = _dados.materiais.keys()
	var sala: Node3D = load(PASTA + "velho.glb").instantiate()
	add_child(sala)
	for m: MeshInstance3D in sala.find_children("*", "MeshInstance3D", true, false):
		if MateriaisCenario.leve:
			m.mesh = Leveza.simplificar(m.mesh, 0.05 if m.name == "velho_paredes" else 0.012)
		m.layers = Mundo.CAMADA_CASA
		m.visibility_range_end = 30.0 if m.name == "velho_paredes" else 26.0
		if m.name == "velho_escaneados":
			senhor = Senhor.sentar_em(self, m)
			if senhor.has_meta("cadeira"):
				_materiais.vestir_malha((senhor.get_meta("cadeira") as MeshInstance3D).mesh)
		_materiais.vestir_malha(m.mesh)
	SOMBRA_LEVE.trocar(sala, PASTA + "sombra.dat")
	_montar_luzes()
	_montar_chamas()
	_colisoes()
	Sons.ambiente("fogo", self, _p(_dados.fogo), -8.0, 7.0)
	_aplicar()


func _p(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Verdadeiro se o ponto (do mundo) está dentro da sala.
func contem(p: Vector3) -> bool:
	var q := to_local(p)
	return q.x > -MEIA.x - 0.2 and q.x < FIM + 0.2 and absf(q.z) < MEIA.y + 0.3 and q.y > -0.5 and q.y < 4.0


func acender(sim: bool, s := 0.0) -> void:
	acender_ate(1.0 if sim else 0.0, s)


## Sobe ou baixa o fogo até `quanto` (1 = alto).
func acender_ate(quanto: float, s: float) -> void:
	if _sobe:
		_sobe.kill()
	if s > 0.0:
		_sobe = create_tween()
		_sobe.tween_property(self, "forca", quanto, s).set_trans(Tween.TRANS_SINE)
	else:
		forca = quanto


func _omni(p: Vector3, cor: Color, energia: float, alcance: float, atenua: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = cor
	l.set_meta("energia", energia)
	l.omni_range = alcance
	l.omni_attenuation = atenua
	l.light_volumetric_fog_energy = 0.0
	l.light_cull_mask = Mundo.CAMADA_VIVA
	add_child(l)
	_luzes.append(l)
	return l


func _montar_luzes() -> void:
	_fogo = _omni(_p(_dados.fogo), COR_FOGO, MateriaisCenario.FOGO, 9.0, 1.3)
	_fogo.light_cull_mask = 0xFFFFF & ~Senhor.CAMADA
	_fogo.light_size = 0.10
	_fogo.shadow_enabled = true
	_fogo.shadow_bias = 0.03
	_fogo.shadow_blur = 1.6
	_fogo.shadow_caster_mask = 0xFFFFF & ~(Mundo.CAMADA_MATA | Mundo.CAMADA_FORA | Senhor.CAMADA)      # a cadeira faz sombra na parede; ele, não
	_fogo.light_volumetric_fog_energy = 1.0
	_fogo.distance_fade_enabled = true
	_fogo.distance_fade_begin = 22.0
	_fogo.distance_fade_length = 5.0
	_fogo.distance_fade_shadow = 22.0
	# o que o Lio receberia das paredes e das velas
	_omni(Vector3(0.2, 1.9, 0.2), Color(1.0, 0.62, 0.36), 1.7, 5.5, 0.8).light_specular = 0.2
	_omni(Vector3(4.35, 1.9, -0.1), Color(1.0, 0.62, 0.36), 1.5, 5.0, 0.8).light_specular = 0.2
	# claridade que escapa pela porta e pela janela
	for a: Array in [[Vector3(-0.05, 1.5, 1.9), 1.5, 5.0], [Vector3(1.55, 1.3, 2.0), 0.9, 3.4], [Vector3(4.45, 1.3, 2.0), 0.7, 3.4]]:
		var l := _omni(a[0], COR_FOGO, a[1], a[2], 1.0)
		l.light_cull_mask = 0xFFFFF & ~Mundo.CAMADA_CASA
		l.light_volumetric_fog_energy = 0.8


func _chama(p: Vector3, tam: Vector2, vela: bool, f: float, sem: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = tam
	q.center_offset = Vector3(0, tam.y * 0.5, 0)
	var s := ShaderMaterial.new()
	s.shader = load("res://shaders/chama.gdshader")
	s.set_shader_parameter("vela", 1.0 if vela else 0.0)
	s.set_shader_parameter("forca", f)
	s.set_shader_parameter("semente", sem)
	q.material = s
	m.mesh = q
	m.position = p
	m.extra_cull_margin = 0.3
	m.visibility_range_end = 18.0
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta("forca", f)
	add_child(m)
	_chamas.append(m)


func _montar_chamas() -> void:
	var f := _p(_dados.fogo)
	for i in 5:
		var a: Array = [[-0.20, 0.0, 0.46, 0.52], [-0.26, 0.13, 0.34, 0.38], [-0.24, -0.15, 0.36, 0.42], [-0.10, 0.07, 0.24, 0.28], [-0.12, -0.10, 0.22, 0.24]][i]
		_chama(Vector3(f.x + a[0], 0.10, f.z + a[1]), Vector2(a[2] * 1.1, a[3] * 1.35), false, 1.7, i * 4.7)
	for c: Array in _dados.chamas:
		var p := _p(c)
		_chama(p - Vector3(0, 0.006, 0), Vector2(0.026, 0.052), true, 5.0, p.z * 9.0 + p.x * 5.0)
	_brasas = Efeitos.particulas(f - Vector3(0, 0.2, 0), 14, 2.2, Vector2(0.010, 0.010), Color(1.0, 0.55, 0.18), Color(1.0, 0.22, 0.04, 0.0), 0.75, 0.16, 5.0, Vector3(0.25, 0.5, 0))
	add_child(_brasas)
	_poeira = Efeitos.particulas(Vector3(0.2, 1.3, 0.2), 40, 9.0, Vector2(0.005, 0.005), Color(1.0, 0.72, 0.42, 0.4), Color(1.0, 0.6, 0.3, 0.0), 0.04, 1.6, 0.8, Vector3.ZERO)
	add_child(_poeira)


## A luz guardada nos vértices acompanha a força do fogo.
func _aplicar() -> void:
	if absf(forca - _ultima) < 0.002:
		return
	_ultima = forca
	for n in _nomes:
		var m := _materiais.material(n)
		for par: String in ["f_fogo", "f_vela", "brasa"]:
			if not m.has_meta(par):
				var v: Variant = m.get_shader_parameter(par)
				m.set_meta(par, v if v != null else 0.0)
			m.set_shader_parameter(par, m.get_meta(par) * forca)
	for c in _chamas:
		c.visible = forca > 0.02
		(c.mesh as QuadMesh).material.set_shader_parameter("forca", c.get_meta("forca") * forca)
	_brasas.emitting = forca > 0.3
	for par: Array in [[_brasas, 5.0], [_poeira, 0.8]]:
		var k: float = par[1] * forca
		(((par[0] as GPUParticles3D).draw_pass_1 as QuadMesh).material as StandardMaterial3D).albedo_color = Color(k, k, k)
		(par[0] as GPUParticles3D).visible = forca > 0.02
	# vela que ninguém acende há anos: a cera escurece com a casa
	var cera: Array = _dados.materiais.cera.cor
	_materiais.material("cera").set_shader_parameter("tinta", Vector3(cera[0], cera[1], cera[2]) * lerpf(0.26, 1.0, forca))


func _process(dt: float) -> void:
	_tempo += dt
	_aplicar()
	var k := 1.0 + 0.07 * sin(_tempo * 8.3) * sin(_tempo * 5.1) + 0.05 * sin(_tempo * 21.0) + 0.05 * sin(_tempo * 1.9)
	for l in _luzes:
		l.light_energy = l.get_meta("energia") * forca * k
		l.visible = forca > 0.01


## Caixas pelos limites (x0, x1, y0, y1, z0, z1); as paredes são as de arredores.
func _colisoes() -> void:
	for c: Array in [
			[-2.6, 6.5, -0.4, 0.0, -2.4, 2.7],
			[-2.5, -1.40, 0, 1.4, -1.40, 0.30],              # lareira e pedra do fogo
			[-2.1, -1.35, 0, 2.2, -2.2, -1.60],              # relógio
			[-1.13, 0.30, 0, 2.1, -2.2, -1.50],              # estante
			[0.72, 2.25, 0, 2.0, -2.2, -1.25],               # armário
			[-1.25, -0.40, 0, 1.1, -1.55, -0.70],            # cadeira de balanço
			[-1.24, -0.80, 0, 0.46, 0.30, 0.74],             # banquinho
			[-0.42, 0.26, 0, 0.60, -0.62, 0.06],             # mesinha
			[5.44, 6.30, 0, 0.85, -0.70, 0.50],              # mesa do mapa
			[2.80, 4.10, 0, 0.85, 1.22, 2.10],               # mesa de escrever
			[3.35, 3.75, 0, 0.46, 0.68, 1.08],               # o banquinho dela
			[2.72, 3.98, 0, 2.1, -2.2, -1.50],               # estantes dos escritos
			[4.12, 5.38, 0, 2.1, -2.2, -1.50],
			[5.42, 6.10, 0, 0.7, -1.90, -1.20],              # caixote dos rolos
			[1.25, 2.05, 0, 1.0, 0.90, 1.95],                # roca
			[-2.44, -1.40, 0, 0.6, 1.40, 2.14]]:             # lenha
		var b := StaticBody3D.new()
		var f := CollisionShape3D.new()
		f.shape = BoxShape3D.new()
		f.shape.size = Vector3(c[1] - c[0], c[3] - c[2], c[5] - c[4])
		b.add_child(f)
		b.position = Vector3(c[0] + c[1], c[2] + c[3], c[4] + c[5]) * 0.5
		add_child(b)
