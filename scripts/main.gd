extends Node3D
## 关卡管理器：按 Game.level_index 构建营地/极地/高山/雨林场景，
## 管理环境、道具、动物布点、骨门与 HUD。

const BIOME_STYLE := {
	Game.Biome.CAMP: {
		"sky_top": Color(0.55, 0.65, 0.8), "sky_horizon": Color(0.95, 0.85, 0.65),
		"ground": Color(0.55, 0.5, 0.4), "fog": Color(0.9, 0.82, 0.68),
		"fog_density": 0.008, "sun": Color(1.0, 0.9, 0.75), "sun_energy": 1.2,
		"ambient": Color(0.6, 0.55, 0.5),
	},
	Game.Biome.POLAR: {
		"sky_top": Color(0.45, 0.65, 0.85), "sky_horizon": Color(0.85, 0.9, 0.95),
		"ground": Color(0.9, 0.92, 0.95), "fog": Color(0.85, 0.9, 0.95),
		"fog_density": 0.012, "sun": Color(0.9, 0.95, 1.0), "sun_energy": 1.0,
		"ambient": Color(0.7, 0.78, 0.85),
	},
	Game.Biome.MOUNTAIN: {
		"sky_top": Color(0.5, 0.6, 0.75), "sky_horizon": Color(0.8, 0.85, 0.9),
		"ground": Color(0.45, 0.48, 0.42), "fog": Color(0.75, 0.8, 0.85),
		"fog_density": 0.01, "sun": Color(0.95, 0.9, 0.8), "sun_energy": 1.1,
		"ambient": Color(0.6, 0.62, 0.65),
	},
	Game.Biome.RAINFOREST: {
		"sky_top": Color(0.35, 0.6, 0.5), "sky_horizon": Color(0.75, 0.85, 0.6),
		"ground": Color(0.3, 0.5, 0.28), "fog": Color(0.6, 0.75, 0.55),
		"fog_density": 0.018, "sun": Color(0.85, 0.95, 0.7), "sun_energy": 1.0,
		"ambient": Color(0.55, 0.65, 0.5),
	},
}

var kills := 0
var quota := 0
var gate_open := false
var _gate: Node3D
var _hud: CanvasLayer
var _toast_label: Label
var _quota_label: Label
var _meat_label: Label
var _hint_label: Label
var _hp_bar: ColorRect
var _title_label: Label
var _player: Player
var _ending := false

func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_props()
	_spawn_entities()
	_build_hud()
	_build_gate()

func _build_environment() -> void:
	var lvl: Dictionary = Game.current()
	var st: Dictionary = BIOME_STYLE[lvl["biome"]]

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = st["sky_top"]
	sky_mat.sky_horizon_color = st["sky_horizon"]
	sky_mat.ground_bottom_color = st["ground"]
	sky_mat.ground_horizon_color = st["sky_horizon"]
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = st["fog"]
	env.fog_density = st["fog_density"]
	env.fog_sky_affect = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = st["sun"]
	sun.light_energy = st["sun_energy"]
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = st["ambient"]
	fill.light_energy = 0.4
	fill.rotation_degrees = Vector3(30, 140, 0)
	add_child(fill)

func _build_ground() -> void:
	var lvl: Dictionary = Game.current()
	var st: Dictionary = BIOME_STYLE[lvl["biome"]]
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	plane.subdivide_width = 40
	plane.subdivide_depth = 40
	ground.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = st["ground"]
	m.roughness = 1.0
	ground.material_override = m
	add_child(ground)
	# 中央营地区域压平视觉：放一个浅色圆形空地
	var clearing := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 14
	cyl.bottom_radius = 14
	cyl.height = 0.05
	cyl.radial_segments = 24
	clearing.mesh = cyl
	clearing.position.y = 0.03
	var cm := StandardMaterial3D.new()
	cm.albedo_color = st["ground"].lightened(0.12)
	cm.roughness = 1.0
	clearing.material_override = cm
	add_child(clearing)

func _mat(c: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _box(w: float, h: float, l: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, l)
	return b

func _cyl(r: float, h: float, top := -1.0, seg := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0 else top
	c.height = h
	c.radial_segments = seg
	return c

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 6
	return s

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

func _build_props() -> void:
	var lvl: Dictionary = Game.current()
	match int(lvl["biome"]):
		Game.Biome.CAMP:
			_build_bone_hut(Vector3(0, 0, -12))
			for i in 6:
				_scatter_tree(randf_range(20, 80), randf_range(-80, 80), "pine")
			for i in 4:
				_scatter_tree(randf_range(15, 60), randf_range(-60, 60), "broad")
		Game.Biome.POLAR:
			for i in 14:
				_scatter_tree(randf_range(18, 85), randf_range(-85, 85), "pine")
			for i in 10:
				_scatter_rock(randf_range(15, 85), randf_range(-85, 85))
			for i in 6:
				_scatter_ice(randf_range(20, 80), randf_range(-80, 80))
		Game.Biome.MOUNTAIN:
			for i in 12:
				_scatter_tree(randf_range(18, 85), randf_range(-85, 85), "pine")
			for i in 14:
				_scatter_rock(randf_range(15, 85), randf_range(-85, 85))
			for i in 4:
				_scatter_mountain(randf_range(60, 90), randf_range(-90, 90))
		Game.Biome.RAINFOREST:
			for i in 22:
				_scatter_tree(randf_range(16, 85), randf_range(-85, 85), "broad")
			for i in 12:
				_scatter_tree(randf_range(20, 80), randf_range(-80, 80), "palm")
			for i in 10:
				_scatter_rock(randf_range(15, 80), randf_range(-80, 80))

func _scatter_tree(r_min: float, r_max: float, kind: String) -> void:
	var ang := randf() * TAU
	var r := randf_range(r_min, r_max)
	var pos := Vector3(cos(ang) * r, 0, sin(ang) * r)
	var tree := Node3D.new()
	tree.position = pos
	match kind:
		"pine":
			_part(tree, _cyl(0.25, 2.0), Vector3(0, 1.0, 0), Color(0.4, 0.3, 0.2))
			var greens := [Color(0.2, 0.45, 0.3), Color(0.25, 0.5, 0.32), Color(0.18, 0.4, 0.28)]
			for i in 3:
				var s := 2.2 - i * 0.5
				_part(tree, _cyl(0.1, 1.6, s), Vector3(0, 2.2 + i * 1.1, 0), greens[i % 3])
		"broad":
			_part(tree, _cyl(0.35, 2.5), Vector3(0, 1.25, 0), Color(0.45, 0.32, 0.2))
			_part(tree, _sph(1.8), Vector3(0, 3.6, 0), Color(0.35, 0.6, 0.3), Vector3(1, 0.85, 1))
			_part(tree, _sph(1.2), Vector3(0.8, 4.2, 0.4), Color(0.4, 0.65, 0.35), Vector3(1, 0.9, 1))
		"palm":
			_part(tree, _cyl(0.18, 4.0, 0.08), Vector3(0, 2.0, 0), Color(0.5, 0.4, 0.25), Vector3.ONE, Vector3(0, 0, 0.12))
			for i in 5:
				var a := i * TAU / 5
				_part(tree, _box(0.15, 0.05, 2.2), Vector3(cos(a) * 0.9, 4.0, sin(a) * 0.9), Color(0.3, 0.6, 0.3), Vector3.ONE, Vector3(0, -a, 0.4))
	add_child(tree)

func _scatter_rock(r_min: float, r_max: float) -> void:
	var ang := randf() * TAU
	var r := randf_range(r_min, r_max)
	var rock := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = randf_range(0.8, 2.2)
	s.height = s.radius * 1.4
	s.radial_segments = 7
	s.rings = 5
	rock.mesh = s
	rock.position = Vector3(cos(ang) * r, s.radius * 0.4, sin(ang) * r)
	rock.rotation.y = randf() * TAU
	rock.scale.y = randf_range(0.5, 0.8)
	var colors := [Color(0.5, 0.5, 0.52), Color(0.55, 0.55, 0.58), Color(0.45, 0.47, 0.5)]
	rock.material_override = _mat(colors[randi() % 3])
	add_child(rock)

func _scatter_ice(r_min: float, r_max: float) -> void:
	var ang := randf() * TAU
	var r := randf_range(r_min, r_max)
	var ice := Node3D.new()
	ice.position = Vector3(cos(ang) * r, 0, sin(ang) * r)
	_part(ice, _cyl(0.4, randf_range(1.5, 3.5), 0.05), Vector3(0, 1.0, 0), Color(0.75, 0.88, 0.95), Vector3.ONE, Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15)))
	add_child(ice)

func _scatter_mountain(r_min: float, r_max: float) -> void:
	var ang := randf() * TAU
	var r := randf_range(r_min, r_max)
	var m := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = randf_range(12, 20)
	cone.height = randf_range(20, 35)
	cone.radial_segments = 7
	m.mesh = cone
	m.position = Vector3(cos(ang) * r, cone.height / 2 - 1, sin(ang) * r)
	m.material_override = _mat(Color(0.5, 0.55, 0.6))
	add_child(m)

func _build_bone_hut(pos: Vector3) -> void:
	# 巨兽骨头搭成的茅屋：肋骨拱 + 头骨 + 脊柱梁
	var hut := Node3D.new()
	hut.position = pos
	var bone := Color(0.88, 0.85, 0.72)
	var bone_d := Color(0.75, 0.7, 0.58)
	# 地面骨板
	for i in 5:
		_part(hut, _box(2.2, 0.12, 0.5), Vector3(-4 + i * 2.0, 0.06, 0), bone_d, Vector3.ONE, Vector3(0, 0, randf_range(-0.1, 0.1)))
	# 肋骨拱（两排弧形肋骨用旋转圆柱近似）
	for side in [-1, 1]:
		for i in 4:
			var rib := _part(hut, _cyl(0.09, 3.2), Vector3(side * 1.6, 1.6, -2.5 + i * 1.7), bone, Vector3.ONE, Vector3(0, 0, side * 1.2))
	# 脊柱屋脊
	_part(hut, _cyl(0.12, 6.0), Vector3(0, 3.2, 0), bone, Vector3.ONE, Vector3(0, 0, PI / 2))
	# 头骨门楣装饰
	_part(hut, _sph(0.6), Vector3(0, 2.6, 3.4), bone)
	_part(hut, _box(0.7, 0.5, 0.4), Vector3(0, 2.3, 3.7), bone_d)
	# 骷髅装饰立牌
	for i in 3:
		var skull := Node3D.new()
		skull.position = Vector3(-3 + i * 3, 0, 4.5)
		_part(skull, _sph(0.35), Vector3(0, 1.4, 0), bone)
		_part(skull, _box(0.3, 0.25, 0.2), Vector3(0, 1.25, 0.3), bone_d)
		_part(skull, _cyl(0.04, 0.8), Vector3(0, 0.5, 0), bone, Vector3.ONE, Vector3(0, 0, 0.1))
		hut.add_child(skull)
	add_child(hut)

func _spawn_entities() -> void:
	var lvl: Dictionary = Game.current()
	# 玩家出生在南侧
	_player = Player.new()
	_player.position = Vector3(0, 1, 18)
	add_child(_player)
	_player.died.connect(_on_player_died)

	match int(lvl["biome"]):
		Game.Biome.CAMP:
			# 营地有 3 只可驯服的狼
			for i in 3:
				var w := Animal.spawn("wolf", Vector3(randf_range(-6, 6), 0.5, randf_range(-2, 6)))
				add_child(w)
		Game.Biome.POLAR:
			_spawn_list(lvl["animals"], 40.0)
		Game.Biome.MOUNTAIN:
			_spawn_list(lvl["animals"], 45.0)
		Game.Biome.RAINFOREST:
			_spawn_list(lvl["animals"], 45.0)

func _spawn_list(list: Array, radius: float) -> void:
	var idx := 0
	for entry in list:
		for i in int(entry["count"]):
			var ang := fmod(idx * 2.4, TAU) + randf_range(-0.4, 0.4)
			var r := radius + randf_range(-10, 15)
			var pos := Vector3(cos(ang) * r, 0.5, sin(ang) * r - 10)
			var a := Animal.spawn(entry["species"], pos)
			add_child(a)
			idx += 1

func _build_gate() -> void:
	# 北侧骨门/石门：狩猎完成后发光，走进去进入下一关
	_gate = Node3D.new()
	_gate.position = Vector3(0, 0, -42)
	var stone := Color(0.55, 0.55, 0.58)
	for sx in [-1, 1]:
		_part(_gate, _box(1.2, 7, 1.2), Vector3(sx * 3, 3.5, 0), stone)
		_part(_gate, _box(1.6, 1.0, 1.6), Vector3(sx * 3, 7.4, 0), stone.lightened(0.1))
	_part(_gate, _box(7.5, 1.4, 1.4), Vector3(0, 7.6, 0), stone)
	var portal := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.01
	pm.bottom_radius = 2.6
	pm.height = 6.5
	pm.radial_segments = 16
	portal.mesh = pm
	portal.position.y = 3.3
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.4, 0.6, 0.9, 0.35)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.emission_enabled = true
	pmat.emission = Color(0.4, 0.6, 0.9)
	pmat.emission_energy_multiplier = 0.0
	portal.material_override = pmat
	portal.name = "Portal"
	_gate.add_child(portal)
	add_child(_gate)

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)

	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(320, 0)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 26)
	_title_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	vb.add_child(_title_label)
	_quota_label = Label.new()
	_quota_label.add_theme_font_size_override("font_size", 18)
	vb.add_child(_quota_label)
	_meat_label = Label.new()
	_meat_label.add_theme_font_size_override("font_size", 18)
	_meat_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	vb.add_child(_meat_label)
	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 14)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(290, 0)
	_hint_label.add_theme_color_override("font_color", Color(0.9, 0.88, 0.8))
	vb.add_child(_hint_label)
	_hud.add_child(panel)

	# 血条
	var hp_bg := ColorRect.new()
	hp_bg.position = Vector2(16, 700)
	hp_bg.size = Vector2(220, 18)
	hp_bg.color = Color(0.1, 0.1, 0.12, 0.7)
	_hud.add_child(hp_bg)
	_hp_bar = ColorRect.new()
	_hp_bar.position = Vector2(18, 702)
	_hp_bar.size = Vector2(216, 14)
	_hp_bar.color = Color(0.75, 0.25, 0.2)
	_hud.add_child(_hp_bar)

	_toast_label = Label.new()
	_toast_label.position = Vector2(400, 60)
	_toast_label.size = Vector2(480, 40)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 24)
	_toast_label.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	_hud.add_child(_toast_label)

	var help := Label.new()
	help.text = "WASD 移动 · 鼠标 视角 · 左键 挥刀狩猎 · 右键/E 交互(驯服/进门) · Esc 释放鼠标"
	help.position = Vector2(16, 680)
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", Color(0.85, 0.85, 0.8, 0.8))
	_hud.add_child(help)

	var lvl: Dictionary = Game.current()
	_title_label.text = "%s · %s" % [lvl["name"], lvl["sub"]]
	_hint_label.text = lvl["hint"]
	quota = int(lvl["quota"])
	_update_hud()

func _update_hud() -> void:
	if quota > 0:
		_quota_label.text = "狩猎进度：%d / %d" % [kills, quota]
	else:
		var needed := 3 - Game.wolves_tamed
		_quota_label.text = "已驯服狼：%d（还需 %d 只才能出发）" % [Game.wolves_tamed, maxi(0, needed)]
	_meat_label.text = "生肉：%d" % Game.meat
	if _player:
		_hp_bar.size.x = 216 * _player.get_hp_ratio()
		_hp_bar.color = Color(0.75, 0.25, 0.2).lerp(Color(0.3, 0.7, 0.3), _player.get_hp_ratio())

func toast(text: String) -> void:
	_toast_label.text = text
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.5)
	_toast_label.modulate.a = 1.0

func on_animal_killed(_a: Animal) -> void:
	kills += 1
	_update_hud()
	if quota > 0 and kills >= quota:
		_open_gate()

func _open_gate() -> void:
	gate_open = true
	toast("狩猎完成！巨门已开启，向北走进骨门。")
	var portal := _gate.get_node("Portal") as MeshInstance3D
	var pmat := portal.material_override as StandardMaterial3D
	pmat.emission_energy_multiplier = 2.0
	pmat.albedo_color = Color(0.6, 0.9, 1.0, 0.5)
	# 狼群欢呼：靠近的驯服狼兴奋
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if a.tamed:
			a._wander_target = a.global_position + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))

func try_enter_gate() -> void:
	if gate_open and _player and _player.global_position.distance_to(_gate.global_position) < 6.0:
		_next_level()
	elif not gate_open and quota > 0:
		toast("还未完成狩猎目标（%d/%d）。" % [kills, quota])
	elif quota == 0 and Game.wolves_tamed < 3:
		toast("还需要驯服更多的狼（%d/3）。" % Game.wolves_tamed)

func camp_gate_check() -> void:
	# 营地：狼全部驯服后骨门开启
	if quota == 0 and Game.wolves_tamed >= 3:
		gate_open = true
		toast("狼群已集结！走进骨门，踏上远古狩猎之旅。")
		var portal := _gate.get_node("Portal") as MeshInstance3D
		var pmat := portal.material_override as StandardMaterial3D
		pmat.emission_energy_multiplier = 2.0

func _next_level() -> void:
	if Game.is_last():
		_show_ending()
		return
	Game.advance()
	get_tree().reload_current_scene()

func _show_ending() -> void:
	_ending = true
	var ending := Label.new()
	ending.text = "远古猎人 Alex\n\n在冰河时代的尽头，\nAlex 与他的狼群成为了传说。\n\n按 R 重新开始"
	ending.position = Vector2(340, 250)
	ending.size = Vector2(600, 300)
	ending.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ending.add_theme_font_size_override("font_size", 32)
	ending.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_hud.add_child(ending)

func _on_player_died() -> void:
	get_tree().reload_current_scene()

func _unhandled_input(event: InputEvent) -> void:
	if _ending and event is InputEventKey and event.pressed and event.keycode == KEY_R:
		Game.restart()
		get_tree().reload_current_scene()
	# 营地每帧检查狼数量
	if quota == 0 and not gate_open:
		camp_gate_check()

func _process(_delta: float) -> void:
	_update_hud()
