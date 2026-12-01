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
	elif prop_type == "gig_beacon":
		EventBus.vehicle_mission_updated.connect(_on_gig_updated)
		_on_gig_updated(GameState.vehicle_mission if not GameState.vehicle_mission.is_empty() else GameState.payphone_contract)
	elif prop_type == "billboard":
		EventBus.billboard_rented.connect(func(_d: String) -> void: _update_billboard_color())


func _build_visual() -> void:
	if prop_type in ["delivery_target", "gig_beacon"]:
		_beacon_mesh = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 1.8
		cyl.bottom_radius = 1.8
		cyl.height = 12.0
		_beacon_mesh.mesh = cyl
		var mat := StandardMaterial3D.new()
		var bcol := Color(0.22, 0.96, 0.56, 0.45) if prop_type == "delivery_target" else Color(0.22, 0.86, 1.0, 0.48)
		mat.albedo_color = bcol
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.emission_enabled = true
		mat.emission = bcol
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
		km.size = Vector3(4.5, 3.0, 4.5) if prop_type in ["spray_bay", "import_export"] else Vector3(1.8, 2.2, 1.4)
		kiosk.mesh = km
		var mat := StandardMaterial3D.new()
		if prop_type == "dealership":
			mat.albedo_color = Color(0.92, 0.32, 0.52)
		elif prop_type == "wholesale_dock":
			mat.albedo_color = Color(0.86, 0.58, 0.22)
		elif prop_type == "spray_bay":
			mat.albedo_color = Color(0.18, 0.78, 0.88)
		elif prop_type == "payphone":
			mat.albedo_color = Color(0.22, 0.62, 0.95)
		elif prop_type == "import_export":
			mat.albedo_color = Color(0.94, 0.68, 0.20)
		else:
			mat.albedo_color = Color(0.75, 0.22, 0.26)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 0.40
		kiosk.material_override = mat
		kiosk.position = Vector3(0.0, km.size.y * 0.5, 0.0)
		add_child(kiosk)

	var lbl := Label3D.new()
	lbl.text = prop_title
	lbl.position = Vector3(0.0, 4.0 if prop_type in ["spray_bay", "import_export"] else (3.2 if prop_type != "billboard" else 7.4), 0.0)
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


func _on_gig_updated(gig: Dictionary) -> void:
	if prop_type != "gig_beacon":
		return
	if gig.is_empty():
		visible = false
	else:
		visible = true
		var t_arr: Array = gig.get("target_pos", gig.get("pos", [0.0, 0.0, 0.0]))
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
		"spray_bay":
			return "Runway Spray & Tune ($85 — Repair, Respray & Clear Heat)"
		"payphone":
			return "Answer Ringing Street Payphone (Timed Gig Contract)"
		"import_export":
			return "Port Aurelia Import/Export Garage (Deliver Current Vehicle)"
		"gig_beacon":
			return "Complete Street Gig / Fare Drop-Off (+$)"
	return prop_title


func interact(player: Node) -> void:
	match prop_type:
		"dealership":
			EventBus.dealership_requested.emit()
		"wholesale_dock":
			EventBus.dock_picker_requested.emit(prop_title)
		"metromart_kiosk":
			LearningEngine.scout_competitor(district_id)
		"billboard":
			var r: Dictionary = LearningEngine.rent_billboard(district_id)
			if not r.get("ok", false):
				EventBus.toast_requested.emit("Billboard", str(r.get("error", "")), "info")
		"delivery_target":
			if not GameState.active_delivery.is_empty():
				LearningEngine.complete_concierge_delivery()
		"spray_bay":
			var veh: Node3D = player.get("in_vehicle")
			if veh == null:
				EventBus.toast_requested.emit("Drive Inside", "Board a vehicle [F] and pull up to Spray & Tune to respray!", "info")
				return
			if not GameState.spend_personal_cash(85.0, "Runway Spray & Tune"):
				EventBus.toast_requested.emit("Spray & Tune", "Need $85 for repair & respray.", "info")
				return
			var colors: Array = [Color(0.95, 0.36, 0.56), Color(0.22, 0.84, 0.88), Color(0.96, 0.76, 0.24), Color(0.32, 0.86, 0.52)]
			var new_col: Color = colors[randi() % colors.size()]
			if veh.has_method("repair_and_respray"):
				veh.repair_and_respray(new_col)
			GameState.clear_heat()
			AudioManager.play_sfx("milestone")
			EventBus.toast_requested.emit("Resprayed & Repaired!", "Vehicle 100% HP & Compliance Heat cleared!", "cash")
		"payphone":
			LearningEngine.start_payphone_contract(prop_title)
		"import_export":
			var veh: Node3D = player.get("in_vehicle")
			var vclass: String = str(veh.get("vehicle_class")) if veh != null else GameState.active_vehicle_type
			var r_ie: Dictionary = LearningEngine.deliver_import_export_vehicle(vclass)
			if not r_ie.get("ok", false):
				EventBus.toast_requested.emit("Import/Export Dock", str(r_ie.get("error", "")), "info")
		"gig_beacon":
			if not GameState.vehicle_mission.is_empty():
				LearningEngine.complete_vehicle_mission()
			elif not GameState.payphone_contract.is_empty():
				LearningEngine.complete_payphone_contract()
