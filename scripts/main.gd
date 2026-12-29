extends Node3D
## 3D 奇幻主场景：起伏地形与风吹草地、大气光照、生态粒子、骨屋篝火、符文骨门、玩家+狼群+巨兽与完整 UI 流。

const TOON_SHADER := preload("res://shaders/ghibli_toon.gdshader")
const PORTAL_SHADER := preload("res://shaders/portal_vortex.gdshader")

const BIOME_STYLE := {
	Game.Biome.CAMP: {
		"sky_top": Color(0.28, 0.56, 0.88), "sky_horizon": Color(0.98, 0.86, 0.64),
		"ground": Color(0.45, 0.60, 0.32), "fog": Color(0.94, 0.86, 0.72),
		"fog_density": 0.0045, "sun": Color(1.0, 0.92, 0.76), "sun_energy": 1.35,
		"ambient": Color(0.65, 0.70, 0.78), "particle_col": Color(1.0, 0.94, 0.55, 0.85),
	},
	Game.Biome.POLAR: {
		"sky_top": Color(0.18, 0.36, 0.68), "sky_horizon": Color(0.76, 0.90, 0.98),
		"ground": Color(0.84, 0.90, 0.96), "fog": Color(0.78, 0.88, 0.96),
		"fog_density": 0.0065, "sun": Color(0.92, 0.96, 1.0), "sun_energy": 1.2,
		"ambient": Color(0.64, 0.78, 0.92), "particle_col": Color(0.95, 0.98, 1.0, 0.85),
	},
	Game.Biome.MOUNTAIN: {
		"sky_top": Color(0.26, 0.44, 0.74), "sky_horizon": Color(0.92, 0.82, 0.72),
		"ground": Color(0.44, 0.50, 0.42), "fog": Color(0.80, 0.84, 0.88),
		"fog_density": 0.0055, "sun": Color(1.0, 0.88, 0.72), "sun_energy": 1.3,
		"ambient": Color(0.62, 0.66, 0.76), "particle_col": Color(0.92, 0.94, 0.98, 0.75),
	},
	Game.Biome.RAINFOREST: {
		"sky_top": Color(0.16, 0.48, 0.46), "sky_horizon": Color(0.74, 0.88, 0.62),
		"ground": Color(0.24, 0.48, 0.24), "fog": Color(0.54, 0.74, 0.56),
		"fog_density": 0.0075, "sun": Color(0.92, 0.98, 0.76), "sun_energy": 1.25,
		"ambient": Color(0.48, 0.68, 0.52), "particle_col": Color(0.58, 1.0, 0.68, 0.9),
	},
}

var kills := 0
var quota := 0
var gate_open := false
var _terrain: FantasyTerrain
var _gate: Node3D
var _portal_mat: ShaderMaterial
var _player: Player
var _ui: GameUI
var _focus_target: Animal = null
var _title_cam: Camera3D
var _title_angle := 0.0
var _campfire_light: OmniLight3D
var _paused := false
var _ending := false
var _dead := false
var _motes: Array[Node3D] = []

func _ready() -> void:
	var lvl: Dictionary = Game.current()
	quota = int(lvl["quota"])
	_build_environment(int(lvl["biome"]))
	_build_terrain(int(lvl["biome"]))
	_build_props(int(lvl["biome"]))
	_build_gate()
	_spawn_entities(lvl)
	_build_ambient_motes(int(lvl["biome"]))
	_build_ui(lvl)
	_setup_cameras()

func get_terrain_height(x: float, z: float) -> float:
	if _terrain:
		return _terrain.get_height(x, z)
	return 0.0

func _toon_mat(c: Color, emit := Color.BLACK, emit_p := 0.0) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SHADER
	sm.set_shader_parameter("albedo_color", c)
	sm.set_shader_parameter("emission_color", emit)
	sm.set_shader_parameter("emission_strength", emit_p)
	return sm

func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material,
		scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.scale = scale
	mi.rotation = rot
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _box(w: float, h: float, l: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, l)
	return b

func _cyl(r: float, h: float, top := -1.0, seg := 10) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if top < 0.0 else top
	c.height = h
	c.radial_segments = seg
	return c

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 8
	return s

func _build_environment(biome: int) -> void:
	var st: Dictionary = BIOME_STYLE[biome]
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = st["sky_top"]
	sky_mat.sky_horizon_color = st["sky_horizon"]
	sky_mat.ground_bottom_color = st["ground"]
	sky_mat.ground_horizon_color = st["sky_horizon"]
	sky_mat.sun_angle_max = 28.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.36
	env.fog_enabled = true
	env.fog_light_color = st["fog"]
	env.fog_density = st["fog_density"]
	env.fog_sky_affect = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.88
	env.glow_enabled = true
	env.glow_intensity = 0.22
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.25
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = st["sun"]
	sun.light_energy = float(st["sun_energy"]) * 0.78
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-44, -32, 0)
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = st["ambient"]
	fill.light_energy = 0.24
	fill.rotation_degrees = Vector3(28, 145, 0)
	add_child(fill)

func _build_terrain(biome: int) -> void:
	_terrain = FantasyTerrain.new()
	_terrain.setup(biome)
	add_child(_terrain)

func _build_props(biome: int) -> void:
	match biome:
		Game.Biome.CAMP:
			_build_bone_hut(Vector3(0, get_terrain_height(0, -10), -10))
			_build_campfire(Vector3(0, get_terrain_height(0, 4), 4))
			_build_spirit_stones(5, 22.0)
			for i in 14:
				_scatter_tree(20.0, 78.0, "broad" if i % 2 == 0 else "pine")
			for i in 10:
				_scatter_rock(16.0, 78.0)
		Game.Biome.POLAR:
			_build_spirit_stones(4, 26.0)
			for i in 18:
				_scatter_tree(18.0, 82.0, "pine")
			for i in 14:
				_scatter_rock(15.0, 80.0)
			for i in 12:
				_scatter_ice(18.0, 78.0)
		Game.Biome.MOUNTAIN:
			_build_spirit_stones(4, 28.0)
			for i in 20:
				_scatter_tree(18.0, 82.0, "pine")
			for i in 18:
				_scatter_rock(15.0, 82.0)
			for i in 8:
				_scatter_mountain(62.0, 92.0)
		Game.Biome.RAINFOREST:
			_build_spirit_stones(6, 26.0)
			for i in 26:
				_scatter_tree(16.0, 82.0, "broad")
			for i in 14:
				_scatter_tree(20.0, 80.0, "palm")
			for i in 14:
				_scatter_rock(15.0, 80.0)

func _random_prop_pos(r_min: float, r_max: float) -> Vector3:
	for _attempt in 10:
		var ang := randf() * TAU
		var r := randf_range(r_min, r_max)
		var x := cos(ang) * r
		var z := sin(ang) * r
		if absf(x) < 6.0 and z < 22.0 and z > -48.0:
			continue
		return Vector3(x, get_terrain_height(x, z), z)
	return Vector3(r_min, get_terrain_height(r_min, 0), 0)

func _scatter_tree(r_min: float, r_max: float, kind: String) -> void:
	var pos := _random_prop_pos(r_min, r_max)
	var tree := Node3D.new()
	tree.position = pos
	tree.rotation.y = randf() * TAU
	var sc := randf_range(0.85, 1.35)
	tree.scale = Vector3.ONE * sc
	var bark := _toon_mat(Color(0.40, 0.28, 0.18))
	match kind:
		"pine":
			_part(tree, _cyl(0.28, 2.4, 0.18), Vector3(0, 1.2, 0), bark)
			var cols := [Color(0.18, 0.44, 0.30), Color(0.22, 0.50, 0.34), Color(0.16, 0.38, 0.28)]
			for i in 4:
				_part(tree, _cyl(2.2 - i * 0.42, 1.7, 0.08), Vector3(0, 2.3 + i * 1.15, 0), _toon_mat(cols[i % 3]))
		"broad":
			_part(tree, _cyl(0.38, 3.0, 0.24), Vector3(0, 1.5, 0), bark)
			_part(tree, _sph(2.0), Vector3(0, 4.0, 0), _toon_mat(Color(0.30, 0.62, 0.30)), Vector3(1.1, 0.85, 1.1))
			_part(tree, _sph(1.4), Vector3(1.1, 4.5, 0.5), _toon_mat(Color(0.42, 0.72, 0.34)), Vector3(1.0, 0.9, 1.0))
			_part(tree, _sph(1.2), Vector3(-1.0, 3.8, -0.6), _toon_mat(Color(0.24, 0.54, 0.28)))
		"palm":
			_part(tree, _cyl(0.20, 4.8, 0.10), Vector3(0, 2.4, 0), _toon_mat(Color(0.48, 0.36, 0.22)), Vector3.ONE, Vector3(0, 0, 0.12))
			for i in 6:
				var a := float(i) * TAU / 6.0
				_part(tree, _box(0.28, 0.06, 2.5), Vector3(cos(a) * 1.05, 4.7, sin(a) * 1.05), _toon_mat(Color(0.28, 0.64, 0.30)), Vector3.ONE, Vector3(0, -a, 0.38))
	add_child(tree)

func _scatter_rock(r_min: float, r_max: float) -> void:
	var pos := _random_prop_pos(r_min, r_max)
	var rock := MeshInstance3D.new()
	var s := _sph(randf_range(0.9, 2.4))
	s.radial_segments = 7
	s.rings = 5
	rock.mesh = s
	rock.position = pos + Vector3(0, s.radius * 0.35, 0)
	rock.rotation.y = randf() * TAU
	rock.scale = Vector3(1.1, randf_range(0.5, 0.85), 0.95)
	var cols := [Color(0.48, 0.50, 0.54), Color(0.55, 0.54, 0.56), Color(0.44, 0.46, 0.50)]
	rock.material_override = _toon_mat(cols[randi() % cols.size()])
	add_child(rock)

func _scatter_ice(r_min: float, r_max: float) -> void:
	var pos := _random_prop_pos(r_min, r_max)
	var ice := Node3D.new()
	ice.position = pos
	var m := _toon_mat(Color(0.68, 0.88, 0.98), Color(0.32, 0.68, 0.95), 0.35)
	_part(ice, _cyl(0.65, randf_range(2.6, 5.2), 0.04, 6), Vector3(0, 1.8, 0), m, Vector3.ONE, Vector3(randf_range(-0.18, 0.18), 0, randf_range(-0.18, 0.18)))
	add_child(ice)

func _scatter_mountain(r_min: float, r_max: float) -> void:
	var pos := _random_prop_pos(r_min, r_max)
	var h := randf_range(22.0, 38.0)
	var peak := Node3D.new()
	peak.position = pos
	_part(peak, _cyl(randf_range(12.0, 20.0), h, 0.2, 7), Vector3(0, h * 0.48, 0), _toon_mat(Color(0.46, 0.50, 0.58)))
	_part(peak, _cyl(5.5, h * 0.34, 0.1, 7), Vector3(0, h * 0.82, 0), _toon_mat(Color(0.92, 0.95, 0.98)))
	add_child(peak)

func _build_spirit_stones(count: int, radius: float) -> void:
	var stone_m := _toon_mat(Color(0.52, 0.54, 0.58))
	var rune_m := _toon_mat(Color(0.45, 0.92, 1.0), Color(0.35, 0.88, 1.0), 2.2)
	for i in count:
		var ang := float(i) * TAU / float(count) + 0.4
		var x := cos(ang) * radius
		var z := sin(ang) * radius
		var monolith := Node3D.new()
		monolith.position = Vector3(x, get_terrain_height(x, z), z)
		monolith.rotation.y = -ang
		_part(monolith, _box(1.1, 4.2, 0.7), Vector3(0, 2.0, 0), stone_m)
		_part(monolith, _box(0.24, 1.6, 0.78), Vector3(0, 2.3, 0), rune_m)
		add_child(monolith)

func _build_campfire(pos: Vector3) -> void:
	var camp := Node3D.new()
	camp.position = pos
	var stone_m := _toon_mat(Color(0.48, 0.48, 0.52))
	for i in 8:
		var a := float(i) * TAU / 8.0
		_part(camp, _sph(0.28), Vector3(cos(a) * 0.85, 0.14, sin(a) * 0.85), stone_m)
	var wood_m := _toon_mat(Color(0.36, 0.22, 0.14))
	_part(camp, _cyl(0.10, 1.2), Vector3(0, 0.15, 0), wood_m, Vector3.ONE, Vector3(0.4, 0.4, 1.2))
	_part(camp, _cyl(0.10, 1.2), Vector3(0, 0.15, 0), wood_m, Vector3.ONE, Vector3(-0.4, -0.5, 1.2))
	var flame_m := _toon_mat(Color(1.0, 0.65, 0.2), Color(1.0, 0.52, 0.12), 2.8)
	_part(camp, _cyl(0.38, 1.05, 0.02, 7), Vector3(0, 0.55, 0), flame_m)
	_campfire_light = OmniLight3D.new()
	_campfire_light.position = Vector3(0, 1.4, 0)
	_campfire_light.light_color = Color(1.0, 0.68, 0.32)
	_campfire_light.light_energy = 2.6
	_campfire_light.omni_range = 16.0
	camp.add_child(_campfire_light)
	add_child(camp)

func _build_bone_hut(pos: Vector3) -> void:
	var hut := Node3D.new()
	hut.position = pos
	var bone := _toon_mat(Color(0.90, 0.86, 0.74))
	var hide := _toon_mat(Color(0.58, 0.42, 0.28))
	for side in [-1.0, 1.0]:
		for i in 5:
			_part(hut, _cyl(0.11, 3.8, 0.07), Vector3(side * 2.0, 1.8, -3.2 + float(i) * 1.6), bone, Vector3.ONE, Vector3(0, 0, side * 1.05))
	_part(hut, _cyl(0.15, 7.2), Vector3(0, 3.6, 0), bone, Vector3.ONE, Vector3(0, 0, PI * 0.5))
	_part(hut, _box(4.4, 0.22, 6.4), Vector3(0, 3.2, -0.3), hide)
	_part(hut, _sph(0.72), Vector3(0, 3.1, 3.6), bone)
	add_child(hut)

func _build_gate() -> void:
	_gate = Node3D.new()
	var gz := -42.0
	_gate.position = Vector3(0, get_terrain_height(0, gz), gz)
	var stone := _toon_mat(Color(0.50, 0.52, 0.58))
	var bone := _toon_mat(Color(0.90, 0.86, 0.74))
	for sx in [-1.0, 1.0]:
		_part(_gate, _box(1.4, 8.0, 1.4), Vector3(sx * 3.4, 4.0, 0), stone)
		_part(_gate, _cyl(0.22, 3.4, 0.04), Vector3(sx * 3.4, 8.8, 0.4), bone, Vector3.ONE, Vector3(0.35, 0, -0.45 * sx))
	_part(_gate, _box(8.6, 1.5, 1.6), Vector3(0, 8.2, 0), stone)

	var portal := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(5.6, 7.2)
	portal.mesh = q
	portal.position = Vector3(0, 3.8, 0)
	_portal_mat = ShaderMaterial.new()
	_portal_mat.shader = PORTAL_SHADER
	_portal_mat.set_shader_parameter("open_amount", 0.0)
	portal.material_override = _portal_mat
	_gate.add_child(portal)
	add_child(_gate)

func _build_ambient_motes(biome: int) -> void:
	var col: Color = BIOME_STYLE[biome]["particle_col"]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	var s := _sph(0.10)
	for i in 28:
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = m
		var x := randf_range(-42.0, 42.0)
		var z := randf_range(-42.0, 32.0)
		mi.position = Vector3(x, get_terrain_height(x, z) + randf_range(1.2, 6.5), z)
		add_child(mi)
		_motes.append(mi)

func _spawn_entities(lvl: Dictionary) -> void:
	var py := get_terrain_height(0.0, 18.0) + 0.2
	_player = Player.new()
	_player.position = Vector3(0.0, py, 18.0)
	add_child(_player)
	_player.died.connect(_on_player_died)

	var biome := int(lvl["biome"])
	if biome == Game.Biome.CAMP:
		var needed := maxi(0, 3 - Game.wolves_tamed)
		for i in needed:
			var wx := randf_range(-8.0, 8.0)
			var wz := randf_range(-2.0, 8.0)
			add_child(Animal.spawn("wolf", Vector3(wx, get_terrain_height(wx, wz) + 0.2, wz), 88.0, false))
	else:
		_spawn_list(lvl["animals"], 38.0)

	# 跨关持久化生成已驯服的灵魂狼伙伴！
	for i in Game.wolves_tamed:
		var wx := -3.5 + float(i) * 3.5
		var wz := 21.0
		add_child(Animal.spawn("wolf", Vector3(wx, get_terrain_height(wx, wz) + 0.2, wz), 88.0, true))

func _spawn_list(list: Array, radius: float) -> void:
	var idx := 0
	for entry in list:
		for i in int(entry["count"]):
			var ang := fmod(float(idx) * 2.15, TAU) + randf_range(-0.3, 0.3)
			var r := radius + randf_range(-8.0, 12.0)
			var x := cos(ang) * r
			var z := sin(ang) * r - 12.0
			add_child(Animal.spawn(str(entry["species"]), Vector3(x, get_terrain_height(x, z) + 0.3, z)))
			idx += 1

func _build_ui(lvl: Dictionary) -> void:
	_ui = GameUI.new()
	add_child(_ui)
	_ui.set_level_info(lvl)
	_ui.start_requested.connect(_start_game)
	_ui.resume_requested.connect(_resume_game)
	_ui.retry_requested.connect(_retry_level)
	_ui.restart_requested.connect(_restart_game)
	_ui.pause_toggled.connect(_toggle_pause)
	_ui.quick_restart_requested.connect(_on_quick_restart)
	_player.combo_changed.connect(_ui.set_combo)

func _setup_cameras() -> void:
	_title_cam = Camera3D.new()
	_title_cam.fov = 58.0
	_title_cam.far = 360.0
	add_child(_title_cam)
	if Game.started:
		_player.activate_camera()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		_title_cam.current = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _start_game() -> void:
	Game.started = true
	_ui.set_mode_title(false)
	_player.activate_camera()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	SFX.play("portal", -6.0)
	toast("狩猎开始！愿远古之风指引你。")

func _resume_game() -> void:
	_paused = false
	get_tree().paused = false
	_ui.set_paused(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _retry_level() -> void:
	get_tree().paused = false
	Game.started = true
	get_tree().reload_current_scene()

func _restart_game() -> void:
	get_tree().paused = false
	Game.restart()
	Game.started = true
	get_tree().reload_current_scene()

func toast(text: String) -> void:
	if _ui:
		_ui.toast(text)

func set_focus_target(a: Animal) -> void:
	_focus_target = a

func on_animal_killed(a: Animal) -> void:
	if a.tamed:
		return
	kills += 1
	if quota > 0 and kills >= quota and not gate_open:
		_open_gate()

func _open_gate() -> void:
	gate_open = true
	SFX.play("portal", -3.0)
	toast("狩猎完成！北侧远古符文门已开启，走进骨门前往下一片秘境！")
	if _portal_mat:
		var tw := create_tween()
		tw.tween_method(func(v): _portal_mat.set_shader_parameter("open_amount", v), 0.0, 1.0, 1.0)

func camp_gate_check() -> void:
	if quota == 0 and Game.wolves_tamed >= 3 and not gate_open:
		_open_gate()

func try_enter_gate() -> void:
	if gate_open and _player and _player.global_position.distance_to(_gate.global_position) < 7.0:
		_next_level()
	elif not gate_open and quota > 0:
		toast("还未完成狩猎目标（%d / %d）。" % [kills, quota])
	elif quota == 0 and Game.wolves_tamed < 3:
		toast("还需要驯服更多野狼（%d / 3）。" % Game.wolves_tamed)

func _next_level() -> void:
	if Game.is_last():
		_ending = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		SFX.play("portal", -2.0)
		_ui.show_ending()
		return
	Game.advance()
	get_tree().reload_current_scene()

func _on_player_died() -> void:
	_dead = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ui.show_death()

func _toggle_pause() -> void:
	if not Game.started or _dead or _ending:
		return
	_paused = not _paused
	get_tree().paused = _paused
	_ui.set_paused(_paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _paused else Input.MOUSE_MODE_CAPTURED

func _on_quick_restart() -> void:
	if _dead:
		_retry_level()
	elif _ending:
		_restart_game()

func _compute_compass_text() -> String:
	if not _player:
		return ""
	if gate_open:
		var d := int(_player.global_position.distance_to(_gate.global_position))
		return "指引：北侧远古骨门（%d 米）" % d
	var best_a: Animal = null
	var best_d := 9999.0
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a.dead or a.tamed:
			continue
		var dd := _player.global_position.distance_to(a.global_position)
		if dd < best_d:
			best_d = dd
			best_a = a
	if best_a:
		return "最近目标：%s（%d 米）" % [Species.display_name(best_a.species_id), int(best_d)]
	return "探索荒野中……"

func _process(delta: float) -> void:
	if not Game.started and _title_cam:
		_title_angle += delta * 0.22
		var cx := cos(_title_angle) * 24.0
		var cz := sin(_title_angle) * 24.0 + 2.0
		_title_cam.position = Vector3(cx, get_terrain_height(cx, cz) + 9.5, cz)
		_title_cam.look_at(Vector3(0, 2.5, -4.0), Vector3.UP)

	if _campfire_light:
		_campfire_light.light_energy = 2.4 + sin(Time.get_ticks_msec() * 0.015) * 0.45

	# 漂浮灵光/雪花粒子
	var t := Time.get_ticks_msec() * 0.001
	for i in _motes.size():
		var m := _motes[i]
		m.position.y += sin(t * 1.4 + float(i)) * delta * 0.35

	if quota == 0 and not gate_open:
		camp_gate_check()

	# 自动走进开启的骨门
	if gate_open and Game.started and not _ending and _player:
		if _player.global_position.distance_to(_gate.global_position) < 4.2:
			_next_level()

	if _focus_target != null and not is_instance_valid(_focus_target):
		_focus_target = null
	if _ui and Game.started:
		_ui.update_hud(_player, kills, quota, _compute_compass_text(), _focus_target)
