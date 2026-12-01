extends PanelContainer
## Branching dialogue and negotiation UI for customer discovery, mentors,
## bankers, City Hall, R&D researchers, suppliers, investors, and Expo finale.

signal closed

var _speaker_lbl: Label
var _body_lbl: RichTextLabel
var _choices_box: VBoxContainer
var _feedback_lbl: Label

var _current_npc_id: String = ""
var _current_dialogue: Dictionary = {}


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(720, 360)
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -360
	offset_right = 360
	offset_top = -390
	offset_bottom = -30

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 22)
	_speaker_lbl.modulate = Color(1.0, 0.86, 0.42)
	_speaker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_speaker_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(close_dialogue)
	top.add_child(close_btn)

	_body_lbl = RichTextLabel.new()
	_body_lbl.custom_minimum_size = Vector2(0, 110)
	_body_lbl.fit_content = false
	vbox.add_child(_body_lbl)

	_feedback_lbl = Label.new()
	_feedback_lbl.modulate = Color(0.55, 0.95, 0.72)
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(_feedback_lbl)

	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 6)
	vbox.add_child(_choices_box)


func open_dialogue(npc_id: String, npc_name: String, dialogue_id: String, npc_role: String) -> void:
	_current_npc_id = npc_id
	_current_dialogue = DataManager.dialogues.get(dialogue_id, {})
	if _current_dialogue.is_empty():
		return
	_speaker_lbl.text = "%s — %s" % [npc_name, npc_role.capitalize()]
	_feedback_lbl.text = ""
	visible = true
	_show_node(str(_current_dialogue.get("start", "greeting")))


func _show_node(node_id: String) -> void:
	if node_id == "end" or node_id.is_empty():
		close_dialogue()
		return
	var nodes: Dictionary = _current_dialogue.get("nodes", {})
	var node: Dictionary = nodes.get(node_id, {})
	if node.is_empty():
		close_dialogue()
		return

	_body_lbl.text = str(node.get("text", ""))
	for child in _choices_box.get_children():
		child.queue_free()

	for choice in node.get("choices", []):
		var btn := Button.new()
		btn.text = str(choice.get("label", "Continue"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_on_choice_pressed.bind(choice))
		_choices_box.add_child(btn)


func _on_choice_pressed(choice: Dictionary) -> void:
	AudioManager.play_sfx("click")
	var action_id: String = str(choice.get("action", ""))
	var handoff_actions: Array = [
		"negotiate_supplier_batna",
		"open_negotiation_marcus",
		"pitch_angel_seed",
		"open_pitch_simulator",
	]
	if not action_id.is_empty():
		var note: String = LearningEngine.execute_dialogue_action(action_id, _current_npc_id)
		if not note.is_empty():
			_feedback_lbl.text = note
			EventBus.toast_requested.emit("Conversation Outcome", note, "info")
		MissionEngine.evaluate_progress()
	if action_id in handoff_actions:
		visible = false
		return
	var next_id: String = str(choice.get("next", "end"))
	if next_id == "end":
		close_dialogue()
	else:
		_show_node(next_id)


func close_dialogue() -> void:
	visible = false
	closed.emit()
