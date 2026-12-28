@tool
class_name LairTower
extends LairCliffs
## The observatory against the side of the house: owls in the rafters, a stair that winds past them, and a dome with a
## telescope. Only the place is here; what looks at you, and what you can look at, is in observatory.gd.

const TOWER := Vector3(-15.6, 0, -3.2)
const SHAFT := 4.6  # inside
const LOFT := 16.0  # the floor under the dome
const STAIR_WIDE := 1.5
const STAIR_FROM := PI + 0.45  # the way in is at PI, from the garden
const STAIR_TURNS := 1.86
const TOWER_DOOR := 2.0  # how wide
const BALCONY := Vector2(PI - 1.25, PI + 0.95)  # which part of the dome it goes round
const BALCONY_OUT := 7.2
const BALCONY_DOOR := PI - 0.55
const SPYGLASS := TOWER + Vector3(0, LOFT + 1.5, 0)
const LETTER_PERCH := TOWER + Vector3(-1.1, 0, 0.6)
const RIDE_PERCH := TOWER + Vector3(-4.05, LOFT + 1.35, -5.35)  # the big one, on the railing
## Beams across the shaft: how high, which way.
const RAFTERS: Array[Vector2] = [Vector2(4.6, 0.5), Vector2(7.4, 1.9), Vector2(9.8, -0.4), Vector2(12.4, 1.1)]


static func in_tower(at: Vector3) -> bool:
	return Vector2(at.x - TOWER.x, at.z - TOWER.z).length() < SHAFT + 0.1 and at.y < LOFT + 6.0 and at.y > -1.0


static func stair_height(part: float) -> float:
	return LOFT * part


func _tower(root: Node3D, bricks: Material) -> void:
	var before := _rng
	_rng = RandomNumberGenerator.new()
	_rng.seed = 12
	var tower := Node3D.new()
	tower.name = "Observatory"
	tower.position = TOWER
	root.add_child(tower)
	_tower_walls(tower, bricks)
	_winding_stair(tower)
	_rafters(tower)
	_dome(tower)
	_balcony(tower)
	_star_room(tower)
	_rng = before


func _tower_walls(tower: Node3D, bricks: Material) -> void:
	var sides := 20
	var wide := 2.0 * (SHAFT + 0.5) * tan(PI / sides) + 0.04
	for i in sides:
		var angle := TAU * i / sides
		var out := _on_circle(angle, SHAFT + 0.25)
		var door := absf(wrapf(angle - PI, -PI, PI)) < 0.1 + 0.5 * TAU / sides * 1.2
		if door:
			_solid_box(tower, Vector3(wide, LOFT - 2.9, 0.5), bricks, out + Vector3.UP * (2.9 + (LOFT - 2.9) / 2.0), Vector3(0, rad_to_deg(angle), 0))
		else:
			_solid_box(tower, Vector3(wide, LOFT + 0.4, 0.5), bricks, out + Vector3.UP * (LOFT / 2.0 - 0.2), Vector3(0, rad_to_deg(angle), 0))
	_solid_box(tower, Vector3(10.4, 0.4, 10.4), _blocks_of(Color(0.34, 0.33, 0.4), Color(0.12, 0.11, 0.16), Vector2(1.1, 1.1)), Vector3(0, -0.17, 0))
	# It was built by several people who did not talk to each other
	for part: Array in [[5.0, 4.2, 0.12, -0.08], [9.0, 4.0, -0.16, 0.1], [13.0, 4.2, 0.1, 0.12]]:
		var shell := _cone(5.45, 5.3, part[1], 14)
		shell.cap_top = false
		shell.cap_bottom = false
		_add(tower, shell, bricks, Vector3(part[2], part[0], part[3]), Vector3(part[2] * 6, part[0] * 11, 0))
		var belt := TorusMesh.new()
		belt.inner_radius = 5.15
		belt.outer_radius = 5.6
		belt.rings = 14
		belt.ring_segments = 5
		_add(tower, belt, _dark_wood, Vector3(part[2], part[0] + part[1] / 2.0, part[3]), Vector3(part[3] * 14, 0, part[2] * 12))
	# Windows: warm from outside, blue from inside
	var warm := _material(Color(1.0, 0.62, 0.25), 1.7)
	var moonlit := _material(Color(0.35, 0.45, 0.95), 0.9)
	for spot: Array in [[PI + 0.95, 5.4], [PI - 0.75, 7.6], [PI + 0.3, 10.2], [PI - 1.35, 12.4], [PI + 1.35, 13.2], [0.6, 6.0], [-0.7, 10.6]]:
		for part: Array in [[SHAFT + 0.86, warm, 1.0], [SHAFT - 0.02, moonlit, -1.0]]:
			var pane := Node3D.new()
			pane.position = _on_circle(spot[0], part[0]) + Vector3.UP * spot[1]
			pane.rotation = Vector3(0, spot[0], 0.05)
			tower.add_child(pane)
			_add(pane, BoxMesh.new(), _dark_wood, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.6, 0.16))
			_add(pane, _cone(0.5, 0.5, 0.16, 10), _dark_wood, Vector3(0, 0.8, 0), Vector3(90, 0, 0))
			_add(pane, BoxMesh.new(), part[1], Vector3(0, 0, 0.03 * part[2]), Vector3.ZERO, Vector3(0.74, 1.4, 0.16))
			_add(pane, _cone(0.37, 0.37, 0.16, 10), part[1], Vector3(0, 0.75, 0.03 * part[2]), Vector3(90, 0, 0))
			_add(pane, BoxMesh.new(), _dark_wood, Vector3(0, 0.2, 0.06 * part[2]), Vector3.ZERO, Vector3(0.07, 1.9, 0.16))
			_add(pane, BoxMesh.new(), _dark_wood, Vector3(0, 0.25, 0.06 * part[2]), Vector3.ZERO, Vector3(0.74, 0.07, 0.16))
	# The door, with an owl on the keystone
	for side: float in [-1.0, 1.0]:
		_add(tower, BoxMesh.new(), _wood, Vector3((TOWER_DOOR / 2.0 + 0.12) * side, 1.4, -SHAFT - 0.3), Vector3(0, 0, 2 * side), Vector3(0.28, 2.9, 0.9))
	_add(tower, BoxMesh.new(), _wood, Vector3(0, 2.92, -SHAFT - 0.3), Vector3(0, 0, -2), Vector3(TOWER_DOOR + 0.7, 0.3, 0.95))
	_add(tower, _blob(), _stone, Vector3(0, 3.45, -SHAFT - 0.72), Vector3.ZERO, Vector3(0.6, 0.75, 0.4))
	for side: float in [-1.0, 1.0]:
		_add(tower, _cone(0.0, 0.1, 0.24, 4), _stone, Vector3(0.19 * side, 3.85, -SHAFT - 0.75), Vector3(0, 0, -14 * side))
		_add(tower, _blob(), _material(Color(1.0, 0.72, 0.3), 2.2), Vector3(0.14 * side, 3.55, -SHAFT - 0.92), Vector3.ZERO, Vector3.ONE * 0.17)
	_glow_light(tower, Vector3(0, 3.0, -SHAFT - 1.5), Color(1.0, 0.7, 0.35), 3.4, 6.0)


func _blocks_of(color: Color, gap: Color, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blocks.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", gap)
	m.set_shader_parameter("size", size)
	return m


func _winding_stair(tower: Node3D) -> void:
	var steps := 84
	var boards: Array[Transform3D] = []
	var posts: Array[Transform3D] = []
	var turn := TAU * STAIR_TURNS / steps
	var ramp := SurfaceTool.new()
	ramp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rope: Array[Transform3D] = []
	for i in steps:
		var angle := STAIR_FROM + turn * (i + 0.5)
		var high := stair_height((i + 1.0) / steps)
		boards.append(Transform3D(Basis.from_euler(Vector3(0, angle, 0)).scaled_local(Vector3(turn * SHAFT * 1.06, 0.12, STAIR_WIDE)), _on_circle(angle, SHAFT - STAIR_WIDE / 2.0) + Vector3.UP * (high - 0.06)))
		var a := STAIR_FROM + turn * i
		var b := a + turn
		var from := stair_height(float(i) / steps)
		var corners: Array[Vector3] = [_on_circle(a, SHAFT - STAIR_WIDE) + Vector3.UP * from, _on_circle(a, SHAFT + 0.1) + Vector3.UP * from,
			_on_circle(b, SHAFT + 0.1) + Vector3.UP * high, _on_circle(b, SHAFT - STAIR_WIDE) + Vector3.UP * high]
		for n: int in [0, 1, 2, 0, 2, 3]:
			ramp.add_vertex(corners[n])
		if from < LOFT - 0.6:  # a rail, all the way
			for n: Array in [[0, 0.0], [3, 0.0], [3, 0.95], [0, 0.0], [3, 0.95], [0, 0.95]]:
				ramp.add_vertex(corners[n[0]] + Vector3.UP * n[1])
			var hand := corners[0].lerp(corners[3], 0.5) + Vector3.UP * 0.92
			var way := corners[3] - corners[0]
			rope.append(Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length() * 1.05, 1)), hand))
			if i % 3 == 0:
				posts.append(Transform3D(Basis.IDENTITY, corners[0] + Vector3.UP * 0.5))
	_scatter(tower, BoxMesh.new(), _wood, boards)
	_scatter(tower, _cone(0.04, 0.05, 1.0, 5), _dark_wood, posts)
	_scatter(tower, _cone(0.045, 0.045, 1.0, 5), _dark_wood, rope)
	var solid := ramp.commit().create_trimesh_shape()
	solid.backface_collision = true
	_collider(tower, solid, Vector3.ZERO)
	for spot: Array in [[STAIR_FROM + 1.4, 3.8], [STAIR_FROM + 4.4, 7.8], [STAIR_FROM + 7.4, 12.1], [STAIR_FROM + 10.3, 15.5]]:
		var lamp: Vector3 = _on_circle(spot[0], SHAFT - 0.22) + Vector3.UP * spot[1]
		_add(tower, _cone(0.04, 0.05, 0.4, 5), _dark_wood, lamp + Vector3.DOWN * 0.3)
		_add(tower, _blob(), _material(Color(1.0, 0.66, 0.3), 2.8), lamp, Vector3.ZERO, Vector3(0.18, 0.28, 0.18))
		_glow_light(tower, _on_circle(spot[0], SHAFT - 1.1) + Vector3.UP * (spot[1] + 0.2), Color(1.0, 0.66, 0.34), 4.6, 8.5)


## Where the owls live. There is a good deal of straw, and worse.
func _rafters(tower: Node3D) -> void:
	var straw := _material(Color(0.66, 0.52, 0.26))
	for beam in RAFTERS:
		_add(tower, BoxMesh.new(), _dark_wood, Vector3.UP * beam.x, Vector3(0, rad_to_deg(beam.y), _rng.randf_range(-3, 3)), Vector3((SHAFT - STAIR_WIDE) * 2.0 + 0.3, 0.26, 0.26))
		var nest := Basis(Vector3.UP, beam.y) * Vector3(1.5, 0.2, 0)
		for i in 14:
			_add(tower, BoxMesh.new(), straw, nest + Vector3(_rng.randf_range(-0.3, 0.3), beam.x + _rng.randf_range(0.0, 0.1), _rng.randf_range(-0.28, 0.28)), Vector3(_rng.randf_range(-20, 20), _rng.randf() * 180, _rng.randf_range(-25, 25)), Vector3(0.55, 0.03, 0.04))
	for i in 30:
		_add(tower, BoxMesh.new(), straw, _on_circle(_rng.randf() * TAU, sqrt(_rng.randf()) * 2.9) + Vector3.UP * 0.04, Vector3(0, _rng.randf() * 180, 0), Vector3(_rng.randf_range(0.3, 0.6), 0.02, 0.03))
	# Pigeonholes full of post, and a perch for whoever brings it
	_add(tower, _cone(0.05, 0.06, 1.35, 6), _dark_wood, LETTER_PERCH - TOWER + Vector3.UP * 0.67)
	_add(tower, _cone(0.18, 0.32, 0.14, 7), _dark_wood, LETTER_PERCH - TOWER + Vector3.UP * 0.07)
	_add(tower, _cone(0.05, 0.05, 0.9, 6), _wood, LETTER_PERCH - TOWER + Vector3.UP * 1.36, Vector3(0, 0, 90))
	_collider(tower, _tube_shape(0.2, 1.4), LETTER_PERCH - TOWER + Vector3.UP * 0.7)
	var case := Node3D.new()
	case.position = Vector3(1.5, 0, 1.7)
	case.rotation_degrees.y = 220
	tower.add_child(case)
	_solid_box(case, Vector3(1.8, 1.9, 0.45), _dark_wood, Vector3(0, 0.95, 0))
	for x in 5:
		for y in 5:
			_add(case, BoxMesh.new(), _material(Color(0.06, 0.04, 0.06)), Vector3(-0.68 + x * 0.34, 0.25 + y * 0.35, 0.215), Vector3.ZERO, Vector3(0.28, 0.28, 0.03))
			if _rng.randf() < 0.6:
				_add(case, BoxMesh.new(), _material(Color(0.8, 0.7, 0.5)), Vector3(-0.68 + x * 0.34, 0.2 + y * 0.35, 0.23), Vector3(0, 0, _rng.randf_range(-12, 12)), Vector3(0.22, 0.13, 0.06))
	_glow_light(tower, Vector3(0, 2.4, 0.2), Color(1.0, 0.7, 0.36), 3.6, 6.0)


## A floor with a hole for the stair, half a ball over it, and a slit towards the moon.
func _dome(tower: Node3D) -> void:
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts := 48
	var ends := fposmod(STAIR_FROM + TAU * STAIR_TURNS, TAU)
	for i in parts:
		var a := ends + TAU * i / parts
		var b := a + TAU / parts
		var open := TAU - TAU * (i + 1.0) / parts < 1.95  # the last of the stair comes up here
		for down: float in [0.0, 0.3]:
			var rims: Array = [[0.0, SHAFT - STAIR_WIDE]] if open else [[0.0, SHAFT + 0.55]]
			for rim: Array in rims:
				mesh.set_normal(Vector3.UP if down == 0.0 else Vector3.DOWN)
				var corners: Array[Vector3] = [_on_circle(a, rim[0]), _on_circle(a, rim[1]), _on_circle(b, rim[1]), _on_circle(b, rim[0])]
				for n: int in ([0, 2, 1, 0, 3, 2] if down == 0.0 else [0, 1, 2, 0, 2, 3]):
					mesh.add_vertex(corners[n] + Vector3.UP * (LOFT - down))
		if open and i > parts - 15:
			if i % 2:
				_add(tower, _cone(0.04, 0.05, 1.0, 5), _dark_wood, _on_circle(b, SHAFT - STAIR_WIDE) + Vector3.UP * (LOFT + 0.45))
			_solid_box(tower, Vector3(0.45, 0.09, 0.09), _dark_wood, _on_circle((a + b) / 2.0, SHAFT - STAIR_WIDE) + Vector3.UP * (LOFT + 0.92), Vector3(0, rad_to_deg((a + b) / 2.0), 0))
	var planks := _blocks_of(Color(0.42, 0.27, 0.19), Color(0.14, 0.08, 0.07), Vector2(3.2, 0.42))
	var floor_ := mesh.commit()
	_add(tower, floor_, planks, Vector3.ZERO)
	# To stand on, a few thick wedges: long thin triangles throw you to their point in the middle
	var solid_parts := range(parts).filter(func(i: int) -> bool: return TAU - TAU * (i + 1.0) / parts >= 1.95).size()
	for stretch: Array in [[0, solid_parts, SHAFT + 0.55], [solid_parts, parts, SHAFT - STAIR_WIDE]]:
		for i in range(stretch[0], stretch[1], 4):
			var wedge := ConvexPolygonShape3D.new()
			var points: PackedVector3Array = [Vector3.UP * LOFT, Vector3.UP * (LOFT - 0.3)]
			for k in range(i, mini(i + 4, stretch[1]) + 1):
				for down: float in [0.0, 0.3]:
					points.append(_on_circle(ends + TAU * k / parts, stretch[2]) + Vector3.UP * (LOFT - down))
			wedge.points = points
			_collider(tower, wedge, Vector3.ZERO)
	# The low wall round it, open to the balcony
	var sides := 20
	var brick := _blocks_of(Color(0.36, 0.31, 0.42), Color(0.13, 0.1, 0.17), Vector2(0.95, 0.42))
	for i in sides:
		var angle := TAU * i / sides
		if absf(wrapf(angle - BALCONY_DOOR, -PI, PI)) < 0.2:
			continue
		_solid_box(tower, Vector3(1.68, 2.2, 0.4), brick, _on_circle(angle, SHAFT + 0.3) + Vector3.UP * (LOFT + 1.0), Vector3(0, rad_to_deg(angle), 0))
	# Copper, gone green, with ribs
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var foot := LOFT + 2.1
	var wide := SHAFT + 0.62
	var around := 32
	var up := 8
	for i in around:
		var a := TAU * i / around + PI / around
		for k in up:
			var c := (a + PI / around)
			var slit := absf(wrapf(c - PI - 0.2, -PI, PI)) < 0.21 and k < 7
			if slit:
				continue
			var color := Color(0.16, 0.34, 0.31) if (i + k) % 5 else Color(0.36, 0.27, 0.17)
			color *= _rng.randf_range(0.85, 1.1)
			var from := PI / 2.0 * k / up
			var to := PI / 2.0 * (k + 1) / up
			var b := a + TAU / around
			var corners: Array[Vector3] = [_on_circle(a, cos(from) * wide) + Vector3.UP * sin(from) * wide, _on_circle(b, cos(from) * wide) + Vector3.UP * sin(from) * wide,
				_on_circle(b, cos(to) * wide) + Vector3.UP * sin(to) * wide, _on_circle(a, cos(to) * wide) + Vector3.UP * sin(to) * wide]
			skin.set_normal(((corners[0] + corners[2]) / 2.0).normalized())
			skin.set_color(color)
			for n: int in [0, 2, 1, 0, 3, 2]:
				skin.add_vertex(corners[n] + Vector3.UP * foot)
	var copper := _material(Color.WHITE)
	copper.vertex_color_use_as_albedo = true
	copper.vertex_color_is_srgb = true
	copper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dome := skin.commit()
	_add(tower, dome, copper, Vector3.ZERO)
	var shell := dome.create_trimesh_shape()
	shell.backface_collision = true
	_collider(tower, shell, Vector3.ZERO)
	for i in 8:
		var angle := TAU * i / 8.0
		if absf(wrapf(angle - PI - 0.2, -PI, PI)) < 0.24:
			continue
		for k in 6:
			var part := PI / 2.0 * (k + 0.5) / 6.0
			_add(tower, BoxMesh.new(), _dark_wood, _on_circle(angle, cos(part) * (wide - 0.05)) + Vector3.UP * (foot + sin(part) * (wide - 0.05)), Vector3(-rad_to_deg(part), rad_to_deg(angle), 0), Vector3(0.16, wide * PI / 11.5, 0.2))
	var rim := TorusMesh.new()
	rim.inner_radius = wide - 0.12
	rim.outer_radius = wide + 0.2
	rim.rings = 24
	rim.ring_segments = 5
	_add(tower, rim, _dark_wood, Vector3.UP * foot)
	_add(tower, _cone(0.03, 0.05, 1.7, 5), _stone, Vector3(0.05, foot + wide + 0.7, 0), Vector3(0, 0, 7))
	_add(tower, _blob(), _material(Color(1.0, 0.8, 0.4), 1.2), Vector3(-0.08, foot + wide + 1.65, 0), Vector3.ZERO, Vector3.ONE * 0.36)


func _balcony(tower: Node3D) -> void:
	var parts := 16
	var step := (BALCONY.y - BALCONY.x) / parts
	var inner := SHAFT + 0.4
	for i in parts:
		var angle := BALCONY.x + step * (i + 0.5)
		var wide := 2.0 * BALCONY_OUT * tan(step / 2.0) + 0.02
		_solid_box(tower, Vector3(wide, 0.2, BALCONY_OUT - inner), _wood if i % 2 else _dark_wood, _on_circle(angle, (inner + BALCONY_OUT) / 2.0) + Vector3.UP * (LOFT - 0.1 - 0.004 * (i % 2)), Vector3(0, rad_to_deg(angle), 0))
		if absf(angle - _ride_angle()) > 0.16:  # where the big one sits you can step off
			_solid_box(tower, Vector3(wide, 0.09, 0.12), _dark_wood, _on_circle(angle, BALCONY_OUT - 0.1) + Vector3.UP * (LOFT + 0.95), Vector3(0, rad_to_deg(angle), 0))
			var rail := BoxShape3D.new()
			rail.size = Vector3(wide, 0.95, 0.1)
			_collider(tower, rail, _on_circle(angle, BALCONY_OUT - 0.1) + Vector3.UP * (LOFT + 0.47), Vector3(0, rad_to_deg(angle), 0))
		for k in 2:
			_add(tower, BoxMesh.new(), _dark_wood, _on_circle(BALCONY.x + step * (i + k * 0.5), BALCONY_OUT - 0.1) + Vector3.UP * (LOFT + 0.45), Vector3(0, rad_to_deg(angle), 0), Vector3(0.09, 0.95, 0.09))
		if i % 3 == 1:  # what holds it up
			_add(tower, BoxMesh.new(), _dark_wood, _on_circle(angle, 6.1) + Vector3.UP * (LOFT - 1.0), Vector3(-48, rad_to_deg(angle), 0), Vector3(0.2, 0.22, 2.5))
	for end: float in [BALCONY.x, BALCONY.y]:
		_solid_box(tower, Vector3(0.12, 0.95, BALCONY_OUT - inner), _dark_wood, _on_circle(end, (inner + BALCONY_OUT) / 2.0) + Vector3.UP * (LOFT + 0.47), Vector3(0, rad_to_deg(end), 0))
	var lamp := _on_circle(BALCONY_DOOR + 0.27, SHAFT + 0.75) + Vector3.UP * (LOFT + 1.75)
	_add(tower, _blob(), _material(Color(1.0, 0.66, 0.3), 2.8), lamp, Vector3.ZERO, Vector3.ONE * 0.3)
	_glow_light(tower, lamp + _on_circle(BALCONY_DOOR + 0.27, 0.5), Color(1.0, 0.68, 0.36), 3.2, 6.0)


static func _ride_angle() -> float:
	var out := RIDE_PERCH - TOWER
	return fposmod(atan2(out.x, out.z), TAU)


## The telescope itself moves, so it is in observatory.gd. This is what is round it.
func _star_room(tower: Node3D) -> void:
	var brass := _material(Color(0.7, 0.5, 0.22))
	_add(tower, _cone(0.16, 0.5, 1.1, 9), _dark_wood, Vector3(0, LOFT + 0.55, 0))
	_add(tower, _cone(0.8, 0.9, 0.14, 12), _stone, Vector3(0, LOFT + 0.07, 0))
	_collider(tower, _tube_shape(0.45, 1.6), Vector3(0, LOFT + 0.8, 0))
	for ring: Array in [[2.6, 0.05], [2.2, 0.03]]:  # the sky, inlaid in the floor
		var hoop := TorusMesh.new()
		hoop.outer_radius = ring[0]
		hoop.inner_radius = ring[0] - ring[1]
		_add(tower, hoop, brass, Vector3.UP * (LOFT + 0.01), Vector3.ZERO, Vector3(1, 0.3, 1))
	for i in 12:
		_add(tower, _cone(0.09, 0.09, 0.03, 4), _material(Color(1.0, 0.85, 0.5), 0.9), _on_circle(TAU * i / 12.0, 2.4) + Vector3.UP * (LOFT + 0.02), Vector3(0, i * 30, 0))
	# A desk full of charts
	var desk := Node3D.new()
	desk.position = _on_circle(0.9, 3.7) + Vector3.UP * LOFT
	desk.rotation.y = 0.9
	tower.add_child(desk)
	_solid_box(desk, Vector3(1.8, 0.1, 0.8), _wood, Vector3(0, 0.85, 0))
	for x: float in [-0.75, 0.75]:
		_add(desk, BoxMesh.new(), _dark_wood, Vector3(x, 0.42, 0), Vector3.ZERO, Vector3(0.12, 0.84, 0.6))
	for i in 5:
		_add(desk, BoxMesh.new(), _material(Color(0.78, 0.68, 0.48)), Vector3(_rng.randf_range(-0.6, 0.6), 0.91 + i * 0.004, _rng.randf_range(-0.15, 0.15)), Vector3(0, _rng.randf_range(-40, 40), 0), Vector3(0.6, 0.01, 0.42))
	for i in 4:
		_add(desk, _cone(0.05, 0.05, 0.7, 7), _material(Color(0.72, 0.62, 0.44)), Vector3(-0.75 + i * 0.11, 0.97, 0.22), Vector3(90, 0, 8 * i))
	_add(desk, _cone(0.05, 0.06, 0.2, 6), _material(Color(0.9, 0.85, 0.7)), Vector3(0.7, 1.0, -0.2))
	_add(desk, _blob(), _material(Color(1.0, 0.66, 0.3), 3.0), Vector3(0.7, 1.16, -0.2), Vector3.ZERO, Vector3(0.07, 0.13, 0.07))
	_glow_light(tower, _on_circle(0.9, 2.8) + Vector3.UP * (LOFT + 1.8), Color(1.0, 0.7, 0.38), 3.4, 6.5)
	# Balls on wires: somebody's idea of how the worlds go round
	for i in 4:
		var hang := _on_circle(1.9 + i * 0.5, 2.9) + Vector3.UP * (LOFT + 3.0 + 0.3 * (i % 2))
		_add(tower, _cone(0.01, 0.01, 2.6, 4), brass, hang + Vector3.UP * 1.3)
		_add(tower, _blob(), _material([Color(0.55, 0.4, 1.0), Color(0.95, 0.6, 0.3), Color(0.5, 0.8, 1.0), Color(0.9, 0.35, 0.45)][i], 0.5), hang, Vector3.ZERO, Vector3.ONE * (0.24 + 0.07 * i))
