extends SceneTree
## The witch garden: walking out to it, picking, the mandrake, the well, the cat and the pumpkins.

var game: Game
var me: Player
var failed := 0


func _initialize() -> void:
	create_timer(70.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7796
	root.add_child(game)
	await create_timer(0.5).timeout
	me = game.local_player()
	var garden := game.keeper.garden
	var lair: Lair = game.arena

	var ripe := range(8).filter(func(i: int) -> bool: return garden.grown(i) >= 1.0)
	_check("some plants are ripe, others still grow (%s)" % [ripe], ripe == [0, 3, 6])

	# In and out on foot
	me.is_local = false
	me.set_physics_process(false)
	me.jump_to(Vector3(-5.4, 0.05, -5.0))
	await _walk(Vector3(-5.4, 0, -10.5))
	_check("you can walk out of the door (%s)" % me.global_position.snapped(Vector3.ONE * 0.1), me.global_position.z < -10.0 and absf(me.global_position.y) < 0.15)
	me.jump_to(Vector3(-8.0, 0, -14.0))
	await create_timer(0.9).timeout
	_check("outside it is night, with a long view", lair._outside == 1.0 and lair._air.fog_depth_end > 40.0 and lair._moonlight.visible)
	var stuck := ""
	for corner in Garden.TRACK:
		await _walk(corner)
		if Vector2(me.global_position.x - corner.x, me.global_position.z - corner.z).length() > 0.5:
			stuck += " %s" % corner
	_check("the whole way round the garden is clear%s" % stuck, stuck == "")
	await _walk(Vector3(-20.0, 0, -22.0))
	await _walk(Vector3(-26.0, 0, -22.0))
	_check("the fence stops you (%.1f)" % me.global_position.x, me.global_position.x > -21.1)
	me.jump_to(Vector3(-5.4, 0, -10.5))
	await _walk(Vector3(-5.4, 0, -4.5))
	await create_timer(0.9).timeout
	_check("and back in, where it is dark as before", me.global_position.z > -5.0 and lair._outside == 0.0 and is_equal_approx(lair._air.fog_depth_end, 20.0))

	# The swing: jump on it, stand on it while it goes there and back, and step off
	var beam := LairGrounds.CROOKED + LairGrounds.SWING
	var seat := func() -> Vector3: return lair._swing.global_transform * (Vector3.DOWN * (LairGrounds.SWING_LONG - 0.04))
	me.jump_to(Vector3(beam.x, 0.05, beam.z + 1.6))
	for i in 10:
		me._move(Vector3.ZERO, 1.0 / 60.0)
		await physics_frame
	me.velocity.y = Player.JUMP
	for i in 60:
		var way: Vector3 = (seat.call() - me.global_position) * Vector3(1, 0, 1)
		me._move(way.limit_length(1.0) if me.global_position.y > 0.9 or me.velocity.y < 0.0 else Vector3.ZERO, 1.0 / 60.0)
		await physics_frame
	var worst := 0.0
	var front := -INF
	var back := INF
	for i in 440:
		me._move(Vector3.ZERO, 1.0 / 60.0)
		await physics_frame
		worst = maxf(worst, me.global_position.distance_to(seat.call()))
		front = maxf(front, me.global_position.z)
		back = minf(back, me.global_position.z)
	_check("you can stand on the swing (never more than %.2f m off)" % worst, worst < 0.35)
	_check("and it takes you along (%.2f m)" % (front - back), front - back > 0.6)
	for i in 70:
		me._move(Vector3.BACK, 1.0 / 60.0)
		await physics_frame
	_check("and you can step off", me.global_position.y < 0.15)
	var beat := LairGrounds.swing_beat()
	var told := garden.state()
	LairGrounds.swing_start += 2500
	Garden.adopt(told)
	_check("friends see it swing alike", absi(LairGrounds.swing_beat() - beat) < 50)
	me.is_local = true
	me.set_physics_process(true)

	# Picking
	var from := garden.spot(3) + Vector3(0, -0.36, 1.35)
	me.jump_to(from)
	await create_timer(0.3).timeout
	_check("a ripe one shows E", game.keeper.tag.visible)
	var coins := game.profile.coins
	await _press()
	_check("picking takes it", garden.grown(3) < 0.1)
	await _gather(from)
	_check("and pays 2 coins (%d)" % (game.profile.coins - coins), game.profile.coins - coins == Garden.PLANT_COINS)
	game.ask_garden("pick", 3)
	game.ask_garden("pick", 99)
	game.ask_garden("catch", 0)
	await create_timer(0.6).timeout
	_check("nothing for unripe plants, wrong ones or a sleeping mandrake", _coins_out() == 0)

	# The mandrake
	me.jump_to(LairGrounds.PATCH + Vector3(0.9, 0, 0.9))
	await create_timer(0.3).timeout
	await _press()
	_check("E pulls it up and it runs", garden._run >= 0.0 and garden._runner.visible and not garden._tuft.visible)
	var high := 0.0
	var start := Time.get_ticks_msec()
	while garden._run >= 0.0 and Time.get_ticks_msec() - start < 20000:
		high = maxf(high, garden._runner.global_position.distance_to(LairGrounds.PATCH))
		await process_frame
		if garden._run > 3.0 and garden._run < 4.0:
			me.jump_to(Vector3(-5.4, 0, -4.0))  # let it go
	_check("it runs round the garden and digs itself in again (%.1f s)" % ((Time.get_ticks_msec() - start) / 1000.0), high > 10.0 and not garden._runner.visible and Time.get_ticks_msec() - start > 6000)
	Garden.mandrake_at = 0
	await create_timer(0.1).timeout
	coins = game.profile.coins
	game.ask_garden("pull", 0)
	await create_timer(1.6).timeout
	me.jump_to(garden._runner.global_position * Vector3(1, 0, 1))
	await create_timer(0.3).timeout
	_check("touching it catches it", garden._run < 0.0 and Garden.mandrake_at > Time.get_ticks_msec())
	await _gather(me.global_position)
	_check("for 8 coins (%d)" % (game.profile.coins - coins), game.profile.coins - coins == Garden.MANDRAKE_COINS)

	# The well and the cat
	game.profile.coins = 1
	me.jump_to(LairGrounds.WELL + Vector3(-1.5, 0, 0))
	await create_timer(0.3).timeout
	await _press()
	_check("a wish costs a coin (%d)" % game.profile.coins, game.profile.coins == 0)
	await _press()
	_check("and without one you cannot", game.profile.coins == 0)
	me.jump_to(LairGrounds.BENCH + Vector3(-1.0, 0, 0.35))
	await create_timer(0.4).timeout
	_check("the cat wakes when you come close", not garden._cat_lids[0].visible or fmod(Time.get_ticks_msec() / 1000.0, 4.3) < 0.2)
	await _press()
	_check("and purrs when petted", garden._purring > 1.0 and garden._cat_lids[0].visible)

	# Pumpkins, and what stays after a duel
	var before := get_nodes_in_group("pots").size()
	game.keeper.smash(lair.pumpkins[0] + Vector3.UP * 0.3, 0.8)
	await create_timer(0.1).timeout
	_check("pumpkins smash", get_nodes_in_group("pots").size() == before - 1)
	Garden.ripe_at[3] = Time.get_ticks_msec() + 60000  # a lucky wish may have ripened it
	var waiting := Garden.ripe_at.duplicate()
	game.practice(0)
	await create_timer(0.3).timeout
	game.leave("")
	await create_timer(0.3).timeout
	_check("the garden keeps growing while you duel", Garden.ripe_at == waiting and game.keeper.garden.grown(3) > 0.0)
	Garden.adopt(game.keeper.garden.state())
	_check("a friend gets the same garden (%s, %s)" % [Garden.ripe_at[3], waiting[3]], absi(Garden.ripe_at[3] - waiting[3]) < 50)
	quit(1 if failed else 0)


func _walk(to: Vector3) -> void:
	for i in 200:
		var way := (to - me.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			return
		me._move(way.normalized(), 1.0 / 60.0)
		await physics_frame


## Once round where coins fell.
func _gather(where: Vector3) -> void:
	await create_timer(1.4).timeout
	for i in 8:
		me.jump_to(where * Vector3(1, 0, 1) + Vector3(sin(TAU * i / 8.0), 0.02, cos(TAU * i / 8.0)) * 1.6)
		await create_timer(0.3).timeout


func _coins_out() -> int:
	return game.arena.get_children().filter(func(n: Node) -> bool: return n is Coin and n.global_position.z < -8.0 and n.global_position.z > -26.0).size()


func _press() -> void:
	Input.action_press("swap")
	await physics_frame
	await physics_frame
	Input.action_release("swap")
	await create_timer(0.1).timeout


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed += 0 if ok else 1
