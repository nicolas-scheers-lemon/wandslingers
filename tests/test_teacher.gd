extends SceneTree
## The tortoise, choosing in a shop, the speed of the mouse, and friends with another version of the game.
##   godot --headless --path . -s tests/test_teacher.gd

const WRONG := "7:0123456789abcdef"

var game: Game
var me: Player
var failed := 0


func _initialize() -> void:
	create_timer(55.0).timeout.connect(func() -> void:
		print("FAIL took too long")
		quit(1))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7674
	game.steam = load("res://tests/fake_door.gd").new()
	game.steam.port = 7974
	root.add_child(game)
	await create_timer(0.8).timeout
	me = game.local_player()
	game.hud.set_paused(false)
	await _lessons()
	await _shop()
	await _versions()
	print("failed: %d" % failed)
	quit(mini(failed, 1))


func _lessons() -> void:
	var teacher: Teacher = game.keeper.places.teacher
	_check("somebody new finds chalk on the floor", game.profile.is_new() and teacher._path.get_child_count() > 8)
	me.jump_to(Teacher.SPOT + Vector3(0, 0.05, 2.6))
	await create_timer(0.4).timeout
	_check("he starts with the spark", teacher.spell == "spark" and teacher.step == "draw")
	_draw("leap")
	_check("another shape is not it", teacher.step == "draw")
	me.loaded = ""
	_draw("spark")
	await create_timer(0.1).timeout
	_check("drawn, now it has to be thrown (%s)" % teacher.step, me.loaded == "spark" and teacher.step == "cast")
	me.mana = 100.0
	me.fire_at(me.aim_point())
	await create_timer(0.2).timeout
	_check("and that was good", teacher.step == "good" and teacher._done.has("spark"))
	await create_timer(2.0).timeout
	_check("then the leap", teacher.spell == "leap" and teacher.step == "draw")
	_draw("leap")
	await create_timer(0.1).timeout
	me.fire_at(me.aim_point())
	await create_timer(0.3).timeout
	_check("ten coins for your first lesson", game.profile.taught and game.profile.coins == Teacher.FIRST_PAY)
	await create_timer(2.2).timeout
	me.jump_to(Teacher.SPOT + Vector3(0, 0.05, 2.0))
	await create_timer(0.8).timeout
	var before := teacher.spell
	await _press_e()
	_check("E is the next one", teacher.spell != before)
	# Half as fast a mouse has to go twice as far
	game.sounds._settings.set_value("hands", "mouse", 0.0)
	var yaw := me.rotation.y
	me._look(Vector2(30, 0) * game.sounds.mouse_speed())
	_check("a slow mouse turns you a third as far", is_equal_approx(yaw - me.rotation.y, 10 * Player.MOUSE_SENSITIVITY))
	game.sounds._settings.set_value("hands", "mouse", 0.5)


func _shop() -> void:
	var lair: Lair = game.arena
	game.profile.coins = 500
	me.jump_to(Vector3(-6.4, 0.05, 0.6))
	me.rotation.y = PI / 2.0
	await create_timer(0.4).timeout
	var first := _chosen(lair.shop)
	me.rotation.y = PI / 2.0 + 0.5
	await create_timer(0.3).timeout
	var second := _chosen(lair.shop)
	_check("one wand steps forward, and another when you look at that (%s, %s)" % [first, second], first.size() == 1 and second.size() == 1 and first != second)
	await _press_e()
	_check("and that is the one you buy", game.profile.owned == [game.keeper._names[second[0]]])
	me.jump_to(Vector3(0, 0.05, 2.6))
	await create_timer(0.3).timeout
	_check("none when you walk away", _chosen(lair.shop).is_empty())
	var snails: SnailRace = game.keeper.places.snails
	me.jump_to(Vector3(snails.position.x - 0.6, 0.05, snails.position.z - 1.6))
	me.rotation.y = PI
	var seen := {}
	for i in 14:
		me.pivot.rotation.x = -0.15 - i * 0.05
		await create_timer(0.1).timeout
		seen[snails._chosen] = true
	_check("you can look at each of the four snails (%s)" % [seen.keys()], range(4).all(func(i: int) -> bool: return seen.has(i)))
	var which := snails._chosen
	await _press_e()
	_check("your coins go on the one that hops", snails.shown.bets.get(1, [-1])[0] == which)
	await create_timer(0.1).timeout
	_check("and it carries your flag", snails._flags[which].visible and snails._flags.filter(func(f: Node3D) -> bool: return f.visible).size() == 1)


func _versions() -> void:
	_check("a build and the project it came from are the same", Edition.same("12:" + Edition.fingerprint()) and not Edition.same(WRONG) and not Edition.same(""))
	game.host()
	await create_timer(0.3).timeout
	_check("somebody with the same version gets in", await _visitor(Edition.mine(), 1.0))
	_check("another version does not", not await _visitor(WRONG, 1.0))
	_check("and you hear why", is_instance_valid(game.hud._letter))
	_check("nor one that says nothing", not await _visitor("", Game.ANSWER + 2.5) and (multiplayer_of() as SceneMultiplayer).get_authenticating_peers().is_empty())
	game.stop_hosting()
	await create_timer(0.3).timeout
	# And the other way round: their lair is another version
	for says: String in [WRONG, ""]:
		var theirs := SceneMultiplayer.new()
		theirs.auth_callback = func(_id: int, _data: PackedByteArray) -> void: pass
		theirs.peer_authenticating.connect(func(id: int) -> void:
			if says != "":
				theirs.send_auth(id, says.to_utf8_buffer())
			theirs.complete_auth(id))
		var door := ENetMultiplayerPeer.new()
		door.create_server(7675 if says == "" else 7676)
		theirs.multiplayer_peer = door
		game.port = 7675 if says == "" else 7676
		game.join("127.0.0.1")
		var home := false
		for i in 100:
			theirs.poll()
			await create_timer(0.1).timeout
			if game.in_lair:
				home = true
				break
		_check("you are home again with a letter", home and is_instance_valid(game.hud._letter) and not game.together())
		door.close()
		await create_timer(0.2).timeout


func multiplayer_of() -> MultiplayerAPI:
	return game.multiplayer


func _visitor(says: String, secs: float) -> bool:
	var api := SceneMultiplayer.new()
	api.auth_callback = func(_id: int, _data: PackedByteArray) -> void: pass
	api.peer_authenticating.connect(func(id: int) -> void:
		if says != "":
			api.send_auth(id, says.to_utf8_buffer())
		api.complete_auth(id))
	var peer := WebSocketMultiplayerPeer.new()
	peer.create_client("ws://127.0.0.1:%d" % game.steam.get("port"))
	api.multiplayer_peer = peer
	var got_in := false
	var until := Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < until:
		api.poll()
		await process_frame
		got_in = got_in or 1 in api.get_peers()
	peer.close()
	await create_timer(0.3).timeout
	return got_in


func _chosen(stands: Array) -> Array:
	return range(stands.size()).filter(func(i: int) -> bool: return stands[i].chosen)


func _draw(spell: String) -> void:
	var line := PackedVector2Array()
	var shape := Spells.shape_points(spell)
	for i in range(1, shape.size()):
		for k in 20:
			line.append(shape[i - 1].lerp(shape[i], k / 19.0) * 260.0)
	me.stroke = line
	me.drawing = true
	me.pressed_at = Time.get_ticks_msec() - 900
	me.finish_stroke()


func _press_e() -> void:
	Input.action_press("swap")
	for i in 2:
		await physics_frame
	Input.action_release("swap")
	await create_timer(0.1).timeout


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failed += 1
