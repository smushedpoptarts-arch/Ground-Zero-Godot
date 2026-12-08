# EMERALD DECAY — GROUND ZERO

A top-down survival shooter built in **Godot 4.7.2** (GL Compatibility renderer, GDScript).
Post-apocalyptic Seattle, roughly six months after the outbreak. You are a survivor with a
gun, a dash, and not nearly enough health.

This document is the complete project overview: every system, every rule, every number,
top to bottom. If it is in the game, it is described here.

---

## Table of Contents

1. [What this is](#1-what-this-is)
2. [Running the project](#2-running-the-project)
3. [Project layout](#3-project-layout)
4. [Autoloads (global singletons)](#4-autoloads-global-singletons)
5. [Game modes](#5-game-modes)
6. [Campaign — the 30 levels](#6-campaign--the-30-levels)
7. [Survival mode](#7-survival-mode)
8. [The player](#8-the-player)
9. [Weapons](#9-weapons)
10. [The upgrade card system](#10-the-upgrade-card-system)
11. [Enemies](#11-enemies)
12. [The world — town, river, terrain, breakables](#12-the-world--town-river-terrain-breakables)
13. [The Supply Cache (permanent store)](#13-the-supply-cache-permanent-store)
14. [Leveling and the XP economy](#14-leveling-and-the-xp-economy)
15. [Loadout screen](#15-loadout-screen)
16. [Death, checkpoints, and run end](#16-death-checkpoints-and-run-end)
17. [Audio and FX](#17-audio-and-fx)
18. [UI and theming](#18-ui-and-theming)
19. [Difficulty and the director](#19-difficulty-and-the-director)
20. [Leaderboards](#20-leaderboards)
21. [Input map](#21-input-map)
22. [Save data](#22-save-data)
23. [Design rules (non-negotiable)](#23-design-rules-non-negotiable)
24. [Known state / what is not built yet](#24-known-state--what-is-not-built-yet)

---

## 1. What this is

**Emerald Decay** is an *event*, not a franchise. It happened in a specific place, at a
specific time, on a specific date. Every Emerald Decay game is a **window** onto that event —
each one relays what was seen, heard, felt, smelled, tasted there.

Every entry shares the **survival spine** and each one **breaks a survivor convention** on
purpose. Ground Zero is the main project: a top-down arena shooter where the town is real
geometry, the buildings come apart, and the dead crawl out of graves.

---

## 2. Running the project

| | |
|---|---|
| Engine | Godot **4.7.2** stable, GL Compatibility |
| Language | GDScript (no C#, no GDExtension) |
| Main scene | `res://scenes/main_menu.tscn` |
| Game scene | `res://scenes/main.tscn` |
| Godot binary used | `C:/Users/Admin/Documents/Godot47/Godot_v4.7.2-stable_win64.exe` |
| User data | `%APPDATA%/Godot/app_userdata/Emerald Decay- Ground Zero Version 1.2/` |

The **main menu** is the entry point. Everything — campaign, survival, store, loadout —
starts there. `main.tscn` serves *both* game modes; `GameMode` picks which one builds.

---

## 3. Project layout

```
scripts/            90 GDScript files — all game logic
scenes/             game scenes (main, main_menu, player, projectiles, pickups)
scenes/enemies/     regular_enemy, ranged_enemy, runner_enemy, brute_enemy
scenes/ui/          hud, level_up_panel
assets/             tilesets, sprites, audio, shaders (all hand-picked / user-owned)
addons/             23 addons (BetterTerrain, godot_mcp_toolkit, free pixel effects)
audio/sfx/          sound effects
audio/music/        music tracks
```

Key scripts, by responsibility:

| File | Does |
|---|---|
| `level_manager.gd` | Builds a level: board size, city, river, spawners, objectives, timer. Holds the 30-level table. |
| `survival_mode.gd` | Survival waves, spawn ring, kill count, run end. |
| `city_builder.gd` | Generates the town: blocks, buildings, breakables, roads. |
| `river_builder.gd` | Generates the river and its collision. |
| `spawner_layout.gd` | Places grave spawners around the map; defines the 4 enemy types. |
| `enemy_spawner.gd` | One grave: spawns its type on an interval up to a cap. |
| `enemy_base.gd` / `enemy_ai.gd` | Enemy health, damage, and the ROAM → COMBAT state machine. |
| `player.gd` | Movement, dash, health, damage, permanent bonuses. |
| `player_weapon.gd` | Gun handling, loadout, firing, per-gun visuals. |
| `player_stats.gd` | The upgrade card pool, rarity weights, stat application. |
| `weapon_levels.gd` | Per-gun XP and gun levels. |
| `supply_cache.gd` | The permanent store: stock, prices, locks, survivor level. |
| `supply_cache_panel.gd` | The Supply Cache screen. |
| `loadout_screen.gd` | The Loadout screen. |
| `hud.gd` | In-run HUD, level-up panel, death screen, run banking. |
| `run_checkpoint.gd` | Survives the reload a death causes. |
| `game_mode.gd` | CAMPAIGN vs SURVIVAL flag. |
| `difficulty_manager.gd` | The director: scales pressure with the run. |

---

## 4. Autoloads (global singletons)

Twelve, in load order:

| Autoload | Purpose |
|---|---|
| `FXManager` | Screen shake, hit flashes, particles, pickup pings. |
| `DifficultyManager` | Run-wide pressure scaling. |
| `LeaderboardManager` | Run times, submission, formatting. |
| `GameUITheme` | Fonts, colours, control styling across every screen. |
| `BetterTerrain` | Addon: terrain rendering. |
| `Settings` | Player settings, persisted. |
| `MusicManager` | Track playback and crossfades. |
| `SoundManager` | SFX playback with pitch/volume variation. |
| `GameMode` | `mode` = CAMPAIGN or SURVIVAL. Read everywhere. |
| `MCPRuntimeServer` | Editor tooling bridge (dev only). |
| `SupplyCache` | The store, the survivor level, the saved gun. |
| `RunCheckpoint` | Which level a resume should load. |

---

## 5. Game modes

Two modes, **one scene**, chosen by `GameMode.mode` before the scene loads.

| | Campaign | Survival |
|---|---|---|
| Selected by | `StartButton` on the menu | `SurvivalButton` on the menu |
| Structure | 30 hand-tuned levels | Endless waves |
| Board | Per-level, 1240 → 7200 px | **9000 × 9000 px** |
| River | Per-level config | None |
| Spawners | Grave ring per level | Ring outside the camera |
| Weapon rule | Collect a loadout | **One gun. Pickups replace it.** |
| Scenery collision | Solid | **None — the arena is drawn, not built** |
| Ends when | Level 30 cleared, or you die | You die |

`RunCheckpoint.reset()` fires on **both** menu buttons, so a fresh run from the title always
starts clean. The checkpoint only survives the reload that a death causes.

---

## 6. Campaign — the 30 levels

Levels are data in `level_manager.gd` (`LEVELS[]`). Each entry sets the level's name, board
size, spawner count per type, and its own config.

| # | Name | | # | Name |
|---|---|---|---|---|
| 1 | Ground Zero | | 16 | Alki Beach |
| 2 | Outskirts | | 17 | The Duwamish |
| 3 | The Boneyard | | 18 | Georgetown |
| 4 | Deep Decay | | 19 | Beacon Hill |
| 5 | Ground Zero Reclaimed | | 20 | Columbia City |
| 6 | Ashfall | | 21 | Rainier Valley |
| 7 | The Rotting Quarter | | 22 | The International District |
| 8 | Dead Mile | | 23 | Pioneer Square Underground |
| 9 | Emerald Tomb | | 24 | Westlake |
| 10 | Ground Zero: The Last Block | | 25 | Pike Place |
| 11 | The Ship Canal | | 26 | The Waterfront |
| 12 | Gas Works | | 27 | Belltown |
| 13 | Fremont Bridge | | 28 | Seattle Center |
| 14 | Ballard Locks | | 29 | The Needle |
| 15 | Discovery Park | | 30 | The Frequency |

**Rules:**

- Health is **full at the start of every level**, level 1 included, and refilled on clear.
- Clearing a level sets the checkpoint to the **next** level. Level 1 does too.
- Dying on any level shows the death screen, level 1 included. No special cases.
- The run ends after level 30. Clearing it banks XP and shows "All 30 Levels Cleared".

---

## 7. Survival mode

- **Board:** 9000 × 9000 px. Seed `90210`. No river.
- **Waves:** `wave_seconds = 45.0` per wave. Every wave start flashes a `WAVE N` banner.
- **Spawn ring:** enemies arrive ~900 px off-camera, all around you.
- **Aggro:** `SURVIVAL_SIGHT = 12000.0` — larger than the whole arena, so anything on the
  board can find you. `lose_sight_time = 12.0`. Every spawn is alerted to your position on
  arrival; nobody stands around.
- **Collision:** the arena is **not solid**. Buildings, props, and grave spawners are drawn
  but sit on collision layer 0. You cannot be walled in, and nothing blocks a sight line.
  Two mechanisms enforce it: `city_builder.collisions_enabled = false`, plus
  `SupplyCache.survival_board` which every breakable checks on `_ready()`, plus a post-build
  sweep in `level_manager._strip_world_collisions()` that zeroes the layer on every
  StaticBody2D under City / River / Environment / Spawners.
- **Weapon rule:** you carry **one** gun. Picking up a different one replaces it. The gun you
  put down keeps the level it earned, so swapping back is never a punishment.
- **Ends:** when you die. The death screen shows time survived, wave, kills, and XP banked.

---

## 8. The player

| Stat | Behaviour |
|---|---|
| Health | Full at every level start; refilled on level clear |
| Dash | Cooldown reduced by the Quick Feet store item (6% per copy) |
| Speed | Base, plus Broken-In Boots (+3% each) |
| Damage taken | Reduced by shields (each shield soaks one hit) |
| Permanent bonuses | Applied from `SupplyCache` at run start via `_apply_permanent_bonuses()` |
| Pickup range | Pulls XP orbs in; extended by the `pickup` card |
| Revive | Adrenaline Shot gives one comeback per run at half health |

Collision: player mask `28`, layer default `1`. Group: `player`.

---

## 9. Weapons

Nine guns, `player_weapon.gd` `enum Type`:

| Type | Name | Notes |
|---|---|---|
| `RIFLE` | Assault Rifle | Default. Benefits from multishot, pierce, ricochet. |
| `SHOTGUN` | Shotgun | Pellet cone; extra pellets and tighter choke cards. |
| `ROCKET` | Rocket Launcher | Splash; cluster bombs and bigger blast cards. |
| `FLAMETHROWER` | Flamethrower | Cone; reach, width, and clinging flame cards. |
| `PISTOL` | 50-Cal Desert Eagle | Ricochet rounds and dual wield cards. |
| `SMG` | Compact SMG | **Store unlock — survivor Lv 3, 800 XP** |
| `SNIPER` | Bolt Sniper | **Store unlock — survivor Lv 5, 1100 XP** |
| `REVOLVER` | Heavy Revolver | **Store unlock — survivor Lv 7, 1100 XP** |
| `GRENADE` | Grenade Launcher | **Store unlock — survivor Lv 9, 1800 XP** |

- Rifle, Shotgun, Rocket and Flamethrower are **always** available.
- Each gun carries its **own level**, tracked in `weapon_levels.gd`. A gun you put down keeps
  its level.
- **Pickups:** `weapon_pickup.gd` calls `equip()` on contact. In campaign that adds to the
  loadout; in survival it replaces what you hold.
- **Weapon wheel:** `weapon_wheel.gd`, opened with `weapon_swap` (Q / gamepad button 10).
  It lays out every gun in `owned`. Always available, both modes.
- The dev weapon rack (`dev_weapon_rack.gd`) places one of each gun in a ring for testing.
  **It is currently disabled** (`enabled = false` in `main.tscn`).

---

## 10. The upgrade card system

Level-ups offer three cards from a weighted pool (`player_stats.gd` `UPGRADE_POOL`).

**Rarity weights:** Common **72**, Rare **22**, Legendary **6**.

### Common
| Card | Effect |
|---|---|
| +35% Damage | Everything you fire hits harder |
| +30% Fire Rate | Shoot noticeably faster |
| +1 Pierce | Bullets pass through one more enemy |
| +30% Bullet Size | Bigger bullets, easier to land |
| +25 Max HP | Raise health cap and heal 25 |
| +15% Move Speed | Outrun the horde |

### Rare
| Card | Effect |
|---|---|
| Ricochet | Rifle rounds bounce to more targets, softer each hop |
| +15% Crit Chance | Hits can double for 2× damage |
| +3 Lifesteal | Every hit heals you 3 HP |
| +30% XP Gain | Level up much faster |
| +60 Pickup Range | Pull XP orbs in from further |
| +1 Bullet | Rifle fires an extra shot |
| +2 Pellets | Shotgun throws two more pellets |
| Tighter Choke | Shotgun cone narrows, more hits land |
| Bigger Blast | Rocket splash reaches further and bites harder |

### Legendary
| Card | Effect |
|---|---|
| Cluster Bombs | The rocket throws three bomblets when it goes off |
| +25% Flame Reach | The flamethrower throws further |
| Ricochet Rounds | Eagle rounds bounce on to the next target |
| Dual Wield | A second Eagle: every trigger pull fires from both hands |
| Wider Flame | The flamethrower's cone opens up and burns more screen |
| Clinging Flame | Burning sticks around longer |

Cards that do not apply to the gun in your hands are still offered — take them for the gun
you plan to pick up.

---

## 11. Enemies

Four types, defined in `spawner_layout.gd` `SPAWNER_DEFS`:

| Type | Base HP | Spawn interval | Max alive | Spawn radius | Min player distance |
|---|---|---|---|---|---|
| **Regular** | 30 | 4.0 s | 4 | 90 px | 240 px |
| **Ranged** | 30 | 5.5 s | 3 | 90 px | 240 px |
| **Runner** | 20 | 4.5 s | 3 | 95 px | 220 px |
| **Brute** | 50 | 8.0 s | 2 | 85 px | 260 px |

**Graves.** Each spawner is a grave in the ground. It stays until destroyed. Killing a grave
removes that spawn point for the rest of the level.

**AI** (`enemy_ai.gd`): a `ROAM → COMBAT` state machine. Entering COMBAT requires a
line-of-sight raycast on `ENVIRONMENT_MASK` (16) **and** the player within `sight_range`
(base 280, raised to 12000 in survival). `proximity_aggro_range` also triggers it.
`lose_sight_time` decides when it gives up.

**Collision:** enemies are layer 4, mask 21.

---

## 12. The world — town, river, terrain, breakables

**City** (`city_builder.gd`) — blocks, buildings, roads, props. `collisions_enabled` decides
whether buildings get a `StaticBody2D` at all, and whether props are solid. Survival sets it
false.

**River** (`river_builder.gd`) — per-level config. `clear_collision()` removes its bodies.
Survival passes no river key, so the river is gone entirely.

**Breakables** (`gradual_breakable.gd`) — buildings and props break **in pieces**. A hit chips
the nearest shards off; the piece detaches as a `RigidBody2D` and drifts. When every shard is
off, it is gone. Groups: `breakable`. Rocket, grenade and flame jet all query the
`breakable` group for damage.

**Scenery layers:** `ENVIRONMENT_LAYER = 16`, `WORLD_LAYER` for the river. Bullets and
sight rays read layer 16.

---

## 13. The Supply Cache (permanent store)

Opened from the main menu. Saved to `user://cache.cfg`. **Never reset by dying.**

Two currencies/values drive it:

- **`scrap`** — XP earned in a run, banked when the run ends. This is what you spend.
- **`survivor_level`** — permanent. Never goes down.

**Price scaling:** each copy owned multiplies the price by **1.45×**. Every item has a `max`.

**Locking:** everything below the first block starts locked. A locked item shows as **`???`**
with a silhouette and the line **"Unlocks at survivor level N"** — the level is visible, the
item is not. Unlock levels are explicit where set; otherwise a ladder walks down the list
from Lv 2.

### Stock

| Item | Effect | Cost | Max | Unlock |
|---|---|---|---|---|
| Field Dressing | +10 starting max HP, permanently | 120 | 10 | — |
| Loaded Rounds | +4% damage with every gun | 150 | 12 | — |
| Broken-In Boots | +3% movement speed | 130 | 8 | — |
| Sparkler Crate | +1 sparkler bomb at the start of every run | 200 | 6 | — |
| Quick Feet | Dash comes back 6% sooner | 180 | 6 | — |
| Riot Shield | A shield that soaks one hit, one more each time | 400 | 3 | — |
| Rot Aura | Aura slot unlocked: burns whatever stands near you | 600 | 1 | — |
| Field Notes | +5% XP from everything | 160 | 8 | — |
| Adrenaline Shot | Come back once per run with half health | 900 | 2 | — |
| Spotter Drone | A drone that follows you and fires on its own | 1400 | 3 | Lv 4 |
| Fog Cloak | The horde loses you for two seconds after a hit | 1200 | 2 | Lv 6 |
| Weapon Mod Kit | One extra mod slot on every gun you carry | 1600 | 3 | Lv 8 |
| Unlock: Compact SMG | The SMG can be chosen at the start of a run | 800 | 1 | Lv 3 |
| Unlock: Bolt Sniper | The sniper can be chosen at the start of a run | 1100 | 1 | Lv 5 |
| Unlock: Heavy Revolver | The revolver can be chosen at the start of a run | 1100 | 1 | Lv 7 |
| Unlock: Grenade Launcher | The grenade launcher can be chosen at the start of a run | 1800 | 1 | Lv 9 |
| Sparkler Bundle | +3 sparkler bombs at the start of every run | 700 | 3 | Lv 2 |

The store screen (`supply_cache_panel.gd`) is built in code, sits over the menu at
`z_index = 100`, and adds a row per stock entry — name, detail, `owned / max`, and a buy
button. Adding an item means adding one dict to `SupplyCache.STOCK`.

---

## 14. Leveling and the XP economy

The rule, exactly:

1. **XP picked up in a run** fills the **run-level bar** *and* counts toward the
   **permanent player level**.
2. At **run end**, the run's XP becomes **spendable currency** (scrap) in the Supply Cache.
3. The **permanent level never goes down**.

**Payout formula** (`supply_cache.payout_for`):

```
scrap = level_reached × 60 + kills × 3 + bosses × 250
```

**Permanent level curve** (`xp_for_next_level`):

```
600 × 1.35 ^ (survivor_level − 1)
```

`bank_run(level_reached, kills, bosses)` adds the payout to `scrap` **and** to `survivor_xp`,
then loops the curve until `survivor_xp` no longer covers the next level, incrementing
`survivor_level` each time. It saves immediately and emits `changed`.

**Banking fires on all three endings:**

| Ending | Where | Level counted |
|---|---|---|
| Campaign cleared | `hud._on_run_completed()` | the level reached |
| Campaign death | `hud._on_player_died()` | `LevelManager.current_level` |
| Survival death | `hud._on_survival_ended()` | the wave reached |

So **every run is worth playing**, win or lose.

---

## 15. Loadout screen

Opened from the main menu, directly under **SUPPLY CACHE**. Built in code
(`loadout_screen.gd`), same visual language as the store.

- Lists **all nine guns**.
- Unlocked guns show name, **DMG / RANGE / RATE** and an **EQUIP** button.
- The one you carry shows **EQUIPPED**.
- Locked guns show **`???`** and **"Unlocks at survivor level N"**, read straight from the
  store's own stock entries — so the two screens can never disagree.
- The pick is saved as `chosen_weapon` in `cache.cfg`.
- `player_weapon.setup()` starts every run with `SupplyCache.starting_weapon()`, which falls
  back to the rifle if the saved pick is no longer allowed.

---

## 16. Death, checkpoints, and run end

**Death:** the game pauses, the run is over, and the end screen appears with the message and
the XP banked. Two choices: **RESUME FROM LAST CHECKPOINT** or **QUIT TO MAIN MENU**.

**Checkpoint** (`run_checkpoint.gd`): holds the level a resume should load. Set to the
**next** level on clear. Cleared by `reset()` whenever a run is started from the menu.

**Resume** reloads the checkpointed level with full health.

---

## 17. Audio and FX

- **`SoundManager`** — one place for every SFX. `play(id, volume_db, pitch)`. Registered
  sounds include `xp_pickup`, `weapon_pickup`, `ui_hover`, `ui_click`, `click`.
- **`MusicManager`** — `play(track, fade)`. Menu uses `menu`, gameplay uses `game`.
- **`FXManager`** — screen shake, hit flashes, particles, pickup pings. Enemies, bullets and
  impacts all route through it.

---

## 18. UI and theming

`GameUITheme` is applied to the whole tree (`GameUITheme.apply_to_tree(self)`) and owns:

- `FONT_DISPLAY` (titles, Creepster), body font for everything else
- Colour constants: `C_DANGER`, and the palette used across HUD and menus

Screens are built in code where possible so layout does not depend on scene files:
Supply Cache, Loadout, HUD banners, level-up panel, end screen.

---

## 19. Difficulty and the director

`DifficultyManager` is a run-wide director: it scales pressure as the run goes on rather than
using a flat multiplier. Every enemy and spawner reads it.

---

## 20. Leaderboards

`LeaderboardManager` records run times. `submit_run(name, seconds, completed)` on a clear;
`format_time(seconds)` renders `mm:ss` for every screen that shows a time.

---

## 21. Input map

| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| Move | WASD | Left stick |
| Aim | Mouse | Right stick |
| Fire | Left mouse | Right trigger |
| Dash | **Space** | B / button 1 |
| **Weapon swap / wheel** | **Q** | **Button 10** |
| Interact / confirm | Enter, A | A |

---

## 22. Save data

| File | Contents |
|---|---|
| `user://cache.cfg` | `scrap`, `survivor_level`, `survivor_xp`, `chosen_weapon`, and every owned item count |
| `user://` settings | Written by `Settings` (audio, video, controls) |
| `user://` leaderboard | Written by `LeaderboardManager` |

`SupplyCache.save_cache()` / `load_cache()` read and write the `cache` and `owned` sections.
`reset_cache()` wipes scrap, level, XP, the chosen gun, and every purchase — only on an
explicit, confirmed request from the shop.

---

## 23. Design rules (non-negotiable)

These are the rules this project is built to. They are not suggestions.

1. **No drawn or generated assets.** No `_draw` art, no AI-generated art, no programmatic
   placeholder art. Art comes from the user's own drawings and their own files. If an asset is
   missing, it stays missing until the user supplies it.
2. **Change only what was asked for.** One named change per pass. Do not touch the camera or
   its zoom, do not change sprite or scene scales, do not "fix" anything unnamed — not even as
   a side effect.
3. **Verbal plan first, then run.** Every change is described before it is made, then approved,
   then made. Nothing happens unannounced.
4. **Say what is missing, plainly.** No silently skipping a broken thing. The user cannot learn
   what is going on if things happen quietly.
5. **The GDDs are loose.** Emerald Decay is not built to match a document. A difference from a
   GDD is not a bug.
6. **Emerald Decay is an event, not a product.** Every game is a window onto it. No single canon
   GDD is possible, and none is attempted.

---

## 24. Known state / what is not built yet

**Working:**

- 30-level campaign with checkpointing, death, resume, and full-health-per-level
- Survival mode: endless waves, off-camera spawn ring, universal aggro, non-solid arena
- Nine guns with per-gun XP, gun levels 1→5, per-gun damage / rate / pierce growth
- Weapon wheel: every gun in the loadout on a ring, with stats per slot
- Upgrade cards with three rarity tiers and weighted rolls
- Breakable buildings and props that come apart in shards
- Supply Cache store: 17 items, price scaling, survivor-level locking with `???` reveals
- Permanent leveling, XP banking on all three endings
- Loadout screen with store-gated gun selection
- Leaderboards, settings, music, SFX, FX

**Not built yet:**

- The loadout **slot** wheel (grenade + item slots beside the guns). Today's wheel is a
  gun wheel: every gun in `owned`, on a ring, with its stats.
- Mod slots on guns (`bonus_mod_slots()` exists and is purchasable; nothing consumes it yet)
- Campaign-specific weapon rules (campaign still collects a loadout)
- Weapon XP is per-run: a gun's level is earned inside the run and starts fresh next run

---

*Emerald Decay — Ground Zero. A window onto the event.*
