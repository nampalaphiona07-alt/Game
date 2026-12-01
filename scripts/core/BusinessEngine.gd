extends Node
## Manages player-owned businesses across all 13 industries:
## creation, MVP stalls, pricing, procurement, production, staffing,
## CORE/Levers/Multipliers, unit economics (LTV/CAC/Break-Even), and daily operations.

const LEVER_CATALOG: Dictionary = {
	"bulk_sourcing": {"name": "Bulk Supplier Lever", "cost": 320.0, "unit_cost_mult": 0.85, "overhead_mult": 1.0},
	"cloud_automation": {"name": "Workflow Automation Lever", "cost": 450.0, "unit_cost_mult": 0.94, "overhead_mult": 0.80},
	"shared_logistics": {"name": "Shared Logistics Lever", "cost": 280.0, "unit_cost_mult": 0.90, "overhead_mult": 0.92},
}

const MULTIPLIER_CATALOG: Dictionary = {
	"subscription_tier": {"name": "Recurring Pass Multiplier", "cost": 380.0, "demand_mult": 1.22, "ltv_mult": 1.45},
	"referral_loop": {"name": "Customer Referral Multiplier", "cost": 240.0, "demand_mult": 1.18, "ltv_mult": 1.25},
	"b2b_channel": {"name": "Partner Channel Multiplier", "cost": 520.0, "demand_mult": 1.32, "ltv_mult": 1.35},
}

var businesses: Array = []
var _next_biz_seq: int = 1


func reset() -> void:
	businesses.clear()
	_next_biz_seq = 1


func create_business(
	biz_name: String,
	industry_id: String,
	district_id: String,
	good_id: String,
	is_mvp: bool = false,
	target_segments: Array = [],
	plot_id: String = "",
	brand_color: Array = [0.18, 0.72, 0.85]
) -> Dictionary:
	var ind: Dictionary = DataManager.get_industry(industry_id)
	var dist: Dictionary = DataManager.get_district(district_id)
	var good: Dictionary = DataManager.get_good(good_id)
	if ind.is_empty() or dist.is_empty() or good.is_empty():
		return {"ok": false, "error": "Invalid industry, district, or product selection."}

	var assigned_plot: String = plot_id
	if assigned_plot.is_empty():
		assigned_plot = find_available_plot_in_district(district_id)

	var base_startup: float = 150.0 if is_mvp else float(ind.get("startup_cost", 600.0))
	var rent_mult: float = 0.45 if is_mvp else float(dist.get("rent_multiplier", 1.0))
	var setup_cost: float = snappedf(base_startup * (0.7 + 0.3 * rent_mult), 0.01)

	if not GameState.spend_personal_cash(setup_cost, "Founded %s (%s)" % [biz_name, ind.get("name", industry_id)]):
		return {"ok": false, "error": "Insufficient personal cash (need $%.2f)." % setup_cost}

	var overhead: float = (18.0 if is_mvp else float(ind.get("daily_overhead", 45.0))) * rent_mult
	var clean_name: String = biz_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "%s Venture #%d" % [ind.get("name", "Runway"), _next_biz_seq]

	var segs: Array = target_segments.duplicate()
	if segs.is_empty():
		var default_segs: Array = good.get("target_segments", ["households"])
		if not default_segs.is_empty():
			segs.append(default_segs[0])

	var biz_id: String = "biz_%d" % _next_biz_seq
	_next_biz_seq += 1

	var biz: Dictionary = {
		"id": biz_id,
		"name": clean_name,
		"industry_id": industry_id,
		"district_id": district_id,
		"plot_id": assigned_plot,
		"brand_color": brand_color.duplicate(),
		"good_id": good_id,
		"is_mvp": is_mvp,
		"vanity_remodel_bought": false,
		"cold_chain_equipped": GameState.has_cold_chain_vehicle(),
		"beachhead_focus": segs[0] if not segs.is_empty() else "everyone",
		"pilot_mode": "",
		"cofounder": {},
		"cash_drawer": 0.0,
		"spoilage_counter": 0,
		"cash": 250.0 if not is_mvp else 80.0,
		"asset_value": snappedf(setup_cost * 0.65, 0.01),
		"price": float(good.get("base_price", 20.0)),
		"unit_cost": float(good.get("base_cost", 10.0)),
		"quality": 58.0,
		"core_level": 1,
		"daily_overhead": snappedf(overhead, 0.01),
		"daily_marketing": 0.0,
		"target_segments": segs,
		"inventory": {good_id: 12 if is_mvp else 20},
		"levers": [],
		"multipliers": [],
		"employees": [],
		"pmf_score": 45.0,
		"satisfaction": 58.0,
		"cac": 6.0,
		"ltv": 32.0,
		"funnel": {"unaware": 120, "aware": 24, "interested": 10, "customers": 0, "referrers": 0},
		"last_units_sold": 0,
		"last_revenue": 0.0,
		"last_profit": 0.0,
		"total_revenue": 0.0,
		"total_profit": 0.0,
		"stockout_days": 0,
		"days_active": 0,
	}

	# Starter working capital transfer from setup or personal reserve check
	businesses.append(biz)
	GameState.add_knowledge("fundamentals", 10.0)
	if is_mvp:
		GameState.add_knowledge("market_research", 12.0)
	if not assigned_plot.is_empty():
		EventBus.plot_claimed.emit(assigned_plot, biz)
	EventBus.business_created.emit(biz)
	EventBus.toast_requested.emit("Venture Launched!", "%s is now visible in %s!" % [clean_name, dist.get("name", district_id)], "success")
	return {"ok": true, "business": biz}


func find_available_plot_in_district(district_id: String) -> String:
	var used: Dictionary = {}
	for b in businesses:
		var pid: String = str(b.get("plot_id", ""))
		if not pid.is_empty():
			used[pid] = true
	for p in DataManager.plots:
		var pid: String = str(p.get("id", ""))
		if p.get("district_id", "") == district_id and not used.has(pid):
			return pid
	for p in DataManager.plots:
		var pid: String = str(p.get("id", ""))
		if not used.has(pid):
			return pid
	return ""


func get_business_for_plot(plot_id: String) -> Dictionary:
	for b in businesses:
		if str(b.get("plot_id", "")) == plot_id:
			return b
	return {}


func get_business(biz_id: String) -> Dictionary:
	for b in businesses:
		if b.get("id", "") == biz_id:
			return b
	return {}


func procure_inventory(biz_id: String, qty: int) -> Dictionary:
	if qty <= 0:
		return {"ok": false, "error": "Quantity must be positive."}
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var good_id: String = biz.get("good_id", "")
	var has_contract: bool = GameState.has_flag("supplier_contract_signed")
	var wholesale_unit: float = Economy.get_wholesale_price(good_id, has_contract)
	if "bulk_sourcing" in biz.get("levers", []):
		wholesale_unit *= 0.85
	var total_cost: float = snappedf(wholesale_unit * float(qty), 0.01)

	# Pay from business cash first, then personal cash if needed
	var biz_cash: float = float(biz.get("cash", 0.0))
	if biz_cash >= total_cost:
		biz["cash"] = snappedf(biz_cash - total_cost, 0.01)
	elif biz_cash + GameState.personal_cash >= total_cost:
		var shortfall: float = snappedf(total_cost - biz_cash, 0.01)
		if not GameState.spend_personal_cash(shortfall, "Capital injection for %s stock" % biz.get("name", "")):
			return {"ok": false, "error": "Insufficient funds."}
		biz["cash"] = 0.0
	else:
		return {"ok": false, "error": "Insufficient cash (need $%.2f)." % total_cost}

	var inv: Dictionary = biz.get("inventory", {})
	inv[good_id] = int(inv.get(good_id, 0)) + qty
	biz["inventory"] = inv
	biz["unit_cost"] = snappedf(wholesale_unit, 0.01)
	GameState.add_knowledge("operations", 4.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "cost": total_cost, "new_qty": inv[good_id]}


func update_pricing_and_marketing(biz_id: String, new_price: float, daily_mkt: float, target_segments: Array) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	biz["price"] = clampf(snappedf(new_price, 0.01), 1.0, 9999.0)
	biz["daily_marketing"] = clampf(snappedf(daily_mkt, 0.01), 0.0, 500.0)
	if not target_segments.is_empty():
		biz["target_segments"] = target_segments.duplicate()
		if daily_mkt > 0.0 and target_segments.size() <= 2:
			GameState.set_flag("targeted_campaign_run", true)
			GameState.add_knowledge("marketing_sales", 6.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func upgrade_core_quality(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var cost: float = 280.0 * float(biz.get("core_level", 1))
	if not _spend_biz_or_personal(biz, cost, "CORE R&D upgrade for %s" % biz.get("name", "")):
		return {"ok": false, "error": "Insufficient cash ($%.2f needed)." % cost}
	biz["core_level"] = int(biz.get("core_level", 1)) + 1
	biz["quality"] = minf(98.0, float(biz.get("quality", 55.0)) + 10.0)
	GameState.adjust_score("innovation", 8.0)
	GameState.add_knowledge("value_proposition", 8.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func equip_lever(biz_id: String, lever_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty() or not LEVER_CATALOG.has(lever_id):
		return {"ok": false, "error": "Invalid business or lever."}
	if lever_id == "cloud_automation" and GameState.concierge_deliveries_completed < 1 and int(biz.get("days_active", 0)) < 2:
		return {"ok": false, "error": "Validate manually first! Complete 1 Concierge MVP delivery or 2 active days before automating."}
	var levers: Array = biz.get("levers", [])
	if lever_id in levers:
		return {"ok": false, "error": "Lever already active."}
	var cfg: Dictionary = LEVER_CATALOG[lever_id]
	var cost: float = float(cfg.get("cost", 300.0))
	if not _spend_biz_or_personal(biz, cost, "Equipped %s" % cfg.get("name", lever_id)):
		return {"ok": false, "error": "Need $%.2f to equip this Lever." % cost}
	levers.append(lever_id)
	biz["levers"] = levers
	biz["daily_overhead"] = snappedf(float(biz.get("daily_overhead", 40.0)) * float(cfg.get("overhead_mult", 1.0)), 0.01)
	GameState.add_knowledge("business_models", 10.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func apply_vanity_remodel(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	if bool(biz.get("vanity_remodel_bought", false)):
		return {"ok": false, "error": "Storefront rebrand already purchased."}
	if not _spend_biz_or_personal(biz, 300.0, "Flashy decor & logo remodel for %s" % biz.get("name", "")):
		return {"ok": false, "error": "Need $300 for remodel."}
	biz["vanity_remodel_bought"] = true
	if GameState.good_discovery_count >= 3 and float(biz.get("pmf_score", 45.0)) >= 58.0:
		GameState.adjust_score("reputation", 4.0)
		EventBus.business_updated.emit(biz_id)
		return {"ok": true, "validated": true, "msg": "Validated brand polish boosted neighborhood visibility."}
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "validated": false, "msg": "Spent $300 on decor before validating customer pain—watch the reasoning alert!"}


func buy_wholesale_to_trunk(good_id: String, qty: int) -> Dictionary:
	if qty <= 0:
		return {"ok": false, "error": "Quantity must be positive."}
	var room: int = maxi(0, GameState.get_vehicle_cargo_capacity() - GameState.get_cargo_total())
	if room <= 0:
		return {"ok": false, "error": "Vehicle cargo trunk is full (%d/%d crates)." % [GameState.get_cargo_total(), GameState.get_vehicle_cargo_capacity()]}
	var actual_qty: int = mini(qty, room)
	var has_contract: bool = GameState.has_flag("supplier_contract_signed")
	# Self-hauling in your own vehicle saves 12% transport surcharge
	var unit_cost: float = snappedf(Economy.get_wholesale_price(good_id, has_contract) * 0.88, 0.01)
	var total_cost: float = snappedf(unit_cost * float(actual_qty), 0.01)
	if not GameState.spend_personal_cash(total_cost, "Self-hauled wholesale %s x%d" % [good_id, actual_qty]):
		return {"ok": false, "error": "Insufficient personal cash ($%.2f needed)." % total_cost}
	GameState.add_vehicle_cargo(good_id, actual_qty)
	GameState.add_knowledge("operations", 4.0)
	return {"ok": true, "qty": actual_qty, "cost": total_cost}


func unload_trunk_to_business(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var good_id: String = str(biz.get("good_id", ""))
	var in_trunk: int = int(GameState.vehicle_cargo.get(good_id, 0))
	if in_trunk <= 0:
		return {"ok": false, "error": "No matching %s crates in your vehicle trunk." % good_id}
	var taken: int = GameState.remove_vehicle_cargo(good_id, in_trunk)
	var inv: Dictionary = biz.get("inventory", {})
	inv[good_id] = int(inv.get(good_id, 0)) + taken
	biz["inventory"] = inv
	if GameState.has_cold_chain_vehicle():
		biz["cold_chain_equipped"] = true
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "unloaded": taken}


func buy_cold_chain_upgrade(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	if bool(biz.get("cold_chain_equipped", false)):
		return {"ok": false, "error": "Cold-Chain refrigeration already installed."}
	if not _spend_biz_or_personal(biz, 220.0, "Cold-Chain unit for %s" % biz.get("name", "")):
		return {"ok": false, "error": "Need $220 for Cold-Chain refrigeration."}
	biz["cold_chain_equipped"] = true
	GameState.add_knowledge("operations", 6.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func recruit_cofounder(biz_id: String, role: String, equity_pct: float) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	if not biz.get("cofounder", {}).is_empty():
		return {"ok": false, "error": "Co-Founder already partnered at this venture."}
	var eq: float = clampf(equity_pct, 5.0, 50.0)
	if GameState.equity_sold_pct + eq > 90.0:
		return {"ok": false, "error": "Total equity shared would exceed 90%."}
	var cf_name: String = "Devon Brooks (Tech Maker)" if role == "maker" else "Sonia Alvarez (Growth Connector)"
	biz["cofounder"] = {
		"name": cf_name,
		"role": role,
		"equity_pct": eq,
	}
	if role == "maker":
		biz["quality"] = minf(99.0, float(biz.get("quality", 55.0)) + (12.0 if eq >= 30.0 else 3.0))
	else:
		biz["pmf_score"] = minf(99.0, float(biz.get("pmf_score", 45.0)) + (10.0 if eq >= 30.0 else 2.0))
	GameState.add_knowledge("leadership", 10.0)
	if eq < 25.0:
		GameState.adjust_score("employee_welfare", -6.0)
	else:
		GameState.adjust_score("employee_welfare", 6.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "cofounder": biz["cofounder"]}


func run_pilot_program(biz_id: String, symbolic_fee: bool) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	if symbolic_fee:
		biz["pilot_mode"] = "symbolic"
		biz["pmf_score"] = minf(99.0, float(biz.get("pmf_score", 45.0)) + 10.0)
		biz["satisfaction"] = minf(99.0, float(biz.get("satisfaction", 58.0)) + 6.0)
		GameState.add_personal_cash(45.0, "Symbolic Pilot fees (%s)" % biz.get("name", ""))
		GameState.add_knowledge("marketing_sales", 8.0)
	else:
		biz["pilot_mode"] = "free"
		biz["pmf_score"] = maxf(20.0, float(biz.get("pmf_score", 45.0)) - 3.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "mode": biz["pilot_mode"]}


func set_beachhead_focus(biz_id: String, segment_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	biz["beachhead_focus"] = segment_id
	if segment_id != "everyone":
		biz["target_segments"] = [segment_id]
		GameState.add_knowledge("value_proposition", 5.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "beachhead_focus": segment_id}


func process_live_street_purchase(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "reason": "closed"}
	var good_id: String = str(biz.get("good_id", ""))
	var inv: Dictionary = biz.get("inventory", {})
	var stock: int = int(inv.get(good_id, 0))
	if stock <= 0:
		return {"ok": false, "reason": "Sold out!"}
	var dist_id: String = str(biz.get("district_id", ""))
	var m_entry: Dictionary = Economy.get_market_entry(dist_id, good_id)
	var mkt_price: float = float(m_entry.get("market_price", 20.0))
	var price: float = float(biz.get("price", mkt_price))
	var util: Dictionary = Economy.calculate_npc_purchase_utility(
		price,
		float(biz.get("quality", 58.0)),
		GameState.reputation,
		0.78,
		mkt_price,
		0.55,
		0.22 if GameState.good_discovery_count >= 2 else 0.0
	)
	if randf() > clampf(float(util.get("conversion_prob", 0.35)), 0.15, 0.90):
		var msg: String = "Too pricey!" if price > mkt_price * 1.15 else "Need higher quality!"
		return {"ok": false, "reason": msg}
	inv[good_id] = stock - 1
	biz["inventory"] = inv
	biz["cash_drawer"] = snappedf(float(biz.get("cash_drawer", 0.0)) + price, 0.01)
	biz["total_revenue"] = snappedf(float(biz.get("total_revenue", 0.0)) + price, 0.01)
	biz["last_units_sold"] = int(biz.get("last_units_sold", 0)) + 1
	EventBus.live_sale_occurred.emit(biz_id, price, "+$%.0f!" % price)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "amount": price}


func collect_shop_drawer(biz_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "amount": 0.0}
	var amt: float = float(biz.get("cash_drawer", 0.0))
	if amt <= 0.01:
		return {"ok": false, "amount": 0.0}
	biz["cash_drawer"] = 0.0
	GameState.add_personal_cash(amt, "Register sweep from %s" % biz.get("name", ""))
	EventBus.business_updated.emit(biz_id)
	return {"ok": true, "amount": amt}


func purchase_vehicle(vehicle_id: String) -> Dictionary:
	var vcfg: Dictionary = DataManager.vehicles_by_id.get(vehicle_id, {})
	if vcfg.is_empty():
		return {"ok": false, "error": "Unknown vehicle."}
	if vehicle_id in GameState.owned_vehicles:
		GameState.active_vehicle_type = vehicle_id
		EventBus.active_vehicle_switched.emit(vehicle_id)
		return {"ok": true, "msg": "Switched active vehicle to %s." % vcfg.get("name", vehicle_id)}
	var price: float = float(vcfg.get("price", 1000.0))
	if not GameState.spend_personal_cash(price, "Purchased %s" % vcfg.get("name", vehicle_id)):
		return {"ok": false, "error": "Need $%.0f to buy %s." % [price, vcfg.get("name", vehicle_id)]}
	GameState.owned_vehicles.append(vehicle_id)
	GameState.active_vehicle_type = vehicle_id
	GameState.adjust_score("sustainability", float(vcfg.get("sustainability_bonus", 0)) * 0.4)
	EventBus.active_vehicle_switched.emit(vehicle_id)
	return {"ok": true, "msg": "Purchased & equipped %s!" % vcfg.get("name", vehicle_id)}


func equip_multiplier(biz_id: String, mult_id: String) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty() or not MULTIPLIER_CATALOG.has(mult_id):
		return {"ok": false, "error": "Invalid business or multiplier."}
	var mults: Array = biz.get("multipliers", [])
	if mult_id in mults:
		return {"ok": false, "error": "Multiplier already active."}
	var cfg: Dictionary = MULTIPLIER_CATALOG[mult_id]
	var cost: float = float(cfg.get("cost", 350.0))
	if not _spend_biz_or_personal(biz, cost, "Equipped %s" % cfg.get("name", mult_id)):
		return {"ok": false, "error": "Need $%.2f to activate this Multiplier." % cost}
	mults.append(mult_id)
	biz["multipliers"] = mults
	GameState.add_knowledge("business_models", 10.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func hire_employee(biz_id: String, emp_name: String, role: String, daily_wage: float) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var hiring_fee: float = 120.0
	if not _spend_biz_or_personal(biz, hiring_fee, "Recruited %s (%s)" % [emp_name, role]):
		return {"ok": false, "error": "Need $120 onboarding cost."}
	var wage: float = clampf(daily_wage, 18.0, 120.0)
	var morale: float = 78.0 if wage >= 32.0 else 52.0
	var employees: Array = biz.get("employees", [])
	employees.append({
		"name": emp_name,
		"role": role,
		"daily_wage": wage,
		"skill": 65.0,
		"morale": morale,
	})
	biz["employees"] = employees
	GameState.management_skill = minf(100.0, GameState.management_skill + 8.0)
	GameState.add_knowledge("leadership", 10.0)
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func adjust_employee_wages(biz_id: String, new_daily_wage: float) -> Dictionary:
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var wage: float = clampf(new_daily_wage, 18.0, 150.0)
	for emp in biz.get("employees", []):
		emp["daily_wage"] = wage
		if wage >= 35.0:
			emp["morale"] = minf(98.0, float(emp.get("morale", 70.0)) + 12.0)
		elif wage < 26.0:
			emp["morale"] = maxf(25.0, float(emp.get("morale", 70.0)) - 12.0)
	_sync_employee_welfare_score()
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func withdraw_owner_draw(biz_id: String, amount: float) -> Dictionary:
	if amount <= 0.0:
		return {"ok": false, "error": "Amount must be positive."}
	var biz: Dictionary = get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Business not found."}
	var cash: float = float(biz.get("cash", 0.0))
	if cash < amount:
		return {"ok": false, "error": "Business only has $%.2f cash." % cash}
	biz["cash"] = snappedf(cash - amount, 0.01)
	GameState.add_personal_cash(amount, "Owner draw from %s" % biz.get("name", ""))
	EventBus.business_updated.emit(biz_id)
	return {"ok": true}


func process_all_businesses_day(current_day: int) -> Dictionary:
	var total_rev: float = 0.0
	var total_prof: float = 0.0
	var total_units: int = 0

	for biz in businesses:
		var res: Dictionary = _simulate_single_business_day(biz, current_day)
		total_rev += float(res.get("revenue", 0.0))
		total_prof += float(res.get("profit", 0.0))
		total_units += int(res.get("units_sold", 0))

	# Delayed consequences from BusinessReasoningEngine
	BusinessReasoningEngine.process_delayed_consequences(current_day)
	_sync_employee_welfare_score()
	_sync_sustainability_and_resilience()

	GameState.total_cumulative_revenue = snappedf(GameState.total_cumulative_revenue + total_rev, 0.01)
	return {
		"total_revenue": snappedf(total_rev, 0.01),
		"total_profit": snappedf(total_prof, 0.01),
		"total_units": total_units,
	}


func _simulate_single_business_day(biz: Dictionary, current_day: int) -> Dictionary:
	var dist_id: String = biz.get("district_id", "harborfront_market")
	var good_id: String = biz.get("good_id", "")
	var dist: Dictionary = DataManager.get_district(dist_id)
	var good: Dictionary = DataManager.get_good(good_id)
	var market_entry: Dictionary = Economy.get_market_entry(dist_id, good_id)

	var reasoning: Dictionary = BusinessReasoningEngine.evaluate_business_context(biz, market_entry, current_day)

	# Base traffic and demand
	var foot_traffic: float = float(dist.get("foot_traffic", 1.0))
	var market_demand: float = float(market_entry.get("demand", 25.0))
	var market_price: float = float(market_entry.get("market_price", 20.0))
	var saturation: float = float(market_entry.get("saturation", 0.2))

	# Segment match bonus
	var good_segs: Array = good.get("target_segments", [])
	var chosen_segs: Array = biz.get("target_segments", [])
	var seg_fit: float = 1.0
	for s in chosen_segs:
		if s in good_segs:
			seg_fit += 0.18

	# Employee capacity & morale
	var staff_list: Array = biz.get("employees", [])
	var capacity: float = 18.0
	var payroll: float = 0.0
	for emp in staff_list:
		var morale: float = float(emp.get("morale", 70.0))
		capacity += 12.0 * (0.65 + 0.55 * (morale / 100.0))
		payroll += float(emp.get("daily_wage", 32.0)) * Economy.wage_index

	# Multipliers
	var mult_demand_boost: float = 1.0
	var ltv_mult: float = 1.0
	for m_id in biz.get("multipliers", []):
		var m_cfg: Dictionary = MULTIPLIER_CATALOG.get(m_id, {})
		mult_demand_boost *= float(m_cfg.get("demand_mult", 1.0))
		ltv_mult *= float(m_cfg.get("ltv_mult", 1.0))

	# Marketing impressions
	var mkt_spend: float = float(biz.get("daily_marketing", 0.0))
	var mkt_eff: float = float(reasoning.get("marketing_efficiency", 1.0))
	var mkt_leads: float = (mkt_spend * 0.45) * mkt_eff

	var utility: Dictionary = Economy.calculate_npc_purchase_utility(
		float(biz.get("price", market_price)),
		clampf(float(biz.get("quality", 55.0)) + float(reasoning.get("quality_delta", 0.0)), 10.0, 100.0),
		GameState.reputation,
		0.72,
		market_price,
		0.55,
		0.20 if GameState.good_discovery_count >= 2 else 0.0
	)

	var prospects: float = (market_demand * 0.52 * foot_traffic + mkt_leads) * seg_fit * mult_demand_boost * float(reasoning.get("demand_multiplier", 1.0))
	prospects *= (1.0 - 0.35 * saturation)
	if GameState.has_flag("strategic_partnership_active"):
		prospects *= 1.25

	var raw_demand_units: int = maxi(0, int(round(prospects * float(utility.get("conversion_prob", 0.3)))))
	raw_demand_units = mini(raw_demand_units, int(round(capacity)))

	# Check inventory availability (strictly no negative inventory)
	var inv: Dictionary = biz.get("inventory", {})
	var available_stock: int = int(inv.get(good_id, 0))
	var units_sold: int = mini(raw_demand_units, available_stock)
	inv[good_id] = available_stock - units_sold

	# Perishable spoilage check (data/goods.json perishable_days)
	var perish_days: int = int(good.get("perishable_days", 0))
	if perish_days > 0 and int(inv.get(good_id, 0)) > 0:
		var shelf_limit: int = perish_days * (2 if bool(biz.get("cold_chain_equipped", false)) else 1)
		var sc: int = int(biz.get("spoilage_counter", 0)) + 1
		if sc >= shelf_limit:
			var spoiled: int = maxi(1, int(floor(float(inv[good_id]) * 0.25)))
			inv[good_id] = maxi(0, int(inv[good_id]) - spoiled)
			sc = 0
			BusinessReasoningEngine.trigger_spoilage_rule(biz, good.get("name", good_id), spoiled, current_day)
		biz["spoilage_counter"] = sc

	biz["inventory"] = inv

	# Auto-sweep uncollected street register cash into business cash at end of day
	var drawer: float = float(biz.get("cash_drawer", 0.0))
	if drawer > 0.0:
		biz["cash"] = snappedf(float(biz.get("cash", 0.0)) + drawer, 0.01)
		biz["cash_drawer"] = 0.0

	if raw_demand_units > available_stock and available_stock <= 1:
		biz["stockout_days"] = int(biz.get("stockout_days", 0)) + 1
		biz["satisfaction"] = maxf(15.0, float(biz.get("satisfaction", 58.0)) - 3.0)
	elif units_sold > 0:
		var sat_shift: float = float(reasoning.get("satisfaction_delta", 0.0)) + (float(utility.get("gain_to_pain", 1.0)) - 0.85) * 4.0
		biz["satisfaction"] = clampf(float(biz.get("satisfaction", 58.0)) + sat_shift, 15.0, 99.0)

	var unit_price: float = float(biz.get("price", market_price))
	var unit_cost: float = float(biz.get("unit_cost", good.get("base_cost", 10.0)))
	var revenue: float = snappedf(float(units_sold) * unit_price, 0.01)
	var cogs: float = snappedf(float(units_sold) * unit_cost, 0.01)
	var fixed_overhead: float = snappedf(float(biz.get("daily_overhead", 40.0)) * float(reasoning.get("cost_multiplier", 1.0)) * Economy.inflation_index, 0.01)
	var total_expenses: float = snappedf(fixed_overhead + payroll + mkt_spend, 0.01)
	var net_profit: float = snappedf(revenue - cogs - total_expenses, 0.01)

	# Update business cash (cash flow includes revenue minus daily operating expenses; COGS was already paid at procurement)
	var new_cash: float = float(biz.get("cash", 0.0)) + revenue - total_expenses
	biz["cash"] = snappedf(new_cash, 0.01)
	biz["last_units_sold"] = units_sold
	biz["last_revenue"] = revenue
	biz["last_profit"] = net_profit
	biz["total_revenue"] = snappedf(float(biz.get("total_revenue", 0.0)) + revenue, 0.01)
	biz["total_profit"] = snappedf(float(biz.get("total_profit", 0.0)) + net_profit, 0.01)
	biz["days_active"] = int(biz.get("days_active", 0)) + 1

	# Compute CAC & LTV
	var gross_margin_unit: float = maxf(0.5, unit_price - unit_cost)
	var effective_new_custs: float = maxf(1.0, float(units_sold) * 0.65)
	var cac: float = snappedf(mkt_spend / effective_new_custs, 0.01) if mkt_spend > 0.0 else 4.5
	var repeat_cycles: float = (1.5 + 3.5 * (float(biz.get("satisfaction", 58.0)) / 100.0)) * ltv_mult
	var ltv: float = snappedf(gross_margin_unit * repeat_cycles, 0.01)
	biz["cac"] = maxf(1.0, cac)
	biz["ltv"] = ltv

	# PMF score blend
	var pmf_target: float = clampf(float(biz.get("satisfaction", 58.0)) * 0.65 + minf(35.0, float(units_sold) * 1.4), 10.0, 99.0)
	biz["pmf_score"] = snappedf(lerpf(float(biz.get("pmf_score", 45.0)), pmf_target, 0.35), 0.1)

	# Closed-loop Go-To-Market sales funnel snapshot
	var aware_cnt: int = int(round(prospects * 1.4)) + (25 if int(GameState.rented_billboards.get(dist_id, 0)) >= current_day else 0)
	var interested_cnt: int = maxi(units_sold, int(round(prospects * 0.65)))
	var referrers_cnt: int = int(round(float(units_sold) * (0.28 if float(biz.get("satisfaction", 58.0)) >= 68.0 else 0.08)))
	biz["funnel"] = {
		"unaware": maxi(10, 160 - aware_cnt),
		"aware": aware_cnt,
		"interested": interested_cnt,
		"customers": int(biz.get("funnel", {}).get("customers", 0)) + units_sold,
		"referrers": int(biz.get("funnel", {}).get("referrers", 0)) + referrers_cnt,
	}

	if net_profit > 0.0:
		GameState.adjust_score("reputation", 0.8)
		GameState.adjust_score("community_impact", 0.5)
	if units_sold > 0:
		GameState.adjust_score("customer_satisfaction", (float(biz.get("satisfaction", 58.0)) - float(GameState.scorecard.get("customer_satisfaction", 50.0))) * 0.25)

	EventBus.business_updated.emit(biz.get("id", ""))
	return {"revenue": revenue, "profit": net_profit, "units_sold": units_sold}


func get_unit_economics_snapshot(biz: Dictionary) -> Dictionary:
	var price: float = float(biz.get("price", 20.0))
	var unit_cost: float = float(biz.get("unit_cost", 10.0))
	var margin: float = snappedf(price - unit_cost, 0.01)
	var margin_pct: float = snappedf((margin / maxf(0.01, price)) * 100.0, 0.1)
	var daily_fixed: float = float(biz.get("daily_overhead", 40.0)) + float(biz.get("daily_marketing", 0.0))
	for emp in biz.get("employees", []):
		daily_fixed += float(emp.get("daily_wage", 32.0))
	var break_even_units: int = int(ceil(daily_fixed / maxf(0.5, margin))) if margin > 0.0 else 9999
	var cac: float = maxf(1.0, float(biz.get("cac", 5.0)))
	var ltv: float = float(biz.get("ltv", 25.0))
	var ltv_cac_ratio: float = snappedf(ltv / cac, 0.01)
	var runway_days: int = int(maxf(0.0, float(biz.get("cash", 0.0)) / maxf(1.0, daily_fixed)))
	return {
		"unit_margin": margin,
		"margin_pct": margin_pct,
		"daily_fixed": snappedf(daily_fixed, 0.01),
		"break_even_units": break_even_units,
		"ltv_cac_ratio": ltv_cac_ratio,
		"runway_days": runway_days,
	}


func get_total_employees() -> int:
	var count: int = 0
	for b in businesses:
		count += b.get("employees", []).size()
	return count


func get_distinct_districts_count() -> int:
	var seen: Dictionary = {}
	for b in businesses:
		seen[b.get("district_id", "")] = true
	return seen.size()


func _spend_biz_or_personal(biz: Dictionary, amount: float, reason: String) -> bool:
	var cash: float = float(biz.get("cash", 0.0))
	if cash >= amount:
		biz["cash"] = snappedf(cash - amount, 0.01)
		return true
	if cash + GameState.personal_cash >= amount:
		var needed: float = snappedf(amount - cash, 0.01)
		if GameState.spend_personal_cash(needed, reason):
			biz["cash"] = 0.0
			return true
	return false


func _sync_employee_welfare_score() -> void:
	var total_morale: float = 0.0
	var n: int = 0
	for b in businesses:
		for emp in b.get("employees", []):
			total_morale += float(emp.get("morale", 70.0))
			n += 1
	if n > 0:
		GameState.scorecard["employee_welfare"] = snappedf(total_morale / float(n), 0.1)


func _sync_sustainability_and_resilience() -> void:
	if businesses.is_empty():
		return
	var sus_sum: float = 0.0
	var cash_sum: float = 0.0
	for b in businesses:
		var good: Dictionary = DataManager.get_good(b.get("good_id", ""))
		sus_sum += 50.0 + float(good.get("sustainability_score", 10.0)) * 1.4
		cash_sum += maxf(0.0, float(b.get("cash", 0.0)))
	var avg_sus: float = clampf(sus_sum / float(businesses.size()), 15.0, 98.0)
	GameState.scorecard["sustainability"] = snappedf(lerpf(float(GameState.scorecard.get("sustainability", 55.0)), avg_sus, 0.3), 0.1)
	var debt_ratio: float = GameState.bank_debt / maxf(500.0, cash_sum + GameState.personal_cash)
	var res_target: float = clampf(72.0 - debt_ratio * 25.0 + (12.0 if GameState.has_flag("supplier_contract_signed") else 0.0), 15.0, 98.0)
	GameState.scorecard["business_resilience"] = snappedf(res_target, 0.1)


func serialize() -> Dictionary:
	return {
		"businesses": businesses.duplicate(true),
		"next_biz_seq": _next_biz_seq,
	}


func deserialize(data: Dictionary) -> void:
	businesses = data.get("businesses", []).duplicate(true)
	_next_biz_seq = max(1, int(data.get("next_biz_seq", businesses.size() + 1)))
