extends SceneTree
## godot --headless --path . -s tests/test_night.gd
## The Night Shift, alone: how it starts, what the pests do and what hurts them, the pot, the cart, the boss and the dawn.

var game: Game
var me: Player
var night: NightShift
var failed := false


func _initialize() -> void:
	create_timer(150.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7788
	root.add_child(game)
	await process_frame
	night = game.night

	# The bell at home
	me = game.local_player()
	me.global_position = LairGrounds.BELL + Vector3(1.0, 0.1, -0.5)
	await _frames(20)
	_check("the bell at home shows its tag", game.keeper.tag.visible)
	await _press_e()
	await create_timer(1.0).timeout
	_check("it rings first", game.in_lair)
	await create_timer(1.2).timeout
	_check("and takes you to the night garden", not game.in_lair and night.on and game._arena_shown == Game.NIGHT)
	_check("which is no place to duel", Game.NIGHT > Game.LAIR)
	me = game.local_player()
	await _until(func() -> bool: return game.round_active, 5.0)
	_check("you are the only one there", game.players.size() == 1 and game.foes_of(1).is_empty())

	# The first wave
	night._left = 0.0
	await _until(func() -> bool: return night.pests().size() > 0, 8.0)
	_check("imps come out of the forest", night.wave == 1 and night.pests()[0].kind == "imp" and night.pests()[0].global_position.length() > 20.0)
	_check("six of them for one mage, eight for two, and pumpkins in the second wave",
		NightShift.wave_of(1, 1).size() == 6 and NightShift.wave_of(1, 2).size() == 8 and NightShift.wave_of(2, 1).count("pumpkin") == 2)
	_check("waves three and four bring ghosts", NightShift.wave_of(3, 1).has("ghost") and NightShift.wave_of(4, 4).count("ghost") == 5)
	await _alone()

	# An imp and your coins
	game.profile.coins = 10
	var imp := await _bring("imp", Vector3(0, 0, 13))
	imp._greedy = true
	me.global_position = Vector3(0, 0.05, 8)
	await _until(func() -> bool: return imp.loot > 0, 4.0)
	_check("an imp steals four coins (%d left) and some health (%.0f)" % [game.profile.coins, me.health], game.profile.coins == 6 and imp.loot == 4 and me.health == 96.0)
	var before := imp.global_position
	await create_timer(1.0).timeout
	_check("and runs for the trees with a bag (%.1f m)" % imp.global_position.distance_to(before), imp.state == "flee" and imp.look._sack.visible and imp.global_position.distance_to(before) > 2.5)
	game._server_damage(imp, 50.0, false, me)
	await _frames(3)
	_check("dead, it drops all of it", not is_instance_valid(imp) or not game.players.has(imp.peer_id))
	_check("in coins on the grass (%d)" % _coins(), _coins() == 5)
	imp = await _bring("imp", Vector3(4, 0, -22))
	imp._greedy = true
	imp.victim = 1
	imp.loot = 2
	imp.bolt()
	await _until(func() -> bool: return night.pests().is_empty(), 6.0)
	_check("one that reaches the trees is gone with them", night.pests().is_empty())

	# The others scratch at the pot
	me.global_position = Vector3(12, 0.05, 6)
	imp = await _bring("imp", Vector3(3, 0, -8))
	imp._greedy = false
	await _until(func() -> bool: return night.pot < 100.0, 6.0)
	_check("some imps go for the pot (%.1f)" % night.pot, night.pot < 100.0 and night.pot > 95.0)
	await _alone()

	# Armour
	var pumpkin := await _bring("pumpkin", Vector3(0, 0, -8))
	game.server_shoot(1, "spark", Vector3(0, 0.8, -4), pumpkin.chest_position(), 0.5)
	await _until(func() -> bool: return game._projectiles.is_empty(), 2.0)
	_check("a bolt does half on an armoured pumpkin (%.0f)" % pumpkin.health, pumpkin.health < pumpkin.full and pumpkin.health > pumpkin.full - 7.0 and pumpkin.armoured())
	pumpkin.health = pumpkin.full
	game.server_shoot(1, "spark", Vector3(0, 1.4, -5), pumpkin.global_position + Vector3(0, 0, 1.45), 0.5)
	await _until(func() -> bool: return game._projectiles.is_empty(), 2.0)
	_check("one in the ground beside it hurts too (%.0f)" % pumpkin.health, pumpkin.health < pumpkin.full - 4.0)
	pumpkin.health = 19.0
	game._server_damage(pumpkin, 6.0, false, me)
	_check("the plates fall off at half its health", pumpkin.health == 16.0 and not pumpkin.armoured())
	game._server_damage(pumpkin, 6.0, false, me)
	_check("and then everything hurts", pumpkin.health == 10.0)
	pumpkin.health = pumpkin.full
	var was := pumpkin.health
	game.server_shoot(1, "fireball", Vector3(0, 1.0, -3), pumpkin.chest_position(), 0.5)
	await _until(func() -> bool: return game._projectiles.is_empty(), 2.0)
	_check("a fireball cracks it, straight on (%.0f)" % pumpkin.health, pumpkin.health < was - 15.0)
	was = pumpkin.health
	me.equip(["earth", ""])
	me.global_position = pumpkin.global_position + Vector3(3.5, 0.05, 0)
	me.mana = 100.0
	await _frames(20)
	game.server_cast(1, "quake", Vector3.ZERO, 0.5)
	await _frames(3)
	_check("and so does a quake (%.0f)" % (pumpkin.health if is_instance_valid(pumpkin) else 0.0), not is_instance_valid(pumpkin) or pumpkin.health < was - 10.0)
	await _alone()
	pumpkin = await _bring("pumpkin", Vector3(-9, 0, -6))
	me.global_position = Vector3(14, 0.05, 6)
	night.pot = 100.0
	await _until(func() -> bool: return night.pot < 100.0, 9.0)
	_check("left alone it walks to the pot and rams it (%.0f)" % night.pot, night.pot == 96.0)
	me.global_position = pumpkin.global_position + Vector3(-1.4, 0.05, 0)
	me.health = 100.0
	await _until(func() -> bool: return me.health < 100.0, 4.0)
	_check("stand too close and it rams you (%.0f)" % me.health, me.health == 86.0)
	await _alone()

	# Ghosts
	me.global_position = Vector3(8, 0.05, 6)
	me.health = 100.0
	var ghost := await _bring("ghost", Vector3(12, 0, 6))
	ghost._left = 1.0
	_check("a ghost that circles you cannot be hit", not ghost.solid() and game.foes_of(1).is_empty() and ghost.collision_layer == 0)
	await _until(func() -> bool: return ghost.state == "wind", 4.0)
	_check("one that comes for you can", ghost.solid() and game.foes_of(1).has(ghost) and ghost.look.solid)
	await _until(func() -> bool: return ghost.state == "tired", 3.0)
	_check("stand still and it goes right through you (%.0f)" % me.health, me.health == 86.0)
	game._server_damage(ghost, 30.0, false, me)
	await _frames(2)
	_check("and then it is yours", night.pests().is_empty())

	# Spells that meet
	me.equip(["wind", ""])
	me.whirl_time = 3.0
	night.server_blaze(me)
	_check("fire in a whirlwind sets it alight", me.blaze_time >= 3.0)
	imp = await _bring("imp", me.global_position + Vector3(3.4, 0, 0))
	await _until(func() -> bool: return night.pests().is_empty(), 3.0)
	_check("and it burns whoever comes near", night.pests().is_empty())
	me.whirl_time = 0.0
	me.blaze_time = 0.0
	var row: Array[Pest] = []
	for i in 3:
		row.append(await _bring("pumpkin", Vector3(-6 + 3 * i, 0, -9)))
		row[i].kind = "ghost"  # something lightning can hurt
		row[i].state = "tired"
		row[i].slow_time = 2.0 if i < 2 else 0.0
		row[i].set_physics_process(false)
	night.server_arc(row[0], 5.0, me)
	_check("lightning leaps to what is chilled, and no further", row[1].health < row[1].full and row[2].health == row[2].full)
	await _alone()

	# The break, and the cart
	me.global_position = Vector3(0, 0.05, 8)
	me.health = 20.0
	night.pot = 60.0
	night._queue.clear()
	night.wave = 1
	await _until(func() -> bool: return night.resting, 2.0)
	_check("after a wave there is a break: you mend, and so does the pot", me.health == 100.0 and night.pot == 85.0)
	_check("and the cart opens with two wands, seeds and a brew", night._wares.size() == 4 and game.arena.cart_lamp.visible)
	_check("the pot boils over, so you know", game.arena._boil.size() == 3)
	game.profile.coins = 21
	me.equip(["", ""])
	me.global_position = NightGarden.WARES[0] + Vector3(0, -0.9, -1.0)
	await _frames(5)
	_check("with the price beside it", game.keeper.tag.visible and game.keeper.tag.price == 15)
	night.request_buy.rpc_id(1, 0)
	await _frames(3)
	_check("a wand for the night costs 15", me.wand == night.wands[0] and game.profile.coins == 6 and not me.wand in game.profile.owned)
	me.global_position = NightGarden.WARES[2] + Vector3(0, -0.9, -1.0)
	await _frames(3)
	night.request_buy.rpc_id(1, 2)
	await _frames(3)
	_check("two seeds cost 6", me.item == "seed" and me.item_left == 2 and game.profile.coins == 0)
	me.global_position = Vector3(6, 0.05, 6)
	await _frames(10)
	game.items.server_use(1, Vector3(6, 0, 2))
	await create_timer(0.6).timeout
	game.items.server_use(1, Vector3(9, 0, 4))
	await _frames(5)
	_check("and make two Snapjaws", game._zones.size() == 2 and me.item == "")
	await create_timer(0.7).timeout
	for i in 2:
		imp = await _bring("imp", Vector3(6, 0, 2))
		await create_timer(0.4 if i else 0.5).timeout
		_check("a Snapjaw kills an imp, number %d" % (i + 1), night.pests().is_empty() and game._zones.size() == 2)
		await create_timer(3.2).timeout
	await _alone()
	night._queue.clear()
	await _until(func() -> bool: return night.resting, 2.0)
	me.jump_to(NightGarden.BELL_POST + Vector3(1.0, 0.1, -0.8))
	await _frames(20)
	_check("the bell there shows its tag, right over it", game.keeper.tag.visible and Vector2(game.keeper.tag.global_position.x - game.arena.bell.global_position.x, game.keeper.tag.global_position.z - game.arena.bell.global_position.z).length() < 1.5)
	await _press_e()
	await create_timer(1.3).timeout
	_check("ring the bell and the next wave comes at once", night.wave == 2 and not night.resting and game.arena._boil.is_empty() and night._wares.is_empty())
	await _alone()

	# Falling, alone
	me.global_position = Vector3(3, 0.05, 6)
	night.pot = 90.0
	await _bring("imp", Vector3(0, 0, -20))
	game._server_damage(me, 500.0)
	await _frames(3)
	_check("you fall, and float there as a ghost", me.is_soul() and night.souls.has(1) and not me.can_act() and night.soul_near(me) == 1)
	await _until(func() -> bool: return not me.down, 5.0)
	_check("nobody left: the pot brings you back, for a price (%.0f)" % night.pot, not me.down and me.health == 100.0 and night.pot <= 50.0 and night.pot > 40.0)
	await _alone()

	# The boss
	night._server_wave(5)
	game.hunt.server_call("bouncer")
	night._queue.clear()
	game.hunt.time = game.hunt.after + Hunt.WARNING - 0.2
	await _until(func() -> bool: return night.boss != null and night.boss.solid(), 15.0)
	_check("the fifth wave brings a hunter", game.hunt.hunter != null and night.boss.health == 240.0)
	me.health = 100.0
	me.equip(["fire", ""])
	me.global_position = Vector3(15, 0.05, 0)
	game.hunt._next_trick = 99.0
	await create_timer(0.6).timeout
	was = night.boss.health
	game.server_shoot(1, "fireball", night.boss.chest_position() + Vector3(0, 0, 3), night.boss.chest_position(), 0.5)
	await _until(func() -> bool: return game._projectiles.is_empty(), 2.0)
	_check("and this one can be hurt, once a shot (%.0f)" % (was - night.boss.health), was - night.boss.health > 20.0 and was - night.boss.health < 32.0)
	night.server_hurt(night.boss, 120.0, false, me, false)
	_check("it smokes", game.hunt.hunter._smoke != null)
	game.keeper._broken = {1: true}
	game.profile.coins = 0
	night.server_hurt(night.boss, 500.0, false, me, false)
	await _frames(3)
	_check("and killed", night.boss == null and game.hunt.hunter == null and not game.hunt.warned)
	await _until(func() -> bool: return game.match_over, 2.0)
	_check("that is the end of the night", game.match_over and not game.round_active and game.profile.coins >= NightShift.DAWN_COINS)
	await create_timer(3.0).timeout
	_check("the sun comes up", game.arena.get_node("Moon").light_color.b < 0.8)
	_check("and two gates open", game._gates.size() == 2)

	# Again, and this time the pot runs dry
	game._request_rematch.rpc_id(1)
	await _until(func() -> bool: return game.round_active, 5.0)
	_check("another night begins", night.wave == 0 and night.pot == 100.0 and game.arena.get_node("Moon").light_color.b > 0.9)
	night._left = 0.0
	await _until(func() -> bool: return night.pests().size() > 0, 6.0)
	night.server_harm(200.0, Vector3.RIGHT)
	await _frames(3)
	_check("an empty pot is the end of it", game.match_over and game.profile.coins < 90)
	await create_timer(2.0).timeout
	game.leave("")
	await _frames(5)
	_check("home, with nothing left behind", game.in_lair and night.pests().is_empty() and not night.on)
	print("done, ", "with failures" if failed else "all fine")
	quit(1 if failed else 0)


## One pest, here, and nothing else in the garden.
func _bring(kind: String, where: Vector3) -> Pest:
	night.resting = false
	night.wave = maxi(1, night.wave)
	night._next = 999.0
	night._queue = ["imp"] as Array[String]  # or the wave would be over
	night._server_spawn(kind, where)
	var pest: Pest = night.pests()[-1]
	await _frames(2)
	return pest


func _alone() -> void:
	night._queue = ["imp"] as Array[String]
	night._next = 999.0
	for pest: Pest in night.pests():
		night._forget(pest.peer_id)
	game.hunt.called = false
	await _frames(2)


func _coins() -> int:
	return game.arena.get_children().filter(func(n: Node) -> bool: return n is Coin).size()


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(condition: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", what)
	failed = failed or not ok


## The real key, not only what it asks for.
func _press_e() -> void:
	Input.action_press("swap")
	await _frames(2)
	Input.action_release("swap")
	await _frames(1)
