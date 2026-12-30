class_name Hull
## One skin over a whole body, neck, limb or tail, so nothing looks like balls stuck together.

const SMOOTH := 4  # rings between two points of the spine
const ROUND := 3  # rings that close an end


## spine runs through the middle, sizes is how wide it is there: to the sides, and front to back.
## Going up, the front is -Z. from and to take a slice (0 to 1), for stripes that lie flush; only real ends are closed.
## joined is for a piece that runs on in the next one: its light does not bend round the end. Not closed leaves the ends flat and open.
## shape(along, around) can press or push the skin: 1 leaves it, around is 0 at the front and runs to the right.
static func loft(spine: Array, sizes: Array, sides := 14, from := 0.0, to := 1.0, shape := Callable(), joined := false, closed := true) -> ArrayMesh:
	var rings: Array[Array] = []  # middle, size, how far along
	var last := spine.size() - 1
	var steps := last * SMOOTH
	for i in steps + 1:
		var at := i / float(SMOOTH)
		var k := mini(int(at), last - 1)
		var part := at - k
		var a: Vector3 = spine[maxi(k - 1, 0)] if k > 0 else spine[0] * 2.0 - spine[1]
		var d: Vector3 = spine[k + 2] if k + 2 <= last else spine[last] * 2.0 - spine[last - 1]
		var sa: Vector2 = sizes[maxi(k - 1, 0)]
		var sd: Vector2 = sizes[mini(k + 2, last)]
		rings.append([(spine[k] as Vector3).cubic_interpolate(spine[k + 1], a, d, part), (sizes[k] as Vector2).cubic_interpolate(sizes[k + 1], sa, sd, part).max(Vector2.ONE * 0.001), i / float(steps)])
	var start := roundi(from * steps)
	var stop := roundi(to * steps)
	var body := Vector2i(0, steps)
	var first: Vector3 = (rings[0][0] - rings[1][0]).normalized()
	var final: Vector3 = (rings[steps][0] - rings[steps - 1][0]).normalized()
	if start == 0 and closed:
		var end: Array = rings[0]
		for i in ROUND:
			var turn := PI / 2.0 * (i + 1.0) / ROUND
			rings.push_front([end[0] + first * sin(turn) * minf(end[1].x, end[1].y) * 0.7, (end[1] * cos(turn)).max(Vector2.ONE * 0.0005), 0.0])
		stop += ROUND
		body += Vector2i.ONE * ROUND
	if roundi(to * steps) == steps and closed:
		var end: Array = rings[-1]
		for i in ROUND:
			var turn := PI / 2.0 * (i + 1.0) / ROUND
			rings.append([end[0] + final * sin(turn) * minf(end[1].x, end[1].y) * 0.7, (end[1] * cos(turn)).max(Vector2.ONE * 0.0005), 1.0])
		stop += ROUND

	var points: Array[PackedVector3Array] = []
	for i in rings.size():
		var way: Vector3 = (rings[mini(i + 1, rings.size() - 1)][0] - rings[maxi(i - 1, 0)][0]).normalized()
		var right := (Vector3.RIGHT - way * way.x).normalized()
		var back := right.cross(way)
		var row := PackedVector3Array()
		for j in sides:
			var around := TAU * j / sides
			var size: Vector2 = rings[i][1]
			if shape.is_valid():
				size *= shape.call(rings[i][2], around)
			row.append(rings[i][0] + right * sin(around) * size.x - back * cos(around) * size.y)
		points.append(row)

	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in range(start, stop + 1):
		for j in sides + 1:
			var n := j % sides
			var low := maxi(i - 1, 0)
			var high := mini(i + 1, points.size() - 1)
			if joined and i >= body.x and i <= body.y:
				low = maxi(low, body.x)
				high = mini(high, body.y)
			var along: Vector3 = points[high][n] - points[low][n]
			var across: Vector3 = points[i][(n + 1) % sides] - points[i][(n + sides - 1) % sides]
			var normal := along.cross(across).normalized()
			if closed and (i == 0 or i == points.size() - 1):
				normal = first if i == 0 else final
			verts.append(points[i][n])
			normals.append(normal)
			uvs.append(Vector2(j / float(sides), rings[i][2]))
	for i in stop - start:
		for j in sides:
			var a := i * (sides + 1) + j
			var b := a + sides + 1
			indices.append_array([a, a + 1, b, a + 1, b + 1, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A straight, round piece of limb or tail that grows from one width to the next, between two joints.
static func limb(from: Vector3, to: Vector3, radii: Array, sides := 10, joined := false) -> ArrayMesh:
	var spine := []
	var sizes := []
	for i in radii.size():
		spine.append(from.lerp(to, i / float(radii.size() - 1)))
		sizes.append(Vector2.ONE * radii[i])
	return loft(spine, sizes, sides, 0.0, 1.0, Callable(), joined)


## How much of a bump there is at (along, around), for shape: high at its middle, gone at wide.
static func bump(along: float, around: float, at: float, turn: float, long: float, wide: float) -> float:
	var x := (along - at) / long
	var y := angle_difference(around, turn) / wide
	return exp(-(x * x + y * y))
