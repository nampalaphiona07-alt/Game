extends PanelContainer
## Interactive City Map showing all 10 districts, owned businesses, market conditions,
## and instant transit navigation to any district hub.

signal closed

var _list_box: VBoxContainer
var _macro_lbl: Label


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(900, 560)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -450
	offset_right = 450
	offset_top = -280
	offset_bottom = 280

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 20)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	var title := Label.new()
	title.text = "Runway City — District Directory & Transit Map"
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

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)


func open_map() -> void:
	visible = true
	refresh()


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
