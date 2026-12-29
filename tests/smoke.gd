extends Node
## 无头全流程验证测试：
## 1. 依次加载全部 4 个生态关卡（营地/极地/高山/雨林）
## 2. 验证真实 3D 地形碰撞（主角落稳不坠落）、连击/投矛/翻滚/吃肉回血/吹哨
## 3. 验证狼群驯服与跨关持久化、巨兽受击与击杀解锁北侧符文骨门
## 运行：godot --headless --path . res://tests/smoke.tscn

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.restart()
	Game.started = true
	for lvl in range(Game.LEVELS.size()):
		Game.level_index = lvl
		var s: Node = load("res://scenes/main.tscn").instantiate()
		get_tree().root.add_child(s)
		get_tree().current_scene = s
		print("SMOKE level ", lvl, " ", Game.current()["name"])

		for i in 45:
			await get_tree().physics_frame

		var p := get_tree().get_first_node_in_group("player") as Player
		assert(p != null, "Player must exist")
		var gy: float = s.call("get_terrain_height", p.global_position.x, p.global_position.z)
		assert(p.global_position.y >= gy - 0.5, "Player must stay above terrain!")

		# 验证基础动作 API 无运行时报错
		p.call("_try_attack")
		p.call("_try_throw_spear")
		p.call("_try_roll", Vector3.FORWARD)
		p.call("_try_whistle")
		p.hp = 60.0
		p.call("_try_heal")

		if int(Game.current()["biome"]) == Game.Biome.CAMP:
			for n in get_tree().get_nodes_in_group("animals"):
				var a := n as Animal
				if a and a.species_id == "wolf" and not a.tamed:
					a.set_tamed(true)
					Game.wolves_tamed += 1
			s.call("camp_gate_check")
			assert(bool(s.get("gate_open")) == true, "Camp gate must open after taming 3 wolves")
		else:
			var tamed_count := 0
			for n in get_tree().get_nodes_in_group("animals"):
				var a := n as Animal
				if not a:
					continue
				if a.tamed:
					tamed_count += 1
				elif not a.dead:
					a.take_damage(99999.0, p, true)
			assert(tamed_count == 3, "Tamed wolves must persist into level %d" % lvl)
			await get_tree().physics_frame
			assert(bool(s.get("gate_open")) == true, "Hunting gate must open after clearing quota")

		print("  OK level ", lvl, " kills=", s.get("kills"), " wolves=", Game.wolves_tamed, " gate_open=", s.get("gate_open"))
		s.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame

	print("SMOKE ALL 4 LEVELS PASSED")
	get_tree().quit()
