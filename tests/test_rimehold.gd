extends SceneTree
## godot --headless --path . -s tests/test_rimehold.gd
## The Rimehold arena: fair, walkable and solid, and nobody falls off.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.choose_arena(3)
	game.enter_portal("duel")
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	me.set_physics_process(false)
	_check("the portal leads to Rimehold", game.arena is Rimehold)
	await create_timer(2.2).timeout

	var names := ["tower", "well", "walkway"]
	for i in 3:
		var a := _walk(game.arena.spawns[0], game.stands[i].global_position)
		var b := _walk(game.arena.spawns[1], game.stands[i].global_position)
		_check("%s is reachable and fair (%.1f m and %.1f m)" % [names[i], a, b], a > 0 and absf(a - b) < 0.7)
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
	_check("bot is standing on the walkway (%.2f m)" % bot.global_position.y, absf(bot.global_position.y - Rimehold.WALK) < 0.15 and not bot.is_airborne())

	bot.set_physics_process(false)
	me.set_physics_process(true)
	# Where you shoot from, where the other mage stands, and whether it should hit
	for shot: Array in [
			["tower wall", Vector3(-16.0, 0, 1.0), Vector3(-9.5, 0, 0.5), false],
			["tower door on the court", Vector3(-2, 0, 0), Vector3(-9.5, 0, 0), true],
			["tower door to the north", Vector3(-9.5, 0, 9), Vector3(-9.5, 0, 0), true],
			["arcade", Vector3(7.8, 0, 3.0), Vector3(12.5, 0, 3.0), true],
			["back of the cloister", Vector3(15.8, 0, 0), Vector3(11.5, 0, 0), false],
			["gate", Vector3(0, 0, 21), Vector3(0, 0, 9), true],
			["statue", Vector3(7.6, 0, 0), Vector3(3.2, 0, 0), false]]:
		bot.global_position = shot[2]
		bot.health = 100.0
		me.jump_to(shot[1])
		await _cast(me, "spark", bot.chest_position())
		await create_timer(0.8).timeout
		_check("a shot through the %s %s" % [shot[0], "hits" if shot[3] else "is stopped"], (bot.health < 100.0) == shot[3])
	# Nobody starts in, or gets stuck in, something solid
	for spot in game.arena.spawns + game.arena.stands:
		me.jump_to(spot + Vector3.UP * 0.05)
		await create_timer(0.3).timeout
		_check("there is room to stand at %s" % spot, me.global_position.distance_to(spot) < 0.12)
	# Off the edge, from everywhere: walking, and thrown high over the wall
	var lowest := 0.0
	var furthest := 0.0
	for i in 24:
		var way := Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0))
		for lift: float in [0.0, 6.0]:
			me.jump_to(game.arena.confine(way * 15.5) + Vector3.UP * (lift + 0.05))
			me.push(way * 25.0)
			for k in 120:
				me._move(way, 1.0 / 60.0)
				lowest = minf(lowest, me.global_position.y)
				furthest = maxf(furthest, me.global_position.distance_to(game.arena.confine(me.global_position)))
	_check("nobody falls off the rock (lowest %.2f m, %.2f m over the edge)" % [lowest, furthest], lowest > -0.05 and furthest < 0.01)
	# High places: you can stand there, and Blink takes you there from the last one
	var top := Rimehold.HALL + Vector3.UP * Rimehold.TOP
	var gallery := Rimehold.HALL + Vector3(5.45, Rimehold.GALLERY, 0)
	var high := {"gallery": [gallery], "tower top": [top + Vector3(3.2, 0, 0)], "gate": [Vector3(0, Rimehold.GATE, 17.5)], "other gate": [Vector3(0, Rimehold.GATE, -17.5)], "wall": [Vector3(17.3, 1.1, 0).rotated(Vector3.UP, 0.5)]}
	for i in 4:
		var floor_ := Rimehold.LOOKOUTS[i]
		high["lookout %d" % (i + 1)] = [floor_]
	me.set_physics_process(false)
	for what: String in high:
		var spot: Vector3 = high[what][0]
		me.velocity = Vector3.ZERO
		me.jump_to(spot + Vector3.UP * 0.1)
		for k in 60:
			me._move(Vector3.ZERO, 1.0 / 60.0)
		_check("you can stand on the %s (%.2f m)" % [what, me.global_position.y], absf(me.global_position.y - spot.y) < 0.5 and not me.is_airborne())
		# From all over the court and the walkway: is there a way to aim that takes you there?
		var from := 0
		for i in 25:
			var here := Vector3(12.0, Rimehold.WALK, 0) if i == 24 else Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0)) * (8.0 if i < 12 else 14.5)
			if here.distance_to(spot) > 20.0 or here.distance_to(Rimehold.HALL) < 5.6 or not me._fits(here):
				continue
			me.jump_to(here + Vector3.UP * 0.05)
			me.rotation.y = atan2(here.x - spot.x, here.z - spot.z)
			await physics_frame
			await physics_frame
			for k in 60:
				me.pivot.rotation.x = -0.1 + k / 59.0 * (Player.LOOK_UP + 0.1)
				me.camera.force_update_transform()
				var to := me.blink_target(20.0)
				if absf(to.y - spot.y) < 0.6 and Vector2(to.x - spot.x, to.z - spot.z).length() < 9.0 and me._fits(to):
					from += 1
					break
		_check("Blink takes you to the %s from %d places" % [what, from], from >= 2)
	me.pivot.rotation.x = 0.0
	# From up there in every direction: you come down somewhere you can walk, and are never stuck in the air
	var lost := []
	for what: String in high:
		for i in 12:
			var way := Vector3(sin(TAU * i / 12.0), 0, cos(TAU * i / 12.0))
			me.velocity = Vector3.ZERO
			me.jump_to(high[what][0] + Vector3.UP * 0.1)
			var jerk := 0.0
			for k in 260:
				var before := me.global_position
				me._move(way if k < 160 else Vector3.ZERO, 1.0 / 60.0)
				jerk = maxf(jerk, Vector2(me.global_position.x - before.x, me.global_position.z - before.z).length())
			if me.is_airborne() or me.global_position.y < -0.05 or jerk > 0.5:
				lost.append("%s %d: %s %.2f" % [what, i, me.global_position, jerk])
	_check("you can step off every high place, any way you like %s" % [lost], lost.is_empty())
	me.set_physics_process(true)
	# You are not safe up there: the bot finds a spot from where it can see you
	bot.set_physics_process(true)
	for spot: Vector3 in [top + Vector3(4.3, 0, 0), Rimehold.LOOKOUTS[0], Vector3(0, Rimehold.GATE, 17.5)]:
		me.jump_to(spot + Vector3.UP * 0.1)
		bot.reset_to(game.arena.spawns[1], PI)
		bot._bot_sees = spot
		var seen := 0
		for k in 80:
			await create_timer(0.1).timeout
			seen += 1 if bot._can_see(me.global_position + Player.HEAD) else 0
		_check("the bot can see you at %s (%d of 80 looks)" % [spot.snapped(Vector3.ONE * 0.1), seen], seen >= 30)
	bot.set_physics_process(false)
	me.jump_to(Vector3(0, 0, 14))
	for k in 600:
		me._move(Vector3(0, 0, 1), 1.0 / 60.0)
	_check("you can walk out over the bridge, to its end (%.1f m)" % me.global_position.z, me.global_position.z > 23.5 and me.global_position.z < 24.7 and absf(me.global_position.y) < 0.1)
	await _cast(me, "snapjaw", Vector3(0, 1, 60))
	_check("nothing is planted in thin air", game.arena.confine(game._zones.values()[-1].global_position).distance_to(game._zones.values()[-1].global_position) < 0.01)
	# The snowballs
	bot.jump_to(Vector3(0, 0, 2))
	me.jump_to(Vector3(0, 0, 9))
	bot.health = 100.0
	me.hold_item("snowball", 5)
	for i in 5:
		game.items.server_use(1, bot.chest_position())
		await create_timer(0.6).timeout
		bot.jump_to(Vector3(0, 0, 2))
	_check("five snowballs, and they slow (%.0f health left)" % bot.health, bot.health <= 70.5 and bot.health > 65.0 and bot.slow_time > 0.3 and me.item == "")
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
