class_name AirTalk
extends Node
## Talking: press the key and write in the air. Everyone sees each letter as you write it. See air_ink.gd for how it looks.

enum {WRITING, DONE, CROSSED_OUT}

const LONG := 72
const PLAIN := {"à": "a", "á": "a", "â": "a", "ä": "a", "ç": "c", "è": "e", "é": "e", "ê": "e", "ë": "e", "ï": "i", "î": "i", "í": "i",
	"ñ": "n", "ó": "o", "ô": "o", "ö": "o", "ù": "u", "ú": "u", "û": "u", "ü": "u", "’": "'", "‘": "'", "\"": "'"}

var game: Game
var writing := false
var text := ""
var _inks := {}  # who -> what they are writing now
var _all: Array[AirInk] = []


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("talk") and not writing and (not game.hud.is_busy() or is_instance_valid(game.keeper.seat) and game.keeper.seat.seated) and game.local_player() != null:
		get_viewport().set_input_as_handled()
		game.local_player().cancel_stroke()
		writing = true
		text = ""
		_tell(WRITING)


## While you write no key does anything else. The mouse still works, so you can look round and fire.
func _input(event: InputEvent) -> void:
	if not writing or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		return
	if event.keycode == KEY_BACKSPACE:
		if text != "":
			text = text.left(-1)
			_tell(WRITING)
	elif event.is_echo():
		return
	elif event.keycode == KEY_ESCAPE:
		stop()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		text = text.strip_edges()
		writing = false
		_tell(DONE if text != "" else CROSSED_OUT)
	elif event.unicode > 0 and not event.is_command_or_control_pressed():
		var more := legible(text + char(event.unicode))
		if more != text:
			text = more
			_tell(WRITING)


## Crosses out what you were writing.
func stop() -> void:
	if writing:
		writing = false
		_tell(CROSSED_OUT)


func _tell(state: int) -> void:
	request_say.rpc_id(1, text, state)


@rpc("any_peer", "call_local", "reliable")
func request_say(what: String, state: int) -> void:
	var who: int = game._sender()
	if not multiplayer.is_server() or not _is_here(who) or state not in [WRITING, DONE, CROSSED_OUT]:
		return
	what = legible(what.left(LONG))
	_say(who, what, state)
	for id: int in game.listeners():
		_say.rpc_id(id, who, what, state)


@rpc("authority", "call_remote", "reliable")
func _say(who: int, what: String, state: int) -> void:
	var ink: AirInk = _inks.get(who)
	if ink == null:
		for old in _all:  # they have something new to say
			if old.writer == who and old.state == DONE:
				old._age = maxf(old._age, old.lasts())
		ink = AirInk.new()
		ink.game = game
		ink.writer = who
		_inks[who] = ink
		_all.append(ink)
		add_child(ink)
	if what.length() > ink.text.length():
		game.sounds.play_at("scratch", ink.head(), -10.0 if who == multiplayer.get_unique_id() else -4.0)
	ink.write(what, state)
	if state != WRITING:
		_inks.erase(who)


func _process(_delta: float) -> void:
	var row := 0
	for ink: AirInk in _all.duplicate():
		if ink.is_over():
			_all.erase(ink)
			ink.queue_free()
			continue
		if ink.state == WRITING and not _is_here(ink.writer):
			ink.write(ink.text, CROSSED_OUT)
			_inks.erase(ink.writer)
		if ink.comes:
			ink.row = row
			row += AirInk.broken(ink.text).size()


## Alone, there is no company, but you may still talk to yourself.
func _is_here(who: int) -> bool:
	return who == multiplayer.get_unique_id() or game.company.has(who)


## Only what the quill has a letter for.
static func legible(what: String) -> String:
	var out := ""
	for letter in what:
		letter = PLAIN.get(letter, letter)
		if letter == " " or letter in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,:;'!?-()%_+/&":
			out += letter
	return out.lstrip(" ").left(LONG)
