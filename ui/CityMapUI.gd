extends PanelContainer
## Interactive City Map showing all 10 districts, owned businesses, market conditions,
## and instant transit navigation to any district hub.

signal closed

var _list_box: VBoxContainer
var _macro_lbl: Label
var _map_canvas: Control


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(980, 580)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -490
	offset_right = 490
	offset_top = -290
	offset_bottom = 290

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	var title := Label.new()
	title.text = "Runway City — Interactive Blueprint & Transit Map"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close [M]"
	close_btn.pressed.connect(close_panel)
	top.add_child(close_btn)

	_macro_lbl = Label.new()
	_macro_lbl.modulate = Color(0.80, 0.92, 1.0)
	vbox.add_child(_macro_lbl)

	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 12)
	vbox.add_child(split)

	var map_col := VBoxContainer.new()
	map_col.add_theme_constant_override("separation", 6)
	split.add_child(map_col)

	var map_bg := PanelContainer.new()
	map_bg.custom_minimum_size = Vector2(430, 410)
	_map_canvas = Control.new()
	_map_canvas.custom_minimum_size = Vector2(420, 400)
	_map_canvas.draw.connect(_draw_blueprint_map)
	_map_canvas.gui_input.connect(_on_blueprint_clicked)
	map_bg.add_child(_map_canvas)
	map_col.add_child(map_bg)

	var legend := Label.new()
	legend.text = "Click any district on map to Transit | Pink=You  Green=Owned  Amber=For Lease"
	legend.add_theme_font_size_override("font_size", 11)
	legend.modulate = Color(0.75, 0.88, 0.96)
	map_col.add_child(legend)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)


func _world_to_map(wx: float, wz: float) -> Vector2:
	var nx: float = clampf((wx + 125.0) / 250.0, 0.04, 0.96)
	var nz: float = clampf((wz + 125.0) / 310.0, 0.04, 0.96)
	return Vector2(nx * 410.0, nz * 392.0)


func _on_blueprint_clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var click_pos: Vector2 = (event as InputEventMouseButton).position
		var best_dist_id: String = ""
		var best_d: float = 48.0
		for dist in DataManager.districts:
			var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
			var mp: Vector2 = _world_to_map(float(c_arr[0]), float(c_arr[2]))
			var d: float = click_pos.distance_to(mp)
			if d < best_d:
				best_d = d
				best_dist_id = str(dist.get("id", ""))
		if not best_dist_id.is_empty():
			_on_transit_pressed(best_dist_id)


func _draw_blueprint_map() -> void:
	if _map_canvas == null:
		return
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, Vector2(420, 400)), Color(0.08, 0.14, 0.22))
	# Coastline ocean at bottom (Port Aurelia)
	_map_canvas.draw_rect(Rect2(Vector2(0, 344), Vector2(420, 56)), Color(0.10, 0.34, 0.56))
	# Avenue grid lines
	for coord in [-105.0, -36.0, 36.0, 108.0]:
		var p_h: Vector2 = _world_to_map(-120.0, coord)
		var p_h2: Vector2 = _world_to_map(120.0, coord)
		_map_canvas.draw_line(p_h, p_h2, Color(0.32, 0.38, 0.48), 3.0)
		var p_v: Vector2 = _world_to_map(coord, -120.0)
		var p_v2: Vector2 = _world_to_map(coord, 160.0)
		_map_canvas.draw_line(p_v, p_v2, Color(0.32, 0.38, 0.48), 3.0)

	# Districts
	for dist in DataManager.districts:
		var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
		var col_arr: Array = dist.get("color", [0.5, 0.5, 0.5])
		var mp: Vector2 = _world_to_map(float(c_arr[0]), float(c_arr[2]))
		var dcol := Color(float(col_arr[0]), float(col_arr[1]), float(col_arr[2]), 0.45)
		_map_canvas.draw_rect(Rect2(mp - Vector2(28, 22), Vector2(56, 44)), dcol)
		_map_canvas.draw_string(ThemeDB.fallback_font, mp + Vector2(-26, 4), str(dist.get("name", "")).left(9), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.98, 1.0))

	# Claimed Businesses ($) & Unclaimed FOR LEASE dots
	for p in DataManager.plots:
		var pa: Array = p.get("pos", [0.0, 0.0, 0.0])
		var pp: Vector2 = _world_to_map(float(pa[0]), float(pa[2]))
		var owned: bool = not BusinessEngine.get_business_for_plot(str(p.get("id", ""))).is_empty()
		_map_canvas.draw_circle(pp, 4.5, Color(0.25, 0.95, 0.55) if owned else Color(0.95, 0.78, 0.25))

	# Active Delivery Target
	if not GameState.active_delivery.is_empty():
		var ta: Array = GameState.active_delivery.get("target_pos", [0.0, 0.0, 0.0])
		var tp: Vector2 = _world_to_map(float(ta[0]), float(ta[2]))
		_map_canvas.draw_circle(tp, 7.0, Color(0.20, 1.0, 0.45))

	# Player position dot
	var p_pos: Vector2 = _world_to_map(GameState.player_position.x, GameState.player_position.z)
	_map_canvas.draw_circle(p_pos, 6.0, Color(1.0, 0.35, 0.55))


func open_map() -> void:
	visible = true
	refresh()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func refresh() -> void:
	var macro: Dictionary = Economy.get_macro_summary()
	_macro_lbl.text = "Economy Cycle: %s | Inflation: %.2fx | Wages: %.2fx | Transport: %.2fx | Supply Shock: %s" % [
		str(macro.get("economic_cycle", "steady")).capitalize(),
		float(macro.get("inflation_index", 1.0)),
		float(macro.get("wage_index", 1.0)),
		float(macro.get("transport_cost_index", 1.0)),
		"ACTIVE" if bool(macro.get("supply_shock_active", false)) else "Normal",
	]

	for ch in _list_box.get_children():
		ch.queue_free()

	for dist in DataManager.districts:
		var dist_id: String = str(dist.get("id", ""))
		var row_panel := PanelContainer.new()
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		var rm := MarginContainer.new()
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			rm.add_theme_constant_override(side, 10)
		row_panel.add_child(rm)
		rm.add_child(hbox)

		var info_v := VBoxContainer.new()
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(info_v)

		var biz_count: int = 0
		for b in BusinessEngine.businesses:
			if b.get("district_id", "") == dist_id:
				biz_count += 1

		var h_lbl := Label.new()
		var here_tag: String = " [YOU ARE HERE]" if GameState.current_district_id == dist_id else ""
		h_lbl.text = "%s%s  |  Traffic: %.2fx  |  Rent: %.2fx  |  Your Ventures: %d" % [
			str(dist.get("name", dist_id)),
			here_tag,
			float(dist.get("foot_traffic", 1.0)),
			float(dist.get("rent_multiplier", 1.0)),
			biz_count,
		]
		h_lbl.add_theme_font_size_override("font_size", 16)
		info_v.add_child(h_lbl)

		var p_lbl := Label.new()
		p_lbl.text = str(dist.get("gameplay_purpose", ""))
		p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		p_lbl.modulate = Color(0.78, 0.85, 0.92)
		info_v.add_child(p_lbl)

		var go_btn := Button.new()
		go_btn.text = "Transit Here"
		go_btn.custom_minimum_size = Vector2(130, 40)
		go_btn.pressed.connect(_on_transit_pressed.bind(dist_id))
		hbox.add_child(go_btn)

		_list_box.add_child(row_panel)


func _on_transit_pressed(dist_id: String) -> void:
	AudioManager.play_sfx("click")
	var town := get_tree().get_first_node_in_group("town_map")
	if town != null and town.has_method("teleport_to_district"):
		town.teleport_to_district(dist_id)
	close_panel()


func close_panel() -> void:
	visible = false
	closed.emit()
