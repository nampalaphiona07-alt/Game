extends CharacterBody3D
## Third-person player controller with stylized procedural character mesh,
## spring-arm camera orbit, vehicle mounting, and proximity interaction.

const WALK_SPEED: float = 9.0
const SPRINT_SPEED: float = 15.0
const JUMP_VELOCITY: float = 6.2
const GRAVITY: float = 18.0

var camera_yaw: float = 0.0
var camera_pitch: float = -0.38
var camera_distance: float = 9.5
var _dragging_camera: bool = false
var _walk_phase: float = 0.0

var in_vehicle: Node3D = null
var _nearest_interactable: Node = null
var _nearest_vehicle: Node3D = null
var input_blocked: bool = false

var _spring_arm: SpringArm3D
var _camera: Camera3D
var _mesh_root: Node3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _torso_mesh: MeshInstance3D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_setup_collision()
	_setup_visuals()
	_setup_camera()
	global_position = GameState.player_position


func _setup_collision() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)


func _setup_visuals() -> void:
	_mesh_root = Node3D.new()
	_mesh_root.name = "CharacterRig"
	add_child(_mesh_root)

	var app: Dictionary = GameState.appearance
	var j_arr: Array = app.get("jacket_color", [0.16, 0.48, 0.78])
	var a_arr: Array = app.get("accent_color", [0.95, 0.72, 0.24])
	var s_arr: Array = app.get("skin_color", [0.85, 0.68, 0.54])

	var mat_jacket := StandardMaterial3D.new()
	mat_jacket.albedo_color = Color(float(j_arr[0]), float(j_arr[1]), float(j_arr[2]))
	var mat_accent := StandardMaterial3D.new()
	mat_accent.albedo_color = Color(float(a_arr[0]), float(a_arr[1]), float(a_arr[2]))
	var mat_skin := StandardMaterial3D.new()
	mat_skin.albedo_color = Color(float(s_arr[0]), float(s_arr[1]), float(s_arr[2]))
	var mat_pants := StandardMaterial3D.new()
	mat_pants.albedo_color = Color(0.16, 0.19, 0.25)

	# Torso
	_torso_mesh = _make_box(Vector3(0.58, 0.68, 0.34), mat_jacket, Vector3(0.0, 1.05, 0.0))
	# Head
	_make_box(Vector3(0.38, 0.38, 0.38), mat_skin, Vector3(0.0, 1.62, 0.0))
	# Backpack / Briefcase
	_make_box(Vector3(0.40, 0.44, 0.16), mat_accent, Vector3(0.0, 1.08, 0.24))
	# Limbs
	_left_arm = _make_box(Vector3(0.18, 0.56, 0.18), mat_jacket, Vector3(-0.40, 1.02, 0.0))
	_right_arm = _make_box(Vector3(0.18, 0.56, 0.18), mat_jacket, Vector3(0.40, 1.02, 0.0))
	_left_leg = _make_box(Vector3(0.22, 0.64, 0.22), mat_pants, Vector3(-0.15, 0.36, 0.0))
	_right_leg = _make_box(Vector3(0.22, 0.64, 0.22), mat_pants, Vector3(0.15, 0.36, 0.0))


func _make_box(sz: Vector3, mat: StandardMaterial3D, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_mesh_root.add_child(mi)
	return mi


func _setup_camera() -> void:
	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "CameraArm"
	_spring_arm.position = Vector3(0.0, 1.55, 0.0)
	_spring_arm.spring_length = camera_distance
	_spring_arm.collision_mask = 1
	add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "PlayerCamera"
	_camera.current = true
	_camera.far = 260.0
	_spring_arm.add_child(_camera)
	_update_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if input_blocked:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging_camera = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			camera_distance = clampf(camera_distance - 1.0, 4.5, 20.0)
			_spring_arm.spring_length = camera_distance
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			camera_distance = clampf(camera_distance + 1.0, 4.5, 20.0)
			_spring_arm.spring_length = camera_distance
	elif event is InputEventMouseMotion and (_dragging_camera or Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED):
		var mm := event as InputEventMouseMotion
		camera_yaw -= mm.relative.x * 0.0055
		camera_pitch = clampf(camera_pitch - mm.relative.y * 0.0045, -1.15, -0.08)
		_update_camera_transform()
	elif event.is_action_pressed("interact") and _nearest_interactable != null:
		if _nearest_interactable.has_method("interact"):
			_nearest_interactable.interact(self)
	elif event.is_action_pressed("vehicle_toggle"):
		_handle_vehicle_toggle()


func _update_camera_transform() -> void:
	if _spring_arm != null:
		_spring_arm.rotation = Vector3(camera_pitch, camera_yaw, 0.0)


func _physics_process(delta: float) -> void:
	_scan_interactables()

	if input_blocked:
		velocity = Vector3.ZERO
		return

	if in_vehicle != null and is_instance_valid(in_vehicle):
		global_position = in_vehicle.global_position + Vector3(0.0, 0.6, 0.0)
		if not _dragging_camera:
			var veh_yaw: float = in_vehicle.rotation.y
			camera_yaw = lerp_angle(camera_yaw, veh_yaw, 2.4 * delta)
			_update_camera_transform()
		GameState.player_position = global_position
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var move_input := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var basis_yaw := Basis(Vector3.UP, camera_yaw)
	var direction: Vector3 = (basis_yaw * Vector3(move_input.x, 0.0, move_input.y)).normalized()

	var speed: float = SPRINT_SPEED if Input.is_action_pressed("sprint") else WALK_SPEED
	if direction.length() > 0.05:
		velocity.x = lerpf(velocity.x, direction.x * speed, 10.0 * delta)
		velocity.z = lerpf(velocity.z, direction.z * speed, 10.0 * delta)
		var target_angle: float = atan2(-direction.x, -direction.z)
		_mesh_root.rotation.y = lerp_angle(_mesh_root.rotation.y, target_angle, 12.0 * delta)
		_walk_phase += delta * (13.0 if Input.is_action_pressed("sprint") else 8.5)
		_animate_walk(_walk_phase)
	else:
		velocity.x = lerpf(velocity.x, 0.0, 12.0 * delta)
		velocity.z = lerpf(velocity.z, 0.0, 12.0 * delta)
		_animate_idle(delta)

	move_and_slide()
	global_position.x = clampf(global_position.x, -122.0, 122.0)
	global_position.z = clampf(global_position.z, -122.0, 162.0)
	GameState.player_position = global_position


func _animate_walk(phase: float) -> void:
	var swing: float = sin(phase) * 0.55
	_left_leg.rotation.x = swing
	_right_leg.rotation.x = -swing
	_left_arm.rotation.x = -swing * 0.8
	_right_arm.rotation.x = swing * 0.8


func _animate_idle(delta: float) -> void:
	_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 10.0 * delta)
	_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 10.0 * delta)
	_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, 10.0 * delta)
	_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, 10.0 * delta)


func _handle_vehicle_toggle() -> void:
	if in_vehicle != null and is_instance_valid(in_vehicle):
		in_vehicle.set_driver(null)
		global_position = in_vehicle.global_position + Vector3(2.2, 0.4, 0.0)
		in_vehicle = null
		_mesh_root.visible = true
		EventBus.toast_requested.emit("Exited Vehicle", "Walking on foot.", "info")
	elif _nearest_vehicle != null and is_instance_valid(_nearest_vehicle):
		in_vehicle = _nearest_vehicle
		in_vehicle.set_driver(self)
		_mesh_root.visible = false
		EventBus.toast_requested.emit("Mounted Vehicle", "Use WASD to drive, [F] to exit.", "info")


func _scan_interactables() -> void:
	var best_node: Node = null
	var best_dist: float = 4.6
	for node in get_tree().get_nodes_in_group("interactable"):
		if node is Node3D and is_instance_valid(node):
			var d: float = global_position.distance_to((node as Node3D).global_position)
			if d < best_dist:
				best_dist = d
				best_node = node
	_nearest_interactable = best_node

	var best_veh: Node3D = null
	var best_vdist: float = 5.0
	for v in get_tree().get_nodes_in_group("vehicles"):
		if v is Node3D and is_instance_valid(v):
			var d: float = global_position.distance_to((v as Node3D).global_position)
			if d < best_vdist:
				best_vdist = d
				best_veh = v as Node3D
	_nearest_vehicle = best_veh

	var prompt: String = ""
	if _nearest_interactable != null and _nearest_interactable.has_method("get_interact_prompt"):
		prompt = "[E] " + str(_nearest_interactable.get_interact_prompt())
	elif in_vehicle != null:
		var cargo_txt: String = " | Trunk: %d/%d" % [GameState.get_cargo_total(), GameState.get_vehicle_cargo_capacity()]
		prompt = "[F] Exit | [G] Gig Fare | [R] Radio | [H] Horn | [Space] Drift" + cargo_txt
	elif _nearest_vehicle != null:
		prompt = "[F] Drive " + str(_nearest_vehicle.get("vehicle_name"))
	EventBus.interaction_prompt_changed.emit(prompt)
