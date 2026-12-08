extends Node

signal weapon_changed(weapon_name: String)

enum Type { RIFLE, SHOTGUN, ROCKET, FLAMETHROWER, PISTOL, SMG, SNIPER, REVOLVER, GRENADE }

const SpriteFactory = preload("res://scripts/sprite_factory.gd")
const WeaponLevels = preload("res://scripts/weapon_levels.gd")
const SHELL_CASING_SCRIPT = preload("res://scripts/shell_casing.gd")

const WEAPON_NAMES := {
	Type.RIFLE: "Assault Rifle",
	Type.SHOTGUN: "Shotgun",
	Type.ROCKET: "Rocket Launcher",
	Type.FLAMETHROWER: "Flamethrower",
	Type.PISTOL: "50-Cal Desert Eagle",
	Type.SMG: "Compact SMG",
	Type.SNIPER: "Bolt Sniper",
	Type.REVOLVER: "Heavy Revolver",
	Type.GRENADE: "Grenade Launcher",
}

## What each gun BECOMES at Lv5. Shown on the level-up so the change is not a
## mystery: the player is told the gun has turned into something else.
const MAXED_NAMES := {
	Type.RIFLE: "OVERDRIVE - triple piercing lance",
	Type.SHOTGUN: "BREACH - slug plus full cloud",
	Type.ROCKET: "BARRAGE - twin rockets",
	Type.FLAMETHROWER: "FIRESTORM - wide spray",
	Type.PISTOL: "AKIMBO STORM - both eagles, every bounce",
	Type.SMG: "HAILSTORM - twin SMGs, no reload",
	Type.SNIPER: "RAILPIERCE - a round that never stops",
	Type.REVOLVER: "SIXTH SENSE - six chambers, all ricochets",
	Type.GRENADE: "CLUSTER RAIN - a carpet of bomblets",
}

const FIRE_RATES := {
	Type.RIFLE: 0.15,
	Type.SHOTGUN: 0.55,
	Type.ROCKET: 0.78,
	Type.FLAMETHROWER: 0.08,
	# A .50 cal hand cannon: one heavy deliberate round, slower than the rifle.
	# It hits far harder than anything else that size, so it earns the wait.
	Type.PISTOL: 0.32,
	# The SMG is the volume gun: fastest trigger in the game, weakest round.
	Type.SMG: 0.065,
	# The sniper is the opposite: one deliberate shot, a long wait, a big hole.
	Type.SNIPER: 1.15,
	Type.REVOLVER: 0.42,
	Type.GRENADE: 0.95,
}

## Damage in tens, so hits read as meaningful numbers instead of 1s.
const BASE_DAMAGE := {
	Type.RIFLE: 10,
	Type.SHOTGUN: 20,
	Type.ROCKET: 55,
	Type.FLAMETHROWER: 10,
	# The Eagle fires slowly, so each round has to be worth the wait. 26 keeps
	# its damage per second where it was before the trigger was slowed (26/0.32
	# = 81, the same as the old 6/0.075), so the slower gun is not a weaker gun.
	Type.PISTOL: 26,
	Type.SMG: 5,
	# One sniper round is worth a whole rifle burst.
	Type.SNIPER: 70,
	Type.REVOLVER: 34,
	Type.GRENADE: 48,
}

## How far each weapon reaches, in pixels. -1 means unlimited.
const WEAPON_RANGE := {
	Type.RIFLE: 520.0,
	Type.SHOTGUN: 360.0,
	Type.ROCKET: 620.0,
	Type.FLAMETHROWER: 110.0,
	Type.PISTOL: 480.0,
	Type.SMG: 380.0,
	# The sniper sees further than anything else on the board.
	Type.SNIPER: 1400.0,
	Type.REVOLVER: 460.0,
	Type.GRENADE: 560.0,
}

## .50 Cal rounds are fat before Bullet Size touches them.
const EAGLE_ROUND_SCALE := 1.45

## The Eagle's fan, in degrees, between its shots.
const PISTOL_FAN_STEP_DEG := 2.2

## Muzzle flash colour per weapon. Matches the flame/bullet colour of each gun.
const WEAPON_FLASH_TINT := {
	Type.RIFLE: Color(1.0, 0.92, 0.62),
	Type.SHOTGUN: Color(1.0, 0.72, 0.35),
	Type.ROCKET: Color(1.0, 0.45, 0.22),
	Type.FLAMETHROWER: Color(1.0, 0.52, 0.15),
	Type.PISTOL: Color(1.0, 0.88, 0.55),
	Type.SMG: Color(0.85, 0.92, 1.0),
	Type.SNIPER: Color(0.72, 0.88, 1.0),
	Type.REVOLVER: Color(1.0, 0.80, 0.42),
	Type.GRENADE: Color(1.0, 0.55, 0.25),
}

@export var bullet_scene: PackedScene
@export var rocket_scene: PackedScene
@export var flame_jet_scene: PackedScene
@export var grenade_scene: PackedScene

var current_type: Type = Type.RIFLE
## Kept for the muzzle-flash scale: it now tracks the CURRENT weapon's level,
## so the gun in hand visibly grows as it levels.
var weapon_tier: int = 1
## Per-weapon levels and XP. Each gun grows on its own.
var levels: Node = WeaponLevels.new()
## Every weapon picked up this run, in pickup order. The rifle is always first.
var owned: Array = [Type.RIFLE]
var _flame_jet: Node2D
var _weapon_sprite: Sprite2D
var _muzzle: Marker2D
var _pivot: Node2D
## The pivot's angle, readable from outside. Player.gd aims with it, so it is
## exposed as a property rather than reached through the node.
var rotation: float:
	get:
		return _pivot.global_rotation if _pivot != null else 0.0
var _player: CharacterBody2D
var _stats: Node
## Which hand the Desert Eagle fires from next (1 = right, -1 = left).
var _pistol_hand: int = 1
## 0 = cold barrel, 1 = trigger held far too long. Drives the recoil shake.
var _eagle_heat: float = 0.0
## Seconds until the loaded gun fires. The last shot visibly resets the trigger
## to the gun's full cycle, so a rate card and a rate level both READ as faster.
var _cooldown: float = 0.0


func setup(
	player: CharacterBody2D,
	weapon_sprite: Sprite2D,
	muzzle: Marker2D,
	pivot: Node2D,
	stats: Node
) -> void:
	_player = player
	_weapon_sprite = weapon_sprite
	_muzzle = muzzle
	_pivot = pivot
	_stats = stats
	# Start the run with the gun chosen in the loadout, not always the rifle.
	var start := Type.RIFLE
	var cache := get_node_or_null("/root/SupplyCache")
	if cache != null and cache.has_method("starting_weapon"):
		start = int(cache.starting_weapon()) as Type
	current_type = start
	owned = [start]
	levels.register(start)
	_apply_visual(start)


func update_weapon(delta: float, fire_pressed: bool) -> void:
	_refresh_weapon_facing()
	_cooldown = maxf(_cooldown - delta, 0.0)

	if current_type == Type.FLAMETHROWER:
		_update_flamethrower(delta, fire_pressed)
		return

	if not fire_pressed or _cooldown > 0.0:
		return

	# The full cycle, not the remainder: holding the trigger never spends part of
	# the gap, so the gun fires exactly at FIRE_RATES with every bonus applied.
	_cooldown = _current_cooldown()

	# Level 5 is where a gun stops being being a better version of itself and starts
	# being a different gun. Each branch below fires differently, not harder.
	var maxed: bool = weapon_tier >= WeaponLevels.MAX_LEVEL
	match current_type:
		Type.RIFLE:
			if maxed:
				_fire_rifle_overdrive()
			else:
				_fire_rifle()
		Type.SHOTGUN:
			if maxed:
				_fire_shotgun_breach()
			else:
				_fire_shotgun()
		Type.ROCKET:
			if maxed:
				_fire_rocket_barrage()
			else:
				_fire_rocket()
		Type.PISTOL:
			if maxed:
				_fire_pistol_akimbo()
			else:
				_fire_pistol()
		Type.SMG:
			_fire_smg(maxed)
		Type.SNIPER:
			_fire_sniper(maxed)
		Type.REVOLVER:
			_fire_revolver(maxed)
		Type.GRENADE:
			if maxed:
				_fire_grenade_cluster()
			else:
				_fire_grenade()
	_fire_fx()


## COMPACT SMG. The fastest trigger in the game and the weakest round in it.
## Fires a tight pair instead of one shot, so it feels like a stream, not a tap.
## At Lv5 it stops needing to settle: three rounds per pull, dead straight.
func _fire_smg(maxed: bool) -> void:
	var rounds: int = 3 if maxed else 2
	var fan := 0.0 if maxed else deg_to_rad(3.5)
	for i in rounds:
		var angle := 0.0
		if rounds > 1:
			angle = -fan + (fan * 2.0) * float(i) / float(rounds - 1)
		var smg_roll := _roll_damage(Type.SMG)
		_fire_bullet(angle, 900.0, int(smg_roll[0]), WEAPON_RANGE[Type.SMG],
			_stat_pierce(), _stat_bullet_scale(), bool(smg_roll[1]))


## BOLT SNIPER. One shot, a long wait, and a round that goes through the whole
## line. At Lv5 the bolt never stops: the round keeps going until it leaves the map.
func _fire_sniper(maxed: bool) -> void:
	# The sniper round is the fastest and the biggest thing the game fires.
	var sn_roll := _roll_damage(Type.SNIPER)
	_fire_bullet(0.0, 1900.0, int(sn_roll[0]), WEAPON_RANGE[Type.SNIPER],
		_stat_pierce() + 4, _stat_bullet_scale() * 1.7, bool(sn_roll[1]))
	if maxed:
		# A second round a hair off the same line, for the ones behind.
		var sn2 := _roll_damage(Type.SNIPER)
		_fire_bullet(deg_to_rad(0.6), 1900.0, int(sn2[0]), WEAPON_RANGE[Type.SNIPER],
			_stat_pierce() + 4, _stat_bullet_scale() * 1.7, bool(sn2[1]))


## HEAVY REVOLVER. Six chambers. Every round bounces, so a shot into a crowd
## keeps working after the first body. At Lv5 the fan opens to three.
func _fire_revolver(maxed: bool) -> void:
	var rounds: int = 3 if maxed else 1
	var fan := deg_to_rad(9.0) if maxed else 0.0
	for i in rounds:
		var angle := 0.0
		if rounds > 1:
			angle = -fan + (fan * 2.0) * float(i) / float(rounds - 1)
		var rv_roll := _roll_damage(Type.REVOLVER)
		_fire_bullet(angle, 780.0, int(rv_roll[0]), WEAPON_RANGE[Type.REVOLVER],
			_stat_pierce(), _stat_bullet_scale() * 1.3, bool(rv_roll[1]))


## 50-CAL DESERT EAGLE.
## Low damage, fast hands. The ladder is what makes it a Desert Eagle: every
## step is paid to BOTH guns at a slightly lower rate, so by the time you have
## dual wield you are firing two ladders at once.
func _fire_pistol() -> void:
	var shots: int = 1 + _stat_multishot()
	# One round per Eagle you own. The second gun is a card, not a level.
	var hands: int = 2 if _has_dual_wield() else 1
	var rounds: int = shots * hands
	var spread := deg_to_rad(PISTOL_FAN_STEP_DEG * float(rounds - 1) * 0.5)
	var step := 0.0 if rounds <= 1 else (spread * 2.0) / float(rounds - 1)
	for i in rounds:
		var angle := 0.0
		if rounds > 1:
			angle = -spread + step * float(i)
		# Alternating hands, always: each shot comes out of the other gun.
		_pistol_hand = -_pistol_hand
		var rolled := _roll_damage(Type.PISTOL)
		_fire_bullet(
			angle,
			700.0,
			int(rolled[0]),
			WEAPON_RANGE[Type.PISTOL],
			_stat_pierce(),
			_stat_bullet_scale(),
			bool(rolled[1])
		)
	# One casing per round fired, thrown from the gun that fired it.
	_eject_casing()
	# The .50 Cal hits back. Held down, the recoil stacks into real screen shake,
	# which is the price of the biggest handgun in the game. Two guns kick harder.
	_eagle_kick()
	if hands > 1:
		_eagle_kick()


func _process(delta: float) -> void:
	# Recoil bleeds away when you stop firing. That is what makes it a rhythm:
	# fire, let it settle, fire.
	if _eagle_heat > 0.0:
		_eagle_heat = maxf(_eagle_heat - delta * 1.8, 0.0)


## Recoil. Holding the trigger too long makes the screen swim.
func _eagle_kick() -> void:
	_eagle_heat = minf(_eagle_heat + 0.16, 1.0)
	var kick := lerpf(1.6, 6.5, _eagle_heat)
	FXManager.screen_shake(kick, 0.09)
	FXManager.play_sound(&"gunshot", -1.0, 0.62)


## Lv5 - AKIMBO STORM. Both eagles empty at once and every round bounces.
func _fire_pistol_akimbo() -> void:
	for hand in [-1, 1]:
		var rolled := _roll_damage(Type.PISTOL)
		_fire_bullet(
			float(hand) * 0.04,
			760.0,
			int(rolled[0]),
			WEAPON_RANGE[Type.PISTOL],
			_stat_pierce(),
			_stat_bullet_scale(),
			bool(rolled[1])
		)
	_eject_casing()
	FXManager.screen_shake(1.2, 0.05)


## Has the Eagle been given its second gun yet?
func _has_dual_wield() -> bool:
	if _stats == null or not _stats.has_method("get_dual_wield"):
		return false
	return _stats.get_dual_wield(Type.PISTOL)


## Pick a weapon up: add it to the loadout (never replaces anything) and
## switch to it.
## SURVIVAL RULE: you carry ONE weapon. Picking a different one replaces the
## one in your hands rather than adding to a loadout, and the gun you put down
## keeps the level it had earned, so swapping back is not a punishment.
func equip(weapon_type: Type) -> void:
	var gm := get_node_or_null("/root/GameMode")
	if gm != null and gm.is_survival():
		owned = [weapon_type]
		levels.register(weapon_type)
		_switch_to(weapon_type)
		return
	if not owned.has(weapon_type):
		owned.append(weapon_type)
	levels.register(weapon_type)
	_switch_to(weapon_type)


## Switch to a weapon already in the loadout.
func _switch_to(weapon_type: Type) -> void:
	if current_type == Type.FLAMETHROWER and weapon_type != Type.FLAMETHROWER:
		_stop_flame()
	current_type = weapon_type
	weapon_tier = levels.get_level(weapon_type)
	_cooldown = 0.2
	_apply_visual(weapon_type)
	weapon_changed.emit(WEAPON_NAMES[weapon_type])


## Cycle to the next owned weapon, for the quick-swap button.
func next_weapon() -> void:
	if owned.size() <= 1:
		return
	var index := owned.find(current_type)
	_switch_to(owned[(index + 1) % owned.size()])


func select_index(index: int) -> void:
	if index < 0 or index >= owned.size():
		return
	_switch_to(owned[index])


func owns(weapon_type: Type) -> bool:
	return owned.has(weapon_type)


func get_weapon_name() -> String:
	var base: String = WEAPON_NAMES[current_type]
	# Always show how many rounds leave the barrel per trigger. This is the one
	# number that proves "+1 Bullet" landed, and it is on screen permanently.
	if current_type == Type.RIFLE or current_type == Type.SHOTGUN:
		var per_trigger: int = _rounds_per_trigger()
		base = "%s  [x%d]" % [base, per_trigger]
	elif current_type == Type.PISTOL:
		# The Eagle's own count: two hands once the second gun is in hand.
		base = "%s  [x%d]" % [base, (1 + _stat_multishot()) * (2 if _has_dual_wield() else 1)]
	return base


## How many projectiles one trigger pull of the held gun produces.
func _rounds_per_trigger() -> int:
	match current_type:
		Type.RIFLE:
			return 1 + _stat_multishot()
		Type.SHOTGUN:
			var pellets: int = 9
			if _stats != null:
				pellets += _stats.get_extra_pellets(Type.SHOTGUN)
			if weapon_tier >= WeaponLevels.MAX_LEVEL:
				pellets += 1
			return pellets
		_:
			return 1


## Short, loud confirmation that a card actually did something, shown on the
## HUD. A card the player cannot SEE is a card they will say did not work.
func announce_upgrade(upgrade_id: String) -> void:
	var text := ""
	match upgrade_id:
		"multishot":
			text = "+%d SHOT  (now %d per trigger)" % [1, 1 + _stat_multishot()]
		"ricochet":
			if _stats.ricochet_is_evolved(Type.RIFLE):
				text = "RICOCHET STORM  (%d bounces)" % _stats.ricochet_bounces(Type.RIFLE)
			else:
				text = "RICOCHET %d BOUNCES" % _stats.ricochet_bounces(Type.RIFLE)
		"fire_rate":
			text = "RATE +30%%  (%.2fs between shots)" % _current_cooldown()
		"damage":
			text = "DAMAGE +35%"
		"pierce":
			text = "PIERCE %d" % _stat_pierce()
		"bullet_size":
			text = "BIGGER ROUNDS"
		"crit":
			text = "CRIT CHANCE"
		"vitality":
			text = "MAX HP +25"
		"speed":
			text = "MOVE SPEED +20%"
		"lifesteal":
			text = "LIFESTEAL"
		"xp_gain":
			text = "XP +30%"
		"pickup":
			text = "PICKUP RANGE +60"
		"extra_pellet":
			text = "SHOTGUN +2 PELLETS"
		"pellet_spread":
			text = "SHOTGUN TIGHTER CHOKE"
		"cluster":
			text = "CLUSTER BOMBS x%d" % _stats.cluster_bomblets(Type.ROCKET)
		"blast_radius":
			text = "ROCKET BLAST +25%"
		"dual_wield":
			text = "DUAL WIELD - a second Eagle, every step now pays both"
		"pistol_ricochet":
			text = "RICOCHET %d  (both Eagles)" % _stats.pistol_ricochet_bounces(Type.PISTOL)
		"flame_width":
			text = "CONE %.0f DEG" % _stats.flame_cone_deg(Type.FLAMETHROWER)
		"flame_reach":
			text = "FLAME REACH +25%"
		"flame_duration":
			text = "FLAME CLINGS LONGER"
	if text == "":
		return
	FXManager.spawn_floating_text(
		_player.global_position + Vector2(0.0, -84.0),
		text,
		Color(0.65, 1.0, 0.75)
	)
	# And re-emit so the HUD line rebuilds with the new numbers on it.
	weapon_changed.emit(WEAPON_NAMES[current_type])


## Seconds between shots for the gun in hand, with every bonus applied.
## The HUD's ammo readout. There is no magazine: the gun fires as long as the
## trigger is held, so there is nothing to count down.
func ammo_text() -> String:
	return ""


func _current_cooldown() -> float:
	var rate: float = FIRE_RATES[current_type] / levels.rate_multiplier(current_type)
	if _stats != null:
		rate /= _stats.get_fire_rate_multiplier(current_type)
	return rate


func _get_damage(weapon_type: Type) -> int:
	var base: int = BASE_DAMAGE[weapon_type]
	# The gun's own levels first, then whatever global damage cards were taken.
	var scaled: float = float(base) * levels.damage_multiplier(weapon_type)
	if _stats != null:
		return _stats.get_damage(int(round(scaled)), weapon_type)
	return maxi(int(round(scaled)), 1)


## Damage plus whether it crit, for one shot.
func _roll_damage(weapon_type: Type) -> Array:
	var base: int = BASE_DAMAGE[weapon_type]
	var scaled: float = float(base) * levels.damage_multiplier(weapon_type)
	if _stats != null:
		return _stats.roll_damage(int(round(scaled)), weapon_type)
	return [int(round(scaled)), false]


func _stat_pierce() -> int:
	var from_gun: int = levels.pierce_bonus(current_type)
	var from_cards: int = _stats.get_pierce(current_type) if _stats != null else 0
	return from_gun + from_cards


func _stat_bullet_scale() -> float:
	var base: float = _stats.get_bullet_scale(current_type) if _stats != null else 1.0
	# A .50 round is a .50 round before any card is picked.
	if current_type == Type.PISTOL:
		base *= EAGLE_ROUND_SCALE
	return base


func _stat_multishot() -> int:
	return _stats.get_multishot(current_type) if _stats != null else 0


## Extra rounds fan out gradually from the aim line: wide enough that each one
## reads as its own bullet, tight enough that all of them still land on what you
## are aiming at. One bullet is dead straight; every extra one adds a little.
const RIFLE_FAN_STEP_DEG := 3.4

func _fire_rifle() -> void:
	var shots := 1 + _stat_multishot()
	# Total half-width of the fan. 1 shot = 0 (straight). 2 shots = +-3.4 deg.
	# 3 shots = +-6.8 deg. Nothing ever opens wider than that.
	var spread := deg_to_rad(RIFLE_FAN_STEP_DEG * float(shots - 1) * 0.5)
	var step := 0.0 if shots <= 1 else (spread * 2.0) / float(shots - 1)
	for i in shots:
		var angle := 0.0
		if shots > 1:
			angle = -spread + step * float(i)
		var rolled := _roll_damage(Type.RIFLE)
		_fire_bullet(
			angle,
			600.0,
			int(rolled[0]),
			WEAPON_RANGE[Type.RIFLE],
			_stat_pierce(),
			_stat_bullet_scale(),
			bool(rolled[1])
		)


## RIFLE Lv5 - OVERDRIVE.
## Stops firing a line of single rounds and becomes a sustained pierce lance:
## a narrow triple stream at a much faster rate, every round punching through.
## Same trigger discipline, completely different feel.
func _fire_rifle_overdrive() -> void:
	for lane in [-1, 0, 1]:
		var rolled := _roll_damage(Type.RIFLE)
		_fire_bullet(
			float(lane) * 0.05,
			780.0,
			int(rolled[0]),
			WEAPON_RANGE[Type.RIFLE] * 1.25,
			_stat_pierce() + 3,
			_stat_bullet_scale() * 1.15,
			bool(rolled[1])
		)
	FXManager.spawn_burst(_muzzle.global_position, "hit_spark", 0.7)
	FXManager.screen_shake(1.6, 0.06)


## SHOTGUN Lv5 - BREACH.
## Fires both barrels: one tight slug straight down the middle that punches
## through, then the usual wide cloud behind it. Up close it deletes things.
func _fire_shotgun_breach() -> void:
	# The slug: one heavy, piercing round on the exact aim line.
	var slug := _roll_damage(Type.SHOTGUN)
	_fire_bullet(
		0.0,
		700.0,
		int(round(float(slug[0]) * 3.0)),
		WEAPON_RANGE[Type.SHOTGUN] * 1.4,
		_stat_pierce() + 4,
		_stat_bullet_scale() * 1.6,
		bool(slug[1])
	)
	# Then the normal cloud, unchanged, so it still feels like a shotgun.
	_fire_shotgun()
	FXManager.spawn_burst(_muzzle.global_position, "blood", 0.9)
	FXManager.screen_shake(5.0, 0.16)


## ROCKET Lv5 - BARRAGE.
## Two rockets per trigger, splayed apart so they cover a front instead of a
## point. Everything between them gets caught in one of the two blasts.
func _fire_rocket_barrage() -> void:
	_fire_one_rocket(-0.13)
	_fire_one_rocket(0.13)
	FXManager.screen_shake(7.5, 0.2)


func _fire_shotgun() -> void:
	# Nine pellets spread evenly across the cone, with a little jitter so the
	# pattern isn't a perfect fan every shot. Tight enough to actually connect.
	# The choke card narrows the cone; the pellet card adds shots to it.
	var spread: float = 0.30
	var pellets: int = 9
	if _stats != null:
		spread *= _stats.get_pellet_spread_mult(Type.SHOTGUN)
		pellets += _stats.get_extra_pellets(Type.SHOTGUN)
	var step := (spread * 2.0) / float(pellets - 1)
	for i in pellets:
		var angle := _pivot.global_rotation + (-spread + step * float(i))
		angle += randf_range(-0.03, 0.03)
		var rolled := _roll_damage(Type.SHOTGUN)
		_fire_bullet(
			angle,
			560.0,
			int(rolled[0]),
			WEAPON_RANGE[Type.SHOTGUN],
			_stat_pierce(),
			_stat_bullet_scale(),
			bool(rolled[1]),
			true
		)
	FXManager.play_sound(&"gunshot", -6.0, 0.72)
	FXManager.play_sound(&"gunshot", -8.0, 0.9)
	FXManager.screen_shake(3.2, 0.12)


## GRENADE LAUNCHER. It lobs: the round leaves fast, drags, and drops on the
## fuse. Same trigger as the rocket, a completely different throw.
func _fire_grenade() -> void:
	_throw_one_grenade(0.0)
	FXManager.play_sound(&"gunshot", -4.0, 0.62)
	FXManager.screen_shake(3.0, 0.10)


## Lv5 CLUSTER RAIN: a short burst of lobbed grenades, each breaking into
## bomblets. It stops being one heavy throw and becomes a carpet.
func _fire_grenade_cluster() -> void:
	for i in 3:
		_throw_one_grenade(deg_to_rad(-5.0 + 5.0 * float(i)))
	FXManager.play_sound(&"gunshot", -4.0, 0.62)
	FXManager.screen_shake(3.4, 0.12)


func _throw_one_grenade(angle_offset: float) -> void:
	if grenade_scene == null:
		return
	var grenade := grenade_scene.instantiate() as Node2D
	grenade.global_position = _muzzle.global_position
	grenade.global_rotation = _pivot.global_rotation + angle_offset
	if grenade.has_method("set_damage"):
		grenade.set_damage(_get_damage(Type.GRENADE))
	if _stats != null and "explosion_radius" in grenade:
		grenade.explosion_radius *= _stats.get_blast_radius_mult(Type.GRENADE)
	if _stats != null and "cluster_count" in grenade:
		grenade.cluster_count = _stats.cluster_bomblets(Type.GRENADE)
	_add_projectile(grenade)


func _fire_rocket() -> void:
	_fire_one_rocket(0.0)
	FXManager.play_sound(&"gunshot", -2.0, 0.55)
	FXManager.screen_shake(4.0, 0.14)


## One rocket, aimed `angle_offset` off the barrel. Split out so the Lv5
## barrage can fire two of them without duplicating the setup.
func _fire_one_rocket(angle_offset: float) -> void:
	if rocket_scene == null:
		return
	var rocket := rocket_scene.instantiate() as Node2D
	rocket.global_position = _muzzle.global_position
	rocket.global_rotation = _pivot.global_rotation + angle_offset
	if rocket.has_method("set_damage"):
		rocket.set_damage(_get_damage(Type.ROCKET))
	if _stats != null and "explosion_radius" in rocket:
		rocket.explosion_radius *= _stats.get_blast_radius_mult(Type.ROCKET)
	if _stats != null and "cluster_count" in rocket:
		rocket.cluster_count = _stats.cluster_bomblets(Type.ROCKET)
	# Bullet Size used to do nothing here. On a rocket it makes the rocket
	# itself bigger, and it carries a wider blast with it.
	var rocket_scale: float = _stat_bullet_scale()
	if rocket_scale > 1.0:
		rocket.scale = Vector2.ONE * rocket_scale
		if "explosion_radius" in rocket:
			rocket.explosion_radius *= rocket_scale
	_add_projectile(rocket)


func _fire_bullet(
	angle_offset: float,
	speed: float,
	damage: int,
	range_px: float,
	pierce: int = 0,
	bullet_scale: float = 1.0,
	is_crit: bool = false,
	absolute_angle: bool = false,
	lane_offset: float = 0.0
) -> void:
	if bullet_scene == null:
		return
	var bullet := bullet_scene.instantiate() as Node2D
	# Direction first, and explicitly: Bullet._ready() runs on tree entry, before
	# global_rotation resolves against the new parent, so deriving the heading
	# from the transform skewed the shotgun's off-axis pellets.
	# `angle_offset` is already an absolute heading for the shotgun, but a
	# relative offset for every other weapon.
	var heading := angle_offset if absolute_angle else _pivot.global_rotation + angle_offset
	bullet.direction = Vector2.RIGHT.rotated(heading)
	_add_projectile(bullet)
	# Sideways shift, perpendicular to the shot, for parallel bullet lanes.
	var lane_dir := Vector2.RIGHT.rotated(heading + PI * 0.5)
	bullet.global_position = _muzzle.global_position + lane_dir * lane_offset
	bullet.global_rotation = heading
	if bullet.has_method("configure"):
		bullet.configure(speed, damage, range_px, pierce, bullet_scale)
		if "is_crit" in bullet:
			bullet.is_crit = is_crit
		# Ricochet is a rifle card: the round carries its bounce budget with it.
		if "ricochet_left" in bullet and _stats != null:
			# Each gun's own bounce ladder. The Eagle's is separate from the rifle's.
			var bounces: int = 0
			if current_type == Type.RIFLE:
				bounces = _stats.ricochet_bounces(Type.RIFLE)
			elif current_type == Type.PISTOL:
				bounces = _stats.pistol_ricochet_bounces(Type.PISTOL)
			bullet.ricochet_left = bounces
			bullet.ricochet_damage_mult = _stats.RICOCHET_DAMAGE_STEP if bounces > 0 else 1.0


func _update_flamethrower(_delta: float, fire_pressed: bool) -> void:
	if not fire_pressed:
		_stop_flame()
		return

	# Lv5 the flamethrower becomes a WIDE spray: the cone opens up so it hoses
	# down a whole arc instead of a thin jet. It reads instantly on screen.
	var maxed: bool = weapon_tier >= WeaponLevels.MAX_LEVEL
	if _flame_jet == null and flame_jet_scene != null:
		_flame_jet = flame_jet_scene.instantiate()
		if _flame_jet.has_method("set_tier"):
			_flame_jet.set_tier(weapon_tier)
		# The ladder opens the cone; the Lv5 evolution opens it all the way.
		if _stats != null and "cone_deg" in _flame_jet:
			_flame_jet.cone_deg = _stats.flame_cone_deg(Type.FLAMETHROWER)
		if maxed and "cone_deg" in _flame_jet:
			_flame_jet.cone_deg *= 1.9
		_add_projectile(_flame_jet)
		_fire_fx()

	if _flame_jet != null and is_instance_valid(_flame_jet):
		_flame_jet.global_position = _muzzle.global_position
		_flame_jet.global_rotation = _pivot.global_rotation
		if _flame_jet.has_method("set_damage"):
			_flame_jet.set_damage(_get_damage(Type.FLAMETHROWER))
		# Multiply the BASE range, never the live one, or it compounds every frame.
		var base_range: float = WEAPON_RANGE[Type.FLAMETHROWER]
		var reach: float = _stats.get_flame_reach_mult(Type.FLAMETHROWER) if _stats != null else 1.0
		if maxed:
			reach *= 1.35
		if "flame_range" in _flame_jet:
			_flame_jet.flame_range = base_range * reach
		if "visual_range" in _flame_jet:
			_flame_jet.visual_range = base_range * reach * 1.4


func _stop_flame() -> void:
	if _flame_jet != null and is_instance_valid(_flame_jet):
		_flame_jet.queue_free()
	_flame_jet = null


func _add_projectile(node: Node2D) -> void:
	var bullets := _player.get_parent().get_node_or_null("Bullets")
	if bullets:
		bullets.add_child(node)
	else:
		_player.get_tree().current_scene.add_child(node)


## Eject a spent casing sideways from the gun. The flamethrower and rocket
## launcher don't throw casings.
func _eject_casing() -> void:
	if current_type == Type.FLAMETHROWER or current_type == Type.ROCKET or current_type == Type.GRENADE:
		return
	var casing := Node2D.new()
	casing.set_script(SHELL_CASING_SCRIPT)
	var aim: float = _pivot.global_rotation
	# Eject roughly perpendicular to the barrel, biased backwards.
	var side := 1.0 if randf() < 0.5 else -1.0
	var eject_dir := Vector2.RIGHT.rotated(aim + side * randf_range(1.1, 1.7))
	if casing.has_method("configure"):
		casing.configure(eject_dir, randf_range(90.0, 150.0))
	var parent := _player.get_parent().get_node_or_null("Bullets")
	if parent == null:
		parent = _player.get_tree().current_scene
	parent.add_child(casing)
	casing.global_position = _muzzle.global_position


## Kill credit goes to the gun that made it, so each weapon grows on its own.
func credit_kill(xp_amount: int) -> void:
	if levels.add_kill_xp(current_type, xp_amount):
		weapon_tier = levels.get_level(current_type)
		_apply_visual(current_type)
		_on_level_visual(current_type, weapon_tier)
		weapon_changed.emit(WEAPON_NAMES[current_type])


## A gun levelling should be SEEN: flash, shake and a flashier muzzle from here
## on, not just a quieter number somewhere in the HUD.
func _on_level_visual(weapon_type: Type, new_level: int) -> void:
	FXManager.spawn_burst(_player.global_position, "magic_arcane", 1.0 + float(new_level) * 0.15)
	FXManager.screen_shake(2.0 + float(new_level) * 0.4, 0.18)
	FXManager.play_sound(&"xp_pickup", 0.0, 1.1)
	FXManager.spawn_damage_number(
		_player.global_position + Vector2(0.0, -46.0),
		new_level,
		true
	)
	if new_level >= WeaponLevels.MAX_LEVEL:
		# A maxed gun is a different gun. Announce it like one.
		FXManager.spawn_burst(_player.global_position, "obliterate", 1.2)
		FXManager.spawn_burst(_player.global_position, "ringswirl", 1.3)
		FXManager.screen_shake(8.0, 0.35)
		FXManager.play_sound(&"enemy_death", -6.0, 0.9)
		FXManager.spawn_floating_text(
			_player.global_position + Vector2(0.0, -70.0),
			"%s  %s" % [WEAPON_NAMES[weapon_type], MAXED_NAMES[weapon_type]],
			Color(1.0, 0.85, 0.35)
		)


func _fire_fx() -> void:
	_eject_casing()
	FXManager.spawn_muzzle_flash(
		_muzzle.global_position,
		_pivot.global_rotation,
		WEAPON_FLASH_TINT[current_type],
		weapon_tier,
		_gun_name()
	)
	if current_type != Type.SHOTGUN:
		FXManager.play_sound(&"gunshot", -12.0, randf_range(0.97, 1.03))
		FXManager.screen_shake(1.2, 0.07)


## The gun is placed once per weapon, never per frame. The pivot's rotation does
## all the aiming, so the drawing only has to be laid down correctly once.
## `_drawn_gun` remembers which gun is on the sprite so a switch re-places it.
var _drawn_gun: String = ""
var _drawn_left: bool = false


## True when the barrel is in the left half of the circle, i.e. past straight
## up or straight down. That is the moment the drawing flips on its long axis.
func _aim_left() -> bool:
	if _pivot == null:
		return false
	return absf(wrapf(_pivot.global_rotation, -PI, PI)) > PI * 0.5


## Re-place the gun when the gun changes OR when the aim crosses to the other
## half of the circle. The flip on the long axis has to happen the moment the
## barrel goes past straight up or straight down, not on the next weapon switch.
func _refresh_weapon_facing() -> void:
	if _weapon_sprite == null:
		return
	var gun := _gun_name()
	var left := _aim_left()
	if gun == _drawn_gun and left == _drawn_left:
		return
	_drawn_gun = gun
	_drawn_left = left
	_place_rifle(left)


## Put the gun's drawing in the hand, grip on the pivot.
func _place_rifle(left: bool) -> void:
	if _weapon_sprite == null:
		return
	SpriteFactory.setup_gun(_weapon_sprite, _muzzle, _pivot, _gun_name(), left)


## Which vector gun dresses each weapon type.
func _gun_name() -> String:
	match current_type:
		Type.SHOTGUN:
			return "shotgun"
		Type.ROCKET:
			return "rocket"
		Type.PISTOL:
			return "pistol"
		Type.SMG:
			return "smg"
		Type.SNIPER:
			return "sniper"
		Type.REVOLVER:
			return "revolver"
		Type.FLAMETHROWER:
			return "flame"
		Type.GRENADE:
			return "rocket"
		_:
			return "rifle"


func _apply_visual(weapon_type: Type) -> void:
	# A maxed gun glows. Cheap, obvious, and it stays true between shots.
	var maxed: bool = weapon_tier >= WeaponLevels.MAX_LEVEL
	if _weapon_sprite != null:
		_weapon_sprite.modulate = Color(1.35, 1.15, 0.75) if maxed else Color.WHITE
	# A new gun is placed fresh, on the side the aim is already on. Every type
	# uses the same two-drawing placement, so the grip and muzzle are right
	# whichever way the player is facing.
	_drawn_gun = _gun_name()
	_drawn_left = _aim_left()
	_place_rifle(_drawn_left)
