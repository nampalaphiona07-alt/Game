extends Node
## Tracks demonstrated entrepreneurial mastery across the curriculum,
## executes evidence-based dialogue/mentor/bank/city-hall actions,
## and produces educational feedback reports.


func record_discovery_interview(npc_id: String, good_question: bool, pain_id: String = "fresh_local_nutrition") -> void:
	if not GameState.interviewed_npcs.has(npc_id):
		GameState.interviewed_npcs[npc_id] = true
		GameState.interviews_completed += 1
	if good_question:
		GameState.good_discovery_count += 1
		GameState.communication_skill = minf(100.0, GameState.communication_skill + 4.0)
		GameState.add_knowledge("fundamentals", 6.0)
		GameState.add_knowledge("market_research", 6.0)
		if not pain_id.is_empty():
			GameState.discovered_pains[pain_id] = true
	else:
		GameState.biased_discovery_count += 1
		GameState.record_decision_report({
			"day": GameState.day,
			"rule_id": "RULE_BIASED_INTERVIEW",
			"principle_id": "PRIN_CUST_DISCOVERY",
			"title": "Leading Question Bias Detected",
			"attempted": "Asked a prospect a leading pitch question instead of exploring real behavior and pain.",
			"outcome": "Received polite compliment rather than actionable evidence.",
			"factors": ["Prospects agree politely to hypothetical pitches even when they will not pay."],
			"relevant_principle": "Talking to Users & Customer Discovery 101 (Harvard i-lab / Y Combinator)",
			"alternatives": ["Ask about past behavior, workarounds, and real current spending."],
		})


func evaluate_strategy_board() -> Dictionary:
	var cards: Array = GameState.strategy_cards
	var links: Array = GameState.strategy_links
	var types_present: Dictionary = {}
	for c in cards:
		types_present[c.get("type", "")] = true

	var score: int = 0
	var feedback: Array = []
	if types_present.has("problem"):
		score += 25
	else:
		feedback.append("Add a Customer Problem card grounded in interviews.")
	if types_present.has("segment"):
		score += 25
	else:
		feedback.append("Define a narrow Minimum Viable Segment card.")
	if types_present.has("value_prop"):
		score += 25
	else:
		feedback.append("Add a Value Proposition card detailing Gain-to-Pain.")
	if types_present.has("hypothesis") or types_present.has("experiment"):
		score += 15
	else:
		feedback.append("Add a falsifiable Hypothesis or Experiment card.")
	if links.size() >= 1:
		score += 10
	else:
		feedback.append("Connect at least two cards to show cause-and-effect.")

	if cards.size() >= 3:
		GameState.set_flag("mentor_reviewed_board", true)
		GameState.add_knowledge("value_proposition", 10.0)
		GameState.add_knowledge("fundamentals", 8.0)

	return {
		"score": score,
		"feedback": feedback,
		"passed": cards.size() >= 3,
	}


func run_strategy_experiment(card_id: String, hypothesis_text: String) -> Dictionary:
	if BusinessEngine.businesses.is_empty():
		return {"ok": false, "message": "Launch at least one MVP or business first so market evidence can be tested."}
	var biz: Dictionary = BusinessEngine.businesses[0]
	var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(biz)
	var success: bool = float(biz.get("pmf_score", 45.0)) >= 52.0 and float(snap.get("unit_margin", 0.0)) > 0.0
	GameState.experiments_completed += 1
	GameState.add_knowledge("market_research", 12.0)
	var verdict: String = "VALIDATED" if success else "NEEDS ITERATION"
	var report := {
		"day": GameState.day,
		"rule_id": "EXPERIMENT_" + card_id,
		"principle_id": "PRIN_MVP_EXPERIMENTATION",
		"title": "Strategy Experiment %s" % verdict,
		"attempted": "Tested hypothesis: %s" % hypothesis_text,
		"outcome": "Observed PMF %.1f%%, unit margin $%.2f, LTV:CAC %.2fx." % [
			float(biz.get("pmf_score", 0.0)),
			float(snap.get("unit_margin", 0.0)),
			float(snap.get("ltv_cac_ratio", 0.0)),
		],
		"factors": [
			"Customer satisfaction: %.1f%%" % float(biz.get("satisfaction", 0.0)),
			"Recent daily units sold: %d" % int(biz.get("last_units_sold", 0)),
		],
		"relevant_principle": "Falsifiable Hypotheses & Lean Experimentation (Stanford STVP / Harvard i-lab)",
		"alternatives": [
			"If margin is thin, raise quality or reduce CAC via beachhead targeting.",
			"If demand is weak, conduct more customer discovery interviews and pivot segment.",
		],
	}
	GameState.record_decision_report(report)
	return {"ok": true, "validated": success, "report": report}


func execute_dialogue_action(action_id: String, npc_id: String) -> String:
	match action_id:
		"record_good_discovery":
			record_discovery_interview(npc_id, true, "fresh_local_nutrition")
			return "Logged verified customer pain (+Discovery Knowledge)."
		"record_biased_discovery":
			record_discovery_interview(npc_id, false, "")
			return "Warning: Leading pitch recorded—try asking open problem questions!"
		"record_wtp_probe":
			record_discovery_interview(npc_id, true, "convenient_daily_goods")
			GameState.add_knowledge("financial_management", 5.0)
			return "Recorded customer willingness-to-pay benchmark."
		"complete_interview":
			if not GameState.interviewed_npcs.has(npc_id):
				record_discovery_interview(npc_id, true, "fresh_local_nutrition")
			return "Interview insights saved to Journal."
		"mentor_review_board":
			var res: Dictionary = evaluate_strategy_board()
			if res.get("passed", false):
				return "Elena Vance reviewed your Strategy Board (Score %d/100)." % int(res.get("score", 0))
			return "Add at least 3 cards on your Strategy Board ([T]) first!"
		"grant_knowledge_models":
			GameState.add_knowledge("business_models", 12.0)
			return "+12 Business Models mastery."
		"grant_knowledge_marketing":
			GameState.add_knowledge("marketing_sales", 12.0)
			return "+12 Marketing & Positioning mastery."
		"grant_knowledge_finance":
			GameState.add_knowledge("financial_management", 12.0)
			return "+12 Financial Management mastery."
		"take_bank_loan_1500":
			if GameState.bank_debt >= 6000.0:
				return "Credit limit reached ($6,000 max debt)."
			GameState.bank_debt += 1500.0
			GameState.add_personal_cash(1500.0, "Apex Civic Bank Small-Business Credit Line")
			GameState.add_knowledge("financial_management", 6.0)
			return "Received $1,500 working-capital credit line."
		"repay_bank_loan_500":
			if GameState.bank_debt <= 0.0:
				return "You have no active bank debt."
			var pay: float = minf(500.0, GameState.bank_debt)
			if GameState.spend_personal_cash(pay, "Repaid Apex Civic Bank debt"):
				GameState.bank_debt = maxf(0.0, GameState.bank_debt - pay)
				GameState.adjust_score("business_resilience", 6.0)
				return "Repaid $%.2f toward bank debt." % pay
			return "Insufficient personal cash to repay $%.2f." % pay
		"register_city_license":
			if GameState.has_flag("city_hall_licensed"):
				return "Your Enterprise License is already active."
			if GameState.spend_personal_cash(150.0, "Runway City Enterprise License"):
				GameState.set_flag("city_hall_licensed", true)
				GameState.adjust_score("reputation", 6.0)
				GameState.adjust_score("community_impact", 6.0)
				return "Official Enterprise License issued!"
			return "Need $150 for Enterprise License filing fee."
		"apply_green_grant":
			if GameState.has_flag("green_grant_claimed"):
				return "Green Impact Grant already awarded."
			if float(GameState.scorecard.get("sustainability", 0.0)) >= 55.0:
				GameState.set_flag("green_grant_claimed", true)
				GameState.add_personal_cash(600.0, "City Hall Clean Sustainability Grant")
				GameState.adjust_score("community_impact", 8.0)
				return "Approved! Awarded $600 Clean Sustainability Grant."
			return "Raise Sustainability score to >= 55% first."
		"apply_rd_upgrade":
			if BusinessEngine.businesses.is_empty():
				return "Found a business first before applying an R&D upgrade."
			if not GameState.spend_personal_cash(450.0, "Catalyst R&D Core Upgrade"):
				return "Need $450 for Catalyst R&D upgrade."
			for b in BusinessEngine.businesses:
				b["quality"] = minf(99.0, float(b.get("quality", 55.0)) + 15.0)
				b["core_level"] = int(b.get("core_level", 1)) + 1
			GameState.set_flag("rd_upgrade_applied", true)
			GameState.adjust_score("innovation", 15.0)
			GameState.add_knowledge("market_research", 10.0)
			return "Applied R&D CORE Innovation (+15 Quality across ventures)!"
		"coach_team":
			if BusinessEngine.get_total_employees() == 0:
				return "Hire at least one employee in the Business Hub ([B]) first."
			if not GameState.spend_personal_cash(200.0, "Polytech Team Delegation & Leadership Coaching"):
				return "Need $200 for team coaching workshop."
			for b in BusinessEngine.businesses:
				for emp in b.get("employees", []):
					emp["morale"] = minf(98.0, float(emp.get("morale", 70.0)) + 15.0)
					emp["skill"] = minf(98.0, float(emp.get("skill", 65.0)) + 10.0)
			GameState.set_flag("team_coached", true)
			GameState.add_knowledge("leadership", 14.0)
			return "Team coached! Morale, delegation efficiency, and Welfare increased."
		"sign_supplier_contract":
			if GameState.has_flag("supplier_contract_signed"):
				return "Diversified wholesale contract already active."
			if GameState.spend_personal_cash(300.0, "Diversified Wholesale Supply Contract"):
				GameState.set_flag("supplier_contract_signed", true)
				GameState.adjust_score("business_resilience", 12.0)
				GameState.add_knowledge("operations", 12.0)
				return "Signed wholesale resilience contract (-15% unit wholesale cost)!"
			return "Need $300 deposit for wholesale supply contract."
		"negotiate_supplier_batna":
			if GameState.has_flag("supplier_contract_signed"):
				return "Wholesale contract already active."
			var has_batna: bool = GameState.visited_districts.size() >= 3 or GameState.personal_cash >= 900.0
			if not has_batna:
				return "Weak BATNA: Scout at least 3 districts (Sunvalley/Port/Ironworks) or hold $900 cash before demanding premier terms."
			if GameState.spend_personal_cash(220.0, "BATNA Win-Win Wholesale Agreement"):
				GameState.set_flag("supplier_contract_signed", true)
				GameState.set_flag("batna_wholesale_bonus", true)
				GameState.adjust_score("business_resilience", 15.0)
				GameState.add_knowledge("marketing_sales", 12.0)
				return "Win-Win BATNA Deal! Saved $80 on deposit + locked in premier supplier reliability."
			return "Need $220 deposit."
		"pitch_angel_seed":
			if GameState.has_flag("angel_seed_raised"):
				return "Seed round already closed with Harbor Angel Syndicate."
			if BusinessEngine.businesses.is_empty():
				return "Launch and operate a venture with real traction before pitching angels."
			var best_pmf: float = 0.0
			for b in BusinessEngine.businesses:
				best_pmf = maxf(best_pmf, float(b.get("pmf_score", 0.0)))
			if best_pmf < 55.0:
				return "Nadia Kerr passed for now: demonstrate PMF >= 55% first (currently %.1f%%)." % best_pmf
			GameState.set_flag("angel_seed_raised", true)
			GameState.equity_sold_pct = minf(40.0, GameState.equity_sold_pct + 10.0)
			GameState.add_personal_cash(3000.0, "Harbor Angel Syndicate Seed Round (10% equity)")
			GameState.add_knowledge("advanced_entrepreneurship", 15.0)
			return "Seed Round Closed! +$3,000 growth capital (10% equity)."
		"pitch_angel_standout":
			if GameState.has_flag("angel_seed_raised"):
				return "Seed round already closed."
			var standout: bool = false
			for b in BusinessEngine.businesses:
				var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(b)
				if float(b.get("quality", 0.0)) >= 75.0 or float(snap.get("ltv_cac_ratio", 0.0)) >= 3.0:
					standout = true
					break
			if not standout:
				return "Need a Stand-Out unfair advantage (Quality >= 75 or LTV:CAC >= 3.0x) for 7% founder-friendly equity!"
			GameState.set_flag("angel_seed_raised", true)
			GameState.equity_sold_pct = minf(40.0, GameState.equity_sold_pct + 7.0)
			GameState.add_personal_cash(3000.0, "Stand-Out Seed Round (7% equity)")
			GameState.add_knowledge("advanced_entrepreneurship", 18.0)
			return "Stand-Out Deal Closed! +$3,000 at just 7% equity (saved 3% dilution!)."
		"form_strategic_partnership":
			if GameState.has_flag("strategic_partnership_active"):
				return "Strategic Distribution Partnership already active."
			if not GameState.spend_personal_cash(400.0, "Multi-District & Port Aurelia Strategic Partnership"):
				return "Need $400 partnership setup fee."
			GameState.set_flag("strategic_partnership_active", true)
			GameState.adjust_score("community_impact", 10.0)
			GameState.add_knowledge("advanced_entrepreneurship", 14.0)
			return "Strategic Partnership active (+25% cross-district & export reach)!"
		"deliver_expo_keynote":
			if GameState.current_chapter < 10 and not GameState.free_play_mode:
				return "Reach Chapter 10 (The Entrepreneurial Legacy) to deliver the Grand Expo Keynote!"
			GameState.set_flag("expo_presented", true)
			GameState.adjust_score("reputation", 10.0)
			GameState.adjust_score("community_impact", 10.0)
			return "Grand Expo Keynote delivered! Checking final Legacy Scorecard..."
	return ""


func scout_competitor(district_id: String) -> Dictionary:
	var m: Dictionary = Economy.get_market_entry(district_id, "neighborhood_essentials")
	var rival_price: float = float(m.get("rival_price", 20.0))
	var intel: Dictionary = {
		"district_id": district_id,
		"rival_name": "MetroMart Retail Group",
		"rival_price": rival_price,
		"rival_quality": 54.0,
		"customer_complaint": "Long checkout queues & generic mass-market stock.",
		"day_scouted": GameState.day,
	}
	GameState.scouted_competitors[district_id] = intel
	GameState.add_knowledge("market_research", 8.0)
	EventBus.competitor_scouted.emit(district_id, intel)
	EventBus.toast_requested.emit(
		"Mystery Shopper Intel!",
		"MetroMart sells at $%.2f (Quality 54/100). Unlocked on Strategy Board 2x2 Matrix!" % rival_price,
		"info"
	)
	return intel


func rent_billboard(district_id: String) -> Dictionary:
	if int(GameState.rented_billboards.get(district_id, 0)) >= GameState.day:
		return {"ok": false, "error": "Billboard already active in this district."}
	if not GameState.spend_personal_cash(180.0, "Rented 5-day street billboard in " + district_id):
		return {"ok": false, "error": "Need $180 to rent street billboard."}
	GameState.rented_billboards[district_id] = GameState.day + 5
	GameState.add_knowledge("marketing_sales", 8.0)
	EventBus.billboard_rented.emit(district_id)
	EventBus.toast_requested.emit("Billboard Live!", "5-day awareness campaign active in %s." % district_id, "success")
	return {"ok": true}


func start_concierge_delivery(biz_id: String) -> Dictionary:
	if not GameState.active_delivery.is_empty():
		return {"ok": false, "error": "Finish your active delivery first!"}
	var biz: Dictionary = BusinessEngine.get_business(biz_id)
	if biz.is_empty():
		return {"ok": false, "error": "Launch a venture first."}
	var good_id: String = str(biz.get("good_id", ""))
	var inv: Dictionary = biz.get("inventory", {})
	var stock: int = int(inv.get(good_id, 0))
	if stock < 3:
		return {"ok": false, "error": "Need at least 3 units in stock to run a Concierge MVP delivery."}
	inv[good_id] = stock - 3
	biz["inventory"] = inv

	# Pick a destination district distinct from business district
	var dest_opts: Array = ["oakwood_commons", "polytech_campus", "meridian_plaza", "port_aurelia"]
	var dest_id: String = dest_opts[GameState.concierge_deliveries_completed % dest_opts.size()]
	if dest_id == biz.get("district_id", "") and dest_opts.size() > 1:
		dest_id = dest_opts[(GameState.concierge_deliveries_completed + 1) % dest_opts.size()]
	var dist: Dictionary = DataManager.get_district(dest_id)
	var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])

	var payout: float = snappedf(float(biz.get("price", 20.0)) * 3.0 * 1.45, 0.01)
	GameState.active_delivery = {
		"biz_id": biz_id,
		"biz_name": biz.get("name", "Venture"),
		"good_id": good_id,
		"dest_district": dest_id,
		"dest_name": dist.get("name", dest_id),
		"target_pos": [float(c_arr[0]), 0.0, float(c_arr[2]) + 10.0],
		"time_left": 95.0,
		"payout": payout,
	}
	EventBus.delivery_mission_updated.emit(GameState.active_delivery)
	EventBus.toast_requested.emit(
		"Concierge Delivery Active!",
		"Deliver 3 crates to %s within 95s for $%.2f + customer insights!" % [dist.get("name", dest_id), payout],
		"info"
	)
	return {"ok": true, "delivery": GameState.active_delivery}


func complete_concierge_delivery() -> Dictionary:
	if GameState.active_delivery.is_empty():
		return {"ok": false}
	var deliv: Dictionary = GameState.active_delivery.duplicate(true)
	var payout: float = float(deliv.get("payout", 60.0))
	var biz_id: String = str(deliv.get("biz_id", ""))
	GameState.active_delivery.clear()
	GameState.concierge_deliveries_completed += 1
	GameState.add_personal_cash(payout, "Concierge MVP Delivery (%s)" % deliv.get("biz_name", ""))
	GameState.adjust_score("customer_satisfaction", 5.0)
	GameState.adjust_score("reputation", 3.0)
	GameState.add_knowledge("market_research", 10.0)
	var biz: Dictionary = BusinessEngine.get_business(biz_id)
	if not biz.is_empty():
		biz["pmf_score"] = minf(99.0, float(biz.get("pmf_score", 45.0)) + 8.0)
	EventBus.delivery_mission_updated.emit({})
	EventBus.toast_requested.emit(
		"Delivery Complete!",
		"+$%.2f earned & +8%% PMF! Customers loved the hands-on Concierge service." % payout,
		"cash"
	)
	return {"ok": true, "payout": payout}
