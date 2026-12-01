extends CanvasLayer
## In-game HUD coordinating status bars, mission tracker, interaction prompts,
## toast notifications, and all gameplay modal windows.

const BusinessHubScript := preload("res://ui/BusinessHubUI.gd")
const StrategyBoardScript := preload("res://ui/StrategyBoardUI.gd")
const DialogueScript := preload("res://ui/DialogueUI.gd")
const JournalScript := preload("res://ui/LearningJournalUI.gd")
const CityMapScript := preload("res://ui/CityMapUI.gd")
const DealershipScript := preload("res://ui/DealershipUI.gd")

var _top_stats_lbl: Label
var _mission_title_lbl: Label
var _mission_body_lbl: Label
var _score_mini_lbl: Label
var _prompt_lbl: Label
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _biz_hub: PanelContainer
var _strat_board: PanelContainer
var _dialogue_ui: PanelContainer
var _journal_ui: PanelContainer
var _map_ui: PanelContainer
var _dealership_ui: PanelContainer
var _pause_panel: PanelContainer


func _ready() -> void:
	_build_hud()
	_connect_signals()
	_refresh_hud()


func _build_hud() -> void:
	# Top Status Bar
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 48
	add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	var tm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		tm.add_theme_constant_override(side, 10)
	top_bar.add_child(tm)
	tm.add_child(th)

	_top_stats_lbl = Label.new()
	_top_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_top_stats_lbl)

	var next_day_btn := Button.new()
	next_day_btn.text = "Advance Day (+1)"
	next_day_btn.pressed.connect(_on_advance_day_pressed)
	th.add_child(next_day_btn)

	# Left Mission Tracker Card
	var m_panel := PanelContainer.new()
	m_panel.position = Vector2(14, 62)
	m_panel.custom_minimum_size = Vector2(340, 210)
	add_child(m_panel)

	var mm := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		mm.add_theme_constant_override(side, 12)
	m_panel.add_child(mm)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 6)
	mm.add_child(mv)

	_mission_title_lbl = Label.new()
	_mission_title_lbl.add_theme_font_size_override("font_size", 16)
	_mission_title_lbl.modulate = Color(1.0, 0.86, 0.42)
	_mission_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	mv.add_child(_mission_title_lbl)

	_mission_body_lbl = Label.new()
	_mission_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	mv.add_child(_mission_body_lbl)

	_score_mini_lbl = Label.new()
	_score_mini_lbl.modulate = Color(0.75, 0.92, 0.96)
	_score_mini_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	mv.add_child(_score_mini_lbl)

	# Toast Notification Top-Right
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_lbl.offset_left = -420
	_toast_lbl.offset_right = -16
	_toast_lbl.offset_top = 60
	_toast_lbl.offset_bottom = 140
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_toast_lbl.modulate = Color(1.0, 0.95, 0.65)
	add_child(_toast_lbl)

	# Center-Bottom Interaction Prompt
	_prompt_lbl = Label.new()
	_prompt_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt_lbl.offset_left = -220
	_prompt_lbl.offset_right = 220
	_prompt_lbl.offset_top = -100
	_prompt_lbl.offset_bottom = -64
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 18)
	_prompt_lbl.modulate = Color(1.0, 0.96, 0.72)
	add_child(_prompt_lbl)

	# Bottom Quick Hotbar
	var hotbar := HBoxContainer.new()
	hotbar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hotbar.offset_top = -48
	hotbar.offset_bottom = -8
	hotbar.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar.add_theme_constant_override("separation", 10)
	add_child(hotbar)

	var buttons: Array = [
		["[B] Business Hub", "business_hub"],
		["[T] Strategy Board", "strategy_board"],
		["[M] City Map", "city_map"],
		["[J] Learning Journal", "journal"],
		["Save Game", "save_slot1"],
		["[Esc] Menu", "pause"],
	]
	for spec in buttons:
		var btn := Button.new()
		btn.text = spec[0]
		btn.pressed.connect(_open_panel_by_name.bind(spec[1]))
		hotbar.add_child(btn)

	# Modals
	_biz_hub = BusinessHubScript.new()
	_biz_hub.closed.connect(_on_modal_closed)
	add_child(_biz_hub)

	_strat_board = StrategyBoardScript.new()
	_strat_board.closed.connect(_on_modal_closed)
	add_child(_strat_board)

	_dialogue_ui = DialogueScript.new()
	_dialogue_ui.closed.connect(_on_modal_closed)
	add_child(_dialogue_ui)

	_journal_ui = JournalScript.new()
	_journal_ui.closed.connect(_on_modal_closed)
	add_child(_journal_ui)

	_map_ui = CityMapScript.new()
	_map_ui.closed.connect(_on_modal_closed)
	add_child(_map_ui)

	_dealership_ui = DealershipScript.new()
	_dealership_ui.closed.connect(_on_modal_closed)
	add_child(_dealership_ui)

	_build_pause_panel()


func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.custom_minimum_size = Vector2(360, 280)
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.offset_left = -180
	_pause_panel.offset_right = 180
	_pause_panel.offset_top = -140
	_pause_panel.offset_bottom = 140
	add_child(_pause_panel)

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 20)
	_pause_panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var lbl := Label.new()
	lbl.text = "Runway City — Pause Menu"
	lbl.add_theme_font_size_override("font_size", 20)
	v.add_child(lbl)

	var save_btn := Button.new()
	save_btn.text = "Save Career to Slot 1"
	save_btn.pressed.connect(func() -> void: SaveSystem.save_game("slot_1"))
	v.add_child(save_btn)

	var mute_btn := Button.new()
	mute_btn.text = "Toggle Audio Mute"
	mute_btn.pressed.connect(func() -> void:
		GameState.settings["muted"] = not bool(GameState.settings.get("muted", false))
		EventBus.settings_changed.emit()
	)
	v.add_child(mute_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Return to Main Menu"
	menu_btn.pressed.connect(func() -> void:
		SaveSystem.save_game("autosave")
		get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
	)
	v.add_child(menu_btn)

	var resume_btn := Button.new()
	resume_btn.text = "Resume Game"
	resume_btn.pressed.connect(func() -> void:
		_pause_panel.visible = false
		_on_modal_closed()
	)
	v.add_child(resume_btn)


func _connect_signals() -> void:
	EventBus.toast_requested.connect(_on_toast)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.ui_panel_requested.connect(_open_panel_by_name)
	EventBus.plot_lease_requested.connect(func(_pid: String) -> void: _open_panel_by_name("business_hub"))
	EventBus.dealership_requested.connect(func() -> void: _open_panel_by_name("dealership"))
	EventBus.delivery_mission_updated.connect(func(_d: Dictionary) -> void: _refresh_hud())
	EventBus.interaction_prompt_changed.connect(func(txt: String) -> void: _prompt_lbl.text = txt)
	EventBus.economy_day_ticked.connect(func(_d: int, _s: Dictionary) -> void: _refresh_hud())
	EventBus.mission_updated.connect(func(_c: int) -> void: _refresh_hud())
	EventBus.business_created.connect(func(_b: Dictionary) -> void: _refresh_hud())
	EventBus.business_updated.connect(func(_id: String) -> void: _refresh_hud())
	EventBus.district_changed.connect(func(_id: String, _nm: String) -> void: _refresh_hud())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_business_hub"):
		_open_panel_by_name("business_hub")
	elif event.is_action_pressed("open_strategy_board"):
		_open_panel_by_name("strategy_board")
	elif event.is_action_pressed("open_map"):
		_open_panel_by_name("city_map")
	elif event.is_action_pressed("open_journal") or event.is_action_pressed("open_inventory"):
		_open_panel_by_name("journal")
	elif event.is_action_pressed("open_pause"):
		_open_panel_by_name("pause")


func _open_panel_by_name(panel_name: String) -> void:
	if panel_name == "save_slot1":
		SaveSystem.save_game("slot_1")
		return
	var target: Control = null
	match panel_name:
		"business_hub":
			target = _biz_hub
		"strategy_board":
			target = _strat_board
		"city_map":
			target = _map_ui
		"journal":
			target = _journal_ui
		"dealership":
			target = _dealership_ui
		"pause":
			target = _pause_panel
	if target == null:
		return

	var opening: bool = not target.visible
	_close_all_modals()
	if opening:
		match panel_name:
			"business_hub":
				_biz_hub.open_hub()
			"strategy_board":
				_strat_board.open_board()
			"city_map":
				_map_ui.open_map()
			"journal":
				_journal_ui.open_journal()
			"dealership":
				_dealership_ui.open_dealership()
			"pause":
				_pause_panel.visible = true
		_set_town_modal(true)
	_refresh_hud()


func _on_dialogue_requested(npc_id: String, npc_name: String, dialogue_id: String, npc_role: String) -> void:
	_close_all_modals()
	_dialogue_ui.open_dialogue(npc_id, npc_name, dialogue_id, npc_role)
	_set_town_modal(true)


func _close_all_modals() -> void:
	var any_was_open: bool = (
		_biz_hub.visible
		or _strat_board.visible
		or _dialogue_ui.visible
		or _journal_ui.visible
		or _map_ui.visible
		or _dealership_ui.visible
		or _pause_panel.visible
	)
	_biz_hub.visible = false
	_strat_board.visible = false
	_dialogue_ui.visible = false
	_journal_ui.visible = false
	_map_ui.visible = false
	_dealership_ui.visible = false
	_pause_panel.visible = false
	if any_was_open:
		_set_town_modal(false)


func _on_modal_closed() -> void:
	_set_town_modal(false)
	_refresh_hud()


func _set_town_modal(is_open: bool) -> void:
	var town := get_tree().get_first_node_in_group("town_map")
	if town != null and town.has_method("set_ui_modal_open"):
		town.set_ui_modal_open(is_open)


func _on_advance_day_pressed() -> void:
	var town := get_tree().get_first_node_in_group("town_map")
	if town != null and town.has_method("advance_full_day"):
		town.advance_full_day()
	_refresh_hud()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""
	if Engine.get_process_frames() % 20 == 0:
		_refresh_hud()


func _refresh_hud() -> void:
	var dist_name: String = str(DataManager.get_district(GameState.current_district_id).get("name", GameState.current_district_id))
	var nw: float = GameState.compute_net_worth(BusinessEngine.businesses)
	_top_stats_lbl.text = "Cash: $%.2f | Net Worth: $%.2f | Day %d (%02d:00, %s) | %s | Trunk: %d/%d" % [
		GameState.personal_cash,
		nw,
		GameState.day,
		int(GameState.time_of_day),
		GameState.season.capitalize(),
		dist_name,
		GameState.get_cargo_total(),
		GameState.get_vehicle_cargo_capacity(),
	]

	var prog: Dictionary = MissionEngine.evaluate_progress()
	if not GameState.active_delivery.is_empty():
		var d_left: int = int(ceil(float(GameState.active_delivery.get("time_left", 0.0))))
		_mission_title_lbl.text = "CONCIERGE DELIVERY (%ds left)" % d_left
		_mission_body_lbl.text = "Deliver 3 crates to %s for $%.2f (+8%% PMF)!\nFollow the green beacon!" % [
			str(GameState.active_delivery.get("dest_name", "")),
			float(GameState.active_delivery.get("payout", 0.0)),
		]
	elif GameState.free_play_mode:
		_mission_title_lbl.text = "FREE-PLAY MODE — Runway City Empire"
		_mission_body_lbl.text = "Campaign complete! Continue expanding across industries, districts, and trade corridors."
	else:
		_mission_title_lbl.text = str(prog.get("title", "Chapter 1"))
		var lines: Array = []
		for obj in prog.get("objectives", []):
			var mark: String = "[x]" if bool(obj.get("met", false)) else "[ ]"
			lines.append("%s %s" % [mark, str(obj.get("text", ""))])
		_mission_body_lbl.text = "\n".join(lines)

	_score_mini_lbl.text = "Sat: %.0f%% | Resil: %.0f%% | Know: %.0f%% | Sust: %.0f%% | Rep: %.0f%%" % [
		float(GameState.scorecard.get("customer_satisfaction", 50.0)),
		float(GameState.scorecard.get("business_resilience", 50.0)),
		float(GameState.scorecard.get("knowledge", 15.0)),
		float(GameState.scorecard.get("sustainability", 55.0)),
		float(GameState.scorecard.get("reputation", 35.0)),
	]


func _on_toast(title: String, message: String, severity: String) -> void:
	_toast_lbl.text = "%s\n%s" % [title, message]
	_toast_timer = 5.0
	if severity == "milestone":
		AudioManager.play_sfx("milestone")
	elif severity == "cash":
		AudioManager.play_sfx("cash")
	else:
		AudioManager.play_sfx("alert")
