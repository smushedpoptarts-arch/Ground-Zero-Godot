extends Area2D

const BULLET_TRAIL_SCRIPT := preload("res://scripts/bullet_trail.gd")

@export var speed: float = 600.0
@export var max_range: float = 520.0
@export var damage: int = 1

var direction := Vector2.RIGHT
var _travelled: float = 0.0
var pierce_left: int = 0
var is_crit: bool = false
## How many more times this round may bounce to a new target after a hit.
var ricochet_left: int = 0
## Damage each bounce is worth, as a fraction of the round's own damage.
var ricochet_damage_mult: float = 1.0
## Set when the bullet is seeking its bounce target, so it cannot bounce twice
## off the same enemy.
var _already_hit: Array = []


func configure(new_speed: float, new_damage: int, new_range: float, new_pierce: int = 0, new_scale: float = 1.0) -> void:
	speed = new_speed
	damage = new_damage
	max_range = new_range
	pierce_left = new_pierce
	if new_scale != 1.0:
		scale = Vector2.ONE * new_scale


func _ready() -> void:
	add_to_group("player_bullets")
	# Only derive a heading if the firer didn't set one (it should).
	if direction == Vector2.RIGHT:
		direction = Vector2.RIGHT.rotated(global_rotation)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_spawn_trail()


## A streak behind the bullet so fast shots read as fast.
func _spawn_trail() -> void:
	var trail := Node2D.new()
	trail.set_script(BULLET_TRAIL_SCRIPT)
	if trail.has_method("setup"):
		var c := Color(1.0, 0.55, 0.25, 0.9) if is_crit else Color(1.0, 0.92, 0.5, 0.75)
		trail.setup(c)
	add_child(trail)


func _physics_process(delta: float) -> void:
	var step := direction * speed * delta
	global_position += step
	_travelled += step.length()
	# Bullets stop at their weapon's range, never fly on off screen.
	if _travelled >= max_range:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	_try_hit(body)


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target != null:
		_try_hit(target)


func _try_hit(target: Node) -> void:
	if target.is_in_group("enemies") and target.has_method("take_damage"):
		if _already_hit.has(target):
			return
		_already_hit.append(target)
		var alive_before := _is_alive(target)
		target.take_damage(damage)
		# Kill credit belongs to the gun that fired this bullet.
		if alive_before and not _is_alive(target):
			_credit_kill(target)
		_spawn_hit_fx(true)
		# Ricochet goes first: the round leaves this enemy for another one
		# before pierce is spent, so a bouncing round keeps working.
		if ricochet_left > 0 and _bounce_to_new_target():
			ricochet_left -= 1
			# A bounce hits softer than the round that bounced.
			damage = maxi(int(round(float(damage) * ricochet_damage_mult)), 1)
			return
		if pierce_left > 0:
			pierce_left -= 1
			return
		queue_free()
		return

	if target.is_in_group("enemy_spawners") and target.has_method("take_damage"):
		target.take_damage(damage)
		_spawn_hit_fx(true)
		if pierce_left > 0:
			pierce_left -= 1
			return
		queue_free()
		return

	if target.is_in_group("breakable") and target.has_method("take_hit"):
		target.call_deferred("take_hit", global_position)
		_spawn_hit_fx(false)
		queue_free()
		return

	if target.has_method("take_hit"):
		target.call_deferred("take_hit", global_position)
		_spawn_hit_fx(false)
		queue_free()


## Turn the round toward the nearest enemy it has not already hit.
## Returns false when there is nothing to bounce to, so the bullet dies normally.
func _bounce_to_new_target() -> bool:
	var best: Node2D = null
	var best_dist := 260.0
	for node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(node) or _already_hit.has(node):
			continue
		var enemy := node as Node2D
		if enemy == null:
			continue
		var d := global_position.distance_to(enemy.global_position)
		if d < best_dist:
			best_dist = d
			best = enemy
	if best == null:
		return false
	var heading := (best.global_position - global_position).normalized()
	if heading == Vector2.ZERO:
		return false
	direction = heading
	global_rotation = heading.angle()
	# A bounce resets the travelled distance so the round can actually reach.
	_travelled = 0.0
	FXManager.spawn_burst(global_position, "hit_spark", 0.5)
	return true


func _spawn_hit_fx(enemy_hit: bool) -> void:
	var spark_color := Color(1.0, 0.85, 0.35) if enemy_hit else Color(0.85, 0.8, 0.7)
	if is_crit:
		spark_color = Color(1.0, 0.3, 0.2)
	FXManager.spawn_hit_sparks(global_position, spark_color)
	FXManager.play_sound(&"hit", -8.0 if enemy_hit else -12.0, randf_range(0.9, 1.15))


## Did this target still have health when we hit it?
func _is_alive(target: Node) -> bool:
	if target.has_method("is_alive"):
		return bool(target.is_alive())
	var hp = target.get("health")
	if hp != null and hp.has_method("is_alive"):
		return bool(hp.is_alive())
	return true


## Tell the gun in the player's hands that it made this kill, so its own level
## climbs. Without this every weapon would share one progression, which is the
## thing we are deliberately avoiding.
func _credit_kill(target: Node) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var weapon := player.get_node_or_null("PlayerWeapon")
	if weapon == null or not weapon.has_method("credit_kill"):
		return
	var xp := 1
	if "xp_drop" in target:
		xp = maxi(int(target.xp_drop) / 8, 1)
	weapon.credit_kill(xp)
