extends SceneTree
## godot --headless --path . -s tests/test_items.gd
## Items: where they lie, picking up, trading, and what each one does.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(70.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	_check("no items at home", game.items.spots.is_empty() and game.local_player().item == "")
	for where in [0, 1, 3, 4, 2]:
		await _start(where)
		var arena: String = Game.ARENAS[where].name
		var spots := game.items.spots
		var out := []
		for i in 4:
			if spots[i].item != "":
				out.append(i)
		_check("%s: one pair of twins, %s halfway" % [arena, spots[-1].item],
			spots.size() == 5 and out.size() == 2 and out[0] / 2 == out[1] / 2 and spots[out[0]].item == spots[out[1]].item and spots[-1].item == game.arena.prize)
		var fair := true
		var lengths := []
		for i in 5:
			var mine := _walk(game.arena.spawns[0], spots[i].global_position)
			var theirs := _walk(game.arena.spawns[1], spots[i if i == 4 else i ^ 1].global_position)
			lengths.append("%.1f/%.1f" % [mine, theirs])
			fair = fair and mine > 12.0 and absf(mine - theirs) < maxf(mine, theirs) * 0.05 and me._fits(spots[i].global_position)
			for stand in game.stands:
				fair = fair and stand.global_position.distance_to(spots[i].global_position) > 2.0
		_check("%s: far off but in reach, and fair %s" % [arena, lengths], fair)

	# High Moon is open now. Pick up the pistol by walking over it.
	var prize := game.items.spots[-1]
	me.jump_to(prize.global_position + Vector3(0, 0, 0.8))
	await create_timer(0.3).timeout
	_check("walking over the pistol takes it", me.item == "pistol" and me.item_left == 6 and prize.item == "" and me.model.item_place.get_child_count() > 0)
	await _face(Vector3(0, 0, 8), Vector3(0, 0, -2))
	await create_timer(0.3).timeout
	var health := 100.0
	var hits := 0
	for i in 6:
		await _right_click()
		await create_timer(0.45).timeout
		hits += 1 if bot.health < health else 0
		health = bot.health
		if i == 2:
			_check("three shots fired, three left", me.item_left == 3)
	_check("six shots hit (%d), %.0f health left" % [hits, bot.health], hits == 6 and absf(bot.health - 52.0) < 0.5)
	_check("then the pistol is gone", me.item == "" and me.model.item_place.get_child_count() == 0)
	await _right_click()
	await create_timer(0.3).timeout
	_check("an empty hand does nothing", bot.health == health)

	# Trading
	_give("potion")
	prize.hold("lasso", 1)
	me.jump_to(prize.global_position)
	await create_timer(0.4).timeout
	_check("a full hand leaves things lying", me.item == "potion" and prize.item == "lasso")
	Input.action_press("swap")
	await physics_frame
	await physics_frame
	Input.action_release("swap")
	await create_timer(0.1).timeout
	_check("E trades them", me.item == "lasso" and prize.item == "potion")
	prize.hold("", 0)

	await _face(Vector3(0, 0, 8), Vector3(0, 0, -2))
	game.items.server_use(1, bot.chest_position())
	await create_timer(1.6).timeout
	var gap := me.global_position.distance_to(bot.global_position)
	_check("the lasso pulls the other mage close (%.1f m)" % gap, gap > 0.8 and gap < 4.0)

	await _face(Vector3(0, 0, 8), Vector3(0, 0, -2))
	_give("bomb")
	game.items.server_use(1, bot.global_position + Vector3(1.4, 0, 0))
	await create_timer(1.4).timeout
	_check("a bomb beside them hurts (%.0f)" % (100 - bot.health), bot.health < 96.0 and bot.health > 80.0)

	_give("potion")
	me.health = 100.0
	game.items.server_use(1, Vector3.ZERO)
	_check("no drinking a brew in full health", me.item == "potion")
	me.health = 40.0
	game.items.server_use(1, Vector3.ZERO)
	_check("a brew gives 30 health", me.item == "" and me.health == 70.0)
	await create_timer(0.5).timeout
	_give("moonwater")
	me.mana = 5.0
	game.items.server_use(1, Vector3.ZERO)
	_check("moon water fills your mana", me.mana == 100.0)

	_give("mushroom")
	await create_timer(0.5).timeout
	game.items.server_use(1, Vector3.ZERO)
	await create_timer(0.8).timeout
	_check("a mushroom shrinks you (%.2f)" % me.model.scale.x, absf(me.model.scale.x - ItemRules.SMALL) < 0.03)
	var over := me.global_position + Vector3.UP * 1.4
	_check("shots at head height pass over", me.distance_to_segment(over + Vector3.LEFT, over + Vector3.RIGHT) > 0.4)
	me.small_time = 0.0
	await create_timer(0.8).timeout
	_check("and you grow back", me.model.scale.x > 0.97)

	await _face(Vector3(0, 0, 8), Vector3(0, 0, -2))
	_give("moonstone")
	game.items.server_use(1, bot.global_position)
	await create_timer(0.8).timeout
	_check("the moon takes a moment", bot.health == 100.0)
	await create_timer(1.6).timeout
	_check("then it lands on them (%.0f)" % (100 - bot.health), bot.health < 80.0)

	# The bot, and things coming back
	bot.health = 40.0
	game.items.spots[0].hold("potion", 1)
	bot.jump_to(game.items.spots[0].global_position + Vector3(2, 0, 0))
	bot.is_bot = true
	bot._bot_cast = 1.5
	bot.wand = "ice"
	bot.set_physics_process(true)
	for i in 200:
		await physics_frame
		if bot.health > 65.0:
			break
	_check("a hurt bot fetches a brew and drinks it (%.0f)" % bot.health, bot.health > 65.0)
	bot.set_physics_process(false)
	game.items.set_physics_process(true)
	for spot in game.items.spots:
		spot.hold("", 0)
		spot.due = 0.0
	game.items._pair_due = game.items._now() + 0.5
	await create_timer(0.2).timeout
	_check("nothing new right away", game.items.spots.slice(0, 4).all(func(s: ItemSpot) -> bool: return s.item == ""))
	await create_timer(0.6).timeout
	_check("then two twins and the pistol", game.items.spots.filter(func(s: ItemSpot) -> bool: return s.item != "").size() == 3 and prize.item == "pistol")
	var brews := 0
	for i in 2000:
		brews += 1 if game.items._pick() == "potion" else 0
	_check("a brew is a rare find (%.0f in 100)" % (brews / 20.0), brews > 80 and brews < 260)
	_give("bomb")
	game._server_new_round()
	await process_frame
	_check("a new round empties your hands", me.item == "")
	quit(1 if failed else 0)


func _start(where: int) -> void:
	game.practice(where)
	me = game.local_player()
	bot = game.opponent_of(1)
	bot.set_physics_process(false)
	await create_timer(2.3).timeout
	bot.is_bot = false
	game.items.set_physics_process(false)
	physics_frame.connect(func() -> void:
		if is_instance_valid(bot) and not bot.is_bot:
			bot._move(Vector3.ZERO, 1.0 / 60.0))


func _face(mine: Vector3, theirs: Vector3) -> void:
	me.jump_to(mine)
	bot.jump_to(theirs)
	bot.health = 100.0
	for i in 12:
		var way := (theirs + Vector3.UP - me.camera.global_position).normalized()
		me.rotation.y = atan2(-way.x, -way.z)
		me.pivot.rotation.x = asin(way.y)
		await physics_frame


func _give(item: String) -> void:
	me.hold_item(item, Items.uses(item))
	game.items._next_use.clear()


func _right_click() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = down
		# Without a window the mouse cannot be captured, so this goes past that check.
		if DisplayServer.get_name() == "headless":
			if down:
				me.use_item(me.aim_point())
		else:
			Input.parse_input_event(click)
		await process_frame


func _walk(from: Vector3, to: Vector3) -> float:
	var path := NavigationServer3D.map_get_path(game.get_world_3d().navigation_map, from, to, true)
	if path.is_empty() or path[-1].distance_to(to) > 0.7:
		return -1.0
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i - 1].distance_to(path[i])
	return length


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
