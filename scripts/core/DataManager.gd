extends Node
## Loads and caches structured JSON game data for industries, goods, districts,
## business reasoning rules, curriculum, missions, NPCs, and dialogues.

var goods: Array = []
var goods_by_id: Dictionary = {}
var industries: Array = []
var industries_by_id: Dictionary = {}
var districts: Array = []
var districts_by_id: Dictionary = {}
var business_rules: Array = []
var rules_by_id: Dictionary = {}
var curriculum_domains: Array = []
var domains_by_id: Dictionary = {}
var chapters: Array = []
var named_npcs: Array = []
var citizen_archetypes: Array = []
var dialogues: Dictionary = {}
var principles: Array = []
var plots: Array = []
var plots_by_id: Dictionary = {}
var vehicles: Array = []
var vehicles_by_id: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	goods = _load_json_dict("res://data/goods.json").get("goods", [])
	goods_by_id.clear()
	for item in goods:
		goods_by_id[item.get("id", "")] = item

	industries = _load_json_dict("res://data/industries.json").get("industries", [])
	industries_by_id.clear()
	for ind in industries:
		industries_by_id[ind.get("id", "")] = ind

	districts = _load_json_dict("res://data/districts.json").get("districts", [])
	districts_by_id.clear()
	for dist in districts:
		districts_by_id[dist.get("id", "")] = dist

	business_rules = _load_json_dict("res://data/business_rules.json").get("rules", [])
	rules_by_id.clear()
	for r in business_rules:
		rules_by_id[r.get("id", "")] = r

	curriculum_domains = _load_json_dict("res://data/curriculum.json").get("domains", [])
	domains_by_id.clear()
	for d in curriculum_domains:
		domains_by_id[d.get("id", "")] = d

	chapters = _load_json_dict("res://data/story_missions.json").get("chapters", [])

	var npc_data: Dictionary = _load_json_dict("res://data/npcs.json")
	named_npcs = npc_data.get("named_npcs", [])
	citizen_archetypes = npc_data.get("citizen_archetypes", [])

	dialogues = _load_json_dict("res://data/dialogues.json").get("dialogues", {})
	principles = _load_json_dict("res://BUSINESS_PRINCIPLE_DATABASE.json").get("principles", [])

	plots = _load_json_dict("res://data/plots.json").get("plots", [])
	plots_by_id.clear()
	for p in plots:
		plots_by_id[p.get("id", "")] = p

	vehicles = _load_json_dict("res://data/vehicles.json").get("vehicles", [])
	vehicles_by_id.clear()
	for v in vehicles:
		vehicles_by_id[v.get("id", "")] = v


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("DataManager: missing file " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("DataManager: unable to open " + path)
		return {}
	var text: String = file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_warning("DataManager: invalid JSON dictionary in " + path)
	return {}


func get_good(good_id: String) -> Dictionary:
	return goods_by_id.get(good_id, {})


func get_goods_for_industry(industry_id: String) -> Array:
	var result: Array = []
	for g in goods:
		if g.get("industry", "") == industry_id:
			result.append(g)
	return result


func get_industry(industry_id: String) -> Dictionary:
	return industries_by_id.get(industry_id, {})


func get_district(district_id: String) -> Dictionary:
	return districts_by_id.get(district_id, {})


func get_chapter(chapter_number: int) -> Dictionary:
	for c in chapters:
		if int(c.get("chapter", 0)) == chapter_number:
			return c
	return {}
