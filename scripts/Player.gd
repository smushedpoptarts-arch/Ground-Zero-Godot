extends CharacterBody2D

const PlayerSprite = preload("res://scripts/player_sprite.gd")
const SheetAnim = preload("res://scripts/sheet_anim.gd")
## The Cyber Marksman: eight directions, nine animations, packed into one
## atlas with a JSON beside it naming every row. Replaces the placeholder
## soldier sheet the guns were originally fitted against.
const CYBER_ROOT := "res://assets/player/cyber/cyber_marksman_v1/cyber_marksmen_v1_512x512_Godot"
const CYBER_SPEC := "res://assets/player/cyber/cyber_atlas.json"

@export var base_move_speed: float = 200.0
@export var aim_deadzone: float = 0.2

@onready var health: Node = $Health
@onready var player_xp: Node = $PlayerXP
@onready var player_stats: Node = $PlayerStats
@onready var player_weapon: Node = $PlayerWeapon
@onready var body_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var weapon_pivot: Node2D = $WeaponPivot
@onready var weapon_sprite: Sprite2D = $WeaponPivot/WeaponSprite
@onready var muzzle: Marker2D = $WeaponPivot/Muzzle

var _base_modulate: Color
## Where the gun was last pointed, so mouse aim eases instead of snapping.
var _last_aim: Vector2 = Vector2.RIGHT


func _ready() -> void:
	add_to_group("player")
	body_sprite.sprite_frames = _sprite_frames_from_folders()
	if body_sprite.sprite_frames == null or body_sprite.sprite_frames.get_animation_names().is_empty():
		# Fall back to the drawn survivor if the pack is missing.
		body_sprite.sprite_frames = PlayerSprite.create_survivor_frames()
		body_sprite.offset = Vector2(0, -2)
		body_sprite.play(&"walk_down")
		body_sprite.pause()
	else:
		# Each frame is the pack's own 512x512 PNG; the drawn figure is ~284px
		# tall, so this lands him at 62px and the guns fit his hands.
		body_sprite.offset = Vector2.ZERO
		body_sprite.scale = Vector2.ONE * (62.0 / 284.0)
		body_sprite.play(&"idle_s")
		body_sprite.pause()
	player_weapon.setup(self, weapon_sprite, muzzle, weapon_pivot, player_stats)
	_base_modulate = body_sprite.modulate
	health.damaged.connect(_on_damaged)
	call_deferred("_bind_fx_camera")


func _bind_fx_camera() -> void:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		FXManager.bind_camera(camera)


## SPARKLER BOMBS. A thrown charge on a fuse, carried as a limited count.
## The shop sells more; the count is what makes them a decision.
const SPARKLER_SCRIPT = preload("res://scripts/sparkler_bomb.gd")

@export var sparkler_start: int = 3
@export var sparkler_max: int = 9
@export var sparkler_cooldown: float = 0.55

var sparklers: int = 0
var _sparkler_cd: float = 0.0


## DASH. A short burst in the direction you are already moving, on a cooldown.
## It is the one defensive move the survivor has, and it is what makes a horde
## survivable without a bigger health bar.
@export var dash_speed: float = 1400.0
@export var dash_time: float = 0.16
@export var dash_cooldown: float = 1.1

var _dash_left: float = 0.0
var _dash_cd: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	if not health.is_alive():
		player_weapon.update_weapon(delta, false)
		return

	_tick_dash(delta)
	_tick_sparklers(delta)

	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if _dash_left > 0.0:
		# Mid-dash the player goes where the dash was aimed, not where the
		# stick is now, so the burst reads as one committed movement.
		velocity = _dash_dir * dash_speed
		move_and_slide()
		_update_body_animation()
		_update_aim()
		player_weapon.update_weapon(delta, Input.is_action_pressed("fire"))
		return

	velocity = move * player_stats.get_move_speed(base_move_speed)
	move_and_slide()

	_update_body_animation()

	_update_aim()

	# The wheel pauses firing while it's open.
	if not _wheel_open():
		player_weapon.update_weapon(delta, Input.is_action_pressed("fire"))
	else:
		player_weapon.update_weapon(delta, false)

	# Dash: a burst in the direction of travel, or where the player is aiming
	# if they are standing still.
	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		var aim_dir := Vector2.RIGHT.rotated(player_weapon.rotation) if player_weapon != null else Vector2.RIGHT
		_dash_dir = move.normalized() if move.length() > 0.1 else aim_dir.normalized()
		_dash_left = dash_time
		_dash_cd = dash_cooldown
		_fx_dash()

	# Throw a sparkler bomb in the direction the gun is pointing.
	if Input.is_action_just_pressed("throw_bomb"):
		throw_sparkler()

	# The swap button belongs to the weapon wheel: the HUD opens it, the wheel
	# picks and commits. Cycling on the same press as well swapped the gun
	# behind the open wheel, so it is not done here any more.


## Everything bought in the Supply Cache lands here, once, at the start of a
## run. The cache is permanent; this is where it becomes a number on the player.
func _apply_permanent_bonuses() -> void:
	var cache := get_node_or_null("/root/SupplyCache")
	if cache == null:
		return
	# Bombs carried in.
	sparklers = mini(sparkler_start + cache.bonus_sparklers(), sparkler_max)
	# Faster dash.
	dash_cooldown = maxf(dash_cooldown * (1.0 - cache.bonus_dash_reduction()), 0.2)
	# Body bonuses are multipliers on PlayerStats, so every gun gets them.
	if player_stats != null:
		player_stats.damage_mult *= 1.0 + cache.bonus_damage()
		player_stats.move_speed_mult *= 1.0 + cache.bonus_speed()
		player_stats.xp_mult *= 1.0 + cache.bonus_xp()
	# Extra health on top of the scene's own max.
	if health != null and "max_health" in health:
		health.max_health += int(cache.bonus_max_hp())
		if health.has_method("heal"):
			health.heal(int(cache.bonus_max_hp()))


func _tick_sparklers(delta: float) -> void:
	if _sparkler_cd > 0.0:
		_sparkler_cd = maxf(_sparkler_cd - delta, 0.0)


## Throw one bomb toward the aim. Nothing happens at zero, so the count stays
## honest: the HUD says how many are left and the player spends them.
func throw_sparkler() -> void:
	if sparklers <= 0 or _sparkler_cd > 0.0:
		return
	sparklers -= 1
	_sparkler_cd = sparkler_cooldown
	var bomb := Area2D.new()
	bomb.set_script(SPARKLER_SCRIPT)
	get_parent().add_child(bomb)
	var aim := Vector2.RIGHT.rotated(player_weapon.rotation) if player_weapon != null else Vector2.RIGHT
	bomb.global_position = global_position
	bomb.launch(global_position + aim * 22.0, aim)


## Buy one at the shop.
func add_sparklers(n: int) -> void:
	sparklers = mini(sparklers + n, sparkler_max)


## Count the dash down and keep the cooldown ticking even between dashes.
func _tick_dash(delta: float) -> void:
	if _dash_left > 0.0:
		_dash_left = maxf(_dash_left - delta, 0.0)
	if _dash_cd > 0.0:
		_dash_cd = maxf(_dash_cd - delta, 0.0)


## A quick trail behind the dash so the burst is visible.
func _fx_dash() -> void:
	var fx := get_node_or_null("/root/FXManager")
	if fx != null and fx.has_method("spawn_ring"):
		fx.spawn_ring(global_position, Color(0.55, 1.0, 0.85), 26.0)


## Aiming, with the sensitivity and dead zone from the Settings screen.
## Stick and mouse are handled separately so each has its own setting.
func _update_aim() -> void:
	var settings := get_node_or_null("/root/Settings")
	var deadzone: float = settings.gamepad_deadzone if settings != null else aim_deadzone

	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if stick.length() > deadzone:
		weapon_pivot.rotation = stick.angle()
		weapon_pivot.z_index = -1 if stick.y > 0.2 else 1
		_last_aim = stick
		_face(stick)
		return

	# Mouse: the pointer direction from the player, scaled by mouse sensitivity.
	# A larger sensitivity means the gun swings further for the same movement.
	var mouse_offset := get_global_mouse_position() - global_position
	if mouse_offset.length() < 24.0:
		return
	var mouse_dir := mouse_offset.normalized()
	var mouse_scale: float = settings.mouse_sensitivity if settings != null else 1.0
	var target_dir := (_last_aim.lerp(mouse_dir, clampf(0.35 * mouse_scale, 0.05, 1.0))).normalized()
	weapon_pivot.rotation = target_dir.angle()
	weapon_pivot.z_index = -1 if target_dir.y > 0.2 else 1
	_last_aim = target_dir
	_face(target_dir)


## Point the body where the gun points, not where the feet are going.
##
## Which of the four directions a vector is closest to.
##   down = +y (towards the bottom of the screen)
##   up   = -y
##   left = -x
##   right= +x
## Ties go to the horizontal, because a gun that is even slightly off vertical
## reads as pointing left or right, not straight up.
static func _dir_name(v: Vector2) -> String:
	if v.length_squared() < 0.0001:
		return "s"
	# The Cyber Marksman is drawn in eight directions, so diagonals get their
	# own frames instead of snapping to the nearest cardinal.
	if absf(v.x) >= absf(v.y) * 2.0:
		return "e" if v.x > 0.0 else "w"
	if absf(v.y) >= absf(v.x) * 2.0:
		return "s" if v.y > 0.0 else "n"
	if v.y > 0.0:
		return "se" if v.x > 0.0 else "sw"
	return "ne" if v.x > 0.0 else "nw"


## The body faces where the GUN points, not where the feet are going. You can
## strafe while aiming, which is the whole point of a twin-stick shooter.
var _aim_dir: String = "s"


func _update_body_animation() -> void:
	var moving := velocity.length_squared() > 1.0
	var want := StringName(("walking_" if moving else "idle_") + _aim_dir)
	if body_sprite.sprite_frames == null or not body_sprite.sprite_frames.has_animation(want):
		return
	if body_sprite.animation != want:
		body_sprite.play(want)


## The gun's direction picks the body's facing. Called from _update_aim every
## frame, so the body turns the moment you swing the gun.
func _face(aim: Vector2) -> void:
	var dir := _dir_name(aim)
	if dir == _aim_dir:
		return
	_aim_dir = dir


func _wheel_open() -> bool:
	var wheel := get_tree().get_first_node_in_group("weapon_wheel")
	return wheel != null and wheel.visible


func take_damage(amount: int) -> void:
	health.take_damage(amount)


func _on_damaged(_amount: int, _remaining: int) -> void:
	body_sprite.modulate = Color(1.3, 0.6, 0.6)
	get_tree().create_timer(0.12).timeout.connect(_reset_body_modulate)
	FXManager.spawn_player_hurt_fx()


func _reset_body_modulate() -> void:
	if is_instance_valid(body_sprite):
		body_sprite.modulate = _base_modulate

## Built once per run. The folder walk loads 1,488 separate 512x512 textures;
## doing that on every player spawn would stall the game for seconds.
static var _cyber_cache: SpriteFrames = null


## Builds one animation per folder, straight from the pack's own PNGs. No atlas,
## no packing step, nothing to go stale: every frame is its own file.
func _sprite_frames_from_folders() -> SpriteFrames:
	if _cyber_cache != null:
		return _cyber_cache
	var frames := SpriteFrames.new()
	frames.remove_animation(&"default")
	var anims := {
		"idle": "Idle", "walking": "Walking", "run": "Run",
		"idle_rifle": "Idle_Rifle", "walk_rifle": "Walk_Rifle",
		"run_rifle": "Run_Rifle", "shooting_rifle": "Shooting_Rifle",
		"reload_rifle": "Reload_Rifle", "death_1": "Death_1",
	}
	var dirs := ["s", "se", "e", "ne", "n", "nw", "w", "sw"]
	for key in anims:
		for d in dirs:
			var folder := "%s/%s/%s" % [CYBER_ROOT, anims[key], d.to_upper()]
			var dir := DirAccess.open(folder)
			if dir == null:
				continue
			var names: Array = []
			for f in dir.get_files():
				if f.to_lower().ends_with(".png"):
					names.append(f)
			if names.is_empty():
				continue
			names.sort()
			var anim := StringName("%s_%s" % [key, d])
			frames.add_animation(anim)
			frames.set_animation_loop(anim, key != "death_1")
			frames.set_animation_speed(anim, 10.0)
			for f in names:
				frames.add_frame(anim, load(folder + "/" + f))
	_cyber_cache = frames
	return frames
