extends SceneTree

## Headless check of the survival loop: kills credit, the 25-second tier clock,
## the boss arriving on time, its health pool taking half damage, enrage, the
## kill credit for it, and the next boss waiting out the gap before arriving.
##
## Run:  Godot --headless --path . --script res://dev_tools/survival_probe.gd

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS  ", label, "  ", detail)
	else:
		_fail += 1
		print("FAIL  ", label, "  ", detail)


func _run() -> void:
	root.get_node("GameMode").mode = 1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for i in 90:
		await process_frame

	var player = get_first_node_in_group("player")
	_check("player exists", player != null)
	var world = player.get_parent()
	var s = world.get_node_or_null("SurvivalMode")
	_check("survival node", s != null)
	var hud = get_first_node_in_group("hud")
	_check("hud exists", hud != null)
	_check("hud built a boss bar", hud != null and hud._boss_panel != null)
	_check("hud has _on_boss_health", hud != null and hud.has_method("_on_boss_health"))
	_check("hud has a tier label", hud != null and hud._tier_label != null)
	for c in s.boss_arrived.get_connections():
		print("   -> ", c.callable, " valid=", c.callable.is_valid())
	var gm = root.get_node_or_null("GameMode")

	# --- KILLS: one real enemy death must land on the counter exactly once.
	var kills0: int = s.kills
	var enemy: Node = load("res://scenes/enemies/regular_enemy.tscn").instantiate()
	enemy.global_position = player.global_position + Vector2(300, 0)
	world.get_node("Enemies").add_child(enemy)
	await process_frame
	enemy.health.take_damage(99999)
	await process_frame
	_check("a killed enemy counts once", s.kills == kills0 + 1, "%d -> %d" % [kills0, s.kills])
	await process_frame
	_check("the counter did not double count", s.kills == kills0 + 1, "kills=%d" % s.kills)
	_check("hud label follows it", hud.graves_label.text.contains("%d" % s.kills), hud.graves_label.text)

	# --- TIERS: force the clock to the edge and watch one step.
	var tier0: int = s.tier
	var hp0: float = s.tier_hp_step
	s._tier_timer = 0.01
	for i in 4:
		await process_frame
	_check("tier stepped", s.tier == tier0 + 1, "%d -> %d" % [tier0, s.tier])
	_check("tier label updated", hud._tier_label.text == "TIER %d" % s.tier, hud._tier_label.text)
	_check("tier timer re-armed", s._tier_timer > 20.0, "%.1f" % s._tier_timer)
	_check("hp step is 12%", is_equal_approx(hp0, 0.12), "%.2f" % hp0)

	# --- BOSS: jump the clock to its minute.
	var arrivals := [0]
	s.boss_arrived.connect(func(n, c): arrivals[0] += 1)
	s.elapsed = float(s.BOSS_TIMES[0]) + 1.0
	s._since_boss_death = s.boss_gap + 1.0
	for i in 30:
		await process_frame
	_check("boss arrived", arrivals[0] == 1 and s.boss_alive(), "arrivals=%d" % arrivals[0])
	_check("boss bar shown", hud._boss_panel.visible, hud._boss_name.text)

	var boss = s._boss
	var pool = boss.get_node_or_null("Health") if boss != null else null
	_check("boss uses the boss pool", pool != null and pool.get_script() != null \
		and String(pool.get_script().resource_path).ends_with("boss_health.gd"), \
		String(pool.get_script().resource_path) if pool != null else "no pool")
	if pool != null:
		var before: int = pool.current_health
		boss._materialising = false
		pool.take_damage(1000)
		_check("half damage", before - pool.current_health == 500, \
			"%d -> %d" % [before, pool.current_health])
		await process_frame
		_check("bar follows the pool", is_equal_approx(hud._boss_fill.scale.x,
			float(pool.current_health) / float(pool.max_health)), "%.3f" % hud._boss_fill.scale.x)

		# Enrage once, at half health.
		var enrages := [0]
		pool.enraged.connect(func(): enrages[0] += 1)
		pool.current_health = int(pool.max_health * 0.51)
		pool.take_damage(1000)
		_check("enrages at half", enrages[0] == 1 and boss.is_enraged(), "enrages=%d" % enrages[0])
		pool.current_health = int(pool.max_health * 0.4)
		pool.take_damage(1000)
		_check("enrages only once", enrages[0] == 1, "enrages=%d" % enrages[0])

		# --- BOSS KILL CREDIT and the next boss's gap.
		# One ordinary enemy is alive from earlier and may die in the same tick,
		# so the boss's own credit is counted, not the whole counter's jump.
		var kills_before_boss: int = s.kills
		var boss_kills := [0]
		s.boss_killed.connect(func(_n): boss_kills[0] += 1)
		pool.take_damage(pool.max_health * 4)
		await process_frame
		_check("boss kill counted", s.kills >= kills_before_boss + 1, \
			"%d -> %d" % [kills_before_boss, s.kills])
		_check("boss_killed fired once", boss_kills[0] == 1, "emitted=%d" % boss_kills[0])
		_check("bar hidden on the kill", not hud._boss_panel.visible)
		_check("boss cleared", not s.boss_alive())

		var arrivals_before: int = arrivals[0]
		s.elapsed = 99999.0
		for i in 10:
			await process_frame
		_check("next boss waits out the gap", arrivals[0] == arrivals_before, \
			"arrivals=%d" % arrivals[0])
		s._since_boss_death = s.boss_gap + 0.1
		for i in 10:
			await process_frame
		_check("next boss arrives after the gap", arrivals[0] == arrivals_before + 1,
			"arrivals=%d" % arrivals[0])
		var next_boss = s._boss
		var next_pool = next_boss.get_node_or_null("Health") if next_boss != null else null
		_check("next boss has a fresh pool", next_pool != null and next_pool.current_health == next_pool.max_health,
			"%s hp=%d" % [next_boss.boss_name, next_pool.max_health] if next_pool != null else "none")
		_check("next boss is not pre-enraged", next_pool != null and not next_pool.is_enraged())

	print("----")
	print("FAILURES: ", _fail)
	quit(1 if _fail > 0 else 0)
