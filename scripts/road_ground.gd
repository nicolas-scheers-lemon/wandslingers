class_name RoadGround
extends RefCounted
## What everything on the Monkey Road stands on or hangs from: rock in old Japan, buildings in Shibuya, never a pole that
## goes down into nothing. And what lies and stands in the streets of Shibuya. monkey_road.gd owns one of these.

const VERGE := 2.3  # from the middle of the path between the gates to where the rock ends
const ROOF := 5.2  # how far below its boards the roof is that a scaffold stands on

var r: MonkeyRoad
var _own := {}  # meshes that are only used here


func _init(road: MonkeyRoad) -> void:
	r = road


# --- Rock and buildings ---

## Something to stand on, with its top at this spot. Keep it narrower than what it carries, or it looks like a ledge.
func foot(node: Node3D, at: Vector3, size: Vector2, deep := 15.0) -> void:
	if r._now.neon:
		r._add(node, r._box(), r._glass, at + Vector3.DOWN * (0.2 + deep / 2.0), Vector3.ZERO, Vector3(size.x, deep, size.y))
		r._add(node, r._box(), r._paint(Color(0.15, 0.15, 0.19)), at + Vector3.DOWN * 0.15, Vector3.ZERO, Vector3(size.x + 0.12, 0.3, size.y + 0.12))
		return
	var many := ceili(deep / 3.0)
	for i in many:
		var thin := 1.0 - 0.07 * i
		r._add(node, r._tube(0.5, 0.45, 1.0, 7), r._paint(r._rock), at + Vector3(_wild(0.08), -1.5 - i * 2.9, _wild(0.08)), Vector3(_wild(3.0) if i else 0.0, r._rng.randf() * 90.0, _wild(3.0) if i else 0.0),
			Vector3(size.x * thin, 3.0, size.y * thin))


func _wild(much: float) -> float:
	return r._rng.randf_range(-much, much)


## A needle of rock beside the road, or a tower block. Its top is at this spot.
func spire(node: Node3D, at: Vector3, wide: float, deep: float) -> void:
	if r._now.neon:
		foot(node, at, Vector2(wide, wide) * 1.15, deep)
		return
	var stone := r._paint(r._rock)
	r._add(node, r._tube(0.3, 0.5, 1.0, 7), stone, at + Vector3.DOWN * 1.6, Vector3(_wild(3.0), r._rng.randf() * 90.0, _wild(3.0)), Vector3(wide, 3.6, wide))
	r._add(node, r._tube(0.46, 0.75, 1.0, 7), stone, at + Vector3.DOWN * (3.0 + (deep - 3.0) / 2.0), Vector3(0, r._rng.randf() * 90.0, 0), Vector3(wide, deep - 3.0, wide))
	for i in 3:
		r._add(node, r._stonework(i), stone, at + Vector3(_wild(0.4) * wide, -2.4 - i * 2.1, _wild(0.4) * wide), Vector3(0, r._rng.randf() * 360.0, 0), Vector3.ONE * wide * r._rng.randf_range(0.35, 0.55))
	r._add(node, r._ball(), r._paint(Color(0.16, 0.27, 0.16)), at + Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(wide * 0.66, 0.3, wide * 0.66))


## A rope of straw as thick as your leg, with paper slips, from one rock to the other. It hangs through a little.
func holy_rope(node: Node3D, from: Vector3, to: Vector3, low: float) -> void:
	var straw := r._paint(Color(0.66, 0.55, 0.32))
	var paper := r._paint(Color(0.92, 0.92, 0.96), 0.25)
	var before := from
	for i in range(1, 9):
		var part := i / 8.0
		var next := from.lerp(to, part) + Vector3.DOWN * low * 4.0 * part * (1.0 - part)
		var thick := 0.15 + 0.09 * sin(PI * (part - 0.0625))
		strut(node, before, next, thick, straw)
		if i in [2, 3, 6, 7]:
			for k in 3:
				r._add(node, r._box(), paper, before + Vector3(0.07 * (k % 2), -thick - 0.14 - 0.2 * k, 0), Vector3(0, 0, 14 if k % 2 else -14), Vector3(0.17, 0.23, 0.02))
		before = next


## A beam from here to there.
func strut(node: Node3D, from: Vector3, to: Vector3, thick: float, skin: Material) -> void:
	var m := r._add(node, r._tube(1.0, 1.0, 1.0, 7), skin, (from + to) / 2.0)
	m.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized())).scaled_local(Vector3(thick, from.distance_to(to) + 0.05, thick))


## What the log or the wrecking ball hangs from: a rope between two rocks, or a girder from roof to roof.
func gallows(node: Node3D, at: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		spire(node, at + Vector3(6.3 * side, 0.35 if r._now.neon else 1.0 + 0.5 * side * _wild(1.0), 0), 1.5, 18.0)
	if not r._now.neon:
		holy_rope(node, at + Vector3(-6.2, 0.75, 0), at + Vector3(6.2, 0.75, 0), 0.75)
		return
	var steel := r._paint(Color(0.75, 0.42, 0.08))
	for y: float in [0.1, 0.75]:
		r._add(node, r._box(), steel, at + Vector3(0, y, 0), Vector3.ZERO, Vector3(12.4, 0.16, 0.36))
	for i in 12:
		r._add(node, r._box(), steel, at + Vector3(i - 5.5, 0.42, 0), Vector3(0, 0, 45 if i % 2 else -45), Vector3(0.1, 0.85, 0.12))
	for side: float in [-1.0, 1.0]:
		r._add(node, r._box(), r._paint(Color(1.0, 0.25, 0.2), 1.8), at + Vector3(5.4 * side, 0.95, 0), Vector3.ZERO, Vector3(0.16, 0.2, 0.16))


## The bed of the path between the gates: the rock is wider than the path and the gates stand on it. So can you.
func causeway(body: Node3D, size: Vector2) -> void:
	var wide := VERGE * 2.0
	if r._now.neon:
		r._add(body, r._box(), r._paint(Color(0.15, 0.15, 0.19)), Vector3(0, -0.27, 0), Vector3.ZERO, Vector3(wide, 0.5, size.y))
		r._add(body, r._box(), r._paint(r._neon, 1.4), Vector3(0, -0.4, 0), Vector3.ZERO, Vector3(wide + 0.06, 0.06, size.y + 0.06))
		r._add(body, r._box(), r._glass, Vector3(0, -8.5, 0), Vector3.ZERO, Vector3(wide * 0.95, 16.0, size.y * 0.96))
		return
	r._add(body, r._box(), r._paint(Color(0.19, 0.27, 0.17)), Vector3(0, -0.17, 0), Vector3.ZERO, Vector3(wide, 0.3, size.y))
	r._add(body, r._box(), r._paving[r._now.floor], Vector3(0, -0.85, 0), Vector3.ZERO, Vector3(wide * 0.985, 1.1, size.y * 0.985))
	var down := -1.3
	for i in 5:  # a ridge that gets thinner
		var tall := 1.8 + i * 0.8
		r._add(body, r._box(), r._paint(r._rock), Vector3(_wild(0.1), down - tall / 2.0, 0), Vector3(_wild(1.5), _wild(3.0), _wild(1.5)), Vector3(wide * (0.9 - 0.1 * i), tall + 0.5, size.y * (0.94 - 0.07 * i)))
		down -= tall
	for i in int(size.y * 1.6):
		var side := 1.0 if i % 2 else -1.0
		var spot := Vector3((VERGE - 0.1) * side, 0, r._rng.randf_range(-0.46, 0.46) * size.y)
		r._add(body, r._tube(0.0, 0.04, 0.4, 3), r._paint(Color(0.24, 0.42, 0.2)), spot + Vector3.UP * 0.12, Vector3(_wild(20), 0, _wild(20)))
		if i % 3 == 0:
			r._add(body, r._stonework(i % 3), r._paint(r._rock), Vector3((VERGE - 0.45) * side, r._rng.randf_range(-2.4, -1.5), spot.z), Vector3(0, r._rng.randf() * 360.0, 0), Vector3.ONE * r._rng.randf_range(0.5, 0.8))


## The top of the wall under a scaffold, for every bay of it.
func roofs(piece: Dictionary) -> Dictionary:
	var end: float = piece.plats[-1].at.z - piece.plats[-1].size.y / 2.0
	var bays := maxi(3, roundi(-end / 3.2))
	var step := end / bays
	var heights: Array[float] = []
	for i in bays + 1:  # it steps up along with the boards
		var high := 0.0
		for plat: Dictionary in piece.plats:
			if plat.at.z > step * i - 2.0:
				high = maxf(high, plat.at.y + plat.get("high", 0.0))
		heights.append(high)
	return {"bays": bays, "step": step, "heights": heights}


## How high the roof is under this spot of a scaffold.
func roof_at(piece: Dictionary, z: float) -> float:
	var it := roofs(piece)
	return it.heights[clampi(roundi(z / it.step), 0, it.bays)] - ROOF


## The house that is being built, or the castle wall that is being mended. Whoever lands on it has lost the climb.
func under_scaffold(node: Node3D, piece: Dictionary) -> void:
	var it := roofs(piece)
	for i in it.bays + 1:
		var from: float = minf(-0.35, it.step * (i - 0.5))
		var to: float = it.step * minf(i + 0.5, it.bays + 0.15)
		var top := Vector3(0, it.heights[i] - ROOF, (from + to) / 2.0)
		var size := Vector2(8.6, from - to)
		var ground := StaticBody3D.new()
		ground.collision_mask = 0
		ground.position = top
		ground.set_meta("lost", true)
		node.add_child(ground)
		var solid := CollisionShape3D.new()
		solid.shape = BoxShape3D.new()
		(solid.shape as BoxShape3D).size = Vector3(size.x, 0.5, size.y)
		solid.position.y = -0.25
		ground.add_child(solid)
		if piece.neon:
			r._add(node, r._box(), r._streets[r._now.floor], top + Vector3.DOWN * 0.15, Vector3.ZERO, Vector3(size.x, 0.3, size.y))
			r._add(node, r._box(), r._glass, top + Vector3.DOWN * 7.8, Vector3.ZERO, Vector3(size.x * 0.97, 15.0, size.y))
			if i % 2:
				r._add(node, r._box(), r._paint(Color(0.42, 0.43, 0.48)), top + Vector3(2.0 if i % 4 == 1 else -2.0, 0.4, 0), Vector3.ZERO, Vector3(1.3, 0.8, 1.0))
			continue
		for k in 4:  # castle walls lean, and are wider at the foot
			r._add(node, r._box(), r._paving[r._now.floor] if k < 2 else r._paint(r._rock), top + Vector3.DOWN * (1.5 + k * 3.4), Vector3.ZERO, Vector3(size.x + k * 0.7, 3.4 if k else 3.0, size.y))
		for side: float in [-1.0, 1.0]:
			r._add(node, r._box(), r._paint(Color(0.72, 0.68, 0.58)), top + Vector3(4.15 * side, 0.4, 0), Vector3.ZERO, Vector3(0.22, 0.8, size.y))
			r._add(node, r._tube(0.05, 0.42, 0.3, 4), r._tiles, top + Vector3(4.15 * side, 0.92, 0), Vector3(0, 45, 0), Vector3(1, 1, 1))
			r._add(node, r._box(), r._tiles, top + Vector3(4.15 * side, 0.85, 0), Vector3.ZERO, Vector3(0.55, 0.12, size.y))


## The bearing of a water wheel: masonry that gets wider on the outside only.
func bearing(node: Node3D, hub: Vector3, side: float) -> void:
	for i in 6:
		var thick := 0.75 + 0.32 * i
		r._add(node, r._box(), r._paving[r._now.floor], hub + Vector3((2.2 + thick / 2.0) * side, 0.45 - 1.3 - i * 2.7, 0), Vector3.ZERO, Vector3(thick, 2.7, 1.5 + 0.55 * i))
	r._add(node, r._box(), r._paint(MonkeyRoad.RED), hub + Vector3(2.6 * side, 0.6, 0), Vector3.ZERO, Vector3(1.0, 0.24, 1.8))


## The loop line runs over arches: old brick ones, or concrete.
func viaduct(node: Node3D, piece: Dictionary, from: float, to: float) -> void:
	var skin: Material = r._paint(Color(0.2, 0.2, 0.25)) if piece.neon else r._paving[piece.floor]
	var spans := maxi(1, roundi((from - to) / 11.0))
	var span := (to - from) / spans
	var stones := []
	for i in spans + 1:
		var z := from + span * i
		r._add(node, r._box(), skin, Vector3(0, -11.0, z), Vector3.ZERO, Vector3(8.0, 15.0, 1.7))
		r._add(node, r._box(), skin, Vector3(0, -7.0, z), Vector3.ZERO, Vector3(8.3, 0.4, 2.1))
		if i == spans:
			break
		for k in 10:  # half an ellipse from pier to pier
			var a := PI * k / 10.0
			var b := PI * (k + 1) / 10.0
			var half := span / 2.0
			var p := Vector3(0, -6.8 + 3.0 * sin(a), z + half - cos(a) * half)
			var q := Vector3(0, -6.8 + 3.0 * sin(b), z + half - cos(b) * half)
			var up := (q - p).normalized()
			var basis_ := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)).scaled_local(Vector3(7.8, p.distance_to(q) + 0.25, 0.7))
			stones.append(Transform3D(basis_, (p + q) / 2.0))
			# and what fills it up to the rails
			var top := -3.4
			var high := top - minf(p.y, q.y)
			if high > 0.5:
				stones.append(Transform3D(Basis.from_scale(Vector3(7.5, high, absf(q.z - p.z) + 0.02)), Vector3(0, top - high / 2.0, (p.z + q.z) / 2.0)))
	many(node, stones, r._box(), skin)


func many(node: Node3D, some: Array, mesh: Mesh, skin: Material) -> void:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = mesh
	all.instance_count = some.size()
	for i in some.size():
		all.set_instance_transform(i, some[i])
	var row := MultiMeshInstance3D.new()
	row.multimesh = all
	row.material_override = skin
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(row)


## A train that slides to and fro needs something to slide on.
func shunting_track(node: Node3D, plat: Dictionary) -> void:
	var way: Vector3 = plat.way
	var across := absf(way.x) > absf(way.z)
	var long: float = way.length() + (plat.size.x if across else plat.size.y) / 2.0 + (0.7 if across else 1.6)
	var line := Node3D.new()
	line.position = plat.at + Vector3.DOWN * 2.62
	line.rotation.y = atan2(way.x, way.z)
	node.add_child(line)
	var dark := r._paint(Color(0.17, 0.17, 0.21))
	r._add(line, r._box(), dark, Vector3(0, -0.4, 0), Vector3.ZERO, Vector3(2.0, 0.5, long * 2.0))
	for side: float in [-1.0, 1.0]:
		r._add(line, r._box(), r._paint(Color(0.45, 0.46, 0.5)), Vector3(0.7 * side, -0.07, 0), Vector3.ZERO, Vector3(0.12, 0.14, long * 2.0))
		if across:
			foot(line, Vector3(0, -0.62, (long - 1.1) * side), Vector2(2.6, 2.4))
			r._add(line, r._box(), r._paint(Color(1.0, 0.75, 0.05), 0.6), Vector3(0, 0.25, long * side), Vector3.ZERO, Vector3(1.9, 0.5, 0.2))
	if not across:
		foot(line, Vector3(0, -0.62, 0), Vector2(1.5, 2.6))


## The arm that holds a roof or a sign out from the wall of a tower.
func bracket(body: Node3D, city: bool, back: float) -> void:
	var skin := r._paint(Color(0.3, 0.31, 0.36)) if city else r._paint(MonkeyRoad.RED)
	for side: float in [-0.45, 0.45]:
		strut(body, Vector3(side, -0.34, 0.35), Vector3(side, -0.34, -back), 0.085, skin)
		strut(body, Vector3(side, -0.36, 0.2), Vector3(side, -1.5, -back), 0.075, skin)


# --- Streets ---

func _letter(node: Node3D, which: String, at: Vector3, turn: float, size: Vector2) -> void:
	var m := r._add(node, r._letter(which), r._skin("road_paint"), Vector3.ZERO)
	# flat on the ground, longer than it is wide, because you see it from low down
	m.transform = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2.0).scaled_local(Vector3(size.x, size.y, 1)), at) * Transform3D(Basis.IDENTITY, Vector3(-0.5, -0.5, 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Somebody's instructions, one sign under the other, the first one farthest from you.
func write(node: Node3D, word: String, at: Vector3, turn: float, size := Vector2(1.5, 1.9)) -> void:
	var letters := word.split(" ")
	for i in letters.size():
		_letter(node, letters[i], at + Basis(Vector3.UP, turn) * Vector3(0, 0, (i - (letters.size() - 1) / 2.0) * (size.y + 0.25)), turn, size)


## An arrow on the road: "on", or "left" and "right", or both ways out of three.
func arrow(node: Node3D, at: Vector3, turn: float, how: String) -> void:
	if not _own.has(how):
		var flat := PackedVector2Array([Vector2(-0.09, 1.5), Vector2(-0.09, -0.5), Vector2(0.09, -0.5), Vector2(0.09, 1.5)])
		var parts: Array[PackedVector2Array] = [flat]
		if how != "left" and how != "right":
			parts.append(PackedVector2Array([Vector2(-0.38, -0.5), Vector2(0, -1.6), Vector2(0.38, -0.5)]))
		if how != "on":
			var s := -1.0 if how in ["left", "on left"] else 1.0
			var y := 0.35 if how.begins_with("on") else -0.5
			parts.append(PackedVector2Array([Vector2(0, y + 0.3), Vector2(0, y), Vector2(0.55 * s, y - 0.25), Vector2(0.55 * s, y + 0.05)]))
			parts.append(PackedVector2Array([Vector2(0.5 * s, y - 0.65), Vector2(1.05 * s, y - 0.2), Vector2(0.5 * s, y + 0.45)]))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		for part in parts:
			var around := part.duplicate()
			var area := 0.0
			for i in part.size():
				area += part[i].cross(part[(i + 1) % part.size()])
			if area < 0.0:
				around.reverse()
			for i in range(1, around.size() - 1):
				for p: Vector2 in [around[0], around[i], around[i + 1]]:
					tool.add_vertex(Vector3(p.x, 0, p.y))
		_own[how] = tool.commit()
	var m := r._add(node, _own[how], r._skin("road_paint"), at, Vector3(0, rad_to_deg(turn), 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _iron(which: int) -> ShaderMaterial:
	var key := "cover %d" % which
	if not r._mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/cover.gdshader")
		m.set_shader_parameter("which", which)
		r._mats[key] = m
	return r._mats[key]


## A manhole cover. Every town in Japan has its own, and is proud of it. 0: cherry blossom, 1: a monkey, 2: waves.
func cover(node: Node3D, at: Vector3, which: int, steams := false) -> void:
	r._add(node, r._tube(0.5, 0.5, 1.0, 20), _iron(which), at + Vector3.UP * 0.006, Vector3(0, r._rng.randf() * 360.0, 0), Vector3(0.95, 0.02, 0.95))
	if not steams:
		return
	var steam := SpellLooks._spray(r._ball(), [Color(0.7, 0.62, 0.85, 0.0), Color(0.7, 0.62, 0.85, 0.13), Color(0.7, 0.62, 0.85, 0.0)], 9, 2.4, 0.35, 0.3, 0.7, Vector3(0.1, 0.25, 0))
	steam.position = at + Vector3.UP * 0.15
	node.add_child(steam)


## Where the rain goes, against the kerb.
func drain(node: Node3D, at: Vector3, turn: float) -> void:
	r._add(node, r._box(), _iron(3), at + Vector3.UP * 0.006, Vector3(0, rad_to_deg(turn), 0), Vector3(0.95, 0.02, 0.5))


## A traffic sign on a post not much taller than you: "stop", "walk", "on", "30" or "no".
func road_sign(node: Node3D, at: Vector3, turn: float, whats: Array) -> void:
	var post := Node3D.new()
	post.position = at
	post.rotation = Vector3(0, turn, _wild(0.05))
	node.add_child(post)
	var tin := r._paint(Color(0.5, 0.52, 0.57))
	var high := 2.55
	r._add(post, r._tube(0.045, 0.045, high + 0.2, 6), tin, Vector3(0, (high + 0.2) / 2.0, 0))
	r._add(post, r._tube(0.11, 0.14, 0.14, 6), r._paint(Color(0.75, 0.6, 0.1)), Vector3(0, 0.07, 0))
	r._collider(post, r._tube_shape(0.1, 2.8), Vector3.UP * 1.4)
	for i in whats.size():
		_plate(post, whats[i], Vector3(0, high - 0.2 - i * 0.82, 0.07))


func _plate(post: Node3D, what: String, at: Vector3) -> void:
	var white := r._paint(Color(0.86, 0.87, 0.92), 0.16)
	var red := r._paint(Color(0.78, 0.06, 0.08), 0.35)
	var blue := r._paint(Color(0.05, 0.22, 0.7), 0.4)
	var disc := func(size: float, skin: Material, out: float) -> void:
		r._add(post, r._tube(0.5, 0.5, 1.0, 18), skin, at + Vector3(0, 0, out), Vector3(90, 0, 0), Vector3(size, 0.03, size))
	var bar := func(spot: Vector2, size: Vector2, tilt: float, skin: Material) -> void:
		r._add(post, r._box(), skin, at + Vector3(spot.x, spot.y, 0.035), Vector3(0, 0, tilt), Vector3(size.x, size.y, 0.02))
	var back := r._paint(Color(0.42, 0.43, 0.48))
	if what in ["no", "30", "on"]:
		disc.call(0.7, back, -0.03)
	match what:
		"stop":  # a triangle on its point
			if not _own.has("triangle"):
				_own.triangle = PrismMesh.new()
			for one: Array in [[0.86, back, -0.03], [0.86, white, 0.0], [0.74, red, 0.018]]:
				r._add(post, _own.triangle, one[1], at + Vector3(0, 0, one[2]), Vector3(0, 0, 180), Vector3(one[0], one[0] * 0.87, 0.03))
			_word(post, ["to", "ma", "re"], at + Vector3(0, 0.12, 0.045), 0.17, white)
		"no":
			disc.call(0.7, white, 0.0)
			disc.call(0.64, red, 0.015)
			disc.call(0.46, blue, 0.03)
			r._add(post, r._box(), red, at + Vector3(0, 0, 0.05), Vector3(0, 0, -45), Vector3(0.56, 0.08, 0.02))
		"30":
			disc.call(0.7, red, 0.0)
			disc.call(0.52, white, 0.02)
			_word(post, ["3", "0"], at + Vector3(0, 0, 0.045), 0.24, blue)
		"on":
			disc.call(0.7, white, 0.0)
			disc.call(0.65, blue, 0.015)
			bar.call(Vector2(0, -0.06), Vector2(0.09, 0.32), 0.0, white)
			for side: float in [-1.0, 1.0]:
				bar.call(Vector2(0.075 * side, 0.12), Vector2(0.09, 0.26), 45.0 * side, white)
		"walk":  # a little man on a crossing
			r._add(post, r._box(), back, at + Vector3(0, 0, -0.03), Vector3.ZERO, Vector3(0.7, 0.7, 0.03))
			r._add(post, r._box(), white, at, Vector3.ZERO, Vector3(0.7, 0.7, 0.03))
			r._add(post, r._box(), blue, at + Vector3(0, 0, 0.012), Vector3.ZERO, Vector3(0.65, 0.65, 0.03))
			r._add(post, r._ball(), white, at + Vector3(0.02, 0.2, 0.035), Vector3.ZERO, Vector3(0.12, 0.12, 0.03))
			bar.call(Vector2(0, 0.05), Vector2(0.11, 0.2), -8.0, white)
			bar.call(Vector2(-0.075, -0.12), Vector2(0.06, 0.22), -32.0, white)
			bar.call(Vector2(0.075, -0.12), Vector2(0.06, 0.22), 32.0, white)
			for i in 4:
				bar.call(Vector2((i - 1.5) * 0.15, -0.265), Vector2(0.08, 0.06), 0.0, white)


func _word(post: Node3D, letters: Array, at: Vector3, size: float, skin: Material) -> void:
	for i in letters.size():
		r._add(post, r._letter(letters[i]), skin, at + Vector3((i - letters.size() / 2.0) * size * 1.05, -size / 2.0, 0), Vector3.ZERO, Vector3(size, size, 1))


## A square in Shibuya that you come in on from the south: they drive on the left here.
func street(deck: Node3D, plat: Dictionary, half: float, leg: int) -> void:
	var y := 0.014
	var luck := r._rng.randi() % 3
	write(deck, "to ma re", Vector3(-2.2, y, half * 0.06), 0.0, Vector2(1.4, 1.55))
	r._add(deck, r._box(), r._skin("road_paint"), Vector3(-2.2, 0.006, half * 0.5), Vector3.ZERO, Vector3(3.4, 0.02, 0.34))  # as far as you may go
	arrow(deck, Vector3(-2.2, y, -half * 0.46), 0.0, ["on", "on left", "left"][luck])
	arrow(deck, Vector3(2.2, y, half * 0.24), PI, ["on right", "on", "on left"][luck])
	write(deck, "3 0", Vector3(2.2, y, -half * 0.3), PI, Vector2(1.3, 2.0))
	cover(deck, Vector3(0.75, 0, -half * 0.08), luck, true)
	cover(deck, Vector3(-3.6, 0, -half * 0.3), (luck + 1) % 3)
	var edges: Array = [["stop"], ["30"], ["walk", "on"], ["no"]]
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var z: float = [half * 0.36, half * 0.3, -half * 0.3, -half * 0.36][i]
		var x := (r._side(plat, z) - 0.62) * side
		road_sign(deck, Vector3(x, 0, z), 0.35 * -side if side < 0.0 else PI - 0.35, edges[i])
		drain(deck, Vector3((r._side(plat, z * 0.4) - 0.66) * side, 0, z * 0.4), PI / 2.0)
	var post := Vector3(r._side(plat, half * 0.52) - 0.6, 0, half * 0.52)
	r._make_signal(deck, post, r._rng.randf(), leg)
	r._collider(deck, r._tube_shape(0.14, 3.4), post + Vector3.UP * 1.7)


## The scramble crossing. The middle stays free: that is where a boss draws on the floor.
func scramble(deck: Node3D, plat: Dictionary, half: float, leg: int) -> void:
	for i in 4:
		var turn := i * PI / 2.0
		var there := Basis(Vector3.UP, turn)
		arrow(deck, there * Vector3(-1.9, 0.014, half * 0.47), turn, ["on left", "on", "on right", "on"][i])
		r._add(deck, r._box(), r._skin("road_paint"), there * Vector3(0, 0.006, half - 0.85), Vector3(0, i * 90.0, 0), Vector3(9.0, 0.02, 0.3))
		cover(deck, there * Vector3(3.3, 0, half * 0.36), i % 3, i == 1)
	for side: float in [-1.0, 1.0]:
		var z := -half * 0.32 * side
		road_sign(deck, Vector3((r._side(plat, z) - 0.65) * side, 0, z), -0.4 * side, ["stop"] if side < 0.0 else ["no", "on"])
		var post := Vector3((r._side(plat, half * 0.3 * side) - 0.65) * side, 0, half * 0.3 * side)
		r._make_signal(deck, post, 0.5 if side > 0.0 else 0.0, leg)
		r._collider(deck, r._tube_shape(0.14, 3.4), post + Vector3.UP * 1.7)
		drain(deck, Vector3((r._side(plat, 0.6 * side) - 0.7) * side, 0, 0.6 * side), PI / 2.0)
