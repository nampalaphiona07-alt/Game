extends Control
## Main Menu with Character Customization, Save Slot Loading, Settings, and Diagnostics.

var _name_input: LineEdit
var _bg_option: OptionButton
var _jacket_option: OptionButton
var _continue_btn: Button
var _autosave_btn: Button
var _settings_panel: PanelContainer
var _status_label: Label


func _ready() -> void:
	_build_ui()
	_refresh_save_buttons()
	AudioManager.start_music()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.14, 0.22, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 28)
	center.add_child(hbox)

	# Left card: Title & Main Actions
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(460, 520)
	hbox.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	var lm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		lm.add_theme_constant_override(side, 24)
	left_panel.add_child(lm)
	lm.add_child(lv)

	var title := Label.new()
	title.text = "RUNWAY CITY"
	title.add_theme_font_size_override("font_size", 36)
	title.modulate = Color(1.0, 0.84, 0.35)
	lv.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "From Zero to Empire — Open-World Entrepreneurship Simulation"
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD
	subtitle.modulate = Color(0.78, 0.88, 0.96)
	lv.add_child(subtitle)

	var sep := HSeparator.new()
	lv.add_child(sep)

	var start_btn := Button.new()
	start_btn.text = "Start New Career"
	start_btn.custom_minimum_size = Vector2(0, 46)
	start_btn.pressed.connect(_on_start_new_career)
	lv.add_child(start_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "Load Slot 1"
	_continue_btn.custom_minimum_size = Vector2(0, 42)
	_continue_btn.pressed.connect(_on_load_slot.bind("slot_1"))
	lv.add_child(_continue_btn)

	_autosave_btn = Button.new()
	_autosave_btn.text = "Load Autosave"
	_autosave_btn.custom_minimum_size = Vector2(0, 42)
	_autosave_btn.pressed.connect(_on_load_slot.bind("autosave"))
	lv.add_child(_autosave_btn)

	var settings_btn := Button.new()
	settings_btn.text = "Accessibility & Graphics Settings"
	settings_btn.custom_minimum_size = Vector2(0, 40)
	settings_btn.pressed.connect(func() -> void: _settings_panel.visible = not _settings_panel.visible)
	lv.add_child(settings_btn)

	var debug_btn := Button.new()
	debug_btn.text = "Developer Simulation & Diagnostics"
	debug_btn.custom_minimum_size = Vector2(0, 38)
	debug_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://ui/DebugMain.tscn"))
	lv.add_child(debug_btn)

	_status_label = Label.new()
	_status_label.text = "Educational simulation inspired by public Harvard i-lab, MIT, YC & Stanford research (no institutional endorsement implied)."
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_status_label.modulate = Color(0.65, 0.75, 0.85)
	lv.add_child(_status_label)

	# Right card: Character Customization
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(400, 520)
	hbox.add_child(right_panel)

	var rm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		rm.add_theme_constant_override(side, 24)
	right_panel.add_child(rm)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	rm.add_child(rv)

	var c_title := Label.new()
	c_title.text = "Founder Profile & Appearance"
	c_title.add_theme_font_size_override("font_size", 22)
	rv.add_child(c_title)

	var n_lbl := Label.new()
	n_lbl.text = "Entrepreneur Name:"
	rv.add_child(n_lbl)
	_name_input = LineEdit.new()
	_name_input.text = "Alex Mercer"
	rv.add_child(_name_input)

	var b_lbl := Label.new()
	b_lbl.text = "Starting Background:"
	rv.add_child(b_lbl)
	_bg_option = OptionButton.new()
	_bg_option.add_item("Balanced ($1,200 savings)")
	_bg_option.add_item("Analyst (+Finance & Research Knowledge)")
	_bg_option.add_item("Maker (+Innovation & $1,350 savings)")
	_bg_option.add_item("Connector (+Communication & Reputation)")
	rv.add_child(_bg_option)

	var j_lbl := Label.new()
	j_lbl.text = "Jacket Style Color:"
	rv.add_child(j_lbl)
	_jacket_option = OptionButton.new()
	_jacket_option.add_item("Harbor Blue")
	_jacket_option.add_item("Emerald Venture")
	_jacket_option.add_item("Crimson Founder")
	_jacket_option.add_item("Gold Horizon")
	rv.add_child(_jacket_option)

	var controls_info := Label.new()
	controls_info.text = "Controls:\n• WASD / Arrows: Move & Drive   • Shift: Sprint   • Space: Jump / Drift\n• Right-Drag: Orbit Camera   • Scroll: Zoom\n• E: Talk / Lease Plot / Manage Shop / Dock / Dealership\n• F: Drive Vehicle   • R: Runway FM Radio   • H: Horn\n• B: Business Hub   • T: Strategy Board & 2x2 Matrix\n• M: Blueprint Map   • J: Learning Journal"
	controls_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	controls_info.modulate = Color(0.80, 0.88, 0.94)
	rv.add_child(controls_info)

	# Floating Settings Modal
	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.custom_minimum_size = Vector2(420, 320)
	_settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	_settings_panel.offset_left = -210
	_settings_panel.offset_top = -160
	_settings_panel.offset_right = 210
	_settings_panel.offset_bottom = 160
	add_child(_settings_panel)

	var sm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		sm.add_theme_constant_override(side, 20)
	_settings_panel.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 10)
	sm.add_child(sv)

	var stitle := Label.new()
	stitle.text = "Settings & Accessibility"
	stitle.add_theme_font_size_override("font_size", 20)
	sv.add_child(stitle)

	var sub_chk := CheckBox.new()
	sub_chk.text = "Enable Dialogue Subtitles"
	sub_chk.button_pressed = bool(GameState.settings.get("subtitles_enabled", true))
	sub_chk.toggled.connect(func(v: bool) -> void: GameState.settings["subtitles_enabled"] = v)
	sv.add_child(sub_chk)

	var weather_chk := CheckBox.new()
	weather_chk.text = "Enable Dynamic Weather Effects"
	weather_chk.button_pressed = bool(GameState.settings.get("weather_enabled", true))
	weather_chk.toggled.connect(func(v: bool) -> void: GameState.settings["weather_enabled"] = v)
	sv.add_child(weather_chk)

	var mute_chk := CheckBox.new()
	mute_chk.text = "Mute All Audio"
	mute_chk.button_pressed = bool(GameState.settings.get("muted", false))
	mute_chk.toggled.connect(func(v: bool) -> void:
		GameState.settings["muted"] = v
		EventBus.settings_changed.emit()
	)
	sv.add_child(mute_chk)

	var close_set := Button.new()
	close_set.text = "Done"
	close_set.pressed.connect(func() -> void: _settings_panel.visible = false)
	sv.add_child(close_set)


func _refresh_save_buttons() -> void:
	var s1: Dictionary = SaveSystem.get_save_summary("slot_1")
	_continue_btn.disabled = s1.is_empty()
	if not s1.is_empty():
		_continue_btn.text = "Load Slot 1 (%s — Day %d, Ch %d)" % [s1.get("player_name", ""), int(s1.get("day", 1)), int(s1.get("chapter", 1))]

	var sa: Dictionary = SaveSystem.get_save_summary("autosave")
	_autosave_btn.disabled = sa.is_empty()
	if not sa.is_empty():
		_autosave_btn.text = "Load Autosave (%s — Day %d, Ch %d)" % [sa.get("player_name", ""), int(sa.get("day", 1)), int(sa.get("chapter", 1))]


func _on_start_new_career() -> void:
	AudioManager.play_sfx("click")
	var bg_map: Array = ["Balanced", "Analyst", "Maker", "Connector"]
	var jacket_colors: Array = [
		[0.16, 0.48, 0.78],
		[0.18, 0.62, 0.42],
		[0.76, 0.24, 0.28],
		[0.82, 0.64, 0.18],
	]
	var bg_choice: String = bg_map[_bg_option.selected]
	var app: Dictionary = GameState.appearance.duplicate(true)
	app["jacket_color"] = jacket_colors[_jacket_option.selected]

	GameState.reset_new_game(_name_input.text, bg_choice, app)
	Economy.initialize_economy(20261201)
	BusinessEngine.reset()
	BusinessReasoningEngine.reset()
	get_tree().change_scene_to_file("res://scenes/world/TownMap.tscn")


func _on_load_slot(slot_name: String) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = SaveSystem.load_game(slot_name)
	if res.get("ok", false):
		get_tree().change_scene_to_file("res://scenes/world/TownMap.tscn")
	else:
		_status_label.text = str(res.get("error", "Failed to load save."))
