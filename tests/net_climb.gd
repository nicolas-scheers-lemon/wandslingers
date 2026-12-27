extends SceneTree
## Two to four real processes write to each other, and go up the Monkey Road together. "-- role=host count=2", and a
## second later "-- role=a count=2" (and b and c, for four).

var game: Game
var climb: Climb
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
	game.port = 7840 + count
	root.add_child(game)
	await process_frame
	climb = game.climb
	var oops := await _story()
	print("[%s] %s" % [role, "PASS" if oops == "" else "FAIL " + oops])
	await create_timer(0.7).timeout  # let the last word get through
	quit(0 if oops == "" else 1)


func _story() -> String:
	if role == "host":
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.company.size() == count, 15.0):
		return "never met"
	await create_timer(1.0).timeout
	var guest: int = game.company.keys().filter(func(id: int) -> bool: return id != 1).min()
	var me := game.multiplayer.get_unique_id()

	# A guest writes, and everyone sees it grow
	if me == guest:
		await create_timer(0.5).timeout
		game.talk.writing = true
		for i in range(1, 6):
			game.talk.text = "Howdy".left(i)
			game.talk._tell(AirTalk.WRITING)
			await create_timer(0.25).timeout
		game.talk.writing = false
		game.talk._tell(AirTalk.DONE)
	var seen := {}
	if not await _until(func() -> bool:
			for ink in game.talk._all:
				if ink.writer == guest:
					seen[ink.text] = true
					return ink.state == AirTalk.DONE and ink.text == "Howdy"
			return false, 5.0) or me != guest and seen.size() < 5:
		return "did not see the words being written: %s" % [seen.keys()]
	# The host answers, out of sight: then it comes to you
	if role == "host":
		game.local_player().jump_to(LairGrounds.TORII + Vector3(-2.0, 0.1, 0))
		await create_timer(0.5).timeout
		game.talk.request_say.rpc_id(1, "over here", AirTalk.DONE)
	if not await _until(func() -> bool: return game.talk._all.any(func(ink: AirInk) -> bool: return ink.writer == 1 and ink.text == "over here" and ink.comes == (role != "host")), 5.0):
		return "the answer did not come: %s" % [game.talk._all.map(func(ink: AirInk) -> Array: return [ink.writer, ink.text, ink.comes])]

	# Everyone to the red gate
	var turn: int = game.company.keys().find(me)
	game.local_player().jump_to(LairGrounds.TORII + Vector3(-1.5, 0.1, -1.0 + 0.7 * turn))
	await create_timer(1.2).timeout
	if role == "a":
		game.ask_garden("climb", 0)
	if not await _until(func() -> bool: return climb.on and game.round_active, 12.0):
		return "the gate did not take us"
	if climb.mages().size() != count:
		return "not all here"
	if role == "host":  # the same road for all, whatever it is
		climb._lay.rpc(5, 0)
	if not await _until(func() -> bool: return str(climb.road.legs) == str(MonkeyRoute.make(5).legs), 3.0):
		return "another road"
	await create_timer(1.5).timeout
	# Clocks agree: the host tells where its first moving thing is
	var note := "user://climb_clock_%d.txt" % count
	if role == "host":
		var out := FileAccess.open(note, FileAccess.WRITE)
		out.store_string("%f" % (Time.get_unix_time_from_system() - climb.clock))
		out.close()
	await create_timer(0.5).timeout
	var apart := absf(float(FileAccess.get_file_as_string(note)) - (Time.get_unix_time_from_system() - climb.clock))
	if apart > 0.15:
		return "clocks are %.2f s apart" % apart

	# A guest is the first in the yard, and all see who lives there
	if me == guest:
		game.local_player().jump_to(climb.place().spot_on(1, 0) + Vector3.UP * 0.1)
	if not await _until(func() -> bool: return climb.pests().size() == Climb.gang(0, climb.road.legs[1].deck.neon, count).size(), 6.0):
		return "%d in the yard" % climb.pests().size()
	await create_timer(1.0).timeout
	if role == "host":
		_kill_all()
	if not await _until(func() -> bool: return climb.front == 2, 5.0):
		return "the road did not go on"

	# The guest falls dead, and the first in the bath brings everyone back
	if role == "host":
		game._server_damage(game.players[guest], 999.0)
	if not await _until(func() -> bool: return game.players[guest].is_soul(), 4.0):
		return "nobody fell"
	await create_timer(0.6).timeout
	if role == "host":
		game.local_player().jump_to(climb.place().spot_on(2, 0) + Vector3.UP * 0.1)
	if not await _until(func() -> bool: return climb.camp == 2 and not game.players[guest].down, 5.0):
		return "the bath did not help"

	# The boss, seen by all, moving smoothly
	await create_timer(0.5).timeout
	game.local_player().jump_to(climb.place().spot_on(3, turn) + Vector3.UP * 0.1)
	if not await _until(func() -> bool: return climb.boss != null, 6.0):
		return "no boss"
	var last := climb.boss.global_position
	var most := 0.0
	for i in 100:
		await physics_frame
		if climb.boss == null:
			return "the boss left"
		most = maxf(most, last.distance_to(climb.boss.global_position))
		last = climb.boss.global_position
	if most > 1.5:
		return "the boss jumps %.1f m" % most
	if role == "host":
		await create_timer(1.0).timeout  # the others are still looking
		_kill_all()
	if not await _until(func() -> bool: return climb.camp == 3 and climb.front == 4, 6.0):
		return "the boss is not beaten"

	# All of them down: back to the last camp
	await create_timer(0.5).timeout
	if role == "host":
		for p: Player in climb.mages():
			game._server_damage(p, 999.0)
	if not await _until(func() -> bool: return game.local_player().down, 4.0):
		return "I did not fall"
	if not await _until(func() -> bool: return climb.mages().all(func(p: Player) -> bool: return not p.down), 8.0):
		return "nobody woke"
	await create_timer(0.5).timeout
	if game.local_player().global_position.distance_to(climb.road.legs[3].deck.middle) > 14.0:
		return "I woke somewhere else"
	return ""


func _kill_all() -> void:
	for p: Pest in climb.pests():
		climb.server_hurt(p, 99999.0, false, game.local_player(), true)


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
