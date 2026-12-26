@tool
class_name Lair
extends Arena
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
## The reading room, through the other doorway.
const READING := Rect2(-12.4, 8.4, 9.0, 8.0)
const READING_DOOR := Vector2(-8.4, -6.6)
const DESK := Vector3(-7.9, 0, 13.6)
## Inviting a friend: a fire that calls them, and a slate for addresses.
const BEACON := Vector3(-4.2, 0, -6.7)
const SLATE := Vector3(0, 1.62, -6.95)
const RUN := 8.1  # length of the ramp along the ground

## Where to stand, what it opens, and the name you see up close. The emblem on top is in _emblem.
const PORTALS: Array[Dictionary] = [
	{"where": Vector3(-6.3, 0, -7.4), "turn": 0.0, "to": "duel 0", "name": "Moon Ring", "color": Color(0.55, 0.4, 1.0)},
	{"where": Vector3(-2.1, 0, -7.4), "turn": 0.0, "to": "online", "name": "Play a friend", "color": Color(1.0, 0.6, 0.2)},
	{"where": Vector3(2.1, 0, -7.4), "turn": 0.0, "to": "duel 2", "name": "High Moon", "color": Color(1.0, 0.36, 0.22)},
	{"where": Vector3(6.3, 0, -7.4), "turn": 0.0, "to": "duel 1", "name": "Witchwood", "color": Color(0.3, 1.0, 0.55)},
	{"where": Vector3(-9.4, CELLAR, CAULDRON.z), "turn": 90.0, "to": "training", "name": "Practice", "color": Color(0.3, 0.8, 1.0)},
]

var dummies: Array[Vector3] = [Vector3(-5, CELLAR, -5.5), Vector3(0, CELLAR, -5.5), Vector3(5, CELLAR, -5.5)]
var shop: Array[WandStand] = []
var rack: Array[WandStand] = []
var wardrobe: Array[OutfitStand] = []
var mirror := SubViewport.new()  # what the mirror sees; the keeper turns it on when you are there
var slates: Array[Label3D] = []  # where the shops chalk up your coins
var beacon: Array[Node3D] = []  # what burns in the signal fire: one emblem for each arena
var beacon_fire := Node3D.new()
var brew: Array  # the cauldron's liquid and light
var pots: Array[Vector3] = [
	Vector3(9.3, 0, 7.4), Vector3(8.4, 0, 7.5), Vector3(-9.3, 0, -7.3), Vector3(-8.4, 0, -7.5), Vector3(-9.4, 0, 6.8),
	Vector3(4.2, 0, -7.5), Vector3(2.9, 0, 7.4), Vector3(6.5, 0, 7.5), Vector3(-5.6, 0, 7.4),
	Vector3(9.3, CELLAR, -7.4), Vector3(8.4, CELLAR, -7.5), Vector3(-7.4, CELLAR, -7.4), Vector3(-2.5, CELLAR, -7.5),
	Vector3(2.5, CELLAR, -7.5), Vector3(-4.0, CELLAR, 7.4), Vector3(-3.1, CELLAR, 7.5), Vector3(3.0, CELLAR, 7.5),
	Vector3(12.4, 0, 9.0), Vector3(11.6, 0, 8.9), Vector3(-2.4, 0, 9.0)]
## A few of these have a coin each time.
var loose_coins: Array[Vector3] = [
	Vector3(-5.5, 0, 3.2), Vector3(6.4, 0, -5.4), Vector3(-1.2, 0, 6.3), Vector3(5.4, 0, 6.6), Vector3(-4.2, 0, -6.2),
	Vector3(8.4, 0, -4.6), Vector3(8.8, CELLAR, 7.2), Vector3(-9.0, CELLAR, 1.0), Vector3(0.0, CELLAR, 5.6),
	Vector3(6.6, CELLAR, -7.2), Vector3(-7.4, CELLAR, -4.2), Vector3(5.6, CELLAR, 0.4),
	Vector3(11.0, 0, 15.8), Vector3(0.0, 0, 11.0)]

var _brick: ShaderMaterial
var _flags: ShaderMaterial
var _boards: ShaderMaterial
var _staff: Array[MageModel] = []
var _strays: Array[Node3D] = []  # books floating about


func _init() -> void:
	item_pairs = []
	prize = ""
	radius = 23.0
	floor_y = CELLAR
	spawns = [Vector3(0, 0, 2.6)]
	test_stands = []
	for i in 6:
		test_stands.append(Vector3(-8.0 + i * 2.4, CELLAR, 2.0))


func _process(delta: float) -> void:
	for mage in _staff:
		mage.animate(delta, Vector3.ZERO, false, false)
	for i in _strays.size():
		_strays[i].rotate_y(delta * (0.25 if i % 2 else -0.3))
		_strays[i].position.y += cos(Time.get_ticks_msec() / 900.0 + i * 2.0) * delta * 0.09


func _build(root: Node3D) -> void:
	_brick = _blocks(Color(0.36, 0.31, 0.42), Color(0.13, 0.1, 0.17), Vector2(0.95, 0.42))
	_flags = _blocks(Color(0.34, 0.33, 0.4), Color(0.12, 0.11, 0.16), Vector2(1.1, 1.1))
	_boards = _blocks(Color(0.42, 0.27, 0.19), Color(0.14, 0.08, 0.07), Vector2(3.2, 0.42))
	_rooms(root)
	_stairs(root)
	for portal in PORTALS:
		_portal(root, portal)
	_shop(root)
	_rack(root)
	_signal_fire(root)
	_furniture(root)
	brew = _cauldron(root, CAULDRON)
	_basement(root)
	_tailor(root)
	_reading_room(root)


func _blocks(color: Color, gap: Color, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blocks.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", gap)
	m.set_shader_parameter("size", size)
	return m


func _rooms(root: Node3D) -> void:
	# Outer walls run from the basement to the roof.
	var middle := (CEILING + CELLAR) / 2.0
	var tall := CEILING - CELLAR + 0.8
	for side: float in [1.0, -1.0]:
		_solid_box(root, Vector3(0.4, tall, HALF.y * 2.0 + 0.8), _brick, Vector3((HALF.x + 0.2) * side, middle, 0))
	_solid_box(root, Vector3(HALF.x * 2.0, tall, 0.4), _brick, Vector3(0, middle, -HALF.y - 0.2))
	# The back wall, in pieces round the two doorways.
	var bottom := middle - tall / 2.0
	var top := middle + tall / 2.0
	var pieces := [[-HALF.x, READING_DOOR.x, bottom, top], [READING_DOOR.y, DOOR.x, bottom, top], [DOOR.y, HALF.x, bottom, top]]
	for door: Vector2 in [READING_DOOR, DOOR]:
		pieces.append([door.x, door.y, bottom, -0.3])
		pieces.append([door.x, door.y, DOOR_TOP, top])
	for piece: Array in pieces:
		_solid_box(root, Vector3(piece[1] - piece[0], piece[3] - piece[2], 0.4), _brick, Vector3((piece[0] + piece[1]) / 2.0, (piece[2] + piece[3]) / 2.0, HALF.y + 0.2))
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
	for i in 6:
		shop.append(_stand(root, Vector3(-8.0, 0.95, -4.0 + 1.6 * i), -0.35))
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


## An iron basket beside the portal to your friends. Lit, it calls one; the emblem says where you will meet.
func _signal_fire(root: Node3D) -> void:
	var iron := _material(Color(0.12, 0.11, 0.14))
	for i in 3:
		_add(root, _cone(0.03, 0.03, 1.0), iron, BEACON + Vector3(sin(i * TAU / 3) * 0.17, 0.45, cos(i * TAU / 3) * 0.17), Vector3(cos(i * TAU / 3) * 14, 0, -sin(i * TAU / 3) * 14))
	_add(root, _cone(0.42, 0.24, 0.32, 8), iron, BEACON + Vector3.UP * 0.98)
	for i in 4:
		_add(root, _cone(0.05, 0.05, 0.55), _dark_wood, BEACON + Vector3.UP * 1.14, Vector3(72, i * 45, 0))
	_collider(root, _tube_shape(0.35, 1.2), BEACON + Vector3.UP * 0.6)
	beacon_fire.position = BEACON
	root.add_child(beacon_fire)
	for i in 5:
		_flame(beacon_fire, Vector3(sin(i * 2.5) * 0.2, 1.3 + 0.1 * (i % 3), cos(i * 2.5) * 0.2), 2.4)
	_glow_light(beacon_fire, Vector3(0, 1.9, 0.6), Color(1.0, 0.55, 0.2), 5.0, 9.0)
	for i in 3:
		var sign_ := Node3D.new()
		sign_.position = Vector3(0, 2.3, 0)
		beacon_fire.add_child(sign_)
		_emblem(sign_, "duel %d" % i)
		beacon.append(sign_)
	beacon_fire.hide()


## Wands you own but are not carrying.
func _rack(root: Node3D) -> void:
	_add(root, BoxMesh.new(), _wood, Vector3(9.85, 1.6, -4.8), Vector3.ZERO, Vector3(0.12, 1.9, 5.5))
	_add(root, BoxMesh.new(), _dark_wood, Vector3(9.72, 1.15, -4.8), Vector3.ZERO, Vector3(0.35, 0.09, 5.5))
	for i in 6:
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
	_mirror(root, Vector3(8.6, 1.5, ROOM.position.y))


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
	for x: float in [1.0]:
		_solid_box(root, Vector3(2.4, 3.0, 0.6), _dark_wood, Vector3(x, 1.5, 7.7))
		for level in 4:
			for i in 9:
				_book(root, Vector3(x - 0.96 + i * 0.24, 0.42 + level * 0.7, 7.38), _rng.randf_range(0.4, 0.55), 0.0)
	# Windows on a purple night
	for x: float in [-4.2, 4.2]:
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
