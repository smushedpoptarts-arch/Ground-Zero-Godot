extends Node

## Build a real level's city off-screen, then photograph the whole board from
## straight above into one PNG, so the layout can be checked at a glance instead
## of walked through.

const LEVELS := preload("res://scripts/level_manager.gd")

func _ready() -> void:
	for lv in [3]:
		await _shot(lv, "level%02d" % lv)

var grass: Node2D
var cam: Camera2D
var city: Node2D


func _shot(level: int, tag: String) -> void:
	# The same grass the game draws under everything: without it the top view
	# shows the clear colour around the board instead of the ground.
	grass = Node2D.new()
	grass.set_script(load("res://scripts/grass_background.gd"))
	add_child(grass)
	city = Node2D.new()
	city.set_script(load("res://scripts/city_builder.gd"))
	add_child(city)
	var cfg: Dictionary = LEVELS.LEVELS[level - 1]
	cfg = cfg.duplicate()
	cfg["level"] = level
	city.set("has_water", false)
	city.set("bridge_spots", [])
	city.build(cfg)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout

	var board: Vector2 = cfg["board"]
	cam = Camera2D.new()
	cam.global_position = Vector2.ZERO
	var zoom := minf(1024.0 / board.x, 768.0 / board.y)
	cam.zoom = Vector2(zoom, zoom)
	add_child(cam)
	cam.make_current()
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png("C:/Users/Admin/.abacusai-bot/session-home/%s.png" % tag)
	print("saved ", tag, " ", img.get_width(), "x", img.get_height())
	grass.queue_free()
	city.queue_free()
	cam.queue_free()
	await get_tree().process_frame
	get_tree().quit()
