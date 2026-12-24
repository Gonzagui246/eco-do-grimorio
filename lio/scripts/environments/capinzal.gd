## O capim alto do campo: deita onde alguém passa e continua deitado, treme sobre quem corre escondido e diz quanto cobre.
class_name Capinzal
extends Node

const LADO := 30.0                      ## metros do quadrado que guarda as marcas
const PONTOS := 192                     ## da imagem que guarda as marcas
const MALHA := 1.0                      ## metros da grade que mede a cobertura
const CHEIO := 5.0                      ## soma de alturas numa casa da grade que já esconde um homem agachado

var bicho := Vector4.ZERO               ## x, z, raio e força do tremor
var _canto: Vector2
var _marcas := Image.create_empty(PONTOS, PONTOS, false, Image.FORMAT_RGB8)
var _textura: ImageTexture
var _material: ShaderMaterial
var _cobre := PackedFloat32Array()
var _n := int(LADO / MALHA)
var _mudou := false


func preparar(centro: Vector3, moldes: Array[Mesh]) -> void:
	_canto = Vector2(centro.x, centro.z) - Vector2.ONE * LADO * 0.5
	_cobre.resize(_n * _n)
	_marcas.fill(Color(0, 0.5, 0.5))
	_textura = ImageTexture.create_from_image(_marcas)
	_material = moldes[0].surface_get_material(0).duplicate()
	var s := Shader.new()
	s.code = "#define CAMPO\n" + _material.shader.code
	_material.shader = s
	_material.set_shader_parameter("pisado", _textura)
	_material.set_shader_parameter("area", Vector4(_canto.x, _canto.y, LADO, 0))
	for m in moldes:
		m.surface_set_material(0, _material)


## Conta as moitas de um grupo de cópias (16 números por cópia, como o MultiMesh lê).
func contar(b: PackedFloat32Array, meio: Vector2) -> void:
	for i in range(0, b.size(), 16):
		var c := _casa(Vector2(b[i + 3], b[i + 11]) + meio)
		if c >= 0:
			_cobre[c] += Vector3(b[i + 1], b[i + 5], b[i + 9]).length()


func _casa(p: Vector2) -> int:
	var c := Vector2i(((p - _canto) / MALHA).floor())
	return c.y * _n + c.x if c.x >= 0 and c.y >= 0 and c.x < _n and c.y < _n else -1


## Quanto o capim esconde quem está ali: 0 = nada, 1 = tudo.
func cobertura(p: Vector3) -> float:
	var c := _casa(Vector2(p.x, p.z))
	return clampf(_cobre[c] / CHEIO, 0.0, 1.0) if c >= 0 else 0.0


## Deita o capim em volta de `p`, para o lado de `rumo` ou, sem ele, para fora. `forca` 1 deixa rente ao chão.
func pisar(p: Vector3, raio: float, forca: float, rumo := Vector2.ZERO) -> void:
	var k := PONTOS / LADO
	var o := (Vector2(p.x, p.z) - _canto) * k
	var r := raio * k
	for y in range(maxi(0, floori(o.y - r)), mini(PONTOS, ceili(o.y + r) + 1)):
		for x in range(maxi(0, floori(o.x - r)), mini(PONTOS, ceili(o.x + r) + 1)):
			var d := Vector2(x + 0.5, y + 0.5) - o
			var q := forca * (1.0 - smoothstep(0.30, 1.0, d.length() / r))
			if q > _marcas.get_pixel(x, y).r + 0.004:
				var l := (d.normalized() * 0.6 + rumo).limit_length(1.0)
				_marcas.set_pixel(x, y, Color(q, l.x * 0.5 + 0.5, l.y * 0.5 + 0.5))
				_mudou = true


func _physics_process(_dt: float) -> void:
	_material.set_shader_parameter("bicho", bicho)
	if _mudou and Engine.get_physics_frames() % 2 == 0:
		_mudou = false
		_textura.update(_marcas)
