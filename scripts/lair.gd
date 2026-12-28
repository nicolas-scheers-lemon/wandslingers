@tool
class_name Lair
extends LairGrounds
## The wizard's lair, where the game starts: a hall with portals, a wand shop and your wand rack,
## and stairs down to a basement with training dummies. What happens there is in lair_keeper.gd.

const CELLAR := -6.2  # height of the basement floor
const HALF := Vector2(10, 8)  # half the size of both rooms
const CEILING := 5.6
const STAIRS := Rect2(7.0, -1.9, 3.0, 8.3)  # the hole in the floor: x, z, width, length
const CAULDRON := Vector3(0, 0, -1.8)
## The tailor's room, through the doorway in the back wall of the hall.
const ROOM := Rect2(-3.0, 8.4, 16.0, 10.0)
const ROOM_CEILING := 4.4
const DOOR := Vector2(4.0, 6.0)  # from and to, along x
const DOOR_TOP := 2.8
const MIRROR := Vector3(8.6, 0, 9.6)  # where you stand to look in it
## The reading room, through the other doorway.
const READING := Rect2(-12.4, 8.4, 9.0, 8.0)
const READING_DOOR := Vector2(-8.4, -6.6)
const DESK := Vector3(-7.9, 0, 13.6)
## The altar for friends: a bowl whose fire calls them, a rune stone for addresses, and a circle to arrive on.
const ALTAR := Vector3(6.0, 0, -14.8)
const BOWL := ALTAR + Vector3(1.8, 0, -0.2)
const SLATE := ALTAR + Vector3(0, 1.62, -1.4)
const DOORSTEP := ALTAR + Vector3(0, 0, 0.3)
## The cave it stands in, through a hole in the far wall of the hall.
const CAVE := Vector3(6.0, 0, -13.8)  # its middle
const CAVE_SIZE := 4.7
const HOLE := Vector2(5.0, 7.0)  # from and to, along x
const HOLE_TOP := 2.9
const ALTAR_COLOR := Color(0.25, 0.95, 0.85)
## Beside the duel portal: E on this stone changes where it leads.
const WORLD_STONE := Vector3(2.6, 0, -6.3)
const MANTEL := Vector3(-3.5, 2.02, 7.14)  # the middle of the shelf over the fire
const RUN := 8.1  # length of the ramp along the ground

## Where to stand and what it opens. The emblem on top is in _emblem.
const PORTALS: Array[Dictionary] = [
	{"where": Vector3(0, 0, -7.4), "turn": 0.0, "to": "duel"},
	{"where": Vector3(2.4, CELLAR, 7.4), "turn": 180.0, "to": "training"},  # in sight of the stairs
]
## The colour of the duel portal for each arena.
const WORLDS: Array[Color] = [Color(0.55, 0.4, 1.0), Color(0.3, 1.0, 0.55), Color(1.0, 0.36, 0.22), Color(0.7, 0.9, 1.0), Color(1.0, 0.78, 0.12), Color(1.0, 0.22, 0.5)]
const TRAINING_COLOR := Color(0.3, 0.8, 1.0)
## Runes, as strokes between points on a small grid.
const RUNES := [
	[Vector4(0, -2, 0, 2), Vector4(0, 2, 1, 1), Vector4(0, 0.6, 1, -0.4)],
	[Vector4(-1, -2, -1, 2), Vector4(1, -2, 1, 2), Vector4(-1, 0.8, 1, -0.8)],
	[Vector4(0, -2, 0, 2), Vector4(0, 0, 1, 2), Vector4(0, 0, -1, 2)],
	[Vector4(-1, -2, 1, 0), Vector4(1, 0, -1, 2), Vector4(1, -2, 1, 2)],
	[Vector4(0, -2, 1, 0), Vector4(1, 0, 0, 2), Vector4(0, 2, -1, 0), Vector4(-1, 0, 0, -2)],
	[Vector4(-1, -2, -1, 2), Vector4(-1, 2, 1, 0.6), Vector4(1, 0.6, -1, -0.4), Vector4(-1, -0.4, 1, -2)],
	[Vector4(0, -2, 0, 2), Vector4(-1, 0.7, 1, -0.7)],
]

var dummies: Array[Vector3] = [Vector3(-5, CELLAR, -5.5), Vector3(0, CELLAR, -5.5), Vector3(5, CELLAR, -5.5)]
var shop: Array[WandStand] = []
var rack: Array[WandStand] = []
var wardrobe: Array[OutfitStand] = []
var mirror := SubViewport.new()  # what the mirror sees; the keeper turns it on when you are there
var slates: Array[Label3D] = []  # where the shops chalk up your coins
var worlds: Array[Node3D] = []  # the duel portal and its stone, once for each arena
var rose: RoseWindow  # it knows where the portal leads as well
var trophies := {}  # arena -> its place over the fire
var altar_fire := Node3D.new()
var _snuffed: Array[Light3D] = []  # lamps you cannot see from where you are
var _below := true  # whether the cellar is lit
var altar_runes: StandardMaterial3D
var altar_wheel := Node3D.new()  # the ring of runes on the floor
var brew: Array  # the cauldron's liquid and light
var pots: Array[Vector3] = [
	Vector3(9.3, 0, 7.4), Vector3(8.4, 0, 7.5), Vector3(-9.3, 0, -7.3), Vector3(-8.4, 0, -7.5), Vector3(-9.4, 0, 6.8),
	Vector3(4.2, 0, -7.5), Vector3(2.9, 0, 7.4), Vector3(6.5, 0, 7.5), Vector3(-5.6, 0, 7.4),
	Vector3(9.3, CELLAR, -7.4), Vector3(8.4, CELLAR, -7.5), Vector3(-7.4, CELLAR, -7.4), Vector3(-2.5, CELLAR, -7.5),
	Vector3(2.5, CELLAR, -7.5), Vector3(-4.0, CELLAR, 7.4), Vector3(-3.1, CELLAR, 7.5), Vector3(5.6, CELLAR, 7.5),
	Vector3(12.4, 0, 9.0), Vector3(11.6, 0, 8.9), Vector3(-2.4, 0, 9.0)]

var _brick: ShaderMaterial
var _flags: ShaderMaterial
var _boards: ShaderMaterial
var _staff: Array[MageModel] = []
var _strays: Array[Node3D] = []  # books floating about


func _init() -> void:
	item_pairs = []
	prize = ""
	radius = 76.0
	# The house, the way to the garden, the garden, the cave and its hole, the forest, and the roof
	rooms = [AABB(Vector3(-13.0, CELLAR - 2.0, -8.4), Vector3(26.4, 5.2 - CELLAR + 2.0, 27.2)), AABB(Vector3(GATE.x, -1, -9.4), Vector3(GATE.y - GATE.x, 3.8, 1.4)),
		AABB(Vector3(-20.5, -1, -26.6), Vector3(19.6, 200, 17.8)), AABB(Vector3(-1.0, -1, -27.2), Vector3(BEHIND + 0.6, 200, 18.7)), AABB(Vector3(HOLE.x - 0.3, -1, -9.8), Vector3(HOLE.y - HOLE.x + 0.6, 4, 1.8)),
		AABB(Vector3(-20.5, -1, -29.0), Vector3(19.6, 200, 2.8)), AABB(Vector3(WOODS.position.x + 0.8, -1, WOODS.position.y + 0.8), Vector3(WOODS.size.x - 1.6, 200, WOODS.size.y - 1.6)),
		AABB(Vector3(-11.0, 5.0, -9.3), Vector3(22.0, 200, 18.6)),
		# The tower and the air round it, the tavern and the way to it, the cliffs and the jetty
		AABB(Vector3(-23.0, -1, -10.6), Vector3(12.5, 200, 15.0)), AABB(CLEARING_FLOOR.position, CLEARING_FLOOR.size), AABB(Vector3(-36.5, -1, -60.2), Vector3(3.0, 200, 3.4)),
		AABB(Vector3(-1.6, -1, -68.0), Vector3(3.2, 200, 4.0)), DOWNS, AABB(Vector3(JETTY.x - 1.05, -2, JETTY.z + 0.1), Vector3(2.1, 200, 22.0)),
		AABB(SKERRY - Vector3(16, 6, 16), Vector3(32, 200, 32))]
	walkable = AABB(Vector3(-23, CELLAR - 0.5, -8.4), Vector3(46, 5.5 - CELLAR, 31.4))  # the dummies stay in
	floor_y = CELLAR
	spawns = [Vector3(0, 0, 2.6)]
	test_stands = []
	for i in 7:
		test_stands.append(Vector3(-8.0 + i * 2.0, CELLAR, 2.0))


## You can walk on, out of the rooms. Then the sea brings you back, or the biggest owl; see seaside.gd and observatory.gd.
func keep(where: Vector3) -> Vector3:
	return Vector3(clampf(where.x, -94.0, 94.0), where.y, clampf(where.z, -200.0, 95.0))


## Where nobody has any business. A step too far is not far enough.
func strayed(where: Vector3) -> bool:
	if where.y > -0.5 and where.y < 5.2 and rooms[0].has_point(where):  # beside the house, not in it
		var flat := Vector2(where.x, where.z)
		return not [Rect2(-HALF, HALF * 2.0), ROOM, READING].any(func(room: Rect2) -> bool: return room.grow(1.2).has_point(flat))
	return confine(where).distance_to(where) > 2.0


func _process(delta: float) -> void:
	_save_oil()
	_breathe(delta)
	if altar_fire.visible:
		altar_wheel.rotate_y(delta * 0.35)
	for mage in _staff:
		mage.animate(delta, Vector3.ZERO, false, false)
	for i in _strays.size():
		_strays[i].rotate_y(delta * (0.25 if i % 2 else -0.3))
		_strays[i].position.y += cos(Time.get_ticks_msec() / 900.0 + i * 2.0) * delta * 0.09


## Nobody sees the cellar from upstairs, unless they stand at the top of the ramp. So its lamps are out until then.
func _save_oil() -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var at := to_local(eye.global_position)
	var below := at.y < 0.3 or STAIRS.grow(3.5).has_point(Vector2(at.x, at.z))
	if below == _below:
		return
	_below = below
	for lamp in _snuffed:
		if is_instance_valid(lamp):
			lamp.show()
	_snuffed.clear()
	if not below:
		for lamp: Light3D in find_children("*", "Light3D", true, false):
			if lamp.visible and to_local(lamp.global_position).y < -0.5:
				lamp.hide()
				_snuffed.append(lamp)


func _build(root: Node3D) -> void:
	_brick = _blocks(Color(0.36, 0.31, 0.42), Color(0.13, 0.1, 0.17), Vector2(0.95, 0.42))
	_flags = _blocks(Color(0.34, 0.33, 0.4), Color(0.12, 0.11, 0.16), Vector2(1.1, 1.1))
	_boards = _blocks(Color(0.42, 0.27, 0.19), Color(0.14, 0.08, 0.07), Vector2(3.2, 0.42))
	_rooms(root)
	_stairs(root)
	_ways_out(root)
	_shop(root)
	_rack(root)
	_over_the_stairs(root)
	_cave(root)
	_altar(root)
	_furniture(root)
	brew = _cauldron(root, CAULDRON)
	_basement(root)
	_tailor(root)
	_reading_room(root)
	_grounds(root, _brick)


func _rooms(root: Node3D) -> void:
	# Outer walls run from the basement to the roof.
	var middle := (CEILING + CELLAR) / 2.0
	var tall := CEILING - CELLAR + 0.8
	for side: float in [1.0, -1.0]:
		_solid_box(root, Vector3(0.4, tall, HALF.y * 2.0 + 0.8), _brick, Vector3((HALF.x + 0.2) * side, middle, 0))
	# The back wall, in pieces round the two doorways.
	var bottom := middle - tall / 2.0
	var top := middle + tall / 2.0
	var pieces := [[-HALF.x, READING_DOOR.x, bottom, top], [READING_DOOR.y, DOOR.x, bottom, top], [DOOR.y, HALF.x, bottom, top]]
	for door: Vector2 in [READING_DOOR, DOOR]:
		pieces.append([door.x, door.y, bottom, -0.3])
		pieces.append([door.x, door.y, DOOR_TOP, top])
	for piece: Array in pieces:
		_solid_box(root, Vector3(piece[1] - piece[0], piece[3] - piece[2], 0.4), _brick, Vector3((piece[0] + piece[1]) / 2.0, (piece[2] + piece[3]) / 2.0, HALF.y + 0.2))
	# The far wall, round the garden door and the hole to the cave.
	for piece: Array in [[-HALF.x, GATE.x, bottom, top], [GATE.y, HOLE.x, bottom, top], [HOLE.y, HALF.x, bottom, top],
			[GATE.x, GATE.y, bottom, -0.3], [GATE.x, GATE.y, GATE_TOP, top], [HOLE.x, HOLE.y, bottom, -0.3], [HOLE.x, HOLE.y, HOLE_TOP, top]]:
		_solid_box(root, Vector3(piece[1] - piece[0], piece[3] - piece[2], 0.4), _brick, Vector3((piece[0] + piece[1]) / 2.0, (piece[2] + piece[3]) / 2.0, -HALF.y - 0.2))
	_solid_box(root, Vector3(HALF.x * 2.0, 0.4, HALF.y * 2.0), _boards, Vector3(0, CEILING + 0.2, 0))
	_solid_box(root, Vector3(HALF.x * 2.0, 0.4, HALF.y * 2.0), _flags, Vector3(0, CELLAR - 0.2, 0))
	# The hall floor, in three pieces round the stairwell.
	var hole := STAIRS
	for piece: Rect2 in [Rect2(-HALF.x, -HALF.y, HALF.x + hole.position.x, HALF.y * 2.0),
			Rect2(hole.position.x, -HALF.y, hole.size.x, HALF.y + hole.position.y),
			Rect2(hole.position.x, hole.end.y, hole.size.x, HALF.y - hole.end.y)]:
		var centre := piece.get_center()
		_solid_box(root, Vector3(piece.size.x, 0.3, piece.size.y), _boards, Vector3(centre.x, -0.15, centre.y))
	var box := BoxMesh.new()
	for i in 5:
		_add(root, box, _dark_wood, Vector3(0, CEILING - 0.2, -6.4 + i * 3.2), Vector3.ZERO, Vector3(HALF.x * 2.0, 0.4, 0.35))
		for side: float in [1.0, -1.0]:
			_add(root, box, _dark_wood, Vector3(9.85 * side, CEILING / 2.0, -6.4 + i * 3.2) if side < 0.0 or i < 2 else Vector3(9.85, CEILING / 2.0, 7.7), Vector3.ZERO, Vector3(0.3, CEILING, 0.35))


func _stairs(root: Node3D) -> void:
	var slope := atan2(-CELLAR, RUN)
	var length := Vector2(CELLAR, RUN).length()
	var normal := Vector3(0, cos(slope), sin(slope))
	var middle := Vector3(STAIRS.get_center().x, CELLAR / 2.0, STAIRS.position.y + RUN / 2.0)
	var tilt := Vector3(rad_to_deg(slope), 0, 0)
	_solid_box(root, Vector3(STAIRS.size.x, 0.2, length), _dark_wood, middle - normal * 0.1, tilt)
	var steps := 21
	for i in steps:
		var along := (i + 0.5) / steps - 0.5
		_add(root, BoxMesh.new(), _wood, middle + Vector3(0, CELLAR * along + 0.02, RUN * along), Vector3.ZERO, Vector3(STAIRS.size.x, 0.12, RUN / steps))
	# Railings, low enough to look over.
	_planks(root, Vector3(STAIRS.position.x, 0.5, STAIRS.get_center().y), Vector3(0.14, 1.0, STAIRS.size.y))
	_planks(root, Vector3(STAIRS.get_center().x, 0.5, STAIRS.end.y), Vector3(STAIRS.size.x, 1.0, 0.14))
	_glow_light(root, Vector3(8.5, CELLAR / 2.0 + 0.6, 5.2), Color(1.0, 0.6, 0.3), 2.5, 7.0)


## The keeper waits behind the counter; one of each wand floats over it.
func _shop(root: Node3D) -> void:
	_solid_box(root, Vector3(0.9, 0.9, 10.0), _dark_wood, Vector3(-8.0, 0.45, 0))
	_add(root, BoxMesh.new(), _wood, Vector3(-8.0, 0.95, 0), Vector3.ZERO, Vector3(1.15, 0.1, 10.3))
	_add(root, BoxMesh.new(), _material(Color(0.45, 0.1, 0.28)), Vector3(-7.52, 0.6, 0), Vector3.ZERO, Vector3(0.05, 0.6, 10.05))
	for i in 7:
		shop.append(_stand(root, Vector3(-8.0, 0.95, -4.2 + 1.4 * i), -0.35))
	_hire(root, 3, {}, Vector3(-9.2, 0, 0.8), -PI / 2.0)
	_slate(root, Vector3(-9.5, 3.75, 0), 90.0)
	for level in 3:
		var y := 1.3 + level * 0.8
		_add(root, BoxMesh.new(), _wood, Vector3(-9.75, y, 0), Vector3.ZERO, Vector3(0.45, 0.07, 10.0))
		for i in 15:
			var z := -4.7 + i * 0.67 + _rng.randf_range(-0.12, 0.12)
			if _rng.randf() < 0.4:
				_book(root, Vector3(-9.72, y + 0.2, z), 0.34)
			else:
				_add(root, _blob(), _material(Color.from_hsv(_rng.randf(), 0.7, 1.0), 0.9), Vector3(-9.72, y + 0.16, z), Vector3.ZERO, Vector3(0.2, 0.28, 0.2))
	_glow_light(root, Vector3(-7.0, 3.2, 0), Color(1.0, 0.7, 0.4), 2.5, 9.0)


## Your purse in chalk, on the wall of a shop.
func _slate(root: Node3D, where: Vector3, turn: float) -> void:
	var board := Node3D.new()
	board.position = where
	board.rotation_degrees.y = turn
	root.add_child(board)
	_add(board, BoxMesh.new(), _wood, Vector3.ZERO, Vector3.ZERO, Vector3(1.75, 0.85, 0.08))
	_add(board, BoxMesh.new(), _material(Color(0.05, 0.06, 0.07), 0.6), Vector3(0, 0, 0.03), Vector3.ZERO, Vector3(1.6, 0.7, 0.06))
	_add(board, _cone(0.17, 0.17, 0.05, 10), _material(Color(1.0, 0.72, 0.2), 0.7), Vector3(-0.52, 0, 0.08), Vector3(90, 0, 0))
	var sum := WoodenTag.chalk(0.05)
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sum.position = Vector3(-0.25, -0.04, 0.08)
	sum.modulate = Color(0.95, 0.93, 0.85)
	board.add_child(sum)
	slates.append(sum)


## The portal to a duel looks different for each arena, so it is here once for each with one showing.
func _ways_out(root: Node3D) -> void:
	_portal(root, PORTALS[1].merged({"color": TRAINING_COLOR}))
	_add(root, _cone(0.24, 0.4, 0.9, 6), _stone, WORLD_STONE + Vector3.UP * 0.45, Vector3(0, 15, 0))
	_add(root, _cone(0.42, 0.3, 0.16, 6), _stone, WORLD_STONE + Vector3.UP * 0.95, Vector3(0, 15, 0))
	_collider(root, _tube_shape(0.38, 1.1), WORLD_STONE + Vector3.UP * 0.55)
	var after := 0
	for i in WORLDS.size():
		var world := Node3D.new()
		world.visible = i == 0
		root.add_child(world)
		worlds.append(world)
		_portal(world, {"where": PORTALS[0].where, "turn": 0.0, "to": "duel %d" % i, "color": WORLDS[i]})
		if i == 2:
			after = _rng.state
		var small := Node3D.new()
		small.position = WORLD_STONE + Vector3.UP * 1.45
		small.scale = Vector3.ONE * 0.62
		world.add_child(small)
		_emblem(small, "duel %d" % i)
		_add(world, _cone(0.33, 0.33, 0.04, 6), _material(WORLDS[i], 1.4), WORLD_STONE + Vector3.UP * 1.03, Vector3(0, 15, 0))
		_glow_light(world, WORLD_STONE + Vector3(0, 1.6, 0.3), WORLDS[i], 1.2, 2.5)
	_rng.state = after  # another arena must not move the rocks and trees outside


## Your trophies, with a notch in the wood for every time you won there, until it is gold.
func show_trophies(wins: Dictionary) -> void:
	for i: int in trophies:
		for part in trophies[i].get_children():
			part.free()
		var won: int = wins.get(i, 0)
		Trophies.build(trophies[i], i, won)
		var most := mini(won, Trophies.gold_at(i))
		for k in most:
			var notch := Vector3(((most - 1) / 2.0 - k) * 0.036, -0.07, -0.275)
			_add(trophies[i], BoxMesh.new(), _material(Color(0.95, 0.85, 0.65), 0.5), notch, Vector3(0, 0, 6 * sin(k * 2.3 + i)), Vector3(0.014, 0.085, 0.02))


func show_world(index: int) -> void:
	for i in worlds.size():
		worlds[i].visible = i == index
	if rose:
		rose.show_world(index, WORLDS[index])


static func portal_color(to: String, world: int) -> Color:
	return WORLDS[world] if to == "duel" else TRAINING_COLOR


## Where somebody broke through the wall: bare rock, dripstone and crystals.
func _cave(root: Node3D) -> void:
	var rocks := RandomNumberGenerator.new()
	rocks.seed = 11
	var shades: Array[Material] = []
	for tint: float in [0.8, 1.0, 1.2]:
		shades.append(_material(Color(0.2 * tint, 0.19 * tint, 0.25 * tint)))
	var box := BoxMesh.new()
	_solid_box(root, Vector3(12.0, 0.3, 12.6), shades[0], Vector3(CAVE.x, -0.16, -HALF.y - 6.3))
	# Its roof stays inside the hill; see lair_grounds.gd
	_add(root, _cone(5.5, 5.5, 0.4, 20), shades[0], Vector3(CAVE.x, 4.9, CAVE.z))
	_collider(root, _tube_shape(5.5, 0.4), Vector3(CAVE.x, 4.9, CAVE.z))
	_solid_box(root, Vector3(7.0, 0.4, 3.0), shades[0], Vector3(CAVE.x, 4.9, -HALF.y - 1.9))
	# Walls of leaning slabs, with a gap where you come in
	var count := 20
	for i in count:
		var angle := TAU * i / count  # 0 is towards the hall
		if absf(wrapf(angle, -PI, PI)) < 0.5:
			continue
		var out := _on_circle(angle, 1.0)
		_solid_box(root, Vector3(2.0, 5.6, 0.7), shades[i % 3], CAVE + out * (CAVE_SIZE + 0.25 + rocks.randf_range(-0.15, 0.25)) + Vector3.UP * 2.3, Vector3(rocks.randf_range(-3, 5), rad_to_deg(angle) + rocks.randf_range(-9, 9), rocks.randf_range(-7, 7)))
		for k in 3:  # rubble along the foot, thinner higher up
			var where := CAVE + _on_circle(angle + rocks.randf_range(-0.14, 0.14), CAVE_SIZE - 0.05 + 0.1 * k) + Vector3.UP * k * rocks.randf_range(1.0, 1.7)
			_add(root, box, shades[(i + k + 1) % 3], where, Vector3(rocks.randf_range(0, 90), rocks.randf_range(0, 90), rocks.randf_range(0, 90)), Vector3.ONE * rocks.randf_range(0.5, 1.0) * (1.0 - 0.12 * k))
	# The broken edge of the wall
	for spot: Array in [[HOLE.x - 0.05, 0.2, 0.75], [HOLE.x + 0.02, 0.85, 0.6], [HOLE.x - 0.05, 1.5, 0.7], [HOLE.x + 0.08, 2.2, 0.65], [HOLE.x + 0.4, 2.8, 0.7],
			[CAVE.x, 3.0, 0.62], [HOLE.y - 0.4, 2.85, 0.66], [HOLE.y - 0.02, 2.2, 0.7], [HOLE.y + 0.05, 1.5, 0.6], [HOLE.y - 0.02, 0.85, 0.7], [HOLE.y + 0.05, 0.2, 0.72]]:
		_add(root, box, _stone if rocks.randf() < 0.5 else shades[2], Vector3(spot[0], spot[1], -HALF.y - 0.15), Vector3(rocks.randf_range(-15, 15), rocks.randf_range(-20, 20), rocks.randf_range(0, 90)), Vector3(spot[2] * 0.8, spot[2] * 0.8, 0.9))
	_glow_light(root, Vector3(CAVE.x, 1.7, -HALF.y - 1.3), Color(0.3, 0.8, 0.9), 3.0, 5.0)  # what you see from the hall
	# Dripstone
	for i in 16:
		var where := CAVE + _on_circle(rocks.randf() * TAU, rocks.randf_range(0.6, CAVE_SIZE - 0.3))
		var long := rocks.randf_range(0.5, 1.5)
		_add(root, _cone(rocks.randf_range(0.14, 0.3), 0.01, long, 6), shades[i % 3], where + Vector3.UP * (4.75 - long / 2.0))
	# Crystals
	for bunch: Array in [[2.0, 4.0, Color(0.3, 0.75, 1.0)], [-2.2, 4.0, Color(0.6, 0.4, 1.0)], [-0.75, 4.1, Color(0.25, 0.95, 0.85)]]:
		var glass := _material(bunch[2], 1.1)
		var foot := CAVE + _on_circle(bunch[0], bunch[1])
		for i in 5:
			var tall := rocks.randf_range(0.5, 1.2)
			_add(root, _cone(0.0, 0.13, tall, 5), glass, foot + Vector3(rocks.randf_range(-0.35, 0.35), tall * 0.4, rocks.randf_range(-0.35, 0.35)), Vector3(rocks.randf_range(-28, 28), rocks.randf_range(0, 90), rocks.randf_range(-28, 28)))
		_glow_light(root, foot + Vector3.UP * 0.9 + (CAVE - foot).normalized() * 0.7, bunch[2], 2.0, 5.5)


## Old stones round a circle of runes, asleep until you light the bowl. The middle stone is friend_slate.gd.
func _altar(root: Node3D) -> void:
	altar_runes = _material(ALTAR_COLOR, 1.0)
	var top := Node3D.new()
	top.position = ALTAR
	root.add_child(top)
	_add(top, _cone(1.95, 2.05, 0.08, 14), _stone, Vector3(0, 0.01, 0))
	altar_wheel.position.y = 0.06
	top.add_child(altar_wheel)
	for size: float in [1.8, 1.2]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.05
		_add(altar_wheel, ring, altar_runes, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 12:
		var angle := TAU * i / 12.0
		_rune(altar_wheel, _on_circle(angle, 1.48), Vector3(-90, rad_to_deg(angle), 0), i, 0.1)
	# Standing stones, none of them quite straight
	for stone: Array in [[Vector3(-1.35, 0, -1.35), 2.7, 14.0, 4.0], [Vector3(-1.95, 0, -0.3), 1.8, 62.0, -5.0], [Vector3(1.3, 0, -1.45), 2.3, -12.0, -4.0]]:
		var slab := Node3D.new()
		slab.position = stone[0]
		slab.rotation_degrees = Vector3(0, stone[2], stone[3])
		top.add_child(slab)
		var tall: float = stone[1]
		_solid_box(slab, Vector3(0.62, tall, 0.34), _stone, Vector3(0, tall / 2.0, 0))
		_add(slab, BoxMesh.new(), _stone, Vector3(0.05, tall, 0), Vector3(0, 0, 24), Vector3(0.5, 0.3, 0.32))
		for k in int(tall / 0.55):
			_rune(slab, Vector3(0, 0.42 + k * 0.52, 0.185), Vector3.ZERO, k * 2 + int(tall * 10.0), 0.1)
	# The bowl
	var bowl := BOWL - ALTAR
	_add(top, _cone(0.2, 0.34, 0.85, 6), _stone, bowl + Vector3.UP * 0.42)
	_add(top, _cone(0.48, 0.2, 0.3, 8), _stone, bowl + Vector3.UP * 0.98)
	_add(top, _cone(0.4, 0.4, 0.02, 8), _material(Color(0.03, 0.05, 0.06)), bowl + Vector3.UP * 1.13)
	_collider(top, _tube_shape(0.4, 1.2), bowl + Vector3.UP * 0.6)
	for turn: float in [-35.0, 35.0]:
		var side := Vector3(0, 0, 0.3).rotated(Vector3.UP, deg_to_rad(turn))
		_rune(top, bowl + Vector3.UP * 0.45 + side, Vector3(-9, turn, 0), 3 if turn > 0.0 else 5, 0.08)
	# Two hats over the way in: this is for friends
	var emblem := Node3D.new()
	emblem.position = Vector3((HOLE.x + HOLE.y) / 2.0, 3.75, -HALF.y + 0.3)
	root.add_child(emblem)
	_emblem(emblem, "online")
	altar_fire.position = ALTAR
	root.add_child(altar_fire)
	var flame := _material(ALTAR_COLOR.lightened(0.25), 3.0)
	for i in 6:
		_add(altar_fire, _blob(), flame, bowl + Vector3(sin(i * 2.5) * 0.19, 1.28 + 0.16 * (i % 3), cos(i * 2.5) * 0.19), Vector3.ZERO, Vector3(0.2, 0.5, 0.2) * (1.15 - 0.18 * (i % 3)))
	_glow_light(altar_fire, bowl + Vector3(0, 1.9, 0.6), ALTAR_COLOR, 4.0, 8.0)
	_glow_light(altar_fire, Vector3(0, 0.8, 0), ALTAR_COLOR, 2.4, 5.0)
	light_altar(false)


## While a friend calls, the runes breathe.
func light_altar(lit: bool, called := false) -> void:
	altar_fire.visible = lit
	if called and not lit:
		var breath := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 320.0)
		altar_runes.emission_energy_multiplier = lerpf(0.3, 2.4, breath)
		altar_runes.albedo_color = ALTAR_COLOR.darkened(0.6 * (1.0 - breath))
		return
	altar_runes.emission_energy_multiplier = 2.2 if lit else 0.25
	altar_runes.albedo_color = ALTAR_COLOR if lit else ALTAR_COLOR.darkened(0.65)


func _rune(parent: Node3D, where: Vector3, degrees: Vector3, which: int, size: float) -> void:
	var sign_ := Node3D.new()
	sign_.position = where
	sign_.rotation_degrees = degrees
	parent.add_child(sign_)
	for stroke: Vector4 in RUNES[which % RUNES.size()]:
		var from := Vector2(stroke.x, stroke.y) * size
		var to := Vector2(stroke.z, stroke.w) * size
		var middle := (from + to) / 2.0
		_add(sign_, BoxMesh.new(), altar_runes, Vector3(middle.x, middle.y, 0), Vector3(0, 0, rad_to_deg((to - from).angle())), Vector3(from.distance_to(to) + 0.03, 0.035, 0.03))


## Wands you own but are not carrying.
func _rack(root: Node3D) -> void:
	_add(root, BoxMesh.new(), _wood, Vector3(9.85, 1.6, -4.35), Vector3.ZERO, Vector3(0.12, 1.9, 6.4))
	_add(root, BoxMesh.new(), _dark_wood, Vector3(9.72, 1.15, -4.35), Vector3.ZERO, Vector3(0.35, 0.09, 6.4))
	for i in 7:
		rack.append(_stand(root, Vector3(9.5, 0.4, -7.05 + 0.9 * i), 0.0, false))
		_add(root, _cone(0.03, 0.04, 0.3, 6), _stone, Vector3(9.66, 1.6, -7.05 + 0.9 * i), Vector3(0, 0, 80))


func _hire(root: Node3D, look: int, outfit: Dictionary, where: Vector3, turn: float) -> void:
	var mage := MageModel.new()
	mage.build(look, outfit)
	mage.position = where
	mage.rotation.y = turn
	root.add_child(mage)
	_staff.append(mage)


## Hats on the left, extras on the right, capes at the back and robes in the middle.
func _tailor(root: Node3D) -> void:
	var walls := _blocks(Color(0.42, 0.26, 0.36), Color(0.2, 0.12, 0.2), Vector2(0.7, 6.0))
	var centre := ROOM.get_center()
	var tall := ROOM_CEILING + 0.4
	_solid_box(root, Vector3(ROOM.size.x, 0.3, ROOM.size.y + 0.4), _boards, Vector3(centre.x, -0.15, centre.y - 0.2))
	_solid_box(root, Vector3(ROOM.size.x, 0.3, ROOM.size.y), _boards, Vector3(centre.x, ROOM_CEILING + 0.15, centre.y))
	_solid_box(root, Vector3(ROOM.size.x + 0.8, tall, 0.4), walls, Vector3(centre.x, tall / 2.0 - 0.3, ROOM.end.y + 0.2))
	for x: float in [ROOM.position.x - 0.2, ROOM.end.x + 0.2]:
		_solid_box(root, Vector3(0.4, tall, ROOM.size.y + 0.8), walls, Vector3(x, tall / 2.0 - 0.3, centre.y))
	_solid_box(root, Vector3(ROOM.end.x - HALF.x, tall, 0.4), walls, Vector3((ROOM.end.x + HALF.x) / 2.0, tall / 2.0 - 0.3, ROOM.position.y - 0.2))
	var box := BoxMesh.new()
	_door_frame(root, DOOR)
	# A hat over the door shows what is inside.
	var emblem := Node3D.new()
	emblem.position = Vector3((DOOR.x + DOOR.y) / 2.0, 3.1, HALF.y - 0.3)
	emblem.rotation.y = 0.4
	root.add_child(emblem)
	Outfits.build_hat(emblem, "top_hat")
	_glow_light(root, Vector3(5.0, 2.4, 7.2), Color(1.0, 0.7, 0.6), 1.5, 4.0)
	_add(root, box, _material(Color(0.5, 0.12, 0.25)), Vector3(5.0, 0.01, 12.4), Vector3.ZERO, Vector3(9.5, 0.03, 5.6))
	_add(root, box, _material(Color(0.85, 0.65, 0.35)), Vector3(5.0, 0.005, 12.4), Vector3.ZERO, Vector3(9.8, 0.03, 5.9))

	for i in 7:
		_show(root, "hat", i, Vector3(-2.2, 0, 9.9 + i * 1.25), 90.0)
	for i in 6:
		_show(root, "extra", i, Vector3(12.2, 0, 10.4 + i * 1.4), -90.0)
		_show(root, "cape", i, Vector3(0.5 + i * 1.8, 0, 17.6), 180.0)
		_show(root, "robe", i, Vector3(0.75 + i * 1.7, 0, 13.6), 180.0)
	_slate(root, Vector3(5.0, 3.5, 18.3), 180.0)
	_hire(root, 4, {"extra": "glasses", "hat": "top_hat"}, Vector3(2.3, 0, 9.2), PI)
	for spot: Vector3 in [Vector3(0.5, 3.6, 11.5), Vector3(9.5, 3.6, 11.5), Vector3(5, 3.6, 16.0)]:
		_add(root, _cone(0.02, 0.02, 0.6), _dark_wood, spot + Vector3.UP * 0.5)
		_add(root, _blob(), _material(Color(1.0, 0.75, 0.5), 2.5), spot, Vector3.ZERO, Vector3.ONE * 0.45)
		_glow_light(root, spot, Color(1.0, 0.78, 0.58), 3.2, 9.0)
	_mirror(root, Vector3(MIRROR.x, 1.5, ROOM.position.y))


func _show(root: Node3D, kind: String, i: int, where: Vector3, turn: float) -> void:
	var stand := OutfitStand.new()
	stand.id = Outfits.of_kind(kind)[i]
	stand.position = where
	stand.rotation_degrees.y = turn
	root.add_child(stand)
	wardrobe.append(stand)


## A camera in the frame looks into the room, and its picture is shown flipped.
func _mirror(root: Node3D, where: Vector3) -> void:
	var size := Vector2(1.8, 2.6)
	_add(root, BoxMesh.new(), _material(Color(0.85, 0.62, 0.25)), where + Vector3(0, 0, 0.05), Vector3.ZERO, Vector3(size.x + 0.25, size.y + 0.25, 0.1))
	mirror.size = Vector2i(360, 520)
	mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(mirror)
	var eye := Camera3D.new()
	eye.fov = 62.0
	mirror.add_child(eye)
	eye.position = where + Vector3(0, 0, 0.2)
	eye.rotation.y = PI
	eye.current = true
	var glass := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	glass.mesh = quad
	glass.position = where + Vector3(0, 0, 0.11)
	var picture := StandardMaterial3D.new()
	picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	picture.albedo_texture = mirror.get_texture()
	picture.uv1_scale = Vector3(-1, 1, 1)
	picture.uv1_offset = Vector3(1, 0, 0)
	glass.material_override = picture
	root.add_child(glass)


## The wall over the stairwell: stained glass in a ring of stones, and candles in the wall on both sides.
func _over_the_stairs(root: Node3D) -> void:
	var middle := Vector3(9.93, 3.05, 2.9)
	rose = RoseWindow.new(WORLDS)
	rose.position = middle
	rose.rotation_degrees.y = -90.0
	root.add_child(rose)
	rose.show_world(0, WORLDS[0])
	var luck := RandomNumberGenerator.new()  # its own, or the rocks outside would move
	luck.seed = 8
	var stones: Array[Material] = [_material(Color(0.4, 0.37, 0.46)), _material(Color(0.33, 0.3, 0.4)), _material(Color(0.46, 0.42, 0.48))]
	for i in 20:
		var around := TAU * i / 20.0
		_add(root, BoxMesh.new(), stones[luck.randi() % 3], middle + Vector3(-0.06, cos(around) * 2.03, sin(around) * 2.03),
				Vector3(rad_to_deg(around) + luck.randf_range(-3, 3), 0, 0), Vector3(0.3 + luck.randf() * 0.1, 0.36, 0.61))
	var wax := _material(Color(0.86, 0.78, 0.62))
	var soot := _material(Color(0.05, 0.04, 0.06))
	for z: float in [-0.35, 6.3]:
		_add(root, BoxMesh.new(), soot, Vector3(9.97, 2.6, z), Vector3.ZERO, Vector3(0.08, 1.5, 0.95))
		_add(root, _cone(0.475, 0.475, 0.08, 12), soot, Vector3(9.97, 3.35, z), Vector3(0, 0, 90))
		_add(root, BoxMesh.new(), stones[0], Vector3(9.82, 1.8, z), Vector3.ZERO, Vector3(0.5, 0.16, 1.25))
		for i in 7:
			var around := PI * (i - 3) / 6.0
			_add(root, BoxMesh.new(), stones[i % 3], Vector3(9.94, 3.35 + cos(around) * 0.58, z + sin(around) * 0.58), Vector3(rad_to_deg(around), 0, 0), Vector3(0.22, 0.22, 0.33))
		for side: float in [-0.58, 0.58]:
			for i in 4:
				_add(root, BoxMesh.new(), stones[(i + 1) % 3], Vector3(9.94, 2.05 + i * 0.36, z + side), Vector3.ZERO, Vector3(0.22, 0.34, 0.2 + 0.07 * (i % 2)))
		for i in 6:
			var tall := luck.randf_range(0.18, 0.7)
			var foot := Vector3(9.72 + 0.14 * (i % 2), 1.88, z - 0.38 + i * 0.152)
			_add(root, _cone(0.05, 0.065, tall, 7), wax, foot + Vector3.UP * tall / 2.0)
			_add(root, _cone(0.05, 0.1, 0.07, 7), wax, foot + Vector3.UP * 0.03)
			_add(root, _cone(0.035, 0.012, luck.randf_range(0.15, 0.3), 5), wax, Vector3(9.56, 1.78, foot.z))  # what ran over the edge
			_flame(root, foot + Vector3.UP * (tall + 0.09), 0.6)
		_glow_light(root, Vector3(9.1, 2.7, z), Color(1.0, 0.64, 0.32), 3.4, 5.0)


func _stand(root: Node3D, where: Vector3, lift: float, spins := true) -> WandStand:
	var stand := WandStand.new()
	stand.position = where
	stand.lift = lift
	stand.on_stone = false
	stand.spins = spins
	root.add_child(stand)
	return stand


func _furniture(root: Node3D) -> void:
	var rune := _material(Color(0.7, 0.5, 1.0), 1.1)
	for size: float in [2.6, 2.2]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.07
		_add(root, ring, rune, CAULDRON, Vector3.ZERO, Vector3(1, 0.3, 1))
	# Chandelier
	var iron := _material(Color(0.12, 0.11, 0.15))
	_add(root, _cone(0.03, 0.03, 1.4), iron, Vector3(0, CEILING - 0.7, CAULDRON.z))
	var hoop := TorusMesh.new()
	hoop.outer_radius = 1.3
	hoop.inner_radius = 1.2
	_add(root, hoop, iron, Vector3(0, 4.2, CAULDRON.z))
	for i in 8:
		var spot := _on_circle(TAU * i / 8.0, 1.25) + Vector3(0, 4.35, CAULDRON.z)
		_add(root, _cone(0.05, 0.06, 0.25), _material(Color(0.9, 0.85, 0.7)), spot)
		_flame(root, spot + Vector3.UP * 0.22, 0.7)
	_glow_light(root, Vector3(0, 3.8, CAULDRON.z), Color(1.0, 0.72, 0.42), 4.0, 13.0)
	# Fireplace on the back wall, between two bookcases
	_solid_box(root, Vector3(3.0, 1.9, 0.9), _brick, Vector3(-3.5, 0.95, 7.55))
	_add(root, BoxMesh.new(), _brick, Vector3(-3.5, 3.7, 7.75), Vector3.ZERO, Vector3(1.9, 3.8, 0.5))
	_add(root, BoxMesh.new(), _wood, Vector3(-3.5, 1.95, 7.45), Vector3.ZERO, Vector3(3.4, 0.14, 1.2))
	_add(root, BoxMesh.new(), _material(Color(0.04, 0.02, 0.03)), Vector3(-3.5, 0.65, 7.09), Vector3.ZERO, Vector3(1.6, 1.2, 0.03))
	for i in 5:
		_flame(root, Vector3(-4.0 + i * 0.25, 0.32 + 0.12 * (i % 2), 7.05), 2.6)
	_glow_light(root, Vector3(-3.5, 1.0, 6.3), Color(1.0, 0.5, 0.2), 3.5, 8.0)
	for i in WORLDS.size():
		var place := Node3D.new()
		place.position = MANTEL + Vector3((WORLDS.size() - 1) / 2.0 - i, 0, 0) * 0.565
		place.scale = Vector3.ONE * 1.12
		root.add_child(place)
		trophies[i] = place
	# And a shelf of their own above those, for what you do together
	var upper := Vector3(MANTEL.x, 3.02, 7.36)
	_add(root, BoxMesh.new(), _wood, upper + Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(1.8, 0.12, 0.62))
	for side: float in [-1.0, 1.0]:
		_add(root, BoxMesh.new(), _dark_wood, upper + Vector3(0.62 * side, -0.24, 0.02), Vector3(38, 0, 0), Vector3(0.12, 0.12, 0.44))
		var place := Node3D.new()
		place.position = upper + Vector3(0.42 * side, 0, 0)
		place.scale = Vector3.ONE * 1.25
		root.add_child(place)
		trophies[Game.NIGHT if side > 0.0 else Game.CLIMB] = place
	_glow_light(root, MANTEL + Vector3(0, 1.3, -1.1), Color(1.0, 0.78, 0.5), 1.3, 2.6)
	for x: float in [1.0]:
		_solid_box(root, Vector3(2.4, 3.0, 0.6), _dark_wood, Vector3(x, 1.5, 7.7))
		for level in 4:
			for i in 9:
				_book(root, Vector3(x - 0.96 + i * 0.24, 0.42 + level * 0.7, 7.38), _rng.randf_range(0.4, 0.55), 0.0)
	# Over the garden door, a flower in a pot; and the sill between the boards and the grass
	_add(root, _cone(0.24, 0.16, 0.3, 8), _material(Color(0.62, 0.34, 0.22)), Vector3((GATE.x + GATE.y) / 2.0, 3.25, -7.8))
	_add(root, _cone(0.03, 0.03, 0.4), _material(Color(0.25, 0.6, 0.3)), Vector3((GATE.x + GATE.y) / 2.0, 3.55, -7.8))
	for i in 5:
		_add(root, _blob(), _material(Color(0.7, 0.75, 1.0), 1.2), Vector3((GATE.x + GATE.y) / 2.0 + sin(TAU * i / 5.0) * 0.17, 3.85 + cos(TAU * i / 5.0) * 0.17, -7.75), Vector3.ZERO, Vector3(0.2, 0.2, 0.1))
	_add(root, _blob(), _material(Color(1.0, 0.85, 0.4), 1.6), Vector3((GATE.x + GATE.y) / 2.0, 3.85, -7.7), Vector3.ZERO, Vector3.ONE * 0.16)
	_solid_box(root, Vector3(GATE.y - GATE.x, 0.3, 0.5), _dark_wood, Vector3((GATE.x + GATE.y) / 2.0, -0.15, -8.2))
	# Windows on a purple night
	for x: float in [-8.4, -2.7]:
		_add(root, BoxMesh.new(), _dark_wood, Vector3(x, 3.4, -7.97), Vector3.ZERO, Vector3(1.0, 1.7, 0.1))
		_add(root, BoxMesh.new(), _material(Color(0.3, 0.26, 0.75), 0.9), Vector3(x, 3.4, -7.93), Vector3.ZERO, Vector3(0.8, 1.5, 0.1))
		_add(root, BoxMesh.new(), _dark_wood, Vector3(x, 3.4, -7.89), Vector3.ZERO, Vector3(0.07, 1.5, 0.1))


## Through the doorway beside the shop: shelves to the ceiling, and the great book on its desk.
## The book itself is in spellbook.gd.
func _reading_room(root: Node3D) -> void:
	var walls := _blocks(Color(0.17, 0.3, 0.27), Color(0.09, 0.16, 0.15), Vector2(0.7, 6.0))
	var centre := READING.get_center()
	var tall := ROOM_CEILING + 0.4
	_solid_box(root, Vector3(READING.size.x, 0.3, READING.size.y + 0.4), _boards, Vector3(centre.x, -0.15, centre.y - 0.2))
	_solid_box(root, Vector3(READING.size.x, 0.3, READING.size.y), _boards, Vector3(centre.x, ROOM_CEILING + 0.15, centre.y))
	_solid_box(root, Vector3(READING.size.x + 0.8, tall, 0.4), walls, Vector3(centre.x, tall / 2.0 - 0.3, READING.end.y + 0.2))
	_solid_box(root, Vector3(0.4, tall, READING.size.y + 0.8), walls, Vector3(READING.position.x - 0.2, tall / 2.0 - 0.3, centre.y))
	_add(root, BoxMesh.new(), walls, Vector3(READING.end.x - 0.01, tall / 2.0 - 0.3, centre.y), Vector3.ZERO, Vector3(0.06, tall, READING.size.y))
	_solid_box(root, Vector3(-HALF.x - READING.position.x, tall, 0.4), walls, Vector3((READING.position.x - HALF.x) / 2.0, tall / 2.0 - 0.3, READING.position.y - 0.2))
	_door_frame(root, READING_DOOR)
	# Over the door, a little open book
	var emblem := Node3D.new()
	emblem.position = Vector3((READING_DOOR.x + READING_DOOR.y) / 2.0, 3.2, HALF.y - 0.2)
	emblem.rotation_degrees = Vector3(50, 180, 0)
	root.add_child(emblem)
	for side: float in [-1.0, 1.0]:
		_add(emblem, BoxMesh.new(), _material(Color(0.5, 0.13, 0.16)), Vector3(0.2 * side, -0.02, 0), Vector3(0, 0, 14 * side), Vector3(0.42, 0.04, 0.54))
		_add(emblem, BoxMesh.new(), _material(Color(0.9, 0.84, 0.68), 0.3), Vector3(0.19 * side, 0.02, 0), Vector3(0, 0, 14 * side), Vector3(0.37, 0.05, 0.48))
	_glow_light(root, Vector3(-7.5, 2.4, 7.0), Color(1.0, 0.75, 0.5), 1.3, 3.5)

	# Shelves all round
	var books: Array[Transform3D] = []
	for shelf: Array in [[Vector3(-11.0, 0, 16.15), 180.0, 2.4], [Vector3(-4.8, 0, 16.15), 180.0, 2.4], [Vector3(-12.15, 0, 10.6), 90.0, 3.6], [Vector3(-12.15, 0, 14.2), 90.0, 3.0], [Vector3(-3.7, 0, 11.4), -90.0, 5.0]]:
		_shelves(root, shelf[0], shelf[1], shelf[2], books)
	_colourful(root, books)
	# A round window over the book, with the moon behind it
	var middle := Vector3(DESK.x, 2.75, READING.end.y - 0.03)
	_add(root, _cone(1.05, 1.05, 0.1, 24), _dark_wood, middle, Vector3(90, 0, 0))
	_add(root, _cone(0.92, 0.92, 0.1, 24), _material(Color(0.25, 0.24, 0.7), 0.9), middle + Vector3(0, 0, -0.03), Vector3(90, 0, 0))
	_add(root, _cone(0.34, 0.34, 0.1, 20), _material(Color(1.0, 0.92, 0.7), 1.3), middle + Vector3(0.3, 0.25, -0.05), Vector3(90, 0, 0))
	for turn: float in [0.0, 90.0]:
		_add(root, BoxMesh.new(), _dark_wood, middle + Vector3(0, 0, -0.1), Vector3(0, 0, turn), Vector3(0.07, 1.9, 0.05))
	# The desk
	var desk := Node3D.new()
	desk.position = DESK
	desk.rotation_degrees.y = 180.0
	root.add_child(desk)
	_solid_box(desk, Vector3(1.5, 0.85, 0.6), _dark_wood, Vector3(0, 0.425, -0.05))
	_add(desk, BoxMesh.new(), _wood, Vector3(0, 0.05, -0.05), Vector3.ZERO, Vector3(1.8, 0.1, 0.9))
	_add(desk, BoxMesh.new(), _wood, Vector3(0, 0.99, 0), Vector3(32, 0, 0), Vector3(2.2, 0.08, 1.36))
	_add(desk, BoxMesh.new(), _dark_wood, Vector3(0, 0.99, 0) + Vector3(0, cos(deg_to_rad(32)) * 0.07 - sin(deg_to_rad(32)) * 0.66, cos(deg_to_rad(32)) * 0.66 + sin(deg_to_rad(32)) * 0.07), Vector3(32, 0, 0), Vector3(2.2, 0.12, 0.06))
	for x: float in [-1.35, 1.35]:  # tall candlesticks beside it
		_add(desk, _cone(0.05, 0.05, 1.5), _stone, Vector3(x, 0.75, -0.3))
		_add(desk, _cone(0.1, 0.24, 0.1, 10), _stone, Vector3(x, 0.05, -0.3))
		_add(desk, _cone(0.06, 0.07, 0.3), _material(Color(0.9, 0.85, 0.7)), Vector3(x, 1.65, -0.3))
		_flame(desk, Vector3(x, 1.92, -0.3), 1.1)
	_glow_light(desk, Vector3(0, 2.5, 0.3), Color(1.0, 0.75, 0.45), 2.6, 9.0)
	# A rug, two armchairs and a globe of the moon
	var box := BoxMesh.new()
	_add(root, _cone(2.6, 2.6, 0.03, 28), _material(Color(0.72, 0.52, 0.26)), Vector3(DESK.x, 0.0, 12.4))
	_add(root, _cone(2.45, 2.45, 0.03, 28), _material(Color(0.36, 0.1, 0.2)), Vector3(DESK.x, 0.006, 12.4))
	var plush := _material(Color(0.2, 0.34, 0.5))
	for chair: Array in [[Vector3(-10.5, 0, 9.6), 40.0], [Vector3(-5.0, 0, 15.0), -140.0]]:
		var seat := Node3D.new()
		seat.position = chair[0]
		seat.rotation_degrees.y = chair[1]
		root.add_child(seat)
		_solid_box(seat, Vector3(1.0, 0.5, 0.9), plush, Vector3(0, 0.3, 0))
		_add(seat, box, plush, Vector3(0, 0.95, -0.4), Vector3(-8, 0, 0), Vector3(1.0, 1.0, 0.22))
		for x: float in [-0.52, 0.52]:
			_add(seat, box, _wood, Vector3(x, 0.5, 0.02), Vector3.ZERO, Vector3(0.16, 0.7, 0.9))
	var globe := Vector3(-11.2, 0, 14.9)
	_add(root, _cone(0.06, 0.3, 0.8), _dark_wood, globe + Vector3.UP * 0.4)
	_add(root, _blob(), _material(Color(0.8, 0.78, 1.0), 0.8), globe + Vector3.UP * 1.12, Vector3.ZERO, Vector3.ONE * 0.75)
	_collider(root, _tube_shape(0.35, 1.5), globe + Vector3.UP * 0.75)
	# Books that will not stay on the shelf
	for i in 4:
		var stray := Node3D.new()
		stray.position = Vector3([-9.9, -6.0, -10.4, -5.4][i], 2.5 + 0.35 * (i % 2), [12.0, 14.6, 14.4, 10.6][i])
		root.add_child(stray)
		var cover := _material(Color.from_hsv(0.13 + i * 0.24, 0.6, 0.55))
		for side: float in [-1.0, 1.0]:
			_add(stray, box, cover, Vector3(0.13 * side, 0, 0), Vector3(0, 0, 24 * side), Vector3(0.28, 0.025, 0.36))
			_add(stray, box, _material(Color(0.9, 0.84, 0.68)), Vector3(0.125 * side, 0.03, 0), Vector3(0, 0, 24 * side), Vector3(0.25, 0.03, 0.32))
		_strays.append(stray)
		_carry_wear(stray)


## A bookcase against a wall; its back is behind it. Adds the places for its books.
func _shelves(root: Node3D, where: Vector3, turn: float, wide: float, books: Array[Transform3D]) -> void:
	var tall := 3.9
	var case := Node3D.new()
	case.position = where
	case.rotation_degrees.y = turn
	root.add_child(case)
	var box := BoxMesh.new()
	_add(case, box, _dark_wood, Vector3(0, tall / 2.0, -0.18), Vector3.ZERO, Vector3(wide, tall, 0.05))
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, tall, 0.42)
	_collider(case, shape, Vector3(0, tall / 2.0, 0))
	for x: float in [-1.0, 1.0]:
		_add(case, box, _wood, Vector3(x * (wide / 2.0 - 0.05), tall / 2.0, 0), Vector3.ZERO, Vector3(0.1, tall, 0.42))
	for level in 7:
		var y := 0.1 + level * 0.62
		_add(case, box, _wood, Vector3(0, y, 0), Vector3.ZERO, Vector3(wide, 0.06, 0.42))
		var x := -wide / 2.0 + 0.16
		while x < wide / 2.0 - 0.16 and level < 6:
			var thick := _rng.randf_range(0.06, 0.13)
			var high := _rng.randf_range(0.34, 0.5)
			if _rng.randf() < 0.9:
				var tilt := Basis.from_euler(Vector3(0, 0, _rng.randf_range(-0.05, 0.05))).scaled_local(Vector3(thick, high, 0.28))
				books.append(case.transform * Transform3D(tilt, Vector3(x + thick / 2.0, y + 0.03 + high / 2.0, 0.02)))
			x += thick + 0.012


func _colourful(root: Node3D, places: Array[Transform3D]) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = BoxMesh.new()
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
		multi.set_instance_color(i, Color.from_hsv(_rng.randf(), 0.55, _rng.randf_range(0.25, 0.65)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	var cloth := _material(Color.WHITE)
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	node.material_override = cloth
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


func _door_frame(root: Node3D, door: Vector2) -> void:
	for z: float in [HALF.y - 0.05, ROOM.position.y + 0.05]:
		for x: float in [door.x, door.y]:
			_add(root, BoxMesh.new(), _wood, Vector3(x, DOOR_TOP / 2.0, z), Vector3.ZERO, Vector3(0.25, DOOR_TOP, 0.16))
		_add(root, BoxMesh.new(), _wood, Vector3((door.x + door.y) / 2.0, DOOR_TOP, z), Vector3.ZERO, Vector3(door.y - door.x + 0.4, 0.25, 0.18))


func _basement(root: Node3D) -> void:
	for x: float in [-7.5, -2.5, 2.5, 7.5]:
		_torch(root, Vector3(x, CELLAR + 2.4, -7.85))
	for x: float in [-6.0, 0.5]:
		_torch(root, Vector3(x, CELLAR + 2.4, 7.85), PI)
	# Beams, and lanterns on long chains
	var iron := _material(Color(0.12, 0.11, 0.15))
	for z: float in [-6.0, -2.0, 2.0, 6.0]:
		_add(root, BoxMesh.new(), _dark_wood, Vector3(-1.5, -0.5, z), Vector3.ZERO, Vector3(17.0, 0.4, 0.35))
	for x: float in [-5.0, 3.5]:
		_add(root, _cone(0.025, 0.025, 2.0), iron, Vector3(x, -1.6, -2.0))
		_add(root, _cone(0.05, 0.3, 0.2, 6), iron, Vector3(x, -2.6, -2.0))
		_add(root, _cone(0.24, 0.2, 0.06, 6), iron, Vector3(x, -3.05, -2.0))
		_flame(root, Vector3(x, -2.86, -2.0), 1.6)
		_glow_light(root, Vector3(x, -3.2, -2.0), Color(1.0, 0.66, 0.36), 2.6, 8.0)
	var straw := _material(Color(0.7, 0.55, 0.25))
	var red := _material(Color(0.65, 0.15, 0.15))
	var white := _material(Color(0.85, 0.8, 0.7))
	for x: float in [-5.0, 0.0, 5.0]:
		for ring: Array in [[1.0, straw], [0.72, white], [0.48, red], [0.22, white]]:
			_add(root, _cone(ring[0], ring[0], 0.1, 20), ring[1], Vector3(x, CELLAR + 2.0, -7.95 + (1.0 - ring[0]) * 0.09), Vector3(90, 0, 0))
		var mat := TorusMesh.new()
		mat.outer_radius = 1.0
		mat.inner_radius = 0.93
		_add(root, mat, red, Vector3(x, CELLAR, -5.5), Vector3.ZERO, Vector3(1, 0.3, 1))
	for spot: Vector3 in [Vector3(-9.2, 0.45, 6.9), Vector3(-8.1, 0.45, 7.2), Vector3(-9.0, 1.3, 7.0), Vector3(-9.3, 0.45, -7.2)]:
		_solid_box(root, Vector3(0.9, 0.85, 0.9), _wood, spot + Vector3.UP * CELLAR, Vector3(0, _rng.randf_range(-15, 15), 0))


func _book(root: Node3D, where: Vector3, tall: float, turn := 90.0) -> void:
	_add(root, BoxMesh.new(), _material(Color.from_hsv(_rng.randf(), 0.5, _rng.randf_range(0.25, 0.6))), where, Vector3(0, turn, _rng.randf_range(-6, 6)), Vector3(0.13, tall, 0.26))


## Every light in here burns low, so the corners stay dark. See also the fog in lair.tscn.
func _glow_light(parent: Node3D, where: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	return super(parent, where, color, energy * 0.6, reach)


func _flame(root: Node3D, where: Vector3, size: float) -> void:
	_add(root, _blob(), _material(Color(1.0, 0.65, 0.25), 3.5), where, Vector3.ZERO, Vector3(0.12, 0.22, 0.12) * size)


func _torch(root: Node3D, where: Vector3, turn := 0.0) -> void:
	var out := Vector3(0, 0, cos(turn))
	_add(root, _cone(0.07, 0.04, 0.6), _dark_wood, where + out * 0.18, Vector3(20 * out.z, 0, 0))
	_flame(root, where + out * 0.3 + Vector3.UP * 0.4, 1.7)
	_glow_light(root, where + out * 0.8 + Vector3.UP * 0.5, Color(1.0, 0.62, 0.3), 2.6, 8.0)
