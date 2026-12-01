extends PanelContainer
## Walk-up street-level quick management menu when interacting [E] with your owned shop.

signal closed

var _biz_id: String = ""
var _title_lbl: Label
var _stats_lbl: Label
var _collect_btn: Button
var _price_val_lbl: Label


func _ready() -> void:
	visible = false
	anchors_preset = Control.PRESET_CENTER
	custom_minimum_size = Vector2(460, 340)
	offset_left = -230
	offset_top = -170
	offset_right = 230
	offset_bottom = 170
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
	_title_lbl.text = "Storefront Quick Menu"
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title_lbl)

	var close_btn := Button.new()
	close_btn.text = "Close [Esc]"
	close_btn.pressed.connect(close_menu)
	top.add_child(close_btn)
	root.add_child(top)

	_stats_lbl = Label.new()
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_stats_lbl)

	_collect_btn = Button.new()
	_collect_btn.pressed.connect(_on_collect_cash)
	root.add_child(_collect_btn)

	var unload_btn := Button.new()
	unload_btn.text = "Unload Matching Crates from Vehicle Trunk"
	unload_btn.pressed.connect(_on_unload_trunk)
	root.add_child(unload_btn)

	var deliv_btn := Button.new()
	deliv_btn.text = "Start Timed Concierge Delivery (+8% PMF & Cash)"
	deliv_btn.pressed.connect(_on_start_delivery)
	root.add_child(deliv_btn)

	var price_row := HBoxContainer.new()
	var pm_btn := Button.new()
	pm_btn.text = "Price -$2"
	pm_btn.pressed.connect(func() -> void: _adjust_price(-2.0))
	price_row.add_child(pm_btn)

	_price_val_lbl = Label.new()
	_price_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price_row.add_child(_price_val_lbl)

	var pp_btn := Button.new()
	pp_btn.text = "Price +$2"
	pp_btn.pressed.connect(func() -> void: _adjust_price(2.0))
	price_row.add_child(pp_btn)
	root.add_child(price_row)

	var hub_btn := Button.new()
	hub_btn.text = "Open Full Business Hub [B]"
	hub_btn.pressed.connect(func() -> void:
		close_menu()
		EventBus.ui_panel_requested.emit("business_hub")
	)
	root.add_child(hub_btn)


func open_for_business(biz_id: String) -> void:
	_biz_id = biz_id
	visible = true
	_refresh()


func close_menu() -> void:
	visible = false
	closed.emit()


func _refresh() -> void:
	var biz: Dictionary = BusinessEngine.get_business(_biz_id)
	if biz.is_empty():
		close_menu()
		return
	var gid: String = str(biz.get("good_id", ""))
	var stock: int = int(biz.get("inventory", {}).get(gid, 0))
	var drawer: float = float(biz.get("cash_drawer", 0.0))
	_title_lbl.text = str(biz.get("name", "Storefront"))
	_stats_lbl.text = "Stock: %d units | Street Drawer: $%.2f | PMF: %.0f%% | Quality: %.0f" % [
		stock, drawer, float(biz.get("pmf_score", 45.0)), float(biz.get("quality", 58.0))
	]
	_collect_btn.text = "Sweep Cash Register Drawer ($%.2f)" % drawer
	_collect_btn.disabled = drawer <= 0.01
	_price_val_lbl.text = "Price: $%.2f" % float(biz.get("price", 20.0))


func _on_collect_cash() -> void:
	var res: Dictionary = BusinessEngine.collect_shop_drawer(_biz_id)
	if res.get("ok", false):
		AudioManager.play_sfx("cash")
		EventBus.toast_requested.emit("Register Swept!", "Collected $%.2f into personal cash." % float(res.get("amount", 0.0)), "cash")
	_refresh()


func _on_unload_trunk() -> void:
	var res: Dictionary = BusinessEngine.unload_trunk_to_business(_biz_id)
	if res.get("ok", false):
		AudioManager.play_sfx("cash")
		EventBus.toast_requested.emit("Trunk Unloaded!", "Added +%d units to inventory." % int(res.get("unloaded", 0)), "cash")
	else:
		EventBus.toast_requested.emit("Trunk Notice", str(res.get("error", "")), "info")
	_refresh()


func _on_start_delivery() -> void:
	var res: Dictionary = LearningEngine.start_concierge_delivery(_biz_id)
	if res.get("ok", false):
		close_menu()
	else:
		EventBus.toast_requested.emit("Delivery Notice", str(res.get("error", "")), "info")


func _adjust_price(delta_p: float) -> void:
	var biz: Dictionary = BusinessEngine.get_business(_biz_id)
	if biz.is_empty():
		return
	var np: float = maxf(2.0, float(biz.get("price", 20.0)) + delta_p)
	BusinessEngine.update_pricing_and_marketing(_biz_id, np, float(biz.get("daily_marketing", 0.0)), biz.get("target_segments", []))
	_refresh()
