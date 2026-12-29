class_name FantasyTerrain
extends Node3D
## 3D 奇幻起伏地形生成器：按生态生成带顶点色的起伏地貌 + 真实物理碰撞 + 风吹草地 MultiMesh。

const TOON_SHADER := preload("res://shaders/ghibli_toon.gdshader")
const GRASS_SHADER := preload("res://shaders/ghibli_grass.gdshader")

var biome: int = Game.Biome.CAMP
var terrain_size := 220.0
var grid_res := 64
var height_scale := 4.5
var _seed_offset := 0.0

func setup(biome_id: int) -> void:
	biome = biome_id
	match biome:
		Game.Biome.CAMP:
			height_scale = 3.2
			_seed_offset = 1.7
		Game.Biome.POLAR:
			height_scale = 5.4
			_seed_offset = 11.3
		Game.Biome.MOUNTAIN:
			height_scale = 7.8
			_seed_offset = 23.9
		Game.Biome.RAINFOREST:
			height_scale = 4.6
			_seed_offset = 37.5
	_build_mesh_and_collision()
	_build_grass()

func get_height(x: float, z: float) -> float:
	var dist_center := Vector2(x, z).length()
	var dist_gate := Vector2(x, z + 42.0).length()
	var dist_spawn := Vector2(x, z - 18.0).length()

	# 多频正弦叠加构造平滑奇幻丘陵
	var h := 0.0
	h += sin(x * 0.045 + _seed_offset) * cos(z * 0.042 - _seed_offset * 0.6) * 0.55
	h += sin(x * 0.095 - z * 0.075 + _seed_offset * 1.3) * 0.28
	h += cos(x * 0.16 + z * 0.15 + _seed_offset * 2.1) * 0.12
	h *= height_scale

	# 边界自然抬升形成山谷盆地感
	var rim := smoothstep(68.0, 108.0, dist_center) * (height_scale * 2.4 + 4.0)
	h += rim

	# 压平中央营地空地、玩家出生点和北侧骨门广场
	var flat_center := smoothstep(10.0, 22.0, dist_center)
	var flat_gate := smoothstep(6.0, 15.0, dist_gate)
	var flat_spawn := smoothstep(5.0, 13.0, dist_spawn)
	var flatten := flat_center * flat_gate * flat_spawn
	return h * flatten

func _biome_colors() -> Dictionary:
	match biome:
		Game.Biome.CAMP:
			return {
				"low": Color(0.42, 0.60, 0.30),
				"mid": Color(0.55, 0.68, 0.34),
				"high": Color(0.58, 0.54, 0.46),
				"grass_root": Color(0.22, 0.42, 0.18),
				"grass_tip": Color(0.68, 0.84, 0.38),
				"grass_count": 900,
			}
		Game.Biome.POLAR:
			return {
				"low": Color(0.72, 0.84, 0.94),
				"mid": Color(0.88, 0.93, 0.98),
				"high": Color(0.58, 0.68, 0.80),
				"grass_root": Color(0.48, 0.64, 0.72),
				"grass_tip": Color(0.84, 0.92, 0.96),
				"grass_count": 260,
			}
		Game.Biome.MOUNTAIN:
			return {
				"low": Color(0.36, 0.50, 0.34),
				"mid": Color(0.52, 0.54, 0.48),
				"high": Color(0.88, 0.91, 0.95),
				"grass_root": Color(0.24, 0.38, 0.24),
				"grass_tip": Color(0.56, 0.66, 0.38),
				"grass_count": 560,
			}
		_:
			return {
				"low": Color(0.20, 0.42, 0.22),
				"mid": Color(0.30, 0.56, 0.28),
				"high": Color(0.42, 0.48, 0.32),
				"grass_root": Color(0.14, 0.34, 0.16),
				"grass_tip": Color(0.48, 0.82, 0.34),
				"grass_count": 1100,
			}

func _build_mesh_and_collision() -> void:
	var cols := _biome_colors()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half := terrain_size * 0.5
	var step := terrain_size / float(grid_res)
	var heights := PackedFloat32Array()
	heights.resize((grid_res + 1) * (grid_res + 1))

	for iz in range(grid_res + 1):
		var z := -half + float(iz) * step
		for ix in range(grid_res + 1):
			var x := -half + float(ix) * step
			heights[iz * (grid_res + 1) + ix] = get_height(x, z)

	var verts := PackedVector3Array()
	for iz in range(grid_res):
		for ix in range(grid_res):
			var x0 := -half + float(ix) * step
			var z0 := -half + float(iz) * step
			var x1 := x0 + step
			var z1 := z0 + step

			var p00 := Vector3(x0, heights[iz * (grid_res + 1) + ix], z0)
			var p10 := Vector3(x1, heights[iz * (grid_res + 1) + ix + 1], z0)
			var p01 := Vector3(x0, heights[(iz + 1) * (grid_res + 1) + ix], z1)
			var p11 := Vector3(x1, heights[(iz + 1) * (grid_res + 1) + ix + 1], z1)

			_add_tri(st, verts, p00, p10, p11, cols)
			_add_tri(st, verts, p00, p11, p01, cols)

	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var smat := ShaderMaterial.new()
	smat.shader = TOON_SHADER
	smat.set_shader_parameter("albedo_color", Color.WHITE)
	smat.set_shader_parameter("use_vertex_color", true)
	smat.set_shader_parameter("rim_strength", 0.16)
	smat.set_shader_parameter("specular_strength", 0.04)
	mi.material_override = smat
	add_child(mi)

	# 真实物理碰撞体：角色与巨兽在起伏山坡上行走
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(verts)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _vertex_color(p: Vector3, cols: Dictionary) -> Color:
	var h_norm := clampf((p.y + 2.0) / (height_scale * 2.2 + 2.0), 0.0, 1.0)
	var c: Color = (cols["low"] as Color).lerp(cols["mid"] as Color, clampf(h_norm * 1.4, 0.0, 1.0))
	if h_norm > 0.62:
		c = c.lerp(cols["high"] as Color, (h_norm - 0.62) / 0.38)
	# 中央营地或骨门前的泥土/圣石小径
	var d_path := absf(p.x)
	if d_path < 3.6 and p.z < 20.0 and p.z > -44.0:
		var path_col := Color(0.68, 0.62, 0.48) if biome != Game.Biome.POLAR else Color(0.76, 0.84, 0.92)
		c = c.lerp(path_col, (1.0 - d_path / 3.6) * 0.55)
	return c

func _add_tri(st: SurfaceTool, verts: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, cols: Dictionary) -> void:
	st.set_color(_vertex_color(a, cols))
	st.add_vertex(a)
	st.set_color(_vertex_color(b, cols))
	st.add_vertex(b)
	st.set_color(_vertex_color(c, cols))
	st.add_vertex(c)
	verts.append(a)
	verts.append(b)
	verts.append(c)

func _build_grass() -> void:
	var cols := _biome_colors()
	var count := int(cols["grass_count"])
	var blade := _create_grass_tuft_mesh()

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = blade
	mm.instance_count = count

	var placed := 0
	var attempts := 0
	while placed < count and attempts < count * 4:
		attempts += 1
		var ang := randf() * TAU
		var r := randf_range(5.0, 74.0)
		var x := cos(ang) * r
		var z := sin(ang) * r
		if absf(x) < 2.8 and z < 19.0 and z > -43.0:
			continue
		var y := get_height(x, z)
		var basis := Basis.from_euler(Vector3(0.0, randf() * TAU, 0.0))
		var sc := randf_range(0.75, 1.55)
		basis = basis.scaled(Vector3(sc, sc * randf_range(0.85, 1.35), sc))
		mm.set_instance_transform(placed, Transform3D(basis, Vector3(x, y - 0.05, z)))
		placed += 1
	mm.visible_instance_count = placed

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = GRASS_SHADER
	mat.set_shader_parameter("root_color", cols["grass_root"])
	mat.set_shader_parameter("tip_color", cols["grass_tip"])
	mat.set_shader_parameter("wind_speed", 2.1 if biome == Game.Biome.POLAR else 1.7)
	mmi.material_override = mat
	add_child(mmi)

func _create_grass_tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var ang := float(i) * PI / 3.0
		var dx := cos(ang) * 0.16
		var dz := sin(ang) * 0.16
		var p0 := Vector3(-dx, 0.0, -dz)
		var p1 := Vector3(dx, 0.0, dz)
		var tip := Vector3(dx * 0.2, 0.65, dz * 0.2)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(tip)
	st.generate_normals()
	return st.commit()
