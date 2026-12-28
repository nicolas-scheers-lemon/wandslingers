@tool
class_name LairForest
extends LairTavern
## The forest behind the witch garden: a trail that loops past a circle of stones, a glade of giant
## mushrooms, a brook and a hollow tree. What moves in it is in woodland.gd.

const WOODS := Rect2(-36.0, -66.0, 42.0, 38.6)  # x, z, width, length
const WOODS_GATE := Vector2(-12.3, -9.7)  # from and to along x, in the garden's back fence
## The trail: from the gate, then a loop that comes back to its second point.
const TRAIL: Array[Vector3] = [Vector3(-11, 0, -26.8), Vector3(-11, 0, -32), Vector3(-18, 0, -37), Vector3(-24, 0, -45), Vector3(-20, 0, -54), Vector3(-9, 0, -57),
	Vector3(-1, 0, -51), Vector3(-2, 0, -44), Vector3(-4, 0, -38), Vector3(-11, 0, -32)]
const CIRCLE := Vector3(-25.5, 0, -45.5)
const GLADE := Vector3(-9.0, 0, -58.5)
const POOL := Vector3(-13.5, 0, -45.0)
const HOLLOW := Vector3(0.8, 0, -35.8)
const BROOK: Array[Vector3] = [Vector3(8, 0, -41.5), Vector3(2.5, 0, -44.8), Vector3(-2, 0, -44.2), Vector3(-7, 0, -46.5), Vector3(-13.5, 0, -45)]
## Mushrooms you can bounce on: where, how high the cap is, and how wide.
const BOUNCERS: Array[Array] = [[Vector3(-8.0, 0, -59.6), 0.9, 1.3], [Vector3(-11.6, 0, -60.8), 2.3, 1.5], [Vector3(-7.4, 0, -63.2), 3.9, 1.7], [Vector3(-13.6, 0, -57.6), 1.1, 1.2], [Vector3(-4.9, 0, -60.2), 1.6, 1.2]]

var eye_spots: Array[Vector3] = []  # where something may be looking at you
var trunks: Array[Vector3] = []


func _forest(root: Node3D) -> void:
	_plant_trees(root)
	_thicket(root)
	_trail(root)
	_undergrowth(root)
	_stone_circle(root)
	_mushroom_glade(root)
	_brook(root)
	_hollow_tree(root)


## How far a spot is from a line of points.
static func from_line(where: Vector3, line: Array[Vector3]) -> float:
	var best := INF
	for i in line.size() - 1:
		best = minf(best, Geometry3D.get_closest_point_to_segment(where, line[i], line[i + 1]).distance_to(where))
	return best


func _is_open(where: Vector3, room := 0.0) -> bool:
	return from_line(where, TRAIL) > 2.3 + room and from_line(where, TAVERN_WAY) > 2.3 + room and from_line(where, CLIFF_WAY) > 2.3 + room and from_line(where, BROOK) > 1.3 + room and where.distance_to(CIRCLE) > 5.8 + room and where.distance_to(GLADE) > 6.4 + room \
		and where.distance_to(POOL) > 2.8 + room and where.distance_to(HOLLOW) > 3.4 + room


## Hundreds of trees, drawn in a few strokes. Those you can reach are solid.
func _plant_trees(root: Node3D) -> void:
	var trunk: Array[Transform3D] = []
	var crook: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var needles: Array[Transform3D] = []
	var spots: Array[Vector3] = []
	for i in 2600:
		var margin := 13.0
		var where := Vector3(_rng.randf_range(WOODS.position.x - margin, WOODS.end.x + margin), 0, _rng.randf_range(WOODS.position.y - margin, WOODS.end.y - 0.4))
		var inside := WOODS.grow(-1.0).has_point(Vector2(where.x, where.z))
		if (inside and not _is_open(where)) or (not inside and WOODS.grow(1.2).has_point(Vector2(where.x, where.z))):
			continue
		if where.z > -30.0 and where.x > -22.0 and where.x < 0.5:  # keep off the garden's fence
			continue
		if CLEARING.grow(1.8).has_point(Vector2(where.x, where.z)) or not inside and minf(from_line(where, TAVERN_WAY), from_line(where, CLIFF_WAY)) < 3.4 or where.z < -80.0:
			continue
		where.y = LairCliffs.rise(where.z)
		var near := 2.5 if inside else 3.2
		if spots.any(func(s: Vector3) -> bool: return s.distance_squared_to(where) < near * near):
			continue
		spots.append(where)
		var made: Array[int] = [trunk.size(), crook.size(), leaves.size(), needles.size()]
		var size := _grow_tree(where, trunk, crook, leaves, needles)
		if _over_a_mushroom(leaves.slice(made[2]) + needles.slice(made[3])) or _over_a_mushroom(crook.slice(made[1])):
			trunk.resize(made[0])
			crook.resize(made[1])
			leaves.resize(made[2])
			needles.resize(made[3])
			continue
		if inside:
			trunks.append(where)
			_collider(root, _tube_shape(0.48 * size, 5.0), where + Vector3.UP * 2.5)
			if trunks.size() % 5 == 0:
				var way := Geometry3D.get_closest_point_to_segment(where, TRAIL[3], TRAIL[7]).direction_to(where)
				eye_spots.append(where - way.rotated(Vector3.UP, 0.9) * 0.85 * size + Vector3.UP * _rng.randf_range(0.5, 1.9))
	_draw_trees(root, trunk, crook, leaves, needles)


## Adds the parts of one tree, a fir or a bent old thing, and returns how big it is.
func _grow_tree(where: Vector3, trunk: Array[Transform3D], crook: Array[Transform3D], leaves: Array[Transform3D], needles: Array[Transform3D]) -> float:
	var size := _rng.randf_range(0.85, 1.6)
	var lean := Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), _rng.randf() * TAU, _rng.randf_range(-0.12, 0.12))).scaled_local(Vector3.ONE * size)
	var tree := Transform3D(lean, where)
	trunk.append(tree * Transform3D(Basis.IDENTITY, Vector3(0, 2, 0)))
	if _rng.randf() < 0.42:  # a fir
		trunk.append(tree * Transform3D(Basis.from_scale(Vector3(0.6, 1, 0.6)), Vector3(0, 5, 0)))
		for k in 4:
			var wide := 2.0 - 0.42 * k
			needles.append(tree * Transform3D(Basis.from_euler(Vector3(0, k * 0.7, 0)).scaled_local(Vector3(wide, 1.9, wide)), Vector3(0, 3.3 + k * 1.25, 0)))
	else:
		crook.append(tree * Transform3D(Basis.from_euler(Vector3(0, 0, -0.24)), Vector3(0.35, 5.3, 0)))
		crook.append(tree * Transform3D(Basis.from_euler(Vector3(0, 0, 0.84)).scaled_local(Vector3(0.7, 0.85, 0.7)), Vector3(-0.9, 4.6, 0)))
		for k in 4:
			var fat := _rng.randf_range(0.8, 1.25)
			leaves.append(tree * Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(3.2, 1.7, 3.0) * fat), Vector3(_rng.randf_range(-1.8, 1.8), _rng.randf_range(5.5, 7.6), _rng.randf_range(-1.8, 1.8))))
	return size


func _draw_trees(root: Node3D, trunk: Array[Transform3D], crook: Array[Transform3D], leaves: Array[Transform3D], needles: Array[Transform3D]) -> void:
	_scatter(root, _cone(0.28, 0.6, 4.0), _material(Color(0.15, 0.115, 0.14)), trunk)
	_scatter(root, _cone(0.12, 0.28, 3.0), _material(Color(0.15, 0.115, 0.14)), crook)
	_scatter(root, _blob(), _material(Color(0.075, 0.15, 0.15)), leaves)
	_scatter(root, _cone(0.0, 1.0, 1.0, 7), _material(Color(0.06, 0.16, 0.13)), needles)


## Whether any of these branches hangs where you bounce.
static func _over_a_mushroom(parts: Array) -> bool:
	for part: Transform3D in parts:
		var reach := maxf(part.basis.x.length(), part.basis.z.length()) * 0.5
		if part.basis.x.length() < 2.6:  # needles are cones, twice as wide as a blob of leaves
			reach *= 2.0
		for cap in BOUNCERS:
			if Vector2(part.origin.x - cap[0].x, part.origin.z - cap[0].z).length() < reach + cap[2]:
				return true
	return false


## Brambles all round, too thick to push through.
func _thicket(root: Node3D) -> void:
	var bushes: Array[Transform3D] = []
	var from := WOODS.position
	var to := WOODS.end
	for side: Array in [[Vector3(from.x, 0, from.y), Vector3(-2.0, 0, from.y)], [Vector3(2.0, 0, from.y), Vector3(to.x, 0, from.y)], [Vector3(from.x, 0, from.y), Vector3(from.x, 0, -60.6)], [Vector3(from.x, 0, -56.4), Vector3(from.x, 0, to.y)], [Vector3(to.x, 0, from.y), Vector3(to.x, 0, to.y)],
			[Vector3(from.x, 0, to.y), Vector3(-21.0, 0, to.y)], [Vector3(-0.6, 0, to.y), Vector3(to.x, 0, to.y)]]:
		var line: Vector3 = side[1] - side[0]
		var shape := BoxShape3D.new()
		shape.size = Vector3(maxf(0.8, absf(line.x)), 5.0, maxf(0.8, absf(line.z)))
		_collider(root, shape, side[0] + line / 2.0 + Vector3.UP * 2.5)
		var count := int(line.length() / 0.8)
		for i in count:
			var size := _rng.randf_range(1.4, 2.5)
			var where: Vector3 = side[0] + line * (i + 0.5) / count + Vector3(_rng.randf_range(-0.4, 0.4), size * 0.3, _rng.randf_range(-0.4, 0.4))
			bushes.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, 0)).scaled_local(Vector3(size, size * 0.85, size)), where))
	_scatter(root, _blob(), _material(Color(0.07, 0.13, 0.12)), bushes)


func _trail(root: Node3D) -> void:
	var dirt: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	for i in TRAIL.size() - 1:
		var length := TRAIL[i].distance_to(TRAIL[i + 1])
		var side := TRAIL[i].direction_to(TRAIL[i + 1]).cross(Vector3.UP)
		for k in int(length / 0.7):
			var at := TRAIL[i].lerp(TRAIL[i + 1], (k + 0.5) / int(length / 0.7)) + side * _rng.randf_range(-0.2, 0.2)
			var wide := _rng.randf_range(0.75, 1.05)
			dirt.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(wide, 1, wide * 0.85)), at + Vector3.DOWN * 0.03))
			if k % 3 == 0:  # little lights along the way
				var size := _rng.randf_range(0.6, 1.2)
				var spot := at + side * (1.25 if k % 2 else -1.25) + side * _rng.randf_range(-0.15, 0.15)
				stems.append(Transform3D(Basis.from_scale(Vector3.ONE * size), spot + Vector3.UP * 0.1 * size))
				caps.append(Transform3D(Basis.from_scale(Vector3.ONE * size), spot + Vector3.UP * 0.26 * size))
	_scatter(root, _cone(1.0, 1.1, 0.04, 8), _material(Color(0.19, 0.15, 0.17)), dirt)
	_scatter(root, _cone(0.03, 0.05, 0.26, 6), _material(Color(0.7, 0.65, 0.8)), stems)
	_scatter(root, _cone(0.02, 0.17, 0.14, 8), _material(Color(0.3, 0.95, 0.75), 1.4), caps)
	for lamp: Vector3 in [Vector3(-9.2, 0, -33.2), Vector3(-19.6, 0, -37.0), Vector3(-19.0, 0, -52.0), Vector3(-0.2, 0, -48.6)]:
		_lantern(root, lamp, _dark_wood)
		_collider(root, _tube_shape(0.13, 3.4), lamp + Vector3.UP * 1.7)


func _undergrowth(root: Node3D) -> void:
	var blades: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	for i in 2600:
		var where := Vector3(_rng.randf_range(WOODS.position.x, WOODS.end.x), 0, _rng.randf_range(WOODS.position.y, WOODS.end.y + 0.3))
		if from_line(where, TRAIL) < 1.0 or from_line(where, TAVERN_WAY) < 1.0 or from_line(where, CLIFF_WAY) < 0.8 or from_line(where, BROOK) < 0.9 or where.distance_to(POOL) < 2.3:
			continue
		if i % 9 == 0 and _is_open(where, -0.4):
			for k in 6:
				var turn := Basis.from_euler(Vector3(0, TAU * k / 6.0 + i, 0)) * Basis.from_euler(Vector3(0.95, 0, 0))
				ferns.append(Transform3D(turn.scaled_local(Vector3(1.0, _rng.randf_range(0.6, 1.0), 0.25)), where + turn.y * 0.35))
		else:
			var tall := _rng.randf_range(0.15, 0.5)
			var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
			blades.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), where + Vector3.UP * tall * 0.4))
	_scatter(root, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.14, 0.27, 0.24)), blades)
	_scatter(root, _cone(0.0, 0.17, 1.0, 4), _material(Color(0.11, 0.3, 0.2)), ferns)
	for log_: Array in [[Vector3(-15.2, 0.3, -40.4), 40.0], [Vector3(-26.0, 0.3, -56.0), 80.0], [Vector3(-3.6, 0.3, -53.8), -20.0]]:
		if from_line(log_[0], TRAIL) > 1.9:
			_add(root, _cone(0.32, 0.38, 3.0, 9), _dark_wood, log_[0], Vector3(90, log_[1], 0))
			_collider(root, _tube_shape(0.35, 3.0), log_[0], Vector3(90, log_[1], 0))


## Older than the house. Three pairs still carry their lintel.
func _stone_circle(root: Node3D) -> void:
	var moss := _material(Color(0.2, 0.33, 0.24))
	var glow := _material(Color(0.55, 0.65, 1.0), 1.5)
	for i in 9:
		if i == 1 or i == 2:  # the way in, from the trail
			continue
		var angle := TAU * i / 9.0
		var where := CIRCLE + _on_circle(angle, 4.4)
		var tall := 2.9 if i in [4, 5, 7, 8] else _rng.randf_range(1.5, 2.4)
		var turn := rad_to_deg(angle)
		_solid_box(root, Vector3(0.95, tall, 0.55), _stone, where + Vector3.UP * tall / 2.0, Vector3(_rng.randf_range(-3, 3), turn, _rng.randf_range(-3, 3)))
		_add(root, _blob(), moss, where + Vector3.UP * (tall - 0.05), Vector3(0, turn, 0), Vector3(0.95, 0.3, 0.6))
		var inner := CIRCLE + _on_circle(angle, 4.1) + Vector3.UP * tall * 0.6
		_add(root, BoxMesh.new(), glow, inner, Vector3(0, turn, 45), Vector3(0.22, 0.22, 0.05))
		_add(root, BoxMesh.new(), glow, inner + Vector3.DOWN * 0.42, Vector3(0, turn, 0), Vector3(0.05, 0.4, 0.05))
	for i: int in [4, 7]:
		_solid_box(root, Vector3(3.9, 0.45, 0.6), _stone, CIRCLE + _on_circle(TAU * (i + 0.5) / 9.0, 4.15) + Vector3.UP * 3.1, Vector3(0, rad_to_deg(TAU * (i + 0.5) / 9.0), 2))
	_solid_box(root, Vector3(1.9, 0.5, 1.0), _stone, CIRCLE + Vector3.UP * 0.25, Vector3(0, 35, 0))
	for size: float in [2.3, 2.1]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.05
		_add(root, ring, glow, CIRCLE, Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 5:
		var where := CIRCLE + _on_circle(TAU * i / 5.0, 2.2)
		_add(root, _cone(0.06, 0.08, 0.3), _material(Color(0.9, 0.85, 0.75)), where + Vector3.UP * 0.13)
		_add(root, _blob(), _material(Color(1.0, 0.7, 0.3), 3.0), where + Vector3.UP * 0.36, Vector3.ZERO, Vector3(0.09, 0.17, 0.09))
	_glow_light(root, CIRCLE + Vector3.UP * 1.6, Color(0.5, 0.62, 1.0), 4.5, 8.5)


func _mushroom_glade(root: Node3D) -> void:
	var pale := _material(Color(0.72, 0.68, 0.78))
	var shades: Array[Color] = [Color(0.95, 0.3, 0.4), Color(0.6, 0.35, 1.0), Color(0.25, 0.75, 1.0), Color(1.0, 0.55, 0.2), Color(0.95, 0.35, 0.8)]
	for i in BOUNCERS.size():
		var where: Vector3 = BOUNCERS[i][0]
		var tall: float = BOUNCERS[i][1]
		var wide: float = BOUNCERS[i][2]
		var color := shades[i]
		_add(root, _cone(wide * 0.2, wide * 0.32, tall, 9), pale, where + Vector3.UP * (tall / 2.0 - 0.1))
		_add(root, _cone(wide * 0.92, wide * 0.25, 0.3, 14), pale, where + Vector3.UP * (tall - 0.32))
		var cap := SphereMesh.new()
		cap.radial_segments = 16
		cap.rings = 4
		cap.is_hemisphere = true
		cap.height = 0.5
		_add(root, cap, _material(color, 0.75), where + Vector3.UP * (tall - 0.2), Vector3.ZERO, Vector3(wide * 2.0, 0.42, wide * 2.0))
		for k in 6:
			var spot := _on_circle(TAU * k / 6.0 + i, wide * (0.45 if k % 2 else 0.72))
			_add(root, _cone(0.14, 0.14, 0.05, 8), _material(Color(1.0, 0.96, 0.85), 0.8), where + spot + Vector3.UP * (tall - (0.02 if k % 2 else 0.07)), Vector3.ZERO, Vector3.ONE * _rng.randf_range(0.8, 1.4))
		_collider(root, _tube_shape(wide * 0.95, 0.35), where + Vector3.UP * (tall - 0.175))
		_collider(root, _tube_shape(wide * 0.3, tall), where + Vector3.UP * tall / 2.0)
		_glow_light(root, where + Vector3(0, maxf(0.7, tall - 0.7), 0.6), color, 2.6, 4.5)
	for i in 26:
		var size := _rng.randf_range(1.0, 3.2)
		var where := GLADE + _on_circle(_rng.randf() * TAU, _rng.randf_range(4.6, 6.6))
		if from_line(where, TRAIL) < 1.2:
			continue
		_add(root, _cone(0.03, 0.05, 0.26, 6), pale, where + Vector3.UP * 0.12 * size, Vector3.ZERO, Vector3.ONE * size)
		_add(root, _cone(0.02, 0.17, 0.14, 8), _material(shades[i % 5], 1.0), where + Vector3.UP * 0.28 * size, Vector3.ZERO, Vector3.ONE * size)


func _brook(root: Node3D) -> void:
	var water := _material(Color(0.08, 0.2, 0.3), 0.5)
	for i in BROOK.size() - 1:
		var way := BROOK[i + 1] - BROOK[i]
		_add(root, BoxMesh.new(), water, (BROOK[i] + BROOK[i + 1]) / 2.0 + Vector3.DOWN * 0.03, Vector3(0, rad_to_deg(atan2(-way.z, way.x)), 0), Vector3(way.length() + 0.4, 0.04, 1.3))
		_add(root, _cone(0.68, 0.68, 0.04, 10), water, BROOK[i] + Vector3.DOWN * 0.031)
		for k in int(way.length() / 0.8):
			for side: float in [-1.0, 1.0]:
				var where := BROOK[i] + way * (k + _rng.randf()) / int(way.length() / 0.8) + way.normalized().cross(Vector3.UP) * side * _rng.randf_range(0.7, 0.9)
				if from_line(where, TRAIL) > 1.0:
					_add(root, _blob(), _stone, where, Vector3(0, k * 50, 0), Vector3(0.5, 0.26, 0.4) * _rng.randf_range(0.7, 1.3))
	_add(root, _cone(2.2, 2.2, 0.04, 18), water, POOL + Vector3.DOWN * 0.028)
	for i in 16:
		_add(root, _blob(), _stone, POOL + _on_circle(TAU * i / 16.0, 2.3), Vector3(0, i * 40, 0), Vector3(0.75, 0.36, 0.55) * _rng.randf_range(0.8, 1.3))
	_glow_light(root, POOL + Vector3.UP * 0.9, Color(0.3, 0.7, 1.0), 2.8, 5.5)
	# The bridge, a little humped
	for i in 9:
		var along := (i - 4) / 4.0
		_add(root, BoxMesh.new(), _wood if i % 2 else _dark_wood, Vector3(-2.0 - along * 0.05, 0.1 - along * along * 0.12, -44.4 + along * 1.25), Vector3(along * 7.0, 4, 0), Vector3(1.9, 0.08, 0.28))
	for side: float in [-1.0, 1.0]:
		for z: float in [-45.6, -43.2]:
			_add(root, _cone(0.06, 0.08, 1.1, 6), _dark_wood, Vector3(-2.0 + side, 0.5, z))
		_add(root, BoxMesh.new(), _wood, Vector3(-2.0 + side, 0.95, -44.4), Vector3.ZERO, Vector3(0.09, 0.09, 2.5))


## Big enough to shelter in. An owl lives upstairs.
func _hollow_tree(root: Node3D) -> void:
	var bark := _material(Color(0.2, 0.15, 0.18))
	var tree := Node3D.new()
	tree.position = HOLLOW
	tree.rotation_degrees.y = -115.0  # its opening faces the trail
	root.add_child(tree)
	for i in 11:
		var angle := TAU * i / 11.0
		if i == 0:
			continue
		_solid_box(tree, Vector3(1.25, 6.0, 0.55), bark, _on_circle(angle, 1.95) + Vector3.UP * 2.9, Vector3(-4, rad_to_deg(angle), 0))
		_add(tree, _cone(0.08, 0.4, 2.2, 5), bark, _on_circle(angle, 2.5) + Vector3.UP * 0.3, Vector3(cos(angle) * 60, 0, -sin(angle) * 60))
	_solid_box(tree, Vector3(1.5, 3.4, 0.55), bark, Vector3(0, 4.2, 1.85), Vector3(-4, 0, 0))
	_add(tree, _cone(1.2, 1.95, 3.2, 9), bark, Vector3(0, 7.0, 0), Vector3(0, 0, 5))
	for limb: Array in [[Vector3(1.8, 8.6, 0), -55.0], [Vector3(-1.6, 9.0, 0.3), 48.0], [Vector3(0.2, 9.6, -0.4), 6.0]]:
		_add(tree, _cone(0.2, 0.6, 3.6, 7), bark, limb[0], Vector3(0, 0, limb[1]))
	for i in 9:
		_add(tree, _blob(), _material(Color(0.08, 0.17, 0.16)), Vector3(_rng.randf_range(-3.2, 3.2), _rng.randf_range(9.6, 11.6), _rng.randf_range(-2.6, 2.6)), Vector3.ZERO, Vector3(3.8, 2.0, 3.6) * _rng.randf_range(0.8, 1.2))
	var iron := _material(Color(0.12, 0.11, 0.15))
	_add(tree, _cone(0.012, 0.012, 2.4, 4), iron, Vector3(0, 4.2, 0))
	_add(tree, _blob(), _material(Color(1.0, 0.62, 0.25), 2.8), Vector3(0, 2.9, 0), Vector3.ZERO, Vector3.ONE * 0.34)
	_add(tree, _cone(0.05, 0.22, 0.14, 6), iron, Vector3(0, 3.1, 0))
	_glow_light(tree, Vector3(0, 2.6, 0.4), Color(1.0, 0.62, 0.3), 5.0, 7.0)
	_add(tree, _cone(0.45, 0.4, 0.5, 9), _wood, Vector3(-0.8, 0.22, -0.7))
	var branch := Vector3(0, 5.95, 2.35)
	_add(tree, _cone(0.09, 0.12, 1.8, 6), bark, branch, Vector3(0, 0, 90))
	var feathers := _material(Color(0.42, 0.32, 0.26))
	_add(tree, _blob(), feathers, branch + Vector3.UP * 0.42, Vector3.ZERO, Vector3(0.52, 0.78, 0.48))
	for side: float in [-1.0, 1.0]:
		_add(tree, _blob(), _material(Color(1.0, 0.8, 0.25), 1.6), branch + Vector3(0.12 * side, 0.62, 0.18), Vector3.ZERO, Vector3.ONE * 0.23)
		_add(tree, _blob(), _material(Color(0.02, 0.02, 0.02)), branch + Vector3(0.12 * side, 0.62, 0.28), Vector3.ZERO, Vector3.ONE * 0.1)
		_add(tree, _cone(0.0, 0.07, 0.2, 4), feathers, branch + Vector3(0.17 * side, 0.84, 0.05), Vector3(0, 0, -18 * side))
	_add(tree, _cone(0.0, 0.05, 0.13, 4), _material(Color(0.95, 0.6, 0.2)), branch + Vector3(0, 0.52, 0.27), Vector3(130, 0, 0))
