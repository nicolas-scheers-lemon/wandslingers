extends SceneTree
## godot --headless --path . -s tests/test_wands.gd
## Picking up, swapping and every spell that stays in the arena, through the real server rules.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(50.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.wand_pool = ["fire", "ice", "zap"]
	game.practice()
	me = game.local_player()
	bot = game.opponent_of(1)
	bot._bot_cast = 999.0
	await create_timer(2.2).timeout

	# The bot is free to move at first: it should fetch a wand by itself.
	var held := game.stands.map(func(s: WandStand) -> String: return s.wand)
	held.sort()
	_check("round starts bare-handed with all three wands out", me.wand == "" and held == ["fire", "ice", "zap"])
	game.server_cast(1, "fireball", Vector3.ZERO, 0.5)
	_check("bare hands cannot cast a wand spell", game._projectiles.is_empty())
	game.server_take_wand(1, 0)
	_check("a wand out of reach is refused", me.wand == "")
	await create_timer(3.0).timeout
	_check("bot fetched a wand", bot.wand != "")
	bot.set_physics_process(false)

	var spot := game.nearest_wand(me.global_position)
	var there := game.stands[spot].wand
	me.global_position = game.stands[spot].global_position
	await create_timer(0.3).timeout
	_check("walking over a wand picks it up", me.wand == there and game.stands[spot].wand == "")
	var other := game.nearest_wand(me.global_position)
	var second := game.stands[other].wand
	me.global_position = game.stands[other].global_position
	await create_timer(0.5).timeout
	_check("a second wand goes into the empty slot", me.wand == there and me.slots[1] == second and game.stands[other].wand == "")
	var last := 3 - spot - other
	game.stands[last].hold("zap" if not "zap" in me.slots else ("ice" if not "ice" in me.slots else "fire"))  # the bot may have emptied it
	var third := game.stands[last].wand
	me.global_position = game.stands[last].global_position
	await create_timer(0.5).timeout
	_check("with two wands, walking over another does nothing", me.slots == [there, second])
	me.loaded = Wands.spells(there)[0]
	Input.action_press("swap")
	await create_timer(0.1).timeout
	Input.action_release("swap")
	_check("the swap key trades the one in hand and leaves it", me.slots == [third, second] and game.stands[last].wand == there)
	_check("swapping drops the loaded spell", me.loaded == "")

	# Ring of Fire
	me.global_position = Vector3(0, 0, 8)
	bot.global_position = Vector3(0, 0, -8)
	await _cast(me, "fire_ring")
	await _cast(bot, "ice", me.chest_position())
	await create_timer(0.8).timeout
	_check("ring of fire burns up an incoming shot", me.health == 100.0 and game._projectiles.is_empty())
	await _cast(me, "fireball", bot.chest_position())
	await create_timer(1.0).timeout
	_check("your own shots leave the ring", bot.health < 100.0)
	bot.health = 100.0
	bot.global_position = Vector3(0, 0, 6.5)
	await create_timer(1.1).timeout
	_check("ring of fire burns the enemy inside (%.0f)" % bot.health, bot.health < 95.0 and me.health == 100.0)
	bot.global_position = Vector3(0, 0, -8)
	await create_timer(2.6).timeout
	_check("ring of fire burns out", game._zones.is_empty())

	# Ice Wall
	bot.health = 100.0
	await _cast(me, "ice_wall")
	await create_timer(0.2).timeout
	await _cast(bot, "ice", me.chest_position())
	await create_timer(0.8).timeout
	_check("ice wall stops a shot", me.health == 100.0 and game._zones.size() == 1)
	await _cast(bot, "lightning", me.chest_position())
	_check("ice wall stops lightning", me.health == 100.0)
	await _cast(bot, "fireball", me.chest_position())
	await create_timer(1.0).timeout
	_check("a fireball melts the ice wall", game._zones.is_empty())
	me.health = 100.0

	# The wall itself hurts: when it comes up under you, and when you touch it
	bot.global_position = me.global_position - me.basis.z * 2.6
	bot.slow_time = 0.0
	bot.health = 100.0
	await physics_frame
	await _cast(me, "ice_wall")
	await create_timer(0.35).timeout
	var struck := 100.0 - bot.health
	var most: float = Spells.DATA.ice_wall.damage * 1.5
	_check("the ice comes up under a rival, once (%.1f), and chills" % struck, struck > 8.0 and struck <= most and bot.slow_time > 0.5)
	bot.global_position = me.global_position - me.basis.z * 3.4
	bot.health = 100.0
	await create_timer(1.1).timeout
	_check("touching the wall hurts (%.1f)" % (100.0 - bot.health), bot.health < 97.0 and bot.health > 80.0)
	bot.global_position = me.global_position - me.basis.z * 5.0
	bot.health = 100.0
	me.global_position -= me.basis.z * 1.8  # your own does not bite
	await create_timer(0.8).timeout
	_check("not from a step away, and never its maker", bot.health == 100.0 and me.health == 100.0)
	me.global_position = Vector3(0, 0, 8)
	bot.global_position = Vector3(0, 0, -8)
	for id: int in game._zones.keys():
		game.server_remove_zone(id)
	bot.slow_time = 0.0

	# Skate
	me.slow_time = 2.0
	await _cast(me, "skate")
	_check("skate speeds you up and clears a slow", me.haste_time > 3.0 and me.slow_time == 0.0)

	# Hotfoot
	bot.set_physics_process(false)
	var health := me.health
	await _cast(me, "hotfoot")
	_check("hotfoot heals nothing any more", me.hot_time > 3.0 and me.health <= health)
	for i in 5:
		me.jump_to(Vector3(-3.0 + i, 0.05, 3.0))
		await create_timer(0.12).timeout
	_check("it leaves a trail of fire (%d)" % game.footprints.prints.size(), game.footprints.prints.size() >= 4)
	bot.health = 100.0
	health = me.health
	bot.global_position = Vector3(-2.0, 0.05, 3.0)
	await create_timer(1.1).timeout
	_check("which burns who steps in it (%.0f left), but not you" % bot.health, bot.health < 95.0 and bot.health > 80.0 and me.health >= health)
	bot.global_position = Vector3(0, 0.05, -8.5)
	await create_timer(4.0).timeout
	_check("and goes out", game.footprints.prints.is_empty())

	# Bare-hand bolt, and a fresh round
	bot.health = 5.0
	await _cast(me, "spark", bot.chest_position())
	await create_timer(1.0).timeout
	_check("magic bolt can finish a round", game.scores[1] == 1)
	await create_timer(5.2).timeout
	_check("a new round takes the wands back", me.slots == ["", ""] and bot.wand == "" and game.stands.all(func(s: WandStand) -> bool: return s.wand != ""))
	quit(1 if failed else 0)


func _cast(who: Player, spell: String, target := Vector3.ZERO) -> void:
	await create_timer(0.35).timeout
	who.wand = Wands.holding(spell)
	who.mana = 100.0
	game.server_cast(who.peer_id, spell, target, 0.5)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
