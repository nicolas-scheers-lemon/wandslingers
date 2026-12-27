extends SceneTree
## godot --headless --path . -s tests/test_spellosseum.gd
## The arena under the eclipse: fair, walkable and solid, with a crowd that watches and a trident to throw.

const SAVE := "user://test_spellosseum.cfg"

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.profile = Profile.new(SAVE, true)
	game.choose_arena(5)
	game.enter_portal("duel")
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	me.set_physics_process(false)
	var ring: Spellosseum = game.arena
	_check("the portal leads to the Spellosseum, with its own music", ring != null and game.sounds._music.gladiators.playing)
	await create_timer(2.2).timeout

	var names := ["balcony", "grate", "rubble"]
	for i in 3:
		var a := _walk(ring.spawns[0], game.stands[i].global_position)
		var b := _walk(ring.spawns[1], game.stands[i].global_position)
		_check("%s is reachable and fair (%.1f m and %.1f m)" % [names[i], a, b], a > 0 and absf(a - b) < 0.7)
	for spot: Vector3 in ring.item_pairs + [ring.prize_spot] + ring.corners:
		_check("you can walk to %s" % spot, _walk(ring.spawns[0], spot) > 0.0)
	for i in 3:
		for s in game.stands:
			s.hold("")
		game.stands[i].hold("ice")
		bot.take_wand("")
		bot.reset_to(ring.spawns[1], PI)
		var start := Time.get_ticks_msec()
		while bot.wand == "" and Time.get_ticks_msec() - start < 10000:
			await physics_frame
		_check("bot walks to the %s wand (%.1f s)" % [names[i], (Time.get_ticks_msec() - start) / 1000.0], bot.wand == "ice")
		if i == 0:
			_check("bot is standing on the balcony (%.2f m)" % bot.global_position.y, absf(bot.global_position.y - Spellosseum.WALL) < 0.15 and not bot.is_airborne())

	bot.set_physics_process(false)
	me.set_physics_process(true)
	# Where you shoot from, where the other mage stands, and whether it should hit
	for shot: Array in [
			["tall column", Vector3(-7.4, 0, 9.0), Vector3(-7.4, 0, 3.6), false],
			["open sand", Vector3(0, 0, 4), Vector3(0, 0, -4), true],
			["balcony", Vector3(-14.5, 0, 0), Vector3(-19.5, Spellosseum.WALL, 0), false],
			["gap in the parapet", Vector3(-19.5, Spellosseum.WALL, 0), Vector3(-6, 0, 0), true],
			["rubble", Vector3(16.0, 0, 6.5), Vector3(18.4, 0, 1.2), false]]:
		bot.global_position = shot[2]
		bot.health = 100.0
		me.jump_to(shot[1])
		await _cast(me, "spark", bot.chest_position())
		await create_timer(0.8).timeout
		_check("a shot past the %s %s" % [shot[0], "hits" if shot[3] else "is stopped"], (bot.health < 100.0) == shot[3])
	# Nobody starts in, or gets stuck in, something solid
	for spot: Vector3 in ring.spawns + ring.stands + ring.corners + ring.test_stands:
		me.jump_to(spot + Vector3.UP * 0.05)
		await create_timer(0.25).timeout
		_check("there is room to stand at %s" % spot.snapped(Vector3.ONE * 0.1), me.global_position.distance_to(spot) < 0.12)
	# Out of the arena, from everywhere: walking, thrown over the wall, and from the walk on top of it
	me.set_physics_process(false)
	var out := []
	for i in 24:
		var way := Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0))
		for lift: float in [0.0, 6.0, 12.0]:
			me.velocity = Vector3.ZERO
			me.jump_to(way * 12.0 + Vector3.UP * (lift + 0.05))
			me.push(way * 40.0)
			for k in 200:
				me._move(way if k < 130 else Vector3.ZERO, 1.0 / 60.0)
			var here := me.global_position
			if here.y < -0.05 or Vector2(here.x, here.z).length() > Spellosseum.RIM + 0.05 or me.is_airborne():
				out.append(here)
	_check("nobody gets out %s" % [out], out.is_empty())
	# All the way round on top of the wall, and down again from anywhere
	var stuck := []
	for i in 24:
		var way := Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0))
		if way.x < -0.9:
			continue  # the emperor sits there
		me.velocity = Vector3.ZERO
		me.jump_to(way * 22.6 + Vector3.UP * (Spellosseum.WALL + 0.2))
		for k in 40:
			me._move(Vector3.ZERO, 1.0 / 60.0)
		var high := me.global_position.y
		for k in 150:
			me._move(-way, 1.0 / 60.0)
		for k in 60:
			me._move(Vector3.ZERO, 1.0 / 60.0)
		if absf(high - Spellosseum.WALL) > 0.1 or me.global_position.y > 1.3 or me.is_airborne():
			stuck.append([i, high, me.global_position, me.is_airborne()])
	_check("you can stand on the wall all round, and jump down %s" % [stuck], stuck.is_empty())
	# From the sand onto the wall with a wand
	me.jump_to(Vector3(12, 0.05, 12))
	me.rotation.y = atan2(-1.0, -1.0)
	await physics_frame
	await physics_frame
	var up := false
	for k in 60:
		me.pivot.rotation.x = -0.1 + k / 59.0 * (Player.LOOK_UP + 0.1)
		me.camera.force_update_transform()
		var to := me.blink_target(20.0)
		up = up or (absf(to.y - Spellosseum.WALL) < 0.3 and me._fits(to))
	me.pivot.rotation.x = 0.0
	_check("Blink takes you up there", up)
	me.set_physics_process(true)

	# The trident
	bot.set_physics_process(false)
	me.jump_to(Vector3(0, 0, 9))
	bot.health = 100.0
	me.hold_item("trident", 3)
	for i in 3:
		bot.jump_to(Vector3(0, 0, -1))
		bot.root_time = 0.0
		await create_timer(0.9).timeout
		game.items.server_use(1, bot.chest_position())
		await create_timer(0.45).timeout
		if i == 0:
			_check("a trident pins you to the spot (%.1f s)" % bot.root_time, bot.root_time > 0.5)
			_check("and the crowd likes it (%.2f)" % ring.excited, ring.excited > 0.1)
	_check("three of them (%.0f health left)" % bot.health, absf(bot.health - 55.0) < 1.0 and me.item == "")
	await create_timer(4.6).timeout
	_check("then it calms down, and the thumb waits", ring.excited == 0.0 and ring.verdict == 90.0)
	game._server_damage(bot, 200.0, false, me)
	await create_timer(0.2).timeout
	_check("somebody falls: thumbs down, and the seats go wild", ring.verdict == 180.0 and ring.excited > 0.7)
	for k in 60:
		if game.round_active:
			break
		await create_timer(0.1).timeout
	await create_timer(0.1).timeout
	_check("for the next round it goes back", game.round_active and ring.verdict == 90.0)
	game._server_damage(bot, 200.0, false, me)
	await create_timer(0.3).timeout
	_check("two wins, and the helmet is yours", game.match_over and game.profile.wins == {5: 1})
	var roar := ring._roar
	_check("they are still roaring", is_instance_valid(roar) and roar.playing)
	game.leave("")
	await create_timer(0.5).timeout
	_check("it stands on the shelf at home", game.in_lair and game.arena.trophies[5].get_child_count() > 3 and game.arena.trophies[4].get_child_count() == 1)
	await create_timer(0.5).timeout
	_check("and the roar stays behind", not is_instance_valid(roar))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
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
