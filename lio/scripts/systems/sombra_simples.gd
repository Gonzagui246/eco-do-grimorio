## Mancha escura no chão, no lugar da sombra de verdade, para o personagem não parecer flutuar no modo leve.
class_name SombraSimples
extends MeshInstance3D

var dono: Node3D


static func para(quem: Node3D, raio: float) -> void:
	var s := SombraSimples.new()
	s.dono = quem
	var q := QuadMesh.new()
	q.size = Vector2.ONE * raio * 2.0
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Efeitos.bolinha()
	m.albedo_color = Color(0, 0, 0, 0.62)
	m.disable_fog = true
	q.material = m
	s.mesh = q
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.top_level = true
	s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	quem.add_child(s)


func _physics_process(_dt: float) -> void:
	var p := dono.get_global_transform_interpolated().origin
	var r := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 1.2, 1)
	var c := get_world_3d().direct_space_state.intersect_ray(r)
	visible = not c.is_empty() and dono.is_visible_in_tree()
	if visible:
		var n: Vector3 = c.normal
		global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)), Vector3(p.x, c.position.y, p.z) + n * 0.02)
