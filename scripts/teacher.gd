class_name Teacher
extends LairPlace
## An old tortoise with a blackboard. He draws the spells you can do with what is in your hand, one after the other; you
## draw along and click, and he does not say a word. Only you see your own lesson. Whoever is new here finds chalk on
## the floor that leads to him.

const SPOT := Vector3(-2.95, 0, -7.0)  # the board
const NEAR := 4.6
const FIRST_PAY := 10
const SIZE := Vector2i(72, 50)
const DRAWN := 1.7  # how long he takes over a shape
const PAUSE := 1.0

var pupil := TortoiseLook.new()
var spell := "spark"
var step := "draw"  # then "cast" if it has to be thrown, and "good"

var _chalk := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
var _clean := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
var _board: ImageTexture
var _clock := 0.0
var _tick := 0.0
var _knock := 1.5
var _done := {}
var _wand := "none"
var _close := false
var _path := Node3D.new()
var _me: Player


func _ready() -> void:
	place = "teacher"
	position = SPOT
	super()
	var wood := paint(Color(0.36, 0.22, 0.12))
	Arena.wear(wood)
	var easel := Node3D.new()
	easel.rotation_degrees.x = 4
	add_child(easel)
	for side: float in [-1.0, 1.0]:
		part(easel, box(), wood, Vector3(0.95 * side, 1.7, -0.06), Vector3(0, 0, 3 * side), Vector3(0.1, 3.5, 0.08))
	part(easel, box(), wood, Vector3(0, 1.87, 0.06), Vector3.ZERO, Vector3(2.35, 0.07, 0.2))
	part(easel, box(), wood, Vector3(0, 2.7, 0.0), Vector3.ZERO, Vector3(2.36, 1.7, 0.06))
	for i in 3:
		part(easel, cone(0.018, 0.018, 0.12, 6), paint([Color(0.95, 0.94, 0.88), Color(0.95, 0.6, 0.6), Color(0.6, 0.8, 0.95)][i]), Vector3(0.6 + 0.14 * i, 1.93, 0.1), Vector3(0, 20 * i, 90))
	for y in SIZE.y:
		for x in SIZE.x:
			var smudge := 0.012 * sin(x * 0.31 + 2.0 * sin(y * 0.17)) + 0.01 * sin(y * 0.6 + x * 0.12)
			_clean.set_pixel(x, y, Color(0.06 + smudge, 0.1 + smudge, 0.09 + smudge))
	_chalk.copy_from(_clean)
	_board = ImageTexture.create_from_image(_chalk)
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	face.albedo_texture = _board
	var pane := QuadMesh.new()
	pane.size = Vector2(2.2, 2.2 * SIZE.y / SIZE.x)
	part(easel, pane, face, Vector3(0, 2.7, 0.035))
	pupil.position = Vector3(0.95, 0, 0.55)
	pupil.rotation.y = PI - 0.2
	add_child(pupil)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.6, 2.5, 1.5)
	lamp.light_color = Color(1.0, 0.8, 0.55)
	lamp.light_energy = 1.6
	lamp.omni_range = 4.0
	add_child(lamp)
	var solid := StaticBody3D.new()
	solid.collision_mask = 0
	add_child(solid)
	for shape: Array in [[Vector3(0, 1.7, 0), Vector3(2.1, 3.4, 0.3)], [Vector3(0.95, 0.8, 0.6), Vector3(0.9, 1.6, 0.8)]]:
		var hull := CollisionShape3D.new()
		hull.shape = BoxShape3D.new()
		hull.shape.size = shape[1]
		hull.position = shape[0]
		solid.add_child(hull)
	if game.profile.is_new():
		_mark_floor()


## A line of dashes from where you wake up to the board.
func _mark_floor() -> void:
	add_child(_path)
	_path.position = -SPOT
	var way := Curve3D.new()
	for spot: Vector3 in [Vector3(-0.95, 0, 0.7), Vector3(-2.5, 0, 0.0), Vector3(-3.35, 0, -1.8), Vector3(-3.1, 0, -3.8), Vector3(-2.95, 0, -5.0)]:
		var next := Vector3(-0.35, 0, -0.65)
		way.add_point(spot, -next, next)
	var white := paint(Color(0.92, 0.9, 0.82), 0.25)
	var long := way.get_baked_length()
	for i in int(long / 0.42):
		var at := way.sample_baked(i * 0.42)
		var on := way.sample_baked(minf(long, i * 0.42 + 0.05)) - at
		part(_path, box(), white, at + Vector3.UP * 0.02, Vector3(0, rad_to_deg(atan2(-on.x, -on.z)), 0), Vector3(0.12, 0.01, 0.24))
	for side: float in [-1.0, 1.0]:  # and the head of the arrow
		part(_path, box(), white, Vector3(-2.95 + 0.13 * side, 0.02, -5.0), Vector3(0, 40 * side, 0), Vector3(0.07, 0.01, 0.4))


func _lessons() -> Array:
	return Wands.spells(_wand)


func visit(me: Player, pressed: bool, tag: WoodenTag, key: String) -> void:
	if _me != me:
		_me = me
		me.drew.connect(_drew)
	_close = flat(me.global_position, SPOT) < NEAR and absf(me.global_position.y) < 2.0 and me.global_position.z > SPOT.z
	if not _close:
		if step != "draw":
			_begin(spell)
		if game.profile.is_new() and flat(me.global_position, SPOT) < 16.0 and me.global_position.y > -1.0:
			pupil.call_over()
		return
	if me.wand != _wand:  # another wand, other lessons
		_wand = me.wand
		_done.clear()
		_begin(_lessons()[0])
	if step == "cast" and me.loaded != spell:
		if me.loaded == "":
			_thrown(me)
		else:
			_begin(spell)
	if flat(me.global_position, SPOT) < 2.6:
		tag.hang(SPOT + Vector3(0.9, 1.75, 0.7), key)
		if pressed:
			game.sounds.play("clunk", -12.0)
			_next()


func _begin(what: String) -> void:
	spell = what
	step = "draw"
	_clock = 0.0


func _next() -> void:
	var all := _lessons()
	_begin(all[(all.find(spell) + 1) % all.size()])


func _drew(what: String) -> void:
	if not _close or not is_inside_tree() or step == "good":
		return
	if what == spell:
		if Spells.is_instant(spell):
			_good()
		else:
			step = "cast"
			_clock = 0.0
			pupil.nod()
	elif step == "draw":
		pupil.shake()
		_clock = 0.0


## The apple on his head is there for a reason.
func _thrown(me: Player) -> void:
	_good()
	var at := pupil.apple.global_position + Vector3.UP * 0.1
	var eye := me.camera.global_position
	if spell in ["leap", "blink", "whirlwind", "swap", "skate"] or not pupil.apple.visible or (-me.camera.global_basis.z).angle_to(at - eye) > 0.13:
		return
	await get_tree().create_timer(at.distance_to(me.global_position) / 24.0).timeout
	pupil.apple.hide()
	Effects.burst(game.effects, at, Color(0.95, 0.25, 0.15), 0.8)
	game.sounds.play_at("plop", at, 0.0)
	await get_tree().create_timer(5.0).timeout
	pupil.apple.show()


func _good() -> void:
	step = "good"
	_clock = 0.0
	_done[spell] = true
	pupil.clap()
	game.sounds.play("clink", -8.0)
	if _done.size() == _lessons().size() and game.profile.is_new():
		game.profile.learn()
		_path.queue_free()
		game.earn(FIRST_PAY)
		game.keeper._restock()
		game.sounds.play("win", -9.0)


func _process(delta: float) -> void:
	if _me == null or not is_instance_valid(_me) or flat(_me.global_position, SPOT) > 18.0:
		return
	_clock += delta
	if step == "good" and _clock > 1.8:
		_next()
	if not _close and game.profile.is_new() and _me.global_position.y > -1.0 and not game.hud.is_busy():
		_knock -= delta
		if _knock < 0.0:  # tap tap, on the board
			_knock = 5.0
			for i in 2:
				get_tree().create_timer(0.22 * i).timeout.connect(func() -> void: game.sounds.play_at("clunk", SPOT + Vector3.UP * 1.4, -4.0))
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.06
		_draw_board()


func _draw_board() -> void:
	_chalk.copy_from(_clean)
	var white := Color(0.92, 0.9, 0.82)
	var color: Color = Spells.DATA[spell].color.lerp(Color.WHITE, 0.35)
	var shape := Spells.shape_points(spell)
	var at := Vector2(9, 8)
	var big := 33.0
	var pressing := false
	var wag := Vector2.ZERO
	match step:
		"draw":
			var turn := fposmod(_clock, DRAWN + PAUSE + 0.4) - 0.4
			var part_ := clampf(turn / DRAWN, 0.0, 1.0)
			pressing = turn > 0.0 and turn < DRAWN
			_trace(shape, at, big, 1.0, white.darkened(0.72), 0)
			if turn > 0.0:
				var pen := _trace(shape, at, big, part_, color, 1)
				wag = (pen - at) / big - Vector2(0.5, 0.5)
				if pressing:
					_dot(pen, 2, Color.WHITE)
		"cast":
			_trace(shape, at, big, 1.0, color.lerp(Color.WHITE, 0.5 + 0.5 * sin(_clock * 5.0)), 1)
			pressing = fposmod(_clock, 1.0) < 0.3
		"good":
			_trace(shape, at, big, 1.0, color.darkened(0.45), 1)
			_line(Vector2(15, 26), Vector2(23, 35), white, 1)
			_line(Vector2(23, 35), Vector2(39, 13), white, 1)
	if step != "good":
		_mouse(Vector2(58, 25) + wag * 7.0, pressing, white)
	var all := _lessons() if _wand != "none" else []
	for i in all.size():  # one mark for each thing there is to learn
		_dot(Vector2(SIZE.x / 2.0 + (i - (all.size() - 1) / 2.0) * 6.0, 46), 1, white if _done.has(all[i]) else color if all[i] == spell else white.darkened(0.7))
	_board.update(_chalk)


## A mouse in chalk, with the button you need filled in while it is down.
func _mouse(middle: Vector2, down: bool, white: Color) -> void:
	var outline := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		outline.append(middle + Vector2(signf(sin(a)) * pow(absf(sin(a)), 0.7) * 6.0, -signf(cos(a)) * pow(absf(cos(a)), 0.7) * 9.0))
	if down:
		for y in range(-8, -1):
			for x in range(-5, 0):
				if Vector2(x / 6.0, y / 9.0).length() < 1.05:
					_dot(middle + Vector2(x, y), 0, Color(1.0, 0.75, 0.3))
	for i in 24:
		_line(outline[i], outline[i + 1], white, 0)
	_line(middle + Vector2(-6, -1), middle + Vector2(6, -1), white, 0)
	_line(middle + Vector2(0, -9), middle + Vector2(0, -1), white, 0)


## Draws the first bit of a shape and says where the chalk is then.
func _trace(shape: PackedVector2Array, at: Vector2, big: float, how_much: float, color: Color, thick: int) -> Vector2:
	var long := 0.0
	for i in range(1, shape.size()):
		long += shape[i - 1].distance_to(shape[i])
	var left := long * how_much
	var pen := at + shape[0] * big
	for i in range(1, shape.size()):
		var piece := shape[i - 1].distance_to(shape[i])
		var to := at + shape[i - 1].lerp(shape[i], clampf(left / maxf(piece, 0.0001), 0.0, 1.0)) * big
		_line(pen, to, color, thick)
		pen = to
		left -= piece
		if left <= 0.0:
			break
	return pen


func _line(from: Vector2, to: Vector2, color: Color, thick: int) -> void:
	var steps := maxi(1, ceili(from.distance_to(to)))
	for i in steps + 1:
		_dot(from.lerp(to, float(i) / steps), thick, color)


func _dot(at: Vector2, thick: int, color: Color) -> void:
	for y in thick + 1:
		for x in thick + 1:
			var spot := Vector2i(at) + Vector2i(x, y)
			if spot.x >= 0 and spot.y >= 0 and spot.x < SIZE.x and spot.y < SIZE.y:
				_chalk.set_pixelv(spot, color)
