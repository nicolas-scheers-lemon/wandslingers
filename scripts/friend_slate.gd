class_name FriendSlate
extends Node3D
## The slate beside the portal to your friends. Lean in and write down where a friend is, or, while
## your signal fire burns, read out your own address to them.

const TOO_LONG := 40

var game: Game
var address: String:  # where the friend is; the keeper remembers it when you travel
	get: return game.keeper.address
	set(value): game.keeper.address = value
var mine := PackedStringArray()  # your own addresses, while you wait for one
var reading := false
var closed_at := -1000

var _text := WoodenTag.chalk(0.0155)
var _camera := Camera3D.new()
var _leaning: Tween


func _ready() -> void:
	var frame := StandardMaterial3D.new()
	frame.albedo_color = Color(0.36, 0.2, 0.12)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.09, 0.11, 0.13)
	stone.emission_enabled = true
	stone.emission = Color(0.035, 0.045, 0.055)
	_box(frame, Vector3.ZERO, Vector3(1.62, 1.12, 0.1))
	_box(stone, Vector3(0, 0, 0.03), Vector3(1.46, 0.96, 0.08))
	for side: float in [-1.0, 1.0]:
		_box(frame, Vector3(side * 0.6, -1.0, -0.02), Vector3(0.1, 1.0, 0.1))
	_text.position = Vector3(0, 0, 0.08)
	_text.modulate = Color(0.9, 0.92, 0.88)
	_text.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_text.width = 90
	add_child(_text)
	_camera.fov = 58.0
	add_child(_camera)


func _box(material: Material, where: Vector3, size: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.material_override = material
	part.position = where
	part.scale = size
	add_child(part)


func _process(_delta: float) -> void:
	if game.is_hosting():
		_text.text = "I am at\n\n%s" % "\n".join(mine)
	else:
		var cursor := "_" if reading and Time.get_ticks_msec() % 900 < 500 else " "
		_text.text = "My friend is at\n\n%s%s" % [address, cursor if reading or address != "" else "?"]


func _exit_tree() -> void:
	if reading:
		game.hud.set_reading(false)


func open() -> void:
	if reading:
		return
	reading = true
	game.hud.set_reading(true)
	_camera.global_transform = game.local_player().camera.global_transform
	_camera.make_current()
	_lean(Transform3D(Basis.IDENTITY, Vector3(0, 0, 1.35)))


func close() -> void:
	if not reading or closed_at > Time.get_ticks_msec():
		return
	closed_at = Time.get_ticks_msec() + 350
	_lean(global_transform.affine_inverse() * game.local_player().camera.global_transform)
	_leaning.tween_callback(func() -> void:
		reading = false
		closed_at = Time.get_ticks_msec()
		game.hud.set_reading(false)
		game.local_player().camera.make_current())


func _lean(to: Transform3D) -> void:
	if _leaning:
		_leaning.kill()
	_leaning = create_tween().set_trans(Tween.TRANS_SINE)
	_leaning.tween_property(_camera, "transform", to, 0.35)


func _input(event: InputEvent) -> void:
	if not reading or event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		if event.pressed:
			close()
	elif event is InputEventKey and event.pressed:
		if event.is_action_pressed("ui_cancel") or (game.is_hosting() and not event.is_echo()):
			close()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if address == "":
				close()
			else:
				reading = false
				game.hud.set_reading(false)
				game.join(address)
		elif event.keycode == KEY_BACKSPACE:
			address = address.left(-1)
		elif event.is_command_or_control_pressed():
			if event.keycode == KEY_V:
				write(DisplayServer.clipboard_get())
		elif event.unicode > 0:
			write(char(event.unicode))


## Only what can be part of an address sticks.
func write(text: String) -> void:
	for letter in text:
		if address.length() < TOO_LONG and (letter in "0123456789.-:" or (letter.to_lower() >= "a" and letter.to_lower() <= "z")):
			address += letter
			game.sounds.play("pickup", -26.0)
