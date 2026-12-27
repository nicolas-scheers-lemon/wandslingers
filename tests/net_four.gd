extends SceneTree
## Four real processes: three meet and duel, the fourth knocks during the duel, one walks out of it and comes back,
## then all four play a match. Run with "-- role=host", and role=a, role=b, role=c a second later.

var game: Game
var role := "host"
var flag := OS.get_temp_dir().path_join("wandslingers_four")  # tells c that the duel is on


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
	if role == "host" and FileAccess.file_exists(flag):
		DirAccess.remove_absolute(flag)
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7795  # not one the other tests use
	if "steam" in OS.get_cmdline_user_args():  # with a stand-in for Steam
		game.steam = load("res://tests/fake_door.gd").new()
	root.add_child(game)
	_play()


func _play() -> void:
	await process_frame
	_finish(await _story())


func _story() -> String:
	if role == "host":
		game.host()
	elif role == "c":
		if not await _until(func() -> bool: return FileAccess.file_exists(flag), 30.0):
			return "the duel never began"
		_go_there()
		await create_timer(1.5).timeout
		if game.together() or not game.hud._waiting.visible:
			return "was let in during a duel"
	else:
		_go_there()
	if role != "c":
		var oops := await _first_duel()
		if oops != "":
			return oops
	if not await _until(func() -> bool: return game.in_lair and game.company.size() == 4 and game.players.size() == 7, 45.0):
		return "never four at home (%s, %s)" % [game.company.keys(), game.players.keys()]
	await create_timer(1.0).timeout
	var ids := game.company.keys()
	game.local_player().jump_to(Vector3(ids.find(game.local_player().peer_id) * 1.5, 0, 3))
	for i in 4:
		var p: Player = game.players[ids[i]]
		if not await _until(func() -> bool: return p.global_position.distance_to(Vector3(i * 1.5, 0, 3)) < 0.4, 4.0):
			return "four at home, but do not see mage %d move" % i
	await create_timer(1.0).timeout
	var looks := {}
	for id: int in game.company:
		looks[game.company[id].look] = true
	if looks.size() != 4:
		return "two of us look the same: %s" % [game.company]
	var oops := await _travel(1, 4)
	if oops != "":
		return oops
	for round_ in Game.WINS_NEEDED:
		if not await _until(func() -> bool: return game.round_active, 10.0):
			return "round %d never began" % round_
		if role == "host":
			await create_timer(0.4).timeout
			for id: int in game.players.keys():
				if id != 1:
					game._server_damage(game.players[id], 500.0)
		if not await _until(func() -> bool: return int(game.scores.get(1, 0)) == round_ + 1, 6.0):
			return "round %d was not counted: %s" % [round_, game.scores]
	if not game.match_over:
		return "two rounds did not win it"
	if not await _until(func() -> bool: return game._gates.size() == 2 and not game.local_player().down, 5.0):
		return "nobody got up for the portals"
	await create_timer(0.7).timeout
	if role == "c":
		game.leave()
	if not await _until(func() -> bool: return game.in_lair and game.players.size() == 7, 8.0):
		return "did not all come home"
	await create_timer(1.0).timeout
	if role == "host":
		game.stop_hosting()
	if not await _until(func() -> bool: return game.in_lair and not game.together() and game.players.size() == 4 and game.local_player() != null, 8.0):
		return "the fire going out did not part us (%s)" % [game.players.keys()]
	return ""


func _first_duel() -> String:
	if not await _until(func() -> bool: return game.in_lair and game.company.size() == 3 and game.players.size() == 6, 15.0):
		return "never three at home (%s)" % [game.players.keys()]
	await create_timer(0.8).timeout
	var ids := game.company.keys()  # everyone has them in the same order, but a and b may arrive either way round
	var me := game.local_player()
	me.jump_to(Vector3(ids.find(me.peer_id) * 1.5, 0, 3))
	for i in 3:
		var p: Player = game.players[ids[i]]
		if not await _until(func() -> bool: return p.global_position.distance_to(Vector3(i * 1.5, 0, 3)) < 0.4, 3.0):
			return "do not see mage %d move" % i
	await create_timer(0.8).timeout
	var oops := await _travel(4, 3)
	if oops != "":
		return oops
	me = game.local_player()
	if role == "host":
		FileAccess.open(flag, FileAccess.WRITE).close()
		if not await _until(func() -> bool: return game._at_door.size() == 1, 10.0):
			return "nobody knocked"
		await create_timer(1.5).timeout
		game._server_damage(game.players[ids[1]], 500.0)
	var first: Player = game.players[ids[1]]
	var second: Player = game.players[ids[2]]
	if not await _until(func() -> bool: return first.down, 15.0):
		return "nobody fell"
	await create_timer(0.6).timeout
	if not game.round_active or second.down or game.foes_of(1).size() != 1:
		return "the round should go on for two"
	if me == first:
		me.slap()
		if me.can_act() or me.pivot.global_position.distance_to(me.global_position) < 4.0:
			return "the fallen should only watch"
	await create_timer(1.0).timeout
	if role == "host":
		game._server_damage(second, 500.0)
	if not await _until(func() -> bool: return int(game.scores.get(1, 0)) == 1, 5.0):
		return "last one standing did not score"
	if not await _until(func() -> bool: return game.round_active and not first.down and not second.down, 10.0):
		return "no second round"
	if me.pivot.position.distance_to(Player.EYES) > 0.01 or not me.can_act():
		return "my eyes did not come back to me"
	await create_timer(0.8).timeout
	# The third mage walks out; the others play on.
	if me == second:
		game.part()
		await create_timer(3.0).timeout
		_go_there()
		return ""
	if not await _until(func() -> bool: return game.players.size() == 2, 5.0):
		return "did not see one leave"
	if not game.round_active or game.in_lair:
		return "one leaving should not end it"
	if role == "host":
		await create_timer(2.0).timeout  # let the other one check that too
		if not game.round_active:
			return "one leaving ended it after all"
		game._server_damage(first, 500.0)
	if not await _until(func() -> bool: return int(game.scores.get(1, 0)) == 2, 5.0):
		return "two could not finish the round"
	if role == "host":
		await create_timer(0.5).timeout
		game.leave()
	return ""


## All but one of us in the portal goes nowhere.
func _travel(arena: int, count: int) -> String:
	var where := Vector3.ZERO
	for portal in Lair.PORTALS:
		if portal.to == "duel":
			where = portal.where
	# Shoulder to shoulder, as you would when walking in
	var me := game.local_player()
	where += [Vector3(-1.2, 0, 0.5), Vector3(-0.4, 0, 1.0), Vector3(0.4, 0, 0.5), Vector3(1.2, 0, 1.0)][game.company.keys().find(me.peer_id)]
	me.jump_to(where + Vector3(0, 0, 3))
	if role == "a" and game.arena_choice != arena:
		game.point_portal(arena)  # a guest may turn it too
	await create_timer(0.8).timeout
	if role == "host":
		await create_timer(1.5).timeout
		if not game.in_lair:
			return "they left without me"
	me.jump_to(where)
	if not await _until(func() -> bool: return game.round_active and not game.in_lair, 12.0):
		return "the portal did not take us (%s, I am at %s, wanted %s)" % [game.keeper.waiting, game.local_player().global_position, where]
	if game._arena_shown != arena or game.players.size() != count:
		return "not all in arena %d" % arena
	for p: Player in game.players.values():
		for other: Player in game.players.values():
			if p != other and p.global_position.distance_to(other.global_position) < 10.0:
				return "two of us start side by side"
	return ""


func _until(condition: Callable, seconds: float) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not condition.call():
		if Time.get_ticks_msec() > limit:
			return false
		await process_frame
	return true


func _finish(error: String) -> void:
	print("[%s] %s" % [role, "PASS" if error == "" else "FAIL: " + error])
	if role == "host" and FileAccess.file_exists(flag):
		DirAccess.remove_absolute(flag)
	quit(0 if error == "" else 1)


func _go_there() -> void:
	if game.steam.on:
		game.visit(1)
	else:
		game.join("127.0.0.1")
