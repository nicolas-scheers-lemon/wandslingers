extends SceneTree
## godot --headless --path . -s tests/test_brambles.gd
## The Bramble Wand: a row of thorns that drinks health, a coat that pricks back and a flower that bites.

var game: Game
var me: Player
var bot: Player
var failed := false
var walk := Vector3.ZERO


func _initialize() -> void:
	create_timer(80.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7789
	root.add_child(game)
	await process_frame
	game.practice(0)
	me = game.local_player()
	bot = game.opponent_of(1)
	await create_timer(2.2).timeout
	for s in game.stands:
		s.hold("")
	game.items.set_physics_process(false)
	bot.is_bot = false
	bot.set_physics_process(false)
	physics_frame.connect(func() -> void: bot._move(walk, 1.0 / 60.0))
	var hit: float = Spells.DATA.bloodthorn.damage * Spells.power(0.5)

	# Bloodthorn
	await _place(6, -6)
	me.health = 50.0
	await _cast(me, "bloodthorn", bot.chest_position())
	await create_timer(1.3).timeout
	_check("thorns hit (%.1f) and half comes back (+%.1f)" % [100 - bot.health, me.health - 50], absf(100.0 - bot.health - hit) < 0.1 and absf(me.health - 50.0 - hit / 2) < 0.1)
	await _place(6, -6)
	await _cast(me, "bloodthorn", bot.chest_position() + Vector3(4, 0, 0))
	await create_timer(1.8).timeout
	_check("they do not turn to follow you", bot.health == 100.0)
	await _place(6, -6)
	await _cast(me, "bloodthorn", bot.chest_position())
	walk = Vector3.RIGHT
	await create_timer(1.3).timeout
	walk = Vector3.ZERO
	_check("stepping aside dodges them", bot.health == 100.0)
	await _place(6, -6)
	await _cast(me, "bloodthorn", bot.chest_position())
	while not game._projectiles.is_empty() and is_instance_valid(game._projectiles.values()[0]) and game._projectiles.values()[0].global_position.z > -1.2:
		await physics_frame
	bot.jump()
	await create_timer(0.9).timeout
	_check("so does jumping", bot.health == 100.0)
	await _place(6, -6)
	me.jump_to(Vector3(0, 3, 6))
	await _cast(me, "bloodthorn", bot.chest_position())
	await physics_frame
	await physics_frame
	var low: float = game._projectiles.values()[0].global_position.y
	_check("cast from the air they still start on the ground (%.2f m)" % low, low < 0.4)
	await create_timer(1.3).timeout
	await _place(6, -6)
	me.health = 50.0
	bot.shield = 90.0
	bot.shield_time = 5.0
	await _cast(me, "bloodthorn", bot.chest_position())
	await create_timer(1.3).timeout
	_check("nothing to drink through a shield", bot.health == 100.0 and me.health == 50.0 and bot.shield < 90.0)
	bot.shield = 0.0
	await _place(6, -6)
	await _cast(bot, "ice_wall")
	await _cast(me, "bloodthorn", bot.chest_position())
	await create_timer(1.3).timeout
	_check("an ice wall stops them", bot.health == 100.0)
	for id: int in game._zones.keys():
		game.server_remove_zone(id)
	await _place(6, -6)
	await _cast(bot, "rune_shield")
	await _cast(me, "bloodthorn", bot.chest_position())
	await create_timer(2.2).timeout
	_check("a rune shield sends them back, and then the other one drinks", bot.health == 100.0 and me.health < 100.0)
	await _place(6, -6)
	game.server_shoot(1, "bloodthorn", Vector3(0, 0.3, 5), Vector3(0, 0.3, -5), 0.1)
	game.server_shoot(Game.BOT_ID, "ice", Vector3(0, 1.0, -5), Vector3(0, 1.0, 5), 0.9)
	await create_timer(1.2).timeout
	_check("other shots fly over them", bot.health < 100.0 and me.health < 100.0)

	# Briar Coat
	await _place(6, -6)
	await _cast(bot, "briar")
	game._server_damage(bot, 30.0, false, me)
	_check("the coat turns a third back (%.1f, %.1f)" % [100 - bot.health, 100 - me.health], absf(100.0 - bot.health - 20.1) < 0.1 and absf(100.0 - me.health - 9.9) < 0.1)
	await _place(6, -6)
	me.briar_time = 5.0
	bot.briar_time = 5.0
	game._server_damage(bot, 30.0, false, me)
	_check("two coats do not go on for ever", me.health > 93.0 and me.health < 94.0 and absf(bot.health - 79.9) < 0.1)

	# Snapjaw
	await _place(6, -3)
	await _cast(me, "snapjaw", Vector3(0, 0, -3))
	await create_timer(0.3).timeout
	_check("it needs a moment to open", bot.root_time == 0.0 and game._zones.size() == 1)
	await create_timer(0.6).timeout
	_check("then it bites and holds", bot.root_time > 0.5 and bot.health < 100.0 and me.health == 100.0)
	walk = Vector3.RIGHT
	bot.jump()
	await create_timer(0.4).timeout
	_check("held mages cannot walk or jump (%s)" % bot.global_position, bot.global_position.distance_to(Vector3(0, 0, -3)) < 0.15)
	await create_timer(1.6).timeout
	walk = Vector3.ZERO
	_check("until it lets go (%.1f m)" % bot.global_position.x, bot.global_position.x > 1.0 and game._zones.is_empty())
	await _place(6, -6)
	await _cast(me, "snapjaw", Vector3(3, 0, 0))
	await _cast(me, "snapjaw", Vector3(-3, 0, 0))
	_check("one at a time", game._zones.size() == 1 and game._zones.values()[0].global_position.distance_to(Vector3(-3, 0, 0)) < 0.2)
	me.jump_to(Vector3(-3, 0, 0))
	await create_timer(0.9).timeout
	_check("it does not bite the hand that planted it", me.root_time == 0.0 and me.health == 100.0)
	await _place(6, -6)
	await _cast(me, "snapjaw", Vector3(0, 0, -30))
	_check("no further than 12 metres (%.1f)" % game._zones.values()[0].global_position.z, absf(game._zones.values()[0].global_position.z + 6.0) < 0.6)
	await _place(6, -10)
	await _cast(me, "snapjaw", Vector3(0, 0, 0))
	await _cast(me, "fireball", Vector3(0.5, 0, 0))
	await create_timer(1.0).timeout
	_check("a fireball burns it up", game._zones.is_empty())
	# Every attack kills somebody else's, and lets go of whoever it holds
	for spell in ["spark", "fireball", "ice", "lightning", "boulder", "air_slash", "soul_drain", "bloodthorn", "quake", "fire_ring"]:
		await _place(9, -3.4 if spell in ["quake", "fire_ring", "bloodthorn"] else -6)
		await _cast(me, "snapjaw", Vector3(0, 0, -2))
		await _cast(bot, spell, Vector3(0, 0.2, -2))
		await create_timer(1.1).timeout
		_check("%s kills it" % spell, game._zones.values().filter(func(z: Zone) -> bool: return z.spell == "snapjaw").is_empty())
		for zone: Zone in game._zones.values():
			game.server_remove_zone(zone.id)
	await _place(9, -6)
	await _cast(me, "snapjaw", Vector3(0, 0, -2))
	await _cast(me, "spark", Vector3(0, 0.2, -2))
	await create_timer(1.0).timeout
	_check("your own shots spare your own", game._zones.size() == 1)
	await _cast(bot, "spark", Vector3(0, 1.6, 9))
	await create_timer(0.7).timeout
	_check("and a shot well over it does too", game._zones.size() == 1)
	await _place(6, -2)
	await _cast(me, "snapjaw", Vector3(0, 0, -2))
	await create_timer(0.8).timeout
	_check("caught", bot.root_time > 0.5)
	game.server_cast(bot.peer_id, "spark", bot.global_position, 0.5)
	await create_timer(0.15).timeout
	_check("a shot at your feet sets you free", bot.root_time == 0.0 and game._zones.is_empty())
	await _place(6, -6)
	bot.root_time = 5.0
	await _cast(bot, "blink", Vector3(4, 0, -6))
	_check("blinking gets you out", bot.root_time == 0.0)
	quit(1 if failed else 0)


func _place(my_z: float, bot_z: float) -> void:
	await create_timer(0.1).timeout
	for p: Player in [me, bot]:
		p.jump_to(Vector3(0, 0, my_z if p == me else bot_z))
		p.health = 100.0
		for t in Player.TIMERS:
			p.set(t, 0.0)


func _cast(who: Player, spell: String, target := Vector3.ZERO) -> void:
	await create_timer(0.35).timeout
	who.wand = Wands.holding(spell)
	who.mana = 100.0
	game.server_cast(who.peer_id, spell, target, 0.5)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
