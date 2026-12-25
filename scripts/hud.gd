class_name Hud
extends CanvasLayer
## Bars, wand slots, spellbook, the online duel panel and the drawing overlay. Built in code to keep it in one place.

signal host_pressed
signal join_pressed(address: String)
signal stop_hosting_pressed
signal arena_pressed
signal leave_pressed

var _online: Control
var _host_button: Button
var _stop_button: Button
var _hosting: Label
var _coins: Label
var _gain: Label
var _gain_tween: Tween
var _slots: Array[Label] = []
var _leave_button: Button
var _arena_button: Button
var _waiting: Control
var _waiting_label: Label
var _game_ui: Control
var _pause: Control
var _banner: Label
var _score: Label
var _crosshair: Label
var _stroke_view: ShapeView
var _hurt: ColorRect
var _bars := {}
var _cards := {}
var _book: VBoxContainer
var _book_wand := "none"
var _prompt: Label
var _banner_tween: Tween
var _stroke_tween: Tween

@onready var game: Game = get_parent()


func _ready() -> void:
	_build_game_ui()
	_build_online()
	_waiting.hide()
	_online.hide()


func _process(_delta: float) -> void:
	var me := game.local_player()
	if me == null:
		return
	var enemy := game.opponent_of(me.peer_id)
	_bars.health.value = me.health
	_bars.mana.value = me.mana
	_coins.text = str(game.profile.coins)
	for i in 2:
		var held := me.slots[i]
		_slots[i].visible = me.slots != ["", ""]
		_slots[i].text = Wands.DATA[held].name.trim_suffix(" Wand") if held != "" else ""
		_slots[i].modulate = Wands.DATA[held].color.lightened(0.3) if i == me.slot else Color(0.6, 0.6, 0.68, 0.75)
		_slots[i].get_theme_stylebox("normal").border_color.a = 1.0 if i == me.slot else 0.0
	_bars.enemy.visible = enemy != null and (not game.training or enemy.health < 100.0)
	_score.visible = enemy != null and not game.training
	if enemy:
		_bars.enemy.value = enemy.health
		_score.text = "%d  :  %d" % [game.scores.get(me.peer_id, 0), game.scores.get(enemy.peer_id, 0)]
	if me.wand != _book_wand:
		_fill_book(me.wand)
	_prompt.text = _wand_prompt(me)
	for id: String in _cards:
		_cards[id].modulate.a = 1.0 if me.mana >= Spells.DATA[id].mana else 0.35
	# The crosshair glows in the colour of the spell that is ready to fire.
	_crosshair.modulate = Spells.DATA[me.loaded].color.lightened(0.2) if me.loaded != "" else Color.WHITE
	_crosshair.scale = Vector2.ONE * (1.6 if me.loaded != "" else 1.0)


func _wand_prompt(me: Player) -> String:
	if not game.round_active:
		return ""
	if game.in_lair and game.keeper.prompt != "":
		return game.keeper.prompt
	var stand := game.stand_near(me.global_position, Player.SWAP_RANGE)
	if stand >= 0:
		var there := game.stands[stand].wand
		if there != me.wand:
			return "%s  %s" % [key_name(KEY_E), Wands.DATA[there].name]
	return ""


## Shows only the spells of the wand you hold.
func _fill_book(wand: String) -> void:
	_book_wand = wand
	_cards.clear()
	for child in _book.get_children():
		child.queue_free()
	for id: String in Wands.spells(wand):
		_book.add_child(_spell_card(id))


# --- Screens ---

func show_online(hosting: bool) -> void:
	_host_button.visible = not hosting
	_arena_button.visible = not hosting
	_stop_button.visible = hosting
	_online.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_online() -> void:
	_online.hide()


## A panel is open, so keys and portals should do nothing.
func is_busy() -> bool:
	return _online.visible or _pause.visible or _waiting.visible


## Shown at the top while you wait for a friend; "" hides it.
func show_hosting(text: String) -> void:
	_hosting.text = text


func show_waiting(text: String) -> void:
	_online.hide()
	_game_ui.hide()
	_waiting.show()
	_waiting_label.text = text


func show_game() -> void:
	_online.hide()
	_waiting.hide()
	_game_ui.show()
	_leave_button.text = "Quit" if game.in_lair else "Back to the lair"


func set_paused(paused: bool) -> void:
	_pause.visible = paused


func set_arena_name(arena_name: String) -> void:
	_arena_button.text = "Arena: %s" % arena_name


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


func banner(text: String, color: Color, duration := 0.0) -> void:
	if _banner_tween:
		_banner_tween.kill()
	_banner.text = text
	_banner.modulate = color
	if duration > 0.0:
		_banner_tween = create_tween()
		_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.3).set_delay(duration)


func show_no_mana() -> void:
	game.sounds.play("fizzle", -8.0)
	_bars.mana.modulate = Color(3.0, 0.8, 0.8)
	create_tween().tween_property(_bars.mana, "modulate", Color.WHITE, 0.5)


func show_gain(coins: int) -> void:
	if _gain_tween:
		_gain_tween.kill()
	_gain.text = "+%d" % coins
	_gain.modulate = Color(1.0, 0.85, 0.35)
	_gain_tween = create_tween()
	_gain_tween.tween_property(_gain, "modulate:a", 0.0, 0.5).set_delay(1.8)


func hurt() -> void:
	_hurt.color.a = 0.3
	create_tween().tween_property(_hurt, "color:a", 0.0, 0.4)


func damage_number(player: Player, amount: float, critical: bool) -> void:
	var label := Label3D.new()
	label.text = str(roundi(amount))
	label.font_size = 96
	label.outline_size = 24
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1, 0.85, 0.3) if amount >= 0.5 else Color(0.5, 0.75, 1.0)
	if critical and amount >= 0.5:
		label.text += "!"
		label.font_size = 144
		label.modulate = Color(1.0, 0.45, 0.15)
	game.effects.add_child(label)
	label.global_position = player.global_position + Vector3.UP * 2.5
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 1.2, 0.8)
	tween.tween_callback(label.queue_free)


# --- Building ---

func _label(parent: Node, size: int, preset: Control.LayoutPreset, offset := Vector2.ZERO) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	l.set_anchors_and_offsets_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BOTH
	l.position += offset
	return l


func _bar(parent: Node, color: Color, preset: Control.LayoutPreset, rect: Rect2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["fill", color], ["background", Color(0, 0, 0, 0.55)]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(5)
		b.add_theme_stylebox_override(part[0], style)
	parent.add_child(b)
	b.set_anchors_preset(preset)
	b.offset_left = rect.position.x
	b.offset_top = rect.position.y
	b.offset_right = rect.end.x
	b.offset_bottom = rect.end.y
	return b


func _full(parent: Node, control: Control) -> Control:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(control)
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return control


func _build_game_ui() -> void:
	_game_ui = _full(self, Control.new())
	_hurt = _full(_game_ui, ColorRect.new())
	_hurt.color = Color(1, 0, 0, 0)
	_stroke_view = _full(_game_ui, ShapeView.new())

	_bars.enemy = _bar(_game_ui, Color(0.9, 0.25, 0.25), Control.PRESET_CENTER_TOP, Rect2(-220, 24, 440, 18))
	_score = _label(_game_ui, 28, Control.PRESET_CENTER_TOP, Vector2(0, 48))
	_bars.health = _bar(_game_ui, Color(0.3, 0.85, 0.4), Control.PRESET_BOTTOM_LEFT, Rect2(24, -70, 300, 20))
	_bars.mana = _bar(_game_ui, Color(0.3, 0.5, 1.0), Control.PRESET_BOTTOM_LEFT, Rect2(24, -42, 300, 16))

	_crosshair = _label(_game_ui, 26, Control.PRESET_CENTER)
	_crosshair.text = "+"
	_crosshair.resized.connect(func() -> void: _crosshair.pivot_offset = _crosshair.size / 2.0)
	_banner = _label(_game_ui, 56, Control.PRESET_CENTER, Vector2(0, -150))

	var book := VBoxContainer.new()
	book.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_ui.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	book.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	book.grow_vertical = Control.GROW_DIRECTION_BOTH
	book.offset_right = -20
	_book = book
	_prompt = _label(_game_ui, 20, Control.PRESET_CENTER_BOTTOM, Vector2(0, -34))
	_hosting = _label(_game_ui, 20, Control.PRESET_CENTER_TOP, Vector2(0, 92))
	_hosting.modulate = Color(1.0, 0.8, 0.5)

	var purse := Panel.new()
	var gold := StyleBoxFlat.new()
	gold.bg_color = Color(1.0, 0.76, 0.2)
	gold.border_color = Color(0.75, 0.45, 0.1)
	gold.set_border_width_all(3)
	gold.set_corner_radius_all(11)
	purse.add_theme_stylebox_override("panel", gold)
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.position = Vector2(24, 26)
	purse.size = Vector2(22, 22)
	_game_ui.add_child(purse)
	_coins = _label(_game_ui, 24, Control.PRESET_TOP_LEFT, Vector2(54, 20))
	_coins.grow_horizontal = Control.GROW_DIRECTION_END
	_coins.modulate = Color(1.0, 0.82, 0.35)
	_gain = _label(_game_ui, 24, Control.PRESET_TOP_LEFT, Vector2(54, 52))
	_gain.grow_horizontal = Control.GROW_DIRECTION_END

	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_game_ui.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -20
	row.offset_bottom = -20
	for i in 2:
		var held := Label.new()
		held.custom_minimum_size = Vector2(190, 34)
		held.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		held.add_theme_font_size_override("font_size", 17)
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.04, 0.03, 0.08, 0.65)
		box.set_corner_radius_all(6)
		box.set_border_width_all(2)
		box.border_color = Color.WHITE
		box.content_margin_left = 12
		held.add_theme_stylebox_override("normal", box)
		row.add_child(held)
		_slots.append(held)

	_pause = VBoxContainer.new()
	_game_ui.add_child(_pause)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var resume := _button("Resume", func() -> void: game.set_mouse_captured(true))
	_pause.add_child(resume)
	_leave_button = _button("", func() -> void:
		if game.in_lair:
			get_tree().quit()
		else:
			leave_pressed.emit())
	_pause.add_child(_leave_button)
	_pause.add_child(_volume_slider("Music"))
	_pause.add_child(_volume_slider("Effects"))
	var help := Label.new()
	help.text = "%s move   Space jump   Mouse aim\nHold left mouse and draw a spell, click to fire. Defences cast at once\n%s switch wands   %s use   %s dummy fights back" % [_move_keys(), key_name(KEY_Q), key_name(KEY_E), key_name(KEY_T)]
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_constant_override("outline_size", 6)
	help.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_pause.add_child(help)
	_pause.hide()


func _volume_slider(bus: String) -> Control:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = bus
	label.custom_minimum_size = Vector2(90, 40)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = game.get_node("Sounds").volume(bus)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(v: float) -> void: game.sounds.set_volume(bus, v))
	row.add_child(slider)
	return row


func _spell_card(id: String) -> Control:
	var spell: Dictionary = Spells.DATA[id]
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	var icon := ShapeView.new()
	icon.custom_minimum_size = Vector2(44, 48)
	icon.width = 2.5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pts := PackedVector2Array()
	for p in Spells.shape_points(id):
		pts.append(p * 34.0 + Vector2(5, 7))
	# Keep dark spells readable against the night.
	icon.show_points(pts, spell.color.lightened(clampf(0.75 - spell.color.get_luminance(), 0.0, 0.5)))
	row.add_child(icon)
	var text := Label.new()
	text.text = spell.name
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 14)
	text.add_theme_constant_override("outline_size", 5)
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	text.custom_minimum_size.x = 130
	row.add_child(text)
	_cards[id] = row
	return row


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	return b


func _centre_box() -> Array:
	var root := _full(self, ColorRect.new()) as ColorRect
	root.color = Color(0.03, 0.02, 0.08, 0.6)
	var centre := _full(root, CenterContainer.new())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	centre.add_child(box)
	return [root, box]


func _build_online() -> void:
	var parts := _centre_box()
	_online = parts[0]
	_online.mouse_filter = Control.MOUSE_FILTER_STOP
	var box: VBoxContainer = parts[1]
	_host_button = _button("Host", host_pressed.emit)
	box.add_child(_host_button)
	_arena_button = _button("", arena_pressed.emit)
	box.add_child(_arena_button)
	set_arena_name(Game.ARENAS[0].name)
	_stop_button = _button("Stop waiting", func() -> void:
		stop_hosting_pressed.emit()
		game.set_mouse_captured(true))
	box.add_child(_stop_button)
	var address := LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "Friend's IP address"
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.custom_minimum_size.y = 42
	box.add_child(_button("Join", func() -> void: join_pressed.emit(address.text)))
	box.add_child(address)
	box.add_child(_button("Back", func() -> void: game.set_mouse_captured(true)))

	parts = _centre_box()
	_waiting = parts[0]
	_waiting_label = Label.new()
	_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_waiting_label.add_theme_font_size_override("font_size", 24)
	parts[1].add_child(_waiting_label)
	parts[1].add_child(_button("Cancel", leave_pressed.emit))


## The four movement keys as printed on this keyboard (WASD, ZQSD...).
func _move_keys() -> String:
	return key_name(KEY_W) + key_name(KEY_A) + key_name(KEY_S) + key_name(KEY_D)


func key_name(key: Key) -> String:
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))
