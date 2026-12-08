extends Node

## Level progression. One gameplay scene; this drives how big the board is,
## how many graves there are, what enemies spawn and how tough they are.
## When a level is cleared it advances and the board rebuilds in place.

signal level_started(level_number: int, config: Dictionary)
signal level_cleared(level_number: int)
signal run_completed(final_level: int)
## Emitted between levels: the cleared level and the next level's config.
signal level_completed(cleared_level: int, next_config: Dictionary)
signal level_continue_pressed

## Everything that changes per level lives here. Add a new entry for a new
## level — no new scenes needed.
## Survival's arena. Far bigger than any campaign board, on the same endless ground.
const SURVIVAL_BOARD := Vector2(9000, 9000)
const SURVIVAL_SCRIPT := preload("res://scripts/survival_mode.gd")
const EXIT_PORTAL_SCRIPT := preload("res://scripts/exit_portal.gd")

const LEVELS: Array[Dictionary] = [
	{
		"board": Vector2(1240, 1240),
		"spawners_per_type": 2,
		"hp_mult": 1.0,
		"damage_mult": 1.0,
		"speed_mult": 1.0,
		"enemy_types": 4,
		"name": "Ground Zero",
		"story": "The first hour. You were on 3rd Avenue when the sound came off the water and the street stopped being a street.",
		"guardians": 0,
		"blackholes": 0,
		"districts": ["residential", "commercial", "residential", "industrial"],
		"river": null,
	},
	{
		"board": Vector2(1560, 1560),
		"spawners_per_type": 3,
		"hp_mult": 1.35,
		"damage_mult": 1.15,
		"speed_mult": 1.05,
		"enemy_types": 4,
		"name": "Outskirts",
		"story": "You walk north because south is water and water carries the frequency.",
		"guardians": 1,
		"blackholes": 0,
		"districts": ["residential", "residential", "commercial", "park", "industrial"],
		"river": {"horizontal": true, "offset": -0.15, "bridges": [0.2, 0.55, 0.85]},
	},
	{
		"board": Vector2(1880, 1880),
		"spawners_per_type": 4,
		"hp_mult": 1.75,
		"damage_mult": 1.3,
		"speed_mult": 1.1,
		"enemy_types": 4,
		"name": "The Boneyard",
		"story": "A salvage yard off Aurora. Somebody already stripped it. Somebody is still here.",
		"guardians": 2,
		"blackholes": 1,
		"districts": ["residential", "park", "commercial", "industrial", "industrial"],
		"river": {"horizontal": false, "offset": 0.1, "bridges": [0.25, 0.6, 0.9]},
	},
	{
		"board": Vector2(2200, 2200),
		"spawners_per_type": 5,
		"hp_mult": 2.25,
		"damage_mult": 1.5,
		"speed_mult": 1.15,
		"enemy_types": 4,
		"name": "Deep Decay",
		"story": "The moss is on the steel now. It is not on the ground. It is climbing.",
		"guardians": 3,
		"blackholes": 2,
		"districts": ["residential", "commercial", "park", "commercial", "industrial", "industrial"],
		"river": {"horizontal": true, "offset": 0.05, "bridges": [0.18, 0.5, 0.82]},
	},
	{
		"board": Vector2(2600, 2600),
		"spawners_per_type": 6,
		"hp_mult": 3.0,
		"damage_mult": 1.75,
		"speed_mult": 1.2,
		"enemy_types": 4,
		"name": "Ground Zero Reclaimed",
		"story": "You came back to the block you started on. It has been rebuilt around you, and it is not yours any more.",
		"guardians": 4,
		"blackholes": 3,
		"districts": ["residential", "commercial", "park", "residential", "commercial", "industrial", "industrial"],
		"river": {"horizontal": false, "offset": -0.12, "bridges": [0.2, 0.5, 0.8]},
	},
	# ------------------------------------------------------------- levels 6-10
	# The roster creatures join the graveyard here. Their looks live in
	# scripts/enemy_roster.gd; the level only says how many and how hard.
	{
		"board": Vector2(2900, 2900),
		"spawners_per_type": 6,
		"hp_mult": 3.4,
		"damage_mult": 1.9,
		"speed_mult": 1.25,
		"enemy_types": 5,
		"name": "Ashfall",
		"story": "Something burned for three days south of the ship canal. The rain is bringing it down on everyone.",
		"guardians": 4,
		"blackholes": 3,
		"roster": true,
		"districts": ["industrial", "residential", "commercial", "industrial", "park", "residential", "commercial"],
		"river": {"horizontal": true, "offset": -0.08, "bridges": [0.22, 0.52, 0.84]},
	},
	{
		"board": Vector2(3200, 3200),
		"spawners_per_type": 7,
		"hp_mult": 3.9,
		"damage_mult": 2.05,
		"speed_mult": 1.3,
		"enemy_types": 5,
		"name": "The Rotting Quarter",
		"story": "Pioneer Square. The brick holds the damp. The damp holds the rot.",
		"guardians": 5,
		"blackholes": 4,
		"roster": true,
		"districts": ["commercial", "commercial", "residential", "park", "industrial", "industrial", "residential"],
		"river": {"horizontal": false, "offset": 0.15, "bridges": [0.18, 0.5, 0.82]},
	},
	{
		"board": Vector2(3500, 3500),
		"spawners_per_type": 8,
		"hp_mult": 4.5,
		"damage_mult": 2.2,
		"speed_mult": 1.35,
		"enemy_types": 6,
		"name": "Dead Mile",
		"story": "Aurora Avenue, all four lanes of it, and not one car moving in the right direction.",
		"guardians": 6,
		"blackholes": 4,
		"roster": true,
		"districts": ["industrial", "industrial", "commercial", "residential", "park", "commercial", "residential"],
		"river": {"horizontal": true, "offset": 0.12, "bridges": [0.15, 0.45, 0.8]},
	},
	{
		"board": Vector2(3800, 3800),
		"spawners_per_type": 9,
		"hp_mult": 5.2,
		"damage_mult": 2.4,
		"speed_mult": 1.4,
		"enemy_types": 6,
		"name": "Emerald Tomb",
		"story": "The moss has a name now. It has a shape. It is making more of them while you stand in it.",
		"guardians": 7,
		"blackholes": 5,
		"roster": true,
		"districts": ["park", "residential", "commercial", "industrial", "residential", "commercial", "industrial"],
		"river": {"horizontal": false, "offset": -0.2, "bridges": [0.25, 0.55, 0.85]},
	},
	{
		"board": Vector2(4200, 4200),
		"spawners_per_type": 10,
		"hp_mult": 6.0,
		"damage_mult": 2.6,
		"speed_mult": 1.45,
		"enemy_types": 6,
		"name": "Ground Zero: The Last Block",
		"story": "The last block is the one you started on, and the survivor you were has not left it.",
		"guardians": 8,
		"blackholes": 6,
		"roster": true,
		"districts": ["commercial", "residential", "industrial", "park", "industrial", "commercial", "residential", "park"],
		"river": {"horizontal": true, "offset": 0.0, "bridges": [0.2, 0.5, 0.8]},
	},

	# ------------------------------------------------ levels 11-20: the basin
	# Out of the city proper and around the water. The frequency travels better
	# over water, so the dead are louder here.
	{
		"board": Vector2(4500, 4500), "spawners_per_type": 11,
		"hp_mult": 6.6, "damage_mult": 2.8, "speed_mult": 1.48, "enemy_types": 6,
		"name": "The Ship Canal",
		"story": "The canal is the reason the sound reached everywhere. You can see the water move when they call.",
		"guardians": 8, "blackholes": 6, "roster": true,
		"districts": ["industrial", "industrial", "commercial", "park", "residential", "commercial", "industrial"],
		"river": {"horizontal": true, "offset": 0.0, "bridges": [0.15, 0.5, 0.85]},
	},
	{
		"board": Vector2(4800, 4800), "spawners_per_type": 11,
		"hp_mult": 7.2, "damage_mult": 3.0, "speed_mult": 1.5, "enemy_types": 6,
		"name": "Gas Works",
		"story": "The old plant on Lake Union. Rust, and pipes, and something that has been living in the pipes.",
		"guardians": 9, "blackholes": 6, "roster": true,
		"districts": ["industrial", "industrial", "industrial", "park", "commercial", "residential"],
		"river": {"horizontal": false, "offset": -0.2, "bridges": [0.3, 0.7]},
	},
	{
		"board": Vector2(5100, 5100), "spawners_per_type": 12,
		"hp_mult": 7.9, "damage_mult": 3.2, "speed_mult": 1.52, "enemy_types": 6,
		"name": "Fremont Bridge",
		"story": "Two bridges, one crossing, and both ends of it are full.",
		"guardians": 9, "blackholes": 7, "roster": true,
		"districts": ["residential", "commercial", "park", "residential", "commercial", "industrial"],
		"river": {"horizontal": true, "offset": 0.0, "bridges": [0.5]},
	},
	{
		"board": Vector2(5400, 5400), "spawners_per_type": 12,
		"hp_mult": 8.6, "damage_mult": 3.4, "speed_mult": 1.55, "enemy_types": 6,
		"name": "Ballard Locks",
		"story": "The locks are open. Nobody opened them. The water is going the wrong way.",
		"guardians": 10, "blackholes": 7, "roster": true,
		"districts": ["industrial", "residential", "park", "industrial", "commercial", "residential"],
		"river": {"horizontal": false, "offset": 0.25, "bridges": [0.2, 0.8]},
	},
	{
		"board": Vector2(5700, 5700), "spawners_per_type": 13,
		"hp_mult": 9.4, "damage_mult": 3.6, "speed_mult": 1.58, "enemy_types": 6,
		"name": "Discovery Park",
		"story": "The last green thing in the city, and it is the wrong green.",
		"guardians": 10, "blackholes": 8, "roster": true,
		"districts": ["park", "park", "residential", "park", "commercial", "residential"],
		"river": null,
	},
	{
		"board": Vector2(6000, 6000), "spawners_per_type": 13,
		"hp_mult": 10.2, "damage_mult": 3.9, "speed_mult": 1.6, "enemy_types": 6,
		"name": "Alki Beach",
		"story": "West Seattle, facing the water. You can see the whole city from here and none of it is lit.",
		"guardians": 11, "blackholes": 8, "roster": true,
		"districts": ["residential", "commercial", "park", "residential", "residential", "commercial"],
		"river": {"horizontal": true, "offset": -0.3, "bridges": [0.4, 0.75]},
	},
	{
		"board": Vector2(6300, 6300), "spawners_per_type": 14,
		"hp_mult": 11.1, "damage_mult": 4.2, "speed_mult": 1.63, "enemy_types": 6,
		"name": "The Duwamish",
		"story": "The river runs brown and the tide comes in wrong. Something in the silt is awake.",
		"guardians": 11, "blackholes": 9, "roster": true,
		"districts": ["industrial", "industrial", "commercial", "industrial", "residential", "park"],
		"river": {"horizontal": true, "offset": 0.12, "bridges": [0.25, 0.6, 0.9]},
	},
	{
		"board": Vector2(6600, 6600), "spawners_per_type": 14,
		"hp_mult": 12.1, "damage_mult": 4.5, "speed_mult": 1.66, "enemy_types": 6,
		"name": "Georgetown",
		"story": "Brick warehouses, one surviving brewery, and a lot of people who never left.",
		"guardians": 12, "blackholes": 9, "roster": true,
		"districts": ["industrial", "commercial", "residential", "industrial", "commercial", "residential"],
		"river": null,
	},
	{
		"board": Vector2(6900, 6900), "spawners_per_type": 15,
		"hp_mult": 13.1, "damage_mult": 4.8, "speed_mult": 1.69, "enemy_types": 6,
		"name": "Beacon Hill",
		"story": "You can see the Needle from up here. It is still standing. It is the only thing that is.",
		"guardians": 12, "blackholes": 10, "roster": true,
		"districts": ["residential", "residential", "commercial", "park", "residential", "commercial"],
		"river": null,
	},
	{
		"board": Vector2(7200, 7200), "spawners_per_type": 15,
		"hp_mult": 14.2, "damage_mult": 5.1, "speed_mult": 1.72, "enemy_types": 6,
		"name": "Columbia City",
		"story": "Somebody held this block for a week. You can tell by the barricades. You can tell by what is behind them.",
		"guardians": 13, "blackholes": 10, "roster": true,
		"districts": ["commercial", "residential", "commercial", "residential", "park", "industrial"],
		"river": {"horizontal": false, "offset": -0.15, "bridges": [0.35, 0.65]},
	},
	# -------------------------------------------- levels 21-26: toward the Needle
	{
		"board": Vector2(7500, 7500), "spawners_per_type": 16,
		"hp_mult": 15.4, "damage_mult": 5.4, "speed_mult": 1.75, "enemy_types": 6,
		"name": "Rainier Valley",
		"story": "The valley holds the fog. The fog holds the sound. You have been walking into it for hours.",
		"guardians": 13, "blackholes": 11, "roster": true,
		"districts": ["residential", "commercial", "residential", "industrial", "park", "commercial"],
		"river": null,
	},
	{
		"board": Vector2(7800, 7800), "spawners_per_type": 16,
		"hp_mult": 16.6, "damage_mult": 5.8, "speed_mult": 1.78, "enemy_types": 6,
		"name": "The International District",
		"story": "Lanterns still up from a festival nobody finished. They are the only light.",
		"guardians": 14, "blackholes": 11, "roster": true,
		"districts": ["commercial", "commercial", "residential", "commercial", "industrial", "residential"],
		"river": null,
	},
	{
		"board": Vector2(8100, 8100), "spawners_per_type": 17,
		"hp_mult": 17.9, "damage_mult": 6.1, "speed_mult": 1.81, "enemy_types": 6,
		"name": "Pioneer Square Underground",
		"story": "The old city is under the new one. It is dry down here. It has been waiting.",
		"guardians": 14, "blackholes": 12, "roster": true,
		"districts": ["industrial", "commercial", "industrial", "residential", "commercial", "park"],
		"river": null,
	},
	{
		"board": Vector2(8400, 8400), "spawners_per_type": 17,
		"hp_mult": 19.3, "damage_mult": 6.5, "speed_mult": 1.84, "enemy_types": 6,
		"name": "Westlake",
		"story": "The transit tunnel runs under you. Something is using it. You can hear it through the grates.",
		"guardians": 15, "blackholes": 12, "roster": true,
		"districts": ["commercial", "residential", "commercial", "industrial", "commercial", "residential"],
		"river": null,
	},
	{
		"board": Vector2(8700, 8700), "spawners_per_type": 18,
		"hp_mult": 20.8, "damage_mult": 6.9, "speed_mult": 1.87, "enemy_types": 6,
		"name": "Pike Place",
		"story": "The market is still open. The vendors are still at their stalls. Nobody is buying.",
		"guardians": 15, "blackholes": 13, "roster": true,
		"districts": ["commercial", "commercial", "residential", "commercial", "park", "industrial"],
		"river": {"horizontal": true, "offset": -0.35, "bridges": [0.45]},
	},
	{
		"board": Vector2(9000, 9000), "spawners_per_type": 18,
		"hp_mult": 22.4, "damage_mult": 7.3, "speed_mult": 1.9, "enemy_types": 6,
		"name": "The Waterfront",
		"story": "The piers are still there. The ferries are not going anywhere, and neither is what got off them.",
		"guardians": 16, "blackholes": 13, "roster": true,
		"districts": ["industrial", "commercial", "industrial", "residential", "commercial", "park"],
		"river": {"horizontal": true, "offset": -0.4, "bridges": [0.3, 0.7]},
	},
	# ------------------------------------------- levels 27-30: the frequency
	{
		"board": Vector2(9300, 9300), "spawners_per_type": 19,
		"hp_mult": 24.1, "damage_mult": 7.8, "speed_mult": 1.93, "enemy_types": 6,
		"name": "Belltown",
		"story": "You are close enough now that the sound does not stop when the rain does.",
		"guardians": 16, "blackholes": 14, "roster": true,
		"districts": ["residential", "commercial", "residential", "commercial", "industrial", "park"],
		"river": null,
	},
	{
		"board": Vector2(9600, 9600), "spawners_per_type": 19,
		"hp_mult": 25.9, "damage_mult": 8.3, "speed_mult": 1.96, "enemy_types": 6,
		"name": "Seattle Center",
		"story": "The grounds are full. They are all facing the same direction. They are all facing the Needle.",
		"guardians": 17, "blackholes": 14, "roster": true,
		"districts": ["park", "commercial", "residential", "park", "commercial", "industrial"],
		"river": null,
	},
	{
		"board": Vector2(9900, 9900), "spawners_per_type": 20,
		"hp_mult": 27.9, "damage_mult": 8.8, "speed_mult": 1.99, "enemy_types": 6,
		"name": "The Needle",
		"story": "The Frequency is in the Needle. It has been broadcasting since the first hour. You can hear your own name in it.",
		"guardians": 18, "blackholes": 15, "roster": true,
		"districts": ["park", "commercial", "residential", "commercial", "park", "industrial"],
		"river": null,
	},
	{
		"board": Vector2(10200, 10200), "spawners_per_type": 21,
		"hp_mult": 30.0, "damage_mult": 9.4, "speed_mult": 2.02, "enemy_types": 6,
		"name": "The Frequency",
		"story": "You found the source. It was never a weapon. It was a broadcast, and it has been asking for survivors the whole time.",
		"guardians": 20, "blackholes": 16, "roster": true,
		"districts": ["commercial", "residential", "industrial", "park", "commercial", "residential", "industrial", "park"],
		"river": {"horizontal": true, "offset": 0.0, "bridges": [0.2, 0.5, 0.8]},
	},
]

## Delay between clearing a level and the next one starting.
@export var intermission: float = 5.0

var current_level: int = 1
var _cleared: bool = false


func _ready() -> void:
	add_to_group("level_manager")
	call_deferred("_start_first_level")


func _start_first_level() -> void:
	# current_scene is not set yet when this node readies; we ARE in the main scene.
	var world: Node = get_parent()
	if world == null:
		world = get_tree().current_scene
	if world == null:
		return
	# Survival is the same scene in endless mode: one huge arena, no levels.
	if GameMode.is_survival():
		start_survival(world)
		return
	# A resume comes back to the checkpointed level; a normal start is level 1.
	var resume_at := RunCheckpoint.take_resume_level()
	if resume_at > 0:
		current_level = clampi(resume_at, 1, LEVELS.size())
	apply_level(world)


## The survival HUD reads SurvivalMode as soon as it is ready, so the node has
## to be in the world before the run starts. It is created here, unstarted;
## begin() comes once the arena is built, a few frames later.
func start_survival(world: Node) -> void:
	current_level = 1
	# Scenery built from here on is drawn, never solid.
	SupplyCache.survival_board = true
	var survival := world.get_node_or_null("SurvivalMode")
	if survival == null:
		survival = SURVIVAL_SCRIPT.new()
		survival.name = "SurvivalMode"
		world.add_child(survival)
	_resize_board(world, SURVIVAL_BOARD, {"board": SURVIVAL_BOARD, "seed": 90210})

	var layout := world.get_node_or_null("Spawners")
	if layout != null:
		layout.set_process(false)

	# No objective board and no countdown in an endless run.
	var objectives := world.get_node_or_null("ObjectiveManager")
	if objectives != null:
		objectives.set_process(false)
		if objectives.has_method("hide_all"):
			objectives.hide_all()
	var timer := world.get_node_or_null("MissionTimer")
	if timer != null:
		timer.set_process(false)

	# The campaign's off-camera trickle would double up with the wave spawner.
	var offscreen := world.get_node_or_null("OffscreenSpawner")
	if offscreen != null:
		offscreen.set_process(false)

	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	player.global_position = Vector2.ZERO

	var survival_now := world.get_node_or_null("SurvivalMode")
	if survival_now != null:
		survival_now.begin(player)


func get_config(level_number: int) -> Dictionary:
	var index := clampi(level_number - 1, 0, LEVELS.size() - 1)
	return LEVELS[index]


func level_count() -> int:
	return LEVELS.size()


## Apply the current level to the world: board size, spawners, difficulty.
func apply_level(world: Node) -> void:
	_cleared = false
	var config := get_config(current_level)

	# Resize the play area so the bigger board actually means something.
	_resize_board(world, config["board"], config)

	var layout := world.get_node_or_null("Spawners")
	if layout != null:
		var half: Vector2 = config["board"] * 0.5
		layout.town_min = Vector2(-half.x + 60.0, -half.y + 60.0)
		layout.town_max = Vector2(half.x - 60.0, half.y - 60.0)
		layout.spawners_per_type = int(config["spawners_per_type"])
		layout.guardian_count = int(config.get("guardians", 0))
		layout.blackhole_count = int(config.get("blackholes", 0))
		# Which roster creatures have joined the board by this level.
		layout.level_number = current_level
		if layout.has_method("rebuild"):
			layout.rebuild()

	# Level difficulty stacks on top of the run's difficulty manager.
	DifficultyManager.set_level_scale(
		float(config["hp_mult"]),
		float(config["damage_mult"]),
		float(config["speed_mult"])
	)

	var timer := get_tree().get_first_node_in_group("mission_timer")
	if timer != null and timer.has_method("reset_timer"):
		timer.reset_timer()

	# Weapon drops follow the board and start fresh each level.
	var weapons := get_tree().get_first_node_in_group("weapon_spawner")
	if weapons != null and weapons.has_method("reset_for_level"):
		weapons.reset_for_level(config["board"] * 0.5)

	# Each level gets its missions: the reason you're here.
	var objectives := get_tree().get_first_node_in_group("objectives")
	if objectives != null and objectives.has_method("setup"):
		objectives.setup(config, current_level)

	level_started.emit(current_level, config)

	# Every level starts with the player at full health: a level is a level, and
	# coming into one already half dead is not a rule anyone can learn.
	_fill_player_health()


## Put the player back to full health. Safe to call when there is no player.
func _fill_player_health() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var hp := player.get_node_or_null("Health")
	if hp == null:
		return
	var full := int(hp.max_health)
	hp.current_health = full
	if hp.has_signal("health_changed"):
		hp.health_changed.emit(full, full)


## Called when every grave on the board is destroyed.
func notify_level_cleared() -> void:
	if _cleared:
		return
	_cleared = true
	level_cleared.emit(current_level)

	# Clearing a level tops the player up and banks the next level as the
	# checkpoint, level 1 included: dying always has somewhere to go back to.
	_fill_player_health()
	RunCheckpoint.set_checkpoint(current_level + 1)

	# Clear the field so the walk to the exit isn't a gauntlet, then open the
	# portal somewhere off-camera and leave the board to the player.
	_clear_enemies()
	await get_tree().create_timer(1.2, true, false, true).timeout

	# A finish line, not a cut to black: the player walks to the portal.
	_open_exit_portal()


## Put the exit portal just outside this level's board, in a spot that changes
## every level. Survival never calls this: that run ends only when the player
## dies, so there is nothing out there to walk through.
func _open_exit_portal() -> void:
	var world := get_tree().current_scene
	if world == null:
		return
	if GameMode.is_survival():
		return

	# One portal at a time.
	for old in get_tree().get_nodes_in_group("exit_portal"):
		if is_instance_valid(old):
			old.queue_free()

	var portal := EXIT_PORTAL_SCRIPT.new()
	portal.name = "ExitPortal"
	world.add_child(portal)
	var board: Vector2 = get_config(current_level)["board"]
	# Seeded from the level so the same run is reproducible, but each level
	# lands somewhere different around the board.
	portal.place_outside(board, current_level * 7919, current_level)

	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("_flash_banner"):
		hud._flash_banner("THE PORTAL IS OPEN")


## The player walked through the portal: this is what finishes the level.
func enter_portal() -> void:
	if not _cleared:
		return
	if current_level >= LEVELS.size():
		run_completed.emit(current_level)
		return

	# Show what's coming, wait for the player to press continue, then build it.
	var next_config := get_config(current_level + 1)
	level_completed.emit(current_level, next_config)
	await level_continue_pressed
	advance_level()


## The player pressed continue on the between-levels screen.
func continue_to_next_level() -> void:
	level_continue_pressed.emit()


## Kill off anything still alive so the transition is clean.
func _clear_enemies() -> void:
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node):
			node.queue_free()


func advance_level() -> void:
	var world := get_tree().current_scene
	if world == null:
		return
	current_level += 1

	# Clear the board, then rebuild for the new level.
	_clear_world(world)
	apply_level(world)

	# Put the player back at the centre of the new board.
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		player.global_position = Vector2.ZERO


func _clear_world(world: Node) -> void:
	for group in ["enemies", "enemy_spawners", "player_bullets"]:
		for node in get_tree().get_nodes_in_group(group):
			if is_instance_valid(node):
				node.queue_free()
	for container_name in ["Enemies", "Bullets", "EnemyBullets", "Pickups"]:
		var container := world.get_node_or_null(container_name)
		if container == null:
			continue
		for child in container.get_children():
			child.queue_free()


## The rectangle the river occupies, in world space, padded for its banks.
func _water_rect(board: Vector2, river_config: Dictionary) -> Rect2:
	var width := 150.0 + 40.0
	var horizontal := bool(river_config.get("horizontal", true))
	var offset := float(river_config.get("offset", 0.0))
	if horizontal:
		var y := offset * board.y
		return Rect2(-board.x, y - width * 0.5, board.x * 2.0, width)
	var x := offset * board.x
	return Rect2(x - width * 0.5, -board.y, width, board.y * 2.0)


## Build the level's city: street grid, districts, houses, parks, industry.
func _resize_board(world: Node, board: Vector2, config: Dictionary) -> void:
	# The old hand-placed town layout is superseded by CityBuilder. Its solid
	# bodies had no visible sprite left, so they blocked the player, enemies and
	# bullets invisibly. Drop it once, here, instead of leaving it in the scene.
	var legacy := world.get_node_or_null("Environment")
	if legacy != null:
		legacy.queue_free()

	# Damage is a property of WHERE the level is, not how far into the game you
	# are: an area that was already wrecked before the event looks wrecked when
	# you arrive. The level config decides, so any level can be clean or ruined.
	var TileSetData = load("res://scripts/tile_set_data.gd")
	TileSetData.set_damaged(bool(config.get("damaged", false)))

	var grass := world.get_node_or_null("GrassBackground")
	if grass != null and grass.has_method("set_board_size"):
		grass.set_board_size(board)

	var river_config = config.get("river", null)
	var city := world.get_node_or_null("City")
	if city != null and city.has_method("build"):
		# Survival runs without building bodies: until the arena has a map of its
		# own, nothing on it may block the player.
		if "collisions_enabled" in city:
			city.collisions_enabled = not GameMode.is_survival()
		# Tell the city where the water is AND where the bridges are, so it can
		# route streets onto the decks instead of painting them over the river.
		if river_config != null:
			city.has_water = true
			city.water_rect = _water_rect(board, river_config)
			city.water_horizontal = bool(river_config.get("horizontal", true))
			var w := 150.0
			city.water_width = w
			var spots: Array[float] = []
			for v in river_config.get("bridges", []):
				spots.append(float(v))
			city.bridge_spots = spots
			# Matches the deck the river actually draws (river_builder.bridge_width).
			city.bridge_half = 90.0 * 0.5
		else:
			city.has_water = false
			city.water_horizontal = true
			city.water_width = 0.0
			city.bridge_spots = []
		var cfg_for_city: Dictionary = config.duplicate()
		cfg_for_city["level"] = current_level
		city.build(cfg_for_city)

	var river := world.get_node_or_null("River")
	if river != null and river.has_method("build"):
		river.visible = river_config != null
		if river_config != null:
			var rc: Dictionary = river_config.duplicate()
			rc["board"] = board
			rc["seed"] = current_level
			river.build(rc)
		else:
			# No river this board: its water collision from an earlier build has
			# to go too, or an invisible wall is left lying across the map.
			if river.has_method("clear_collision"):
				river.clear_collision()

	# Survival: strip every solid body the world is carrying, so nothing on the
	# arena can stop the player.
	if GameMode.is_survival():
		_strip_world_collisions(world)


## Free every StaticBody2D under the world's scenery nodes. Survival only:
## the campaign's buildings and river banks stay solid.
func _strip_world_collisions(world: Node) -> void:
	var removed := 0
	# Spawners are StaticBody2D too, and a survival arena has a ring of them
	# standing around the board doing nothing but blocking.
	for group in ["City", "River", "Environment", "Spawners"]:
		var root := world.get_node_or_null(group)
		if root == null:
			continue
		for body in _find_static_bodies(root):
			body.collision_layer = 0
			body.collision_mask = 0
			removed += 1
	print("[survival] cleared %d solid bodies from the arena" % removed)


func _find_static_bodies(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	if node is StaticBody2D:
		out.append(node)
	for child in node.get_children():
		out.append_array(_find_static_bodies(child))
	return out
