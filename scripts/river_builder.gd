extends Node2D

## A river crossing the map. Water is impassable: the player and enemies are
## blocked by a static collision body, and bullets stop at it. Bridges are
## left as gaps so the map is still crossable in a few places.

const COL_WATER := Color(0.10, 0.20, 0.32)
const COL_WATER_LIGHT := Color(0.15, 0.29, 0.42)
const COL_BANK := Color(0.30, 0.27, 0.21)
const COL_BRIDGE := Color(0.40, 0.33, 0.25)
const COL_BRIDGE_RAIL := Color(0.28, 0.22, 0.17)

## Same layer as the breakable buildings (16) so bullets stop at the water and
## the player and enemies are blocked by it, exactly like a wall.
const WORLD_LAYER := 16

@export var river_width: float = 150.0
@export var bridge_width: float = 90.0

var board: Vector2 = Vector2(1040, 640)
## Horizontal rivers run left-right; vertical ones run top-bottom.
var horizontal: bool = true
## Where along the other axis the river sits, as a fraction of the board.
var offset_fraction: float = 0.0
## Positions of bridges along the river, as fractions of the board.
var bridges: Array[float] = [0.25, 0.5, 0.75]

var _rng := RandomNumberGenerator.new()
var _flow: float = 0.0


func build(config: Dictionary) -> void:
	board = config.get("board", board)
	horizontal = bool(config.get("horizontal", true))
	offset_fraction = float(config.get("offset", 0.0))
	var b: Array = config.get("bridges", bridges)
	bridges = []
	for v in b:
		bridges.append(float(v))

	_rng.seed = int(config.get("seed", 1)) + 77
	_clear()
	_build_water()
	_build_banks()
	_build_collision()


func _clear() -> void:
	for child in get_children():
		child.queue_free()


## Take the water's collision away without touching the art. Survival asks for
## this when a board has no river at all: the body from the last build would
## otherwise stay behind as an invisible wall.
func clear_collision() -> void:
	for child in get_children():
		if child is StaticBody2D:
			child.queue_free()


func _build_water() -> void:
	var centre := _river_centre()
	var length := (board.x if horizontal else board.y) + 200.0
	var rect := Rect2(
		Vector2(-length * 0.5, -river_width * 0.5) if horizontal
			else Vector2(-river_width * 0.5, -length * 0.5),
		Vector2(length, river_width) if horizontal
			else Vector2(river_width, length)
	)

	var water := ColorRect.new()
	water.position = centre + rect.position
	water.size = rect.size
	water.color = COL_WATER
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water.z_index = -22
	add_child(water)

	# Lighter ripple bands down the middle so it reads as water, not a hole.
	var bands := int(river_width / 22.0)
	for i in bands:
		var t := (float(i) + 0.5) / float(bands)
		var across := -river_width * 0.5 + river_width * t
		var ripple_size := Vector2(length * 0.94, 5.0) if horizontal else Vector2(5.0, length * 0.94)
		var ripple_pos := centre + (Vector2(0, across) if horizontal else Vector2(across, 0))
		var ripple := ColorRect.new()
		ripple.position = ripple_pos - ripple_size * 0.5
		ripple.size = ripple_size
		ripple.color = COL_WATER_LIGHT if i % 2 == 0 else COL_WATER.lightened(0.06)
		ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ripple.z_index = -21
		add_child(ripple)


func _build_banks() -> void:
	var centre := _river_centre()
	var length := (board.x if horizontal else board.y) + 200.0
	for side: float in [-1.0, 1.0]:
		var across := side * (river_width * 0.5 + 7.0)
		var size := Vector2(length, 14.0) if horizontal else Vector2(14.0, length)
		var pos := centre + (Vector2(0, across) if horizontal else Vector2(across, 0))
		var bank := ColorRect.new()
		bank.position = pos - size * 0.5
		bank.size = size
		bank.color = COL_BANK
		bank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bank.z_index = -21
		add_child(bank)

	# Bridges across the gaps.
	for fraction in bridges:
		var along := (fraction - 0.5) * (board.x if horizontal else board.y)
		var centre_b := centre + (Vector2(along, 0) if horizontal else Vector2(0, along))
		var bsize := Vector2(bridge_width, river_width + 26.0) if horizontal \
			else Vector2(river_width + 26.0, bridge_width)
		var deck := ColorRect.new()
		deck.position = centre_b - bsize * 0.5
		deck.size = bsize
		deck.color = COL_BRIDGE
		deck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		deck.z_index = -20
		add_child(deck)

		# Plank lines.
		var planks := int(bridge_width / 16.0)
		for i in planks:
			var t := (float(i) + 0.5) / float(planks)
			var plank_size := Vector2(3.0, river_width + 20.0) if horizontal \
				else Vector2(river_width + 20.0, 3.0)
			var plank_pos := centre_b + (Vector2(-bridge_width * 0.5 + bridge_width * t, 0) if horizontal
				else Vector2(0, -bridge_width * 0.5 + bridge_width * t))
			var plank := ColorRect.new()
			plank.position = plank_pos - plank_size * 0.5
			plank.size = plank_size
			plank.color = COL_BRIDGE_RAIL
			plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
			plank.z_index = -19
			add_child(plank)


## Solid collision along the water, with gaps exactly at the bridges.
## Works in world coordinates so the gaps always line up with the decks.
func _build_collision() -> void:
	var body := StaticBody2D.new()
	body.name = "WaterCollision"
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	add_child(body)

	var centre := _river_centre()
	# Extend well past the board so nobody walks around the ends.
	var reach := (board.x if horizontal else board.y) * 0.5 + 200.0
	var start_edge := -reach
	var end_edge := reach

	# Each bridge leaves a gap this wide, centred on the bridge.
	var half_gap := bridge_width * 0.5

	# Walk the river from one end to the other, filling everything that is
	# not a bridge gap.
	var cuts: Array[float] = []
	for f in bridges:
		var along := (f - 0.5) * (board.x if horizontal else board.y)
		cuts.append(along - half_gap)
		cuts.append(along + half_gap)
	cuts.sort()

	var cursor := start_edge
	var i := 0
	while i < cuts.size():
		var gap_start: float = cuts[i]
		var gap_end: float = cuts[i + 1] if i + 1 < cuts.size() else end_edge
		# Solid span from the cursor up to the start of this gap.
		if gap_start - cursor > 1.0:
			_add_collision_rect(body, centre, (cursor + gap_start) * 0.5, gap_start - cursor)
		cursor = maxf(cursor, gap_end)
		i += 2

	# Anything left after the last bridge.
	if end_edge - cursor > 1.0:
		_add_collision_rect(body, centre, (cursor + end_edge) * 0.5, end_edge - cursor)


func _add_collision_rect(body: StaticBody2D, centre: Vector2, along: float, length: float) -> void:
	if length <= 0.5:
		return
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	if horizontal:
		rect.size = Vector2(length, river_width)
		shape.position = centre + Vector2(along, 0)
	else:
		rect.size = Vector2(river_width, length)
		shape.position = centre + Vector2(0, along)
	shape.shape = rect
	body.add_child(shape)


func _river_centre() -> Vector2:
	if horizontal:
		return Vector2(0, offset_fraction * board.y)
	return Vector2(offset_fraction * board.x, 0)
