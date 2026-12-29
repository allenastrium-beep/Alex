class_name VFX
extends RefCounted
## 3D 奇幻特效工厂：刀光弧、打击粒子、翻滚尘土、治疗光环、伤害飘字、冲撞预警圈。

static func spawn_slash_arc(parent: Node, pos: Vector3, yaw: float, combo_step: int) -> void:
	var holder := Node3D.new()
	holder.position = pos + Vector3(0, 1.15, 0)
	holder.rotation.y = yaw
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	var radius := 1.45 if combo_step < 3 else 2.15
	torus.inner_radius = radius - 0.32
	torus.outer_radius = radius
	torus.rings = 16
	torus.ring_segments = 6
	mi.mesh = torus
	mi.scale = Vector3(1.0, 0.16, 1.0)
	match combo_step:
		1:
			mi.rotation = Vector3(0.18, 0.0, -0.25)
		2:
			mi.rotation = Vector3(-0.18, 0.0, 0.35)
		_:
			mi.rotation = Vector3(0.45, 0.0, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var col := Color(0.98, 0.92, 0.65, 0.85) if combo_step < 3 else Color(1.0, 0.72, 0.25, 0.95)
	m.albedo_color = col
	mi.material_override = m
	holder.add_child(mi)
	parent.add_child(holder)

	var tw := holder.create_tween().set_parallel(true)
	tw.tween_property(holder, "rotation:y", yaw + (1.4 if combo_step != 2 else -1.4), 0.22)
	tw.tween_property(mi, "scale", Vector3(1.35, 0.05, 1.35), 0.22)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(holder.queue_free)

static func spawn_burst(parent: Node, pos: Vector3, color: Color, count := 10, spread := 3.5, scale_size := 0.14) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var sph := SphereMesh.new()
	sph.radius = scale_size
	sph.height = scale_size * 2.0
	sph.radial_segments = 6
	sph.rings = 4
	for i in count:
		var p := MeshInstance3D.new()
		p.mesh = sph
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = color
		p.material_override = mat
		root.add_child(p)
		var dir := Vector3(randf_range(-1, 1), randf_range(0.25, 1.3), randf_range(-1, 1)).normalized()
		var target := dir * randf_range(spread * 0.45, spread)
		var dur := randf_range(0.26, 0.48)
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "scale", Vector3.ONE * 0.05, dur)
		tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	root.get_tree().create_timer(0.55).timeout.connect(root.queue_free)

static func spawn_dust(parent: Node, pos: Vector3, count := 7) -> void:
	spawn_burst(parent, pos + Vector3(0, 0.2, 0), Color(0.88, 0.85, 0.78, 0.65), count, 1.8, 0.18)

static func spawn_heal_ring(parent: Node, pos: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.65
	t.outer_radius = 0.85
	ring.mesh = t
	ring.position = pos + Vector3(0, 0.2, 0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.45, 0.96, 0.58, 0.9)
	ring.material_override = mat
	parent.add_child(ring)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "position:y", pos.y + 2.2, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(1.8, 1.8, 1.8), 0.65)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.65)
	tw.chain().tween_callback(ring.queue_free)

static func spawn_floating_text(parent: Node, pos: Vector3, text: String, color := Color(1.0, 0.95, 0.75), font_size := 44) -> void:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos + Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
	lbl.font_size = font_size
	lbl.font = GameUI.make_cjk_font()
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.08, 0.08, 0.12, 0.9)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.modulate = color
	parent.add_child(lbl)
	var tw := lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 1.5, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.85).set_delay(0.25)
	tw.chain().tween_callback(lbl.queue_free)

static func make_telegraph_ring(radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = maxf(0.2, radius - 0.18)
	t.outer_radius = radius
	t.rings = 24
	mi.mesh = t
	mi.position.y = 0.12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.25, 0.18, 0.85)
	mi.material_override = mat
	mi.visible = false
	return mi
