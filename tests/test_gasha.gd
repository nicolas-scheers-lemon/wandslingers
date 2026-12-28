extends SceneTree
## The fight with the skeleton, in its two halves, with real shots.

var game: Game
var climb: Climb
var me: Player
var boss: Gasha
var failed := false


func _initialize() -> void:
	create_timer(100.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7668
	root.add_child(game)
	await process_frame
	climb = game.climb
	climb.begin_at("gasha")
	game._server_start_night(Game.CLIMB)
	while not game.round_active:
		await physics_frame
	me = game.local_player()
	var deck: Dictionary = climb.road.legs[climb.front].deck
	climb.place().show_legs(climb.front - 1, climb.front, false)
	climb.foothold = deck.middle
	me.jump_to(deck.middle + Vector3(0, 0.1, 3))
	while climb.boss == null:
		await physics_frame
	boss = climb.boss
	await create_timer(0.5).timeout
	boss._next = 99.0
	_stand(Vector3(0, 0.1, 5))
	await create_timer(0.3).timeout

	await _shoot(boss._heart())
	_check("the skull does not feel anything while it has hands", boss.health == boss.full and boss.left == [1.0, 1.0])
	await _shoot(boss.palm(0))
	_check("the left hand does, and only that one (%s)" % [boss.left], boss.left[0] < 1.0 and boss.left[1] == 1.0 and boss.health < boss.full)
	var one := boss.left[0]
	await _shoot(boss.palm(1))
	_check("so does the right one (%s)" % [boss.left], boss.left[1] < 1.0 and boss.left[0] == one)

	var shots := await _break(0)
	_check("one hand breaks after %d more fireballs, and the other goes on" % shots, not boss.whole(0) and boss.whole(1) and not boss.loose and boss._angry())
	await create_timer(2.0).timeout
	boss._next = 99.0
	boss._raise_over(me)
	_check("that one comes for you", boss._side == 1 and boss.hands[1].doing == "hover")
	while boss.hands[1].doing != "stuck":
		me.health = 100.0
		await physics_frame
	var before := boss.left[1]
	me.jump_to(boss.palm(1) + Vector3.UP * 3.0)
	for i in 4:
		await physics_frame
	game._leaps[me.peer_id] = {"power": 1.0, "critical": false, "aloft": true, "high": 9.0, "until": Time.get_ticks_msec() / 1000.0 + 9.0}
	await create_timer(0.8).timeout
	_check("a frog's leap on its back hurts (%.2f to %.2f)" % [before, boss.left[1]], boss.left[1] < before)
	shots = await _break(1)
	_check("without hands the skull comes off (half its health is left: %.2f)" % (boss.health / boss.full), boss.loose and absf(boss.health / boss.full - 0.5) < 0.02)
	while boss.state != "walk":
		boss._next = 99.0
		await physics_frame
	boss._next = 99.0
	await create_timer(1.0).timeout
	_check("and hangs over the rim", (boss.global_position - boss.home).length() < 14.0)
	_stand(Vector3(0, 0.1, 5))
	before = boss.health
	await _shoot(boss._heart())
	_check("now it feels everything", boss.health < before)

	for how: String in ["still", "in stone"]:
		boss._next = 99.0
		_stand(Vector3(2, 0.1, 2))
		me.health = 100.0
		await create_timer(0.8).timeout
		_stand(Vector3(2, 0.1, 2))
		await create_timer(0.2).timeout
		boss.health = boss.full * 0.5
		boss._loom_over(me)
		while boss.state != "dazed":
			if how == "in stone":
				me.armor_time = 1.0
			await physics_frame
		await create_timer(0.5).timeout
		var gap := ((me.global_position - boss.global_position) * Vector3(1, 0, 1)).length()
		_check("who stands under the bite, %s, is not inside the skull (%.1f m, %.1f high)" % [how, gap, me.global_position.y - boss.home.y], gap > 2.9 and me.global_position.y < boss.home.y + 2.0)
		while boss.state == "dazed":
			await physics_frame
	boss._next = 99.0
	await create_timer(1.2).timeout
	_stand(Vector3(0, 0.1, 5))
	boss.health = 1.0
	await _shoot(boss._heart())
	if climb.boss:
		print("  state ", boss.state, " health ", boss.health, " at ", (boss.global_position - boss.home) * boss.turned(), " me ", (me.global_position - boss.home) * boss.turned(), " down ", me.down)
	_check("and it can be beaten", climb.boss == null)
	quit(1 if failed else 0)


func _stand(spot: Vector3) -> void:
	me.jump_to(boss.at(spot))
	me.velocity = Vector3.ZERO


func _shoot(at: Vector3) -> void:
	var from := me.chest_position() + Vector3.UP * 0.6
	game.server_shoot(me.peer_id, "fireball", from + (at - from).normalized() * 0.6, at, 0.8)
	await create_timer(1.3).timeout
	me.health = 100.0


func _break(i: int) -> int:
	var shots := 0
	while boss.whole(i) and shots < 20:
		_stand(Vector3(0, 0.1, 5))
		await _shoot(boss.palm(i))
		shots += 1
	return shots


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
