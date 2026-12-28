class_name Hud
extends CanvasLayer
## The little that is drawn on the screen itself: the shape you draw, the shapes your wand knows, a dot to
## aim with, and a sheet of parchment behind Escape. Everything else is in the world: see mage_lights.gd,
## wooden_tag.gd and friend_slate.gd.

signal leave_pressed

const INK := Color(0.16, 0.07, 0.05)

var _under := CanvasLayer.new()  # below the pixel filter, so it gets the same big pixels as the world
var _game_ui: Control
var _waiting := Voyage.new()  # between worlds, and on the way to a friend
var _pause: ColorRect
var _leave_button: Button
var _crosshair: ShapeView
var _stroke_view: ShapeView
var _lens: ColorRect  # bends the world, but not what is drawn over it
var _bend := 0.0  # how round it is right now
var _hurt: ColorRect
var _cards := {}
var _book: VBoxContainer
var _book_wand := "none"
var _stroke_tween: Tween
var _letter: Node3D
var _screen_button: Button

@onready var game: Game = get_parent()
@onready var _picture: Picture = game.get_node("LoFi")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # the way out of a pause
	_under.layer = -1
	_picture.view.add_child(_under)
	var behind := CanvasLayer.new()
	behind.layer = -2
	_picture.view.add_child(behind)
	_lens = _full(behind, ColorRect.new())
	_lens.material = ShaderMaterial.new()
	_lens.material.shader = preload("res://shaders/lens.gdshader")
	RenderingServer.frame_pre_draw.connect(_fit_lens)
	_build_game_ui()
	_build_pause()
	var between := CanvasLayer.new()  # below the lens, so it is on the same tape as the rest
	between.layer = -3
	_picture.view.add_child(between)
	_waiting.game = game
	_full(between, _waiting)


func _process(_delta: float) -> void:
	_under.visible = not _waiting.visible
	var me := game.local_player()
	if me == null:
		return
	if me.wand != _book_wand:
		_fill_book(me.wand)
	for id: String in _cards:
		_cards[id].modulate.a = 1.0 if me.mana >= Spells.DATA[id].mana else 0.3
		_light_card(id, id == me.loaded, Spells.is_critical(me.loaded_accuracy))
	# The crosshair glows in the colour of the spell that is ready to fire.
	_crosshair.modulate = Spells.DATA[me.loaded].color.lightened(0.2) if me.loaded != "" else Color.WHITE
	_crosshair.scale = Vector2.ONE * (1.7 if me.loaded != "" else 1.0)
	if me.tome_ready():
		_crosshair.modulate = Items.DATA.tome.color
		_crosshair.scale = Vector2.ONE * 2.2


## The whole picture is on worn tape, but only your own eyes are behind the round lens: books and slates are read flat.
func _fit_lens() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	_picture.look(camera)
	var me := game.local_player()
	var round_ := 0.0
	if camera != null and me != null and camera == me.camera:
		round_ = game.sounds.lens()
		camera.fov = lerpf(70.0, 120.0, round_)
		(camera.get_parent() as SpringArm3D).spring_length = 3.6 + 0.67 * round_
	_bend = move_toward(_bend, round_, get_process_delta_time() * 2.5)
	var noise: float = game.sounds.noise()
	_lens.visible = camera != null and (_bend > 0.0 or noise > 0.0)
	if _lens.visible:
		_lens.material.set_shader_parameter("noise", noise)
		var size := get_viewport().get_visible_rect().size
		_lens.material.set_shader_parameter("angle", atan(tan(deg_to_rad(camera.fov / 2.0)) * size.length() / size.y) * minf(1.0, _bend / 0.6))


## On the way to a friend there is no mage to listen to the keys.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		game.sounds.turn_screen()
	if get_tree().paused and (event.is_action_pressed("ui_cancel") or event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()  # nobody else hears this now
		game.set_mouse_captured(true)
		return
	if _waiting.calling() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		leave_pressed.emit()


## The shape of the spell that is ready to fire glows and pulses, faster if it is a critical.
func _light_card(id: String, on: bool, critical: bool) -> void:
	var icon: ShapeView = _cards[id].get_child(0)
	icon.set_glow(0.7 + 0.3 * sin(Time.get_ticks_msec() / (70.0 if critical else 160.0)) if on else 0.0)


## Shows only the spells of the wand you hold.
func _fill_book(wand: String) -> void:
	_book_wand = wand
	_cards.clear()
	for child in _book.get_children():
		child.queue_free()
	for id: String in Wands.spells(wand):
		_book.add_child(_spell_card(id))


# --- Screens ---

## You are busy with something, so keys and portals should do nothing.
func is_busy() -> bool:
	return game.keeper.is_reading() or game.talk.writing or _pause.visible or _waiting.visible


## Nothing in the way while you read.
func set_reading(on: bool) -> void:
	_game_ui.visible = not on


func show_waiting() -> void:
	_game_ui.hide()
	_pause.hide()
	_waiting.call_friend()


## Another world is being built: three seconds of light, until you are there.
func set_off() -> void:
	_waiting.set_off()


## How long that still takes. You cannot do anything until then.
func on_the_way() -> float:
	return _waiting.left()


func show_game() -> void:
	_waiting.arrive()
	_game_ui.show()
	_leave_button.text = "Go home" if not game.in_lair or game.visiting() else "Stop playing"


func set_paused(paused: bool) -> void:
	if game.is_node_ready():
		_leave_button.text = "Go home" if not game.in_lair or game.visiting() else "Stop playing"
	_pause.visible = paused
	_name_screen()


func _name_screen() -> void:
	_screen_button.text = "In a window" if game.sounds and game.sounds.is_full() else "Full screen"


## News arrives as a letter that drops in front of you.
func show_letter(text: String) -> void:
	if is_instance_valid(_letter):
		_letter.queue_free()
	_letter = null
	if text == "" or game.local_player() == null:
		return
	_letter = Node3D.new()
	game.local_player().camera.add_child(_letter)
	var words := WoodenTag.chalk(0.0105)
	words.text = text
	words.width = 86
	words.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.modulate = INK
	words.position.z = 0.01
	words.no_depth_test = true
	words.render_priority = 3
	_letter.add_child(words)
	for part: Array in [[Vector3(1.06, 0.46, 1), Color(0.32, 0.18, 0.09), 1], [Vector3(1.02, 0.42, 1), Color(0.76, 0.62, 0.4), 2]]:
		var sheet := MeshInstance3D.new()
		sheet.mesh = QuadMesh.new()
		sheet.scale = part[0]
		var paper := StandardMaterial3D.new()
		paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paper.albedo_color = part[1]
		paper.no_depth_test = true
		paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paper.render_priority = part[2]
		sheet.material_override = paper
		_letter.add_child(sheet)
	_letter.position = Vector3(0, 1.2, -1.0)
	_letter.rotation_degrees.z = 14.0
	var fall := _letter.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fall.tween_interval(on_the_way() + 0.01)
	fall.tween_property(_letter, "position:y", 0.3, 0.6)
	fall.parallel().tween_property(_letter, "rotation_degrees:z", -2.0, 0.6)
	fall.tween_property(_letter, "position:y", 1.2, 0.5).set_delay(3.5).set_ease(Tween.EASE_IN)
	fall.tween_callback(_letter.queue_free)


# --- Feedback ---

func show_stroke(stroke: PackedVector2Array) -> void:
	if _stroke_tween:
		_stroke_tween.kill()
	_stroke_view.show_points(_centred(stroke), Color(0.85, 0.8, 1.0))


func show_result(stroke: PackedVector2Array, result: Dictionary) -> void:
	if result.spell == "":
		_stroke_view.show_points(_centred(stroke), Color(0.55, 0.55, 0.6))
		game.sounds.play("fizzle", -4.0)
	else:
		var spell: Dictionary = Spells.DATA[result.spell]
		_stroke_view.show_points(_centred(stroke), spell.color)
		if Spells.is_critical(result.accuracy):
			game.sounds.play("critical", -5.0)
	_stroke_tween = create_tween()
	_stroke_tween.tween_property(_stroke_view, "modulate:a", 0.0, 0.5)


func _centred(stroke: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in stroke:
		out.append(p + _stroke_view.size / 2.0)
	return out


func hurt() -> void:
	_hurt.color.a = 0.3
	create_tween().tween_property(_hurt, "color:a", 0.0, 0.4)


# --- Building ---

func _full(parent: Node, control: Control) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control


func _build_game_ui() -> void:
	_game_ui = _full(_under, Control.new())
	_hurt = _full(_game_ui, ColorRect.new())
	_hurt.color = Color(1, 0, 0, 0)
	_stroke_view = _full(_game_ui, ShapeView.new())
	_stroke_view.width = 6.0

	_crosshair = ShapeView.new()
	_crosshair.width = 5.0
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_ui.add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.show_points(PackedVector2Array([Vector2(-3.5, 0), Vector2(3.5, 0)]), Color.WHITE)

	_book = VBoxContainer.new()
	_book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_book.add_theme_constant_override("separation", 14)
	_game_ui.add_child(_book)
	_book.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_book.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_book.grow_vertical = Control.GROW_DIRECTION_BOTH
	_book.offset_right = -28


func _spell_card(id: String) -> Control:
	var spell: Dictionary = Spells.DATA[id]
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := ShapeView.new()
	icon.custom_minimum_size = Vector2(62, 62)
	icon.width = 4.5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pts := PackedVector2Array()
	for p in Spells.shape_points(id):
		pts.append(p * 46.0 + Vector2(8, 8))
	# Keep dark spells readable against the night.
	icon.show_points(pts, spell.color.lightened(clampf(0.75 - spell.color.get_luminance(), 0.0, 0.5)))
	row.add_child(icon)
	_cards[id] = row
	return row


## The one thing that is not in the world: you need a way out of it.
func _build_pause() -> void:
	_pause = ColorRect.new()
	add_child(_pause)
	_pause.size = Vector2(440, 664)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_pause.material = ShaderMaterial.new()
	_pause.material.shader = preload("res://shaders/parchment.gdshader")
	_pause.material.set_shader_parameter("size", _pause.size)
	var box := VBoxContainer.new()
	_pause.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 52)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_button("Carry on", func() -> void: game.set_mouse_captured(true)))
	_leave_button = _button("", func() -> void:
		if game.visiting() and game.in_lair:
			game.part()
		elif game.in_lair:
			get_tree().quit()
		else:
			leave_pressed.emit())
	_screen_button = _button("", func() -> void:
		game.sounds.turn_screen()
		_name_screen.call_deferred())
	box.add_child(_screen_button)
	box.add_child(_leave_button)
	var sounds: Sounds = game.get_node("Sounds")  # game is not ready yet
	for bus: String in ["Music", "Effects"]:
		box.add_child(_slider(bus, sounds.volume(bus), func(v: float) -> void: sounds.set_volume(bus, v)))
	box.add_child(_slider("Mouse", sounds.mouse(), sounds.set_mouse))
	box.add_child(_slider("Lens", sounds.lens(), sounds.set_lens))
	box.add_child(_slider("Noise", sounds.noise(), sounds.set_noise))
	var help := Label.new()
	help.text = "\n%s  walk    Space  jump\nHold and draw, click to cast\nClick with nothing ready  slap\nRight click  use what you found\n%s  other wand    %s  use\n%s  write in the air    %s  wake a dummy" % [_move_keys(), key_name(KEY_Q), key_name(KEY_E), key_name(KEY_T), key_name(KEY_F)]
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 20)
	help.add_theme_color_override("font_color", Color(INK, 0.8))
	box.add_child(help)
	_pause.hide()


func _slider(text: String, value: float, change: Callable) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(120, 38)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", INK)
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	var line := StyleBoxFlat.new()
	line.bg_color = INK
	line.content_margin_top = 4
	slider.add_theme_stylebox_override("slider", line)
	for part: String in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(part, StyleBoxEmpty.new())
	var bead := Image.create(12, 24, false, Image.FORMAT_RGBA8)
	bead.fill(Color(0.5, 0.12, 0.08))
	for part: String in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(part, ImageTexture.create_from_image(bead))
	slider.value_changed.connect(change)
	row.add_child(slider)
	return row


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.custom_minimum_size.y = 50
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color(0.65, 0.12, 0.06))
	b.add_theme_color_override("font_pressed_color", Color(0.65, 0.12, 0.06))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


## The four movement keys as printed on this keyboard (WASD, ZQSD...).
func _move_keys() -> String:
	return key_name(KEY_W) + key_name(KEY_A) + key_name(KEY_S) + key_name(KEY_D)


func key_name(key: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))
