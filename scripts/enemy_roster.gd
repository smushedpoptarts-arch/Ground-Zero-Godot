extends Node2D

## THE ROSTER — the unit sheets held back for the later levels.
##
## These are not spawned on the ground the way the graveyard enemies are. Each
## entry names a sheet in res://spritesheets/units/ and says what the creature
## does, so levels 6-10 can build a spawner from any of them without a new
## scene: SpawnerLayout turns a roster entry into the same grave spawner the
## four base types use, with the sheet it names.
##
## The art lives exactly where it always did. Nothing here is copied, moved or
## re-exported: swapping a creature's look is one string in this table.

## Behaviour a roster creature uses. These map onto the enemy scripts that
## already exist, so no new AI is needed to field a new look.
const KIND_WALKER := "walker"      # regular_enemy.gd - closes in and bites
const KIND_RUNNER := "runner"      # runner_enemy.gd  - fast, lunges
const KIND_BRUTE := "brute"        # brute_enemy.gd   - slow, charges, tanks
const KIND_RANGED := "ranged"      # ranged_enemy.gd  - keeps distance, shoots
const KIND_SCREAMER := "screamer"  # screamer_enemy.gd - shrieks, wakes the map
const KIND_SPITTER := "spitter"    # spitter_enemy.gd - acid from range

## Which enemy scene each kind builds. These are the game's own scenes.
const KIND_SCENES := {
	KIND_WALKER: "res://scenes/enemies/regular_enemy.tscn",
	KIND_RUNNER: "res://scenes/enemies/runner_enemy.tscn",
	KIND_BRUTE: "res://scenes/enemies/brute_enemy.tscn",
	KIND_RANGED: "res://scenes/enemies/ranged_enemy.tscn",
	KIND_SCREAMER: "res://scenes/enemies/screamer_enemy.tscn",
	KIND_SPITTER: "res://scenes/enemies/spitter_enemy.tscn",
}

## The roster, in the order it was drawn up.
##
## `sheet`  - the PNG in spritesheets/units/ (no extension)
## `name`   - what the player is told it is
## `kind`   - one of the KIND_ constants above
## `hp`     - base health before the level's multiplier
## `tint`   - laid over the sheet so two creatures on similar art read apart
## `level`  - the first level it may appear on
## `role`   - why it exists, for whoever builds the next level
const ROSTER: Array[Dictionary] = [
	# ---------------------------------------------------------------- GOOD GUYS
	# Not spawned as enemies. Kept here so the sheets stay named and findable
	# for survivors, allies or a playable character later.
	{
		"sheet": "f6_ilenamk2",
		"name": "Ilena",
		"kind": "",
		"hp": 0,
		"tint": Color.WHITE,
		"level": 0,
		"role": "good guy 1 - survivor ally sheet, not an enemy",
	},
	{
		"sheet": "neutral_buildcommon",
		"name": "The Builder",
		"kind": "",
		"hp": 0,
		"tint": Color.WHITE,
		"level": 0,
		"role": "good guy 2 - survivor ally sheet, not an enemy",
	},
	{
		"sheet": "f3_falcius",
		"name": "Falcius",
		"kind": "",
		"hp": 0,
		"tint": Color.WHITE,
		"level": 0,
		"role": "good guy 3 - survivor ally sheet, not an enemy",
	},

	# ------------------------------------------------------------- LATER LEVELS
	{
		"sheet": "f5_firebreather",
		"name": "Firebreather",
		"kind": KIND_RANGED,
		"hp": 34,
		"tint": Color(1.0, 0.92, 0.82),
		"level": 6,
		"role": "fire from range - the one that punishes standing in the open",
	},
	{
		"sheet": "f6_seismicelemental",
		"name": "Seismic Elemental",
		"kind": KIND_BRUTE,
		"hp": 60,
		"tint": Color(1.0, 0.96, 0.86),
		"level": 6,
		"role": "heavy shaker - slow, but every step is a hit you feel",
	},
	{
		"sheet": "f5_tier2general",
		"name": "Tier 2 General",
		"kind": KIND_WALKER,
		"hp": 46,
		"tint": Color.WHITE,
		"level": 7,
		"role": "armoured commander - a walking wall for the horde to hide behind",
	},
	{
		"sheet": "f5_vindicator",
		"name": "Vindicator",
		"kind": KIND_RUNNER,
		"hp": 30,
		"tint": Color(0.90, 1.0, 0.94),
		"level": 7,
		"role": "fast green-flame skirmisher - closes the gap before you reload",
	},
]


## Every creature that can be spawned, in level order.
static func enemies_for_level(level_number: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in ROSTER:
		if String(entry["kind"]) == "":
			continue
		if int(entry["level"]) <= level_number:
			out.append(entry)
	return out


## The roster entry for a sheet name, or an empty dictionary.
static func entry_for_sheet(sheet: String) -> Dictionary:
	for entry in ROSTER:
		if String(entry["sheet"]) == sheet:
			return entry
	return {}


## The enemy scene a roster entry builds from.
static func scene_for(entry: Dictionary) -> PackedScene:
	var kind := String(entry.get("kind", ""))
	if not KIND_SCENES.has(kind):
		return null
	return load(KIND_SCENES[kind]) as PackedScene
