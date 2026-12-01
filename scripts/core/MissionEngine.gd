extends Node
## Evaluates the 10-chapter storyline progression and transitions smoothly
## into Continuing Free-Play Mode upon completing Chapter 10.


func evaluate_progress() -> Dictionary:
	var ch_num: int = GameState.current_chapter
	var ch: Dictionary = DataManager.get_chapter(ch_num)
	if ch.is_empty():
		return {"chapter": ch_num, "objectives": [], "all_complete": false}

	var obj_results: Array = []
	var all_complete: bool = true
	for obj in ch.get("objectives", []):
		var met: bool = _is_objective_met(obj)
		if not met:
			all_complete = false
		obj_results.append({
			"id": obj.get("id", ""),
			"text": obj.get("text", ""),
			"met": met,
		})

	if all_complete and not GameState.campaign_completed:
		_complete_current_chapter(ch)

	return {
		"chapter": ch_num,
		"title": ch.get("title", ""),
		"subtitle": ch.get("subtitle", ""),
		"briefing": ch.get("briefing", ""),
		"objectives": obj_results,
		"all_complete": all_complete,
	}


func _complete_current_chapter(ch: Dictionary) -> void:
	var reward_cash: float = float(ch.get("reward_cash", 0.0))
	var reward_rep: float = float(ch.get("reward_reputation", 5.0))
	var reward_know: Dictionary = ch.get("reward_knowledge", {})

	if reward_cash > 0.0:
		GameState.add_personal_cash(reward_cash, "Milestone reward: %s" % ch.get("title", ""))
	GameState.adjust_score("reputation", reward_rep)
	for domain in reward_know.keys():
		GameState.add_knowledge(domain, float(reward_know[domain]))

	EventBus.chapter_completed.emit(ch)
	EventBus.toast_requested.emit(
		"Chapter %d Complete!" % int(ch.get("chapter", 1)),
		"%s (+$%.0f)" % [ch.get("title", ""), reward_cash],
		"milestone"
	)

	if GameState.current_chapter >= 10:
		GameState.campaign_completed = true
		GameState.free_play_mode = true
		EventBus.campaign_completed.emit(GameState.scorecard.duplicate(true))
		EventBus.toast_requested.emit(
			"Campaign Complete — Free-Play Unlocked!",
			"You built a sustainable Runway City enterprise. Continue expanding in Free-Play Mode!",
			"milestone"
		)
	else:
		GameState.current_chapter += 1
		EventBus.mission_updated.emit(GameState.current_chapter)


func _is_objective_met(obj: Dictionary) -> bool:
	var o_type: String = str(obj.get("type", ""))
	var target: String = str(obj.get("target", ""))
	var req: float = float(obj.get("required", 1.0))

	match o_type:
		"district_visited":
			return bool(GameState.visited_districts.get(target, false))
		"interviews_completed":
			return GameState.interviews_completed >= int(req)
		"cash_min":
			return GameState.personal_cash >= req
		"strategy_cards_min":
			return GameState.strategy_cards.size() >= int(req)
		"flag_set":
			return GameState.has_flag(target)
		"businesses_min":
			return BusinessEngine.businesses.size() >= int(req)
		"total_revenue_min":
			return GameState.total_cumulative_revenue >= req
		"positive_margin_business":
			for b in BusinessEngine.businesses:
				var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(b)
				var inv: Dictionary = b.get("inventory", {})
				var stock: int = int(inv.get(b.get("good_id", ""), 0))
				if float(snap.get("margin_pct", 0.0)) >= 20.0 and stock > 0:
					return true
			return false
		"satisfaction_min":
			return float(GameState.scorecard.get("customer_satisfaction", 0.0)) >= req
		"net_worth_min":
			return GameState.compute_net_worth(BusinessEngine.businesses) >= req
		"employees_min":
			return BusinessEngine.get_total_employees() >= int(req)
		"employee_welfare_min":
			return float(GameState.scorecard.get("employee_welfare", 0.0)) >= req
		"lever_and_multiplier_active":
			for b in BusinessEngine.businesses:
				if not b.get("levers", []).is_empty() and not b.get("multipliers", []).is_empty():
					return true
			return false
		"ltv_cac_min":
			for b in BusinessEngine.businesses:
				var snap: Dictionary = BusinessEngine.get_unit_economics_snapshot(b)
				if float(snap.get("ltv_cac_ratio", 0.0)) >= req:
					return true
			return false
		"resilience_min":
			return float(GameState.scorecard.get("business_resilience", 0.0)) >= req
		"day_min":
			return GameState.day >= int(req)
		"experiments_completed_min":
			return GameState.experiments_completed >= int(req)
		"pmf_min":
			for b in BusinessEngine.businesses:
				if float(b.get("pmf_score", 0.0)) >= req:
					return true
			return false
		"distinct_districts_min":
			return BusinessEngine.get_distinct_districts_count() >= int(req)
		"sustainability_and_community_min":
			return (
				float(GameState.scorecard.get("sustainability", 0.0)) >= req
				and float(GameState.scorecard.get("community_impact", 0.0)) >= req
			)
		"avg_knowledge_min":
			return GameState.get_average_knowledge() >= req
		"legacy_threshold":
			return (
				GameState.compute_net_worth(BusinessEngine.businesses) >= req
				and float(GameState.scorecard.get("reputation", 0.0)) >= 70.0
			)
	return false
