extends Node

## Composite every candidate sheet next to the soldier and the current enemies,
## on the real ground, so the styles can be compared side by side in one frame.

const SOLDIER := "res://assets/player/soldier.png"
const GROUND := "res://scripts/grass_background.gd"

func _ready() -> void:
	var bg = load(GROUND)
	var tile: Image = bg._make_tile(0) if bg.has_method("_make_tile") else null
	var W := 1500
	var H := 900
	var canvas := Image.create(W, H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0.09, 0.10, 0.09, 1))

	# Ground strip across the middle, tiled from the game's own tile.
	if tile != null:
		for y in range(0, H, tile.get_height()):
			for x in range(0, W, tile.get_width()):
				canvas.blend_rect(tile, Rect2i(0, 0, tile.get_width(), tile.get_height()), Vector2i(x, y))

	# One soldier frame, drawn at game scale (96x64 frame).
	var sol := _load("res://assets/player/soldier.png")
	if sol != null:
		var f := sol.get_region(Rect2i(0, 0, 96, 64))
		_blit(canvas, f, Vector2i(70, 300), 2)

	# Current ghoulie for reference.
	var gh := _load("res://spritesheets/units/neutral_ghoulie.png")
	if gh != null:
		var cell := gh.get_height() / 10
		var f2 := gh.get_region(Rect2i(0, 0, cell, cell))
		_blit(canvas, f2, Vector2i(230, 300), 2)

	canvas.save_png("res://dev_tools/style_test/compare.png")
	print("saved compare.png ", canvas.get_size())
	get_tree().quit()


func _load(path: String) -> Image:
	var im := Image.new()
	if im.load(path) != OK:
		return null
	return im


func _blit(dst: Image, src: Image, at: Vector2i, scale: int) -> void:
	if scale != 1:
		src = src.duplicate()
		src.resize(src.get_width() * scale, src.get_height() * scale, Image.INTERPOLATE_NEAREST)
	dst.blend_rect(src, Rect2i(0, 0, src.get_width(), src.get_height()), at)
