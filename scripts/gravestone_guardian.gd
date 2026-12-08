extends "res://scripts/enemy_base.gd"

## GRAVESTONE GUARDIAN — the obelisk that stands over a graveyard.
##
## It is NOT a gravestone: it spawns nothing and never stops. It is the thing
## that makes you think twice about walking into a graveyard to break it up.
##
## Three things make it different from every other enemy:
##  1. It barely moves. It plants itself and dares you to come close.
##  2. It fires a shockwave you have to step out of, not out-shoot.
##  3. It shields a gravestone, so you have to kill the guardian first.

## Which atlas in spritesheets/units/ this guardian is drawn from.
@export var sheet_name: String = "f3_deathobelysk"
@export var sheet_tint: Color = Color(0.75, 0.95, 1.0)

## How tall the obelisk stands on screen, in pixels.
const GUARDIAN_HEIGHT := 128.0

## How close the player has to get before it wakes up. It should feel like a
## decision, not an ambush: you can see it from a distance and choose.
@export var wake_radius: float = 540.0

## It never leaves its post, so it never wanders.
@export var post_radius: float = 26.0

## Shockwave. Pitched at the same tier as the black hole: a mixed batch of
## guardians should not be a sigh of relief when the obelisk turns up.
@export var shock_interval: float = 2.4
@export var shock_radius: float = 205.0
@export var shock_damage: int = 32
@export var shock_windup: float = 0.9

## Melee smack when you are right on top of it.
@export var contact_damage: int = 22
@export var contact_range: float = 52.0
@export var contact_cooldown: float = 0.95

## The obelisk's own trick, and the reason it is not just "the slow one".
##
## Its grave is a spawner: killing it there keeps pouring zombies out. So the
## obelisk feeds on its own graveyard. Every few seconds it drains one of the
## zombies its grave has produced, and uses that to pull itself back together.
## The counter is to break the spawns first, then the guardian.
@export var feed_interval: float = 5.0
@export var feed_range: float = 340.0
@export var feed_heal: int = 34
## Seconds of armour after feeding: bullets hit for this fraction of normal.
@export var feed_armour_time: float = 3.0
@export var feed_armour_mult: float = 0.35

## The gravestone this guardian shields. While the guardian lives, that grave
## takes no damage.
var shielded_grave: Node2D = null

var _post: Vector2
var _shock_timer: float = 0.0
var _winding_up: bool = false
var _windup_left: float = 0.0
var _contact_timer: float = 0.0
var _awake: bool = false
var _shield_pulse: float = 0.0
var _feed_timer: float = 0.0
var _armour_left: float = 0.0
## True while the break-apart animation plays, so nothing else touches it.
var _dying: bool = false


func _ready() -> void:
	add_to_group("gravestone_guardians")
	xp_drop = 55
	move_speed = 40.0
	roam_speed = 0.0
	roam_radius = post_radius
	sight_range = wake_radius
	sight_fov_deg = 360.0
	proximity_aggro_range = wake_radius
	super._ready()
	_post = global_position
	# Start the shockwave on a delay so it does not fire the instant you arrive.
	_shock_timer = shock_interval * 0.6
	_feed_timer = feed_interval * 0.5
	_apply_guardian_health()


## Make it a real roadblock: far more health than anything else that walks.
func _apply_guardian_health() -> void:
	var scaled := maxi(int(round(health.max_health * DifficultyManager.health_multiplier())), 1)
	health.max_health = scaled
	health.current_health = scaled


func _setup_sprite() -> void:
	if sheet_name == "":
		return
	var frames := _obelisk_frames("res://spritesheets/units/%s.png" % sheet_name)
	if frames == null:
		push_warning("guardian: no frames for sheet %s" % sheet_name)
		return
	sprite.sprite_frames = frames
	# The obelisk is drawn tall and narrow, so it is fitted by HEIGHT: without
	# this it renders at its raw sheet size and towers over the whole lineup.
	var frame := _first_frame(frames)
	if frame != null and frame.get_height() > 0:
		var k: float = GUARDIAN_HEIGHT / float(frame.get_height())
		sprite.scale = Vector2(k, k)
	# No tint: the golden armour frames carry that state on their own, so the
	# colour change is the signal that the guardian is armoured.
	sprite.play(&"idle")


## The obelisk atlas is not one animation on one row: each COLUMN is its own
## animation, and the auto-detector in sheet_anim.gd reads row 0 across the
## columns, which flickers four unrelated poses (standing, rubble, gold glow)
## into what should be a still obelisk. So the frames are cut explicitly here.
##
## The sheet is 1024x1024: ten 102px cells per row and per column.
##   column 0, rows 0-9  standing, energy building and settling - the idle loop
##   column 1, rows 0-9  the obelisk breaking apart into rubble - the death
##   column 2, rows 5-8  lit solid gold - the armour while it is feeding
##   column 4, rows 0-9  heavy charge, the shockwave wind-up
##
## Frames are cut whole with no trimming, so the obelisk stands at the same
## baseline in every frame and does not bob between them.
const OBELISK_CELL := 102


func _obelisk_frames(sheet_path: String) -> SpriteFrames:
	var tex: Texture2D = load(sheet_path)
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return null

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	_add_column(frames, img, &"idle", 0, 0, 10, 6.0, true)
	_add_column(frames, img, &"attack", 4, 0, 10, 10.0, true)
	_add_column(frames, img, &"armour", 2, 5, 4, 7.0, true)
	_add_column(frames, img, &"death", 1, 0, 10, 9.0, false)
	return frames


## Slice `count` cells down one column, starting at `row`.
func _add_column(
	frames: SpriteFrames,
	img: Image,
	anim: StringName,
	col: int,
	row: int,
	count: int,
	fps: float,
	loops: bool
) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, maxf(fps, 0.1))
	frames.set_animation_loop(anim, loops)
	for i in count:
		var region := Rect2i(
			col * OBELISK_CELL,
			(row + i) * OBELISK_CELL,
			OBELISK_CELL,
			OBELISK_CELL
		)
		if region.end.x > img.get_width() or region.end.y > img.get_height():
			continue
		frames.add_frame(anim, ImageTexture.create_from_image(img.get_region(region)))
	if frames.get_frame_count(anim) == 0:
		var blank := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		blank.fill(Color(0, 0, 0, 0))
		frames.add_frame(anim, ImageTexture.create_from_image(blank))


## The first frame of an animation, so the sprite can be sized from real art.
func _first_frame(frames: SpriteFrames) -> Texture2D:
	for anim in frames.get_animation_names():
		if frames.get_frame_count(anim) > 0:
			return frames.get_frame_texture(anim, 0)
	return null


func _physics_process(delta: float) -> void:
	# Dying: play the break-apart and let nothing else move it or change its
	# animation while it falls.
	if _dying:
		return
	_tick_contact(delta)
	_tick_shock(delta)
	_tick_feeding(delta)
	_update_shield_pulse(delta)
	# The tether pulses, so it has to be redrawn every frame.
	queue_redraw()
	super._physics_process(delta)


## It stays planted: no chasing, just a slow turn to face you.
func _get_combat_velocity(_delta: float, _player: Node2D) -> Vector2:
	var offset := _post - global_position
	if offset.length() <= post_radius:
		return Vector2.ZERO
	return offset.normalized() * move_speed


func _update_combat(_delta: float, player: Node2D) -> void:
	if player == null:
		return
	# Never show a walk cycle: it does not walk.
	_set_animation(_current_anim())


## Which animation the obelisk should be showing right now.
##
## The wind-up outranks everything (it is about to fire), then the armour, so
## the player can read at a glance that it is armoured and feeding.
func _current_anim() -> StringName:
	if _winding_up:
		return &"attack"
	if _armour_left > 0.0:
		return &"armour"
	return &"idle"


func _check_spawner_threat(player: Node2D) -> void:
	if player == null:
		return
	if not _awake and global_position.distance_to(player.global_position) <= wake_radius:
		_awake = true
		FXManager.spawn_burst(global_position, "magic_arcane", 1.3)
		FXManager.screen_shake(2.0, 0.15)
	if _awake:
		_ai.enter_combat(self, player.global_position)


## Retarget the leash onto our own post instead of a gravestone.
func _clamp_guard_velocity(vel: Vector2) -> Vector2:
	if vel.length_squared() <= 0.0:
		return vel
	var offset := _post - global_position
	if offset.length() <= post_radius:
		return Vector2.ZERO
	return offset.normalized() * vel.length()


func _tick_contact(delta: float) -> void:
	_contact_timer = maxf(_contact_timer - delta, 0.0)
	if _contact_timer > 0.0 or _winding_up:
		return
	var player := EnemyHelpers.get_player(get_tree())
	if player == null:
		return
	if global_position.distance_to(player.global_position) > contact_range:
		return
	if player.has_method("take_damage"):
		player.take_damage(get_scaled_damage(contact_damage))
		_contact_timer = contact_cooldown


func _tick_shock(delta: float) -> void:
	if not _awake:
		return

	if _winding_up:
		_windup_left = maxf(_windup_left - delta, 0.0)
		if _windup_left <= 0.0:
			_winding_up = false
			_release_shock()
			# The wind-up is over: drop straight back to armour or idle rather
			# than holding the attack frames until the next combat tick.
			_set_animation(_current_anim())
		return

	_shock_timer = maxf(_shock_timer - delta, 0.0)
	if _shock_timer <= 0.0:
		_shock_timer = shock_interval
		_winding_up = true
		_windup_left = shock_windup
		_set_animation(_current_anim())
		FXManager.spawn_burst(global_position, "magic_arcane", 0.7)


## A ring you have to get out of. No projectile to dodge, just space.
func _release_shock() -> void:
	var player := EnemyHelpers.get_player(get_tree())
	FXManager.spawn_burst(global_position, "fire_large", 1.5)
	FXManager.spawn_burst(global_position, "magic_arcane", 1.6)
	FXManager.play_sound(&"enemy_death", -6.0, 0.62)
	FXManager.screen_shake(2.6, 0.18)
	if player == null:
		return
	if global_position.distance_to(player.global_position) <= shock_radius:
		if player.has_method("take_damage"):
			player.take_damage(get_scaled_damage(shock_damage))


## Drain the graveyard it is sitting on, and use it to knit itself back together.
func _tick_feeding(delta: float) -> void:
	var was_armoured := _armour_left > 0.0
	_armour_left = maxf(_armour_left - delta, 0.0)
	# The armour just ran out: go back to the normal idle so the gold fading is
	# the signal that it can be hurt properly again.
	if was_armoured and _armour_left <= 0.0:
		_set_animation(_current_anim())
	if not _awake:
		return

	_feed_timer = maxf(_feed_timer - delta, 0.0)
	if _feed_timer > 0.0:
		return
	_feed_timer = feed_interval

	if health.current_health >= health.max_health:
		return

	var victim := _find_feeding_target()
	if victim == null:
		return
	_consume(victim)


## Pick the nearest living zombie around the grave. Only things its own grave or
## the map has produced: never another guardian, which is not food.
func _find_feeding_target() -> Node2D:
	var best: Node2D = null
	var best_dist := feed_range
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not is_instance_valid(node) or not (node is Node2D):
			continue
		if node.get("shielded_grave") != null:
			continue
		if node.has_method("is_shielded") and node.is_shielded():
			continue
		var dist := global_position.distance_to((node as Node2D).global_position)
		if dist < best_dist:
			best_dist = dist
			best = node as Node2D
	return best


func _consume(victim: Node2D) -> void:
	# The zombie is eaten, not killed in a fight, so it must not credit a kill.
	victim.set("_died_for_real", true)
	var at := victim.global_position

	var healed := mini(feed_heal, int(health.max_health) - int(health.current_health))
	if healed <= 0:
		healed = 0
	health.current_health = mini(int(health.current_health) + feed_heal, int(health.max_health))
	_armour_left = feed_armour_time
	queue_redraw()
	# It just fed: show the gold immediately, so the armour is visible the
	# instant it comes up rather than on the next combat tick.
	_set_animation(_current_anim())

	# A visible tether from the corpse to the obelisk, so the player can see
	# where their reinforcements went.
	FXManager.spawn_burst(at, "blood", 1.1)
	FXManager.spawn_burst(global_position, "magic_arcane", 1.2)
	FXManager.play_sound(&"enemy_death", -8.0, 1.6)
	if healed > 0:
		FXManager.spawn_damage_number(global_position + Vector2(0.0, -58.0), healed, false)

	victim.queue_free()


func is_armoured() -> bool:
	return _armour_left > 0.0


## Armour is applied here: while it is up, damage lands at feed_armour_mult.
func take_damage(amount: int) -> void:
	var applied := amount
	if _armour_left > 0.0:
		applied = maxi(int(round(float(amount) * feed_armour_mult)), 1)
	super.take_damage(applied)


func _update_shield_pulse(delta: float) -> void:
	_shield_pulse += delta


## Drop the shield. Called when the guardian dies AND when it leaves the tree
## for any other reason, so a grave can never be left locked.
func _release_grave() -> void:
	if shielded_grave == null or not is_instance_valid(shielded_grave):
		return
	if shielded_grave.has_method("set_guardian_shield"):
		shielded_grave.set_guardian_shield(false)


func _exit_tree() -> void:
	_release_grave()
	super._exit_tree()


## Draw the armour state on the guardian so a feeding obelisk reads at a glance.
func _draw() -> void:
	# A tether to the grave it protects. Without this the player has no idea
	# which grave is shielded or that the guardian is the reason.
	if shielded_grave != null and is_instance_valid(shielded_grave):
		var local_grave := to_local(shielded_grave.global_position)
		var pulse := 0.45 + 0.25 * sin(Time.get_ticks_msec() * 0.006)
		draw_line(Vector2.ZERO, local_grave, Color(0.45, 0.9, 1.0, pulse * 0.5), 2.0)
		draw_arc(local_grave, 26.0, 0.0, TAU, 20, Color(0.45, 0.9, 1.0, pulse * 0.7), 2.0)

	if _armour_left <= 0.0:
		return
	var t := _armour_left / maxf(feed_armour_time, 0.01)
	draw_arc(Vector2(0, -10), 14.0, 0.0, TAU, 20, Color(0.95, 0.6, 0.35, 0.35 * t + 0.15), 1.4)


func _on_damaged(_amount: int, _remaining: int) -> void:
	super._on_damaged(_amount, _remaining)
	FXManager.spawn_hit_sparks(global_position, Color(0.55, 0.9, 1.0))


## A guardian is a normal kill, but it is not a gravestone: it must never
## finish a "destroy all gravestones" objective. The base class handles the
## kill credit, the XP orb and the cleanup; we drop the shield on the way out.
func _on_died() -> void:
	_release_grave()
	FXManager.spawn_big_death_burst(global_position, 1.6)
	FXManager.spawn_burst(global_position, "shadownova", 1.4)
	# Play the obelisk breaking apart before the node is freed, so the death
	# reads instead of the guardian just vanishing. The base class queues the
	# free straight away, so the corpse is held for the length of the fall.
	var hold := _hold_death_animation()
	if hold > 0.0:
		await get_tree().create_timer(hold).timeout
	super._on_died()


## Start the break-apart animation and return how long to hold it for.
## The last frame is rubble, so the fall ends on the wreck rather than fading.
func _hold_death_animation() -> float:
	if sprite == null or sprite.sprite_frames == null:
		return 0.0
	if not sprite.sprite_frames.has_animation(&"death"):
		return 0.0
	var count := sprite.sprite_frames.get_frame_count(&"death")
	var speed := sprite.sprite_frames.get_animation_speed(&"death")
	if count <= 0 or speed <= 0.0:
		return 0.0
	sprite.play(&"death")
	# Stop at the last frame: the rubble is the payoff and it stays on screen
	# until the node is freed below.
	return float(count) / speed * 0.85
