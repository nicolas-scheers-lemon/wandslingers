class_name AirInk
extends Node3D
## Words somebody writes in the air. They hang glowing over the writer's head, letter by letter as they are typed,
## and drift off as sparks when they have been read. If you cannot see the writer from where you
## stand, the same words come to you instead.

const WIDE := 24  # letters on a line
const SEES := 15.0  # further than this and they come to you
const NEAR := 1.6  # where they hang then, in metres before your eyes
const PIXEL := 0.0046  # size of a letter's dot, for each metre away: as big from everywhere
const LINE := 11.0  # in dots
const COLORS := [Color(1.0, 0.78, 0.35), Color(0.45, 0.95, 0.9), Color(1.0, 0.6, 0.85), Color(0.65, 1.0, 0.45)]

var game: Game
var writer := 0
var text := ""
var state := AirTalk.WRITING
var row := 0  # the how manieth to come to you at the moment
var comes := false  # hangs before your own eyes
var _letters: Array[Node3D] = []
var _color := Color.WHITE
var _tip := MeshInstance3D.new()  # the point of the quill
var _age := 0.0  # since the last letter
var _look := 0.0
var _placed := false
var _last := Vector3.ZERO  # the writer's head, should they leave


func _ready() -> void:
	top_level = true
	_color = COLORS[maxi(0, game.company.keys().find(writer)) % COLORS.size()]
	var dot := BoxMesh.new()
	dot.size = Vector3(2, 2, 0.2)
	dot.material = Effects.glow(_color.lightened(0.5)).duplicate()
	(dot.material as BaseMaterial3D).no_depth_test = true
	_tip.mesh = dot
	add_child(_tip)


func write(to: String, how: int) -> void:
	_age = 0.0
	state = how
	if to == text and not _letters.is_empty():
		return
	var same := 0
	while same < mini(to.length(), text.length()) and to[same] == text[same]:
		same += 1
	while _letters.size() > same:
		_letters.pop_back().queue_free()
	for i in range(same, to.length()):
		_letters.append(_letter(to[i]))
	text = to
	_set_out(same)


## Never longer than it takes to read them.
func lasts() -> float:
	return 3.5 + text.length() * 0.07


func is_over() -> bool:
	return state != AirTalk.WRITING and _age > (lasts() if state == AirTalk.DONE else 0.0) + 1.0


func _letter(what: String) -> Node3D:
	var node := Node3D.new()
	for shadow: bool in [true, false]:
		var ink := WoodenTag.chalk(1.0)
		ink.text = what
		ink.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		ink.modulate = Color(0.04, 0.02, 0.05) if shadow else _color
		ink.position = Vector3(0.8, -0.8, -0.2) if shadow else Vector3.ZERO
		ink.no_depth_test = true
		ink.render_priority = 10 if shadow else 11
		ink.shaded = false
		node.add_child(ink)
	node.scale = Vector3.ONE * 0.01
	add_child(node)
	return node


## Lines grow upward from the head, broken between words, each in the middle.
func _set_out(from: int) -> void:
	var lines := broken(text)
	var i := 0
	for n in lines.size():
		var line: String = lines[n]
		var wide := _width(line)
		for k in line.length():
			var home := Vector3(_width(line.left(k)) - wide / 2.0, (lines.size() - 1 - n) * LINE, 0)
			_letters[i].set_meta("home", home)
			if i >= from:
				_letters[i].position = home + Vector3(0, -3, 0)
			i += 1


func _width(line: String) -> float:
	return WoodenTag.QUILL.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x


static func broken(text_: String) -> PackedStringArray:
	var lines := PackedStringArray()
	var rest := text_
	while rest.length() > WIDE:
		var cut := rest.left(WIDE).rfind(" ") + 1
		if cut <= 0:
			cut = WIDE
		lines.append(rest.left(cut))
		rest = rest.substr(cut)
	lines.append(rest)
	return lines


func _process(delta: float) -> void:
	_age += delta
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		var before := comes
		comes = not _can_be_seen(camera)
		_placed = _placed and before == comes
	var view := camera.global_transform.orthonormalized()
	var goal := head() + Vector3.UP * 0.45
	if comes:
		var high := tan(deg_to_rad(camera.fov / 2.0))
		goal = view * (Vector3(0, high * (0.28 + 0.17 * row), -1.0) * NEAR)
	global_position = goal if not _placed or comes else global_position.lerp(goal, minf(1.0, delta * 14.0))
	_placed = true
	var away := maxf(0.5, -(view.affine_inverse() * global_position).z)
	global_basis = view.basis.scaled(Vector3.ONE * PIXEL * away * tan(deg_to_rad(camera.fov / 2.0)) / tan(deg_to_rad(35.0)))
	_show_letters(delta)


func _show_letters(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var going := -1.0 if state == AirTalk.WRITING else _age - (lasts() if state == AirTalk.DONE else 0.0)
	var end := Vector3.ZERO
	for i in _letters.size():
		var it := _letters[i]
		var home: Vector3 = it.get_meta("home")
		var left := clampf(going * 1.8 - 0.8 * i / _letters.size(), 0.0, 1.0) if going > 0.0 else 0.0
		var up := 14.0 if state == AirTalk.DONE else -14.0  # crossed out words fall
		var to := home + Vector3(sin(now * 1.7 + i) * 4.0 * left, sin(now * 2.2 + i * 0.6) * 0.6 + up * left * left, 0)
		it.position = it.position.lerp(to, minf(1.0, delta * 16.0))
		it.scale = Vector3.ONE * maxf(0.01, move_toward(it.scale.x, 1.0 - left, delta * 9.0))
		end = home + Vector3(_width(text[i]) + 2.0, 0, 0)
	_tip.visible = state == AirTalk.WRITING
	_tip.position = _tip.position.lerp(end + Vector3(0, -2.0 + sin(now * 5.0), 0.3), minf(1.0, delta * 20.0))


## The mage may have left by now: then their last words stay where they were.
func head() -> Vector3:
	var mage: Player = game.players.get(writer)
	if is_instance_valid(mage):
		_last = mage.global_position + Vector3.UP * (1.75 * mage.body_size() + 0.25)
	return _last


func _can_be_seen(camera: Camera3D) -> bool:
	var mage: Player = game.players.get(writer)
	if not is_instance_valid(mage):
		return false
	var me := game.local_player()
	if me == null or camera != me.camera:
		return false  # reading a book, or on your way somewhere
	if mage == me:
		return true
	var spot := head()
	var on_screen := camera.unproject_position(spot)
	var size := camera.get_viewport().get_visible_rect().size
	if camera.is_position_behind(spot) or camera.global_position.distance_to(spot) > SEES or not mage.model.visible \
			or not Rect2(size * Vector2(0.12, 0.08), size * Vector2(0.76, 0.84)).has_point(on_screen):
		return false
	var ray := PhysicsRayQueryParameters3D.create(camera.global_position, spot, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
