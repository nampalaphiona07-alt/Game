extends Node
## Configurable Business Reasoning Engine (Section 11).
## Converts researched entrepreneurship principles into contextual economic rules,
## delayed consequences, multi-strategy viability checks, and reflective diagnostics.

var delayed_effects: Array = []
var triggered_rule_cooldowns: Dictionary = {}


func reset() -> void:
	delayed_effects.clear()
	triggered_rule_cooldowns.clear()


func evaluate_business_context(biz: Dictionary, market_entry: Dictionary, current_day: int) -> Dictionary:
	var demand_mult: float = 1.0
	var cost_mult: float = 1.0
	var marketing_mult: float = 1.0
	var quality_delta: float = 0.0
	var satisfaction_delta: float = 0.0
	var triggered_reports: Array = []

	var good_id: String = biz.get("good_id", "")
	var good: Dictionary = DataManager.get_good(good_id)
	var good_name: String = good.get("name", good_id)
	var dist_name: String = DataManager.get_district(biz.get("district_id", "")).get("name", biz.get("district_id", ""))
	var pain_id: String = good.get("pain_addressed", "")

	var has_discovery: bool = GameState.good_discovery_count >= 2 or GameState.discovered_pains.has(pain_id)
	var is_mvp: bool = bool(biz.get("is_mvp", false))

	# 1. Customer Discovery Rule
	if not has_discovery and not is_mvp:
		demand_mult *= 0.48
		satisfaction_delta -= 6.0
		_maybe_trigger_rule("RULE_NO_DISCOVERY_DEMAND_PENALTY", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
			"good_name": good_name,
			"district_name": dist_name,
			"conversion_pct": "18",
		}, triggered_reports)
	elif has_discovery:
		demand_mult *= 1.24
		satisfaction_delta += 3.0
		_maybe_trigger_rule("RULE_DISCOVERY_VALIDATED_BOOST", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
			"conversion_pct": "48",
		}, triggered_reports)

	# 2. Gain-to-Pain & Switching Inertia Rule
	var market_price: float = float(market_entry.get("market_price", 20.0))
	var utility: Dictionary = Economy.calculate_npc_purchase_utility(
		float(biz.get("price", market_price)),
		float(biz.get("quality", 55.0)),
		GameState.reputation,
		float(biz.get("convenience", 0.65)),
		market_price,
		0.6,
		0.25 if has_discovery else 0.0
	)
	var gtp: float = float(utility.get("gain_to_pain", 1.0))
	if gtp < 0.72:
		demand_mult *= 0.65
		_maybe_trigger_rule("RULE_WEAK_VALUE_PROP_INERTIA", biz, current_day, {
			"good_name": good_name,
			"price": str(snappedf(float(biz.get("price", 0.0)), 0.01)),
			"quality": str(int(biz.get("quality", 50))),
			"gain_pain_ratio": str(gtp),
		}, triggered_reports)

	# 3. Minimum Viable Segment (Beachhead Focus) vs Unfocused
	var target_segments: Array = biz.get("target_segments", [])
	if target_segments.size() >= 1 and target_segments.size() <= 2:
		marketing_mult *= 1.38
		_maybe_trigger_rule("RULE_BEACHHEAD_FOCUS_EFFICIENCY", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
		}, triggered_reports)
	elif target_segments.size() >= 4:
		marketing_mult *= 0.72

	# 4. Competitive Strategy: Price War vs Differentiation / Cost Leadership
	var rival_price: float = float(market_entry.get("rival_price", market_price))
	var levers: Array = biz.get("levers", [])
	var multipliers: Array = biz.get("multipliers", [])
	var has_cost_leadership: bool = "bulk_sourcing" in levers or "cloud_automation" in levers
	var has_differentiation: bool = float(biz.get("quality", 55.0)) >= 72.0 or float(biz.get("core_level", 1)) >= 2
	if current_day >= 5 and float(biz.get("price", market_price)) < rival_price * 0.82 and not has_cost_leadership:
		_maybe_trigger_rule("RULE_COMMODITY_PRICE_WAR_EROSION", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
		}, triggered_reports)
	elif current_day >= 5 and has_differentiation:
		demand_mult *= 1.15

	# 5. CORE + Lever + Multiplier Synergy (Multiple viable configs)
	if not levers.is_empty() and not multipliers.is_empty():
		demand_mult *= 1.20
		cost_mult *= 0.84
		_maybe_trigger_rule("RULE_CORE_LEVER_SYNERGY", biz, current_day, {}, triggered_reports)

	# 6. Unit Economics & Premature Scaling
	var ltv: float = float(biz.get("ltv", 40.0))
	var cac: float = float(biz.get("cac", 10.0))
	var mkt_spend: float = float(biz.get("daily_marketing", 0.0))
	var pmf_score: float = float(biz.get("pmf_score", 45.0))
	if mkt_spend > 35.0 and pmf_score < 50.0:
		cost_mult *= 1.25
		_schedule_delayed_rule("RULE_PREMATURE_SCALING_PENALTY", biz, current_day + 2, {
			"runway_days": str(int(maxf(1.0, float(biz.get("cash", 100.0)) / maxf(10.0, float(biz.get("daily_overhead", 30.0)))))),
		})
	if mkt_spend > 5.0 and cac > 0.0 and ltv < cac:
		_maybe_trigger_rule("RULE_NEGATIVE_UNIT_ECONOMICS_DRAIN", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
			"cac": str(snappedf(cac, 0.01)),
			"ltv": str(snappedf(ltv, 0.01)),
		}, triggered_reports)

	# 7. Team Morale & Welfare Delayed Quality Drift
	var employees: Array = biz.get("employees", [])
	if not employees.is_empty():
		var avg_morale: float = 0.0
		for emp in employees:
			avg_morale += float(emp.get("morale", 70.0))
		avg_morale /= float(employees.size())
		if avg_morale < 48.0:
			quality_delta -= 8.0
			_schedule_delayed_rule("RULE_LOW_MORALE_QUALITY_DROP", biz, current_day + 1, {})

	# 8. Sustainability & Community Feedback
	if float(GameState.scorecard.get("sustainability", 55.0)) < 35.0:
		_schedule_delayed_rule("RULE_EXTRACTIVE_BACKLASH", biz, current_day + 2, {})

	# 9. Vanity Remodel Before Validation (Harvard i-lab First-Time Founder Mistakes)
	if bool(biz.get("vanity_remodel_bought", false)) and not has_discovery and pmf_score < 55.0:
		_maybe_trigger_rule("RULE_VANITY_OVER_VALIDATION", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
		}, triggered_reports)

	# 10. B2B User vs Economic Buyer Alignment
	var segs_b2b: Array = biz.get("target_segments", [])
	var is_b2b: bool = "small_businesses" in segs_b2b or "industrial_buyers" in segs_b2b
	if is_b2b and (float(biz.get("quality", 55.0)) < 60.0 or float(biz.get("price", market_price)) > market_price * 1.35):
		demand_mult *= 0.80
		_maybe_trigger_rule("RULE_USER_BUYER_MISMATCH", biz, current_day, {
			"good_name": good_name,
		}, triggered_reports)

	# 11. Street Billboard Awareness & Concierge Learning Boost
	var dist_id: String = str(biz.get("district_id", ""))
	if int(GameState.rented_billboards.get(dist_id, 0)) >= current_day:
		marketing_mult *= 1.30
		demand_mult *= 1.15
	if GameState.concierge_deliveries_completed >= 1:
		demand_mult *= 1.10

	# 12. Co-Founder Equity Alignment (Harvard i-lab Team Dynamics)
	var cofounder: Dictionary = biz.get("cofounder", {})
	if not cofounder.is_empty():
		var eq_pct: float = float(cofounder.get("equity_pct", 50.0))
		if eq_pct < 25.0:
			quality_delta -= 6.0
			_maybe_trigger_rule("RULE_LOPSIDED_COFOUNDER", biz, current_day, {
				"equity_pct": str(int(eq_pct)),
				"business_name": biz.get("name", "Venture"),
			}, triggered_reports)
		else:
			demand_mult *= 1.12
			quality_delta += 4.0

	# 13. Symbolic Pilot Fee vs Free Pilot Trap (Harvard i-lab Sales)
	if str(biz.get("pilot_mode", "")) == "free":
		demand_mult *= 0.88
		_maybe_trigger_rule("RULE_FREE_PILOT_TRAP", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
		}, triggered_reports)
	elif str(biz.get("pilot_mode", "")) == "symbolic":
		demand_mult *= 1.14
		satisfaction_delta += 3.0

	# 14. Narrow 'Hell Yes' Beachhead Focus (Harvard i-lab Find PMF)
	var beachhead_focus: String = str(biz.get("beachhead_focus", ""))
	if not beachhead_focus.is_empty() and beachhead_focus != "everyone":
		marketing_mult *= 1.25
		demand_mult *= 1.12
	elif beachhead_focus == "everyone" and pmf_score < 60.0:
		demand_mult *= 0.85
		_maybe_trigger_rule("RULE_BROAD_BEACHHEAD", biz, current_day, {
			"business_name": biz.get("name", "Venture"),
		}, triggered_reports)

	return {
		"demand_multiplier": snappedf(clampf(demand_mult, 0.25, 2.5), 0.01),
		"cost_multiplier": snappedf(clampf(cost_mult, 0.65, 1.75), 0.01),
		"marketing_efficiency": snappedf(clampf(marketing_mult, 0.5, 2.0), 0.01),
		"quality_delta": quality_delta,
		"satisfaction_delta": satisfaction_delta,
		"gain_to_pain": gtp,
		"triggered_reports": triggered_reports,
	}


func process_delayed_consequences(current_day: int) -> Array:
	var due_reports: Array = []
	var remaining: Array = []
	for item in delayed_effects:
		if int(item.get("trigger_day", 999999)) <= current_day:
			var rule_id: String = str(item.get("rule_id", ""))
			var report: Dictionary = _build_report(rule_id, current_day, item.get("vars", {}))
			if not report.is_empty():
				due_reports.append(report)
				GameState.record_decision_report(report)
				if rule_id == "RULE_EXTRACTIVE_BACKLASH":
					GameState.adjust_score("reputation", -8.0)
		else:
			remaining.append(item)
	delayed_effects = remaining
	return due_reports


func _schedule_delayed_rule(rule_id: String, biz: Dictionary, trigger_day: int, vars_map: Dictionary) -> void:
	var key: String = "%s::%s" % [rule_id, biz.get("id", "")]
	if int(triggered_rule_cooldowns.get(key, -99)) >= trigger_day - 4:
		return
	triggered_rule_cooldowns[key] = trigger_day
	delayed_effects.append({
		"rule_id": rule_id,
		"business_id": biz.get("id", ""),
		"trigger_day": trigger_day,
		"vars": vars_map,
	})


func _maybe_trigger_rule(rule_id: String, biz: Dictionary, current_day: int, vars_map: Dictionary, out_reports: Array) -> void:
	var key: String = "%s::%s" % [rule_id, biz.get("id", "")]
	if int(triggered_rule_cooldowns.get(key, -99)) >= current_day - 4:
		return
	triggered_rule_cooldowns[key] = current_day
	var report: Dictionary = _build_report(rule_id, current_day, vars_map)
	if not report.is_empty():
		out_reports.append(report)
		GameState.record_decision_report(report)


func _build_report(rule_id: String, current_day: int, vars_map: Dictionary) -> Dictionary:
	var rule: Dictionary = DataManager.rules_by_id.get(rule_id, {})
	if rule.is_empty():
		return {}
	var attempted: String = str(rule.get("attempted_template", ""))
	var outcome: String = str(rule.get("outcome_template", ""))
	for k in vars_map.keys():
		var placeholder: String = "{" + str(k) + "}"
		attempted = attempted.replace(placeholder, str(vars_map[k]))
		outcome = outcome.replace(placeholder, str(vars_map[k]))
	return {
		"day": current_day,
		"rule_id": rule_id,
		"principle_id": rule.get("principle_id", ""),
		"title": rule.get("title", "Business Diagnostic"),
		"attempted": attempted,
		"outcome": outcome,
		"factors": rule.get("factors", []).duplicate(),
		"relevant_principle": rule.get("relevant_principle", ""),
		"alternatives": rule.get("alternatives", []).duplicate(),
	}


func trigger_spoilage_rule(biz: Dictionary, good_name: String, spoiled_units: int, current_day: int) -> void:
	var reports: Array = []
	_maybe_trigger_rule("RULE_PERISHABLE_SPOILAGE", biz, current_day, {
		"good_name": good_name,
		"business_name": biz.get("name", "Venture"),
		"spoiled_units": str(spoiled_units),
	}, reports)


func serialize() -> Dictionary:
	return {
		"delayed_effects": delayed_effects.duplicate(true),
		"triggered_rule_cooldowns": triggered_rule_cooldowns.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	delayed_effects = data.get("delayed_effects", []).duplicate(true)
	triggered_rule_cooldowns = data.get("triggered_rule_cooldowns", {}).duplicate(true)
