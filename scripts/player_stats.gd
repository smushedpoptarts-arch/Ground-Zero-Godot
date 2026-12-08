extends Node

signal stats_changed

var damage_mult: float = 1.0
var move_speed_mult: float = 1.0
var fire_rate_mult: float = 1.0
var pierce: int = 0
var multishot: int = 0
var bullet_size_mult: float = 1.0

## Per-gun stat tables. Key = player_weapon.gd Type (0 rifle, 1 shotgun,
## 2 rocket, 3 flamethrower). A card only ever changes the gun that was in the
## player's hand when they picked it, so "Fire Rate" taken with the rifle can
## never secretly speed up the flamethrower, or the other way round.
var per_weapon: Dictionary = {}


## The stat block for one gun, created on first use.
func _block(weapon_type: int) -> Dictionary:
	if not per_weapon.has(weapon_type):
		per_weapon[weapon_type] = {
			"damage_mult": 1.0,
			"fire_rate_mult": 1.0,
			"pierce": 0,
			"multishot": 0,
			"bullet_size_mult": 1.0,
			"crit_chance": 0.0,
			"extra_pellets": 0,
			"pellet_spread_mult": 1.0,
			"blast_radius_mult": 1.0,
			"flame_reach_mult": 1.0,
			"flame_duration_mult": 1.0,
			"lifesteal": 0,
			"ricochet": 0,
			"flame_width_step": 0,
			"blast_picks": 0,
			"cluster": 0,
			"pistol_ricochet": 0,
			"dual_wield": 0,
		}
	return per_weapon[weapon_type]


func _weapon_stat(weapon_type: int, key: String, fallback: float) -> float:
	if weapon_type < 0:
		return fallback
	return float(_block(weapon_type).get(key, fallback))
var xp_mult: float = 1.0
var pickup_radius_bonus: float = 0.0
var lifesteal: int = 0
var crit_chance: float = 0.0
var crit_mult: float = 2.0

## Per-weapon upgrade traits bought with weapon-specific cards.
var extra_pellets: int = 0
var pellet_spread_mult: float = 1.0
var blast_radius_mult: float = 1.0
var flame_reach_mult: float = 1.0
var flame_duration_mult: float = 1.0

## Times each upgrade has been taken, so the pool can stop offering maxed ones.
var taken: Dictionary = {}

const MAX_STACKS := 5

## Ricochet bounces after the first hit, one entry per pick: 2, 3, 5, 6.
const RICOCHET_BOUNCES := [2, 3, 5, 6]
## Each bounce lands at this fraction of the one before it.
const RICOCHET_DAMAGE_STEP := 0.7
## Bounces per Eagle ricochet pick.
const PISTOL_RICOCHET_STEP := 2

## Flamethrower cone width, one entry per pick. Base cone is 42 degrees.
const FLAME_WIDTH_STEPS := [55.0, 70.0, 88.0, 110.0]
const FLAME_EVOLVED_NAME := "FIRESTORM - the flame wraps the whole screen arc"
## What the rifle becomes once the ladder is finished.
const RICOCHET_EVOLVED_NAME := "RICOCHET STORM - rounds chain across the horde"

## Bullet size is a comfort pick, so it caps at 2 and then stops appearing.
## Every other card keeps the normal 5.
const STACK_CAPS := {
	"bullet_size": 2,
	"dual_wield": 1,
}

## Cards that only make sense for SOME guns. The pool is filtered by the weapon
## in hand, so a flamethrower is never offered "+1 Bullet" and a shotgun is
## never offered a single-shot multishot it already has by design.
##
## Key = upgrade id, value = the weapon types it may be offered for.
## Weapon types: 0 rifle, 1 shotgun, 2 rocket, 3 flamethrower, 4 Desert Eagle.
## Cards that only work for a gun that FIRES PROJECTILES. The flamethrower
## (type 3) sprays a burning cone, so bullet cards make no sense in hand and
## are never offered while it is up.
const PROJECTILE_WEAPONS := [0, 1, 2, 4]

const WEAPON_RESTRICTED := {
	"bullet_size": [0, 1, 2, 4],   # bigger bullets: projectile guns only
	"multishot": [0],          # extra rifle bullets; shotguns already fan out
	"ricochet": [0],           # rifle-only: rounds bounce to a new target
	"pellet_spread": [1],      # shotgun-only: tighter cone
	"extra_pellet": [1],       # shotgun-only: more pellets
	"blast_radius": [2],       # rocket-only
	"cluster": [2],            # rocket-only
	"flame_reach": [3],        # flamethrower-only
	"flame_width": [3],        # flamethrower-only: the widening ladder
	"pistol_ricochet": [4],    # Desert Eagle only
	"dual_wield": [4],        # Desert Eagle only: the second gun
	"flame_duration": [3],     # flamethrower-only
}

## Card rarity. Every card carries one, and the roll weights them so a plain
## +Damage shows up far more often than a Legendary. The panel reads the rarity
## to colour the card, so the moment the three cards open you can see your luck.
const RARITY_COMMON := 0
const RARITY_RARE := 1
const RARITY_LEGENDARY := 2

const RARITY_NAMES := ["Common", "Rare", "Legendary"]
const RARITY_COLORS := [Color(0.78, 0.80, 0.74), Color(0.42, 0.78, 1.0), Color(1.0, 0.78, 0.24)]
## Weights per rarity. A Legendary is roughly one card in twenty.
const RARITY_WEIGHTS := [72.0, 22.0, 6.0]

## Which rarity each card sits at.
const RARITY_OF := {
	"damage": RARITY_COMMON, "fire_rate": RARITY_COMMON, "pierce": RARITY_COMMON,
	"bullet_size": RARITY_COMMON, "vitality": RARITY_COMMON, "speed": RARITY_COMMON,
	"crit": RARITY_RARE, "lifesteal": RARITY_RARE, "xp_gain": RARITY_RARE,
	"pickup": RARITY_RARE, "multishot": RARITY_RARE, "ricochet": RARITY_RARE,
	"extra_pellet": RARITY_RARE, "pellet_spread": RARITY_RARE, "blast_radius": RARITY_RARE,
	"flame_reach": RARITY_RARE, "flame_duration": RARITY_RARE, "pistol_ricochet": RARITY_RARE,
	"cluster": RARITY_LEGENDARY, "dual_wield": RARITY_LEGENDARY, "flame_width": RARITY_LEGENDARY,
}

const UPGRADE_POOL: Array[Dictionary] = [
	{"id": "damage", "label": "+35% Damage", "detail": "Everything you fire hits harder"},
	{"id": "fire_rate", "label": "+30% Fire Rate", "detail": "Shoot noticeably faster"},
	{"id": "pierce", "label": "+1 Pierce", "detail": "Bullets pass through one more enemy"},
	{"id": "multishot", "label": "+1 Bullet", "detail": "Rifle fires an extra shot"},
	{"id": "ricochet", "label": "Ricochet", "detail": "Rifle rounds bounce to more targets, softer each hop"},
	{"id": "bullet_size", "label": "+30% Bullet Size", "detail": "Bigger bullets, easier to land"},
	{"id": "crit", "label": "+15% Crit Chance", "detail": "Hits can double for 2x damage"},
	{"id": "vitality", "label": "+25 Max HP", "detail": "Raise health cap and heal 25"},
	{"id": "speed", "label": "+15% Move Speed", "detail": "Outrun the horde"},
	{"id": "lifesteal", "label": "+3 Lifesteal", "detail": "Every hit heals you 3 HP"},
	{"id": "xp_gain", "label": "+30% XP Gain", "detail": "Level up much faster"},
	{"id": "pickup", "label": "+60 Pickup Range", "detail": "Pull XP orbs in from further"},
	# Weapon-specific cards. These only appear while you hold that gun.
	{"id": "extra_pellet", "label": "+2 Pellets", "detail": "Shotgun throws two more pellets"},
	{"id": "pellet_spread", "label": "Tighter Choke", "detail": "Shotgun cone narrows, so more hits land"},
	{"id": "cluster", "label": "Cluster Bombs", "detail": "The rocket throws three bomblets when it goes off"},
	{"id": "blast_radius", "label": "Bigger Blast", "detail": "Rocket splash reaches further and bites harder"},
	{"id": "flame_reach", "label": "+25% Flame Reach", "detail": "The flamethrower throws further"},
	{"id": "pistol_ricochet", "label": "Ricochet Rounds", "detail": "Eagle rounds bounce on to the next target"},
	{"id": "dual_wield", "label": "Dual Wield", "detail": "A second Eagle: every trigger pull fires from both hands"},
	{"id": "flame_width", "label": "Wider Flame", "detail": "The flamethrower's cone opens up and burns more of the screen"},
	{"id": "flame_duration", "label": "Clinging Flame", "detail": "Burning sticks around longer"},
]


func get_damage(base: int, weapon_type: int = -1) -> int:
	var value := float(base) * _weapon_stat(weapon_type, "damage_mult", damage_mult)
	return maxi(int(round(value)), 1)


## Roll a crit. Returns the damage to apply and whether it crit.
func roll_damage(base: int, weapon_type: int = -1) -> Array:
	var value := get_damage(base, weapon_type)
	var chance := _weapon_stat(weapon_type, "crit_chance", crit_chance)
	var crit := chance > 0.0 and randf() < chance
	if crit:
		value = int(round(float(value) * crit_mult))
	return [value, crit]


func get_move_speed(base: float) -> float:
	return base * move_speed_mult


func get_fire_rate_multiplier(weapon_type: int = -1) -> float:
	return _weapon_stat(weapon_type, "fire_rate_mult", fire_rate_mult)


func get_bullet_scale(weapon_type: int = -1) -> float:
	return _weapon_stat(weapon_type, "bullet_size_mult", bullet_size_mult)


func get_xp_multiplier() -> float:
	return xp_mult


func get_pickup_bonus() -> float:
	return pickup_radius_bonus


## Per-gun reads the weapon needs. These are the numbers that used to be
## global, and that is exactly why a card taken with one gun showed up on
## another minutes later.
func get_pierce(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "pierce", pierce))


func get_multishot(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "multishot", multishot))


func get_extra_pellets(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "extra_pellets", extra_pellets))


func get_pellet_spread_mult(weapon_type: int) -> float:
	return _weapon_stat(weapon_type, "pellet_spread_mult", pellet_spread_mult)


func get_blast_radius_mult(weapon_type: int) -> float:
	return _weapon_stat(weapon_type, "blast_radius_mult", blast_radius_mult)


func get_flame_reach_mult(weapon_type: int) -> float:
	return _weapon_stat(weapon_type, "flame_reach_mult", flame_reach_mult)


func get_flame_duration_mult(weapon_type: int) -> float:
	return _weapon_stat(weapon_type, "flame_duration_mult", flame_duration_mult)


func get_lifesteal(weapon_type: int = -1) -> int:
	return int(_weapon_stat(weapon_type, "lifesteal", lifesteal))


## How many times this gun's rounds bounce after their first hit.
## How many bounces the rifle has, and what each hop is worth.
func ricochet_bounces(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "ricochet", 0))


func ricochet_damage_mult(weapon_type: int) -> float:
	return RICOCHET_DAMAGE_STEP if ricochet_bounces(weapon_type) > 0 else 1.0


## Cone width in degrees for the flamethrower, from its own ladder.
## 42 is the base jet; each pick opens it up.
## Bounces on Eagle rounds. Dual wield pays to both guns, so this stacks.
func pistol_ricochet_bounces(weapon_type: int) -> int:
	var picks := int(_weapon_stat(weapon_type, "pistol_ricochet", 0))
	return picks * PISTOL_RICOCHET_STEP


## Has this gun been given its second copy? Only the Eagle has one.
func get_dual_wield(weapon_type: int) -> bool:
	return int(_weapon_stat(weapon_type, "dual_wield", 0)) > 0


## How many bomblets the rocket throws. 0 = none.
const CLUSTER_PER_PICK := 3


func cluster_bomblets(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "cluster", 0)) * CLUSTER_PER_PICK


## How many times the rocket's blast has been upgraded (0-4, then evolves).
func blast_picks(weapon_type: int) -> int:
	return int(_weapon_stat(weapon_type, "blast_picks", 0))


func blast_is_evolved(weapon_type: int) -> bool:
	return blast_picks(weapon_type) > 4


func flame_cone_deg(weapon_type: int) -> float:
	var step: int = int(_weapon_stat(weapon_type, "flame_width_step", 0))
	if step <= 0:
		return 42.0
	return float(FLAME_WIDTH_STEPS[clampi(step - 1, 0, FLAME_WIDTH_STEPS.size() - 1)])


func flame_is_evolved(weapon_type: int) -> bool:
	return int(_weapon_stat(weapon_type, "flame_width_step", 0)) > FLAME_WIDTH_STEPS.size()


func ricochet_is_evolved(weapon_type: int) -> bool:
	return ricochet_bounces(weapon_type) >= int(RICOCHET_BOUNCES[RICOCHET_BOUNCES.size() - 1])


## Roll cards for the gun in hand.
##
## `weapon_type` is player_weapon.gd's Type: 0 rifle, 1 shotgun, 2 rocket,
## 3 flamethrower. Passing -1 offers only the weapon-neutral cards.
func roll_upgrade_choices(count: int = 3, weapon_type: int = -1) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for entry in UPGRADE_POOL:
		var id: String = entry["id"]
		# Drop anything already taken to its cap so cards keep meaning something.
		if stacks_of(id, weapon_type) >= max_stacks_for(id):
			continue
		# Only offer a card that fits the gun in hand.
		if WEAPON_RESTRICTED.has(id) and not (WEAPON_RESTRICTED[id] as Array).has(weapon_type):
			continue
		# Nothing about bullets belongs in a flamethrower's card pool.
		if weapon_type == 3 and id in ["bullet_size", "multishot", "pierce", "ricochet", "crit"]:
			continue
		pool.append(entry)
	# Weighted pick: pull one card at a time by rarity so a Legendary feels like
	# an event rather than another line in the list.
	var picked: Array[Dictionary] = []
	var pool_left := pool.duplicate()
	while picked.size() < count and not pool_left.is_empty():
		var total := 0.0
		for entry in pool_left:
			total += float(RARITY_WEIGHTS[rarity_of(String(entry["id"]))])
		var roll := randf() * total
		var chosen: int = pool_left.size() - 1
		for i in pool_left.size():
			roll -= float(RARITY_WEIGHTS[rarity_of(String(pool_left[i]["id"]))])
			if roll <= 0.0:
				chosen = i
				break
		picked.append(pool_left[chosen])
		pool_left.remove_at(chosen)
	return picked


## The rarity a card sits at.
func rarity_of(upgrade_id: String) -> int:
	return int(RARITY_OF.get(upgrade_id, RARITY_COMMON))


func max_stacks_for(upgrade_id: String) -> int:
	return int(STACK_CAPS.get(upgrade_id, MAX_STACKS))


func stacks_of(upgrade_id: String, weapon_type: int = -1) -> int:
	var key := "%s@%d" % [upgrade_id, weapon_type] if _is_gun_card(upgrade_id) else upgrade_id
	return int(taken.get(key, 0))


## Apply a card. `weapon_type` is the gun that was in hand when it was picked:
## gun cards only ever change that gun, body cards are the player's own.
func apply_upgrade(upgrade_id: String, health: Node, weapon_type: int = -1) -> void:
	# The cap belongs to the gun: each gun gets its own copy of each card.
	var gun_key := "%s@%d" % [upgrade_id, weapon_type] if _is_gun_card(upgrade_id) else upgrade_id
	taken[gun_key] = int(taken.get(gun_key, 0)) + 1

	var block := _block(weapon_type) if weapon_type >= 0 and _is_gun_card(upgrade_id) else {}

	match upgrade_id:
		"damage":
			block["damage_mult"] = float(block.get("damage_mult", 1.0)) + 0.35
		"fire_rate":
			# The rocket is the slow gun, so it earns more per pick than the rest.
			block["fire_rate_mult"] = float(block.get("fire_rate_mult", 1.0)) + (0.55 if weapon_type == 2 else 0.30)
		"pierce":
			block["pierce"] = int(block.get("pierce", 0)) + 1
		"multishot":
			block["multishot"] = int(block.get("multishot", 0)) + 1
		"ricochet":
			# One pick per step up the ladder, 2 -> 3 -> 5 -> 6 bounces.
			block["ricochet"] = int(RICOCHET_BOUNCES[
				clampi(int(block.get("ricochet", 0)), 0, RICOCHET_BOUNCES.size() - 1)
			])
		"bullet_size":
			block["bullet_size_mult"] = float(block.get("bullet_size_mult", 1.0)) + 0.30
		"crit":
			block["crit_chance"] = float(block.get("crit_chance", 0.0)) + 0.15
		"lifesteal":
			block["lifesteal"] = int(block.get("lifesteal", 0)) + 3
		"extra_pellet":
			block["extra_pellets"] = int(block.get("extra_pellets", 0)) + 2
		"pellet_spread":
			block["pellet_spread_mult"] = maxf(float(block.get("pellet_spread_mult", 1.0)) - 0.18, 0.45)
		"cluster":
			block["cluster"] = int(block.get("cluster", 0)) + 1
		"blast_radius":
			# 20%, 40%, 60%, 80% - a real ladder, not a nudge.
			block["blast_radius_mult"] = float(block.get("blast_radius_mult", 1.0)) + 0.20
			block["blast_picks"] = int(block.get("blast_picks", 0)) + 1
		"flame_reach":
			block["flame_reach_mult"] = float(block.get("flame_reach_mult", 1.0)) + 0.25
		"pistol_ricochet":
			block["pistol_ricochet"] = int(block.get("pistol_ricochet", 0)) + 1
		"dual_wield":
			# One pick, one second gun. It never stacks.
			block["dual_wield"] = 1
		"flame_width":
			# Step 5 is the evolution, so it is allowed to pass the last entry.
			block["flame_width_step"] = int(block.get("flame_width_step", 0)) + 1
		"flame_duration":
			block["flame_duration_mult"] = float(block.get("flame_duration_mult", 1.0)) + 0.30
		"vitality":
			health.max_health += 25
			health.heal(25)
		"speed":
			move_speed_mult += 0.15
		"xp_gain":
			xp_mult += 0.30
		"pickup":
			pickup_radius_bonus += 60.0
	stats_changed.emit()


## Cards that belong to the gun in hand rather than to the player's body.
const GUN_CARDS := [
	"damage", "fire_rate", "pierce", "multishot", "ricochet", "bullet_size", "crit",
	"lifesteal", "extra_pellet", "pellet_spread", "blast_radius",
	"flame_reach", "flame_duration", "flame_width",
	"pistol_ricochet", "dual_wield", "cluster",
]


func _is_gun_card(upgrade_id: String) -> bool:
	return GUN_CARDS.has(upgrade_id)
