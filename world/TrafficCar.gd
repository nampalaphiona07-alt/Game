extends Node3D
## Lightweight waypoint-cruising AI traffic vehicle along Runway City avenues.

var speed: float = 11.5
var waypoints: Array = []
var _wp_idx: int = 0
var body_color: Color = Color(0.85, 0.35, 0.35)


func setup_route(p_waypoints: Array, p_color: Color, p_speed: float = 11.5) -> void:
	waypoints = p_waypoints
	body_color = p_color
	speed = p_speed
	if not waypoints.is_empty():
		global_position = waypoints[0]


func _ready() -> void:
	_build_car_mesh()


func _build_car_mesh() -> void:
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = body_color
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.75, 0.90, 0.98)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.12, 0.13, 0.15)

	var chassis := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.6, 0.65, 3.4)
	chassis.mesh = cm
	chassis.material_override = bmat
	chassis.position = Vector3(0.0, 0.55, 0.0)
	add_child(chassis)

	var cabin := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(1.35, 0.55, 1.65)
	cabin.mesh = cbm
	cabin.material_override = gmat
	cabin.position = Vector3(0.0, 1.12, -0.1)
	add_child(cabin)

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


func _process(delta: float) -> void:
	if waypoints.size() < 2:
		return
	var target: Vector3 = waypoints[_wp_idx]
	var to_t: Vector3 = target - global_position
	to_t.y = 0.0
	if to_t.length() < 2.2:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		return
	var dir: Vector3 = to_t.normalized()
	global_position += dir * speed * delta
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 6.0 * delta)
