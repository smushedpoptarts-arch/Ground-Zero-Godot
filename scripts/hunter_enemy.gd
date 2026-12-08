extends "res://scripts/enemy_base.gd"

## Base for the off-screen hunters.
##
## These never get a home spawner, so the guard leash in enemy_base.gd is
## skipped and they are free to roam the whole map. They are placed just
## outside the camera by offscreen_spawner.gd, never at a gravestone.

## Which atlas in spritesheets/units/ this enemy is drawn from.
@export var sheet_name: String = ""
## Tint laid over the sheet so two hunters on the same art still read apart.
@export var sheet_tint: Color = Color.WHITE
## Enemies further than this from the player are culled, so a long run doesn't
## pile up bodies the player will never see.
@export var despawn_distance: float = 1600.0
## How long the hunter keeps chasing after it loses sight of the player.
@export var hunter_memory: float = 6.0

var _memory_timer: float = 0.0


func _ready() -> void:
	# These come from off-screen, so they roam far and notice the player early.
	sight_range = 380.0
	sight_fov_deg = 360.0
	proximity_aggro_range = 200.0
	roam_radius = 400.0
	roam_speed = 55.0
	super._ready()


func _setup_sprite() -> void:
	if sheet_name == "":
		return
	var frames := _SheetAnim.frames_from_sheet("res://spritesheets/units/%s.png" % sheet_name)
	if frames == null:
		# Leave the sprite empty rather than crashing the run.
		push_warning("hunter: no frames for sheet %s" % sheet_name)
		return
	sprite.sprite_frames = frames
	sprite.modulate = sheet_tint
	sprite.play(&"idle")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick_memory(delta)
	_cull_if_far()


## Remember the player for a while after losing sight, so hunters commit to a
## hunt instead of giving up the moment a wall gets between you.
func _tick_memory(delta: float) -> void:
	if _detects_player:
		_memory_timer = hunter_memory
	else:
		_memory_timer = maxf(_memory_timer - delta, 0.0)


func is_hunting() -> bool:
	return _detects_player or _memory_timer > 0.0


func _cull_if_far() -> void:
	var player := EnemyHelpers.get_player(get_tree())
	if player == null:
		return
	if global_position.distance_to(player.global_position) > despawn_distance:
		# Leaving the map is not a kill: mark it so the purge counter stays put.
		_died_for_real = true
		queue_free()


## Hunters have no spawner to guard, so this is a no-op override point.
func _check_spawner_threat(_player: Node2D) -> void:
	pass
