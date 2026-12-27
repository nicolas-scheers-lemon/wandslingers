extends SceneTree
## godot --headless --path . -s tests/test_bosses.gd -- wolf
## The six hunters as bosses of the Night Shift: each hits you when you are close, and throws something when you keep
## running. Leave the name out for all of them.

var game: Game
var me: Player
var hunt: Hunt
var failed := false
var away := Vector3.ZERO  # where "me" is running


func _initialize() -> void:
	create_timer(240.0).timeout.connect(quit.bind(2))
	var names := OS.get_cmdline_user_args()
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7830 + (NightShift.BOSSES.find(names[0]) if names else 7)
	root.add_child(game)
	await process_frame
	hunt = game.hunt
	physics_frame.connect(_move_me)
	for kind in NightShift.BOSSES if names.is_empty() else names:
		await _meet(kind)
	quit(1 if failed else 0)


func _meet(kind: String) -> void:
	game.night.only_bosses(kind)
	_check("%s: first of six" % kind, game.night.parade.size() == 6 and game.night.parade[0] == kind)
	game._server_start_night()
	me = game.local_player()
	me.set_physics_process(false)
	await _until(func() -> bool: return game.round_active, 5.0)
	game.night._left = 0.0
	await _frames(2)
	hunt.time = hunt.after + Hunt.WARNING - 0.2
	me.global_position = Vector3(0, 0.05, 8)
	await _until(func() -> bool: return game.night.boss != null and hunt._state == "walk", 6.0)
	_check("%s: it is there" % kind, hunt.hunter != null and hunt.hunter.kind == kind)

	# Close
	await _put(Vector3(6, 0, 4), Vector3(6, 0, 7.5))
	var seen := {}
	var note := func() -> void: seen[hunt._state] = true
	physics_frame.connect(note)
	await _until(func() -> bool: return me.health < 100.0, 4.0)
	_check("%s: it strikes who is close (%.0f left)" % [kind, me.health], seen.has("swing") and me.health == 66.0)

	# Running: no trick, but something flies after you
	seen.clear()
	await _put(Vector3(-9, 0, 5), Vector3(-1, 0, 5))
	hunt._chase = 0.0
	away = Vector3(1, 0, 0)
	var began := Time.get_ticks_msec()
	var turn := func() -> void:  # up and down the garden, always out of reach
		var gap := (me.global_position - hunt.hunter.global_position) * Vector3(1, 0, 1) if hunt.hunter else Vector3.RIGHT
		away = gap.normalized() if gap.length() < 9.0 else Vector3.ZERO
		if me.global_position.length() > 15.0:
			away = (gap.normalized().cross(Vector3.UP) - me.global_position.normalized()).normalized()
	physics_frame.connect(turn)
	await _until(func() -> bool: return hunt._state == "draw", 12.0)
	physics_frame.disconnect(turn)
	away = Vector3.ZERO
	var waited := (Time.get_ticks_msec() - began) / 1000.0
	_check("%s: run for a while and it takes aim (after %.1f s)" % [kind, waited], hunt._state == "draw" and waited > 4.5)

	# In the open: it hits who stands still, or runs on; not who turns round
	for way: String in ["stand", "run", "turn"]:
		await _put(Vector3(-5, 0, 9), Vector3(5, 0, 9))  # nothing in between, wherever you run
		hunt._chase = 99.0
		if way != "stand":
			away = Vector3(0, 0, -1)
		var shots := 0
		await _until(func() -> bool: return hunt._state == "throw", 3.0)
		if way == "turn":
			away = Vector3(0, 0, -1)
			await _until(func() -> bool: return hunt._thrown >= Hunt.RANGED[kind].volley.size(), 2.0)
			away = Vector3(0, 0, 1)
		shots = game._projectiles.size()
		await create_timer(2.0).timeout
		away = Vector3.ZERO
		if way == "stand":
			_check("%s: its shot hits who stands there (%.0f left)" % [kind, me.health], me.health < 95.0 and me.health >= 55.0)
		elif way == "run":
			_check("%s: or keeps running straight on (%.0f left)" % [kind, me.health], me.health < 95.0)
		else:
			_check("%s: turn round, and most of it flies past (%.0f left)" % [kind, me.health], shots > 0 and me.health >= 80.0)
	physics_frame.disconnect(note)

	# And it can be killed
	game.night.server_hurt(game.night.boss, 9999.0, false, me, false)
	await _until(func() -> bool: return game.night.resting, 3.0)
	_check("%s: dead, and then a break before the next" % kind, game.night.resting and hunt.hunter == null)
	game.leave("")
	await create_timer(0.3).timeout


func _put(it: Vector3, there: Vector3) -> void:
	away = Vector3.ZERO
	for id: int in game._projectiles.keys():
		game._remove_projectile(id)
	hunt._next_trick = 999.0
	hunt._chase = -999.0
	hunt._shove = Vector3.ZERO
	hunt._temper = 0.0
	hunt._lost = 0.0
	hunt._path_age = 0.0
	hunt._enter("walk", 0.0)
	hunt.hunter.global_position = it
	me._shove = Vector3.ZERO
	me.velocity = Vector3.ZERO
	me.slow_time = 0.0
	me.global_position = there + Vector3.UP * 0.05
	me.health = 100.0
	await _frames(3)


func _move_me() -> void:
	if is_instance_valid(me) and not me.down and not game.in_lair:
		var was := me.global_position
		me._move(away, 1.0 / 60.0)
		me._motion = (me.global_position - was) * 60.0  # as its own _physics_process would


func _frames(count: int) -> void:
	for i in count:
		await physics_frame


func _until(condition: Callable, seconds: float) -> void:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end and not condition.call():
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
