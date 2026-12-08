extends Node

const HIT_SPARK_SCENE := preload("res://scenes/fx/hit_spark.tscn")
const FX_BURST_SCRIPT := preload("res://scripts/fx_burst.gd")
const DAMAGE_NUMBER_SCRIPT := preload("res://scripts/damage_number.gd")

## Hit-stop: freeze gameplay for a moment on impact for weight.
@export var hit_stop_enabled: bool = true
@export var hit_stop_duration: float = 0.035
@export var hit_stop_big_duration: float = 0.075
## Turned off by the Screen shake setting. Settings pushes into this.
var shake_enabled: bool = true
var _hit_stop_active: bool = false
const MUZZLE_FLASH_SCENE := preload("res://scenes/fx/muzzle_flash.tscn")

var _sounds: Dictionary = {}
var _camera: Camera2D


func _ready() -> void:
	# Real recorded effects now, on the SFX bus so the SFX slider drives them.
	# SoundManager owns the files and the player pool; this only keeps the
	# old call sites working, which is why the names have not changed.
	_sounds = {
		"gunshot": "gun_pistol",
		"hit": "hit_flesh",
		"enemy_death": "enemy_death",
		"xp_pickup": "ui_click",
		"player_hurt": "hit_metal",
		"level_cleared": "level_cleared",
		"level_start": "level_start",
		"run_over": "run_over",
	}


func bind_camera(camera: Camera2D) -> void:
	_camera = camera


## Play a stinger on its own player so it is never cut off by gunfire.
func play_stinger(sound_name: StringName, volume_db: float = 0.0) -> void:
	if not _sounds.has(sound_name):
		return
	SoundManager.play_stinger(_sounds[sound_name], volume_db)


func play_sound(sound_name: StringName, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not _sounds.has(sound_name):
		return
	SoundManager.play(_sounds[sound_name], volume_db, pitch)


func screen_shake(strength: float, duration: float = 0.12) -> void:
	if not shake_enabled:
		return
	if _camera != null and _camera.has_method("shake"):
		_camera.call("shake", strength, duration)


func spawn_muzzle_flash(
	global_pos: Vector2,
	rotation_rad: float,
	tint: Color = Color(1.0, 0.95, 0.7),
	tier: int = 1,
	gun: String = "rifle"
) -> void:
	var flash := MUZZLE_FLASH_SCENE.instantiate()
	if flash.has_method("setup"):
		flash.setup(tint, tier, gun)
	_add_fx(flash, global_pos, rotation_rad)


func spawn_hit_sparks(
	global_pos: Vector2,
	color: Color = Color(1.0, 0.85, 0.35),
	tier: int = 1
) -> void:
	var sparks := HIT_SPARK_SCENE.instantiate()
	if sparks.has_method("setup"):
		sparks.setup(color, tier)
	_add_fx(sparks, global_pos)


func spawn_player_hurt_fx() -> void:
	screen_shake(1.4, 0.08)
	play_sound(&"player_hurt", -10.0, randf_range(0.95, 1.05))
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("flash_damage"):
		hud.flash_damage()


## Enemy death. Layered so an ordinary kill still feels like something landed:
## the burst carries the impact, the blood sells that it was a body.
func spawn_death_burst(global_pos: Vector2, size: float = 1.0, gib: bool = true) -> void:
	spawn_burst(global_pos, "fire_medium", size)
	if gib:
		spawn_burst(global_pos, "blood", 0.75 * size)
	spawn_hit_sparks(global_pos, Color(0.95, 0.35, 0.35))
	screen_shake(2.5 * size, 0.1)


## A bigger, nastier death for something that matters (a guardian, a brute).
func spawn_big_death_burst(global_pos: Vector2, size: float = 1.0) -> void:
	spawn_burst(global_pos, "obliterate", 0.8 * size)
	spawn_burst(global_pos, "blood", 1.3 * size)
	spawn_burst(global_pos, "boneswarm", 0.9 * size)
	spawn_burst(global_pos, "fire_large", 1.4 * size)
	spawn_hit_sparks(global_pos, Color(0.95, 0.35, 0.35))
	screen_shake(5.0 * size, 0.22)


## One-shot animated burst from the explosion/magic packs.
## A floating damage number in screen space above the hit.
func spawn_damage_number(global_pos: Vector2, amount: int, big: bool = false) -> void:
	if amount <= 0:
		return
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	canvas.name = "DamageNumberLayer"
	var label := Label.new()
	label.set_script(DAMAGE_NUMBER_SCRIPT)
	if label.has_method("setup"):
		label.setup(amount, Color(1.0, 0.75, 0.35) if big else Color(1.0, 0.95, 0.75), big)
	var root := get_tree().current_scene
	if root == null:
		return
	canvas.add_child(label)
	root.add_child(canvas)
	label.position = get_viewport().get_canvas_transform() * global_pos
	get_tree().create_timer(1.2).timeout.connect(canvas.queue_free)


## A line of text that rises and fades at a world position. Used to announce
## a weapon reaching its final form, so the change is not a mystery.
func spawn_floating_text(global_pos: Vector2, text: String, color: Color = Color.WHITE) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var canvas := CanvasLayer.new()
	canvas.layer = 21
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("outline_size", 5)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	canvas.add_child(label)
	root.add_child(canvas)
	label.position = get_viewport().get_canvas_transform() * global_pos - Vector2(label.size.x * 0.5, 0.0)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 40.0, 1.6)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 1.6)
	tween.tween_callback(canvas.queue_free)


## Brief freeze on impact. Restores time_scale afterwards.
func hit_stop(duration: float = -1.0) -> void:
	if not hit_stop_enabled:
		return
	if _hit_stop_active:
		return
	_hit_stop_active = true
	var d := duration if duration > 0.0 else hit_stop_duration
	Engine.time_scale = 0.08
	await get_tree().create_timer(d, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false


func spawn_burst(
	global_pos: Vector2,
	pack: String = "fire_medium",
	size: float = 1.0,
	tint: Color = Color.WHITE,
	rotation_rad: float = 0.0
) -> void:
	var burst := Node2D.new()
	burst.set_script(FX_BURST_SCRIPT)
	if burst.has_method("setup"):
		burst.setup(pack, size, tint)
	_add_fx(burst, global_pos, rotation_rad)


func spawn_weapon_pickup_ping(global_pos: Vector2) -> void:
	spawn_hit_sparks(global_pos, Color(0.95, 0.85, 0.35))
	play_sound(&"xp_pickup", -6.0, 0.85)


func _add_fx(node: Node2D, global_pos: Vector2, rotation_rad: float = 0.0) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var fx_layer := root.get_node_or_null("FX")
	if fx_layer == null:
		fx_layer = Node2D.new()
		fx_layer.name = "FX"
		fx_layer.z_index = 50
		root.add_child(fx_layer)
	node.global_position = global_pos
	node.global_rotation = rotation_rad
	fx_layer.add_child(node)


## A thin expanding ring, used for a dash and anything else that needs a quick
## "something happened here" mark without a sprite.
func spawn_ring(global_pos: Vector2, color: Color = Color.WHITE, radius: float = 24.0) -> void:
	var ring := _RingFX.new()
	ring.global_position = global_pos
	ring.color = color
	ring.radius = radius
	get_parent().add_child(ring)


## The ring itself: a circle drawn once, growing and fading, then gone.
class _RingFX extends Node2D:
	var color: Color = Color.WHITE
	var radius: float = 24.0
	var _t: float = 0.0
	const LIFE := 0.28

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k: float = _t / LIFE
		var r: float = radius * (0.35 + k * 1.6)
		var c: Color = color
		c.a = (1.0 - k) * 0.85
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, c, 3.0 * (1.0 - k) + 0.6, true)
