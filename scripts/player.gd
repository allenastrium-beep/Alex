class_name Player
extends CharacterBody3D
## 主角 Alex：多关节动作动画、3段连击、翻滚闪避无敌帧、投掷骨矛、吃肉回血、吹哨控狼。

signal died
signal combo_changed(count: int)

var hp := 100.0
var max_hp := 100.0
var stamina := 100.0
var max_stamina := 100.0
var walk_speed := 6.8
var sprint_speed := 10.6
var attacking := false
var rolling := false
var dead := false

var combo_count := 0
var _combo_step := 0
var _combo_window := 0.0
var _attack_timer := 0.0
var _attack_dur := 0.36
var _roll_timer := 0.0
var _roll_dir := Vector3.FORWARD
var _invuln_timer := 0.0
var _spear_cd := 0.0
var _spear_cd_max := 2.2
var _throw_anim := 0.0
var _hit_flash := 0.0
var _anim_time := 0.0
var _dust_timer := 0.0
var _sprint_exhausted := false

var _rig: Dictionary = {}
var _body: Node3D
var _joints: Dictionary = {}
var _mats: Array = []
var _cam_pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D

var _e_held := false
var _f_held := false
var _q_held := false
var _r_held := false
var _space_held := false

func _ready() -> void:
	add_to_group("player")
	collision_layer = 1
	collision_mask = 1
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.6

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	cs.shape = cap
	cs.position.y = 0.86
	add_child(cs)

	_rig = RigBuilder.build_alex()
	_body = _rig["root"]
	_body.rotation.y = PI
	_joints = _rig["joints"]
	_mats = _rig["materials"]
	add_child(_body)

	_cam_pivot = Node3D.new()
	_cam_pivot.position.y = 1.65
	_cam_pivot.rotation.x = -0.22
	add_child(_cam_pivot)
	_spring_arm = SpringArm3D.new()
	_spring_arm.spring_length = 6.2
	_spring_arm.margin = 0.35
	_cam_pivot.add_child(_spring_arm)
	_camera = Camera3D.new()
	_camera.fov = 66.0
	_camera.far = 360.0
	_spring_arm.add_child(_camera)

func activate_camera() -> void:
	if _camera:
		_camera.current = true

func _unhandled_input(event: InputEvent) -> void:
	if dead or not Game.started:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_cam_pivot.rotation.y -= event.relative.x * 0.0028
		_cam_pivot.rotation.x = clampf(_cam_pivot.rotation.x - event.relative.y * 0.0026, -1.05, 0.55)
	elif event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			_try_attack()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_try_throw_spear()

func _try_attack() -> void:
	if _attack_timer > 0.10 or rolling or dead:
		return
	if stamina < 10.0:
		_show_toast("体力不足，稍作喘息！")
		return
	stamina = maxf(0.0, stamina - 12.0)

	if _combo_window > 0.0:
		_combo_step = (_combo_step % 3) + 1
	else:
		_combo_step = 1
	_attack_dur = 0.32 if _combo_step < 3 else 0.48
	_attack_timer = _attack_dur
	_combo_window = 0.95
	attacking = true

	# 面向相机前方或自动微吸附最近野兽
	var aim_dir := _get_aim_flat_dir()
	var snap := _find_assist_target(5.2)
	if snap:
		var to := snap.global_position - global_position
		to.y = 0
		if to.length_squared() > 0.01:
			aim_dir = to.normalized()
	_body.rotation.y = atan2(aim_dir.x, aim_dir.z)

	# 攻击前冲步
	velocity.x = aim_dir.x * (7.0 if _combo_step == 3 else 4.2)
	velocity.z = aim_dir.z * (7.0 if _combo_step == 3 else 4.2)

	SFX.play("slash_%d" % _combo_step, -4.0, randf_range(0.95, 1.08))
	VFX.spawn_slash_arc(get_tree().current_scene, global_position, _body.rotation.y, _combo_step)

	# 扇形命中判定
	var reach := 3.4 if _combo_step < 3 else 4.3
	var cone := 0.25 if _combo_step < 3 else -0.1
	var base_dmg := 34.0 if _combo_step == 1 else (44.0 if _combo_step == 2 else 72.0)
	var hit_any := false
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a.dead or a.tamed or a.species_id == "wolf":
			continue
		var to := a.global_position - global_position
		to.y = 0
		var dist := to.length()
		var hit_limit := reach + 0.7 * a.scale_factor
		if dist < hit_limit and (dist < 1.6 or aim_dir.dot(to.normalized()) > cone):
			var is_crit := _combo_step == 3 or a.state == Animal.State.EXHAUSTED
			var dmg := base_dmg * (1.35 if a.state == Animal.State.EXHAUSTED else 1.0)
			a.take_damage(dmg, self, is_crit)
			VFX.spawn_burst(get_tree().current_scene,
				a.global_position + Vector3(0, 1.0 * a.scale_factor, 0),
				Color(1.0, 0.82, 0.3, 0.95) if is_crit else Color(1.0, 0.95, 0.85, 0.9),
				12 if is_crit else 7, 3.2, 0.13)
			hit_any = true

	if hit_any:
		combo_count += 1
		Game.best_combo = maxi(Game.best_combo, combo_count)
		combo_changed.emit(combo_count)
		SFX.play("crit" if _combo_step == 3 else "hit", -3.0, randf_range(0.92, 1.12))
		_shake(_camera, 0.12 if _combo_step == 3 else 0.06)
	else:
		combo_count = 0
		combo_changed.emit(0)

func _try_throw_spear() -> void:
	if _spear_cd > 0.0 or rolling or dead:
		return
	if stamina < 15.0:
		_show_toast("体力不足，无法投矛！")
		return
	stamina = maxf(0.0, stamina - 15.0)
	_spear_cd = _spear_cd_max
	_throw_anim = 0.32

	var aim_dir := -_camera.global_transform.basis.z
	var snap := _find_assist_target(28.0)
	if snap:
		var target_pos := snap.global_position + Vector3(0, 1.15 * snap.scale_factor, 0)
		var to := (target_pos - (global_position + Vector3(0, 1.45, 0))).normalized()
		if to.dot(aim_dir) > 0.72:
			aim_dir = to

	var flat := Vector3(aim_dir.x, 0, aim_dir.z)
	if flat.length_squared() > 0.01:
		_body.rotation.y = atan2(flat.x, flat.z)

	var origin := global_position + Vector3(0, 1.45, 0) + flat.normalized() * 0.65
	BoneSpear.launch(get_tree().current_scene, origin, aim_dir, self, 52.0)
	SFX.play("spear", -4.0, randf_range(0.95, 1.08))
	if _joints.has("back_spear"):
		(_joints["back_spear"] as Node3D).visible = false

func _try_roll(move_dir: Vector3) -> void:
	if rolling or dead or stamina < 22.0:
		return
	stamina = maxf(0.0, stamina - 22.0)
	rolling = true
	_roll_timer = 0.42
	_invuln_timer = 0.45
	_roll_dir = move_dir.normalized() if move_dir.length_squared() > 0.01 else _get_aim_flat_dir()
	_body.rotation.y = atan2(_roll_dir.x, _roll_dir.z)
	SFX.play("roll", -5.0)
	VFX.spawn_dust(get_tree().current_scene, global_position, 9)

func _try_heal() -> void:
	if dead:
		return
	if hp >= max_hp - 1.0:
		_show_toast("生命值已满。")
		return
	if Game.meat <= 0:
		_show_toast("没有生肉了！狩猎野兽获取生肉。")
		return
	Game.meat -= 1
	hp = minf(max_hp, hp + 40.0)
	SFX.play("heal", -4.0)
	VFX.spawn_heal_ring(get_tree().current_scene, global_position)
	VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 2.0, 0), "+40 HP", Color(0.45, 0.98, 0.58), 46)
	_show_toast("食用烤肉，恢复 40 生命！")

func _try_whistle() -> void:
	if dead:
		return
	var wolves := 0
	var target := _find_assist_target(35.0)
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a and a.tamed and not a.dead:
			wolves += 1
			a.rally_to(target)
	if wolves > 0:
		SFX.play("whistle", -4.0)
		VFX.spawn_burst(get_tree().current_scene, global_position + Vector3(0, 1.8, 0), Color(0.4, 0.88, 1.0, 0.9), 8, 2.4, 0.12)
		_show_toast("吹响猎哨！狼群向目标包抄！" if target else "吹响猎哨！狼群归队！")
	else:
		_show_toast("当前没有已驯服的狼伙伴。")

func _try_interact() -> void:
	var best: Animal = null
	var best_d := 3.6
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a.species_id != "wolf" or a.tamed or a.dead:
			continue
		var dd := a.global_position.distance_to(global_position)
		if dd < best_d:
			best_d = dd
			best = a
	if best:
		if Game.meat >= 1:
			Game.meat -= 1
			best.set_tamed(true)
			Game.wolves_tamed += 1
			SFX.play("tame", -3.0)
			VFX.spawn_burst(get_tree().current_scene, best.global_position + Vector3(0, 1.0, 0), Color(0.35, 0.9, 1.0, 0.95), 14, 2.8, 0.14)
			VFX.spawn_floating_text(get_tree().current_scene, best.global_position + Vector3(0, 1.9, 0), "灵魂契约！", Color(0.45, 0.92, 1.0), 48)
			_show_toast("驯服成功！灵魂狼加入了你的狩猎队（%d/3）。" % Game.wolves_tamed)
		else:
			_show_toast("生肉不足！猎杀野兽即可获得生肉。")
	else:
		var main := get_tree().current_scene
		if main and main.has_method("try_enter_gate"):
			main.try_enter_gate()

func _find_assist_target(max_dist: float) -> Animal:
	var best: Animal = null
	var best_score := 9999.0
	var fwd := _get_aim_flat_dir()
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a.dead or a.tamed or a.species_id == "wolf":
			continue
		var to := a.global_position - global_position
		var dist := to.length()
		if dist > max_dist:
			continue
		var dot := fwd.dot(Vector3(to.x, 0, to.z).normalized())
		if dot < 0.15:
			continue
		var score := dist * (1.3 - dot * 0.5)
		if score < best_score:
			best_score = score
			best = a
	return best

func _get_aim_flat_dir() -> Vector3:
	var yaw := _cam_pivot.rotation.y
	return Vector3(-sin(yaw), 0, -cos(yaw)).normalized()

func _show_toast(text: String) -> void:
	var main := get_tree().current_scene
	if main and main.has_method("toast"):
		main.toast(text)

func _shake(cam: Camera3D, power := 0.08) -> void:
	if not cam:
		return
	var tw := create_tween()
	tw.tween_property(cam, "h_offset", power, 0.04)
	tw.tween_property(cam, "h_offset", -power, 0.06)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)

func _physics_process(delta: float) -> void:
	_anim_time += delta
	if _hit_flash > 0.0:
		_hit_flash = maxf(0.0, _hit_flash - delta * 4.5)
		RigBuilder.set_hit_flash(_mats, _hit_flash)

	if dead:
		_animate_rig(delta, 0.0, false)
		return
	if not Game.started:
		_animate_rig(delta, 0.0, false)
		return

	_attack_timer = maxf(0.0, _attack_timer - delta)
	_combo_window = maxf(0.0, _combo_window - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_throw_anim = maxf(0.0, _throw_anim - delta)
	if _spear_cd > 0.0:
		_spear_cd = maxf(0.0, _spear_cd - delta)
		if _spear_cd <= 0.0 and _joints.has("back_spear"):
			(_joints["back_spear"] as Node3D).visible = true
	if _attack_timer <= 0.0:
		attacking = false

	# 输入读取
	var input_dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S): input_dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D): input_dir.x += 1.0

	var e_down := Input.is_physical_key_pressed(KEY_E)
	if e_down and not _e_held: _try_interact()
	_e_held = e_down

	var f_down := Input.is_physical_key_pressed(KEY_F)
	if f_down and not _f_held: _try_heal()
	_f_held = f_down

	var q_down := Input.is_physical_key_pressed(KEY_Q)
	if q_down and not _q_held: _try_throw_spear()
	_q_held = q_down

	var r_down := Input.is_physical_key_pressed(KEY_R)
	if r_down and not _r_held: _try_whistle()
	_r_held = r_down

	var move_dir := Vector3.ZERO
	if input_dir.length_squared() > 0.0:
		input_dir = input_dir.normalized()
		var yaw := _cam_pivot.rotation.y
		var forward := Vector3(-sin(yaw), 0, -cos(yaw))
		var right := Vector3(cos(yaw), 0, -sin(yaw))
		move_dir = (forward * -input_dir.y + right * input_dir.x).normalized()

	var space_down := Input.is_physical_key_pressed(KEY_SPACE)
	if space_down and not _space_held:
		_try_roll(move_dir)
	_space_held = space_down

	if stamina <= 0.5:
		_sprint_exhausted = true
	elif _sprint_exhausted and stamina >= 20.0:
		_sprint_exhausted = false
	var sprinting := Input.is_physical_key_pressed(KEY_SHIFT) and move_dir.length_squared() > 0.01 and not rolling and not attacking and not _sprint_exhausted and stamina > 0.5

	if rolling:
		_roll_timer -= delta
		velocity.x = _roll_dir.x * 13.5
		velocity.z = _roll_dir.z * 13.5
		if _roll_timer <= 0.0:
			rolling = false
	elif attacking:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
	elif move_dir.length_squared() > 0.01:
		var spd := sprint_speed if sprinting else walk_speed
		if sprinting:
			stamina = maxf(0.0, stamina - 18.0 * delta)
		velocity.x = move_toward(velocity.x, move_dir.x * spd, 42.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * spd, 42.0 * delta)
		var target_rot := atan2(move_dir.x, move_dir.z)
		_body.rotation.y = lerp_angle(_body.rotation.y, target_rot, minf(1.0, 14.0 * delta))
		_dust_timer -= delta
		if sprinting and _dust_timer <= 0.0:
			_dust_timer = 0.24
			VFX.spawn_dust(get_tree().current_scene, global_position, 3)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 36.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 36.0 * delta)

	if not sprinting and not rolling and not attacking:
		stamina = minf(max_stamina, stamina + 24.0 * delta)

	# 重力与地形贴合
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	else:
		velocity.y = -0.5

	move_and_slide()

	# 边界约束与安全防穿透
	var flat_pos := Vector2(global_position.x, global_position.z)
	if flat_pos.length() > 94.0:
		flat_pos = flat_pos.normalized() * 94.0
		global_position.x = flat_pos.x
		global_position.z = flat_pos.y
	var main := get_tree().current_scene
	if main and main.has_method("get_terrain_height"):
		var gy: float = main.get_terrain_height(global_position.x, global_position.z)
		if global_position.y < gy - 0.15:
			global_position.y = gy

	# 动态战斗 FOV
	var target_fov := 74.0 if (sprinting or rolling) else 66.0
	_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, 7.0 * delta))

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	_animate_rig(delta, horiz_speed, sprinting)

func _animate_rig(_delta: float, horiz_speed: float, sprinting: bool) -> void:
	var hips := _joints.get("hips") as Node3D
	var torso := _joints.get("torso") as Node3D
	var head := _joints.get("head") as Node3D
	var arm_l := _joints.get("arm_l") as Node3D
	var arm_r := _joints.get("arm_r") as Node3D
	var forearm_r := _joints.get("forearm_r") as Node3D
	var leg_l := _joints.get("leg_l") as Node3D
	var leg_r := _joints.get("leg_r") as Node3D
	var scarf_1 := _joints.get("scarf_1") as Node3D
	var scarf_2 := _joints.get("scarf_2") as Node3D
	if not hips:
		return

	if dead:
		hips.position.y = lerpf(hips.position.y, 0.25, 0.12)
		hips.rotation.x = lerpf(hips.rotation.x, -PI * 0.48, 0.12)
		return

	# 围巾随风/速度飘动
	if scarf_1 and scarf_2:
		var wind := 0.22 + clampf(horiz_speed / 10.0, 0.0, 1.0) * 0.85
		scarf_1.rotation.x = -wind + sin(_anim_time * 7.5) * 0.16
		scarf_2.rotation.x = -wind * 0.6 + cos(_anim_time * 9.0) * 0.22

	if rolling:
		var p := 1.0 - (_roll_timer / 0.42)
		hips.position.y = 0.65
		hips.rotation.x = p * TAU
		torso.rotation = Vector3(0.4, 0, 0)
		return

	hips.rotation.x = lerpf(hips.rotation.x, 0.0, 0.25)

	# 奔跑/待机腿部与躯干动画
	if horiz_speed > 0.4:
		var freq := 12.5 if sprinting else 9.0
		var swing := 0.95 if sprinting else 0.65
		var s := sin(_anim_time * freq)
		hips.position.y = 0.88 + absf(cos(_anim_time * freq)) * (0.10 if sprinting else 0.06)
		torso.rotation.x = 0.24 if sprinting else 0.10
		torso.rotation.y = s * 0.12
		leg_l.rotation.x = s * swing
		leg_r.rotation.x = -s * swing
		arm_l.rotation.x = -s * swing * 0.85
		if not attacking and _throw_anim <= 0.0:
			arm_r.rotation.x = s * swing * 0.75
			forearm_r.rotation.x = -0.35
	else:
		var breath := sin(_anim_time * 2.6)
		hips.position.y = 0.88 + breath * 0.025
		torso.rotation.x = breath * 0.03
		torso.rotation.y = lerpf(torso.rotation.y, 0.0, 0.15)
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, 0.18)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, 0.18)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.08, 0.18)
		if not attacking and _throw_anim <= 0.0:
			arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.15, 0.18)
			forearm_r.rotation.x = lerpf(forearm_r.rotation.x, -0.30, 0.18)

	if head:
		head.rotation.y = sin(_anim_time * 1.1) * 0.06 if horiz_speed < 0.4 else 0.0

	# 3 段近战挥刀关节动画
	if attacking:
		var t := 1.0 - (_attack_timer / maxf(0.01, _attack_dur))
		match _combo_step:
			1:
				torso.rotation.y = lerpf(-0.65, 0.85, t)
				arm_r.rotation = Vector3(lerpf(-1.2, -0.4, t), lerpf(-0.9, 1.1, t), -0.5)
				forearm_r.rotation.x = -0.35
			2:
				torso.rotation.y = lerpf(0.85, -0.75, t)
				arm_r.rotation = Vector3(lerpf(-0.5, -1.3, t), lerpf(1.1, -0.9, t), -0.3)
				forearm_r.rotation.x = -0.45
			_:
				torso.rotation.x = lerpf(-0.35, 0.55, t)
				torso.rotation.y = 0.0
				arm_r.rotation = Vector3(lerpf(-2.6, 0.5, t), 0.0, -0.15)
				arm_l.rotation.x = lerpf(-2.1, 0.3, t)
				forearm_r.rotation.x = -0.2
	elif _throw_anim > 0.0:
		var t := 1.0 - (_throw_anim / 0.32)
		torso.rotation.y = lerpf(-0.5, 0.6, t)
		arm_r.rotation = Vector3(lerpf(-2.2, 0.25, t), 0.0, -0.2)

func take_damage(amount: float) -> void:
	if dead:
		return
	if _invuln_timer > 0.0:
		if rolling:
			# 翻滚无敌帧内触发完美闪避奖励
			stamina = minf(max_stamina, stamina + 28.0)
			SFX.play("crit", -5.0, 1.25)
			VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 2.1, 0), "完美闪避！", Color(0.55, 0.95, 1.0), 46)
		return
	hp = maxf(0.0, hp - amount)
	_hit_flash = 1.0
	_invuln_timer = 0.45
	combo_count = 0
	combo_changed.emit(0)
	SFX.play("hurt", -2.0)
	_shake(_camera, 0.14)
	VFX.spawn_floating_text(get_tree().current_scene, global_position + Vector3(0, 1.9, 0), "-%d" % int(amount), Color(1.0, 0.35, 0.32), 46)
	if hp <= 0.0:
		dead = true
		_show_toast("Alex 倒下了……按 R 键重振旗鼓！")
		died.emit()

func get_hp_ratio() -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

func get_stamina_ratio() -> float:
	return clampf(stamina / max_stamina, 0.0, 1.0)

func get_spear_ready_ratio() -> float:
	return clampf(1.0 - _spear_cd / _spear_cd_max, 0.0, 1.0)
