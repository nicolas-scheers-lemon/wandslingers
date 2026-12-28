extends SceneTree
## Finding friends through Steam, with a stand-in for Steam. Run with: godot --headless --path . -s tests/test_steam_door.gd

const Fake := preload("res://tests/fake_door.gd")

var game: Game


func _initialize() -> void:
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL took too long")
		quit(1))
	var plain := SteamDoor.new()
	root.add_child(plain)
	_check("without a window the game stays off Steam", not plain.on)
	plain.free()
	_check("names keep to our own letters (%s)" % SteamDoor.readable("Bob\u4e2d the \u2603 Extraordinary Wizard"), SteamDoor.readable("Bob\u4e2d").begins_with("Bob") and SteamDoor.readable("Bob the Extraordinary Wizard").length() <= 16)
	_check("and a name without any is still a friend", SteamDoor.readable("\u4e2d\u6587") == "A friend")

	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7792
	var door := Fake.new()
	door.port = 7794
	game.steam = door
	root.add_child(game)
	await create_timer(0.8).timeout
	var slate := game.keeper.slate
	_check("the stone says that nobody calls", "Nobody" in slate._text.text)

	door.friends = [{"id": 11, "name": "Ada"}, {"id": 12, "name": "Bob"}] as Array[Dictionary]
	await create_timer(1.7).timeout
	_check("a friend's fire is announced", is_instance_valid(game.hud._letter))
	_check("and they are on the stone", "Ada" in slate._text.text and "Bob" in slate._text.text)
	game.local_player().jump_to(Lair.ALTAR)
	await create_timer(0.2).timeout
	var runes: float = (game.arena as Lair).altar_runes.emission_energy_multiplier
	await create_timer(0.4).timeout
	_check("the runes breathe", absf(runes - (game.arena as Lair).altar_runes.emission_energy_multiplier) > 0.05)

	# The fire
	game.host()
	await create_timer(1.7).timeout
	_check("lighting the bowl opens the door on Steam", game.is_hosting() and door.burning and not game.multiplayer.multiplayer_peer is ENetMultiplayerPeer)
	slate.open()
	_key(KEY_TAB)
	await create_timer(1.7).timeout
	_check("turning the stone takes the fire along to addresses", game.is_hosting() and not door.burning and game.multiplayer.multiplayer_peer is ENetMultiplayerPeer and "I am at" in slate._text.text)
	_key(KEY_TAB)
	await create_timer(1.7).timeout
	_check("and back again", game.is_hosting() and door.burning)

	# Strangers and crowds
	door.trusted = false
	_check("a stranger does not get in", not await _knock_once())
	door.trusted = true
	_check("a friend does", await _knock_once())
	var guests: Array[SceneMultiplayer] = []
	for i in 4:
		guests.append(_guest())
	for i in 90:
		for g in guests:
			g.poll()
		await process_frame
	var inside := guests.filter(func(g: SceneMultiplayer) -> bool: return 1 in g.get_peers()).size()
	_check("no more than three at once (%d)" % inside, inside == 3)
	for g in guests:
		g.multiplayer_peer.close()
	await create_timer(0.3).timeout
	game.stop_hosting()
	await create_timer(1.7).timeout
	_check("putting out the fire hides you", not door.burning and not game.is_hosting())

	# Going to a friend
	if not slate.reading:
		slate.open()
	await create_timer(0.1).timeout
	_check("the first friend is picked", "- Ada -" in slate._text.text)
	_key(KEY_DOWN)
	await create_timer(0.1).timeout
	_check("down picks the next", "- Bob -" in slate._text.text)
	door.silent = true
	var deaf := TCPServer.new()  # takes the call and says nothing
	deaf.listen(game.steam.get("port") + 1, "127.0.0.1")
	_key(KEY_ENTER)
	await create_timer(0.2).timeout
	_check("enter takes you there", not game.in_lair)
	for i in 240:
		await create_timer(0.1).timeout
		if game.in_lair:
			break
	_check("a friend who does not answer sends you home", game.in_lair and not game.is_hosting() and game.local_player() != null)
	quit()


func _guest(says := Edition.mine()) -> SceneMultiplayer:
	var api := SceneMultiplayer.new()
	api.auth_callback = func(_id: int, _data: PackedByteArray) -> void: pass
	api.peer_authenticating.connect(func(id: int) -> void:
		api.send_auth(id, says.to_utf8_buffer())
		api.complete_auth(id))
	var peer := WebSocketMultiplayerPeer.new()
	peer.create_client("ws://127.0.0.1:%d" % game.steam.get("port"))
	api.multiplayer_peer = peer
	return api


func _knock_once(says := Edition.mine()) -> bool:
	var api := _guest(says)
	var got_in := false
	for i in 60:
		api.poll()
		await process_frame
		got_in = got_in or 1 in api.get_peers()
	api.multiplayer_peer.close()
	await create_timer(0.2).timeout
	return got_in


func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	game.keeper.slate._input(event)


func _check(what: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", what)
