# Bosque Murmurante — primeiro trecho do Capítulo I, montado por código:
# Cratera da Queda (sul) → Encosta → Riacho e ponte → Clareira das Estelas → Portão de Brumafolha (norte).
# Desvios: Clareira dos Cogumelos-luz (leste) e a Árvore que Cochicha (oeste).
# Coordenadas: X leste, Z sul (+Z = sul), Y altura. Norte = -Z.
extends Node3D

const HALF := 120.0
const N := 241                      # amostras de altura (1 m)
const CHUNK := 40.0
const CRATER := Vector2(0, 98)

var H := PackedFloat32Array()       # alturas 1 m
var DOPEN := PackedFloat32Array()   # distância até área caminhável (negativa dentro)
var DPATH := PackedFloat32Array()
var DSTREAM := PackedFloat32Array()

var paths := [
	{"w": 4.0, "pts": [Vector2(0, 96), Vector2(4, 80), Vector2(12, 66), Vector2(6, 52), Vector2(-6, 40), Vector2(-4, 26), Vector2(8, 14), Vector2(16, 2), Vector2(14, -12), Vector2(6, -26), Vector2(-4, -40), Vector2(-10, -54), Vector2(-6, -70), Vector2(0, -86), Vector2(0, -104)]},
	{"w": 2.6, "pts": [Vector2(8, 14), Vector2(26, 20), Vector2(42, 28)]},
	{"w": 2.6, "pts": [Vector2(-6, 40), Vector2(-22, 36), Vector2(-38, 30)]},
]
var clearings := [
	{"c": CRATER, "r": 15.0, "nome": "Cratera da Queda"},
	{"c": Vector2(-4, -40), "r": 11.0, "nome": "Clareira das Estelas"},
	{"c": Vector2(48, 32), "r": 11.0, "nome": "Clareira dos Cogumelos-luz"},
	{"c": Vector2(-44, 28), "r": 12.0, "nome": "Árvore que Cochicha"},
	{"c": Vector2(0, -102), "r": 18.0, "nome": "Portão de Brumafolha"},
	{"c": Vector2(8, 58), "r": 7.0, "nome": "Encosta das Samambaias"},
]
var stream := [Vector2(-130, -2), Vector2(-80, -8), Vector2(-40, -4), Vector2(-10, -10), Vector2(14, -12), Vector2(40, -20), Vector2(80, -14), Vector2(130, -18)]
const BRIDGE := Vector2(14.6, -11.0)

var noise := FastNoiseLite.new()
var noise2 := FastNoiseLite.new()
var rng := RandomNumberGenerator.new()
var pieces := {}          # nome -> Mesh com materiais toon
var detail_tex: NoiseTexture2D
var splat_img: Image
var map_img: Image        # imagem do mapa para o menu e o minimapa
var interactables := []   # {pos, raio, texto, acao(Callable), ativo}
var estelas := []         # nós das pedras rúnicas
var estela_ordem := [0, 1, 2]
var estela_prog := []
var grass_mats := []
var spawn := Vector3.ZERO
var fragments := []
var cog_nodes := []

func build() -> void:
	rng.seed = 7
	noise.seed = 3; noise.frequency = 0.012; noise.fractal_octaves = 4
	noise2.seed = 9; noise2.frequency = 0.07; noise2.fractal_octaves = 2
	detail_tex = NoiseTexture2D.new()
	var dn := FastNoiseLite.new(); dn.frequency = 0.02; dn.fractal_octaves = 3
	detail_tex.noise = dn; detail_tex.seamless = true; detail_tex.width = 256; detail_tex.height = 256; detail_tex.generate_mipmaps = true
	_compute_fields()
	_make_terrain()
	_make_water()
	_load_pieces()
	_scatter()
	_props()
	_make_map_image()
	spawn = Vector3(2, hget(2, 92) + 0.2, 92)

# ---------------- campos ----------------
func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _poly_dist(p: Vector2, pts: Array) -> float:
	var d := 1e9
	for i in range(pts.size() - 1):
		d = minf(d, _seg_dist(p, pts[i], pts[i + 1]))
	return d

func base_h(z: float) -> float:
	var t := clampf((95.0 - z) / 195.0, 0.0, 1.0)
	return 12.0 * smoothstep(0.0, 1.0, t) + 1.2 * sin(t * 9.0)

func _compute_fields() -> void:
	H.resize(N * N); DOPEN.resize(N * N); DPATH.resize(N * N); DSTREAM.resize(N * N)
	for j in N:
		var z := -HALF + j
		for i in N:
			var x := -HALF + i
			var p := Vector2(x, z)
			var dp := 1e9
			for pa in paths:
				dp = minf(dp, _poly_dist(p, pa.pts) - pa.w * 0.5)
			var dc := 1e9
			for c in clearings:
				dc = minf(dc, p.distance_to(c.c) - c.r)
			var dopen := minf(dp, dc)
			var ds := _poly_dist(p, stream)
			var n1 := noise.get_noise_2d(x, z)
			var n2 := noise2.get_noise_2d(x, z)
			var walk := 1.0 - smoothstep(2.0, 12.0, dopen)
			var hills := smoothstep(5.0, 38.0, dopen) * 15.0 * (0.65 + 0.6 * n1)
			var h := base_h(z) + lerpf(n1 * 3.0 + hills + n2 * 1.4, n1 * 0.9 + n2 * 0.3, walk)
			var dcr := p.distance_to(CRATER)
			h -= 4.5 * pow(1.0 - smoothstep(0.0, 17.0, dcr), 1.5)
			h += 1.8 * exp(-pow((dcr - 17.0) / 4.0, 2.0)) * (1.0 - smoothstep(-2.0, 3.0, dp))
			var k := 1.0 - smoothstep(2.6, 7.5, ds)
			h = lerpf(h, base_h(z) - 2.6 + n2 * 0.3, k)
			var edge := maxf(absf(x), absf(z))
			h += smoothstep(100.0, 119.0, edge) * 22.0
			var idx := j * N + i
			H[idx] = h; DOPEN[idx] = dopen; DPATH[idx] = dp; DSTREAM[idx] = ds

func _idx(x: float, z: float) -> int:
	var i := clampi(int(round(x + HALF)), 0, N - 1)
	var j := clampi(int(round(z + HALF)), 0, N - 1)
	return j * N + i

func hget(x: float, z: float) -> float:
	var fx := clampf(x + HALF, 0.0, N - 1.001)
	var fz := clampf(z + HALF, 0.0, N - 1.001)
	var i := int(fx); var j := int(fz)
	var tx := fx - i; var tz := fz - j
	var a := H[j * N + i]; var b := H[j * N + i + 1]
	var c := H[(j + 1) * N + i]; var d := H[(j + 1) * N + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

func dopen_at(x: float, z: float) -> float:
	return DOPEN[_idx(x, z)]

func area_at(p: Vector3) -> String:
	var q := Vector2(p.x, p.z)
	for c in clearings:
		if q.distance_to(c.c) < c.r + 4.0:
			return c.nome
	if _poly_dist(q, stream) < 10.0:
		return "Riacho Murmurante"
	return "Trilha do Bosque"

# ---------------- terreno ----------------
func _make_terrain() -> void:
	var step := 2
	var n := (N - 1) / step + 1
	var verts := PackedVector3Array(); var norms := PackedVector3Array(); var idx := PackedInt32Array()
	verts.resize(n * n); norms.resize(n * n)
	for j in n:
		for i in n:
			var x := -HALF + i * step; var z := -HALF + j * step
			var y := hget(x, z)
			verts[j * n + i] = Vector3(x, y, z)
			var nx := hget(x - 1, z) - hget(x + 1, z)
			var nz := hget(x, z - 1) - hget(x, z + 1)
			norms[j * n + i] = Vector3(nx, 2.0, nz).normalized()
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts; arr[Mesh.ARRAY_NORMAL] = norms; arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	# splat: R trilha, G mata fechada, B corrupção, A vila
	splat_img = Image.create(N - 1, N - 1, false, Image.FORMAT_RGBA8)
	for j in N - 1:
		for i in N - 1:
			var x := -HALF + i; var z := -HALF + j
			var k := j * N + i
			var pr := 1.0 - smoothstep(-0.6, 1.2, DPATH[k])
			var dcl := 1e9
			for c in clearings:
				dcl = minf(dcl, Vector2(x, z).distance_to(c.c) / c.r)
			pr = maxf(pr, (1.0 - smoothstep(0.35, 0.75, dcl)) * 0.75)
			var crater := Vector2(x, z).distance_to(CRATER)
			var cor := 1.0 - smoothstep(6.0, 20.0, crater)
			var root := 1.0 - smoothstep(3.0, 12.0, Vector2(x, z).distance_to(Vector2(-44, 28)))
			var vil := 1.0 - smoothstep(10.0, 18.0, Vector2(x, z).distance_to(Vector2(0, -102)))
			splat_img.set_pixel(i, j, Color(pr, smoothstep(3.0, 16.0, DOPEN[k]), maxf(cor * 0.85, root * 0.6), vil))
	var tex := ImageTexture.create_from_image(splat_img)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("splat", tex)
	mat.set_shader_parameter("detail", detail_tex)
	mat.set_shader_parameter("world_min", Vector2(-HALF, -HALF))
	mat.set_shader_parameter("world_size", Vector2(N - 1, N - 1))
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.name = "Terreno"
	add_child(mi)
	var body := StaticBody3D.new(); body.name = "TerrenoColisao"
	var shape := HeightMapShape3D.new()
	shape.map_width = N; shape.map_depth = N; shape.map_data = H
	var cs := CollisionShape3D.new(); cs.shape = shape
	body.add_child(cs); add_child(body)

# ---------------- água ----------------
func _make_water() -> void:
	var pts := []
	for i in range(stream.size() - 1):
		var a: Vector2 = stream[i]; var b: Vector2 = stream[i + 1]
		var n := int(a.distance_to(b) / 2.0) + 1
		for k in n:
			pts.append(a.lerp(b, float(k) / n))
	pts.append(stream[-1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dist := 0.0
	var prev_l := Vector3.ZERO; var prev_r := Vector3.ZERO; var prev_d := 0.0
	for i in pts.size():
		var p: Vector2 = pts[i]
		var nx: Vector2 = pts[min(i + 1, pts.size() - 1)] - pts[max(i - 1, 0)]
		var side := Vector2(-nx.y, nx.x).normalized() * 4.2
		var y := base_h(p.y) - 1.55
		var l := Vector3(p.x - side.x, y, p.y - side.y)
		var r := Vector3(p.x + side.x, y, p.y + side.y)
		if i > 0:
			dist += p.distance_to(pts[i - 1])
			for v in [[prev_l, 0.0, prev_d], [r, 1.0, dist], [prev_r, 1.0, prev_d], [prev_l, 0.0, prev_d], [l, 0.0, dist], [r, 1.0, dist]]:
				st.set_uv(Vector2(v[1], v[2] / 8.0)); st.set_normal(Vector3.UP); st.add_vertex(v[0])
		prev_l = l; prev_r = r; prev_d = dist
	var mesh := st.commit()
	var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/water.gdshader")
	mat.set_shader_parameter("detail", detail_tex)
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.name = "Riacho"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------- peças do Blender ----------------
func _load_pieces() -> void:
	var sc: Node = load("res://assets/models/bosque.glb").instantiate()
	for mi in Game._meshes(sc):
		var nm: String = mi.name
		if not nm.begins_with("P_"):
			continue
		var mesh: Mesh = mi.mesh.duplicate()
		var tree := nm.contains("Carvalho") or nm.contains("Betula") or nm.contains("Pinheiro") or nm.contains("Anciao")
		var ow := 0.0
		if Game.quality >= 1:
			ow = (0.045 if Game.quality >= 2 else 0.0) if tree else 0.02
		if nm.contains("Grama") or nm.contains("Flor") or nm.contains("Samambaia"):
			ow = 0.0
		for i in mesh.get_surface_count():
			var src := mesh.surface_get_material(i)
			if src and src.resource_name.begins_with("Grama") and nm.begins_with("P_Grama"):
				var g := ShaderMaterial.new(); g.shader = preload("res://shaders/grass.gdshader")
				grass_mats.append(g)
				mesh.surface_set_material(i, g)
			else:
				mesh.surface_set_material(i, Game.toon_from(src, ow))
		pieces[nm.substr(2)] = mesh
	sc.queue_free()

# ---------------- espalhar vegetação ----------------
var _batches := {}   # "peca|cx|cz" -> {peca, xf:[], cor:[]}

func _put(peca: String, pos: Vector3, rot: float, s: float, col := Color.WHITE, tilt := 0.0) -> void:
	var b := Basis(Vector3.UP, rot)
	if tilt != 0.0:
		b = Basis(Vector3(cos(rot), 0, sin(rot)), tilt) * b
	b = b.scaled(Vector3(s, s, s))
	var ck := CHUNK * (0.5 if peca.begins_with("Grama") or peca.begins_with("Flor") else 1.0)
	var key := "%s|%d|%d" % [peca, int(floor(pos.x / ck)), int(floor(pos.z / ck))]
	if not _batches.has(key):
		_batches[key] = {"peca": peca, "xf": [], "cor": []}
	_batches[key].xf.append(Transform3D(b, pos))
	_batches[key].cor.append(col)

func _tree_collider(pos: Vector3, r: float) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new()
	cy.radius = r; cy.height = 4.0; cs.shape = cy
	sb.add_child(cs); sb.position = pos + Vector3(0, 2, 0)
	add_child(sb)

func _scatter() -> void:
	var dens: float = [0.55, 0.8, 1.0][Game.quality]
	# árvores
	var g := 6.5
	var x := -HALF + 3.0
	while x < HALF - 3.0:
		var z := -HALF + 3.0
		while z < HALF - 3.0:
			var px := x + rng.randf_range(-2.6, 2.6); var pz := z + rng.randf_range(-2.6, 2.6)
			var d := dopen_at(px, pz)
			var ds := DSTREAM[_idx(px, pz)]
			if d > 2.5 and ds > 6.0 and rng.randf() < smoothstep(2.5, 9.0, d) * 0.92:
				var y := hget(px, pz) - 0.15
				var n := noise.get_noise_2d(px * 1.7, pz * 1.7)
				var sp := "Carvalho"
				var hh := y - base_h(pz)
				if hh > 7.0 or n > 0.3:
					sp = "Pinheiro" if rng.randf() < 0.6 else "Pinheiro2"
				elif n < -0.25:
					sp = "Betula" if rng.randf() < 0.5 else "Betula2"
				elif rng.randf() < 0.45:
					sp = "Carvalho2"
				elif rng.randf() < 0.07:
					sp = "CarvalhoRosa"
				var s := rng.randf_range(0.85, 1.35)
				if d < 6.0:
					s *= 0.9
				_put(sp, Vector3(px, y, pz), rng.randf() * TAU, s)
				if d < 16.0:
					_tree_collider(Vector3(px, y, pz), 0.45 * s)
			z += g
		x += g
	# arbustos, samambaias, pedras, flores, troncos na beira do caminho
	g = 2.6
	x = -HALF + 1.0
	while x < HALF - 1.0:
		var z := -HALF + 1.0
		while z < HALF - 1.0:
			var px := x + rng.randf_range(-1.2, 1.2); var pz := z + rng.randf_range(-1.2, 1.2)
			var d := dopen_at(px, pz)
			var ds := DSTREAM[_idx(px, pz)]
			var y := hget(px, pz)
			var r := rng.randf()
			if d > 0.6 and d < 14.0 and ds > 4.0:
				if r < 0.13 * dens:
					var kinds := ["Arbusto", "Arbusto", "ArbustoFlor", "ArbustoBaga"]
					_put(kinds[rng.randi() % 4], Vector3(px, y - 0.1, pz), rng.randf() * TAU, rng.randf_range(0.7, 1.4))
				elif r < 0.25 * dens:
					_put("Samambaia", Vector3(px, y - 0.05, pz), rng.randf() * TAU, rng.randf_range(0.8, 1.4))
				elif r < 0.29:
					var pk := "Pedra" if rng.randf() < 0.7 else "Seixo"
					_put(pk, Vector3(px, y - 0.2, pz), rng.randf() * TAU, rng.randf_range(0.5, 1.2))
					if d < 10.0 and pk == "Pedra":
						_tree_collider(Vector3(px, y - 1.5, pz), 0.7)
			elif d > -1.0 and d < 0.6 and r < 0.07 * dens:
				var fl := ["FlorRosa", "FlorAmarela", "FlorAzul"]
				_put(fl[rng.randi() % 3], Vector3(px, y, pz), rng.randf() * TAU, rng.randf_range(0.8, 1.2))
			elif ds < 6.5 and ds > 3.5 and r < 0.25:
				_put("Seixo", Vector3(px, y - 0.1, pz), rng.randf() * TAU, rng.randf_range(0.6, 1.4))
			z += g
		x += g
	# pedras grandes formando paredões
	for i in 90:
		var px := rng.randf_range(-HALF + 5, HALF - 5); var pz := rng.randf_range(-HALF + 5, HALF - 5)
		var d := dopen_at(px, pz)
		if d > 4.0 and d < 22.0:
			_put("Pedra2" if rng.randf() < 0.6 else "PedraAlta", Vector3(px, hget(px, pz) - 0.6, pz), rng.randf() * TAU, rng.randf_range(0.8, 1.8))
			if d < 14.0:
				_tree_collider(Vector3(px, hget(px, pz) - 1.0, pz), 1.6)
	# grama: densa perto do caminho, some longe (shader encolhe com a distância)
	g = float([1.15, 0.9, 0.75][Game.quality])
	x = -HALF + 1.0
	while x < HALF - 1.0:
		var z := -HALF + 1.0
		while z < HALF - 1.0:
			var px := x + rng.randf_range(-g * 0.5, g * 0.5); var pz := z + rng.randf_range(-g * 0.5, g * 0.5)
			var k := _idx(px, pz)
			var d := DOPEN[k]
			var dpth := DPATH[k]
			if d < 9.0 and dpth > 0.3 and DSTREAM[k] > 3.2 and Vector2(px, pz).distance_to(CRATER) > 9.0:
				var nn := noise2.get_noise_2d(px * 2.0, pz * 2.0)
				if nn > -0.35:
					var c := Color(1, 1, 1).lerp(Color(0.8, 0.95, 0.65), rng.randf())
					if Vector2(px, pz).distance_to(CRATER) < 22.0:
						c = c.lerp(Color(0.85, 0.6, 1.0), 0.6)
					_put("GramaAlta" if nn > 0.35 else "Grama", Vector3(px, hget(px, pz), pz), rng.randf() * TAU, rng.randf_range(0.8, 1.3), c, rng.randf_range(-0.2, 0.2))
			z += g
		x += g
	# monta os MultiMesh por pedaço do mapa (o Godot corta o que está fora da câmera e longe)
	for key in _batches:
		var bt: Dictionary = _batches[key]
		var peca: String = bt.peca
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = peca.begins_with("Grama")
		mm.mesh = pieces[peca]
		mm.instance_count = bt.xf.size()
		for i in bt.xf.size():
			mm.set_instance_transform(i, bt.xf[i])
			if mm.use_colors:
				mm.set_instance_color(i, bt.cor[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		var small := peca.begins_with("Grama") or peca.begins_with("Flor") or peca == "Samambaia" or peca == "Seixo"
		var tree := peca.contains("Carvalho") or peca.contains("Pinheiro") or peca.contains("Betula")
		mmi.visibility_range_end = (34.0 if small else (95.0 if tree else 60.0)) * (1.0 if Game.quality >= 2 else 0.85)
		mmi.visibility_range_end_margin = 6.0
		if small or (Game.quality == 0 and not tree):
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	_batches.clear()

# ---------------- cenário da história ----------------
func _single(peca: String, pos: Vector3, rot := 0.0, s := 1.0, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = pieces[peca]
	mi.position = pos; mi.rotation.y = rot; mi.scale = Vector3.ONE * s
	add_child(mi)
	if collide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new(); cs.shape = pieces[peca].create_trimesh_shape()
		sb.add_child(cs); mi.add_child(sb)
	return mi

func _gp(x: float, z: float, dy := 0.0) -> Vector3:
	return Vector3(x, hget(x, z) + dy, z)

func _props() -> void:
	# --- Cratera: cristais roxos, raízes corrompidas, brilho ---
	for i in 9:
		var a := i * TAU / 9.0 + 0.3
		var r := 9.0 + rng.randf_range(-2, 3)
		var p := _gp(CRATER.x + cos(a) * r, CRATER.y + sin(a) * r, -0.2)
		_single("CristaisRoxos", p, rng.randf() * TAU, rng.randf_range(0.8, 1.7))
	for i in 3:
		var a := i * TAU / 3.0 + 1.0
		_single("RaizRoxa", _gp(CRATER.x + cos(a) * 12, CRATER.y + sin(a) * 12, -0.3), a, 1.2)
	_light(_gp(CRATER.x, CRATER.y, 2.5), Color(0.8, 0.55, 1.0), 0.7, 12.0, true)
	_particles(_gp(CRATER.x, CRATER.y, 1.0), Vector3(12, 2, 12), Color(0.85, 0.5, 1.0), 40)
	# o cajado partido de Lio, cravado no centro
	var frag := _single("Fragmento", _gp(CRATER.x - 2.5, CRATER.y - 1.0, -0.1), 0.4, 1.4)
	frag.rotation = Vector3(0.35, 0.4, 0.2)
	# --- Encosta: troncos, samambaias, pedra com musgo ---
	_single("Tronco", _gp(14, 70, 0.0), 1.2, 1.0, true)
	_single("Tronco", _gp(-8, 34, 0.0), 2.7, 0.9, true)
	_single("CogumelosVermelhos", _gp(13, 72), 0.0, 1.2)
	_single("Lampiao", _gp(9, 20), 2.0, 1.0)
	_light(_gp(9.6, 20, 2.6), Color(1, 0.75, 0.4), 1.6, 9.0)
	# --- Riacho: ponte ---
	var bp := Vector3(BRIDGE.x, base_h(BRIDGE.y) + 0.05, BRIDGE.y)
	var dir := Vector2(16, 2) - Vector2(14, -12)
	_single("Ponte", bp, atan2(dir.x, dir.y), 1.0, true)
	# --- Clareira das Estelas: 3 pedras rúnicas + charada ---
	var ec := Vector2(-4, -40)
	var spots := [[Vector2(8, 0), "leste"], [Vector2(0, 8), "sul"], [Vector2(-9, -1), "oeste"]]
	for i in 3:
		var off: Vector2 = spots[i][0]
		var p := _gp(ec.x + off.x, ec.y + off.y, -0.1)
		var mi := _single("Estela", p, atan2(-off.x, -off.y), 1.0, true)
		var lt := OmniLight3D.new(); lt.light_color = Color(0.5, 0.9, 1.0); lt.light_energy = 0.0; lt.omni_range = 7.0; lt.position = Vector3(0, 2, 0); lt.visible = false
		mi.add_child(lt)
		mi.set_meta("estela", i)
		estelas.append(mi)
		for c in mi.get_children():
			if c is StaticBody3D:
				c.set_meta("estela", i)
	_single("Carvalho2", _gp(ec.x - 14, ec.y - 3, -0.2), 0.5, 1.5)
	_single("PedraAlta", _gp(ec.x + 1, ec.y - 6, -0.3), 0.2, 0.55, true)
	interactables.append({"pos": _gp(ec.x + 1, ec.y - 6, 1.0), "raio": 2.8, "texto": "Ler a inscrição", "acao": Callable(self, "_ler_charada"), "ativo": true})
	# --- Clareira dos Cogumelos-luz ---
	var cc := Vector2(48, 32)
	for i in 7:
		var a := i * TAU / 7.0 + 0.2
		var r := rng.randf_range(2.5, 8.0)
		var p := _gp(cc.x + cos(a) * r, cc.y + sin(a) * r)
		var m := _single("CogumelosLuz", p, rng.randf() * TAU, rng.randf_range(1.0, 1.8))
		cog_nodes.append(m)
		interactables.append({"pos": p + Vector3(0, 0.5, 0), "raio": 2.2, "texto": "Colher cogumelo-luz", "acao": Callable(self, "_colher").bind(m), "ativo": true})
	_light(_gp(cc.x, cc.y, 3.0), Color(0.4, 0.9, 1.0), 2.0, 14.0)
	_particles(_gp(cc.x, cc.y, 1.5), Vector3(10, 2.5, 10), Color(0.6, 1.0, 1.0), 50)
	_single("Tronco", _gp(cc.x + 5, cc.y - 6), 0.4, 1.1, true)
	# --- Árvore que Cochicha (o ancião doente, raízes roxas) ---
	var ac := Vector2(-48, 26)
	_single("Anciao", _gp(ac.x, ac.y, -0.3), 0.8, 1.5, false)
	_tree_collider(_gp(ac.x, ac.y, -0.3), 1.8)
	for i in 3:
		var a := i * 2.1
		_single("RaizRoxa", _gp(ac.x + cos(a) * 6, ac.y + sin(a) * 6, -0.4), a, 1.0)
	_particles(_gp(ac.x, ac.y, 4.0), Vector3(9, 4, 9), Color(1.0, 0.9, 0.5), 30)
	# --- Portão de Brumafolha ---
	var vc := Vector2(0, -102)
	for s in [-1, 1]:
		for k in 3:
			_single("Cerca", _gp(vc.x + s * (6 + k * 3.2), vc.y + 12), 0.0, 1.0, true)
		_single("Lampiao", _gp(vc.x + s * 3.5, vc.y + 12), PI if s > 0 else 0.0)
		_light(_gp(vc.x + s * 3.5 + (-0.6 if s > 0 else 0.6), vc.y + 12, 2.6), Color(1, 0.75, 0.4), 1.8, 10.0)
	_single("Casa", _gp(-11, -104, -0.1), 0.3, 1.0, true)
	_single("Casa2", _gp(12, -100, -0.1), -0.5, 1.0, true)
	_single("Casa", _gp(2, -116, -0.1), 3.1, 1.1, true)
	_single("Fogueira", _gp(0, -100), 0.0, 1.0)
	_light(_gp(0, -100, 1.2), Color(1.0, 0.6, 0.25), 3.0, 12.0, true)
	_fire(_gp(0, -100, 0.2))
	# vagalumes pela trilha
	for p in [Vector2(6, 52), Vector2(-4, 26), Vector2(14, -2), Vector2(-10, -54)]:
		_particles(_gp(p.x, p.y, 1.5), Vector3(8, 2, 8), Color(1.0, 0.95, 0.5), 18)
	# feixes de luz nas clareiras
	for c in clearings:
		if Game.quality < 2:
			break
		for k in 2:
			var p := _gp(c.c.x + rng.randf_range(-c.r * 0.5, c.r * 0.5), c.c.y + rng.randf_range(-c.r * 0.5, c.r * 0.5), 6.0)
			_shaft(p)

func _light(p: Vector3, c: Color, e: float, r: float, essential := false) -> OmniLight3D:
	if Game.quality < 2 and not essential:
		var g := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(r * 0.14, r * 0.14); q.material = _glow_mat(c, e * 0.5)
		g.mesh = q; g.position = p; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(g)
		return null
	var l := OmniLight3D.new(); l.position = p; l.light_color = c; l.light_energy = e; l.omni_range = r
	l.shadow_enabled = false
	add_child(l)
	return l

func _glow_mat(c: Color, e := 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var gt := GradientTexture2D.new(); gt.fill = GradientTexture2D.FILL_RADIAL; gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1, 0.5)
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gt.gradient = gr
	m.albedo_texture = gt
	return m

func _particles(p: Vector3, box: Vector3, c: Color, n: int) -> void:
	var pt := CPUParticles3D.new()
	pt.position = p; pt.amount = n; pt.lifetime = 4.0; pt.preprocess = 4.0
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; pt.emission_box_extents = box
	pt.direction = Vector3.UP; pt.spread = 180; pt.gravity = Vector3(0, 0.05, 0)
	pt.initial_velocity_min = 0.1; pt.initial_velocity_max = 0.4
	var q := QuadMesh.new(); q.size = Vector2(0.18, 0.18); q.material = _glow_mat(c, 4.0)
	pt.mesh = q
	var cr := Curve.new(); cr.add_point(Vector2(0, 0)); cr.add_point(Vector2(0.2, 1)); cr.add_point(Vector2(0.8, 1)); cr.add_point(Vector2(1, 0))
	pt.scale_amount_curve = cr
	add_child(pt)

func _fire(p: Vector3) -> void:
	var pt := CPUParticles3D.new()
	pt.position = p; pt.amount = 26; pt.lifetime = 0.9
	pt.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; pt.emission_sphere_radius = 0.35
	pt.direction = Vector3.UP; pt.spread = 12; pt.gravity = Vector3(0, 2.5, 0)
	pt.initial_velocity_min = 0.6; pt.initial_velocity_max = 1.4
	var q := QuadMesh.new(); q.size = Vector2(0.55, 0.55); q.material = _glow_mat(Color(1.0, 0.55, 0.15), 5.0)
	pt.mesh = q
	var cr := Curve.new(); cr.add_point(Vector2(0, 0.6)); cr.add_point(Vector2(0.3, 1)); cr.add_point(Vector2(1, 0))
	pt.scale_amount_curve = cr
	var gr := Gradient.new(); gr.set_color(0, Color(1, 0.9, 0.5)); gr.set_color(1, Color(1, 0.25, 0.05))
	pt.color_ramp = gr
	add_child(pt)

func _shaft(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(3.0, 16.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	var gt := GradientTexture2D.new(); gt.fill_from = Vector2(0.5, 0); gt.fill_to = Vector2(0.5, 1)
	var gr := Gradient.new(); gr.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	gr.colors = PackedColorArray([Color(1, 0.95, 0.7, 0.0), Color(1, 0.92, 0.65, 0.07), Color(1, 0.9, 0.6, 0.0)])
	gt.gradient = gr
	m.albedo_texture = gt
	m.albedo_color = Color(1, 1, 1, 1)
	q.material = m; mi.mesh = q
	mi.position = p; mi.rotation.z = 0.35
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ---------------- interações e enigma ----------------
signal say(text: String)

func _ler_charada() -> void:
	say.emit("«Acenda-nos com fogo, na ordem do dia: primeiro quem vê o sol nascer, depois quem escuta a água correr, e por último quem dorme na sombra.»")
	var q := Game.quest("estelas")
	q.desc = "Acenda as estelas com Faísca: a do sol nascente (leste), a que escuta a água (sul) e a da sombra (oeste)."
	Game.quest_changed.emit()

func estela_hit(i: int) -> void:
	if Game.quest("estelas").feito:
		return
	var ordem := [0, 1, 2]
	if estela_prog.has(i):
		return
	var mi: MeshInstance3D = estelas[i]
	var lt: OmniLight3D = mi.get_child(0)
	if ordem[estela_prog.size()] == i:
		estela_prog.append(i)
		lt.visible = true
		var tw := create_tween(); tw.tween_property(lt, "light_energy", 2.2, 0.5)
		if estela_prog.size() == 3:
			Game.complete("estelas")
			Game.orbs += 8
			Game.add_item("pagina")
			say.emit("As três pedras cantam juntas. Uma Página Solta se desprende do musgo e vem até o grimório.")
	else:
		for k in estela_prog:
			var l2: OmniLight3D = estelas[k].get_child(0)
			create_tween().tween_property(l2, "light_energy", 0.0, 0.4)
		estela_prog.clear()
		Game.damage(3)
		say.emit("As pedras se apagam com um chiado. A ordem está errada.")

func _colher(m: Node3D) -> void:
	for it in interactables:
		if it.acao.get_bound_arguments().size() > 0 and it.acao.get_bound_arguments()[0] == m:
			it.ativo = false
	var tw := create_tween(); tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.4)
	Game.add_item("cogumelo_luz")

# ---------------- mapa ----------------
func _make_map_image() -> void:
	var S := 240
	map_img = Image.create(S, S, false, Image.FORMAT_RGBA8)
	for j in S:
		for i in S:
			var x := -HALF + i; var z := -HALF + j
			var k := j * N + i
			var h := H[k]
			var c := Color(0.42, 0.62, 0.3).lerp(Color(0.2, 0.36, 0.2), smoothstep(2.0, 16.0, DOPEN[k]))
			c = c.lerp(Color(0.82, 0.68, 0.45), 1.0 - smoothstep(-0.5, 1.0, DPATH[k]))
			if DSTREAM[k] < 3.8:
				c = Color(0.3, 0.65, 0.85)
			var sh := (hget(x - 1, z - 1) - h) * 0.12
			c = c.lightened(clampf(-sh, 0, 0.3)).darkened(clampf(sh, 0, 0.35))
			var cor := splat_img.get_pixel(min(i, S - 1), min(j, S - 1)).b
			c = c.lerp(Color(0.5, 0.25, 0.6), cor * 0.6)
			map_img.set_pixel(i, j, c)
