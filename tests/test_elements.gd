extends SceneTree
## godot --headless --path . -s tests/test_elements.gd
## What makes the earth, wind and shadow wands different, through the real server rules.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(90.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.practice()
	me = game.local_player()
	bot = game.opponent_of(1)
	await create_timer(2.2).timeout
	for s in game.stands:
		s.hold("")  # nobody wanders off with a wand
	# Tests turn the bot's brain off but keep its body moving.
	bot.is_bot = false
	bot.set_physics_process(false)
	physics_frame.connect(func() -> void: bot._move(Vector3.ZERO, 1.0 / 60.0))

	# Earth
	await _place(8, -8)
	await _cast(me, "boulder", bot.chest_position())
	var peak := 0.0
	for i in 90:
		await physics_frame
		for p: Projectile in game._projectiles.values():
			if is_instance_valid(p):
				peak = maxf(peak, p.global_position.y)
	await create_timer(0.4).timeout
	_check("boulder arcs (peak %.1f m) and lands" % peak, peak > 2.0 and bot.health < 80.0)
	_check("boulder shoves (%.1f m)" % (-8 - bot.global_position.z), bot.global_position.z < -8.8)
	await _place(8, -8)
	await _cast(bot, "stone_skin")
	await _cast(me, "boulder", bot.chest_position())
	await create_timer(1.5).timeout
	_check("stone skin halves it (%.1f) and stands firm" % (100 - bot.health), absf(100.0 - bot.health - 30.0 * Spells.power(0.5) / 2) < 0.2 and absf(bot.global_position.z + 8) < 0.1)
	await _place(4, 0)
	await _cast(me, "quake")
	await create_timer(0.15).timeout
	_check("quake hurts, slows and pops up", bot.health < 95.0 and bot.slow_time > 0.5 and bot.global_position.y > 0.2)
	await _place(4, 0)
	bot.push(Vector3.UP * 7.0)
	await create_timer(0.3).timeout
	me.wand = "earth"
	me.mana = 100.0
	game.server_cast(1, "quake", Vector3.ZERO, 0.5)
	_check("jumping dodges a quake", bot.health == 100.0)

	# Wind
	await _place(8, 0)
	await _cast(me, "air_slash", bot.chest_position())
	await create_timer(1.3).timeout
	_check("air slash shoves far (%.1f m)" % -bot.global_position.z, bot.global_position.z < -2.5)
	for spell: String in ["fireball", "boulder", "soul_drain"]:
		await _place(7, -7)
		me.health = 100.0
		await _cast(bot, "rune_shield")
		await _cast(me, spell, bot.chest_position())
		await create_timer(2.6).timeout
		_check("rune shield sends %s back" % spell, bot.health == 100.0 and me.health < 100.0)
	# Sending back costs what the shot cost; with too little left the shield breaks
	for shot: Array in [["fireball", 60.0, 35.0, true], ["bullet", 60.0, 50.0, true], ["fireball", 20.0, 20.0, false]]:
		await _place(7, -7)
		me.health = 100.0
		game.round_active = not shot[3]  # no mana trickles back while we count, but a hit needs a running round
		bot.rune_time = 3.0
		bot.mana = shot[1]
		var spot := bot.chest_position()
		game.server_shoot(1, shot[0], spot + Vector3(0, 0, 4), spot, 0.5)
		await create_timer(0.35).timeout
		game.round_active = true
		_check("a %s with %.0f mana left: %s (%.0f left)" % [shot[0], shot[1], "goes back" if shot[3] else "breaks the shield", bot.mana],
			(absf(bot.mana - shot[2]) < 0.5 or not shot[3] and bot.mana >= shot[2]) and (bot.rune_time > 0.0) == shot[3] and (bot.health == 100.0) == shot[3])
		await create_timer(0.8).timeout
	for near: Array in [["whirlwind shoves a mage who gets close", 1.5, "", true], ["whirlwind leaves a mage further off alone", 4.0, "", false], ["stone skin stands firm in a whirlwind", 1.5, "stone_skin", false]]:
		await _place(0, -near[1])
		if near[2] != "":
			await _cast(bot, near[2])
		await _cast(me, "whirlwind")
		await create_timer(1.2).timeout
		var moved: float = -near[1] - bot.global_position.z
		_check("%s (%.1f m)" % [near[0], moved], (moved > 2.0) == near[3] and (near[3] or absf(moved) < 0.1) and me.global_position.length() < 0.1 and bot.health == 100.0)
	await _place(8, -8)
	me.jump()
	var plain := await _highest(45)
	await _cast(me, "whirlwind")
	me.jump()
	var leap := await _highest(75)
	_check("whirlwind leaps (%.1f m, not %.1f m) and floats down (%.1f m/s)" % [leap, plain, me.velocity.y],
		plain > 1.0 and plain < 1.6 and leap > 3.6 and me.velocity.y > -2.3 and me.global_position.y > 1.0)
	await create_timer(1.8).timeout
	await _place(8, -8)
	await _cast(me, "whirlwind")
	await _cast(bot, "ice", me.chest_position())
	await create_timer(0.8).timeout
	_check("whirlwind does not stop shots", me.health < 100.0 and bot.health == 100.0)

	# Shadow
	await _place(8, -8)
	me.health = 50.0
	await _cast(me, "soul_drain", bot.chest_position() + Vector3(5, 0, 0))
	await create_timer(2.2).timeout
	_check("the haunt curves in (%.1f) and heals nobody" % (100 - bot.health), bot.health < 100.0 and me.health == 50.0)
	await _place(8, -8)
	await _cast(bot, "cloak")
	await create_timer(0.1).timeout
	_check("cloak hides the enemy", not bot.model.visible and bot.cloak_time > 3.0)
	await _cast(bot, "soul_drain", Vector3(15, 1, -8))
	await create_timer(0.1).timeout
	_check("casting breaks the cloak", bot.model.visible)
	await _cast(bot, "cloak")
	game._server_damage(bot, 5.0)
	_check("getting hit breaks the cloak", bot.cloak_time == 0.0)
	await _cast(me, "cloak")
	await create_timer(0.1).timeout
	_check("you can still see yourself", me.model.visible and me.cloak_time > 3.0)
	for gap: Array in [[8, -8], [2, -2], [0.8, -0.8]]:  # up close they used to fling each other away
		await _place(gap[0], gap[1])
		await _cast(me, "swap")
		await create_timer(0.6).timeout
		_check("trade places swaps both mages, %.1f m apart (%s, %s)" % [gap[0] * 2, me.global_position.snapped(Vector3.ONE * 0.1), bot.global_position.snapped(Vector3.ONE * 0.1)],
			me.global_position.distance_to(Vector3(0, 0, gap[1])) < 0.2 and bot.global_position.distance_to(Vector3(0, 0, gap[0])) < 0.2)

	# Every flying attack bursts where it lands
	for spell: String in Spells.DATA:
		if not Spells.DATA[spell].has("speed"):
			continue
		var damage := {}
		for side: float in [0.9, 5.0]:
			await _place(6, -6)
			bot.cloak_time = 9.0  # or the haunt would curve in and hit
			if Spells.DATA[spell].has("skims") or Spells.DATA[spell].has("creeps"):  # never lands on the ground, so let it hit something in the air
				await _cast(me, spell, Vector3(side, 1, -6))
				await physics_frame
				game.server_projectile_hit(game.find_children("*", "Projectile", true, false)[0], Vector3(side, 1, -6), null)
			else:
				await _cast(me, spell, Vector3(side, 0.02, -6))
			await create_timer(1.6).timeout
			damage[side] = 100.0 - bot.health
		var most: float = Spells.DATA[spell].damage * Spells.power(0.5) * Game.SPLASH_SHARE
		_check("%s splashes a mage beside it (%.1f of %.1f), not one far off" % [spell, damage[0.9], most], damage[0.9] > 0.5 and damage[0.9] <= most + 0.01 and damage[5.0] == 0.0)
	# but not through an ice wall
	await _place(6, -6)
	await _cast(bot, "ice_wall")
	await create_timer(0.2).timeout
	var wall_z: float = game._zones.values()[0].global_position.z
	_check("an ice wall stops the blast", not game._open_between(Vector3(0, 1, wall_z + 0.6), bot.chest_position()) and game._open_between(Vector3(0, 1, wall_z - 0.6), bot.chest_position()))

	# Seven wands, three on show, and it varies
	var shown := {}
	for i in 40:
		game._server_new_round()
		var out := game.stands.map(func(s: WandStand) -> String: return s.wand)
		if out.has("") or out[0] == out[1] or out[1] == out[2] or out[0] == out[2]:
			shown.clear()
			break
		for w: String in out:
			shown[w] = true
	_check("rounds put out three different wands from all seven", shown.size() == 7)
	quit(1 if failed else 0)


func _highest(frames: int) -> float:
	var top := 0.0
	for i in frames:
		await physics_frame
		top = maxf(top, me.global_position.y)
	return top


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
