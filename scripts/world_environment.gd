extends Node2D

const BreakableBuilder = preload("res://scripts/breakable_builder.gd")

# Block centers aligned to road grid (see town_infrastructure.gd).
# Main street y=0, north st y=-180, south st y=180, cross x=-320,0,320


func _ready() -> void:
	z_index = -10
	var rng_seed := 1000
	for entry in _town_layout():
		var item := _create(entry["type"], rng_seed)
		_spawn(item, entry["pos"], entry.get("scale", 1.5), entry["name"])
		rng_seed += 1


func _create(type: String, rng_seed: int) -> StaticBody2D:
	match type:
		"house": return BreakableBuilder.create_house(rng_seed)
		"building": return BreakableBuilder.create_building(rng_seed)
		"shed": return BreakableBuilder.create_shed(rng_seed)
		"wall": return BreakableBuilder.create_wall(rng_seed)
		"crate": return BreakableBuilder.create_crate(rng_seed)
		"barrel": return BreakableBuilder.create_barrel(rng_seed)
		"car": return BreakableBuilder.create_car(rng_seed)
	return null


func _spawn(item: StaticBody2D, spawn_pos: Vector2, scale_factor: float, item_name: String) -> void:
	if item == null:
		return
	item.name = item_name
	add_child(item)
	item.global_position = spawn_pos
	item.scale = Vector2(scale_factor, scale_factor)


func _town_layout() -> Array[Dictionary]:
	return [
		# ---- North row (above north street, below railroad) ----
		{"type": "building", "name": "Market", "pos": Vector2(-440, -270), "scale": 1.55},
		{"type": "house", "name": "HouseNW", "pos": Vector2(-160, -255), "scale": 1.45},
		{"type": "house", "name": "HouseN", "pos": Vector2(160, -255), "scale": 1.45},
		{"type": "building", "name": "Clinic", "pos": Vector2(440, -270), "scale": 1.55},

		# ---- South row (below south street) ----
		{"type": "building", "name": "Warehouse", "pos": Vector2(-440, 270), "scale": 1.55},
		{"type": "house", "name": "HouseSW", "pos": Vector2(-160, 255), "scale": 1.45},
		{"type": "house", "name": "HouseS", "pos": Vector2(160, 255), "scale": 1.45},
		{"type": "shed", "name": "ShedSE", "pos": Vector2(440, 265), "scale": 1.35},

		# ---- Mid blocks (between north/south streets and main) ----
		{"type": "shed", "name": "ShedNW", "pos": Vector2(-440, -90), "scale": 1.35},
		{"type": "shed", "name": "ShedNE", "pos": Vector2(440, -90), "scale": 1.35},
		{"type": "shed", "name": "ShedSW", "pos": Vector2(-440, 90), "scale": 1.35},

		# ---- Parked along main street (on road shoulders) ----
		{"type": "car", "name": "CarWest", "pos": Vector2(-240, 52), "scale": 1.4},
		{"type": "car", "name": "CarEast", "pos": Vector2(240, -52), "scale": 1.4},

		# ---- Plaza corners (open center at 0,0) ----
		{"type": "crate", "name": "CratePlazaA", "pos": Vector2(-110, -95), "scale": 1.25},
		{"type": "crate", "name": "CratePlazaB", "pos": Vector2(110, 95), "scale": 1.25},
		{"type": "barrel", "name": "BarrelPlazaA", "pos": Vector2(105, -100), "scale": 1.25},
		{"type": "barrel", "name": "BarrelPlazaB", "pos": Vector2(-105, 100), "scale": 1.25},

		# ---- Station area (near railroad east) ----
		{"type": "crate", "name": "CrateStationA", "pos": Vector2(320, -310), "scale": 1.25},
		{"type": "crate", "name": "CrateStationB", "pos": Vector2(400, -305), "scale": 1.25},
		{"type": "barrel", "name": "BarrelStation", "pos": Vector2(360, -320), "scale": 1.25},

		# ---- Town entry walls on west/east outer roads ----
		{"type": "wall", "name": "WallWest", "pos": Vector2(-520, 0), "scale": 1.4},
		{"type": "wall", "name": "WallEast", "pos": Vector2(520, 0), "scale": 1.4},
	]
