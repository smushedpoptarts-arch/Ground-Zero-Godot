extends Node2D

## Fixed road grid + north-edge railroad for the small town layout.
## Coordinates match world_environment.gd building placement.

const ROAD_W := 64.0
const MAIN_Y := 0.0
const NORTH_ST_Y := -180.0
const SOUTH_ST_Y := 180.0
const CROSS_X := [-320.0, 0.0, 320.0]
const TOWN_X0 := -580.0
const TOWN_X1 := 580.0

const TRACK_Y := -390.0
const TRACK_BED_H := 56.0

const COL_ROAD := Color(0.24, 0.24, 0.27)
const COL_LINE := Color(0.82, 0.78, 0.28, 0.85)
const COL_CURB := Color(0.18, 0.18, 0.2)
const COL_GRAVEL := Color(0.42, 0.4, 0.38)
const COL_TIE := Color(0.34, 0.24, 0.16)
const COL_RAIL := Color(0.62, 0.64, 0.68)


func _ready() -> void:
	z_index = -20
	_build_road_grid()
	_build_railroad()


func _build_road_grid() -> void:
	var roads := Node2D.new()
	roads.name = "Roads"
	add_child(roads)

	# Horizontal streets
	_add_road(roads, Vector2(TOWN_X0, MAIN_Y - ROAD_W * 0.5), Vector2(TOWN_X1 - TOWN_X0, ROAD_W), true)
	_add_road(roads, Vector2(TOWN_X0, NORTH_ST_Y - ROAD_W * 0.5), Vector2(TOWN_X1 - TOWN_X0, ROAD_W), false)
	_add_road(roads, Vector2(TOWN_X0, SOUTH_ST_Y - ROAD_W * 0.5), Vector2(TOWN_X1 - TOWN_X0, ROAD_W), false)

	# Vertical cross streets (north street to south street)
	var cross_top := NORTH_ST_Y - ROAD_W * 0.5
	var cross_h := (SOUTH_ST_Y + ROAD_W * 0.5) - cross_top
	for x in CROSS_X:
		_add_road(roads, Vector2(x - ROAD_W * 0.5, cross_top), Vector2(ROAD_W, cross_h), false)

	# Outer connectors to town edges
	_add_road(roads, Vector2(TOWN_X0 - ROAD_W * 0.5, MAIN_Y - ROAD_W * 0.5), Vector2(ROAD_W, ROAD_W), false)
	_add_road(roads, Vector2(TOWN_X1 - ROAD_W * 0.5, MAIN_Y - ROAD_W * 0.5), Vector2(ROAD_W, ROAD_W), false)


func _build_railroad() -> void:
	var rail := Node2D.new()
	rail.name = "Railroad"
	add_child(rail)

	var bed_x0 := TOWN_X0 - 120.0
	var bed_w := (TOWN_X1 - TOWN_X0) + 240.0
	var bed_y := TRACK_Y - TRACK_BED_H * 0.5

	_add_rect(rail, Vector2(bed_x0, bed_y), Vector2(bed_w, TRACK_BED_H), COL_GRAVEL)

	# Wooden ties
	var tie_w := 8.0
	var tie_h := TRACK_BED_H - 8.0
	var spacing := 28.0
	var x := bed_x0 + 10.0
	while x < bed_x0 + bed_w - 10.0:
		_add_rect(rail, Vector2(x, bed_y + 4.0), Vector2(tie_w, tie_h), COL_TIE)
		x += spacing

	# Two rails
	var rail_y1 := TRACK_Y - 10.0
	var rail_y2 := TRACK_Y + 6.0
	_add_rect(rail, Vector2(bed_x0 + 6.0, rail_y1), Vector2(bed_w - 12.0, 4.0), COL_RAIL)
	_add_rect(rail, Vector2(bed_x0 + 6.0, rail_y2), Vector2(bed_w - 12.0, 4.0), COL_RAIL)

	# Simple station platform beside tracks (east side)
	var platform := Node2D.new()
	platform.name = "StationPlatform"
	platform.position = Vector2(360, TRACK_Y + TRACK_BED_H * 0.5 + 8)
	rail.add_child(platform)
	_add_rect(platform, Vector2(-48, 0), Vector2(96, 20), Color(0.5, 0.48, 0.46))
	_add_rect(platform, Vector2(-44, 20), Vector2(88, 6), COL_CURB)


func _add_road(parent: Node2D, pos: Vector2, size: Vector2, main_street: bool) -> void:
	var body := Node2D.new()
	body.position = pos
	parent.add_child(body)

	_add_rect(body, Vector2.ZERO, size, COL_ROAD)
	# Curb strips
	_add_rect(body, Vector2(0, 0), Vector2(size.x, 4), COL_CURB)
	_add_rect(body, Vector2(0, size.y - 4), Vector2(size.x, 4), COL_CURB)

	if main_street:
		var line_w := 4.0
		var center_y := size.y * 0.5 - line_w * 0.5
		_add_rect(body, Vector2(8, center_y), Vector2(size.x - 16, line_w), COL_LINE)
	elif size.x > size.y:
		# Dashed center on long horizontal side streets
		var dash_y := size.y * 0.5 - 2.0
		var dx := 16.0
		while dx < size.x - 16.0:
			_add_rect(body, Vector2(dx, dash_y), Vector2(20, 3), COL_LINE)
			dx += 40.0


func _add_rect(parent: Node2D, pos: Vector2, size: Vector2, color: Color) -> Sprite2D:
	var sprite := Sprite2D.new()
	var tex_size := Vector2i(maxi(int(size.x), 1), maxi(int(size.y), 1))
	sprite.texture = _get_solid_texture(tex_size, color)
	sprite.centered = false
	sprite.position = pos
	parent.add_child(sprite)
	return sprite


func _get_solid_texture(size: Vector2i, color: Color) -> ImageTexture:
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)
