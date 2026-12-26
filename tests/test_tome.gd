extends SceneTree
## godot --headless --path . -s tests/test_tome.gd
## Rune boots and the tome: jumping off thin air, drawing the runes, and what comes out of the book.

var game: Game
var me: Player
var bot: Player
var failed := false
var walk := Vector3.ZERO  # where the other mage is heading


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7789
	root.add_child(game)
	await process_frame
	game.practice(0)
	me = game.local_player()
	bot = game.opponent_of(1)
	bot.set_physics_process(false)
	await create_timer(2.3).timeout
	bot.is_bot = false
	game.items.set_physics_process(false)
	physics_frame.connect(func() -> void:
		if is_instance_valid(bot) and not bot.is_bot:
			bot._move(walk, 1.0 / 60.0))

	# Boots
	var plain := await _leap(0)
	_give("boots")
	_check("boots go on your feet, not in your hand", me.model.item_place.get_child_count() == 0 and me.model._legs[0].runes.get_child_count() == 5 and me.model._legs[1].runes.get_child_count() == 5)
	me.use_item(Vector3.ZERO)
	_check("a right click does not waste them", me.item_left == 4)
	var high := await _leap(1)
	_check("a second jump takes you higher (%.1f m, not %.1f)" % [high, plain], high > plain * 1.8 and high < plain * 4.0)
	_check("for one rune", me.item_left == 3)
	await _leap(0)
	_check("an ordinary jump costs nothing", me.item_left == 3)
	_give("boots")
	var highest := await _leap(6)
	_check("four in one go without landing (%.1f m)" % highest, highest > high + 3.0)
	_check("and then they are worn out", me.item == "" and me.model._legs[0].runes.get_child_count() == 0)
	var bare := await _leap(1)
	_check("without them there is no second jump (%.1f m)" % bare, absf(bare - plain) < 0.1)

	# Reading
	await _face(Vector3(0, 0, 8), Vector3(0, 0, -2))
	_give("tome")
	var hand := me.model.item_place.get_child_count()
	_check("it is shut at first", not me.tome_open and hand > 0)
	_right_click()
	await create_timer(0.35).timeout
	_check("a right click opens it, with a rune over it", me.tome_open and me._tome.visible and me._tome._glyph.visible and me.tome_rune in Cauldron.RUNES and me.item == "tome")
	var rune := me.tome_rune
	_draw(rune)
	_check("the right rune turns the page (%s, then %s)" % [rune, me.tome_rune], me.tome_read == 1 and me.tome_rune != rune)
	_draw(me.tome_rune)
	_check("two done", me.tome_read == 2 and not me.tome_ready())
	var wrong: String = Cauldron.RUNES.filter(func(r: String) -> bool: return r != me.tome_rune)[0]
	_draw(wrong)
	_check("a wrong one turns it back", me.tome_read == 1 and me.tome_skill < 1.01)
	_right_click()
	await create_timer(0.35).timeout
	_check("shutting it keeps your place", not me.tome_open and me.tome_read == 1 and not me._tome.visible)
	me.mana = 100.0
	_draw("spark")
	_check("and lets you cast as usual", me.loaded == "spark" and me.tome_read == 1)
	_right_click()
	await create_timer(0.35).timeout
	game.items.request_rune(0.0)
	game.items.request_rune(0.0)
	_check("never below the first page (open %s, read %d, rune %s)" % [me.tome_open, me.tome_read, me.tome_rune], me.tome_read == 0)
	for i in ItemRules.PAGES:
		_draw(me.tome_rune)
	await create_timer(0.1).timeout
	_check("%d right ones and it is ready" % ItemRules.PAGES, me.tome_ready() and me._tome._hole.visible and not me._tome._glyph.visible)
	await create_timer(0.3).timeout

	# The black hole
	bot.jump_to(Vector3(4, 0, -2))
	await create_timer(0.3).timeout
	me.stroke = PackedVector2Array([Vector2.ZERO])
	me.pressed_at = Time.get_ticks_msec()
	me.pivot.rotation.x = -0.12
	var aim := me.aim_point()
	me.finish_stroke()
	_check("a click lets it go, before the bolt that was waiting", me.item == "" and me.loaded == "spark" and _holes().size() == 1)
	var hole: BlackHole = _holes()[0] if _holes() else null
	if hole:
		bot.jump_to(hole.global_position * Vector3(1, 0, 1) + Vector3(5, 0, 0))
		var mine := me.global_position
		await create_timer(1.7).timeout
		var near := (bot.global_position - hole.global_position) * Vector3(1, 0, 1)
		_check("it drags them in (from 5 to %.1f m, aimed %.1f m off)" % [near.length(), aim.distance_to(hole.global_position)], near.length() < 2.0)
		_check("but not the reader, and nothing hurts yet", me.global_position.distance_to(mine) < 0.1 and bot.health == 100.0)
		await create_timer(1.2).timeout
		_check("then it bursts (%.0f damage)" % (100.0 - bot.health), bot.health < 45.0 and bot.health > 0.0)
	await create_timer(1.0).timeout

	# At the rim you can walk out of it
	bot.health = 100.0
	bot.jump_to(Vector3(7, 0, 0))
	walk = Vector3.RIGHT
	game.items.server_open_void(1, Vector3(0, 0, 0), 1.0)
	await create_timer(2.6).timeout
	_check("run at once and you get away (%.0f damage)" % (100 - bot.health), bot.health == 100.0)
	walk = Vector3.ZERO
	bot.health = 100.0
	bot.armor_time = 5.0
	bot.jump_to(Vector3(5, 0, 0))
	game.items.server_open_void(1, Vector3(0, 0, 0), 1.0)
	await create_timer(1.8).timeout
	_check("stone skin holds you still", bot.global_position.distance_to(Vector3(5, 0, 0)) < 0.5)
	game._server_new_round()
	await create_timer(1.0).timeout
	_check("a new round ends it", _holes().is_empty() and bot.health == 100.0 and me.item == "")
	await create_timer(1.6).timeout

	# The bot can read, and hop
	bot.jump_to(Vector3(0, 0, -4))
	me.jump_to(Vector3(0, 0, 6))
	bot.hold_item("tome", 1)
	bot.is_bot = true
	bot.wand = "ice"
	var opened := false
	for i in 40:
		bot._bot_sees = me.global_position
		game.items._next_use.clear()
		bot._bot_use_item(10.0, true)
		opened = opened or bot.tome_open
		if bot.item == "":
			break
	_check("the bot reads one too and lets it go", opened and bot.item == "" and _holes().size() == 1)
	bot.hold_item("boots", 4)
	bot.velocity.y = -1.0
	bot.global_position.y = 2.0
	bot._move(Vector3.ZERO, 0.016)
	bot.jump()
	_check("and hops in its boots", bot.item_left == 3 and bot.velocity.y > 5.0)
	quit(1 if failed else 0)


func _holes() -> Array:
	return game.effects.get_children().filter(func(n: Node) -> bool: return n is BlackHole and not n.is_queued_for_deletion())


## Jumps, and so many times more in the air, and tells how high it went.
func _leap(again: int) -> float:
	me.jump_to(Vector3(0, 0, 8))
	await create_timer(0.25).timeout
	var top := 0.0
	var low := me.global_position.y
	me.jump()
	for i in 400:
		await physics_frame
		top = maxf(top, me.global_position.y - low)
		if i % 20 == 19 and i / 20 < again:
			me.jump()
		if i > 5 and me.is_on_floor():
			break
	return top


func _face(mine: Vector3, theirs: Vector3) -> void:
	me.jump_to(mine)
	bot.jump_to(theirs)
	bot.health = 100.0
	me.rotation.y = 0.0
	await create_timer(0.3).timeout


func _give(item: String) -> void:
	me.hold_item(item, Items.uses(item))
	game.items._next_use.clear()


## However slow this computer is: a real click may come too soon after the last one, and is ignored.
func _right_click() -> void:
	game.items._next_use.clear()
	me.use_item(Vector3.ZERO)


func _draw(rune: String) -> void:
	me.stroke = PackedVector2Array()
	for p in Spells.shape_points(rune):
		me.stroke.append(p * 200.0)
	me.pressed_at = 0
	me.finish_stroke()


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
