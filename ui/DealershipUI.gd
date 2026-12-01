extends PanelContainer
## Runway Motors Dealership & Fleet Garage UI.
## Allows players to inspect, buy, and switch between 5 vehicle classes
## with real trade-offs in speed, cargo capacity, cold-chain, and sustainability.

signal closed

var _list_box: VBoxContainer
var _status_lbl: Label


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(780, 500)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -390
	offset_right = 390
	offset_top = -250
	offset_bottom = 250

	var m := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(side, 20)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var title := Label.new()
	title.text = "Runway Motors — Dealership & Commercial Fleet"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "Close"
	close_btn.pressed.connect(close_panel)
	top.add_child(close_btn)

	_status_lbl = Label.new()
	_status_lbl.modulate = Color(0.75, 0.94, 0.80)
	v.add_child(_status_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_box)


func open_dealership() -> void:
	visible = true
	_status_lbl.text = "Personal Cash: $%.2f | Active Fleet: %s" % [GameState.personal_cash, GameState.active_vehicle_type]
	refresh()


func refresh() -> void:
	for ch in _list_box.get_children():
		ch.queue_free()

	for vcfg in DataManager.vehicles:
		var vid: String = str(vcfg.get("id", ""))
		var owned: bool = vid in GameState.owned_vehicles
		var active: bool = vid == GameState.active_vehicle_type

		var p := PanelContainer.new()
		var pm := MarginContainer.new()
		for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
			pm.add_theme_constant_override(side, 10)
		p.add_child(pm)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		pm.add_child(h)

		var iv := VBoxContainer.new()
		iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(iv)

		var hdr := Label.new()
		hdr.text = "%s — %s" % [str(vcfg.get("name", vid)), "ACTIVE" if active else ("OWNED" if owned else "$%.0f" % float(vcfg.get("price", 0.0)))]
		hdr.add_theme_font_size_override("font_size", 16)
		iv.add_child(hdr)

		var stats := Label.new()
		stats.text = "Speed: %.0f | Cargo Trunk: %d crates | Cold-Chain: %s | Eco Bonus: +%d\n%s" % [
			float(vcfg.get("max_speed", 22.0)),
			int(vcfg.get("cargo_capacity", 6)),
			"YES" if bool(vcfg.get("cold_chain", false)) else "No",
			int(vcfg.get("sustainability_bonus", 0)),
			str(vcfg.get("description", "")),
		]
		stats.autowrap_mode = TextServer.AUTOWRAP_WORD
		stats.modulate = Color(0.82, 0.88, 0.94)
		iv.add_child(stats)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(140, 42)
		if active:
			btn.text = "Equipped"
			btn.disabled = true
		elif owned:
			btn.text = "Equip Vehicle"
			btn.pressed.connect(_on_buy_or_equip.bind(vid))
		else:
			btn.text = "Buy ($%.0f)" % float(vcfg.get("price", 0.0))
			btn.pressed.connect(_on_buy_or_equip.bind(vid))
		h.add_child(btn)
		_list_box.add_child(p)


func _on_buy_or_equip(vid: String) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.purchase_vehicle(vid)
	if res.get("ok", false):
		_status_lbl.text = str(res.get("msg", "Updated fleet!"))
		AudioManager.play_sfx("cash")
	else:
		_status_lbl.text = str(res.get("error", "Purchase failed."))
	refresh()


func close_panel() -> void:
	visible = false
	closed.emit()
