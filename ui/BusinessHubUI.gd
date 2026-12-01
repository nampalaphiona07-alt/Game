extends PanelContainer
## Enterprise & Business Creation Hub (5 tabs):
## Ventures & Launch (13 sectors), Unit Economics & Marketing,
## Operations/Inventory/CORE/Levers/Multipliers, Team Leadership, Scorecard & Ledger.

signal closed

var _tabs: TabContainer
var _biz_selector: OptionButton
var _selected_biz_id: String = ""
var _feedback_lbl: Label

# Tab 1: Launch & Overview
var _active_biz_list: VBoxContainer
var _launch_name_in: LineEdit
var _ind_opt: OptionButton
var _dist_opt: OptionButton
var _plot_opt: OptionButton
var _brand_color_opt: OptionButton
var _good_opt: OptionButton
var _mvp_chk: CheckBox
var _seg_checks: Dictionary = {}

# Tab 2: Pricing & Unit Economics
var _econ_summary_lbl: Label
var _price_spin: SpinBox
var _mkt_spin: SpinBox
var _edit_seg_checks: Dictionary = {}

# Tab 3: Operations & Model
var _ops_summary_lbl: Label
var _levers_box: HBoxContainer
var _mults_box: HBoxContainer
var _beachhead_opt: OptionButton

# Tab 4: Team
var _team_summary_lbl: Label
var _emp_name_in: LineEdit
var _emp_role_opt: OptionButton
var _wage_spin: SpinBox
var _cf_role_opt: OptionButton
var _cf_equity_spin: SpinBox

# Tab 5: Scorecard & Ledger
var _scorecard_box: VBoxContainer
var _ledger_box: VBoxContainer


func _ready() -> void:
	visible = false
	_build_ui()


func _build_ui() -> void:
	custom_minimum_size = Vector2(980, 620)
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -490
	offset_right = 490
	offset_top = -310
	offset_bottom = 310

	var margin := MarginContainer.new()
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	# Top bar
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vbox.add_child(top)
	var title := Label.new()
	title.text = "Runway City — Enterprise & Business Hub"
	title.add_theme_font_size_override("font_size", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)

	var sel_lbl := Label.new()
	sel_lbl.text = "Active Venture:"
	top.add_child(sel_lbl)
	_biz_selector = OptionButton.new()
	_biz_selector.custom_minimum_size = Vector2(240, 0)
	_biz_selector.item_selected.connect(_on_biz_selected)
	top.add_child(_biz_selector)

	var close_btn := Button.new()
	close_btn.text = "Close [B]"
	close_btn.pressed.connect(close_hub)
	top.add_child(close_btn)

	_feedback_lbl = Label.new()
	_feedback_lbl.modulate = Color(0.65, 0.94, 0.72)
	vbox.add_child(_feedback_lbl)

	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_tabs)

	_build_tab_ventures()
	_build_tab_economics()
	_build_tab_operations()
	_build_tab_team()
	_build_tab_scorecard()


func _build_tab_ventures() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "1. Ventures & Launch"
	_tabs.add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	scroll.add_child(root)

	var active_hdr := Label.new()
	active_hdr.text = "Your Active Businesses"
	active_hdr.add_theme_font_size_override("font_size", 18)
	root.add_child(active_hdr)

	_active_biz_list = VBoxContainer.new()
	_active_biz_list.add_theme_constant_override("separation", 6)
	root.add_child(_active_biz_list)

	root.add_child(HSeparator.new())

	var launch_hdr := Label.new()
	launch_hdr.text = "Found a New Venture (13 Sectors)"
	launch_hdr.add_theme_font_size_override("font_size", 18)
	root.add_child(launch_hdr)

	var form := GridContainer.new()
	form.columns = 2
	form.add_theme_constant_override("h_separation", 12)
	form.add_theme_constant_override("v_separation", 8)
	root.add_child(form)

	form.add_child(_lbl("Venture Name:"))
	_launch_name_in = LineEdit.new()
	_launch_name_in.placeholder_text = "e.g. Harbor Fresh Co-op"
	_launch_name_in.custom_minimum_size = Vector2(320, 0)
	form.add_child(_launch_name_in)

	form.add_child(_lbl("Industry Sector:"))
	_ind_opt = OptionButton.new()
	for ind in DataManager.industries:
		_ind_opt.add_item("%s ($%.0f startup)" % [ind.get("name", ""), float(ind.get("startup_cost", 600.0))], _ind_opt.item_count)
	_ind_opt.item_selected.connect(_on_industry_changed)
	form.add_child(_ind_opt)

	form.add_child(_lbl("City District:"))
	_dist_opt = OptionButton.new()
	for dist in DataManager.districts:
		_dist_opt.add_item("%s (Rent %.2fx)" % [dist.get("name", ""), float(dist.get("rent_multiplier", 1.0))])
	form.add_child(_dist_opt)

	form.add_child(_lbl("3D Storefront Plot:"))
	_plot_opt = OptionButton.new()
	_refresh_plot_options()
	form.add_child(_plot_opt)

	form.add_child(_lbl("Brand Neon Color:"))
	_brand_color_opt = OptionButton.new()
	_brand_color_opt.add_item("Vice Teal")
	_brand_color_opt.add_item("Sunset Coral")
	_brand_color_opt.add_item("Electric Gold")
	_brand_color_opt.add_item("Emerald Mint")
	form.add_child(_brand_color_opt)

	form.add_child(_lbl("Core Product / Service:"))
	_good_opt = OptionButton.new()
	form.add_child(_good_opt)

	form.add_child(_lbl("Launch Mode:"))
	_mvp_chk = CheckBox.new()
	_mvp_chk.text = "Low-Cost MVP Pop-Up Test ($150 base — validates demand cheaply)"
	_mvp_chk.button_pressed = true
	form.add_child(_mvp_chk)

	var seg_lbl := Label.new()
	seg_lbl.text = "Target Beachhead Segments (1–2 recommended for MVS focus):"
	root.add_child(seg_lbl)
	var seg_flow := HFlowContainer.new()
	root.add_child(seg_flow)
	var all_segs: Array = ["households", "students", "creative_professionals", "small_businesses", "hospitality_buyers", "health_commuters", "industrial_buyers"]
	for s in all_segs:
		var cb := CheckBox.new()
		cb.text = s.capitalize().replace("_", " ")
		seg_flow.add_child(cb)
		_seg_checks[s] = cb

	var launch_btn := Button.new()
	launch_btn.text = "Launch Venture"
	launch_btn.custom_minimum_size = Vector2(220, 42)
	launch_btn.pressed.connect(_on_launch_venture)
	root.add_child(launch_btn)

	_on_industry_changed(0)


func _build_tab_economics() -> void:
	var v := VBoxContainer.new()
	v.name = "2. Pricing & Unit Economics"
	v.add_theme_constant_override("separation", 10)
	_tabs.add_child(v)

	_econ_summary_lbl = Label.new()
	_econ_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_econ_summary_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)

	grid.add_child(_lbl("Unit Selling Price ($):"))
	_price_spin = SpinBox.new()
	_price_spin.min_value = 1.0
	_price_spin.max_value = 999.0
	_price_spin.step = 0.5
	grid.add_child(_price_spin)

	grid.add_child(_lbl("Daily Marketing Funnel Budget ($):"))
	_mkt_spin = SpinBox.new()
	_mkt_spin.min_value = 0.0
	_mkt_spin.max_value = 300.0
	_mkt_spin.step = 5.0
	grid.add_child(_mkt_spin)

	var slbl := Label.new()
	slbl.text = "Targeted Segments:"
	v.add_child(slbl)
	var sflow := HFlowContainer.new()
	v.add_child(sflow)
	for s in _seg_checks.keys():
		var cb := CheckBox.new()
		cb.text = s.capitalize().replace("_", " ")
		sflow.add_child(cb)
		_edit_seg_checks[s] = cb

	var apply_btn := Button.new()
	apply_btn.text = "Apply Pricing & Marketing Strategy"
	apply_btn.custom_minimum_size = Vector2(260, 40)
	apply_btn.pressed.connect(_on_apply_pricing)
	v.add_child(apply_btn)


func _build_tab_operations() -> void:
	var v := VBoxContainer.new()
	v.name = "3. Inventory, CORE & Scaling"
	v.add_theme_constant_override("separation", 10)
	_tabs.add_child(v)

	_ops_summary_lbl = Label.new()
	_ops_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_ops_summary_lbl)

	var stock_bar := HBoxContainer.new()
	stock_bar.add_theme_constant_override("separation", 8)
	v.add_child(stock_bar)
	for qty in [10, 25, 50]:
		var b := Button.new()
		b.text = "Procure +%d Inventory" % qty
		b.pressed.connect(_on_procure_stock.bind(qty))
		stock_bar.add_child(b)

	var core_btn := Button.new()
	core_btn.text = "Invest in CORE Product Quality (+10 Quality)"
	core_btn.pressed.connect(_on_upgrade_core)
	v.add_child(core_btn)

	var street_ops := HBoxContainer.new()
	street_ops.add_theme_constant_override("separation", 8)
	v.add_child(street_ops)

	var concierge_btn := Button.new()
	concierge_btn.text = "Start Concierge MVP Delivery (3 crates -> +$ & +8% PMF)"
	concierge_btn.pressed.connect(_on_start_concierge_delivery)
	street_ops.add_child(concierge_btn)

	var unload_btn := Button.new()
	unload_btn.text = "Unload Vehicle Trunk Stock"
	unload_btn.pressed.connect(_on_unload_trunk)
	street_ops.add_child(unload_btn)

	var vanity_btn := Button.new()
	vanity_btn.text = "Flashy Storefront Remodel ($300)"
	vanity_btn.pressed.connect(_on_vanity_remodel)
	street_ops.add_child(vanity_btn)

	var cold_btn := Button.new()
	cold_btn.text = "Cold-Chain Refrigeration ($220)"
	cold_btn.pressed.connect(_on_buy_cold_chain)
	street_ops.add_child(cold_btn)

	var pilot_row := HBoxContainer.new()
	pilot_row.add_theme_constant_override("separation", 8)
	v.add_child(pilot_row)

	var sym_pilot := Button.new()
	sym_pilot.text = "Run Symbolic-Fee Pilot (+$45 & +10% PMF)"
	sym_pilot.pressed.connect(_on_run_pilot.bind(true))
	pilot_row.add_child(sym_pilot)

	var free_pilot := Button.new()
	free_pilot.text = "Run $0 Free Pilot (Risky)"
	free_pilot.pressed.connect(_on_run_pilot.bind(false))
	pilot_row.add_child(free_pilot)

	_beachhead_opt = OptionButton.new()
	for seg_item in [["Beachhead: Everyone", "everyone"], ["Beachhead: Households", "households"], ["Beachhead: Students", "students"], ["Beachhead: Small Biz", "small_businesses"], ["Beachhead: Eco Buyers", "eco_conscious"]]:
		_beachhead_opt.add_item(seg_item[0])
		_beachhead_opt.set_item_metadata(_beachhead_opt.item_count - 1, seg_item[1])
	_beachhead_opt.item_selected.connect(_on_beachhead_changed)
	pilot_row.add_child(_beachhead_opt)

	v.add_child(_lbl("Non-Dilutive Foundation Grants (Ask × Probability):"))
	var grant_row := HBoxContainer.new()
	grant_row.add_theme_constant_override("separation", 8)
	v.add_child(grant_row)
	for g in LearningEngine.FOUNDATION_GRANTS:
		var gb := Button.new()
		gb.text = "%s ($%.0f)" % [g["name"], float(g["ask"])]
		var gid: String = str(g["id"])
		gb.pressed.connect(_on_apply_grant.bind(gid))
		grant_row.add_child(gb)

	v.add_child(_lbl("Operational Levers (Lower Cost & Overhead):"))
	_levers_box = HBoxContainer.new()
	_levers_box.add_theme_constant_override("separation", 8)
	v.add_child(_levers_box)
	for lid in BusinessEngine.LEVER_CATALOG.keys():
		var cfg: Dictionary = BusinessEngine.LEVER_CATALOG[lid]
		var lb := Button.new()
		lb.text = "%s ($%.0f)" % [cfg.get("name", lid), float(cfg.get("cost", 300.0))]
		lb.pressed.connect(_on_equip_lever.bind(lid))
		_levers_box.add_child(lb)

	v.add_child(_lbl("Revenue Multipliers (Scale Reach & LTV):"))
	_mults_box = HBoxContainer.new()
	_mults_box.add_theme_constant_override("separation", 8)
	v.add_child(_mults_box)
	for mid in BusinessEngine.MULTIPLIER_CATALOG.keys():
		var cfg: Dictionary = BusinessEngine.MULTIPLIER_CATALOG[mid]
		var mb := Button.new()
		mb.text = "%s ($%.0f)" % [cfg.get("name", mid), float(cfg.get("cost", 350.0))]
		mb.pressed.connect(_on_equip_multiplier.bind(mid))
		_mults_box.add_child(mb)


func _build_tab_team() -> void:
	var v := VBoxContainer.new()
	v.name = "4. Team & Leadership"
	v.add_theme_constant_override("separation", 10)
	_tabs.add_child(v)

	_team_summary_lbl = Label.new()
	_team_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(_team_summary_lbl)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)

	_emp_name_in = LineEdit.new()
	_emp_name_in.placeholder_text = "Candidate Name (e.g. Jordan Lee)"
	_emp_name_in.custom_minimum_size = Vector2(220, 0)
	h.add_child(_emp_name_in)

	_emp_role_opt = OptionButton.new()
	_emp_role_opt.add_item("Operations Associate")
	_emp_role_opt.add_item("Customer Success Lead")
	_emp_role_opt.add_item("Supply & Logistics Coordinator")
	h.add_child(_emp_role_opt)

	_wage_spin = SpinBox.new()
	_wage_spin.min_value = 20.0
	_wage_spin.max_value = 90.0
	_wage_spin.value = 34.0
	_wage_spin.prefix = "$/day "
	h.add_child(_wage_spin)

	var hire_btn := Button.new()
	hire_btn.text = "Hire Staff ($120)"
	hire_btn.pressed.connect(_on_hire_staff)
	h.add_child(hire_btn)

	var wage_btn := Button.new()
	wage_btn.text = "Apply Wage Level to Current Team"
	wage_btn.pressed.connect(_on_update_wages)
	v.add_child(wage_btn)

	v.add_child(HSeparator.new())
	v.add_child(_lbl("Founder-Joiner Co-Founder Recruitment & Equity Split (Harvard i-lab Team Dynamics):"))
	var cf_row := HBoxContainer.new()
	cf_row.add_theme_constant_override("separation", 8)
	v.add_child(cf_row)

	_cf_role_opt = OptionButton.new()
	_cf_role_opt.add_item("Technical Maker (+Quality)")
	_cf_role_opt.set_item_metadata(0, "maker")
	_cf_role_opt.add_item("Growth Connector (+PMF)")
	_cf_role_opt.set_item_metadata(1, "connector")
	cf_row.add_child(_cf_role_opt)

	_cf_equity_spin = SpinBox.new()
	_cf_equity_spin.min_value = 10.0
	_cf_equity_spin.max_value = 50.0
	_cf_equity_spin.value = 35.0
	_cf_equity_spin.suffix = "% Equity"
	cf_row.add_child(_cf_equity_spin)

	var cf_btn := Button.new()
	cf_btn.text = "Partner with Co-Founder"
	cf_btn.pressed.connect(_on_recruit_cofounder)
	cf_row.add_child(cf_btn)


func _build_tab_scorecard() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "5. Scorecard & Ledger"
	_tabs.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	v.add_child(_lbl("Multi-Dimensional Entrepreneurial Success Scorecard"))
	_scorecard_box = VBoxContainer.new()
	v.add_child(_scorecard_box)

	v.add_child(HSeparator.new())
	v.add_child(_lbl("Recent Personal Financial Ledger"))
	_ledger_box = VBoxContainer.new()
	v.add_child(_ledger_box)


func _lbl(txt: String) -> Label:
	var l := Label.new()
	l.text = txt
	return l


func open_hub() -> void:
	visible = true
	_feedback_lbl.text = ""
	_refresh_plot_options()
	if not GameState.selected_plot_id.is_empty():
		var pcfg: Dictionary = DataManager.plots_by_id.get(GameState.selected_plot_id, {})
		var target_dist: String = str(pcfg.get("district_id", ""))
		for i in range(DataManager.districts.size()):
			if str(DataManager.districts[i].get("id", "")) == target_dist:
				_dist_opt.selected = i
				break
		for i in range(_plot_opt.item_count):
			if str(_plot_opt.get_item_metadata(i)) == GameState.selected_plot_id:
				_plot_opt.selected = i
				break
		_tabs.current_tab = 0
		_feedback_lbl.text = "Selected 3D Property: %s — Configure and Launch below!" % str(pcfg.get("name", ""))
	refresh()


func _refresh_plot_options() -> void:
	if _plot_opt == null:
		return
	_plot_opt.clear()
	_plot_opt.add_item("Auto-Assign Available Plot in District")
	_plot_opt.set_item_metadata(0, "")
	for p in DataManager.plots:
		var pid: String = str(p.get("id", ""))
		if BusinessEngine.get_business_for_plot(pid).is_empty():
			_plot_opt.add_item("%s (%s)" % [p.get("name", pid), p.get("district_id", "")])
			_plot_opt.set_item_metadata(_plot_opt.item_count - 1, pid)


func refresh() -> void:
	_biz_selector.clear()
	for b in BusinessEngine.businesses:
		_biz_selector.add_item("%s (%s)" % [b.get("name", ""), b.get("industry_id", "")])
	if not BusinessEngine.businesses.is_empty():
		var sel_idx: int = 0
		for i in range(BusinessEngine.businesses.size()):
			if BusinessEngine.businesses[i].get("id", "") == _selected_biz_id:
				sel_idx = i
				break
		_biz_selector.selected = sel_idx
		_selected_biz_id = str(BusinessEngine.businesses[sel_idx].get("id", ""))
	else:
		_selected_biz_id = ""

	_refresh_ventures_tab()
	_refresh_selected_business_tabs()
	_refresh_scorecard_tab()


func _refresh_ventures_tab() -> void:
	for ch in _active_biz_list.get_children():
		ch.queue_free()
	if BusinessEngine.businesses.is_empty():
		_active_biz_list.add_child(_lbl("No active ventures yet. Launch an MVP Pop-Up or full venture below!"))
		return
	for b in BusinessEngine.businesses:
		var bid: String = str(b.get("id", ""))
		var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(b)
		var inv: Dictionary = b.get("inventory", {})
		var qty: int = int(inv.get(b.get("good_id", ""), 0))
		var row := HBoxContainer.new()
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.text = "%s | Cash: $%.2f | Stock: %d | Last Sales: %d units ($%.2f rev, $%.2f profit) | PMF: %.0f%% | Runway: %dd" % [
			b.get("name", ""),
			float(b.get("cash", 0.0)),
			qty,
			int(b.get("last_units_sold", 0)),
			float(b.get("last_revenue", 0.0)),
			float(b.get("last_profit", 0.0)),
			float(b.get("pmf_score", 45.0)),
			int(snap.get("runway_days", 0)),
		]
		row.add_child(info)
		var select_btn := Button.new()
		select_btn.text = "Select"
		select_btn.pressed.connect(func() -> void:
			_selected_biz_id = bid
			refresh()
			_tabs.current_tab = 1
		)
		row.add_child(select_btn)

		var draw_btn := Button.new()
		draw_btn.text = "Draw $100"
		draw_btn.pressed.connect(func() -> void:
			var r: Dictionary = BusinessEngine.withdraw_owner_draw(bid, 100.0)
			_feedback_lbl.text = "Drew $100 to personal cash." if r.get("ok", false) else str(r.get("error", ""))
			refresh()
		)
		row.add_child(draw_btn)
		_active_biz_list.add_child(row)


func _refresh_selected_business_tabs() -> void:
	var biz: Dictionary = BusinessEngine.get_business(_selected_biz_id)
	if biz.is_empty():
		_econ_summary_lbl.text = "Select or launch a venture first."
		_ops_summary_lbl.text = "Select or launch a venture first."
		_team_summary_lbl.text = "Select or launch a venture first."
		return

	var good_id: String = str(biz.get("good_id", ""))
	var dist_id: String = str(biz.get("district_id", ""))
	var market: Dictionary = Economy.get_market_entry(dist_id, good_id)
	var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(biz)

	_price_spin.value = float(biz.get("price", 20.0))
	_mkt_spin.value = float(biz.get("daily_marketing", 0.0))
	var segs: Array = biz.get("target_segments", [])
	for s in _edit_seg_checks.keys():
		(_edit_seg_checks[s] as CheckBox).button_pressed = s in segs

	var funnel: Dictionary = biz.get("funnel", {})
	var ltv_cac: float = float(snap.get("ltv_cac_ratio", 0.0))
	var unit_margin: float = float(snap.get("unit_margin", 0.0))
	var health_tag: String = "HEALTHY (LTV >= 3x CAC)"
	if unit_margin <= 0.0:
		health_tag = "CRITICAL: NEGATIVE MARGIN — Raise price or lower unit cost!"
	elif ltv_cac < 1.2:
		health_tag = "WARNING: LTV < CAC — Improve quality/retention before scaling ads!"
	elif ltv_cac < 3.0:
		health_tag = "BUILDING: Aim for LTV >= 3.0x CAC via Multipliers & Repeat Quality"
	_econ_summary_lbl.text = (
		"Venture: %s | Unit Health: %s\n" +
		"Market Price: $%.2f | Rival Price: $%.2f | Unit Cost: $%.2f\n" +
		"Unit Margin: $%.2f (%.1f%%) | Break-Even: %d units/day | CAC: $%.2f | LTV: $%.2f | LTV:CAC = %.2fx\n" +
		"GTM Funnel -> Unaware: %d | Aware: %d | Interested: %d | Customers: %d | Referrers: %d"
	) % [
		biz.get("name", ""),
		health_tag,
		float(market.get("market_price", 20.0)),
		float(market.get("rival_price", 20.0)),
		float(biz.get("unit_cost", 10.0)),
		float(snap.get("unit_margin", 0.0)),
		float(snap.get("margin_pct", 0.0)),
		int(snap.get("break_even_units", 0)),
		float(biz.get("cac", 5.0)),
		float(biz.get("ltv", 25.0)),
		float(snap.get("ltv_cac_ratio", 0.0)),
		int(funnel.get("unaware", 0)),
		int(funnel.get("aware", 0)),
		int(funnel.get("interested", 0)),
		int(funnel.get("customers", 0)),
		int(funnel.get("referrers", 0)),
	]

	var stock: int = int(biz.get("inventory", {}).get(good_id, 0))
	var wholesale: float = Economy.get_wholesale_price(good_id, GameState.has_flag("supplier_contract_signed"))
	var cold_txt: String = "Cold-Chain ON" if bool(biz.get("cold_chain_equipped", false)) else "No Cold-Chain"
	_ops_summary_lbl.text = (
		"Stock: %d units | Wholesale: $%.2f | CORE Lv.%d | Quality: %.0f | %s | Pilot: %s\n" +
		"Levers: %s | Multipliers: %s"
	) % [
		stock,
		wholesale,
		int(biz.get("core_level", 1)),
		float(biz.get("quality", 55.0)),
		cold_txt,
		str(biz.get("pilot_mode", "None")),
		", ".join(biz.get("levers", [])) if not biz.get("levers", []).is_empty() else "None",
		", ".join(biz.get("multipliers", [])) if not biz.get("multipliers", []).is_empty() else "None",
	]

	var emps: Array = biz.get("employees", [])
	var emp_lines: Array = []
	for e in emps:
		emp_lines.append("%s (%s) — Wage $%.0f/day, Morale %.0f%%, Skill %.0f" % [
			e.get("name", ""), e.get("role", ""), float(e.get("daily_wage", 32.0)), float(e.get("morale", 70.0)), float(e.get("skill", 65.0))
		])
	var cf: Dictionary = biz.get("cofounder", {})
	var cf_txt: String = "%s (%.0f%% equity)" % [cf.get("name", ""), float(cf.get("equity_pct", 0.0))] if not cf.is_empty() else "Solo Founder"
	_team_summary_lbl.text = "Co-Founder: %s | Staff: %d | Global Welfare: %.1f%%\n%s" % [
		cf_txt,
		emps.size(),
		float(GameState.scorecard.get("employee_welfare", 65.0)),
		"\n".join(emp_lines) if not emp_lines.is_empty() else "No employees hired yet. Recruit from Polytech talent below!",
	]


func _refresh_scorecard_tab() -> void:
	for ch in _scorecard_box.get_children():
		ch.queue_free()
	for ch in _ledger_box.get_children():
		ch.queue_free()

	var nw: float = GameState.compute_net_worth(BusinessEngine.businesses)
	_scorecard_box.add_child(_lbl("Personal Cash: $%.2f | Bank Debt: $%.2f | Equity Sold: %.0f%% | Total Net Worth: $%.2f" % [
		GameState.personal_cash, GameState.bank_debt, GameState.equity_sold_pct, nw
	]))
	for k in GameState.scorecard.keys():
		var h := HBoxContainer.new()
		var kl := Label.new()
		kl.text = "%s: %.1f / 100" % [k.capitalize().replace("_", " "), float(GameState.scorecard[k])]
		kl.custom_minimum_size = Vector2(260, 0)
		h.add_child(kl)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.value = float(GameState.scorecard[k])
		bar.custom_minimum_size = Vector2(300, 18)
		h.add_child(bar)
		_scorecard_box.add_child(h)

	var rev_ledger: Array = GameState.ledger.duplicate()
	rev_ledger.reverse()
	var shown: int = 0
	for entry in rev_ledger:
		if shown >= 15:
			break
		_ledger_box.add_child(_lbl("Day %d | %s | $%.2f — %s" % [
			int(entry.get("day", 1)), str(entry.get("type", "")), float(entry.get("amount", 0.0)), str(entry.get("note", ""))
		]))
		shown += 1


func _on_industry_changed(idx: int) -> void:
	if idx < 0 or idx >= DataManager.industries.size():
		return
	var ind_id: String = str(DataManager.industries[idx].get("id", ""))
	_good_opt.clear()
	for g in DataManager.get_goods_for_industry(ind_id):
		_good_opt.add_item("%s (Cost $%.0f -> Price $%.0f)" % [g.get("name", ""), float(g.get("base_cost", 10.0)), float(g.get("base_price", 20.0))])
		_good_opt.set_item_metadata(_good_opt.item_count - 1, g.get("id", ""))


func _on_biz_selected(idx: int) -> void:
	if idx >= 0 and idx < BusinessEngine.businesses.size():
		_selected_biz_id = str(BusinessEngine.businesses[idx].get("id", ""))
		_refresh_selected_business_tabs()


func _on_launch_venture() -> void:
	AudioManager.play_sfx("click")
	var ind_id: String = str(DataManager.industries[_ind_opt.selected].get("id", ""))
	var dist_id: String = str(DataManager.districts[_dist_opt.selected].get("id", ""))
	var good_id: String = str(_good_opt.get_item_metadata(_good_opt.selected))
	var segs: Array = []
	for s in _seg_checks.keys():
		if (_seg_checks[s] as CheckBox).button_pressed:
			segs.append(s)
	var plot_id: String = str(_plot_opt.get_item_metadata(_plot_opt.selected)) if _plot_opt != null else ""
	var brand_palette: Array = [
		[0.16, 0.80, 0.78],
		[0.95, 0.42, 0.54],
		[0.96, 0.78, 0.24],
		[0.24, 0.78, 0.48],
	]
	var bcol: Array = brand_palette[_brand_color_opt.selected] if _brand_color_opt != null else [0.16, 0.80, 0.78]
	var res: Dictionary = BusinessEngine.create_business(_launch_name_in.text, ind_id, dist_id, good_id, _mvp_chk.button_pressed, segs, plot_id, bcol)
	if res.get("ok", false):
		_selected_biz_id = str(res["business"].get("id", ""))
		GameState.selected_plot_id = ""
		_refresh_plot_options()
		_launch_name_in.text = ""
		_feedback_lbl.text = "Launched %s! Look for your branded storefront in the 3D city." % res["business"].get("name", "")
		AudioManager.play_sfx("cash")
		MissionEngine.evaluate_progress()
	else:
		_feedback_lbl.text = str(res.get("error", "Launch failed."))
	refresh()


func _on_start_concierge_delivery() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = LearningEngine.start_concierge_delivery(_selected_biz_id)
	if res.get("ok", false):
		close_hub()
	else:
		_feedback_lbl.text = str(res.get("error", "Unable to start delivery."))


func _on_unload_trunk() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.unload_trunk_to_business(_selected_biz_id)
	_feedback_lbl.text = "Unloaded +%d crates from trunk!" % int(res.get("unloaded", 0)) if res.get("ok", false) else str(res.get("error", ""))
	refresh()


func _on_vanity_remodel() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.apply_vanity_remodel(_selected_biz_id)
	_feedback_lbl.text = str(res.get("msg", res.get("error", "")))
	refresh()


func _on_buy_cold_chain() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.buy_cold_chain_upgrade(_selected_biz_id)
	_feedback_lbl.text = "Cold-Chain Refrigeration installed (2x perishable shelf life)!" if res.get("ok", false) else str(res.get("error", ""))
	refresh()


func _on_run_pilot(symbolic_fee: bool) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.run_pilot_program(_selected_biz_id, symbolic_fee)
	if res.get("ok", false):
		_feedback_lbl.text = "Symbolic-Fee Pilot validated buyer commitment!" if symbolic_fee else "Free $0 Pilot launched—watch for noisy non-committal usage."
	else:
		_feedback_lbl.text = str(res.get("error", ""))
	refresh()


func _on_beachhead_changed(idx: int) -> void:
	if _selected_biz_id.is_empty() or _beachhead_opt == null:
		return
	var seg_id: String = str(_beachhead_opt.get_item_metadata(idx))
	BusinessEngine.set_beachhead_focus(_selected_biz_id, seg_id)
	_feedback_lbl.text = "Beachhead Focus updated to: %s" % seg_id.capitalize().replace("_", " ")
	refresh()


func _on_apply_grant(grant_id: String) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = LearningEngine.apply_foundation_grant(grant_id, _selected_biz_id)
	if res.get("ok", false):
		if res.get("won", false):
			_feedback_lbl.text = "Awarded $%.0f Non-Dilutive Grant!" % float(res.get("award", 0.0))
		else:
			_feedback_lbl.text = "Grant deferred (Odds %.0f%%, Ask×Prob $%.0f). Boost PMF/Pitch!" % [
				float(res.get("prob", 0.5)) * 100.0, float(res.get("expected", 0.0))
			]
	else:
		_feedback_lbl.text = str(res.get("error", ""))
	refresh()


func _on_recruit_cofounder() -> void:
	AudioManager.play_sfx("click")
	var role: String = str(_cf_role_opt.get_item_metadata(_cf_role_opt.selected))
	var res: Dictionary = BusinessEngine.recruit_cofounder(_selected_biz_id, role, _cf_equity_spin.value)
	_feedback_lbl.text = "Partnered with Co-Founder (%d%% equity)!" % int(_cf_equity_spin.value) if res.get("ok", false) else str(res.get("error", ""))
	refresh()


func _on_apply_pricing() -> void:
	AudioManager.play_sfx("click")
	var segs: Array = []
	for s in _edit_seg_checks.keys():
		if (_edit_seg_checks[s] as CheckBox).button_pressed:
			segs.append(s)
	var res: Dictionary = BusinessEngine.update_pricing_and_marketing(_selected_biz_id, _price_spin.value, _mkt_spin.value, segs)
	_feedback_lbl.text = "Updated pricing & marketing funnel." if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func _on_procure_stock(qty: int) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.procure_inventory(_selected_biz_id, qty)
	_feedback_lbl.text = "Procured +%d units ($%.2f)." % [qty, float(res.get("cost", 0.0))] if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func _on_upgrade_core() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.upgrade_core_quality(_selected_biz_id)
	_feedback_lbl.text = "CORE quality upgraded!" if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func _on_equip_lever(lid: String) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.equip_lever(_selected_biz_id, lid)
	_feedback_lbl.text = "Equipped Operational Lever." if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func _on_equip_multiplier(mid: String) -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.equip_multiplier(_selected_biz_id, mid)
	_feedback_lbl.text = "Activated Revenue Multiplier." if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func _on_hire_staff() -> void:
	AudioManager.play_sfx("click")
	var ename: String = _emp_name_in.text.strip_edges()
	if ename.is_empty():
		ename = "Alexia Reed"
	var role: String = _emp_role_opt.get_item_text(_emp_role_opt.selected)
	var res: Dictionary = BusinessEngine.hire_employee(_selected_biz_id, ename, role, _wage_spin.value)
	_feedback_lbl.text = "Hired %s!" % ename if res.get("ok", false) else str(res.get("error", ""))
	_emp_name_in.text = ""
	MissionEngine.evaluate_progress()
	refresh()


func _on_update_wages() -> void:
	AudioManager.play_sfx("click")
	var res: Dictionary = BusinessEngine.adjust_employee_wages(_selected_biz_id, _wage_spin.value)
	_feedback_lbl.text = "Updated team daily wages." if res.get("ok", false) else str(res.get("error", ""))
	MissionEngine.evaluate_progress()
	refresh()


func close_hub() -> void:
	visible = false
	closed.emit()
