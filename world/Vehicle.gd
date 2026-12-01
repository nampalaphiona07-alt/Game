extends CharacterBody3D
## Drivable stylized vehicle for traversing Runway City districts.

@export var vehicle_id: String = "scooter_starter"
@export var vehicle_name: String = "Volt E-Scooter"
@export var max_speed: float = 24.0
@export var accel: float = 26.0
@export var turn_speed: float = 2.6
@export var body_color: Color = Color(0.18, 0.72, 0.68)

var driver: Node3D = null
var _current_speed: float = 0.0


func _ready() -> void:
	add_to_group("vehicles")
	collision_layer = 4
	collision_mask = 1
	_build_mesh()


func _build_mesh() -> void:
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.4, 1.0, 2.6)
	col.shape = box
	col.position = Vector3(0.0, 0.55, 0.0)
	add_child(col)

	var mat_body := StandardMaterial3D.new()
	mat_body.albedo_color = body_color
	var mat_wheel := StandardMaterial3D.new()
	mat_wheel.albedo_color = Color(0.12, 0.13, 0.15)
	var mat_glass := StandardMaterial3D.new()
	mat_glass.albedo_color = Color(0.75, 0.90, 0.98)

	var chassis := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.3, 0.65, 2.4)
	chassis.mesh = bm
	chassis.material_override = mat_body
	chassis.position = Vector3(0.0, 0.55, 0.0)
	add_child(chassis)

	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.1, 0.55, 1.1)
	cab.mesh = cm
	cab.material_override = mat_glass
	cab.position = Vector3(0.0, 1.10, -0.1)
	add_child(cab)

	var wheel_offsets: Array = [
		Vector3(-0.68, 0.28, -0.82),
		Vector3(0.68, 0.28, -0.82),
		Vector3(-0.68, 0.28, 0.82),
		Vector3(0.68, 0.28, 0.82),
	]
	for w_pos in wheel_offsets:
		var wm := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.28
		cyl.bottom_radius = 0.28
		cyl.height = 0.20
		wm.mesh = cyl
		wm.material_override = mat_wheel
		wm.rotation.z = PI * 0.5
		wm.position = w_pos
		add_child(wm)


func set_driver(p_driver: Node3D) -> void:
	driver = p_driver


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta

	if driver == null or not is_instance_valid(driver):
		_current_speed = lerpf(_current_speed, 0.0, 6.0 * delta)
	else:
		var throttle: float = Input.get_axis("move_backward", "move_forward")
		var steer: float = Input.get_axis("move_right", "move_left")
		if absf(throttle) > 0.05:
			_current_speed = clampf(_current_speed + throttle * accel * delta, -max_speed * 0.45, max_speed)
		else:
			_current_speed = lerpf(_current_speed, 0.0, 3.2 * delta)
		if absf(_current_speed) > 0.5:
			var dir_sign: float = 1.0 if _current_speed >= 0.0 else -1.0
			rotation.y += steer * turn_speed * dir_sign * delta

	var forward: Vector3 = -global_transform.basis.z
	velocity.x = forward.x * _current_speed
	velocity.z = forward.z * _current_speed
	move_and_slide()
	global_position.x = clampf(global_position.x, -125.0, 125.0)
	global_position.z = clampf(global_position.z, -125.0, 185.0)
