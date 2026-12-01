extends Node3D
## Interactive world street props:
## - "dealership": Runway Motors Car & Fleet Dealership
## - "wholesale_dock": Load wholesale crates straight into your vehicle trunk
## - "metromart_kiosk": Mystery-Shop rival MetroMart for 2x2 Matrix intel
## - "billboard": Rent a 5-day district awareness billboard
## - "delivery_target": Active Concierge MVP / Rush Delivery drop-off beacon

var prop_type: String = "billboard"
var district_id: String = "meridian_plaza"
var prop_title: String = "Street Terminal"
var _beacon_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()
	if prop_type == "delivery_target":
		EventBus.delivery_mission_updated.connect(_on_delivery_updated)
		_on_delivery_updated(GameState.active_delivery)
	elif prop_type == "billboard":
		EventBus.billboard_rented.connect(func(_d: String) -> void: _update_billboard_color())


func _build_visual() -> void:
	if prop_type == "delivery_target":
		_beacon_mesh = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.6
		cyl.bottom_radius = 1.6
		cyl.height = 12.0
		_beacon_mesh.mesh = cyl
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.22, 0.96, 0.56, 0.45)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = Color(0.22, 0.96, 0.56)
		_beacon_mesh.material_override = mat
		_beacon_mesh.position = Vector3(0.0, 6.0, 0.0)
		add_child(_beacon_mesh)
		return

	if prop_type == "billboard":
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.4, 5.5, 0.4)
		post.mesh = pm
		post.position = Vector3(0.0, 2.75, 0.0)
		add_child(post)

		_beacon_mesh = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(6.0, 2.8, 0.35)
		_beacon_mesh.mesh = bm
		_beacon_mesh.position = Vector3(0.0, 5.4, 0.0)
		add_child(_beacon_mesh)
		_update_billboard_color()
	else:
		var kiosk := MeshInstance3D.new()
		var km := BoxMesh.new()
		km.size = Vector3(1.8, 2.2, 1.4)
		kiosk.mesh = km
		var mat := StandardMaterial3D.new()
		if prop_type == "dealership":
			mat.albedo_color = Color(0.92, 0.32, 0.52)
		elif prop_type == "wholesale_dock":
			mat.albedo_color = Color(0.86, 0.58, 0.22)
		else:
			mat.albedo_color = Color(0.75, 0.22, 0.26)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 0.35
		kiosk.material_override = mat
		kiosk.position = Vector3(0.0, 1.1, 0.0)
		add_child(kiosk)

	var lbl := Label3D.new()
	lbl.text = prop_title
	lbl.position = Vector3(0.0, 3.2 if prop_type != "billboard" else 7.4, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 32
	add_child(lbl)


func _update_billboard_color() -> void:
	if _beacon_mesh == null:
		return
	var active: bool = int(GameState.rented_billboards.get(district_id, 0)) >= GameState.day
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.20, 0.85, 0.65) if active else Color(0.32, 0.38, 0.46)
	mat.emission_enabled = active
	mat.emission = Color(0.20, 0.85, 0.65)
	_beacon_mesh.material_override = mat


func _on_delivery_updated(deliv: Dictionary) -> void:
	if prop_type != "delivery_target":
		return
	if deliv.is_empty():
		visible = false
	else:
		visible = true
		var t_arr: Array = deliv.get("target_pos", [0.0, 0.0, 0.0])
		global_position = Vector3(float(t_arr[0]), 0.0, float(t_arr[2]))


func get_interact_prompt() -> String:
	match prop_type:
		"dealership":
			return "Open Runway Motors Dealership"
		"wholesale_dock":
			return "Load Wholesale Crates into Vehicle Trunk (-12% cost)"
		"metromart_kiosk":
			return "Mystery-Shop MetroMart Competitor (Unlock 2x2 Intel)"
		"billboard":
			return "Rent Street Billboard ($180 / 5 days Awareness)"
		"delivery_target":
			return "Complete Concierge MVP Delivery (+$)"
	return prop_title


func interact(_player: Node) -> void:
	match prop_type:
		"dealership":
			EventBus.dealership_requested.emit()
		"wholesale_dock":
			if BusinessEngine.businesses.is_empty():
				EventBus.toast_requested.emit("No Venture Yet", "Launch a business first so you know what wholesale crates to haul!", "info")
				return
			var gid: String = str(BusinessEngine.businesses[0].get("good_id", "organic_produce_box"))
			var res: Dictionary = BusinessEngine.buy_wholesale_to_trunk(gid, 10)
			if res.get("ok", false):
				EventBus.toast_requested.emit(
					"Trunk Loaded!",
					"Loaded %d x %s into trunk ($%.2f). Drive to your shop and press [E]!" % [int(res.get("qty", 0)), gid, float(res.get("cost", 0.0))],
					"cash"
				)
			else:
				EventBus.toast_requested.emit("Trunk Notice", str(res.get("error", "")), "info")
		"metromart_kiosk":
			LearningEngine.scout_competitor(district_id)
		"billboard":
			var r: Dictionary = LearningEngine.rent_billboard(district_id)
			if not r.get("ok", false):
				EventBus.toast_requested.emit("Billboard", str(r.get("error", "")), "info")
		"delivery_target":
			if not GameState.active_delivery.is_empty():
				LearningEngine.complete_concierge_delivery()
