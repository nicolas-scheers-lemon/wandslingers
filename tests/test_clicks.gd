extends SceneTree
## godot --headless --path . -s tests/test_clicks.gd
## A quick or tiny press fires a loaded spell; a real drawing still replaces it. Defences go off when drawn.

var game: Game
var me: Player
var failed := false


func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.practice()
	await create_timer(2.2).timeout
	me = game.local_player()
	game.opponent_of(1)._bot_cast = 999.0
	var sweep := PackedVector2Array([Vector2.ZERO, Vector2(90, 10), Vector2(240, 25)])
	var tiny := PackedVector2Array([Vector2.ZERO, Vector2(30, 5)])
	var triangle := PackedVector2Array()
	for p in Spells.shape_points("fireball"):
		triangle.append(p * 200.0)

	await _press("still click fires", "fireball", PackedVector2Array([Vector2.ZERO]), 80, "", true)
	var yaw := me.rotation.y
	await _press("quick click while sweeping the mouse fires", "fireball", sweep, 120, "", true)
	_check("view catches up with the sweep", is_equal_approx(me.rotation.y, yaw - 240 * Player.MOUSE_SENSITIVITY))
	await _press("slow click with a small wobble fires", "fireball", tiny, 500, "", true)
	await _press("drawing a new shape replaces the spell", "fireball", triangle, 600, "fireball", false)
	_check("and the new drawing's accuracy counts", me.loaded_accuracy > 0.9)
	await _press("slow scribble fizzles, spell stays loaded", "fireball", sweep, 600, "fireball", false)
	await _press("quick flick with nothing loaded does nothing", "", sweep, 120, "", false)
	await _press("fast drawing with nothing loaded still works", "", triangle, 150, "fireball", false)
	var circle := PackedVector2Array()
	for p in Spells.shape_points("fire_ring"):
		circle.append(p * 200.0)
	await _press("drawing a defence keeps the loaded attack", "fireball", circle, 600, "fireball", false)
	_check("and casts it at once", game._next_zone == 1 and me.mana < 70.0)
	await create_timer(0.4).timeout
	me.mana = 10.0
	me.stroke = circle
	me.pressed_at = Time.get_ticks_msec() - 600
	me.finish_stroke()
	_check("without mana nothing happens", game._next_zone == 1 and me.loaded == "fireball")
	# Every other spell of every wand waits for the click.
	var defences := []
	var early := []
	var stuck := []
	var dark := []
	for id: String in Spells.DATA:
		await create_timer(0.4).timeout
		me.jump_to(Vector3(0, 0, 8.5))
		me.wand = Wands.holding(id)
		me.loaded = ""
		me.mana = 100.0
		for mage: Player in game.players.values():  # or a lucky hit ends the match halfway
			mage.health = 100.0
		var shape := PackedVector2Array()
		for p in Spells.shape_points(id):
			shape.append(p * 200.0)
		me.stroke = shape
		me.pressed_at = Time.get_ticks_msec() - 600
		me.finish_stroke()
		await create_timer(0.1).timeout
		if Spells.is_instant(id):
			if me.loaded == "" and me.mana < 95.0:
				defences.append(id)
			continue
		if me.loaded != id or me.mana < 100.0:
			early.append(id)
		if _glowing() != [id]:
			dark.append(id)
		me.stroke = PackedVector2Array([Vector2.ZERO])
		me.pressed_at = Time.get_ticks_msec()
		me.finish_stroke()
		if me.loaded != "" or me.mana > 95.0:
			stuck.append(id)
		await create_timer(0.05).timeout
		if _glowing() != []:
			dark.append(id)
	_check("all seven defences cast when drawn %s" % [defences], defences.size() == 7)
	_check("no other spell casts before the click %s" % [early], early.is_empty())
	_check("the click casts all the others %s" % [stuck], stuck.is_empty())
	_check("only a loaded spell glows in the sidebar %s" % [dark], dark.is_empty())
	quit(1 if failed else 0)


func _glowing() -> Array:
	return game.hud._cards.keys().filter(func(id: String) -> bool: return game.hud._cards[id].get_child(0).glow > 0.0)


func _press(what: String, loaded: String, stroke: PackedVector2Array, msec: int, expect: String, fires: bool) -> void:
	await create_timer(0.4).timeout  # let the cast cooldown pass
	me.mana = 100.0
	me.wand = "fire"
	me.loaded = loaded
	me.loaded_accuracy = 0.1
	me.stroke = stroke
	me.pressed_at = Time.get_ticks_msec() - msec
	var before := game._next_projectile
	me.finish_stroke()
	_check(what, me.loaded == expect and (game._next_projectile > before) == fires)


func _check(what: String, ok: bool) -> void:
	failed = failed or not ok
	print("%s %s" % ["PASS" if ok else "FAIL", what])
