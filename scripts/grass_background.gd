extends Node2D

const TileSetData = preload("res://scripts/tile_set_data.gd")

## The ground the whole game stands on: a ruined street surface.
##
## One hand-drawn 128x128 texture, tiled by the camera so the board has no
## edge. It is asphalt, not grass: a dark cracked slab, ash drifted into the
## low spots, emerald moss creeping out of the cracks, a few loose stones and
## flecks of debris. Tiles are flipped per cell from a fixed hash, so the
## repeat never reads as a grid and the same spot always looks the same.
##
## Four variants are built at startup (plain, mossy, ash-heavy, badly cracked)
## and picked per tile, so the surface has variation without a second pass.

## Size of one ground tile in world pixels. Bigger than the old 64 so the
## cracks can be drawn with some detail.
@export var tile_size: Vector2 = Vector2(128, 128)
## Play area size; the ground only draws inside this.
var board_size: Vector2 = Vector2(1040, 640)

## Base asphalt, kept dark so bullets, enemies and the player all read on top.
const COL_BASE := Color(0.105, 0.108, 0.100)
const COL_BASE_WARM := Color(0.135, 0.125, 0.108)
const COL_CRACK := Color(0.035, 0.036, 0.033)
const COL_CRACK_EDGE := Color(0.190, 0.185, 0.165)
const COL_ASH := Color(0.255, 0.250, 0.235)
const COL_ASH_PALE := Color(0.330, 0.325, 0.305)
const COL_MOSS := Color(0.055, 0.150, 0.080)
const COL_MOSS_LIGHT := Color(0.105, 0.245, 0.125)
const COL_STONE := Color(0.225, 0.220, 0.205)
const COL_RUST := Color(0.215, 0.115, 0.065)

var _variants: Array[ImageTexture] = []
var _last_center := Vector2i(999999, 999999)
## The hand-drawn Seattle tileset. When it loads it replaces the generated
## slab entirely; the drawn tiles stay as the fallback.
var _tileset_ready: bool = false


func set_board_size(size: Vector2) -> void:
	board_size = size
	_last_center = Vector2i(999999, 999999)


func _ready() -> void:
	z_index = -100
	_tileset_ready = TileSetData.sheet() != null and not TileSetData.index().is_empty()
	if not _tileset_ready:
		for v in 4:
			_variants.append(_build_tile(v))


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
			var cell := Vector2i(center.x + x - tiles_x / 2, center.y + y - tiles_y / 2)
			# A fixed hash per cell: the same ground always looks the same, and
			# the flip hides the tile repeat without needing more art.
			var h := _hash(cell)
			var sprite := Sprite2D.new()
			if _tileset_ready:
				# Open ground is always the overgrown grass: the city draws its
				# own streets, sidewalks and lots on top of it. Hand this a
				# mixed bag of the sheet's ground tiles and the ground beyond
				# the city looks like a patchwork of asphalt, mud and lawn.
				sprite.texture = TileSetData.tile("ground_grass_overgrown")
			if sprite.texture == null:
				sprite.texture = _variants[h % _variants.size()]
			sprite.centered = false
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.flip_h = (h & 1) == 1
			sprite.flip_v = (h & 2) == 2
			sprite.position = origin + Vector2(x, y) * tile_size
			add_child(sprite)


## Cheap deterministic hash of a tile cell.
func _hash(cell: Vector2i) -> int:
	var n := cell.x * 73856093 ^ cell.y * 19349663
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))


## Draw one 128x128 slab of ruined street. `variant` shifts how much of each
## feature goes in, so neighbouring tiles are not identical.
func _build_tile(variant: int) -> ImageTexture:
	var w := int(tile_size.x)
	var h := int(tile_size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)

	var rng := RandomNumberGenerator.new()
	# Each variant gets its own seed but they share the same overall look.
	rng.seed = 9001 + variant * 733

	# ---- base asphalt, blotchy rather than one flat colour
	img.fill(COL_BASE)
	for i in 46:
		var cx := rng.randi_range(0, w - 1)
		var cy := rng.randi_range(0, h - 1)
		var r := rng.randi_range(9, 26)
		var warm := COL_BASE_WARM if rng.randf() < 0.6 else COL_BASE.darkened(0.25)
		_blob(img, cx, cy, r, warm, 0.55)

	# ---- asphalt grain: fine speckle so it is not a smooth gradient
	for i in 1500:
		var x := rng.randi_range(0, w - 1)
		var y := rng.randi_range(0, h - 1)
		var c := COL_BASE.lightened(rng.randf_range(0.05, 0.22)) if rng.randf() < 0.5 \
			else COL_BASE.darkened(rng.randf_range(0.05, 0.25))
		img.set_pixel(x, y, c)

	# ---- cracks: a handful of wandering lines that split as they travel
	# Every crack pixel is remembered so the moss can grow out of the cracks
	# rather than landing anywhere on the slab.
	var crack_points: Array[Vector2i] = []
	var crack_count := 2 + variant
	for i in crack_count:
		var x := float(rng.randi_range(0, w - 1))
		var y := float(rng.randi_range(0, h - 1))
		var angle := rng.randf_range(0.0, TAU)
		var length := rng.randi_range(40, 110)
		var thickness := rng.randi_range(1, 2)
		var steps := 0
		while steps < length:
			steps += 1
			angle += rng.randf_range(-0.42, 0.42)
			var nx := x + cos(angle) * 1.6
			var ny := y + sin(angle) * 1.6
			# The crack itself, then a lighter lip on one side so it has depth.
			_line(img, int(x), int(y), int(nx), int(ny), COL_CRACK, thickness)
			crack_points.append(Vector2i(int(nx), int(ny)))
			if thickness > 1 or rng.randf() < 0.5:
				_line(img, int(x) + 1, int(y) + 1, int(nx) + 1, int(ny) + 1, COL_CRACK_EDGE, 1)
			x = nx
			y = ny
			# Now and then the crack forks.
			if rng.randf() < 0.012:
				_branch(img, int(x), int(y), angle + rng.randf_range(-1.1, 1.1), rng, rng.randi_range(14, 40))

	# ---- moss creeping out of the cracks, thicker in the mossy variant
	if not crack_points.is_empty():
		var seeds := 5 + variant * 3
		for i in seeds:
			var p := crack_points[rng.randi_range(0, crack_points.size() - 1)]
			var r := rng.randi_range(3, 9)
			_blob(img, p.x, p.y, r, COL_MOSS, 0.50)
			# A few brighter flecks where the moss catches light.
			for k in r * 2:
				var a := rng.randf_range(0.0, TAU)
				var dist := rng.randf_range(0.0, float(r))
				var px := p.x + int(cos(a) * dist)
				var py := p.y + int(sin(a) * dist)
				if rng.randf() < 0.30:
					_px(img, px, py, COL_MOSS_LIGHT)

	# ---- ash drifts: pale, soft, settled in the low spots
	var ash_patches := 1 + variant
	for i in ash_patches:
		var cx := rng.randi_range(0, w - 1)
		var cy := rng.randi_range(0, h - 1)
		var r := rng.randi_range(10, 30)
		_blob(img, cx, cy, r, COL_ASH, 0.16)
		# Grit sitting on top of the drift.
		for k in 40:
			var px := cx + rng.randi_range(-r, r)
			var py := cy + rng.randi_range(-r / 2, r / 2)
			if rng.randf() < 0.7:
				_px(img, px, py, COL_ASH_PALE)

	# ---- loose stones and debris
	for i in rng.randi_range(3, 8):
		var cx := rng.randi_range(2, w - 3)
		var cy := rng.randi_range(2, h - 3)
		var r := rng.randi_range(1, 2)
		_blob(img, cx, cy, r, COL_STONE, 0.95)
		# A shadow under each stone.
		_px(img, cx, cy + r + 1, COL_CRACK)
		_px(img, cx + 1, cy + r + 1, COL_CRACK)

	# ---- the odd fleck of rust and debris, very sparing
	for i in rng.randi_range(0, 2):
		var cx := rng.randi_range(0, w - 1)
		var cy := rng.randi_range(0, h - 1)
		_px(img, cx, cy, COL_RUST)
		_px(img, cx + 1, cy, COL_RUST.darkened(0.2))

	# ---- keep the tile seamless: blend the right and bottom edges back into
	# the left and top so a grid of these never shows a seam.
	_wrap_edges(img, w, h)

	return ImageTexture.create_from_image(img)


## A forked crack, wandering from a point outward.
func _branch(img: Image, x: int, y: int, angle: float, rng: RandomNumberGenerator, length: int) -> void:
	var fx := float(x)
	var fy := float(y)
	for i in length:
		angle += rng.randf_range(-0.5, 0.5)
		var nx := fx + cos(angle) * 1.5
		var ny := fy + sin(angle) * 1.5
		_line(img, int(fx), int(fy), int(nx), int(ny), COL_CRACK, 1)
		fx = nx
		fy = ny


## Blend the outer 6 pixels with the opposite edge so tiles join invisibly.
func _wrap_edges(img: Image, w: int, h: int) -> void:
	var band := 6
	for y in h:
		for i in band:
			var t := float(i) / float(band)
			var left := img.get_pixel(i, y)
			var right := img.get_pixel(w - band + i, y)
			img.set_pixel(i, y, left.lerp(right, t * 0.5))
			img.set_pixel(w - 1 - i, y, right.lerp(left, t * 0.5))
	for x in w:
		for i in band:
			var t := float(i) / float(band)
			var top := img.get_pixel(x, i)
			var bottom := img.get_pixel(x, h - band + i)
			img.set_pixel(x, i, top.lerp(bottom, t * 0.5))
			img.set_pixel(x, h - 1 - i, bottom.lerp(top, t * 0.5))


## A soft round patch, alpha-blended so edges fade out instead of banding.
func _blob(img: Image, cx: int, cy: int, radius: int, color: Color, strength: float) -> void:
	var r := maxi(radius, 1)
	for y in range(cy - r, cy + r + 1):
		for x in range(cx - r, cx + r + 1):
			var dx := float(x - cx) / float(r)
			var dy := float(y - cy) / float(r)
			var d := dx * dx + dy * dy
			if d > 1.0:
				continue
			# Strong in the middle, feathering to nothing at the rim.
			var falloff := 1.0 - d
			var a := strength * falloff * falloff
			_blend(img, x, y, Color(color.r, color.g, color.b, a))


func _line(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color, thickness: int) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_px(img, x0, y0, color)
		return
	for i in steps + 1:
		var t := float(i) / float(steps)
		var px := int(round(lerpf(float(x0), float(x1), t)))
		var py := int(round(lerpf(float(y0), float(y1), t)))
		for oy in thickness:
			for ox in thickness:
				_px(img, px + ox, py + oy, color)


func _px(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, color)


func _blend(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if color.a >= 0.999:
		img.set_pixel(x, y, color)
		return
	var under := img.get_pixel(x, y)
	var out := color
	out.a = color.a + under.a * (1.0 - color.a)
	if out.a <= 0.001:
		return
	out.r = (color.r * color.a + under.r * under.a * (1.0 - color.a)) / out.a
	out.g = (color.g * color.a + under.g * under.a * (1.0 - color.a)) / out.a
	out.b = (color.b * color.a + under.b * under.a * (1.0 - color.a)) / out.a
	img.set_pixel(x, y, out)
