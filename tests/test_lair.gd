extends SceneTree
## godot --headless --path . -s tests/test_lair.gd
## The lair: portals, shop, rack, coins, the two wand slots, the basement and saving.

const SAVE := "user://test_save.cfg"

var game: Game
var me: Player
var failed := false


func _initialize() -> void:
	create_timer(58.0).timeout.connect(quit.bind(2))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	game = load("res://scenes/main.tscn").instantiate()
	_check("tests never use the real save", not game.profile._saving)
	game.profile = Profile.new(SAVE, true)
	game.port = 7790  # the online test may be running too
	root.add_child(game)
	await create_timer(0.4).timeout
	me = game.local_player()
	game.keeper._scattered = [6, 7, 8, 9, 10]  # all downstairs, so none gets picked up by chance
	game.keeper._fill_room()
	var lair: Lair = game.arena
	_check("the game starts in the lair, bare-handed and broke", game.in_lair and me.slots == ["", ""] and game.profile.coins == 0)
	_check("standing on the hall floor (%.2f m)" % me.global_position.y, me.is_on_floor() and absf(me.global_position.y) < 0.1)

	# Shop
	_walk_up(lair.shop[0], Vector3(1.1, 0, 0))
	await _use()
	_check("no coins, no wand", game.profile.owned.is_empty() and "100" in game.keeper.prompt)
	game.earn(330)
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
	me.jump_to(Vector3(8.5, 0.05, -0.6))
	me.is_local = false
	me.set_physics_process(false)
	await _walk(Vector3(8.5, 0, 7.2))
	_check("the stairs lead down (%.2f m)" % me.global_position.y, absf(me.global_position.y - Lair.CELLAR) < 0.1)
	await _walk(Vector3(3, 0, 6))
	_check("and out into the basement", me.global_position.x < 3.6)
	await _walk(Vector3(8.5, 0, 7.2))
	await _walk(Vector3(8.5, 0, -0.8))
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

	# Pots and loose coins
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
	var spot: Vector3 = lair_now.loose_coins[game.keeper._scattered[0]]
	purse = game.profile.coins
	if not game.keeper._taken.has(game.keeper._scattered[0]):
		me.jump_to(spot + Vector3.UP * 0.05)
		await create_timer(0.5).timeout
	_check("a loose coin was picked up", game.keeper._taken.has(game.keeper._scattered[0]))
	game.enter_lair()
	await create_timer(0.2).timeout
	me = game.local_player()
	_check("pots stay broken when you walk back in", get_nodes_in_group("pots").size() == after)

	# Portals
	me.jump_to(Vector3(0, 0, -6.9))
	await create_timer(0.2).timeout
	_check("the middle portal opens the online panel", game.hud._online.visible and game.in_lair)
	game.host()
	_check("hosting lets you wait in the lair", game.is_hosting() and game.in_lair and not game.hud._online.visible)
	await create_timer(0.2).timeout
	_check("and the portal does not reopen until you step away", not game.hud._online.visible)
	me.jump_to(Vector3(5.2, 0, -4))
	await create_timer(0.2).timeout
	me.jump_to(Vector3(5.2, 0, -6.9))
	await create_timer(0.3).timeout
	me = game.local_player()
	_check("the right portal starts a duel in Witchwood", not game.in_lair and game._arena_shown == 1 and not game.is_hosting())
	_check("with your own wands, and one for the bot", me.slots == ["fire", "earth"] and game.opponent_of(1).slots[0] != "")
	await create_timer(2.2).timeout
	var bot := game.opponent_of(1)
	bot.set_physics_process(false)
	var had := game.profile.coins
	for i in 3:
		game.round_active = true
		game._server_damage(bot, 500.0)
	_check("winning pays (%d coins)" % (game.profile.coins - had), game.match_over and game.profile.coins - had == 3 * Game.ROUND_COINS + Game.WIN_COINS)
	await _press("home")
	await create_timer(0.1).timeout
	_check("a finished duel brings the pots back", get_nodes_in_group("pots").size() == game.arena.pots.size())
	_check("B goes home", game.in_lair and game.local_player().slots == ["fire", "earth"] and game._arena_shown == Game.LAIR)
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


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
