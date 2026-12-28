@tool
class_name LairTavern
extends LairTower
## Deep in the forest: a tavern that somebody built round a living tree. Only the place is here. The games are in
## tavern.gd and the table_*.gd files.

const INN := Vector3(-50.0, 0, -58.0)  # the tree in the middle
const ROOM_SIZE := Vector2(20.0, 16.0)
const INN_CEILING := 4.7
const INN_DOOR := Vector2(-58.0, -56.0)  # from and to along z, in the east wall
const TAVERN_WAY: Array[Vector3] = [Vector3(-20, 0, -54), Vector3(-27, 0, -58.5), Vector3(-34, 0, -58.5), Vector3(-40.5, 0, -57)]
const CLEARING := Rect2(-62.0, -68.0, 27.0, 20.0)  # no trees here
const CLEARING_FLOOR := AABB(Vector3(-61.4, -1, -67.4), Vector3(26.4, 200, 18.8))
const BLACKJACK := Vector3(-56.2, 0, -62.6)  # the dealer stands behind it, to the north
const DICE := Vector3(-56.2, 0, -53.2)
const PIT := Vector3(-43.8, 0, -62.4)
const PIT_SIZE := 2.5
const PIT_FLOOR := 0.5
const TRACK_FROM := Vector3(-42.0, 0.95, -51.2)  # the snails go west
const TRACK_LONG := 10.4
const LANE := 0.42
const SINK := Vector3(-59.3, 0, -57.6)
const MUGS: Array[Vector3] = [Vector3(-47.85, 1.2, -56.0), Vector3(-48.6, 1.2, -55.2)]

var drinkers: Array[MageModel] = []


func _tavern(root: Node3D) -> void:
	var before := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 31
	_way_there(root)
	_shell(root)
	_tree_bar(root)
	_hearth(root)
	_tables(root)
	_pit(root)
	_snail_track(root)
	_scullery(root)
	_clientele(root)
	_rng = before


static func in_tavern(at: Vector3) -> bool:
	return absf(at.x - INN.x) < ROOM_SIZE.x / 2.0 and absf(at.z - INN.z) < ROOM_SIZE.y / 2.0 and at.y < INN_CEILING + 0.4 and at.y > -1.0


## Crooked lanterns lead you there.
func _way_there(root: Node3D) -> void:
	var dirt: Array[Transform3D] = []
	for i in TAVERN_WAY.size() - 1:
		var long := TAVERN_WAY[i].distance_to(TAVERN_WAY[i + 1])
		for k in int(long / 0.7):
			var at := TAVERN_WAY[i].lerp(TAVERN_WAY[i + 1], (k + 0.5) / int(long / 0.7))
			dirt.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(_rng.randf_range(0.8, 1.1), 1, 0.85)), at + Vector3.DOWN * 0.03))
	_scatter(root, _cone(1.0, 1.1, 0.04, 8), _material(Color(0.22, 0.17, 0.15)), dirt)
	var colors: Array[Color] = [Color(1.0, 0.6, 0.25), Color(1.0, 0.4, 0.3), Color(1.0, 0.75, 0.3), Color(0.95, 0.5, 0.75)]
	for i in 4:
		var foot: Vector3 = [Vector3(-24.0, 0, -58.2), Vector3(-29.0, 0, -57.0), Vector3(-33.0, 0, -60.2), Vector3(-37.8, 0, -55.6)][i]
		var lean := 9.0 if i % 2 else -11.0
		_add(root, _cone(0.05, 0.09, 2.6, 5), _dark_wood, foot + Vector3.UP * 1.25, Vector3(lean * 0.5, 0, lean))
		var top := foot + Vector3(-sin(deg_to_rad(lean)) * 2.5, 2.35, 0)
		_add(root, _cone(0.05, 0.22, 0.16, 6), _dark_wood, top)
		_add(root, _blob(), _material(colors[i], 2.6), top + Vector3.DOWN * 0.24, Vector3.ZERO, Vector3(0.3, 0.38, 0.3))
		_glow_light(root, top + Vector3.DOWN * 0.4, colors[i], 3.4, 6.5)
	# Bushes where the clearing ends
	var bushes: Array[Transform3D] = []
	for i in 44:
		var at := Vector3(CLEARING.end.x - i * 1.25, 0, CLEARING.end.y - 0.4) if i < 22 else Vector3(CLEARING.end.x - (i - 22) * 1.25, 0, CLEARING.position.y + 0.4)
		var size := _rng.randf_range(1.5, 2.5)
		bushes.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, 0)).scaled_local(Vector3.ONE * size), at + Vector3.UP * size * 0.3))
	_scatter(root, _blob(), _material(Color(0.07, 0.13, 0.12)), bushes)
	for z: float in [CLEARING.position.y + 0.4, CLEARING.end.y - 0.4]:
		var hedge := BoxShape3D.new()
		hedge.size = Vector3(CLEARING.size.x, 5.0, 0.9)
		_collider(root, hedge, Vector3(CLEARING.get_center().x, 2.5, z))
	bushes.clear()
	for i in 17:  # and behind the inn
		var size := _rng.randf_range(1.6, 2.5)
		bushes.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, 0)).scaled_local(Vector3.ONE * size), Vector3(CLEARING.position.x, size * 0.3, CLEARING.position.y + i * 1.25)))
	_scatter(root, _blob(), _material(Color(0.07, 0.13, 0.12)), bushes)
	var back := BoxShape3D.new()
	back.size = Vector3(0.9, 5.0, CLEARING.size.y)
	_collider(root, back, Vector3(CLEARING.position.x, 2.5, CLEARING.get_center().y))


func _shell(root: Node3D) -> void:
	var half := ROOM_SIZE / 2.0
	var plaster := _material(Color(0.5, 0.37, 0.22))
	var planks := ShaderMaterial.new()
	planks.shader = preload("res://shaders/blocks.gdshader")
	planks.set_shader_parameter("color", Color(0.36, 0.23, 0.15))
	planks.set_shader_parameter("gap", Color(0.12, 0.07, 0.06))
	planks.set_shader_parameter("size", Vector2(2.6, 0.36))
	var tiles := ShaderMaterial.new()
	tiles.shader = preload("res://shaders/shingles.gdshader")
	var box := BoxMesh.new()
	_solid_box(root, Vector3(ROOM_SIZE.x + 0.4, 0.3, ROOM_SIZE.y + 0.4), planks, INN + Vector3.DOWN * 0.13)
	_solid_box(root, Vector3(ROOM_SIZE.x, 0.3, ROOM_SIZE.y), planks, INN + Vector3.UP * (INN_CEILING + 0.15))
	# Walls: plaster between crooked timber
	var high := INN_CEILING + 0.6
	for side: float in [-1.0, 1.0]:
		_solid_box(root, Vector3(ROOM_SIZE.x + 0.8, high, 0.4), plaster, INN + Vector3(0, high / 2.0 - 0.3, (half.y + 0.2) * side))
	_solid_box(root, Vector3(0.4, high, ROOM_SIZE.y), plaster, INN + Vector3(-half.x - 0.2, high / 2.0 - 0.3, 0))
	var east := INN.x + half.x + 0.2
	var from := INN.z - half.y
	var to := INN.z + half.y
	_solid_box(root, Vector3(0.4, high, INN_DOOR.x - from), plaster, Vector3(east, high / 2.0 - 0.3, (from + INN_DOOR.x) / 2.0))
	_solid_box(root, Vector3(0.4, high, to - INN_DOOR.y), plaster, Vector3(east, high / 2.0 - 0.3, (to + INN_DOOR.y) / 2.0))
	_solid_box(root, Vector3(0.4, high - 2.9, INN_DOOR.y - INN_DOOR.x), plaster, Vector3(east, 2.6 + (high - 2.9) / 2.0, (INN_DOOR.x + INN_DOOR.y) / 2.0))
	for x in 7:
		for side: float in [-1.0, 1.0]:
			_add(root, box, _dark_wood, INN + Vector3(-half.x + x * ROOM_SIZE.x / 6.0, high / 2.0 - 0.3, (half.y + 0.2) * side), Vector3(0, 0, _rng.randf_range(-1.5, 1.5)), Vector3(0.32, high, 0.56))
			if x < 6 and x % 2 == (0 if side > 0.0 else 1):
				_add(root, box, _dark_wood, INN + Vector3(-half.x + (x + 0.5) * ROOM_SIZE.x / 6.0, 1.3, (half.y + 0.2) * side), Vector3(0, 0, 39 if x % 4 < 2 else -39), Vector3(0.22, 3.4, 0.5))
	for z in 6:
		for side: float in [-1.0, 1.0]:
			var at := INN + Vector3((half.x + 0.2) * side, high / 2.0 - 0.3, -half.y + z * ROOM_SIZE.y / 5.0)
			if side > 0.0 and at.z > INN_DOOR.x - 0.2 and at.z < INN_DOOR.y + 0.2:
				continue
			_add(root, box, _dark_wood, at, Vector3(_rng.randf_range(-1.5, 1.5), 0, 0), Vector3(0.56, high, 0.32))
	for y: float in [0.1, 2.6, INN_CEILING - 0.1]:
		for side: float in [-1.0, 1.0]:
			_add(root, box, _dark_wood, INN + Vector3(0, y, (half.y + 0.2) * side), Vector3.ZERO, Vector3(ROOM_SIZE.x + 0.9, 0.26, 0.52))
			if side < 0.0 or y > 2.0:
				_add(root, box, _dark_wood, INN + Vector3((half.x + 0.2) * side, y + (0.2 if side > 0.0 and y < 3.0 else 0.0), 0), Vector3.ZERO, Vector3(0.52, 0.26, ROOM_SIZE.y + 0.8))
	for x in 5:
		_add(root, box, _dark_wood, INN + Vector3(-8.0 + x * 4.0, INN_CEILING - 0.2, 0), Vector3(0, 0, 0), Vector3(0.34, 0.42, ROOM_SIZE.y))
	# Door posts, and a lamp above
	for z: float in [INN_DOOR.x, INN_DOOR.y]:
		_add(root, box, _wood, Vector3(east, 1.35, z), Vector3(_rng.randf_range(-2, 2), 0, 0), Vector3(0.7, 2.75, 0.26))
	_add(root, box, _wood, Vector3(east, 2.75, (INN_DOOR.x + INN_DOOR.y) / 2.0), Vector3(2, 0, 0), Vector3(0.75, 0.3, 2.7))
	# Windows glow into the wood
	var warm := _material(Color(1.0, 0.62, 0.25), 1.5)
	for spot: Array in [[Vector3(east + 0.02, 1.9, -62.8), 90.0], [Vector3(east + 0.02, 1.9, -52.6), 90.0], [Vector3(-45.0, 1.9, to + 0.22), 0.0], [Vector3(-55.0, 1.9, to + 0.22), 0.0]]:
		var pane := Node3D.new()
		pane.position = spot[0]
		pane.rotation_degrees.y = spot[1]
		root.add_child(pane)
		_add(pane, box, _dark_wood, Vector3.ZERO, Vector3(0, 0, 2), Vector3(1.7, 1.3, 0.5))
		_add(pane, box, warm, Vector3.ZERO, Vector3(0, 0, 2), Vector3(1.45, 1.05, 0.56))
		for k: float in [-0.36, 0.0, 0.36]:
			_add(pane, box, _dark_wood, Vector3(k, 0, 0), Vector3(0, 0, 2 + 45 * signf(k)), Vector3(0.05, 1.2, 0.6))
		_glow_light(pane, Vector3(0, 0, 1.3), Color(1.0, 0.6, 0.28), 2.2, 5.0)
	# A roof with a sag in it, a crooked chimney
	for side: float in [1.0, -1.0]:
		for part: Array in [[-5.4, 11.4, 2.4], [5.4, 11.4, -2.4]]:
			_solid_box(root, Vector3(part[1], 0.34, 10.6), tiles, INN + Vector3(part[0], INN_CEILING + 3.0, 4.3 * side), Vector3(37 * side, 0, part[2]))
		_add(root, PrismMesh.new(), plaster, INN + Vector3((half.x + 0.05) * side, INN_CEILING + 3.0, 0), Vector3(0, 90, 0), Vector3(15.6, 5.4, 0.4))
		_add(root, box, _dark_wood, INN + Vector3((half.x + 0.1) * side, INN_CEILING + 2.2, 0), Vector3.ZERO, Vector3(0.5, 4.6, 0.3))
	_solid_box(root, Vector3(1.3, 6.0, 1.3), _stone, INN + Vector3(6.6, INN_CEILING + 4.2, -5.6), Vector3(0, 8, 5))
	_solid_box(root, Vector3(1.0, 1.8, 1.0), _stone, INN + Vector3(6.1, INN_CEILING + 7.8, -5.6), Vector3(3, 20, -7))
	var smoke := SpellLooks._spray(SpellLooks._ball(), [Color(0.4, 0.4, 0.5, 0.0), Color(0.4, 0.4, 0.5, 0.13), Color(0.4, 0.4, 0.5, 0.0)], 14, 7.0, 0.8, 0.5, 1.0, Vector3(0.15, 0.1, 0), true)
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.position = INN + Vector3(6.1, INN_CEILING + 9.2, -5.6)
	smoke.preprocess = 7.0
	root.add_child(smoke)
	# The sign over the door: a hen with a hat on
	var arm := Vector3(east + 0.9, 3.7, INN_DOOR.y + 0.7)
	_add(root, box, _dark_wood, arm + Vector3.UP * 0.75, Vector3.ZERO, Vector3(1.9, 0.12, 0.12))
	var board := Node3D.new()
	board.position = arm
	board.rotation_degrees = Vector3(0, 0, 4)
	root.add_child(board)
	_add(board, _cone(0.72, 0.72, 0.1, 9), _wood, Vector3.ZERO, Vector3(90, 0, 0))
	for side: float in [-1.0, 1.0]:
		var pale := _material(Color(0.95, 0.9, 0.75), 0.45)
		_add(board, _blob(), pale, Vector3(-0.05, -0.12, 0.07 * side), Vector3.ZERO, Vector3(0.62, 0.46, 0.06))
		_add(board, _blob(), pale, Vector3(0.22, 0.14, 0.07 * side), Vector3.ZERO, Vector3(0.24, 0.32, 0.06))
		_add(board, _cone(0.0, 0.12, 0.3, 5), pale, Vector3(-0.38, 0.05, 0.07 * side), Vector3(0, 0, 40), Vector3(1, 1, 0.3))
		_add(board, _cone(0.0, 0.05, 0.16, 4), _material(Color(1.0, 0.6, 0.2), 0.6), Vector3(0.39, 0.13, 0.07 * side), Vector3(0, 0, -90))
		_add(board, _cone(0.0, 0.17, 0.34, 6), _material(Color(0.6, 0.3, 0.9), 0.7), Vector3(0.22, 0.43, 0.07 * side), Vector3(0, 0, -8), Vector3(1, 1, 0.3))
	_glow_light(root, arm + Vector3(0.6, -0.4, 0), Color(1.0, 0.65, 0.32), 3.4, 6.5)
	# Barrels and logs outside
	for spot: Vector3 in [Vector3(-38.9, 0, -59.6), Vector3(-39.0, 0, -60.7), Vector3(-38.8, 1.05, -60.1)]:
		_keg(root, spot)


func _keg(root: Node3D, foot: Vector3, size := 1.0) -> void:
	var keg := Node3D.new()
	keg.position = foot
	keg.scale = Vector3.ONE * size
	keg.rotation_degrees.y = _rng.randf_range(0, 90)
	root.add_child(keg)
	_add(keg, _cone(0.36, 0.45, 0.52, 10), _wood, Vector3(0, 0.78, 0))
	_add(keg, _cone(0.45, 0.36, 0.52, 10), _wood, Vector3(0, 0.26, 0))
	for y: float in [0.18, 0.52, 0.86]:
		_add(keg, _cone(0.45 if y == 0.52 else 0.42, 0.45 if y == 0.52 else 0.42, 0.06, 10), _stone, Vector3(0, y, 0))
	_collider(root, _tube_shape(0.44 * size, 1.04 * size), foot + Vector3.UP * 0.52 * size)


func _tree_bar(root: Node3D) -> void:
	var bark := _material(Color(0.27, 0.18, 0.15))
	_add(root, _cone(0.85, 1.25, INN_CEILING + 0.2, 11), bark, INN + Vector3.UP * INN_CEILING / 2.0)
	_collider(root, _tube_shape(1.1, INN_CEILING), INN + Vector3.UP * INN_CEILING / 2.0)
	for i in 7:  # roots, and ribs in the bark
		var angle := TAU * i / 7.0
		_add(root, _cone(0.1, 0.42, 1.9, 5), bark, INN + _on_circle(angle, 1.2) + Vector3.UP * 0.35, Vector3(cos(angle) * 48, 0, -sin(angle) * 48))
		_add(root, _cone(0.13, 0.2, INN_CEILING, 5), bark, INN + _on_circle(angle + 0.4, 1.0) + Vector3.UP * INN_CEILING / 2.0, Vector3(cos(angle + 0.4) * -4, 0, sin(angle + 0.4) * 4))
	# It goes on through the roof
	_add(root, _cone(0.55, 0.85, 6.5, 9), bark, INN + Vector3.UP * (INN_CEILING + 3.6), Vector3(3, 0, -4))
	var leaves := _material(Color(0.1, 0.2, 0.16))
	for i in 5:
		var angle := TAU * i / 5.0
		_add(root, _cone(0.12, 0.36, 4.6, 6), bark, INN + _on_circle(angle, 1.7) + Vector3.UP * (INN_CEILING + 7.4), Vector3(cos(angle) * 48, 0, -sin(angle) * 48))
		_add(root, _blob(), leaves, INN + _on_circle(angle, 3.6) + Vector3.UP * (INN_CEILING + 9.4), Vector3(0, i * 40, 0), Vector3(5.4, 2.6, 5.0) * _rng.randf_range(0.85, 1.15))
	_add(root, _blob(), leaves, INN + Vector3.UP * (INN_CEILING + 11.0), Vector3.ZERO, Vector3(6.5, 3.2, 6.0))
	# Branches under the ceiling, with a lamp on each
	for i in 6:
		var angle := TAU * i / 6.0 + 0.3
		_add(root, _cone(0.05, 0.17, 3.4, 6), bark, INN + _on_circle(angle, 2.4) + Vector3.UP * 3.75, Vector3(cos(angle) * 76, 0, -sin(angle) * 76))
		var lamp := INN + _on_circle(angle, 3.7) + Vector3.UP * 3.35
		_add(root, _cone(0.012, 0.012, 0.8, 4), _dark_wood, lamp + Vector3.UP * 0.45)
		var color: Color = [Color(1.0, 0.62, 0.25), Color(1.0, 0.45, 0.3), Color(1.0, 0.78, 0.35)][i % 3]
		_add(root, _blob(), _material(color, 2.6), lamp, Vector3.ZERO, Vector3(0.28, 0.36, 0.28))
		if i % 2 == 0:
			_glow_light(root, lamp + _on_circle(angle, 0.5) + Vector3.DOWN * 0.3, color, 4.2, 8.5)
	# The bar goes round it, with a gap for whoever serves
	for i in 12:
		if i == 9:
			continue
		var angle := TAU * i / 12.0
		var at := INN + _on_circle(angle, 2.75)
		_solid_box(root, Vector3(1.5, 1.05, 0.34), _dark_wood, at + Vector3.UP * 0.52, Vector3(0, rad_to_deg(angle), 0))
		_add(root, BoxMesh.new(), _wood, at + Vector3.UP * 1.1, Vector3(0, rad_to_deg(angle), 0), Vector3(1.62, 0.11, 0.75))
		_add(root, _cone(0.03, 0.03, 1.5, 5), _material(Color(0.7, 0.5, 0.25)), INN + _on_circle(angle, 3.05) + Vector3.UP * 0.28, Vector3(0, rad_to_deg(angle), 90))
	for i in 5:  # stools
		var at := INN + _on_circle(TAU * (i * 2 + 0.5) / 12.0 + 0.15, 3.75)
		_add(root, _cone(0.27, 0.24, 0.1, 9), _wood, at + Vector3.UP * 0.62)
		_add(root, _cone(0.05, 0.2, 0.6, 6), _dark_wood, at + Vector3.UP * 0.3)
	var glass: Array[Color] = [Color(0.3, 0.9, 0.5), Color(1.0, 0.5, 0.2), Color(0.6, 0.4, 1.0), Color(0.95, 0.3, 0.45), Color(0.3, 0.75, 1.0)]
	for level in 2:  # bottles against the trunk
		for i in 14:
			var angle := TAU * i / 14.0 + level * 0.2
			var at := INN + _on_circle(angle, 1.32) + Vector3.UP * (1.65 + level * 0.62)
			var tall := _rng.randf_range(0.2, 0.34)
			_add(root, _cone(0.05, 0.075, tall, 6), _material(glass[_rng.randi() % 5], 0.7), at + Vector3.UP * tall / 2.0)
			_add(root, _cone(0.025, 0.03, 0.1, 5), _dark_wood, at + Vector3.UP * (tall + 0.04))
		_add(root, _cone(1.46, 1.42, 0.05, 14), _wood, INN + Vector3.UP * (1.63 + level * 0.62))


func _hearth(root: Node3D) -> void:
	var at := Vector3(INN.x, 0, INN.z - ROOM_SIZE.y / 2.0)
	for side: float in [-1.0, 1.0]:
		_solid_box(root, Vector3(0.6, 1.9, 0.9), _stone, at + Vector3(1.4 * side, 0.95, 0.4), Vector3(0, 0, 2 * side))
	_solid_box(root, Vector3(3.8, 0.4, 1.1), _stone, at + Vector3(0, 2.05, 0.5), Vector3(0, 0, -1.5))
	_add(root, BoxMesh.new(), _stone, at + Vector3(0, 3.5, 0.35), Vector3.ZERO, Vector3(2.0, 2.7, 0.7))
	_add(root, BoxMesh.new(), _material(Color(0.04, 0.02, 0.03)), at + Vector3(0, 0.95, 0.06), Vector3.ZERO, Vector3(2.3, 1.9, 0.06))
	for i in 3:
		_add(root, _cone(0.1, 0.11, 1.3, 6), _dark_wood, at + Vector3(0, 0.15 + 0.12 * (i % 2), 0.4 + i * 0.12), Vector3(0, i * 30 - 30, 90))
	for i in 6:
		_add(root, _cone(0.0, 0.16, 0.5 + 0.25 * (i % 3), 5), _material(Color(1.0, 0.55, 0.15), 2.8), at + Vector3(-0.5 + i * 0.2, 0.5, 0.45), Vector3(0, 0, (i - 2.5) * 5))
	_glow_light(root, at + Vector3(0, 1.0, 1.5), Color(1.0, 0.5, 0.2), 6.0, 9.0)
	# Over it, the antlers of something that did not have antlers
	var horn := _material(Color(0.75, 0.68, 0.52))
	for side: float in [-1.0, 1.0]:
		for k in 4:
			_add(root, _cone(0.02, 0.06, 0.6, 5), horn, at + Vector3((0.25 + 0.2 * k) * side, 3.1 + 0.22 * k, 0.85), Vector3(0, 0, (-50 + 22 * k) * side))
	_add(root, _blob(), _material(Color(0.4, 0.3, 0.24)), at + Vector3(0, 2.95, 0.95), Vector3.ZERO, Vector3(0.42, 0.55, 0.5))


## The felt and the wood. Cards and cups are put on them by whoever deals.
func _tables(root: Node3D) -> void:
	var felt := _material(Color(0.06, 0.2, 0.14))
	var brass := _material(Color(0.72, 0.52, 0.24))
	# Blackjack: half a moon, round towards the players
	var top := CylinderShape3D.new()
	top.radius = 1.7
	top.height = 0.95
	_add(root, _cone(1.75, 1.75, 0.12, 22), _wood, BLACKJACK + Vector3.UP * 0.9)
	_add(root, _cone(1.62, 1.62, 0.02, 22), felt, BLACKJACK + Vector3.UP * 0.965)
	_add(root, _cone(0.25, 0.5, 0.85, 8), _dark_wood, BLACKJACK + Vector3.UP * 0.42)
	for i in 14:
		_add(root, _blob(), brass, BLACKJACK + _on_circle(TAU * i / 14.0, 1.76) + Vector3.UP * 0.9, Vector3.ZERO, Vector3.ONE * 0.07)
	_collider(root, top, BLACKJACK + Vector3.UP * 0.475)
	# Dice: an old round table, scratched by everyone who lost here
	_add(root, _cone(1.45, 1.4, 0.12, 9), _dark_wood, DICE + Vector3.UP * 0.9)
	_add(root, _cone(1.25, 1.25, 0.02, 9), _material(Color(0.22, 0.09, 0.09)), DICE + Vector3.UP * 0.965)
	_add(root, _cone(0.2, 0.45, 0.85, 6), _wood, DICE + Vector3.UP * 0.42)
	_collider(root, _tube_shape(1.4, 0.95), DICE + Vector3.UP * 0.475)
	for spot: Vector3 in [BLACKJACK, DICE]:  # a lamp hangs low over each
		_add(root, _cone(0.012, 0.012, 1.6, 4), _dark_wood, spot + Vector3.UP * 3.8)
		_add(root, _cone(0.08, 0.5, 0.3, 10), _material(Color(0.16, 0.34, 0.26)), spot + Vector3.UP * 2.95)
		_add(root, _blob(), _material(Color(1.0, 0.82, 0.5), 2.6), spot + Vector3.UP * 2.8, Vector3.ZERO, Vector3.ONE * 0.24)
		_glow_light(root, spot + Vector3.UP * 2.5, Color(1.0, 0.78, 0.48), 4.4, 5.5)
	_add(root, _cone(2.7, 2.7, 0.02, 20), _material(Color(0.34, 0.12, 0.16)), DICE + Vector3.UP * 0.03)
	_add(root, _cone(2.9, 2.9, 0.02, 20), _material(Color(0.1, 0.2, 0.22)), BLACKJACK + Vector3.UP * 0.03)


## Where the chickens settle things.
func _pit(root: Node3D) -> void:
	_add(root, _cone(PIT_SIZE, PIT_SIZE, 0.05, 20), _material(Color(0.6, 0.47, 0.28)), PIT + Vector3.UP * (PIT_FLOOR - 0.02))
	_solid_box(root, Vector3(4.2, PIT_FLOOR - 0.1, 4.2), _dark_wood, PIT + Vector3.UP * (PIT_FLOOR - 0.1) / 2.0)
	for i in 40:
		_add(root, BoxMesh.new(), _material(Color(0.8, 0.65, 0.32)), PIT + _on_circle(_rng.randf() * TAU, sqrt(_rng.randf()) * 2.2) + Vector3.UP * (PIT_FLOOR + 0.02), Vector3(0, _rng.randf() * 180, _rng.randf_range(-12, 12)), Vector3(_rng.randf_range(0.2, 0.5), 0.02, 0.03))
	for i in 18:
		var angle := TAU * i / 18.0
		var at := PIT + _on_circle(angle, PIT_SIZE + 0.1)
		var tall := _rng.randf_range(0.78, 0.92)
		_solid_box(root, Vector3(0.84, tall, 0.12), _wood if i % 3 else _dark_wood, at + Vector3.UP * tall / 2.0, Vector3(0, rad_to_deg(angle), _rng.randf_range(-3, 3)))
	_add(root, _cone(0.012, 0.012, 1.2, 4), _dark_wood, PIT + Vector3.UP * 4.1)
	_add(root, _cone(0.1, 0.7, 0.34, 10), _dark_wood, PIT + Vector3.UP * 3.45)
	_add(root, _blob(), _material(Color(1.0, 0.8, 0.45), 2.8), PIT + Vector3.UP * 3.25, Vector3.ZERO, Vector3.ONE * 0.34)
	_glow_light(root, PIT + Vector3.UP * 2.9, Color(1.0, 0.76, 0.45), 6.0, 6.5)


func _snail_track(root: Node3D) -> void:
	var middle := TRACK_FROM + Vector3(-TRACK_LONG / 2.0, 0, 0)
	var wide := LANE * 4.0
	_solid_box(root, Vector3(TRACK_LONG + 1.4, 0.14, wide + 0.2), _dark_wood, middle + Vector3.DOWN * 0.08)
	_solid_box(root, Vector3(TRACK_LONG + 1.2, 0.8, wide - 0.4), _wood, middle + Vector3.DOWN * 0.55)
	var dirt := _material(Color(0.33, 0.24, 0.16))
	var moss := _material(Color(0.2, 0.36, 0.18))
	for lane in 4:
		var z := TRACK_FROM.z + (lane - 1.5) * LANE
		_add(root, BoxMesh.new(), dirt if lane % 2 else moss, Vector3(middle.x, TRACK_FROM.y, z), Vector3.ZERO, Vector3(TRACK_LONG + 1.2, 0.03, LANE - 0.03))
	for i in 12:  # the line that matters
		_add(root, BoxMesh.new(), _material(Color(0.9, 0.88, 0.8) if (i + i / 6) % 2 else Color(0.06, 0.05, 0.07)), TRACK_FROM + Vector3(-TRACK_LONG + 0.09 * (1 if i < 6 else -1), 0.02, (i % 6 - 2.5) * wide / 6.0), Vector3.ZERO, Vector3(0.17, 0.02, wide / 6.0))
	for end: float in [0.45, -TRACK_LONG + 0.0]:
		for side: float in [-1.0, 1.0]:
			_add(root, _cone(0.05, 0.06, 1.5, 6), _dark_wood, TRACK_FROM + Vector3(end, 0.7, (wide / 2.0 + 0.1) * side))
		_add(root, BoxMesh.new(), _material(Color(0.65, 0.16, 0.14)), TRACK_FROM + Vector3(end, 1.4, 0), Vector3.ZERO, Vector3(0.05, 0.34, wide + 0.2))
	_add(root, _cone(0.012, 0.012, 1.2, 4), _dark_wood, middle + Vector3.UP * 3.0)
	_add(root, _blob(), _material(Color(0.7, 1.0, 0.5), 2.2), middle + Vector3.UP * 2.35, Vector3.ZERO, Vector3.ONE * 0.28)
	_glow_light(root, middle + Vector3(3.6, 1.7, -0.9), Color(0.95, 0.9, 0.6), 4.6, 6.0)
	_glow_light(root, middle + Vector3(-2.0, 1.7, -0.9), Color(0.95, 0.85, 0.6), 4.2, 6.5)


## For whoever cannot pay.
func _scullery(root: Node3D) -> void:
	_solid_box(root, Vector3(1.1, 0.9, 2.6), _stone, SINK + Vector3.UP * 0.45)
	_add(root, BoxMesh.new(), _material(Color(0.35, 0.65, 0.75), 0.35), SINK + Vector3(0, 0.91, -0.45), Vector3.ZERO, Vector3(0.8, 0.03, 1.3))
	for i in 9:
		_add(root, _blob(), _material(Color(0.9, 0.95, 1.0), 0.25), SINK + Vector3(_rng.randf_range(-0.35, 0.35), 0.94, -0.45 + _rng.randf_range(-0.55, 0.55)), Vector3.ZERO, Vector3.ONE * _rng.randf_range(0.1, 0.26))
	_add(root, _cone(0.04, 0.05, 0.6, 6), _material(Color(0.5, 0.36, 0.2)), SINK + Vector3(-0.42, 1.2, -0.45))
	_add(root, BoxMesh.new(), _wood, SINK + Vector3(-0.35, 2.0, 0), Vector3.ZERO, Vector3(0.35, 0.07, 2.6))
	_glow_light(root, SINK + Vector3(0.9, 2.0, 0), Color(1.0, 0.7, 0.4), 2.2, 4.5)


func _clientele(root: Node3D) -> void:
	for who: Array in [
			[2, {"animal": "goat", "hat": "", "extra": "beard"}, Vector3(-50.6, 0, -56.1), PI],  # behind the bar
			[1, {"animal": "bug", "hat": "top_hat"}, Vector3(-52.9, 0, -60.6), -2.3],
			[4, {"animal": "wolf", "cape": "", "hat": "wizard"}, Vector3(-47.0, 0, -59.9), 1.05]]:
		var guest := MageModel.new()
		guest.build(who[0], Outfits.clean(who[1]))
		guest.position = who[2]
		guest.rotation.y = who[3]
		root.add_child(guest)
		drinkers.append(guest)
	drinkers[0].position = INN + Vector3(1.05, 0, 1.55)
	drinkers[0].rotation.y = PI + 0.6
	drinkers[1].position = INN + Vector3(-3.6, 0, -1.2)
	drinkers[1].rotation.y = PI * 1.5
	drinkers[2].position = INN + Vector3(-1.7, 0, -3.45)
	drinkers[2].rotation.y = PI - 0.45
