extends Node2D

## Per-weapon range indicator. The laser sight is exactly as long as the
## weapon's own bullet reach, so it stops where the rounds stop:
##   rifle, SMG, sniper, revolver, pistol   one thin laser
##   shotgun, rocket, flamethrower, grenade  nothing: these four are fired by
##                                          feel, and a guide gave them away.

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")

## One tint per gun, so the laser reads as that weapon's sight.
const SIGHT_COLORS := {
	PlayerWeaponScript.Type.RIFLE: Color(1.0, 0.15, 0.12, 0.5),
	PlayerWeaponScript.Type.SMG: Color(1.0, 0.72, 0.15, 0.5),
	PlayerWeaponScript.Type.SNIPER: Color(0.92, 0.96, 1.0, 0.55),
	PlayerWeaponScript.Type.REVOLVER: Color(1.0, 0.45, 0.10, 0.5),
	PlayerWeaponScript.Type.PISTOL: Color(0.45, 0.75, 1.0, 0.5),
}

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
	# No sight on the four weapons that are fired by feel.
	if not SIGHT_COLORS.has(weapon_type):
		return

	# The line is the bullet's reach, taken from the same table the round is
	# fired with, so the laser can never point past the gun's actual range.
	var reach: float = float(PlayerWeaponScript.WEAPON_RANGE.get(weapon_type, -1.0))
	if reach <= 0.0:
		return

	var pivot := _player.get_node_or_null("WeaponPivot") as Node2D
	if pivot == null:
		return

	var muzzle := _player.get_node_or_null("WeaponPivot/Muzzle") as Node2D
	var start: Vector2 = muzzle.global_position if muzzle != null else pivot.global_position
	var aim: float = pivot.global_rotation

	_draw_single(start, aim, reach, SIGHT_COLORS[weapon_type], line_width)


func _draw_single(start: Vector2, aim: float, reach: float, color: Color, width: float) -> void:
	var dir := Vector2.RIGHT.rotated(aim)
	var tip := to_local(start + dir * reach)
	# Soft halo under the line, then the line itself, then a bright dot at the
	# tip: the sight reads at a glance instead of as a faint hair.
	draw_line(to_local(start), tip, Color(color.r, color.g, color.b, color.a * 0.25), width * 3.0)
	draw_line(to_local(start), tip, color, width)
	draw_circle(tip, width * 1.6, Color(color.r, color.g, color.b, minf(color.a * 1.5, 1.0)))
	draw_circle(to_local(start), width * 1.1, Color(color.r, color.g, color.b, minf(color.a * 1.5, 1.0)))
