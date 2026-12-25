## Prepara a praça do Carvalhal para o celular: só os pedaços do mapa em volta dela, com malhas simples e sem vértice sobrando.
## Uso (com placa ou com xvfb-run; sem janela o Godot não devolve as malhas):
##   godot --rendering-method gl_compatibility --path lio res://celular/Recorta.tscn
## Grava em celular/gerado/, que não vai para o git. Quem chama é celular/monta.py.
extends Node

const PASTA := "res://celular/gerado/"
const MEIO := Vector3(800, 0, -80)
const PERTO := 19.0                     ## até aqui a malha é a do modo leve
const LONGE := 42.0                     ## daqui em diante nada é levado
const FORA := ["movel_portao", "movel_corda"]      ## a grade já está na forja, e a corda também

var _antes := 0
var _depois := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(PASTA)
	var tudo: Node3D = load("res://assets/environments/aldeia/aldeia.glb").instantiate()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		var d := _distancia(m.transform * m.get_aabb())
		if (d > LONGE or m.name in FORA) and not m.name.begins_with("movel_raizes"):       # as raízes o mapa procura pelo nome
			m.free()
			continue
		m.mesh = _enxuta(m.mesh, 0.09 if d < PERTO else 0.32)
	_grava(tudo, "aldeia")
	tudo = load("res://assets/environments/arredores/arredores.glb").instantiate()
	for m: MeshInstance3D in tudo.find_children("*", "MeshInstance3D", true, false):
		if not m.name.begins_with("arvore"):
			m.free()
			continue
		m.mesh = _enxuta(m.mesh, 0.03)
	_grava(tudo, "moldes")
	print("RECORTE: de %d mil para %d mil vértices" % [_antes / 1000, _depois / 1000])
	get_tree().quit()


func _distancia(c: AABB) -> float:
	var q := MEIO.clamp(c.position, c.end)
	return Vector2(q.x - MEIO.x, q.z - MEIO.z).length()


func _grava(raiz: Node, nome: String) -> void:
	for n in raiz.find_children("*", "", true, false):
		n.owner = raiz
		n.scene_file_path = ""
	raiz.scene_file_path = ""
	var p := PackedScene.new()
	p.pack(raiz)
	print(nome, " ", error_string(ResourceSaver.save(p, PASTA + nome + ".scn", ResourceSaver.FLAG_COMPRESS)))
	raiz.free()


## A malha na versão simples, só com os vértices que ela ainda usa.
func _enxuta(m: Mesh, erro: float) -> ArrayMesh:
	var simples := Leveza.simplificar(m, erro)
	var nova := ArrayMesh.new()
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
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, simples.surface_get_format(s) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		nova.surface_set_material(nova.get_surface_count() - 1, m.surface_get_material(s))
	return nova
