# Lio, o mago: movimento em terceira pessoa, câmera orbital, golpe de cajado em combo, feitiços e esquiva.
extends CharacterBody3D

const RUN := 6.2
const WALK := 2.4
const GRAV := 22.0
const SENS := 0.0028

var world: Node3D
var holder: Node3D
var model: Node3D
var anim: AnimationPlayer
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var staff_tip: Node3D
var staff_light: OmniLight3D

var yaw := PI
var pitch := -0.32
var dist := 6.5
var state := "move"
var state_t := 0.0
var combo := 0
var combo_t := 0.0
var hit_done := false
var cast_done := false
var invuln := 0.0
var dodge_dir := Vector3.ZERO
var shake := 0.0
var cur_anim := ""
var locked := false   # cutscene / menu

func _ready() -> void:
	add_to_group("jogador")
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.42; cap.height = 1.9
	cs.shape = cap; cs.position.y = 0.95
	add_child(cs)
	holder = Node3D.new(); add_child(holder)
	model = load("res://assets/models/mago.glb").instantiate()
	model.scale = Vector3.ONE * 0.8
	model.rotation.y = PI
	holder.add_child(model)
	Game.toonify(model, 0.011)
	anim = _find(model, "AnimationPlayer")
	for a in ["idle", "walk", "run"]:
		if anim.has_animation(a):
			anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	anim.animation_finished.connect(_on_anim_done)
	_play("idle")
	var sk: Skeleton3D = _find(model, "Skeleton3D")
	if sk and sk.find_bone("orb") >= 0:
		var ba := BoneAttachment3D.new(); ba.bone_name = "orb"
		sk.add_child(ba)
		staff_tip = ba
		staff_light = OmniLight3D.new(); staff_light.light_color = Color(1.0, 0.85, 0.5); staff_light.light_energy = 0.9; staff_light.omni_range = 3.0; staff_light.visible = Game.quality >= 2
		ba.add_child(staff_light)
	# câmera
	pivot = Node3D.new(); pivot.top_level = true
	add_child(pivot)
	arm = SpringArm3D.new(); arm.spring_length = dist; arm.collision_mask = 1; arm.margin = 0.3
	var sph := SphereShape3D.new(); sph.radius = 0.25; arm.shape = sph
	pivot.add_child(arm)
	cam = Camera3D.new(); cam.fov = 62; cam.far = 400; cam.current = true
	arm.add_child(cam)
	arm.add_excluded_object(get_rid())
	pivot.global_position = global_position + Vector3(0, 1.8, 0)
	Game.player = self

func _find(n: Node, cls: String) -> Node:
	if n.get_class() == cls:
		return n
	for c in n.get_children():
		var r := _find(c, cls)
		if r:
			return r
	return null

func _play(a: String, blend := 0.15, speed := 1.0) -> void:
	if cur_anim == a and anim.is_playing():
		return
	cur_anim = a
	anim.play(a, blend, speed)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not locked:
		yaw -= e.relative.x * SENS
		pitch = clampf(pitch - e.relative.y * SENS, -1.2, 0.45)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(3.0, dist - 0.5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(11.0, dist + 0.5)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused and not Game.shot_mode:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
	for i in 4:
		if e.is_action_pressed("feitico_%d" % (i + 1)):
			var id: String = Game.spells.keys()[i]
			if Game.spells[id].aprendido:
				Game.current_spell = id
				Game.stats_changed.emit()
			else:
				Game.toast.emit("%s ainda não foi aprendido" % Game.spells[id].nome)

func _physics_process(dt: float) -> void:
	state_t += dt
	invuln = maxf(0.0, invuln - dt)
	combo_t = maxf(0.0, combo_t - dt)
	if combo_t <= 0.0:
		combo = 0
	var input := Vector2.ZERO
	if not locked:
		input = Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	var cb := Basis(Vector3.UP, yaw)
	var dir := cb * Vector3(input.x, 0, input.y)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var hv := Vector3(velocity.x, 0, velocity.z)
	match state:
		"move":
			var sp := WALK if Input.is_action_pressed("andar") else RUN
			hv = hv.lerp(dir * sp, minf(1.0, dt * 10.0))
			if dir.length() > 0.1:
				_face(dir, dt * 12.0)
				_play("walk" if sp == WALK or dir.length() < 0.5 else "run", 0.18, 1.0 if sp == WALK else 1.05)
			else:
				_play("idle", 0.25)
			if not locked:
				if Input.is_action_just_pressed("golpe") and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
					_start_attack()
				elif Input.is_action_just_pressed("conjurar"):
					_start_cast()
				elif Input.is_action_just_pressed("esquiva"):
					_start_dodge(dir)
		"attack":
			hv = hv.lerp(_fwd() * (2.5 if state_t < 0.2 else 0.0), minf(1.0, dt * 12.0))
			if state_t > 0.17 and not hit_done:
				hit_done = true
				_melee()
			if state_t > 0.3 and Input.is_action_just_pressed("golpe") and combo < 3:
				_start_attack()
			elif state_t > 0.3 and Input.is_action_just_pressed("esquiva"):
				_start_dodge(dir)
			elif state_t > 0.55:
				state = "move"
		"cast":
			hv = hv.lerp(Vector3.ZERO, minf(1.0, dt * 10.0))
			if state_t > 0.22 and not cast_done:
				cast_done = true
				_shoot()
			if state_t > 0.5:
				state = "move"
		"dodge":
			var k := 1.0 - smoothstep(0.15, 0.42, state_t)
			hv = dodge_dir * (13.0 * k + 1.5)
			if state_t > 0.45:
				state = "move"
		"hit":
			hv = hv.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
			if state_t > 0.35:
				state = "move"
		"dead":
			hv = Vector3.ZERO
			if state_t > 3.0:
				_respawn()
	velocity.x = hv.x; velocity.z = hv.z
	if is_on_floor():
		velocity.y = -1.0
	else:
		velocity.y -= GRAV * dt
	move_and_slide()
	if global_position.y < -30.0:
		_respawn()
	if staff_light:
		staff_light.light_energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.004)

func _process(dt: float) -> void:
	var target := global_position + Vector3(0, 1.75, 0)
	pivot.global_position = pivot.global_position.lerp(target, minf(1.0, dt * 12.0))
	pivot.rotation = Vector3(pitch, yaw, 0)
	arm.spring_length = lerpf(arm.spring_length, dist, minf(1.0, dt * 6.0))
	shake = maxf(0.0, shake - dt * 2.5)
	cam.h_offset = randf_range(-1, 1) * shake * 0.25
	cam.v_offset = randf_range(-1, 1) * shake * 0.25 + 0.35

func _fwd() -> Vector3:
	return -holder.global_basis.z

func _face(d: Vector3, k: float) -> void:
	var a := atan2(-d.x, -d.z)
	holder.rotation.y = lerp_angle(holder.rotation.y, a, minf(1.0, k))

func _cam_dir() -> Vector3:
	var d := -cam.global_basis.z
	d.y = 0
	return d.normalized()

# ---------------- ações ----------------
func _start_attack() -> void:
	state = "attack"; state_t = 0.0; hit_done = false
	combo += 1; combo_t = 0.9
	var t := _nearest_enemy(6.0, 0.0)
	_face((t.global_position - global_position) if t else _cam_dir(), 1.0)
	cur_anim = ""
	_play("attack", 0.08, 1.35 + combo * 0.1)

func _melee() -> void:
	var lvl: int = Game.skills.golpe.nivel
	var dmg := 6.0 + lvl * 2.0 + (6.0 if combo == 3 else 0.0)
	var hit := false
	for e in get_tree().get_nodes_in_group("inimigo"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0
		if to.length() < 2.7 and _fwd().dot(to.normalized()) > 0.25:
			e.hurt(dmg, global_position, 6.0 if combo == 3 else 3.0)
			hit = true
	if hit:
		Game.add_mana(1.0)
		shake = 0.35
		get_parent().hitstop(0.06)

func _start_cast() -> void:
	var s: Dictionary = Game.spells[Game.current_spell]
	if not Game.use_mana(s.custo):
		return
	state = "cast"; state_t = 0.0; cast_done = false
	var t := _nearest_enemy(26.0, 0.55)
	_face((t.global_position - global_position) if t else _cam_dir(), 1.0)
	cur_anim = ""
	_play("cast", 0.08, 1.3)

func _shoot() -> void:
	var s: Dictionary = Game.spells[Game.current_spell]
	var from := staff_tip.global_position if staff_tip else global_position + Vector3(0, 2, 0)
	var t := _nearest_enemy(26.0, 0.55)
	var d: Vector3
	if t:
		d = (t.global_position + Vector3(0, 0.6, 0) - from).normalized()
	else:
		d = -cam.global_basis.z
		d.y = clampf(d.y + 0.08, -0.3, 0.3)
		d = d.normalized()
	var sp := preload("res://scripts/spell.gd").new()
	sp.setup(from, d, s.cor, s.dano, world)
	get_parent().add_child(sp)
	shake = 0.12

func _start_dodge(dir: Vector3) -> void:
	state = "dodge"; state_t = 0.0
	dodge_dir = dir.normalized() if dir.length() > 0.1 else _fwd()
	_face(dodge_dir, 1.0)
	invuln = 0.4
	cur_anim = ""
	_play("dodge", 0.05, 1.4)

func _nearest_enemy(maxd: float, min_dot: float) -> Node3D:
	var best: Node3D = null
	var bd := maxd
	var cd := _cam_dir()
	for e in get_tree().get_nodes_in_group("inimigo"):
		var to: Vector3 = e.global_position - global_position
		var l := to.length()
		to.y = 0
		if l < bd and (min_dot <= 0.0 or cd.dot(to.normalized()) > min_dot):
			bd = l; best = e
	return best

func hurt(v: float, from: Vector3) -> void:
	if invuln > 0.0 or state == "dead":
		return
	Game.damage(v)
	invuln = 0.6
	shake = 0.5
	var push := global_position - from; push.y = 0
	velocity = push.normalized() * 6.0
	if Game.hp <= 0.0:
		state = "dead"; state_t = 0.0
		cur_anim = ""
		_play("die", 0.1)
		Game.toast.emit("Lio desmaiou...")
	else:
		state = "hit"; state_t = 0.0
		cur_anim = ""
		_play("hit", 0.05)

func _respawn() -> void:
	Game.hp = Game.hp_max; Game.mp = Game.mp_max
	Game.stats_changed.emit()
	global_position = world.spawn
	velocity = Vector3.ZERO
	state = "move"
	cur_anim = ""

func _on_anim_done(a: StringName) -> void:
	if a in [&"attack", &"cast", &"hit", &"dodge"] and state == "move":
		cur_anim = ""
