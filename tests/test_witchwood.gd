extends SceneTree
## godot --headless --path . -s tests/test_witchwood.gd
## The Witchwood arena: fair, walkable, solid. Then the wand testing mode.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.choose_arena(1)
	var began := Time.get_ticks_msec()
	game.practice()
	print("  arena and walking map ready in %d ms" % (Time.get_ticks_msec() - began))
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	me.set_physics_process(false)
	await create_timer(2.2).timeout

	var names := ["hut", "cauldron", "treehouse"]
	for i in 3:
		# The cauldron is solid, so each mage walks up to the near side of it.
		var near := Vector3(0, 0, 1.4) if i == 1 else Vector3.ZERO
		var a := _walk(game.arena.spawns[0], game.stands[i].global_position + near)
		var b := _walk(game.arena.spawns[1], game.stands[i].global_position - near)
		_check("%s is reachable and fair (%.1f m and %.1f m)" % [names[i], a, b], a > 0 and absf(a - b) < 0.7)

	# Make the bot really walk there.
	for i in 3:
		for s in game.stands:
			s.hold("")
		game.stands[i].hold("ice")
		bot.take_wand("")
		bot.reset_to(game.arena.spawns[1], PI)
		var start := Time.get_ticks_msec()
		while bot.wand == "" and Time.get_ticks_msec() - start < 9000:
			await physics_frame
		_check("bot walks to the %s wand (%.1f s)" % [names[i], (Time.get_ticks_msec() - start) / 1000.0], bot.wand == "ice")
	_check("bot is standing on the deck (%.2f m)" % bot.global_position.y, absf(bot.global_position.y - 3.4) < 0.15 and not bot.is_airborne())

	# Spells at height
	bot.set_physics_process(false)
	me.set_physics_process(true)
	me.jump_to(Vector3(11, 0.1, 6.5) * Vector3(1, 0, 1) + Vector3.UP * 1.6)
	await create_timer(0.6).timeout
	_check("standing on the ramp counts as ground (%.2f m)" % me.global_position.y, not me.is_airborne() and me.global_position.y > 1.0)
	bot.health = 100.0
	me.jump_to(Vector3(10.5, 0, 0))
	await _cast(me, "quake")
	_check("a quake below the deck misses a mage on it", bot.health == 100.0)
	me.jump_to(Vector3(10.5, 3.45, 2.2))
	await _cast(me, "fire_ring")
	await create_timer(0.1).timeout
	var zone: Zone = game._zones.values()[0]
	_check("ring of fire lies on the deck (%.2f m)" % zone.global_position.y, absf(zone.global_position.y - 3.4) < 0.05)
	game.server_remove_zone(zone.id)

	# Hut walls stop shots; the doorway and window do not.
	for shot: Array in [["wall", Vector3(-17.5, 0, 0.5), false], ["window", Vector3(-7.5, 0, 0), true], ["door", Vector3(-13, 0, 6), true]]:
		bot.global_position = Vector3(-12.2, 0, 0)
		bot.health = 100.0
		me.jump_to(shot[1])
		await _cast(me, "spark", bot.chest_position() + Vector3.UP * (0.35 if shot[0] == "window" else 0.0))
		await create_timer(0.5).timeout
		_check("shot through the %s %s" % [shot[0], "hits" if shot[2] else "is stopped"], (bot.health < 100.0) == shot[2])
	game.leave("")
	_check("leaving goes home", game.in_lair and game._arena_shown == Game.LAIR)

	# Wand testing mode
	await create_timer(0.2).timeout
	game.test_wands()
	me = game.local_player()
	bot = game.opponent_of(1)
	await create_timer(2.4).timeout
	var out := game.stands.map(func(s: WandStand) -> String: return s.wand)
	out.sort()
	_check("all seven wands are out", out == ["earth", "fire", "ice", "plant", "shadow", "wind", "zap"])
	var got := {}
	for i in 6:
		me.jump_to(game.stands[i].global_position)
		await create_timer(0.35).timeout
		if not game.stands[i].wand in me.slots:
			Input.action_press("swap")
			await create_timer(0.1).timeout
			Input.action_release("swap")
		for w in me.slots:
			got[w] = true
		got.erase("")
	_check("you can try every wand and the stands stay full", got.size() == 6 and not game.stands.any(func(s: WandStand) -> bool: return s.wand == ""))
	_check("the dummy stays put and has no wand", bot.wand == "" and bot.global_position.distance_to(bot.home) < 0.7)
	bot.push(Vector3(14, 3, 0))
	await create_timer(0.5).timeout
	var away := bot.global_position.distance_to(bot.home)
	await create_timer(2.5).timeout
	_check("shoved %.1f m, it walks back" % away, away > 1.5 and bot.global_position.distance_to(bot.home) < 0.8)
	game._server_damage(bot, 500.0)
	game._server_damage(me, 500.0)
	_check("a knockout does not end the test", game.round_active and bot.health == 100.0 and me.health == 100.0 and game.scores[1] == 0)
	game._toggle_dummy()
	me.jump_to(Vector3(0, 0, 9))
	me.wand = ""
	bot._bot_cast = 0.3
	var hit := false
	for i in 300:
		await physics_frame
		hit = hit or game._projectiles.size() > 0 or bot.mana < 99.0
	_check("the dummy fights back when asked", bot.wand != "" and hit)
	quit(1 if failed else 0)


func _walk(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(game.get_world_3d().navigation_map, from, to, true)
	if path.is_empty() or path[path.size() - 1].distance_to(to) > Player.GRAB_RANGE:
		return -1.0
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total


func _cast(who: Player, spell: String, target := Vector3.ZERO) -> void:
	await create_timer(0.4).timeout
	who.wand = Wands.holding(spell)
	who.mana = 100.0
	game.server_cast(who.peer_id, spell, target, 0.5)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
