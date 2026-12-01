extends Node
## Persistent economic simulation engine governing supply/demand, dynamic pricing,
## market saturation, inflation, wages, transport costs, scarcity, seasonality,
## and utility-based NPC purchasing decisions.

var economy_seed: int = 20261201
var _rng := RandomNumberGenerator.new()

var inflation_index: float = 1.0
var wage_index: float = 1.0
var transport_cost_index: float = 1.0
var economic_cycle: String = "steady"
var cycle_demand_multiplier: float = 1.0
var supply_shock_active: bool = false
var supply_shock_days_left: int = 0

# markets[district_id][good_id] = {supply, demand, market_price, saturation, rival_price}
var markets: Dictionary = {}


func _ready() -> void:
	initialize_economy(economy_seed)


func initialize_economy(seed_val: int = 20261201) -> void:
	economy_seed = seed_val
	_rng.seed = economy_seed
	inflation_index = 1.0
	wage_index = 1.0
	transport_cost_index = 1.0
	economic_cycle = "steady"
	cycle_demand_multiplier = 1.0
	supply_shock_active = false
	supply_shock_days_left = 0
	markets.clear()

	for dist in DataManager.districts:
		var dist_id: String = dist.get("id", "")
		var foot_traffic: float = float(dist.get("foot_traffic", 1.0))
		markets[dist_id] = {}
		for good in DataManager.goods:
			var good_id: String = good.get("id", "")
			var base_price: float = float(good.get("base_price", 20.0))
			var base_demand: float = 28.0 * foot_traffic
			var base_supply: float = 30.0 + _rng.randf_range(-4.0, 6.0)
			markets[dist_id][good_id] = {
				"supply": snappedf(base_supply, 0.1),
				"demand": snappedf(base_demand, 0.1),
				"market_price": snappedf(base_price, 0.01),
				"saturation": 0.18,
				"rival_price": snappedf(base_price * 0.98, 0.01),
			}


func step_day(current_day: int, season: String, player_businesses: Array) -> Dictionary:
	# Update macro cycle deterministically
	if current_day >= 10 and current_day <= 13 and not supply_shock_active:
		# Chapter 7 scripted supply & inflation challenge window
		supply_shock_active = true
		supply_shock_days_left = 4
		economic_cycle = "turbulence"
	elif supply_shock_days_left > 0:
		supply_shock_days_left -= 1
		if supply_shock_days_left == 0:
			supply_shock_active = false
			economic_cycle = "recovery"
	else:
		var cycle_phase: int = current_day % 24
		if cycle_phase < 8:
			economic_cycle = "expansion"
		elif cycle_phase < 16:
			economic_cycle = "steady"
		elif cycle_phase < 20:
			economic_cycle = "turbulence"
		else:
			economic_cycle = "recovery"

	match economic_cycle:
		"expansion":
			cycle_demand_multiplier = 1.12
			inflation_index = minf(1.45, inflation_index + 0.004)
		"steady":
			cycle_demand_multiplier = 1.00
			inflation_index = minf(1.45, inflation_index + 0.002)
		"turbulence":
			cycle_demand_multiplier = 0.88
			inflation_index = minf(1.50, inflation_index + 0.008)
		"recovery":
			cycle_demand_multiplier = 1.06
			inflation_index = maxf(0.95, inflation_index - 0.002)

	if supply_shock_active:
		transport_cost_index = 1.28
	else:
		transport_cost_index = snappedf(1.0 + (inflation_index - 1.0) * 0.85, 0.001)
	wage_index = snappedf(1.0 + (inflation_index - 1.0) * 0.65, 0.001)

	# Count player capacity by district & good for saturation feedback
	var player_supply_map: Dictionary = {}
	for biz in player_businesses:
		var key: String = "%s::%s" % [biz.get("district_id", ""), biz.get("good_id", "")]
		player_supply_map[key] = int(player_supply_map.get(key, 0)) + int(biz.get("last_units_sold", 0)) + 5

	var rival_pressure: float = 1.0 if current_day < 5 else 1.18
	for dist in DataManager.districts:
		var dist_id: String = dist.get("id", "")
		var foot_traffic: float = float(dist.get("foot_traffic", 1.0))
		var dom_segs: Array = dist.get("dominant_segments", [])
		var dist_market: Dictionary = markets.get(dist_id, {})

		for good in DataManager.goods:
			var good_id: String = good.get("id", "")
			var entry: Dictionary = dist_market.get(good_id, {})
			var base_price: float = float(good.get("base_price", 20.0))
			var seas_map: Dictionary = good.get("seasonality", {})
			var seas_mult: float = float(seas_map.get(season, 1.0))

			# Segment alignment boost in this district
			var seg_match: float = 1.0
			for seg in good.get("target_segments", []):
				if seg in dom_segs:
					seg_match += 0.22

			var noise: float = _rng.randf_range(0.94, 1.06)
			var new_demand: float = clampf(26.0 * foot_traffic * seg_match * seas_mult * cycle_demand_multiplier * noise, 6.0, 140.0)

			var key: String = "%s::%s" % [dist_id, good_id]
			var player_extra: float = float(player_supply_map.get(key, 0))
			var supply_factor: float = 0.78 if supply_shock_active else 1.0
			var rival_supply: float = 24.0 * rival_pressure * supply_factor + _rng.randf_range(-3.0, 4.0)
			var total_supply: float = maxf(4.0, rival_supply + player_extra)

			var ratio: float = clampf(new_demand / total_supply, 0.55, 1.85)
			var new_price: float = clampf(base_price * inflation_index * (0.7 + 0.3 * ratio), base_price * 0.65, base_price * 1.95)
			var saturation: float = clampf(total_supply / maxf(1.0, new_demand * 1.35), 0.05, 0.95)
			var rival_price: float = clampf(new_price * (0.93 if current_day >= 5 else 1.02), base_price * 0.72, base_price * 1.75)

			entry["supply"] = snappedf(total_supply, 0.1)
			entry["demand"] = snappedf(new_demand, 0.1)
			entry["market_price"] = snappedf(new_price, 0.01)
			entry["saturation"] = snappedf(saturation, 0.01)
			entry["rival_price"] = snappedf(rival_price, 0.01)
			dist_market[good_id] = entry

	var headline: String = "RUNWAY CHRONICLE Day %d (%s, %s cycle): " % [current_day, season.capitalize(), economic_cycle.capitalize()]
	if supply_shock_active:
		headline += "Port delays push wholesale costs +24% — self-haul or Cold-Chain reserves advised!"
	elif economic_cycle == "boom":
		headline += "District foot traffic surges (+20%) across Harborfront & Meridian Plaza!"
	elif economic_cycle == "recession":
		headline += "Tight budgets favor high-value essentials and fair-priced neighborhood ventures."
	elif current_day >= 5:
		headline += "MetroMart slashes staple prices (-7%) — compete on CORE quality & Beachhead focus!"
	else:
		headline += "Harborfront & Oakwood locals seek fresh, reliable essentials."
	GameState.chronicle_headline = headline
	EventBus.chronicle_updated.emit(headline)

	return get_macro_summary()


func get_macro_summary() -> Dictionary:
	return {
		"inflation_index": snappedf(inflation_index, 0.001),
		"wage_index": snappedf(wage_index, 0.001),
		"transport_cost_index": snappedf(transport_cost_index, 0.001),
		"economic_cycle": economic_cycle,
		"supply_shock_active": supply_shock_active,
	}


func get_wholesale_price(good_id: String, has_supplier_contract: bool = false) -> float:
	var good: Dictionary = DataManager.get_good(good_id)
	var base_cost: float = float(good.get("base_cost", 10.0))
	var shock_mult: float = 1.24 if supply_shock_active else 1.0
	var contract_mult: float = 0.85 if has_supplier_contract else 1.0
	return snappedf(base_cost * inflation_index * shock_mult * contract_mult, 0.01)


func get_market_entry(district_id: String, good_id: String) -> Dictionary:
	return markets.get(district_id, {}).get(good_id, {
		"supply": 25.0,
		"demand": 25.0,
		"market_price": float(DataManager.get_good(good_id).get("base_price", 20.0)),
		"saturation": 0.2,
		"rival_price": float(DataManager.get_good(good_id).get("base_price", 20.0)),
	})


func get_market_price(district_id: String, good_id: String) -> float:
	return float(get_market_entry(district_id, good_id).get("market_price", 20.0))


func calculate_npc_purchase_utility(
	price: float,
	quality: float,
	reputation: float,
	convenience: float,
	market_price: float,
	price_sensitivity: float,
	pain_match_bonus: float
) -> Dictionary:
	## Utility model reflecting Harvard i-lab Gain-to-Pain & NPC preference weights.
	var safe_market: float = maxf(1.0, market_price)
	var price_ratio: float = clampf(price / safe_market, 0.3, 3.0)
	var pain_relief: float = (clampf(quality, 10.0, 100.0) / 100.0) * (1.0 + pain_match_bonus)
	var trust_factor: float = 0.65 + 0.55 * (clampf(reputation, 0.0, 100.0) / 100.0)
	var conv_factor: float = 0.75 + 0.45 * clampf(convenience, 0.0, 1.0)
	var price_friction: float = maxf(0.2, price_ratio * (0.55 + 0.65 * price_sensitivity))
	var switching_inertia: float = 0.35

	var gain_to_pain: float = (pain_relief * trust_factor * conv_factor) / (price_friction + switching_inertia)
	var conversion_prob: float = clampf((gain_to_pain - 0.35) * 0.85, 0.04, 0.92)
	return {
		"gain_to_pain": snappedf(gain_to_pain, 0.01),
		"conversion_prob": snappedf(conversion_prob, 0.01),
		"price_ratio": snappedf(price_ratio, 0.01),
	}


func serialize() -> Dictionary:
	return {
		"economy_seed": economy_seed,
		"inflation_index": inflation_index,
		"wage_index": wage_index,
		"transport_cost_index": transport_cost_index,
		"economic_cycle": economic_cycle,
		"cycle_demand_multiplier": cycle_demand_multiplier,
		"supply_shock_active": supply_shock_active,
		"supply_shock_days_left": supply_shock_days_left,
		"markets": markets.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	economy_seed = int(data.get("economy_seed", 20261201))
	_rng.seed = economy_seed
	inflation_index = float(data.get("inflation_index", 1.0))
	wage_index = float(data.get("wage_index", 1.0))
	transport_cost_index = float(data.get("transport_cost_index", 1.0))
	economic_cycle = str(data.get("economic_cycle", "steady"))
	cycle_demand_multiplier = float(data.get("cycle_demand_multiplier", 1.0))
	supply_shock_active = bool(data.get("supply_shock_active", false))
	supply_shock_days_left = int(data.get("supply_shock_days_left", 0))
	var saved_markets: Dictionary = data.get("markets", {})
	if not saved_markets.is_empty():
		markets = saved_markets.duplicate(true)
