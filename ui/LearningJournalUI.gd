extends PanelContainer
## Learning Journal & Reflective Performance Reports UI.
## Displays Curriculum Mastery across 9 domains, optional reference cards
## citing verified public educational sources, and decision cause-effect logs.

signal closed

var _tabs: TabContainer
var _curriculum_box: VBoxContainer
var _reports_box: VBoxContainer


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(880, 560)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -440
	offset_right = 440
	offset_top = -280
	offset_bottom = 280

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	var title := Label.new()
	title.text = "Entrepreneurial Learning Journal & Decision Diagnostics"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [J]"
	close_btn.pressed.connect(close_journal)
	top.add_child(close_btn)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_tabs)

	var cur_scroll := ScrollContainer.new()
	cur_scroll.name = "Curriculum Mastery & Sources"
	_tabs.add_child(cur_scroll)
	_curriculum_box = VBoxContainer.new()
	_curriculum_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_curriculum_box.add_theme_constant_override("separation", 10)
	cur_scroll.add_child(_curriculum_box)

	var rep_scroll := ScrollContainer.new()
	rep_scroll.name = "Reflective Decision Reports"
	_tabs.add_child(rep_scroll)
	_reports_box = VBoxContainer.new()
	_reports_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reports_box.add_theme_constant_override("separation", 10)
	rep_scroll.add_child(_reports_box)


func open_journal() -> void:
	visible = true
	refresh()


func refresh() -> void:
	for ch in _curriculum_box.get_children():
		ch.queue_free()
	for ch in _reports_box.get_children():
		ch.queue_free()

	for dom in DataManager.curriculum_domains:
		var did: String = str(dom.get("id", ""))
		var mastery: float = float(GameState.knowledge_mastery.get(did, 0.0))
		var p := PanelContainer.new()
		var pm := MarginContainer.new()
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			pm.add_theme_constant_override(side, 10)
		p.add_child(pm)
		var v := VBoxContainer.new()
		pm.add_child(v)

		var h := HBoxContainer.new()
		v.add_child(h)
		var nl := Label.new()
		nl.text = "%s — %.0f%% Mastery" % [str(dom.get("name", did)), mastery]
		nl.add_theme_font_size_override("font_size", 16)
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(nl)

		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = mastery
		bar.custom_minimum_size = Vector2(220, 20)
		h.add_child(bar)

		var topics_lbl := Label.new()
		topics_lbl.text = "Core Topics: " + ", ".join(dom.get("topics", []))
		topics_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		topics_lbl.modulate = Color(0.80, 0.86, 0.92)
		v.add_child(topics_lbl)

		for card in dom.get("reference_cards", []):
			var ref_lbl := Label.new()
			ref_lbl.text = "Reference [%s]: %s — %s (%s)" % [
				str(card.get("source", "")),
				str(card.get("title", "")),
				str(card.get("summary", "")),
				str(card.get("url", "")),
			]
			ref_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
			ref_lbl.modulate = Color(0.68, 0.88, 0.98)
			v.add_child(ref_lbl)

		_curriculum_box.add_child(p)

	if GameState.decision_history.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "No reflective decision diagnostics recorded yet. Conduct interviews, run experiments, or launch a venture!"
		_reports_box.add_child(empty_lbl)
	else:
		var reversed_reports: Array = GameState.decision_history.duplicate()
		reversed_reports.reverse()
		for rep in reversed_reports:
			var rp := PanelContainer.new()
			var rm := MarginContainer.new()
			for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
				rm.add_theme_constant_override(side, 10)
			rp.add_child(rm)
			var rv := VBoxContainer.new()
			rm.add_child(rv)

			var rt := Label.new()
			rt.text = "Day %d — %s" % [int(rep.get("day", 1)), str(rep.get("title", "Diagnostic"))]
			rt.add_theme_font_size_override("font_size", 16)
			rt.modulate = Color(1.0, 0.86, 0.42)
			rv.add_child(rt)

			var body := Label.new()
			body.autowrap_mode = TextServer.AUTOWRAP_WORD
			body.text = "Attempted: %s\nOutcome: %s\nFactors: %s\nPrinciple: %s\nAlternatives: %s" % [
				str(rep.get("attempted", "")),
				str(rep.get("outcome", "")),
				"; ".join(rep.get("factors", [])),
				str(rep.get("relevant_principle", "")),
				"; ".join(rep.get("alternatives", [])),
			]
			rv.add_child(body)
			_reports_box.add_child(rp)


func close_journal() -> void:
	visible = false
	closed.emit()
