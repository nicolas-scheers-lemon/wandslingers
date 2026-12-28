extends SceneTree
## godot --headless --path . -s tests/test_lair.gd
## The lair: portals, shop, rack, coins, the two wand slots, the basement and saving.

const SAVE := "user://test_save.cfg"

var game: Game
var me: Player
var failed := false


func _initialize() -> void:
	create_timer(75.0).timeout.connect(quit.bind(2))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	game = load("res://scenes/main.tscn").instantiate()
	_check("tests never use the real save", not game.profile._saving)
	game.profile = Profile.new(SAVE, true)
	game.port = 7790  # the online test may be running too
	root.add_child(game)
	await create_timer(0.4).timeout
	me = game.local_player()
	var lair: Lair = game.arena
	_check("no coins lying about", _coins_out() == 0)
	_check("the game starts in the lair, bare-handed and broke", game.in_lair and me.slots == ["", ""] and game.profile.coins == 0)
	_check("standing on the hall floor (%.2f m)" % me.global_position.y, me.is_on_floor() and absf(me.global_position.y) < 0.1)

	# Shop
	_walk_up(lair.shop[0], Vector3(1.1, 0, 0))
	await _use()
	_check("no coins, no wand", game.profile.owned.is_empty() and game.keeper.tag.price == 100 and game.keeper.tag.key == "" and game.keeper.tag.visible)
	game.earn(330)
	_check("the slates chalk up your coins", lair.slates.size() == 2 and lair.slates[0].text == "330" and lair.slates[1].text == "330")
	await _use()
	_check("bought the fire wand (%d coins left)" % game.profile.coins, me.wand == "fire" and game.profile.coins == 230)
	await _use()
	_check("cannot buy it twice", game.profile.coins == 230)
	_walk_up(lair.shop[1], Vector3(1.1, 0, 0))
	await _use()
	_check("the second wand fills the other slot", me.slots == ["fire", "ice"] and me.wand == "ice")
	_walk_up(lair.shop[3], Vector3(1.1, 0, 0))
	await _use()
	_check("a third goes on the rack", me.slots == ["fire", "ice"] and lair.rack[3].wand == "earth" and game.profile.coins == 0)

	# Switching
	await _press("switch")
	_check("Q switches wands", me.wand == "fire")
	_check("the other one hangs on your belt", me.model._spare == "ice" and me.model._belt.get_child_count() > 2)
	me.loaded = "fireball"
	await _press("slot2")
	_check("2 takes the second, dropping the loaded spell", me.wand == "ice" and me.loaded == "")
	game.server_cast(1, "fireball", Vector3.ZERO, 0.5)
	_check("only the wand in hand casts", game._projectiles.is_empty())

	# Rack
	_walk_up(lair.rack[3], Vector3(-0.6, 0, 0))
	await _use()
	_check("took the earth wand off the rack, ice hangs there", me.slots == ["fire", "earth"] and lair.rack[1].wand == "ice" and lair.rack[3].wand == "")
	await _use()
	_check("and hung it up again", me.slots == ["fire", ""] and lair.rack[3].wand == "earth")
	await _use()

	# Saving
	var again := Profile.new(SAVE, true)
	_check("coins, wands and slots are saved", again.coins == 0 and again.owned == ["fire", "ice", "earth"] and again.loadout == ["fire", "earth"])
	_check("a cheater's wands are cleaned up", Profile.clean_loadout(["fire", "fire", "zap"]) == ["fire", ""] and Profile.clean_loadout([7, "nuke"]) == ["", ""])

	# Down the stairs on foot, both ways
	me.jump_to(Vector3(8.5, 0.05, -2.7))
	me.is_local = false
	me.set_physics_process(false)
	await _walk(Vector3(8.5, 0, 7.2))
	_check("the cellar lights up for you", game.arena._below and game.arena._snuffed.is_empty())
	_check("the stairs lead down (%.2f m)" % me.global_position.y, absf(me.global_position.y - Lair.CELLAR) < 0.1)
	await _walk(Vector3(3, 0, 6))
	_check("and out into the basement", me.global_position.x < 3.6)
	await _walk(Vector3(8.5, 0, 7.2))
	await _walk(Vector3(8.5, 0, -2.9))
	_check("and back up (%.2f m)" % me.global_position.y, absf(me.global_position.y) < 0.1)
	me.is_local = true
	me.set_physics_process(true)

	# Basement
	_check("dummies ignore you from upstairs", game.foes_of(1).is_empty())
	me.jump_to(game.stands[5].global_position)
	await create_timer(0.3).timeout
	await _use()
	_check("borrowed the shadow wand", me.wand == "shadow" and game.stands[5].wand == "shadow" and not "shadow" in game.profile.owned)
	_check("three dummies downstairs", game.foes_of(1).size() == 3)
	var dummy: Player = game.players[3]
	me.jump_to(Vector3(0, Lair.CELLAR, 0.0))
	me.rotation.y = 0.0
	await create_timer(0.5).timeout
	var mine := me.global_position
	var its := dummy.global_position
	me.mana = 100.0
	game.server_cast(1, "swap", Vector3.ZERO, 0.5)
	await create_timer(1.5).timeout
	_check("trade places trades with the dummy you look at (%s, %s)" % [me.global_position.snapped(Vector3.ONE * 0.1), dummy.global_position.snapped(Vector3.ONE * 0.1)],
		me.global_position.distance_to(its) < 0.3 and dummy.global_position.distance_to(mine) < 0.7)
	me.jump_to(Vector3(-2.5, Lair.CELLAR, -5.5))
	me.wand = "earth"
	me.mana = 100.0
	await create_timer(0.4).timeout
	var hurt := 0
	game.server_cast(1, "quake", Vector3.ZERO, 0.5)
	for id: int in [2, 3, 4]:
		hurt += 1 if game.players[id].health < 95.0 else 0
	_check("a quake hits every dummy in reach (%d)" % hurt, hurt >= 2)
	var loose := _coins_out()
	game._server_damage(dummy, 500.0)
	_check("knocking one down spills coins", _coins_out() - loose == Game.DUMMY_COINS and dummy.health == 100.0)
	game._toggle_dummy()
	var angry: Player = game.opponent_of(1)
	angry._bot_cast = 0.2
	var cast := false
	for i in 240:
		await physics_frame
		cast = cast or angry.mana < 95.0  # it refills quickly down here
	_check("a dummy fights back when asked", not angry.passive and angry.wand != "" and cast)
	me.jump_to(Vector3(0, 0.05, 2))
	await create_timer(0.3).timeout
	_check("borrowed wands stay downstairs", me.slots == ["fire", "earth"])

	# Chore: brew two potions, one neatly and one with a scribble in between
	me.jump_to(Vector3(0, 0, 0.8))
	var purse := game.profile.coins
	game.keeper.cauldron.rune = "fire_ring"
	_draw([Vector2(0, 0), Vector2(1, 0.1), Vector2(0, 0.2), Vector2(1, 0.3), Vector2(0.1, 0.9), Vector2(0.9, 0.8)])
	_check("a scribble spoils nothing", game.keeper.cauldron._done == 0)
	var wrong := 0
	var steady := 0
	var tries := 0
	for wanted in Cauldron.RUNES:
		for other in Cauldron.RUNES:
			if other != wanted and Cauldron.judge(_big(Spells.shape_points(other)), wanted).spell != "":
				wrong += 1
		for n in 20:
			tries += 1
			steady += 1 if Cauldron.judge(_shaky(Spells.shape_points(wanted)), wanted).spell != "" else 0
	_check("no rune passes for another (%d do)" % wrong, wrong == 0)
	_check("shaky hands still work (%d of %d)" % [steady, tries], steady > tries * 0.9)
	var seen := {}
	var casts := game._next_projectile + game._next_zone  # the dummy's shots may still be flying
	for i in 3:
		seen[game.keeper.cauldron.rune] = true
		_draw(Spells.shape_points(game.keeper.cauldron.rune))
	_check("three runes, all different from the one before", seen.size() >= 2 and game.keeper.cauldron._done == 0)
	_check("drawing there casts nothing", me.loaded == "" and game._next_projectile + game._next_zone == casts)
	await create_timer(1.5).timeout
	for step in 8:  # once round the cauldron, picking up what fell out
		me.jump_to(Lair.CAULDRON + Vector3(sin(step * TAU / 8), 0.03, cos(step * TAU / 8)) * 1.8)
		await create_timer(0.3).timeout
	_check("a perfect potion pays 10 coins (%d)" % (game.profile.coins - purse), game.profile.coins - purse == 10)

	# Pots
	var lair_now: Lair = game.arena
	var before := get_nodes_in_group("pots").size()
	me.jump_to(Vector3(6.0, 0, 7.2))
	me.switch_to(me.slots.find("fire"))
	me.mana = 100.0
	await create_timer(0.4).timeout
	game.server_cast(1, "fireball", lair_now.pots[1] + Vector3.UP * 0.4, 0.5)
	await create_timer(0.6).timeout
	var after := get_nodes_in_group("pots").size()
	_check("a fireball breaks pots (%d to %d)" % [before, after], after < before and after >= before - 3)
	var paid := 0
	for i in 200:
		var n := _coins_out()
		game.keeper.smash(Vector3(99, 0, 0), 1.0)
		paid += _coins_out() - n
	_check("smashing thin air pays nothing", paid == 0)
	game.enter_lair()
	await create_timer(0.2).timeout
	me = game.local_player()
	_check("pots stay broken when you walk back in", get_nodes_in_group("pots").size() == after)

	# The spellbook
	for id: String in Spells.DATA:
		_check("the book explains %s" % id, Spells.about(id).length() > 30 and not "{" in Spells.about(id))
	var book := game.keeper.book
	me.jump_to(Vector3(-7.5, 0, 6.6))
	me.set_physics_process(false)
	me.velocity = Vector3.ZERO
	for i in 100:  # walk in from the hall
		await physics_frame
		me._move(Vector3(0, 0, 1), 1.0 / 60.0)
	me.set_physics_process(true)
	_check("you can walk through the doorway up to the book (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.global_position.z > 12.0)
	_check("you see you can read it", game.keeper.tag.visible and game.keeper.tag.key == "E")
	await _press("swap")
	await create_timer(1.1).timeout
	_check("E leans you over it, at your wand", book.reading and book._camera.current and game.hud.is_busy() and book._names[book._at] == me.wand and not me.model.visible)
	_check("the picture is sharp while you read", game.get_node("LoFi").sharp)
	_check("close enough to read, with fine pixels only on the pages", book._camera.global_position.distance_to(book.global_position) < 1.4 and book._filter.get_shader_parameter("page_rows") >= 900.0 and book._filter.get_shader_parameter("corners")[2].x > 0.5)
	for i in 8:
		book.turn_to(book._at + 1)
	await create_timer(0.6).timeout
	await create_timer(0.5).timeout
	var sizes := []
	book.turn_to(1)
	for i in 80:
		await process_frame
		sizes.append(book._wand_shown)
		await create_timer(0.012).timeout
	var jump := 0.0
	for i in range(1, sizes.size()):
		jump = maxf(jump, absf(sizes[i] - sizes[i - 1]))
	_check("the wand sinks and rises without popping (%.2f)" % jump, jump < 0.35 and sizes.min() < 0.1 and sizes[-1] == 1.0)
	book.turn_to(99)
	await create_timer(0.6).timeout
	_check("it stops at the last wand", book._at == Wands.DATA.size() - 1 and not book._leaf.visible)
	await _press("swap")
	await create_timer(0.8).timeout
	_check("and small again after (%s)" % game.get_node("LoFi").view.size, not game.get_node("LoFi").sharp and game.get_node("LoFi").view.size.y <= Picture.ROWS)
	_check("E stands you up again, and you stay up", not book.reading and me.camera.current and not game.hud.is_busy() and book._filter.get_shader_parameter("page_rows") == 300.0 and me.model.visible)

	# What shows on the mage itself
	var line := func() -> float: return me.model._robe.get_shader_parameter("burn_line") - me.global_position.y
	me.health = 100.0
	me.mana = 100.0
	await create_timer(1.2).timeout
	_check("in good health with full mana, nothing shows", line.call() < -100.0 and not me._lights._drops[0].visible and not me._lights._empty[0].visible)
	me.set_process(false)
	for i in 60:
		me.model.show_health(0.1, 50.0)
		me._lights.show_state(0.1, 50.0)
	var half: float = line.call()
	_check("half your health burns the robe (%.2f m)" % half, half > 0.8 and half < 1.3)
	_check("half your mana leaves three of five drops", me._lights._drops[2].visible and not me._lights._drops[3].visible and me._lights._empty[4].visible)
	for i in 60:
		me.model.show_health(0.1, 10.0)
	_check("nearly beaten, the hat burns and smokes (%.2f m)" % line.call(), line.call() > 2.0 and me.model._smoke.emitting)
	me.model.dress(game.profile.outfit)
	me.model.show_health(0.1, 10.0)
	_check("new clothes burn just as well", line.call() > 2.0)
	me.set_process(true)

	# On foot into the cave and out again
	me.set_physics_process(false)
	me.jump_to(Vector3(6, 0.05, -5))
	await _walk(Lair.DOORSTEP)
	_check("you can walk into the cave, up to the altar (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.global_position.distance_to(Lair.DOORSTEP) < 0.6)
	await _walk(Vector3(6, 0, -5))
	_check("and out again", me.global_position.z > -5.6)
	me.set_physics_process(true)

	# Portals
	me.jump_to(Lair.ALTAR)
	await _use()
	await create_timer(0.2).timeout
	var slate := game.keeper.slate
	_check("E on the altar leans you at the rune stone", slate.reading and game.in_lair and game.hud.is_busy())
	slate.write("192.168 .1.20\n<b>")
	_check("only an address sticks to it (%s)" % slate.address, slate.address == "192.168.1.20b")
	slate.close()
	await create_timer(0.5).timeout
	_check("and you stand up again", not slate.reading and me.camera.current)
	me.jump_to(Lair.BOWL + Vector3(0.3, 0, 1.0))
	await _use()
	_check("lighting the bowl calls friends", game.is_hosting() and game.in_lair and lair_now.altar_fire.visible)
	await _use()
	_check("until you put it out", not game.is_hosting() and not lair_now.altar_fire.visible)
	game.host()
	me.jump_to(Lair.WORLD_STONE + Vector3(0.3, 0, 1.0))
	await _use()
	_check("the stone turns the portal to Witchwood", game.arena_choice == 1 and lair_now.worlds[1].visible and not lair_now.worlds[0].visible)
	for i in Game.LAIR - 1:
		await _use()
	_check("and round to where it began", game.arena_choice == 0 and lair_now.worlds[0].visible)
	await _use()
	me.jump_to(Vector3(0, 0, -4.8))
	await create_timer(0.2).timeout
	me.jump_to(Vector3(0, 0, -6.9))
	await create_timer(0.3).timeout
	me = game.local_player()
	_check("the portal starts a duel in Witchwood", not game.in_lair and game._arena_shown == 1)
	_check("your fire keeps burning while you are away", game.is_hosting())
	_check("with your own wands, and one for the bot", me.slots == ["fire", "earth"] and game.opponent_of(1).slots[0] != "")
	await create_timer(2.2).timeout
	var bot := game.opponent_of(1)
	bot.set_physics_process(false)
	var had := game.profile.coins
	for i in 2:
		game.round_active = true
		game._server_damage(bot, 500.0)
		if i == 0:
			await create_timer(0.1).timeout
			_check("one round is not enough, but it shows in your eyes", not game.match_over and game.local_player().model._eye_fire != null and bot.model._eye_fire == null)
	_check("winning pays (%d coins)" % (game.profile.coins - had), game.match_over and game.profile.coins - had == 2 * Game.ROUND_COINS + Game.WIN_COINS)
	await create_timer(0.1).timeout
	_check("two rounds win it, and your eyes blaze", int(game.scores[1]) == 2 and game.local_player().model._wins == 2)
	await create_timer(1.6).timeout
	_check("two portals open after the duel", game._gates.size() == 2)
	_check("and Witchwood goes in the book of wins", game.profile.wins == {1: 1} and game.profile.fresh == [1] and Profile.new(SAVE, true).wins == {1: 1})
	me = game.local_player()
	me.jump_to(game._gates[1].where + Vector3.UP * 0.1)
	await create_timer(0.3).timeout
	_check("one starts a rematch", not game.match_over and game._gates.is_empty() and int(game.scores[1]) == 0)
	await create_timer(0.1).timeout
	_check("with ordinary eyes again", game.local_player().model._eye_fire == null)
	await create_timer(2.2).timeout
	bot = game.opponent_of(1)
	bot.set_physics_process(false)
	for i in 2:
		game.round_active = true
		game._server_damage(bot, 500.0)
	await create_timer(1.6).timeout
	me.jump_to(game._gates[0].where + Vector3.UP * 0.1)
	await create_timer(0.3).timeout
	await create_timer(0.1).timeout
	_check("a finished duel brings the pots back", get_nodes_in_group("pots").size() == game.arena.pots.size() + game.arena.pumpkins.size())
	_check("the other one goes home", game.in_lair and game.local_player().slots == ["fire", "earth"] and game._arena_shown == Game.LAIR)
	_check("the duel stays behind", game._gates.is_empty() and not game.match_over)
	game.join("127.0.0.1")
	await create_timer(0.3).timeout
	_check("joining shows the waiting screen", game.hud._waiting.visible and not game.in_lair)
	game.leave("")
	await create_timer(0.3).timeout
	_check("cancelling brings you back", game.in_lair and game.local_player() != null and not game.hud._waiting.visible)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	quit(1 if failed else 0)


func _coins_out() -> int:
	return get_nodes_in_group("lair_things").filter(func(n: Node) -> bool: return n is Coin).size()


func _big(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in shape:
		out.append(p * 200.0)
	return out


## A person's version: stretched, tilted, corners off by up to a tenth, and wobbly in between.
func _shaky(shape: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var tilt := randf_range(-0.15, 0.15)
	var stretch := Vector2(randf_range(0.8, 1.2), randf_range(0.8, 1.2))
	var few := shape.size() < 10
	var corners := PackedVector2Array()
	for p in shape:
		corners.append(p + Vector2(randf_range(-0.1, 0.1), randf_range(-0.1, 0.1)) * (1.0 if few else 0.3))
	for i in range(1, corners.size()):
		for s in (6 if few else 1):
			var p := corners[i - 1].lerp(corners[i], s / 6.0) + Vector2(randf_range(-0.02, 0.02), randf_range(-0.02, 0.02))
			out.append((p * stretch).rotated(tilt) * 200.0)
	return out


func _draw(shape: PackedVector2Array) -> void:
	me.stroke = PackedVector2Array()
	for p in shape:
		me.stroke.append(p * 200.0)
	me.finish_stroke()


func _walk_up(stand: WandStand, offset: Vector3) -> void:
	me.jump_to((stand.global_position + offset) * Vector3(1, 0, 1))
	me.rotation.y = atan2(offset.x, offset.z)  # and looks at it


func _walk(to: Vector3) -> void:
	for i in 240:
		var way := (to - me.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return
		me._move(way.normalized(), 1.0 / 60.0)
		await physics_frame


func _use() -> void:
	await create_timer(0.15).timeout
	Input.action_press("swap")
	await create_timer(0.1).timeout
	Input.action_release("swap")
	await create_timer(0.1).timeout


func _press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await create_timer(0.1).timeout
	var up := event.duplicate()
	up.pressed = false
	Input.parse_input_event(up)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
