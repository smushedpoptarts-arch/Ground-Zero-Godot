extends Area2D

## A lobbed grenade. The launcher does not shoot these in a straight line: it
## throws them, so they leave the barrel fast, slow down, and drop. The arc is
## drawn with the user's own grenade art, the blast is the same one a rocket
## makes, and it bounces once off whatever it clips before it goes off.

## Thrown speed, in pixels per second. Grenades are slower than rockets: you
## see them travel, and you can lead a crowd with them.
@export var speed: float = 560.0
## How hard the throw drags on the grenade. Higher = shorter throw.
@export var drag: float = 2.1
## Fuse, in seconds, counted from the throw. It goes off in the air if it has to.
@export var fuse: float = 1.15
@export var explosion_radius: float = 130.0

var direction := Vector2.RIGHT
var cluster_count: int = 0

var _damage: int = 48
var _velocity: Vector2 = Vector2.RIGHT
var _exploded: bool = false
var _age: float = 0.0
var _spin: float = 0.0
var _sprite: Sprite2D

const ART := "res://assets/fx/grenade.png"


func _ready() -> void:
	add_to_group("player_bullets")
	# The throw heading is what the launcher aimed; the grenade keeps its own
	# velocity from then on, so drag and the arc do not fight the node's rotation.
	_velocity = Vector2.RIGHT.rotated(global_rotation) * speed
	rotation = 0.0

	_sprite = Sprite2D.new()
	_sprite.texture = load(ART)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_sprite.scale = Vector2.ONE * 0.11
	add_child(_sprite)

	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func set_damage(amount: int) -> void:
	_damage = maxi(amount, 1)


func configure(_speed: float, damage: int, _lifetime: float) -> void:
	set_damage(damage)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_age += delta
	if _age >= fuse:
		_explode()
		return

	# Drag: the throw is strong out of the barrel and dies off, which is what
	# makes it read as a lob rather than a bullet.
	_velocity = _velocity.lerp(Vector2.ZERO, clampf(drag * delta, 0.0, 1.0))
	global_position += _velocity * delta
	_spin += delta * 7.0
	if _sprite != null:
		_sprite.rotation = _spin


func _on_body_entered(_body: Node2D) -> void:
	_explode()


func _on_area_entered(_area: Area2D) -> void:
	_explode()


func _explode() -> void:
	if _exploded or not is_inside_tree():
		return
	_exploded = true
	monitoring = false

	_throw_bomblets()
	FXManager.spawn_burst(global_position, "manavortex", 1.0 + explosion_radius / 180.0)
	FXManager.spawn_burst(global_position, "fire_large", 1.0 + explosion_radius / 130.0)
	FXManager.spawn_burst(global_position, "dust", 1.0 + explosion_radius / 110.0)
	FXManager.play_sound(&"gunshot", 0.0, 0.5)
	FXManager.screen_shake(5.0, 0.18)

	var hit_enemy := false
	var killed_enemy := false
	var hit_grave := false
	var hit_structure := false

	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_enemy = true
		var alive_before := _node_alive(node)
		if node.has_method("take_damage"):
			node.take_damage(_damage_at(node.global_position))
		if alive_before and not _node_alive(node):
			killed_enemy = true
			FXManager.spawn_burst(node.global_position, "blood", 0.85)

	for node in get_tree().get_nodes_in_group("enemy_spawners"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_grave = true
		if node.has_method("take_damage"):
			node.take_damage(_damage_at(node.global_position) * 2)

	for node in get_tree().get_nodes_in_group("breakable"):
		if not is_instance_valid(node):
			continue
		if node.global_position.distance_to(global_position) > explosion_radius:
			continue
		hit_structure = true
		if node.has_method("take_hit"):
			node.call_deferred("take_hit", global_position)

	if hit_enemy:
		FXManager.spawn_burst(global_position, "blood", 1.1)
	if killed_enemy:
		FXManager.spawn_burst(global_position, "boneswarm", 0.9)
		FXManager.screen_shake(2.5, 0.14)
	if hit_grave or hit_structure:
		FXManager.spawn_burst(global_position, "dust", 1.1)
		FXManager.spawn_burst(global_position, "flame", 0.9)
	if not hit_enemy and not hit_grave and not hit_structure:
		FXManager.spawn_burst(global_position, "dust", 0.85)
		FXManager.spawn_burst(global_position, "impact", 0.8)

	queue_free()


## Lv5 CLUSTER RAIN: the grenade breaks into smaller ones that scatter out.
func _throw_bomblets() -> void:
	if cluster_count <= 0:
		return
	var scene := load("res://scenes/grenade.tscn")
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
		if "speed" in bomblet:
			bomblet.speed = 420.0
		if "fuse" in bomblet:
			bomblet.fuse = 0.35
		if "explosion_radius" in bomblet:
			bomblet.explosion_radius = 70.0
		if "cluster_count" in bomblet:
			bomblet.cluster_count = 0
		if bomblet.has_method("set_damage"):
			bomblet.set_damage(maxi(int(round(float(_damage) * 0.4)), 1))


## Damage at a point inside the blast: full at the centre, half at the rim.
func _damage_at(target_pos: Vector2) -> int:
	var dist := global_position.distance_to(target_pos)
	var t := clampf(dist / maxf(explosion_radius, 1.0), 0.0, 1.0)
	return maxi(int(round(float(_damage) * lerpf(1.0, 0.5, t))), 1)


func _node_alive(node: Node) -> bool:
	if node.has_method("is_alive"):
		return bool(node.is_alive())
	var hp = node.get("health")
	if hp != null and hp.has_method("is_alive"):
		return bool(hp.is_alive())
	return true
