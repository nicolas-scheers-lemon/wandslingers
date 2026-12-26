extends SceneTree
## godot --headless --path . -s tests/test_high_moon.gd
## The High Moon arena: fair, walkable and solid, with its own music.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_check("home has the usual music", game.sounds._music.music.playing and not game.sounds._music.showdown.playing)
	game.choose_arena(2)
	game.enter_portal("duel")
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	me.set_physics_process(false)
	_check("the portal leads to High Moon, with its own music", game.arena is HighMoon and game.sounds._music.showdown.playing and not game.sounds._music.music.playing)
	await create_timer(2.2).timeout

	var names := ["saloon", "street", "roof"]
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
	_check("bot is standing on the roof (%.2f m)" % bot.global_position.y, absf(bot.global_position.y - HighMoon.ROOF) < 0.15 and not bot.is_airborne())

	bot.set_physics_process(false)
	me.set_physics_process(true)
	# Where you shoot from, where the other mage stands, and whether it should hit
	for shot: Array in [
			["saloon wall", Vector3(-18.5, 0, 0.6), Vector3(-12, 0, 0), false],
			["saloon street door", Vector3(-3, 0, 0), Vector3(-12, 0, 0), true],
			["saloon side door", Vector3(-12.5, 0, 9), Vector3(-12.5, 0, 0), true],
			["saloon window", Vector3(-4.5, 0, 2.7), Vector3(-9.8, 0, 2.7), true],
			["street at the start of a duel", Vector3(0, 0, 15), Vector3(0, 0, -15), true],
			["wagon", Vector3(7.5, 0, 8.6), Vector3(1.5, 0, 8.6), false],
			["office", Vector3(8.5, 0, 0), Vector3(18.0, 0, 0), false]]:
		bot.global_position = shot[2]
		bot.health = 100.0
		me.jump_to(shot[1])
		await _cast(me, "spark", bot.chest_position() + Vector3.UP * (0.3 if "window" in shot[0] else 0.0))
		await create_timer(1.3 if shot[2].z < -10.0 else 0.5).timeout
		_check("a shot through the %s %s" % [shot[0], "hits" if shot[3] else "is stopped"], (bot.health < 100.0) == shot[3])
	# Nobody starts in, or gets stuck in, something solid
	for spot in game.arena.spawns + game.arena.stands:
		me.jump_to(spot + Vector3.UP * 0.05)
		await create_timer(0.3).timeout
		_check("there is room to stand at %s" % spot, me.global_position.distance_to(spot) < 0.12)
	game.leave("")
	await create_timer(0.1).timeout
	_check("going home brings the usual music back", game.in_lair and game.sounds._music.music.playing and not game.sounds._music.showdown.playing)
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
