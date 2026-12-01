extends CharacterBody3D
## Solid AI traffic vehicle along Runway City avenues with forward braking detection.

var speed: float = 11.5
var waypoints: Array = []
var _wp_idx: int = 0
var body_color: Color = Color(0.85, 0.35, 0.35)
var _cur_speed: float = 0.0


func setup_route(p_waypoints: Array, p_color: Color, p_speed: float = 11.5) -> void:
	waypoints = p_waypoints
	body_color = p_color
	speed = p_speed
	if not waypoints.is_empty():
		global_position = waypoints[0]


func _ready() -> void:
	add_to_group("traffic_cars")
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

	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = body_color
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


func _physics_process(delta: float) -> void:
	if waypoints.size() < 2:
		return
	var target: Vector3 = waypoints[_wp_idx]
	var to_t: Vector3 = target - global_position
	to_t.y = 0.0
	if to_t.length() < 2.2:
		_wp_idx = (_wp_idx + 1) % waypoints.size()
		return
	var dir: Vector3 = to_t.normalized()
	var target_yaw: float = atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 6.0 * delta)

	# Brake if player vehicle or another traffic car is directly ahead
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
	_cur_speed = lerpf(_cur_speed, target_spd, 4.5 * delta)
	velocity.x = fwd.x * _cur_speed
	velocity.z = fwd.z * _cur_speed
	velocity.y = 0.0
	move_and_slide()
