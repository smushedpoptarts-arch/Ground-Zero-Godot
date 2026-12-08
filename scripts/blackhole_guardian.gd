extends "res://scripts/gravestone_guardian.gd"

## BLACK HOLE — the guardian's quicker, nastier cousin.
##
## Same job as the gravestone guardian (it shields its grave, it sits over a
## graveyard, it never spawns), but it is built to hunt rather than hold:
##
##  - It actually walks. It is slower than a zombie and faster than the obelisk,
##    so it can come to you instead of waiting.
##  - Its reach is longer: the collapse ring is bigger and lands further out.
##  - Instead of standing there between collapses, it drags you in, so the
##    question is "can I get out of the ring in time", not "can I walk away".

## How far it can wander from its grave before it is pulled back.
@export var roam_from_post: float = 190.0
## The ring it collapses: bigger and further-reaching than the obelisk's.
@export var void_radius: float = 235.0
@export var void_damage: int = 34
@export var void_interval: float = 2.3
@export var void_windup: float = 0.95
## Pull applied to the player while the ring is winding up, in pixels/second.
## It ramps: barely felt at first, hard at the end, so late dodges are punished.
@export var void_pull: float = 95.0
## How close it likes to sit while winding up.
@export var preferred_range: float = 135.0
## The pull stops once you are this close, so it squeezes rather than pins.
@export var keep_out_radius: float = 72.0
## Zombies this close get dragged in with the player, so the map converges.
@export var local_swirl_radius: float = 190.0
## How hard the world is dragged, in pixels/second.
@export var local_swirl_pull: float = 70.0

var _pull_active: bool = false


func _ready() -> void:
	# Let the parent build itself, then take over the tuning.
	super._ready()

	xp_drop = 60
	wake_radius = 560.0
	post_radius = roam_from_post
	sight_range = wake_radius
	proximity_aggro_range = wake_radius
	move_speed = 74.0
	roam_speed = 48.0
	roam_radius = roam_from_post

	# Reuse the parent's shockwave fields but with the black hole's numbers, so
	# there is only ever one collapse timer to reason about.
	shock_radius = void_radius
	shock_damage = void_damage
	shock_interval = void_interval
	shock_windup = void_windup
	_shock_timer = void_interval * 0.45

	if sheet_name == "":
		sheet_name = "neutral_grablackhole"


func _setup_sprite() -> void:
	if sheet_name == "":
		sheet_name = "neutral_grablackhole"
	super._setup_sprite()


## It walks. Slow, deliberate, until it is inside its preferred range.
func _get_combat_velocity(delta: float, player: Node2D) -> Vector2:
	var to_post := _post - global_position

	# Never lose the grave: if it has strayed too far, walk back.
	if to_post.length() > roam_from_post:
		return to_post.normalized() * move_speed

	if player == null:
		return to_post.normalized() * roam_speed if to_post.length() > 8.0 else Vector2.ZERO

	var dist := global_position.distance_to(player.global_position)
	if dist > preferred_range:
		return _ai.get_chase_velocity(
			self,
			_ai.get_combat_target(player, _detects_player),
			move_speed
		)
	# Inside its range it holds still and lets the ring do the work.
	return Vector2.ZERO


## The leash is its grave, not a fixed spot: it may wander further than the
## obelisk, which is what gives it the reach.
func _clamp_guard_velocity(vel: Vector2) -> Vector2:
	if vel.length_squared() <= 0.0:
		return vel
	var to_post := _post - global_position
	if to_post.length() <= roam_from_post:
		return vel
	return to_post.normalized() * vel.length()


func _tick_shock(delta: float) -> void:
	if not _awake:
		return

	if _winding_up:
		_windup_left = maxf(_windup_left - delta, 0.0)
		_drag_player(delta)
		if _windup_left <= 0.0:
			_winding_up = false
			_pull_active = false
			_release_shock()
		return

	_shock_timer = maxf(_shock_timer - delta, 0.0)
	if _shock_timer <= 0.0:
		_shock_timer = shock_interval
		_winding_up = true
		_windup_left = shock_windup
		_pull_active = true
		_set_animation(&"attack")
		FXManager.spawn_burst(global_position, "magic_arcane", 1.2)


## While the ring is closing, it drags the player toward the centre.
##
## The strength is deliberately front-loaded: it bites hardest in the last
## third of the wind-up, so the last-second dodge that beats the obelisk does
## not beat this one. Walking out early still works, and that is the lesson.
func _drag_player(delta: float) -> void:
	if not _pull_active:
		return
	var player := EnemyHelpers.get_player(get_tree())
	if player == null or not (player is Node2D):
		return
	var dist := global_position.distance_to(player.global_position)
	# Only pulls while you are actually inside the danger zone.
	if dist > void_radius * 1.2 or dist < 10.0:
		return

	# Once the pull has you at its doorstep, let go: you are meant to be hurt,
	# not pinned inside the ring with no way to answer.
	if dist < keep_out_radius:
		return

	# 0.35x at the start of the wind-up, 3x at the end.
	var progress := 1.0 - clampf(_windup_left / maxf(void_windup, 0.01), 0.0, 1.0)
	var ramp := lerpf(0.35, 3.0, progress * progress)

	var toward := global_position - player.global_position
	(player as Node2D).global_position += toward.normalized() * void_pull * ramp * delta

	# The rest of the graveyard comes with it, so the fight converges on the
	# black hole instead of staying a tidy one-on-one.
	for node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not is_instance_valid(node) or not (node is Node2D):
			continue
		var n := node as Node2D
		var nd := global_position.distance_to(n.global_position)
		if nd > local_swirl_radius or nd < 6.0:
			continue
		n.global_position += (global_position - n.global_position).normalized() * local_swirl_pull * delta


func _release_shock() -> void:
	# A darker, bigger collapse than the obelisk's.
	FXManager.spawn_burst(global_position, "manavortex", 2.0)
	FXManager.spawn_burst(global_position, "voidpulse", 1.6)
	FXManager.spawn_burst(global_position, "shadowcreep", 1.4)
	FXManager.screen_shake(4.2, 0.26)
	super._release_shock()
