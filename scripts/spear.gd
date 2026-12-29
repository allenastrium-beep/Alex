class_name BoneSpear
extends Node3D
## 可投掷的远古骨矛：抛物线飞行、尾迹光效、弱点暴击判定。

var velocity := Vector3.ZERO
var damage := 48.0
var owner_node: Node3D
var _life := 3.5
var _stuck := false
var _trail_timer := 0.0

static func launch(parent: Node, origin: Vector3, dir: Vector3, shooter: Node3D, dmg := 48.0) -> BoneSpear:
	var s := BoneSpear.new()
	s.position = origin
	s.velocity = dir.normalized() * 34.0 + Vector3(0, 3.8, 0)
	s.owner_node = shooter
	s.damage = dmg
	s._build_mesh()
	parent.add_child(s)
	return s

func _build_mesh() -> void:
	var shaft := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.025
	c.bottom_radius = 0.032
	c.height = 1.65
	shaft.mesh = c
	shaft.rotation.x = PI * 0.5
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.38, 0.22)
	shaft.material_override = sm
	add_child(shaft)

	var tip := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.075
	cone.height = 0.36
	cone.radial_segments = 6
	tip.mesh = cone
	tip.position.z = -0.95
	tip.rotation.x = -PI * 0.5
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color(0.55, 0.85, 1.0)
	tm.emission_enabled = true
	tm.emission = Color(0.45, 0.82, 1.0)
	tm.emission_energy_multiplier = 2.0
	tip.material_override = tm
	add_child(tip)

func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
		return
	if _stuck:
		return

	velocity.y -= 14.5 * delta
	var next_pos := global_position + velocity * delta
	if velocity.length_squared() > 0.1:
		look_at(next_pos, Vector3.UP)

	# 检测是否命中巨兽
	for n in get_tree().get_nodes_in_group("animals"):
		var a := n as Animal
		if not a or a.dead or a.tamed or a.species_id == "wolf":
			continue
		var hit_center := a.global_position + Vector3(0, 1.1 * a.scale_factor, 0)
		var hit_r := 1.25 * a.scale_factor
		var head_pos := a.get_head_world_pos()
		var head_hit := next_pos.distance_to(head_pos) <= 0.85 * a.scale_factor
		if head_hit or next_pos.distance_to(hit_center) <= hit_r:
			var is_crit := head_hit or next_pos.y > hit_center.y + 0.25 * a.scale_factor
			var final_dmg := damage * (1.5 if is_crit else 1.0)
			a.take_damage(final_dmg, owner_node, is_crit)
			VFX.spawn_burst(get_tree().current_scene, next_pos,
				Color(1.0, 0.82, 0.35, 0.95) if is_crit else Color(0.55, 0.88, 1.0, 0.9),
				12 if is_crit else 8, 3.2, 0.13)
			SFX.play("crit" if is_crit else "hit", -3.0, randf_range(0.95, 1.12))
			queue_free()
			return

	# 检测是否落地
	var main := get_tree().current_scene
	if main and main.has_method("get_terrain_height"):
		var ground_y: float = main.get_terrain_height(next_pos.x, next_pos.z)
		if next_pos.y <= ground_y + 0.1:
			global_position = Vector3(next_pos.x, ground_y + 0.1, next_pos.z)
			_stuck = true
			_life = 2.0
			VFX.spawn_dust(get_tree().current_scene, global_position, 5)
			return

	global_position = next_pos
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.045
		VFX.spawn_burst(get_tree().current_scene, global_position, Color(0.6, 0.9, 1.0, 0.55), 1, 0.3, 0.06)
