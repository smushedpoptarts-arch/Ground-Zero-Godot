extends Node

## THE SUPPLY CACHE. The shop between runs.
##
## XP earned in a run is CURRENCY. What you collect during a run is banked when
## the run ends, win or lose, and spent here. So a run that dies on level 12
## still bought you something.
##
## Stock is gated by the survivor's PERMANENT level. Levelling the survivor
## permanently unlocks what the shop is willing to sell, so the store grows as
## the player does: bombs and boots first, drones and cloaks much later.
##
## What is for sale is deliberately small and permanent. Nothing here is a big
## jump — five percent here, one extra bomb there — because a shop that sells
## power cheaply turns the game into a grind. The point is that the numbers
## creep up while the player's hands get better.
##
## Saved to user://cache.cfg. Nothing here is ever reset by dying.

signal changed

const SAVE_PATH := "user://cache.cfg"

## One entry per thing for sale.
##   id        saved key
##   label     what the shop calls it
##   detail    the one line under it
## Which slot an item goes in, when the player carries it. One item per slot
## per run. "" means the item is not carried at all: it is a permanent unlock.
const SLOT_LETHAL := "lethal"
const SLOT_TACTICAL := "tactical"

##   cost      scrap for the FIRST one; each repeat costs more
##   max       how many can ever be bought
##   kind      what it does, read by _apply()
##   slot      lethal or tactical: the slot it can be carried in. Omitted for
##             items that are permanent unlocks rather than kit.
const STOCK: Array[Dictionary] = [
	{"id": "vitality", "label": "Field Dressing", "detail": "+10 starting max HP, permanently",
		"cost": 120, "max": 10, "kind": "max_hp"},
	{"id": "damage", "label": "Loaded Rounds", "detail": "+4% damage with every gun",
		"cost": 150, "max": 12, "kind": "damage"},
	{"id": "speed", "label": "Broken-In Boots", "detail": "+3% movement speed",
		"cost": 130, "max": 8, "kind": "speed"},
	{"id": "sparkler", "label": "Sparkler Crate", "detail": "+1 sparkler bomb per level",
		"cost": 200, "max": 6, "kind": "sparkler", "slot": "lethal"},
	{"id": "dash", "label": "Quick Feet", "detail": "Dash comes back 6% sooner",
		"cost": 180, "max": 6, "kind": "dash"},
	{"id": "shield", "label": "Riot Shield", "detail": "A shield that soaks one hit, one more each time",
		"cost": 400, "max": 3, "kind": "shield", "slot": "tactical"},
	{"id": "aura", "label": "Rot Aura", "detail": "Burns whatever stands near you",
		"cost": 600, "max": 1, "kind": "aura", "slot": "tactical"},
	{"id": "xp", "label": "Field Notes", "detail": "+5% XP from everything",
		"cost": 160, "max": 8, "kind": "xp"},
	{"id": "revive", "label": "Adrenaline Shot", "detail": "Come back once per run with half health",
		"cost": 900, "max": 2, "kind": "revive", "slot": "tactical"},
	# ---- everything below unlocks as the survivor levels up permanently ----
	{"id": "drone", "label": "Spotter Drone", "detail": "A drone that follows you and fires on its own",
		"cost": 1400, "max": 3, "kind": "drone", "slot": "tactical", "unlock": 4},
	{"id": "cloak", "label": "Fog Cloak", "detail": "The horde loses you for two seconds after a hit",
		"cost": 1200, "max": 2, "kind": "cloak", "slot": "tactical", "unlock": 6},
	{"id": "weapon_mod", "label": "Weapon Mod Kit", "detail": "One extra mod slot on every gun you carry",
		"cost": 1600, "max": 3, "kind": "mod", "slot": "tactical", "unlock": 8},
	{"id": "gun_smg", "label": "Unlock: Compact SMG", "detail": "The SMG can be chosen at the start of a run",
		"cost": 800, "max": 1, "kind": "unlock_weapon", "unlock": 3},
	{"id": "gun_sniper", "label": "Unlock: Bolt Sniper", "detail": "The sniper can be chosen at the start of a run",
		"cost": 1100, "max": 1, "kind": "unlock_weapon", "unlock": 5},
	{"id": "gun_revolver", "label": "Unlock: Heavy Revolver", "detail": "The revolver can be chosen at the start of a run",
		"cost": 1100, "max": 1, "kind": "unlock_weapon", "unlock": 7},
	{"id": "gun_grenade", "label": "Unlock: Grenade Launcher", "detail": "The grenade launcher can be chosen at the start of a run",
		"cost": 1800, "max": 1, "kind": "unlock_weapon", "unlock": 9},
	{"id": "bomb_bundle", "label": "Sparkler Bundle", "detail": "+3 sparkler bombs per level",
		"cost": 700, "max": 3, "kind": "sparkler", "slot": "lethal", "unlock": 2},
]

## Total XP ever earned, and XP not yet spent. `scrap` keeps the old name so
## nothing else that reads it breaks; it is XP.
var scrap: int = 0
## Permanent survivor level. Earned by playing, never reset by dying.
var survivor_level: int = 1
## XP banked toward the next permanent level.
var survivor_xp: int = 0
var owned: Dictionary = {}
## The item carried in each slot, or "" when the slot is empty. One item per
## slot: putting one in clears whatever was there. Saved, so the kit survives a
## restart, and cleared when a run begins.
var loadout_items: Dictionary = {}


## Which slot an item goes in ("lethal", "tactical"), or "" for items that are
## permanent unlocks rather than kit.
func slot_of(id: String) -> String:
	var entry := _entry(id)
	return String(entry.get("slot", ""))


## The item in a slot, or "" when it is empty.
func equipped_in(slot: String) -> String:
	for id in loadout_items:
		if slot_of(String(id)) == slot:
			return String(id)
	return ""


## Name of the item in a slot, for the loadout screen's summary line.
func slot_label(slot: String) -> String:
	var id := equipped_in(slot)
	if id == "":
		return "%s: empty" % slot.capitalize()
	var entry := _entry(id)
	return "%s: %s" % [slot.capitalize(), String(entry.get("label", id))]


## Put an owned item in its slot. Returns false if it is not owned, or if the
## item has no slot to go in.
func equip_item(id: String) -> bool:
	var slot := slot_of(id)
	if slot == "" or count(id) <= 0:
		return false
	# One per slot: clear whatever was there first.
	loadout_items.clear() if slot == "" else loadout_items.erase(equipped_in(slot))
	loadout_items[id] = 1
	save_cache()
	changed.emit()
	return true


## Empty a slot.
func clear_slot(slot: String) -> void:
	var id := equipped_in(slot)
	if id == "":
		return
	loadout_items.erase(id)
	save_cache()
	changed.emit()
## True while the player is on a survival board. Scenery asks this before it
## makes itself solid, because the arena has no map of its own yet and nothing
## on it may block the player. Set by LevelManager.start_survival().
static var survival_board: bool = false
## Which gun the player starts a run with, as player_weapon.gd's Type. The
## rifle is the fallback, so a fresh save always has something to fire.
var chosen_weapon: int = 0


func _ready() -> void:
	survival_board = false
	load_cache()


## ---- the loadout: what this run carries -----------------------------------

## How many of an item are packed for the next run.
func carried(id: String) -> int:
	return int(loadout_items.get(id, 0))


## Total XP the player has to spend.
func spendable() -> int:
	return scrap


## The run has begun: the kit is spent. Everything packed is now the run's,
## and the next run starts from an empty pack.
func consume_loadout() -> Dictionary:
	var taken := loadout_items.duplicate()
	loadout_items.clear()
	save_cache()
	changed.emit()
	return taken


## How many of an item the player owns.
func count(id: String) -> int:
	return int(owned.get(id, 0))


## Price of the next one, going up with every copy already owned.
func price(id: String) -> int:
	var entry := _entry(id)
	if entry.is_empty():
		return 0
	var base := int(entry["cost"])
	return int(round(float(base) * pow(1.45, float(count(id)))))


## What permanent level an item needs before it is even shown for sale.
##
## EVERYTHING starts locked. Stock with no level of its own is held back by the
## ladder below, which walks the list in order: the first item opens at Lv2, the
## next at Lv3, and so on, so the shelf fills as the survivor levels instead of
## the whole store being buyable from the first run.
func unlock_level(id: String) -> int:
	var entry := _entry(id)
	if entry.has("unlock"):
		return int(entry["unlock"])
	return _ladder_level(id)


## Position in the stock list -> the level it opens at. A handful of the
## first items still open at Lv1 so a first run has something to spend on.
const LADDER_START := 2


func _ladder_level(id: String) -> int:
	var order := 0
	for entry in STOCK:
		if String(entry["id"]) == id:
			return LADDER_START + order
		if not entry.has("unlock"):
			order += 1
	return LADDER_START + order


## TESTING SWITCH. While this is true every item is buyable and every gun is
## selectable, whatever the survivor level — but the level each one needs is
## still printed on screen, so the real ladder stays visible while testing.
## Turn it off to put the locks back.
@export var unlock_everything: bool = true


func is_unlocked(id: String) -> bool:
	if unlock_everything:
		return true
	return survivor_level >= unlock_level(id)


func can_buy(id: String) -> bool:
	var entry := _entry(id)
	if entry.is_empty():
		return false
	if not is_unlocked(id):
		return false
	if count(id) >= int(entry["max"]):
		return false
	return scrap >= price(id)


## XP banked toward the next permanent level. Same curve shape as the run
## level, but far longer: this is meant to take many runs.
func xp_for_next_level() -> int:
	return int(round(600.0 * pow(1.35, float(survivor_level - 1))))


## A run has ended. Bank its XP, and level the survivor up as far as it goes.
## Returns how many permanent levels were gained.
func bank_run(level_reached: int, kills: int, bosses: int) -> int:
	var earned := payout_for(level_reached, kills, bosses)
	scrap += earned
	survivor_xp += earned
	var gained := 0
	while survivor_xp >= xp_for_next_level():
		survivor_xp -= xp_for_next_level()
		survivor_level += 1
		gained += 1
	save_cache()
	changed.emit()
	return gained


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	scrap -= price(id)
	owned[id] = count(id) + 1
	save_cache()
	changed.emit()
	return true


## Scrap is paid in from a run. Always banked, never lost.
func earn(amount: int) -> void:
	if amount <= 0:
		return
	scrap += amount
	save_cache()
	changed.emit()


## ---- what the shop does to a run -------------------------------------------

func bonus_max_hp() -> float:
	return 10.0 * float(count("vitality"))

func bonus_damage() -> float:
	return 0.04 * float(count("damage"))

func bonus_speed() -> float:
	return 0.03 * float(count("speed"))

func bonus_xp() -> float:
	return 0.05 * float(count("xp"))

func bonus_sparklers() -> int:
	return count("sparkler")

func bonus_dash_reduction() -> float:
	return 0.06 * float(count("dash"))

func bonus_shields() -> int:
	return count("shield")

func has_aura() -> bool:
	return count("aura") > 0

func bonus_revives() -> int:
	return count("revive")

func bonus_drones() -> int:
	return count("drone")

func bonus_cloaks() -> int:
	return count("cloak")

func bonus_mod_slots() -> int:
	return count("weapon_mod")


## Which guns the player may start a run with. The rifle, shotgun, rocket and
## flamethrower are always there; the rest are bought.
func weapon_unlocked(weapon_type: int) -> bool:
	if unlock_everything:
		return true
	match weapon_type:
		5:
			return count("gun_smg") > 0
		6:
			return count("gun_sniper") > 0
		7:
			return count("gun_revolver") > 0
		8:
			return count("gun_grenade") > 0
		_:
			return true


## How much a run is worth. Paid when it ends, however it ends.
func payout_for(level_reached: int, kills: int, bosses: int) -> int:
	return level_reached * 60 + kills * 3 + bosses * 250


func _entry(id: String) -> Dictionary:
	for e in STOCK:
		if String(e["id"]) == id:
			return e
	return {}


## ---- saving ----------------------------------------------------------------

func save_cache() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("cache", "scrap", scrap)
	cfg.set_value("cache", "survivor_level", survivor_level)
	cfg.set_value("cache", "survivor_xp", survivor_xp)
	cfg.set_value("cache", "chosen_weapon", chosen_weapon)
	for id in owned:
		cfg.set_value("owned", String(id), int(owned[id]))
	# The pack is rebuilt every run, but it is saved so a crash does not eat it.
	if cfg.has_section("loadout"):
		cfg.erase_section("loadout")
	for id in loadout_items:
		cfg.set_value("loadout", String(id), int(loadout_items[id]))
	cfg.save(SAVE_PATH)


func load_cache() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	scrap = int(cfg.get_value("cache", "scrap", 0))
	survivor_level = int(cfg.get_value("cache", "survivor_level", 1))
	survivor_xp = int(cfg.get_value("cache", "survivor_xp", 0))
	chosen_weapon = int(cfg.get_value("cache", "chosen_weapon", 0))
	owned.clear()
	if cfg.has_section("owned"):
		for key in cfg.get_section_keys("owned"):
			owned[key] = int(cfg.get_value("owned", key, 0))
	loadout_items.clear()
	if cfg.has_section("loadout"):
		for key in cfg.get_section_keys("loadout"):
			loadout_items[key] = int(cfg.get_value("loadout", key, 0))


## Only for a deliberate reset, which the shop asks about before doing.
func reset_cache() -> void:
	scrap = 0
	survivor_level = 1
	survivor_xp = 0
	chosen_weapon = 0
	owned.clear()
	loadout_items.clear()
	save_cache()
	changed.emit()


## Set the gun a run starts with, if it is one the player may carry.
func choose_weapon(weapon_type: int) -> bool:
	if not weapon_unlocked(weapon_type):
		return false
	chosen_weapon = weapon_type
	save_cache()
	changed.emit()
	return true


## The gun a run should start with. Falls back to the rifle if the saved pick
## is somehow not allowed any more.
func starting_weapon() -> int:
	if weapon_unlocked(chosen_weapon):
		return chosen_weapon
	return 0
