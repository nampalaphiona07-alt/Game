extends Control
## Developer Diagnostics & Simulation Verification Console for Runway City.

var _log_box: TextEdit


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.09, 0.12, 0.17)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 24)
	add_child(margin)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)

	var title := Label.new()
	title.text = "Runway City — Developer Diagnostics & Economic Stress-Test"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var run_btn := Button.new()
	run_btn.text = "Run 60-Day Economic & Rule Diagnostics"
	run_btn.pressed.connect(_run_diagnostics)
	top.add_child(run_btn)

	var play_btn := Button.new()
	play_btn.text = "Launch 3D City"
	play_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/world/TownMap.tscn"))
	top.add_child(play_btn)

	var back_btn := Button.new()
	back_btn.text = "Main Menu"
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn"))
	top.add_child(back_btn)

	_log_box = TextEdit.new()
	_log_box.editable = false
	_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_box.text = "Ready. Click 'Run 60-Day Economic & Rule Diagnostics' to verify core invariants.\n"
	v.add_child(_log_box)


func _run_diagnostics() -> void:
	var lines: Array = []
	lines.append("=== Runway City Automated In-Engine Diagnostics ===")
	lines.append("Industries loaded: %d | Goods loaded: %d | Districts loaded: %d | Chapters: %d" % [
		DataManager.industries.size(),
		DataManager.goods.size(),
		DataManager.districts.size(),
		DataManager.chapters.size(),
	])

	GameState.reset_new_game("DiagFounder", "Balanced")
	Economy.initialize_economy(20261201)
	BusinessEngine.reset()
	BusinessReasoningEngine.reset()

	# Test 1: Unvalidated vs Validated Launch
	var b1: Dictionary = BusinessEngine.create_business("Unvalidated Shop", "retail", "meridian_plaza", "neighborhood_essentials", false, ["households"])
	if b1.get("ok", false):
		var bid: String = b1["business"]["id"]
		BusinessEngine.procure_inventory(bid, 30)
		var res_unval: Dictionary = BusinessEngine.process_all_businesses_day(1)
		lines.append("Unvalidated Launch Day 1 -> Revenue: $%.2f, Profit: $%.2f" % [
			float(res_unval.get("total_revenue", 0.0)), float(res_unval.get("total_profit", 0.0))
		])

	# Simulate 60 days checking for negative inventory or NaN cash
	var negative_inv: bool = false
	var nan_detected: bool = false
	LearningEngine.record_discovery_interview("npc_maya_lin", true, "convenient_daily_goods")
	LearningEngine.record_discovery_interview("npc_leo_patel", true, "fresh_local_nutrition")
	for d in range(2, 62):
		GameState.day = d
		GameState.season = GameState.get_season_for_day(d)
		Economy.step_day(d, GameState.season, BusinessEngine.businesses)
		BusinessEngine.process_all_businesses_day(d)
		for b in BusinessEngine.businesses:
			var gid: String = str(b.get("good_id", ""))
			var qty: int = int(b.get("inventory", {}).get(gid, 0))
			if qty < 0:
				negative_inv = true
			if qty < 5 and float(b.get("cash", 0.0)) > 150.0:
				BusinessEngine.procure_inventory(str(b.get("id", "")), 20)
			if is_nan(float(b.get("cash", 0.0))) or is_inf(float(b.get("cash", 0.0))):
				nan_detected = true

	lines.append("60-Day Simulation Complete | Negative Inventory: %s | NaN/Inf: %s | Inflation: %.3f" % [
		str(negative_inv), str(nan_detected), Economy.inflation_index
	])

	var save_res: Dictionary = SaveSystem.save_game("diag_test")
	var load_res: Dictionary = SaveSystem.load_game("diag_test")
	lines.append("Save/Load Round-Trip: save=%s, load=%s" % [str(save_res.get("ok", false)), str(load_res.get("ok", false))])
	lines.append("=== Diagnostics Complete ===")
	_log_box.text = "\n".join(lines)
