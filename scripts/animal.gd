class_name Animal
extends CharacterBody3D
## 史前动物：程序化/GLB 模型 + 简单 AI（游荡 / 逃跑 / 冲撞 / 捕食）。
## 狼可被驯服成为玩家伙伴。

enum State { WANDER, CHARGE, CHASE, FLEE, DEAD }

var species_id := ""
var hp := 100.0
var max_hp := 100.0
var speed := 4.0
var behavior := "timid"
var tameable := false
var tamed := false
var meat_reward := 1
var dead := false

var state := State.WANDER
var _wander_target := Vector3.ZERO
var _wander_timer := 0.0
var _attack_cd := 0.0
var _hit_flash := 0.0
var _body: Node3D
var _home := Vector3.ZERO
var _bounds := 95.0

static func spawn(species_id_: String, pos: Vector3, bounds := 95.0) -> Animal:
	var a := Animal.new()
	a.species_id = species_id_
	a.position = pos
	a._home = pos
	a._bounds = bounds
	a._setup()
	return a

func _setup() -> void:
	var d := Species.get_data(species_id)
	hp = d["hp"]
	max_hp = hp
	speed = d["speed"]
	behavior = d["behavior"]
	tameable = d.get("tameable", false)
	meat_reward = d["meat"]

	add_to_group("animals")
	collision_layer = 2
	collision_mask = 1

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.6 * d["scale"]
	cap.height = 1.6 * d["scale"]
	cs.shape = cap
	cs.position.y = 0.8 * d["scale"]
	add_child(cs)

	_body = _build_visual(species_id, d)
	add_child(_body)
	_body.scale = Vector3.ONE * float(d["scale"])

func _build_visual(id: String, d: Dictionary) -> Node3D:
	var glb_path := "res://assets/models/%s.glb" % id
	if ResourceLoader.exists(glb_path):
		var packed: PackedScene = load(glb_path)
		if packed:
			return packed.instantiate()
	return _procedural_visual(id, d)

# ---------- 程序化低多边形建模（宫崎骏式：柔和色块 + 平面着色） ----------

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	m.metallic = 0.0
	return m

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, color: Color,
		scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	mi.scale = scale
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi

func _box(w: float, h: float, l: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, l)
	return b

func _cyl(r: float, h: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0 else top
	c.height = h
	c.radial_segments = 8
	return c

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 6
	return s

func _procedural_visual(id: String, d: Dictionary) -> Node3D:
	var root := Node3D.new()
	var c: Color = d["color"]
	var belly: Color = d["belly"]
	match id:
		"wolf":
			_part(root, _box(0.5, 0.5, 1.3), Vector3(0, 0.55, 0), c)
			_part(root, _box(0.42, 0.4, 0.42), Vector3(0, 0.62, 0.75), c)
			_part(root, _box(0.2, 0.18, 0.3), Vector3(0, 0.58, 1.05), belly)
			_part(root, _cyl(0.02, 0.18, 0.0), Vector3(-0.12, 0.95, 0.78), c, Vector3.ONE, Vector3(0, 0, -0.3))
			_part(root, _cyl(0.02, 0.18, 0.0), Vector3(0.12, 0.95, 0.78), c, Vector3.ONE, Vector3(0, 0, -0.3))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.07, 0.5), Vector3(0.16 * sx, 0.25, 0.45 * sz), c)
			_part(root, _box(0.1, 0.1, 0.5), Vector3(0, 0.6, -0.85), c, Vector3.ONE, Vector3(-0.5, 0, 0))
		"mammoth":
			_part(root, _box(1.6, 1.7, 3.0), Vector3(0, 1.9, 0), c)
			_part(root, _box(1.4, 1.0, 1.4), Vector3(0, 1.5, 1.9), belly)
			_part(root, _box(0.9, 0.9, 1.0), Vector3(0, 1.9, 2.9), c)
			# 长鼻：三段弯曲
			_part(root, _cyl(0.28, 0.9), Vector3(0, 1.5, 3.6), c, Vector3.ONE, Vector3(0.9, 0, 0))
			_part(root, _cyl(0.22, 0.8), Vector3(0, 1.0, 3.85), c, Vector3.ONE, Vector3(0.4, 0, 0))
			_part(root, _cyl(0.18, 0.7), Vector3(0, 0.7, 3.75), c, Vector3.ONE, Vector3(1.2, 0, 0))
			# 弯曲长牙
			for sx in [-1, 1]:
				_part(root, _cyl(0.09, 1.4), Vector3(0.55 * sx, 1.2, 3.3), Color(0.9, 0.87, 0.78), Vector3.ONE, Vector3(1.9, 0, 0.4 * sx))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.38, 1.6), Vector3(0.65 * sx, 0.8, 1.1 * sz), c)
		"woolly_rhino":
			_part(root, _box(1.3, 1.5, 2.6), Vector3(0, 1.5, 0), c)
			_part(root, _box(1.1, 0.9, 0.9), Vector3(0, 1.9, 1.6), c)  # 驼峰
			_part(root, _box(0.8, 0.7, 0.9), Vector3(0, 1.2, 1.9), belly)
			_part(root, _cyl(0.05, 0.7, 0.0), Vector3(0, 1.75, 2.5), Color(0.85, 0.82, 0.75), Vector3.ONE, Vector3(-0.6, 0, 0))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.3, 1.3), Vector3(0.5 * sx, 0.65, 0.85 * sz), c)
		"aurochs":
			_part(root, _box(1.1, 1.3, 2.4), Vector3(0, 1.3, 0), c)
			_part(root, _box(0.9, 0.7, 0.9), Vector3(0, 1.1, 1.5), belly)
			_part(root, _box(0.6, 0.6, 0.7), Vector3(0, 1.6, 1.9), c)
			for sx in [-1, 1]:
				_part(root, _cyl(0.05, 0.7), Vector3(0.4 * sx, 2.0, 2.0), Color(0.8, 0.75, 0.65), Vector3.ONE, Vector3(0, 0, -1.2 * sx))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.22, 1.3), Vector3(0.4 * sx, 0.65, 0.8 * sz), c)
		"short_face_bear":
			_part(root, _box(1.4, 1.5, 2.2), Vector3(0, 1.4, 0), c)
			_part(root, _box(1.0, 0.8, 0.8), Vector3(0, 1.5, 1.4), c)  # 肩峰
			_part(root, _box(0.7, 0.6, 0.6), Vector3(0, 1.3, 1.9), belly)
			_part(root, _sph(0.16), Vector3(-0.3, 2.1, 1.75), c)
			_part(root, _sph(0.16), Vector3(0.3, 2.1, 1.75), c)
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.32, 1.1), Vector3(0.55 * sx, 0.55, 0.7 * sz), c)
			_part(root, _box(0.15, 0.15, 0.4), Vector3(0, 1.35, -1.3), c)
		"ground_sloth":
			_part(root, _box(1.6, 1.4, 2.6), Vector3(0, 1.1, 0), c)
			_part(root, _box(1.3, 0.8, 2.0), Vector3(0, 0.7, 0), belly)
			_part(root, _box(0.6, 0.6, 0.7), Vector3(0, 1.2, 1.7), c)
			# 巨爪前肢
			for sx in [-1, 1]:
				_part(root, _cyl(0.18, 1.6), Vector3(0.8 * sx, 0.7, 1.0), c, Vector3.ONE, Vector3(0.9, 0, 0))
				_part(root, _cyl(0.05, 0.5, 0.0), Vector3(0.95 * sx, 0.1, 1.5), Color(0.85, 0.8, 0.7), Vector3.ONE, Vector3(1.4, 0, 0))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.28, 0.9), Vector3(0.6 * sx, 0.45, 0.8 * sz), c)
		"saber_tooth":
			_part(root, _box(0.5, 0.55, 1.4), Vector3(0, 0.6, 0), c)
			_part(root, _box(0.45, 0.4, 0.45), Vector3(0, 0.68, 0.85), c)
			_part(root, _box(0.25, 0.2, 0.25), Vector3(0, 0.55, 1.15), belly)
			# 剑齿
			_part(root, _cyl(0.02, 0.25, 0.0), Vector3(-0.08, 0.42, 1.15), Color(0.95, 0.93, 0.85), Vector3.ONE, Vector3(0.4, 0, 0))
			_part(root, _cyl(0.02, 0.25, 0.0), Vector3(0.08, 0.42, 1.15), Color(0.95, 0.93, 0.85), Vector3.ONE, Vector3(0.4, 0, 0))
			_part(root, _sph(0.07), Vector3(-0.15, 0.95, 0.8), c)
			_part(root, _sph(0.07), Vector3(0.15, 0.95, 0.8), c)
			_part(root, _box(0.08, 0.5, 0.08), Vector3(0, 0.55, -0.9), c, Vector3.ONE, Vector3(-0.8, 0, 0))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.08, 0.5), Vector3(0.18 * sx, 0.25, 0.45 * sz), c)
		"megalania":
			_part(root, _box(0.7, 0.6, 2.2), Vector3(0, 0.55, 0), c)
			_part(root, _box(0.55, 0.5, 0.8), Vector3(0, 0.6, 1.4), c)
			_part(root, _cyl(0.06, 1.8), Vector3(0, 0.55, -2.2), c, Vector3.ONE, Vector3(0, 0, 0))  # 长尾
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_part(root, _cyl(0.09, 0.6), Vector3(0.45 * sx, 0.3, 0.7 * sz), c, Vector3.ONE, Vector3(0.8, 0, 0.5 * sx))

	return root

# ---------- AI ----------

func _physics_process(delta: float) -> void:
	if dead:
		return
	_attack_cd = max(0.0, _attack_cd - delta)
	_wander_timer -= delta
	if _hit_flash > 0:
		_hit_flash -= delta
		if _body:
			_body.position.y = abs(sin(Time.get_ticks_msec() * 0.04)) * 0.15 * (_hit_flash / 0.15)

	var player := get_tree().get_first_node_in_group("player") as Node3D
	var dist_to_player := 999.0
	if player:
		dist_to_player = global_position.distance_to(player.global_position)

	# 狼：未驯服游荡；被驯服后跟随玩家并协助狩猎
	if tamed:
		_tamed_ai(player, dist_to_player, delta)
		return

	match behavior:
		"timid":
			if dist_to_player < 8.0 and player.get("attacking") == true:
				state = State.FLEE
				_wander_target = global_position + (global_position - player.global_position).normalized() * 20.0
			elif state == State.FLEE and dist_to_player > 15.0:
				state = State.WANDER
		"charge":
			if dist_to_player < 14.0 and dist_to_player > 2.0:
				state = State.CHARGE
				_wander_target = player.global_position
			elif state == State.CHARGE and dist_to_player < 2.2 and _attack_cd <= 0:
				_attack_cd = 1.6
				if player.has_method("take_damage"):
					player.take_damage(15.0)
				state = State.WANDER
				_wander_timer = 0.0
			elif state == State.CHARGE and dist_to_player > 25.0:
				state = State.WANDER
		"predator":
			if dist_to_player < 16.0 and dist_to_player > 1.8:
				state = State.CHASE
				_wander_target = player.global_position
			elif state == State.CHASE and dist_to_player < 2.0 and _attack_cd <= 0:
				_attack_cd = 1.2
				if player.has_method("take_damage"):
					player.take_damage(20.0)
			elif state == State.CHASE and dist_to_player > 22.0:
				state = State.WANDER

	_move_toward(_wander_target, delta)
	_face_movement()

func _move_toward(target: Vector3, delta: float) -> void:
	if _wander_timer <= 0.0 or global_position.distance_to(_wander_target) < 1.5:
		_pick_wander()
	var dir := (_wander_target - global_position)
	dir.y = 0
	if dir.length() < 0.5:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
	dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = -9.8 * delta
	move_and_slide()
	# 限制活动范围
	var flat := Vector3(global_position.x, 0, global_position.z)
	if flat.length() > _bounds:
		global_position.x *= _bounds / flat.length()
		global_position.z *= _bounds / flat.length()

func _pick_wander() -> void:
	_wander_timer = randf_range(3.0, 7.0)
	var ang := randf() * TAU
	var r := randf_range(4.0, 18.0)
	_wander_target = _home + Vector3(cos(ang) * r, 0, sin(ang) * r)
	_wander_target.y = 0

func _face_movement() -> void:
	if velocity.length_squared() > 0.1:
		var target_rot := atan2(velocity.x, velocity.z)
		rotation.y = lerp_angle(rotation.y, target_rot, 0.15)
		# 轻微身体起伏，模拟奔跑
		if _body:
			_body.position.y = abs(sin(Time.get_ticks_msec() * 0.01)) * 0.08

func _tamed_ai(player: Node3D, dist: float, delta: float) -> void:
	if not player:
		return
	# 跟随玩家身后偏移
	var behind := player.global_transform.basis.z * -3.0 + player.global_transform.basis.x * 1.2
	var target := player.global_position + behind
	var dir := target - global_position
	dir.y = 0
	if dir.length() > 1.5:
		_wander_target = target
		_move_toward(target, delta)
		_face_movement()
	else:
		velocity = Vector3.ZERO
		move_and_slide()
	# 自动协助狩猎：攻击玩家附近最近的敌对动物
	_attack_cd = max(0.0, _attack_cd - delta)
	if _attack_cd <= 0.0:
		var prey := _nearest_enemy(player)
		if prey and prey.global_position.distance_to(player.global_position) < 18.0:
			_attack_cd = 1.0
			prey.take_damage(25.0, self)
			_wander_target = prey.global_position

func _nearest_enemy(player: Node3D) -> Animal:
	var best: Animal = null
	var best_d := 999.0
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a == self or a.dead or a.tamed or a.species_id == "wolf":
			continue
		if a.behavior == "timid" and not player.get("attacking"):
			continue
		var dd := a.global_position.distance_to(player.global_position)
		if dd < best_d:
			best_d = dd
			best = a
	return best

func take_damage(amount: float, from = null) -> void:
	if dead:
		return
	hp -= amount
	_hit_flash = 0.15
	# 受击反应
	if behavior == "timid" and not tamed:
		state = State.FLEE
		if from is Node3D:
			_wander_target = global_position + (global_position - from.global_position).normalized() * 25.0
	elif behavior == "charge":
		state = State.WANDER
		_wander_timer = 1.0
	elif behavior == "predator" and from is Node3D and from.is_in_group("player"):
		state = State.CHASE
		_wander_target = from.global_position
	if hp <= 0:
		die()

func die() -> void:
	dead = true
	state = State.DEAD
	collision_layer = 0
	collision_mask = 0
	# 倒地动画
	var tw := create_tween()
	tw.tween_property(self, "rotation:x", PI / 2 * 0.9, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Game.meat += meat_reward
	var lbl := Label3D.new()
	lbl.text = "+%d %s肉" % [meat_reward, Species.display_name(species_id)]
	lbl.position = Vector3(0, 2.5, 0)
	lbl.font_size = 48
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color(1, 0.9, 0.5)
	add_child(lbl)
	get_tree().create_timer(1.5).timeout.connect(lbl.queue_free)
	# 通知关卡管理器
	var main := get_tree().current_scene
	if main and main.has_method("on_animal_killed"):
		main.on_animal_killed(self)
	# 尸体延迟移除
	get_tree().create_timer(8.0).timeout.connect(queue_free)
