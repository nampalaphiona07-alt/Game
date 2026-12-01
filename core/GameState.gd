extends Node
## Authoritative game state for Runway City — player stats, finances,
## multi-dimensional success scorecard, inventory, strategy board, and settings.

const STARTING_CASH: float = 1200.0
const DAILY_LIVING_COST: float = 18.0

var player_name: String = "Alex Mercer"
var player_background: String = "Balanced"
var appearance: Dictionary = {
	"jacket_color": [0.16, 0.48, 0.78],
	"accent_color": [0.95, 0.72, 0.24],
	"skin_color": [0.85, 0.68, 0.54],
	"hair_color": [0.18, 0.14, 0.12],
}

var personal_cash: float = STARTING_CASH
var bank_debt: float = 0.0
var equity_sold_pct: float = 0.0
var inventory: Dictionary = {}
var vehicle_cargo: Dictionary = {}
var owned_vehicles: Array = ["scooter_starter"]
var active_vehicle_id: String = ""
var active_vehicle_type: String = "scooter_starter"
var radio_station: int = 0  # 0 = City Ambient, 1 = Synth Coast FM, 2 = Founder Talk Radio
var rented_billboards: Dictionary = {}
var scouted_competitors: Dictionary = {}
var concierge_deliveries_completed: int = 0
var active_delivery: Dictionary = {}
var selected_plot_id: String = ""
var foundation_grants_won: Array = []
var pitch_best_score: float = 0.0
var negotiations_won: Dictionary = {}
var chronicle_headline: String = "RUNWAY CHRONICLE: Welcome to Runway City — talk to 3 locals before building!"
var heat_level: int = 0  # 0-5 City Compliance Heat Stars
var heat_decay_timer: float = 0.0
var briefcases_collected: Dictionary = {}
var stunt_jumps_completed: Dictionary = {}
var vehicle_mission: Dictionary = {}
var vehicle_streak: int = 0
var payphone_contract: Dictionary = {}
var import_export_completed: Array = []

var player_position: Vector3 = Vector3(-70.0, 1.0, -64.0)
var current_district_id: String = "oakwood_commons"
var visited_districts: Dictionary = {"oakwood_commons": true}

var day: int = 1
var time_of_day: float = 9.0
var season: String = "spring"
var seconds_per_game_hour: float = 8.0
var _hour_accumulator: float = 0.0

var reputation: float = 35.0
var communication_skill: float = 25.0
var management_skill: float = 20.0

var scorecard: Dictionary = {
	"customer_satisfaction": 50.0,
	"business_resilience": 50.0,
	"knowledge": 15.0,
	"innovation": 20.0,
	"reputation": 35.0,
	"employee_welfare": 65.0,
	"sustainability": 55.0,
	"community_impact": 45.0,
}

var knowledge_mastery: Dictionary = {
	"fundamentals": 10.0,
	"value_proposition": 5.0,
	"business_models": 5.0,
	"market_research": 5.0,
	"financial_management": 10.0,
	"marketing_sales": 5.0,
	"operations": 5.0,
	"leadership": 5.0,
	"advanced_entrepreneurship": 0.0,
}

var interviews_completed: int = 0
var good_discovery_count: int = 0
var biased_discovery_count: int = 0
var discovered_pains: Dictionary = {}
var interviewed_npcs: Dictionary = {}

var strategy_cards: Array = []
var strategy_links: Array = []
var experiments_completed: int = 0

var flags: Dictionary = {}
var current_chapter: int = 1
var campaign_completed: bool = false
var free_play_mode: bool = false

var total_cumulative_revenue: float = 0.0
var decision_history: Array = []
var ledger: Array = []

var settings: Dictionary = {
	"graphics_quality": "medium",
	"weather_enabled": true,
	"subtitles_enabled": true,
	"font_scale": 1.0,
	"music_volume": 0.45,
	"sfx_volume": 0.70,
	"muted": false,
	"npc_budget": 24,
}


func reset_new_game(p_name: String = "Alex Mercer", background: String = "Balanced", custom_appearance: Dictionary = {}) -> void:
	player_name = p_name if not p_name.strip_edges().is_empty() else "Alex Mercer"
	player_background = background
	if not custom_appearance.is_empty():
		appearance = custom_appearance.duplicate(true)

	personal_cash = STARTING_CASH
	bank_debt = 0.0
	equity_sold_pct = 0.0
	inventory.clear()
	vehicle_cargo.clear()
	owned_vehicles = ["scooter_starter"]
	active_vehicle_id = ""
	active_vehicle_type = "scooter_starter"
	radio_station = 0
	rented_billboards.clear()
	scouted_competitors.clear()
	concierge_deliveries_completed = 0
	active_delivery.clear()
	selected_plot_id = ""
	foundation_grants_won.clear()
	pitch_best_score = 0.0
	negotiations_won.clear()
	chronicle_headline = "RUNWAY CHRONICLE: Spring opens across Runway City — Oakwood & Harborfront foot traffic steady."
	heat_level = 0
	heat_decay_timer = 0.0
	briefcases_collected.clear()
	stunt_jumps_completed.clear()
	vehicle_mission.clear()
	vehicle_streak = 0
	payphone_contract.clear()
	import_export_completed.clear()
	player_position = Vector3(-70.0, 1.0, -64.0)
	current_district_id = "oakwood_commons"
	visited_districts = {"oakwood_commons": true}

	day = 1
	time_of_day = 9.0
	season = "spring"
	_hour_accumulator = 0.0

	reputation = 35.0
	communication_skill = 25.0
	management_skill = 20.0
	if background == "Connector":
		communication_skill = 40.0
		reputation = 42.0
	elif background == "Analyst":
		knowledge_mastery["financial_management"] = 25.0
		knowledge_mastery["market_research"] = 20.0
	elif background == "Maker":
		scorecard["innovation"] = 35.0
		personal_cash = 1350.0

	scorecard = {
		"customer_satisfaction": 50.0,
		"business_resilience": 50.0,
		"knowledge": get_average_knowledge(),
		"innovation": scorecard.get("innovation", 20.0),
		"reputation": reputation,
		"employee_welfare": 65.0,
		"sustainability": 55.0,
		"community_impact": 45.0,
	}

	for k in knowledge_mastery.keys():
		if background != "Analyst" or (k != "financial_management" and k != "market_research"):
			knowledge_mastery[k] = 10.0 if k in ["fundamentals", "financial_management"] else 5.0
	knowledge_mastery["advanced_entrepreneurship"] = 0.0

	interviews_completed = 0
	good_discovery_count = 0
	biased_discovery_count = 0
	discovered_pains.clear()
	interviewed_npcs.clear()

	strategy_cards = [
		{
			"id": "card_welcome_problem",
			"type": "problem",
			"title": "Starter Observation",
			"body": "Talk to 3 locals in Oakwood or Harborfront to uncover urgent unmet pains.",
			"segment": "households",
			"x": 40.0,
			"y": 40.0,
		}
	]
	strategy_links.clear()
	experiments_completed = 0
	flags.clear()
	current_chapter = 1
	campaign_completed = false
	free_play_mode = false
	total_cumulative_revenue = 0.0
	decision_history.clear()
	ledger.clear()
	record_ledger("initial_savings", personal_cash, "Initial personal savings upon arriving in Runway City")


func add_personal_cash(amount: float, reason: String = "") -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return
	personal_cash = snappedf(personal_cash + amount, 0.01)
	if not reason.is_empty():
		record_ledger("income", amount, reason)


func spend_personal_cash(amount: float, reason: String = "") -> bool:
	if is_nan(amount) or is_inf(amount) or amount < 0.0:
		return false
	if amount == 0.0:
		return true
	if personal_cash + 0.001 < amount:
		return false
	personal_cash = maxf(0.0, snappedf(personal_cash - amount, 0.01))
	if not reason.is_empty():
		record_ledger("expense", -amount, reason)
	return true


func add_inventory(good_id: String, qty: int) -> void:
	if qty <= 0 or good_id.is_empty():
		return
	inventory[good_id] = int(inventory.get(good_id, 0)) + qty


func remove_inventory(good_id: String, qty: int) -> bool:
	if qty <= 0:
		return qty == 0
	var current: int = int(inventory.get(good_id, 0))
	if current < qty:
		return false
	var remaining: int = current - qty
	if remaining == 0:
		inventory.erase(good_id)
	else:
		inventory[good_id] = remaining
	return true


func get_inventory_qty(good_id: String) -> int:
	return int(inventory.get(good_id, 0))


func get_cargo_total() -> int:
	var total: int = 0
	for q in vehicle_cargo.values():
		total += int(q)
	return total


func get_vehicle_cargo_capacity() -> int:
	var vcfg: Dictionary = DataManager.vehicles_by_id.get(active_vehicle_type, {})
	return int(vcfg.get("cargo_capacity", 6))


func add_vehicle_cargo(good_id: String, qty: int) -> int:
	if qty <= 0 or good_id.is_empty():
		return 0
	var room: int = maxi(0, get_vehicle_cargo_capacity() - get_cargo_total())
	var loaded: int = mini(qty, room)
	if loaded > 0:
		vehicle_cargo[good_id] = int(vehicle_cargo.get(good_id, 0)) + loaded
	return loaded


func remove_vehicle_cargo(good_id: String, qty: int) -> int:
	if qty <= 0 or good_id.is_empty():
		return 0
	var cur: int = int(vehicle_cargo.get(good_id, 0))
	var taken: int = mini(qty, cur)
	var rem: int = cur - taken
	if rem <= 0:
		vehicle_cargo.erase(good_id)
	else:
		vehicle_cargo[good_id] = rem
	return taken


func has_cold_chain_vehicle() -> bool:
	var vcfg: Dictionary = DataManager.vehicles_by_id.get(active_vehicle_type, {})
	return bool(vcfg.get("cold_chain", false))


func add_heat(stars: int = 1, reason: String = "") -> void:
	var old_h: int = heat_level
	heat_level = clampi(heat_level + stars, 0, 5)
	heat_decay_timer = 22.0
	if heat_level != old_h:
		EventBus.heat_changed.emit(heat_level)
		if not reason.is_empty():
			EventBus.toast_requested.emit("Compliance Heat %d★!" % heat_level, reason, "alert")


func reduce_heat(stars: int = 1) -> void:
	var old_h: int = heat_level
	heat_level = clampi(heat_level - stars, 0, 5)
	if heat_level != old_h:
		EventBus.heat_changed.emit(heat_level)


func clear_heat() -> void:
	if heat_level > 0:
		heat_level = 0
		heat_decay_timer = 0.0
		EventBus.heat_changed.emit(0)


func mark_district_visited(district_id: String) -> void:
	if district_id.is_empty():
		return
	current_district_id = district_id
	visited_districts[district_id] = true


func set_flag(flag_name: String, val: bool = true) -> void:
	flags[flag_name] = val


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func add_knowledge(domain: String, amount: float) -> void:
	if not knowledge_mastery.has(domain):
		knowledge_mastery[domain] = 0.0
	knowledge_mastery[domain] = clampf(float(knowledge_mastery[domain]) + amount, 0.0, 100.0)
	scorecard["knowledge"] = get_average_knowledge()


func get_average_knowledge() -> float:
	if knowledge_mastery.is_empty():
		return 0.0
	var total: float = 0.0
	for v in knowledge_mastery.values():
		total += float(v)
	return snappedf(total / float(knowledge_mastery.size()), 0.1)


func adjust_score(metric: String, delta: float) -> void:
	if not scorecard.has(metric):
		return
	scorecard[metric] = clampf(float(scorecard[metric]) + delta, 0.0, 100.0)
	if metric == "reputation":
		reputation = float(scorecard["reputation"])


func record_ledger(entry_type: String, amount: float, note: String) -> void:
	ledger.append({
		"day": day,
		"type": entry_type,
		"amount": snappedf(amount, 0.01),
		"note": note,
	})
	if ledger.size() > 250:
		ledger.pop_front()


func record_decision_report(report: Dictionary) -> void:
	decision_history.append(report)
	if decision_history.size() > 100:
		decision_history.pop_front()
	EventBus.reflection_report_ready.emit(report)


func compute_net_worth(businesses: Array) -> float:
	var biz_equity: float = 0.0
	for b in businesses:
		biz_equity += float(b.get("cash", 0.0)) + float(b.get("asset_value", 0.0))
		var stock: Dictionary = b.get("inventory", {})
		for good_id in stock.keys():
			var good: Dictionary = DataManager.get_good(good_id)
			biz_equity += float(stock[good_id]) * float(good.get("base_cost", 10.0))
	for good_id in inventory.keys():
		var good: Dictionary = DataManager.get_good(good_id)
		biz_equity += float(inventory[good_id]) * float(good.get("base_cost", 10.0))
	return snappedf(personal_cash + biz_equity - bank_debt, 0.01)


func get_season_for_day(d: int) -> String:
	var seasons: Array = ["spring", "summer", "autumn", "winter"]
	var idx: int = int(floor(float(max(1, d) - 1) / 10.0)) % 4
	return seasons[idx]


func serialize() -> Dictionary:
	return {
		"player_name": player_name,
		"player_background": player_background,
		"appearance": appearance.duplicate(true),
		"personal_cash": personal_cash,
		"bank_debt": bank_debt,
		"equity_sold_pct": equity_sold_pct,
		"inventory": inventory.duplicate(true),
		"vehicle_cargo": vehicle_cargo.duplicate(true),
		"owned_vehicles": owned_vehicles.duplicate(),
		"active_vehicle_id": active_vehicle_id,
		"active_vehicle_type": active_vehicle_type,
		"radio_station": radio_station,
		"rented_billboards": rented_billboards.duplicate(true),
		"scouted_competitors": scouted_competitors.duplicate(true),
		"concierge_deliveries_completed": concierge_deliveries_completed,
		"active_delivery": active_delivery.duplicate(true),
		"foundation_grants_won": foundation_grants_won.duplicate(),
		"pitch_best_score": pitch_best_score,
		"negotiations_won": negotiations_won.duplicate(true),
		"chronicle_headline": chronicle_headline,
		"heat_level": heat_level,
		"briefcases_collected": briefcases_collected.duplicate(true),
		"stunt_jumps_completed": stunt_jumps_completed.duplicate(true),
		"vehicle_streak": vehicle_streak,
		"import_export_completed": import_export_completed.duplicate(),
		"player_position": [player_position.x, player_position.y, player_position.z],
		"current_district_id": current_district_id,
		"visited_districts": visited_districts.duplicate(true),
		"day": day,
		"time_of_day": time_of_day,
		"season": season,
		"reputation": reputation,
		"communication_skill": communication_skill,
		"management_skill": management_skill,
		"scorecard": scorecard.duplicate(true),
		"knowledge_mastery": knowledge_mastery.duplicate(true),
		"interviews_completed": interviews_completed,
		"good_discovery_count": good_discovery_count,
		"biased_discovery_count": biased_discovery_count,
		"discovered_pains": discovered_pains.duplicate(true),
		"interviewed_npcs": interviewed_npcs.duplicate(true),
		"strategy_cards": strategy_cards.duplicate(true),
		"strategy_links": strategy_links.duplicate(true),
		"experiments_completed": experiments_completed,
		"flags": flags.duplicate(true),
		"current_chapter": current_chapter,
		"campaign_completed": campaign_completed,
		"free_play_mode": free_play_mode,
		"total_cumulative_revenue": total_cumulative_revenue,
		"decision_history": decision_history.duplicate(true),
		"ledger": ledger.duplicate(true),
		"settings": settings.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	player_name = str(data.get("player_name", "Alex Mercer"))
	player_background = str(data.get("player_background", "Balanced"))
	appearance = data.get("appearance", appearance).duplicate(true)
	personal_cash = maxf(0.0, float(data.get("personal_cash", STARTING_CASH)))
	bank_debt = maxf(0.0, float(data.get("bank_debt", 0.0)))
	equity_sold_pct = clampf(float(data.get("equity_sold_pct", 0.0)), 0.0, 90.0)
	inventory = data.get("inventory", {}).duplicate(true)
	vehicle_cargo = data.get("vehicle_cargo", {}).duplicate(true)
	owned_vehicles = data.get("owned_vehicles", ["scooter_starter"]).duplicate()
	active_vehicle_id = str(data.get("active_vehicle_id", ""))
	active_vehicle_type = str(data.get("active_vehicle_type", "scooter_starter"))
	radio_station = int(data.get("radio_station", 0))
	rented_billboards = data.get("rented_billboards", {}).duplicate(true)
	scouted_competitors = data.get("scouted_competitors", {}).duplicate(true)
	concierge_deliveries_completed = int(data.get("concierge_deliveries_completed", 0))
	active_delivery = data.get("active_delivery", {}).duplicate(true)
	foundation_grants_won = data.get("foundation_grants_won", []).duplicate()
	pitch_best_score = float(data.get("pitch_best_score", 0.0))
	negotiations_won = data.get("negotiations_won", {}).duplicate(true)
	chronicle_headline = str(data.get("chronicle_headline", chronicle_headline))
	heat_level = clampi(int(data.get("heat_level", 0)), 0, 5)
	briefcases_collected = data.get("briefcases_collected", {}).duplicate(true)
	stunt_jumps_completed = data.get("stunt_jumps_completed", {}).duplicate(true)
	vehicle_streak = int(data.get("vehicle_streak", 0))
	import_export_completed = data.get("import_export_completed", []).duplicate()
	var pos_arr: Array = data.get("player_position", [-70.0, 1.0, -64.0])
	if pos_arr.size() >= 3:
		player_position = Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
	current_district_id = str(data.get("current_district_id", "oakwood_commons"))
	visited_districts = data.get("visited_districts", {"oakwood_commons": true}).duplicate(true)
	day = max(1, int(data.get("day", 1)))
	time_of_day = clampf(float(data.get("time_of_day", 9.0)), 0.0, 23.99)
	season = str(data.get("season", get_season_for_day(day)))
	reputation = clampf(float(data.get("reputation", 35.0)), 0.0, 100.0)
	communication_skill = clampf(float(data.get("communication_skill", 25.0)), 0.0, 100.0)
	management_skill = clampf(float(data.get("management_skill", 20.0)), 0.0, 100.0)
	scorecard = data.get("scorecard", scorecard).duplicate(true)
	knowledge_mastery = data.get("knowledge_mastery", knowledge_mastery).duplicate(true)
	interviews_completed = int(data.get("interviews_completed", 0))
	good_discovery_count = int(data.get("good_discovery_count", 0))
	biased_discovery_count = int(data.get("biased_discovery_count", 0))
	discovered_pains = data.get("discovered_pains", {}).duplicate(true)
	interviewed_npcs = data.get("interviewed_npcs", {}).duplicate(true)
	strategy_cards = data.get("strategy_cards", []).duplicate(true)
	strategy_links = data.get("strategy_links", []).duplicate(true)
	experiments_completed = int(data.get("experiments_completed", 0))
	flags = data.get("flags", {}).duplicate(true)
	current_chapter = max(1, int(data.get("current_chapter", 1)))
	campaign_completed = bool(data.get("campaign_completed", false))
	free_play_mode = bool(data.get("free_play_mode", false))
	total_cumulative_revenue = float(data.get("total_cumulative_revenue", 0.0))
	decision_history = data.get("decision_history", []).duplicate(true)
	ledger = data.get("ledger", []).duplicate(true)
	settings = data.get("settings", settings).duplicate(true)
