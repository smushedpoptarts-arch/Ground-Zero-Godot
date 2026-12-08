# Ground Zero — Weapons

One page. Everything about the guns, in one place. Numbers here are read
straight out of the code, so if the code changes this page is out of date.

Last written: this session.

---

## 1. The nine guns, as they are right now

Damage is per round. Rate is seconds between shots. Range is how far the
round travels, in pixels — the arena is 9000 x 9000 in survival.

| # | Gun | Damage | Rate | Range | Laser sight |
|---|-----|--------|------|-------|-------------|
| 0 | Rifle | 10 | 0.15s | 520 | yes, red |
| 1 | Shotgun | 20 | 0.55s | 360 | no |
| 2 | Rocket | 55 | 0.78s | 620 | no — wants target site |
| 3 | Flamethrower | 10 | 0.08s | 110 | no |
| 4 | Pistol | 26 | 0.32s | 480 | yes, pale blue |
| 5 | SMG | 5 | 0.065s | 380 | yes, amber |
| 6 | Sniper | 70 | 1.15s | 1400 | yes, near-white |
| 7 | Revolver | 34 | 0.42s | 460 | yes, orange |
| 8 | Grenade launcher | — | 0.95s | 560 | no — wants target site |

Which guns you start with: **Rifle, Shotgun, Rocket, Flamethrower, Pistol.**

Which ones the store unlocks:

| Gun | Survivor level | Cost |
|-----|----------------|------|
| SMG | 3 | 800 |
| Sniper | 5 | 1100 |
| Revolver | 7 | 1100 |
| Grenade launcher | 9 | 1800 |

---

## 2. What is BUILT and working

- **Nine guns** with the numbers above.
- **Per-gun weapon XP** in a run. Kills level the gun you are holding.
  Five levels. Damage and fire rate climb each level, pierce steps up.
- **Weapon wheel** — Q, or gamepad button 10. Ring of the guns you own.
- **Level-up upgrade cards**, stored per gun, so a card taken with the rifle
  belongs to the rifle.
- **Laser sight** on five guns. Length is the gun's real bullet reach.
- **Supply Cache store** — buy guns and kit with XP between runs.
- **Loadout screen** — opens when you start a run. One gun, one lethal
  (sparkler bombs), one tactical.

---

## 3. What is PLANNED, not built

These are Sam's design, written down so they stop getting lost.

- **Everything starts small and builds up.** No gun is amazing at the start.
  Range in particular starts short and you buy more of it.
- **Weapon mods.** Their job is to even things out — as upgrades push guns
  up, mods keep them fair and steady against each other.
- **Evolutions.** Guns turn into other guns.
- **Dual wield.** That is why there are two pistols: one in each hand.
- **Reload system.** Planned, never built.
- **Sniper zoom.** Picking up the sniper pulls the camera back so you see
  further, like a real scope. That zoom is what balanced its 1400 range.
- **Target site on rocket and grenade launcher.** A reticle at the impact
  point, not a straight line out.

---

## 4. What is BROKEN or missing

- **Sniper zoom is not in the project.** The camera is a plain `Camera2D` at
  zoom 1.1. Nothing in the code touches zoom except the shake script, and
  that only moves offset and rotation.
- **No evolution code.** Nothing anywhere in the scripts.
- **No mod slots.** The `weapon_mod` item in the store is a counter that
  nothing reads.
- **Tactical items don't work in a run.** Shield, cloak, drone, revive show
  as SLOTTED in the loadout but the player still reads "how many you own".
- **Lifesteal card is misfiled.** It sits in the gun-card list, so it resets
  per gun instead of stacking for the whole player like vitality and speed.
- **Sniper, SMG and revolver have no upgrade cards of their own.**
- **Flamethrower can be offered a fire-rate card**, which does not suit it.

---

## 5. Where the numbers live

| What | File |
|------|------|
| Damage, rate, range, which guns | `scripts/player_weapon.gd` |
| Weapon XP and levels | `scripts/weapon_levels.gd` |
| Upgrade cards and per-gun storage | `scripts/player_stats.gd` |
| Laser sight | `scripts/weapon_range_line.gd` |
| Store, unlocks, XP | `scripts/supply_cache.gd` |
| Loadout screen | `scripts/loadout_screen.gd` |
| Weapon wheel | `scripts/weapon_wheel.gd` |

---

## 6. Open questions

1. Sniper zoom strength: **0.72** (about 1.5x view) or **0.6** (about 1.8x)?
2. Does the laser sight need a tip dot, or a plain line?
3. For the new plan: which gun evolves into what?
