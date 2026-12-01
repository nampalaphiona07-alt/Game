extends PanelContainer
## Wholesale Trunk Cargo Picker modal when interacting [E] at Ironworks or Sunvalley docks.

signal closed

var _title_lbl: Label
var _trunk_lbl: Label
var _good_opt: OptionButton
var _status_lbl: Label


func _ready() -> void:
	visible = false
	anchors_preset = Control.PRESET_CENTER
	custom_minimum_size = Vector2(520, 320)
	offset_left = -260
	offset_top = -160
	offset_right = 260
	offset_bottom = 160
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
	_title_lbl.text = "Wholesale Trunk Loading Dock (-12% Self-Haul)"
	_title_lbl.add_theme_font_size_override("font_size", 19)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(close_picker)
	top.add_child(close_btn)
	root.add_child(top)

	_trunk_lbl = Label.new()
	_trunk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_trunk_lbl)

	var row := HBoxContainer.new()
	var g_lbl := Label.new()
	g_lbl.text = "Product to Load:"
	row.add_child(g_lbl)
	_good_opt = OptionButton.new()
	_good_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_good_opt)
	root.add_child(row)

	var btns := HBoxContainer.new()
	for q in [5, 10, 25]:
		var btn := Button.new()
		btn.text = "Load +%d Crates" % q
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var qty_cap: int = q
		btn.pressed.connect(func() -> void: _load_qty(qty_cap))
		btns.add_child(btn)
	var fill_btn := Button.new()
	fill_btn.text = "Fill Trunk"
	fill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill_btn.pressed.connect(func() -> void: _load_qty(maxi(1, GameState.get_vehicle_cargo_capacity() - GameState.get_cargo_total())))
	btns.add_child(fill_btn)
	root.add_child(btns)

	_status_lbl = Label.new()
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status_lbl)


func open_picker(dock_name: String) -> void:
	_title_lbl.text = "%s (-12%% Self-Haul)" % dock_name
	_good_opt.clear()
	for i in range(DataManager.goods.size()):
		var g: Dictionary = DataManager.goods[i]
		var gid: String = str(g.get("id", ""))
		var unit_p: float = snappedf(Economy.get_wholesale_price(gid, GameState.has_flag("supplier_contract_signed")) * 0.88, 0.01)
		_good_opt.add_item("%s ($%.2f/ea)" % [g.get("name", gid), unit_p], i)
		_good_opt.set_item_metadata(i, gid)
	# Default to first owned business's good if any
	if not BusinessEngine.businesses.is_empty():
		var fav: String = str(BusinessEngine.businesses[0].get("good_id", ""))
		for i in range(_good_opt.item_count):
			if str(_good_opt.get_item_metadata(i)) == fav:
				_good_opt.selected = i
				break
	visible = true
	_refresh()


func close_picker() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	var cold_txt: String = "Cold-Chain Equipped" if GameState.has_cold_chain_vehicle() else "Ambient Cargo Only"
	_trunk_lbl.text = "Active Vehicle: %s | Trunk: %d/%d crates (%s)\nPersonal Cash: $%.2f" % [
		GameState.active_vehicle_type,
		GameState.get_cargo_total(),
		GameState.get_vehicle_cargo_capacity(),
		cold_txt,
		GameState.personal_cash,
	]


func _load_qty(qty: int) -> void:
	if _good_opt.item_count == 0:
		return
	var gid: String = str(_good_opt.get_item_metadata(_good_opt.selected))
	var res: Dictionary = BusinessEngine.buy_wholesale_to_trunk(gid, qty)
	if res.get("ok", false):
		AudioManager.play_sfx("cash")
		_status_lbl.text = "Loaded %d crates of %s for $%.2f! Drive to your shop and press [E] to unload." % [
			int(res.get("qty", 0)), gid, float(res.get("cost", 0.0))
		]
	else:
		_status_lbl.text = str(res.get("error", ""))
	_refresh()
