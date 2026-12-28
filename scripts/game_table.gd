class_name GameTable
extends LairPlace
## Something you sit down at. You lean over it, a click is a tap on the table, and a stroke of your wand is a wave.
## The walking keys choose, E gets you up again.

const WAVE := 90.0  # how far the mouse has to go before it is one

var seated := false
var closed_at := -1000
var over_shoulder := false  # so you see yourself sitting there

var _camera := Camera3D.new()
var _leaning: Tween
var _held := false
var _moved := 0.0


func _ready() -> void:
	super()
	_camera.fov = 60.0
	add_child(_camera)


func _exit_tree() -> void:
	if seated:
		game.hud.set_reading(false)


func sit(where: Vector3, at: Vector3) -> void:
	if seated or Time.get_ticks_msec() - closed_at < 250:
		return
	seated = true
	_held = false
	game.local_player().cancel_stroke()
	game.hud.set_reading(true)
	game.keeper.seat = self
	_camera.global_transform = game.local_player().camera.global_transform
	_camera.make_current()
	_lean(Transform3D(Basis.IDENTITY, where).looking_at(at, Vector3.UP))


func stand_up() -> void:
	if not seated or closed_at > Time.get_ticks_msec():
		return
	closed_at = Time.get_ticks_msec() + 350
	_lean(game.local_player().camera.global_transform)
	_leaning.tween_callback(func() -> void:
		seated = false
		closed_at = Time.get_ticks_msec()
		game.hud.set_reading(false)
		game.local_player().camera.make_current())
	left()


func _lean(to: Transform3D) -> void:
	if _leaning:
		_leaning.kill()
	_leaning = create_tween().set_trans(Tween.TRANS_SINE)
	_leaning.tween_property(_camera, "global_transform", to, 0.45)


func _input(event: InputEvent) -> void:
	if not seated or game.talk.writing or event.is_action_pressed("talk"):
		return
	if event is InputEventMouseMotion:
		if _held:
			_moved += event.relative.length() * game.sounds.mouse_speed()
			rub(event.relative)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_held = true
				_moved = 0.0
			elif _held:
				_held = false
				if _moved > WAVE:
					wave()
				else:
					tap()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			turn(Vector2i(0, 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
	elif event is InputEventKey and event.pressed:
		if event.is_action_pressed("swap") or event.is_action_pressed("ui_cancel"):
			stand_up()
		elif event.is_action_pressed("left") or event.keycode == KEY_LEFT:
			turn(Vector2i(-1, 0))
		elif event.is_action_pressed("right") or event.keycode == KEY_RIGHT:
			turn(Vector2i(1, 0))
		elif event.is_action_pressed("forward") or event.keycode == KEY_UP:
			turn(Vector2i(0, 1))
		elif event.is_action_pressed("back") or event.keycode == KEY_DOWN:
			turn(Vector2i(0, -1))
	else:
		return
	get_viewport().set_input_as_handled()


func tap() -> void:
	pass


func wave() -> void:
	pass


func turn(_way: Vector2i) -> void:
	pass


func rub(_motion: Vector2) -> void:
	pass


func left() -> void:
	pass


## How it goes, in chalk on a slate that leans on the table.
func slate(where: Vector3, angle: float, words: String) -> Label3D:
	var board := Node3D.new()
	board.position = where
	board.rotation = Vector3(0, angle, 0)
	add_child(board)
	var lines := words.count("\n") + 1
	var tall := 0.13 * lines + 0.1
	var lean := Node3D.new()
	lean.position.y = tall * 0.42
	lean.rotation_degrees.x = -32
	board.add_child(lean)
	part(lean, box(), paint(Color(0.32, 0.2, 0.12)), Vector3.ZERO, Vector3.ZERO, Vector3(0.86, tall, 0.03))
	part(lean, box(), paint(Color(0.07, 0.09, 0.09)), Vector3(0, 0, 0.01), Vector3.ZERO, Vector3(0.79, tall - 0.07, 0.03))
	var chalk := WoodenTag.chalk(0.0125)
	chalk.text = words
	chalk.position.z = 0.03
	chalk.modulate = Color(0.92, 0.9, 0.82)
	lean.add_child(chalk)
	return chalk


## The free seat nearest to where you stand. taken: seat -> who.
func seat_for(me: Player, spots: Array, taken: Array) -> int:
	var best := -1
	var least := INF
	for i in spots.size():
		if not i in taken and flat(me.global_position, spots[i]) < least:
			least = flat(me.global_position, spots[i])
			best = i
	return best


## A little stack of coins.
static func coins(to: Node3D, where: Vector3, count: int) -> void:
	for i in count:
		part(to, cone(0.05, 0.05, 0.016, 9), paint(Color(1.0, 0.72, 0.2), 0.35), where + Vector3((i / 5) * 0.115, 0.01 + (i % 5) * 0.018, 0.012 * sin(i * 2.0)))
