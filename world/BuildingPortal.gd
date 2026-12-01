extends Node3D
## Interactive building doorway or interior terminal.

var portal_type: String = "enter"  # "enter", "exit", "terminal", "rest_bed"
var target_interior_id: String = ""
var building_name: String = "Building"
var purpose: String = ""
var return_position: Vector3 = Vector3.ZERO
var terminal_panel: String = "business_hub"


func _ready() -> void:
	add_to_group("interactable")
	_build_marker()


func _build_marker() -> void:
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 0.16
	pillar.mesh = cyl
	var mat := StandardMaterial3D.new()
	if portal_type == "exit":
		mat.albedo_color = Color(0.95, 0.42, 0.32)
		mat.emission_enabled = true
		mat.emission = Color(0.95, 0.42, 0.32)
	elif portal_type == "terminal":
		mat.albedo_color = Color(0.25, 0.85, 0.95)
		mat.emission_enabled = true
		mat.emission = Color(0.25, 0.85, 0.95)
	else:
		mat.albedo_color = Color(0.96, 0.78, 0.24)
		mat.emission_enabled = true
		mat.emission = Color(0.96, 0.78, 0.24)
	pillar.material_override = mat
	pillar.position = Vector3(0.0, 0.08, 0.0)
	add_child(pillar)

	var lbl := Label3D.new()
	if portal_type == "exit":
		lbl.text = "Exit to City"
	elif portal_type == "terminal":
		lbl.text = building_name
	elif portal_type == "rest_bed":
		lbl.text = "Rest & Advance Day"
	else:
		lbl.text = "Enter: " + building_name
	lbl.position = Vector3(0.0, 1.5, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 28
	add_child(lbl)


func get_interact_prompt() -> String:
	if portal_type == "exit":
		return "Exit to Runway City"
	if portal_type == "rest_bed":
		return "Rest at Loft (Advance Day & Save)"
	if portal_type == "terminal":
		return "Use " + building_name
	if target_interior_id.is_empty():
		return "Inspect " + building_name
	return "Enter " + building_name


func interact(player: Node) -> void:
	var town := get_tree().get_first_node_in_group("town_map")
	if portal_type == "enter" and town != null and town.has_method("enter_interior"):
		town.enter_interior(target_interior_id, building_name, purpose, player.global_position)
	elif portal_type == "exit" and town != null and town.has_method("exit_interior"):
		town.exit_interior()
	elif portal_type == "rest_bed" and town != null and town.has_method("advance_full_day"):
		town.advance_full_day()
		SaveSystem.save_game("autosave")
	elif portal_type == "terminal":
		EventBus.ui_panel_requested.emit(terminal_panel)
