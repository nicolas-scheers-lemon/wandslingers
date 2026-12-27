extends SceneTree
## godot --headless --path . -s tests/test_moves.gd
## Frog Leap, Blink onto high places, and not seeing mages behind walls.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.practice(2)  # High Moon has roofs and walls
	me = game.local_player()
	bot = game.opponent_of(1)
	await create_timer(2.2).timeout
	for s in game.stands:
		s.hold("")
	bot.is_bot = false
	bot.set_physics_process(false)
	physics_frame.connect(func() -> void: bot._move(Vector3.ZERO, 1.0 / 60.0))

	# Frog Leap
	await _leap(Vector3(0, 0, 1.5))
	var close := 100.0 - bot.health
	_check("frog leap lands with a small splash (%.1f)" % close, close > 2.0 and close < 11.0)
	_check("it jumps high (%.1f m)" % _top, _top > 2.7 and _top < 3.6)
	await _leap(Vector3(0, 0, 5))
	_check("which does not reach far", bot.health == 100.0)
	me.jump_to(Vector3(0, 0, 8))
	bot.jump_to(Vector3(0, 0, -8))
	bot.jump_to(Vector3(0, 0, 9.5))
	bot.health = 100.0
	await _cast(me, "leap")
	for i in 2:
		await create_timer(0.6).timeout
		me.loaded = "leap"
		me.loaded_accuracy = 0.5
		me.fire_at(Vector3.ZERO)
	_check("leaping again in mid-air takes you higher (%.1f m)" % me.global_position.y, me.mana < 60.0 and me.global_position.y > 3.6)
	_check("nothing shakes until you land", bot.health == 100.0)
	for i in 240:
		await physics_frame
		if me.is_on_floor():
			break
	await create_timer(0.1).timeout
	var hard := 100.0 - bot.health
	_check("three leaps land three times as hard (%.1f, not %.1f)" % [hard, close], absf(hard - close * 3.0) < 2.0)
	await _leap(Vector3(0, 0, 1.5))
	_check("and the next one starts afresh (%.1f)" % (100.0 - bot.health), absf(100.0 - bot.health - close) < 1.0)

	# Coming down on somebody's head
	bot.shield = 0.0
	await _leap(Vector3.ZERO + Vector3(0, 0, 0.2), true)
	_check("landing on a head hurts more, once a leap (%.1f)" % (100.0 - bot.health), 100.0 - bot.health > close + 1.0 and 100.0 - bot.health < 30.0)
	_check("and throws you up again (%.1f m)" % _again, _again > 1.0)

	# Blink, aimed with the crosshair
	for goal: Array in [
			["far down the street", Vector3(-1, 0, 13), Vector3(-1, 0, -5), Vector3(-1, 0, -5)],
			["onto the office roof", Vector3(1, 0, 1.0), Vector3(10.2, 3.1, 1.2), Vector3(10.9, 3.4, 1.2)],
			["onto a water tower", Vector3(-5, 0, 2), Vector3(-12.2, 5.4, 11.9), Vector3(-12.5, 6.15, 12.4)],
			["in front of a wall it cannot reach the top of", Vector3(5, 0, 1.0), Vector3(10.2, 0.6, 1.2), Vector3(9.6, 0, 1.2)]]:
		me.jump_to(goal[1])
		me.wand = "zap"
		await _look_at(goal[2])
		me.loaded = "blink"
		me.loaded_accuracy = 0.5
		me.mana = 100.0
		await create_timer(0.35).timeout
		_check("a ring shows where you land", me._landing.visible and me._landing.global_position.distance_to(goal[3]) < 0.8)
		me.fire_at(Vector3.ZERO)
		await create_timer(0.35).timeout
		_check("blink %s (%s)" % [goal[0], me.global_position.snapped(Vector3.ONE * 0.1)], me.global_position.distance_to(goal[3]) < 0.8)

	# Fog of war
	for place: Array in [["down the street", Vector3(0, 0, -12), true], ["behind the office", Vector3(18, 0, 0), false], ["behind the wagon", Vector3(8.5, 0, 8.6), false], ["back in the open", Vector3(3, 0, 0), true]]:
		me.jump_to(Vector3(0, 0, 8.6))
		bot.jump_to(place[1])
		await create_timer(0.5).timeout
		_check("you %s a mage %s" % ["see" if place[2] else "do not see", place[0]], bot.model.visible == place[2] and me.model.visible)
	bot.jump_to(Vector3(0, 0, -4))
	await _cast(me, "ice_wall")
	await create_timer(0.5).timeout
	_check("you can see through an ice wall", bot.model.visible)

	# Air Slash aimed at the ground skims over it
	for zone in game._zones.keys():
		game.server_remove_zone(zone)
	await physics_frame
	me.jump_to(Vector3(0, 0, 9))
	bot.jump_to(Vector3(0, 0, -4))
	bot.health = 100.0
	me.rotation.y = 0.0
	await _cast(me, "air_slash", Vector3(0, 0, 6))
	var lowest := 9.0
	var level := false
	for i in 40:
		await physics_frame
		for shot in game.find_children("*", "Projectile", true, false):
			lowest = minf(lowest, shot.global_position.y)
			level = level or absf(shot.velocity.y) < 0.01
	_check("air slash aimed at the ground levels out (%.2f m up)" % lowest, level and lowest > 0.3)
	_check("and still hits the mage behind (%.0f health)" % bot.health, bot.health < 95.0)
	bot.health = 100.0
	me.rotation.y = 0.0
	await _cast(me, "air_slash", me.global_position)
	await create_timer(0.8).timeout
	_check("aimed at your own feet it goes the way you face (%.0f health)" % bot.health, bot.health < 95.0)

	# A click with nothing loaded is a slap
	for zone in game._zones.keys():
		game.server_remove_zone(zone)
	for case: Array in [["someone in front", Vector3(0, 0, 7.6), true], ["nobody out of reach", Vector3(0, 0, 5), false], ["nobody behind you", Vector3(0, 0, 10.4), false]]:
		me.jump_to(Vector3(0, 0, 9))
		me.rotation.y = 0.0
		bot.jump_to(case[1])
		bot.health = 100.0
		await create_timer(0.7).timeout
		me.loaded = ""
		me.mana = 50.0
		me.drawing = true
		me.pressed_at = Time.get_ticks_msec()
		me.stroke = PackedVector2Array([Vector2.ZERO])
		me.finish_stroke()
		await create_timer(0.3).timeout
		_check("a slap hits %s (%.0f health, %.1f m)" % [case[0], bot.health, me.global_position.distance_to(bot.global_position)], (bot.health == 100.0 - Game.SLAP.damage) == case[2] and me.mana < 60.0 and (not case[2] or bot.global_position.z < 7.2))
	quit(1 if failed else 0)


var _top := 0.0
var _again := 0.0

func _leap(bot_at: Vector3, under := false) -> void:
	me.jump_to(Vector3.ZERO)
	bot.jump_to(bot_at + Vector3.BACK * (6.0 if under else 0.0))
	bot.health = 100.0
	await _cast(me, "leap")
	_top = 0.0
	for i in 100:
		await physics_frame
		_top = maxf(_top, me.global_position.y)
		if under and i == 25:  # it walks in under you
			bot.jump_to(bot_at)
		if under and bot.health < 100.0:
			_again = maxf(_again, me.velocity.y)


func _look_at(spot: Vector3) -> void:
	for i in 12:
		var way := (spot - me.camera.global_position).normalized()
		me.rotation.y = atan2(-way.x, -way.z)
		me.pivot.rotation.x = asin(way.y)
		await physics_frame
		await physics_frame


func _cast(who: Player, spell: String, target := Vector3.ZERO) -> void:
	await create_timer(0.4).timeout
	who.wand = Wands.holding(spell)
	who.mana = 100.0
	game.server_cast(who.peer_id, spell, target, 0.5)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
