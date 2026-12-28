@tool
class_name LairCliffs
extends Arena
## Past the forest the land climbs to the edge of the world: white cliffs under the moon, a path that zigzags down,
## a smugglers' cave and a beach. The land rises first, so the beach is as low as the garden.
## What bites and what swims there is in seaside.gd.

const EDGE := -93.0  # where the grass ends
const TOP := 14.0
const STRAND := -103.4  # the foot of the cliffs
const SEA := -0.32
const BAY := Vector2(-2.0, 24.0)  # where the path comes down, along x
const GAP := Vector2(8.0, 13.0)  # and where it came down by itself; there is a bridge now
const CLIFF_WAY: Array[Vector3] = [Vector3(-1, 0, -51), Vector3(0.8, 0, -58.5), Vector3(0, 0, -66), Vector3(0.5, 0, -78), Vector3(0, 0, -92)]
const DOWNS := AABB(Vector3(-34, -1.5, -115), Vector3(70, 200, 48.6))  # where you may go
const JETTY := Vector3(16.0, 0.55, -125.0)  # its far end
const JETTY_LONG := 18.0
const HIDEOUT := Vector3(-12.0, 0, -96.8)  # the smugglers'
const WRECK := Vector3(-24.0, 0, -110.0)
const STACKS: Array[Array] = [[Vector3(38, 0, -132), 3.8, 9.0], [Vector3(49, 0, -143), 2.6, 11.0], [Vector3(-38, 0, -139), 3.4, 13.0], [Vector3(-62, 0, -126), 3.4, 14.0], [Vector3(60, 0, -126), 3.0, 14.0]]  # where, how wide, how high
const LIGHTHOUSE := Vector3(38.0, 8.6, -132.0)  # on the first of them
const ROWBOAT := Vector3(18.0, -0.2, -121.5)
const SKERRY := Vector3(-6.0, 1.0, -172.0)  # a rock far out, in the road of the moon
const SKERRY_WIDE := 8.5
## How high the three ledges are, at both ends.
const LEDGES: Array[Vector2] = [Vector2(TOP, 9.5), Vector2(5.0, 9.5), Vector2(5.0, 0.3)]

var _waves := ShaderMaterial.new()
var _chalk := ShaderMaterial.new()


## Up from the forest, without the cliffs.
static func rise(z: float) -> float:
	var part := clampf((-67.5 - z) / 23.0, 0.0, 1.0)
	return TOP * lerpf(part, smoothstep(0.0, 1.0, part), 0.45)


## The path over the downs winds a little.
static func way_x(z: float) -> float:
	var part := clampf((-66.0 - z) / 26.0, 0.0, 1.0)
	return sin(part * TAU) * (0.9 + 1.7 * part)


static func ledge(which: int, x: float) -> float:
	return lerpf(LEDGES[which].x, LEDGES[which].y, clampf((x - 2.0) / 18.0, 0.0, 1.0))


static func in_hideout(at: Vector3) -> bool:
	return Vector2(at.x - HIDEOUT.x, at.z - HIDEOUT.z).length() < 5.2 and at.y < 4.4 and at.y > -1.0 and at.z > -101.0


## Where you stand on the path, a ledge at a time.
static func path_down() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(0, TOP, -92), Vector3(0.5, TOP, -94.9), Vector3(20.5, ledge(0, 20.5), -94.9), Vector3(22, 9.5, -96.5), Vector3(20.5, ledge(1, 20.5), -98.2),
		Vector3(1, 5.0, -98.2), Vector3(0, 5.0, -99.8), Vector3(1, 5.0, -101.4), Vector3(21, 0.3, -101.4), Vector3(22, 0, -105.0)]
	return out


func _cliffs(root: Node3D) -> void:
	var before := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 77
	_chalk.shader = preload("res://shaders/chalk.gdshader")
	_headland(root)
	_bridge(root)
	_smugglers(root)
	_beach(root)
	_sea(root)
	_jetty(root)
	_wreck(root)
	_ends(root)
	_skerry(root)
	_rng = before


## A cut through the land at this x, from the forest to the beach. Each point is z, y and what it is: 0 grass, 1 rock, 2 path.
func _cut(x: float, wobble: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in 9:
		var z := lerpf(-66.5, EDGE, i / 8.0)
		out.append(Vector3(z, rise(z) - (0.3 if i == 0 else 0.0), 0))
	var in_bay := x > BAY.x and x < BAY.y
	var z := EDGE
	var from := TOP
	for wall in 4:
		var to := 0.0 if wall == 3 else ledge(wall, x) if in_bay else TOP
		if wall == 1 and in_bay and x > GAP.x and x < GAP.y:
			to = ledge(2, x)
		for row in 5:
			out.append(Vector3(z - 0.5 * (row + 1) / 5.0 + (0.0 if in_bay else wobble * (0.25 * wall + 0.1 * sin(row * 2.2 + x))), lerpf(from, to, (row + 1) / 5.0), 1))
		z -= 0.5
		from = to
		if wall < 3:
			z -= 2.8
			out.append(Vector3(z + (0.0 if in_bay else wobble * 0.25 * (wall + 1)), to, 2 if in_bay else 0))
	return out


func _headland(root: Node3D) -> void:
	var land := Node3D.new()
	land.name = "Headland"
	root.add_child(land)
	var xs: Array[float] = []
	var x := -78.0
	while x < 92.0:
		xs.append(x)
		x += 1.5 if x > -20.0 and x < 34.0 else 3.0
	for sharp: float in [BAY.x - 0.01, BAY.x + 0.5, BAY.y - 0.5, BAY.y + 0.01, GAP.x - 0.01, GAP.x + 0.3, GAP.y - 0.3, GAP.y + 0.01, -14.4, -9.6]:
		xs = xs.filter(func(other: float) -> bool: return absf(other - sharp) > 0.29)
		xs.append(sharp)
	xs.sort()
	var cuts: Array[Array] = []
	var luck := FastNoiseLite.new()
	luck.seed = 4
	luck.frequency = 0.07
	for at in xs:
		cuts.append(_cut(at, luck.get_noise_1d(at) * 4.0))
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blades: Array[Transform3D] = []
	for i in xs.size() - 1:
		for k in cuts[i].size() - 1:
			# The mouth of the cave
			if xs[i] >= -14.41 and xs[i + 1] <= -9.59 and k == cuts[i].size() - 2:
				continue
			var a := _on_land(xs[i], cuts[i][k], i, k)
			var b := _on_land(xs[i + 1], cuts[i + 1][k], i + 1, k)
			var c := _on_land(xs[i + 1], cuts[i + 1][k + 1], i + 1, k + 1)
			var d := _on_land(xs[i], cuts[i][k + 1], i, k + 1)
			var kind := int(cuts[i][k + 1].z)
			for three: Array in ([[a, c, b], [a, d, c]] if (i + k) % 2 else [[a, d, b], [b, d, c]]):
				var up: Vector3 = (three[2] - three[0]).cross(three[1] - three[0])
				if up.length() < 0.002:
					continue
				var size := up.length() / 2.0
				up = up.normalized()
				var middle: Vector3 = (three[0] + three[1] + three[2]) / 3.0
				var color := Color(0.88, 0.88, 0.85) * _rng.randf_range(0.97, 1.03)  # chalk
				color.a = 1.0
				if up.y > 0.66 and kind == 2:
					color = Color(0.72, 0.7, 0.62, 0.5)
				elif absf(up.y) > 0.6 and (kind == 0 or middle.y > TOP - 0.4 and (middle.x < BAY.x or middle.x > BAY.y)):
					color = Color(0.17, 0.27, 0.19, 0.5)
					if middle.x > -36.0 and middle.x < 38.0:
						for n in mini(int(size * 2.2), 9):
							var u := _rng.randf()
							var v := _rng.randf() * (1.0 - u)
							var tall := _rng.randf_range(0.2, 0.65)
							var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.5, -0.1), _rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.3, 0.3)))
							var foot: Vector3 = three[0] + (three[1] - three[0]) * u + (three[2] - three[0]) * v
							if absf(foot.x - way_x(foot.z)) > 1.15:
								blades.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), foot + Vector3.UP * tall * 0.4))
				mesh.set_normal(up)
				mesh.set_color(color)
				for corner: Vector3 in three:
					mesh.add_vertex(corner)
	var made := mesh.commit()
	_add(land, made, _chalk, Vector3.ZERO)
	var solid := made.create_trimesh_shape()
	solid.backface_collision = true
	_collider(land, solid, Vector3.ZERO)
	_scatter(land, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.24, 0.36, 0.26)), blades)
	# Sea pinks and gorse
	var pinks: Array[Transform3D] = []
	var gorse: Array[Transform3D] = []
	var gold: Array[Transform3D] = []
	for i in 150:
		var at := Vector3(_rng.randf_range(DOWNS.position.x, DOWNS.end.x), 0, _rng.randf_range(-92.0, -74.0))
		if absf(at.x - way_x(at.z)) < 2.4 or absf(at.x) < 1.6:
			continue
		at.y = rise(at.z)
		if i % 6:
			pinks.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.12, 0.24)), at + Vector3.UP * 0.25))
		else:
			_gorse(at, _rng.randf_range(0.8, 1.5), gorse, gold)
	for side: float in [DOWNS.position.x - 0.8, DOWNS.end.x + 0.8]:  # and where the walk ends, too much of it
		for i in 26:
			var z := -67.0 - i * 1.03
			_gorse(Vector3(side + _rng.randf_range(-0.4, 0.4), rise(z), z), _rng.randf_range(1.5, 2.1), gorse, gold)
	_scatter(land, _blob(), _material(Color(0.95, 0.5, 0.75), 0.25), pinks)
	_scatter(land, _blob(), _material(Color(0.1, 0.19, 0.12)), gorse)
	_scatter(land, _blob(), _material(Color(0.95, 0.8, 0.2), 0.3), gold)
	# A bench at the edge, for looking at the sea, and a lantern where the path goes down
	var bench := Vector3(6.4, TOP, -91.6)
	_solid_box(land, Vector3(2.2, 0.12, 0.6), _wood, bench + Vector3.UP * 0.5)
	for side: float in [-0.8, 0.8]:
		_add(land, BoxMesh.new(), _dark_wood, bench + Vector3(side, 0.24, 0), Vector3.ZERO, Vector3(0.14, 0.48, 0.5))
	for lamp: Vector3 in [Vector3(-1.4, TOP, -92.2), Vector3(23.0, 9.5, -94.3), Vector3(-1.3, 5.0, -97.6)]:
		_storm_lamp(land, lamp)
	for i in 9:  # a rope along the edge, so you know there is one
		var at := Vector3(3.0 + i * 2.0, TOP, EDGE + 0.35)
		_add(land, _cone(0.05, 0.07, 1.0, 5), _dark_wood, at + Vector3.UP * 0.4, Vector3(_rng.randf_range(-9, 9), 0, _rng.randf_range(-9, 9)))
		if i < 8:
			_add(land, _cone(0.02, 0.02, 2.0, 4), _wood, at + Vector3(1.0, 0.72, 0), Vector3(0, 0, 90))


func _gorse(at: Vector3, size: float, gorse: Array[Transform3D], gold: Array[Transform3D]) -> void:
	gorse.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(1.3, 0.9, 1.2) * size), at + Vector3.UP * size * 0.25))
	for k in 6:
		gold.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.13), at + _on_circle(_rng.randf() * TAU, size * 0.5) + Vector3.UP * size * _rng.randf_range(0.3, 0.6)))


## Rough, but the same from both sides of a seam; the path stays even.
func _on_land(x: float, cut: Vector3, i: int, k: int) -> Vector3:
	var at := Vector3(x, cut.y, cut.x)
	if cut.z == 1 and cut.y > 0.1 and (k - 9) % 6 < 4:
		at.z += 0.22 * sin(i * 12.9898 + k * 78.233)
		at.x += 0.12 * sin(i * 39.3 + k * 11.1)
	return at


## Something you can hang in the wind.
func _storm_lamp(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.05, 0.08, 1.7, 5), _dark_wood, where + Vector3.UP * 0.85, Vector3(4, 0, -5))
	_add(root, _cone(0.03, 0.04, 0.5, 5), _dark_wood, where + Vector3(0.3, 1.65, 0), Vector3(0, 0, 80))
	_add(root, _cone(0.04, 0.17, 0.12, 6), _dark_wood, where + Vector3(0.5, 1.52, 0))
	_add(root, _blob(), _material(Color(1.0, 0.7, 0.35), 2.8), where + Vector3(0.5, 1.33, 0), Vector3.ZERO, Vector3(0.22, 0.28, 0.22))
	_glow_light(root, where + Vector3(0.5, 1.3, -0.3), Color(1.0, 0.66, 0.32), 3.0, 7.0)


## Over the hole in the second ledge. It hangs through a little.
func _bridge(root: Node3D) -> void:
	var from := Vector3(GAP.x - 0.3, ledge(1, GAP.x - 0.3), -98.2)
	var to := Vector3(GAP.y + 0.3, ledge(1, GAP.y + 0.3), -98.2)
	var boards := 12
	var rope := _material(Color(0.55, 0.45, 0.3))
	for i in boards:
		var part := (i + 0.5) / boards
		var sag := sin(part * PI) * 0.28
		var at := from.lerp(to, part) + Vector3.DOWN * (sag + 0.04)
		var tilt := rad_to_deg(atan2(to.y - from.y, to.x - from.x)) - cos(part * PI) * 9.0
		_solid_box(root, Vector3(0.5, 0.08, 1.7), _wood if i % 3 else _dark_wood, at, Vector3(_rng.randf_range(-2, 2), 0, tilt))
		for side: float in [-0.85, 0.85]:
			_add(root, _cone(0.018, 0.018, 0.52, 4), rope, at + Vector3(0, 0.95, side), Vector3(0, 0, 90 + tilt))
			if i % 3 == 0:
				_add(root, _cone(0.014, 0.014, 0.95, 4), rope, at + Vector3(0, 0.48, side))
	for end: Vector3 in [from, to]:
		for side: float in [-0.85, 0.85]:
			_add(root, _cone(0.07, 0.09, 1.3, 6), _dark_wood, end + Vector3(0, 0.6, side))


## Whoever hid their barrels here left in a hurry.
func _smugglers(root: Node3D) -> void:
	var shades: Array[Material] = [_material(Color(0.5, 0.5, 0.49)), _material(Color(0.42, 0.42, 0.43)), _material(Color(0.36, 0.37, 0.4))]
	var cave := Node3D.new()
	cave.name = "Hideout"
	cave.position = HIDEOUT
	root.add_child(cave)
	for i in 14:  # all round, but for the mouth
		var angle := TAU * i / 14.0
		if absf(wrapf(angle - PI, -PI, PI)) < 0.42:
			continue
		var out := _on_circle(angle, 5.6)
		_solid_box(cave, Vector3(3.0, 5.2, 1.6), shades[i % 3], out * Vector3(1, 0, 0.95) + Vector3.UP * 2.2, Vector3(_rng.randf_range(-9, -3), rad_to_deg(angle), _rng.randf_range(-7, 7)))
	_solid_box(cave, Vector3(13.0, 1.0, 12.0), shades[2], Vector3(0, 4.6, 0.2), Vector3(2, 0, -2))
	for side: float in [-1.0, 1.0]:  # the way in
		_solid_box(cave, Vector3(1.4, 4.4, 3.2), shades[0], Vector3(2.75 * side, 1.7, -5.6), Vector3(0, 6 * side, 5 * side))
	_solid_box(cave, Vector3(6.0, 1.3, 2.6), shades[1], Vector3(0, 3.6, -5.6), Vector3(4, 0, 3))
	for i in 9:
		_add(cave, _cone(0.16, 0.0, _rng.randf_range(0.5, 1.3), 5), shades[i % 3], Vector3(_rng.randf_range(-3.8, 3.8), 3.8, _rng.randf_range(-3.5, 3.5)))
	_add(cave, _cone(5.6, 5.8, 0.06, 14), _material(Color(0.5, 0.45, 0.36)), Vector3(0, -0.02, 0))
	var iron := _material(Color(0.13, 0.12, 0.16))
	for spot: Array in [[Vector3(-3.6, 0, 1.4), 0.0], [Vector3(-3.0, 0, 2.6), 20.0], [Vector3(-3.4, 1.05, 2.0), 50.0], [Vector3(3.8, 0, 0.6), 10.0]]:
		var keg := Node3D.new()
		keg.position = spot[0]
		keg.rotation_degrees.y = spot[1]
		cave.add_child(keg)
		_add(keg, _cone(0.36, 0.45, 0.52, 10), _wood, Vector3(0, 0.78, 0))
		_add(keg, _cone(0.45, 0.36, 0.52, 10), _wood, Vector3(0, 0.26, 0))
		for y: float in [0.18, 0.52, 0.86]:
			_add(keg, _cone(0.45 if y == 0.52 else 0.42, 0.45 if y == 0.52 else 0.42, 0.06, 10), iron, Vector3(0, y, 0))
		_collider(keg, _tube_shape(0.44, 1.04), Vector3(0, 0.52, 0))
	# A hammock, a map on a crate, and a chest that somebody emptied
	var cloth := _material(Color(0.5, 0.36, 0.3))
	for i in 7:
		var part := (i - 3) / 3.0
		_add(cave, BoxMesh.new(), cloth, Vector3(1.0 + part * 1.3, 1.0 + part * part * 0.45, 3.6), Vector3(0, 0, part * 34), Vector3(0.48, 0.05, 0.9 - absf(part) * 0.45))
	_solid_box(cave, Vector3(1.0, 0.75, 0.8), _wood, Vector3(2.6, 0.37, -1.6), Vector3(0, 24, 0))
	_add(cave, BoxMesh.new(), _material(Color(0.76, 0.64, 0.43)), Vector3(2.6, 0.77, -1.6), Vector3(0, 30, 0), Vector3(0.7, 0.02, 0.5))
	_add(cave, BoxMesh.new(), _material(Color(0.75, 0.15, 0.12)), Vector3(2.7, 0.785, -1.55), Vector3(0, 60, 0), Vector3(0.16, 0.01, 0.04))
	_add(cave, BoxMesh.new(), _material(Color(0.75, 0.15, 0.12)), Vector3(2.7, 0.785, -1.55), Vector3(0, -30, 0), Vector3(0.16, 0.01, 0.04))
	_solid_box(cave, Vector3(1.3, 0.6, 0.8), _dark_wood, Vector3(-0.6, 0.3, 4.2), Vector3(0, 6, 0))
	_add(cave, BoxMesh.new(), _dark_wood, Vector3(-0.64, 0.95, 4.65), Vector3(-65, 6, 0), Vector3(1.3, 0.2, 0.8))
	_add(cave, BoxMesh.new(), _material(Color(1.0, 0.75, 0.25), 0.8), Vector3(-0.6, 0.61, 4.2), Vector3(0, 6, 0), Vector3(1.1, 0.03, 0.6))
	_add(cave, _cone(0.012, 0.012, 1.3, 4), iron, Vector3(0, 3.4, 0.6))
	_add(cave, _blob(), _material(Color(1.0, 0.66, 0.3), 2.8), Vector3(0, 2.6, 0.6), Vector3.ZERO, Vector3.ONE * 0.32)
	_add(cave, _cone(0.05, 0.2, 0.14, 6), iron, Vector3(0, 2.8, 0.6))
	_glow_light(cave, Vector3(0, 2.4, 0.4), Color(1.0, 0.64, 0.32), 6.0, 9.0)


static func sand(z: float) -> float:
	return 0.06 - maxf(0.0, STRAND + 1.0 - z) * 0.055


func _beach(root: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[float] = [-90.0, -99.0, -103.0, -106.0, -109.0, -112.0, -116.0, -126.0]
	for i in 40:
		for k in rows.size() - 1:
			var corners: Array[Vector3] = []
			for at: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var z := rows[at[1]]
				corners.append(Vector3(-78.0 + at[0] * 4.25, sand(z), z))
			tool.set_normal(Vector3.UP)
			for n: int in [0, 2, 3, 0, 1, 2]:
				tool.add_vertex(corners[n])
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/sand.gdshader")
	var mesh := tool.commit()
	_add(root, mesh, paint, Vector3.ZERO)
	var solid := mesh.create_trimesh_shape()
	solid.backface_collision = true
	_collider(root, solid, Vector3.ZERO)
	# What fell off the cliff, and what the sea brought
	var lumps: Array[ArrayMesh] = [_rough(_ball(), 0.055, 1), _rough(_ball(), 0.07, 2), _rough(_ball(), 0.05, 3)]
	for i in 26:
		var at := Vector3(_rng.randf_range(-33.0, 35.0), 0, _rng.randf_range(-112.0, -105.0))
		if absf(at.x - JETTY.x) < 3.0 or absf(at.x - HIDEOUT.x) < 3.2 or at.distance_to(WRECK) < 8.0 or at.x > 19.0 and at.x < 25.0:
			continue
		var size := _rng.randf_range(0.3, 1.1)
		at.y = sand(at.z)
		_add(root, lumps[i % 3], _chalk if i % 3 else _stone, at + Vector3.UP * size * 0.15, Vector3(_rng.randf() * 40, _rng.randf() * 360, 0), Vector3(1.2, 0.8, 1.0) * size)
		if size > 0.6:
			_collider(root, _tube_shape(size * 0.5, size * 0.8), at + Vector3.UP * size * 0.2)
	for pool: Vector3 in [Vector3(4.5, 0, -107.6), Vector3(9.0, 0, -109.0), Vector3(-3.0, 0, -108.4)]:
		pool.y = sand(pool.z) + 0.03
		_add(root, _cone(0.9, 0.9, 0.02, 11), _material(Color(0.07, 0.3, 0.36), 0.45), pool, Vector3.ZERO, Vector3(1.3, 1, 0.9))
		for i in 11:
			_add(root, lumps[i % 3], _stone, pool + _on_circle(TAU * i / 11.0, 1.0) * Vector3(1.3, 1, 0.9), Vector3(i * 25, i * 40, 0), Vector3(0.5, 0.35, 0.4) * _rng.randf_range(0.75, 1.3))
		for i in 4:  # anemones
			_add(root, _cone(0.09, 0.03, 0.1, 6), _material([Color(1.0, 0.4, 0.5), Color(1.0, 0.7, 0.3)][i % 2], 0.8), pool + _on_circle(i * 1.7, 0.5) + Vector3.UP * 0.03)
		_glow_light(root, pool + Vector3.UP * 0.5, Color(0.3, 0.9, 0.95), 1.6, 3.0)
	for i in 14:  # starfish and shells
		var at := Vector3(_rng.randf_range(-30.0, 32.0), 0, _rng.randf_range(-109.0, -104.5))
		at.y = sand(at.z) + 0.02
		for k in 5:
			_add(root, _cone(0.0, 0.05, 0.2, 4), _material(Color(0.95, 0.5, 0.35)), at + _on_circle(TAU * k / 5.0, 0.08), Vector3(cos(TAU * k / 5.0) * 88, 0, -sin(TAU * k / 5.0) * 88))
	# A fire that somebody keeps going, with logs to sit on
	var fire := Vector3(4.0, 0.05, -105.0)
	for i in 7:
		_add(root, _blob(), _stone, fire + _on_circle(TAU * i / 7.0, 0.55), Vector3(0, i * 50, 0), Vector3(0.34, 0.26, 0.3))
	for i in 3:
		_add(root, _cone(0.06, 0.07, 0.9, 5), _dark_wood, fire + Vector3.UP * 0.2, Vector3(62, i * 120, 0))
	for i in 4:
		_add(root, _cone(0.0, 0.16 - i * 0.02, 0.6 + 0.15 * (i % 2), 5), _material(Color(1.0, 0.55, 0.15), 2.8), fire + _on_circle(i * 1.6, 0.13) + Vector3.UP * 0.45)
	_glow_light(root, fire + Vector3.UP * 1.0, Color(1.0, 0.55, 0.22), 6.0, 9.0)
	for side: float in [-1.0, 1.0]:
		_add(root, _cone(0.22, 0.25, 1.9, 7), _dark_wood, fire + Vector3(1.7 * side, 0.18, 0.2), Vector3(90, 14 * side, 0))
		_collider(root, _tube_shape(0.24, 1.9), fire + Vector3(1.7 * side, 0.18, 0.2), Vector3(90, 14 * side, 0))


## Where the beach stops the cliffs have come down, and up on the grass the gorse is too thick.
func _ends(root: Node3D) -> void:
	var lumps: Array[ArrayMesh] = [_rough(_ball(), 0.055, 11), _rough(_ball(), 0.06, 12), _rough(_ball(), 0.05, 13)]
	for side: float in [-1.0, 1.0]:
		var x := DOWNS.position.x - 1.6 if side < 0.0 else DOWNS.end.x + 1.6
		for i in 9:
			var size := (7.4 - 0.5 * i) * _rng.randf_range(0.85, 1.1)
			var at := Vector3(x + side * _rng.randf_range(0.2, 1.3), 0, STRAND - 0.5 - i * 2.1)
			at.y = sand(at.z) + size * 0.17
			var turn := Vector3(_rng.randf_range(-20, 20), _rng.randf() * 360, _rng.randf_range(-20, 20))
			_add(root, lumps[i % 3], _chalk, at, turn, Vector3(1.0, 1.05, 0.95) * size)
			var solid := lumps[i % 3].create_convex_shape()
			for k in solid.points.size():
				solid.points[k] *= size
			_collider(root, solid, at, turn)
			_add(root, lumps[(i + 1) % 3], _stone if i % 2 else _chalk, at + Vector3(-side * size * 0.45, -size * 0.2, _rng.randf_range(-1, 1)), turn * 2.0, Vector3.ONE * _rng.randf_range(0.7, 1.5))
		for i in 9:
			var z := -67.5 - i * 3.0
			var bush := BoxShape3D.new()
			bush.size = Vector3(1.6, 3.4, 3.2)
			_collider(root, bush, Vector3(x + side * 0.1, rise(z), z), Vector3.ZERO, Player.EDGES)
	# The forest's own thicket goes on behind the downs
	_hedge_row(root, Vector3(6.4, 0, -66.2), Vector3(DOWNS.end.x + 1.0, 0, -66.2), 31)


func _sea(root: Node3D) -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(700, 330)
	sheet.subdivide_width = 70
	sheet.subdivide_depth = 60
	_waves.shader = preload("res://shaders/sea.gdshader")
	var water := _add(root, sheet, _waves, Vector3(0, SEA, STRAND - 0.2 - 165.0))
	water.name = "Sea"
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Stacks that the cliffs left behind, one with a hole through it
	for stack: Array in STACKS:
		var high: float = stack[2] + 2.0
		var pillar := _cone(stack[1] * 0.86, stack[1] * 1.25, high, 11)
		pillar.rings = 7
		_add(root, _rough(pillar, stack[1] * 0.13, int(stack[0].x), true), _chalk, stack[0] + Vector3.UP * (high / 2.0 - 2.0))
	var arch := TorusMesh.new()  # stands on its side, half under water
	arch.inner_radius = 3.6
	arch.outer_radius = 8.2
	arch.rings = 18
	arch.ring_segments = 8
	_add(root, _rough(arch, 0.8, 9), _chalk, Vector3(-47.0, 0.5, -134.0), Vector3(90, 20, 0), Vector3(1.0, 1.3, 1.15))


func _ball() -> SphereMesh:
	var ball := _blob()
	ball.radial_segments = 7
	ball.rings = 4
	return ball


## Any shape, but weathered: every corner moved a little and every face flat. turf: grass where it is level on top.
func _rough(shape: PrimitiveMesh, much: float, luck: int, turf := false) -> ArrayMesh:
	var data := shape.get_mesh_arrays()
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var faces: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in points.size():  # corners in the same spot move the same way
		var key := points[i].snapped(Vector3.ONE * 0.01) + Vector3.ONE * luck * 3.7
		points[i] += Vector3(sin(key.dot(Vector3(12.9, 78.2, 37.7)) * 3.1), 0.6 * sin(key.dot(Vector3(39.3, 11.1, 83.1)) * 2.7), sin(key.dot(Vector3(73.1, 52.2, 9.7)) * 3.3)) * much
	var out := SurfaceTool.new()
	out.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, faces.size(), 3):
		var a := points[faces[i]]
		var b := points[faces[i + 1]]
		var c := points[faces[i + 2]]
		var up := (c - a).cross(b - a)
		if up.length() < 0.00001:
			continue
		up = up.normalized()
		out.set_normal(up)
		out.set_color(Color(0.17, 0.27, 0.19, 0.5) if turf and up.y > 0.6 and a.y > 0.0 else Color(0.88, 0.88, 0.85, 1.0 if turf else 0.93))
		for corner: Vector3 in [a, b, c]:
			out.add_vertex(corner)
	return out.commit()


func _jetty(root: Node3D) -> void:
	var from := JETTY + Vector3(0, 0, JETTY_LONG)
	var count := 34
	for i in count:
		if i % 11 != 7:
			_add(root, BoxMesh.new(), _wood if i % 3 else _dark_wood, from.lerp(JETTY, (i + 0.5) / count) + Vector3(_rng.randf_range(-0.06, 0.06), -0.05, 0), Vector3(0, _rng.randf_range(-3, 3), _rng.randf_range(-1.5, 1.5)), Vector3(2.3, 0.08, JETTY_LONG / count - 0.05))
	var deck := BoxShape3D.new()
	deck.size = Vector3(2.3, 0.2, JETTY_LONG)
	_collider(root, deck, JETTY + Vector3(0, -0.1, JETTY_LONG / 2.0))
	_solid_box(root, Vector3(2.3, 0.1, 2.7), _dark_wood, from + Vector3(0, -0.44, 1.2), Vector3(17.5, 0, 0))
	for i in 6:
		for side: float in [-1.05, 1.05]:
			var high := 1.9 if i % 2 else 2.5
			_add(root, _cone(0.1, 0.13, high, 6), _dark_wood, from.lerp(JETTY, i / 5.0) + Vector3(side, -high / 2.0 + (0.75 if i % 2 else 0.25), 0), Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-4, 4)))
	_storm_lamp(root, JETTY + Vector3(-0.95, 0, 1.3))
	# Bait, a stool and a rod that nobody came back for
	_add(root, _cone(0.2, 0.16, 0.3, 8), _material(Color(0.35, 0.42, 0.5)), JETTY + Vector3(0.8, 0.15, 1.2))
	for i in 4:
		_add(root, _blob(), _material(Color(0.85, 0.45, 0.45)), JETTY + Vector3(0.8 + 0.08 * sin(i * 2.0), 0.3, 1.2 + 0.08 * cos(i * 2.0)), Vector3(0, i * 50, 0), Vector3(0.16, 0.05, 0.05))
	_add(root, _cone(0.2, 0.17, 0.38, 7), _wood, JETTY + Vector3(-0.3, 0.19, 1.0))


## Flat enough to stand on. Others have tried.
func _skerry(root: Node3D) -> void:
	var rock := Node3D.new()
	rock.name = "Skerry"
	rock.position = SKERRY
	root.add_child(rock)
	var slab := _material(Color(0.3, 0.31, 0.36))
	var wet := _material(Color(0.13, 0.15, 0.19))
	_add(rock, _cone(SKERRY_WIDE, SKERRY_WIDE + 0.5, 1.0, 18), slab, Vector3(0, -0.5, 0))
	_add(rock, _cone(SKERRY_WIDE + 0.4, SKERRY_WIDE + 2.2, 3.0, 14), wet, Vector3(0, -2.3, 0), Vector3(0, 9, 0))
	_collider(rock, _tube_shape(SKERRY_WIDE, 4.0), Vector3(0, -2.0, 0))
	var crust := _rough(_ball(), 0.06, 5)
	for i in 26:  # broken edges, too low to hide behind
		var angle := TAU * i / 26.0 + _rng.randf() * 0.15
		var size := _rng.randf_range(0.8, 1.7)
		_add(rock, crust, slab if i % 3 else wet, _on_circle(angle, SKERRY_WIDE + _rng.randf_range(0.0, 0.5)) + Vector3.DOWN * size * 0.42, Vector3(_rng.randf() * 40, _rng.randf() * 360, 0), Vector3(1.3, 0.9, 1.0) * size)
	for i in 16:  # cracks and puddles
		var at := _on_circle(_rng.randf() * TAU, sqrt(_rng.randf()) * (SKERRY_WIDE - 1.2))
		if i % 2:
			_add(rock, _cone(0.7, 0.7, 0.02, 9), _material(Color(0.1, 0.24, 0.34), 0.25), at, Vector3.ZERO, Vector3(_rng.randf_range(0.6, 1.5), 1, 1))
		else:
			_add(rock, BoxMesh.new(), wet, at, Vector3(0, _rng.randf() * 180, 0), Vector3(_rng.randf_range(1.0, 2.6), 0.03, 0.1))
	# An anchor, a cage of bones and a lantern that somebody left burning
	for spot: Array in [[_on_circle(2.6, 7.4), 0], [_on_circle(4.6, 7.5), 1]]:
		var it := Node3D.new()
		it.position = spot[0]
		it.rotation_degrees = Vector3(0, 40 + 70 * int(spot[1]), 0)
		rock.add_child(it)
		if spot[1] == 0:
			_add(it, _cone(0.09, 0.09, 1.8, 6), wet, Vector3(0, 0.7, 0), Vector3(0, 0, 24))
			_add(it, _cone(0.06, 0.06, 0.9, 5), _dark_wood, Vector3(-0.3, 1.35, 0), Vector3(0, 90, 114))
			for side: float in [-1.0, 1.0]:
				_add(it, _cone(0.03, 0.09, 0.8, 5), wet, Vector3(0.36 + 0.28 * side, 0.12 + 0.12 * side, 0), Vector3(0, 0, 24 - 58 * side))
		else:
			for k in 5:
				var arch := TorusMesh.new()
				arch.inner_radius = 0.5 - 0.05 * k
				arch.outer_radius = 0.58 - 0.05 * k
				arch.rings = 12
				arch.ring_segments = 5
				_add(it, arch, _material(Color(0.78, 0.74, 0.62)), Vector3(0, 0.05, k * 0.3), Vector3(90, 0, 0))
	_storm_lamp(root, SKERRY + _on_circle(0.9, 7.6))


## A ship that did not see the cliffs. You can climb it.
func _wreck(root: Node3D) -> void:
	var ship := Node3D.new()
	ship.name = "Wreck"
	ship.position = WRECK + Vector3.UP * (sand(WRECK.z) - 0.5)
	ship.rotation_degrees = Vector3(4, 62, 13)
	root.add_child(ship)
	for i in 9:  # her ribs
		var along := (i - 4) * 1.35
		var wide := 2.5 * sqrt(1.0 - pow(absf(i - 3.6) / 5.4, 2.0))
		for side: float in [-1.0, 1.0]:
			if i in [5, 6] and side > 0.0:  # where the rock went in
				continue
			for k in 3:
				_add(ship, BoxMesh.new(), _dark_wood, Vector3(wide * side * [0.55, 0.92, 1.0][k], [0.25, 1.0, 2.0][k], along), Vector3(0, 0, [-52, -22, -4][k] * -side), Vector3(0.18, 1.15, 0.22))
			for k in 5:
				if (i * 3 + k * 5 + int(side)) % 7 > 1 and i < 8:
					var deep: Array = [[0.62, 0.35, 48], [0.84, 0.75, 30], [0.95, 1.2, 14], [1.0, 1.7, 6], [1.02, 2.2, 3]][k]
					_add(ship, BoxMesh.new(), _wood, Vector3(wide * side * deep[0], deep[1], along + 0.68), Vector3(0, 0, deep[2] * side), Vector3(0.08, 0.46, 1.32))
	for side: float in [-1.0, 1.0]:
		var hull := BoxShape3D.new()
		hull.size = Vector3(0.3, 2.6, 7.6 if side > 0.0 else 11.0)
		_collider(ship, hull, Vector3(2.4 * side, 1.2, -1.8 if side > 0.0 else 0.0))
	_add(ship, BoxMesh.new(), _dark_wood, Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.3, 0.35, 12.6))
	_solid_box(ship, Vector3(4.6, 0.16, 5.0), _wood, Vector3(0, 1.5, -2.6))
	_solid_box(ship, Vector3(3.6, 0.16, 2.4), _dark_wood, Vector3(0, 2.5, -4.6))
	_solid_box(ship, Vector3(1.4, 0.12, 2.6), _wood, Vector3(-1.0, 0.75, 1.0), Vector3(29, 0, 0))
	_add(ship, _cone(0.16, 0.24, 4.4, 7), _dark_wood, Vector3(0, 3.3, -1.4), Vector3(0, 0, -7))
	_add(ship, _cone(0.08, 0.1, 3.4, 6), _dark_wood, Vector3(0.3, 4.6, -1.4), Vector3(4, 0, 82))
	_add(ship, BoxMesh.new(), _material(Color(0.5, 0.48, 0.44)), Vector3(0.5, 3.8, -1.34), Vector3(4, 0, -9), Vector3(1.5, 1.5, 0.04))
	_add(ship, BoxMesh.new(), _material(Color(0.42, 0.4, 0.38)), Vector3(-0.8, 4.1, -1.34), Vector3(-3, 0, 6), Vector3(0.9, 1.0, 0.04))
	_add(ship, _cone(0.05, 0.14, 2.6, 6), _dark_wood, Vector3(0, 2.6, -7.2), Vector3(-68, 0, 0))
	# On her bow, a wooden witch
	_add(ship, _cone(0.1, 0.24, 0.9, 7), _material(Color(0.3, 0.45, 0.5)), Vector3(0, 1.7, -6.5), Vector3(-28, 0, 0))
	_add(ship, _blob(), _material(Color(0.7, 0.58, 0.45)), Vector3(0, 2.2, -6.75), Vector3.ZERO, Vector3.ONE * 0.32)
	_add(ship, _cone(0.0, 0.24, 0.6, 7), _material(Color(0.3, 0.45, 0.5)), Vector3(0, 2.55, -6.7), Vector3(-12, 0, 8))
	_add(ship, _blob(), _material(Color(0.4, 0.95, 0.7), 2.2), Vector3(0, 2.9, -5.6), Vector3.ZERO, Vector3.ONE * 0.26)  # still lit
	_glow_light(ship, Vector3(0, 3.1, -5.2), Color(0.35, 0.95, 0.7), 3.0, 7.0)
