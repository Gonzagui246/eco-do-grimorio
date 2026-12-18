# Rastro de luz dos golpes: uma meia-lua que varre e some.
class_name Rastro

static var _malhas := {}

static func cortar(dono: Node3D, g: GolpeData, frente: Vector3) -> void:
	if not _malhas.has(g.id):
		_malhas[g.id] = _lua(deg_to_rad(minf(g.arco, 350.0)), g.alcance)
	var mi := MeshInstance3D.new()
	mi.mesh = _malhas[g.id]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true; m.albedo_color = Color.WHITE; m.render_priority = 2
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dono.get_parent().add_child(mi)
	mi.global_position = dono.global_position + Vector3(0, 0.35 if g.mergulho else 1.15, 0)
	mi.rotation = Vector3(0, atan2(-frente.x, -frente.z), 0)
	mi.rotate_object_local(Vector3.FORWARD, g.inclinacao)
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "scale", Vector3.ONE * 1.12, 0.2).from(Vector3.ONE * 0.8)
	tw.tween_property(m, "albedo_color", Color(1, 1, 1, 0.0), 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(mi.queue_free)

static func _lua(arco: float, r: float) -> ArrayMesh:
	var v := PackedVector3Array(); var c := PackedColorArray(); var idx := PackedInt32Array()
	var n := 22
	for i in n + 1:
		var k := float(i) / n
		var a := -arco * 0.5 + arco * k
		var d := Vector3(sin(a), 0, -cos(a))
		var gordo := sin(k * PI)
		v.append(d * r * (1.0 - 0.5 * gordo)); c.append(Color(0.95, 0.88, 1.0, 0.15 * gordo))
		v.append(d * r); c.append(Color(0.62, 0.38, 1.0, minf(1.0, 3.0 * gordo)))
		if i < n:
			var b := i * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_COLOR] = c; arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
