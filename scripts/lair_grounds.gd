@tool
class_name LairGrounds
extends LairForest
## Behind the wizard's house: a witch garden under the moon, and the house seen from outside.
## This is only the scenery. What grows, runs and purrs there is in garden.gd.

const YARD := Rect2(-21.0, -27.0, 20.2, 18.6)  # inside the fence: x, z, width, length
const GATE := Vector2(-6.4, -4.4)  # the door to the garden, from and to along x
const GATE_TOP := 2.8
const BEDS: Array[Vector3] = [Vector3(-17.3, 0, -12.6), Vector3(-13.3, 0, -12.6), Vector3(-17.3, 0, -16.4), Vector3(-13.3, 0, -16.4)]
const PATCH := Vector3(-9.4, 0, -13.2)  # where the mandrake sleeps
const WELL := Vector3(-4.6, 0, -16.8)
const POND := Vector3(-9.6, 0, -22.4)
const PADS: Array[Vector3] = [Vector3(1.2, 0.03, 0.7), Vector3(-1.1, 0.03, 0.5), Vector3(0.9, 0.03, -0.8), Vector3(-0.5, 0.03, -1.1)]
const BENCH := Vector3(-1.9, 0, -11.6)
const CROOKED := Vector3(-17.2, 0, -22.6)
const NIGHT := Color(0.055, 0.075, 0.17)

var pumpkins: Array[Vector3] = [Vector3(-3.4, 0, -21.0), Vector3(-2.2, 0, -22.3), Vector3(-4.3, 0, -23.0), Vector3(-2.6, 0, -24.4), Vector3(-4.6, 0, -25.2), Vector3(-19.9, 0, -18.6)]
var _outdoors := Node3D.new()
var _moonlight := DirectionalLight3D.new()
var _swing: Node3D
var _air: Environment
var _indoor_air := {}
var _outside := 0.0  # how much of the night you see: 0 indoors, 1 in the garden
var _deep := 0.0  # and how far into the forest, where it is mistier
var _sky := Node3D.new()  # goes along with you, so you never reach the moon


func _grounds(root: Node3D, bricks: Material) -> void:
	root.add_child(_outdoors)
	_land(_outdoors)
	_forest(_outdoors)
	_night(_outdoors)
	_house(_outdoors, bricks)
	_fence(_outdoors)
	_beds(_outdoors)
	_well(_outdoors)
	_pond(_outdoors)
	_crooked_tree(_outdoors)
	_odds_and_ends(_outdoors)


## The air changes as you step out: a blue night with a long view, instead of the murk indoors.
static func is_outside(at: Vector3) -> bool:
	return at.y > 6.0 or at.y > -0.6 and not _in_cave(at) and (at.z < -8.3 or at.x < -10.5 and at.z < 8.2)


## The rune cave only: the forest goes on behind it.
static func _in_cave(at: Vector3) -> bool:
	return at.x > 0.4 and at.x < 11.6 and at.z < -8.3 and at.z > -20.0 and at.y < 5.0


func _breathe(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or Engine.is_editor_hint():
		return
	var at := camera.global_position
	var out := is_outside(at)
	# From the reading room, the tailor, the basement and the cave you cannot see any of it.
	_outdoors.visible = at.y > -0.6 and at.z < 8.2 and not _in_cave(at) or at.y > 6.0
	_moonlight.visible = _outside > 0.02
	if _swing:
		_swing.rotation.x = sin(Time.get_ticks_msec() / 1100.0) * 0.12
	if _air == null:
		_air = ($Environment as WorldEnvironment).environment
		for what: String in ["background_color", "fog_light_color", "ambient_light_color", "ambient_light_energy", "fog_depth_begin", "fog_depth_end"]:
			_indoor_air[what] = _air.get(what)
	_sky.global_position = Vector3(at.x, 0, at.z)
	var before := _outside + _deep
	_deep = move_toward(_deep, 1.0 if out and at.z < WOODS.end.y - 1.5 else 0.0, delta * 0.7)
	_outside = move_toward(_outside, 1.0 if out else 0.0, delta * 1.6)
	if _outside + _deep == before:
		return
	var night := {"background_color": NIGHT, "fog_light_color": Color(0.075, 0.11, 0.22).lerp(Color(0.06, 0.13, 0.19), _deep), "ambient_light_color": Color(0.45, 0.55, 0.95), "ambient_light_energy": 0.42, "fog_depth_begin": lerpf(9.0, 5.0, _deep), "fog_depth_end": lerpf(48.0, 33.0, _deep)}
	for what: String in night:
		_air.set(what, lerp(_indoor_air[what], night[what], _outside))
	_moonlight.light_energy = 0.75 * _outside


# --- Land and sky ---

func _land(root: Node3D) -> void:
	var soil := _blocks(Color(0.13, 0.19, 0.15), Color(0.1, 0.15, 0.13), Vector2(1.7, 1.3))
	# All round the house, so nobody can fall under it.
	for piece: Rect2 in [Rect2(-95, -130, 190, 121.6), Rect2(-95, -8.4, 84.6, 110), Rect2(13.4, -8.4, 85, 110), Rect2(10.4, -8.4, 3.0, 16.5), Rect2(-12.6, 18.8, 26.0, 80)]:
		var centre := piece.get_center()
		_solid_box(root, Vector3(piece.size.x, 0.4, piece.size.y), soil, Vector3(centre.x, -0.25, centre.y))
	var bark := _material(Color(0.13, 0.1, 0.13))
	var leaves := _material(Color(0.07, 0.13, 0.15))
	for i in 12:  # some trees beside the garden; the forest behind it is in lair_forest.gd
		_tree(root, Vector3(-24.5 - _rng.randf_range(0.0, 9.0), 0, -26.0 + i * 2.4), bark, leaves)
	for hill: Array in [[Vector3(-70, -9, -100), 34.0], [Vector3(-14, -11, -112), 38.0], [Vector3(46, -9, -98), 34.0]]:
		_add(root, _blob(), _material(Color(0.07, 0.09, 0.15)), hill[0], Vector3(0, hill[1] * 3.0, 0), Vector3(2.4, 1.0, 1.4) * hill[1])
	var blades: Array[Transform3D] = []
	for i in 1500:
		var edge := i % 3 > 0  # tall along the fence, short on the lawn
		var x := _rng.randf_range(YARD.position.x + 0.2, YARD.end.x - 0.2)
		var z := _rng.randf_range(YARD.position.y + 0.2, YARD.end.y - 0.3)
		if edge:
			if i % 2:
				z = YARD.position.y + _rng.randf_range(-2.5, 0.8)
			else:
				x = YARD.position.x + _rng.randf_range(-2.5, 0.8)
		if _is_paved(Vector3(x, 0, z)):
			continue
		var tall := _rng.randf_range(0.35, 0.9) if edge else _rng.randf_range(0.12, 0.3)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
		blades.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), Vector3(x, tall * 0.4, z)))
	_scatter(root, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.17, 0.3, 0.24)), blades)
	# Stepping stones: from the door to everything worth visiting
	var pale := _material(Color(0.33, 0.35, 0.43))
	for way: Array in [[Vector3(-5.4, 0, -9.2), Vector3(-8.0, 0, -15.6)], [Vector3(-8.0, 0, -15.6), Vector3(-11.0, 0, -14.5)], [Vector3(-11.0, 0, -14.5), Vector3(-19.2, 0, -14.5)],
			[Vector3(-8.0, 0, -15.6), Vector3(-6.0, 0, -16.6)], [Vector3(-8.0, 0, -15.6), Vector3(-8.6, 0, -19.4)], [Vector3(-11.0, 0, -14.5), Vector3(-14.4, 0, -21.0)], [Vector3(-14.2, 0, -21.6), Vector3(-11.2, 0, -26.4)]]:
		var steps := roundi(way[0].distance_to(way[1]) / 0.95)
		for i in steps:
			var where: Vector3 = way[0].lerp(way[1], (i + 0.5) / steps) + Vector3(_rng.randf_range(-0.18, 0.18), -0.02, _rng.randf_range(-0.18, 0.18))
			_add(root, _cone(0.3, 0.36, 0.08, 6), pale, where, Vector3(0, _rng.randf_range(0, 60), 0), Vector3(_rng.randf_range(0.9, 1.3), 1, _rng.randf_range(0.8, 1.1)))


## Where grass would look silly.
func _is_paved(where: Vector3) -> bool:
	for bed in BEDS:
		if absf(where.x - bed.x) < 1.6 and absf(where.z - bed.z) < 1.0:
			return true
	if where.z < -25.5 and absf(where.x + 11.0) < 1.6:
		return true
	return where.distance_to(POND) < 2.9 or where.distance_to(WELL) < 1.1 or where.distance_to(PATCH) < 0.9


func _night(root: Node3D) -> void:
	_moonlight.light_color = Color(0.6, 0.72, 1.0)
	_moonlight.rotation_degrees = Vector3(-38, -152, 0)
	_moonlight.shadow_enabled = true
	_moonlight.visible = false
	root.add_child(_moonlight)
	root.add_child(_sky)
	var moon := _sky_light(Color(1.0, 0.93, 0.74))
	var crater := _sky_light(Color(0.86, 0.76, 0.6))
	var where := Vector3(-27, 27, -62)
	_add(_sky, _ball(), moon, where, Vector3.ZERO, Vector3.ONE * 13.0)
	for spot: Array in [[Vector3(-2.4, 1.8, 5.6), 2.4], [Vector3(2.0, -1.6, 5.75), 1.7], [Vector3(1.6, 3.2, 5.2), 1.3], [Vector3(-1.4, -3.0, 5.4), 1.2]]:
		_add(_sky, _ball(), crater, where + spot[0], Vector3.ZERO, Vector3(spot[1], spot[1], 0.8))
	var stars: Array[Transform3D] = []
	for i in 260:
		var up := _rng.randf_range(0.1, 1.45)
		var turn := _rng.randf() * TAU
		var at := Vector3(sin(turn) * cos(up), sin(up), cos(turn) * cos(up)) * 95.0
		stars.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(0.2, 0.55)), at))
	_scatter(_sky, BoxMesh.new(), _sky_light(Color(0.85, 0.9, 1.0)), stars)


## Bright whatever the fog does.
func _sky_light(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = color
	return m


func _ball() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 20
	m.rings = 10
	return m


# --- The house from outside ---

func _house(root: Node3D, bricks: Material) -> void:
	var tiles := _shingles()
	var box := BoxMesh.new()
	# A crooked roof over the hall
	for side: float in [1.0, -1.0]:
		_solid_box(root, Vector3(22.4, 0.35, 11.6), tiles, Vector3(0, 8.75, 4.55 * side), Vector3(33 * side, 0, 1.0))
	_add(root, box, _dark_wood, Vector3(0, 11.85, 0), Vector3(0, 0, 1), Vector3(22.8, 0.35, 0.5))
	for x: float in [-10.2, 10.2]:
		var gable := PrismMesh.new()
		_add(root, gable, _dark_wood, Vector3(x, 8.7, 0), Vector3(0, 90, 0), Vector3(17.0, 5.4, 0.3))
	_solid_box(root, Vector3(1.2, 4.2, 1.2), bricks, Vector3(-3.4, 11.6, -3.4), Vector3(0, 0, 4))
	_add(root, _cone(0.35, 0.45, 0.7, 6), _dark_wood, Vector3(-3.6, 14.0, -3.4))
	# Lit windows
	var warm := _material(Color(1.0, 0.62, 0.25), 1.7)
	for x: float in [-8.4, -2.7]:
		_add(root, box, _dark_wood, Vector3(x, 3.4, -8.42), Vector3(0, 0, 3), Vector3(1.15, 1.8, 0.12))
		_add(root, box, warm, Vector3(x, 3.4, -8.47), Vector3(0, 0, 3), Vector3(0.9, 1.55, 0.1))
		_add(root, box, _dark_wood, Vector3(x, 3.4, -8.53), Vector3(0, 0, 3), Vector3(0.09, 1.55, 0.06))
		_add(root, box, _dark_wood, Vector3(x, 3.5, -8.53), Vector3(0, 0, 3), Vector3(0.9, 0.09, 0.06))
		_glow_light(root, Vector3(x, 3.2, -9.3), Color(1.0, 0.6, 0.3), 2.0, 5.0)
	# Dormer with one round eye
	_add(root, box, _dark_wood, Vector3(-5.4, 8.6, -6.3), Vector3.ZERO, Vector3(2.0, 2.0, 2.4))
	_add(root, PrismMesh.new(), tiles, Vector3(-5.4, 10.1, -6.3), Vector3.ZERO, Vector3(2.7, 1.2, 2.9))
	_add(root, _cone(0.62, 0.62, 0.1, 14), _wood, Vector3(-5.4, 8.7, -7.52), Vector3(90, 0, 0))
	_add(root, _cone(0.48, 0.48, 0.1, 14), warm, Vector3(-5.4, 8.7, -7.57), Vector3(90, 0, 0))
	# A tower on the corner, leaning a little
	_add(root, _cone(1.55, 1.9, 10.0, 9), bricks, Vector3(-11.2, 4.8, -8.4), Vector3(0, 0, 2))
	_collider(root, _tube_shape(1.8, 10.0), Vector3(-11.2, 4.8, -8.4))
	_add(root, _cone(0.0, 2.5, 5.2, 9), _shingles(22.0), Vector3(-11.45, 12.3, -8.4), Vector3(0, 0, 6))
	for spot: Vector3 in [Vector3(-11.9, 7.6, -10.05), Vector3(-10.6, 4.4, -10.2)]:
		_add(root, box, _dark_wood, spot, Vector3(0, 0, 2), Vector3(0.8, 1.25, 0.24))
		_add(root, box, warm, spot + Vector3(0, 0, -0.1), Vector3(0, 0, 2), Vector3(0.55, 1.0, 0.16))
	# Ivy
	var ivy := _material(Color(0.1, 0.27, 0.17))
	for i in 46:
		var x := _rng.randf_range(-10.0, -0.5)
		if x > GATE.x - 0.5 and x < GATE.y + 0.5:
			continue
		var high := _rng.randf() * _rng.randf() * 5.5
		_add(root, _blob(), ivy, Vector3(x, high, -8.45), Vector3(0, 0, _rng.randf_range(0, 90)), Vector3(_rng.randf_range(0.4, 0.9), _rng.randf_range(0.4, 1.0), 0.25))
	# The door frame, with a lantern beside it
	for x: float in [GATE.x, GATE.y]:
		for z: float in [-7.95, -8.45]:
			_add(root, box, _wood, Vector3(x, GATE_TOP / 2.0, z), Vector3.ZERO, Vector3(0.25, GATE_TOP, 0.16))
	for z: float in [-7.95, -8.45]:
		_add(root, box, _wood, Vector3((GATE.x + GATE.y) / 2.0, GATE_TOP, z), Vector3.ZERO, Vector3(GATE.y - GATE.x + 0.4, 0.25, 0.18))
	_add(root, _blob(), _material(Color(1.0, 0.62, 0.25), 3.0), Vector3(GATE.y + 0.55, 2.4, -8.75), Vector3.ZERO, Vector3.ONE * 0.36)
	_add(root, _cone(0.05, 0.24, 0.16, 6), _dark_wood, Vector3(GATE.y + 0.55, 2.62, -8.75))
	_glow_light(root, Vector3(GATE.y + 0.5, 2.3, -9.3), Color(1.0, 0.62, 0.3), 4.5, 8.0)
	# A rocky hump hides the cave. Nothing may stick into the cave or the hall.
	var rock := _material(Color(0.17, 0.18, 0.25))
	var hump := Node3D.new()
	hump.name = "Hump"
	root.add_child(hump)
	for i in 60:
		var size := _rng.randf_range(1.8, 3.2)
		var angle := _rng.randf() * TAU
		var far := sqrt(_rng.randf()) * 7.4
		var where := Vector3(5.8 + sin(angle) * far, 0, -15.6 + cos(angle) * far)
		where.y = 4.8 + size * 0.87 + _rng.randf_range(0.0, 0.25) * (7.4 - far)  # on top of the roof
		where.z = minf(where.z, -8.55 - size * 0.87)
		if is_clear_of_cave(where, size * 0.87):
			_add(hump, box, rock, where, Vector3(_rng.randf_range(0, 90), _rng.randf_range(0, 90), _rng.randf_range(0, 90)), Vector3.ONE * size)
	for i in 9:
		_add(hump, box, rock, Vector3(_rng.randf_range(-0.6, -0.1), _rng.randf_range(0.3, 3.2), -10.4 - i * 1.15), Vector3(_rng.randf_range(0, 60), _rng.randf_range(0, 90), _rng.randf_range(0, 60)), Vector3.ONE * _rng.randf_range(1.0, 2.0))
	for i in 11:  # along the edge of its roof
		_add(hump, box, rock, Vector3(_rng.randf_range(-0.7, -0.1), _rng.randf_range(4.3, 5.2), -10.2 - i * 1.05), Vector3(_rng.randf_range(0, 60), _rng.randf_range(0, 90), _rng.randf_range(0, 60)), Vector3.ONE * _rng.randf_range(1.2, 1.9))


## Whether a rock this big leaves the cave and the hall alone.
static func is_clear_of_cave(where: Vector3, reach: float) -> bool:
	if where.z + reach > -8.5:
		return false
	return where.y - reach > 4.75 or where.x + reach < 0.2 or where.z + reach < -20.8


func _fence(root: Node3D) -> void:
	var from := YARD.position
	var to := YARD.end
	for side: Array in [[Vector3(from.x, 0, to.y), Vector3(from.x, 0, from.y)], [Vector3(from.x, 0, from.y), Vector3(WOODS_GATE.x, 0, from.y)], [Vector3(WOODS_GATE.y, 0, from.y), Vector3(to.x, 0, from.y)], [Vector3(from.x, 0, to.y), Vector3(-12.8, 0, to.y)]]:
		var line: Vector3 = side[1] - side[0]
		var turn := rad_to_deg(atan2(-line.z, line.x))
		var count := roundi(line.length() / 0.42)
		for i in count:
			var tall := _rng.randf_range(1.0, 1.55)
			var where: Vector3 = side[0] + line * (i + 0.5) / count
			_add(root, BoxMesh.new(), _dark_wood if i % 3 else _wood, where + Vector3.UP * tall / 2.0, Vector3(0, turn, _rng.randf_range(-7, 7)), Vector3(0.2, tall, 0.06))
		for y: float in [0.4, 0.95]:
			_add(root, BoxMesh.new(), _dark_wood, side[0] + line / 2.0 + Vector3.UP * y, Vector3(0, turn, 0), Vector3(line.length(), 0.09, 0.1))
		var shape := BoxShape3D.new()
		shape.size = Vector3(line.length(), 1.3, 0.2)
		_collider(root, shape, side[0] + line / 2.0 + Vector3.UP * 0.65, Vector3(0, turn, 0))
	# The gate to the forest: two bent trunks that meet overhead
	for side: float in [-1.0, 1.0]:
		var middle := (WOODS_GATE.x + WOODS_GATE.y) / 2.0
		_add(root, _cone(0.14, 0.24, 2.6, 7), _dark_wood, Vector3(middle + 1.45 * side, 1.25, from.y), Vector3(0, 0, -4 * side))
		_add(root, _cone(0.08, 0.15, 1.9, 7), _dark_wood, Vector3(middle + 0.95 * side, 2.95, from.y), Vector3(0, 0, 52 * side))
		_collider(root, _tube_shape(0.2, 2.6), Vector3(middle + 1.45 * side, 1.3, from.y))
		for i in 4:
			_add(root, _blob(), _material(Color(0.1, 0.27, 0.17)), Vector3(middle + (0.35 + 0.35 * i) * side, 3.5 - 0.27 * i, from.y), Vector3(0, 0, i * 30), Vector3(0.6, 0.45, 0.4))
	_add(root, _blob(), _material(Color(0.3, 0.95, 0.75), 2.4), Vector3(-11.0, 2.85, from.y), Vector3.ZERO, Vector3.ONE * 0.3)
	_glow_light(root, Vector3(-11.0, 2.5, from.y + 0.3), Color(0.35, 0.95, 0.8), 4.0, 7.0)
	# Thorns behind the fence, where the garden ends
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var bushes: Array[Transform3D] = []
	var thorns: Array[Transform3D] = []
	for side: Array in [[Vector3(from.x - 1.1, 0, to.y + 1.0), Vector3(from.x - 1.1, 0, from.y - 0.6)], [Vector3(from.x - 1.1, 0, to.y + 1.0), Vector3(-13.6, 0, to.y + 1.0)]]:
		var count := int(side[0].distance_to(side[1]) / 0.6)
		for i in count:
			var size := luck.randf_range(1.5, 2.4)
			var where: Vector3 = side[0].lerp(side[1], (i + 0.5) / count) + Vector3(luck.randf_range(-0.2, 0.2), size * 0.5, luck.randf_range(-0.2, 0.2))
			bushes.append(Transform3D(Basis.from_euler(Vector3(luck.randf(), luck.randf() * TAU, 0)).scaled_local(Vector3(1.3, size, 1.3)), where))
			for k in 4:
				var spike := Basis.from_euler(Vector3(luck.randf_range(-1.2, 1.2), 0, luck.randf_range(-1.2, 1.2)))
				thorns.append(Transform3D(spike, where + spike.y * (0.35 + size * 0.3)))
	_scatter(root, _blob(), _material(Color(0.09, 0.15, 0.15)), bushes)
	_scatter(root, _cone(0.0, 0.07, 0.8, 4), _material(Color(0.3, 0.2, 0.28)), thorns)
	var bank := BoxShape3D.new()  # the foot of the rocks
	bank.size = Vector3(1.0, 4.0, to.y - from.y)
	_collider(root, bank, Vector3(0.0, 2.0, (from.y + to.y) / 2.0))


# --- The garden ---

func _beds(root: Node3D) -> void:
	var soil := _material(Color(0.12, 0.08, 0.08))
	for bed in BEDS:
		_solid_box(root, Vector3(2.9, 0.4, 1.7), _dark_wood, bed + Vector3.UP * 0.16)
		_add(root, BoxMesh.new(), soil, bed + Vector3.UP * 0.35, Vector3.ZERO, Vector3(2.65, 0.08, 1.45))
		for i in 6:
			_add(root, _blob(), soil, bed + Vector3(-1.1 + i * 0.44, 0.38, 0.3 * (1 if i % 2 else -1)), Vector3.ZERO, Vector3(0.45, 0.16, 0.5))
	for i in 8:
		_add(root, _blob(), soil, PATCH + _on_circle(TAU * i / 8.0, 0.5), Vector3.ZERO, Vector3(0.5, 0.22, 0.5))
	for i in 9:
		_add(root, _cone(0.12, 0.2, 0.22, 5), _stone, PATCH + _on_circle(TAU * i / 9.0, 0.95) + Vector3.UP * 0.05, Vector3(0, i * 40, 0))
	# The scarecrow
	var post := Node3D.new()
	post.position = Vector3(-15.3, 0, -14.5)
	post.rotation_degrees = Vector3(0, 28, 4)
	root.add_child(post)
	var sack := _material(Color(0.62, 0.5, 0.3))
	var rags := _material(Color(0.35, 0.16, 0.3))
	_add(post, _cone(0.06, 0.07, 2.2, 6), _dark_wood, Vector3(0, 1.1, 0))
	_add(post, _cone(0.05, 0.05, 1.9, 6), _dark_wood, Vector3(0, 1.55, 0), Vector3(0, 0, 90))
	_add(post, _cone(0.2, 0.46, 1.0, 7), rags, Vector3(0, 1.2, 0))
	for side: float in [-1.0, 1.0]:
		_add(post, _cone(0.1, 0.2, 0.75, 6), rags, Vector3(0.45 * side, 1.52, 0), Vector3(0, 0, 90 * side))
		_add(post, _cone(0.0, 0.1, 0.3, 5), sack, Vector3(0.95 * side, 1.5, 0), Vector3(0, 0, -90 * side))
		_add(post, BoxMesh.new(), _material(Color(0.05, 0.04, 0.05)), Vector3(0.12 * side, 2.12, 0.27), Vector3(0, 0, 45), Vector3(0.1, 0.1, 0.04))
	_add(post, _blob(), sack, Vector3(0, 2.08, 0), Vector3.ZERO, Vector3(0.6, 0.62, 0.56))
	_add(post, BoxMesh.new(), _material(Color(0.05, 0.04, 0.05)), Vector3(0.02, 1.93, 0.27), Vector3(0, 0, -6), Vector3(0.26, 0.04, 0.04))
	_add(post, _cone(0.42, 0.42, 0.05, 9), rags, Vector3(0, 2.3, 0), Vector3(6, 0, 8))
	_add(post, _cone(0.03, 0.27, 0.6, 7), rags, Vector3(-0.05, 2.58, 0), Vector3(6, 0, 14))
	_collider(root, _tube_shape(0.2, 2.2), post.position + Vector3.UP * 1.1)


func _well(root: Node3D) -> void:
	var top := Node3D.new()
	top.position = WELL
	root.add_child(top)
	for level in 2:
		for i in 10:
			_add(top, BoxMesh.new(), _stone, _on_circle(TAU * (i + level * 0.5) / 10.0, 0.82) + Vector3.UP * (0.2 + level * 0.36), Vector3(0, 36 * (i + level * 0.5) + _rng.randf_range(-6, 6), 0), Vector3(0.5, 0.36, 0.34))
	_add(top, _cone(0.75, 0.75, 0.05, 12), _material(Color(0.2, 0.5, 0.95), 0.9), Vector3(0, 0.42, 0))
	_collider(top, _tube_shape(1.0, 0.8), Vector3(0, 0.4, 0))
	for side: float in [-1.0, 1.0]:
		_add(top, BoxMesh.new(), _wood, Vector3(0.95 * side, 1.3, 0), Vector3(0, 0, 2), Vector3(0.14, 2.6, 0.14))
		_add(top, BoxMesh.new(), _wood, Vector3(0, 2.75, 0.42 * side), Vector3(38 * side, 0, 0), Vector3(2.6, 0.09, 1.15))
	_add(top, _cone(0.08, 0.08, 1.9, 6), _dark_wood, Vector3(0, 1.95, 0), Vector3(0, 0, 90))
	_add(top, _cone(0.015, 0.015, 0.7, 4), _dark_wood, Vector3(0.2, 1.6, 0))
	_add(top, _cone(0.2, 0.15, 0.3, 8), _dark_wood, Vector3(0.2, 1.2, 0))
	_glow_light(top, Vector3(0, 1.1, 0), Color(0.35, 0.6, 1.0), 3.0, 4.5)


func _pond(root: Node3D) -> void:
	_add(root, _cone(2.5, 2.5, 0.03, 20), _material(Color(0.07, 0.17, 0.27), 0.45), POND + Vector3.UP * 0.0, Vector3.ZERO, Vector3(1.05, 1, 0.9))
	for i in 22:
		var angle := TAU * i / 22.0
		_add(root, _blob(), _stone, POND + Vector3(sin(angle) * 2.7, 0.0, cos(angle) * 2.3), Vector3(0, i * 50, 0), Vector3(0.7, 0.34, 0.5) * _rng.randf_range(0.8, 1.2))
	var pad := _material(Color(0.13, 0.38, 0.22))
	for spot in PADS:
		_add(root, _cone(0.34, 0.34, 0.02, 9), pad, POND + spot)
	for spot: Vector3 in [Vector3(-1.1, 0.12, 0.5), Vector3(0.9, 0.12, -0.8)]:
		_add(root, _cone(0.2, 0.05, 0.16, 6), _material(Color(1.0, 0.6, 0.85), 1.0), POND + spot)
	for i in 9:  # reeds
		var where := POND + Vector3(-2.2 + _rng.randf_range(-0.4, 0.3), 0.7, -1.2 + _rng.randf_range(-0.5, 0.6))
		_add(root, _cone(0.02, 0.03, 1.4, 4), pad, where, Vector3(_rng.randf_range(-8, 8), 0, _rng.randf_range(-8, 8)))
		if i % 2:
			_add(root, _cone(0.06, 0.06, 0.3, 6), _dark_wood, where + Vector3.UP * 0.7)
	_glow_light(root, POND + Vector3.UP * 0.8, Color(0.3, 0.6, 0.95), 2.0, 5.0)


## Bare, bent and full of lanterns, with a swing.
func _crooked_tree(root: Node3D) -> void:
	var bark := _material(Color(0.2, 0.15, 0.2))
	var at := CROOKED
	for part: Array in [[Vector3(0, 0, 0), Vector3(0.4, 2.2, 0), 0.62], [Vector3(0.4, 2.2, 0), Vector3(-0.2, 4.3, 0.2), 0.46], [Vector3(-0.2, 4.3, 0.2), Vector3(0.9, 6.4, 0), 0.3],
			[Vector3(0.1, 3.5, 0.1), Vector3(3.6, 4.7, 0.9), 0.24], [Vector3(-0.1, 4.0, 0.1), Vector3(-2.4, 5.6, -0.6), 0.2], [Vector3(-2.4, 5.6, -0.6), Vector3(-2.9, 7.0, -0.2), 0.12],
			[Vector3(0.9, 6.4, 0), Vector3(2.6, 7.2, -0.5), 0.14], [Vector3(0.9, 6.4, 0), Vector3(0.2, 8.0, 0.6), 0.14], [Vector3(3.6, 4.7, 0.9), Vector3(4.6, 5.9, 0.8), 0.1], [Vector3(2.2, 4.2, 0.5), Vector3(2.8, 5.6, 1.4), 0.09]]:
		var from: Vector3 = part[0]
		var to: Vector3 = part[1]
		var limb := _add(root, _cone(part[2] * 0.72, part[2], from.distance_to(to) + 0.15, 7), bark, at + (from + to) / 2.0)
		limb.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	for i in 6:
		_add(root, _cone(0.05, 0.22, 1.2, 5), bark, at + _on_circle(TAU * i / 6.0, 0.7) + Vector3.UP * 0.1, Vector3(cos(TAU * i / 6.0) * 70, 0, -sin(TAU * i / 6.0) * 70))
	_collider(root, _tube_shape(0.65, 4.4), at + Vector3(0.2, 2.2, 0))
	var iron := _material(Color(0.12, 0.11, 0.15))
	for lamp: Array in [[Vector3(-2.4, 5.5, -0.6), 1.6, Color(1.0, 0.55, 0.2)], [Vector3(2.6, 7.1, -0.5), 2.2, Color(0.7, 0.45, 1.0)], [Vector3(4.5, 5.7, 0.8), 1.9, Color(0.35, 0.95, 0.7)]]:
		var foot: Vector3 = at + lamp[0] + Vector3.DOWN * lamp[1]
		_add(root, _cone(0.012, 0.012, lamp[1], 4), iron, at + lamp[0] + Vector3.DOWN * lamp[1] / 2.0)
		_add(root, _cone(0.05, 0.2, 0.14, 6), iron, foot)
		_add(root, _blob(), _material(lamp[2], 2.6), foot + Vector3.DOWN * 0.22, Vector3.ZERO, Vector3.ONE * 0.34)
		_glow_light(root, foot + Vector3.DOWN * 0.4, lamp[2], 3.2, 6.5)
	_swing = Node3D.new()
	_swing.position = at + Vector3(2.4, 4.25, 0.6)
	root.add_child(_swing)
	for side: float in [-1.0, 1.0]:
		_add(_swing, _cone(0.02, 0.02, 3.4, 4), _wood, Vector3(0.38 * side, -1.7, 0))
	_add(_swing, BoxMesh.new(), _wood, Vector3(0, -3.42, 0), Vector3.ZERO, Vector3(1.0, 0.07, 0.36))
	# A crow keeps watch
	var crow := at + Vector3(-2.9, 7.1, -0.2)
	var black := _material(Color(0.05, 0.05, 0.08))
	_add(root, _blob(), black, crow, Vector3(25, 0, 0), Vector3(0.3, 0.3, 0.55))
	_add(root, _blob(), black, crow + Vector3(0, 0.22, 0.2), Vector3.ZERO, Vector3.ONE * 0.26)
	_add(root, _cone(0.0, 0.05, 0.2, 5), _material(Color(0.9, 0.6, 0.15)), crow + Vector3(0, 0.2, 0.4), Vector3(90, 0, 0))
	for side: float in [-1.0, 1.0]:
		_add(root, _blob(), _material(Color(1.0, 0.95, 0.7), 1.2), crow + Vector3(0.08 * side, 0.27, 0.29), Vector3.ZERO, Vector3.ONE * 0.09)


func _odds_and_ends(root: Node3D) -> void:
	# The cat's bench
	_solid_box(root, Vector3(0.6, 0.12, 2.2), _wood, BENCH + Vector3.UP * 0.5)
	for z: float in [-0.8, 0.8]:
		_add(root, BoxMesh.new(), _dark_wood, BENCH + Vector3(0, 0.24, z), Vector3.ZERO, Vector3(0.5, 0.48, 0.14))
	_add(root, BoxMesh.new(), _wood, BENCH + Vector3(0.33, 0.95, 0), Vector3(0, 0, -10), Vector3(0.08, 0.6, 2.2))
	# A broom against the wall
	_add(root, _cone(0.03, 0.03, 1.7, 5), _wood, Vector3(-9.2, 1.0, -8.75), Vector3(14, 0, 6))
	_add(root, _cone(0.05, 0.22, 0.6, 7), _material(Color(0.6, 0.45, 0.2)), Vector3(-9.12, 0.28, -8.95), Vector3(14, 0, 6))
	# Old graves
	for grave: Array in [[Vector3(-19.6, 0, -9.7), 6.0], [Vector3(-18.2, 0, -9.5), -5.0], [Vector3(-16.8, 0, -9.8), 9.0]]:
		_solid_box(root, Vector3(0.75, 0.95, 0.2), _stone, grave[0] + Vector3.UP * 0.42, Vector3(4, 0, grave[1]))
		_add(root, _cone(0.37, 0.37, 0.2, 12), _stone, grave[0] + Vector3(-0.015 * grave[1], 0.9, 0.03), Vector3(94, 0, grave[1]))
	# Glowing toadstools along the fence and round the pond
	var caps: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for i in 42:
		var size := _rng.randf_range(0.7, 1.9)
		var where := Vector3(YARD.position.x + 0.5, 0, YARD.position.y + 0.8 + i * 0.6) if i < 24 else Vector3(YARD.position.x + 1.0 + (i - 24) * 1.02, 0, YARD.position.y + 0.55)
		where += Vector3(_rng.randf_range(-0.2, 0.3), 0, _rng.randf_range(-0.2, 0.3))
		if i >= 24 and where.x > WOODS_GATE.x - 0.3 and where.x < WOODS_GATE.y + 0.3:
			continue
		stems.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.12 * size))
		caps.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.28 * size))
	_scatter(root, _cone(0.03, 0.05, 0.26, 6), _material(Color(0.7, 0.65, 0.8)), stems)
	_scatter(root, _cone(0.02, 0.17, 0.14, 8), _material(Color(0.75, 0.35, 1.0), 1.3), caps)
	var vine := _material(Color(0.12, 0.3, 0.15))  # between the pumpkins
	for i in pumpkins.size() - 2:
		var way := pumpkins[i + 1] - pumpkins[i]
		_add(root, BoxMesh.new(), vine, (pumpkins[i] + pumpkins[i + 1]) / 2.0 + Vector3.UP * 0.02, Vector3(0, rad_to_deg(atan2(-way.z, way.x)), 0), Vector3(way.length(), 0.05, 0.07))
	var flies := Effects._particles(Color(0.8, 1.0, 0.4), 0.035)
	flies.amount = 60
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(YARD.size.x / 2.0, 1.3, YARD.size.y / 2.0)
	flies.position = Vector3(YARD.get_center().x, 1.7, YARD.get_center().y)
	flies.gravity = Vector3.ZERO
	flies.spread = 180.0
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.5
	root.add_child(flies)


func _shingles(around := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/shingles.gdshader")
	m.set_shader_parameter("around", around)
	return m


func _blocks(color: Color, gap: Color, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blocks.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", gap)
	m.set_shader_parameter("size", size)
	return m
