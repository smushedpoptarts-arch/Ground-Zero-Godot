extends Area2D

## Flamethrower: an invisible damage cone plus a stream of animated flame
## particles fired along it. The cone does the damage; the particles sell it.

const FLAME_PARTICLE_SCRIPT := preload("res://scripts/flame_particle.gd")

@export var flame_range: float = 110.0
@export var cone_deg: float = 42.0
@export var tick_rate: float = 0.12
@export var particles_per_second: float = 70.0
## How far the visible flame reaches. Kept separate from flame_range so the
## look and the damage can be tuned independently.
@export var visual_range: float = 155.0
@export var particle_size: float = 1.0
## Nominal speed before scaling to the range.
@export var particle_speed: float = 240.0

var _damage: int = 1
var _tick: float = 0.0
var _emit_accum: float = 0.0
var _tier: int = 1
var _particles_root: Node2D
var particle_life: float = 0.30


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false

	# Particles live in the FX layer so they aren't clipped to the cone.
	_particles_root = Node2D.new()
	_particles_root.name = "FlameParticles"
	_particles_root.z_index = 48
	var parent := get_tree().current_scene
	if parent != null:
		parent.add_child(_particles_root)
		_particles_root.global_position = Vector2.ZERO


func set_damage(amount: int) -> void:
	_damage = maxi(amount, 1)


func set_tier(tier: int) -> void:
	_tier = maxi(tier, 1)
	particles_per_second = 70.0 + float(_tier - 1) * 22.0
	particle_size = 1.0 + float(_tier - 1) * 0.15
	particle_speed = 240.0 + float(_tier - 1) * 30.0
	particle_life = 0.30 + float(_tier - 1) * 0.04


## Work out the particle lifetime so the flame reaches visual_range.
## Called before each emit so a changed range always matches the visuals.
func _sync_travel() -> void:
	# A particle covers about 0.56x (speed x life) before the deceleration in
	# flame_particle.gd slows it down, so life is stretched by 1/0.56 to make
	# the visible flame reach visual_range instead of falling short of it.
	const DECEL_TRAVEL := 0.561
	var distance := maxf(visual_range, 1.0)
	particle_life = clampf(distance / (maxf(particle_speed, 1.0) * DECEL_TRAVEL), 0.08, 2.5)

	# DEBUG: confirm the computed reach at runtime.
	if OS.is_debug_build():
		print("[flame] visual_range=%.0f life=%.3f speed=%.0f" % [visual_range, particle_life, particle_speed])


func _exit_tree() -> void:
	if is_instance_valid(_particles_root):
		_particles_root.queue_free()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		_cleanup_and_free()
		return

	_emit_particles(delta)

	_tick -= delta
	if _tick > 0.0:
		return
	_tick = tick_rate
	_damage_cone()


func _emit_particles(delta: float) -> void:
	if not is_instance_valid(_particles_root):
		return

	_sync_travel()

	_emit_accum += particles_per_second * delta
	var spawn_count := int(_emit_accum)
	if spawn_count <= 0:
		return
	_emit_accum -= float(spawn_count)

	var forward := Vector2.RIGHT.rotated(global_rotation)
	var half_cone := deg_to_rad(cone_deg * 0.5)

	for i in spawn_count:
		var p := Node2D.new()
		p.set_script(FLAME_PARTICLE_SCRIPT)

		var spread := randf_range(-half_cone, half_cone)
		var dir := forward.rotated(spread)
		var speed := particle_speed * randf_range(0.8, 1.2)
		var life := particle_life * randf_range(0.85, 1.15)
		var size := particle_size * randf_range(0.85, 1.2)

		if p.has_method("configure"):
			p.configure(dir, speed, life, size)

		_particles_root.add_child(p)
		# Start slightly ahead of the muzzle so it doesn't spawn inside the gun.
		p.global_position = global_position + forward * randf_range(6.0, 14.0)


func _cleanup_and_free() -> void:
	if is_instance_valid(_particles_root):
		_particles_root.queue_free()
	queue_free()


func _node_radius(node: Node2D) -> float:
	var collision := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return 0.0
	var shape := collision.shape
	if shape is CircleShape2D:
		return (shape as CircleShape2D).radius * node.global_scale.x
	if shape is CapsuleShape2D:
		return (shape as CapsuleShape2D).radius * node.global_scale.x
	if shape is RectangleShape2D:
		var rect := shape as RectangleShape2D
		return minf(rect.size.x, rect.size.y) * 0.5 * node.global_scale.x
	return 0.0


## True when any part of the target is inside the flame cone. Prefers the
## target's collision radius; falls back to its bounding rect for things like
## buildings, whose collision lives on a child node.
func _in_flame(body: Node2D, forward: Vector2, half_cone: float, reach: float) -> bool:
	var offset: Vector2 = body.global_position - global_position
	var dist := offset.length()
	var radius := _node_radius(body)

	if radius <= 0.0:
		var point := _closest_point_on_bounds(body)
		var to_point := point - global_position
		if to_point.length() > reach:
			return false
		return absf(forward.angle_to(to_point.normalized())) <= half_cone

	var surface := maxf(dist - radius, 0.0)
	if surface > reach:
		return false
	if dist <= radius:
		return true
	return absf(forward.angle_to(offset.normalized())) <= half_cone


## Nearest point on the target's bounding rect, in world space.
func _closest_point_on_bounds(body: Node2D) -> Vector2:
	var local_origin := body.get_global_transform().affine_inverse() * global_position
	var rect := _bounds_rect(body)
	if rect.size == Vector2.ZERO:
		return body.global_position
	var local_point := Vector2(
		clampf(local_origin.x, rect.position.x, rect.end.x),
		clampf(local_origin.y, rect.position.y, rect.end.y)
	)
	return body.get_global_transform() * local_point


## Bounding rect of a node's visual and collision children, in the node's space.
func _bounds_rect(body: Node2D) -> Rect2:
	var rect := Rect2()
	var has_rect := false
	for child in body.get_children():
		if child is CollisionPolygon2D:
			for p in (child as CollisionPolygon2D).polygon:
				rect = _grow_rect(rect, p, has_rect)
				has_rect = true
		elif child is Sprite2D and (child as Sprite2D).texture != null:
			var spr := child as Sprite2D
			var tex_rect := spr.transform * Rect2(Vector2.ZERO, spr.texture.get_size())
			rect = _grow_rect(rect, tex_rect.position, has_rect)
			rect = _grow_rect(rect, tex_rect.end, has_rect)
			has_rect = true
	return rect


func _grow_rect(rect: Rect2, point: Vector2, has_rect: bool) -> Rect2:
	if not has_rect:
		return Rect2(point, Vector2.ZERO)
	var end := rect.end
	return Rect2(
		Vector2(minf(rect.position.x, point.x), minf(rect.position.y, point.y)),
		Vector2(maxf(end.x, point.x) - minf(rect.position.x, point.x), maxf(end.y, point.y) - minf(rect.position.y, point.y))
	)


func _damage_cone() -> void:
	var forward := Vector2.RIGHT.rotated(global_rotation)
	var half_cone := deg_to_rad(cone_deg * 0.5)

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		var body := node as Node2D
		if body == null:
			continue
		if not _in_flame(body, forward, half_cone, flame_range):
			continue
		if body.has_method("take_damage"):
			body.take_damage(_damage)
			FXManager.spawn_hit_sparks(body.global_position, Color(1.0, 0.5, 0.15))

	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if not is_instance_valid(node):
			continue
		var body := node as Node2D
		if body == null:
			continue
		if not _in_flame(body, forward, half_cone, flame_range):
			continue
		if body.has_method("take_damage"):
			body.take_damage(_damage)
			FXManager.spawn_hit_sparks(body.global_position, Color(1.0, 0.5, 0.15))

	for node in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(node):
			continue
		var body := node as Node2D
		if body == null:
			continue
		if not _in_flame(body, forward, half_cone, flame_range):
			continue
		if body.has_method("take_hit"):
			body.call_deferred("take_hit", global_position)
