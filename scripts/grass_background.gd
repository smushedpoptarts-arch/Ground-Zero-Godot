extends Node2D

const LitReceiverUtil = preload("res://scripts/lit_receiver_util.gd")

@export var tile_size: Vector2 = Vector2(64, 64)

var _grass_texture: Texture2D
var _last_center := Vector2i(999999, 999999)


func _ready() -> void:
	z_index = -100
	_grass_texture = _create_grass_texture()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return

	var viewport_size := get_viewport_rect().size / camera.zoom
	var center := Vector2i(
		floori(camera.global_position.x / tile_size.x),
		floori(camera.global_position.y / tile_size.y)
	)
	if center == _last_center:
		return

	_last_center = center
	_rebuild_tiles(viewport_size, center)


func _rebuild_tiles(viewport_size: Vector2, center: Vector2i) -> void:
	for child in get_children():
		child.queue_free()

	var tiles_x := ceili(viewport_size.x / tile_size.x) + 2
	var tiles_y := ceili(viewport_size.y / tile_size.y) + 2
	var origin := Vector2(center) * tile_size - Vector2(tiles_x, tiles_y) * tile_size * 0.5

	for x in tiles_x:
		for y in tiles_y:
			var sprite := Sprite2D.new()
			sprite.texture = _grass_texture
			sprite.centered = false
			sprite.position = origin + Vector2(x, y) * tile_size
			add_child(sprite)
			LitReceiverUtil.make_lit(sprite)


func _create_grass_texture() -> ImageTexture:
	var image := Image.create(int(tile_size.x), int(tile_size.y), false, Image.FORMAT_RGBA8)
	image.fill(Color(0.24, 0.56, 0.27))

	var rng := RandomNumberGenerator.new()
	rng.seed = 1337

	for i in 120:
		var shade := Color(
			rng.randf_range(0.18, 0.34),
			rng.randf_range(0.45, 0.68),
			rng.randf_range(0.20, 0.36)
		)
		var px := rng.randi_range(0, int(tile_size.x) - 1)
		var py := rng.randi_range(0, int(tile_size.y) - 1)
		image.set_pixel(px, py, shade)

	for i in 24:
		var blade_color := Color(
			rng.randf_range(0.14, 0.24),
			rng.randf_range(0.38, 0.52),
			rng.randf_range(0.16, 0.28)
		)
		var x := rng.randi_range(2, int(tile_size.x) - 4)
		var y := rng.randi_range(2, int(tile_size.y) - 10)
		for h in rng.randi_range(4, 10):
			image.set_pixel(x, y + h, blade_color)
			if rng.randf() > 0.5 and x + 1 < int(tile_size.x):
				image.set_pixel(x + 1, y + h, blade_color)

	return ImageTexture.create_from_image(image)
