class_name Spellbook
extends Node3D
## The great book in the reading room: one spread for each wand, explaining its spells. Reading it leans
## the camera over the real pages. The words come from "about" in spells.gd, so change them there.

const PAPER_SIZE := Vector2(245, 295)  # a page in its own big pixels
const PAGE := Vector2(0.9, 1.084)  # how big it is in the world
const THICK := 0.09  # height of the paper block
const INK := Color(0.13, 0.06, 0.05)
const FADED := Color(0.36, 0.2, 0.1)
const FOLDS := 4  # flat pieces a page is made of
const QUILL := preload("res://fonts/quill.fnt")  # drawn in tools/make_font.py
const TURN_TIME := 0.5
const WAND_SIZE := 0.58

var game: Game
var reading := false
var closed_at := -1000  # so the key that closes the book does not open it again

var _at := 0
var _names: Array = Wands.DATA.keys()
var _papers: Array[ShaderMaterial] = []  # two for each wand, left and right
var _left := MeshInstance3D.new()
var _right := MeshInstance3D.new()
var _leaf := MeshInstance3D.new()  # the page that is turning
var _ribbons: Array[MeshInstance3D] = []
var _wand_place := Node3D.new()
var _wands: Array[Node3D] = []
var _wand_shown := 0.0  # from 0, sunk into the page, to 1
var _camera := Camera3D.new()
var _turning: Tween
var _leaning: Tween
var _filter: ShaderMaterial

@onready var _picture: Picture = game.get_node("LoFi")


func _ready() -> void:
	_filter = _picture.filter
	for i in _names.size():
		_papers.append(_print(i, 0))
		_papers.append(_print(i, 1))
	_bind()
	for sheet: MeshInstance3D in [_left, _right, _leaf]:
		sheet.mesh = ImmediateMesh.new()
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
	_leaf.position.y = THICK
	_leaf.hide()
	# The wand itself floats over the left page.
	_wand_place.rotation_degrees.x = -90.0
	add_child(_wand_place)
	var lying := Node3D.new()
	lying.rotation_degrees.z = -68.0
	lying.position = Vector3(-0.24, -0.1, 0)
	_wand_place.add_child(lying)
	for wand: String in _names:
		var holder := Node3D.new()
		lying.add_child(holder)
		if wand != "":
			Wands.build(holder, wand)
		_wands.append(holder)
	_camera.fov = 58.0
	add_child(_camera)
	_lay_open(_at)
	_pick_wand(_at)
	_raise_wand(1.0)


func _process(delta: float) -> void:
	for wand in _wands:
		wand.rotate_y(delta * 0.8)
	var high := (0.13 + sin(Time.get_ticks_msec() / 700.0) * 0.012) * _wand_shown
	if reading:
		_frame_pages()
	_wand_place.position = Vector3(-PAGE.x / 2.0, THICK + high, (106.0 / PAPER_SIZE.y - 0.5) * PAGE.y)


## If a friend arrives while you read, the lair goes away with the book still open.
func _exit_tree() -> void:
	if reading:
		_sharpen(0.0)
		game.hud.set_reading(false)


# --- Reading ---

## Leans over the book, and leafs to the wand you hold.
func open(wand: String) -> void:
	if reading:
		return
	reading = true
	game.hud.set_reading(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_camera.global_transform = game.local_player().camera.global_transform
	_camera.make_current()
	_lean(_above(), 1.0)
	turn_to(maxi(_names.find(wand), 0))


func close() -> void:
	if not reading or closed_at > Time.get_ticks_msec():
		return
	closed_at = Time.get_ticks_msec() + 400  # the time it takes to stand up straight
	_lean(global_transform.affine_inverse() * game.local_player().camera.global_transform, 0.0)
	_leaning.chain().tween_callback(func() -> void:
		reading = false
		closed_at = Time.get_ticks_msec()
		game.hud.set_reading(false)
		game.local_player().camera.make_current()
		game.set_mouse_captured(true))


## Where your eyes are when you read.
func _above() -> Transform3D:
	return Transform3D.IDENTITY.translated(Vector3(0, 1.22, 0.42)).looking_at(Vector3(0, 0, -0.03), Vector3.FORWARD)


func _lean(to: Transform3D, sharp: float) -> void:
	if _leaning:
		_leaning.kill()
	_leaning = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_leaning.tween_property(_camera, "transform", to, 0.4)
	_leaning.tween_method(_sharpen, 1.0 - sharp, sharp, 0.4)


## The pages already have big pixels. Squeezing those through the ones of the screen would garble them.
func _sharpen(amount: float) -> void:
	_picture.set_sharp(amount > 0.0)
	_filter.set_shader_parameter("page_rows", lerpf(300.0, maxf(900.0, get_window().size.y if is_inside_tree() else 0.0), amount))
	if amount == 0.0:
		_filter.set_shader_parameter("corners", PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]))


## Tells the screen filter where the pages are, and the wand floating over them.
func _frame_pages() -> void:
	_filter.set_shader_parameter("corners", _on_screen(Rect2(-PAGE.x, -PAGE.y / 2.0, PAGE.x * 2.0, PAGE.y), THICK))
	var room := Rect2(-PAGE.x * 0.85, -PAGE.y * 0.33, PAGE.x * 0.75, PAGE.y * 0.36) if _wand_shown > 0.0 and _at > 0 else Rect2()
	_filter.set_shader_parameter("wand_corners", _on_screen(room, THICK))


func _on_screen(area: Rect2, high: float) -> PackedVector2Array:
	var corners := PackedVector2Array()
	for spot: Vector2 in [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]:
		corners.append(_camera.unproject_position(to_global(Vector3(spot.x, high, spot.y))) / get_viewport().get_visible_rect().size)
	return corners


func turn_to(index: int) -> void:
	index = clampi(index, 0, _names.size() - 1)
	if index == _at:
		return
	var low := mini(index, _at)
	var high := maxi(index, _at)
	var ahead := index > _at
	_at = index
	if _turning:
		_turning.kill()
	game.sounds.play("page", -4.0)
	_draw_sheet(_left, -1.0, 1.0, _papers[low * 2])
	_draw_sheet(_right, 1.0, 1.0, _papers[high * 2 + 1])
	_mark_ribbon()
	_leaf.show()
	_swing(0.0 if ahead else PI, low)
	_turning = create_tween().set_trans(Tween.TRANS_SINE)
	_turning.tween_method(_swing.bind(low), 0.0 if ahead else PI, PI if ahead else 0.0, TURN_TIME)
	_turning.parallel().tween_method(_raise_wand, _wand_shown, 0.0, TURN_TIME * 0.4)
	_turning.tween_callback(_lay_open.bind(index))
	_turning.tween_callback(_pick_wand.bind(index))
	_turning.tween_method(_raise_wand, 0.0, 1.0, 0.45)


func _swing(angle: float, low: int) -> void:
	_leaf.rotation.z = angle
	_draw_sheet(_leaf, 1.0, cos(angle), _papers[low * 2 + 1], _papers[low * 2 + 2])


func _lay_open(index: int) -> void:
	_leaf.hide()
	_draw_sheet(_left, -1.0, 1.0, _papers[index * 2])
	_draw_sheet(_right, 1.0, 1.0, _papers[index * 2 + 1])
	_mark_ribbon()


func _pick_wand(index: int) -> void:
	for i in _wands.size():
		_wands[i].visible = i == index


## The wand rises out of the page, or sinks back into it.
func _raise_wand(amount: float) -> void:
	_wand_shown = amount
	_wand_place.visible = amount > 0.0
	_wand_place.scale = Vector3.ONE * WAND_SIZE * maxf(amount, 0.01)


func _mark_ribbon() -> void:
	for i in _ribbons.size():
		_ribbons[i].position.z = -PAGE.y / 2.0 - (0.09 if i == _at else 0.04)


## While you read, nothing else hears the keys or the mouse.
func _input(event: InputEvent) -> void:
	if not reading or event is InputEventMouseMotion:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("swap"):
		close()
	elif event.is_action_pressed("right") or event.is_action_pressed("ui_right"):
		turn_to(_at + 1)
	elif event.is_action_pressed("left") or event.is_action_pressed("ui_left"):
		turn_to(_at - 1)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			turn_to(_at + 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			turn_to(_at - 1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_touch(event.position)
	get_viewport().set_input_as_handled()


## Touch a page to turn it, a ribbon to go to that wand, or anything else to stop reading.
func _touch(at: Vector2) -> void:
	var place := global_transform.affine_inverse()
	var from := place * _camera.project_ray_origin(at)
	var way := place.basis * _camera.project_ray_normal(at)
	var hit: Variant = Plane(Vector3.UP, THICK).intersects_ray(from, way)
	if hit == null:
		return close()
	var spot: Vector3 = hit
	if absf(spot.x) < PAGE.x + 0.05 and absf(spot.z) < PAGE.y / 2.0:
		return turn_to(_at + (1 if spot.x > 0.0 else -1))
	for i in _ribbons.size():
		if absf(spot.x - _ribbons[i].position.x) < 0.07 and spot.z < 0.0 and spot.z > -PAGE.y / 2.0 - 0.3:
			return turn_to(i)
	close()


# --- Paper and binding ---

## A curved sheet from the spine outwards. With a back, that shows on the underside.
func _draw_sheet(sheet: MeshInstance3D, side: float, bulge: float, front: Material, back: Material = null) -> void:
	var mesh: ImmediateMesh = sheet.mesh
	mesh.clear_surfaces()
	var base := 0.0 if back else THICK
	for face in (2 if back else 1):
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, back if face else front)
		for i in FOLDS + 1:
			var t := float(i) / FOLDS
			var y := base + 0.002 + 0.045 * bulge * sin(PI * pow(t, 0.55)) + (-0.0015 if face else 0.0015) * (1.0 if back else 0.0)
			var u := t if (side > 0.0) != (face == 1) else 1.0 - t
			for end in 2:
				mesh.surface_set_uv(Vector2(u, end))
				mesh.surface_add_vertex(Vector3(side * t * PAGE.x, y, (end - 0.5) * PAGE.y))
		mesh.surface_end()


func _bind() -> void:
	var leather := _matte(Color(0.36, 0.1, 0.12))
	var edge := _matte(Color(0.62, 0.5, 0.32), 1.0)
	var gold := _matte(Color(0.8, 0.58, 0.22))
	_box(leather, Vector3(0, 0.012, 0), Vector3(PAGE.x * 2.0 + 0.12, 0.025, PAGE.y + 0.1))
	for x: float in [-1.0, 1.0]:
		_box(edge, Vector3(x * PAGE.x / 2.0, 0.025 + (THICK - 0.03) / 2.0, 0), Vector3(PAGE.x, THICK - 0.03, PAGE.y))
		for z: float in [-1.0, 1.0]:
			_box(gold, Vector3(x * (PAGE.x + 0.02), 0.014, z * (PAGE.y / 2.0 + 0.01)), Vector3(0.12, 0.035, 0.12))
	for i in _names.size():
		var cloth := _matte(Wands.DATA[_names[i]].color.darkened(0.15))
		_ribbons.append(_box(cloth, Vector3((i - (_names.size() - 1) / 2.0) * 0.24, THICK - 0.01, 0), Vector3(0.09, 0.006, 0.2)))


func _box(material: Material, where: Vector3, size: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	part.material_override = material
	part.position = where
	part.scale = size
	add_child(part)
	return part


func _matte(color: Color, layers := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/worn.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("layers", layers)
	return m


# --- What is on the pages ---

## Prints one page and returns it as a material.
func _print(index: int, side: int) -> ShaderMaterial:
	var page := SubViewport.new()
	page.size = Vector2i(PAPER_SIZE)
	page.transparent_bg = true
	page.disable_3d = true
	page.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(page)
	var wand: String = _names[index]
	var spells := Wands.spells(wand)
	var wide := PAPER_SIZE.x
	if side == 0:
		var title := _write(page, Wands.DATA[wand].name, 2, INK, Rect2(12, 14, wide - 24, 24))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_spell(page, spells[0], 160 if wand != "" else 52)
		if wand == "":
			_spell(page, spells[1], 164)
	elif wand == "":
		_write(page, "How to cast", 2, INK, Rect2(26, 20, wide - 44, 24))
		_write(page, "Hold the left mouse button and draw the shape, then let go.\n\nAttacks and tricks wait on your wand. Aim and click to let them loose.\n\nDefences need no click. They work the moment you finish drawing.\n\nDraw with care: a neat shape is stronger, and a very neat one flares up for half as much again. When two shots meet, the neater one flies on.\n\nA click with nothing ready is a slap round the ears.\n\nYour mana comes back by itself.", 1, INK, Rect2(26, 50, wide - 48, 220))
	else:
		_spell(page, spells[1], 24)
		_spell(page, spells[2], 160)
	var number := _write(page, str(index * 2 + side + 1), 1, FADED, Rect2(0, PAPER_SIZE.y - 24, wide, 12))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var paper := ShaderMaterial.new()
	paper.shader = preload("res://shaders/old_paper.gdshader")
	paper.set_shader_parameter("print", page.get_texture())
	paper.set_shader_parameter("dots", PAPER_SIZE)
	paper.set_shader_parameter("seed", index * 2.0 + side)
	paper.set_shader_parameter("spine", 0.0 if side else 1.0)
	return paper


func _spell(page: Node, id: String, y: int) -> void:
	var spell: Dictionary = Spells.DATA[id]
	var shape := ShapeView.new()
	shape.position = Vector2(20, y + 6)
	shape.size = Vector2(50, 50)
	shape.width = 2.5
	page.add_child(shape)
	var points := PackedVector2Array()
	for p in Spells.shape_points(id):
		points.append(p * 42.0 + Vector2(3, 3))
	# Pale spells would vanish on paper, so everything is drawn in a deep shade of its colour.
	var color: Color = spell.color
	shape.show_points(points, Color.from_hsv(color.h, clampf(color.s * 1.5, 0.45, 0.95), minf(color.v, 0.55)))
	var wide := PAPER_SIZE.x - 92
	_write(page, spell.name, 2, INK, Rect2(78, y, wide, 24))
	_write(page, "%s, %d mana" % [spell.slot, spell.mana], 1, FADED, Rect2(78, y + 23, wide, 12))
	_write(page, Spells.about(id), 1, INK, Rect2(78, y + 38, wide, 88))


func _write(page: Node, text: String, big: int, color: Color, place: Rect2) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_override("font", QUILL)
	label.add_theme_font_size_override("font_size", 10 * big)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 0)
	page.add_child(label)
	label.position = place.position
	label.size = place.size
	return label
