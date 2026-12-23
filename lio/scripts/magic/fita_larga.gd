## Uma fita larga de magia que corre por um caminho, se rasga e some. É a peça com que todos os feitiços são desenhados:
## arcos em volta do corpo, espirais que se abrem, lâminas que voam. Quem cria diz o caminho, a largura e a cor.
class_name FitaLarga
extends MeshInstance3D

const LADOS := 6                        ## faixas na largura: a fita é uma calha, não uma folha
## quente = miolo, meio = corpo, fria = fim, fumo = a sombra por baixo, fio = linhas de ouro por dentro (o dourado que ninguém explica).
const CORES := {
	"maos": {"quente": Color(1.0, 0.80, 0.34), "meio": Color(1.0, 0.36, 0.035), "fria": Color(0.46, 0.045, 0.004), "fumo": Color(0.030, 0.014, 0.006), "fio": 1.0},
	"chama": {"quente": Color(1.0, 0.70, 0.24), "meio": Color(1.0, 0.20, 0.012), "fria": Color(0.36, 0.016, 0.002), "fumo": Color(0.022, 0.010, 0.008), "fio": 0.0},
	"peso": {"quente": Color(0.62, 0.80, 1.0), "meio": Color(0.07, 0.24, 1.0), "fria": Color(0.03, 0.05, 0.36), "fumo": Color(0.006, 0.008, 0.026), "fio": 0.0},
	"travessia": {"quente": Color(0.66, 1.0, 0.93), "meio": Color(0.02, 0.55, 0.55), "fria": Color(0.0, 0.14, 0.22), "fumo": Color(0.004, 0.016, 0.022), "fio": 0.0},
	"voz": {"quente": Color(1.0, 0.93, 0.74), "meio": Color(1.0, 0.56, 0.14), "fria": Color(0.34, 0.15, 0.04), "fumo": Color(0.022, 0.016, 0.010), "fio": 0.25},
	"sombra": {"quente": Color(0.86, 0.62, 1.0), "meio": Color(0.44, 0.10, 0.82), "fria": Color(0.12, 0.01, 0.24), "fumo": Color(0.006, 0.003, 0.010), "fio": 0.0},
	"luz": {"quente": Color(1.0, 0.97, 0.86), "meio": Color(1.0, 0.78, 0.36), "fria": Color(0.46, 0.24, 0.05), "fumo": Color(0.030, 0.022, 0.010), "fio": 0.6},
}

var dura := 0.6                         ## segundos de vida
var espera := 0.0                       ## segundos até começar
var abre := Vector2(1.0, 1.0)           ## tamanho no começo e no fim
var janela := 0.75                      ## quanto do comprimento se vê de cada vez (mais que 1.4 = a fita inteira)
var gira := 0.0                         ## voltas por segundo em torno do próprio eixo vertical
var forca := 1.0
var preso_a: Node3D                     ## acompanha este nó
var solto := false                      ## quem cuida da vida dela é quem criou (feitiços que voam)
var mat := ShaderMaterial.new()
var _t := 0.0
var _base := Transform3D()


## `pts` = o caminho, `fora` = para que lado a fita estufa em cada ponto, `larg` = largura no começo, no meio e no fim.
static func criar(pai: Node, onde: Transform3D, pts: PackedVector3Array, fora: PackedVector3Array, larg: Vector3, cor: String, op := {}) -> FitaLarga:
	var f := FitaLarga.new()
	var metros := 0.0
	for i in pts.size() - 1:
		metros += pts[i].distance_to(pts[i + 1])
	f.mesh = malha(pts, fora, larg)
	f._base = onde
	f.transform = onde
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	f.extra_cull_margin = 3.0
	f.mat.shader = preload("res://shaders/fita_larga.gdshader")
	f.mat.set_shader_parameter("ruido", Caminhante.ruido())
	f.mat.set_shader_parameter("metros", metros)
	f.mat.set_shader_parameter("semente", randf())
	var c: Dictionary = CORES[cor]
	for n: String in ["quente", "meio", "fria", "fumo"]:
		f.mat.set_shader_parameter(n, c[n])
	f.mat.set_shader_parameter("fio", c.fio)
	for o: String in op:
		if o in f:
			f.set(o, op[o])
		else:
			f.mat.set_shader_parameter(o, op[o])
	f.material_override = f.mat
	f.visible = false
	pai.add_child(f)
	f._process(0.0)
	return f


static func malha(pts: PackedVector3Array, fora: PackedVector3Array, larg: Vector3) -> ArrayMesh:
	var n := pts.size()
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in n:
		var k := float(i) / (n - 1)
		var t := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var o := (fora[i] - t * fora[i].dot(t)).normalized()
		var lado := t.cross(o)
		var w := (lerpf(larg.x, larg.y, k * 2.0) if k < 0.5 else lerpf(larg.y, larg.z, k * 2.0 - 1.0)) * 0.5
		for j in LADOS + 1:
			var x := float(j) / LADOS * 2.0 - 1.0
			v.append(pts[i] + lado * x * w + o * (1.0 - x * x) * w * 0.42)
			u.append(Vector2(k, float(j) / LADOS))
			if i < n - 1 and j < LADOS:
				var q := i * (LADOS + 1) + j
				idx.append_array([q, q + 1, q + LADOS + 1, q + 1, q + LADOS + 2, q + LADOS + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _process(dt: float) -> void:
	if solto:
		visible = true
		return
	_t += dt
	var k := (_t - espera) / dura
	visible = k >= 0.0 and k <= 1.0
	if k > 1.0:
		queue_free()
		return
	if k < 0.0:
		return
	var vai := 1.0 - pow(1.0 - k, 2.2)
	var cabeca := lerpf(0.0, 1.0 + janela + 0.1, vai)
	mat.set_shader_parameter("cabeca", 1.25 if janela > 1.4 else cabeca)
	mat.set_shader_parameter("cauda", -0.5 if janela > 1.4 else cabeca - janela - 0.25)
	mat.set_shader_parameter("rasga", smoothstep(0.40, 1.0, k))
	mat.set_shader_parameter("brilho", 2.0 * forca * (1.0 - 0.35 * k))
	var tam := lerpf(abre.x, abre.y, 1.0 - pow(1.0 - k, 2.6))
	var b := _base
	if is_instance_valid(preso_a):
		b.origin = preso_a.get_global_transform_interpolated().origin + _base.origin
	transform = Transform3D(b.basis * Basis(Vector3.UP, TAU * gira * _t) * Basis.from_scale(Vector3.ONE * tam), b.origin)


# ------------------------------------------------------------------ caminhos. Todos devolvem [pontos, para fora]. A frente é +Z.

static func _pontos(n: int) -> int:
	return maxi(10, n / 2) if MateriaisCenario.leve else n


## Arco em volta do eixo Y: ângulos em graus, 0 = frente, + = esquerda. `sobe` = quanto ganha de altura até o fim.
## `deita` = 0 deixa a fita em pé, como parede; 1, deitada, como disco.
static func arco(raio: Vector2, de: float, ate: float, altura := 0.0, sobe := 0.0, tomba := Basis(), deita := 0.45, n := 40) -> Array:
	var p := PackedVector3Array()
	var f := PackedVector3Array()
	n = _pontos(n)
	for i in n:
		var k := float(i) / (n - 1)
		var a := deg_to_rad(lerpf(de, ate, k))
		var d := Vector3(sin(a), 0, cos(a))
		p.append(tomba * (d * lerpf(raio.x, raio.y, k)) + Vector3.UP * (altura + sobe * k))
		f.append((tomba * (d * (1.0 - deita) + Vector3.UP * deita)).normalized())
	return [p, f]


## Espiral que sobe (ou desce) em volta do corpo, abrindo de um raio ao outro. `em_pe` = a fita fica como parede; senão, deitada.
static func espiral(raio: Vector2, alto: Vector2, voltas: float, fase: float, em_pe := true, n := 56) -> Array:
	var p := PackedVector3Array()
	var f := PackedVector3Array()
	n = _pontos(n)
	for i in n:
		var k := float(i) / (n - 1)
		var a := deg_to_rad(fase) + TAU * voltas * k
		var d := Vector3(sin(a), 0, cos(a))
		p.append(d * lerpf(raio.x, raio.y, pow(k, 0.8)) + Vector3.UP * (lerpf(alto.x, alto.y, k) + 0.10 * sin(k * 9.0 + fase)))
		f.append(d if em_pe else (d * 0.4 + Vector3.UP).normalized())
	return [p, f]


## Hélice em volta da linha de `de` até `ate`, abrindo de um raio ao outro.
static func broca(de: Vector3, ate: Vector3, raio: Vector2, voltas: float, fase: float, n := 48) -> Array:
	var p := PackedVector3Array()
	var f := PackedVector3Array()
	n = _pontos(n)
	var t := (ate - de).normalized()
	var x := t.cross(Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(t)
	for i in n:
		var k := float(i) / (n - 1)
		var a := deg_to_rad(fase) + TAU * voltas * k
		var d := x * cos(a) + y * sin(a)
		p.append(de.lerp(ate, k) + d * lerpf(raio.x, raio.y, sin(k * PI * 0.5)))
		f.append(d)
	return [p, f]


## Atalho: cria a fita a partir do que um caminho devolveu.
static func no(pai: Node, onde: Transform3D, c: Array, larg: Vector3, cor: String, op := {}) -> FitaLarga:
	return criar(pai, onde, c[0], c[1], larg, cor, op)
