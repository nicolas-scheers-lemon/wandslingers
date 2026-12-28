extends SceneTree
## godot --headless --path . -s tests/test_hexenkiez.gd
## The Berlin arena: fair, walkable and solid, with its own music and a kebab to breathe fire with.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.choose_arena(4)
	game.enter_portal("duel")
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	me.set_physics_process(false)
	_check("the portal leads to Hexenkiez, with its own music", game.arena is Hexenkiez and game.sounds._music.techno.playing and not game.sounds._music.music.playing)
	await create_timer(2.2).timeout

	var names := ["shop", "circle", "platform"]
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
	_check("bot is standing on the platform (%.2f m)" % bot.global_position.y, absf(bot.global_position.y - Hexenkiez.PLATFORM) < 0.15 and not bot.is_airborne())

	bot.set_physics_process(false)
	me.set_physics_process(true)
	# Where you shoot from, where the other mage stands, and whether it should hit
	for shot: Array in [
			["end wall of the shop", Vector3(-10.4, 0, 9.5), Vector3(-10.4, 0, 3.6), false],
			["window of the shop", Vector3(-3.2, 0, 2.6), Vector3(-10.0, 0, 1.6), true],
			["door of the shop", Vector3(-12.5, 0, 9), Vector3(-12.5, 0, 0), true],
			["space under the platform", Vector3(8.0, 0, 0.2), Vector3(13.5, 0, 0.2), true],
			["bear", Vector3(7.4, 0, 0), Vector3(3.0, 0, 0), false],
			["car", Vector3(4.6, 0, 11.6), Vector3(4.0, 0, 5.6), false]]:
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
	# Out of the street, from everywhere: walking, and thrown high over the Wall
	me.set_physics_process(false)
	var out := []
	for i in 24:
		var way := Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0))
		for lift: float in [0.0, 6.0]:
			me.velocity = Vector3.ZERO
			me.jump_to(Vector3(0, lift + 0.05, way.z * 14.0))
			me.push(way * 40.0)
			for k in 260:  # the last bit for coming down, if the paint threw you back
				me._move(way if k < 150 else Vector3.ZERO, 1.0 / 60.0)
			var here := me.global_position
			if here.y < -0.05 or here.x < Hexenkiez.EDGE.x - 0.01 or here.x > Hexenkiez.EDGE.y + 0.01 or absf(here.z) > Hexenkiez.WALL + 0.01 or me.is_airborne():
				out.append(here)
	_check("nobody gets out of the street %s" % [out], out.is_empty())
	# High places
	for spot: Array in [["roof of the shop", Vector3(-14, 3.4, 0)], ["awning", Vector3(-7.5, 3.0, 2)], ["Wall", Vector3(0, 3.6, 21.2)], ["poster column", Vector3(-4.9, 3.1, 10.6)], ["shelter", Vector3(14.6, 6.5, 0)]]:
		me.velocity = Vector3.ZERO
		me.jump_to(spot[1] + Vector3.UP * 0.25)
		for k in 60:
			me._move(Vector3.ZERO, 1.0 / 60.0)
		_check("you can stand on the %s (%.2f m)" % [spot[0], me.global_position.y], absf(me.global_position.y - spot[1].y) < 0.35 and not me.is_airborne())
	me.set_physics_process(true)
	# The kebab
	me.jump_to(Vector3(0, 0, 5))
	me.health = 50.0
	bot.health = 100.0
	me.hold_item("kebab", 4)
	for i in 4:
		bot.jump_to(Vector3(0, 0, 0))
		await create_timer(0.75).timeout
		game.items.server_use(1, bot.chest_position())
	await create_timer(0.6).timeout
	_check("four bites of fire (%.0f health left), and you eat your fill (%.0f)" % [bot.health, me.health], absf(bot.health - 64.0) < 1.0 and absf(me.health - 66.0) < 0.5 and me.item == "")
	bot.jump_to(Vector3(0, 0, -9))
	bot.health = 100.0
	me.hold_item("kebab", 1)
	await create_timer(0.7).timeout
	game.items.server_use(1, bot.chest_position())
	await create_timer(1.0).timeout
	_check("it does not reach across the street", bot.health == 100.0)
	# The club in the distance keeps time with the music
	var kiez: Hexenkiez = game.arena
	var techno: AudioStreamWAV = Sounds.MUSIC.techno
	_check("the lights know how long the track is", absf(techno.get_length() - Hexenkiez.BAR * Hexenkiez.SONG) < 0.1)
	var lit := func(bar: float) -> float:
		kiez._party(bar * Hexenkiez.BAR, 0.0)
		return kiez._club.get_shader_parameter("light")
	_check("the club flashes on the beat", lit.call(12.01) > 2.0 * lit.call(12.2))
	_check("goes dark before the drop, and then bright", lit.call(31.9) == 0.0 and not kiez._beams[0].visible and lit.call(32.01) > 1.4 and kiez._beams[0].visible)
	_check("you cannot get in", kiez.confine(Hexenkiez.CLUB).z > -Hexenkiez.WALL - 0.1)
	game.leave("")
	await create_timer(0.5).timeout
	_check("going home stops the techno", game.in_lair and game.sounds._music.music.playing and not game.sounds._music.techno.playing)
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
