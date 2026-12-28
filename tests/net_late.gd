extends SceneTree
## A friend comes in while a night or a climb is going on. Two real processes: "-- role=host place=night", and a second
## later "-- role=late place=night". The other place is climb.

var game: Game
var role := "host"
var climbing := false
var crew: NightShift
var flag := ""


func _initialize() -> void:
	create_timer(75.0).timeout.connect(quit.bind(2))
	var args := OS.get_cmdline_user_args()
	role = "host" if "role=host" in args else "late"
	climbing = "place=climb" in args
	flag = "user://late_%s_" % ("climb" if climbing else "night")
	if role == "host":
		for name in ["ready", "boss", "clock"]:
			DirAccess.remove_absolute(flag + name)
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7861 if climbing else 7860
	root.add_child(game)
	await process_frame
	crew = game.climb if climbing else game.night
	game.profile.loadout = ["earth" if role == "host" else "shadow", ""]
	var said: Variant = await _host() if role == "host" else await _late()
	var oops: String = said if said is String else "broke off"
	print("[%s %s] %s" % ["climb" if climbing else "night", role, "PASS" if oops == "" else "FAIL " + oops])
	await create_timer(0.7).timeout
	quit(0 if oops == "" else 1)


func _host() -> String:
	game.host()
	game._server_start_night(Game.CLIMB if climbing else Game.NIGHT)
	if not await _until(func() -> bool: return game.round_active, 8.0):
		return "never began"
	var me := game.local_player()
	if climbing:
		me.jump_to(game.climb.place().spot_on(1, 0) + Vector3.UP * 0.1)
		if not await _until(func() -> bool: return crew.pests().size() > 0, 5.0):
			return "an empty yard"
		for p: Pest in crew.pests():
			crew.server_hurt(p, 9999.0, false, me, true)
		if not await _until(func() -> bool: return game.climb.front == 2, 5.0):
			return "the road did not go on"
	else:
		me.jump_to(Vector3(7, 0.1, 5))
		crew.wave = 2
		crew._queue.clear()
		crew._next = 999.0
		crew.pot = 70.0
		crew._server_spawn("pumpkin", Vector3(-12, 0, -8))
		crew._server_spawn("ghost", Vector3(12, 0, -12))
		crew.server_hurt(crew.pests()[0], 5.0, false, me, true)
	me.hold_item("bomb", 1)
	await create_timer(0.4).timeout
	game.set_mouse_captured(false)  # alone, so everything stops
	if not paused:
		return "no pause"
	_raise_flag("ready")
	if not await _until(func() -> bool: return game.players.values().any(func(p: Player) -> bool: return not p is Pest and p.peer_id != 1), 12.0):
		return "nobody came in"
	if paused or game.in_lair or not game.round_active:
		return "that stopped the game"
	var guest: Player = crew.mages().filter(func(p: Player) -> bool: return p != me)[0]
	if guest.slots != ["shadow", ""] or guest.shield <= 0.0:
		return "they came with %s" % [guest.slots]
	game.set_mouse_captured(false)
	if paused:
		return "together, but the game stops"
	_note_clock()
	# They move, I see it; and I hit something, they see it
	if not await _until(func() -> bool: return guest.global_position.distance_to(me.global_position) < 2.5, 8.0):
		return "they did not come to me (%.1f m)" % guest.global_position.distance_to(me.global_position)
	await create_timer(0.5).timeout
	for p: Pest in crew.pests():
		crew.server_hurt(p, 9999.0, false, me, true)
	if not climbing:
		crew._queue.clear()
	# They go, and I am still here
	if not await _until(func() -> bool: return crew.mages().size() == 1, 10.0):
		return "they did not leave"
	await create_timer(0.5).timeout
	if game.in_lair or not game.round_active or not game.is_hosting():
		return "that sent me home"
	# A boss: now they have to wait
	if climbing:
		game.climb._go_on(2)
		me.jump_to(game.climb.place().spot_on(3, 0) + Vector3.UP * 0.1)
	else:
		crew._server_wave(5)
		crew._queue.clear()
		game.hunt.time = game.hunt.after + Hunt.WARNING - 0.5
	if not await _until(func() -> bool: return crew.boss != null, 8.0):
		return "no boss"
	me.set_physics_process(false)
	_raise_flag("boss")
	if not await _until(func() -> bool:
			me.health = 100.0
			return game._at_door.size() == 1, 10.0):
		return "nobody at the door (%s, over %s, boss %s, pot %.0f, %s)" % [game._at_door, game.match_over, crew.boss, crew.pot, game.players.keys()]
	for i in 60:
		me.health = 100.0
		await physics_frame
	if crew.mages().size() != 1 or game._at_door.size() != 1:
		return "they walked into the boss"
	crew.server_hurt(crew.boss, 99999.0, false, me, true)
	if climbing:
		if not await _until(func() -> bool: return crew.mages().size() == 2, 8.0):
			return "the door stayed shut"
		return "" if game.climb.camp == 3 else "wrong camp"
	if not await _until(func() -> bool: return game.match_over, 5.0) or game.profile.wins != {Game.NIGHT: 1}:
		return "no trophy: %s" % [game.profile.wins]
	game.leave()
	return "" if await _until(func() -> bool: return game.in_lair and game.together(), 8.0) else "the door at home stayed shut"


func _late() -> String:
	if not await _until(func() -> bool: return FileAccess.file_exists(flag + "ready"), 25.0):
		return "no host"
	game.join("127.0.0.1")
	if not await _until(func() -> bool: return game.local_player() != null and not game.in_lair and crew.on, 10.0):
		return "not let in"
	var me := game.local_player()
	var host: Player = game.players.get(1)
	if host == null or not game.round_active or crew.mages().size() != 2 or game.scores.size() != 2:
		return "not all here: %s" % [game.players.keys()]
	if me.slots != ["shadow", ""] or host.slots[0] != "earth" or host.item != "bomb":
		return "wrong hands: %s, %s with %s" % [me.slots, host.slots, host.item]
	if climbing:
		if game.climb.front != 2 or game.climb.camp != 0 or not game.climb.done.has(1) or game.climb.road == null:
			return "wrong part of the road: %d, %d" % [game.climb.front, game.climb.camp]
		await create_timer(1.5).timeout
		var apart := absf(float(FileAccess.get_file_as_string(flag + "clock")) - (Time.get_unix_time_from_system() - game.climb.clock))
		if apart > 0.15:
			return "clocks are %.2f s apart" % apart
	else:
		var pumpkin: Array = crew.pests().filter(func(p: Pest) -> bool: return p.kind == "pumpkin")
		if crew.wave != 2 or crew.pot != 70.0 or crew.pests().size() != 2 or pumpkin.is_empty() or pumpkin[0].health >= pumpkin[0].full:
			return "another night: wave %d, pot %.0f, %d pests" % [crew.wave, crew.pot, crew.pests().size()]
		var was: Vector3 = pumpkin[0].global_position
		await create_timer(1.0).timeout
		if was.distance_to(pumpkin[0].global_position) < 0.7:
			return "the pumpkin does not walk here"
	me.jump_to(host.global_position + Vector3(0.8, 0.1, 0))
	if not await _until(func() -> bool: return crew.pests().is_empty(), 8.0):
		return "they do not die here"
	await create_timer(1.0).timeout
	game.part()
	if not await _until(func() -> bool: return FileAccess.file_exists(flag + "boss"), 20.0):
		return "no boss"
	await create_timer(0.3).timeout
	game.join("127.0.0.1")
	if climbing:
		if not await _until(func() -> bool: return game.local_player() != null and crew.on, 15.0):
			return "not let in again"
		await create_timer(0.5).timeout
		if game.climb.camp != 3 or game.local_player().global_position.distance_to(game.climb.road.legs[3].deck.middle) > 14.0:
			return "not at the last camp"
		return ""
	return "" if await _until(func() -> bool: return game.in_lair and game.together(), 20.0) else "not home"


func _raise_flag(what: String) -> void:
	FileAccess.open(flag + what, FileAccess.WRITE).close()


func _note_clock() -> void:
	if climbing:
		var out := FileAccess.open(flag + "clock", FileAccess.WRITE)
		out.store_string("%f" % (Time.get_unix_time_from_system() - game.climb.clock))
		out.close()


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false
