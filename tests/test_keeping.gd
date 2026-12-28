extends SceneTree
## godot --headless --path . -s tests/test_keeping.gd
## What you own survives a damaged file, Escape stops the world when you are alone, and nights and climbs get a trophy.

const SAVE := "user://test_keeping.cfg"

var game: Game
var failed := false


func _initialize() -> void:
	create_timer(60.0).timeout.connect(quit.bind(2))
	_tidy()
	_saving()
	_tidy()
	game = load("res://scenes/main.tscn").instantiate()
	game.port = 7866
	root.add_child(game)
	await process_frame
	await _pausing()
	await _trophies()
	await _twice()
	quit(1 if failed else 0)


func _tidy() -> void:
	for end in ["", ".new", ".old"]:
		if FileAccess.file_exists(SAVE + end):
			DirAccess.remove_absolute(SAVE + end)


func _saving() -> void:
	var before := ConfigFile.new()  # from before there was a spare
	before.set_value("mage", "coins", 70)
	before.set_value("mage", "wands", ["ice"])
	before.save(SAVE)
	var mine := Profile.new(SAVE, true)
	_check("an old save still opens", mine.coins == 70 and mine.owned == ["ice"])
	mine.earn(430)
	mine.earn(5)
	_check("and saving leaves a spare", FileAccess.file_exists(SAVE + ".old") and not FileAccess.file_exists(SAVE + ".new"))
	var whole := FileAccess.get_file_as_string(SAVE)
	for part: float in [0.6, 0.0]:
		var file := FileAccess.open(SAVE, FileAccess.WRITE)
		file.store_string(whole.left(int(whole.length() * part)))
		file.close()
		var again := Profile.new(SAVE, true)
		_check("cut to %d%%, you lose the last coins at most (%d)" % [part * 100, again.coins], again.coins >= 500 and again.owned == ["ice"])
		again.earn(1)
		_check("and go on from there", Profile.new(SAVE, true).coins == again.coins and again.coins >= 501)
	DirAccess.rename_absolute(SAVE, SAVE + ".new")
	_check("gone halfway through, the new one counts", Profile.new(SAVE, true).coins >= 501)


func _pausing() -> void:
	game.set_mouse_captured(false)
	var at := Time.get_ticks_msec()
	_check("Escape stops the world", paused and game.hud._pause.visible and game.hud.can_process() and game.sounds.can_process() and not game.local_player().can_process())
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.physical_keycode = KEY_ESCAPE
	key.pressed = true
	root.push_input(key)
	await process_frame
	_check("and starts it again", not paused and not game.hud._pause.visible and at > 0)
	game.set_mouse_captured(false)
	game.leave()
	_check("going home does too", not paused)
	game.company = {1: game._myself(), 9: game._myself()}
	game.set_mouse_captured(false)
	_check("with a friend it goes on", not paused)
	game.company = {}
	game.set_mouse_captured(true)


func _trophies() -> void:
	var shelf: Dictionary = game.arena.trophies
	_check("eight places on the shelves, two still empty", shelf.size() == 8 and shelf[Game.NIGHT].get_child_count() == 1 and shelf[Game.CLIMB].get_child_count() == 1)
	game._server_start_night()
	await _until(func() -> bool: return game.round_active, 6.0)
	game.night._shift_over.rpc(false)
	_check("a lost night earns nothing", game.profile.wins.is_empty())
	game.night._shift_over.rpc(true)
	game.enter_lair()
	game._server_start_night(Game.CLIMB)
	await _until(func() -> bool: return game.round_active, 6.0)
	game.climb._summit.rpc()
	game.enter_lair()
	_check("a night and a climb do", game.profile.wins == {Game.NIGHT: 1, Game.CLIMB: 1} and game.arena.trophies[Game.NIGHT].get_child_count() > 3 and game.arena.trophies[Game.CLIMB].get_child_count() > 3)
	game.climb.begin_at("fox")
	game._server_start_night(Game.CLIMB)
	await _until(func() -> bool: return game.round_active, 6.0)
	game.climb._summit.rpc()
	_check("but not from halfway", game.profile.wins[Game.CLIMB] == 1)
	game.climb.begin_at("")
	game.enter_lair()


## The road of the last time is no use on the next one.
func _twice() -> void:
	var old := game.climb.road
	game._server_start_night(Game.CLIMB)
	_check("a second climb has a road of its own", game.climb.road != null and game.climb.road != old and game.climb.front == 1 and game.climb.place().road == game.climb.road)
	await _until(func() -> bool: return game.round_active, 6.0)


func _until(condition: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if condition.call():
			return true
		await process_frame
	return false


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	failed = failed or not ok
