extends Node2D

## City block generator.
##
## One grid, drawn once, and everything placed against it. A cell of the grid
## is either road or block: roads come from the tileset's own road tiles (the
## ones with the markings drawn on them), blocks are split into a sidewalk ring
## and an inner lot, and a lot is built out of the building kit or left as a
## park. Nothing is placed by hand at an arbitrary coordinate, so a car is never
## on a roof, a house is never on a road, and two props never stand in the same
## spot.
##
## The level still decides the board size, the district bands and where the
## river runs; the grid is derived from the board.

const BreakableBuilder = preload("res://scripts/breakable_builder.gd")
const TileSetData = preload("res://scripts/tile_set_data.gd")

## Road width and block size, in tiles. A road is two tiles wide and a block is
## five tiles across: three is too narrow to hold a building plus the walk in
## front of it, and the lot ends up the size of a doormat.
const ROAD_CELLS := 2
const BLOCK_CELLS := 5
## How much of the board is left as open ground around the city, in tiles.
## The city is laid out on whole blocks, so it never fills the board exactly:
## whatever is left over is split evenly around it, and it is that leftover -
## not this number - that decides the grass ring you walk in at the edges.
const EDGE_CELLS := 0

## Radius around the player's spawn kept clear of buildings.
const SPAWN_CLEAR_RADIUS := 150.0

const COL_PATH := Color(0.521, 0.334, 0.148, 1.0)

var board: Vector2 = Vector2(1040, 640)
var city_seed: int = 0

## False means this build lays down art only: no building bodies, so nothing on
## the board can block the player. Survival turns it off until the arena has a
## proper map of its own; the campaign leaves it on.

## Which districts make up the city, north to south. Each district is a band
## of blocks; the level config picks how many bands and what they are.
var districts: Array[String] = ["residential", "commercial", "residential", "industrial"]
## When false, no building body is created: the city is drawn, nothing blocks.
var collisions_enabled: bool = true

var _ground_root: Node2D
var _roads_root: Node2D
var _buildings_root: Node2D
var _props_root: Node2D
var _rng := RandomNumberGenerator.new()

## Config queued for the deferred build.
var _pending_config: Dictionary = {}

## Water band in world space (set by LevelManager before build) so nothing is
## placed in the river.
var water_rect: Rect2 = Rect2()
var has_water: bool = false
## True when the river runs left-right, which decides which way a bridge runs.
var water_horizontal: bool = true
## How wide the water itself is, banks to banks.
var water_width: float = 150.0
## Where the bridges are, as fractions of the board along the river. A road may
## only cross the water on one of these. Untyped on purpose: LevelManager
## assigns a plain Array, and Godot 4 will not convert that into Array[float].
var bridge_spots: Array = []
## Half the width of a bridge deck.
var bridge_half: float = 45.0

## The grid this level was built on.
var _cell: float = 128.0
var _cols: int = 0
var _rows: int = 0
var _origin: Vector2 = Vector2.ZERO
## 0 = block, 1 = road. Read by the placement code so nothing lands on a street.
var _grid: Array = []
## Cells the river covers: the city does not draw under water.
var _water_cells: Array = []
## Footprints already taken this level, in world space. Every prop asks this.
var _taken: Array[Rect2] = []
## Which level is being built, for the console report only.
var _audit_level: int = 0
## Every straight run of road laid this level, for the report.
var _road_spans: Array[Dictionary] = []


## Ask for a rebuild. Safe to call at any time: the actual build is deferred a
## frame so the whole scene tree (player, containers, layers) exists first.
func build(level_config: Dictionary) -> void:
	_pending_config = level_config
	call_deferred("_do_build")


func _do_build() -> void:
	if _pending_config.is_empty():
		return
	var cfg := _pending_config
	_pending_config = {}
	_build_now(cfg)


func _build_now(level_config: Dictionary) -> void:
	board = level_config.get("board", board)
	city_seed = int(level_config.get("seed", 0))
	if city_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = city_seed

	_audit_level = int(level_config.get("level", 0))
	var planned: Array = level_config.get("districts", districts)
	districts = []
	for d in planned:
		districts.append(String(d))

	_clear()
	_road_spans.clear()
	_taken.clear()
	_ground_root = _make_layer("Ground", -26)
	_roads_root = _make_layer("Roads", -18)
	_buildings_root = _make_layer("Buildings", -8)
	_props_root = _make_layer("Props", -6)

	_plan_grid()
	_fill_ground()
	_draw_roads()
	_build_blocks()
	_place_street_props()
	_report()


func _make_layer(node_name: String, z: int) -> Node2D:
	var layer := Node2D.new()
	layer.name = node_name
	layer.z_index = z
	add_child(layer)
	return layer


func _clear() -> void:
	# Deferred detach, then free. Doing it inline collides with the engine's own
	# child bookkeeping — the old layers are still parented while the new ones
	# are being added, which is what printed "Parent node is busy
	# adding/removing children" during the build.
	for child in get_children():
		remove_child.call_deferred(child)
		child.queue_free()


# ------------------------------------------------------------------- grid

## Lay out the one grid everything else is placed on: a whole number of blocks
## across and down, centred on the board, each block surrounded by roads.
func _plan_grid() -> void:
	_cell = float(TileSetData.TILE)
	var pitch := ROAD_CELLS + BLOCK_CELLS

	# How many blocks fit across the board. A block is a five-tile stamp, so a
	# board of 8.1 tiles fits one block and leaves most of the screen as grass:
	# round to the nearest whole block instead of always rounding down, and a
	# small board gets the city it should have had.
	var usable := (board.x / _cell) - float(EDGE_CELLS * 2)
	var blocks := maxi(1, int(round(usable / float(pitch))))

	_cols = blocks * pitch + ROAD_CELLS
	_rows = _cols
	# The city is a square of blocks; the board decides how big that square is.
	var span := float(_cols) * _cell
	_origin = -Vector2(span, span) * 0.5

	_grid.clear()
	_water_cells.clear()
	for r in _rows:
		var row := PackedInt32Array()
		row.resize(_cols)
		var wrow := PackedByteArray()
		wrow.resize(_cols)
		for c in _cols:
			var is_road_row := r % pitch < ROAD_CELLS
			var is_road_col := c % pitch < ROAD_CELLS
			row[c] = 1 if (is_road_row or is_road_col) else 0
			wrow[c] = 1 if _cell_in_water(r, c) else 0
		_grid.append(row)
		_water_cells.append(wrow)


func _cell_in_water(r: int, c: int) -> bool:
	if not has_water:
		return false
	return water_rect.intersects(_cell_rect(r, c))


## The world rectangle of one grid cell.
func _cell_rect(r: int, c: int) -> Rect2:
	return Rect2(_origin + Vector2(float(c), float(r)) * _cell, Vector2(_cell, _cell))


## The world rectangle of a run of cells, from (r0,c0) inclusive to (r1,c1)
## exclusive.
func _cells_rect(r0: int, c0: int, r1: int, c1: int) -> Rect2:
	return Rect2(
		_origin + Vector2(float(c0), float(r0)) * _cell,
		Vector2(float(c1 - c0), float(r1 - r0)) * _cell
	)


func _is_road(r: int, c: int) -> bool:
	if r < 0 or c < 0 or r >= _rows or c >= _cols:
		return false
	return _grid[r][c] == 1


func _is_water(r: int, c: int) -> bool:
	if r < 0 or c < 0 or r >= _rows or c >= _cols:
		return false
	return _water_cells[r][c] == 1


## A street coming into the city off the board edge.
func _is_entrance(r: int, c: int) -> bool:
	return (r == 0 or r == _rows - 1 or c == 0 or c == _cols - 1) and _is_road(r, c)


# ---------------------------------------------------------------- drawing

## Paint the blocks: the district's own ground tile, with a sidewalk on the ring
## that faces the street. The roads are drawn over their own cells by
## _draw_roads, and the water is left to the river.
##
## A block is a 3x3 stamp, so its ring and its lot are ONE cell apart and the
## cell in between is both. The ring is painted a cell wider than the block
## itself (a walk sits outside the lot, against the curb), so the lot keeps its
## own surface and the block does not read as a checkerboard.
func _fill_ground() -> void:
	for r in _rows:
		for c in _cols:
			if _is_road(r, c) or _is_water(r, c):
				continue
			var rect := _cell_rect(r, c)
			var tex := _block_ground(r, c)
			if tex != null:
				_add_tile(_ground_root, rect.position, tex)


## The ground under a block cell: the district's own surface, so a lawn is a
## lawn and a lot is a lot.
func _block_ground(r: int, c: int) -> Texture2D:
	var district := _district_for_block(_block_of(r), _block_rows())
	var tile_name := "ground_grass_overgrown"
	match district:
		"commercial":
			tile_name = "ground_sidewalk_a" if _is_sidewalk(r, c) else "ground_sidewalk_b_cracked_weeds"
		"industrial":
			tile_name = "ground_concrete_lot"
		"park":
			tile_name = "ground_grass_overgrown"
		_:
			tile_name = "ground_grass_overgrown"
	# The ring of cells around a block is a continuous walk: a fixed per-cell
	# choice of asphalt / cracked / weeds turns it into a checkerboard, so the
	# surface is picked from a hash of the block instead of the cell.
	if tile_name.begins_with("ground_sidewalk_b"):
		var n := _cell_hash(_block_of(r), _block_of(c))
		if n % 7 == 0:
			tile_name = "ground_asphalt_b_cracked"
		elif n % 7 == 1:
			tile_name = "ground_gravel"
		else:
			tile_name = "ground_sidewalk_a"
	return TileSetData.tile(tile_name)


## A stable hash of one block, so every cell of a block agrees on its surface.
func _cell_hash(a: int, b: int) -> int:
	var n := a * 73856093 ^ b * 19349663
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))


## Is this block cell on the ring that faces the street? The ring is the band
## between the curb and the lot: a cell next to a road, not the lot's own
## middle. With a 3-cell block that is the two cells on each side, and the lot
## keeps its centre.
func _is_sidewalk(r: int, c: int) -> bool:
	var pitch := ROAD_CELLS + BLOCK_CELLS
	var in_r := r % pitch
	var in_c := c % pitch
	# Cells before the block start or after it ends are the block's own ring,
	# so the walk runs right up against the curb.
	return in_r < ROAD_CELLS + 1 or in_r > pitch - 2 \
		or in_c < ROAD_CELLS + 1 or in_c > pitch - 2


## Lay the road tiles. Each road cell takes the tile that matches its
## neighbours: straight, corner, T or crossing, plus a crosswalk where a street
## comes into the city.
func _draw_roads() -> void:
	for r in _rows:
		for c in _cols:
			if not _is_road(r, c) or _is_water(r, c):
				continue
			var rect := _cell_rect(r, c)
			var n := _is_road(r - 1, c)
			var s := _is_road(r + 1, c)
			var w := _is_road(r, c - 1)
			var e := _is_road(r, c + 1)
			# The asphalt under every piece, so a tile with a transparent edge
			# never shows the grass through the road. A road cell with no
			# marking of its own (the inner lane of a two-wide street) is left
			# as plain asphalt: putting a second marking tile there doubled the
			# yellow lines and made the streets read as scribble.
			_add_tile(_roads_root, rect.position, TileSetData.tile(_lane_base(r, c)))
			var tex := _road_tile(n, s, w, e, r, c)
			if tex != null:
				_add_tile(_roads_root, rect.position, tex)
			if not ((n or s) and (w or e)):
				_road_spans.append({"rect": rect, "horizontal": w or e})


## Which cell of a two-wide street this one is. A street two tiles across is
## one lane in each direction: the yellow centre line belongs on the lane that
## faces the other carriageway, and the outer lane is plain asphalt with the
## edge markings. Getting this wrong is what stacked markings on top of each
## other.
func _lane_base(r: int, c: int) -> String:
	# A street runs along the row if it reaches left or right.
	var along_row := _is_road(r, c - 1) or _is_road(r, c + 1)
	var along_col := _is_road(r - 1, c) or _is_road(r + 1, c)
	if along_row and not along_col:
		# Horizontal street: the lane above the pair faces the one below. The
		# count is taken from the board's own top edge, not from the block
		# pitch: the grid starts on a road row, so the two lanes of a street are
		# (0,1), (3,4), (6,7)... and r % 3 would give the pair the same tile.
		var is_upper := ((r + _grid_row_offset()) % ROAD_CELLS) == 0
		return "road_arterial_h" if is_upper else "ground_asphalt_b_cracked"
	if along_col and not along_row:
		var is_left := ((c + _grid_col_offset()) % ROAD_CELLS) == 0
		return "road_arterial_v" if is_left else "ground_asphalt_b_cracked"
	return "ground_asphalt_a"


## The grid starts on a road row and a road column, so the first lane of every
## street pair is at an index that is 0 past a block, i.e. a multiple of the
## pitch.
func _grid_row_offset() -> int:
	return 0


func _grid_col_offset() -> int:
	return 0


func _road_tile(n: bool, s: bool, w: bool, e: bool, r: int, c: int) -> Texture2D:
	var count := int(n) + int(s) + int(w) + int(e)
	if count >= 3:
		if count == 4:
			return TileSetData.tile("road_intersection_4way")
		if not n:
			return TileSetData.tile("road_t_junction_S")
		if not e:
			return TileSetData.tile("road_t_junction_W")
		if not s:
			return TileSetData.tile("road_t_junction_N")
		return TileSetData.tile("road_t_junction_E")
	if count == 2:
		# A straight is drawn by its lane base, not by a full road tile: the
		# road tiles carry their own asphalt AND their own markings, so laying
		# one over the other doubled every line. Only the pieces that need
		# shape - corners, junctions, crossings - are drawn here.
		if n and s:
			return null
		if w and e:
			return null
		if s and e:
			return TileSetData.tile("road_turn_NW")
		if s and w:
			return TileSetData.tile("road_turn_NE")
		if n and e:
			return TileSetData.tile("road_turn_SW")
		return TileSetData.tile("road_turn_SE")
	# One way out: a stub at the board edge, drawn as a crosswalk into town.
	if _is_entrance(r, c):
		return TileSetData.tile("road_crosswalk_v" if (n or s) else "road_crosswalk_h")
	if n or s or w or e:
		return null
	return null


func _add_tile(parent: Node2D, pos: Vector2, tex: Texture2D) -> void:
	if tex == null:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	parent.add_child(spr)


# ------------------------------------------------------------------ blocks

func _pitch() -> int:
	return ROAD_CELLS + BLOCK_CELLS


func _block_cols() -> int:
	return int(floor(float(_cols) / float(_pitch())))


func _block_rows() -> int:
	return int(floor(float(_rows) / float(_pitch())))


## Which block a grid line belongs to.
func _block_of(index: int) -> int:
	return int(floor(float(index) / float(_pitch())))


## Which district a block belongs to. The band list is stretched over however
## many block rows the board has, so a bigger board means more of the same
## districts, never a different city.
func _district_for_block(block_row: int, block_rows: int) -> String:
	if districts.is_empty():
		return "residential"
	var index := int(floor(float(block_row) / float(maxi(block_rows, 1)) * float(districts.size())))
	index = clampi(index, 0, districts.size() - 1)
	return districts[index]


## Build every block that is on dry land.
func _build_blocks() -> void:
	var pitch := _pitch()
	for br in _block_rows():
		for bc in _block_cols():
			var r0 := br * pitch + ROAD_CELLS
			var c0 := bc * pitch + ROAD_CELLS
			var rect := _cells_rect(r0, c0, r0 + BLOCK_CELLS, c0 + BLOCK_CELLS)
			# A block the river runs through is left to the water.
			if _rect_in_water(rect):
				continue
			var district := _district_for_block(br, _block_rows())
			# The lot is the block inside its sidewalk ring. The ring is a cell
			# wide here, so the lot is inset by a cell, not by half of one.
			var lot := rect.grow(-_cell)
			if district == "park":
				_build_park(rect, lot)
				continue
			_build_lot(lot, district)


## A built block: a row of buildings along the street with their frontage
## facing it, and the back of the lot left open to fight in.
func _build_lot(lot: Rect2, district: String) -> void:
	var roofs: Array = ROOF_TILES.get(district, [])
	var facades: Array = FACADE_TILES.get(district, [])
	if roofs.is_empty() or facades.is_empty():
		return

	# How many buildings fit along the street side of the lot.
	var min_w := _cell * 2.0
	var count := maxi(1, int(floor(lot.size.x / min_w)))
	var slot := lot.size.x / float(count)
	var depth := minf(lot.size.y * 0.55, _cell * 2.0)
	var front := Rect2(lot.position.x, lot.position.y, lot.size.x, depth)

	for i in count:
		var w := minf(slot - 8.0, _cell * 2.0)
		var h := minf(depth, _cell * 2.0)
		var bx := front.position.x + slot * (float(i) + 0.5)
		var by := front.position.y + h * 0.5
		var footprint := Rect2(bx - w * 0.5, by - h * 0.5, w, h)
		if _near_spawn(footprint.get_center()):
			continue
		if _overlaps_taken(footprint):
			continue
		_build_one(footprint,
			String(roofs[_rng.randi() % roofs.size()]),
			String(facades[_rng.randi() % facades.size()]))
		_taken.append(footprint.grow(6.0))

	# A yard behind the buildings: a back fence, a shed, room to move.
	var yard := Rect2(lot.position.x, front.position.y + front.size.y, lot.size.x,
		lot.size.y - front.size.y)
	if yard.size.y > _cell * 0.5:
		_place_yard(yard, district)

	# One wreck on the street in front of the block.
	var street := Rect2(lot.position.x, lot.position.y - _cell * 1.5, lot.size.x, _cell)
	_place_wreck(street)


## The back of a block: a fence along its far side with a gap in the middle,
## and one or two pieces of clutter with clear ground around them.
##
## The street prop pass only ever looked at cells that are road AND road on
## both sides, which is never true for a two-wide street, so nothing was ever
## put on one. A wreck on the road that runs past a block is placed here
## instead: one per frontage, in the middle of the carriageway, clear of the
## junctions at both ends.
func _place_yard(yard: Rect2, district: String) -> void:
	var fence_len := minf(yard.size.x, _cell * 3.0)
	var fx := yard.get_center().x - fence_len * 0.5
	var fy := yard.position.y + yard.size.y - 14.0
	var pieces := int(fence_len / 32.0)
	for i in pieces:
		var pos := Vector2(fx + 16.0 + float(i) * 32.0, fy)
		# A gap in the middle of the fence line, so the yard opens onto the lot.
		if absf(pos.x - yard.get_center().x) > 40.0:
			_add_breakable("fence_wood_h", pos, 0.5, Rect2(-16, -16, 32, 32))

	var pool: Array = PROP_TILES.get(district, PROP_TILES["residential"])
	if pool.is_empty():
		return
	var count := 1 + _rng.randi() % 2
	for i in count:
		var tile_name := String(pool[_rng.randi() % pool.size()])
		var pos := yard.get_center() + Vector2(
			_rng.randf_range(-yard.size.x * 0.32, yard.size.x * 0.32),
			_rng.randf_range(-yard.size.y * 0.28, yard.size.y * 0.28)
		)
		_add_breakable(tile_name, pos, 0.5, Rect2(-46, -46, 92, 92))


## A single wreck somewhere along a run of street, if the spot is free.
func _place_wreck(street: Rect2) -> void:
	if street.size.x < _cell * 2.0:
		return
	if _rng.randf() > 0.55:
		return
	var pool: Array = PROP_TILES["street"]
	if pool.is_empty():
		return
	var tile_name := String(pool[_rng.randi() % pool.size()])
	# Middle of the street band, somewhere along it, never right at a corner.
	var pos := Vector2(
		_rng.randf_range(street.position.x + _cell,
			street.position.x + street.size.x - _cell),
		street.get_center().y
	)
	_add_breakable(tile_name, pos, 0.5, Rect2(-40, -40, 80, 80))


## One building: roof tiles across the whole footprint, a facade row along the
## street side, and one breakable body under the lot so it takes damage and
## shatters as one thing.
func _build_one(footprint: Rect2, roof_tile: String, facade_tile: String) -> void:
	var tile := _cell
	var y := footprint.position.y
	while y < footprint.position.y + footprint.size.y - 0.5:
		var x := footprint.position.x
		while x < footprint.position.x + footprint.size.x - 0.5:
			_add_tile(_buildings_root, Vector2(x, y), TileSetData.tile(roof_tile))
			x += tile
		y += tile

	var facade := TileSetData.tile(facade_tile)
	if facade != null:
		var fx := footprint.position.x
		var fy := footprint.position.y + footprint.size.y - tile * 0.5
		while fx < footprint.position.x + footprint.size.x - 0.5:
			_add_tile(_buildings_root, Vector2(fx, fy), facade)
			fx += tile

	_add_body(footprint)


## A park block: the grass is already painted, so this adds the crossing paths,
## the trees and the bushes.
func _build_park(block: Rect2, lot: Rect2) -> void:
	_add_rect(_ground_root, Rect2(lot.position.x, block.get_center().y - 9.0,
		lot.size.x, 18.0), COL_PATH)
	_add_rect(_ground_root, Rect2(block.get_center().x - 9.0, lot.position.y,
		18.0, lot.size.y), COL_PATH)

	var trees := 3 + _rng.randi() % 3
	for i in trees:
		var pos := lot.get_center() + Vector2(
			_rng.randf_range(-lot.size.x * 0.4, lot.size.x * 0.4),
			_rng.randf_range(-lot.size.y * 0.4, lot.size.y * 0.4)
		)
		# Keep the crossing paths clear.
		if absf(pos.x - block.get_center().x) < 30.0 or absf(pos.y - block.get_center().y) < 30.0:
			continue
		_add_breakable(
			"prop_tree_douglas_fir" if _rng.randf() < 0.5 else "prop_tree_maple_autumn",
			pos, 0.6, Rect2(-50, -50, 100, 100))
	for i in 2:
		var pos := lot.get_center() + Vector2(
			_rng.randf_range(-lot.size.x * 0.4, lot.size.x * 0.4),
			_rng.randf_range(-lot.size.y * 0.4, lot.size.y * 0.4)
		)
		if absf(pos.x - block.get_center().x) < 34.0 or absf(pos.y - block.get_center().y) < 34.0:
			continue
		_add_breakable("prop_bush_blackberry", pos, 0.5, Rect2(-40, -40, 80, 80))


# ------------------------------------------------------------------- props

## Every prop the tileset offers, and where it belongs. A wrecked taxi only
## ever appears on a street, a blackberry bush only on grass.
const PROP_TILES: Dictionary = {
	"commercial": [
		"prop_dumpster", "prop_fire_hydrant", "prop_trash_bags",
		"prop_barrier_h", "prop_crates",
	],
	"residential": [
		"prop_tree_maple_autumn", "prop_bush_blackberry", "prop_trash_bags",
		"prop_sandbags", "prop_crates",
	],
	"industrial": [
		"prop_crates", "prop_debris_pile", "prop_dumpster", "prop_barrier_h",
		"prop_sandbags", "prop_manhole",
	],
	"park": [
		"prop_tree_douglas_fir", "prop_tree_maple_autumn", "prop_bush_blackberry",
		"prop_debris_pile",
	],
	"street": [
		"prop_car_red_wreck", "prop_car_blue_wreck", "prop_car_taxi_green",
		"prop_car_white_van", "prop_manhole", "prop_fire_hydrant",
		"prop_streetlight_fallen", "prop_barrier_h",
	],
}

## The building kit: a roof and the facade row that faces the street. Every one
## of these is a real tile in the Seattle set, so a building is assembled from
## the art rather than a single tile standing in for a whole structure.
const ROOF_TILES: Dictionary = {
	"commercial": [
		"bldg_roof_flat_ac", "bldg_roof_flat_skylight",
		"bldg_roof_flat_vents", "bldg_roof_flat_collapsed",
		"bldg_roof_office_glass_a", "bldg_roof_office_glass_b",
	],
	"residential": [
		"house_roof_gable_grey", "house_roof_gable_brown",
		"house_roof_gable_green", "house_roof_gable_red",
		"house_roof_gable_tarp", "house_roof_gable_v_grey",
	],
	"industrial": [
		"bldg_roof_flat_collapsed", "bldg_roof_flat_vents",
		"bldg_roof_flat_ac",
	],
	"park": [],
}

const FACADE_TILES: Dictionary = {
	"commercial": [
		"bldg_facade_storefront_boarded", "bldg_facade_storefront_broken",
		"bldg_facade_coffee_shop", "bldg_facade_pharmacy",
		"bldg_facade_office_glass", "bldg_facade_bank_door",
	],
	"residential": [
		"house_facade_craftsman_green", "house_facade_blue_boarded",
		"house_facade_yellow", "house_facade_grey_garage",
	],
	"industrial": [
		"bldg_facade_storefront_boarded", "bldg_facade_storefront_broken",
		"bldg_facade_office_glass",
	],
	"park": [],
}


## Wrecks along the streets: on long straights only, in the middle of the
## carriageway, never on a junction and never on the player's spawn.
func _place_street_props() -> void:
	var wrecks := 0
	for r in _rows:
		for c in _cols:
			if not _is_road(r, c) or _is_water(r, c) or _is_entrance(r, c):
				continue
			var n := _is_road(r - 1, c)
			var s := _is_road(r + 1, c)
			var w := _is_road(r, c - 1)
			var e := _is_road(r, c + 1)
			# Junctions and corners stay clear, so the streets stay drivable.
			if (n or s) and (w or e):
				continue
			if not (n or s or w or e):
				continue
			# Only some of the straights get something on them.
			if _rng.randf() > 0.22:
				continue
			var pos := _cell_rect(r, c).get_center()
			if _near_spawn(pos):
				continue
			var pool: Array = PROP_TILES["street"]
			var tile_name := String(pool[_rng.randi() % pool.size()])
			if _add_breakable(tile_name, pos, 0.5, Rect2(-40, -40, 80, 80)):
				wrecks += 1
	print("[city] level %d: %d street props on %d straights" % [
		_audit_level, wrecks, _road_spans.size()
	])


# ------------------------------------------------------------- placement

## Add a breakable from a tileset tile, if the spot is free. Everything on the
## board goes through here, so nothing can end up inside anything else.
func _add_breakable(tile_name: String, pos: Vector2, scale_factor: float,
	footprint_local: Rect2) -> bool:
	var tex := TileSetData.tile(tile_name)
	if tex == null:
		return false
	var footprint := Rect2(
		pos + footprint_local.position * scale_factor,
		footprint_local.size * scale_factor
	)
	if _rect_in_water(footprint) or _near_spawn(pos) or _overlaps_taken(footprint):
		return false
	var item := BreakableBuilder.create_from_texture(tex, 34, _rng.randi())
	if item == null:
		return false
	# Art only, no solid body: a prop on a board with collisions off can never
	# stop the player or block an enemy's line of sight.
	if not collisions_enabled:
		item.collision_layer = 0
		item.collision_mask = 0
	item.position = pos
	item.scale = Vector2(scale_factor, scale_factor)
	_props_root.add_child(item)
	_taken.append(footprint)
	return true


## The body a building stands on: a solid, breakable wall the size of its
## footprint, so the whole structure takes damage as one thing.
func _add_body(footprint: Rect2) -> void:
	if not collisions_enabled:
		return
	var item := BreakableBuilder.create_building(_rng.randi())
	if item == null:
		return
	# The drawn body is a stand-in for the footprint: it is what bullets and
	# the player collide with, sized and placed to match the tiles above it.
	var drawn := Vector2(88.0, 104.0)
	item.position = footprint.get_center()
	item.scale = Vector2(
		maxf(footprint.size.x / drawn.x, 0.1),
		maxf(footprint.size.y / drawn.y, 0.1)
	)
	_buildings_root.add_child(item)


## Two footprints are allowed to sit next to each other, never inside each
## other. The gap keeps a wreck from touching a house.
func _overlaps_taken(footprint: Rect2) -> bool:
	for other in _taken:
		if other.intersects(footprint):
			return true
	return false


## Nothing spawns on top of the player's start position.
func _near_spawn(pos: Vector2) -> bool:
	return pos.length() < SPAWN_CLEAR_RADIUS


func _in_water(pos: Vector2) -> bool:
	return has_water and water_rect.has_point(pos)


## Does any part of this rect touch the river? A point test is not enough: a
## road runs for hundreds of pixels, and one end can be dry ground while the
## middle is under water. Everything that places something big asks this.
func rect_in_water(rect: Rect2) -> bool:
	return _rect_in_water(rect)


func _rect_in_water(rect: Rect2) -> bool:
	if not has_water:
		return false
	return water_rect.intersects(rect)


## How far along the river a bridge's centre sits, in world units. The river
## runs along x when horizontal, y when vertical.
func bridge_along(i: int) -> float:
	if i < 0 or i >= bridge_spots.size():
		return 0.0
	var span: float = board.x if water_horizontal else board.y
	return (bridge_spots[i] - 0.5) * span


## The nearest bridge to a given world coordinate along the river, and how far
## off it is. Used to route a street to a crossing instead of over the water.
func nearest_bridge(along: float) -> Dictionary:
	if bridge_spots.is_empty():
		return {}
	var best := 0
	var best_d := INF
	for i in bridge_spots.size():
		var d := absf(bridge_along(i) - along)
		if d < best_d:
			best_d = d
			best = i
	return {"index": best, "along": bridge_along(best), "distance": best_d}


# ------------------------------------------------------------------ report

## Say out loud what was built, so a bad map shows up in the log instead of on
## the screen. A prop inside another prop is the thing that made the old maps
## read as a junk pile, so it is counted every build.
func _report() -> void:
	var overlaps := 0
	for i in _taken.size():
		for j in range(i + 1, _taken.size()):
			if _taken[i].intersects(_taken[j]):
				overlaps += 1
	print("[city] level %d: %dx%d cells of %dpx, %d blocks, %d props, %d overlaps, water %s, %d bridges" % [
		_audit_level, _cols, _rows, int(_cell), _block_rows() * _block_cols(),
		_taken.size(), overlaps, ("yes" if has_water else "no"), bridge_spots.size()
	])
	_report_breakables.call_deferred()


func _report_breakables() -> void:
	print("[city] level %d: %d breakables on the board" % [
		_audit_level, get_tree().get_nodes_in_group("breakable").size()
	])


# ----------------------------------------------------------------- drawing

func _add_rect(parent: Node2D, rect: Rect2, color: Color) -> void:
	var node := ColorRect.new()
	node.position = rect.position
	node.size = rect.size
	node.color = color
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)


## Tiny helper node that draws a filled circle patch of ground.
class _CirclePatch extends Node2D:
	var centre: Vector2 = Vector2.ZERO
	var radius: float = 10.0
	var color: Color = Color.WHITE

	func _ready() -> void:
		z_index = 0
		queue_redraw()

	func _draw() -> void:
		draw_circle(centre, radius, color)


func _add_circle(parent: Node2D, centre: Vector2, radius: float, color: Color) -> void:
	var node := _CirclePatch.new()
	node.centre = centre
	node.radius = radius
	node.color = color
	parent.add_child(node)
