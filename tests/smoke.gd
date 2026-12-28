extends Node
## 无头冒烟测试：依次加载全部 4 个关卡各跑若干帧，模拟击杀解锁骨门，检查运行时错误。
## 运行：godot --headless --path . res://tests/smoke.tscn

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	for lvl in range(Game.LEVELS.size()):
		Game.level_index = lvl
		Game.meat = 3
		Game.wolves_tamed = 3
		var s: Node = load("res://scenes/main.tscn").instantiate()
		get_tree().root.add_child(s)
		get_tree().current_scene = s
		print("SMOKE level", lvl, Game.current()["name"])
		for i in 60:
			await get_tree().physics_frame
		for n in get_tree().get_nodes_in_group("animals"):
			var a := n as Animal
			if a and not a.dead:
				a.take_damage(99999.0)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if is_instance_valid(s):
			print("  kills=", s.get("kills"), " gate_open=", s.get("gate_open"))
			if int(Game.current()["biome"]) == Game.Biome.CAMP:
				s.camp_gate_check()
				print("  camp gate_open=", s.get("gate_open"))
			s.queue_free()
		await get_tree().process_frame
	print("SMOKE DONE")
	get_tree().quit()
