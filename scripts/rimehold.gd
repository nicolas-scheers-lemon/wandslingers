@tool
class_name Rimehold
extends Arena
## A college of magic on a rock in a frozen sea. A round court with a well of light, a great tower you can
## walk through on one side and a cloister, with a walkway on top, on the other. Each mage starts on what
## is left of the bridge. Mirrored along Z, so it is fair. With a wand that takes you up there you can also
## stand on the great tower, in the four lookouts, on the gates and on the walls.

const COURT := 16.6  # how far from the middle you can walk
const BRIDGE := Vector2(2.1, 24.6)  # half as wide, and as long, as you can walk
const HALL := Vector3(-9.5, 0, 0)
const HALL_SIZE := 4.6  # from its middle to a wall
const CLOISTER := Vector3(11.5, 0, 0)
const WALK := 3.4  # height of the walkway
const GALLERY := 6.55  # heights in the great tower: the ledge halfway, and the open top
const TOP := 13.6
const GATE := 6.4  # height of a gate
const LOOKOUTS: Array[Vector3] = [Vector3(13.4, 11.0, 14.1), Vector3(13.4, 11.0, -14.1), Vector3(-13.4, 9.0, 14.1), Vector3(-13.4, 9.0, -14.1)]  # their floors
const SEA := -34.0
const MAGIC := Color(0.35, 0.75, 1.0)
const CANDLE := Color(1.0, 0.6, 0.25)
const COLD_FIRE: Array[Color] = [Color(0.8, 1.2, 1.4), Color(0.25, 0.75, 1.4), Color(0.1, 0.25, 0.9), Color(0.04, 0.05, 0.3)]

var _wall: ShaderMaterial  # snow on top
var _bare: ShaderMaterial  # the same stone indoors
var _paving: ShaderMaterial
var _rock: ShaderMaterial
var _slate: StandardMaterial3D
var _snow: StandardMaterial3D
var _ice: StandardMaterial3D
var _drifting: Array[Node3D] = []  # pieces of the bridge that never came down


func _init() -> void:
	radius = 26.0
	hunter = "wraith"
	hunter_doors = [Vector3.ZERO, Vector3(0, 0, 23.0), Vector3(0, 0, -23.0)]  # down the well of light, or over the bridge
	spawns = [Vector3(0, 0, 20), Vector3(0, 0, -20)]
	# In the great tower, in the well of light and up on the walkway.
	stands = [HALL, Vector3.ZERO, CLOISTER + Vector3.UP * WALK]
	item_pairs = [Vector3(15.4, 0, 4.5), Vector3(-12.2, 0, 8.6)]
	prize = "snowball"
	prize_spot = Vector3(-15.8, 0, 0)  # behind the tower
	corners = [Vector3(-6.5, 0, 12.5), Vector3(6.5, 0, -12.5), Vector3(6.5, 0, 12.5), Vector3(-6.5, 0, -12.5)]
	test_stands = []
	for i in 7:
		test_stands.append(_on_circle(TAU * (i + 0.5) / 7.0, 3.2))


## The court is round and the bridge is not, so this is not simply a radius. Higher up there is more to stand on:
## the walls, the gates and the lookouts.
func confine(where: Vector3) -> Vector3:
	var flat := Vector2(where.x, where.z)
	var up := clampf(where.y, 0.0, 1.0)
	var bridge := BRIDGE + Vector2(0.5 * up, 0)
	var spots: Array[Vector2] = [flat.limit_length(COURT + up), flat.clamp(-bridge, bridge)]
	if where.y > GATE - 0.3:
		for side: float in [-1.0, 1.0]:
			spots.append(flat.clamp(Vector2(-3.6, 17.5 * side - 0.8), Vector2(3.6, 17.5 * side + 0.8)))
	for floor_ in LOOKOUTS:
		if where.y > floor_.y - 0.3:
			var middle := Vector2(floor_.x, floor_.z)
			spots.append(middle + (flat - middle).limit_length(2.3))
	var best := spots[0]
	for spot in spots:
		if spot.distance_squared_to(flat) < best.distance_squared_to(flat):
			best = spot
	return Vector3(best.x, where.y, best.y)


## Also where the bridge has broken off.
func _throws(who: Player, way: Vector3) -> bool:
	return super(who, way) or absf(who.global_position.z) > COURT + 3.0


func _build(root: Node3D) -> void:
	thrower = Color(0.6, 0.85, 1.0)  # ice
	_wall = _rime(Color(0.36, 0.4, 0.48), 0.8, Vector2(1.0, 0.45))
	_bare = _rime(Color(0.36, 0.4, 0.48), 0.0, Vector2(1.0, 0.45))
	_paving = _rime(Color(0.33, 0.37, 0.45), 0.56, Vector2(1.3, 0.9))
	_rock = _rime(Color(0.2, 0.23, 0.3), 0.75, Vector2(5.0, 3.0))
	_slate = _material(Color(0.13, 0.17, 0.27))
	_snow = _material(Color(0.66, 0.76, 0.92))
	_ice = _material(Color(0.42, 0.7, 0.95), 0.25)
	_far_away(root)
	_ground(root)
	_battlements(root)
	_well(root)
	_hall(root)
	_cloister(root)
	_statue(root, Vector3(5.4, 0, 0))
	for side: float in [1.0, -1.0]:
		_bridge(root, side)
		for x: float in [-4.4, 4.4]:
			_brazier(root, Vector3(x, 0, 14.6 * side))
		_brazier(root, Vector3(-3.6, 0, 4.6 * side))
		# Something to hide behind: a fallen column, what still stands of its neighbour, and a bench
		_column(root, Vector3(-2.7, 0, 9.4 * side), 1.9)
		_solid_box(root, Vector3(0.9, 0.9, 3.0), _wall, Vector3(2.9, 0.4, 8.3 * side), Vector3(0, 62.0 * side, 0))
		_column(root, Vector3(6.4, 0, 7.4 * side), 2.6)
		_solid_box(root, Vector3(2.2, 0.55, 0.7), _wall, Vector3(-7.6, 0.27, 10.6 * side), Vector3(0, 40.0 * side, 0))
		for spot: Vector3 in [Vector3(8.6, 0, 13.6 * side), Vector3(-10.6, 0, 11.6 * side)]:
			_pine(root, spot, _rng.randf_range(0.85, 1.05))
	_snowfall(root)


## The stones of the bridge bob in the air, each at its own pace.
func _process(delta: float) -> void:
	for i in _drifting.size():
		var stone := _drifting[i]
		stone.position.y += cos(Time.get_ticks_msec() / 1400.0 + i * 1.7) * delta * 0.22
		stone.rotate_y(delta * (0.06 if i % 2 else -0.05))


func _rime(color: Color, snow: float, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rime.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("snow", snow)
	m.set_shader_parameter("size", size)
	return m


# --- Far away ---

func _far_away(root: Node3D) -> void:
	for i in 2:  # northern lights
		var sheet := _cone(78.0 - i * 9.0, 78.0 - i * 9.0, 26.0, 96)
		sheet.rings = 8
		sheet.cap_top = false
		sheet.cap_bottom = false
		var glow := ShaderMaterial.new()
		glow.shader = preload("res://shaders/aurora.gdshader")
		glow.set_shader_parameter("shift", i * 2.1)
		if i == 1:
			glow.set_shader_parameter("low", Color(0.1, 0.75, 0.9))
		var curtain := _add(root, sheet, glow, Vector3(0, 36.0 + i * 7.0, 0))
		curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon := _material(Color(0.86, 0.93, 1.0), 1.2)
	moon.disable_fog = true
	moons.append(moon)
	_add(root, SphereMesh.new(), moon, Vector3(-48, 46, -52), Vector3.ZERO, Vector3.ONE * 9.0)
	var plate := _material(Color(0.07, 0.13, 0.22))
	plate.roughness = 0.25
	_add(root, _cone(150.0, 150.0, 1.0, 24), plate, Vector3(0, SEA, 0))
	var floes: Array[Transform3D] = []
	for i in 90:
		var size := _rng.randf_range(2.0, 8.0)
		var turn := Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0))
		floes.append(Transform3D(turn.scaled_local(Vector3(size, 1, size * _rng.randf_range(0.6, 1.0))), _on_circle(_rng.randf() * TAU, _rng.randf_range(24.0, 90.0)) + Vector3.UP * (SEA + 0.7)))
	_scatter(root, _cone(0.9, 1.0, 0.7, 6), _snow, floes)
	for i in 15:  # mountains, white on top
		var where := _on_circle(TAU * i / 15.0 + _rng.randf_range(-0.12, 0.12), _rng.randf_range(66.0, 84.0))
		var tall := _rng.randf_range(34.0, 60.0)
		var wide := tall * _rng.randf_range(0.5, 0.7)
		var turn := _rng.randf_range(0, 90)
		_add(root, _cone(0.0, wide, tall, 6), _slate, where + Vector3.UP * (SEA + tall / 2.0), Vector3(0, turn, 0))
		_add(root, _cone(0.0, wide * 0.44, tall * 0.42, 6), _snow, where + Vector3.UP * (SEA + tall * 0.8), Vector3(0, turn, 0))


# --- What you stand on ---

func _ground(root: Node3D) -> void:
	_add(root, _cone(18.2, 18.2, 1.6, 40), _paving, Vector3(0, -0.8, 0))
	_collider(root, _tube_shape(18.2, 1.6), Vector3(0, -0.8, 0))
	_add(root, _cone(18.0, 14.5, 9.0, 13), _rock, Vector3(0, -6.0, 0), Vector3(0, 11, 0))
	_add(root, _cone(14.8, 21.0, 26.0, 11), _rock, Vector3(0, -23.0, 0), Vector3(0, 40, 0))
	for i in 16:  # rough edges
		var where := _on_circle(TAU * i / 16.0 + 0.2, _rng.randf_range(14.5, 16.5)) + Vector3.UP * _rng.randf_range(-24.0, -5.0)
		_add(root, _cone(1.0, 3.4, _rng.randf_range(6.0, 11.0), 5), _rock, where, Vector3(_rng.randf_range(-14, 14), _rng.randf_range(0, 90), _rng.randf_range(-14, 14)))
	var icicles: Array[Transform3D] = []
	for i in 130:
		var long := _rng.randf_range(0.6, 2.6)
		icicles.append(Transform3D(Basis.from_scale(Vector3(1, long, 1)), _on_circle(TAU * i / 130.0, 18.0) + Vector3.UP * (-1.6 - long / 2.0)))
	_scatter(root, _cone(0.14, 0.0, 1.0, 5), _ice, icicles)


## A wall round the court, open where the bridges come in. It stops shots too.
func _battlements(root: Node3D) -> void:
	var pieces := 44
	for i in pieces:
		var angle := TAU * i / pieces
		var where := _on_circle(angle, 17.4)
		if absf(where.x) < 3.2:
			continue
		var turn := Vector3(0, rad_to_deg(angle), 0)
		_solid_box(root, Vector3(2.55, 1.1, 0.7), _wall, where + Vector3.UP * 0.55, turn)
		if i % 2 == 0:
			_solid_box(root, Vector3(1.25, 0.65, 0.7), _wall, where + Vector3.UP * 1.4, turn)
	# Four thin towers grow out of the rock behind it, each with an open lookout under its roof.
	for floor_ in LOOKOUTS:
		var where := Vector3(floor_.x, 0, floor_.z)
		var tall := floor_.y + 16.0
		_add(root, _cone(2.0, 2.7, tall, 8), _wall, where + Vector3.UP * (floor_.y - 16.0) / 2.0)
		_collider(root, _tube_shape(2.1, floor_.y), where + Vector3.UP * floor_.y / 2.0)
		_solid_mesh(root, _cone(2.6, 2.1, 1.2, 8), _wall, where + Vector3.UP * (floor_.y - 0.6))
		for k in 4:
			var post := where + _on_circle(TAU * (k + 0.5) / 4.0, 2.2) + Vector3.UP * (floor_.y + 1.6)
			_add(root, _cone(0.13, 0.17, 3.2, 6), _slate, post)
			_collider(root, _tube_shape(0.15, 3.2), post)
		_solid_mesh(root, _cone(0.0, 2.9, 5.0, 8), _slate, where + Vector3.UP * (floor_.y + 5.7), Vector3.ZERO, false)
		_roof(root, where + Vector3.UP * (floor_.y + 3.2), 2.9, 5.0)
		var lamp := where + Vector3.UP * (floor_.y + 2.9)
		_add(root, _blob(), _material(CANDLE, 2.6), lamp, Vector3.ZERO, Vector3(0.3, 0.42, 0.3))
		_glow_light(root, lamp + Vector3.DOWN * 0.3, CANDLE, 1.8, 5.0)
		for k in 3:
			var out := -where.normalized().rotated(Vector3.UP, (k - 1) * 0.8)
			_add(root, BoxMesh.new(), _material(CANDLE if k == 1 else MAGIC, 1.8), where + out * 2.05 + Vector3.UP * (floor_.y - 2.6), Vector3(0, rad_to_deg(atan2(out.x, out.z)), 0), Vector3(0.45, 1.5, 0.2))


## A shape with straight sides that is as solid as it looks.
func _solid_mesh(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, seen := true) -> void:
	if seen:
		_add(parent, mesh, material, where, degrees)
	_collider(parent, mesh.create_convex_shape(), where, degrees)


## A slate spire with snow left on the upper half.
func _roof(root: Node3D, where: Vector3, wide: float, tall: float) -> void:
	_add(root, _cone(0.0, wide, tall, 8), _slate, where + Vector3.UP * tall / 2.0)
	_add(root, _cone(0.0, wide * 0.66, tall * 0.64, 8), _snow, where + Vector3.UP * (tall * 0.69 + 0.05))
	_add(root, _cone(0.02, 0.06, 1.2, 5), _slate, where + Vector3.UP * (tall + 0.4))


func _bridge(root: Node3D, side: float) -> void:
	_solid_box(root, Vector3(5.8, 1.0, 9.6), _paving, Vector3(0, -0.5, 21.4 * side))
	for x: float in [-1.0, 1.0]:
		_solid_box(root, Vector3(0.55, 1.0, 8.3), _wall, Vector3(2.65 * x, 0.5, 21.6 * side))
		for i in 3:
			_add(root, BoxMesh.new(), _wall, Vector3(2.65 * x, 1.25, (18.6 + i * 2.7) * side), Vector3(0, _rng.randf_range(-6, 6), 0), Vector3(0.75, 0.9, 0.75))
		# The gate onto the court
		_solid_box(root, Vector3(1.3, GATE - 0.4, 1.3), _wall, Vector3(3.3 * x, (GATE - 0.4) / 2.0, 17.5 * side))
		for k: float in [-1.0, 1.0]:
			_solid_box(root, Vector3(0.6, 0.7, 0.3), _wall, Vector3(3.65 * x, GATE + 0.35, 17.5 * side + 0.78 * k))
	_solid_box(root, Vector3(7.9, 0.5, 1.9), _wall, Vector3(0, GATE - 0.25, 17.5 * side))  # and on top of it
	for i in 9:  # its arch
		var angle := PI * (i + 0.5) / 9.0
		_solid_box(root, Vector3(1.05, 0.6, 0.95), _wall, Vector3(cos(angle) * 2.9, 3.9 + sin(angle) * 1.9, 17.5 * side), Vector3(0, 0, rad_to_deg(angle) + 90.0))
	_add(root, _blob(), _material(MAGIC, 2.2), Vector3(0, 5.0, 17.5 * side), Vector3.ZERO, Vector3(0.45, 0.65, 0.45))
	# The broken end, and the pieces past it
	_solid_box(root, Vector3(3.2, 0.9, 0.8), _wall, Vector3(-1.2, 0.4, 25.5 * side), Vector3(0, 6, 4))
	_solid_box(root, Vector3(2.4, 0.6, 0.8), _wall, Vector3(1.6, 0.25, 25.5 * side), Vector3(0, -8, -6))
	for i in 9:
		var stone := Node3D.new()
		stone.position = Vector3(_rng.randf_range(-3.4, 3.4), _rng.randf_range(-2.2, 1.0), (28.0 + i * 1.9) * side)
		stone.rotation = Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4))
		root.add_child(stone)
		_add(stone, BoxMesh.new(), _wall, Vector3.ZERO, Vector3.ZERO, Vector3(_rng.randf_range(1.0, 2.8), _rng.randf_range(0.5, 1.1), _rng.randf_range(0.9, 2.2)))
		_drifting.append(stone)
		_carry_wear(stone)
	# One leg reaches down to the sea
	_add(root, _cone(2.1, 2.9, 33.0, 6), _rock, Vector3(0, -17.4, 22.0 * side))
	for x: float in [-1.0, 1.0]:
		_add(root, BoxMesh.new(), _wall, Vector3(0, -2.3, (22.0 + 2.6 * x) * side), Vector3(38.0 * x * side, 0, 0), Vector3(4.6, 0.8, 4.4))


# --- The court ---

## Light wells up between the flagstones. It is only light: you can walk through it.
func _well(root: Node3D) -> void:
	var rune := _material(MAGIC, 1.6)
	for size: float in [4.6, 2.4, 1.05]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.1
		ring.rings = 48
		_add(root, ring, rune, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 8:  # an eight-pointed star between the rings
		var angle := TAU * i / 8.0
		for turn: float in [-1.0, 1.0]:
			var from := _on_circle(angle, 4.5)
			var to := _on_circle(angle + turn * TAU / 16.0, 2.4)
			_add(root, BoxMesh.new(), rune, (from + to) / 2.0 + Vector3.UP * 0.01, Vector3(0, rad_to_deg(atan2(to.x - from.x, to.z - from.z)), 0), Vector3(0.08, 0.03, from.distance_to(to)))
	_beam(root, Vector3.ZERO, 0.95, 7.5)
	_glow_light(root, Vector3(0, 1.6, 0), MAGIC, 3.0, 9.0)


func _beam(root: Node3D, where: Vector3, wide: float, tall: float) -> void:
	for i in 3:
		var part := tall * (1.0 - i * 0.28)
		var tube := _cone(wide * (0.75 - i * 0.18), wide * (1.0 - i * 0.2), part, 14)
		tube.cap_top = false
		tube.cap_bottom = false
		var shine := ShaderMaterial.new()
		shine.shader = preload("res://shaders/beam.gdshader")
		shine.set_shader_parameter("color", MAGIC)
		shine.set_shader_parameter("tall", part)
		var light := _add(root, tube, shine, where + Vector3.UP * part / 2.0)
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motes := Effects._particles(Color(0.7, 0.95, 1.2), 0.05)
	motes.amount = 22
	motes.lifetime = 3.0
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = wide * 0.7
	motes.direction = Vector3.UP
	motes.spread = 5.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = tall / 7.0
	motes.initial_velocity_max = tall / 3.6
	motes.position = where + Vector3.UP * 0.3
	root.add_child(motes)


func _column(root: Node3D, where: Vector3, tall: float) -> void:
	_add(root, _cone(0.42, 0.46, tall, 10), _wall, where + Vector3.UP * tall / 2.0, Vector3(0, 0, _rng.randf_range(-2, 2)))
	_add(root, _cone(0.55, 0.62, 0.3, 10), _wall, where + Vector3.UP * 0.15)
	_collider(root, _tube_shape(0.5, tall), where + Vector3.UP * tall / 2.0)


## A bowl of cold fire.
func _brazier(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.14, 0.26, 1.0, 6), _wall, where + Vector3.UP * 0.5)
	_add(root, _cone(0.46, 0.2, 0.34, 8), _slate, where + Vector3.UP * 1.12)
	_collider(root, _tube_shape(0.35, 1.3), where + Vector3.UP * 0.65)
	var flames := SpellLooks._spray(SpellLooks._tongue(), COLD_FIRE, 16, 0.7, 0.16, 0.6, 1.4, Vector3(0, 0.6, 0))
	SpellLooks._circle(flames, 0.2, 10.0)
	flames.preprocess = 0.7
	flames.position = where + Vector3.UP * 1.25
	root.add_child(flames)
	_glow_light(root, where + Vector3.UP * 1.9, MAGIC, 2.4, 7.5)


## The founder, holding up a light.
func _statue(root: Node3D, where: Vector3) -> void:
	var carved := _material(Color(0.3, 0.35, 0.43))
	var sage := Node3D.new()
	sage.position = where
	sage.rotation_degrees.y = -90.0  # looks at the well
	root.add_child(sage)
	_add(sage, _cone(1.05, 1.2, 1.1, 8), _wall, Vector3(0, 0.55, 0))
	_add(sage, _cone(0.45, 0.85, 2.3, 9), carved, Vector3(0, 2.2, 0))
	_add(sage, _cone(0.3, 0.52, 0.7, 9), carved, Vector3(0, 3.5, 0))
	_add(sage, _blob(), carved, Vector3(0, 4.05, 0.05), Vector3.ZERO, Vector3.ONE * 0.62)
	_add(sage, _cone(0.0, 0.4, 0.75, 8), _snow, Vector3(0, 4.45, -0.08), Vector3(-14, 0, 0))
	_add(sage, _cone(0.03, 0.2, 0.75, 6), _snow, Vector3(0, 3.65, 0.28), Vector3(164, 0, 0))  # his beard
	for x: float in [-1.0, 1.0]:
		_add(sage, _cone(0.13, 0.24, 1.35, 7), carved, Vector3(0.62 * x, 3.9, 0.4), Vector3(32, 0, -34 * x))
	var orb := _add(sage, _blob(), _material(Color(0.6, 0.9, 1.0), 2.6), Vector3(0, 5.35, 0.75), Vector3.ZERO, Vector3.ONE * 0.6)
	orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow_light(sage, Vector3(0, 5.2, 1.3), MAGIC, 2.0, 6.0)
	_collider(sage, _tube_shape(1.1, 1.1), Vector3(0, 0.55, 0))
	_collider(sage, _tube_shape(0.6, 3.3), Vector3(0, 2.75, 0))


func _pine(root: Node3D, where: Vector3, size: float) -> void:
	var tree := Node3D.new()
	tree.position = where
	tree.scale = Vector3.ONE * size
	tree.rotation_degrees.y = _rng.randf_range(0, 90)
	root.add_child(tree)
	var needles := _material(Color(0.1, 0.2, 0.22))
	_add(tree, _cone(0.16, 0.24, 1.6), _material(Color(0.2, 0.15, 0.15)), Vector3(0, 0.8, 0))
	for i in 4:
		var wide := 1.5 - i * 0.3
		_add(tree, _cone(0.1, wide, 1.3, 8), needles, Vector3(0, 1.7 + i * 0.85, 0))
		_add(tree, _cone(0.06, wide * 0.72, 0.8, 8), _snow, Vector3(0, 2.03 + i * 0.85, 0))
	_collider(root, _tube_shape(0.32, 4.0), where + Vector3.UP * 2.0)


# --- The great tower: eight walls and three doors ---

func _hall(root: Node3D) -> void:
	var hall := Node3D.new()
	hall.position = HALL
	root.add_child(hall)
	var wide := 2.0 * (HALL_SIZE + 0.25) * tan(PI / 8.0) + 0.02
	var tall := 6.0
	var ceiling := 4.6
	var box := BoxMesh.new()
	for i in 8:
		var face := Node3D.new()
		face.rotation.y = TAU * i / 8.0
		hall.add_child(face)
		if i in [0, 2, 4]:  # towards both mages and the court
			var jamb := (wide - 1.8) / 2.0
			for x: float in [-1.0, 1.0]:
				_solid_box(face, Vector3(jamb, tall, 0.5), _wall, Vector3(x * (0.9 + jamb / 2.0), tall / 2.0, HALL_SIZE))
				_add(face, box, _slate, Vector3(x * 1.0, 1.35, HALL_SIZE), Vector3.ZERO, Vector3(0.22, 2.7, 0.7))
			_solid_box(face, Vector3(1.8, tall - 2.7, 0.5), _wall, Vector3(0, (tall + 2.7) / 2.0, HALL_SIZE))
			_add(face, PrismMesh.new(), _slate, Vector3(0, 3.15, HALL_SIZE), Vector3.ZERO, Vector3(2.7, 0.9, 0.8))
			_add(face, _blob(), _material(MAGIC, 2.0), Vector3(0, 3.05, HALL_SIZE + 0.42), Vector3.ZERO, Vector3(0.28, 0.36, 0.2))
		else:
			_solid_box(face, Vector3(wide, tall, 0.5), _wall, Vector3(0, tall / 2.0, HALL_SIZE))
			_add(face, box, _material(MAGIC, 1.3), Vector3(0, 2.5, HALL_SIZE), Vector3.ZERO, Vector3(0.7, 2.2, 0.58))
			for x: float in [-0.12, 0.12]:
				_add(face, box, _slate, Vector3(x, 2.5, HALL_SIZE), Vector3.ZERO, Vector3(0.05, 2.2, 0.64))
			if i != 6:  # books, on either side of the light
				for x: float in [-1.15, 1.15]:
					_add(face, box, _dark_wood, Vector3(x, 1.2, HALL_SIZE - 0.42), Vector3.ZERO, Vector3(1.1, 2.4, 0.35))
					for k in 12:
						_add(face, box, _material(Color.from_hsv(_rng.randf(), 0.5, 0.45)), Vector3(x - 0.38 + 0.152 * (k % 6), 0.75 + 0.85 * (k / 6), HALL_SIZE - 0.62), Vector3.ZERO, Vector3(0.11, _rng.randf_range(0.42, 0.6), 0.1))
		# A pilaster on every corner
		var corner := _on_circle(PI / 8.0, (HALL_SIZE + 0.25) / cos(PI / 8.0))
		_add(face, _cone(0.42, 0.55, tall, 6), _wall, corner + Vector3.UP * tall / 2.0)
	_add(hall, _cone(HALL_SIZE + 0.1, HALL_SIZE + 0.1, 0.04, 24), _bare, Vector3(0, 0.01, 0))
	var rune := _material(MAGIC, 1.4)
	for size: float in [3.0, 1.2]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.08
		_add(hall, ring, rune, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	_beam(hall, Vector3.ZERO, 0.8, ceiling)
	_glow_light(hall, Vector3(0, 3.0, 0), Color(0.55, 0.8, 1.0), 2.5, 9.0)
	for x: float in [-1.0, 1.0]:  # candles by the books
		var shelf := _on_circle(PI * 0.75, 3.4) * Vector3(x, 1, 1)
		for i in 3:
			var at := shelf + Vector3(0.16 * i - 0.16, 0, 0.1 * (i % 2))
			_add(hall, _cone(0.05, 0.06, 0.3 + 0.14 * i, 6), _snow, at + Vector3.UP * (0.15 + 0.07 * i))
			_add(hall, _blob(), _material(CANDLE, 3.0), at + Vector3.UP * (0.38 + 0.14 * i), Vector3.ZERO, Vector3(0.07, 0.15, 0.07))
		_glow_light(hall, shelf + Vector3.UP * 0.9, CANDLE, 2.0, 4.5)
	# Above it a gallery all the way round, another storey, and an open top with a little turret
	var turned := Vector3(0, 22.5, 0)
	_solid_mesh(hall, _cone(6.2, 5.7, 0.7, 8), _wall, Vector3(0, GALLERY - 0.35, 0), turned)
	_add(hall, _cone(4.6, 4.9, TOP - GALLERY, 8), _wall, Vector3(0, (TOP + GALLERY) / 2.0, 0), turned)
	_collider(hall, _tube_shape(4.6, TOP - ceiling), Vector3(0, (TOP + ceiling) / 2.0, 0))
	_solid_mesh(hall, _cone(5.6, 4.7, 1.4, 8), _wall, Vector3(0, TOP - 0.7, 0), turned)
	_add(hall, _cone(5.0, 5.0, 0.2, 8), _bare, Vector3(0, ceiling + 0.05, 0), turned)
	for i in 8:  # a parapet, low enough to shoot and jump over
		var rim := Node3D.new()
		rim.rotation.y = TAU * i / 8.0
		rim.position.y = TOP
		hall.add_child(rim)
		_solid_box(rim, Vector3(4.1, 0.45, 0.3), _wall, Vector3(0, 0.22, 5.0))
		for x: float in [-1.0, 1.0]:
			_solid_box(rim, Vector3(0.8, 0.5, 0.3), _wall, Vector3(1.1 * x, 0.7, 5.0))
	_solid_mesh(hall, _cone(1.1, 1.3, 3.0, 8), _wall, Vector3(0, TOP + 1.5, 0), turned)
	_solid_mesh(hall, _cone(0.0, 2.0, 4.6, 8), _slate, Vector3(0, TOP + 5.3, 0), turned, false)
	var spire := Node3D.new()
	spire.position.y = TOP + 3.0
	spire.rotation_degrees.y = 22.5
	hall.add_child(spire)
	_roof(spire, Vector3.ZERO, 2.0, 4.6)
	for i in 4:
		var out := _on_circle(TAU * (i + 0.5) / 4.0, 1.2)
		_add(hall, box, _material(MAGIC, 2.0), out + Vector3.UP * (TOP + 1.7), Vector3(0, 90.0 * i + 45.0, 0), Vector3(0.4, 1.3, 0.2))
	_glow_light(hall, Vector3(0, TOP + 2.6, 3.0), MAGIC, 2.0, 7.0)
	_glow_light(hall, Vector3(0, TOP + 2.6, -3.0), MAGIC, 2.0, 7.0)
	for i in 8:
		var out := _on_circle(TAU * i / 8.0, 4.5)
		for y: float in [8.2, 10.8]:
			_add(hall, box, [_slate, _material(CANDLE, 1.6), _material(MAGIC, 1.8)][(i + int(y)) % 3], out + Vector3.UP * y, Vector3(0, 45.0 * i, 0), Vector3(0.6, 1.5, 0.3))


# --- The cloister: an arcade to run through, and a ramp at each end up to the walkway ---

func _cloister(root: Node3D) -> void:
	var walk := Node3D.new()
	walk.position = CLOISTER
	root.add_child(walk)
	var box := BoxMesh.new()
	var half := Vector2(2.9, 5.0)
	_solid_box(walk, Vector3(half.x * 2.0, 0.35, half.y * 2.0), _paving, Vector3(0, WALK - 0.175, 0))
	_add(walk, box, _bare, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(half.x * 2.0, 0.03, half.y * 2.0))
	_solid_box(walk, Vector3(0.5, WALK - 0.35, half.y * 2.0), _wall, Vector3(half.x - 0.25, (WALK - 0.35) / 2.0, 0))
	for i in 3:  # windows in the back wall
		_add(walk, box, _material(MAGIC, 1.3), Vector3(half.x - 0.25, 1.7, (i - 1) * 3.2), Vector3.ZERO, Vector3(0.58, 1.7, 0.8))
		_add(walk, box, _slate, Vector3(half.x - 0.25, 1.7, (i - 1) * 3.2), Vector3.ZERO, Vector3(0.64, 1.7, 0.08))
	for i in 4:
		var at := Vector3(-half.x + 0.35, 0, -4.65 + i * 3.1)
		_add(walk, _cone(0.27, 0.32, WALK - 0.35, 8), _wall, at + Vector3.UP * (WALK - 0.35) / 2.0)
		_add(walk, _cone(0.5, 0.3, 0.35, 8), _wall, at + Vector3.UP * (WALK - 0.5))
		_collider(walk, _tube_shape(0.32, WALK - 0.35), at + Vector3.UP * (WALK - 0.35) / 2.0)
		if i < 3:  # pointed arches between them
			for side: float in [-1.0, 1.0]:
				_add(walk, box, _wall, at + Vector3(0, WALK - 0.68, 1.55 + side * 0.85), Vector3(24 * side, 0, 0), Vector3(0.4, 0.4, 1.35))
	# Low in front, to shoot over. High at the back.
	_solid_box(walk, Vector3(0.35, 0.65, half.y * 2.0), _wall, Vector3(-half.x + 0.18, WALK + 0.32, 0))
	_solid_box(walk, Vector3(0.45, 1.7, half.y * 2.0), _wall, Vector3(half.x - 0.23, WALK + 0.85, 0))
	for i in 4:
		_solid_box(walk, Vector3(0.45, 0.6, 1.2), _wall, Vector3(half.x - 0.23, WALK + 1.95, -4.2 + i * 2.8))
	var run := 5.2  # the ramps keep to the court side, so you can get round behind
	var slope := atan2(WALK, run)
	for side: float in [1.0, -1.0]:
		for part: Array in [[-2.6, 0.6], [1.5, 2.8]]:
			_solid_box(walk, Vector3(part[1], 0.65, 0.35), _wall, Vector3(part[0], WALK + 0.32, (half.y - 0.18) * side))
		var tilt := Vector3(rad_to_deg(slope) * side, 0, 0)
		var normal := Vector3(0, cos(slope), sin(slope) * side)
		var middle := Vector3(-1.1, WALK / 2.0, (half.y + run / 2.0) * side)
		_solid_box(walk, Vector3(2.4, 0.3, Vector2(WALK, run).length()), _paving, middle - normal * 0.15, tilt)
		for i in 12:
			var along := (i + 0.5) / 12.0 - 0.5
			_add(walk, box, _wall, middle + Vector3(0, -WALK * along, run * along * side) + normal * 0.02, tilt, Vector3(2.4, 0.08, 0.1))
		for i in 3:  # what holds it up
			var tall := WALK * (0.78 - i * 0.24)
			_solid_box(walk, Vector3(2.1, tall, 1.3), _wall, Vector3(-1.1, tall / 2.0 - 0.25, (half.y + 0.7 + i * 1.25) * side))
	for side: float in [-1.0, 1.0]:
		var lamp := Vector3(0.2, 2.45, 2.6 * side)
		_add(walk, _cone(0.01, 0.01, 0.5, 4), _slate, lamp + Vector3.UP * 0.4)
		_add(walk, _blob(), _material(CANDLE, 2.6), lamp, Vector3.ZERO, Vector3(0.26, 0.36, 0.26))
		_add(walk, _cone(0.04, 0.2, 0.14, 6), _slate, lamp + Vector3.UP * 0.2)
		_glow_light(walk, lamp, CANDLE, 2.0, 5.5)


func _snowfall(root: Node3D) -> void:
	var flakes := Effects._particles(Color(0.85, 0.92, 1.0), 0.035)
	flakes.amount = 640
	flakes.lifetime = 11.0
	flakes.preprocess = 11.0
	flakes.scale_amount_curve = null
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(20, 0.5, 26)
	flakes.position = Vector3(4, 19, 0)  # above the highest place you can stand
	flakes.direction = Vector3(-0.35, -1, 0.1)
	flakes.spread = 12.0
	flakes.gravity = Vector3.ZERO
	flakes.initial_velocity_min = 1.3
	flakes.initial_velocity_max = 2.4
	root.add_child(flakes)
