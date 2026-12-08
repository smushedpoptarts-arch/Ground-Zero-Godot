extends Node2D

## SURVIVAL MODE — the endless arena.
##
## A different game mode from the campaign: one enormous open map with no
## gravestones to break and no objectives to tick off. Enemies come at you from
## every direction, forever, in waves that get nastier. You survive as long as
## you can, and the score is the clock.
##
## Built as its own node so the campaign is untouched: main.tscn still runs the
## level-by-level game, and this is dropped in for survival runs.

signal wave_started(wave: int)
signal run_ended(seconds_survived: float, wave: int, kills: int)
signal boss_arrived(boss_name: String, colour: Color)
signal boss_killed(boss_name: String)
## Emitted every frame while a boss is up, with its share of health left.
signal boss_health_changed(share: float)
signal tier_started(tier: int)

## How big the arena is. Endless ground, so this is only how far the player can
## walk before they are turned back — far larger than any campaign board.
@export var arena_size: Vector2 = Vector2(9000, 9000)

## Seconds per wave. Every wave is a little more pressure than the last.
@export var wave_seconds: float = 45.0
## THE DIFFICULTY TIER CLOCK. Every this many seconds the arena steps up:
## enemies already on the field are untouched, everything spawned after is
## tougher, and the roster may grow. 25 seconds is the design document's beat.
@export var tier_seconds: float = 25.0
## How much each tier adds, on top of the wave scaling above.
@export var tier_hp_step: float = 0.12
@export var tier_damage_step: float = 0.06
## Seconds the arena breathes between one boss dying and the next arriving.
@export var boss_gap: float = 20.0
## Enemies alive at once when the run starts, and how many more per wave.
@export var base_max_alive: int = 18
@export var max_alive_per_wave: int = 10
## Hard ceiling, so the machine does not fall over at wave 40.
@export var hard_max_alive: int = 140

## Seconds between spawn bursts. Shrinks every wave.
@export var base_spawn_interval: float = 1.1
@export var spawn_interval_floor: float = 0.12

## The creatures that can appear, and the wave they first appear on.
## Levels 1-5 of the campaign map onto the same unlock order, so the roster
## grows the same way whether you are playing campaign or survival.
@export var unlocks: Array[Dictionary] = [
	{"sheet": "neutral_ghoulie", "kind": "walker", "wave": 0, "hp": 30},
	{"sheet": "neutral_metaltooth", "kind": "runner", "wave": 2, "hp": 22},
	{"sheet": "neutral_gauntletmaster", "kind": "brute", "wave": 4, "hp": 70},
	{"sheet": "neutral_spellsammermk2", "kind": "ranged", "wave": 5, "hp": 34},
	{"sheet": "neutral_zyx", "kind": "screamer", "wave": 7, "hp": 26},
	{"sheet": "neutral_z0r", "kind": "spitter", "wave": 8, "hp": 30},
	{"sheet": "f5_firebreather", "kind": "ranged", "wave": 10, "hp": 40},
	{"sheet": "f6_seismicelemental", "kind": "brute", "wave": 12, "hp": 90},
	{"sheet": "f5_tier2general", "kind": "walker", "wave": 14, "hp": 60},
	{"sheet": "f5_vindicator", "kind": "runner", "wave": 16, "hp": 44},
]

## THE CLOCK. Bosses arrive at these seconds, in this order. The names, colours
## and health pools are the design document's five.
const BOSS_TIMES := [180.0, 420.0, 660.0, 900.0, 1140.0]
const BOSSES: Array[Dictionary] = [
	{"name": "The Overlord", "colour": Color(0.95, 0.25, 0.25), "hp": 9000,
		"kind": "brute", "scale": 2.0},
	{"name": "The Charger", "colour": Color(0.98, 0.58, 0.18), "hp": 7200,
		"kind": "runner", "scale": 2.0},
	{"name": "The Spitter", "colour": Color(0.20, 0.85, 0.78), "hp": 6400,
		"kind": "spitter", "scale": 2.0},
	{"name": "The Hivemind", "colour": Color(0.72, 0.40, 0.95), "hp": 8000,
		"kind": "screamer", "scale": 2.0},
	{"name": "The Behemoth", "colour": Color(0.62, 0.10, 0.12), "hp": 15000,
		"kind": "brute", "scale": 2.8},
]
const BOSS_SCRIPT := "res://scripts/boss_enemy.gd"
## How much harder each boss is than the last, per boss already beaten.
const BOSS_HP_PER_INDEX := 4000
const BOSS_HP_PER_LEVEL := 500

const KIND_SCENES := {
	"walker": "res://scenes/enemies/regular_enemy.tscn",
	"runner": "res://scenes/enemies/runner_enemy.tscn",
	"brute": "res://scenes/enemies/brute_enemy.tscn",
	"ranged": "res://scenes/enemies/ranged_enemy.tscn",
	"screamer": "res://scenes/enemies/screamer_enemy.tscn",
	"spitter": "res://scenes/enemies/spitter_enemy.tscn",
}

var wave: int = 0
var kills: int = 0


## How many the horde lost. Read by the run-end payout.
func kill_count() -> int:
	return kills
var elapsed: float = 0.0
var running: bool = false

var _spawn_timer: float = 0.0
var _wave_timer: float = 0.0
var _spawned: Array[Node] = []
var _player: Node2D = null
var _rng := RandomNumberGenerator.new()
## Which boss is next on the clock, and whether one is currently alive.
var _next_boss: int = 0
var _boss: Node = null
## Which difficulty tier the run is on, and the seconds left before the next.
var tier: int = 1
var _tier_timer: float = 0.0
## Seconds since the last boss was killed. The next one waits for boss_gap.
var _since_boss_death: float = 0.0


func _ready() -> void:
	add_to_group("survival_mode")
	_rng.randomize()
	set_process(false)


## Start an endless run. The arena is already built by the time this is called.
func begin(player: Node2D) -> void:
	_player = player
	wave = 0
	kills = 0
	elapsed = 0.0
	_spawn_timer = 0.5
	_wave_timer = wave_seconds
	_next_boss = 0
	_boss = null
	tier = 1
	_tier_timer = tier_seconds
	_since_boss_death = boss_gap
	running = true
	set_process(true)
	tier_started.emit(tier)
	_next_wave()


func stop() -> void:
	running = false
	set_process(false)
	for e in _spawned:
		if is_instance_valid(e):
			e.queue_free()
	_spawned.clear()
	_boss = null


func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	_cleanup()

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			return

	# A survival run ends when you do.
	if _player.has_method("is_alive") and not _player.is_alive():
		_end()
		return
	var hp := _player.get_node_or_null("Health")
	if hp != null and hp.has_method("is_alive") and not hp.is_alive():
		_end()
		return

	# The boss's health reaches the HUD through boss_health_changed, emitted
	# from _report_boss_health() there; nothing to poll here every frame.
	_check_boss_clock()

	# Tiers: every 25 seconds the arena steps up.
	_tier_timer -= delta
	if _tier_timer <= 0.0:
		_next_tier()

	# Waves: the clock rolls over, the pressure steps up.
	_wave_timer -= delta
	if _wave_timer <= 0.0:
		_next_wave()

	# Spawning.
	_spawn_timer -= delta
	if _spawn_timer > 0.0:
		return
	_spawn_timer = current_spawn_interval()
	if _spawned.size() >= current_max_alive():
		return
	_spawn_one()


## The five bosses are not tied to waves: they are tied to the clock. Each one
## arrives once, at its minute, and only after the previous one is dead.
## One place that reports the boss's health to whoever is listening.
func _report_boss_health() -> void:
	if _boss == null or not is_instance_valid(_boss):
		return
	var pool := _boss.get_node_or_null("Health")
	if pool == null:
		return
	var share := float(pool.current_health) / maxf(float(pool.max_health), 1.0)
	boss_health_changed.emit(share)


func _check_boss_clock() -> void:
	if _next_boss >= BOSS_TIMES.size():
		return
	if _boss != null and is_instance_valid(_boss):
		return
	# The arena gets a breather after a kill, so the next boss is not dropped
	# on the player in the same frame the last one died.
	if _since_boss_death < boss_gap:
		_since_boss_death += get_process_delta_time()
		return
	if elapsed < float(BOSS_TIMES[_next_boss]):
		return
	_spawn_boss(_next_boss)
	_next_boss += 1


func _spawn_boss(index: int) -> void:
	var entry: Dictionary = BOSSES[index]
	var kind := String(entry["kind"])
	if not KIND_SCENES.has(kind):
		return
	var scene: PackedScene = load(KIND_SCENES[kind])
	if scene == null:
		return

	var boss: Node2D = scene.instantiate()
	boss.set_script(load(BOSS_SCRIPT))
	# The document's rule: base health, plus 4000 per boss already sent, plus
	# 500 per player level. The half-damage pool is applied inside the boss.
	var hp := int(entry["hp"]) + index * BOSS_HP_PER_INDEX
	var level := 1
	if _player != null and _player.has_node("PlayerXP"):
		level = _player.get_node("PlayerXP").level
	hp += level * BOSS_HP_PER_LEVEL

	boss.boss_name = String(entry["name"])
	boss.boss_colour = entry["colour"]
	boss.boss_hp = hp
	boss.scale = Vector2.ONE * float(entry["scale"])
	boss.global_position = _offscreen_position()
	boss.boss_defeated.connect(_on_boss_defeated)

	var enemies_root := get_parent().get_node_or_null("Enemies")
	if enemies_root != null:
		enemies_root.add_child(boss)
	else:
		get_parent().add_child(boss)

	_boss = boss
	_spawned.append(boss)
	boss_arrived.emit(String(entry["name"]), entry["colour"])


func _on_boss_defeated(boss_name: String) -> void:
	_boss = null
	_since_boss_death = 0.0
	# A boss is a kill like any other, and counts on the same counter.
	kills += 1
	boss_killed.emit(boss_name)


func _next_wave() -> void:
	wave += 1
	_wave_timer = wave_seconds
	_apply_scaling()
	wave_started.emit(wave)


## One step up the tier ladder: tougher spawns and, from tier 3, the roster
## starts to open up. Called from _process every tier_seconds.
func _next_tier() -> void:
	tier += 1
	_tier_timer = tier_seconds
	_apply_scaling()
	tier_started.emit(tier)


## Both clocks feed the one difficulty number the spawner reads.
func _apply_scaling() -> void:
	# Difficulty scales with the wave, the same way the campaign's levels do,
	# and with the 25-second tier on top of it.
	var tier_hp := 1.0 + float(tier - 1) * tier_hp_step
	var tier_dmg := 1.0 + float(tier - 1) * tier_damage_step
	DifficultyManager.set_level_scale(
		(1.0 + float(wave - 1) * 0.16) * tier_hp,
		(1.0 + float(wave - 1) * 0.10) * tier_dmg,
		1.0 + minf(float(wave - 1) * 0.02, 0.5)
	)


func current_max_alive() -> int:
	return mini(base_max_alive + (wave - 1) * max_alive_per_wave, hard_max_alive)


func current_spawn_interval() -> float:
	var t := base_spawn_interval - float(wave - 1) * 0.06
	return maxf(t, spawn_interval_floor)


## The creatures unlocked at this wave. Tiers also open the roster: every
## third tier the unlock gate lifts a little, so new creatures arrive on the
## 25-second beat as well as on the wave clock.
func _available() -> Array[Dictionary]:
	var gate := maxi(wave, (tier - 1) / 3)
	var out: Array[Dictionary] = []
	for entry in unlocks:
		if int(entry["wave"]) <= gate:
			out.append(entry)
	return out


## The sight range survival gives its horde. The arena is 9000px across and
## every spawn is dropped outside the camera, so anything shorter than the whole
## play area leaves the horde standing around, blind, until you walk into them.
const SURVIVAL_SIGHT := 12000.0


## Drop one enemy just outside the camera, on a random side. Nothing ever
## appears in view, which is what makes a swarm feel like it is closing in.
func _spawn_one() -> void:
	if _player == null:
		return
	var pool := _available()
	if pool.is_empty():
		return
	var entry: Dictionary = pool[_rng.randi_range(0, pool.size() - 1)]
	var kind := String(entry["kind"])
	if not KIND_SCENES.has(kind):
		return
	var scene: PackedScene = load(KIND_SCENES[kind])
	if scene == null:
		return

	var enemy: Node2D = scene.instantiate()
	enemy.global_position = _offscreen_position()

	var enemies_root := get_parent().get_node_or_null("Enemies")
	if enemies_root != null:
		enemies_root.add_child(enemy)
	else:
		get_parent().add_child(enemy)

	# The roster look, and the wave's health.
	if "override_sheet" in enemy:
		enemy.override_sheet = String(entry["sheet"])
	if enemy.has_method("apply_difficulty"):
		enemy.apply_difficulty(DifficultyManager.get_level())
	# Survival's horde always hunts. They arrive outside the camera, so a sight
	# range built for a spawner's guard radius leaves them blind and idle.
	if "sight_range" in enemy:
		enemy.sight_range = SURVIVAL_SIGHT
	if "proximity_aggro_range" in enemy:
		enemy.proximity_aggro_range = SURVIVAL_SIGHT
	if "lose_sight_time" in enemy:
		enemy.lose_sight_time = 12.0
	if enemy.has_method("alert_to_defend") and _player != null:
		enemy.alert_to_defend(_player.global_position)
	var hp: Node = enemy.get_node_or_null("Health")
	if hp != null:
		var base := int(entry["hp"])
		hp.max_health = base
		hp.current_health = base

	_spawned.append(enemy)


## A point just beyond the visible edge of the camera, at least far enough away
## that the player has a moment to react.
func _offscreen_position() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	var centre: Vector2 = _player.global_position
	var half := Vector2(900, 520)
	if cam != null:
		half = get_viewport_rect().size / cam.zoom * 0.5
	var margin := 90.0
	var side := _rng.randi_range(0, 3)
	var offset := Vector2.ZERO
	match side:
		0:
			offset = Vector2(_rng.randf_range(-half.x, half.x), -(half.y + margin))
		1:
			offset = Vector2(_rng.randf_range(-half.x, half.x), half.y + margin)
		2:
			offset = Vector2(-(half.x + margin), _rng.randf_range(-half.y, half.y))
		_:
			offset = Vector2(half.x + margin, _rng.randf_range(-half.y, half.y))
	return centre + offset


func _cleanup() -> void:
	var alive: Array[Node] = []
	for e in _spawned:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			alive.append(e)
	_spawned = alive


func _end() -> void:
	if not running:
		return
	running = false
	set_process(false)
	run_ended.emit(elapsed, wave, kills)


## Called by the kill feed so the run can report its own score.
func notify_kill() -> void:
	kills += 1


## Which boss the clock is counting toward, for the HUD's next-event line.
func next_boss_time() -> float:
	if _next_boss >= BOSS_TIMES.size():
		return -1.0
	return float(BOSS_TIMES[_next_boss])


func next_boss_name() -> String:
	if _next_boss >= BOSS_TIMES.size():
		return ""
	return String(BOSSES[_next_boss]["name"])


func boss_alive() -> bool:
	return _boss != null and is_instance_valid(_boss)


func alive_count() -> int:
	_cleanup()
	return _spawned.size()
