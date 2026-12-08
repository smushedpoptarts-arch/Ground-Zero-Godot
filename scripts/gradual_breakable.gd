extends StaticBody2D

signal chipped(remaining_shards: int)

@export var texture: Texture2D
@export var shards: Array = []
@export var chips_per_hit: int = 1
@export var min_impulse: float = 15.0
@export var max_impulse: float = 45.0
@export var piece_angular_impulse: float = 1.5
@export var piece_lifetime: float = 2.5

const ENVIRONMENT_LAYER := 16

var _attached: Array[bool] = []
var _visual_roots: Array[Node2D] = []
var _collision_shapes: Array[CollisionPolygon2D] = []


func _ready() -> void:
	collision_layer = ENVIRONMENT_LAYER
	collision_mask = 0
	# A survival arena is drawn but never solid: nothing on it may stop the
	# player or block a line of sight. The body stays, so bullets and hits
	# still reach it, but it sits on no layer.
	if SupplyCache.survival_board:
		collision_layer = 0
	add_to_group("breakable")
	_build_shards()


func take_hit(hit_global_position: Vector2 = global_position) -> void:
	if shards.is_empty():
		return

	var local_hit := to_local(hit_global_position)
	var chip_indices := _nearest_shard_indices(local_hit, chips_per_hit)
	if chip_indices.is_empty():
		return

	for index in chip_indices:
		_chip_shard(index, local_hit)

	chipped.emit(_attached_count())
	if _attached_count() <= 0:
		queue_free()


func _build_shards() -> void:
	_visual_roots.clear()
	_collision_shapes.clear()
	_attached.clear()

	for i in shards.size():
		_attached.append(true)
		var shard: Dictionary = shards[i]
		var points: PackedVector2Array = shard["points"]
		if points.size() < 3:
			_attached[i] = false
			_visual_roots.append(null)
			_collision_shapes.append(null)
			continue

		var centroid: Vector2 = shard["centroid"]

		# The shard is drawn as it is, but its collision polygon has to survive
		# Godot's convex decomposition. A self-touching or near-degenerate shard
		# makes that fail with "Convex decomposing failed!", and a level has
		# hundreds of these, so the errors pile up during the build. Screen them
		# out here: anything that cannot decompose simply gets no collision.
		if not _shard_can_decompose(points):
			_attached[i] = false
			_visual_roots.append(null)
			_collision_shapes.append(null)
			continue

		var visual_root := Node2D.new()
		visual_root.name = "ShardVisual_%d" % i
		visual_root.position = centroid
		add_child(visual_root)

		var poly := Polygon2D.new()
		poly.polygon = points
		poly.texture = texture
		poly.uv = shard["uv"]
		visual_root.add_child(poly)

		# CollisionPolygon2D MUST be a direct child of StaticBody2D. On the survival
		# arena there is no collision at all: a shard that stayed solid would be a
		# wall in a map that has none.
		if not SupplyCache.survival_board:
			var collision := CollisionPolygon2D.new()
			collision.name = "ShardCollision_%d" % i
			collision.polygon = points
			collision.position = centroid
			collision.visible = false
			add_child(collision)
			_collision_shapes.append(collision)
		else:
			_collision_shapes.append(null)

		_visual_roots.append(visual_root)


func _chip_shard(index: int, impact_point: Vector2) -> void:
	if index < 0 or index >= _attached.size() or not _attached[index]:
		return

	_attached[index] = false
	var shard: Dictionary = shards[index]

	if _visual_roots[index] != null:
		_visual_roots[index].queue_free()
		_visual_roots[index] = null

	if _collision_shapes[index] != null:
		_collision_shapes[index].queue_free()
		_collision_shapes[index] = null

	_spawn_debris(shard, impact_point)


func _nearest_shard_indices(local_hit: Vector2, count: int) -> Array[int]:
	var ranked: Array[Dictionary] = []
	for i in shards.size():
		if not _attached[i]:
			continue
		var centroid: Vector2 = shards[i]["centroid"]
		ranked.append({"index": i, "dist": centroid.distance_squared_to(local_hit)})

	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["dist"] < b["dist"]
	)

	var result: Array[int] = []
	for entry in ranked.slice(0, count):
		result.append(entry["index"])
	return result


func _attached_count() -> int:
	var total := 0
	for attached in _attached:
		if attached:
			total += 1
	return total


func _spawn_debris(shard: Dictionary, impact_point: Vector2) -> void:
	var local_points: PackedVector2Array = shard["points"]
	var centroid: Vector2 = shard["centroid"]
	var uv: PackedVector2Array = shard["uv"]
	if local_points.size() < 3:
		return

	var parent := get_parent()
	if parent == null:
		return

	var spawn_transform := global_transform
	var node_scale := spawn_transform.get_scale()
	var scale_factor := (node_scale.x + node_scale.y) * 0.5

	var scaled_points := PackedVector2Array()
	scaled_points.resize(local_points.size())
	for i in local_points.size():
		scaled_points[i] = local_points[i] * node_scale
	var scaled_centroid := centroid * node_scale

	var body := RigidBody2D.new()
	body.gravity_scale = 0.0
	body.linear_damp = 4.0
	body.angular_damp = 3.0
	body.collision_layer = ENVIRONMENT_LAYER
	body.collision_mask = 0

	var poly := Polygon2D.new()
	poly.polygon = scaled_points
	poly.texture = texture
	poly.uv = uv
	body.add_child(poly)

	var collision := CollisionPolygon2D.new()
	collision.polygon = scaled_points
	collision.visible = false
	body.add_child(collision)

	parent.add_child(body)
	var unscaled_transform := Transform2D(spawn_transform.get_rotation(), spawn_transform.origin)
	body.global_transform = unscaled_transform * Transform2D(0.0, scaled_centroid)

	var away := centroid - impact_point
	if away.length_squared() < 0.0001:
		away = Vector2.RIGHT.rotated(randf() * TAU)
	away = away.normalized().rotated(spawn_transform.get_rotation())

	var impulse_strength := randf_range(min_impulse, max_impulse) * scale_factor
	body.apply_central_impulse(away * impulse_strength)
	body.apply_torque_impulse(randf_range(-piece_angular_impulse, piece_angular_impulse) * impulse_strength)

	if piece_lifetime > 0.0:
		body.get_tree().create_timer(piece_lifetime).timeout.connect(func() -> void:
			if is_instance_valid(body):
				body.queue_free()
		)


## True when a shard's outline can be turned into a collision polygon without
## Godot failing to decompose it. Catches the three things that break it:
## repeated points, zero-area slivers, and outlines that are not a simple
## (non self-crossing) closed loop.
static func _shard_can_decompose(points: PackedVector2Array) -> bool:
	if points.size() < 3:
		return false

	# Repeated or near-repeated points give the decomposer a zero-length edge.
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if a.distance_squared_to(b) < 0.01:
			return false

	# A sliver has no area to decompose.
	var area := 0.0
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		area += a.x * b.y - b.x * a.y
	if absf(area) * 0.5 < 0.5:
		return false

	# Self-crossing outlines are not simple polygons and cannot decompose.
	if _self_intersects(points):
		return false

	return true


## True when any two non-adjacent edges of the outline cross each other.
static func _self_intersects(points: PackedVector2Array) -> bool:
	var n := points.size()
	for i in n:
		var a1 := points[i]
		var a2 := points[(i + 1) % n]
		for j in range(i + 2, n):
			# Skip the pair that shares a vertex with the first edge.
			if i == 0 and j == n - 1:
				continue
			var b1 := points[j]
			var b2 := points[(j + 1) % n]
			if Geometry2D.segment_intersects_segment(a1, a2, b1, b2) != null:
				return true
	return false
