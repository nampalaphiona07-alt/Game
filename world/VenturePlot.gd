extends Node3D
## Physical 3D Claimable Venture Plot in Runway City.
## Unclaimed: FOR LEASE sign & glowing perimeter.
## Claimed: Transforms into the player's branded storefront with neon signboard,
## industry props, visible staff, and customer activity!

const TexFactory := preload("res://world/TextureFactory.gd")

var plot_id: String = ""
var plot_name: String = ""
var district_id: String = ""
var plot_size: Vector3 = Vector3(8.0, 5.0, 8.0)
var plot_type: String = "storefront"

var _visual_root: Node3D
var _sign_label: Label3D
var _status_label: Label3D
var _neon_bar: MeshInstance3D
var _popup_container: Node3D


func setup_plot(cfg: Dictionary) -> void:
	plot_id = str(cfg.get("id", ""))
	plot_name = str(cfg.get("name", "Commercial Plot"))
	district_id = str(cfg.get("district_id", "harborfront_market"))
	plot_type = str(cfg.get("plot_type", "storefront"))
	var sz_arr: Array = cfg.get("size", [8.0, 5.0, 8.0])
	plot_size = Vector3(float(sz_arr[0]), float(sz_arr[1]), float(sz_arr[2]))
	var p_arr: Array = cfg.get("pos", [0.0, 0.0, 0.0])
	global_position = Vector3(float(p_arr[0]), 0.0, float(p_arr[2]))


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("venture_plots")
	_visual_root = Node3D.new()
	add_child(_visual_root)
	_popup_container = Node3D.new()
	add_child(_popup_container)
	EventBus.plot_claimed.connect(_on_plot_changed)
	EventBus.business_updated.connect(_on_business_updated)
	EventBus.live_sale_occurred.connect(_on_live_sale)
	refresh_visuals()


func _on_live_sale(bid: String, _amount: float, msg: String) -> void:
	var biz: Dictionary = BusinessEngine.get_business_for_plot(plot_id)
	if biz.is_empty() or str(biz.get("id", "")) != bid:
		return
	spawn_sale_popup(msg, Color(0.32, 0.96, 0.56))


func spawn_sale_popup(text_msg: String, col: Color) -> void:
	if _popup_container == null:
		return
	var lbl := Label3D.new()
	lbl.text = text_msg
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 38
	lbl.modulate = col
	lbl.position = Vector3(randf_range(-1.2, 1.2), 3.4, plot_size.z * 0.45)
	_popup_container.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", 5.6, 1.4)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 1.4)
	tw.tween_callback(lbl.queue_free)


func _on_plot_changed(pid: String, _biz: Dictionary) -> void:
	if pid == plot_id:
		refresh_visuals()


func _on_business_updated(bid: String) -> void:
	var biz: Dictionary = BusinessEngine.get_business_for_plot(plot_id)
	if not biz.is_empty() and str(biz.get("id", "")) == bid:
		refresh_visuals()


func refresh_visuals() -> void:
	for ch in _visual_root.get_children():
		ch.queue_free()

	var biz: Dictionary = BusinessEngine.get_business_for_plot(plot_id)
	if biz.is_empty():
		_build_for_lease_visuals()
	else:
		_build_claimed_storefront_visuals(biz)


func _build_for_lease_visuals() -> void:
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(plot_size.x, 0.12, plot_size.z)
	pad.mesh = pm
	pad.material_override = TexFactory.get_material("sidewalk", Color(0.8, 0.8, 0.8))
	pad.position = Vector3(0.0, 0.06, 0.0)
	_visual_root.add_child(pad)

	var post := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.25, 2.8, 0.25)
	post.mesh = bm
	post.position = Vector3(0.0, 1.4, plot_size.z * 0.35)
	_visual_root.add_child(post)

	var board := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(3.4, 1.4, 0.22)
	board.mesh = bbm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.72, 0.18)
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.65, 0.14)
	mat.emission_energy_multiplier = 0.45
	board.material_override = mat
	board.position = Vector3(0.0, 2.5, plot_size.z * 0.35)
	_visual_root.add_child(board)

	_sign_label = Label3D.new()
	_sign_label.text = "FOR LEASE\n%s" % plot_name
	_sign_label.position = Vector3(0.0, 4.1, plot_size.z * 0.35)
	_sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign_label.font_size = 34
	_sign_label.modulate = Color(1.0, 0.90, 0.45)
	_visual_root.add_child(_sign_label)


func _build_claimed_storefront_visuals(biz: Dictionary) -> void:
	var c_arr: Array = biz.get("brand_color", [0.18, 0.72, 0.85])
	var brand_col := Color(float(c_arr[0]), float(c_arr[1]), float(c_arr[2]))
	var core_lv: int = int(biz.get("core_level", 1))
	var h: float = plot_size.y + float(core_lv - 1) * 1.4
	var is_mvp: bool = bool(biz.get("is_mvp", false))

	# Main structure (MVP Canopy vs Full Branded Building)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var cbox := BoxShape3D.new()
	cbox.size = Vector3(plot_size.x * 0.85, h, plot_size.z * 0.75)
	col.shape = cbox
	col.position = Vector3(0.0, h * 0.5, -0.6)
	body.add_child(col)

	var mesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(plot_size.x * 0.85, h if not is_mvp else 3.4, plot_size.z * 0.75)
	mesh.mesh = bm
	var ind_id: String = str(biz.get("industry_id", "retail"))
	var facade_key: String = "facade_stucco"
	if ind_id in ["technology", "media", "professional_services"]:
		facade_key = "facade_glass"
	elif ind_id in ["manufacturing", "logistics", "resource_processing", "construction"]:
		facade_key = "facade_industrial"
	elif ind_id in ["retail", "hospitality"]:
		facade_key = "facade_brick"
	mesh.material_override = TexFactory.get_material(facade_key, brand_col.lerp(Color(0.92, 0.92, 0.90), 0.55))
	mesh.position = Vector3(0.0, bm.size.y * 0.5, -0.6)
	body.add_child(mesh)
	_visual_root.add_child(body)

	# Vice-Coast Striped Awning & Neon Trim Signboard
	var awning := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(plot_size.x * 0.90, 0.35, 2.2)
	awning.mesh = am
	awning.material_override = TexFactory.get_material("awning_stripe", brand_col)
	awning.position = Vector3(0.0, 2.9, plot_size.z * 0.35)
	_visual_root.add_child(awning)

	# Illuminated ground-floor storefront glass display window
	var win := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(plot_size.x * 0.62, 1.85, 0.16)
	win.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.75, 0.94, 1.0)
	wmat.emission_enabled = true
	wmat.emission = Color(0.95, 0.88, 0.65)
	wmat.emission_energy_multiplier = 0.55
	win.material_override = wmat
	win.position = Vector3(0.0, 1.35, plot_size.z * 0.375 - 0.6)
	_visual_root.add_child(win)

	_neon_bar = MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(plot_size.x * 0.82, 0.45, 0.25)
	_neon_bar.mesh = nm
	var nmat := StandardMaterial3D.new()
	nmat.albedo_color = brand_col
	nmat.emission_enabled = true
	nmat.emission = brand_col
	nmat.emission_energy_multiplier = 1.4
	_neon_bar.material_override = nmat
	_neon_bar.position = Vector3(0.0, bm.size.y + 0.35, plot_size.z * 0.25)
	_visual_root.add_child(_neon_bar)

	# Industry-specific storefront props (Crates, Solar Panels, Patio Table)
	for i in range(mini(3, 1 + core_lv)):
		var prop := MeshInstance3D.new()
		var prm := BoxMesh.new()
		prm.size = Vector3(0.85, 0.75, 0.85)
		prop.mesh = prm
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = brand_col.lightened(0.2) if ind_id == "renewable_energy" else Color(0.74, 0.54, 0.30)
		prop.material_override = pmat
		prop.position = Vector3(-1.8 + float(i) * 1.4, 0.38, plot_size.z * 0.42)
		_visual_root.add_child(prop)

	# Visible hired staff figures standing at counter
	var emps: Array = biz.get("employees", [])
	for e_i in range(mini(3, emps.size())):
		_spawn_mini_figure(Vector3(-1.2 + float(e_i) * 1.2, 0.0, plot_size.z * 0.32), Color(0.22, 0.65, 0.92))

	# Visible browsing customers proportional to recent units sold
	var cust_vis: int = mini(4, maxi(1, int(biz.get("last_units_sold", 0)) / 4))
	for c_i in range(cust_vis):
		_spawn_mini_figure(Vector3(-2.4 + float(c_i) * 1.6, 0.0, plot_size.z * 0.56), Color(0.35, 0.82, 0.48))

	# Illuminated Brand Signboard & Live Metrics
	var inv_qty: int = int(biz.get("inventory", {}).get(biz.get("good_id", ""), 0))
	_sign_label = Label3D.new()
	_sign_label.text = "%s\n[YOUR %s] | Stock: %d | PMF: %.0f%%" % [
		str(biz.get("name", "Venture")).to_upper(),
		ind_id.capitalize().replace("_", " "),
		inv_qty,
		float(biz.get("pmf_score", 45.0)),
	]
	_sign_label.position = Vector3(0.0, bm.size.y + 1.8, 0.0)
	_sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sign_label.font_size = 38
	_sign_label.modulate = Color(0.75, 1.0, 0.85)
	_visual_root.add_child(_sign_label)


func _spawn_mini_figure(pos: Vector3, col: Color) -> void:
	var fig := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.24
	cm.height = 1.35
	fig.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	fig.material_override = mat
	fig.position = pos + Vector3(0.0, 0.72, 0.0)
	_visual_root.add_child(fig)


func get_interact_prompt() -> String:
	var biz: Dictionary = BusinessEngine.get_business_for_plot(plot_id)
	if biz.is_empty():
		return "Lease %s (Launch Venture Here)" % plot_name
	return "Manage %s / Unload Trunk / Start Delivery" % str(biz.get("name", "Your Venture"))


func interact(_player: Node) -> void:
	var biz: Dictionary = BusinessEngine.get_business_for_plot(plot_id)
	if biz.is_empty():
		GameState.selected_plot_id = plot_id
		EventBus.plot_lease_requested.emit(plot_id)
		return
	# Unload matching trunk cargo automatically if any, else open Street Shop Quick Menu
	var unloaded: Dictionary = BusinessEngine.unload_trunk_to_business(str(biz.get("id", "")))
	if unloaded.get("ok", false):
		EventBus.toast_requested.emit(
			"Trunk Unloaded!",
			"Stocked +%d crates directly into %s." % [int(unloaded.get("unloaded", 0)), str(biz.get("name", ""))],
			"cash"
		)
		refresh_visuals()
	else:
		EventBus.shop_quick_menu_requested.emit(str(biz.get("id", "")))
