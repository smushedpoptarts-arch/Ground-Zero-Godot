extends Node2D

## Per-weapon range indicator. Each weapon shows its reach its own way:
##   rifle      one thin laser
##   shotgun    one laser per pellet, fanned out
##   flamethrower a wide soft band
##   rocket     nothing at all (unlimited range)

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")

@export var rifle_color: Color = Color(1.0, 0.15, 0.12, 0.5)
@export var shotgun_color: Color = Color(1.0, 0.55, 0.12, 0.35)
@export var flame_color: Color = Color(1.0, 0.45, 0.1, 0.28)
@export var line_width: float = 1.5

var _player: Node
var _weapon: Node


func _ready() -> void:
	z_index = 60
	_bind()


func _bind() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_weapon = _player.get_node_or_null("PlayerWeapon")


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_bind()
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_player) or not is_instance_valid(_weapon):
		return

	var weapon_type: int = _weapon.current_type
	var reach: float = PlayerWeaponScript.WEAPON_RANGE.get(weapon_type, -1.0)
	if reach <= 0.0:
		return

	var pivot := _player.get_node_or_null("WeaponPivot") as Node2D
	if pivot == null:
		return

	var muzzle := _player.get_node_or_null("WeaponPivot/Muzzle") as Node2D
	var start: Vector2 = muzzle.global_position if muzzle != null else pivot.global_position
	var aim: float = pivot.global_rotation

	match weapon_type:
		PlayerWeaponScript.Type.RIFLE:
			_draw_single(start, aim, reach, rifle_color, line_width)
		# Shotgun and flamethrower deliberately draw no guide: the cone and the
		# pellet fan gave the weapons away before you fired them.


func _draw_single(start: Vector2, aim: float, reach: float, color: Color, width: float) -> void:
	var dir := Vector2.RIGHT.rotated(aim)
	draw_line(to_local(start), to_local(start + dir * reach), color, width)


## One laser per pellet, matching the shotgun's actual spread.
func _draw_shotgun(start: Vector2, aim: float, reach: float) -> void:
	var spread := 0.30
	var pellets := 9
	var step := (spread * 2.0) / float(pellets - 1)
	for i in pellets:
		var angle := aim - spread + step * float(i)
		var dir := Vector2.RIGHT.rotated(angle)
		draw_line(to_local(start), to_local(start + dir * reach), shotgun_color, 1.0)


## A soft wide band for the flamethrower's cone, fading out at the end.
func _draw_band(start: Vector2, aim: float, reach: float) -> void:
	var half := deg_to_rad(21.0)
	var left := Vector2.RIGHT.rotated(aim - half) * reach
	var right := Vector2.RIGHT.rotated(aim + half) * reach
	draw_colored_polygon(
		PackedVector2Array([to_local(start), to_local(start + left), to_local(start + right)]),
		Color(flame_color.r, flame_color.g, flame_color.b, flame_color.a * 0.45)
	)
	draw_line(to_local(start), to_local(start + Vector2.RIGHT.rotated(aim) * reach), flame_color, 2.0)
