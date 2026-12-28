extends SceneTree
## The trip between worlds: how long it takes, that nothing starts without you, and calling a friend.

var game: Game
var failed := 0


func _initialize() -> void:
	create_timer(50.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7893
	var trip: Voyage = game.get_node("HUD")._waiting
	trip.length = Voyage.LENGTH  # other tests skip it
	root.add_child(game)
	await process_frame
	_check("the game opens with it", trip.visible and game.hud.on_the_way() > 2.5 and game.hud.is_busy())
	var from := Time.get_ticks_msec()
	await _until(func() -> bool: return not trip.visible, 8.0)
	_check("about three seconds (%d ms)" % (Time.get_ticks_msec() - from), absi(Time.get_ticks_msec() - from - 3200) < 900)
	_check("then you are home, and the room with your face is gone", game.in_lair and game.hud.on_the_way() == 0.0 and not game.hud.is_busy() and trip._room == null)

	game.practice(2)
	var me := game.local_player()
	_check("again on the way to a duel", trip.visible and not game.round_active)
	await _until(func() -> bool: return trip._room != null, 2.0)
	_check("with your own face", trip._you.animal == me.model.animal and trip._wet.size() == 6)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var early := [false]
	await _until(func() -> bool:
		early[0] = early[0] or game.round_active
		return not trip.visible, 8.0)
	_check("nobody starts while you travel", not early[0])
	await _until(func() -> bool: return game.round_active, 4.0)
	_check("and soon after you arrive it begins", game.round_active)
	game._server_new_round()
	_check("no trip between rounds", not trip.visible)

	game.join("127.0.0.1")
	await create_timer(0.4).timeout
	_check("calling a friend starts one too", trip.calling() and not game.in_lair)
	game.leave("")
	_check("you can turn back", game.in_lair and not trip.calling())
	await _until(func() -> bool: return not trip.visible, 8.0)
	_check("and it ends at home", not trip.visible and not game.hud.is_busy())
	print("done, %d failed" % failed)
	quit(1 if failed else 0)


func _until(what: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end and not what.call():
		await process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += 0 if ok else 1
