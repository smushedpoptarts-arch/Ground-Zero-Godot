extends RefCounted

## The Seattle tileset: 91 hand-drawn 128x128 tiles in one sheet, with a CSV
## beside it naming every tile and where it sits. Read straight from the file,
## so there is no import step and no cached copy to go stale.

const SHEET := "res://assets/11UNZIPPED ASSETS/tiles/seattle_tileset.png"
## The battle-damaged version of the same set: same grid, same index, every
## tile with craters, bullet holes and broken glass baked in. Later levels
## stand on this one.
const DAMAGED_SHEET := "res://assets/11UNZIPPED ASSETS/tiles/damage_sheet.png"
const INDEX := "res://assets/11UNZIPPED ASSETS/tiles/tile_index.csv"
const TILE := 128

## Ground tiles that tile seamlessly and read as a street: asphalt, sidewalk,
## overgrown grass, mud, dirt, gravel, concrete. The road tiles need matching
## edges, so they are left for the city builder to place.
const GROUND_TILES: Array[String] = [
	"ground_asphalt_a",
	"ground_asphalt_b_cracked",
	"ground_asphalt_c_puddle",
	"ground_asphalt_d_burnt",
	"ground_sidewalk_a",
	"ground_sidewalk_b_cracked_weeds",
	"ground_grass_overgrown",
	"ground_grass_dead",
	"ground_grass_mud",
	"ground_dirt",
	"ground_gravel",
	"ground_concrete_lot",
]

static var _sheet: Texture2D = null
static var _damaged_sheet: Texture2D = null
static var _index: Dictionary = {}
## True when the game is standing on the damaged tileset.
static var damaged: bool = false


## The whole sheet, decoded once and kept. `want_damaged` picks the battle-worn
## version, which shares the index with the clean one.
static func sheet(want_damaged: bool = false) -> Texture2D:
	if want_damaged:
		if _damaged_sheet == null:
			_damaged_sheet = _decode(DAMAGED_SHEET)
		if _damaged_sheet != null:
			return _damaged_sheet
	if _sheet == null:
		_sheet = _decode(SHEET)
	return _sheet


static func _decode(path: String) -> Texture2D:
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(raw) != OK:
		return null
	return ImageTexture.create_from_image(img)


## Switch the whole board to the clean set or the battle-damaged one. The level
## manager calls this per level.
static func set_damaged(on: bool) -> void:
	damaged = on


## name -> Vector2i column/row, read from the CSV.
static func index() -> Dictionary:
	if not _index.is_empty():
		return _index
	var f := FileAccess.open(INDEX, FileAccess.READ)
	if f == null:
		return _index
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("name"):
			continue
		var parts := line.split(",")
		if parts.size() < 4:
			continue
		_index[parts[0]] = Vector2i(int(parts[2]), int(parts[3]))
	f.close()
	return _index


## One tile as a ready-to-draw texture.
static func tile(name: String) -> AtlasTexture:
	var at: Vector2i = index().get(name, Vector2i(-1, -1))
	var tex := sheet(damaged)
	if tex == null or at.x < 0:
		return null
	var out := AtlasTexture.new()
	out.atlas = tex
	out.region = Rect2(at.x * TILE, at.y * TILE, TILE, TILE)
	return out


## A tile picked by position, so the ground can vary without repeating.
static func ground_at(x: int, y: int) -> AtlasTexture:
	if GROUND_TILES.is_empty():
		return null
	# A cheap hash of the cell keeps the pattern stable but never obviously
	# repeating.
	var h := absi((x * 73856093) ^ (y * 19349663))
	return tile(GROUND_TILES[h % GROUND_TILES.size()])
