class_name RigBuilder
extends RefCounted
## 多关节 3D 角色与史前巨兽骨骼装配工厂（全套宫崎骏 Toon Shader 着色）。
## 返回 {"root": Node3D, "joints": Dictionary, "materials": Array[ShaderMaterial]}。

const TOON_SHADER := preload("res://shaders/ghibli_toon.gdshader")

static func make_toon_mat(color: Color, mats: Array, emission := Color.BLACK, emit_power := 0.0, spec := 0.12) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SHADER
	sm.set_shader_parameter("albedo_color", color)
	sm.set_shader_parameter("emission_color", emission)
	sm.set_shader_parameter("emission_strength", emit_power)
	sm.set_shader_parameter("specular_strength", spec)
	mats.append(sm)
	return sm

static func set_hit_flash(mats: Array, amount: float) -> void:
	for m in mats:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("hit_flash", amount)

static func _add_mesh(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material,
		scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _joint(parent: Node3D, jname: String, pos: Vector3, joints: Dictionary) -> Node3D:
	var n := Node3D.new()
	n.name = jname
	n.position = pos
	parent.add_child(n)
	joints[jname] = n
	return n

static func _box(w: float, h: float, l: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, l)
	return b

static func _cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 6
	return c

static func _cyl(r_bot: float, h: float, r_top := -1.0, seg := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r_bot
	c.top_radius = r_bot if r_top < 0.0 else r_top
	c.height = h
	c.radial_segments = seg
	return c

static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 8
	return s

static func _add_eyes(head: Node3D, x_off: float, y_off: float, z_off: float, r: float, mats: Array, iris_col := Color(0.12, 0.10, 0.08)) -> void:
	var white_m := make_toon_mat(Color(0.96, 0.95, 0.92), mats, Color.BLACK, 0.0, 0.35)
	var iris_m := make_toon_mat(iris_col, mats, Color.BLACK, 0.0, 0.55)
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _sph(r), Vector3(x_off * sx, y_off, z_off), white_m, Vector3(1.0, 1.0, 0.55))
		_add_mesh(head, _sph(r * 0.62), Vector3(x_off * sx, y_off, z_off + r * 0.35), iris_m, Vector3(1.0, 1.0, 0.5))

# ==================== 主角 Alex ====================

static func build_alex() -> Dictionary:
	var root := Node3D.new()
	var joints: Dictionary = {}
	var mats: Array = []

	var skin := make_toon_mat(Color(0.95, 0.78, 0.62), mats)
	var tunic := make_toon_mat(Color(0.28, 0.50, 0.36), mats)       # 幽灵公主风森林绿
	var scarf_m := make_toon_mat(Color(0.84, 0.28, 0.22), mats)     # 飘逸绯红围巾
	var leather := make_toon_mat(Color(0.42, 0.28, 0.18), mats)
	var pants := make_toon_mat(Color(0.32, 0.30, 0.28), mats)
	var fur := make_toon_mat(Color(0.86, 0.82, 0.74), mats)
	var hair := make_toon_mat(Color(0.18, 0.14, 0.12), mats)
	var bone := make_toon_mat(Color(0.90, 0.86, 0.74), mats)
	var flint := make_toon_mat(Color(0.45, 0.56, 0.68), mats, Color(0.25, 0.55, 0.85), 0.35, 0.55)

	var hips := _joint(root, "hips", Vector3(0, 0.88, 0), joints)
	_add_mesh(hips, _cyl(0.23, 0.22, 0.25), Vector3(0, 0.0, 0), leather)

	# 躯干
	var torso := _joint(hips, "torso", Vector3(0, 0.10, 0), joints)
	_add_mesh(torso, _cap(0.24, 0.64), Vector3(0, 0.28, 0), tunic, Vector3(1.05, 1.0, 0.85))
	_add_mesh(torso, _box(0.08, 0.52, 0.44), Vector3(0, 0.28, 0), leather, Vector3.ONE, Vector3(0, 0, 0.42))
	# 毛领护肩
	_add_mesh(torso, _cyl(0.31, 0.13, 0.27), Vector3(0, 0.54, 0), fur)
	# 绯红围巾（两段可摆动）
	_add_mesh(torso, _cyl(0.22, 0.11, 0.22), Vector3(0, 0.58, 0), scarf_m)
	var scarf_1 := _joint(torso, "scarf_1", Vector3(0, 0.55, -0.20), joints)
	_add_mesh(scarf_1, _box(0.22, 0.04, 0.42), Vector3(0, -0.08, -0.18), scarf_m, Vector3.ONE, Vector3(-0.35, 0, 0))
	var scarf_2 := _joint(scarf_1, "scarf_2", Vector3(0, -0.16, -0.36), joints)
	_add_mesh(scarf_2, _box(0.18, 0.03, 0.44), Vector3(0, -0.06, -0.20), scarf_m, Vector3.ONE, Vector3(-0.25, 0, 0))

	# 背负骨矛（投掷时会暂时隐藏）
	var back_spear := _joint(torso, "back_spear", Vector3(-0.08, 0.35, -0.24), joints)
	back_spear.rotation = Vector3(0.0, 0.0, -0.45)
	_add_mesh(back_spear, _cyl(0.028, 1.55, 0.022), Vector3(0, 0, 0), leather)
	_add_mesh(back_spear, _cyl(0.06, 0.28, 0.0, 6), Vector3(0, 0.88, 0), flint)

	# 头部
	var head := _joint(torso, "head", Vector3(0, 0.68, 0), joints)
	_add_mesh(head, _sph(0.21), Vector3(0, 0.14, 0), skin)
	_add_mesh(head, _sph(0.225), Vector3(0, 0.19, -0.03), hair, Vector3(1.04, 0.82, 1.05))
	# 刘海与发束
	_add_mesh(head, _cyl(0.05, 0.18, 0.0), Vector3(-0.12, 0.24, 0.15), hair, Vector3.ONE, Vector3(0.5, 0, 0.4))
	_add_mesh(head, _cyl(0.05, 0.18, 0.0), Vector3(0.12, 0.24, 0.15), hair, Vector3.ONE, Vector3(0.5, 0, -0.4))
	_add_mesh(head, _cyl(0.215, 0.05, 0.215), Vector3(0, 0.23, 0), scarf_m)  # 猎人头带
	_add_eyes(head, 0.078, 0.15, 0.18, 0.034, mats, Color(0.16, 0.22, 0.18))

	# 左臂
	var arm_l := _joint(torso, "arm_l", Vector3(-0.32, 0.50, 0), joints)
	_add_mesh(arm_l, _cap(0.075, 0.34), Vector3(0, -0.16, 0), tunic)
	var forearm_l := _joint(arm_l, "forearm_l", Vector3(0, -0.32, 0), joints)
	_add_mesh(forearm_l, _cap(0.062, 0.30), Vector3(0, -0.14, 0), skin)
	_add_mesh(forearm_l, _cyl(0.072, 0.12, 0.068), Vector3(0, -0.10, 0), leather)

	# 右臂 + 燧石猎刀
	var arm_r := _joint(torso, "arm_r", Vector3(0.32, 0.50, 0), joints)
	_add_mesh(arm_r, _cap(0.075, 0.34), Vector3(0, -0.16, 0), tunic)
	var forearm_r := _joint(arm_r, "forearm_r", Vector3(0, -0.32, 0), joints)
	_add_mesh(forearm_r, _cap(0.062, 0.30), Vector3(0, -0.14, 0), skin)
	_add_mesh(forearm_r, _cyl(0.072, 0.12, 0.068), Vector3(0, -0.10, 0), leather)

	var weapon := _joint(forearm_r, "weapon", Vector3(0.0, -0.28, 0.08), joints)
	_add_mesh(weapon, _cyl(0.028, 0.26), Vector3(0, 0, 0.04), bone, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_add_mesh(weapon, _box(0.035, 0.11, 0.58), Vector3(0, 0.02, 0.40), flint)
	_add_mesh(weapon, _cyl(0.06, 0.22, 0.0, 4), Vector3(0, 0.02, 0.78), flint, Vector3(0.4, 1.0, 1.0), Vector3(PI * 0.5, 0, 0))

	# 左右腿 + 毛边猎靴
	for side in [["leg_l", -0.13], ["leg_r", 0.13]]:
		var leg := _joint(hips, side[0], Vector3(side[1], -0.05, 0), joints)
		_add_mesh(leg, _cap(0.095, 0.46), Vector3(0, -0.22, 0), pants)
		var shin := _joint(leg, str(side[0]) + "_shin", Vector3(0, -0.44, 0), joints)
		_add_mesh(shin, _cap(0.082, 0.42), Vector3(0, -0.20, 0), leather)
		_add_mesh(shin, _cyl(0.095, 0.09, 0.095), Vector3(0, -0.04, 0), fur)
		_add_mesh(shin, _box(0.14, 0.10, 0.26), Vector3(0, -0.39, 0.05), leather)

	return {"root": root, "joints": joints, "materials": mats}

# ==================== 8 种史前巨兽多关节模型 ====================

static func build_animal(species_id: String, d: Dictionary) -> Dictionary:
	var root := Node3D.new()
	var joints: Dictionary = {}
	var mats: Array = []

	var body_m := make_toon_mat(d["color"], mats)
	var belly_m := make_toon_mat(d["belly"], mats)
	var accent_m := make_toon_mat(d["accent"], mats, Color.BLACK, 0.0, 0.35)
	var dark_m := make_toon_mat((d["color"] as Color).darkened(0.35), mats)

	match species_id:
		"wolf":
			_build_wolf(root, joints, mats, body_m, belly_m, dark_m)
		"mammoth":
			_build_mammoth(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"woolly_rhino":
			_build_rhino(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"aurochs":
			_build_aurochs(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"short_face_bear":
			_build_bear(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"ground_sloth":
			_build_sloth(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"saber_tooth":
			_build_saber(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		"megalania":
			_build_megalania(root, joints, mats, body_m, belly_m, accent_m, dark_m)
		_:
			_build_wolf(root, joints, mats, body_m, belly_m, dark_m)

	return {"root": root, "joints": joints, "materials": mats}

static func _add_quad_legs(hips: Node3D, joints: Dictionary, x_off: float, z_front: float, z_back: float,
		y_hip: float, r_up: float, len_up: float, mat: Material, hoof_mat: Material) -> void:
	var defs := [
		["leg_fl", -x_off, z_front],
		["leg_fr", x_off, z_front],
		["leg_bl", -x_off, z_back],
		["leg_br", x_off, z_back],
	]
	for item in defs:
		var leg := _joint(hips, item[0], Vector3(item[1], y_hip, item[2]), joints)
		_add_mesh(leg, _cap(r_up, len_up), Vector3(0, -len_up * 0.48, 0), mat)
		_add_mesh(leg, _cyl(r_up * 0.9, len_up * 0.25, r_up * 0.78), Vector3(0, -len_up * 0.9, 0), hoof_mat)

static func _build_wolf(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 0.72, 0), joints)
	_add_mesh(hips, _cap(0.28, 1.15), Vector3(0, 0, 0), body_m, Vector3(0.9, 0.95, 1.0), Vector3(PI * 0.5, 0, 0))
	_add_mesh(hips, _cap(0.22, 0.85), Vector3(0, -0.09, 0.05), belly_m, Vector3(0.85, 0.85, 1.0), Vector3(PI * 0.5, 0, 0))

	# 灵魂狼发光项圈（驯服后点亮）
	var collar := _joint(hips, "spirit_collar", Vector3(0, 0.14, 0.52), joints)
	var glow_m := make_toon_mat(Color(0.35, 0.88, 1.0), mats, Color(0.25, 0.82, 1.0), 2.4, 0.5)
	_add_mesh(collar, _cyl(0.24, 0.08, 0.24), Vector3.ZERO, glow_m, Vector3.ONE, Vector3(0.5, 0, 0))
	collar.visible = false

	var head := _joint(hips, "head", Vector3(0, 0.20, 0.62), joints)
	_add_mesh(head, _sph(0.23), Vector3(0, 0.05, 0.12), body_m, Vector3(0.95, 0.9, 1.1))
	_add_mesh(head, _box(0.18, 0.15, 0.34), Vector3(0, 0.0, 0.34), belly_m)
	_add_mesh(head, _sph(0.045), Vector3(0, 0.03, 0.51), dark_m)
	_add_mesh(head, _cyl(0.06, 0.22, 0.0, 6), Vector3(-0.13, 0.28, 0.08), body_m, Vector3.ONE, Vector3(0, 0, 0.2))
	_add_mesh(head, _cyl(0.06, 0.22, 0.0, 6), Vector3(0.13, 0.28, 0.08), body_m, Vector3.ONE, Vector3(0, 0, -0.2))
	_add_eyes(head, 0.11, 0.11, 0.28, 0.038, mats, Color(0.92, 0.72, 0.18))

	var tail := _joint(hips, "tail", Vector3(0, 0.08, -0.62), joints)
	_add_mesh(tail, _cap(0.08, 0.55), Vector3(0, -0.08, -0.24), body_m, Vector3.ONE, Vector3(1.15, 0, 0))
	var tail_tip := _joint(tail, "tail_tip", Vector3(0, -0.18, -0.48), joints)
	_add_mesh(tail_tip, _cyl(0.075, 0.28, 0.02), Vector3(0, -0.05, -0.12), belly_m, Vector3.ONE, Vector3(1.2, 0, 0))

	_add_quad_legs(hips, joints, 0.18, 0.42, -0.42, -0.05, 0.075, 0.66, body_m, dark_m)

static func _build_mammoth(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, tusk_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 1.55, 0), joints)
	_add_mesh(hips, _sph(1.05), Vector3(0, 0.15, -0.15), body_m, Vector3(0.95, 1.0, 1.42))
	_add_mesh(hips, _sph(0.88), Vector3(0, 0.45, 0.65), body_m, Vector3(0.98, 1.1, 0.95)) # 标志性拱背
	_add_mesh(hips, _sph(0.82), Vector3(0, -0.15, 0.0), belly_m, Vector3(0.92, 0.72, 1.25))

	var head := _joint(hips, "head", Vector3(0, 0.45, 1.38), joints)
	_add_mesh(head, _sph(0.68), Vector3(0, 0.12, 0.25), body_m, Vector3(0.92, 1.15, 1.0))
	_add_mesh(head, _sph(0.42), Vector3(0, 0.68, 0.18), body_m) # 穹顶头冠
	# 耳朵
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _box(0.10, 0.62, 0.48), Vector3(0.62 * sx, 0.18, 0.05), dark_m, Vector3.ONE, Vector3(0, 0.35 * sx, 0.2 * sx))
	_add_eyes(head, 0.45, 0.20, 0.68, 0.075, mats, Color(0.15, 0.10, 0.08))

	# 巨大弧形象牙
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _cyl(0.11, 1.25, 0.07), Vector3(0.38 * sx, -0.25, 0.75), tusk_m, Vector3.ONE, Vector3(1.25, 0, 0.32 * sx))
		_add_mesh(head, _cyl(0.075, 1.15, 0.015), Vector3(0.66 * sx, -0.35, 1.72), tusk_m, Vector3.ONE, Vector3(0.55, 0, -0.45 * sx))

	# 两段可摆动长鼻
	var trunk_0 := _joint(head, "trunk_0", Vector3(0, -0.15, 0.85), joints)
	_add_mesh(trunk_0, _cyl(0.24, 0.95, 0.17), Vector3(0, -0.42, 0.15), body_m, Vector3.ONE, Vector3(0.35, 0, 0))
	var trunk_1 := _joint(trunk_0, "trunk_1", Vector3(0, -0.82, 0.32), joints)
	_add_mesh(trunk_1, _cyl(0.17, 0.88, 0.09), Vector3(0, -0.38, -0.04), dark_m, Vector3.ONE, Vector3(-0.25, 0, 0))

	var tail := _joint(hips, "tail", Vector3(0, 0.10, -1.52), joints)
	_add_mesh(tail, _cyl(0.07, 0.78, 0.03), Vector3(0, -0.35, -0.10), dark_m, Vector3.ONE, Vector3(0.25, 0, 0))

	_add_quad_legs(hips, joints, 0.62, 0.88, -0.92, -0.10, 0.30, 1.45, body_m, dark_m)

static func _build_rhino(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, horn_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 1.18, 0), joints)
	_add_mesh(hips, _sph(0.86), Vector3(0, 0.05, -0.05), body_m, Vector3(0.92, 0.95, 1.55))
	_add_mesh(hips, _sph(0.62), Vector3(0, 0.42, 0.68), body_m)
	_add_mesh(hips, _sph(0.72), Vector3(0, -0.18, 0.0), belly_m, Vector3(0.88, 0.65, 1.35))

	var head := _joint(hips, "head", Vector3(0, 0.15, 1.28), joints)
	_add_mesh(head, _box(0.68, 0.62, 0.95), Vector3(0, -0.05, 0.38), body_m)
	_add_mesh(head, _cyl(0.11, 0.95, 0.015), Vector3(0, 0.38, 0.78), horn_m, Vector3.ONE, Vector3(0.45, 0, 0))
	_add_mesh(head, _cyl(0.08, 0.45, 0.015), Vector3(0, 0.32, 0.42), horn_m, Vector3.ONE, Vector3(0.25, 0, 0))
	_add_eyes(head, 0.34, 0.10, 0.46, 0.055, mats)

	var tail := _joint(hips, "tail", Vector3(0, 0.10, -1.32), joints)
	_add_mesh(tail, _cyl(0.05, 0.55, 0.02), Vector3(0, -0.25, -0.08), dark_m, Vector3.ONE, Vector3(0.25, 0, 0))
	_add_quad_legs(hips, joints, 0.52, 0.78, -0.78, -0.12, 0.24, 1.06, body_m, dark_m)

static func _build_aurochs(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, horn_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 1.15, 0), joints)
	_add_mesh(hips, _cap(0.62, 1.95), Vector3(0, 0.05, 0), body_m, Vector3(0.9, 1.02, 1.0), Vector3(PI * 0.5, 0, 0))
	_add_mesh(hips, _sph(0.64), Vector3(0, 0.28, 0.65), dark_m, Vector3(0.95, 1.05, 0.9))
	_add_mesh(hips, _cap(0.48, 1.5), Vector3(0, -0.18, 0), belly_m, Vector3(0.88, 0.7, 1.0), Vector3(PI * 0.5, 0, 0))

	var head := _joint(hips, "head", Vector3(0, 0.25, 1.15), joints)
	_add_mesh(head, _box(0.54, 0.54, 0.72), Vector3(0, 0.0, 0.30), body_m)
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _cyl(0.075, 0.75, 0.015), Vector3(0.38 * sx, 0.28, 0.32), horn_m, Vector3.ONE, Vector3(0.45, 0, -0.95 * sx))
	_add_eyes(head, 0.27, 0.12, 0.42, 0.05, mats)

	var tail := _joint(hips, "tail", Vector3(0, 0.18, -1.12), joints)
	_add_mesh(tail, _cyl(0.04, 0.68, 0.02), Vector3(0, -0.32, -0.06), dark_m, Vector3.ONE, Vector3(0.2, 0, 0))
	_add_quad_legs(hips, joints, 0.40, 0.72, -0.72, -0.08, 0.17, 1.06, body_m, dark_m)

static func _build_bear(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, claw_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 1.15, 0), joints)
	_add_mesh(hips, _sph(0.84), Vector3(0, 0.05, -0.05), body_m, Vector3(0.95, 0.96, 1.42))
	_add_mesh(hips, _sph(0.72), Vector3(0, 0.32, 0.62), dark_m)
	_add_mesh(hips, _sph(0.68), Vector3(0, -0.14, 0.1), belly_m, Vector3(0.85, 0.7, 1.2))

	var head := _joint(hips, "head", Vector3(0, 0.28, 1.18), joints)
	_add_mesh(head, _sph(0.46), Vector3(0, 0.05, 0.20), body_m, Vector3(1.05, 0.95, 1.05))
	_add_mesh(head, _box(0.32, 0.26, 0.38), Vector3(0, -0.06, 0.56), belly_m)
	_add_mesh(head, _sph(0.075), Vector3(0, -0.02, 0.76), dark_m)
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _sph(0.14), Vector3(0.30 * sx, 0.40, 0.12), body_m)
	_add_eyes(head, 0.22, 0.14, 0.52, 0.052, mats, Color(0.75, 0.25, 0.12))

	var tail := _joint(hips, "tail", Vector3(0, 0.08, -1.18), joints)
	_add_mesh(tail, _sph(0.16), Vector3(0, 0, -0.08), dark_m)
	_add_quad_legs(hips, joints, 0.54, 0.74, -0.72, -0.10, 0.24, 1.05, body_m, claw_m)

static func _build_sloth(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, claw_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 1.02, 0), joints)
	_add_mesh(hips, _sph(0.88), Vector3(0, 0.08, -0.15), body_m, Vector3(1.02, 0.92, 1.38))
	_add_mesh(hips, _sph(0.74), Vector3(0, -0.16, 0.05), belly_m, Vector3(0.95, 0.72, 1.18))

	var head := _joint(hips, "head", Vector3(0, 0.30, 1.12), joints)
	_add_mesh(head, _sph(0.36), Vector3(0, 0.06, 0.18), body_m)
	_add_mesh(head, _box(0.24, 0.20, 0.28), Vector3(0, -0.02, 0.44), belly_m)
	_add_eyes(head, 0.18, 0.12, 0.42, 0.045, mats)

	var tail := _joint(hips, "tail", Vector3(0, -0.05, -1.22), joints)
	_add_mesh(tail, _cyl(0.22, 0.65, 0.08), Vector3(0, -0.22, -0.25), dark_m, Vector3.ONE, Vector3(0.75, 0, 0))
	_add_quad_legs(hips, joints, 0.56, 0.72, -0.75, -0.08, 0.22, 0.94, body_m, claw_m)

static func _build_saber(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, fang_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 0.80, 0), joints)
	_add_mesh(hips, _cap(0.30, 1.32), Vector3(0, 0, 0), body_m, Vector3(0.92, 0.96, 1.0), Vector3(PI * 0.5, 0, 0))
	_add_mesh(hips, _cap(0.24, 1.02), Vector3(0, -0.10, 0.05), belly_m, Vector3(0.86, 0.82, 1.0), Vector3(PI * 0.5, 0, 0))

	var head := _joint(hips, "head", Vector3(0, 0.20, 0.74), joints)
	_add_mesh(head, _sph(0.28), Vector3(0, 0.04, 0.16), body_m, Vector3(1.02, 0.92, 1.08))
	_add_mesh(head, _box(0.22, 0.18, 0.28), Vector3(0, -0.04, 0.38), belly_m)
	# 标志性双剑齿
	for sx in [-1.0, 1.0]:
		_add_mesh(head, _cyl(0.032, 0.34, 0.006), Vector3(0.09 * sx, -0.22, 0.44), fang_m, Vector3.ONE, Vector3(0.18, 0, 0))
		_add_mesh(head, _sph(0.085), Vector3(0.18 * sx, 0.27, 0.10), dark_m)
	_add_eyes(head, 0.14, 0.10, 0.36, 0.045, mats, Color(0.96, 0.68, 0.14))

	var tail := _joint(hips, "tail", Vector3(0, 0.08, -0.72), joints)
	_add_mesh(tail, _cap(0.065, 0.68), Vector3(0, -0.04, -0.32), body_m, Vector3.ONE, Vector3(1.35, 0, 0))
	var tail_tip := _joint(tail, "tail_tip", Vector3(0, -0.12, -0.64), joints)
	_add_mesh(tail_tip, _cap(0.055, 0.45), Vector3(0, 0.06, -0.18), dark_m, Vector3.ONE, Vector3(1.15, 0, 0))
	_add_quad_legs(hips, joints, 0.22, 0.50, -0.50, -0.06, 0.095, 0.74, body_m, dark_m)

static func _build_megalania(root: Node3D, joints: Dictionary, mats: Array, body_m: Material, belly_m: Material, crest_m: Material, dark_m: Material) -> void:
	var hips := _joint(root, "hips", Vector3(0, 0.66, 0), joints)
	_add_mesh(hips, _cap(0.42, 2.25), Vector3(0, 0.02, 0), body_m, Vector3(1.15, 0.72, 1.0), Vector3(PI * 0.5, 0, 0))
	_add_mesh(hips, _cap(0.35, 1.90), Vector3(0, -0.12, 0), belly_m, Vector3(1.08, 0.52, 1.0), Vector3(PI * 0.5, 0, 0))
	# 背部奇幻骨棘
	for i in 6:
		_add_mesh(hips, _cyl(0.07, 0.26, 0.0, 5), Vector3(0, 0.34, -0.85 + float(i) * 0.34), crest_m)

	var head := _joint(hips, "head", Vector3(0, 0.14, 1.25), joints)
	_add_mesh(head, _box(0.56, 0.36, 0.92), Vector3(0, 0.04, 0.42), body_m)
	_add_mesh(head, _box(0.44, 0.14, 0.82), Vector3(0, -0.16, 0.40), belly_m)
	_add_eyes(head, 0.26, 0.14, 0.52, 0.058, mats, Color(0.98, 0.42, 0.10))

	var tail := _joint(hips, "tail", Vector3(0, 0.02, -1.25), joints)
	_add_mesh(tail, _cyl(0.28, 1.45, 0.14), Vector3(0, -0.02, -0.70), body_m, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	var tail_tip := _joint(tail, "tail_tip", Vector3(0, -0.02, -1.42), joints)
	_add_mesh(tail_tip, _cyl(0.14, 1.35, 0.02), Vector3(0, 0.0, -0.65), dark_m, Vector3.ONE, Vector3(PI * 0.5, 0, 0))
	_add_quad_legs(hips, joints, 0.55, 0.78, -0.78, -0.08, 0.14, 0.62, body_m, dark_m)
