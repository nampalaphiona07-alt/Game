extends SceneTree
## Native Godot 4.7.2 headless automated test runner.
## Execute with: godot --headless --script res://tests/run_tests.gd

var _failures: Array = []
var _passes: int = 0


func _init() -> void:
	call_deferred("_run_suite")


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passes += 1
	else:
		_failures.append(label)
		printerr("FAIL: " + label)


func _run_suite() -> void:
	print("=== Runway City Godot Headless Test Suite ===")

	# Wait one frame for autoloads
	await process_frame

	# 1. DataManager Integrity
	_assert(DataManager.industries.size() == 13, "13 industries loaded")
	_assert(DataManager.goods.size() >= 15, "At least 15 goods loaded across industries")
	_assert(DataManager.districts.size() == 10, "10 interconnected districts loaded")
	_assert(DataManager.chapters.size() == 10, "10 storyline chapters loaded")
	_assert(DataManager.business_rules.size() >= 12, "Business reasoning rules (including Phase C Harvard rules) loaded")
	_assert(DataManager.plots.size() == 12, "12 physical 3D claimable plots loaded")
	_assert(DataManager.vehicles.size() == 5, "5 vehicle classes loaded")

	# 2. Economy Determinism & Invariants
	Economy.initialize_economy(4242)
	var p1: float = Economy.get_market_price("meridian_plaza", "organic_produce_box")
	Economy.step_day(1, "spring", [])
	var p1_after: float = Economy.get_market_price("meridian_plaza", "organic_produce_box")
	Economy.initialize_economy(4242)
	Economy.step_day(1, "spring", [])
	var p1_replay: float = Economy.get_market_price("meridian_plaza", "organic_produce_box")
	_assert(absf(p1_after - p1_replay) < 0.001, "Deterministic economy replay")
	_assert(p1 > 0.0 and p1_after > 0.0, "Positive market prices")

	# 3. Business Reasoning: Discovery vs Unvalidated
	GameState.reset_new_game("TestFounder", "Balanced")
	Economy.initialize_economy(20261201)
	BusinessEngine.reset()
	BusinessReasoningEngine.reset()

	var unval_res: Dictionary = BusinessEngine.create_business("Blind Venture", "retail", "meridian_plaza", "neighborhood_essentials", false, ["households"])
	_assert(unval_res.get("ok", false), "Created unvalidated venture")
	var unval_id: String = str(unval_res["business"]["id"])
	var unval_ctx: Dictionary = BusinessReasoningEngine.evaluate_business_context(BusinessEngine.get_business(unval_id), Economy.get_market_entry("meridian_plaza", "neighborhood_essentials"), 1)
	_assert(float(unval_ctx.get("demand_multiplier", 1.0)) < 0.6, "Unvalidated launch receives demand penalty")

	LearningEngine.record_discovery_interview("npc_1", true, "convenient_daily_goods")
	LearningEngine.record_discovery_interview("npc_2", true, "fresh_local_nutrition")
	var val_ctx: Dictionary = BusinessReasoningEngine.evaluate_business_context(BusinessEngine.get_business(unval_id), Economy.get_market_entry("meridian_plaza", "neighborhood_essentials"), 2)
	_assert(float(val_ctx.get("demand_multiplier", 1.0)) > 1.0, "Customer-discovery validated launch receives traction boost")

	# 4. Anti-Exploit & Non-Negative Inventory
	var bad_spend: bool = GameState.spend_personal_cash(999999.0, "Exploit attempt")
	_assert(not bad_spend, "Cannot spend more cash than owned")
	var bad_draw: Dictionary = BusinessEngine.withdraw_owner_draw(unval_id, 999999.0)
	_assert(not bad_draw.get("ok", false), "Cannot withdraw more business cash than owned")

	# 5. Long-Running 120-Day Simulation Stability
	var neg_inv_found: bool = false
	for day_i in range(1, 121):
		GameState.day = day_i
		GameState.season = GameState.get_season_for_day(day_i)
		Economy.step_day(day_i, GameState.season, BusinessEngine.businesses)
		BusinessEngine.process_all_businesses_day(day_i)
		var biz: Dictionary = BusinessEngine.get_business(unval_id)
		var qty: int = int(biz.get("inventory", {}).get("neighborhood_essentials", 0))
		if qty < 0:
			neg_inv_found = true
		if qty < 5 and float(biz.get("cash", 0.0)) > 200.0:
			BusinessEngine.procure_inventory(unval_id, 20)
	_assert(not neg_inv_found, "Zero negative inventory across 120 simulated days")

	# 6. Levers, Multipliers & Team Leadership
	var lever_res: Dictionary = BusinessEngine.equip_lever(unval_id, "bulk_sourcing")
	var mult_res: Dictionary = BusinessEngine.equip_multiplier(unval_id, "subscription_tier")
	var hire_res: Dictionary = BusinessEngine.hire_employee(unval_id, "Sam Tester", "Operations", 36.0)
	_assert(lever_res.get("ok", false) or GameState.personal_cash < 320.0, "Lever equip handles balance cleanly")
	_assert(mult_res.get("ok", false) or GameState.personal_cash < 380.0, "Multiplier equip handles balance cleanly")
	_assert(hire_res.get("ok", false) or GameState.personal_cash < 120.0, "Employee hire handles balance cleanly")

	# 7. Phase A-C Systems: Physical Plots, Trunk Cargo, Mystery Shopping & Concierge Delivery
	var created_biz: Dictionary = BusinessEngine.get_business(unval_id)
	_assert(not str(created_biz.get("plot_id", "")).is_empty(), "Business claimed a physical 3D plot")
	var trunk_buy: Dictionary = BusinessEngine.buy_wholesale_to_trunk("neighborhood_essentials", 4)
	_assert(trunk_buy.get("ok", false) and GameState.get_cargo_total() == 4, "Vehicle trunk loads wholesale crates")
	var trunk_unload: Dictionary = BusinessEngine.unload_trunk_to_business(unval_id)
	_assert(trunk_unload.get("ok", false) and GameState.get_cargo_total() == 0, "Vehicle trunk unloads into claimed shop")
	var scout_res: Dictionary = LearningEngine.scout_competitor("meridian_plaza")
	_assert(scout_res.has("rival_price"), "Mystery Shopping unlocks rival competitor data")
	var deliv_start: Dictionary = LearningEngine.start_concierge_delivery(unval_id)
	_assert(deliv_start.get("ok", false), "Concierge MVP delivery starts cleanly")
	var deliv_done: Dictionary = LearningEngine.complete_concierge_delivery()
	_assert(deliv_done.get("ok", false) and GameState.concierge_deliveries_completed == 1, "Concierge MVP delivery completes cleanly")

	# 8. 20-Upgrade Suite: Co-Founder, Symbolic Pilot, Pitch Simulator, Grants & Register Drawer
	var cf_res: Dictionary = BusinessEngine.recruit_cofounder(unval_id, "maker", 35.0)
	_assert(cf_res.get("ok", false), "Co-Founder recruitment with fair equity succeeds")
	var pilot_res: Dictionary = BusinessEngine.run_pilot_program(unval_id, true)
	_assert(pilot_res.get("ok", false) and pilot_res.get("mode", "") == "symbolic", "Symbolic pilot validates commitment")
	var pitch_res: Dictionary = LearningEngine.evaluate_story_pitch("personal_discovery", "paying_repeat", "narrow_mvs", "milestone_tied", "angel_operator")
	_assert(float(pitch_res.get("score", 0.0)) >= 75.0, "Story-first pitch achieves high score")
	var grant_res: Dictionary = LearningEngine.apply_foundation_grant("grant_civic_spark", unval_id)
	_assert(grant_res.get("ok", false), "Foundation grant evaluation executes cleanly")

	# 9. GTA3 Reverse-Engineered Systems: Heat, Vehicle Gigs, Briefcases, Stunt Jumps, Payphones & Import/Export
	GameState.add_heat(2, "Test heat")
	_assert(GameState.heat_level == 2, "Compliance Heat stars increment")
	GameState.reduce_heat(1)
	_assert(GameState.heat_level == 1, "Compliance Heat stars reduce")
	var vm_on: Dictionary = LearningEngine.toggle_vehicle_mission("car")
	_assert(vm_on.get("ok", false) and not GameState.vehicle_mission.is_empty(), "Vehicle Gig starts cleanly")
	var vm_done: Dictionary = LearningEngine.complete_vehicle_mission()
	_assert(vm_done.get("ok", false) and GameState.vehicle_streak == 1, "Vehicle Gig completes with streak")
	var bc_res: Dictionary = LearningEngine.collect_briefcase("case_test")
	_assert(bc_res.get("ok", false) and GameState.briefcases_collected.size() == 1, "Golden Briefcase pickup tracks cleanly")
	var sj_res: Dictionary = LearningEngine.record_stunt_jump("jump_test")
	_assert(sj_res.get("ok", false) and GameState.stunt_jumps_completed.size() == 1, "Stunt Jump logs bonus")
	var ie_res: Dictionary = LearningEngine.deliver_import_export_vehicle("car")
	_assert(ie_res.get("ok", false), "Import/Export dock delivery pays out")

	# 10. Save & Load Round-Trip
	var before_day: int = GameState.day
	var save_ok: Dictionary = SaveSystem.save_game("headless_ci")
	_assert(save_ok.get("ok", false), "SaveSystem writes JSON save")
	GameState.day = 999
	var load_ok: Dictionary = SaveSystem.load_game("headless_ci")
	_assert(load_ok.get("ok", false) and GameState.day == before_day, "SaveSystem restores exact state")

	print("Passed: %d | Failed: %d" % [_passes, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
