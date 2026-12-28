class_name Player
extends CharacterBody3D

signal died

var hp := 100.0
var max_hp := 100.0
var speed := 6.5
var attacking := false
var dead := false

var _attack_timer := 0.0
var _attack_cooldown := 0.55
var _knife: Node3D
var _body: Node3D
var _cam_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D
var _tame_prompt := ""

func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)

	_body = _build_alex()
	add_child(_body)

	_cam_pivot = Node3D.new()
	_cam_pivot.position.y = 1.5
	add_child(_cam_pivot)
	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 6.0
	_spring_arm.margin = 0.2
	_cam_pivot.add_child(_spring_arm)
	_camera = Camera3D.new()
	_camera.fov = 65
	_spring_arm.add_child(_camera)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_alex() -> Node3D:
	# 宫崎骏风格的 Alex：圆润比例 + 暖色调
	var root := Node3D.new()
	var skin := Color(0.95, 0.78, 0.6)
	var cloth := Color(0.45, 0.55, 0.4)       # 苔绿色外套
	var pants := Color(0.4, 0.35, 0.3)
	var hair := Color(0.25, 0.18, 0.12)

	# 躯干
	_part(root, _capsule(0.28, 0.7), Vector3(0, 1.0, 0), cloth)
	# 头
	_part(root, _sph(0.22), Vector3(0, 1.62, 0), skin)
	_part(root, _sph(0.23), Vector3(0, 1.66, -0.03), hair, Vector3(1, 0.7, 1))
	# 眼睛
	_part(root, _sph(0.025), Vector3(-0.08, 1.64, 0.2), Color(0.15, 0.12, 0.1), Vector3(1, 1, 0.4))
	_part(root, _sph(0.025), Vector3(0.08, 1.64, 0.2), Color(0.15, 0.12, 0.1), Vector3(1, 1, 0.4))
	# 腿
	_part(root, _capsule(0.09, 0.55), Vector3(-0.13, 0.45, 0), pants)
	_part(root, _capsule(0.09, 0.55), Vector3(0.13, 0.45, 0), pants)
	# 手臂（右手持刀）
	_part(root, _capsule(0.07, 0.5), Vector3(-0.36, 1.05, 0), cloth, Vector3.ONE, Vector3(0, 0, 0.25))
	var arm_r := _part(root, _capsule(0.07, 0.5), Vector3(0.36, 1.05, 0), cloth, Vector3.ONE, Vector3(0, 0, -0.25))
	# 石刀：骨柄 + 燧石刃
	_knife = Node3D.new()
	_knife.position = Vector3(0.42, 0.85, 0.15)
	_part(_knife, _box(0.05, 0.3, 0.05), Vector3(0, 0, 0), Color(0.85, 0.78, 0.6))
	_part(_knife, _box(0.02, 0.28, 0.1), Vector3(0, 0.22, 0.04), Color(0.55, 0.58, 0.6), Vector3(1, 1, 1), Vector3(0.3, 0, 0))
	arm_r.add_child(_knife)
	_knife.visible = true
	return root

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color,
		scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale
	mi.rotation = rot
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi

func _capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 10
	c.rings = 6
	return c

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 6
	return s

func _box(w: float, h: float, l: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, l)
	return b

func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_cam_pivot.rotation.y -= event.relative.x * 0.003
		_cam_pivot.rotation.x = clamp(_cam_pivot.rotation.x - event.relative.y * 0.003, -1.2, 0.6)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_attack()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_try_interact()
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _try_interact() -> void:
	# 驯服最近的狼
	var best: Animal = null
	var best_d := 3.0
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.species_id != "wolf" or a.tamed or a.dead:
			continue
		var dd := a.global_position.distance_to(global_position)
		if dd < best_d:
			best_d = dd
			best = a
	if best:
		if Game.meat >= 1:
			Game.meat -= 1
			best.tamed = true
			Game.wolves_tamed += 1
			_tame_prompt = "驯服成功！狼加入了你的狩猎队。"
			_show_toast("驯服成功！")
		else:
			_tame_prompt = "需要 1 份生肉才能驯服狼。"
			_show_toast("生肉不足！去猎杀野兽吧。")
	else:
		var main := get_tree().current_scene
		if main and main.has_method("try_enter_gate"):
			main.try_enter_gate()

func _show_toast(text: String) -> void:
	var main := get_tree().current_scene
	if main and main.has_method("toast"):
		main.toast(text)

func _try_attack() -> void:
	if _attack_timer > 0.0 or dead:
		return
	_attack_timer = _attack_cooldown
	attacking = true
	# 挥刀动画
	var tw := create_tween()
	if _knife:
		tw.tween_property(_knife, "rotation:x", -1.8, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_knife, "rotation:x", 0.3, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 命中判定：前方扇形
	var fwd := -_body.global_transform.basis.z
	var hit_any := false
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.dead:
			continue
		var to := a.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist < 3.0 and fwd.dot(to.normalized()) > 0.3:
			a.take_damage(35.0, self)
			hit_any = true
	if hit_any:
		var cam := get_viewport().get_camera_3d()
		if cam:
			_shake(cam)

func _shake(cam: Camera3D) -> void:
	var tw := create_tween()
	tw.tween_property(cam, "h_offset", 0.06, 0.05)
	tw.tween_property(cam, "h_offset", -0.06, 0.08)
	tw.tween_property(cam, "h_offset", 0.0, 0.06)

func _physics_process(delta: float) -> void:
	if dead:
		return
	_attack_timer = max(0.0, _attack_timer - delta)
	if _attack_timer <= 0.0:
		attacking = false

	# 相机相对移动
	var input_dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		input_dir.y -= 1
	if Input.is_physical_key_pressed(KEY_S):
		input_dir.y += 1
	if Input.is_physical_key_pressed(KEY_A):
		input_dir.x -= 1
	if Input.is_physical_key_pressed(KEY_D):
		input_dir.x += 1
	# E 键交互备用
	if Input.is_physical_key_pressed(KEY_E) and not _e_held:
		_e_held = true
		_try_interact()
	if not Input.is_physical_key_pressed(KEY_E):
		_e_held = false

	if input_dir.length() > 0:
		input_dir = input_dir.normalized()
		var yaw := _cam_pivot.rotation.y
		var forward := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		var dir := forward * -input_dir.y + right * input_dir.x
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		# 面向移动方向
		var target_rot := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_rot, 0.2)
	else:
		velocity.x = move_toward(velocity.x, 0, speed * 10 * delta)
		velocity.z = move_toward(velocity.z, 0, speed * 10 * delta)
	velocity.y = -9.8 * delta if not is_on_floor() else -0.1
	move_and_slide()

var _e_held := false

func take_damage(amount: float) -> void:
	if dead:
		return
	hp -= amount
	if _body:
		var tw := create_tween()
		tw.tween_property(_body, "modulate", Color(1, 0.5, 0.5), 0.05)
		tw.tween_property(_body, "modulate", Color.WHITE, 0.2)
	if hp <= 0:
		dead = true
		_show_toast("Alex 倒下了……")
		died.emit()

func get_hp_ratio() -> float:
	return hp / max_hp
