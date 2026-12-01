extends PanelContainer
## Interactive Visual Strategy & Brainstorming Board (Section 12).
## Supports movable sticky-note cards, visual relationship links,
## hypothesis experiments, and Mentor Elena Vance feedback.

signal closed

const CARD_COLORS: Dictionary = {
	"problem": Color(0.86, 0.36, 0.34),
	"segment": Color(0.28, 0.62, 0.85),
	"value_prop": Color(0.28, 0.72, 0.48),
	"hypothesis": Color(0.85, 0.65, 0.22),
	"business_model": Color(0.62, 0.40, 0.82),
	"risk": Color(0.55, 0.42, 0.35),
}

var _canvas: Control
var _type_opt: OptionButton
var _title_in: LineEdit
var _body_in: LineEdit
var _status_lbl: Label
var _link_source_id: String = ""
var _link_mode: bool = false
var _matrix_mode: bool = false
var _matrix_btn: Button
var _dragging_card_id: String = ""
var _drag_offset: Vector2 = Vector2.ZERO
var _card_nodes: Dictionary = {}


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(980, 610)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -490
	offset_right = 490
	offset_top = -305
	offset_bottom = 305

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	# Header
	var top := HBoxContainer.new()
	vbox.add_child(top)
	var title := Label.new()
	title.text = "Visual Strategy & Brainstorming Board"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [T]"
	close_btn.pressed.connect(close_board)
	top.add_child(close_btn)

	# Card Creator Toolbar
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	vbox.add_child(bar)

	_type_opt = OptionButton.new()
	_type_opt.add_item("Customer Problem")
	_type_opt.add_item("Target Segment (MVS)")
	_type_opt.add_item("Value Proposition")
	_type_opt.add_item("Falsifiable Hypothesis")
	_type_opt.add_item("CORE / Lever / Multiplier")
	_type_opt.add_item("Operational Risk")
	bar.add_child(_type_opt)

	_title_in = LineEdit.new()
	_title_in.placeholder_text = "Card Title (e.g. Busy Commuters)"
	_title_in.custom_minimum_size = Vector2(200, 0)
	bar.add_child(_title_in)

	_body_in = LineEdit.new()
	_body_in.placeholder_text = "Details / Hypothesis / Evidence..."
	_body_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_body_in)

	var add_btn := Button.new()
	add_btn.text = "+ Add Note"
	add_btn.pressed.connect(_on_add_card)
	bar.add_child(add_btn)

	# Action Toolbar
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	vbox.add_child(actions)

	var link_btn := Button.new()
	link_btn.text = "Link Two Notes"
	link_btn.pressed.connect(_on_toggle_link_mode)
	actions.add_child(link_btn)

	var exp_btn := Button.new()
	exp_btn.text = "Test Hypothesis Experiment"
	exp_btn.pressed.connect(_on_run_experiment)
	actions.add_child(exp_btn)

	var mentor_btn := Button.new()
	mentor_btn.text = "Request Mentor Feedback"
	mentor_btn.pressed.connect(_on_mentor_feedback)
	actions.add_child(mentor_btn)

	_matrix_btn = Button.new()
	_matrix_btn.text = "Toggle 2x2 Positioning Matrix"
	_matrix_btn.pressed.connect(_on_toggle_matrix_mode)
	actions.add_child(_matrix_btn)

	_status_lbl = Label.new()
	_status_lbl.text = "Drag cards to organize. Link Problem -> Segment -> Value Prop -> Hypothesis."
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.modulate = Color(0.75, 0.92, 0.85)
	actions.add_child(_status_lbl)

	# Blueprint Canvas
	var canvas_bg := Panel.new()
	canvas_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_bg.clip_contents = true
	vbox.add_child(canvas_bg)

	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_on_canvas_draw)
	canvas_bg.add_child(_canvas)


func open_board() -> void:
	visible = true
	_rebuild_cards()


func _rebuild_cards() -> void:
	for ch in _canvas.get_children():
		ch.queue_free()
	_card_nodes.clear()

	for c in GameState.strategy_cards:
		var cid: String = str(c.get("id", ""))
		var ctype: String = str(c.get("type", "problem"))
		var card_panel := PanelContainer.new()
		card_panel.custom_minimum_size = Vector2(210, 115)
		card_panel.position = Vector2(float(c.get("x", 40.0)), float(c.get("y", 40.0)))

		var sb := StyleBoxFlat.new()
		sb.bg_color = CARD_COLORS.get(ctype, Color(0.3, 0.4, 0.5)).darkened(0.25)
		sb.border_color = Color(0.95, 0.95, 0.95, 0.65)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		card_panel.add_theme_stylebox_override("panel", sb)

		var mv := MarginContainer.new()
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			mv.add_theme_constant_override(side, 8)
		card_panel.add_child(mv)

		var cv := VBoxContainer.new()
		mv.add_child(cv)

		var hdr := HBoxContainer.new()
		cv.add_child(hdr)
		var tag := Label.new()
		tag.text = ctype.to_upper().replace("_", " ")
		tag.add_theme_font_size_override("font_size", 11)
		tag.modulate = Color(1.0, 0.94, 0.72)
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr.add_child(tag)

		var del_btn := Button.new()
		del_btn.text = "X"
		del_btn.pressed.connect(_on_delete_card.bind(cid))
		hdr.add_child(del_btn)

		var t_lbl := Label.new()
		t_lbl.text = str(c.get("title", "Note"))
		t_lbl.add_theme_font_size_override("font_size", 14)
		cv.add_child(t_lbl)

		var b_lbl := Label.new()
		b_lbl.text = str(c.get("body", ""))
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		b_lbl.add_theme_font_size_override("font_size", 12)
		cv.add_child(b_lbl)

		card_panel.gui_input.connect(_on_card_gui_input.bind(cid, card_panel))
		_canvas.add_child(card_panel)
		_card_nodes[cid] = card_panel

	_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	var sz: Vector2 = _canvas.size
	if _matrix_mode:
		_draw_2x2_matrix(sz)
		return
	# Grid lines
	var grid_col := Color(0.25, 0.35, 0.45, 0.25)
	var x: float = 0.0
	while x < sz.x:
		_canvas.draw_line(Vector2(x, 0.0), Vector2(x, sz.y), grid_col, 1.0)
		x += 40.0
	var y: float = 0.0
	while y < sz.y:
		_canvas.draw_line(Vector2(0.0, y), Vector2(sz.x, y), grid_col, 1.0)
		y += 40.0

	# Relationship links
	for link in GameState.strategy_links:
		var from_id: String = str(link.get("from", ""))
		var to_id: String = str(link.get("to", ""))
		if _card_nodes.has(from_id) and _card_nodes.has(to_id):
			var p1: Control = _card_nodes[from_id]
			var p2: Control = _card_nodes[to_id]
			var c1: Vector2 = p1.position + p1.size * 0.5
			var c2: Vector2 = p2.position + p2.size * 0.5
			_canvas.draw_line(c1, c2, Color(1.0, 0.85, 0.32, 0.88), 3.0)
			_canvas.draw_circle(c2, 5.0, Color(1.0, 0.85, 0.32, 0.95))


func _on_card_gui_input(event: InputEvent, cid: String, panel: Control) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _link_mode:
					_handle_link_click(cid)
					return
				_dragging_card_id = cid
				_drag_offset = mb.position
			else:
				_dragging_card_id = ""
	elif event is InputEventMouseMotion and _dragging_card_id == cid:
		var mm := event as InputEventMouseMotion
		var new_pos: Vector2 = panel.position + mm.relative
		new_pos.x = clampf(new_pos.x, 8.0, maxf(20.0, _canvas.size.x - 220.0))
		new_pos.y = clampf(new_pos.y, 8.0, maxf(20.0, _canvas.size.y - 125.0))
		panel.position = new_pos
		for c in GameState.strategy_cards:
			if c.get("id", "") == cid:
				c["x"] = new_pos.x
				c["y"] = new_pos.y
		_canvas.queue_redraw()


func _handle_link_click(cid: String) -> void:
	if _link_source_id.is_empty():
		_link_source_id = cid
		_status_lbl.text = "Select the second card to connect..."
	else:
		if _link_source_id != cid:
			GameState.strategy_links.append({"from": _link_source_id, "to": cid})
			_status_lbl.text = "Connected cards!"
		_link_source_id = ""
		_link_mode = false
		_canvas.queue_redraw()
		MissionEngine.evaluate_progress()


func _on_toggle_link_mode() -> void:
	_link_mode = not _link_mode
	_link_source_id = ""
	_status_lbl.text = "Click Card 1 then Card 2 to link..." if _link_mode else "Link mode cancelled."


func _on_add_card() -> void:
	AudioManager.play_sfx("click")
	var type_keys: Array = ["problem", "segment", "value_prop", "hypothesis", "business_model", "risk"]
	var ctype: String = type_keys[_type_opt.selected]
	var t: String = _title_in.text.strip_edges()
	var b: String = _body_in.text.strip_edges()
	if t.is_empty():
		t = _type_opt.get_item_text(_type_opt.selected)
	if b.is_empty():
		b = "Validated from Runway City customer discovery."

	var offset_idx: int = GameState.strategy_cards.size()
	var card: Dictionary = {
		"id": "card_%d_%d" % [Time.get_ticks_msec(), offset_idx],
		"type": ctype,
		"title": t,
		"body": b,
		"x": 40.0 + float((offset_idx % 4) * 230),
		"y": 40.0 + float((offset_idx / 4) * 140),
	}
	GameState.strategy_cards.append(card)
	_title_in.text = ""
	_body_in.text = ""
	_rebuild_cards()
	MissionEngine.evaluate_progress()


func _on_delete_card(cid: String) -> void:
	var kept: Array = []
	for c in GameState.strategy_cards:
		if c.get("id", "") != cid:
			kept.append(c)
	GameState.strategy_cards = kept
	var kept_links: Array = []
	for lk in GameState.strategy_links:
		if lk.get("from", "") != cid and lk.get("to", "") != cid:
			kept_links.append(lk)
	GameState.strategy_links = kept_links
	_rebuild_cards()


func _on_run_experiment() -> void:
	AudioManager.play_sfx("click")
	var hyp_text: String = "Current product & pricing fit target segment"
	var card_id: String = "board_test"
	for c in GameState.strategy_cards:
		if c.get("type", "") == "hypothesis":
			hyp_text = "%s: %s" % [c.get("title", ""), c.get("body", "")]
			card_id = str(c.get("id", "board_test"))
			break
	var res: Dictionary = LearningEngine.run_strategy_experiment(card_id, hyp_text)
	if res.get("ok", false):
		var rep: Dictionary = res.get("report", {})
		_status_lbl.text = "%s — %s" % [rep.get("title", ""), rep.get("outcome", "")]
		MissionEngine.evaluate_progress()
	else:
		_status_lbl.text = str(res.get("message", "Unable to run experiment."))


func _on_mentor_feedback() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = LearningEngine.evaluate_strategy_board()
	var fb: Array = res.get("feedback", [])
	if fb.is_empty():
		_status_lbl.text = "Elena Vance: Excellent Strategy Board (%d/100)! Ready for real-world execution." % int(res.get("score", 0))
	else:
		_status_lbl.text = "Elena Vance (%d/100): %s" % [int(res.get("score", 0)), "; ".join(fb)]
	MissionEngine.evaluate_progress()


func _on_toggle_matrix_mode() -> void:
	_matrix_mode = not _matrix_mode
	for cid in _card_nodes.keys():
		(_card_nodes[cid] as Control).visible = not _matrix_mode
	_status_lbl.text = "2x2 Go-To-Market Positioning Matrix (Quality vs. Price). Scout MetroMart in Meridian Plaza to plot rivals!" if _matrix_mode else "Sticky-note brainstorming canvas active."
	_canvas.queue_redraw()


func _draw_2x2_matrix(sz: Vector2) -> void:
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.5
	_canvas.draw_line(Vector2(40.0, cy), Vector2(sz.x - 40.0, cy), Color(0.75, 0.85, 0.95, 0.7), 2.0)
	_canvas.draw_line(Vector2(cx, 30.0), Vector2(cx, sz.y - 30.0), Color(0.75, 0.85, 0.95, 0.7), 2.0)

	var font: Font = ThemeDB.fallback_font
	_canvas.draw_string(font, Vector2(sz.x - 165.0, cy - 10.0), "HIGH QUALITY ->", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	_canvas.draw_string(font, Vector2(45.0, cy - 10.0), "<- LOW QUALITY", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	_canvas.draw_string(font, Vector2(cx + 10.0, 48.0), "PREMIUM PRICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	_canvas.draw_string(font, Vector2(cx + 10.0, sz.y - 36.0), "VALUE / LOW PRICE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)

	# Plot scouted rivals
	for did in GameState.scouted_competitors.keys():
		var intel: Dictionary = GameState.scouted_competitors[did]
		var r_qual: float = float(intel.get("rival_quality", 54.0))
		var rx: float = clampf((r_qual / 100.0) * (sz.x - 140.0) + 70.0, 60.0, sz.x - 80.0)
		var ry: float = clampf(cy + 25.0, 50.0, sz.y - 50.0)
		_canvas.draw_circle(Vector2(rx, ry), 10.0, Color(0.92, 0.28, 0.28))
		_canvas.draw_string(font, Vector2(rx + 14.0, ry + 5.0), "%s ($%.0f, Q:%d)" % [intel.get("rival_name", "Rival"), float(intel.get("rival_price", 20.0)), int(r_qual)], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.7, 0.7))

	# Plot player ventures
	for b in BusinessEngine.businesses:
		var qual: float = float(b.get("quality", 55.0))
		var m_price: float = Economy.get_market_price(str(b.get("district_id", "meridian_plaza")), str(b.get("good_id", "")))
		var price_ratio: float = clampf(float(b.get("price", m_price)) / maxf(1.0, m_price), 0.5, 1.5)
		var px: float = clampf((qual / 100.0) * (sz.x - 140.0) + 70.0, 60.0, sz.x - 80.0)
		var py: float = clampf(sz.y - ((price_ratio - 0.5) * (sz.y - 100.0) + 50.0), 50.0, sz.y - 50.0)
		_canvas.draw_circle(Vector2(px, py), 11.0, Color(0.24, 0.92, 0.56))
		_canvas.draw_string(font, Vector2(px + 14.0, py + 5.0), "%s ($%.0f, Q:%d)" % [b.get("name", "Yours"), float(b.get("price", 0.0)), int(qual)], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.7, 1.0, 0.8))


func close_board() -> void:
	visible = false
	closed.emit()
