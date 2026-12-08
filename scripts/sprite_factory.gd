extends RefCounted

const FRAME := Vector2i(32, 32)


static func create_survivalist_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	# SpriteFrames starts with a "default" animation; drop it or it plays first
	# and the player is an invisible empty frame.
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 3.0)
	frames.add_frame(&"idle", _texture(_draw_survivalist(0, 0.0)))
	frames.add_frame(&"idle", _texture(_draw_survivalist(1, 0.0)))

	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 8.0)
	for i in 4:
		frames.add_frame(&"walk", _texture(_draw_survivalist(i, 1.0)))
	return frames


static func create_zombie_walker_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 4.0)
	frames.add_frame(&"idle", _texture(_draw_zombie_walker(0, false)))

	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 6.0)
	for i in 4:
		frames.add_frame(&"walk", _texture(_draw_zombie_walker(i, true)))
	return frames


static func create_zombie_ranged_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 4.0)
	frames.add_frame(&"idle", _texture(_draw_zombie_ranged(0, false)))

	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 5.0)
	for i in 4:
		frames.add_frame(&"walk", _texture(_draw_zombie_ranged(i, true)))

	frames.add_animation(&"attack")
	frames.set_animation_loop(&"attack", true)
	frames.set_animation_speed(&"attack", 6.0)
	frames.add_frame(&"attack", _texture(_draw_zombie_ranged(0, false, true)))
	frames.add_frame(&"attack", _texture(_draw_zombie_ranged(2, false, true)))
	return frames


static func create_zombie_runner_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 5.0)
	frames.add_frame(&"idle", _texture(_draw_zombie_runner(0, false)))

	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 10.0)
	for i in 4:
		frames.add_frame(&"walk", _texture(_draw_zombie_runner(i, true)))
	return frames


static func create_zombie_brute_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 3.0)
	frames.add_frame(&"idle", _texture(_draw_zombie_brute(0, false)))

	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 4.0)
	for i in 4:
		frames.add_frame(&"walk", _texture(_draw_zombie_brute(i, true)))

	frames.add_animation(&"attack")
	frames.set_animation_loop(&"attack", true)
	frames.set_animation_speed(&"attack", 4.0)
	frames.add_frame(&"attack", _texture(_draw_zombie_brute(0, false, true)))
	frames.add_frame(&"attack", _texture(_draw_zombie_brute(2, false, true)))
	return frames


static func create_assault_rifle_texture() -> ImageTexture:
	var img := Image.create(48, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Stock
	_fill_rect(img, Rect2i(0, 10, 8, 7), Color(0.28, 0.2, 0.14))
	# Receiver
	_fill_rect(img, Rect2i(8, 9, 16, 8), Color(0.2, 0.22, 0.24))
	_fill_rect(img, Rect2i(10, 11, 12, 3), Color(0.28, 0.3, 0.32))
	# Barrel
	_fill_rect(img, Rect2i(24, 10, 20, 3), Color(0.15, 0.16, 0.18))
	_fill_rect(img, Rect2i(42, 11, 4, 1), Color(0.1, 0.11, 0.12))
	# Rail
	_fill_rect(img, Rect2i(18, 7, 14, 2), Color(0.18, 0.2, 0.22))
	_fill_rect(img, Rect2i(20, 6, 2, 2), Color(0.34, 0.36, 0.38))
	_fill_rect(img, Rect2i(26, 6, 2, 2), Color(0.34, 0.36, 0.38))
	# Magazine
	_fill_rect(img, Rect2i(14, 17, 4, 6), Color(0.14, 0.16, 0.18))
	# Grip (held at player hands)
	_fill_rect(img, Rect2i(10, 15, 4, 6), Color(0.24, 0.18, 0.12))
	# Trigger guard
	_fill_rect(img, Rect2i(13, 15, 3, 2), Color(0.12, 0.13, 0.15))
	# Sights
	_fill_rect(img, Rect2i(11, 6, 2, 3), Color(0.1, 0.11, 0.12))
	_fill_rect(img, Rect2i(38, 6, 2, 3), Color(0.1, 0.11, 0.12))

	return ImageTexture.create_from_image(img)


static func create_shotgun_texture() -> ImageTexture:
	var img := Image.create(52, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(0, 11, 10, 7), Color(0.32, 0.22, 0.14))
	_fill_rect(img, Rect2i(10, 10, 14, 8), Color(0.45, 0.28, 0.18))
	_fill_rect(img, Rect2i(24, 11, 22, 6), Color(0.38, 0.24, 0.16))
	_fill_rect(img, Rect2i(44, 10, 6, 8), Color(0.3, 0.2, 0.12))
	_fill_rect(img, Rect2i(12, 18, 4, 5), Color(0.22, 0.16, 0.1))
	return ImageTexture.create_from_image(img)


static func create_rocket_launcher_texture() -> ImageTexture:
	var img := Image.create(56, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(0, 13, 12, 8), Color(0.24, 0.26, 0.28))
	_fill_rect(img, Rect2i(12, 11, 18, 10), Color(0.32, 0.34, 0.36))
	_fill_rect(img, Rect2i(30, 9, 20, 14), Color(0.5, 0.32, 0.2))
	_fill_rect(img, Rect2i(48, 12, 6, 8), Color(0.65, 0.25, 0.15))
	_fill_rect(img, Rect2i(14, 21, 5, 6), Color(0.2, 0.22, 0.24))
	_fill_circle(img, Vector2i(38, 16), 4, Color(0.75, 0.35, 0.2))
	return ImageTexture.create_from_image(img)


static func create_flamethrower_texture() -> ImageTexture:
	var img := Image.create(54, 26, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(0, 12, 10, 7), Color(0.28, 0.28, 0.3))
	_fill_rect(img, Rect2i(10, 11, 16, 9), Color(0.55, 0.35, 0.18))
	_fill_rect(img, Rect2i(26, 12, 22, 5), Color(0.42, 0.42, 0.44))
	_fill_rect(img, Rect2i(46, 10, 6, 9), Color(0.7, 0.4, 0.15))
	_fill_rect(img, Rect2i(13, 20, 4, 5), Color(0.22, 0.18, 0.14))
	_fill_rect(img, Rect2i(48, 8, 4, 3), Color(0.9, 0.45, 0.1))
	return ImageTexture.create_from_image(img)


static func create_weapon_pickup_texture(weapon_type: int) -> ImageTexture:
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var color := Color(0.9, 0.85, 0.4)
	match weapon_type:
		1: color = Color(0.85, 0.55, 0.25)
		2: color = Color(0.95, 0.4, 0.2)
		3: color = Color(1.0, 0.55, 0.15)
		4: color = Color(1.0, 0.88, 0.55)   # 50-Cal Desert Eagle
	_fill_circle(img, Vector2i(10, 10), 8, color)
	_fill_circle(img, Vector2i(10, 10), 4, Color(1, 1, 1, 0.85))
	return ImageTexture.create_from_image(img)


static func create_grave_texture(style: String = "regular") -> ImageTexture:
	var size := Vector2i(32, 36) if style != "brute" else Vector2i(40, 44)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var dirt := Color(0.28, 0.24, 0.2)
	var stone := Color(0.52, 0.54, 0.56)
	var mark := Color(0.18, 0.18, 0.2)
	match style:
		"ranged":
			dirt = Color(0.26, 0.22, 0.28)
			stone = Color(0.48, 0.46, 0.58)
		"runner":
			dirt = Color(0.34, 0.26, 0.16)
			stone = Color(0.58, 0.5, 0.38)
		"brute":
			dirt = Color(0.22, 0.24, 0.3)
			stone = Color(0.42, 0.48, 0.58)

	var mound_w := 26 if style != "brute" else 34
	var mound_h := 8
	var mound_x := int((size.x - mound_w) * 0.5)
	var mound_y := size.y - mound_h - 2
	_fill_rect(img, Rect2i(mound_x, mound_y, mound_w, mound_h), dirt)
	_fill_rect(img, Rect2i(mound_x + 2, mound_y - 1, mound_w - 4, 2), dirt.lightened(0.08))

	var stone_w := 14 if style != "brute" else 18
	var stone_h := 18 if style != "brute" else 24
	var stone_x := int((size.x - stone_w) * 0.5)
	var stone_y := mound_y - stone_h + 2
	_fill_rect(img, Rect2i(stone_x, stone_y, stone_w, stone_h), stone)
	_fill_rect(img, Rect2i(stone_x + 2, stone_y + 2, stone_w - 4, stone_h - 4), stone.darkened(0.08))
	# Headstone top arch
	var cx := stone_x + int(stone_w * 0.5)
	var cy := stone_y + int(stone_h * 0.5) - 1
	_fill_circle(img, Vector2i(cx, stone_y), int(stone_w * 0.5), stone)
	_fill_rect(img, Rect2i(cx - 1, cy - 5, 3, 10), mark)
	_fill_rect(img, Rect2i(cx - 4, cy - 2, 9, 3), mark)

	return ImageTexture.create_from_image(img)


const SHOTGUN_GRIP := Vector2(12, 18)
const SHOTGUN_MUZZLE := Vector2(48, 13)
const ROCKET_GRIP := Vector2(14, 21)
const ROCKET_MUZZLE := Vector2(50, 16)
const FLAME_GRIP := Vector2(13, 20)
const FLAME_MUZZLE := Vector2(50, 14)
const WEAPON_DISPLAY_SCALE := 0.55


static func setup_shotgun(weapon_sprite: Sprite2D, muzzle: Marker2D, pivot: Node2D) -> void:
	_apply_weapon_visual(weapon_sprite, muzzle, pivot, create_shotgun_texture(), SHOTGUN_GRIP, SHOTGUN_MUZZLE)


static func setup_rocket_launcher(weapon_sprite: Sprite2D, muzzle: Marker2D, pivot: Node2D) -> void:
	_apply_weapon_visual(weapon_sprite, muzzle, pivot, create_rocket_launcher_texture(), ROCKET_GRIP, ROCKET_MUZZLE)


static func setup_flamethrower(weapon_sprite: Sprite2D, muzzle: Marker2D, pivot: Node2D) -> void:
	_apply_weapon_visual(weapon_sprite, muzzle, pivot, create_flamethrower_texture(), FLAME_GRIP, FLAME_MUZZLE)


static func _apply_weapon_visual(
	weapon_sprite: Sprite2D,
	muzzle: Marker2D,
	pivot: Node2D,
	texture: Texture2D,
	grip: Vector2,
	muzzle_point: Vector2
) -> void:
	weapon_sprite.texture = texture
	weapon_sprite.centered = false
	weapon_sprite.scale = Vector2(WEAPON_DISPLAY_SCALE, WEAPON_DISPLAY_SCALE)
	weapon_sprite.position = -grip * WEAPON_DISPLAY_SCALE
	weapon_sprite.z_index = 1
	pivot.position = Vector2(0, 1)
	pivot.z_index = 1
	muzzle.position = (muzzle_point - grip) * WEAPON_DISPLAY_SCALE


const RIFLE_GRIP := Vector2(12, 15)
const RIFLE_MUZZLE := Vector2(45, 11)
const RIFLE_DISPLAY_SCALE := 0.55


## The rifle is hand-drawn: 56x21, barrel pointing RIGHT, hands on the grip.
## The two-handed art already carries the arms, so the pivot IS the shoulders:
## the gun is offset back so the grip sits on the player's chest and the barrel
## reaches out past him.
const RIFLE_RIGHT := "res://assets/weapons/rifle_right.png"
const RIFLE_LEFT := "res://assets/weapons/rifle_left.png"
## Where the hands sit in the art, measured from the left edge (right-facing).
const RIFLE_HAND := Vector2(20, 13)

## ---------------------------------------------------------------- VECTOR GUNS
## The flat vector gun set that now dresses every weapon. Each gun is ONE pair
## of drawings: a right-facing PNG and its mirror for the left. Nothing is ever
## flipped at runtime, and the muzzle position is measured from each drawing's
## own barrel tip, so the laser and the bullets leave the barrel rather than
## the middle of the gun.
##
## GRIP is the centre of the hand's grip in the drawing; MUZZLE is the barrel
## tip. Both are measured in source pixels from the drawing's top-left corner,
## read off each PNG's own opaque pixels.
##
## The gun is a LONG weapon and the survivor is 62px tall, so each drawing is
## scaled until its barrel reaches BARREL_LENGTH. That is the only number to
## touch to make the guns bigger or smaller in hand: grip, muzzle and the flash
## all follow it, on both sides.
const BARREL_LENGTH := 62.0

## Full on-screen length of the assault rifle, in pixels. The player is 62px tall.
## Every other gun scales with it.
const GUN_LENGTH := 48.0
## The rifle PNG's width (rifle_right.png is 362x145).
const RIFLE_ART_WIDTH := 362.0
## Full on-screen length of each gun, in pixels (player is 62px tall).
## Change any number to resize that one gun; centre, flip and muzzle follow.
const GUN_LENGTHS := {
	"rifle": 48.0,
	"shotgun": 53.0,
	"smg": 46.0,
	"sniper": 52.0,
	"pistol": 14.0,
	"revolver": 16.0,
	"rocket": 44.0,
	"flame": 48.0,
}
## The player's waist, from the player's origin. Measured off the Marksman
## frames: waist at y~310 on the 512px frame, centre 256, scale 62/284.
const WAIST := Vector2(0.0, 12.0)

## Each gun is a PAIR of drawings: the left-facing PNG and the right-facing PNG,
## painted separately, with the same gun in the same hand in both. Neither is
## ever mirrored or turned at runtime — the drawing that matches the aim is used
## as it was painted. The only thing the code does is pull the hand point onto
## the pivot and put the muzzle on the barrel tip.
##
## `hand` is where the grip sits in the drawing; `tip` is the barrel's end. Both
## are in source pixels from that drawing's own top-left corner, measured off the
## PNG itself.
## Each gun has ONE drawing, painted barrel-right. Its grip and its barrel tip
## are measured off the PNG itself, in source pixels from that drawing's own
## top-left corner. There is no left-hand drawing and no pair: the same drawing
## is turned by the aim like any other sprite, which is what keeps the gun on the
## laser at every angle.
const GUNS := {
	"rifle": {
		"art": "res://assets/weapons/rifle_right.png",
		"hand": Vector2(193, 144), "tip": Vector2(361, 63)},
	"shotgun": {
		"art": "res://assets/weapons/shotgun_right.png",
		"hand": Vector2(35, 115), "tip": Vector2(402, 14)},
	"smg": {
		"art": "res://assets/weapons/smg_right.png",
		"hand": Vector2(143, 119), "tip": Vector2(344, 32)},
	"sniper": {
		"art": "res://assets/weapons/sniper_right.png",
		"hand": Vector2(68, 150), "tip": Vector2(395, 45)},
	"pistol": {
		"art": "res://assets/weapons/pistol_right.png",
		"hand": Vector2(17, 82), "tip": Vector2(103, 14)},
	"revolver": {
		"art": "res://assets/weapons/revolver_right.png",
		"hand": Vector2(15, 80), "tip": Vector2(118, 12)},
	"rocket": {
		"art": "res://assets/weapons/rocket_right.png",
		"hand": Vector2(36, 121), "tip": Vector2(333, 22)},
	"flame": {
		"art": "res://assets/weapons/flame_thrower.png",
		"hand": Vector2(263, 245), "tip": Vector2(709, 91)},
}


## Put one gun in a hand.
##
## One drawing, turned by the pivot with the aim — that is all the aiming there
## is. The grip is pulled onto the pivot so the gun sits in the hand, and the
## muzzle is placed on the barrel tip. Aiming left the pivot has turned half a
## circle, so the drawing is turned with it and its barrel points left; the only
## correction is a vertical mirror, so the gun is not upside down in that half.
## Mirrored or not, the barrel always runs out along the pivot's own +X.
static func setup_gun(
	weapon_sprite: Sprite2D,
	muzzle: Marker2D,
	pivot: Node2D,
	gun_name: String,
	left: bool
) -> void:
	var g: Dictionary = GUNS.get(gun_name, GUNS["rifle"])
	var hand: Vector2 = g["hand"]
	var tip: Vector2 = g["tip"]

	var tex: Texture2D = load(String(g["art"]))
	if tex == null:
		return
	weapon_sprite.texture = tex
	weapon_sprite.z_index = 1

	# Size: every gun keeps its size relative to the rifle, and the rifle's full
	# drawn length on screen is GUN_LENGTH.
	# Each gun's full drawn length on screen, from GUN_LENGTHS.
	var length: float = float(GUN_LENGTHS.get(gun_name, GUN_LENGTH))
	var sc: float = length / float(tex.get_width())
	weapon_sprite.scale = Vector2(sc, sc)

	# The CENTRE of the drawing sits on the pivot, and the pivot sits on the
	# waist. The PNGs are cropped tight, so the texture centre is the gun centre.
	weapon_sprite.centered = true
	weapon_sprite.offset = Vector2.ZERO
	weapon_sprite.position = Vector2.ZERO
	weapon_sprite.top_level = false
	weapon_sprite.rotation = 0.0
	weapon_sprite.flip_h = false
	# Aiming left: mirror on the long axis, in place around the centre.
	weapon_sprite.flip_v = left

	# Muzzle on the barrel tip, measured from the drawing's centre; mirrored with it.
	var half: Vector2 = tex.get_size() * 0.5
	var tip_from_centre: Vector2 = tip - half
	if left:
		tip_from_centre.y = -tip_from_centre.y
	muzzle.position = tip_from_centre * sc

	pivot.position = WAIST
	pivot.z_index = 1


static func setup_rifle(weapon_sprite: Sprite2D, muzzle: Marker2D, pivot: Node2D) -> void:
	setup_gun(weapon_sprite, muzzle, pivot, "rifle", false)


static func _draw_survivalist(frame: int, walk_amount: float) -> Image:
	var img := _blank()
	var leg_shift := int(walk_amount * (2 if frame % 2 == 0 else -2))

	# Backpack
	_fill_rect(img, Rect2i(11, 10, 10, 9), Color(0.22, 0.28, 0.18))
	# Body vest
	_fill_rect(img, Rect2i(10, 13, 12, 10), Color(0.28, 0.38, 0.22))
	_fill_rect(img, Rect2i(13, 15, 6, 4), Color(0.18, 0.24, 0.14))
	# Arms
	_fill_rect(img, Rect2i(7, 14, 3, 8), Color(0.34, 0.28, 0.22))
	_fill_rect(img, Rect2i(22, 14, 3, 8), Color(0.34, 0.28, 0.22))
	# Head
	_fill_circle(img, Vector2i(16, 10), 5, Color(0.72, 0.58, 0.42))
	_fill_rect(img, Rect2i(12, 6, 8, 3), Color(0.28, 0.22, 0.16))
	# Boots / legs
	_fill_rect(img, Rect2i(11 + leg_shift, 22, 4, 6), Color(0.2, 0.16, 0.12))
	_fill_rect(img, Rect2i(17 - leg_shift, 22, 4, 6), Color(0.2, 0.16, 0.12))
	return img


static func _draw_zombie_walker(frame: int, walking: bool) -> Image:
	var img := _blank()
	var bob := 0 if not walking else (1 if frame % 2 == 0 else 0)
	var arm_swing := 0 if not walking else (2 if frame % 2 == 0 else -1)

	# Shambling legs
	_fill_rect(img, Rect2i(10 + arm_swing, 22 - bob, 4, 7), Color(0.28, 0.34, 0.24))
	_fill_rect(img, Rect2i(18 - arm_swing, 22 - bob, 4, 7), Color(0.26, 0.32, 0.22))
	# Torso / torn shirt
	_fill_rect(img, Rect2i(9, 12 - bob, 14, 12), Color(0.34, 0.4, 0.3))
	_fill_rect(img, Rect2i(11, 16 - bob, 4, 5), Color(0.22, 0.28, 0.2))
	_fill_rect(img, Rect2i(18, 14 - bob, 3, 6), Color(0.24, 0.3, 0.22))
	# Outstretched arms
	_fill_rect(img, Rect2i(20, 11 - bob + arm_swing, 10, 3), Color(0.42, 0.5, 0.38))
	_fill_rect(img, Rect2i(2, 12 - bob - arm_swing, 8, 3), Color(0.4, 0.48, 0.36))
	# Head
	_fill_circle(img, Vector2i(16, 9 - bob), 6, Color(0.48, 0.58, 0.4))
	_set_pixel(img, 19, 8 - bob, Color(0.15, 0.45, 0.15))
	_set_pixel(img, 13, 8 - bob, Color(0.15, 0.45, 0.15))
	_set_pixel(img, 16, 11 - bob, Color(0.3, 0.18, 0.18))
	return img


static func _draw_zombie_ranged(frame: int, walking: bool, attacking: bool = false) -> Image:
	var img := _blank()
	var bob := 0 if not walking else (1 if frame % 2 == 0 else 0)
	var leg_shift := 0 if not walking else (1 if frame % 2 == 0 else -1)

	_fill_rect(img, Rect2i(10 + leg_shift, 22 - bob, 4, 7), Color(0.24, 0.28, 0.22))
	_fill_rect(img, Rect2i(18 - leg_shift, 22 - bob, 4, 7), Color(0.24, 0.28, 0.22))
	# Bloated purple body
	_fill_rect(img, Rect2i(8, 11 - bob, 16, 13), Color(0.38, 0.24, 0.42))
	_fill_rect(img, Rect2i(10, 14 - bob, 12, 6), Color(0.3, 0.18, 0.34))
	# Left arm out
	_fill_rect(img, Rect2i(1, 12 - bob, 8, 3), Color(0.44, 0.52, 0.4))
	if attacking:
		_fill_rect(img, Rect2i(20, 6 - bob, 11, 3), Color(0.46, 0.54, 0.42))
		_fill_circle(img, Vector2i(30, 7 - bob), 2, Color(0.65, 0.3, 0.55))
	else:
		_fill_rect(img, Rect2i(20, 10 - bob, 9, 3), Color(0.44, 0.52, 0.4))
	# Head
	_fill_circle(img, Vector2i(16, 8 - bob), 6, Color(0.42, 0.52, 0.36))
	_set_pixel(img, 19, 7 - bob, Color(0.55, 0.2, 0.55))
	_set_pixel(img, 13, 7 - bob, Color(0.55, 0.2, 0.55))
	return img


static func _draw_zombie_runner(frame: int, walking: bool) -> Image:
	var img := _blank()
	var bob := 0 if not walking else (2 if frame % 2 == 0 else 0)
	var lean := 2 if walking else 0
	var leg_shift := 0 if not walking else (2 if frame % 2 == 0 else -2)

	# Lean forward sprint pose
	_fill_rect(img, Rect2i(11 + leg_shift, 22 - bob, 3, 6), Color(0.3, 0.26, 0.16))
	_fill_rect(img, Rect2i(18 - leg_shift, 21 - bob, 3, 7), Color(0.3, 0.26, 0.16))
	_fill_rect(img, Rect2i(10 + lean, 12 - bob, 12, 10), Color(0.72, 0.48, 0.18))
	_fill_rect(img, Rect2i(12 + lean, 15 - bob, 8, 4), Color(0.58, 0.36, 0.12))
	_fill_rect(img, Rect2i(20 + lean, 11 - bob, 8, 2), Color(0.78, 0.55, 0.22))
	_fill_rect(img, Rect2i(4 + lean, 13 - bob, 7, 2), Color(0.76, 0.52, 0.2))
	_fill_circle(img, Vector2i(17 + lean, 8 - bob), 5, Color(0.82, 0.62, 0.24))
	_set_pixel(img, 19 + lean, 7 - bob, Color(0.2, 0.15, 0.05))
	_set_pixel(img, 15 + lean, 7 - bob, Color(0.2, 0.15, 0.05))
	return img


static func _draw_zombie_brute(frame: int, walking: bool, winding_up: bool = false) -> Image:
	var img := _blank()
	var bob := 0 if not walking else (1 if frame % 2 == 0 else 0)
	var leg_shift := 0 if not walking else (1 if frame % 2 == 0 else -1)
	var hunch := 3 if winding_up else 0

	# Wide heavy body
	_fill_rect(img, Rect2i(8 + leg_shift, 23 - bob, 6, 6), Color(0.22, 0.24, 0.3))
	_fill_rect(img, Rect2i(18 - leg_shift, 23 - bob, 6, 6), Color(0.22, 0.24, 0.3))
	_fill_rect(img, Rect2i(6, 10 + hunch - bob, 20, 14), Color(0.34, 0.4, 0.52))
	_fill_rect(img, Rect2i(8, 14 + hunch - bob, 16, 7), Color(0.26, 0.3, 0.4))
	_fill_rect(img, Rect2i(1, 12 + hunch - bob, 8, 5), Color(0.42, 0.48, 0.58))
	_fill_rect(img, Rect2i(23, 12 + hunch - bob, 8, 5), Color(0.42, 0.48, 0.58))
	if winding_up:
		_fill_rect(img, Rect2i(10, 6 + hunch - bob, 12, 8), Color(0.38, 0.44, 0.56))
	else:
		_fill_circle(img, Vector2i(16, 8 + hunch - bob), 7, Color(0.38, 0.44, 0.56))
	_set_pixel(img, 19, 7 + hunch - bob, Color(0.75, 0.25, 0.2))
	_set_pixel(img, 13, 7 + hunch - bob, Color(0.75, 0.25, 0.2))
	return img


static func _blank() -> Image:
	var img := Image.create(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


static func _texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


static func _fill_rect(img: Image, rect: Rect2i, color: Color) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			_set_pixel(img, x, y, color)


static func _fill_circle(img: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if Vector2(x - center.x, y - center.y).length() <= float(radius):
				_set_pixel(img, x, y, color)


static func _set_pixel(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, color)
