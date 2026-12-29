class_name GameUI
extends CanvasLayer
## 宫崎骏奇幻风格 UI：标题界面、Boss 血条、HP/体力/骨矛 HUD、罗盘指引、暂停/死亡/通关界面。

signal start_requested
signal retry_requested
signal restart_requested
signal resume_requested
signal pause_toggled
signal quick_restart_requested

var _title_overlay: ColorRect
var _hud_root: Control
var _pause_overlay: ColorRect
var _death_overlay: ColorRect
var _ending_overlay: ColorRect

var _title_label: Label
var _quota_label: Label
var _compass_label: Label
var _stats_label: Label
var _hint_label: Label
var _toast_label: Label
var _combo_label: Label

var _hp_fill: ColorRect
var _stamina_fill: ColorRect
var _spear_fill: ColorRect

var _boss_panel: PanelContainer
var _boss_name: Label
var _boss_fill: ColorRect
var _ending_stats: Label

static var _cjk_font: SystemFont = null
var _cjk_theme: Theme

static func make_cjk_font() -> SystemFont:
	if _cjk_font == null:
		var sf := SystemFont.new()
		sf.font_weight = 500
		sf.multichannel_signed_distance_field = false
		sf.font_names = PackedStringArray([
			"Noto Sans SC", "Noto Sans CJK SC", "Microsoft YaHei",
			"PingFang SC", "Hiragino Sans GB", "WenQuanYi Micro Hei", "sans-serif"
		])
		_cjk_font = sf
	return _cjk_font

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cjk_theme = Theme.new()
	_cjk_theme.default_font = make_cjk_font()
	_build_hud()
	_build_title_screen()
	_build_pause_screen()
	_build_death_screen()
	_build_ending_screen()
	for child in get_children():
		if child is Control:
			(child as Control).theme = _cjk_theme
	set_mode_title(not Game.started)

func _unhandled_input(event: InputEvent) -> void:
	if not Game.started:
		return
	if event.is_action_pressed("ui_cancel"):
		pause_toggled.emit()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_R:
		quick_restart_requested.emit()

func _styled_panel(bg := Color(0.08, 0.10, 0.13, 0.72), border := Color(0.85, 0.76, 0.52, 0.65)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _make_button(text: String, min_w := 220.0) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(min_w, 48)
	btn.add_theme_font_size_override("font_size", 22)
	btn.add_theme_stylebox_override("normal", _styled_panel(Color(0.22, 0.44, 0.32, 0.92), Color(0.95, 0.85, 0.55, 0.9)))
	btn.add_theme_stylebox_override("hover", _styled_panel(Color(0.30, 0.56, 0.40, 0.98), Color(1.0, 0.92, 0.65, 1.0)))
	return btn

func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# 左上角任务卡片
	var top_left := PanelContainer.new()
	top_left.position = Vector2(18, 18)
	top_left.custom_minimum_size = Vector2(340, 0)
	top_left.add_theme_stylebox_override("panel", _styled_panel())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	top_left.add_child(vb)

	_title_label = Label.new()
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76))
	vb.add_child(_title_label)

	_quota_label = Label.new()
	_quota_label.add_theme_font_size_override("font_size", 17)
	vb.add_child(_quota_label)

	_compass_label = Label.new()
	_compass_label.add_theme_font_size_override("font_size", 15)
	_compass_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	vb.add_child(_compass_label)

	_stats_label = Label.new()
	_stats_label.add_theme_font_size_override("font_size", 16)
	_stats_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	vb.add_child(_stats_label)

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 13)
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.custom_minimum_size = Vector2(310, 0)
	_hint_label.add_theme_color_override("font_color", Color(0.88, 0.88, 0.82, 0.92))
	vb.add_child(_hint_label)
	_hud_root.add_child(top_left)

	# 顶部中央 Boss / 目标血条
	_boss_panel = PanelContainer.new()
	_boss_panel.position = Vector2(430, 18)
	_boss_panel.custom_minimum_size = Vector2(420, 56)
	_boss_panel.add_theme_stylebox_override("panel", _styled_panel(Color(0.12, 0.07, 0.08, 0.78), Color(0.95, 0.48, 0.35, 0.85)))
	var bvb := VBoxContainer.new()
	_boss_panel.add_child(bvb)
	_boss_name = Label.new()
	_boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_name.add_theme_font_size_override("font_size", 18)
	_boss_name.add_theme_color_override("font_color", Color(1.0, 0.88, 0.75))
	bvb.add_child(_boss_name)
	var bbg := ColorRect.new()
	bbg.custom_minimum_size = Vector2(388, 12)
	bbg.color = Color(0.15, 0.08, 0.08, 0.9)
	bvb.add_child(bbg)
	_boss_fill = ColorRect.new()
	_boss_fill.size = Vector2(388, 12)
	_boss_fill.color = Color(0.92, 0.28, 0.22)
	bbg.add_child(_boss_fill)
	_boss_panel.visible = false
	_hud_root.add_child(_boss_panel)

	# 中央提示 Toast
	_toast_label = Label.new()
	_toast_label.position = Vector2(320, 92)
	_toast_label.size = Vector2(640, 40)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 22)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
	_hud_root.add_child(_toast_label)

	# 右侧连击计数
	_combo_label = Label.new()
	_combo_label.position = Vector2(1010, 220)
	_combo_label.size = Vector2(240, 60)
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_label.add_theme_font_size_override("font_size", 32)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	_combo_label.visible = false
	_hud_root.add_child(_combo_label)

	# 左下角状态条：HP / 体力 / 骨矛
	var bars := PanelContainer.new()
	bars.position = Vector2(18, 598)
	bars.custom_minimum_size = Vector2(280, 0)
	bars.add_theme_stylebox_override("panel", _styled_panel())
	var bvbox := VBoxContainer.new()
	bvbox.add_theme_constant_override("separation", 6)
	bars.add_child(bvbox)
	_hp_fill = _add_bar(bvbox, "生命 HP", Color(0.84, 0.28, 0.24), 248.0, 14.0)
	_stamina_fill = _add_bar(bvbox, "体力 SP", Color(0.95, 0.78, 0.28), 248.0, 10.0)
	_spear_fill = _add_bar(bvbox, "骨矛就绪 (右键/Q)", Color(0.42, 0.84, 1.0), 248.0, 8.0)
	_hud_root.add_child(bars)

	# 底部按键提示
	var help := Label.new()
	help.text = "WASD 移动 · Shift 冲刺 · Space 翻滚 · 左键 3连击 · 右键/Q 投矛 · E 驯服/进门 · F 吃肉回血 · R 吹哨控狼 · Esc 暂停"
	help.position = Vector2(315, 686)
	help.add_theme_font_size_override("font_size", 13)
	help.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86, 0.85))
	_hud_root.add_child(help)

func _add_bar(parent: VBoxContainer, caption: String, col: Color, width: float, height: float) -> ColorRect:
	var lbl := Label.new()
	lbl.text = caption
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.9, 0.9, 0.86))
	parent.add_child(lbl)
	var bg := ColorRect.new()
	bg.custom_minimum_size = Vector2(width, height)
	bg.color = Color(0.12, 0.14, 0.16, 0.9)
	parent.add_child(bg)
	var fill := ColorRect.new()
	fill.size = Vector2(width, height)
	fill.color = col
	bg.add_child(fill)
	return fill

func _build_title_screen() -> void:
	_title_overlay = ColorRect.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.color = Color(0.05, 0.08, 0.11, 0.45)
	add_child(_title_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _styled_panel(Color(0.07, 0.10, 0.12, 0.84), Color(0.95, 0.85, 0.56, 0.85)))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var h1 := Label.new()
	h1.text = "ALEX · 远古猎人"
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h1.add_theme_font_size_override("font_size", 42)
	h1.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75))
	vb.add_child(h1)

	var sub := Label.new()
	sub.text = "冰河纪元 3D 奇幻狩猎 · 宫崎骏卡通渲染"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.68, 0.90, 0.84))
	vb.add_child(sub)

	var desc := Label.new()
	desc.text = "驯服你的灵魂狼群，穿越极地冰原、高山雪线与翡翠雨林，\n挑战长毛猛犸象、巨型短面熊与古巨蜥王！"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.90, 0.90, 0.86))
	vb.add_child(desc)

	var start_btn := _make_button("开始远古狩猎", 260.0)
	start_btn.pressed.connect(func(): start_requested.emit())
	vb.add_child(start_btn)

func _build_pause_screen() -> void:
	_pause_overlay = ColorRect.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.color = Color(0.04, 0.06, 0.08, 0.65)
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	var lbl := Label.new()
	lbl.text = "狩猎暂停"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 34)
	vb.add_child(lbl)

	var btn_resume := _make_button("继续狩猎")
	btn_resume.pressed.connect(func(): resume_requested.emit())
	vb.add_child(btn_resume)

	var btn_restart := _make_button("重新开始旅程")
	btn_restart.pressed.connect(func(): restart_requested.emit())
	vb.add_child(btn_restart)

func _build_death_screen() -> void:
	_death_overlay = ColorRect.new()
	_death_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.color = Color(0.18, 0.04, 0.04, 0.68)
	_death_overlay.visible = false
	add_child(_death_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_overlay.add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var lbl := Label.new()
	lbl.text = "Alex 倒在了荒野中"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 38)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.72))
	vb.add_child(lbl)

	var btn := _make_button("重战本关 (R)")
	btn.pressed.connect(func(): retry_requested.emit())
	vb.add_child(btn)

func _build_ending_screen() -> void:
	_ending_overlay = ColorRect.new()
	_ending_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.color = Color(0.05, 0.09, 0.12, 0.78)
	_ending_overlay.visible = false
	add_child(_ending_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _styled_panel())
	center.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var lbl := Label.new()
	lbl.text = "传说诞生 · 远古猎人 Alex"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 34)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62))
	vb.add_child(lbl)

	_ending_stats = Label.new()
	_ending_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ending_stats.add_theme_font_size_override("font_size", 18)
	vb.add_child(_ending_stats)

	var btn := _make_button("再次开启远古传奇")
	btn.pressed.connect(func(): restart_requested.emit())
	vb.add_child(btn)

func set_mode_title(show_title: bool) -> void:
	_title_overlay.visible = show_title
	_hud_root.visible = not show_title

func set_paused(flag: bool) -> void:
	_pause_overlay.visible = flag

func show_death() -> void:
	_death_overlay.visible = true

func show_ending() -> void:
	_ending_stats.text = "在冰河时代的尽头，Alex 与他的灵魂狼群成为了永恒传说。\n\n总计狩猎巨兽：%d  ·  最高连击：%d  ·  灵魂狼伙伴：%d" % [
		Game.total_kills, Game.best_combo, Game.wolves_tamed
	]
	_ending_overlay.visible = true

func set_level_info(lvl: Dictionary) -> void:
	_title_label.text = "%s · %s" % [lvl["name"], lvl["sub"]]
	_hint_label.text = lvl["hint"]

func update_hud(player: Player, kills: int, quota: int, compass_text: String, focus: Animal) -> void:
	if quota > 0:
		_quota_label.text = "狩猎目标：%d / %d" % [kills, quota]
	else:
		var needed := maxi(0, 3 - Game.wolves_tamed)
		_quota_label.text = "已驯服灵魂狼：%d / 3%s" % [Game.wolves_tamed, "（全部就绪！）" if needed == 0 else ""]
	_compass_label.text = compass_text
	_stats_label.text = "生肉：%d（按 F 回血） · 狼群：%d" % [Game.meat, Game.wolves_tamed]

	if player:
		_hp_fill.size.x = 248.0 * player.get_hp_ratio()
		_hp_fill.color = Color(0.88, 0.24, 0.22).lerp(Color(0.32, 0.80, 0.42), player.get_hp_ratio())
		_stamina_fill.size.x = 248.0 * player.get_stamina_ratio()
		_spear_fill.size.x = 248.0 * player.get_spear_ready_ratio()

	if focus and is_instance_valid(focus) and not focus.dead and not focus.tamed:
		_boss_panel.visible = true
		var tag := "【巨兽领主】" if focus.is_boss else ""
		_boss_name.text = "%s%s  (%d / %d)" % [tag, Species.display_name(focus.species_id), int(focus.hp), int(focus.max_hp)]
		_boss_fill.size.x = 388.0 * clampf(focus.hp / focus.max_hp, 0.0, 1.0)
	else:
		_boss_panel.visible = false

func set_combo(count: int) -> void:
	if count >= 2:
		_combo_label.visible = true
		_combo_label.text = "%d 连击!" % count
	else:
		_combo_label.visible = false

func toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(_toast_label, "modulate:a", 0.0, 0.5)
