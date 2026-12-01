extends Area3D
## GTA3-inspired 3D glowing street pickups & stunt jump ramps:
## - "briefcase": 12 Hidden Golden Briefcases (+$150 & safehouse milestones)
## - "heat_voucher": Compliance Star Voucher (-1 Heat Star)
## - "stunt_ramp": Sloped neon stunt ramp launching speeding vehicles!

var prop_kind: String = "briefcase"
var item_id: String = ""
var _mesh_node: Node3D
var _cooldown: float = 0.0


func setup_item(p_kind: String, p_id: String, p_pos: Vector3, yaw_deg: float = 0.0) -> void:
	prop_kind = p_kind
	item_id = p_id
	global_position = p_pos
	rotation_degrees.y = yaw_deg


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2 | 4
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	if prop_kind == "briefcase" and GameState.briefcases_collected.has(item_id):
		queue_free()
		return

	var col_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if prop_kind == "stunt_ramp":
		box.size = Vector3(5.2, 2.2, 7.0)
		col_shape.position = Vector3(0.0, 1.1, 0.0)
	else:
		box.size = Vector3(1.8, 2.0, 1.8)
		col_shape.position = Vector3(0.0, 1.0, 0.0)
	col_shape.shape = box
	add_child(col_shape)

	_mesh_node = Node3D.new()
	add_child(_mesh_node)

	if prop_kind == "stunt_ramp":
		var ramp_body := StaticBody3D.new()
		var rcol := CollisionShape3D.new()
		var rbox := BoxShape3D.new()
		rbox.size = Vector3(5.0, 0.4, 7.2)
		rcol.shape = rbox
		ramp_body.add_child(rcol)
		var rmesh := MeshInstance3D.new()
		rmesh.mesh = BoxMesh.new()
		(rmesh.mesh as BoxMesh).size = Vector3(5.0, 0.4, 7.2)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = Color(0.95, 0.62, 0.18)
		rmat.emission_enabled = true
		rmat.emission = Color(0.95, 0.45, 0.12)
		rmat.emission_energy_multiplier = 0.45
		rmesh.material_override = rmat
		ramp_body.add_child(rmesh)
		ramp_body.rotation_degrees.x = 18.0
		ramp_body.position = Vector3(0.0, 0.9, 0.0)
		add_child(ramp_body)
	elif prop_kind == "heat_voucher":
		var star := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.65
		sm.bottom_radius = 0.65
		sm.height = 0.22
		star.mesh = sm
		star.rotation_degrees.x = 90.0
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.24, 0.86, 1.0)
		smat.emission_enabled = true
		smat.emission = Color(0.24, 0.86, 1.0)
		smat.emission_energy_multiplier = 1.4
		star.material_override = smat
		star.position = Vector3(0.0, 1.1, 0.0)
		_mesh_node.add_child(star)
	else:
		# Spinning Golden Briefcase
		var bcase := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.95, 0.65, 0.34)
		bcase.mesh = bm
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(1.0, 0.84, 0.22)
		bmat.metallic = 0.8
		bmat.roughness = 0.2
		bmat.emission_enabled = true
		bmat.emission = Color(1.0, 0.78, 0.16)
		bmat.emission_energy_multiplier = 1.1
		bcase.material_override = bmat
		bcase.position = Vector3(0.0, 1.15, 0.0)
		_mesh_node.add_child(bcase)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	if _mesh_node != null and prop_kind != "stunt_ramp":
		_mesh_node.rotation.y += 2.2 * delta
		_mesh_node.position.y = sin(Time.get_ticks_msec() * 0.004) * 0.16


func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0:
		return
	if prop_kind == "briefcase":
		if body.name == "Player" or body.is_in_group("vehicles"):
			var res: Dictionary = LearningEngine.collect_briefcase(item_id)
			if res.get("ok", false):
				AudioManager.play_sfx("milestone")
				queue_free()
	elif prop_kind == "heat_voucher":
		if body.name == "Player" or body.is_in_group("vehicles"):
			if GameState.heat_level > 0:
				GameState.reduce_heat(1)
				AudioManager.play_sfx("cash")
				EventBus.toast_requested.emit("Compliance Cleared -1★", "Picked up Compliance Star Voucher!", "cash")
				_cooldown = 25.0
				visible = false
				await get_tree().create_timer(25.0).timeout
				if is_instance_valid(self):
					visible = true
	elif prop_kind == "stunt_ramp":
		if body.is_in_group("vehicles") and body.get("driver") != null:
			var spd: float = absf(float(body.get("_current_speed")))
			if spd >= 14.0:
				_cooldown = 3.0
				if body is CharacterBody3D:
					(body as CharacterBody3D).velocity.y = 12.5
				LearningEngine.record_stunt_jump(item_id)
				AudioManager.play_sfx("milestone")
