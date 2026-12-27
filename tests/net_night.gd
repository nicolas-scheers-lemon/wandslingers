extends SceneTree
## Two to four real processes stand guard together. Run one with "-- role=host count=2", and a second later the others
## with "-- role=a count=2" (and b and c, for four). They ring the bell, see the same pests, bring a fallen friend
## back, are robbed, shop, and kill the boss.

var game: Game
var night: NightShift
var role := "host"
var count := 2


func _initialize() -> void:
	create_timer(80.0).timeout.connect(quit.bind(2))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
		if a.begins_with("count="):
			count = int(a.trim_prefix("count="))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7820 + count
	for a in OS.get_cmdline_user_args():
		if a.begins_with("port="):  # several of these at once
			game.port = int(a.trim_prefix("port="))
	root.add_child(game)
	await process_frame
	night = game.night
	var oops := await _story()
	print("[%s] %s" % [role, "PASS" if oops == "" else "FAIL " + oops])
	await create_timer(0.5).timeout  # let the last word get through
	quit(0 if oops == "" else 1)


func _story() -> String:
	if role == "host":
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.company.size() == count, 15.0):
		return "never met"
	await create_timer(1.0).timeout
	# One rings while the others are still away: nothing happens. Then all come.
	var turn: int = game.company.keys().find(multiplayer_id())
	if role != "host":
		game.local_player().jump_to(LairGrounds.BELL + Vector3(1.0, 0, 0))
		game.ask_garden("ring", 0)
	await create_timer(2.5).timeout
	if not game.in_lair:
		return "it began without the host"
	game.local_player().jump_to(LairGrounds.BELL + Vector3(1.0 + turn, 0, 0.5))
	await create_timer(1.0).timeout
	if role == "a":
		game.ask_garden("ring", 0)
	if not await _until(func() -> bool: return night.on and game.round_active, 12.0):
		return "the bell did not take us"
	if night.mages().size() != count or not game.foes_of(multiplayer_id()).all(func(p: Player) -> bool: return p is Pest):
		return "not all here, or not all friends: %s, company %s, foes %s" % [game.players.keys(), game.company.keys(), game.foes_of(multiplayer_id()).map(func(p: Player) -> int: return p.peer_id)]

	# Everyone sees the same pest in the same place, and it walks smoothly
	if role == "host":
		night.wave = 1
		night._queue = ["imp"] as Array[String]
		night._next = 999.0
		night._server_spawn("pumpkin", Vector3(-12, 0, -8))
	if not await _until(func() -> bool: return night.pests().size() == 1, 5.0):
		return "no pumpkin"
	var pest: Pest = night.pests()[0]
	var last := pest.global_position
	var most := 0.0
	var far := 0.0
	for i in 150:
		await physics_frame
		most = maxf(most, last.distance_to(pest.global_position))
		far += last.distance_to(pest.global_position)
		last = pest.global_position
	if far < 2.5 or most > 0.2:
		return "the pumpkin walks oddly (%.1f m, at most %.2f a step)" % [far, most]
	# A guest's fireball cracks it, for all to see
	if role == "host":
		await create_timer(0.3).timeout
		var a: int = game.company.keys().filter(func(id: int) -> bool: return id != 1)[0]
		game.server_shoot(a, "fireball", pest.chest_position() + Vector3(0, 0, 3), pest.chest_position(), 0.5)
	if not await _until(func() -> bool: return pest.health < pest.full, 4.0):
		return "the fireball did nothing here"
	await create_timer(0.5).timeout
	if role == "host":
		night.server_hurt(pest, 200.0, false, game.local_player(), true)
	if not await _until(func() -> bool: return night.pests().is_empty(), 3.0):
		return "the pumpkin did not die here"

	# The first guest falls. They and the host draw the rune, and the others see them get up.
	var guest: int = game.company.keys().filter(func(id: int) -> bool: return id != 1).min()
	var fallen: Player = game.players[guest]
	if role == "host":
		game._server_damage(fallen, 500.0)
	if not await _until(func() -> bool: return fallen.is_soul() and night.souls.has(guest), 4.0):
		return "nobody fell"
	if not game.round_active:
		return "and that ended it"
	if multiplayer_id() == guest:
		fallen.jump_to(Vector3(5, 0, 5))
		await create_timer(1.0).timeout
		if night.soul_near(fallen) != guest:
			return "a ghost cannot draw its own rune"
		_draw(fallen, night.souls[guest])
	elif role == "host":
		game.local_player().jump_to(Vector3(6.5, 0, 5))
		await create_timer(2.0).timeout
		if not fallen.down:
			return "one drawing was enough"
		if night.soul_near(game.local_player()) != guest:
			return "the host does not see the ghost near (%s)" % fallen.global_position
		_draw(game.local_player(), night.souls[guest])
	if not await _until(func() -> bool: return not fallen.down and night.souls.is_empty() and night._glyphs.is_empty(), 6.0):
		return "the ghost was not brought back"
	await create_timer(0.4).timeout
	if fallen.health < 50.0 or fallen.health > 61.0:
		return "back with %.0f health" % fallen.health

	# An imp takes the guest's own coins
	game.profile.coins = 30
	if role == "host":
		night._server_spawn("imp", fallen.global_position + Vector3(2.5, 0, 0))
		(night.pests()[0] as Pest)._greedy = true
		game.local_player().jump_to(Vector3(-12, 0, 8))
	elif multiplayer_id() != guest:
		game.local_player().jump_to(Vector3(-12, 0, 6))
	if not await _until(func() -> bool: return night.pests().size() == 1 and night.pests()[0].loot == 4, 6.0):
		return "nobody was robbed"
	if game.profile.coins != (26 if multiplayer_id() == guest else 30):
		return "the wrong purse: %d" % game.profile.coins
	await create_timer(0.3).timeout
	if role == "host":
		night.server_hurt(night.pests()[0], 99.0, false, game.local_player(), false)
		await create_timer(0.5).timeout
		night._queue.clear()

	# The break: everyone sees the same cart, and the guest buys
	if not await _until(func() -> bool: return night.resting, 5.0):
		return "no break"
	if multiplayer_id() == guest:
		game.local_player().jump_to(NightGarden.WARES[0] + Vector3(0, -0.9, -1.0))
		await create_timer(0.8).timeout
		night.request_buy.rpc_id(1, 0)
	if not await _until(func() -> bool: return night.wands[0] in fallen.slots, 5.0):
		return "the guest has no wand (%s, %s)" % [night.wands, fallen.slots]
	await create_timer(1.0).timeout

	# The boss, who is worth more with more of you
	if role == "host":
		night._server_wave(5)
		night._queue.clear()
		game.hunt.time = game.hunt.after + Hunt.WARNING - 0.5
	if not await _until(func() -> bool: return night.boss != null and game.hunt.hunter != null, 8.0):
		return "no boss"
	if absf(night.boss.full - 240.0 * (1.0 + 0.65 * (count - 1))) > 1.0:
		return "a boss with %.0f health" % night.boss.full
	await create_timer(1.5).timeout
	if role == "host":
		night.server_hurt(night.boss, 9999.0, false, game.local_player(), false)
	if not await _until(func() -> bool: return game.match_over and game.hunt.hunter == null, 6.0):
		return "the night did not end"
	if not await _until(func() -> bool: return game._gates.size() == 2, 5.0):
		return "no way home"
	await create_timer(1.0).timeout
	if role == "host":
		game._request_rematch.rpc_id(1)
	if not await _until(func() -> bool: return game.round_active and night.wave == 0 and night.pests().is_empty(), 8.0):
		return "no second night"

	# Everyone falls: the pot brings all of you back
	if role == "host":
		for p: Player in night.mages():
			game._server_damage(p, 500.0)
	var me := game.local_player()
	if not await _until(func() -> bool: return me.down, 3.0):
		return "I did not fall"
	if not await _until(func() -> bool: return night.mages().all(func(p: Player) -> bool: return not p.down), 8.0):
		return "the pot did not bring us back"
	return "" if night.pot == 60.0 else "the pot has %.0f" % night.pot


func _draw(me: Player, rune: String) -> void:
	me.stroke = PackedVector2Array()
	for point in Spells.shape_points(rune):
		me.stroke.append(Vector2(600, 400) + point * 150.0)
	me.pressed_at = -9999
	me.finish_stroke()


func multiplayer_id() -> int:
	return game.multiplayer.get_unique_id()


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
