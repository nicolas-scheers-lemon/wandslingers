@tool
class_name LairShore
extends LairCliffs
## What makes you want to walk to the sea: signs at the forks, white stones out of the forest, a whale's jaw to walk
## through, glass floats up the hill, a fire at the top, slates that say what is down there, and things left on the beach.
## What moves there is in shore_life.gd.

const BEACON := Vector3(3.4, TOP, -90.2)
const BLOWHOLE := Vector3(-5.6, 0, -105.6)  # blows you back up the cliff
const MOONBATHER := Vector3(10.6, 0, -105.4)
const HUT := Vector3(29.0, 0, -105.6)
const CASTLE := Vector3(0.6, 0, -106.3)
const FLOATS: Array[Color] = [Color(0.3, 0.95, 0.72), Color(1.0, 0.68, 0.3), Color(0.42, 0.68, 1.0)]
const DRAWINGS: Array[Array] = [  # where, and lines between points, all from -1 to 1
	[Vector3(5.5, 0, -93.95), 0, [  # a boat, somebody in it, and the moon
		[Vector2(-0.6, -0.25), Vector2(-0.35, -0.5), Vector2(0.35, -0.5), Vector2(0.6, -0.25), Vector2(-0.6, -0.25)], [Vector2(0, -0.25), Vector2(0, 0.05)], [Vector2(-0.16, 0.05), Vector2(0.16, 0.05), Vector2(0.05, 0.45), Vector2(-0.16, 0.05)], [Vector2(-0.3, -0.1), Vector2(0.75, -0.7)],
		[Vector2(-0.9, -0.62), Vector2(-0.7, -0.55), Vector2(-0.5, -0.62), Vector2(-0.3, -0.55)], [Vector2(0.2, -0.75), Vector2(0.4, -0.7), Vector2(0.6, -0.8), Vector2(0.9, -0.72)], [Vector2(0.55, 0.4), Vector2(0.72, 0.58), Vector2(0.88, 0.4), Vector2(0.72, 0.24), Vector2(0.55, 0.4)]]],
	[Vector3(15.0, 0, -97.25), 1, [  # the boat again, and something behind it
		[Vector2(-0.75, -0.4), Vector2(-0.62, -0.55), Vector2(-0.3, -0.55), Vector2(-0.17, -0.4), Vector2(-0.75, -0.4)], [Vector2(-0.55, -0.4), Vector2(-0.46, -0.12), Vector2(-0.37, -0.4)],
		[Vector2(0.85, -0.6), Vector2(0.7, -0.1), Vector2(0.78, 0.3), Vector2(0.6, 0.6), Vector2(0.25, 0.6), Vector2(-0.05, 0.38), Vector2(0.3, 0.36), Vector2(0.0, 0.2), Vector2(0.4, 0.14), Vector2(0.42, -0.1), Vector2(0.3, -0.6)], [Vector2(0.38, 0.5), Vector2(0.46, 0.44)], [Vector2(0.62, 0.62), Vector2(0.72, 0.85), Vector2(0.78, 0.5)],
		[Vector2(-0.95, -0.7), Vector2(-0.6, -0.64), Vector2(-0.2, -0.72), Vector2(0.2, -0.64), Vector2(0.9, -0.72)]]],
	[Vector3(5.5, 0, -100.55), 2, [  # the something, asleep, with a hat on. An empty boat
		[Vector2(-0.95, -0.5), Vector2(-0.7, -0.05), Vector2(-0.45, -0.5), Vector2(-0.2, 0.0), Vector2(0.05, -0.5), Vector2(0.25, 0.05), Vector2(0.65, 0.1), Vector2(0.85, -0.15), Vector2(0.4, -0.25)], [Vector2(0.45, -0.02), Vector2(0.58, -0.02)],
		[Vector2(0.25, 0.12), Vector2(0.68, 0.18), Vector2(0.56, 0.7), Vector2(0.25, 0.12)], [Vector2(-0.6, 0.65), Vector2(-0.35, 0.65), Vector2(-0.6, 0.35), Vector2(-0.35, 0.35)], [Vector2(-0.95, -0.7), Vector2(-0.4, -0.64), Vector2(0.2, -0.72), Vector2(0.9, -0.66)]]]]

var _shine := {}  # color -> the skin of a float
var _posts: Array[Transform3D] = []
var _lines: Array[Transform3D] = []


func _shore(root: Node3D) -> void:
	var before := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 1912
	var shore := Node3D.new()
	shore.name = "Shore"
	root.add_child(shore)
	_signs(shore)
	_white_road(shore)
	_whale(shore)
	_beacon(shore)
	_ledges(shore)
	_slates(shore)
	_lighthouse(shore)
	_blowhole(shore)
	_moonbather(shore)
	_boat_hut(shore)
	_sandcastle(shore)
	_washed_up(shore)
	_scatter(shore, _cone(0.05, 0.075, 1.0, 5), _dark_wood, _posts)
	_scatter(shore, _cone(0.018, 0.018, 1.0, 4), _material(Color(0.55, 0.45, 0.3)), _lines)
	thin_out(shore)
	_rng = before


## Little things are not drawn from far away, and the smallest have no shadow.
static func thin_out(all: Node3D) -> void:
	for part: MeshInstance3D in all.find_children("*", "MeshInstance3D", true, false):
		var size := (part.get_aabb().size * part.scale).length()
		if size < 0.45:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if size < 1.3 and part.position.z > -125.0 and all.find_child("Lighthouse", false, false) != part.get_parent():
			part.visibility_range_end = 30.0 if size < 0.7 else 48.0


## How high the downs are here, the way they are cut.
static func downs(z: float) -> float:
	if z > -66.5:
		return 0.0
	var row := clampf((-66.5 - z) / (-66.5 - EDGE) * 8.0, 0.0, 7.999)
	var a := lerpf(-66.5, EDGE, floorf(row) / 8.0)
	var b := lerpf(-66.5, EDGE, (floorf(row) + 1.0) / 8.0)
	return lerpf(rise(a), rise(b), row - floorf(row))


static func on_way(z: float, aside := 0.0) -> Vector3:
	return Vector3(way_x(z) + aside, downs(z), z)


## A thing between two points, for _scatter.
static func _between(a: Vector3, b: Vector3) -> Transform3D:
	var up := b - a
	var side := up.cross(Vector3.FORWARD if absf(up.normalized().z) < 0.9 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(side, up, side.cross(up.normalized())), (a + b) / 2.0)


## A rope that hangs through.
func _slack(a: Vector3, b: Vector3, sag: float, floats := 0) -> void:
	var last := a
	for i in range(1, 6):
		var part := i / 5.0
		var at := a.lerp(b, part) + Vector3.DOWN * sag * 4.0 * part * (1.0 - part)
		_lines.append(_between(last, at))
		last = at


## A glass float in its net, with a light in it.
func _glass(root: Node3D, where: Vector3, which: int, size := 0.36, lit := 0.0) -> void:
	var color := FLOATS[which % 3]
	if not _shine.has(which % 3):
		_shine[which % 3] = _material(color, 1.5)
	_add(root, _blob(), _shine[which % 3], where, Vector3.ZERO, Vector3.ONE * size)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.49
	ring.outer_radius = 0.55
	ring.rings = 8
	ring.ring_segments = 4
	for turn: Vector3 in [Vector3(0, 0, 0), Vector3(90, 30, 0), Vector3(90, 120, 0)]:
		_add(root, ring, _dark_wood, where, turn, Vector3.ONE * size)
	if lit > 0.0:
		_dim_far(_glow_light(root, where + Vector3.UP * 0.35, color, lit, 4.2))


## Small lights need not be drawn from the other end of the land.
func _dim_far(light: OmniLight3D) -> void:
	light.distance_fade_enabled = true
	light.distance_fade_begin = 28.0
	light.distance_fade_length = 10.0


# --- The way there ---

## A board on a stump that points somewhere, with a picture for those who cannot read.
func _signs(root: Node3D) -> void:
	for it: Array in [[Vector3(-11.0, 0, -34.1), Vector3(-4, 0, -38), "fish", 1.55], [Vector3(-11.0, 0, -34.1), Vector3(-18, 0, -37), "mug", 1.05], [Vector3(-20.3, 0, -56.1), Vector3(-27, 0, -58.5), "mug", 1.35], [Vector3(1.3, 0, -52.2), Vector3(0.6, 0, -60), "fish", 1.35]]:
		var to: Vector3 = (it[1] - it[0]).normalized()
		var post := Node3D.new()
		post.position = it[0]
		post.rotation.y = atan2(-to.z, to.x)  # its x points there
		root.add_child(post)
		var high: float = it[3]
		_add(post, _cone(0.08, 0.13, 1.9, 6), _dark_wood, Vector3(0, 0.9, 0), Vector3(3, 0, -4))
		_add(post, BoxMesh.new(), _wood, Vector3(0.42, high, 0), Vector3(0, 0, 4), Vector3(1.15, 0.42, 0.07))
		var tip := PrismMesh.new()
		_add(post, tip, _wood, Vector3(1.13, high + 0.05, 0), Vector3(0, 0, -86), Vector3(0.42, 0.3, 0.07))
		var pale := _material(Color(0.95, 0.85, 0.6), 0.55)
		for side: float in [-0.05, 0.05]:
			if it[2] == "fish":
				_add(post, _blob(), pale, Vector3(0.5, high, side), Vector3(0, 0, 4), Vector3(0.52, 0.24, 0.03))
				_add(post, tip, pale, Vector3(0.17, high - 0.02, side), Vector3(0, 0, -86), Vector3(0.24, 0.2, 0.03))
				_add(post, _blob(), _dark_wood, Vector3(0.63, high + 0.04, side * 1.4), Vector3.ZERO, Vector3(0.05, 0.05, 0.02))
			else:
				_add(post, BoxMesh.new(), pale, Vector3(0.4, high - 0.03, side), Vector3(0, 0, 4), Vector3(0.2, 0.22, 0.03))
				var ear := TorusMesh.new()
				ear.inner_radius = 0.045
				ear.outer_radius = 0.08
				ear.rings = 8
				ear.ring_segments = 4
				_add(post, ear, pale, Vector3(0.53, high - 0.02, side), Vector3(90, 0, 0))
				for k in 3:
					_add(post, _blob(), pale, Vector3(0.33 + 0.07 * k, high + 0.1 + 0.02 * (k % 2), side), Vector3.ZERO, Vector3(0.1, 0.09, 0.03))
		_glass(post, Vector3(0.08, 1.98 if high > 1.2 else 0.12, 0.05), 0 if it[2] == "fish" else 1, 0.22)


## White stones through the trees, and then a path of trodden chalk that winds up the hill.
func _white_road(root: Node3D) -> void:
	var stones: Array[Transform3D] = []
	var way: Array[Vector3] = [CLIFF_WAY[0], CLIFF_WAY[1], CLIFF_WAY[2]]
	for i in 2:
		var length := way[i].distance_to(way[i + 1])
		var side := way[i].direction_to(way[i + 1]).cross(Vector3.UP)
		for k in int(length / 0.62):
			var at := way[i].lerp(way[i + 1], (k + 0.5) / int(length / 0.62)) + side * (0.28 if k % 2 else -0.28) + side * _rng.randf_range(-0.12, 0.12)
			var size := _rng.randf_range(0.42, 0.68)
			stones.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(size, 0.13, size * 0.8)), at))
	var path := SurfaceTool.new()
	path.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last: Array[Vector3] = []
	var z := -64.8
	var step := 0
	while z > -93.9:
		var here: Array[Vector3] = [on_way(z, -0.95 - _rng.randf_range(0.0, 0.3)) + Vector3.UP * 0.035, on_way(z, 0.95 + _rng.randf_range(0.0, 0.3)) + Vector3.UP * 0.035]
		if not last.is_empty():
			path.set_normal((last[1] - last[0]).cross(here[0] - last[0]).normalized())
			path.set_color(Color(0.72, 0.7, 0.62, 0.5))
			for corner: Vector3 in [last[0], here[0], here[1], last[0], here[1], last[1]]:
				path.add_vertex(corner)
			for edge: float in [-1.15, 1.15]:  # white stones and shells along the edge
				if _rng.randf() < 0.75:
					var size := _rng.randf_range(0.14, 0.34)
					stones.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, 0)).scaled_local(Vector3(size, size * 0.7, size * 0.85)), on_way(z, edge + _rng.randf_range(-0.1, 0.15)) + Vector3.UP * size * 0.15))
		last = here
		if step % 3 == 0 and downs(z - 0.5) - downs(z) > 0.24:  # steps, where it is steep
			var ahead := on_way(z - 0.3) - on_way(z + 0.3)
			_add(root, BoxMesh.new(), _wood if step % 2 else _dark_wood, on_way(z) + Vector3.UP * 0.05, Vector3(_rng.randf_range(-6, 6), rad_to_deg(atan2(-ahead.x, -ahead.z)) + _rng.randf_range(-4, 4), _rng.randf_range(-1.5, 1.5)), Vector3(_rng.randf_range(1.9, 2.3), 0.13, 0.2))
		z -= 0.5
		step += 1
	_add(root, path.commit(), _chalk, Vector3.ZERO)
	_scatter(root, _rough(_ball(), 0.06, 4), _chalk, stones)
	# Glass floats, first on one side and then on the other
	var spots: Array[Vector3] = [Vector3(-1.9, 0, -55.0), Vector3(2.2, 0, -59.0), Vector3(-1.3, 0, -62.8)]
	for i in 6:
		spots.append(on_way(-71.5 - i * 3.6, 1.75 if i % 2 else -1.75))
	for i in spots.size():
		_add(root, _cone(0.13, 0.17, 0.5, 7), _dark_wood, spots[i] + Vector3.UP * 0.22, Vector3(_rng.randf_range(-7, 7), 0, _rng.randf_range(-7, 7)))
		_glass(root, spots[i] + Vector3.UP * 0.62, i, 0.42, 1.7)


## It swam in when the sea was higher, or somebody carried it. You walk in where it used to eat.
func _whale(root: Node3D) -> void:
	var bone := _material(Color(0.8, 0.77, 0.66))
	for pair: Array in [[-65.6, 1.95, 4.3, 0.25], [-68.6, 1.9, 3.1, 0.15], [-70.6, 1.85, 2.8, 0.14], [-72.6, 1.75, 2.4, 0.12]]:
		var foot := on_way(pair[0])
		for side: float in [-1.0, 1.0]:
			var last := foot + Vector3(side * pair[1], -0.3, 0)
			for k in range(1, 7):
				var part := k / 6.0
				var at := foot + Vector3(side * pair[1] * (1.0 + 0.28 * sin(part * 2.2)) * cos(part * 1.38), -0.3 + pair[2] * sin(part * 1.5), 0.25 * part)
				var thick: float = pair[3] * (1.0 - 0.55 * part)
				var piece := _add(root, _cone(thick * 0.92, thick, 1.0, 6), bone, Vector3.ZERO)
				piece.transform = _between(last, at + (at - last) * 0.08)
				last = at
		if pair[0] == -65.6:
			for side: float in [-1.0, 1.0]:
				_collider(root, _tube_shape(0.25, 2.4), foot + Vector3(side * (pair[1] + 0.25), 1.0, 0))
			# What hangs there turns in the wind: see shore_life.gd
			_slack(foot + Vector3(-1.3, 3.75, 0.2), foot + Vector3(1.3, 3.75, 0.2), 0.35)
			for k in 3:
				var at := foot + Vector3(-0.62 + 0.62 * k, 3.18 - 0.16 * (k % 2), 0.2)
				_lines.append(_between(at, at + Vector3.UP * 0.36))
				_glass(root, at, k, 0.3, 2.0 if k == 1 else 0.0)


## You see it from the forest.
func _beacon(root: Node3D) -> void:
	var rock := _rough(_ball(), 0.06, 6)
	for ring: Array in [[10, 0.85, 0.15, 0.75], [8, 0.62, 0.55, 0.62], [7, 0.5, 0.9, 0.5]]:
		for i: int in ring[0]:
			_add(root, rock, _chalk if (i + int(ring[0])) % 4 else _stone, BEACON + _on_circle(TAU * i / ring[0] + ring[1], ring[1]) + Vector3.UP * ring[2], Vector3(i * 31, i * 67, 0), Vector3(1.1, 0.75, 0.9) * ring[3])
	_collider(root, _tube_shape(1.0, 1.3), BEACON + Vector3.UP * 0.55)
	_add(root, _cone(0.62, 0.4, 0.35, 8), _material(Color(0.13, 0.12, 0.16)), BEACON + Vector3.UP * 1.25)
	for i in 5:
		_add(root, _cone(0.05, 0.07, 0.9, 5), _dark_wood, BEACON + _on_circle(i * 1.3, 0.2) + Vector3.UP * 1.5, Vector3(28, i * 74, 0))
	_glow_light(root, BEACON + Vector3(0, 2.4, 0), Color(1.0, 0.58, 0.25), 7.0, 12.0)


# --- Down the ledges ---

func _ledges(root: Node3D) -> void:
	# A rope along every edge, with floats in it
	var count := 0
	for run: Array in [[0, -96.05, 2.0, 18.4], [1, -99.35, 3.4, 7.2], [1, -99.35, 14.0, 21.4], [2, -102.65, 2.0, 17.5]]:
		var long: float = run[3] - run[2]
		var parts := maxi(1, roundi(long / 2.6))
		var last := Vector3.INF
		for i in parts + 1:
			var x: float = run[2] + long * i / parts
			var foot := Vector3(x + _rng.randf_range(-0.15, 0.15), ledge(run[0], x), run[1])
			var top := foot + Vector3(_rng.randf_range(-0.08, 0.08), 0.85, _rng.randf_range(-0.1, 0.02))
			_posts.append(_between(foot + Vector3.DOWN * 0.15, top + Vector3.UP * 0.1))
			if last != Vector3.INF:
				_slack(last, top, 0.22)
				if i % 2:
					_glass(root, (last + top) / 2.0 + Vector3.DOWN * 0.36, count, 0.26, 1.5 if count % 2 == 0 else 0.0)
				count += 1
			last = top
	# What grows in the cracks, and what fell off the wall
	var tufts: Array[Transform3D] = []
	var pinks: Array[Transform3D] = []
	var bits: Array[Transform3D] = []
	for i in 90:
		var which := i % 3
		var x := _rng.randf_range(2.0, 20.0)
		if which == 1 and x > GAP.x - 1.2 and x < GAP.y + 1.2:
			continue
		var outside := _rng.randf() < 0.35
		var at := Vector3(x, ledge(which, x), -93.75 - 3.3 * which - (2.35 if outside else _rng.randf_range(0.0, 0.3)))
		if i % 4 == 0:
			var size := _rng.randf_range(0.12, 0.4)
			bits.append(Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)).scaled_local(Vector3(1.2, 0.8, 1.0) * size), at + Vector3.UP * size * 0.2))
			continue
		for k in 5:
			var turn := Basis.from_euler(Vector3(0, TAU * k / 5.0 + i, 0)) * Basis.from_euler(Vector3(0.6, 0, 0))
			tufts.append(Transform3D(turn.scaled_local(Vector3(1, _rng.randf_range(0.2, 0.42), 1)), at + turn.y * 0.12))
		if i % 4 == 1:
			for k in 3:
				pinks.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.12), at + _on_circle(k * 2.1 + i, 0.12) + Vector3.UP * 0.34))
	_scatter(root, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.24, 0.38, 0.27)), tufts)
	_scatter(root, _blob(), _material(Color(0.95, 0.5, 0.75), 0.3), pinks)
	_scatter(root, _rough(_ball(), 0.06, 7), _chalk, bits)


## Somebody drew what happened to them, for whoever comes next.
func _slates(root: Node3D) -> void:
	var chalk: Array[Transform3D] = []
	var black := _material(Color(0.12, 0.13, 0.16))
	var wax := _material(Color(0.9, 0.85, 0.72))
	var flame := _material(Color(1.0, 0.7, 0.3), 3.0)
	for i in DRAWINGS.size():
		var foot: Vector3 = DRAWINGS[i][0]
		foot.y = ledge(DRAWINGS[i][1], foot.x)
		var board := Transform3D(Basis.from_euler(Vector3(deg_to_rad(10), PI, deg_to_rad([2.0, -3.0, 2.5][i]))), foot + Vector3(0, 0.72, 0))
		var node := Node3D.new()
		node.transform = board
		root.add_child(node)
		_add(node, BoxMesh.new(), black, Vector3.ZERO, Vector3.ZERO, Vector3(1.9, 1.3, 0.07))
		for edge: float in [-1.0, 1.0]:
			_add(node, BoxMesh.new(), _wood, Vector3(0, 0.67 * edge, 0.01), Vector3(0, 0, edge), Vector3(2.1, 0.1, 0.12))
			_add(node, BoxMesh.new(), _dark_wood, Vector3(0.97 * edge, 0, 0.01), Vector3(0, 0, edge), Vector3(0.1, 1.4, 0.12))
		for line: Array in DRAWINGS[i][2]:
			for k in line.size() - 1:
				var a := Vector3(line[k].x * 0.88, line[k].y * 0.6, 0.045)
				var b := Vector3(line[k + 1].x * 0.88, line[k + 1].y * 0.6, 0.045)
				var stroke := _between(a, b + (b - a).normalized() * 0.02)
				stroke.basis.x = stroke.basis.x * 0.035
				stroke.basis.z = stroke.basis.z * 0.02
				chalk.append(board * stroke)
		for k in 4:
			var at := foot + Vector3([-1.25, -1.05, 1.12, 1.3][k], 0, -0.35 - 0.12 * (k % 2))
			var tall: float = [0.22, 0.12, 0.27, 0.14][k]
			_add(root, _cone(0.05, 0.06, tall, 6), wax, at + Vector3.UP * tall / 2.0)
			_add(root, _blob(), flame, at + Vector3.UP * (tall + 0.06), Vector3.ZERO, Vector3(0.06, 0.13, 0.06))
		_dim_far(_glow_light(root, foot + Vector3(0, 0.75, -1.0), Color(1.0, 0.68, 0.35), 2.4, 4.0))
	_scatter(root, BoxMesh.new(), _material(Color(0.92, 0.92, 0.86), 0.5), chalk)


# --- Out at sea ---

## Whoever minds it has had a drink, and so had whoever built it. Its beam turns in shore_life.gd.
func _lighthouse(root: Node3D) -> void:
	var tower := Node3D.new()
	tower.name = "Lighthouse"
	tower.position = LIGHTHOUSE
	tower.rotation_degrees = Vector3(2, 0, -4)
	root.add_child(tower)
	var white := _material(Color(0.78, 0.76, 0.7))
	var red := _material(Color(0.62, 0.14, 0.13))
	var wide := 1.75
	for i in 5:
		_add(tower, _cone(wide - 0.16, wide, 1.62, 10), white if i % 2 else red, Vector3(0.05 * sin(i * 2.0), 0.6 + 1.6 * i, 0.05 * cos(i * 2.0)), Vector3(0, i * 9, 1.2 * sin(i * 1.7)))
		wide -= 0.17
	_add(tower, _cone(1.35, 1.1, 0.22, 10), _dark_wood, Vector3(0, 7.9, 0))
	for i in 10:
		_add(tower, _cone(0.03, 0.03, 0.55, 4), _dark_wood, _on_circle(TAU * i / 10.0, 1.25) + Vector3.UP * 8.25)
	_add(tower, _cone(0.55, 0.55, 1.1, 8), _material(Color(1.0, 0.85, 0.5), 3.0), Vector3(0, 8.6, 0))
	for i in 5:
		_add(tower, BoxMesh.new(), _dark_wood, _on_circle(TAU * i / 5.0, 0.6) + Vector3.UP * 8.6, Vector3(0, 72 * i, 0), Vector3(0.09, 1.15, 0.09))
	var hat := _material(Color(0.24, 0.17, 0.32))
	_add(tower, _cone(1.15, 1.3, 0.12, 12), hat, Vector3(0, 9.2, 0), Vector3(3, 0, 5))
	_add(tower, _cone(0.42, 0.85, 1.0, 9), hat, Vector3(0, 9.7, 0), Vector3(0, 0, 4))
	_add(tower, _cone(0.05, 0.42, 1.2, 8), hat, Vector3(-0.22, 10.6, 0), Vector3(0, 0, 24))
	_add(tower, _cone(0.87, 0.9, 0.16, 9), _material(Color(0.8, 0.6, 0.25)), Vector3(0, 9.32, 0), Vector3(0, 0, 4))
	for i in 3:  # somebody is up
		_add(tower, BoxMesh.new(), _material(Color(1.0, 0.72, 0.35), 2.2), Vector3(-1.45 + 0.28 * i, 1.6 + 2.1 * i, 0.55), Vector3(0, -70, 0), Vector3(0.4, 0.55, 0.3))
	_glow_light(tower, Vector3(0, 8.6, 1.5), Color(1.0, 0.8, 0.5), 4.0, 9.0)


# --- On the beach ---

## The sea has dug a hole under the cliff, and breathes through it.
func _blowhole(root: Node3D) -> void:
	var rock := _rough(_ball(), 0.06, 8)
	var foot := BLOWHOLE + Vector3.UP * sand(BLOWHOLE.z)
	for i in 13:
		var size := _rng.randf_range(0.45, 0.75)
		_add(root, rock, _stone if i % 3 else _chalk, foot + _on_circle(TAU * i / 13.0, 1.25 + 0.1 * (i % 2)) + Vector3.UP * 0.02, Vector3(i * 23, i * 71, 0), Vector3(1.2, 0.6, 0.9) * size)
	_add(root, _cone(1.15, 1.15, 0.03, 12), _material(Color(0.13, 0.15, 0.17)), foot + Vector3.UP * 0.01)
	_add(root, _cone(0.8, 0.8, 0.03, 11), _material(Color(0.03, 0.07, 0.09)), foot + Vector3.UP * 0.03)
	_add(root, _cone(0.5, 0.5, 0.03, 10), _material(Color(0.07, 0.36, 0.38), 0.5), foot + Vector3.UP * 0.045)
	for i in 7:  # arrows, laid in shells: up
		_add(root, rock, _material(Color(0.95, 0.8, 0.7), 0.3), foot + Vector3(1.9 - 0.3 * absf(i - 3.0) + 0.3, 0.02, (i - 3) * 0.22), Vector3(0, i * 40, 0), Vector3(0.16, 0.08, 0.13))
	_dim_far(_glow_light(root, foot + Vector3.UP * 0.6, Color(0.3, 0.95, 0.9), 2.2, 4.0))


## He came for a week.
func _moonbather(root: Node3D) -> void:
	var spot := Node3D.new()
	spot.name = "Moonbather"
	spot.position = MOONBATHER + Vector3.UP * sand(MOONBATHER.z)
	spot.rotation_degrees.y = 24.0
	root.add_child(spot)
	var bone := _material(Color(0.85, 0.81, 0.7))
	var cream := _material(Color(0.82, 0.74, 0.58))
	var red := _material(Color(0.62, 0.16, 0.15))
	for x: float in [0.0, 1.7]:  # two chairs; the other one is for you
		for side: float in [-0.36, 0.36]:
			_add(spot, BoxMesh.new(), _wood, Vector3(x + side, 0.42, 0.35), Vector3(-52, 0, 0), Vector3(0.06, 0.07, 1.5))
			_add(spot, BoxMesh.new(), _dark_wood, Vector3(x + side, 0.3, -0.1), Vector3(24, 0, 0), Vector3(0.06, 0.07, 1.5))
		for k in 7:
			var part := k / 6.0
			_add(spot, BoxMesh.new(), red if k % 2 else cream, Vector3(x, 0.92 - 0.66 * sin(part * 1.6), 0.82 - part * 1.45), Vector3(lerpf(-58, 8, part), 0, 0), Vector3(0.66, 0.03, 0.29))
	# A skeleton, stretched out
	_add(spot, _blob(), bone, Vector3(0, 1.14, 0.72), Vector3(-20, 0, 8), Vector3(0.34, 0.36, 0.36))
	_add(spot, BoxMesh.new(), bone, Vector3(0.01, 0.98, 0.62), Vector3(-20, 0, 8), Vector3(0.2, 0.1, 0.18))
	var black := _material(Color(0.02, 0.02, 0.03))
	for side: float in [-0.085, 0.085]:
		_add(spot, BoxMesh.new(), black, Vector3(side, 1.17 + side * 0.14, 0.545), Vector3(-20, 0, 8), Vector3(0.14, 0.1, 0.03))
	_add(spot, BoxMesh.new(), black, Vector3(0, 1.19, 0.555), Vector3(-20, 0, 8), Vector3(0.34, 0.025, 0.02))
	_add(spot, _cone(0.03, 0.03, 0.75, 5), bone, Vector3(0, 0.68, 0.42), Vector3(-42, 0, 0))
	for k in 4:
		var rib := TorusMesh.new()
		rib.inner_radius = 0.13 - 0.012 * k
		rib.outer_radius = 0.165 - 0.012 * k
		rib.rings = 9
		rib.ring_segments = 4
		_add(spot, rib, bone, Vector3(0, 0.88 - 0.1 * k, 0.53 - 0.085 * k), Vector3(-42, 0, 0), Vector3(1.3, 1, 0.9))
	_add(spot, _blob(), bone, Vector3(0, 0.42, 0.12), Vector3.ZERO, Vector3(0.34, 0.16, 0.2))
	for side: float in [-1.0, 1.0]:
		for bit: Array in [[Vector3(0.12, 0.42, 0.1), Vector3(0.16, 0.62, -0.38)], [Vector3(0.16, 0.62, -0.38), Vector3(0.12, 0.16, -0.85)], [Vector3(0.12, 0.12, -0.85), Vector3(0.14, 0.26, -1.0)], [Vector3(0.2, 0.9, 0.58), Vector3(0.42, 0.7, 0.3)], [Vector3(0.42, 0.7, 0.3), Vector3(0.36, 0.72, -0.05)]]:
			var limb := _add(spot, _cone(0.026, 0.032, 1.0, 5), bone, Vector3.ZERO)
			limb.transform = _between(bit[0] * Vector3(side, 1, 1), bit[1] * Vector3(side, 1, 1))
	var hat := _material(Color(0.35, 0.2, 0.5))
	_add(spot, _cone(0.36, 0.38, 0.03, 10), hat, Vector3(0.0, 1.27, 0.79), Vector3(26, 0, 6))
	_add(spot, _cone(0.02, 0.2, 0.55, 8), hat, Vector3(-0.03, 1.52, 0.9), Vector3(26, 0, 9))
	# A parasol against the moon, a drink with one of its own
	_add(spot, _cone(0.035, 0.045, 2.5, 6), _wood, Vector3(0.88, 1.2, 0.75), Vector3(4, 0, -7))
	for k in 8:
		var part := SurfaceTool.new()
		part.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		for three: Array in [[Vector3(0, 0.55, 0), _on_circle(a, 1.0) + Vector3.UP * 0.28, _on_circle(b, 1.0) + Vector3.UP * 0.28], [_on_circle(a, 1.0) + Vector3.UP * 0.28, _on_circle(a, 1.6) + Vector3.DOWN * 0.08, _on_circle(b, 1.6) + Vector3.DOWN * 0.08], [_on_circle(a, 1.0) + Vector3.UP * 0.28, _on_circle(b, 1.6) + Vector3.DOWN * 0.08, _on_circle(b, 1.0) + Vector3.UP * 0.28]]:
			part.set_normal((three[2] - three[0]).cross(three[1] - three[0]).normalized())
			for corner: Vector3 in three:
				part.add_vertex(corner)
		var cloth := (red if k % 2 else cream).duplicate() as StandardMaterial3D
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_add(spot, part.commit(), cloth, Vector3(1.02, 2.12, 0.8), Vector3(9, 0, -12))
	_add(spot, _cone(0.2, 0.24, 0.42, 8), _wood, Vector3(0.84, 0.2, 0.05))
	_add(spot, _cone(0.09, 0.05, 0.2, 7), _material(Color(0.35, 0.95, 0.5), 1.2), Vector3(0.84, 0.51, 0.05))
	_add(spot, _cone(0.0, 0.1, 0.05, 6), _material(Color(1.0, 0.4, 0.6), 0.6), Vector3(0.9, 0.7, 0.05), Vector3(0, 0, -20))
	_dim_far(_glow_light(spot, Vector3(0.84, 1.0, -0.2), Color(0.5, 1.0, 0.65), 1.6, 3.2))
	_collider(spot, _tube_shape(0.5, 1.0), Vector3(0, 0.4, 0.2))


## Half a boat makes a whole roof.
func _boat_hut(root: Node3D) -> void:
	var hut := Node3D.new()
	hut.name = "BoatHut"
	hut.position = HUT + Vector3.UP * sand(HUT.z)
	hut.rotation_degrees.y = 62.0
	root.add_child(hut)
	var paint := _material(Color(0.2, 0.38, 0.42))
	for i in 9:  # upside down, a plank at a time, propped up on one side
		var along := (i - 4) * 0.56
		var full := sqrt(maxf(0.08, 1.0 - pow(absf(along) / 2.75, 2.6)))
		for k in 9:
			var a := lerpf(-1.62, 1.62, k / 8.0)
			if (i * 5 + k * 3) % 17 == 0:
				continue  # rain gets in
			_add(hut, BoxMesh.new(), paint if k in [0, 1, 7, 8] else _wood if (i + k) % 3 else _dark_wood, Vector3(sin(a) * 1.45 * full, 0.75 + cos(a) * 1.25 * full - 0.25 * sin(a), along), Vector3(0, 0, -rad_to_deg(a) - 6), Vector3(0.56, 0.06, 0.58))
	_add(hut, BoxMesh.new(), _dark_wood, Vector3(0, 2.05, 0), Vector3.ZERO, Vector3(0.12, 0.16, 4.6))
	for post: Vector3 in [Vector3(-1.35, 0.45, -1.7), Vector3(-1.35, 0.45, 1.7), Vector3(-1.45, 0.45, 0.0)]:
		_add(hut, _cone(0.07, 0.09, 1.1, 6), _dark_wood, post, Vector3(3, 0, 4))
	var back := BoxShape3D.new()
	back.size = Vector3(0.5, 1.6, 4.6)
	_collider(hut, back, Vector3(1.4, 0.7, 0))
	var roof := BoxShape3D.new()
	roof.size = Vector3(1.9, 0.5, 4.4)
	_collider(hut, roof, Vector3(0, 1.78, 0))
	# Somebody sleeps here when it is not raining
	_add(hut, BoxMesh.new(), _material(Color(0.5, 0.22, 0.2)), Vector3(0.55, 0.14, 0.4), Vector3(0, 3, 0), Vector3(0.85, 0.16, 1.9))
	_add(hut, _blob(), _material(Color(0.75, 0.7, 0.58)), Vector3(0.55, 0.3, 1.2), Vector3.ZERO, Vector3(0.6, 0.24, 0.4))
	_solid_box(hut, Vector3(0.6, 0.5, 0.6), _wood, Vector3(0.7, 0.25, -1.4), Vector3(0, 15, 0))
	_add(hut, _cone(0.02, 0.02, 0.5, 4), _dark_wood, Vector3(0, 1.8, -0.4))
	_glass(hut, Vector3(0, 1.45, -0.4), 1, 0.34)
	_dim_far(_glow_light(hut, Vector3(-0.3, 1.3, -0.4), Color(1.0, 0.68, 0.32), 3.6, 6.0))
	# Fish on a line, drying
	var from := Vector3(-1.5, 1.35, 2.3)
	var to := Vector3(-3.9, 1.35, 1.6)
	for end: Vector3 in [to]:
		_add(hut, _cone(0.05, 0.08, 1.6, 5), _dark_wood, end + Vector3.DOWN * 0.6, Vector3(0, 0, 5))
	var line := _add(hut, _cone(0.014, 0.014, 1.0, 4), _wood, Vector3.ZERO)
	line.transform = _between(from, to)
	var scales := _material(Color(0.55, 0.62, 0.68))
	for i in 5:
		var at := from.lerp(to, (i + 0.7) / 5.4)
		var long := _rng.randf_range(0.32, 0.5)
		_add(hut, _blob(), scales, at + Vector3.DOWN * (0.12 + long / 2.0), Vector3(0, i * 25, _rng.randf_range(-6, 6)), Vector3(0.09, long, 0.2))
		_add(hut, _cone(0.02, 0.11, 0.14, 4), scales, at + Vector3.DOWN * 0.07, Vector3(0, i * 25, 0), Vector3(0.5, 1, 1))


## You may recognise it.
func _sandcastle(root: Node3D) -> void:
	var spot := Node3D.new()
	spot.position = CASTLE + Vector3.UP * sand(CASTLE.z)
	spot.rotation_degrees.y = -18.0
	root.add_child(spot)
	var sand_ := _material(Color(0.68, 0.58, 0.42))
	var damp := _material(Color(0.46, 0.38, 0.28))
	_add(spot, _cone(0.75, 1.0, 0.16, 12), damp, Vector3(0, 0.04, 0))
	_add(spot, BoxMesh.new(), sand_, Vector3(0.05, 0.3, 0), Vector3.ZERO, Vector3(0.7, 0.4, 0.5))
	for tower: Array in [[Vector3(-0.42, 0, 0.1), 0.17, 0.85], [Vector3(0.45, 0, 0.26), 0.13, 0.55], [Vector3(0.45, 0, -0.26), 0.13, 0.5], [Vector3(-0.1, 0, -0.3), 0.12, 0.6]]:
		_add(spot, _cone(tower[1], tower[1] * 1.2, tower[2], 8), sand_, tower[0] + Vector3.UP * tower[2] / 2.0)
		_add(spot, _cone(0.0, tower[1] * 1.35, tower[1] * 2.0, 8), damp, tower[0] + Vector3.UP * (tower[2] + tower[1] * 0.9))
	_add(spot, BoxMesh.new(), _dark_wood, Vector3(0.1, 0.22, 0.255), Vector3.ZERO, Vector3(0.14, 0.2, 0.02))
	_add(spot, _cone(0.008, 0.008, 0.4, 4), _dark_wood, Vector3(-0.42, 1.35, 0.1))
	_add(spot, BoxMesh.new(), _material(Color(0.75, 0.2, 0.2)), Vector3(-0.32, 1.47, 0.1), Vector3(0, 0, -5), Vector3(0.2, 0.12, 0.01))
	_add(spot, _cone(0.2, 0.15, 0.32, 9), _material(Color(0.3, 0.5, 0.75)), Vector3(1.15, 0.13, 0.35), Vector3(0, 0, 76))
	_add(spot, _cone(0.02, 0.02, 0.5, 5), _wood, Vector3(0.95, 0.25, -0.3), Vector3(20, 0, -14))


## Wood, weed, and a letter that nobody has opened yet.
func _washed_up(root: Node3D) -> void:
	var weed: Array[Transform3D] = []
	var old := _material(Color(0.5, 0.47, 0.43))
	var limb := _rough(_cone(0.07, 0.17, 1.0, 6), 0.03, 11)
	for i in 9:
		var at := Vector3([-30.0, -17.5, -8.6, -1.5, 7.6, 13.2, 20.0, 25.5, 32.5][i], 0, _rng.randf_range(-107.4, -106.2))
		if at.distance_to(WRECK) < 5.0:
			continue
		at.y = sand(at.z)
		var turn := _rng.randf_range(50.0, 130.0)
		var long := _rng.randf_range(1.2, 2.3)
		_add(root, limb, old, at + Vector3.UP * 0.1, Vector3(90, turn, 0), Vector3(1, long, 1))
		_add(root, limb, old, at + Vector3(0.1, 0.32, 0.1), Vector3(38, turn + 50, 0), Vector3(0.55, long * 0.4, 0.55))
		for k in 9:
			var where := at + Vector3(_rng.randf_range(-1.6, 1.6), 0.03, _rng.randf_range(-0.6, 0.4))
			where.y = sand(where.z) + 0.03
			weed.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(_rng.randf_range(0.3, 0.8), 0.05, 0.09)), where))
	_scatter(root, _blob(), _material(Color(0.15, 0.24, 0.14)), weed)
	var bottle := Node3D.new()
	bottle.position = Vector3(13.4, sand(-107.6) + 0.07, -107.6)
	bottle.rotation_degrees = Vector3(0, 30, 82)
	root.add_child(bottle)
	_add(bottle, _cone(0.09, 0.09, 0.3, 8), _material(Color(0.3, 0.75, 0.5), 0.5), Vector3.ZERO)
	_add(bottle, _cone(0.035, 0.08, 0.14, 7), _material(Color(0.3, 0.75, 0.5), 0.5), Vector3(0, 0.22, 0))
	_add(bottle, _cone(0.035, 0.035, 0.07, 6), _wood, Vector3(0, 0.32, 0))
	_add(bottle, _cone(0.05, 0.05, 0.2, 6), _material(Color(0.95, 0.88, 0.7), 0.7), Vector3(0.02, 0, 0.06))
