extends Area2D

@export var speed: float = 350.0
@export var lifetime: float = 3.0
@export var damage: int = 10

var direction := Vector2.RIGHT


func set_damage(amount: int) -> void:
	damage = maxi(amount, 1)


func _ready() -> void:
	direction = Vector2.RIGHT.rotated(global_rotation)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
		return

	if body.has_method("take_hit"):
		body.call_deferred("take_hit", global_position)
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target != null and target.has_method("take_hit"):
		target.call_deferred("take_hit", global_position)
		queue_free()
