extends SceneTree
## Two real processes meet the skeleton, the daruma and the train: do both see, and stand on, the same things?
## "-- role=host what=gasha", and a second later "-- role=a what=gasha" (or daruma, or train).

var game: Game
var climb: Climb
var role := "host"
var what := "gasha"


func _initialize() -> void:
	create_timer(50.0).timeout.connect(quit.bind(2))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("role="):
			role = a.trim_prefix("role=")
		if a.begins_with("what="):
			what = a.trim_prefix("what=")
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7850 + ["gasha", "daruma", "train"].find(what)
	root.add_child(game)
	await process_frame
	climb = game.climb
	var oops := await _story()
	print("[%s %s] %s" % [what, role, "PASS" if oops == "" else "FAIL " + oops])
	await create_timer(0.7).timeout
	quit(0 if oops == "" else 1)


func _story() -> String:
	var host := role == "host"
	if host:
		game.host()
	else:
		game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.company.size() == 2, 15.0):
		return "never met"
	await create_timer(1.0).timeout
	if host:
		climb.begin_at(what)
		game._server_start_night(Game.CLIMB)
	if not await _until(func() -> bool: return climb.on and game.round_active, 12.0):
		return "no road"
	await create_timer(1.0).timeout
	var me := game.local_player()
	var guest: Player = me if not host else game.players[game.company.keys().filter(func(id: int) -> bool: return id != 1)[0]]
	if what == "train":
		return await _on_the_train(host, me, guest)
	var deck: Dictionary = climb.road.legs[climb.front].deck
	climb.place().show_legs(climb.front - 1, climb.front, false)
	climb.foothold = deck.middle
	me.jump_to(deck.middle + Vector3(1.5 if host else -1.5, 0.1, 3))
	if not await _until(func() -> bool: return climb.boss != null and climb.boss.kind == what, 8.0):
		return "no boss"
	climb.boss._next = 99.0
	await create_timer(0.8).timeout
	if what == "gasha":
		return await _in_two_parts(host, guest)
	return await _on_its_back(host)


func _in_two_parts(host: bool, guest: Player) -> String:
	var boss: Gasha = climb.boss
	var both := func(i: int) -> void:
		boss._part = i
		boss._part_at = Time.get_ticks_msec()
		climb.server_hurt(boss, 40.0, false, guest, false)
	if host:
		both.call(0)
	if not await _until(func() -> bool: return boss.left[0] < 1.0 and boss.left[1] == 1.0 and boss.health < boss.full, 3.0):
		return "the wrong hand: %s" % [boss.left]
	if host:
		boss._raise_over(guest)
	if not await _until(func() -> bool: return boss.hands.any(func(h: Dictionary) -> bool: return h.doing == "stuck"), 4.0):
		return "no hand came down"
	await create_timer(0.5).timeout
	if host:
		for i in 2:
			for k in 6:
				if boss.whole(i):
					both.call(i)
	if not await _until(func() -> bool: return boss.loose and boss.left == [0.0, 0.0], 3.0):
		return "the skull does not come off: %s" % [boss.left]
	if not await _until(func() -> bool: return boss.state != "loose", 6.0):
		return "it does not get going"
	boss._next = 99.0
	if host:
		boss._loom_over(guest)
	if not await _until(func() -> bool: return boss.state == "dazed", 4.0):
		return "no bite"
	await create_timer(0.5).timeout
	if absf(boss.global_position.y - boss.home.y) > 0.5:
		return "it hangs %.1f m over the deck" % (boss.global_position.y - boss.home.y)
	var gap := ((guest.global_position - boss.global_position) * Vector3(1, 0, 1)).length()
	if gap < 2.9:
		return "the guest is inside the skull (%.1f m)" % gap
	return await _end(host)


func _on_its_back(host: bool) -> String:
	var boss: Daruma = climb.boss
	if host:
		climb.server_hurt(boss, 50.0, false, game.local_player(), false)
		if boss.health < boss.full:
			return "it can be hurt standing up"
		boss._rolls = 1
		boss._aim_at(boss._flat_to(game.local_player().global_position), 0.95)
	for doing: String in ["rev", "roll", "tipped"]:
		if not await _until(func() -> bool: return boss.look.doing == doing, 5.0):
			return "never saw it %s" % doing
	if host:
		await create_timer(0.5).timeout
		climb.server_hurt(boss, 50.0, false, game.local_player(), false)
	if not await _until(func() -> bool: return absf(boss.health - boss.full + 50.0) < 1.0, 3.0):
		return "it has %.0f of %.0f left" % [boss.health, boss.full]
	if not await _until(func() -> bool: return (boss.look as DarumaLook).level == 1, 7.0):
		return "it is not angry"
	return await _end(host)


func _end(host: bool) -> String:
	await create_timer(0.5).timeout
	if host:
		climb.server_hurt(climb.boss, 99999.0, false, game.local_player(), true)
	return "" if await _until(func() -> bool: return climb.boss == null and climb.front == climb.road.legs.size() - 1 or climb.boss == null, 5.0) else "it is not beaten"


## The guest rides; the host has to see it stand on its own copy of the same carriage.
func _on_the_train(host: bool, me: Player, guest: Player) -> String:
	climb.place().show_legs(climb.front - 1, climb.front, false)
	var cars := []
	if not await _until(func() -> bool:
			cars.assign(climb.place().find_children("*", "AnimatableBody3D", true, false).filter(func(body: Node) -> bool: return body.has_meta("ride") and climb.place().rides.trains[body.get_meta("ride")].ride == climb.road.legs[climb.front].pieces[0].rides[0]))
			return not cars.is_empty(), 5.0):
		return "no train"
	var car: Node3D = cars[0]
	# From the moment it leaves the stop, before the first sign comes
	var piece: Dictionary = climb.road.legs[climb.front].pieces[0]
	var ride: Dictionary = piece.rides[0]
	if not await _until(func() -> bool: return MonkeyRoute.ride_at(ride, climb.clock) < 0.05, 25.0):
		return "the train never stops here"
	if not host:
		me.jump_to(car.global_position + Vector3.UP * 0.3)
	if not await _until(func() -> bool: return guest.global_position.distance_to(car.global_position) < 4.0, 2.0):
		return "the guest is not on the train"
	await create_timer(0.7).timeout
	var first := guest.global_position - car.global_position
	var most := 0.0
	var way := 0.0
	var last := car.global_position
	while way < 9.0 and climb.on:
		await physics_frame
		most = maxf(most, (guest.global_position - car.global_position - first).length())
		way += last.distance_to(car.global_position)
		last = car.global_position
	print("  %s: the train went %.0f m, the guest strayed %.2f m from its spot" % [role, way, most])
	return "" if most < 0.8 else "the guest slides about"


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
