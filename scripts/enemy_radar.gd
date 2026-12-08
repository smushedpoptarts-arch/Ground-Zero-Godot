extends Control

## Enemy radar. Draws enemies as red dots relative to the player, clamps
## anything beyond range to the rim, and shows the player as an arrowhead
## pointing the way they're moving.

@export var radar_radius: float = 78.0
@export var world_range: float = 620.0
@export var dot_radius: float = 2.5
@export var rim_dot_radius: float = 2.0
@export var bg_color: Color = Color(0.03, 0.04, 0.05, 0.55)
@export var ring_color: Color = Color(0.55, 0.6, 0.62, 0.55)
@export var rim_color: Color = Color(0.65, 0.7, 0.72, 0.4)
@export var enemy_color: Color = Color(0.95, 0.22, 0.18, 1.0)
@export var far_enemy_color: Color = Color(0.85, 0.15, 0.12, 0.65)
@export var player_color: Color = Color(0.55, 1.0, 0.6, 1.0)

## Sweep the rim when there are more enemies than can be shown cleanly.
@export var max_rim_dots: int = 14

## The exit portal. It is the one thing on the radar that is not a threat, so it
## is drawn in its own colour and bigger than every enemy dot: when the level is
## cleared the question is "which way is out", and nothing else should compete.
@export var portal_color: Color = Color(1.0, 0.92, 0.15, 1.0)
## 2.5x the normal dot, as asked.
@export var portal_dot_scale: float = 2.5

var _portal: Node2D

var _player: Node2D
var _facing: Vector2 = Vector2.RIGHT
var _pulse: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(radar_radius * 2.0 + 8.0, radar_radius * 2.0 + 8.0)
	_bind_player()


func _bind_player() -> void:
	_player = get_tree().get_first_node_in_group("player") as Node2D


## The radar is a filled disc, two anti-aliased rings and a dot per enemy, so
## redrawing it is the most expensive thing on the HUD. Nothing on it needs 60
## redraws a second: the only motion is a small size wobble on the dots and the
## arrow's direction. It redraws at this rate instead, which is smooth to the
## eye and costs a fraction of a full frame rate.
@export var redraw_per_second: float = 20.0
## How often the enemy list is re-read. Enemies are added and removed far less
## often than they move, so the group is sampled rather than fetched on every
## redraw.
@export var enemy_refresh_per_second: float = 10.0

var _redraw_timer: float = 0.0
var _refresh_timer: float = 0.0
var _enemies: Array[Node] = []


func _process(delta: float) -> void:
	_pulse += delta * 3.0

	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 1.0 / maxf(enemy_refresh_per_second, 1.0)
		_enemies = get_tree().get_nodes_in_group("enemies")
		_portal = get_tree().get_first_node_in_group("exit_portal") as Node2D

	if not is_instance_valid(_player):
		_bind_player()
		return

	_redraw_timer -= delta
	if _redraw_timer > 0.0:
		return
	_redraw_timer = 1.0 / maxf(redraw_per_second, 1.0)
	_update_facing()
	queue_redraw()


## Point the arrow the same way the gun points: read the weapon pivot's
## rotation directly so aiming and moving can differ.
func _update_facing() -> void:
	var pivot := _player.get_node_or_null("WeaponPivot") as Node2D
	if pivot != null:
		_facing = Vector2.RIGHT.rotated(pivot.global_rotation)
		return
	if _player is CharacterBody2D:
		var v: Vector2 = (_player as CharacterBody2D).velocity
		if v.length_squared() > 4.0:
			_facing = v.normalized()


func _draw() -> void:
	var center := size * 0.5
	var r := radar_radius

	# Backing disc and outer rim.
	draw_circle(center, r, bg_color)
	draw_arc(center, r, 0.0, TAU, 48, ring_color, 1.5)
	draw_arc(center, r * 0.5, 0.0, TAU, 32, Color(ring_color.r, ring_color.g, ring_color.b, 0.22), 1.0)

	if not is_instance_valid(_player):
		_draw_player_arrow(center)
		return

	var origin: Vector2 = _player.global_position

	var scale_factor := r / maxf(world_range, 1.0)
	var rim_points: Array[Vector2] = []

	for node in _enemies:
		if not is_instance_valid(node):
			continue
		var node2d := node as Node2D
		if node2d == null:
			continue

		var offset: Vector2 = node2d.global_position - origin
		var dist := offset.length()
		if dist > world_range:
			rim_points.append(offset.normalized())
			continue

		var p := center + offset * scale_factor
		var dot := dot_radius * (1.0 + sin(_pulse + dist * 0.02) * 0.12)
		draw_circle(p, dot, enemy_color)

	# Far enemies: clamped to the rim so you know the direction they're coming from.
	if not rim_points.is_empty():
		var step := 1
		if rim_points.size() > max_rim_dots:
			step = int(ceil(float(rim_points.size()) / float(max_rim_dots)))
		for i in range(0, rim_points.size(), step):
			var dir := rim_points[i]
			draw_circle(center + dir * (r - rim_dot_radius), rim_dot_radius, far_enemy_color)

	# The portal goes on last so nothing can ever cover it, and it is clamped to
	# the rim rather than dropped when out of range: an exit you cannot see on
	# the radar is an exit you have to hunt for.
	if is_instance_valid(_portal):
		var poffset: Vector2 = _portal.global_position - origin
		var pdist := poffset.length()
		var pr := dot_radius * portal_dot_scale * (1.0 + sin(_pulse * 1.4) * 0.06)
		if pdist > world_range:
			draw_circle(center + poffset.normalized() * (r - pr), pr, portal_color)
		else:
			draw_circle(center + poffset * scale_factor, pr, portal_color)

	_draw_player_arrow(center)


## Arrowhead at the middle, point aimed along the player's movement direction.
func _draw_player_arrow(center: Vector2) -> void:
	var fwd := _facing
	var side := Vector2(-fwd.y, fwd.x)
	var tip := center + fwd * 8.0
	var back_left := center - fwd * 5.0 + side * 5.5
	var back_right := center - fwd * 5.0 - side * 5.5
	var notch := center - fwd * 1.5

	draw_colored_polygon(
		PackedVector2Array([tip, back_left, notch, back_right]),
		player_color
	)
