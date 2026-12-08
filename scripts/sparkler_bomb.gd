extends Area2D

## SPARKLER BOMB. A thrown, fused charge: it spins out in the direction the
## player is aiming, lands, hisses for a moment, then goes off.
##
## The fuse is the point. A rocket hits what it touches; a sparkler gives you a
## second of "it is going to go off there" that you can plan around. Thrown into
## a packed lane it clears the lane; thrown at nothing it is wasted.
##
## Drawn with _draw() so it needs no art: a small canister with a sparking fuse.
## Swap in a sprite later by giving this node a Sprite2D child.

signal detonated(at: Vector2)

@export var throw_speed: float = 620.0
@export var fuse_time: float = 1.05
@export var explosion_radius: float = 150.0
@export var damage: int = 90
## How hard the throw slows down. A bomb thrown flat slides, one thrown far arcs.
@export var drag: float = 2.6
@export var spin_speed: float = 9.0

var direction := Vector2.RIGHT
var _velocity: Vector2 = Vector2.ZERO
var _fuse: float = 0.0
var _spin: float = 0.0
var _spark: float = 0.0
var _done: bool = false


func _ready() -> void:
	add_to_group("player_bullets")
	_velocity = direction.normalized() * throw_speed
	_fuse = fuse_time
	body_entered.connect(_on_body_entered)


## The player's aim, set the moment it is thrown.
func launch(from: Vector2, aim: Vector2) -> void:
	global_position = from
	direction = aim.normalized()


func _physics_process(delta: float) -> void:
	if _done:
		return
	_spin += spin_speed * delta
	_spark += delta * 26.0
	global_position += _velocity * delta
	# Slow down, so it lands near the throw rather than sliding across the map.
	_velocity = _velocity.lerp(Vector2.ZERO, clampf(drag * delta, 0.0, 1.0))

	_fuse -= delta
	if _fuse <= 0.0:
		_explode()
	queue_redraw()


## It still goes off if it clips something on the way, just sooner.
func _on_body_entered(_body: Node) -> void:
	if not _done and _fuse > 0.35:
		_fuse = 0.35


func _explode() -> void:
	if _done:
		return
	_done = true
	detonated.emit(global_position)

	# Everything inside the radius takes damage, softened by distance.
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy):
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d > explosion_radius:
			continue
		var falloff: float = 1.0 - clampf(d / maxf(explosion_radius, 1.0), 0.0, 1.0)
		var hit: int = maxi(int(round(float(damage) * (0.45 + 0.55 * falloff))), 1)
		if enemy.has_method("take_damage"):
			enemy.take_damage(hit, global_position)
		elif enemy.has_method("hurt"):
			enemy.hurt(hit)

	var fx := get_node_or_null("/root/FXManager")
	if fx != null:
		if fx.has_method("spawn_big_death_burst"):
			fx.spawn_big_death_burst(global_position, explosion_radius / 90.0)
		if fx.has_method("spawn_ring"):
			fx.spawn_ring(global_position, Color(1.0, 0.82, 0.35), explosion_radius)
	queue_free()


func _draw() -> void:
	# Body: a short canister, spinning as it flies.
	var body := Color(0.32, 0.34, 0.30)
	var band := Color(0.92, 0.72, 0.28)
	draw_set_transform(Vector2.ZERO, _spin, Vector2.ONE)
	draw_rect(Rect2(-7, -10, 14, 20), body, true)
	draw_rect(Rect2(-7, -3, 14, 5), band, true)
	draw_line(Vector2(0, -10), Vector2(0, -16), Color(0.55, 0.5, 0.42), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# The sparkler: a bright point that jitters, brighter as the fuse runs out.
	var urgency: float = 1.0 - clampf(_fuse / maxf(fuse_time, 0.01), 0.0, 1.0)
	var jitter := Vector2(sin(_spark) * 2.2, cos(_spark * 1.7) * 2.2)
	var spark_color := Color(1.0, 0.85 + 0.15 * urgency, 0.4).lerp(Color(1.0, 0.35, 0.2), urgency)
	draw_circle(Vector2(0, -17) + jitter, 2.6 + 1.8 * urgency, spark_color)
	# A ring on the ground showing exactly what it will cover.
	var warn := Color(1.0, 0.55, 0.25)
	warn.a = 0.16 + 0.30 * urgency
	draw_arc(Vector2.ZERO, explosion_radius, 0.0, TAU, 48, warn, 2.0, true)
