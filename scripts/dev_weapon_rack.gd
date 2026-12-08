extends Node2D

## Dev weapon rack: one of every weapon sits at a fixed spot outside the town
## so you can grab any of them at any time. Set enabled = false to go back to
## the random-drop spawner.

const PlayerWeaponScript = preload("res://scripts/player_weapon.gd")
const PICKUP_SCENE := preload("res://scenes/weapon_pickup.tscn")

@export var enabled: bool = true
## Radius of the ring the rack sits on, measured from the town centre.
@export var ring_radius: float = 780.0
## Where the ring is centred (matches the town bounds).
@export var ring_center: Vector2 = Vector2(0.0, -20.0)

## One of every weapon, so all nine can be picked up and looked at in a
## single visit. Swap between the ones you have picked up with Q / D-pad Up.
const RACK: Array = [
	{"type": PlayerWeaponScript.Type.RIFLE, "angle": 0.0},
	{"type": PlayerWeaponScript.Type.SHOTGUN, "angle": 40.0},
	{"type": PlayerWeaponScript.Type.SMG, "angle": 80.0},
	{"type": PlayerWeaponScript.Type.SNIPER, "angle": 120.0},
	{"type": PlayerWeaponScript.Type.PISTOL, "angle": 160.0},
	{"type": PlayerWeaponScript.Type.REVOLVER, "angle": 200.0},
	{"type": PlayerWeaponScript.Type.GRENADE, "angle": 240.0},
	{"type": PlayerWeaponScript.Type.ROCKET, "angle": 280.0},
	{"type": PlayerWeaponScript.Type.FLAMETHROWER, "angle": 320.0},
]


func _ready() -> void:
	if not enabled:
		return
	# Wait a frame so the scene's Pickups container exists.
	call_deferred("_build_rack")


func _build_rack() -> void:
	var parent := get_tree().current_scene.get_node_or_null("Pickups")
	if parent == null:
		parent = get_tree().current_scene
	if parent == null:
		return

	for entry in RACK:
		var pickup := PICKUP_SCENE.instantiate()
		pickup.weapon_type = entry["type"]
		# Pickups for weapons already owned remove themselves in _ready().
		parent.add_child(pickup)
		var a := deg_to_rad(float(entry["angle"]))
		pickup.global_position = ring_center + Vector2(cos(a), sin(a)) * ring_radius
		pickup.z_index = 20
