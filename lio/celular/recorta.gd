## Prepara os modelos para o celular: malhas mais simples, sem vértice sobrando.
## Uso (com placa ou com xvfb-run; sem janela o Godot não devolve as malhas):
##   PECAS=environments/aldeia/aldeia,characters/lio/lio godot --rendering-method gl_compatibility --path lio res://celular/Recorta.tscn
## Grava em celular/gerado/<nome>.scn, que não vai para o git. Quem chama é celular/monta.py.
extends Node

const PASTA := "res://celular/gerado/"
const FAIXAS := [[7.0, 0.09], [22.0, 0.22], [INF, 0.5]]          ## nas regiões: metros até onde se anda, erro da malha
const ERRO := {"casa": 0.012, "velho": 0.012, "tampa": 0.012, "lio": 0.0062, "senhor": 0.002, "caminhante": 0.018, "bruto": 0.018, "forjador": 0.008,
	"mae_breu": 0.004, "menino_breu": 0.004, "lebre": 0.003, "mago_luz": 0.006}         ## nas outras peças
const LISAS := ["casa_paredes", "casa_telhado", "velho_paredes"]

var _antes := 0
var _depois := 0
var _area := []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	for peca: String in OS.get_environment("PECAS").split(","):
		_antes = 0
		_depois = 0
		_faz(peca)
	get_tree().quit()


func _faz(peca: String) -> void:
	var qual := peca.get_file()
	_area.clear()
	if not ERRO.has(qual):
		_area = JSON.parse_string(FileAccess.get_file_as_string("res://assets/%s.json" % peca)).area
		for d: Dictionary in CasasCarvalhal.CASAS.values() if qual == "aldeia" else []:
			_area.append([d.centro[0] + 800.0, -d.centro[1], d.centro[0] + 800.0, -d.centro[1], 3.0])
	var tudo: Node3D = load("res://assets/%s.glb" % peca).instantiate()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("LioPelo") and m.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR:
			m.mesh = _enxuta(Leveza.ralear(m.mesh, 4), 0.0)
			m.mesh.set_meta("ralo", true)
			continue
		m.mesh = _enxuta(m.mesh, _erro(m, qual))
	_grava(tudo, qual)
	print("RECORTE: %s, de %d mil para %d mil vértices" % [qual, _antes / 1000, _depois / 1000])


func _erro(m: MeshInstance3D, qual: String) -> float:
	var n := String(m.name)
	if ERRO.has(qual):
		return 0.0 if n.contains("Pelo") or n.contains("Cabelo") else 0.05 if n in LISAS else ERRO[qual]
	if qual == "arredores" and n == "terreno":         # o jogo lê a altura do chão em cada vértice dela
		return 0.0
	if n.begins_with("arvore") or n.begins_with("planta") or n.begins_with("boneco"):
		return 0.03
	var c := m.transform * m.get_aabb()
	var d := INF
	for a: Array in _area:                  # do meio e das pontas de cada trecho em que se anda até a caixa da peça
		for k: float in [0.0, 0.5, 1.0]:
			var p := Vector3(lerpf(a[0], a[2], k), 0, lerpf(a[1], a[3], k))
			var q := p.clamp(c.position, c.end)
			d = minf(d, Vector2(q.x - p.x, q.z - p.z).length() - a[4])
	for f: Array in FAIXAS:
		if d < f[0]:
			return f[1]
	return 0.5


func _grava(raiz: Node, nome: String) -> void:
	for n in raiz.find_children("*", "", true, false):
		n.owner = raiz
		n.scene_file_path = ""
	raiz.scene_file_path = ""
	var p := PackedScene.new()
	p.pack(raiz)
	var e := ResourceSaver.save(p, PASTA + nome + ".scn", ResourceSaver.FLAG_COMPRESS)
	if e != OK:
		push_error("não gravou " + nome)
	raiz.free()


## A malha na versão simples, só com os vértices que ela ainda usa: os que sobram também seriam guardados e, nos corpos, movidos a cada quadro.
func _enxuta(m: Mesh, erro: float) -> ArrayMesh:
	var simples := Leveza.simplificar(m, erro)
	var nova := ArrayMesh.new()
	nova.resource_name = m.resource_name
	for s in simples.get_surface_count():
		var a := simples.surface_get_arrays(s)
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var total: int = a[Mesh.ARRAY_VERTEX].size()
		var novo := PackedInt32Array()
		novo.resize(total)
		novo.fill(-1)
		var usa := PackedInt32Array()
		for i in ind.size():
			var v := ind[i]
			if novo[v] < 0:
				novo[v] = usa.size()
				usa.append(v)
			ind[i] = novo[v]
		_antes += total
		_depois += usa.size()
		if usa.is_empty():
			continue
		a[Mesh.ARRAY_INDEX] = ind
		for k in Mesh.ARRAY_INDEX:
			if a[k] == null:
				continue
			var de: Variant = a[k]
			var passo: int = de.size() / total
			var para: Variant = de.duplicate()
			para.resize(usa.size() * passo)
			for i in usa.size():
				for j in passo:
					para[i * passo + j] = de[usa[i] * passo + j]
			a[k] = para
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, simples.surface_get_format(s) & (Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES | Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS))
		nova.surface_set_material(nova.get_surface_count() - 1, m.surface_get_material(s))
	return nova
