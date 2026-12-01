extends Node3D
## Main 3D Open-World Runway City Builder & Simulation Coordinator.
## Procedurally constructs all 10 districts, roads, buildings, interiors,
## vehicles, NPCs, day-night lighting, weather, and HUD/UI integration.

const PlayerScript := preload("res://world/Player.gd")
const VehicleScript := preload("res://world/Vehicle.gd")
const NPCAgentScript := preload("res://world/NPCAgent.gd")
const PortalScript := preload("res://world/BuildingPortal.gd")
const VenturePlotScript := preload("res://world/VenturePlot.gd")
const StreetPropScript := preload("res://world/StreetProp.gd")
const TrafficCarScript := preload("res://world/TrafficCar.gd")
const CollectibleScript := preload("res://world/CollectibleProp.gd")
const TexFactory := preload("res://world/TextureFactory.gd")
const HUDScene := preload("res://scenes/ui/WorldHUD.tscn")

var player: CharacterBody3D
var hud: CanvasLayer
var _world_root: Node3D
var _interior_root: Node3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _rain_particles: GPUParticles3D

var _streetlamps: Array = []
var _building_window_mats: Array = []
var _interior_props_root: Node3D
var _in_interior: bool = false
var _saved_exterior_pos: Vector3 = Vector3.ZERO
var _hour_timer: float = 0.0
var _ui_modal_open: bool = false


func _ready() -> void:
	add_to_group("town_map")
	_setup_environment_and_lighting()
	_world_root = Node3D.new()
	_world_root.name = "CityExterior"
	add_child(_world_root)

	_interior_root = Node3D.new()
	_interior_root.name = "InteriorStage"
	_interior_root.position = Vector3(0.0, -45.0, 0.0)
	add_child(_interior_root)

	_build_ground_and_roads()
	_build_city_landmarks()
	_build_districts_and_buildings()
	_build_venture_plots_and_street_props()
	_build_vehicles()
	_build_traffic_cars()
	_build_npcs()
	_build_interior_room_template()

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)

	hud = HUDScene.instantiate()
	add_child(hud)

	EventBus.settings_changed.connect(_apply_graphics_settings)
	EventBus.ui_panel_requested.connect(_on_ui_panel_requested)
	_apply_graphics_settings()
	AudioManager.start_music()
	MissionEngine.evaluate_progress()
	_update_player_district()


func _setup_environment_and_lighting() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.78, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.64, 0.72)
	env.ambient_light_energy = 0.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.85, 0.94)
	env.fog_density = 0.0022
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight"
	_sun_light.shadow_enabled = true
	_sun_light.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	add_child(_sun_light)

	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "WeatherRain"
	_rain_particles.amount = 350
	_rain_particles.lifetime = 1.1
	_rain_particles.emitting = false
	var proc_mat := ParticleProcessMaterial.new()
	proc_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc_mat.emission_box_extents = Vector3(32.0, 1.0, 32.0)
	proc_mat.direction = Vector3(0.0, -1.0, 0.0)
	proc_mat.initial_velocity_min = 18.0
	proc_mat.initial_velocity_max = 24.0
	_rain_particles.process_material = proc_mat
	var drop_mesh := BoxMesh.new()
	drop_mesh.size = Vector3(0.04, 0.45, 0.04)
	_rain_particles.draw_pass_1 = drop_mesh
	_rain_particles.position = Vector3(0.0, 22.0, 0.0)
	add_child(_rain_particles)


func _build_ground_and_roads() -> void:
	# Base terrain slab
	var ground_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box_col := BoxShape3D.new()
	box_col.size = Vector3(320.0, 1.0, 380.0)
	col.shape = box_col
	col.position = Vector3(0.0, -0.5, 25.0)
	ground_body.add_child(col)

	var ground_mesh := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(320.0, 1.0, 380.0)
	ground_mesh.mesh = gm
	ground_mesh.material_override = TexFactory.get_material("grass", Color(0.30, 0.54, 0.34))
	ground_mesh.position = Vector3(0.0, -0.5, 25.0)
	ground_body.add_child(ground_mesh)
	_world_root.add_child(ground_body)

	# Harbor ocean strip beyond Port Aurelia
	var water := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(340.0, 0.4, 80.0)
	water.mesh = wm
	water.material_override = TexFactory.get_material("water", Color(0.14, 0.48, 0.72))
	water.position = Vector3(0.0, -0.25, 200.0)
	_world_root.add_child(water)

	# Paved avenues forming the interconnected city grid
	var road_mat: StandardMaterial3D = TexFactory.get_material("asphalt", Color(0.2, 0.2, 0.22))
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.95, 0.85, 0.35)

	var road_coords: Array = [-105.0, -36.0, 36.0, 108.0]
	for rz in road_coords:
		_add_road_strip(Vector3(0.0, 0.02, rz), Vector3(250.0, 0.04, 10.0), road_mat, stripe_mat, true)
	for rx in [-105.0, -36.0, 36.0, 108.0]:
		_add_road_strip(Vector3(rx, 0.02, 28.0), Vector3(10.0, 0.04, 270.0), road_mat, stripe_mat, false)

	# Streetlamps, crosswalks & benches along central avenues
	for rx in [-36.0, 36.0]:
		for rz in [-70.0, 0.0, 72.0, 130.0]:
			_add_streetlamp(Vector3(rx + 6.5, 0.0, rz + 6.5))
			_add_crosswalk(Vector3(rx, 0.03, rz))
			_add_street_bench(Vector3(rx - 6.8, 0.0, rz + 8.0))


func _add_crosswalk(pos: Vector3) -> void:
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.95, 0.96, 0.98)
	for i in range(-2, 3):
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.1, 0.03, 4.2)
		bar.mesh = bm
		bar.material_override = wmat
		bar.position = pos + Vector3(float(i) * 1.9, 0.02, 0.0)
		_world_root.add_child(bar)


func _add_street_bench(pos: Vector3) -> void:
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.55, 0.34, 0.18)
	var seat := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(2.2, 0.45, 0.75)
	seat.mesh = sm
	seat.material_override = bmat
	seat.position = pos + Vector3(0.0, 0.35, 0.0)
	_world_root.add_child(seat)


func _build_city_landmarks() -> void:
	# 1. Meridian Plaza Illuminated Neon Fountain
	var f_base := MeshInstance3D.new()
	var fbm := CylinderMesh.new()
	fbm.top_radius = 4.2
	fbm.bottom_radius = 4.6
	fbm.height = 0.7
	f_base.mesh = fbm
	f_base.material_override = TexFactory.get_material("sidewalk", Color(0.88, 0.88, 0.92))
	f_base.position = Vector3(0.0, 0.35, 0.0)
	_world_root.add_child(f_base)

	var f_col := MeshInstance3D.new()
	var fcm := CylinderMesh.new()
	fcm.top_radius = 0.7
	fcm.bottom_radius = 1.2
	fcm.height = 3.2
	f_col.mesh = fcm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.22, 0.88, 0.96)
	fmat.emission_enabled = true
	fmat.emission = Color(0.22, 0.88, 0.96)
	fmat.emission_energy_multiplier = 1.1
	f_col.material_override = fmat
	f_col.position = Vector3(0.0, 1.8, 0.0)
	_world_root.add_child(f_col)

	# 2. Port Aurelia Coastal Lighthouse & Harbor Crane
	var lh_pos := Vector3(52.0, 0.0, 162.0)
	var tower := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 1.2
	tm.bottom_radius = 2.0
	tm.height = 14.0
	tower.mesh = tm
	tower.material_override = TexFactory.get_material("facade_stucco", Color(0.98, 0.95, 0.92))
	tower.position = lh_pos + Vector3(0.0, 7.0, 0.0)
	_world_root.add_child(tower)

	var beacon := MeshInstance3D.new()
	var bbm := CylinderMesh.new()
	bbm.top_radius = 1.1
	bbm.bottom_radius = 1.1
	bbm.height = 1.6
	beacon.mesh = bbm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.86, 0.32)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.82, 0.25)
	bmat.emission_energy_multiplier = 1.6
	beacon.material_override = bmat
	beacon.position = lh_pos + Vector3(0.0, 14.6, 0.0)
	_world_root.add_child(beacon)

	var crane_mat := StandardMaterial3D.new()
	crane_mat.albedo_color = Color(0.92, 0.54, 0.14)
	var crane_mast := MeshInstance3D.new()
	var cmm := BoxMesh.new()
	cmm.size = Vector3(1.2, 16.0, 1.2)
	crane_mast.mesh = cmm
	crane_mast.material_override = crane_mat
	crane_mast.position = Vector3(-52.0, 8.0, 158.0)
	_world_root.add_child(crane_mast)

	var crane_arm := MeshInstance3D.new()
	var cam := BoxMesh.new()
	cam.size = Vector3(16.0, 1.0, 1.2)
	crane_arm.mesh = cam
	crane_arm.material_override = crane_mat
	crane_arm.position = Vector3(-46.0, 15.6, 158.0)
	_world_root.add_child(crane_arm)


func _add_road_strip(pos: Vector3, sz: Vector3, rmat: StandardMaterial3D, smat: StandardMaterial3D, horizontal: bool) -> void:
	var road := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = sz
	road.mesh = rm
	road.material_override = rmat
	road.position = pos
	_world_root.add_child(road)

	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(sz.x - 4.0, 0.05, 0.35) if horizontal else Vector3(0.35, 0.05, sz.z - 4.0)
	stripe.mesh = sm
	stripe.material_override = smat
	stripe.position = pos + Vector3(0.0, 0.01, 0.0)
	_world_root.add_child(stripe)


func _add_streetlamp(pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.12
	pm.bottom_radius = 0.16
	pm.height = 5.0
	pole.mesh = pm
	pole.position = pos + Vector3(0.0, 2.5, 0.0)
	_world_root.add_child(pole)

	var bulb := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.32
	bulb.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.92, 0.65)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.85, 0.45)
	mat.emission_energy_multiplier = 0.2
	bulb.material_override = mat
	bulb.position = pos + Vector3(0.0, 5.1, 0.0)
	_world_root.add_child(bulb)
	_streetlamps.append(mat)


func _build_districts_and_buildings() -> void:
	for dist in DataManager.districts:
		var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
		var s_arr: Array = dist.get("size", [60.0, 60.0])
		var col_arr: Array = dist.get("color", [0.5, 0.5, 0.5])
		var center := Vector3(float(c_arr[0]), 0.0, float(c_arr[2]))

		# District plaza pad
		var pad := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(float(s_arr[0]) - 8.0, 0.08, float(s_arr[1]) - 8.0)
		pad.mesh = pm
		var pad_col := Color(float(col_arr[0]), float(col_arr[1]), float(col_arr[2])).lerp(Color(0.84, 0.84, 0.82), 0.52)
		var pad_key: String = "farm_rows" if dist.get("type", "") == "agriculture" else "sidewalk"
		pad.material_override = TexFactory.get_material(pad_key, pad_col)
		pad.position = center + Vector3(0.0, 0.04, 0.0)
		_world_root.add_child(pad)

		# District banner label
		var dlbl := Label3D.new()
		dlbl.text = str(dist.get("name", ""))
		dlbl.position = center + Vector3(0.0, 14.0, 0.0)
		dlbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		dlbl.font_size = 56
		dlbl.modulate = Color(1.0, 0.96, 0.85)
		_world_root.add_child(dlbl)

		# Trees & Coastal Palm Trees
		var dtype: String = str(dist.get("type", ""))
		if dtype in ["residential", "education_park", "agriculture", "local_market", "port_transit_conference"]:
			for i in range(4):
				var offset := Vector3(-18.0 + i * 12.0, 0.0, 22.0)
				if dtype in ["local_market", "port_transit_conference"]:
					_add_palm_tree(center + offset)
				else:
					_add_tree(center + offset)

		# Buildings in district
		for b in dist.get("buildings", []):
			_build_single_building(b, Color(float(col_arr[0]), float(col_arr[1]), float(col_arr[2])))


func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 0.35
	tm.height = 2.4
	trunk.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.42, 0.28, 0.16)
	trunk.material_override = tmat
	trunk.position = pos + Vector3(0.0, 1.2, 0.0)
	_world_root.add_child(trunk)

	var crown := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 1.65
	crown.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.22, 0.56, 0.28)
	crown.material_override = cmat
	crown.position = pos + Vector3(0.0, 3.2, 0.0)
	_world_root.add_child(crown)


func _add_palm_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.16
	tm.bottom_radius = 0.28
	tm.height = 4.6
	trunk.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.50, 0.36, 0.22)
	trunk.material_override = tmat
	trunk.position = pos + Vector3(0.0, 2.3, 0.0)
	_world_root.add_child(trunk)

	for angle_i in range(4):
		var frond := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(2.4, 0.14, 0.55)
		frond.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.20, 0.64, 0.32)
		frond.material_override = fmat
		frond.position = pos + Vector3(0.0, 4.6, 0.0)
		frond.rotation.y = float(angle_i) * (PI * 0.5) + 0.4
		frond.rotation.z = -0.25
		_world_root.add_child(frond)


func _build_venture_plots_and_street_props() -> void:
	for pcfg in DataManager.plots:
		var plot := VenturePlotScript.new()
		plot.setup_plot(pcfg)
		_world_root.add_child(plot)

	# Runway Motors Dealership near Oakwood/Meridian avenue
	var dealer := StreetPropScript.new()
	dealer.prop_type = "dealership"
	dealer.prop_title = "Runway Motors Dealership"
	dealer.position = Vector3(-28.0, 0.0, -30.0)
	_world_root.add_child(dealer)

	# Wholesale Trunk Loading Docks (Ironworks & Sunvalley)
	var dock1 := StreetPropScript.new()
	dock1.prop_type = "wholesale_dock"
	dock1.district_id = "ironworks_industrial"
	dock1.prop_title = "Ironworks Trunk Loading Dock"
	dock1.position = Vector3(-16.0, 0.0, 46.0)
	_world_root.add_child(dock1)

	var dock2 := StreetPropScript.new()
	dock2.prop_type = "wholesale_dock"
	dock2.district_id = "sunvalley_farms"
	dock2.prop_title = "Sunvalley Trunk Loading Dock"
	dock2.position = Vector3(-62.0, 0.0, 62.0)
	_world_root.add_child(dock2)

	# MetroMart Mystery-Shop Inspection Kiosk
	var mm := StreetPropScript.new()
	mm.prop_type = "metromart_kiosk"
	mm.district_id = "meridian_plaza"
	mm.prop_title = "MetroMart Rival Storefront"
	mm.position = Vector3(-24.0, 0.0, -4.0)
	_world_root.add_child(mm)

	# Street Billboards in Key Districts
	var bb_specs: Array = [
		["harborfront_market", "Harborfront Billboard", Vector3(26.0, 0.0, -44.0)],
		["meridian_plaza", "Meridian Plaza Billboard", Vector3(26.0, 0.0, 26.0)],
		["oakwood_commons", "Oakwood Avenue Billboard", Vector3(-44.0, 0.0, -44.0)],
		["polytech_campus", "Polytech Campus Billboard", Vector3(-44.0, 0.0, 26.0)],
	]
	for spec in bb_specs:
		var bb := StreetPropScript.new()
		bb.prop_type = "billboard"
		bb.district_id = spec[0]
		bb.prop_title = spec[1]
		bb.position = spec[2]
		_world_root.add_child(bb)

	# Concierge Delivery Drop-Off Beacon (tracks active delivery dynamically)
	var deliv_target := StreetPropScript.new()
	deliv_target.prop_type = "delivery_target"
	deliv_target.prop_title = "Concierge Delivery Drop-Off"
	_world_root.add_child(deliv_target)

	# GTA3-Style Street Gig / Payphone Beacon
	var gig_target := StreetPropScript.new()
	gig_target.prop_type = "gig_beacon"
	gig_target.prop_title = "Gig Drop-Off Ring"
	_world_root.add_child(gig_target)

	# Runway Spray & Tune Garages (Pay 'n' Spray equivalent)
	for sb_pos in [Vector3(-12.0, 0.0, -48.0), Vector3(46.0, 0.0, 46.0)]:
		var sb := StreetPropScript.new()
		sb.prop_type = "spray_bay"
		sb.prop_title = "Runway Spray & Tune ($85)"
		sb.position = sb_pos
		_world_root.add_child(sb)

	# Street Payphone Mission Kiosks
	var phone_specs: Array = [
		["Oakwood Payphone", Vector3(-84.0, 0.0, -46.0)],
		["Harborfront Payphone", Vector3(48.0, 0.0, -46.0)],
		["Meridian Alley Payphone", Vector3(14.0, 0.0, 18.0)],
	]
	for pspec in phone_specs:
		var pp := StreetPropScript.new()
		pp.prop_type = "payphone"
		pp.prop_title = pspec[0]
		pp.position = pspec[1]
		_world_root.add_child(pp)

	# Port Aurelia Import/Export Vehicle Garage
	var ie := StreetPropScript.new()
	ie.prop_type = "import_export"
	ie.prop_title = "Port Aurelia Import/Export Garage"
	ie.position = Vector3(-42.0, 0.0, 148.0)
	_world_root.add_child(ie)

	# 12 Hidden Golden Briefcases across alleys & landmarks
	var case_coords: Array = [
		Vector3(-96.0, 0.0, -96.0), Vector3(-56.0, 0.0, -82.0), Vector3(18.0, 0.0, -88.0),
		Vector3(88.0, 0.0, -76.0), Vector3(-88.0, 0.0, -14.0), Vector3(-16.0, 0.0, -16.0),
		Vector3(24.0, 0.0, 22.0), Vector3(88.0, 0.0, 16.0), Vector3(-88.0, 0.0, 86.0),
		Vector3(16.0, 0.0, 84.0), Vector3(54.0, 0.0, 158.0), Vector3(-54.0, 0.0, 156.0),
	]
	for ci in range(case_coords.size()):
		var bc := CollectibleScript.new()
		bc.setup_item("briefcase", "case_%d" % (ci + 1), case_coords[ci])
		_world_root.add_child(bc)

	# 4 Compliance Star Vouchers (clear -1 Heat Star)
	for vi in range(4):
		var v_coords: Array = [Vector3(-48.0, 0.0, -18.0), Vector3(42.0, 0.0, -18.0), Vector3(-28.0, 0.0, 82.0), Vector3(28.0, 0.0, 140.0)]
		var hv := CollectibleScript.new()
		hv.setup_item("heat_voucher", "voucher_%d" % vi, v_coords[vi])
		_world_root.add_child(hv)

	# 6 Neon Stunt Jump Ramps along avenues & harbor
	var ramp_specs: Array = [
		["jump_1", Vector3(-36.0, 0.0, -70.0), 0.0],
		["jump_2", Vector3(36.0, 0.0, -70.0), 180.0],
		["jump_3", Vector3(0.0, 0.0, -36.0), 90.0],
		["jump_4", Vector3(0.0, 0.0, 36.0), -90.0],
		["jump_5", Vector3(-36.0, 0.0, 122.0), 0.0],
		["jump_6", Vector3(36.0, 0.0, 122.0), 180.0],
	]
	for rspec in ramp_specs:
		var sr := CollectibleScript.new()
		sr.setup_item("stunt_ramp", rspec[0], rspec[1], rspec[2])
		_world_root.add_child(sr)


func _build_vehicles() -> void:
	var starter := VehicleScript.new()
	starter.vehicle_id = "player_fleet"
	starter.vehicle_name = "Volt E-Scooter"
	starter.vehicle_class = "scooter"
	starter.position = Vector3(-63.0, 0.2, -62.0)
	_world_root.add_child(starter)

	var van := VehicleScript.new()
	van.vehicle_id = "delivery_van"
	van.vehicle_name = "Meridian Delivery Van"
	van.vehicle_class = "van"
	van.max_speed = 28.0
	van.body_color = Color(0.94, 0.64, 0.22)
	van.position = Vector3(-34.0, 0.2, 128.0)
	_world_root.add_child(van)


func _build_traffic_cars() -> void:
	var loop_outer: Array = [
		Vector3(-34.0, 0.1, -34.0),
		Vector3(34.0, 0.1, -34.0),
		Vector3(34.0, 0.1, 34.0),
		Vector3(-34.0, 0.1, 34.0),
	]
	var loop_wide: Array = [
		Vector3(-103.0, 0.1, -103.0),
		Vector3(103.0, 0.1, -103.0),
		Vector3(103.0, 0.1, 103.0),
		Vector3(-103.0, 0.1, 103.0),
	]
	var colors: Array = [
		Color(0.92, 0.34, 0.44),
		Color(0.24, 0.72, 0.88),
		Color(0.95, 0.78, 0.28),
		Color(0.45, 0.78, 0.48),
	]
	for i in range(4):
		var tc := TrafficCarScript.new()
		var shifted: Array = loop_outer.slice(i) + loop_outer.slice(0, i)
		tc.setup_route(shifted, colors[i % colors.size()], 11.0 + float(i))
		_world_root.add_child(tc)
	for j in range(4):
		var tc2 := TrafficCarScript.new()
		var shifted2: Array = loop_wide.slice(j) + loop_wide.slice(0, j)
		tc2.setup_route(shifted2, colors[(j + 2) % colors.size()], 13.5 + float(j))
		_world_root.add_child(tc2)

	# 2 Compliance Patrol Cruisers (patrol avenues; pursue when Heat >= 1)
	for p_i in range(2):
		var patrol := TrafficCarScript.new()
		var p_route: Array = loop_outer.slice(p_i * 2) + loop_outer.slice(0, p_i * 2)
		patrol.setup_route(p_route, Color(0.14, 0.22, 0.42), 12.0, true)
		_world_root.add_child(patrol)


func _build_single_building(b: Dictionary, tint: Color) -> void:
	var p_arr: Array = b.get("pos", [0.0, 0.0, 0.0])
	var sz_arr: Array = b.get("size", [14.0, 10.0, 14.0])
	var pos := Vector3(float(p_arr[0]), 0.0, float(p_arr[2]))
	var sz := Vector3(float(sz_arr[0]), float(sz_arr[1]), float(sz_arr[2]))
	var bname: String = str(b.get("name", "Building"))
	var interior_id: String = str(b.get("interior_id", ""))
	var purpose: String = str(b.get("purpose", ""))

	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = sz
	col.shape = box
	col.position = Vector3(0.0, sz.y * 0.5, 0.0)
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mesh.mesh = bm
	var base_tint := tint.lerp(Color(0.92, 0.93, 0.96), 0.35)
	var facade_type: String = "facade_stucco"
	if sz.y >= 14.0:
		facade_type = "facade_glass"
	elif "industrial" in purpose or "warehouse" in purpose or "resource" in purpose:
		facade_type = "facade_industrial"
	elif "home" in purpose or "storefront" in purpose:
		facade_type = "facade_brick"
	mesh.material_override = TexFactory.get_material(facade_type, base_tint)
	mesh.position = Vector3(0.0, sz.y * 0.5, 0.0)
	body.add_child(mesh)

	# Vice-Coast Rooftop Neon Trim Accent
	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(sz.x + 0.25, 0.38, sz.z + 0.25)
	trim.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = tint.lightened(0.25)
	tmat.emission_enabled = true
	tmat.emission = tint.lightened(0.15)
	tmat.emission_energy_multiplier = 0.35
	trim.material_override = tmat
	trim.position = Vector3(0.0, sz.y - 0.3, 0.0)
	body.add_child(trim)
	_building_window_mats.append(tmat)

	# Glowing window strip
	var win := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(sz.x * 0.88, sz.y * 0.22, sz.z + 0.12)
	win.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.75, 0.88, 0.98)
	wmat.emission_enabled = true
	wmat.emission = Color(0.95, 0.85, 0.55)
	wmat.emission_energy_multiplier = 0.15
	win.material_override = wmat
	win.position = Vector3(0.0, sz.y * 0.62, 0.0)
	body.add_child(win)
	_building_window_mats.append(wmat)

	var sign_lbl := Label3D.new()
	sign_lbl.text = bname
	sign_lbl.position = Vector3(0.0, sz.y + 1.6, 0.0)
	sign_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_lbl.font_size = 38
	body.add_child(sign_lbl)
	_world_root.add_child(body)

	# Door portal in front of building (+Z face)
	var portal := PortalScript.new()
	if purpose == "home_rest_save":
		portal.portal_type = "rest_bed"
	else:
		portal.portal_type = "enter"
	portal.target_interior_id = interior_id
	portal.building_name = bname
	portal.purpose = purpose
	portal.position = pos + Vector3(0.0, 0.0, sz.z * 0.5 + 1.6)
	_world_root.add_child(portal)


func _build_npcs() -> void:
	for cfg in DataManager.named_npcs:
		var npc := NPCAgentScript.new()
		npc.setup_npc(cfg, true)
		_world_root.add_child(npc)

	var budget: int = int(GameState.settings.get("npc_budget", 24))
	var archetypes: Array = DataManager.citizen_archetypes
	var dist_count: int = DataManager.districts.size()
	if archetypes.is_empty() or dist_count == 0:
		return
	for i in range(budget):
		var dist: Dictionary = DataManager.districts[i % dist_count]
		var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
		var arch: Dictionary = archetypes[i % archetypes.size()]
		var angle: float = float(i) * 1.7
		var spawn_x: float = float(c_arr[0]) + cos(angle) * 14.0
		var spawn_z: float = float(c_arr[2]) + sin(angle) * 14.0
		var citizen_cfg: Dictionary = {
			"id": "citizen_%d" % i,
			"name": "%s Shopper" % str(arch.get("segment", "Local")).capitalize().replace("_", " "),
			"role": "customer",
			"district": dist.get("id", "oakwood_commons"),
			"pos": [spawn_x, 0.0, spawn_z],
			"color": [0.42, 0.70, 0.56],
			"dialogue_id": "dlg_customer_discovery",
		}
		var npc := NPCAgentScript.new()
		npc.setup_npc(citizen_cfg, false)
		_world_root.add_child(npc)


func _build_interior_room_template() -> void:
	var floor_body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(24.0, 1.0, 24.0)
	col.shape = box
	col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(col)

	var fmesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(24.0, 1.0, 24.0)
	fmesh.mesh = bm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.84, 0.80, 0.72)
	fmesh.material_override = fmat
	fmesh.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(fmesh)
	_interior_root.add_child(floor_body)

	# Four walls
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.92, 0.94, 0.96)
	var wall_specs: Array = [
		[Vector3(0.0, 3.0, -12.0), Vector3(24.0, 6.0, 0.6)],
		[Vector3(0.0, 3.0, 12.0), Vector3(24.0, 6.0, 0.6)],
		[Vector3(-12.0, 3.0, 0.0), Vector3(0.6, 6.0, 24.0)],
		[Vector3(12.0, 3.0, 0.0), Vector3(0.6, 6.0, 24.0)],
	]
	for w in wall_specs:
		var wb := StaticBody3D.new()
		wb.position = w[0]
		var wc := CollisionShape3D.new()
		var wbox := BoxShape3D.new()
		wbox.size = w[1]
		wc.shape = wbox
		wb.add_child(wc)
		var wm := MeshInstance3D.new()
		var wbm := BoxMesh.new()
		wbm.size = w[1]
		wm.mesh = wbm
		wm.material_override = wall_mat
		wb.add_child(wm)
		_interior_root.add_child(wb)

	# Interior light
	var ilight := OmniLight3D.new()
	ilight.position = Vector3(0.0, 5.0, 0.0)
	ilight.omni_range = 24.0
	ilight.light_energy = 1.6
	_interior_root.add_child(ilight)

	# Exit doorway
	var exit_portal := PortalScript.new()
	exit_portal.portal_type = "exit"
	exit_portal.position = Vector3(0.0, 0.0, 9.5)
	_interior_root.add_child(exit_portal)

	# Strategy Board Terminal inside interior
	var strat_term := PortalScript.new()
	strat_term.portal_type = "terminal"
	strat_term.building_name = "Strategy Board Terminal"
	strat_term.terminal_panel = "strategy_board"
	strat_term.position = Vector3(-5.0, 0.0, -5.0)
	_interior_root.add_child(strat_term)

	# Business Operations Terminal inside interior
	var biz_term := PortalScript.new()
	biz_term.portal_type = "terminal"
	biz_term.building_name = "Enterprise Operations Desk"
	biz_term.terminal_panel = "business_hub"
	biz_term.position = Vector3(5.0, 0.0, -5.0)
	_interior_root.add_child(biz_term)

	_interior_props_root = Node3D.new()
	_interior_root.add_child(_interior_props_root)


func _rebuild_interior_props(interior_id: String, building_name: String) -> void:
	if _interior_props_root == null:
		return
	for ch in _interior_props_root.get_children():
		ch.queue_free()

	var banner := Label3D.new()
	banner.text = building_name.to_upper()
	banner.position = Vector3(0.0, 4.4, -10.8)
	banner.font_size = 44
	banner.modulate = Color(0.95, 0.90, 0.45)
	_interior_props_root.add_child(banner)

	var accent := Color(0.24, 0.68, 0.88)
	if interior_id == "apex_bank":
		accent = Color(0.88, 0.72, 0.24)
		_add_interior_box(Vector3(8.0, 1.2, 1.6), Color(0.28, 0.22, 0.16), Vector3(0.0, 0.6, -7.8))  # Teller counter
		_add_interior_box(Vector3(3.2, 3.2, 0.8), Color(0.45, 0.48, 0.54), Vector3(0.0, 1.6, -11.2))  # Vault door
	elif interior_id == "catalyst_lab":
		accent = Color(0.22, 0.88, 0.66)
		_add_interior_box(Vector3(6.5, 1.0, 1.8), Color(0.22, 0.28, 0.34), Vector3(0.0, 0.5, -2.5))  # Lab workbench
		_add_interior_box(Vector3(1.4, 2.4, 1.4), accent, Vector3(0.0, 1.2, -8.5), true)  # Prototype core
	elif interior_id == "expo_hall":
		accent = Color(0.92, 0.36, 0.62)
		_add_interior_box(Vector3(10.0, 0.8, 4.0), Color(0.18, 0.22, 0.32), Vector3(0.0, 0.4, -7.5))  # Demo stage
		_add_interior_box(Vector3(1.2, 1.5, 0.8), accent, Vector3(0.0, 1.55, -6.5), true)  # Podium
	elif interior_id == "city_hall":
		accent = Color(0.32, 0.62, 0.92)
		_add_interior_box(Vector3(7.0, 1.1, 1.4), Color(0.45, 0.32, 0.20), Vector3(0.0, 0.55, -7.5))  # Permit counter
	else:
		# Venture Incubator / Loft: Whiteboard + Pitch Table
		_add_interior_box(Vector3(6.0, 2.4, 0.2), Color(0.95, 0.97, 0.99), Vector3(0.0, 2.4, -11.4))  # Whiteboard
		_add_interior_box(Vector3(4.5, 0.9, 2.2), accent, Vector3(0.0, 0.45, -1.5))


func _add_interior_box(sz: Vector3, col: Color, pos: Vector3, glowing: bool = false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	if glowing:
		mat.emission_enabled = true
		mat.emission = col
		mat.emission_energy_multiplier = 0.9
	mi.material_override = mat
	mi.position = pos
	_interior_props_root.add_child(mi)


func enter_interior(interior_id: String, building_name: String, purpose: String, exterior_pos: Vector3) -> void:
	if interior_id.is_empty():
		EventBus.toast_requested.emit(building_name, "District site active: " + purpose.replace("_", " "), "info")
		return
	if player.in_vehicle != null:
		EventBus.toast_requested.emit("Exit Vehicle First", "Press [F] before entering buildings.", "info")
		return
	_saved_exterior_pos = exterior_pos
	_in_interior = true
	_rebuild_interior_props(interior_id, building_name)
	player.global_position = _interior_root.global_position + Vector3(0.0, 1.0, 6.5)
	EventBus.interior_entered.emit(interior_id, building_name)
	EventBus.toast_requested.emit("Entered " + building_name, "Use terminals inside or [E] at the exit door.", "info")


func exit_interior() -> void:
	if not _in_interior:
		return
	_in_interior = false
	player.global_position = _saved_exterior_pos + Vector3(0.0, 0.3, 1.2)
	EventBus.interior_exited.emit()


func teleport_to_district(district_id: String) -> void:
	if _in_interior:
		exit_interior()
	var dist: Dictionary = DataManager.get_district(district_id)
	if dist.is_empty():
		return
	var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
	player.global_position = Vector3(float(c_arr[0]), 1.2, float(c_arr[2]) + 16.0)
	_update_player_district()
	EventBus.toast_requested.emit("Arrived", str(dist.get("name", district_id)), "info")


func _process(delta: float) -> void:
	if _ui_modal_open:
		return
	if not GameState.active_delivery.is_empty():
		var left: float = float(GameState.active_delivery.get("time_left", 0.0)) - delta
		GameState.active_delivery["time_left"] = left
		if left <= 0.0:
			GameState.active_delivery.clear()
			EventBus.delivery_mission_updated.emit({})
			EventBus.toast_requested.emit("Delivery Expired", "Customer couldn't wait—start another Concierge run from the Business Hub!", "info")
	if not GameState.vehicle_mission.is_empty():
		var vleft: float = float(GameState.vehicle_mission.get("time_left", 0.0)) - delta
		GameState.vehicle_mission["time_left"] = vleft
		if vleft <= 0.0:
			GameState.vehicle_mission.clear()
			GameState.vehicle_streak = 0
			EventBus.vehicle_mission_updated.emit({})
			EventBus.toast_requested.emit("Fare Timed Out", "Passenger/freight window closed—streak reset.", "info")
	if not GameState.payphone_contract.is_empty():
		var pleft: float = float(GameState.payphone_contract.get("time_left", 0.0)) - delta
		GameState.payphone_contract["time_left"] = pleft
		if pleft <= 0.0:
			GameState.payphone_contract.clear()
			EventBus.vehicle_mission_updated.emit({})
			EventBus.toast_requested.emit("Payphone Contract Expired", "Answer another ringing payphone to try again!", "info")
	if GameState.heat_level > 0 and GameState.heat_level <= 2:
		GameState.heat_decay_timer -= delta
		if GameState.heat_decay_timer <= 0.0:
			GameState.reduce_heat(1)
			GameState.heat_decay_timer = 18.0
	_hour_timer += delta
	if _hour_timer >= GameState.seconds_per_game_hour:
		_hour_timer = 0.0
		GameState.time_of_day += 1.0
		if GameState.time_of_day >= 24.0:
			advance_full_day()
		else:
			_update_day_night_lighting()
	if not _in_interior:
		_update_player_district()


func advance_full_day() -> void:
	GameState.day += 1
	GameState.time_of_day = 8.0
	GameState.season = GameState.get_season_for_day(GameState.day)

	# Daily living expense & bank interest
	GameState.spend_personal_cash(GameState.DAILY_LIVING_COST, "Daily living & apartment upkeep")
	if GameState.bank_debt > 0.0:
		var interest: float = snappedf(GameState.bank_debt * 0.004, 0.01)
		GameState.bank_debt = snappedf(GameState.bank_debt + interest, 0.01)

	var macro: Dictionary = Economy.step_day(GameState.day, GameState.season, BusinessEngine.businesses)
	var biz_summary: Dictionary = BusinessEngine.process_all_businesses_day(GameState.day)
	MissionEngine.evaluate_progress()
	_update_day_night_lighting()

	var msg: String = "Day %d (%s) | Biz Rev: $%.2f | Net Profit: $%.2f" % [
		GameState.day,
		GameState.season.capitalize(),
		float(biz_summary.get("total_revenue", 0.0)),
		float(biz_summary.get("total_profit", 0.0)),
	]
	EventBus.economy_day_ticked.emit(GameState.day, macro)
	EventBus.toast_requested.emit("Daily Economic Summary", msg, "cash" if float(biz_summary.get("total_profit", 0.0)) >= 0.0 else "info")
	if float(biz_summary.get("total_revenue", 0.0)) > 0.0:
		AudioManager.play_sfx("cash")


func _update_day_night_lighting() -> void:
	var h: float = GameState.time_of_day
	var is_night: bool = h < 6.0 or h >= 19.5
	var sun_angle: float = clampf(((h - 6.0) / 13.5) * -150.0 - 15.0, -170.0, -10.0)
	_sun_light.rotation_degrees.x = sun_angle

	var env: Environment = _world_env.environment
	if is_night:
		_sun_light.light_energy = 0.22
		env.background_color = Color(0.07, 0.10, 0.20)
		env.ambient_light_energy = 0.38
	elif h >= 17.0:
		_sun_light.light_energy = 0.78
		env.background_color = Color(0.92, 0.44, 0.48)
		env.ambient_light_energy = 0.68
	else:
		_sun_light.light_energy = 1.05
		env.background_color = Color(0.55, 0.78, 0.95)
		env.ambient_light_energy = 0.85

	var glow: float = 1.4 if is_night else 0.15
	for sm in _streetlamps:
		(sm as StandardMaterial3D).emission_energy_multiplier = glow
	for wm in _building_window_mats:
		(wm as StandardMaterial3D).emission_energy_multiplier = glow * 0.7


func _update_player_district() -> void:
	var p: Vector3 = player.global_position
	var best_id: String = GameState.current_district_id
	var best_name: String = ""
	var best_d: float = 999999.0
	for dist in DataManager.districts:
		var c_arr: Array = dist.get("center", [0.0, 0.0, 0.0])
		var center := Vector3(float(c_arr[0]), 0.0, float(c_arr[2]))
		var d: float = Vector2(p.x - center.x, p.z - center.z).length()
		if d < best_d:
			best_d = d
			best_id = str(dist.get("id", ""))
			best_name = str(dist.get("name", ""))
	if best_id != GameState.current_district_id:
		GameState.mark_district_visited(best_id)
		EventBus.district_changed.emit(best_id, best_name)
		MissionEngine.evaluate_progress()


func _apply_graphics_settings() -> void:
	var qual: String = str(GameState.settings.get("graphics_quality", "medium"))
	_sun_light.shadow_enabled = qual != "low"
	var weather_on: bool = bool(GameState.settings.get("weather_enabled", true))
	_rain_particles.emitting = weather_on and Economy.economic_cycle == "turbulence"


func _on_ui_panel_requested(_panel: String) -> void:
	pass


func set_ui_modal_open(is_open: bool) -> void:
	_ui_modal_open = is_open
	if player != null:
		player.input_blocked = _ui_modal_open
