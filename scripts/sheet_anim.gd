extends RefCounted

## Turns one of the unit atlases in spritesheets/units/ into a SpriteFrames.
##
## The atlases are all 10 rows tall. The unit is drawn small in the top-left of
## each cell with a lot of empty space around it, and the last columns are
## attack/effect frames rather than poses. So we take the LEFT BLOCK of columns
## (the walk cycle) and crop every frame to its own ink, which centres the unit
## and stops it floating off to one side.
##
## Cell size is derived from the image height: rows are always 10.

const ROWS := 10
## How many left-hand columns are poses. The rest are effects. This is only a
## fallback: most sheets carry a real 7-10 frame walk, so the run is measured
## per sheet (see _walk_columns) and a sheet with one long stride stops
## stuttering through a three-frame loop.
const WALK_COLS := 3
## Pixels of transparent padding kept around each cropped frame.
const MARGIN := 1
## The widest a walk run is allowed to be. Beyond this the later columns are
## attack/effect art rather than more poses.
const MAX_WALK_COLS := 10
## A frame whose ink shrinks below this share of the run's widest frame is an
## effect frame (a swing trail, a spell burst), not a pose.
const MIN_POSE_SCALE := 0.30

## The hand-made player sheet has its own layout and is not one of the 10-row
## unit atlases: 96x64 cells, 16 columns, and one ROW per direction per action.
const PLAYER_CELL := Vector2i(96, 64)
const PLAYER_ROWS := {
	"walk_down": 0, "walk_up": 1, "walk_left": 2, "walk_right": 3,
	"dash_down": 4, "dash_up": 5, "dash_left": 6, "dash_right": 7,
	"hit_down": 8, "hit_up": 9, "hit_left": 10, "hit_right": 11,
	"death_down": 12, "death_up": 13, "death_left": 14, "death_right": 15,
}
## Frames per row where the row is not a full 16.
const PLAYER_FRAME_COUNTS := {
	"hit_down": 13, "hit_up": 13, "hit_left": 13, "hit_right": 13,
	"death_down": 12, "death_up": 12, "death_left": 12, "death_right": 12,
}


## Build an AnimatedSprite2D's frames from a sheet path.
## Returns null when the sheet can't be read.
## Built sheets, kept for the life of the run: the same decode-heavy work as a
## pack, and the roster asks for the same sheets again and again.
static var _cache: Dictionary = {}


## Decode a sheet straight from the project's own files.
##
## The bytes are read with FileAccess rather than through the resource loader
## on purpose: Godot caches imported textures, and a stale cached copy of a
## rebuilt atlas renders the whole sheet in one frame. This works in an
## exported build as well, because FileAccess still sees the original file
## beside the .import sidecar.
static func _decode_sheet(sheet_path: String) -> Image:
	var img := Image.new()
	var tex := load(sheet_path) as Texture2D
	if tex != null:
		var from_tex := tex.get_image()
		if from_tex != null and not from_tex.is_empty():
			return from_tex
	var raw := FileAccess.get_file_as_bytes(sheet_path)
	if raw.is_empty():
		push_warning("sheet_anim: could not read %s" % sheet_path)
		return null
	if img.load_png_from_buffer(raw) != OK:
		push_warning("sheet_anim: could not decode %s" % sheet_path)
		return null
	return img


static func frames_from_sheet(sheet_path: String, fps: float = 6.0) -> SpriteFrames:
	var key := "%s@%.2f" % [sheet_path, fps]
	if _cache.has(key):
		return _cache[key]
	var built := _build_sheet(sheet_path, fps)
	_cache[key] = built
	return built


static func _build_sheet(sheet_path: String, fps: float) -> SpriteFrames:
	var img := _decode_sheet(sheet_path)
	if img == null:
		return null

	var cell := img.get_height() / ROWS
	if cell <= 0:
		push_warning("sheet_anim: %s has no usable cells" % sheet_path)
		return null

	# The walk cycle is the top row of poses. Later rows are other directions
	# and actions; the game flips the sprite for facing, so one row is enough.
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	# Measure this sheet's own walk cycle instead of assuming three columns.
	var cols := _walk_columns(img, cell)

	_add_cycle(frames, &"idle", img, cell, 0, cols, fps * 0.8)
	_add_cycle(frames, &"walk", img, cell, 0, cols, fps)
	_add_cycle(frames, &"attack", img, cell, 0, cols, fps * 1.6)
	_add_cycle(frames, &"death", img, cell, 0, cols, fps * 0.8)
	return frames


## Build the four-direction player frames from the hand-made soldier sheet.
##
## Unlike the unit atlases this sheet is already tight: 96x64 cells, feet at
## y=62, 16 columns of real animation per row, and four rows per action (one per
## facing). Every frame is kept whole and aligned by its bottom-centre, so the
## feet stay planted when he turns and the gun pivot stays on his centre.
static func player_frames(sheet_path: String, fps: float = 12.0) -> SpriteFrames:
	var img := _decode_sheet(sheet_path)
	if img == null:
		return null

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	# Every animation is named "<action>_<facing>" so Player.gd can pick by aim.
	for anim_name in PLAYER_ROWS.keys():
		var row: int = PLAYER_ROWS[anim_name]
		var count: int = PLAYER_FRAME_COUNTS.get(anim_name, 16)
		var action := String(anim_name).split("_")[0]
		var speed := fps
		match action:
			"walk": speed = fps
			"dash": speed = fps * 1.6
			"hit": speed = fps * 1.2
			"death": speed = fps * 0.7
		var loops := action == "walk"
		_add_player_cycle(frames, StringName(anim_name), img, row, count, speed, loops)
	return frames


static func _add_player_cycle(
	frames: SpriteFrames,
	anim: StringName,
	img: Image,
	row: int,
	count: int,
	fps: float,
	loops: bool
) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, loops)
	var cell := PLAYER_CELL
	for col in count:
		var tex := ImageTexture.create_from_image(
			img.get_region(Rect2i(col * cell.x, row * cell.y, cell.x, cell.y))
		)
		frames.add_frame(anim, tex)


## How many columns of the top row are real poses for this sheet.
##
## Scans left to right while the cell still holds ink, and drops trailing cells
## whose ink is far smaller than the run's widest (those are effect frames).
## Returns WALK_COLS when the sheet gives us nothing better, so no sheet that
## worked before can end up with zero frames.
static func _walk_columns(img: Image, cell: int) -> int:
	var cols := img.get_width() / cell
	var sizes: Array[int] = []
	for col in mini(cols, MAX_WALK_COLS):
		var region := Rect2i(col * cell, 0, cell, cell)
		var ink := _ink_box(img.get_region(region))
		if ink.size.x <= 0 or ink.size.y <= 0:
			break
		# A cell's art can spill over into the next one (the death obelisk's
		# explosion does), which makes the box wider than the cell itself. A
		# real pose never is, so a box wider than the cell means the run ends
		# at the column before it.
		if ink.size.x > cell or ink.size.y > cell:
			break
		sizes.append(maxi(ink.size.x, ink.size.y))

	if sizes.is_empty():
		return WALK_COLS

	var widest := 0
	for s in sizes:
		widest = maxi(widest, s)

	var poses := sizes.size()
	while poses > 1 and float(sizes[poses - 1]) < float(widest) * MIN_POSE_SCALE:
		poses -= 1

	return maxi(poses, 1)


## Slice one run of columns into an animation.
static func _add_cycle(
	frames: SpriteFrames,
	anim: StringName,
	img: Image,
	cell: int,
	row: int,
	count: int,
	fps: float
) -> void:
	frames.add_animation(anim)
	frames.set_animation_loop(anim, true)
	frames.set_animation_speed(anim, maxf(fps, 0.1))

	for col in count:
		var region := Rect2i(col * cell, row * cell, cell, cell)
		var frame := _cropped(img, region)
		if frame == null:
			continue
		frames.add_frame(anim, ImageTexture.create_from_image(frame))

	# An animation with no frames would crash the sprite; fall back to a blank.
	if frames.get_frame_count(anim) == 0:
		var blank := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		blank.fill(Color(0, 0, 0, 0))
		frames.add_frame(anim, ImageTexture.create_from_image(blank))


## Copy a cell, trimmed to the pixels that actually have ink in them.
static func _cropped(img: Image, region: Rect2i) -> Image:
	var cell_img := img.get_region(region)
	var ink := _ink_box(cell_img)
	if ink.size.x <= 0 or ink.size.y <= 0:
		return null

	var padded := Rect2i(
		maxi(ink.position.x - MARGIN, 0),
		maxi(ink.position.y - MARGIN, 0),
		mini(ink.size.x + MARGIN * 2, cell_img.get_width() - maxi(ink.position.x - MARGIN, 0)),
		mini(ink.size.y + MARGIN * 2, cell_img.get_height() - maxi(ink.position.y - MARGIN, 0))
	)
	return cell_img.get_region(padded)


static func _ink_box(img: Image) -> Rect2i:
	var min_x := img.get_width()
	var min_y := img.get_height()
	var max_x := -1
	var max_y := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.05:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Build frames from a hand-made sheet laid out as one ROW per animation.
##
## Unlike the unit atlases this needs no guesswork: the caller says which row
## holds which animation and how many frames are on it, so nothing is measured
## and nothing is cropped. Frames are read whole, at their own grid position,
## which keeps the artist's baseline exactly where they drew it - the creature
## will not bob or slide between frames.
##
## `rows` maps an animation name to {"row": int, "frames": int}.
## `loops` lists the animations that repeat; the rest play once and hold.
static func rows_frames(
	sheet_path: String,
	rows: Dictionary,
	cell: Vector2i,
	fps: float = 8.0,
	loops: PackedStringArray = PackedStringArray()
) -> SpriteFrames:
	var tex: Texture2D = load(sheet_path)
	if tex == null:
		push_warning("sheet_anim: could not load %s" % sheet_path)
		return null
	var img: Image = tex.get_image()
	if img == null:
		push_warning("sheet_anim: %s has no image" % sheet_path)
		return null

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	for key in rows.keys():
		var anim := StringName(key)
		var row: int = rows[key].get("row", 0)
		var count: int = rows[key].get("frames", 1)
		frames.add_animation(anim)
		frames.set_animation_speed(anim, maxf(fps, 0.1))
		frames.set_animation_loop(anim, loops.has(key))
		for col in count:
			var region := Rect2i(col * cell.x, row * cell.y, cell.x, cell.y)
			if region.end.x > img.get_width() or region.end.y > img.get_height():
				continue
			var frame := img.get_region(region)
			frames.add_frame(anim, ImageTexture.create_from_image(frame))
		if frames.get_frame_count(anim) == 0:
			var blank := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			blank.fill(Color(0, 0, 0, 0))
			frames.add_frame(anim, ImageTexture.create_from_image(blank))
	return frames

## ------------------------------------------------------- ATLAS BY ROW NAME
## Some packs (the Cyber Marksman is one) ship as folders: one folder per
## animation, one per direction. Those were packed into a single atlas where
## every animation is a row, and a JSON beside it says which row is which.
##
## This reads that JSON and builds every animation in it, named
## "<anim>_<dir>" in lower case, so Idle/W becomes idle_w and the existing
## facing code in Player.gd finds it without changes.
static func atlas_frames(atlas_path: String, spec_path: String, fps: float = 10.0) -> SpriteFrames:
	var spec_file := FileAccess.open(spec_path, FileAccess.READ)
	if spec_file == null:
		push_error("No atlas spec at %s" % spec_path)
		return null
	var parsed: Variant = JSON.parse_string(spec_file.get_as_text())
	spec_file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return null
	var spec: Dictionary = parsed
	var cell: Array = (spec["cell"] as Array)
	var cell_size := Vector2i(int(cell[0]), int(cell[1]))

	# Read the PNG's bytes directly and decode them, rather than going through
	# the resource loader: Godot caches imported textures, and a stale cached
	# copy of a rebuilt atlas renders the whole sheet in one frame.
	var image := _decode_sheet(atlas_path)
	if image == null:
		push_error("Could not read atlas %s" % atlas_path)
		return null
	var sheet := ImageTexture.create_from_image(image)

	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")

	var looping := PackedStringArray(["idle", "walking", "walk", "run", "walk_rifle", "run_rifle"])

	for entry in (spec["rows"] as Array):
		var row: Dictionary = entry
		var anim_name := String(entry["anim"]).to_lower()
		var dir_name := String(entry["dir"]).to_lower()
		var key := StringName("%s_%s" % [anim_name, dir_name])
		var count := int(entry["frames"])
		var row_index := int(entry["row"])

		frames.add_animation(key)
		var loops := false
		for p in looping:
			if anim_name.begins_with(p):
				loops = true
				break
		frames.set_animation_loop(key, loops)
		frames.set_animation_speed(key, fps)

		for i in count:
			var atlas_tex := AtlasTexture.new()
			atlas_tex.atlas = sheet
			atlas_tex.region = Rect2(
				Vector2(i * cell_size.x, row_index * cell_size.y),
				Vector2(cell_size)
			)
			frames.add_frame(key, atlas_tex)
	return frames
