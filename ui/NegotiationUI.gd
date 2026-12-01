extends PanelContainer
## Multi-Round Harvard "Getting to Yes" & BATNA Negotiation Mini-Game.

signal closed

var _npc_id: String = ""
var _profile: Dictionary = {}
var _round: int = 1
var _trust: float = 60.0
var _current_offer: float = 12.0

var _title_lbl: Label
var _meter_lbl: Label
var _log_lbl: Label
var _tactic_btns: HBoxContainer
var _accept_btn: Button


func _ready() -> void:
	visible = false
	anchors_preset = Control.PRESET_CENTER
	custom_minimum_size = Vector2(640, 420)
	offset_left = -320
	offset_top = -210
	offset_right = 320
	offset_bottom = 210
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
	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Walk Away [Esc]"
	close_btn.pressed.connect(close_table)
	top.add_child(close_btn)
	root.add_child(top)

	_meter_lbl = Label.new()
	_meter_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_meter_lbl)

	_log_lbl = Label.new()
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_log_lbl)

	_tactic_btns = HBoxContainer.new()
	_tactic_btns.add_theme_constant_override("separation", 8)
	var b1 := Button.new()
	b1.text = "Cite BATNA Alternative"
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.pressed.connect(func() -> void: _play_tactic("batna"))
	_tactic_btns.add_child(b1)

	var b2 := Button.new()
	b2.text = "Propose Win-Win Value Trade"
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.pressed.connect(func() -> void: _play_tactic("winwin"))
	_tactic_btns.add_child(b2)

	var b3 := Button.new()
	b3.text = "Push Hard Anchor"
	b3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b3.pressed.connect(func() -> void: _play_tactic("hardball"))
	_tactic_btns.add_child(b3)
	root.add_child(_tactic_btns)

	_accept_btn = Button.new()
	_accept_btn.text = "Sign & Close Deal"
	_accept_btn.pressed.connect(_commit_deal)
	root.add_child(_accept_btn)


func open_negotiation(npc_id: String) -> void:
	_npc_id = npc_id
	_profile = LearningEngine.get_negotiation_profile(npc_id)
	_round = 1
	_trust = 62.0
	_current_offer = float(_profile.get("base_offer", 12.0))
	_log_lbl.text = "Round 1/3: %s\nBATNA Intel: %s" % [_profile.get("goal", ""), _profile.get("batna_hint", "")]
	visible = true
	_refresh()


func close_table() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	_title_lbl.text = "BATNA Negotiation — %s" % _profile.get("name", "")
	_meter_lbl.text = "Round: %d/3 | Trust: %.0f%% | Your BATNA Leverage: %.0f%% | Current Offer: %.1f%s" % [
		_round,
		_trust,
		float(_profile.get("batna_strength", 50.0)),
		_current_offer,
		_profile.get("unit", ""),
	]
	for b in _tactic_btns.get_children():
		(b as Button).disabled = _round > 3 or _trust <= 15.0
	_accept_btn.disabled = _trust <= 15.0


func _play_tactic(tactic: String) -> void:
	if _round > 3:
		return
	var batna: float = float(_profile.get("batna_strength", 50.0))
	var base_v: float = float(_profile.get("base_offer", 12.0))
	var max_v: float = float(_profile.get("max_offer", 24.0))
	var step: float = (max_v - base_v) * 0.30

	var msg: String = ""
	if tactic == "batna":
		if batna >= 65.0:
			_current_offer += step * 1.15
			_trust = clampf(_trust + 4.0, 0.0, 100.0)
			msg = "Strong BATNA respected! Counterparty improved terms to %.1f%s." % [_current_offer, _profile.get("unit", "")]
		else:
			_current_offer += step * 0.35
			_trust = clampf(_trust - 6.0, 0.0, 100.0)
			msg = "Your outside alternative looked thin—small concession only."
	elif tactic == "winwin":
		_current_offer += step * 0.90
		_trust = clampf(_trust + 12.0, 0.0, 100.0)
		msg = "Mutual-gain framing raised Trust (+12%) and moved offer to %.1f%s!" % [_current_offer, _profile.get("unit", "")]
	else:
		_trust = clampf(_trust - 22.0, 0.0, 100.0)
		if _trust > 25.0:
			_current_offer += step * 0.70
			msg = "Hardball forced movement, but Trust dropped sharply (-22%)."
		else:
			msg = "Trust collapsed! Counterparty walked away from talks."

	if max_v > base_v:
		_current_offer = clampf(_current_offer, base_v, max_v)
	else:
		_current_offer = clampf(_current_offer, max_v, base_v)

	_round += 1
	_log_lbl.text = msg
	_refresh()


func _commit_deal() -> void:
	LearningEngine.apply_negotiation_outcome(_npc_id, _current_offer, _trust)
	AudioManager.play_sfx("milestone")
	close_table()
