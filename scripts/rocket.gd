extends Area2D

@export var speed: float = 340.0
@export var lifetime: float = 3.0
@export var explosion_radius: float = 110.0

var direction := Vector2.RIGHT
var _damage: int = 4
var _exploded: bool = false
var _trail: float = 0.0


func _ready() -> void:
	add_to_group("player_bullets")
	direction = Vector2.RIGHT.rotated(global_rotation)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(_explode)


## How many bomblets to throw when this rocket goes off. Set by the weapon.
var cluster_count: int = 0


## Cluster Bombs: three smaller rockets scatter out of the blast. They are the
## same scene, so they hit, bounce and draw exactly like a rocket should.
func _throw_bomblets() -> void:
	if cluster_count <= 0:
		return
	var scene := load("res://scenes/rocket.tscn")
	if scene == null:
		return
	var parent := get_parent()
	if parent == null:
		return
	for i in cluster_count:
		var bomblet := scene.instantiate() as Node2D
		if bomblet == null:
			continue
		parent.add_child(bomblet)
		bomblet.global_position = global_position
		var heading := TAU * float(i) / float(cluster_count) + randf() * 0.4
		bomblet.global_rotation = heading
		if "direction" in bomblet:
			bomblet.direction = Vector2.RIGHT.rotated(heading)
		if "speed" in bomblet:
			bomblet.speed = 380.0
		if bomblet.has_method("set_damage"):
			bomblet.set_damage(maxi(int(round(float(_damage) * 0.4)), 1))
		# A bomblet is small: short fuse, tight blast, and it throws no more.
		if "explosion_radius" in bomblet:
			bomblet.explosion_radius = 62.0
		if "cluster_count" in bomblet:
			bomblet.cluster_count = 0
		if "lifetime" in bomblet:
			bomblet.lifetime = 0.45


## Draws the blast as a ring that grows to the real radius, so the player can
## see exactly how far the rocket reaches.
func _spawn_blast_ring() -> void:
	var ring := BlastRing.new()
	ring.radius = explosion_radius
	ring.position = global_position
	var parent := get_parent()
	if parent == null:
		return
	parent.add_child(ring)


## A quick expanding ring, drawn at the rocket's true blast size.
class BlastRing extends Node2D:
	var radius: float = 110.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if _t > 0.35:
			queue_free()

	func _draw() -> void:
		var k := clampf(_t / 0.35, 0.0, 1.0)
		var r := radius * (0.35 + 0.65 * k)
		var a := (1.0 - k) * 0.85
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.72, 0.30, a), 6.0)
		draw_arc(Vector2.ZERO, r * 0.92, 0.0, TAU, 48, Color(1.0, 0.95, 0.75, a * 0.6), 2.0)


## Damage at a point inside the blast: full at the centre, half at the rim.
func _damage_at(target_pos: Vector2) -> int:
	var dist := global_position.distance_to(target_pos)
	var t := clampf(dist / maxf(explosion_radius, 1.0), 0.0, 1.0)
	return maxi(int(round(float(_damage) * lerpf(1.0, 0.5, t))), 1)


func set_damage(amount: int) -> void:
	_damage = maxi(amount, 1)


func configure(_speed: float, damage: int, _lifetime: float) -> void:
	set_damage(damage)




func _draw() -> void:
	# A rocket you can actually see: a body, a warhead and an exhaust flame.
	draw_line(Vector2(-16, 0), Vector2(-30, 0), Color(1.0, 0.75, 0.3, 0.55), 7.0)
	draw_line(Vector2(-12, 0), Vector2(-22, 0), Color(1.0, 0.45, 0.15, 0.85), 4.0)
	draw_rect(Rect2(-12, -4, 18, 8), Color(0.72, 0.70, 0.66))
	draw_rect(Rect2(-12, -4, 18, 3), Color(0.88, 0.86, 0.82))
	draw_colored_polygon(
		PackedVector2Array([Vector2(6, -4), Vector2(15, 0), Vector2(6, 4)]),
		Color(0.95, 0.35, 0.18)
	)
	draw_circle(Vector2(15, 0), 2.2, Color(1.0, 0.85, 0.5))


## Moves the rocket, and fires a puff of smoke behind it so the flight is
## visible, not just the hit.
func _physics_process(delta: float) -> void:
	if _exploded:
		return
	global_position += direction * speed * delta
	queue_redraw()
	_trail += delta
	if _trail >= 0.03:
		_trail = 0.0
		FXManager.spawn_burst(global_position - direction * 12.0, "dust", 0.25)


func _on_body_entered(_body: Node2D) -> void:
	_explode()


func _on_area_entered(_area: Area2D) -> void:
	_explode()


func _explode() -> void:
	if _exploded or not is_inside_tree():
		return
	_exploded = true
	monitoring = false
	# What the rocket hit decides what it looks like. A rocket that only scuffs
	# the ground gets a crater; one that lands in a crowd erupts.
	var hit_enemy := false
	var killed_enemy := false
	var hit_grave := false
	var hit_structure := false

	_throw_bomblets()
	FXManager.spawn_burst(global_position, "manavortex", 1.15 + explosion_radius / 160.0)
	FXManager.spawn_burst(global_position, "fire_large", 1.0 + explosion_radius / 120.0)
	FXManager.spawn_burst(global_position, "dust", 1.0 + explosion_radius / 100.0)
	_spawn_blast_ring()
	FXManager.play_sound(&"gunshot", 0.0, 0.45)
	FXManager.screen_shake(6.0, 0.2)

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_enemy = true
		# Watch for kills, so a rocket that actually wipes a crowd erupts in
		# something bigger than one that merely wounds.
		var alive_before := _node_alive(node)
		if node.has_method("take_damage"):
			node.take_damage(_damage_at(node.global_position))
		if alive_before and not _node_alive(node):
			killed_enemy = true
			FXManager.spawn_burst(node.global_position, "blood", 0.85)
			FXManager.spawn_burst(node.global_position, "disintegrate", 0.7)

	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_grave = true
		if node.has_method("take_damage"):
			# Double against a grave: this is the gun that breaks ground.
			node.take_damage(_damage_at(node.global_position) * 2)

	for node in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_structure = true
		if node.has_method("take_hit"):
			node.call_deferred("take_hit", global_position)

	# Build the response from what it actually touched.
	if hit_enemy:
		FXManager.spawn_burst(global_position, "blood", 1.2)
	if killed_enemy:
		FXManager.spawn_burst(global_position, "boneswarm", 0.9)
		FXManager.spawn_burst(global_position, "shadownova", 0.8)
		FXManager.screen_shake(3.0, 0.16)
	if hit_grave or hit_structure:
		FXManager.spawn_burst(global_position, "dust", 1.1)
		FXManager.spawn_burst(global_position, "flame", 0.9)
	if not hit_enemy and not hit_grave and not hit_structure:
		# Nothing but dirt.
		FXManager.spawn_burst(global_position, "dust", 0.85)
		FXManager.spawn_burst(global_position, "impact", 0.8)

	queue_free()


## Is this node still standing? Enemies keep health on a child node.
func _node_alive(node: Node) -> bool:
	if node.has_method("is_alive"):
		return bool(node.is_alive())
	var hp = node.get("health")
	if hp != null and hp.has_method("is_alive"):
		return bool(hp.is_alive())
	return true

