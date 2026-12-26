class_name FriendSlate
extends Node3D
## The rune stone in the middle of the altar. Lean in and write down where a friend is, or, while
## the altar's bowl burns, read out your own address to them.

const TOO_LONG := 40

var game: Game
var address: String:  # where the friend is; the keeper remembers it when you travel
	get: return game.keeper.address
	set(value): game.keeper.address = value
var reading := false
var closed_at := -1000

var _text := WoodenTag.chalk(0.0155)
var _camera := Camera3D.new()
var _leaning: Tween


func _ready() -> void:
	var rough := StandardMaterial3D.new()
	rough.albedo_color = Color(0.3, 0.3, 0.36)
	rough.roughness = 1.0
	var smooth := StandardMaterial3D.new()
	smooth.albedo_color = Color(0.08, 0.1, 0.12)
	smooth.emission_enabled = true
	smooth.emission = Color(0.02, 0.05, 0.05)
	_box(rough, Vector3(0, -0.45, -0.08), Vector3(1.95, 2.35, 0.34))
	_box(rough, Vector3(-0.12, 0.76, -0.08), Vector3(1.5, 0.22, 0.32))
	_box(smooth, Vector3(0, 0, 0.06), Vector3(1.5, 0.98, 0.1))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(1.95, 2.5, 0.34)
	shape.position = Vector3(0, -0.4, -0.08)
	body.add_child(shape)
	add_child(body)
	_text.position = Vector3(0, 0, 0.12)
	_text.modulate = Lair.ALTAR_COLOR.lightened(0.35)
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
		_text.text = "I am at\n\n%s" % "\n".join(game.addresses)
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
			if address == "" or game.together():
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
