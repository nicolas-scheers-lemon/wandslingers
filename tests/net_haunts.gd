extends SceneTree
## Two real processes in the tavern, up the tower and out at sea. Run one with "-- role=host", and a second later
## another with "-- role=join".

var game: Game
var role := "host"


func _initialize() -> void:
	create_timer(80.0).timeout.connect(quit.bind(2))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7885
	root.add_child(game)
	await process_frame
	var oops := await _story()
	print("[haunts %s] %s" % [role, "PASS" if oops == "" else "FAIL " + oops])
	await create_timer(0.8).timeout
	quit(0 if oops == "" else 1)


func _story() -> String:
	var host := role == "host"
	if host:
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.company.size() == 2 and game.players.size() > 2, 15.0):
		return "never met"
	await create_timer(1.2).timeout
	var me := game.local_player()
	var id := me.peer_id
	var other: int = game.company.keys().filter(func(i: int) -> bool: return i != id)[0]
	var places := game.keeper.places
	game.profile.coins = 60

	# Both at the cards: you see each other's bets, and both are paid
	var cards: TableCards = places.cards
	me.jump_to(TableCards.spot(0 if host else 1) + Vector3.UP * 0.05)
	await create_timer(0.4).timeout
	cards._seat = 0 if host else 1
	cards.tap()
	if not await _until(func() -> bool: return cards.shown.hands.size() == 2, 5.0):
		return "not both at the cards: %s" % cards.shown
	await create_timer(0.6).timeout
	cards.wave()
	if not await _until(func() -> bool: return cards.shown.phase in ["play", "house"], 8.0):
		return "no cards"
	if cards.shown.house[1] != -1 and cards.shown.phase == "play":
		return "you can see his second card"
	await create_timer(0.6).timeout
	cards.wave()
	if not await _until(func() -> bool: return cards.shown.phase == "done", 15.0):
		return "he never finished"
	var fair := 55 + TableCards.worth(cards.shown.hands[id].cards, cards.shown.house, 5)
	if not await _until(func() -> bool: return game.profile.coins == fair, 2.0):
		return "paid wrong: %d, not %d" % [game.profile.coins, fair]

	# Liar's dice: only your own dice are told to you, and then somebody is caught
	var dice: TableDice = places.dice
	me.jump_to(LairTavern.DICE + Vector3(0.8 if host else -0.8, 0.05, 2.2))
	dice._seat = 0 if host else 1
	dice.tap()
	if not await _until(func() -> bool: return dice.shown.phase == "bid" and dice.hidden.size() == 3, 10.0):
		return "no dice: %s" % dice.shown
	if not host and not dice._under.is_empty():
		return "the guest knows everybody's dice"
	var calls := 0
	for i in 500:
		if dice.shown.phase == "open":
			calls += 1
			break
		if dice._my_turn():
			if dice.shown.bid.is_empty() or dice.shown.bid[0] < 3:
				dice.tap()
			else:
				dice.wave()
		await create_timer(0.05).timeout
	if calls == 0 or dice.shown.open.size() < 3:
		return "nobody was ever called a liar"

	# The same chickens and the same end
	var pit: HenPit = places.pit
	if pit._hens.size() != 2:
		return "no chickens"
	if host:
		pit.asked(1, "bet", 0)
		pit._wait = 0.3
	if not await _until(func() -> bool: return not pit._script.is_empty(), 5.0):
		return "no fight"
	if not await _until(func() -> bool: return pit._hens[0]._out or pit._hens[1]._out, 40.0):
		return "no winner"
	if not pit._hens[1 - pit._winner]._out:
		return "the wrong one fell over"

	# One turns the telescope, both see where the portal goes; one flies, the other sees it
	if not host:
		game.point_portal(3)
	if not await _until(func() -> bool: return game.arena_choice == 3, 3.0):
		return "the telescope is only for one"
	me.jump_to(LairTower.TOWER + Vector3(0, LairTower.LOFT + 0.05, 1.7))
	await create_timer(0.6).timeout
	if not host:
		places.tower.ask("fly")
	if not await _until(func() -> bool: return game.players[id if not host else other].holder != null, 3.0):
		return "nobody flew"
	await create_timer(2.0).timeout
	var flier: Player = game.players[id if not host else other]
	if flier.global_position.y < 9.0 or flier.global_position.distance_to(LairTower.TOWER) < 14.0:
		return "the flight looks wrong: %s" % flier.global_position
	if not await _until(func() -> bool: return flier.holder == null, 8.0):
		return "never came down"

	# To sea, both in one boat, and it comes for both
	var sea: Seaside = places.sea
	me.jump_to(Vector3(16.4, 0.6, -121.5 if host else -120.6))
	await create_timer(0.7).timeout
	if not host:
		sea.ask("row")
	if not await _until(func() -> bool: return me.holder != null and game.players[other].holder != null, 4.0):
		return "not both in the boat"
	if not await _until(func() -> bool: return me.holder == null and game.players[other].holder == null and Seaside.on_rock(me.global_position), Seaside.TRIP + 3.0):
		return "not on the rock: %s" % me.global_position
	if not await _until(func() -> bool: return sea.up, 8.0):
		return "it did not come"
	if sea.full != Seaside.HEALTH + Seaside.EACH_MORE:
		return "not made for two: %d" % sea.full
	await create_timer(2.0).timeout
	if host:
		sea._next_move = 99.0
		game.climb.marks.clear(Seaside.PLACE_ID)
		sea.health = 3.0
	else:
		await create_timer(0.8).timeout
		sea.serpent.pain = 0.0
		game.request_cast.rpc_id(1, "spark", sea.serpent.heart(), 0.9)
	var close := func() -> bool: return not sea.up
	if host:
		await create_timer(2.5).timeout
		if sea.up:  # it was not where the guest thought
			game.keeper.server_struck(me.chest_position(), sea.serpent.heart(), 0.3, 1, "fireball")
	if not await _until(close, 6.0):
		return "it is still there"
	if not await _until(func() -> bool: return game.arena.get_children().any(func(n: Node) -> bool: return n is Coin and n.global_position.z < -150.0), 2.0):
		return "no coins for me"
	return ""


func _until(what: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if what.call():
			return true
		await process_frame
	return false
