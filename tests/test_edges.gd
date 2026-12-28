extends SceneTree
## No invisible walls: wherever you walk or leap out of an arena, something solid stops you or something you can see
## throws you back. Out of the lair, the sea or the owl brings you home. Run with "-- <arena>"; 6 is the lair, 7 the night garden.

var failed := 0
var game: Node
var me: Player


func _initialize() -> void:
	create_timer(110.0).timeout.connect(quit.bind(2))
	var which := int((OS.get_cmdline_user_args() + PackedStringArray(["0"]))[0])
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7640 + which
	game.steam = load("res://tests/fake_door.gd").new()
	game.steam.port = 7940 + which
	root.add_child(game)
	await create_timer(1.0).timeout
	if which == 7:
		game._server_start_night(Game.NIGHT)
	elif which != 6:
		game.practice(which)
	await create_timer(1.0).timeout
	me = game.players[1]
	me.set_physics_process(false)
	if which == 6:
		await _lair()
	else:
		await _arena()
	print("done, %d failed" % failed)
	quit(1 if failed else 0)


func _arena() -> void:
	var silent := []
	var thrown := 0
	var walked := 0
	for i in 40:
		var way := Vector3(sin(TAU * i / 40.0), 0, cos(TAU * i / 40.0))
		for leap: bool in [false, true]:
			me.jump_to(game.arena.confine(way * (game.arena.radius - 2.5)) - way * 2.0 + Vector3.UP * 0.1)
			me._move(Vector3.ZERO, 1.0 / 60.0)
			await physics_frame
			if leap:
				me.push(way * 5.0 + Vector3.UP * 11.0)
			var flew_back := false
			for k in 75:
				var before := me.global_position
				var shove := me._shove.length()
				me._move(way, 1.0 / 60.0)
				if me._shove.length() > shove + 2.0:
					flew_back = true
					break
				# Somebody on their way out who does not get any further, with nothing against them
				var got := (me.global_position - before).dot(way)
				if got < 0.02 and k > 8 and me.get_slide_collision_count() <= (1 if me.is_on_floor() else 0) and me.velocity.dot(way) > 4.0 and not _something_there(way):
					silent.append("%s%s" % [me.global_position.snapped(Vector3.ONE * 0.1), " in a leap" if leap else ""])
					break
			thrown += int(flew_back and leap)
			walked += int(flew_back and not leap)
			await physics_frame
	_check("nothing you cannot see stops you %s" % [silent.slice(0, 12)], silent.is_empty())
	print("     thrown back %d of 40 leaps, %d of 40 walks" % [thrown, walked])


## Within reach, at the height of your knees or your chest.
func _something_there(way: Vector3) -> bool:
	for axis: Vector3 in [way, Vector3(signf(way.x), 0, 0), Vector3(0, 0, signf(way.z))]:
		for high: float in [0.4, 1.0]:
			var from := me.global_position + Vector3.UP * high
			if axis != Vector3.ZERO and not me._ray(from, from + axis * 1.6, 1 | Player.EDGES).is_empty():
				return true
	return false


func _lair() -> void:
	await _comes_back("off the side of the jetty", Vector3(16.0, 0.7, -118.0), Vector3.RIGHT)
	await _comes_back("off its end", Vector3(16.0, 0.7, -123.0), Vector3.FORWARD)
	await _comes_back("into the sea", Vector3(-10.0, 0.0, -110.0), Vector3.FORWARD)
	await _comes_back("off the roof to the east", Vector3(8.0, 14.0, 0.0), Vector3.RIGHT, 300)
	await _comes_back("off the balcony into the open", Vector3(-22.0, 16.4, -3.2), Vector3.LEFT, 200, true)
	await _comes_back("over the garden fence", Vector3(-19.0, 3.0, -15.0), Vector3.LEFT, 200, true)
	await _comes_back("over the thicket behind the hill", Vector3(22.0, 0.6, -20.0), Vector3.RIGHT, 200, true)
	for stop: Array in [["the rocks at the west end", Vector3(-31.0, 0, -108.0), Vector3.LEFT], ["the rocks at the east end", Vector3(33.0, 0, -108.0), Vector3.RIGHT], ["the gorse in the west", Vector3(-31.0, 9.0, -80.0), Vector3.LEFT], ["the gorse in the east", Vector3(33.0, 9.0, -80.0), Vector3.RIGHT], ["the thicket", Vector3(20.0, 2.0, -70.0), Vector3.BACK], ["the thicket behind the hill", Vector3(21.0, 0.6, -22.0), Vector3.RIGHT], ["the bushes behind the inn", Vector3(-60.0, 0.1, -66.0), Vector3.LEFT]]:
		me.jump_to(stop[1] + Vector3.UP * 0.3)
		if absf(stop[1].z) > 69.0 and absf(stop[1].z) < 93.0:
			me.jump_to(Vector3(stop[1].x, LairCliffs.rise(stop[1].z) + 0.3, stop[1].z))
		var hit := false
		for k in 80:
			me._move(stop[2], 1.0 / 60.0)
			hit = hit or me.is_on_wall()
			if k % 4 == 3:
				await physics_frame
		_check("%s stop you (%s)" % [stop[0], me.global_position.snapped(Vector3.ONE * 0.1)], hit and not game.arena.strayed(me.global_position))


func _comes_back(what: String, from: Vector3, way: Vector3, most := 260, leap := false) -> void:
	me.jump_to(from + Vector3.UP * 0.1)
	for k in 6:
		me._move(Vector3.ZERO, 1.0 / 60.0)
		await create_timer(0.08).timeout
	if leap:
		me.push(way * 14.0 + Vector3.UP * 9.0)
	var out := false
	for k in most:
		if me.holder:
			out = true
			break
		var before := me.global_position
		me._move(way, 1.0 / 60.0)
		if k % 3 == 2:
			await physics_frame
		if me.global_position.distance_to(before) > 1.5:
			out = true
			break
	var far := me.global_position
	for k in 60:
		if not me.holder:
			break
		await create_timer(0.1).timeout
	for k in 40:
		me._move(Vector3.ZERO, 1.0 / 60.0)
	_check("%s you go, and you are brought back (%s to %s)" % [what, far.snapped(Vector3.ONE * 0.1), me.global_position.snapped(Vector3.ONE * 0.1)], out and me.holder == null and not game.arena.strayed(me.global_position))


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += 0 if ok else 1
