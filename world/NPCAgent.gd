extends CharacterBody3D
## Simulated NPC character with state machine (WANDER, IDLE, SHOPPING, TALKING),
## role-based visuals, 3D nameplate, and interaction support.

enum State { IDLE, WANDER, SHOPPING, TALKING }

var npc_id: String = ""
var npc_name: String = "Citizen"
var npc_role: String = "customer"
var npc_title: String = ""
var dialogue_id: String = "dlg_customer_discovery"
var district_id: String = "oakwood_commons"
var home_pos: Vector3 = Vector3.ZERO
var is_named_npc: bool = false
var badge_color: Color = Color(0.35, 0.74, 0.46)

var _state: State = State.IDLE
var _state_timer: float = 2.0
var _shop_cooldown: float = 12.0
var _target_plot: Node3D = null
var _target_biz_id: String = ""
var _wander_target: Vector3 = Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func setup_npc(cfg: Dictionary, named: bool) -> void:
	is_named_npc = named
	npc_id = str(cfg.get("id", "citizen_" + str(randi())))
	npc_name = str(cfg.get("name", "City Resident"))
	npc_role = str(cfg.get("role", "customer"))
	npc_title = str(cfg.get("title", "Runway City Resident"))
	dialogue_id = str(cfg.get("dialogue_id", "dlg_customer_discovery"))
	district_id = str(cfg.get("district_id", cfg.get("district", "oakwood_commons")))
	var col_arr: Array = cfg.get("color", [0.35, 0.74, 0.46])
	badge_color = Color(float(col_arr[0]), float(col_arr[1]), float(col_arr[2]))
	var pos_arr: Array = cfg.get("pos", [0.0, 0.0, 0.0])
	home_pos = Vector3(float(pos_arr[0]), 0.1, float(pos_arr[2]))
	global_position = home_pos


func _ready() -> void:
	add_to_group("interactable")
	_rng.randomize()
	collision_layer = 8
	collision_mask = 1
	_build_visuals()


func _build_visuals() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.7
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)

	var mat_coat := StandardMaterial3D.new()
	mat_coat.albedo_color = badge_color
	var mat_skin := StandardMaterial3D.new()
	mat_skin.albedo_color = Color(0.84, 0.67, 0.54)

	var body := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.32
	bm.height = 1.15
	body.mesh = bm
	body.material_override = mat_coat
	body.position = Vector3(0.0, 0.75, 0.0)
	add_child(body)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.23
	hm.height = 0.46
	head.mesh = hm
	head.material_override = mat_skin
	head.position = Vector3(0.0, 1.56, 0.0)
	add_child(head)

	var label := Label3D.new()
	label.text = "%s\n[%s]" % [npc_name, npc_role.capitalize()] if is_named_npc else npc_name
	label.position = Vector3(0.0, 2.25, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 34 if is_named_npc else 26
	label.modulate = Color(1.0, 0.96, 0.75) if is_named_npc else Color(0.88, 0.95, 1.0)
	add_child(label)


func get_interact_prompt() -> String:
	return "Talk to %s (%s)" % [npc_name, npc_role.capitalize()]


func interact(_player: Node) -> void:
	_state = State.TALKING
	_state_timer = 5.0
	EventBus.dialogue_requested.emit(npc_id, npc_name, dialogue_id, npc_role)


func _physics_process(delta: float) -> void:
	if is_named_npc:
		return
	_state_timer -= delta
	_shop_cooldown -= delta
	if _state == State.TALKING:
		if _state_timer <= 0.0:
			_state = State.IDLE
			_state_timer = 1.5
		return

	if _state == State.SHOPPING:
		if _target_plot == null or not is_instance_valid(_target_plot) or _state_timer <= 0.0:
			_state = State.IDLE
			_state_timer = 2.0
			return
		var door_pos: Vector3 = _target_plot.global_position + Vector3(0.0, 0.0, 3.8)
		var to_door: Vector3 = door_pos - global_position
		to_door.y = 0.0
		if to_door.length() < 1.3:
			var res: Dictionary = BusinessEngine.process_live_street_purchase(_target_biz_id)
			if not res.get("ok", false) and _target_plot.has_method("spawn_sale_popup"):
				_target_plot.spawn_sale_popup(str(res.get("reason", "")), Color(0.96, 0.65, 0.25))
			_state = State.IDLE
			_state_timer = _rng.randf_range(3.0, 6.0)
			_shop_cooldown = _rng.randf_range(16.0, 28.0)
			velocity = Vector3.ZERO
		else:
			var dir_s: Vector3 = to_door.normalized()
			velocity.x = dir_s.x * 2.8
			velocity.z = dir_s.z * 2.8
			move_and_slide()
		return

	if _state == State.IDLE:
		if _state_timer <= 0.0:
			# Periodically visit a nearby claimed player VenturePlot
			if _shop_cooldown <= 0.0 and not BusinessEngine.businesses.is_empty():
				for p_node in get_tree().get_nodes_in_group("venture_plots"):
					if p_node.global_position.distance_to(global_position) < 34.0:
						var pbiz: Dictionary = BusinessEngine.get_business_for_plot(p_node.plot_id)
						if not pbiz.is_empty():
							_target_plot = p_node
							_target_biz_id = str(pbiz.get("id", ""))
							_state = State.SHOPPING
							_state_timer = 10.0
							return
			_state = State.WANDER
			_state_timer = _rng.randf_range(3.0, 6.0)
			_wander_target = home_pos + Vector3(_rng.randf_range(-14.0, 14.0), 0.0, _rng.randf_range(-14.0, 14.0))
	elif _state == State.WANDER:
		var flat_delta: Vector3 = _wander_target - global_position
		flat_delta.y = 0.0
		if flat_delta.length() < 0.8 or _state_timer <= 0.0:
			_state = State.IDLE
			_state_timer = _rng.randf_range(1.5, 4.0)
			velocity = Vector3.ZERO
		else:
			var dir: Vector3 = flat_delta.normalized()
			velocity.x = dir.x * 2.6
			velocity.z = dir.z * 2.6
			move_and_slide()
