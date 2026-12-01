extends CharacterBody3D
## Drivable & jackable GTA3-style AI traffic / Compliance Patrol Cruiser.
## Normally cruises along avenue loops; press [F] to commandeer any street car,
## or acts as a Compliance Patrol Cruiser pursuing the player at Heat >= 1!

var speed: float = 11.5
var waypoints: Array = []
var _wp_idx: int = 0
var body_color: Color = Color(0.85, 0.35, 0.35)
var is_patrol: bool = false

# Vehicle driver & handling fields (shared interface with Vehicle.gd)
var vehicle_name: String = "Street Sedan"
var vehicle_class: String = "car"
var max_speed: float = 31.0
var accel: float = 30.0
var turn_speed: float = 2.6
var max_hp: float = 100.0
var hp: float = 100.0
var driver: Node3D = null
var _current_speed: float = 0.0

var _chassis_mat: StandardMaterial3D
var _wheels: Array = []
var _smoke_timer: float = 0.0
var _bust_timer: float = 0.0
var _siren_mesh: MeshInstance3D


func setup_route(p_waypoints: Array, p_color: Color, p_speed: float = 11.5, p_patrol: bool = false) -> void:
	waypoints = p_waypoints
	body_color = p_color
	speed = p_speed
	is_patrol = p_patrol
	if is_patrol:
		vehicle_name = "Compliance Cruiser"
		max_speed = 34.0
	if not waypoints.is_empty():
		global_position = waypoints[0]


func _ready() -> void:
	add_to_group("traffic_cars")
	if not is_patrol:
		add_to_group("vehicles")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	_build_car_mesh()


func _build_car_mesh() -> void:
	var col := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(1.65, 1.35, 3.45)
	col.shape = cbox
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	_chassis_mat = StandardMaterial3D.new()
	_chassis_mat.albedo_color = Color(0.14, 0.22, 0.42) if is_patrol else body_color
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.75, 0.90, 0.98)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.12, 0.13, 0.15)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(1.0, 0.95, 0.75)
	hmat.emission_enabled = true
	hmat.emission = Color(1.0, 0.95, 0.75)

	var chassis := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.6, 0.65, 3.4)
	chassis.mesh = cm
	chassis.material_override = _chassis_mat
	chassis.position = Vector3(0.0, 0.55, 0.0)
	add_child(chassis)

	var cabin := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(1.35, 0.55, 1.65)
	cabin.mesh = cbm
	cabin.material_override = gmat
	cabin.position = Vector3(0.0, 1.12, -0.1)
	add_child(cabin)

	if is_patrol:
		_siren_mesh = MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.1, 0.22, 0.35)
		_siren_mesh.mesh = sm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.25, 0.65, 1.0)
		smat.emission_enabled = true
		smat.emission = Color(0.25, 0.65, 1.0)
		smat.emission_energy_multiplier = 1.6
		_siren_mesh.material_override = smat
		_siren_mesh.position = Vector3(0.0, 1.50, -0.1)
		add_child(_siren_mesh)

	for hx in [-0.52, 0.52]:
		var hl := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.28, 0.16, 0.08)
		hl.mesh = hm
		hl.material_override = hmat
		hl.position = Vector3(hx, 0.58, -1.72)
		add_child(hl)

	for offset in [Vector3(-0.82, 0.28, -1.05), Vector3(0.82, 0.28, -1.05), Vector3(-0.82, 0.28, 1.05), Vector3(0.82, 0.28, 1.05)]:
		var wm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.28
		cyl.bottom_radius = 0.28
		cyl.height = 0.22
		wm.mesh = cyl
		wm.material_override = wmat
		wm.rotation.z = PI * 0.5
		wm.position = offset
		add_child(wm)
		_wheels.append(wm)


func set_driver(p_driver: Node3D) -> void:
	var was_ai: bool = (driver == null)
	driver = p_driver
	if driver == null:
		AudioManager.set_radio_mode(0)
		AudioManager.set_engine_sound(false, 0.0)
	else:
		if was_ai:
			GameState.add_heat(1, "Commandeered a street sedan!")
		AudioManager.set_radio_mode(GameState.radio_station)
		AudioManager.set_engine_sound(true, 0.0)
		EventBus.vehicle_hp_changed.emit(hp, max_hp)


func repair_and_respray(new_col: Color) -> void:
	hp = max_hp
	body_color = new_col
	if _chassis_mat != null:
		_chassis_mat.albedo_color = new_col
	EventBus.vehicle_hp_changed.emit(hp, max_hp)


func _unhandled_input(event: InputEvent) -> void:
	if driver == null or not is_instance_valid(driver):
		return
	if event.is_action_pressed("car_horn"):
		AudioManager.play_sfx("horn")
	elif event.is_action_pressed("vehicle_mission_toggle"):
		LearningEngine.toggle_vehicle_mission(vehicle_class)
	elif event.is_action_pressed("radio_cycle"):
		GameState.radio_station = (GameState.radio_station + 1) % 3
		AudioManager.set_radio_mode(GameState.radio_station)
		var st_names: Array = ["Radio OFF", "Synth Coast FM", "Founder Talk Radio"]
		EventBus.toast_requested.emit(st_names[GameState.radio_station], "Cruising Runway City", "info")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta

	if driver != null and is_instance_valid(driver):
		_process_player_drive(delta)
		return

	if is_patrol and GameState.heat_level >= 1:
		_process_patrol_pursuit(delta)
		return

	if waypoints.size() < 2:
		return
	var target: Vector3 = waypoints[_wp_idx]
	var to_t: Vector3 = target - global_position
	to_t.y = 0.0
	if to_t.length() < 2.2:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		return
	var dir: Vector3 = to_t.normalized()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 6.0 * delta)

	var blocked: bool = false
	var fwd: Vector3 = -global_transform.basis.z
	for v in get_tree().get_nodes_in_group("vehicles"):
		if v == self:
			continue
		var dvec: Vector3 = v.global_position - global_position
		if dvec.length() < 7.5 and dvec.normalized().dot(fwd) > 0.65:
			blocked = true
			break
	if not blocked:
		for tc in get_tree().get_nodes_in_group("traffic_cars"):
			if tc == self:
				continue
			var dvec2: Vector3 = tc.global_position - global_position
			if dvec2.length() < 6.8 and dvec2.normalized().dot(fwd) > 0.65:
				blocked = true
				break

	var target_spd: float = 0.0 if blocked else speed
	_current_speed = lerpf(_current_speed, target_spd, 4.5 * delta)
	velocity.x = fwd.x * _current_speed
	velocity.z = fwd.z * _current_speed
	move_and_slide()
	for w in _wheels:
		(w as Node3D).rotate_x(-_current_speed * delta * 1.8)


func _process_player_drive(delta: float) -> void:
	var throttle: float = Input.get_axis("move_backward", "move_forward")
	var steer: float = Input.get_axis("move_right", "move_left")
	var drifting: bool = Input.is_action_pressed("jump")
	if drifting:
		_current_speed = lerpf(_current_speed, 0.0, 2.2 * delta)
	elif absf(throttle) > 0.05:
		_current_speed = clampf(_current_speed + throttle * accel * delta, -max_speed * 0.45, max_speed)
	else:
		_current_speed = lerpf(_current_speed, 0.0, 2.8 * delta)
	if absf(_current_speed) > 0.5:
		var dir_sign: float = 1.0 if _current_speed >= 0.0 else -1.0
		rotation.y += steer * turn_speed * (1.45 if drifting else 1.0) * dir_sign * delta
	var fwd: Vector3 = -global_transform.basis.z
	velocity.x = fwd.x * _current_speed
	velocity.z = fwd.z * _current_speed
	var pre_spd: float = absf(_current_speed)
	move_and_slide()
	if get_slide_collision_count() > 0 and pre_spd > 14.0:
		hp = maxf(10.0, hp - pre_spd * 0.45)
		_current_speed *= 0.45
		EventBus.vehicle_hp_changed.emit(hp, max_hp)
	AudioManager.set_engine_sound(true, absf(_current_speed) / maxf(1.0, max_speed))
	global_position.x = clampf(global_position.x, -122.0, 122.0)
	global_position.z = clampf(global_position.z, -122.0, 162.0)
	for w in _wheels:
		(w as Node3D).rotate_x(-_current_speed * delta * 1.8)


func _process_patrol_pursuit(delta: float) -> void:
	if _siren_mesh != null:
		var blink: bool = int(Time.get_ticks_msec() / 220) % 2 == 0
		(_siren_mesh.material_override as StandardMaterial3D).emission = Color(0.2, 0.55, 1.0) if blink else Color(1.0, 0.25, 0.25)
	var to_p: Vector3 = GameState.player_position - global_position
	to_p.y = 0.0
	var dist: float = to_p.length()
	if dist > 4.2:
		var dir: Vector3 = to_p.normalized()
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 5.0 * delta)
		var pursue_spd: float = minf(24.0, 12.0 + float(GameState.heat_level) * 2.8)
		var fwd: Vector3 = -global_transform.basis.z
		velocity.x = fwd.x * pursue_spd
		velocity.z = fwd.z * pursue_spd
		move_and_slide()
		_bust_timer = maxf(0.0, _bust_timer - delta)
	else:
		velocity = Vector3.ZERO
		_bust_timer += delta
		if _bust_timer >= 2.2:
			_bust_timer = 0.0
			var fine: float = minf(GameState.personal_cash, 120.0 * float(GameState.heat_level))
			GameState.spend_personal_cash(fine, "Compliance Audit Fine")
			GameState.clear_heat()
			EventBus.toast_requested.emit("AUDITED!", "Compliance Inspectors fined $%.0f and cleared your Heat!" % fine, "alert")
