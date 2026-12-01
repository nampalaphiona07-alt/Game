extends PanelContainer
## 40-Second Story-First Pitch Builder & Investor Archetype Simulator (Harvard i-lab).

signal closed

var _story_opt: OptionButton
var _traction_opt: OptionButton
var _beachhead_opt: OptionButton
var _ask_opt: OptionButton
var _investor_opt: OptionButton
var _result_lbl: Label


func _ready() -> void:
	visible = false
	anchors_preset = Control.PRESET_CENTER
	custom_minimum_size = Vector2(720, 480)
	offset_left = -360
	offset_top = -240
	offset_right = 360
	offset_bottom = 240
	_build_ui()


func _build_ui() -> void:
	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var top := HBoxContainer.new()
	var title := Label.new()
	title.text = "40-Second Story-First Pitch Simulator"
	title.add_theme_font_size_override("font_size", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(close_sim)
	top.add_child(close_btn)
	root.add_child(top)

	var sub := Label.new()
	sub.text = "Harvard i-lab rule: Hook listeners in 40 seconds with your human discovery story, prove traction early, focus on a tight beachhead, and tie the ask to milestones."
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(sub)

	_story_opt = _add_row(root, "1. Opening Hook (0-15s):", [
		["Personal Discovery Story ('Why I care')", "personal_discovery"],
		["Problem Statement Only", "problem_only"],
		["$50B Macro TAM Buzzwords", "buzzword_tam"],
	])
	_traction_opt = _add_row(root, "2. Early Proof (15-25s):", [
		["Repeat Paying Customers & Concierge Evidence", "paying_repeat"],
		["Symbolic-Fee Pilot LOIs", "symbolic_pilot"],
		["Unpaid Sign-up Waitlist Count", "waitlist_vanity"],
	])
	_beachhead_opt = _add_row(root, "3. Target Segment (25-33s):", [
		["Narrow 'Hell Yes' Beachhead Segment", "narrow_mvs"],
		["'Everyone in Runway City'", "broad_everyone"],
	])
	_ask_opt = _add_row(root, "4. Milestone Ask (33-40s):", [
		["Capital Tied to 90-Day PMF Milestones", "milestone_tied"],
		["General Operating Cash", "vague_ask"],
	])
	_investor_opt = _add_row(root, "Investor Persona:", [
		["Skeptical Seed VC", "skeptical_vc"],
		["Impact Foundation Officer", "impact_foundation"],
		["Operator Angel Investor", "angel_operator"],
	])

	var pitch_btn := Button.new()
	pitch_btn.text = "Deliver 40-Second Pitch!"
	pitch_btn.pressed.connect(_on_deliver_pitch)
	root.add_child(pitch_btn)

	_result_lbl = Label.new()
	_result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_result_lbl)


func _add_row(parent: VBoxContainer, label_txt: String, choices: Array) -> OptionButton:
	var row := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = label_txt
	lbl.custom_minimum_size = Vector2(210, 0)
	row.add_child(lbl)
	var opt := OptionButton.new()
	opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in range(choices.size()):
		opt.add_item(choices[i][0], i)
		opt.set_item_metadata(i, choices[i][1])
	row.add_child(opt)
	parent.add_child(row)
	return opt


func open_sim() -> void:
	visible = true
	_result_lbl.text = "Best Pitch Score: %.1f / 100.0" % GameState.pitch_best_score


func close_sim() -> void:
	visible = false
	closed.emit()


func _on_deliver_pitch() -> void:
	var s_key: String = str(_story_opt.get_item_metadata(_story_opt.selected))
	var t_key: String = str(_traction_opt.get_item_metadata(_traction_opt.selected))
	var b_key: String = str(_beachhead_opt.get_item_metadata(_beachhead_opt.selected))
	var a_key: String = str(_ask_opt.get_item_metadata(_ask_opt.selected))
	var inv_key: String = str(_investor_opt.get_item_metadata(_investor_opt.selected))

	var res: Dictionary = LearningEngine.evaluate_story_pitch(s_key, t_key, b_key, a_key, inv_key)
	var sc: float = float(res.get("score", 0.0))
	var fb: Array = res.get("feedback", [])
	_result_lbl.text = "Pitch Score: %.1f / 100.0 (Best: %.1f)\n- %s" % [
		sc,
		GameState.pitch_best_score,
		"\n- ".join(fb),
	]
	if sc >= 75.0:
		AudioManager.play_sfx("milestone")
