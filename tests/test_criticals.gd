extends SceneTree
## godot --headless --path . -s tests/test_criticals.gd
## The same spells cast at 74% and 75% accuracy, through the real server rules.

var game: Game
var failed := false


func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.practice()
	await create_timer(2.2).timeout
	game.opponent_of(1)._bot_cast = 999.0
	# Hold the bot still, or it strafes away and hides behind pillars.
	game.opponent_of(1).set_physics_process(false)
	game.opponent_of(1).global_position = game.arena.spawns[1]
	for spell: String in ["fireball", "ice", "lightning"]:
		var base: float = Spells.DATA[spell].damage
		_near(spell + " at 74%", await _damage(spell, 0.74), base * lerpf(0.8, 1.25, 0.74))
		_near(spell + " at 75% is critical", await _damage(spell, 0.75), base * lerpf(0.8, 1.25, 0.75) * 1.5)
	_near("cheated accuracy is capped", await _damage("lightning", 50.0), Spells.DATA.lightning.damage * 1.25 * 1.5)
	var me := game.local_player()
	me.set_physics_process(false)  # stay off the wand stands
	for accuracy: float in [0.74, 0.75]:
		await create_timer(0.4).timeout
		me.mana = 100.0
		me.health = 20.0
		me.wand = "fire"
		game.server_cast(1, "heal", Vector3.ZERO, accuracy)
		_near("heal at %d%%" % roundi(accuracy * 100), me.health - 20.0, Spells.DATA.heal.amount * Spells.power(accuracy))
		await create_timer(0.4).timeout
		me.mana = 100.0
		me.wand = "zap"
		game.server_cast(1, "shield", Vector3.ZERO, accuracy)
		_near("shield at %d%%" % roundi(accuracy * 100), me.shield, Spells.DATA.shield.absorb * Spells.power(accuracy))
		await create_timer(0.4).timeout
		me.mana = 100.0
		me.global_position = Vector3(0, 0, 8.5)
		game.server_cast(1, "blink", Vector3(0, 0, -60), accuracy)
		_near("blink at %d%%" % roundi(accuracy * 100), 8.5 - me.global_position.z, minf(Spells.blink_distance(accuracy), 8.5 + game.arena.radius))  # the edge stops you
	quit(1 if failed else 0)


func _damage(spell: String, accuracy: float) -> float:
	await create_timer(0.4).timeout
	var me := game.local_player()
	var bot := game.opponent_of(1)
	me.mana = 100.0
	bot.health = 100.0
	me.wand = Wands.holding(spell)
	game.server_cast(1, spell, bot.chest_position(), accuracy)
	await create_timer(1.0).timeout
	return 100.0 - bot.health


func _near(what: String, got: float, want: float) -> void:
	var ok := absf(got - want) < 0.1
	failed = failed or not ok
	print("%s %-26s %.1f (expected %.1f)" % ["PASS" if ok else "FAIL", what, got, want])
