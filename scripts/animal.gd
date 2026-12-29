class_name Animal
extends CharacterBody3D
## 史前巨兽 & 灵魂狼伙伴：多关节步态动画 + 蓄力预警 + 冲撞/扑击 + 力竭破绽 + 3D 血条。

enum State { WANDER, TELEGRAPH, CHARGE, CHASE, EXHAUSTED, FLEE, DEAD }

var species_id := ""
var hp := 100.0
var max_hp := 100.0
var speed := 4.0
var scale_factor := 1.0
var behavior := "timid"
var gait := "quadruped"
var tameable := false
var tamed := false
var is_boss := false
var meat_reward := 1
var attack_damage := 18.0
var attack_range := 3.0
var telegraph_dur := 0.8
var exhaust_dur := 1.8
var dead := false

var state := State.WANDER
var _state_timer := 0.0
var _wander_target := Vector3.ZERO
var _wander_timer := 0.0
var _charge_dir := Vector3.FORWARD
var _attack_cd := 0.0
var _hit_flash := 0.0
var _anim_time := 0.0
var _home := Vector3.ZERO
var _bounds := 88.0
var _rally_target: Animal = null
var _recalling := false

var _rig: Dictionary = {}
var _body: Node3D
var _joints: Dictionary = {}
var _mats: Array = []
var _telegraph_ring: MeshInstance3D
var _hp_label: Label3D

static func spawn(species_id_: String, pos: Vector3, bounds := 88.0, start_tamed := false) -> Animal:
	var a := Animal.new()
	a.species_id = species_id_
	a.position = pos
	a._home = pos
	a._bounds = bounds
	a.tamed = start_tamed
	a._setup()
	return a

func _setup() -> void:
	var d := Species.get_data(species_id)
	hp = float(d["hp"])
	max_hp = hp
	speed = float(d["speed"])
	scale_factor = float(d["scale"])
	behavior = str(d["behavior"])
	gait = str(d.get("gait", "quadruped"))
	tameable = bool(d.get("tameable", false))
	meat_reward = int(d["meat"])
	attack_damage = float(d.get("damage", 18.0))
	attack_range = float(d.get("attack_range", 3.0))
	telegraph_dur = float(d.get("telegraph", 0.8))
	exhaust_dur = float(d.get("exhaust", 1.8))
	is_boss = bool(d.get("is_boss", false))
	_anim_time = randf() * 10.0

	add_to_group("animals")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.6

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.58 * scale_factor
	cap.height = 1.6 * scale_factor
	cs.shape = cap
	cs.position.y = 0.8 * scale_factor
	add_child(cs)

	_rig = RigBuilder.build_animal(species_id, d)
	_body = _rig["root"]
	_joints = _rig["joints"]
	_mats = _rig["materials"]
	_body.scale = Vector3.ONE * scale_factor
	add_child(_body)

	_telegraph_ring = VFX.make_telegraph_ring(1.35 * scale_factor)
	add_child(_telegraph_ring)

	_hp_label = Label3D.new()
	_hp_label.position = Vector3(0, 2.35 * scale_factor, 0)
	_hp_label.font = GameUI.make_cjk_font()
	_hp_label.font_size = 34
	_hp_label.outline_size = 8
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.visible = false
	add_child(_hp_label)

	if tamed:
		set_tamed(true)
	_pick_wander()

func set_tamed(flag: bool) -> void:
	tamed = flag
	if _joints.has("spirit_collar"):
		(_joints["spirit_collar"] as Node3D).visible = flag
	if _hp_label:
		_hp_label.visible = flag
		if flag:
			_hp_label.text = "灵魂狼"
			_hp_label.modulate = Color(0.45, 0.92, 1.0)

func rally_to(target: Animal) -> void:
	_rally_target = target
	_recalling = target == null

func get_head_world_pos() -> Vector3:
	var head := _joints.get("head") as Node3D
	if head and is_instance_valid(head):
		return head.global_position
	return global_position + Vector3(0, 1.3 * scale_factor, 0)

func _physics_process(delta: float) -> void:
	_anim_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 5.0)
		RigBuilder.set_hit_flash(_mats, _hit_flash)

	if dead:
		_animate_rig(delta, 0.0)
		return

	_attack_cd = maxf(0.0, _attack_cd - delta)
	_wander_timer -= delta

	var player := get_tree().get_first_node_in_group("player") as Node3D
	var dist_to_player := 999.0
	if player:
		dist_to_player = global_position.distance_to(player.global_position)

	if not Game.started:
		_wander_step(delta, 0.5)
		_animate_rig(delta, Vector2(velocity.x, velocity.z).length())
		return

	if tamed:
		_tamed_ai(player, delta)
		_keep_on_terrain(delta)
		_animate_rig(delta, Vector2(velocity.x, velocity.z).length())
		return

	# 非驯服野兽 AI 状态机
	match state:
		State.WANDER:
			_telegraph_ring.visible = false
			_wander_step(delta, 0.55)
			if behavior == "charge" and dist_to_player < 20.0 and _attack_cd <= 0.0:
				_enter_telegraph(player)
			elif behavior == "predator" and dist_to_player < 22.0:
				state = State.CHASE
		State.TELEGRAPH:
			_state_timer -= delta
			velocity.x = 0.0
			velocity.z = 0.0
			_telegraph_ring.visible = true
			_telegraph_ring.scale = Vector3.ONE * (1.0 + sin(_anim_time * 18.0) * 0.14)
			if player:
				var to := player.global_position - global_position
				to.y = 0
				if to.length_squared() > 0.01:
					_charge_dir = to.normalized()
					_body.rotation.y = lerp_angle(_body.rotation.y, atan2(_charge_dir.x, _charge_dir.z), 0.18)
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				state = State.CHARGE
				_state_timer = 1.25
				VFX.spawn_dust(get_tree().current_scene, global_position, 10)
		State.CHARGE:
			_state_timer -= delta
			velocity.x = _charge_dir.x * speed * 2.15
			velocity.z = _charge_dir.z * speed * 2.15
			_body.rotation.y = atan2(_charge_dir.x, _charge_dir.z)
			if player and dist_to_player < attack_range and _attack_cd <= 0.0:
				_attack_cd = 1.8
				if player.has_method("take_damage"):
					player.take_damage(attack_damage)
				_enter_exhausted()
			elif _state_timer <= 0.0:
				_enter_exhausted()
		State.CHASE:
			_telegraph_ring.visible = false
			if not player or dist_to_player > 32.0:
				state = State.WANDER
			elif dist_to_player < attack_range * 1.15 and _attack_cd <= 0.0:
				_enter_telegraph(player)
			else:
				_move_toward(player.global_position, speed * 1.15, delta)
		State.EXHAUSTED:
			_telegraph_ring.visible = false
			_state_timer -= delta
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if _state_timer <= 0.0:
				state = State.WANDER
				_attack_cd = 1.2
		State.FLEE:
			_telegraph_ring.visible = false
			_move_toward(_wander_target, speed * 1.1, delta)
			if dist_to_player > 20.0 or _wander_timer <= 0.0:
				state = State.WANDER

	_keep_on_terrain(delta)
	_animate_rig(delta, Vector2(velocity.x, velocity.z).length())

func _enter_telegraph(player: Node3D) -> void:
	state = State.TELEGRAPH
	_state_timer = telegraph_dur
	SFX.play("roar", -6.0, randf_range(0.82, 1.15))
	if player:
		var to := player.global_position - global_position
		to.y = 0
		if to.length_squared() > 0.01:
			_charge_dir = to.normalized()

func _enter_exhausted() -> void:
	state = State.EXHAUSTED
	_state_timer = exhaust_dur
	VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 2.2 * scale_factor, 0), "破绽！", Color(1.0, 0.85, 0.35), 40)

func _wander_step(delta: float, mult: float) -> void:
	if _wander_timer <= 0.0 or global_position.distance_to(_wander_target) < 2.2:
		_pick_wander()
	_move_toward(_wander_target, speed * mult, delta)

func _move_toward(target: Vector3, spd: float, delta: float) -> void:
	var dir := target - global_position
	dir.y = 0
	if dir.length() < 0.7:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		return
	dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * spd, 22.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * spd, 22.0 * delta)
	_body.rotation.y = lerp_angle(_body.rotation.y, atan2(dir.x, dir.z), minf(1.0, 9.0 * delta))

func _keep_on_terrain(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	var flat := Vector2(global_position.x, global_position.z)
	if flat.length() > _bounds:
		flat = flat.normalized() * _bounds
		global_position.x = flat.x
		global_position.z = flat.y
	var main := get_tree().current_scene
	if main and main.has_method("get_terrain_height"):
		var gy: float = main.get_terrain_height(global_position.x, global_position.z)
		if global_position.y < gy - 0.15:
			global_position.y = gy

func _pick_wander() -> void:
	_wander_timer = randf_range(3.0, 6.5)
	var ang := randf() * TAU
	var r := randf_range(5.0, 18.0)
	_wander_target = _home + Vector3(cos(ang) * r, 0, sin(ang) * r)

func _tamed_ai(player: Node3D, delta: float) -> void:
	if not player:
		return
	var target: Animal = null
	var engage_dist := 28.0
	if not _recalling:
		target = _rally_target
		if target and (not is_instance_valid(target) or target.dead):
			_rally_target = null
			target = null
		if target:
			engage_dist = 40.0
		else:
			target = _nearest_enemy(player)

	if target and target.global_position.distance_to(player.global_position) < engage_dist:
		var dist := global_position.distance_to(target.global_position)
		if dist > 2.2 * target.scale_factor:
			_move_toward(target.global_position, speed * 1.25, delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			var to := target.global_position - global_position
			_body.rotation.y = atan2(to.x, to.z)
			if _attack_cd <= 0.0:
				_attack_cd = 1.05
				target.take_damage(26.0, self, false)
				VFX.spawn_burst(get_tree().current_scene, target.global_position + Vector3(0, 1.0, 0), Color(0.4, 0.9, 1.0, 0.85), 6, 2.0, 0.10)
	else:
		# 伴随在 Alex 身侧
		var idx := get_instance_id() % 3
		var angle := float(idx - 1) * 0.9 + PI
		var offset := Vector3(sin(angle), 0, cos(angle)) * 3.2
		var follow_pos := player.global_position + offset
		var flat_f := Vector2(follow_pos.x, follow_pos.z)
		if flat_f.length() > _bounds:
			flat_f = flat_f.normalized() * _bounds
			follow_pos.x = flat_f.x
			follow_pos.z = flat_f.y
		var follow_dist := global_position.distance_to(follow_pos)
		if _recalling and follow_dist <= 3.5:
			_recalling = false
		if follow_dist > 2.0:
			_move_toward(follow_pos, speed * (1.45 if _recalling else 1.15), delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)

func _nearest_enemy(player: Node3D) -> Animal:
	var best: Animal = null
	var best_d := 999.0
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a == self or a.dead or a.tamed or a.species_id == "wolf":
			continue
		var dd := a.global_position.distance_to(player.global_position)
		if dd < best_d:
			best_d = dd
			best = a
	return best

func _animate_rig(_delta: float, horiz_speed: float) -> void:
	var hips := _joints.get("hips") as Node3D
	var head := _joints.get("head") as Node3D
	var tail := _joints.get("tail") as Node3D
	var tail_tip := _joints.get("tail_tip") as Node3D
	var fl := _joints.get("leg_fl") as Node3D
	var fr := _joints.get("leg_fr") as Node3D
	var bl := _joints.get("leg_bl") as Node3D
	var br := _joints.get("leg_br") as Node3D
	var trunk_0 := _joints.get("trunk_0") as Node3D
	var trunk_1 := _joints.get("trunk_1") as Node3D
	if not hips:
		return

	if dead:
		hips.rotation.z = lerpf(hips.rotation.z, PI * 0.46, 0.12)
		hips.position.y = lerpf(hips.position.y, 0.35, 0.12)
		return

	if state == State.TELEGRAPH:
		# 蓄力低头/扬起威慑
		if head:
			head.rotation.x = lerpf(head.rotation.x, 0.38 if behavior == "charge" else -0.35, 0.2)
		hips.rotation.x = lerpf(hips.rotation.x, -0.18 if behavior == "predator" else 0.12, 0.18)
		if fl: fl.rotation.x = sin(_anim_time * 16.0) * 0.45
		if trunk_0: trunk_0.rotation.x = -0.85
		return

	if state == State.EXHAUSTED:
		# 力竭喘息低头
		hips.rotation.x = lerpf(hips.rotation.x, 0.10, 0.15)
		if head:
			head.rotation.x = 0.45 + sin(_anim_time * 6.5) * 0.10
		if fl: fl.rotation.x = lerpf(fl.rotation.x, 0.0, 0.15)
		if fr: fr.rotation.x = lerpf(fr.rotation.x, 0.0, 0.15)
		return

	hips.rotation.x = lerpf(hips.rotation.x, 0.0, 0.18)

	if horiz_speed > 0.35:
		var freq := (9.5 if state == State.CHARGE else 6.8) if gait != "heavy" else (6.5 if state == State.CHARGE else 4.6)
		var amp := 0.72 if state == State.CHARGE else 0.48
		var s := sin(_anim_time * freq)
		var c := cos(_anim_time * freq)
		if gait == "reptile":
			# 古巨蜥 S 型爬行摆尾
			hips.rotation.y = s * 0.16
			if fl: fl.rotation.x = s * amp
			if br: br.rotation.x = s * amp
			if fr: fr.rotation.x = -s * amp
			if bl: bl.rotation.x = -s * amp
			if tail: tail.rotation.y = -s * 0.42
			if tail_tip: tail_tip.rotation.y = -c * 0.55
		else:
			if fl: fl.rotation.x = s * amp
			if br: br.rotation.x = s * amp
			if fr: fr.rotation.x = -s * amp
			if bl: bl.rotation.x = -s * amp
			hips.rotation.z = s * 0.05
			if tail: tail.rotation.y = s * 0.28
		if head:
			head.rotation.x = lerpf(head.rotation.x, 0.08 * c, 0.2)
	else:
		var idle := sin(_anim_time * 2.2)
		if fl: fl.rotation.x = lerpf(fl.rotation.x, 0.0, 0.15)
		if fr: fr.rotation.x = lerpf(fr.rotation.x, 0.0, 0.15)
		if bl: bl.rotation.x = lerpf(bl.rotation.x, 0.0, 0.15)
		if br: br.rotation.x = lerpf(br.rotation.x, 0.0, 0.15)
		if head:
			head.rotation.y = sin(_anim_time * 0.9) * 0.18
			head.rotation.x = idle * 0.06
		if tail:
			tail.rotation.y = sin(_anim_time * (5.5 if tamed else 2.2)) * (0.45 if tamed else 0.18)

	if trunk_0 and trunk_1:
		trunk_0.rotation.x = sin(_anim_time * 2.4) * 0.22
		trunk_1.rotation.x = cos(_anim_time * 2.4) * 0.28

func take_damage(amount: float, from = null, is_crit := false) -> void:
	if dead or species_id == "wolf":
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 1.0
	_update_hp_label()

	var txt := "%d!" % int(amount) if is_crit else "%d" % int(amount)
	var col := Color(1.0, 0.80, 0.22) if is_crit else Color(1.0, 0.96, 0.88)
	VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 2.0 * scale_factor, 0), txt, col, 52 if is_crit else 40)

	# 通知 HUD 显示 Boss/当前目标血条
	var main := get_tree().current_scene
	if main and main.has_method("set_focus_target"):
		main.set_focus_target(self)

	if behavior == "timid" and not tamed:
		state = State.FLEE
		_wander_timer = 4.0
		if from is Node3D:
			_wander_target = global_position + (global_position - (from as Node3D).global_position).normalized() * 24.0
	elif behavior == "predator" and state == State.WANDER:
		state = State.CHASE

	if hp <= 0.0:
		die()

func _update_hp_label() -> void:
	if not _hp_label or tamed:
		return
	_hp_label.visible = true
	var pct := int(round(hp / max_hp * 100.0))
	_hp_label.text = "%s  %d%%" % [Species.display_name(species_id), pct]
	_hp_label.modulate = Color(1.0, 0.42, 0.35).lerp(Color(0.98, 0.92, 0.65), hp / max_hp)

func die() -> void:
	dead = true
	state = State.DEAD
	_telegraph_ring.visible = false
	if _hp_label:
		_hp_label.visible = false
	collision_layer = 0
	collision_mask = 0
	Game.meat += meat_reward
	Game.total_kills += 1
	VFX.spawn_dust(get_tree().current_scene, global_position, 14)
	VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 2.6 * scale_factor, 0),
		"+%d %s肉" % [meat_reward, Species.display_name(species_id)], Color(1.0, 0.88, 0.42), 48)
	var main := get_tree().current_scene
	if main and main.has_method("on_animal_killed"):
		main.on_animal_killed(self)
	get_tree().create_timer(7.0).timeout.connect(queue_free)
