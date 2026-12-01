extends Node
## Decoupled global event bus and InputMap bootstrap for Runway City.

signal toast_requested(title: String, message: String, severity: String)
signal reflection_report_ready(report: Dictionary)
signal dialogue_requested(npc_id: String, npc_name: String, dialogue_id: String, npc_role: String)
signal business_created(business: Dictionary)
signal business_updated(business_id: String)
signal economy_day_ticked(day: int, summary: Dictionary)
signal mission_updated(chapter_idx: int)
signal chapter_completed(chapter_data: Dictionary)
signal campaign_completed(scorecard: Dictionary)
signal district_changed(district_id: String, district_name: String)
signal interior_entered(interior_id: String, building_name: String)
signal interior_exited()
signal settings_changed()
signal save_loaded()
signal ui_panel_requested(panel_name: String)
signal interaction_prompt_changed(prompt_text: String)
signal plot_claimed(plot_id: String, business: Dictionary)
signal plot_lease_requested(plot_id: String)
signal dealership_requested()
signal delivery_mission_updated(active_mission: Dictionary)
signal radio_changed(station_name: String, broadcast_text: String)
signal active_vehicle_switched(vehicle_id: String)
signal competitor_scouted(district_id: String, intel: Dictionary)
signal billboard_rented(district_id: String)
signal shop_quick_menu_requested(business_id: String)
signal dock_picker_requested(dock_name: String)
signal negotiation_requested(npc_id: String)
signal pitch_simulator_requested()
signal live_sale_occurred(business_id: String, amount: float, message: String)
signal chronicle_updated(headline: String)
signal heat_changed(stars: int)
signal vehicle_hp_changed(hp: float, max_hp: float)
signal vehicle_mission_updated(mission: Dictionary)
signal briefcase_collected(count: int, total: int)
signal stunt_jump_landed(count: int, bonus: float)


func _ready() -> void:
	_ensure_input_actions()


func _ensure_input_actions() -> void:
	var bindings: Dictionary = {
		"move_forward": [KEY_W, KEY_UP],
		"move_backward": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E],
		"vehicle_toggle": [KEY_F],
		"open_business_hub": [KEY_B],
		"open_strategy_board": [KEY_T],
		"open_map": [KEY_M],
		"open_journal": [KEY_J],
		"open_inventory": [KEY_I],
		"open_pause": [KEY_ESCAPE],
		"radio_cycle": [KEY_R],
		"car_horn": [KEY_H],
		"vehicle_mission_toggle": [KEY_G],
	}
	for action_name in bindings.keys():
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var existing: Array[InputEvent] = InputMap.action_get_events(action_name)
		if existing.is_empty():
			for key_code in bindings[action_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = key_code
				InputMap.action_add_event(action_name, ev)
