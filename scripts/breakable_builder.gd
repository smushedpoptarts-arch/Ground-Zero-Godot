extends RefCounted

const GradualBreakableScript = preload("res://scripts/gradual_breakable.gd")
const ContourTracer = preload("res://addons/breakable_2d_sprites/contour_tracer.gd")
const Fracture = preload("res://addons/breakable_2d_sprites/fracture.gd")

const ENVIRONMENT_LAYER := 16


static func create_house(rng_seed: int = 101) -> StaticBody2D:
	return _build(_draw_house(), 55, rng_seed, 1)


static func create_building(rng_seed: int = 202) -> StaticBody2D:
	return _build(_draw_building(), 70, rng_seed, 1)


static func create_shed(rng_seed: int = 303) -> StaticBody2D:
	return _build(_draw_shed(), 40, rng_seed, 1)


static func create_fence(rng_seed: int = 401) -> StaticBody2D:
	return _build(_draw_fence(), 30, rng_seed, 1)


static func create_wall(rng_seed: int = 501) -> StaticBody2D:
	return _build(_draw_wall(), 45, rng_seed, 1)


static func create_crate(rng_seed: int = 601) -> StaticBody2D:
	return _build(_draw_crate(), 25, rng_seed, 1)


static func create_barrel(rng_seed: int = 701) -> StaticBody2D:
	return _build(_draw_barrel(), 20, rng_seed, 1)


static func create_car(rng_seed: int = 801) -> StaticBody2D:
	return _build(_draw_car(), 50, rng_seed, 1)


static func _build(image: Image, shard_count: int, rng_seed: int, chips_per_hit: int) -> StaticBody2D:
	var texture := ImageTexture.create_from_image(image)
	var result: Dictionary = ContourTracer.trace(image, 0.1, 1.5, 0.0, 96)
	if result.has("error"):
		push_error("Breakable trace failed: %s" % result["error"])
		return null

	var raw_polygons: Array[PackedVector2Array] = result["polygons"]
	var raw_main: PackedVector2Array = raw_polygons[result["main_index"]]
	var shard_polys: Array[PackedVector2Array] = Fracture.fracture(raw_main, shard_count, rng_seed)
	var shard_data: Array[Dictionary] = ContourTracer.build_shard_data(result, shard_polys)

	var item: StaticBody2D = GradualBreakableScript.new()
	item.texture = texture
	item.shards = shard_data
	item.chips_per_hit = chips_per_hit
	item.min_impulse = 12.0
	item.max_impulse = 38.0
	item.piece_lifetime = 2.0
	item.collision_layer = ENVIRONMENT_LAYER
	item.collision_mask = 0
	return item


static func _draw_house() -> Image:
	var img := Image.create(80, 72, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(8, 18, 64, 46), Color(0.52, 0.4, 0.28))
	_fill_rect(img, Rect2i(4, 8, 72, 16), Color(0.38, 0.24, 0.18))
	_fill_rect(img, Rect2i(34, 38, 12, 18), Color(0.22, 0.16, 0.12))
	_fill_rect(img, Rect2i(18, 28, 8, 8), Color(0.65, 0.75, 0.85))
	_fill_rect(img, Rect2i(54, 28, 8, 8), Color(0.65, 0.75, 0.85))
	return img


static func _draw_building() -> Image:
	var img := Image.create(88, 104, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(6, 8, 76, 88), Color(0.42, 0.44, 0.48))
	_fill_rect(img, Rect2i(10, 12, 68, 6), Color(0.34, 0.36, 0.4))
	for row in 4:
		for col in 3:
			_fill_rect(img, Rect2i(18 + col * 20, 24 + row * 18, 10, 12), Color(0.55, 0.62, 0.72))
			_fill_rect(img, Rect2i(19 + col * 20, 25 + row * 18, 8, 10), Color(0.28, 0.32, 0.38))
	_fill_rect(img, Rect2i(36, 78, 16, 18), Color(0.24, 0.2, 0.18))
	return img


static func _draw_shed() -> Image:
	var img := Image.create(64, 52, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(6, 14, 52, 32), Color(0.48, 0.36, 0.24))
	_fill_rect(img, Rect2i(4, 8, 56, 10), Color(0.32, 0.22, 0.16))
	_fill_rect(img, Rect2i(26, 28, 12, 16), Color(0.2, 0.15, 0.1))
	return img


static func _draw_fence() -> Image:
	var img := Image.create(96, 40, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 6:
		var x := 4 + i * 15
		_fill_rect(img, Rect2i(x, 8, 6, 28), Color(0.55, 0.42, 0.28))
	_fill_rect(img, Rect2i(2, 14, 92, 4), Color(0.45, 0.34, 0.22))
	_fill_rect(img, Rect2i(2, 26, 92, 4), Color(0.45, 0.34, 0.22))
	return img


static func _draw_wall() -> Image:
	var img := Image.create(72, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(4, 6, 64, 38), Color(0.5, 0.48, 0.46))
	for row in 4:
		for col in 5:
			var shade := 0.42 + float((row + col) % 2) * 0.06
			_fill_rect(img, Rect2i(6 + col * 12, 8 + row * 9, 10, 7), Color(shade, shade - 0.02, shade - 0.04))
	return img


static func _draw_crate() -> Image:
	var img := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(4, 4, 36, 36), Color(0.58, 0.42, 0.24))
	_fill_rect(img, Rect2i(4, 20, 36, 4), Color(0.42, 0.3, 0.18))
	_fill_rect(img, Rect2i(20, 4, 4, 36), Color(0.42, 0.3, 0.18))
	return img


static func _draw_barrel() -> Image:
	var img := Image.create(36, 36, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_circle(img, Vector2i(18, 18), 14, Color(0.32, 0.34, 0.38))
	_fill_rect(img, Rect2i(4, 14, 28, 4), Color(0.22, 0.24, 0.28))
	_fill_rect(img, Rect2i(4, 20, 28, 3), Color(0.22, 0.24, 0.28))
	return img


static func _draw_car() -> Image:
	var img := Image.create(88, 52, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(8, 16, 72, 28), Color(0.38, 0.22, 0.2))
	_fill_rect(img, Rect2i(22, 8, 40, 14), Color(0.3, 0.35, 0.4, 0.85))
	_fill_circle(img, Vector2i(22, 40), 7, Color(0.12, 0.12, 0.14))
	_fill_circle(img, Vector2i(66, 40), 7, Color(0.12, 0.12, 0.14))
	return img


static func _draw_ruins() -> Image:
	var img := Image.create(76, 56, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(6, 20, 28, 30), Color(0.46, 0.44, 0.42))
	_fill_rect(img, Rect2i(40, 10, 22, 40), Color(0.4, 0.38, 0.36))
	_fill_rect(img, Rect2i(14, 8, 18, 16), Color(0.36, 0.34, 0.32))
	return img


static func _fill_rect(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
				img.set_pixel(x, y, color)


static func _fill_circle(img: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if Vector2(x - center.x, y - center.y).length() <= float(radius):
				if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
					img.set_pixel(x, y, color)
