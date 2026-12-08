extends RefCounted

## The player's survivor, drawn for the game rather than for a fantasy roster.
##
## Deliberately its own file so the enemy art in sprite_factory.gd is never
## touched. The rig matches what Player.gd already drives: idle, walk, plus
## hurt and dash, all left-facing-in-profile and flipped by scale.x.
##
## FRAME is 48x48 with the feet on the bottom edge, so the same scale that
## worked for the old 32x32 body keeps the character on the ground.

const FRAME := Vector2i(48, 48)

## Which side the gun is pointing, set by Player.gd before frames are built:
## -1 left, +1 right, 0 straight up or down. Drives the head and the eye.
static var aim_side: int = 1

# Palette. One place to change the character's colours.
const C_SKIN := Color(0.72, 0.55, 0.40)
const C_SKIN_SHADE := Color(0.58, 0.42, 0.30)
const C_COAT := Color(0.20, 0.23, 0.17)
const C_COAT_LIGHT := Color(0.28, 0.32, 0.23)
const C_COAT_DARK := Color(0.13, 0.15, 0.11)
const C_VEST := Color(0.30, 0.22, 0.15)
const C_BOOT := Color(0.14, 0.12, 0.10)
const C_BELT := Color(0.36, 0.27, 0.14)
const C_HAIR := Color(0.16, 0.13, 0.10)
const C_GLOVE := Color(0.22, 0.18, 0.14)
const C_SCARF := Color(0.52, 0.14, 0.12)
const C_RIM := Color(0.42, 0.86, 0.48)


## Everything Player.gd asks for, in one call.
static func create_survivor_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	# Idle: breathing, weight settled, a small sway.
	frames.add_animation(&"idle")
	frames.set_animation_loop(&"idle", true)
	frames.set_animation_speed(&"idle", 4.0)
	for f in 4:
		frames.add_frame(&"idle", _texture(_pose(f, false)))

	# Walk: a proper 6-frame stride, legs and arms opposed.
	frames.add_animation(&"walk")
	frames.set_animation_loop(&"walk", true)
	frames.set_animation_speed(&"walk", 9.0)
	for f in 6:
		frames.add_frame(&"walk", _texture(_pose(f, true)))

	# Hurt: one frame, the rig recoiled.
	frames.add_animation(&"hurt")
	frames.set_animation_loop(&"hurt", false)
	frames.set_animation_speed(&"hurt", 8.0)
	frames.add_frame(&"hurt", _texture(_pose(0, false, true)))

	# Dash: leaning forward, coat streamed out behind.
	frames.add_animation(&"dash")
	frames.set_animation_loop(&"dash", true)
	frames.set_animation_speed(&"dash", 12.0)
	frames.add_frame(&"dash", _texture(_pose(0, true, false, true)))

	return frames


## One pose. `walk_frame` picks the stride; `hurt` recoils the body;
## `dash` drops into a lean with the scarf trailing.
##
## The survivor is drawn FRONT-FACING on purpose: he never turns left or
## right. Where he is aiming is shown by the head turning and the visible eye
## moving to that side (see _head), which is how a top-down character reads
## facing without eight directions of art.
static func _pose(walk_frame: int, walking: bool, hurt: bool = false, dash: bool = false) -> Image:
	var img := Image.create(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var ground := 45
	var bob := 0
	if walking:
		bob = [0, 1, 0, 0, 1, 0][walk_frame % 6]

	# Stride: legs swing fore and aft, which reads as walking head-on.
	var stride := 0
	if walking:
		stride = [2, 1, 0, -1, -2, -1][walk_frame % 6]

	# ---- shadow
	_ellipse(img, 24, ground, 11, 3, Color(0, 0, 0, 0.28))

	# ---- back leg (drawn behind, slightly darker)
	_leg_front(img, 24 - 4 + stride, ground - 1, bob, true)

	# ---- coat tails
	_coat(img, 24, ground, bob, dash)

	# ---- torso, square on
	_torso(img, 24, ground, bob)

	# ---- front leg
	_leg_front(img, 24 + 4 - stride, ground - 1, bob, false)

	# ---- both arms, out from the shoulders
	_arm(img, 24, ground, bob, walking, walk_frame, hurt, -1)
	_arm(img, 24, ground, bob, walking, walk_frame, hurt, 1)

	# ---- head, front-facing, with the eye on the aim side
	_head(img, 24, ground, bob, hurt)

	if dash:
		for i in 3:
			var y := 22 + i * 5
			_line(img, 2 + i * 3, y, 12 + i * 2, y, Color(C_RIM.r, C_RIM.g, C_RIM.b, 0.20))

	return img


## One leg, seen from the front. `back` legs sit behind and are darker.
static func _leg_front(img: Image, x: int, ground: int, bob: int, back: bool) -> void:
	var shade := C_COAT_DARK if back else C_COAT
	var boot := C_BOOT.lightened(0.10) if back else C_BOOT
	_rect(img, x - 2, ground - 15 + bob, 5, 10, shade)
	_rect(img, x - 2, ground - 6 + bob, 5, 4, boot)
	_rect(img, x - 3, ground - 2, 8, 2, boot)
	_rect(img, x - 3, ground - 1, 8, 1, C_BOOT.lightened(0.16))


static func _torso(img: Image, cx: int, ground: int, bob: int) -> void:
	var top := ground - 32 + bob
	# Coat body, wider at the shoulders.
	_rect(img, cx - 7, top, 14, 6, C_COAT_LIGHT)
	_rect(img, cx - 6, top + 5, 13, 12, C_COAT)
	# Chest rig / vest panel.
	_rect(img, cx - 4, top + 6, 8, 7, C_VEST)
	_rect(img, cx - 4, top + 6, 8, 1, C_VEST.lightened(0.18))
	# Belt with a buckle.
	_rect(img, cx - 6, top + 16, 13, 2, C_BELT)
	_rect(img, cx - 1, top + 16, 2, 2, C_BELT.lightened(0.35))
	# Rim light: only the outer edge pixels of the back, so it reads as light
	# catching the coat rather than a stripe painted on it.
	for y in range(top + 2, top + 15):
		if y % 4 == 0:
			_px(img, cx - 7, y, C_RIM.darkened(0.45))


static func _coat(img: Image, cx: int, ground: int, bob: int, dash: bool) -> void:
	var top := ground - 18 + bob
	# A long tail flaring out behind the legs.
	var flare := 7 if dash else 4
	for i in 6:
		var w := 5 - i
		var x := cx - 6 - i
		_rect(img, x - (1 if dash else 0), top + i, maxi(w, 1), 2, C_COAT_DARK)
	_rect(img, cx - 6 - flare, top + 4, 3, 5, C_COAT_DARK)


## Head, front-facing. `aim_side` is +1 when the gun points right, -1 when it
## points left, 0 when it is straight up or down: the head turns a pixel and the
## visible eye moves to that side, so you can read his facing at a glance
## without the body ever spinning.
static func _head(img: Image, cx: int, ground: int, bob: int, hurt: bool) -> void:
	var top := ground - 42 + bob
	var side := aim_side
	# Neck
	_rect(img, cx - 2, top + 8, 4, 3, C_SKIN_SHADE)
	# Head, square on
	_rect(img, cx - 5, top + 1, 11, 9, C_SKIN)
	# Hair: a cap over the top, and the back edge shaded
	_rect(img, cx - 5, top, 11, 3, C_HAIR)
	_rect(img, cx - 5, top + 2, 2, 6, C_HAIR)
	_rect(img, cx + 4, top + 2, 2, 6, C_HAIR.darkened(0.25))
	# Brow shadow so the face reads at this size
	_rect(img, cx - 3, top + 4, 7, 1, C_SKIN_SHADE)
	# The eye, on the side the gun is pointing. Both eyes when aiming straight.
	var eye_y := top + 5
	if side == 0:
		_px(img, cx - 2, eye_y, Color(0.08, 0.09, 0.07))
		_px(img, cx + 2, eye_y, Color(0.08, 0.09, 0.07))
	else:
		# Aiming: one eye on the aim side, the other closed to a slit.
		_px(img, cx + (3 if side > 0 else -3), eye_y, Color(0.08, 0.09, 0.07))
		_px(img, cx + (3 if side > 0 else -3), eye_y + 1, Color(0.08, 0.09, 0.07))
		_px(img, cx + (-2 if side > 0 else 2), eye_y, C_SKIN_SHADE)
		# The head leans a pixel toward the aim.
		_rect(img, cx + side, top, 1, 2, C_HAIR)
	# Scarf around the neck
	_rect(img, cx - 5, top + 10, 11, 2, C_SCARF)
	_rect(img, cx - 6, top + 11, 3, 2, C_SCARF.darkened(0.15))
	if hurt:
		_rect(img, cx - 2, top + 6, 5, 1, C_SKIN_SHADE)


## One arm. `side` is -1 for the left arm, +1 for the right. Both are drawn
## so the body reads as square-on with a gun held in front.
static func _arm(
	img: Image,
	cx: int,
	ground: int,
	bob: int,
	walking: bool,
	walk_frame: int,
	hurt: bool,
	side: int
) -> void:
	var top := ground - 31 + bob
	var swing := 0
	if walking:
		var s: Array = [1, 0, -1, -1, 0, 1]
		swing = int(s[walk_frame % 6]) * (1 if side > 0 else -1)
	# Shoulder pad
	_rect(img, cx + side * 6 - (2 if side > 0 else 0), top + 2, 5, 4, C_COAT_LIGHT)
	# Upper arm down the side
	_rect(img, cx + side * 7 - (1 if side > 0 else 0), top + 5, 3, 5, C_COAT)
	# Forearm angled in toward the centre, where the gun is held
	_rect(img, cx + side * 6 - (1 if side > 0 else 0) + swing, top + 9, 3, 4, C_COAT)
	# Glove
	_rect(img, cx + side * 4 - (1 if side > 0 else 0) + swing, top + 12, 3, 3, C_GLOVE)
	if hurt:
		_rect(img, cx + side * 7 - 1, top + 6, 2, 2, C_SKIN_SHADE)


# ------------------------------------------------------------- pixel helpers

static func _rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, color)


static func _ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, color: Color) -> void:
	for yy in range(cy - ry, cy + ry + 1):
		for xx in range(cx - rx, cx + rx + 1):
			var dx := float(xx - cx) / float(maxi(rx, 1))
			var dy := float(yy - cy) / float(maxi(ry, 1))
			if dx * dx + dy * dy <= 1.0:
				_blend(img, xx, yy, color)


static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, color: Color) -> void:
	var steps := maxi(absi(x1 - x0), absi(y1 - y0))
	if steps == 0:
		_blend(img, x0, y0, color)
		return
	for i in steps + 1:
		var t := float(i) / float(steps)
		_blend(img, int(round(lerpf(x0, x1, t))), int(round(lerpf(y0, y1, t))), color)


static func _px(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, color)


## Flat colour above, blended where the alpha is partial (shadows, speed lines).
static func _blend(img: Image, x: int, y: int, color: Color) -> void:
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


static func _texture(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)
