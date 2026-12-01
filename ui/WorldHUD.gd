extends CanvasLayer
## In-game HUD coordinating status bars, mission tracker, interaction prompts,
## toast notifications, and all gameplay modal windows.

const BusinessHubScript := preload("res://ui/BusinessHubUI.gd")
const StrategyBoardScript := preload("res://ui/StrategyBoardUI.gd")
const DialogueScript := preload("res://ui/DialogueUI.gd")
const JournalScript := preload("res://ui/LearningJournalUI.gd")
const CityMapScript := preload("res://ui/CityMapUI.gd")
const DealershipScript := preload("res://ui/DealershipUI.gd")
const ShopQuickScript := preload("res://ui/ShopQuickMenu.gd")
const DockPickerScript := preload("res://ui/DockPickerUI.gd")
const NegotiationScript := preload("res://ui/NegotiationUI.gd")
const PitchSimScript := preload("res://ui/PitchSimulatorUI.gd")

var _top_stats_lbl: Label
var _heat_lbl: Label
var _chronicle_lbl: Label
var _mission_title_lbl: Label
var _mission_body_lbl: Label
var _score_mini_lbl: Label
var _prompt_lbl: Label
var _toast_lbl: Label
var _toast_timer: float = 0.0
var _minimap_ctrl: Control
var _diag_panel: PanelContainer
var _diag_lbl: Label

var _biz_hub: PanelContainer
var _strat_board: PanelContainer
var _dialogue_ui: PanelContainer
var _journal_ui: PanelContainer
var _map_ui: PanelContainer
var _dealership_ui: PanelContainer
var _shop_quick_ui: PanelContainer
var _dock_picker_ui: PanelContainer
var _negotiation_ui: PanelContainer
var _pitch_sim_ui: PanelContainer
var _pause_panel: PanelContainer
var _drive_lbl: Label


func _ready() -> void:
	_build_hud()
	_apply_vice_coast_theme()
	_connect_signals()
	_refresh_hud()


func _apply_vice_coast_theme() -> void:
	var th := Theme.new()
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.06, 0.11, 0.18, 0.94)
	pstyle.border_color = Color(0.18, 0.72, 0.78, 0.75)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(8)
	th.set_stylebox("panel", "PanelContainer", pstyle)

	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.12, 0.22, 0.34, 0.95)
	btn_norm.border_color = Color(0.24, 0.68, 0.76, 0.7)
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(6)
	btn_norm.content_margin_left = 10
	btn_norm.content_margin_right = 10
	btn_norm.content_margin_top = 6
	btn_norm.content_margin_bottom = 6
	th.set_stylebox("normal", "Button", btn_norm)

	var btn_hover := btn_norm.duplicate()
	btn_hover.bg_color = Color(0.18, 0.36, 0.50, 0.98)
	btn_hover.border_color = Color(0.42, 0.92, 0.88, 0.95)
	th.set_stylebox("hover", "Button", btn_hover)

	for ch in get_children():
		if ch is Control:
			(ch as Control).theme = th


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

	_heat_lbl = Label.new()
	_heat_lbl.modulate = Color(1.0, 0.82, 0.28)
	th.add_child(_heat_lbl)

	var next_day_btn := Button.new()
	next_day_btn.text = "Advance Day (+1)"
	next_day_btn.pressed.connect(_on_advance_day_pressed)
	th.add_child(next_day_btn)

	# Runway Chronicle News Ticker strip
	_chronicle_lbl = Label.new()
	_chronicle_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_chronicle_lbl.offset_top = 48
	_chronicle_lbl.offset_bottom = 68
	_chronicle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chronicle_lbl.modulate = Color(0.68, 0.94, 0.96)
	_chronicle_lbl.text = GameState.chronicle_headline
	add_child(_chronicle_lbl)

	# Left Mission Tracker Card
	var m_panel := PanelContainer.new()
	m_panel.position = Vector2(14, 72)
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

	# Driving Telemetry Pill (Speed, Radio & Cold-Chain)
	_drive_lbl = Label.new()
	_drive_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_drive_lbl.offset_left = -240
	_drive_lbl.offset_right = 240
	_drive_lbl.offset_top = -132
	_drive_lbl.offset_bottom = -104
	_drive_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drive_lbl.modulate = Color(0.45, 0.95, 0.88)
	_drive_lbl.visible = false
	add_child(_drive_lbl)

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

	_shop_quick_ui = ShopQuickScript.new()
	_shop_quick_ui.closed.connect(_on_modal_closed)
	add_child(_shop_quick_ui)

	_dock_picker_ui = DockPickerScript.new()
	_dock_picker_ui.closed.connect(_on_modal_closed)
	add_child(_dock_picker_ui)

	_negotiation_ui = NegotiationScript.new()
	_negotiation_ui.closed.connect(_on_modal_closed)
	add_child(_negotiation_ui)

	_pitch_sim_ui = PitchSimScript.new()
	_pitch_sim_ui.closed.connect(_on_modal_closed)
	add_child(_pitch_sim_ui)

	# Live Corner Minimap Radar (bottom-right)
	var mini_wrap := PanelContainer.new()
	mini_wrap.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mini_wrap.offset_left = -196
	mini_wrap.offset_top = -236
	mini_wrap.offset_right = -14
	mini_wrap.offset_bottom = -54
	_minimap_ctrl = Control.new()
	_minimap_ctrl.custom_minimum_size = Vector2(174, 174)
	_minimap_ctrl.draw.connect(_draw_minimap)
	mini_wrap.add_child(_minimap_ctrl)
	add_child(mini_wrap)

	# Instant Diagnostic Reflection Card (bottom-left above hotbar)
	_diag_panel = PanelContainer.new()
	_diag_panel.visible = false
	_diag_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_diag_panel.offset_left = 14
	_diag_panel.offset_top = -180
	_diag_panel.offset_right = 410
	_diag_panel.offset_bottom = -56
	var dv := VBoxContainer.new()
	_diag_panel.add_child(dv)
	_diag_lbl = Label.new()
	_diag_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_diag_lbl.modulate = Color(1.0, 0.88, 0.55)
	dv.add_child(_diag_lbl)
	var d_ok := Button.new()
	d_ok.text = "Dismiss Diagnostic"
	d_ok.pressed.connect(func() -> void: _diag_panel.visible = false)
	dv.add_child(d_ok)
	add_child(_diag_panel)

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
	EventBus.shop_quick_menu_requested.connect(_on_shop_quick_requested)
	EventBus.dock_picker_requested.connect(_on_dock_picker_requested)
	EventBus.negotiation_requested.connect(_on_negotiation_requested)
	EventBus.pitch_simulator_requested.connect(_on_pitch_sim_requested)
	EventBus.chronicle_updated.connect(func(h: String) -> void:
		if _chronicle_lbl != null:
			_chronicle_lbl.text = h
	)
	EventBus.reflection_report_ready.connect(_on_reflection_ready)
	EventBus.delivery_mission_updated.connect(func(_d: Dictionary) -> void: _refresh_hud())
	EventBus.vehicle_mission_updated.connect(func(_m: Dictionary) -> void: _refresh_hud())
	EventBus.heat_changed.connect(func(_s: int) -> void: _refresh_hud())
	EventBus.briefcase_collected.connect(func(_c: int, _t: int) -> void: _refresh_hud())
	EventBus.stunt_jump_landed.connect(func(_c: int, _b: float) -> void: _refresh_hud())
	EventBus.vehicle_hp_changed.connect(func(_h: float, _m: float) -> void: _refresh_hud())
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
		if _is_any_modal_open() and not _pause_panel.visible:
			_close_all_modals()
			_refresh_hud()
		else:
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
	_sync_modal_lock()
	_refresh_hud()


func _on_dialogue_requested(npc_id: String, npc_name: String, dialogue_id: String, npc_role: String) -> void:
	_close_all_modals()
	_dialogue_ui.open_dialogue(npc_id, npc_name, dialogue_id, npc_role)
	_sync_modal_lock()


func _on_shop_quick_requested(biz_id: String) -> void:
	_close_all_modals()
	_shop_quick_ui.open_for_business(biz_id)
	_sync_modal_lock()


func _on_dock_picker_requested(dock_name: String) -> void:
	_close_all_modals()
	_dock_picker_ui.open_picker(dock_name)
	_sync_modal_lock()


func _on_negotiation_requested(npc_id: String) -> void:
	_close_all_modals()
	_negotiation_ui.open_negotiation(npc_id)
	_sync_modal_lock()


func _on_pitch_sim_requested() -> void:
	_close_all_modals()
	_pitch_sim_ui.open_sim()
	_sync_modal_lock()


func _on_reflection_ready(report: Dictionary) -> void:
	if _diag_panel == null or _diag_lbl == null:
		return
	var alts: Array = report.get("alternatives", [])
	var alt_txt: String = str(alts[0]) if not alts.is_empty() else ""
	_diag_lbl.text = "DIAGNOSTIC: %s\nPrinciple: %s\nFix: %s" % [
		str(report.get("title", "")),
		str(report.get("relevant_principle", "")),
		alt_txt,
	]
	_diag_panel.visible = true


func _is_any_modal_open() -> bool:
	return (
		_biz_hub.visible
		or _strat_board.visible
		or _dialogue_ui.visible
		or _journal_ui.visible
		or _map_ui.visible
		or _dealership_ui.visible
		or _shop_quick_ui.visible
		or _dock_picker_ui.visible
		or _negotiation_ui.visible
		or _pitch_sim_ui.visible
		or _pause_panel.visible
	)


func _close_all_modals() -> void:
	_biz_hub.visible = false
	_strat_board.visible = false
	_dialogue_ui.visible = false
	_journal_ui.visible = false
	_map_ui.visible = false
	_dealership_ui.visible = false
	_shop_quick_ui.visible = false
	_dock_picker_ui.visible = false
	_negotiation_ui.visible = false
	_pitch_sim_ui.visible = false
	_pause_panel.visible = false
	_sync_modal_lock()


func _on_modal_closed() -> void:
	_sync_modal_lock()
	_refresh_hud()


func _sync_modal_lock() -> void:
	var town := get_tree().get_first_node_in_group("town_map")
	if town != null and town.has_method("set_ui_modal_open"):
		town.set_ui_modal_open(_is_any_modal_open())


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
	if _minimap_ctrl != null and Engine.get_process_frames() % 8 == 0:
		_minimap_ctrl.queue_redraw()


func _draw_minimap() -> void:
	if _minimap_ctrl == null:
		return
	var sz := Vector2(174.0, 174.0)
	var center := sz * 0.5
	_minimap_ctrl.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.06, 0.11, 0.18, 0.92))
	var px: float = GameState.player_position.x
	var pz: float = GameState.player_position.z
	var scale_m: float = 0.85

	# Road grid lines around player
	for r in [-105.0, -36.0, 36.0, 108.0]:
		var ry: float = center.y + (r - pz) * scale_m
		if ry >= 0.0 and ry <= sz.y:
			_minimap_ctrl.draw_line(Vector2(0.0, ry), Vector2(sz.x, ry), Color(0.28, 0.34, 0.44), 3.0)
		var rx: float = center.x + (r - px) * scale_m
		if rx >= 0.0 and rx <= sz.x:
			_minimap_ctrl.draw_line(Vector2(rx, 0.0), Vector2(rx, sz.y), Color(0.28, 0.34, 0.44), 3.0)

	# Plots (green = yours, amber = FOR LEASE)
	for p in DataManager.plots:
		var pa: Array = p.get("pos", [0.0, 0.0, 0.0])
		var dp := center + Vector2((float(pa[0]) - px) * scale_m, (float(pa[2]) - pz) * scale_m)
		if dp.x >= 4.0 and dp.x <= sz.x - 4.0 and dp.y >= 4.0 and dp.y <= sz.y - 4.0:
			var owned: bool = not BusinessEngine.get_business_for_plot(str(p.get("id", ""))).is_empty()
			_minimap_ctrl.draw_circle(dp, 3.8, Color(0.25, 0.95, 0.55) if owned else Color(0.95, 0.78, 0.25))

	# Active Delivery Beacon (Green)
	if not GameState.active_delivery.is_empty():
		var ta: Array = GameState.active_delivery.get("target_pos", [0.0, 0.0, 0.0])
		var tp := center + Vector2((float(ta[0]) - px) * scale_m, (float(ta[2]) - pz) * scale_m)
		tp.x = clampf(tp.x, 6.0, sz.x - 6.0)
		tp.y = clampf(tp.y, 6.0, sz.y - 6.0)
		_minimap_ctrl.draw_circle(tp, 5.5, Color(0.20, 1.0, 0.45))

	# Active Vehicle Gig / Payphone Beacon (Cyan)
	var gig_data: Dictionary = GameState.vehicle_mission if not GameState.vehicle_mission.is_empty() else GameState.payphone_contract
	if not gig_data.is_empty():
		var ga: Array = gig_data.get("target_pos", gig_data.get("pos", [0.0, 0.0, 0.0]))
		var gp := center + Vector2((float(ga[0]) - px) * scale_m, (float(ga[2]) - pz) * scale_m)
		gp.x = clampf(gp.x, 6.0, sz.x - 6.0)
		gp.y = clampf(gp.y, 6.0, sz.y - 6.0)
		_minimap_ctrl.draw_circle(gp, 5.5, Color(0.22, 0.88, 1.0))

	# Player Heading Arrow on Minimap
	var yaw: float = 0.0
	var town := get_tree().get_first_node_in_group("town_map")
	if town != null and town.player != null:
		yaw = town.player.in_vehicle.rotation.y if town.player.in_vehicle != null else town.player.camera_yaw
	var fwd_2d := Vector2(-sin(yaw), -cos(yaw))
	_minimap_ctrl.draw_circle(center, 4.5, Color(1.0, 0.35, 0.55))
	_minimap_ctrl.draw_line(center, center + fwd_2d * 10.0, Color(1.0, 0.90, 0.35), 2.5)


func _refresh_hud() -> void:
	if _drive_lbl != null:
		var town_n := get_tree().get_first_node_in_group("town_map")
		if town_n != null and town_n.player != null and town_n.player.in_vehicle != null:
			var veh: Node3D = town_n.player.in_vehicle
			var mph: int = int(round(absf(float(veh.get("_current_speed"))) * 2.1))
			var v_hp: int = int(round(float(veh.get("hp"))))
			var v_mhp: int = maxi(1, int(round(float(veh.get("max_hp")))))
			var st_names: Array = ["Ambient", "Synth Coast FM", "Founder Talk FM"]
			var st_txt: String = st_names[GameState.radio_station % 3]
			var cc_txt: String = " | Cold-Chain" if GameState.has_cold_chain_vehicle() else ""
			_drive_lbl.text = "%d MPH | HP: %d/%d | Radio: %s%s" % [mph, v_hp, v_mhp, st_txt, cc_txt]
			_drive_lbl.visible = true
		else:
			_drive_lbl.visible = false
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
	if _heat_lbl != null:
		var stars: String = ""
		for s_i in range(5):
			stars += "★" if s_i < GameState.heat_level else "☆"
		_heat_lbl.text = "Heat: %s | Cases: %d/12 | Jumps: %d/6" % [stars, GameState.briefcases_collected.size(), GameState.stunt_jumps_completed.size()]
		_heat_lbl.modulate = Color(1.0, 0.35, 0.35) if GameState.heat_level >= 1 else Color(0.85, 0.92, 0.96)

	var prog: Dictionary = MissionEngine.evaluate_progress()
	if not GameState.active_delivery.is_empty():
		var d_left: int = int(ceil(float(GameState.active_delivery.get("time_left", 0.0))))
		_mission_title_lbl.text = "CONCIERGE DELIVERY (%ds left)" % d_left
		_mission_body_lbl.text = "Deliver 3 crates to %s for $%.2f (+8%% PMF)!\nFollow the green beacon!" % [
			str(GameState.active_delivery.get("dest_name", "")),
			float(GameState.active_delivery.get("payout", 0.0)),
		]
	elif not GameState.vehicle_mission.is_empty():
		var v_left: int = int(ceil(float(GameState.vehicle_mission.get("time_left", 0.0))))
		_mission_title_lbl.text = "%s (%ds)" % [str(GameState.vehicle_mission.get("mode", "Gig")), v_left]
		_mission_body_lbl.text = "Drive to %s for $%.0f (Streak x%d)!\nFollow the cyan beacon!" % [
			str(GameState.vehicle_mission.get("dest_name", "")),
			float(GameState.vehicle_mission.get("payout", 0.0)),
			GameState.vehicle_streak + 1,
		]
	elif not GameState.payphone_contract.is_empty():
		var p_left: int = int(ceil(float(GameState.payphone_contract.get("time_left", 0.0))))
		_mission_title_lbl.text = "PAYPHONE GIG (%ds)" % p_left
		_mission_body_lbl.text = "%s\nReach %s for $%.0f (Cyan beacon)!" % [
			str(GameState.payphone_contract.get("title", "")),
			str(GameState.payphone_contract.get("dest_name", "")),
			float(GameState.payphone_contract.get("payout", 0.0)),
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
