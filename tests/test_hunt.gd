extends SceneTree
## godot --headless --path . -s tests/test_hunt.gd
## The Witching Hour: when it comes, who it is after, what it does to you and what you can do about it.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(220.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7787
	root.add_child(game)
	await process_frame
	var hunt := game.hunt
	_check("it waits 90 seconds, and rings a bell 10 seconds before", hunt.after == 90.0 and Hunt.WARNING == 10.0)

	# When it comes
	await _duel(4)
	var fog: Color = game.arena.get_node("Environment").environment.fog_light_color
	hunt.time = 89.5
	await create_timer(0.3).timeout
	_check("nothing before then", not hunt.warned)
	await create_timer(0.5).timeout
	_check("then the bell tolls, and nobody is at the door of the club", hunt.warned and hunt.hunter == null and not game.arena.double.visible)
	await create_timer(3.0).timeout
	var red: Color = game.arena.get_node("Environment").environment.fog_light_color
	_check("it gets red and the music dull", red.b < fog.b and hunt._dark > 0.2 and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index("Music"), 0))
	hunt.time = 99.9
	await create_timer(0.3).timeout
	_check("and the bouncer comes over the Wall", hunt.hunter != null and hunt.hunter.kind == "bouncer" and hunt._state == "leap")
	await create_timer(1.2).timeout
	_check("he lands in the street (%s)" % hunt.hunter.global_position, absf(hunt.hunter.global_position.y) < 0.2)

	# Who it is after
	hunt._next_trick = 999.0
	hunt.dealt = {1: 40.0, 2: 10.0}
	hunt._grudge_left = 0.0
	await _frames(3)
	_check("it is after whoever does the least harm", hunt.quarry == 2)
	game._server_damage(me, 5.0, false, bot)
	await _frames(3)
	_check("but a mage who was just hit draws it", hunt.quarry == 1)
	me.cloak_time = 3.0
	await _frames(3)
	_check("unless nobody can see them", hunt.quarry == 2)
	me.cloak_time = 0.0
	hunt._grudge_left = 0.0

	# Catching you
	await _put(Vector3(0, 0, 8), Vector3(0, 0, 2))
	var before := hunt.hunter.global_position
	await create_timer(1.0).timeout
	var slow := hunt.hunter.global_position.distance_to(before)
	_check("at first you can outrun it (%.1f m in a second)" % slow, slow > 2.4 and slow < Player.SPEED * 0.75)
	var began := Time.get_ticks_msec()
	while me.health == 100.0 and Time.get_ticks_msec() - began < 5000:
		await physics_frame
	_check("it catches who stands still, for a third of their health (%.0f left)" % me.health, absf(me.health - 66.0) < 0.6)
	await create_timer(0.5).timeout
	_check("and throws them (%.1f m)" % me.global_position.distance_to(Vector3(0, 0, 2)), me.global_position.distance_to(Vector3(0, 0, 2)) > 1.4)
	hunt._temper = 9.0
	await _put(Vector3(0, 0, 14), Vector3(0, 0, -14))
	before = hunt.hunter.global_position
	await create_timer(1.0).timeout
	_check("in the end you cannot (%.1f m)" % hunt.hunter.global_position.distance_to(before), hunt.hunter.global_position.distance_to(before) > Player.SPEED)
	hunt._temper = 0.0

	# Fighting back
	await _put(Vector3(0, 0, 0), Vector3(0, 0, 8))
	hunt.hunter.global_position = Vector3(0, 0, 0)
	me.equip(["fire", ""])
	game.server_cast(1, "fireball", hunt.hunter.chest(), 0.8)
	var furthest := 0.0
	var most := 0.0
	for i in 70:
		await physics_frame
		most = maxf(most, hunt.hunter.global_position.z)
		furthest = maxf(furthest, most - hunt.hunter.global_position.z)
	_check("a fireball shoves it back (%.1f m)" % furthest, furthest > 0.4)
	_check("but nothing kills it", hunt.hunter != null and game._projectiles.is_empty())
	await _put(Vector3(0, 0, 0), Vector3(0, 0, 9))
	game._spawn_zone.rpc(900, 1, "ice_wall", Vector3(0, 0, 3), 0.0, 1.0)
	await create_timer(2.6).timeout
	_check("it breaks an ice wall", not is_instance_valid(game._zones.get(900)))
	await _put(Vector3(4, 0, 0), Vector3(12.9, Hexenkiez.WALL_TOP, 20.8))
	me.global_position = Vector3(0, Hexenkiez.WALL_TOP + 0.05, 21.2)
	began = Time.get_ticks_msec()
	while hunt._state != "leap" and Time.get_ticks_msec() - began < 9000:
		await physics_frame
	_check("on top of the Wall you are not safe (%.1f s)" % ((Time.get_ticks_msec() - began) / 1000.0), hunt._state == "leap")
	await create_timer(1.1).timeout
	_check("it lands on you (%.0f left)" % me.health, me.health < 70.0)

	# Its trick: a charge, which a wall ends
	await _put(Vector3(0, 0, 2), Vector3(0, 0, 11))
	hunt._next_trick = 0.0
	began = Time.get_ticks_msec()
	while hunt._state != "charge" and Time.get_ticks_msec() - began < 4000:
		await physics_frame
	me.global_position = Vector3(5, 0, 11)
	var dazed := false
	for i in 120:
		await physics_frame
		dazed = dazed or hunt._state == "dazed"
	_check("step aside and it misses", me.health == 100.0)
	await _put(Vector3(0, 0, 12), Vector3(0, 0, 19.0))
	hunt._next_trick = 0.0
	while hunt._state != "charge" and Time.get_ticks_msec() - began < 12000:
		await physics_frame
	me.global_position = Vector3(6, 0, 11)
	for i in 80:
		await physics_frame
		dazed = dazed or hunt._state == "dazed"
	_check("into a wall, and it sees stars", dazed)

	# The end of the round, and the next one
	await _put(Vector3(0, 0, 2), Vector3(0, 0, 6))
	me.health = 20.0
	began = Time.get_ticks_msec()
	while game.round_active and Time.get_ticks_msec() - began < 6000:
		await physics_frame
	_check("it can end a round", not game.round_active and game.scores[2] == 1)
	_check("and goes back to his door", hunt.hunter == null and not hunt.warned and game.arena.double.visible)
	await create_timer(6.0).timeout
	_check("the next round starts in the ordinary light", game.round_active and hunt._dark == 0.0 and game.arena.get_node("Environment").environment.fog_light_color.is_equal_approx(fog) and hunt.time < 5.0)

	# High Moon
	await _duel(2)
	hunt.time = 99.0
	await _frames(4)
	hunt.time = 99.9
	await create_timer(0.4).timeout
	_check("in High Moon somebody climbs out of a grave", hunt.hunter != null and hunt.hunter.kind == "gunslinger" and hunt._state == "rise")
	var out: Vector3 = hunt.hunter.global_position
	await create_timer(1.8).timeout
	hunt._next_trick = 999.0
	me.global_position = Vector3(0, 0, 4)
	bot.global_position = Vector3(-5, 0, -15)
	hunt.dealt = {1: 0.0, 2: 50.0}
	await create_timer(2.5).timeout
	_check("he finds his way to the street (%.1f m)" % hunt.hunter.global_position.distance_to(out), hunt.hunter.global_position.distance_to(out) > 5.0)
	await _put(Vector3(0, 0, -4), Vector3(0, 0, 6))
	hunt._next_trick = 0.0
	began = Time.get_ticks_msec()
	while me.health == 100.0 and Time.get_ticks_msec() - began < 2500:
		await physics_frame
	_check("he shoots who stands still (%.0f left)" % me.health, absf(me.health - 76.0) < 0.6)
	await _put(Vector3(0, 0, -4), Vector3(0, 0, 6))
	hunt._next_trick = 0.0
	while hunt._state != "aim":
		await physics_frame
	await create_timer(0.75).timeout
	me.global_position = Vector3(1.8, 0, 6)
	await create_timer(0.7).timeout
	_check("and misses who steps aside", me.health == 100.0)
	await _put(Vector3(0, 0, -4), Vector3(0, 0, 6))
	me.rune_time = 5.0
	hunt._next_trick = 0.0
	var turned := false
	for i in 120:
		await physics_frame
		for p: Variant in game._projectiles.values():
			turned = turned or is_instance_valid(p) and p.caster == 1
	_check("a rune shield sends his bullet back", turned and me.health == 100.0 and game._projectiles.is_empty())

	# Moon Ring: your own shadow
	await _begin(0, "shade", 2.0)
	_check("your shadow looks like you", hunt.hunter._of == hunt.quarry)
	await _put(Vector3(0, 0, -6), Vector3(0, 0, 6))
	me.rotation.y = 0.0
	hunt.hunter._speed = 0.0
	await _until("surface", 2.5)
	var behind: Vector3 = hunt.hunter.global_position
	_check("it comes up behind you (%s)" % behind, hunt._state == "surface" and behind.z > 7.5 and behind.z < 9.0 and me.health == 100.0)
	me.global_position = Vector3(0, 0, 0)
	await create_timer(1.3).timeout
	_check("and you have time to run", me.health == 100.0)
	hunt.dealt = {1: 50.0, 2: 0.0}
	hunt._grudge_left = 0.0
	await create_timer(0.2).timeout
	_check("it takes the shape of whoever it is after", hunt.quarry == 2 and hunt.hunter._of == 2)

	# Witchwood: the wolf
	await _begin(1, "wolf", 2.2)
	_check("eyes open between the trees", game.arena._watchers.any(func(w: Node3D) -> bool: return w.visible))
	await _put(Vector3(0, 0, -4), Vector3(0, 0, 3))
	await _until("leap", 2.0)
	_check("the wolf pounces", hunt._state == "leap")
	await create_timer(1.1).timeout
	_check("on who stands still (%.0f left)" % me.health, absf(me.health - 66.0) < 0.6)
	await _put(Vector3(0, 0, -4), Vector3(0, 0, 3))
	await _until("leap", 2.0)
	me.global_position = Vector3(3.4, 0, 3)
	await create_timer(1.05).timeout
	_check("and lands where you were", me.health == 100.0)

	# Rimehold: the wraith
	await _begin(3, "wraith", 2.0)
	await _put(Vector3(0, 0, 12), Vector3(0, 0, 17))
	await _until("breath", 2.0)
	await create_timer(0.3).timeout
	_check("the wraith's breath chills you (%.0f left)" % me.health, absf(me.health - 86.0) < 0.6 and me.slow_time > 1.5)
	await _put(Vector3(0, 0, 0), Vector3(3.5, 0, 0))
	await _until("breath", 2.0)
	me.global_position = hunt.hunter.global_position + hunt.hunter.global_basis.z * 4.0
	me.health = 100.0
	await create_timer(0.8).timeout
	_check("but not behind it", me.health == 100.0)

	# The Spellosseum: the lion
	await _begin(5, "lion", 2.0)
	_check("a gate opens", game.arena._bars.values().any(func(b: Node3D) -> bool: return b.position.y < -2.0))
	_check("and the lion walks out (%s)" % hunt.hunter.global_position, absf(hunt.hunter.global_position.z) < 20.0)
	await _put(Vector3(0, 0, -3), Vector3(0, 0, 3))
	await _until("roar", 2.0)
	await create_timer(0.8).timeout
	_check("his roar knocks you over (%.0f left)" % me.health, absf(me.health - 84.0) < 0.6)
	await _put(Vector3(0, 0, -3), Vector3(0, 0, 3))
	await _until("roar", 2.0)
	await create_timer(0.35).timeout
	me.jump()
	await create_timer(0.6).timeout
	_check("unless you jump over it (%.0f left)" % me.health, me.health == 100.0)
	hunt.clear()
	await create_timer(1.3).timeout
	_check("and the gates close again", game.arena._bars.values().all(func(b: Node3D) -> bool: return is_zero_approx(b.position.y)))

	# Where it never comes
	game.leave()
	await create_timer(0.5).timeout
	hunt.time = 200.0
	await create_timer(0.3).timeout
	_check("not at home", hunt.hunter == null and not hunt.warned and hunt._dark == 0.0)
	quit(1 if failed else 0)


## A duel somewhere, with its hunter already there.
func _begin(arena: int, kind: String, wait: float) -> void:
	await _duel(arena)
	game.hunt.time = 93.0
	await create_timer(2.6).timeout
	game.hunt.time = 99.95
	await create_timer(wait).timeout
	_check("%s comes to arena %d" % [kind, arena], game.hunt.hunter != null and game.hunt.hunter.kind == kind)


## Its trick, now, and wait for this part of it.
func _until(state: String, most: float) -> void:
	game.hunt._next_trick = 0.0
	var began := Time.get_ticks_msec()
	while game.hunt._state != state and Time.get_ticks_msec() - began < most * 1000.0:
		await physics_frame


func _duel(arena: int) -> void:
	game.practice(arena)
	me = game.local_player()
	bot = game.opponent_of(1)
	bot.set_physics_process(false)
	me.set_physics_process(false)
	if not physics_frame.is_connected(_move_me):
		physics_frame.connect(_move_me)
	await create_timer(2.3).timeout
	bot.global_position = Vector3(0, 0, -16)


func _move_me() -> void:
	if is_instance_valid(me) and not me.down:
		me._move(Vector3.ZERO, 1.0 / 60.0)


## It stands here and is after me, who stand there.
func _put(it: Vector3, there: Vector3) -> void:
	var hunt := game.hunt
	hunt._next_trick = 999.0
	hunt.dealt = {1: 0.0, 2: 50.0}
	hunt._grudge_left = 0.0
	hunt._shove = Vector3.ZERO
	hunt._slowed = 0.0
	hunt._temper = 0.0 if hunt._temper < 5.0 else hunt._temper
	hunt._lost = 0.0
	hunt._chase = -999.0  # what it throws is in test_bosses.gd
	hunt._path_age = 0.0
	hunt._enter("walk", 0.0)
	hunt.hunter.global_position = it
	me._shove = Vector3.ZERO
	me.velocity = Vector3.ZERO
	me.global_position = there
	me.health = 100.0
	me.mana = 100.0
	bot.health = 100.0
	bot.global_position = Vector3(-6, 0, -15)
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
