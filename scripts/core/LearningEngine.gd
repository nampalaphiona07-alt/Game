extends Node
## Tracks demonstrated entrepreneurial mastery across the curriculum,
## executes evidence-based dialogue/mentor/bank/city-hall actions,
## and produces educational feedback reports.

const FOUNDATION_GRANTS: Array = [
	{
		"id": "grant_civic_spark",
		"name": "Runway Civic Spark Grant",
		"ask": 450.0,
		"base_prob": 0.65,
		"focus": "community_impact",
		"req_discovery": 2,
		"desc": "Supports neighborhood-first ventures validated via customer discovery (non-dilutive).",
	},
	{
		"id": "grant_green_harbor",
		"name": "Harbor Sustainability Foundation",
		"ask": 850.0,
		"base_prob": 0.50,
		"focus": "sustainability",
		"req_discovery": 3,
		"desc": "Funds low-waste, cold-chain, or clean-energy ventures with strong sustainability metrics.",
	},
	{
		"id": "grant_impact_scale",
		"name": "Aurelia Future Builders Award",
		"ask": 1400.0,
		"base_prob": 0.40,
		"focus": "pmf",
		"req_discovery": 4,
		"desc": "Backs proven ventures with traction, pilot validation, and measurable community outcomes.",
	},
]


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
			EventBus.negotiation_requested.emit("tomas_vega")
			return "Opening live BATNA Wholesale Negotiation Table with Tomas Vega..."
		"open_negotiation_marcus":
			EventBus.negotiation_requested.emit("marcus_cole")
			return "Opening live BATNA Loan Negotiation Table with Marcus Cole..."
		"pitch_angel_seed":
			EventBus.negotiation_requested.emit("nadia_kerr")
			return "Opening Angel Term-Sheet Negotiation Table with Nadia Kerr..."
		"open_pitch_simulator":
			EventBus.pitch_simulator_requested.emit()
			return "Opening 40-Second Story-First Pitch Simulator..."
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


func get_negotiation_profile(npc_id: String) -> Dictionary:
	var has_intel: bool = not GameState.scouted_competitors.is_empty() or GameState.good_discovery_count >= 3
	var best_pmf: float = 0.0
	for b in BusinessEngine.businesses:
		best_pmf = maxf(best_pmf, float(b.get("pmf_score", 0.0)))
	match npc_id:
		"tomas_vega":
			return {
				"npc_id": "tomas_vega",
				"name": "Tomas Vega (Wholesale Supplier)",
				"goal": "Negotiate bulk wholesale discount (10% -> 24%)",
				"batna_strength": 75.0 if has_intel else 40.0,
				"batna_hint": "Cite MetroMart intel & Port Aurelia alternative route" if has_intel else "Scout MetroMart first for stronger BATNA!",
				"base_offer": 12.0,
				"max_offer": 24.0,
				"unit": "% discount",
			}
		"marcus_cole":
			return {
				"npc_id": "marcus_cole",
				"name": "Marcus Cole (Apex Civic Bank)",
				"goal": "Negotiate working-capital loan rate (12% -> 5.5% APR)",
				"batna_strength": 78.0 if GameState.reputation >= 45.0 else 45.0,
				"batna_hint": "Highlight cash flow & Foundation grant options" if GameState.reputation >= 45.0 else "Build reputation >= 45 for low-rate leverage.",
				"base_offer": 11.0,
				"max_offer": 5.5,
				"unit": "% APR",
			}
		_:
			return {
				"npc_id": "nadia_kerr",
				"name": "Nadia Kerr (Harbor Angel Syndicate)",
				"goal": "Negotiate $2,200 Angel equity dilution (18% -> 7%)",
				"batna_strength": 82.0 if best_pmf >= 55.0 else 38.0,
				"batna_hint": "Lead with PMF >= 55% + Stand-Out traction!" if best_pmf >= 55.0 else "Raise PMF >= 55% before term-sheet talks.",
				"base_offer": 18.0,
				"max_offer": 7.0,
				"unit": "% equity",
			}


func apply_negotiation_outcome(npc_id: String, final_val: float, trust: float) -> Dictionary:
	GameState.negotiations_won[npc_id] = {"value": final_val, "trust": trust, "day": GameState.day}
	GameState.add_knowledge("leadership", 10.0)
	GameState.add_knowledge("financial_management", 8.0)
	match npc_id:
		"tomas_vega":
			GameState.set_flag("supplier_contract_signed", true)
			if final_val >= 18.0:
				GameState.set_flag("batna_supplier_deal", true)
			EventBus.toast_requested.emit("Wholesale Deal Closed", "Signed %d%% wholesale discount with Tomas Vega!" % int(round(final_val)), "success")
		"marcus_cole":
			GameState.set_flag("bank_loan_approved", true)
			var loan_amt: float = 1200.0 if final_val <= 8.5 else 850.0
			GameState.personal_cash = snappedf(GameState.personal_cash + loan_amt, 0.01)
			GameState.bank_debt = snappedf(GameState.bank_debt + loan_amt, 0.01)
			GameState.record_ledger("loan", loan_amt, "Negotiated Bank Loan @ %.1f%% APR" % final_val)
			EventBus.toast_requested.emit("Loan Closed", "Borrowed $%.0f at %.1f%% APR (Trust %d%%)!" % [loan_amt, final_val, int(trust)], "cash")
		"nadia_kerr":
			var eq: float = clampf(final_val, 6.0, 22.0)
			if GameState.equity_sold_pct + eq <= 90.0:
				GameState.equity_sold_pct += eq
				GameState.add_personal_cash(2200.0, "Angel Term Sheet closed (%.1f%% equity)" % eq)
				GameState.set_flag("angel_funding_secured", true)
				EventBus.toast_requested.emit("Term Sheet Signed!", "Raised $2,200 for %.1f%% equity!" % eq, "cash")
	return {"ok": true}


func evaluate_story_pitch(story_key: String, traction_key: String, beachhead_key: String, ask_key: String, investor_type: String) -> Dictionary:
	var score: float = 25.0
	var feedback: Array = []

	if story_key == "personal_discovery":
		score += 24.0
		feedback.append("Strong story-first opening: connecting your discovery moment within 40s hooks listeners.")
	elif story_key == "buzzword_tam":
		score += 6.0
		feedback.append("Opening with macro TAM hype feels generic; Harvard i-lab advises starting with the human story.")
	else:
		score += 14.0
		feedback.append("Clear problem framing, though adding your personal 'why' builds deeper conviction.")

	var best_pmf: float = 0.0
	var total_units: int = 0
	for b in BusinessEngine.businesses:
		best_pmf = maxf(best_pmf, float(b.get("pmf_score", 0.0)))
		total_units += int(b.get("last_units_sold", 0))

	if traction_key == "paying_repeat":
		score += (26.0 if (best_pmf >= 52.0 or GameState.concierge_deliveries_completed >= 1) else 14.0)
		feedback.append("Leading with verified repeat customers & Concierge evidence lowers perceived execution risk.")
	elif traction_key == "symbolic_pilot":
		score += 20.0
		feedback.append("Citing symbolic-fee pilot LOIs demonstrates real buyer skin-in-the-game.")
	else:
		score += 5.0
		feedback.append("Waitlist vanity numbers rarely convince seasoned angels or VCs.")

	if beachhead_key == "narrow_mvs":
		score += 16.0
		feedback.append("Focused 'Hell Yes' beachhead beats trying to serve everyone.")
	else:
		score += 5.0
		feedback.append("Boiling the ocean with 'everyone' dilutes GTM credibility.")

	if ask_key == "milestone_tied":
		score += 12.0
		feedback.append("Tying the ask to concrete 90-day milestones earns investor confidence.")
	else:
		score += 5.0

	if investor_type == "impact_foundation" and float(GameState.scorecard.get("community_impact", 45.0)) >= 52.0:
		score += 6.0
	elif investor_type == "skeptical_vc" and GameState.good_discovery_count < 3:
		score -= 8.0
		feedback.append("Skeptical VC pushed back on thin discovery interview count (< 3).")

	score = clampf(score, 10.0, 100.0)
	if score > GameState.pitch_best_score:
		GameState.pitch_best_score = score
	GameState.add_knowledge("marketing_sales", 7.0)
	if score >= 75.0:
		GameState.adjust_score("reputation", 4.0)
		GameState.set_flag("pitch_mastered", true)
	return {"score": snappedf(score, 0.1), "feedback": feedback}


func apply_foundation_grant(grant_id: String, biz_id: String) -> Dictionary:
	if grant_id in GameState.foundation_grants_won:
		return {"ok": false, "error": "Grant already awarded!"}
	var grant: Dictionary = {}
	for g in FOUNDATION_GRANTS:
		if g["id"] == grant_id:
			grant = g
			break
	if grant.is_empty():
		return {"ok": false, "error": "Unknown grant."}
	if GameState.good_discovery_count < int(grant.get("req_discovery", 2)):
		return {"ok": false, "error": "Need %d validated discovery interviews before applying." % int(grant.get("req_discovery", 2))}
	var biz: Dictionary = BusinessEngine.get_business(biz_id)
	var prob: float = float(grant.get("base_prob", 0.5))
	if not biz.is_empty() and float(biz.get("pmf_score", 45.0)) >= 55.0:
		prob += 0.18
	if float(GameState.scorecard.get("sustainability", 55.0)) >= 62.0:
		prob += 0.12
	if GameState.pitch_best_score >= 72.0:
		prob += 0.15
	prob = clampf(prob, 0.15, 0.96)
	var expected_val: float = snappedf(float(grant["ask"]) * prob, 0.01)
	if randf() <= prob:
		GameState.foundation_grants_won.append(grant_id)
		var award: float = float(grant["ask"])
		GameState.add_personal_cash(award, "Foundation Grant: %s (non-dilutive)" % grant["name"])
		GameState.adjust_score("community_impact", 5.0)
		GameState.add_knowledge("financial_management", 8.0)
		EventBus.toast_requested.emit("Foundation Grant Won!", "+$%.0f non-dilutive awarded (Ask×Prob $%.0f)!" % [award, expected_val], "cash")
		return {"ok": true, "won": true, "award": award, "prob": prob, "expected": expected_val}
	EventBus.toast_requested.emit("Grant Deferred", "Foundation requested more traction (%.0f%% odds). Boost PMF or Pitch score & reapply!" % (prob * 100.0), "warning")
	return {"ok": true, "won": false, "prob": prob, "expected": expected_val}


func toggle_vehicle_mission(vehicle_class: String) -> Dictionary:
	if not GameState.vehicle_mission.is_empty():
		GameState.vehicle_mission.clear()
		EventBus.vehicle_mission_updated.emit({})
		EventBus.toast_requested.emit("Gig Cancelled", "Vehicle side-mission ended.", "info")
		return {"ok": true, "active": false}
	var is_freight: bool = vehicle_class in ["van", "truck", "hauler"]
	var mode_name: String = "Express Freight Run" if is_freight else "Founder Ride-Share Fare"
	var dists: Array = DataManager.districts
	if dists.is_empty():
		return {"ok": false}
	var pick_idx: int = (GameState.vehicle_streak + GameState.day) % dists.size()
	var dest: Dictionary = dists[pick_idx]
	var c_arr: Array = dest.get("center", [0.0, 0.0, 0.0])
	var payout: float = snappedf((55.0 if is_freight else 38.0) * (1.0 + 0.25 * float(mini(6, GameState.vehicle_streak))), 0.01)
	GameState.vehicle_mission = {
		"mode": mode_name,
		"dest_id": dest.get("id", ""),
		"dest_name": dest.get("name", "District"),
		"target_pos": [float(c_arr[0]) + 8.0, 0.0, float(c_arr[2]) + 14.0],
		"time_left": 70.0,
		"payout": payout,
	}
	EventBus.vehicle_mission_updated.emit(GameState.vehicle_mission)
	EventBus.toast_requested.emit(mode_name + " Started!", "Drive to %s in 70s for $%.0f (Streak x%d)!" % [dest.get("name", ""), payout, GameState.vehicle_streak + 1], "info")
	return {"ok": true, "active": true, "mission": GameState.vehicle_mission}


func complete_vehicle_mission() -> Dictionary:
	if GameState.vehicle_mission.is_empty():
		return {"ok": false}
	var vm: Dictionary = GameState.vehicle_mission.duplicate(true)
	var payout: float = float(vm.get("payout", 40.0))
	GameState.vehicle_streak += 1
	GameState.vehicle_mission.clear()
	GameState.add_personal_cash(payout, "%s (Streak %d)" % [vm.get("mode", "Gig"), GameState.vehicle_streak])
	GameState.adjust_score("reputation", 1.5)
	EventBus.vehicle_mission_updated.emit({})
	EventBus.toast_requested.emit("Fare Complete! +$%.0f" % payout, "Streak %d! Press [G] for next fare or chain bonus!" % GameState.vehicle_streak, "cash")
	return {"ok": true, "payout": payout, "streak": GameState.vehicle_streak}


func start_payphone_contract(phone_id: String) -> Dictionary:
	if not GameState.payphone_contract.is_empty():
		EventBus.toast_requested.emit("Payphone Contract Active", "Finish your current contract at %s first!" % GameState.payphone_contract.get("dest_name", ""), "info")
		return {"ok": false}
	var contracts: Array = [
		{"title": "Midnight Market Sample Drop", "dest_id": "meridian_plaza", "dest_name": "Meridian Plaza", "pos": [18.0, 0.0, 12.0], "payout": 145.0},
		{"title": "Polytech Hackathon Pitch Brief", "dest_id": "polytech_campus", "dest_name": "Polytech Campus", "pos": [-66.0, 0.0, 12.0], "payout": 165.0},
		{"title": "Port Customs Priority Rush", "dest_id": "port_aurelia", "dest_name": "Port Aurelia", "pos": [12.0, 0.0, 146.0], "payout": 190.0},
	]
	var idx: int = abs(phone_id.hash() + GameState.day) % contracts.size()
	var c: Dictionary = contracts[idx].duplicate(true)
	c["time_left"] = 85.0
	GameState.payphone_contract = c
	EventBus.vehicle_mission_updated.emit(c)
	EventBus.toast_requested.emit("Payphone Contract: " + c["title"], "Reach %s within 85s for $%.0f!" % [c["dest_name"], float(c["payout"])], "info")
	return {"ok": true, "contract": c}


func complete_payphone_contract() -> Dictionary:
	if GameState.payphone_contract.is_empty():
		return {"ok": false}
	var c: Dictionary = GameState.payphone_contract.duplicate(true)
	var payout: float = float(c.get("payout", 150.0))
	GameState.payphone_contract.clear()
	GameState.add_personal_cash(payout, "Payphone Street Contract: %s" % c.get("title", ""))
	GameState.add_knowledge("marketing_sales", 5.0)
	EventBus.vehicle_mission_updated.emit({})
	EventBus.toast_requested.emit("Contract Fulfilled! +$%.0f" % payout, str(c.get("title", "")), "cash")
	return {"ok": true, "payout": payout}


func collect_briefcase(case_id: String) -> Dictionary:
	if GameState.briefcases_collected.has(case_id):
		return {"ok": false}
	GameState.briefcases_collected[case_id] = true
	var cnt: int = GameState.briefcases_collected.size()
	GameState.add_personal_cash(150.0, "Golden Briefcase #%d found" % cnt)
	EventBus.briefcase_collected.emit(cnt, 12)
	var perk_msg: String = "+$150 cash!"
	if cnt % 3 == 0:
		GameState.adjust_score("reputation", 6.0)
		GameState.add_personal_cash(200.0, "Safehouse Briefcase Milestone (%d/12)" % cnt)
		perk_msg = "Milestone %d/12! +$350 total & +6 Reputation!" % cnt
	EventBus.toast_requested.emit("Golden Briefcase (%d/12)" % cnt, perk_msg, "milestone")
	return {"ok": true, "count": cnt}


func record_stunt_jump(jump_id: String) -> Dictionary:
	var first_time: bool = not GameState.stunt_jumps_completed.has(jump_id)
	GameState.stunt_jumps_completed[jump_id] = true
	var bonus: float = 120.0 if first_time else 35.0
	GameState.add_personal_cash(bonus, "Unique Stunt Jump (%s)" % jump_id)
	EventBus.stunt_jump_landed.emit(GameState.stunt_jumps_completed.size(), bonus)
	EventBus.toast_requested.emit(
		"INSANE STUNT BONUS! +$%.0f" % bonus,
		"Unique Stunt Jumps: %d / 6" % GameState.stunt_jumps_completed.size(),
		"milestone"
	)
	return {"ok": true, "count": GameState.stunt_jumps_completed.size(), "bonus": bonus}


func deliver_import_export_vehicle(v_class: String) -> Dictionary:
	if v_class in GameState.import_export_completed:
		return {"ok": false, "error": "Already exported a %s today! Try another vehicle class." % v_class}
	var payouts: Dictionary = {"car": 360.0, "van": 420.0, "truck": 520.0, "hauler": 650.0, "scooter": 180.0}
	var amt: float = float(payouts.get(v_class, 300.0))
	GameState.import_export_completed.append(v_class)
	GameState.add_personal_cash(amt, "Port Aurelia Import/Export (%s)" % v_class)
	GameState.adjust_score("business_resilience", 4.0)
	EventBus.toast_requested.emit("Import/Export Delivered! +$%.0f" % amt, "Delivered %s to Port Aurelia Dock (%d/5 classes)." % [v_class.capitalize(), GameState.import_export_completed.size()], "cash")
	return {"ok": true, "payout": amt}

