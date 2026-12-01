extends RefCounted
## Generates and caches lightweight procedural ImageTextures and StandardMaterial3Ds
## for Runway City roads, buildings, Vice-coast neon accents, terrain, and water.

static var _mat_cache: Dictionary = {}


static func get_material(key: String, base_color: Color = Color.WHITE) -> StandardMaterial3D:
	var cache_key: String = "%s_%s" % [key, base_color.to_html(false)]
	if _mat_cache.has(cache_key):
		return _mat_cache[cache_key]

	var mat := StandardMaterial3D.new()
	match key:
		"asphalt":
			mat.albedo_texture = _make_asphalt_tex()
			mat.uv1_scale = Vector3(24.0, 2.0, 1.0)
			mat.roughness = 0.88
		"sidewalk":
			mat.albedo_texture = _make_paver_tex(Color(0.76, 0.76, 0.74), Color(0.62, 0.62, 0.60))
			mat.uv1_scale = Vector3(8.0, 8.0, 1.0)
			mat.roughness = 0.85
		"grass":
			mat.albedo_texture = _make_speckle_tex(Color(0.30, 0.54, 0.34), Color(0.24, 0.46, 0.28))
			mat.uv1_scale = Vector3(32.0, 32.0, 1.0)
			mat.roughness = 0.92
		"water":
			mat.albedo_texture = _make_wave_tex(Color(0.12, 0.48, 0.72), Color(0.20, 0.62, 0.84))
			mat.uv1_scale = Vector3(16.0, 4.0, 1.0)
			mat.roughness = 0.22
			mat.metallic = 0.15
		"facade_brick":
			mat.albedo_texture = _make_brick_tex(base_color, base_color.darkened(0.22))
			mat.uv1_scale = Vector3(3.0, 3.0, 1.0)
			mat.roughness = 0.82
		"facade_glass":
			mat.albedo_texture = _make_glass_grid_tex(base_color, Color(0.72, 0.90, 0.98))
			mat.uv1_scale = Vector3(4.0, 4.0, 1.0)
			mat.roughness = 0.25
			mat.metallic = 0.35
		"facade_stucco":
			mat.albedo_texture = _make_speckle_tex(base_color, base_color.lightened(0.10))
			mat.uv1_scale = Vector3(2.0, 2.0, 1.0)
			mat.roughness = 0.78
		"facade_industrial":
			mat.albedo_texture = _make_corrugated_tex(base_color, base_color.darkened(0.18))
			mat.uv1_scale = Vector3(4.0, 2.0, 1.0)
			mat.roughness = 0.65
			mat.metallic = 0.30
		"awning_stripe":
			mat.albedo_texture = _make_stripe_tex(base_color, Color(0.97, 0.96, 0.92))
			mat.uv1_scale = Vector3(3.0, 1.0, 1.0)
		"farm_rows":
			mat.albedo_texture = _make_stripe_tex(Color(0.36, 0.56, 0.24), Color(0.42, 0.30, 0.18))
			mat.uv1_scale = Vector3(6.0, 6.0, 1.0)
		_:
			mat.albedo_color = base_color

	_mat_cache[cache_key] = mat
	return mat


static func _make_asphalt_tex() -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101
	for y in range(64):
		for x in range(64):
			var v: float = 0.19 + rng.randf_range(-0.03, 0.03)
			if y == 31 or y == 32:
				if (x / 8) % 2 == 0:
					img.set_pixel(x, y, Color(0.95, 0.82, 0.28))
					continue
			img.set_pixel(x, y, Color(v, v + 0.01, v + 0.03))
	return ImageTexture.create_from_image(img)


static func _make_paver_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var edge: bool = (x % 16 == 0) or (y % 16 == 0)
			img.set_pixel(x, y, c2 if edge else c1)
	return ImageTexture.create_from_image(img)


static func _make_speckle_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202
	for y in range(64):
		for x in range(64):
			img.set_pixel(x, y, c1.lerp(c2, rng.randf()))
	return ImageTexture.create_from_image(img)


static func _make_wave_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var w: float = 0.5 + 0.5 * sin(float(x) * 0.35 + sin(float(y) * 0.25) * 2.0)
			img.set_pixel(x, y, c1.lerp(c2, w * 0.45))
	return ImageTexture.create_from_image(img)


static func _make_brick_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		var row: int = y / 8
		var shift: int = 8 if (row % 2 == 1) else 0
		for x in range(64):
			var mortar: bool = (y % 8 == 0) or ((x + shift) % 16 == 0)
			img.set_pixel(x, y, c2 if mortar else c1)
	return ImageTexture.create_from_image(img)


static func _make_glass_grid_tex(frame: Color, glass: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var mullion: bool = (x % 16 < 2) or (y % 16 < 3)
			img.set_pixel(x, y, frame.darkened(0.35) if mullion else glass.lerp(frame, 0.25))
	return ImageTexture.create_from_image(img)


static func _make_corrugated_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var rib: float = 0.5 + 0.5 * sin(float(x) * 0.78)
			img.set_pixel(x, y, c1.lerp(c2, rib))
	return ImageTexture.create_from_image(img)


static func _make_stripe_tex(c1: Color, c2: Color) -> ImageTexture:
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			img.set_pixel(x, y, c1 if ((x / 8) % 2 == 0) else c2)
	return ImageTexture.create_from_image(img)
