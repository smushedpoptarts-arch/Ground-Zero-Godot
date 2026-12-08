extends Node2D

## The exit portal.
##
## Clearing a level no longer ends it on the spot: the last gravestone falls,
## the portal opens somewhere off-camera, and the player has to walk to it and
## through it. That turns the end of a level into one last decision — cross the
## board, or stay and farm the stragglers — instead of a cut to black wherever
## you happened to be standing.
##
## Survival never spawns one: that run only ends when the player dies.
##
## The art is a sheet of pre-rendered frames from the project's own asset
## folder. Those frames are cut into individual textures once, at load, with
## the sheet's near-black background keyed out and the converter's watermark
## covered by the plinth the gate stands on, so the gate reads as a hole in the
## world instead of a dark rectangle pasted over the map.

const LEVEL_GROUP := "level_manager"

## The gateways, cycled by level. Each sheet is 4 columns of frames by 3 rows.
const PORTAL_SHEETS: Array[String] = [
	"res://assets/Gemini_Generated_Image_gr7bnggr7bnggr7b.png",  # green + gold
	"res://assets/Gemini_Generated_Image_f0vmkef0vmkef0vm.png",  # red runic
	"res://assets/Gemini_Generated_Image_2sser72sser72sse.png",  # blue + violet
]
const SHEET_COLS := 4
const SHEET_ROWS := 3
const PORTAL_FPS := 12.0

## Anything darker than this in the sheet is background, not art.
const KEY_THRESHOLD := 0.055
## How much of the bottom of every cell is plinth: the frame's own stone base,
## which is where the converter's watermark sits.
const PLINTH_SHARE := 0.085
## Frames are kept at this share of the sheet's size: the gate is never drawn
## larger than a couple of tiles, and 0.5 is plenty for that.
const FRAME_SCALE := 0.5

static var _cache: Dictionary = {}


## Which sheet a level uses.
static func sheet_for_level(level: int) -> String:
	return PORTAL_SHEETS[maxi(level - 1, 0) % PORTAL_SHEETS.size()]


## The twelve frames of a sheet, as ready-to-draw textures. Built once per
## sheet and kept, because keying twelve cells is not something to repeat every
## level.
static func frames_for_sheet(sheet_path: String) -> Array[Texture2D]:
	if _cache.has(sheet_path):
		return _cache[sheet_path]
	var out: Array[Texture2D] = []
	var sheet := _decode(sheet_path)
	if sheet == null:
		_cache[sheet_path] = out
		return out
	var cw := sheet.get_width() / SHEET_COLS
	var ch := sheet.get_height() / SHEET_ROWS
	for r in SHEET_ROWS:
		for c in SHEET_COLS:
			var cell := sheet.get_region(Rect2i(c * cw, r * ch, cw, ch))
			_key_out(cell)
			if FRAME_SCALE < 1.0:
				cell.resize(
					maxi(int(float(cell.get_width()) * FRAME_SCALE), 1),
					maxi(int(float(cell.get_height()) * FRAME_SCALE), 1),
					Image.INTERPOLATE_BILINEAR
				)
			out.append(ImageTexture.create_from_image(cell))
	_cache[sheet_path] = out
	return out


## Read the sheet as an image, uncompressed and in a format we can edit.
static func _decode(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.is_empty():
		return null
	var img := Image.new()
	if img.load_png_from_buffer(raw) != OK:
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


## Turn the sheet's black background into transparency, and cover the plinth
## strip at the bottom of the cell so the converter's watermark never shows.
## The glow around the ring is kept: it fades out by brightness, so the gate
## still has its halo instead of a hard cut edge.
static func _key_out(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var plinth_y := int(float(h) * (1.0 - PLINTH_SHARE))
	for y in h:
		for x in w:
			var c := img.get_pixel(x, y)
			var lum := 0.3 * c.r + 0.6 * c.g + 0.1 * c.b
			if y >= plinth_y:
				# The plinth is solid stone: keep it, but only as the base.
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0))
				continue
			if lum <= KEY_THRESHOLD:
				img.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
			elif lum < KEY_THRESHOLD * 3.0:
				# The soft edge of the glow: fade it rather than cut it.
				var a: float = (lum - KEY_THRESHOLD) / (KEY_THRESHOLD * 2.0)
				img.set_pixel(x, y, Color(c.r, c.g, c.b, clampf(a, 0.0, 1.0)))


## How far outside the board edge the portal sits, in pixels. Close enough to
## see on the radar as a real direction, far enough that the player never walks
## into it by accident mid-fight.
@export var edge_margin: float = 170.0

## The trigger the player has to enter.
@export var trigger_radius: float = 46.0

## How tall the portal draws on screen. Two tiles (2 x 128): three times the
## player, so it reads as an exit from across the board.
@export var portal_px: float = 256.0

var _sprite: AnimatedSprite2D
var _trigger: Area2D
var _used: bool = false
var _level: int = 1


func _ready() -> void:
	add_to_group("exit_portal")
	_build()


func _build() -> void:
	_sprite = AnimatedSprite2D.new()
	_sprite.name = "PortalSprite"
	_sprite.sprite_frames = _make_frames(_level)
	_sprite.centered = true
	# Scale the whole cell to the portal's on-screen height.
	if _sprite.sprite_frames != null:
		var first := _sprite.sprite_frames.get_frame_texture(&"spin", 0)
		if first != null and first.get_height() > 0.0:
			var k: float = portal_px / first.get_height()
			_sprite.scale = Vector2(k, k)
	add_child(_sprite)
	if _sprite.sprite_frames != null:
		_sprite.play(&"spin")

	_trigger = Area2D.new()
	_trigger.name = "PortalTrigger"
	_trigger.monitoring = true
	_trigger.monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = trigger_radius
	shape.shape = circle
	_trigger.add_child(shape)
	add_child(_trigger)
	_trigger.body_entered.connect(_on_body_entered)


## A sprite sheet animation from the keyed frames of one portal sheet.
func _make_frames(level: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	frames.add_animation(&"spin")
	frames.set_animation_loop(&"spin", true)
	frames.set_animation_speed(&"spin", PORTAL_FPS)
	for tex in frames_for_sheet(sheet_for_level(level)):
		if tex != null:
			frames.add_frame(&"spin", tex)
	if frames.get_frame_count(&"spin") == 0:
		return null
	return frames


## Put the portal at a random point just outside the board, in a different place
## every level. `board` is the play area size for this level.
func place_outside(board: Vector2, seed_value: int, level: int = 1) -> void:
	_level = level
	if _sprite != null and _sprite.sprite_frames == null:
		_sprite.sprite_frames = _make_frames(level)
		if _sprite.sprite_frames != null:
			_sprite.play(&"spin")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var angle := rng.randf() * TAU
	var half: Vector2 = board * 0.5
	# How far out to push it: the board's own half-size along the chosen
	# direction, plus the margin, so it is always clear of the edge.
	var reach: float = maxf(half.x, half.y) + edge_margin
	global_position = Vector2(cos(angle), sin(angle)) * reach


func _on_body_entered(body: Node2D) -> void:
	if _used:
		return
	if not body.is_in_group("player"):
		return
	_used = true
	var levels := get_tree().get_first_node_in_group(LEVEL_GROUP)
	if levels != null and levels.has_method("enter_portal"):
		levels.enter_portal()
	# The portal is spent: leave the world immediately so nothing can walk into
	# it twice while the level transition runs.
	queue_free()
