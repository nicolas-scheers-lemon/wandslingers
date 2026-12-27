extends SceneTree
## Two real processes are hunted together: both see the same thing in the same place, and both see it leave.
## Run one with "-- role=host", and one with "-- role=join" a second later. Add arena=0 to 5 to both for another hunter.

var game: Game
var role := "host"
var arena := 4


func _initialize() -> void:
	create_timer(58.0).timeout.connect(quit.bind(2))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
		if a.begins_with("arena="):
			arena = int(a.trim_prefix("arena="))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7810 + arena
	root.add_child(game)
	await process_frame
	var oops := await _story()
	print("[%s] %s" % [role, "PASS" if oops == "" else "FAIL " + oops])
	quit(0 if oops == "" else 1)


func _story() -> String:
	game.hunt.after = 3.0
	if role == "host":
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.company.size() == 2, 12.0):
		return "never met"
	await create_timer(1.0).timeout
	if role == "host":
		game.point_portal(arena)
	await create_timer(1.0).timeout
	for portal in Lair.PORTALS:
		if portal.to == "duel":
			game.local_player().jump_to(portal.where + Vector3(0.5 if role == "host" else -0.5, 0, 0.6))
	if not await _until(func() -> bool: return game.round_active and not game.in_lair, 12.0):
		return "the portal did not take us"
	var me := game.local_player()
	if not await _until(func() -> bool: return game.hunt.warned, 6.0):
		return "no bell"
	if not await _until(func() -> bool: return game.hunt.hunter != null, 12.0):
		return "nothing came"
	# The host says where it is; the guest sees it there a moment later.
	var last := {"where": Vector3.INF, "moved": 0.0, "jerk": 0.0}
	var spy := func() -> void:
		if game.hunt.hunter:
			var at := game.hunt.hunter.global_position
			if last.where != Vector3.INF and game.hunt.hunter._doing not in ["sink", "surface"]:  # a shadow is allowed to
				last.moved += at.distance_to(last.where)
				last.jerk = maxf(last.jerk, at.distance_to(last.where))
			last.where = at
	physics_frame.connect(spy)
	await create_timer(4.0).timeout
	if last.moved < 2.5:
		return "it stands still (%.1f m)" % last.moved
	if game.hunt.quarry not in game.company.keys():
		return "it is after nobody (%d)" % game.hunt.quarry
	if last.jerk > 0.9:
		return "it jumps about (%.2f m)" % last.jerk
	print("[%s] it moved %.1f m, at most %.2f m a step, is %s at %s" % [role, last.moved, last.jerk, game.hunt.hunter._doing, last.where.snapped(Vector3.ONE * 0.1)])
	# It goes for the one who did nothing: here, the guest gets blamed by the host's record.
	if role == "host":
		game._server_damage(game.opponent_of(1), 80.0, false, me)
	if not await _until(func() -> bool: return not game.round_active, 25.0):
		return "it never caught anyone (%.0f)" % me.health
	if game.scores.get(1, 0) != 1:
		return "the wrong one fell: %s" % game.scores
	if game.hunt.hunter != null or game.hunt.warned:
		return "it did not leave"
	await create_timer(1.5).timeout
	return "" if game.hunt._dark < 0.1 else "it stays dark"


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
