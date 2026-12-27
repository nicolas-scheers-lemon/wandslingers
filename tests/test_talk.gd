extends SceneTree
## godot --headless --path . -s tests/test_talk.gd
## Words in the air, written with real key presses.

var game: Game
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7788
	root.add_child(game)
	await process_frame
	await process_frame
	var me := game.local_player()
	var talk := game.talk
	await _press(KEY_T, "t")
	_check("the key starts you writing, and is not a letter itself", talk.writing and talk.text == "" and talk._all.size() == 1)
	_check("nothing else listens meanwhile", game.hud.is_busy())
	var slot := me.slot
	await _write("Q1 Héy b[]1")
	_check("letters appear as you type, without those the quill cannot draw: %s" % talk._all[0].text, talk._all[0].text == "Q1 Hey b1" and talk._all[0]._letters.size() == 9)
	_check("and they switch no wands", me.slot == slot)
	await _press(KEY_BACKSPACE)
	_check("backspace wipes one out", talk._all[0].text == "Q1 Hey b" and talk._all[0]._letters.size() == 8)
	await _press(KEY_ENTER)
	_check("enter leaves them hanging", not talk.writing and talk._all.size() == 1 and talk._all[0].state == AirTalk.DONE and not game.hud.is_busy())
	await _press(KEY_T, "t")
	await _write("never mind")
	_check("the next words push the old ones away", talk._all.size() == 2 and talk._all[0]._age >= talk._all[0].lasts())
	await _press(KEY_ESCAPE)
	_check("escape crosses them out, and does not pause", not talk.writing and not game.hud._pause.visible)
	await create_timer(1.6).timeout
	_check("and then they are gone", talk._all.is_empty())
	await _press(KEY_T, "t")
	await _press(KEY_ENTER)
	await create_timer(1.3).timeout
	_check("nothing written leaves nothing", talk._all.is_empty())
	await _press(KEY_T, "t")
	await _write("x".repeat(100))
	_check("there is an end to it", talk.text.length() == AirTalk.LONG)
	game._server_start_night(Game.CLIMB)
	await create_timer(1.0).timeout
	await _press(KEY_BACKSPACE)
	_check("you can go on writing through a portal", talk.writing and talk._all[0].text.length() == AirTalk.LONG - 1)
	await _press(KEY_ENTER)
	_check("lines break between words", AirInk.broken("the monkeys are in the bath again") == PackedStringArray(["the monkeys are in the ", "bath again"]))
	_check("and a dummy is woken with another key", InputMap.action_get_events("dummy")[0].physical_keycode == KEY_F)
	quit(1 if failed else 0)


func _write(what: String) -> void:
	for letter in what:
		await _press(OS.find_keycode_from_string(letter), letter)


func _press(key: Key, letter := "") -> void:
	for down: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.unicode = letter.unicode_at(0) if letter != "" and down else 0
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	await process_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	failed = failed or not ok
