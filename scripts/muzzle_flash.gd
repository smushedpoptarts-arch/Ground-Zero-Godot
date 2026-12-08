extends Node2D

## The muzzle flash, cut from the user's own flash art in assets/fx/.
## Four drawings, one per gun size: a sidearm pops, a rifle flares, the heavy
## guns roar. It plays once, then frees itself.

const FLASH_SMALL := preload("res://assets/fx/flash_small.png")
const FLASH_MID := preload("res://assets/fx/flash_mid.png")
const FLASH_BIG := preload("res://assets/fx/flash_big.png")
const FLASH_FLAME := preload("res://assets/fx/flash_flame.png")

## Which drawing each gun shows. The size belongs to the gun, not its level.
const FLASH_FOR := {
	"pistol": FLASH_SMALL,
	"revolver": FLASH_SMALL,
	"smg": FLASH_MID,
	"rifle": FLASH_MID,
	"shotgun": FLASH_BIG,
	"sniper": FLASH_BIG,
	"rocket": FLASH_BIG,
	"grenade": FLASH_BIG,
	"flame": FLASH_FLAME,
}

## How long the flash stays on screen, in seconds.
const FLASH_TIME := 0.075

var _gun: String = "rifle"
var _tier: int = 1
var _sprite: Sprite2D


func setup(_tint: Color = Color(1.0, 0.95, 0.7), tier: int = 1, gun: String = "rifle") -> void:
	_tier = maxi(tier, 1)
	_gun = gun


func _ready() -> void:
	_build_sprite()
	_fade()


func _build_sprite() -> void:
	var tex: Texture2D = FLASH_FOR.get(_gun, FLASH_MID)
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	# The art is drawn from the left, so it grows out of the barrel and away.
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

	# The flash is drawn about the width of the barrel it leaves: 26px at Lv1,
	# growing a little as the gun levels. `centered = false` puts the art's own
	# top-left corner at the offset below.
	var reach_px: float = float(tex.get_width())
	var size: float = (26.0 + float(_tier - 1) * 3.0) / reach_px
	_sprite.scale = Vector2(size, size)
	# Half the flash's height, so its hot core sits on the barrel line rather
	# than above it, and a few pixels out so it is not buried in the barrel.
	var mid_y: float = float(tex.get_height()) * 0.5 * size
	_sprite.position = Vector2(4.0, -mid_y)

	add_child(_sprite)


func _fade() -> void:
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate:a", 0.0, FLASH_TIME)
	tween.tween_callback(queue_free)
