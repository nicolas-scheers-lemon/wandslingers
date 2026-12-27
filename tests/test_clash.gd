extends SceneTree
## godot --headless --path . -s tests/test_clash.gd
## Shots that meet in the air: the better drawing flies on, equals take each other out.

var game: Game
var me: Player
var bot: Player
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7788
	root.add_child(game)
	await process_frame
	game.practice(0)
	me = game.local_player()
	bot = game.opponent_of(1)
	bot.set_physics_process(false)
	await create_timer(2.3).timeout
	bot.is_bot = false
	game.items.set_physics_process(false)

	for case: Array in [
			# what I shoot, how well, what comes back, how well, am I hurt, is the other
			["mine is better", "fireball", 0.6, "ice", 0.3, false, true],
			["mine is worse", "fireball", 0.2, "ice", 0.5, true, false],
			["as good as each other", "spark", 0.5, "fireball", 0.53, false, false],
			["two bolts the same", "ice", 0.4, "ice", 0.4, false, false],
			["a bullet against a drawing", "spark", 0.05, "bullet", 0.0, false, true],
			["two bullets", "bullet", 0.0, "bullet", 0.0, false, false]]:
		await _duel(case[1], case[2], case[3], case[4])
		_check("%s (me %.0f, other %.0f)" % [case[0], me.health, bot.health],
			(me.health < 100.0) == case[5] and (bot.health < 100.0) == case[6] and _sparks > 0 and game._projectiles.is_empty())

	# A bomb goes off where it is met
	me.health = 100.0
	bot.health = 100.0
	me.jump_to(Vector3(0, 0, 8))
	bot.jump_to(Vector3(0, 0, -8))
	await physics_frame
	game.server_shoot(1, "ice", Vector3(0, 1.2, 4), Vector3(0, 1.2, 0), 0.5)
	game.server_shoot(Game.BOT_ID, "bomb", Vector3(0, 1.2, 0), Vector3(0, 1.2, 4), 0.0)
	await create_timer(0.3).timeout
	var bombs := game._projectiles.values().filter(func(p: Projectile) -> bool: return p.spell == "bomb")
	_check("a bomb goes off where it is met", bombs.is_empty() and me.health == 100.0)
	await create_timer(1.0).timeout

	# What should not clash
	await _duel("ice", 0.9, "ice", 0.1, 3.0)
	_check("shots that pass three metres apart do not clash", _sparks == 0)
	await _settle()
	game.server_shoot(1, "soul_drain", Vector3(0, 1.2, 6), Vector3(0, 1.2, -8), 0.2)
	await create_timer(0.1).timeout
	game.server_shoot(1, "ice", Vector3(0, 1.2, 7.5), Vector3(0, 1.2, -8), 0.9)
	await create_timer(0.5).timeout
	_check("nor do two of your own", _sparks == 0)
	await _settle()
	game._spawn_zone.rpc(900, Game.BOT_ID, "ice_wall", Vector3(0, 0, 0), 0.0, 1.0)
	await create_timer(0.8).timeout
	game.server_shoot(1, "ice", Vector3(0, 1.2, 0.75), Vector3(9, 1.2, 0.75), 0.9)
	game.server_shoot(Game.BOT_ID, "ice", Vector3(0, 1.2, -0.75), Vector3(9, 1.2, -0.75), 0.1)
	for p: Projectile in game._projectiles.values():
		p.global_position.z *= 0.6
		p.before = p.global_position
	game._clash_shots()
	_check("nor through a wall", _sparks == 0 and game._projectiles.size() == 2)
	await _settle()

	game.server_remove_zone(900)
	await _settle()

	# Aimed by hand, wand to chest: the lines never quite cross
	me.rotation.y = 0.0
	bot.rotation.y = PI
	await physics_frame
	await physics_frame
	game.server_shoot(1, "fireball", me.hand_position(), bot.chest_position(), 0.7)
	game.server_shoot(Game.BOT_ID, "fireball", bot.hand_position(), me.chest_position(), 0.2)
	await create_timer(1.2).timeout
	_check("two mages shooting at each other clash (me %.0f, other %.0f)" % [me.health, bot.health], _sparks > 0 and me.health == 100.0 and bot.health < 100.0)
	quit(1 if failed else 0)


var _sparks := 0

func _settle() -> void:
	for id: int in game._projectiles.keys():
		game._remove_projectile(id)
	me.jump_to(Vector3(0, 0, 8))
	bot.jump_to(Vector3(0, 0, -8))
	me.health = 100.0
	bot.health = 100.0
	await create_timer(0.6).timeout  # until the last sparks are out
	_sparks = 0
	if not game.effects.child_entered_tree.is_connected(_count):
		game.effects.child_entered_tree.connect(_count)


## The streaks are the only small boxes that a clash leaves flying about.
func _count(node: Node) -> void:
	if node is MeshInstance3D and node.mesh is BoxMesh and is_equal_approx(node.mesh.size.z, 0.7):
		_sparks += 1


func _duel(mine: String, my_skill: float, theirs: String, their_skill: float, apart := 0.0) -> void:
	await _settle()
	game.server_shoot(1, mine, Vector3(0, 1.2, 7), Vector3(0, 1.2, -8), my_skill)
	game.server_shoot(Game.BOT_ID, theirs, Vector3(apart, 1.2, -7), Vector3(apart, 1.2, 8), their_skill)
	await create_timer(1.3).timeout


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
