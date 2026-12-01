extends CharacterBody3D
## Drivable stylized multi-part vehicle with class geometry (scooter, coupe, van,
## reefer truck, eco-hauler), headlights/taillights, handbrake drift, and Runway FM radio.

@export var vehicle_id: String = "scooter_starter"
@export var vehicle_name: String = "Volt E-Scooter"
@export var vehicle_class: String = "scooter"
@export var max_speed: float = 24.0
@export var accel: float = 26.0
@export var turn_speed: float = 2.6
@export var body_color: Color = Color(0.18, 0.72, 0.68)

var max_hp: float = 100.0
var hp: float = 100.0
var mass: float = 1200.0
var driver: Node3D = null
var _current_speed: float = 0.0
var _visual_root: Node3D
var _wheels: Array = []
var _headlight_spot: SpotLight3D
var _smoke_particles: GPUParticles3D


func _ready() -> void:
	add_to_group("vehicles")
	collision_layer = 4
	collision_mask = 1 | 4
	_visual_root = Node3D.new()
	add_child(_visual_root)
	_headlight_spot = SpotLight3D.new()
	_headlight_spot.light_color = Color(1.0, 0.96, 0.80)
	_headlight_spot.light_energy = 2.6
	_headlight_spot.spot_range = 28.0
	_headlight_spot.spot_angle = 36.0
	_headlight_spot.position = Vector3(0.0, 0.85, -1.8)
	_headlight_spot.visible = false
	add_child(_headlight_spot)
	_setup_smoke()
	_apply_config_from_id(vehicle_id)
	_build_mesh()
	EventBus.active_vehicle_switched.connect(_on_vehicle_switched)


func _setup_smoke() -> void:
	_smoke_particles = GPUParticles3D.new()
	_smoke_particles.amount = 18
	_smoke_particles.lifetime = 0.8
	_smoke_particles.emitting = false
	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.0, 1.0, 0.2)
	pmat.initial_velocity_min = 1.8
	pmat.initial_velocity_max = 3.2
	_smoke_particles.process_material = pmat
	var sm := BoxMesh.new()
	sm.size = Vector3(0.32, 0.32, 0.32)
	_smoke_particles.draw_pass_1 = sm
	_smoke_particles.position = Vector3(0.0, 1.0, -1.2)
	add_child(_smoke_particles)


func _on_vehicle_switched(new_vid: String) -> void:
	if vehicle_id == "player_fleet":
		_apply_config_from_id(new_vid)
		_build_mesh()


func _apply_config_from_id(vid: String) -> void:
	var cfg: Dictionary = DataManager.vehicles_by_id.get(vid, {})
	if cfg.is_empty():
		return
	vehicle_name = str(cfg.get("name", vehicle_name))
	vehicle_class = str(cfg.get("vehicle_class", vehicle_class))
	max_speed = float(cfg.get("max_speed", max_speed))
	accel = float(cfg.get("accel", accel))
	turn_speed = float(cfg.get("turn_speed", turn_speed))
	mass = float(cfg.get("mass", 1200.0))
	max_hp = float(cfg.get("max_hp", 100.0))
	hp = max_hp
	var c_arr: Array = cfg.get("color", [0.18, 0.72, 0.68])
	body_color = Color(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]))


func repair_and_respray(new_col: Color) -> void:
	hp = max_hp
	body_color = new_col
	if _smoke_particles != null:
		_smoke_particles.emitting = false
	_build_mesh()
	EventBus.vehicle_hp_changed.emit(hp, max_hp)


func _build_mesh() -> void:
	for ch in _visual_root.get_children():
		ch.queue_free()
	_wheels.clear()

	# Ensure single collision shape
	for ch in get_children():
		if ch is CollisionShape3D:
			ch.queue_free()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var is_big: bool = vehicle_class in ["van", "truck", "hauler"]
	box.size = Vector3(1.8 if is_big else 1.4, 1.4 if is_big else 1.0, 3.8 if is_big else 2.7)
	col.shape = box
	col.position = Vector3(0.0, box.size.y * 0.5, 0.0)
	add_child(col)

	var mat_body := StandardMaterial3D.new()
	mat_body.albedo_color = body_color
	mat_body.roughness = 0.35
	mat_body.metallic = 0.25
	var mat_wheel := StandardMaterial3D.new()
	mat_wheel.albedo_color = Color(0.10, 0.11, 0.13)
	var mat_glass := StandardMaterial3D.new()
	mat_glass.albedo_color = Color(0.72, 0.90, 0.98)
	mat_glass.roughness = 0.15
	var mat_headlight := StandardMaterial3D.new()
	mat_headlight.albedo_color = Color(1.0, 0.96, 0.78)
	mat_headlight.emission_enabled = true
	mat_headlight.emission = Color(1.0, 0.94, 0.70)
	var mat_taillight := StandardMaterial3D.new()
	mat_taillight.albedo_color = Color(0.95, 0.18, 0.18)
	mat_taillight.emission_enabled = true
	mat_taillight.emission = Color(0.95, 0.18, 0.18)

	if vehicle_class == "scooter":
		_add_box(Vector3(0.65, 0.32, 1.85), mat_body, Vector3(0.0, 0.36, 0.0))
		_add_box(Vector3(0.55, 0.72, 0.22), mat_body, Vector3(0.0, 0.85, -0.68))
		_add_box(Vector3(0.75, 0.12, 0.12), mat_wheel, Vector3(0.0, 1.20, -0.68))
		_add_wheels([Vector3(0.0, 0.24, -0.72), Vector3(0.0, 0.24, 0.72)], mat_wheel, 0.24)
		return

	# Car / Van / Truck / Hauler sculpted multi-part body
	var len_z: float = 3.8 if is_big else 3.2
	var wid_x: float = 1.75 if is_big else 1.55
	_add_box(Vector3(wid_x, 0.62, len_z), mat_body, Vector3(0.0, 0.54, 0.0))
	if vehicle_class == "car":
		_add_box(Vector3(wid_x * 0.84, 0.52, 1.45), mat_glass, Vector3(0.0, 1.08, 0.1))
		_add_box(Vector3(wid_x * 0.88, 0.14, 0.22), mat_body, Vector3(0.0, 0.96, 1.45))  # rear spoiler
	else:
		# Cab + Tall Cargo Box
		_add_box(Vector3(wid_x * 0.90, 0.80, 1.05), mat_glass, Vector3(0.0, 1.22, -1.10))
		var cargo_mat := StandardMaterial3D.new()
		cargo_mat.albedo_color = Color(0.95, 0.97, 0.99) if vehicle_class == "truck" else body_color.lightened(0.22)
		_add_box(Vector3(wid_x * 0.96, 1.15, 2.35), cargo_mat, Vector3(0.0, 1.38, 0.65))

	# Headlights & Taillights
	var z_front: float = -len_z * 0.5 - 0.02
	var z_back: float = len_z * 0.5 + 0.02
	_add_box(Vector3(0.32, 0.18, 0.08), mat_headlight, Vector3(-wid_x * 0.34, 0.62, z_front))
	_add_box(Vector3(0.32, 0.18, 0.08), mat_headlight, Vector3(wid_x * 0.34, 0.62, z_front))
	_add_box(Vector3(0.34, 0.18, 0.08), mat_taillight, Vector3(-wid_x * 0.34, 0.62, z_back))
	_add_box(Vector3(0.34, 0.18, 0.08), mat_taillight, Vector3(wid_x * 0.34, 0.62, z_back))

	var wz: float = len_z * 0.34
	var wx: float = wid_x * 0.52
	_add_wheels([
		Vector3(-wx, 0.30, -wz),
		Vector3(wx, 0.30, -wz),
		Vector3(-wx, 0.30, wz),
		Vector3(wx, 0.30, wz),
	], mat_wheel, 0.30)


func _add_box(sz: Vector3, mat: StandardMaterial3D, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_visual_root.add_child(mi)


func _add_wheels(offsets: Array, mat: StandardMaterial3D, rad: float) -> void:
	for w_pos in offsets:
		var wm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = rad
		cyl.bottom_radius = rad
		cyl.height = 0.22
		wm.mesh = cyl
		wm.material_override = mat
		wm.rotation.z = PI * 0.5
		wm.position = w_pos
		_visual_root.add_child(wm)
		_wheels.append(wm)


func set_driver(p_driver: Node3D) -> void:
	driver = p_driver
	if driver == null:
		AudioManager.set_radio_mode(0)
		AudioManager.set_engine_sound(false, 0.0)
	else:
		AudioManager.set_radio_mode(GameState.radio_station)
		AudioManager.set_engine_sound(true, 0.0)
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
		var st_names: Array = ["Radio OFF (City Ambient)", "Synth Coast FM", "Founder Talk Radio"]
		var tip: String = _get_founder_radio_line() if GameState.radio_station == 2 else "Cruising Runway City..."
		EventBus.radio_changed.emit(st_names[GameState.radio_station], tip)
		EventBus.toast_requested.emit(st_names[GameState.radio_station], tip, "info")


func _get_founder_radio_line() -> String:
	if Economy.supply_shock_active:
		return "Founder FM: Supply crunch alert! Lock in wholesale contracts with Tomas Vega or self-haul via trunk!"
	if GameState.good_discovery_count < 2:
		return "Founder FM: Harvard i-lab reminder—talk to 3 customers before spending big on inventory or decor!"
	if BusinessEngine.businesses.is_empty():
		return "Founder FM: Spot an open FOR LEASE lot along Harborfront Market to launch your first MVP!"
	return "Founder FM: Cycle is %s (Inflation %.2fx). Keep LTV >= 3x CAC and watch your runway!" % [
		Economy.economic_cycle.capitalize(), Economy.inflation_index
	]


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta

	if driver == null or not is_instance_valid(driver):
		_current_speed = lerpf(_current_speed, 0.0, 6.0 * delta)
	else:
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
			var turn_mult: float = 1.45 if drifting else 1.0
			rotation.y += steer * turn_speed * turn_mult * dir_sign * delta

	var forward: Vector3 = -global_transform.basis.z
	velocity.x = forward.x * _current_speed
	velocity.z = forward.z * _current_speed
	var pre_spd: float = absf(_current_speed)
	move_and_slide()
	if get_slide_collision_count() > 0 and pre_spd > 15.0:
		hp = maxf(12.0, hp - pre_spd * 0.42)
		_current_speed *= 0.45
		EventBus.vehicle_hp_changed.emit(hp, max_hp)
		if pre_spd > 21.0 and driver != null:
			GameState.add_heat(1, "Reckless high-speed collision!")
	if _smoke_particles != null:
		_smoke_particles.emitting = (hp < max_hp * 0.38)
	if driver != null and is_instance_valid(driver):
		AudioManager.set_engine_sound(true, absf(_current_speed) / maxf(1.0, max_speed))
	if _headlight_spot != null:
		var is_dusk: bool = GameState.time_of_day >= 18.0 or GameState.time_of_day < 6.2
		_headlight_spot.visible = (driver != null and is_dusk)
	for w in _wheels:
		(w as Node3D).rotate_x(-_current_speed * delta * 1.8)
	global_position.x = clampf(global_position.x, -122.0, 122.0)
	global_position.z = clampf(global_position.z, -122.0, 162.0)
