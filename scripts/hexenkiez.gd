@tool
class_name Hexenkiez
extends Arena
## A street in Berlin at night. A kebab shop you can walk through on one side, and on the other an elevated
## station, with a yellow train that never stops for you. The Wall closes the street at both ends.
## Mirrored along Z, so it is fair.

const SHOP := Vector3(-12.5, 0, 0)
const STATION := Vector3(12.9, 0, 0)
const PLATFORM := 3.4  # its height
const EDGE := Vector2(-18.8, 15.3)  # how far you can go to either side
const WALL := 21.2  # where the Wall stands
const WALL_TOP := 3.6
const NEON := Color(1.0, 0.22, 0.35)
const LAMP := Color(1.0, 0.7, 0.35)
const HEX := Color(0.4, 1.0, 0.45)
const GRILL := Color(1.0, 0.3, 0.08)
const TRAIN := Color(0.95, 0.68, 0.05)
const STEAM: Array[Color] = [Color(0.5, 0.42, 0.55, 0.0), Color(0.5, 0.42, 0.55, 0.16), Color(0.5, 0.42, 0.55, 0.0)]
const CLUB := Vector3(-7, 0, -62)
const TERRACE := 7.4  # high enough to see the queue over the Wall
# How the techno track goes, in bars. See tools/make_techno.py.
const BAR := 1.739
const SONG := 48
const BREAK := 24.0
const DROP := 32.0
const LAP := 230.0  # metres before the train comes round again

var _tiles: ShaderMaterial
var _concrete: ShaderMaterial
var _brick: ShaderMaterial
var _iron: StandardMaterial3D
var _white: StandardMaterial3D
var _red: StandardMaterial3D
var _bread: StandardMaterial3D
var _spits: Array[Node3D] = []
var _knives: Array[Node3D] = []
var _train: Node3D
var _beacon: StandardMaterial3D
var _club: ShaderMaterial
var _beams: Array[Node3D] = []
var _beam_light: ShaderMaterial


func _init() -> void:
	radius = 22.0
	tune = "techno"
	spawns = [Vector3(0, 0, 16), Vector3(0, 0, -16)]
	# In the kebab shop, in the middle of the street and up on the platform.
	stands = [SHOP + Vector3(1.0, 0, 0), Vector3.ZERO, STATION + Vector3.UP * PLATFORM]
	item_pairs = [Vector3(14.2, 0, 14), Vector3(-17.3, 0, 12)]
	prize = "kebab"
	prize_spot = Vector3(-17.7, 0, 0)  # by the back wall of the shop
	corners = [Vector3(-6.8, 0, 14.5), Vector3(6.8, 0, -14.5), Vector3(6.8, 0, 14.5), Vector3(-6.8, 0, -14.5)]
	hunter = "bouncer"
	hunter_doors = [Vector3(0, 0, 18.0), Vector3(0, 0, -18.0)]
	test_stands = []
	for i in 7:
		test_stands.append(_on_circle(TAU * (i + 0.5) / 7.0, 3.2))


## The block is a rectangle. High enough up you can stand on the Wall.
func confine(where: Vector3) -> Vector3:
	var end := WALL - 0.9 + clampf(where.y - WALL_TOP + 1.0, 0.0, 1.0) * 0.9
	return Vector3(clampf(where.x, EDGE.x, EDGE.y), where.y, clampf(where.z, -end, end))


func _build(root: Node3D) -> void:
	thrower = Color(0.85, 0.2, 0.55)  # the paint on the walls
	_wood = _material(Color(0.45, 0.32, 0.22))
	_dark_wood = _material(Color(0.25, 0.17, 0.14))
	_iron = _material(Color(0.13, 0.16, 0.17))
	_white = _material(Color(0.78, 0.76, 0.72))
	_red = _material(Color(0.62, 0.08, 0.09))
	_bread = _material(Color(0.72, 0.5, 0.27))
	_tiles = _blocks(Color(0.68, 0.7, 0.68), Color(0.3, 0.32, 0.33), Vector2(0.5, 0.25))
	_brick = _blocks(Color(0.42, 0.2, 0.15), Color(0.16, 0.12, 0.12), Vector2(0.6, 0.22))
	_concrete = ShaderMaterial.new()
	_concrete.shader = preload("res://shaders/graffiti.gdshader")
	_skyline(root)
	_houses(root)
	_street(root)
	_shop(root)
	_station(root)
	_viaduct(root)
	_bear(root, Vector3(5.2, 0, 0))
	for side: float in [1.0, -1.0]:
		_the_wall(root, side)
		_trabant(root, Vector3(4.3, 0, 8.8 * side), 14.0 * side, Color(0.42, 0.6, 0.6) if side > 0.0 else Color(0.66, 0.6, 0.42))
		_poster_column(root, Vector3(-4.9, 0, 10.6 * side))
		_solid_box(root, Vector3(2.4, 1.25, 0.35), _concrete, Vector3(-3.4, 0.6, 5.6 * side), Vector3(0, 24.0 * side, 3.0))
		_beer_table(root, Vector3(-6.9, 0, 6.6 * side))
		_traffic_light(root, Vector3(7.6, 0, 4.4 * side), side)
		_bin(root, Vector3(8.6, 0, 12.4 * side))
		_solid_box(root, Vector3(0.9, 0.9, 0.9), _wood, Vector3(8.4, 0.45, 7.2 * side), Vector3(0, 15.0 * side, 0))
		_street_lamp(root, Vector3(-7.4, 0, 14.6 * side))
		_street_lamp(root, Vector3(9.0, 0, 16.4 * side))
		_linden(root, Vector3(6.6, 0, 18.4 * side))
		_linden(root, Vector3(-10.4, 0, 16.8 * side))


func _process(delta: float) -> void:
	for spit in _spits:
		spit.rotate_y(delta * 0.9)
	var time := Time.get_ticks_msec() / 1000.0
	for i in _knives.size():  # they carve by themselves
		_knives[i].position.y = 1.75 + sin(time * 2.2 + i * 2.0) * 0.38
	if _train:
		_train.position.z = fmod(time * 17.0, LAP) - LAP / 2.0
	if _beacon:
		_beacon.emission_energy_multiplier = 4.0 if fmod(time, 1.6) < 0.8 else 0.3
	if _club:
		var game := get_parent() as Game
		_party(game.sounds.heard("techno") if game and game.sounds else time, time)


## The lights in the club go with the music: on the beat, nearly out in the breakdown, everything at the drop.
## Never more than one flash to a beat, because faster than three a second can make people ill.
func _party(song: float, time: float) -> void:
	var bar := fposmod(song / BAR, SONG)
	var beat := bar * 4.0
	var kick := exp(-fmod(beat, 1.0) * 3.2)
	var light := 0.12 + 0.55 * kick
	var many := 0.45
	if bar >= DROP:
		light = 0.2 + 1.5 * kick
		many = 0.8
	elif bar >= DROP - 0.25:
		light = 0.0
	elif bar >= BREAK:
		var near := (bar - BREAK) / (DROP - BREAK)
		light = 0.05 + 0.3 * near * near
		many = 0.15 + 0.4 * near
	_club.set_shader_parameter("light", light)
	_club.set_shader_parameter("many", many)
	_club.set_shader_parameter("beat", floorf(beat))
	_club.set_shader_parameter("heat", 1.0 if bar >= DROP else 0.0)
	_beam_light.set_shader_parameter("strength", (0.16 + 0.2 * kick) if bar >= DROP else 0.0)
	for i in _beams.size():
		_beams[i].visible = bar >= DROP
		_beams[i].rotation = Vector3(-0.25 + 0.2 * sin(time * 0.5 + i * 1.3), 0, (i - 1.5) * 0.3 + 0.22 * sin(time * 0.7 + i * 2.1))


func _blocks(color: Color, gap: Color, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blocks.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", gap)
	m.set_shader_parameter("size", size)
	return m


## Something far off, which the fog leaves alone.
func _far(color: Color, glow := 0.12) -> StandardMaterial3D:
	var m := _material(color, glow)
	m.disable_fog = true
	return m


# --- Far away ---

func _skyline(root: Node3D) -> void:
	var box := BoxMesh.new()
	# The television tower
	var tower := Node3D.new()
	tower.position = Vector3(23, 0, -84)
	root.add_child(tower)
	var pale := _far(Color(0.36, 0.36, 0.46))
	_add(tower, _cone(1.1, 3.2, 46.0, 12), pale, Vector3(0, 23, 0))
	var ball := SphereMesh.new()
	_add(tower, ball, _far(Color(0.5, 0.52, 0.62), 0.25), Vector3(0, 48, 0), Vector3.ZERO, Vector3.ONE * 11.0)
	_add(tower, _cone(5.62, 5.62, 0.9, 24), _far(Color(1.0, 0.75, 0.4), 1.4), Vector3(0, 48.2, 0))
	for i in 6:
		_add(tower, _cone(0.55 - i * 0.07, 0.62 - i * 0.07, 3.4, 8), _far(Color(0.75, 0.12, 0.12) if i % 2 == 0 else Color(0.7, 0.7, 0.72), 0.3), Vector3(0, 55 + i * 3.4, 0))
	_beacon = _far(Color(1.0, 0.1, 0.1), 4.0)
	_add(tower, _blob(), _beacon, Vector3(0, 75.4, 0), Vector3.ZERO, Vector3.ONE * 1.3)
	_nightclub(root)
	# The gate at the other end of the street
	var gate := Node3D.new()
	gate.position = Vector3(-2, 0, 50)
	gate.rotation_degrees.y = 180.0
	root.add_child(gate)
	var sand := _far(Color(0.68, 0.45, 0.24), 0.3)
	var shade := _far(Color(0.36, 0.22, 0.16), 0.15)
	for i in 6:
		_add(gate, box, shade, Vector3(-10 + i * 4.0, 5, -2), Vector3.ZERO, Vector3(0.9, 10, 4))
		_add(gate, _cone(0.62, 0.72, 10.0, 10), sand, Vector3(-10 + i * 4.0, 5, 0.6))
	_add(gate, box, sand, Vector3(0, 11, -1), Vector3.ZERO, Vector3(23, 2.0, 5))
	_add(gate, box, shade, Vector3(0, 12.2, -1), Vector3.ZERO, Vector3(24, 0.5, 5.6))
	_add(gate, box, sand, Vector3(0, 13.6, -1), Vector3.ZERO, Vector3(12, 2.4, 4.4))
	var bronze := _far(Color(0.25, 0.55, 0.42), 0.3)
	for i in 4:  # four horses, and somebody on a broom where the chariot used to be
		var x := -2.7 + i * 1.8
		_add(gate, _blob(), bronze, Vector3(x, 16.4, 0.4), Vector3.ZERO, Vector3(0.9, 1.1, 2.4))
		_add(gate, _cone(0.22, 0.4, 1.6), bronze, Vector3(x, 17.3, 1.5), Vector3(30, 0, 0))
		for z: float in [-0.5, 1.2]:
			_add(gate, _cone(0.14, 0.14, 1.4, 5), bronze, Vector3(x, 15.4, z))
	_witch(gate, Vector3(0, 19.2, -1.6), bronze)
	# And the victory column beyond it, with a golden witch
	var column := Node3D.new()
	column.position = Vector3(15, 0, 78)
	column.rotation_degrees.y = 180.0
	root.add_child(column)
	_add(column, box, shade, Vector3(0, 3, 0), Vector3.ZERO, Vector3(9, 6, 9))
	for i in 4:
		_add(column, _cone(1.45 - i * 0.12, 1.6 - i * 0.12, 6.0, 12), sand, Vector3(0, 9 + i * 6.0, 0))
		_add(column, _cone(1.8 - i * 0.12, 1.8 - i * 0.12, 0.5, 12), _far(Color(0.9, 0.62, 0.15), 0.5), Vector3(0, 12 + i * 6.0, 0))
	_witch(column, Vector3(0, 32.2, 0), _far(Color(1.0, 0.72, 0.18), 0.8))


## An old power station where the music comes from. You are not on the list.
func _nightclub(root: Node3D) -> void:
	var club := Node3D.new()
	club.position = CLUB
	root.add_child(club)
	var box := BoxMesh.new()
	_club = ShaderMaterial.new()
	_club.shader = preload("res://shaders/club.gdshader")
	_club.set_shader_parameter("middle", CLUB)
	_club.set_shader_parameter("ground", TERRACE)
	var slab := _far(Color(0.2, 0.18, 0.23), 0.25)
	var dark := _far(Color(0.05, 0.045, 0.06), 0.1)
	_add(club, box, _club, Vector3(0, TERRACE + 12, -8), Vector3.ZERO, Vector3(27, 24, 16))
	_add(club, box, slab, Vector3(0, TERRACE + 24.4, -8), Vector3.ZERO, Vector3(28, 0.9, 17))
	_add(club, box, _club, Vector3(-17, TERRACE + 6.5, -9), Vector3.ZERO, Vector3(9, 13, 13))
	_add(club, box, slab, Vector3(-17, TERRACE + 13.2, -9), Vector3.ZERO, Vector3(9.6, 0.6, 13.6))
	_add(club, _cone(1.1, 1.7, 40, 12), slab, Vector3(-17, 20 + TERRACE, -14))  # the chimney
	_add(club, _cone(1.35, 1.35, 1.0, 12), _far(Color(0.6, 0.1, 0.1), 0.4), Vector3(-17, 38.5 + TERRACE, -14))
	_add(club, box, dark, Vector3(-3, TERRACE / 2.0, -4), Vector3.ZERO, Vector3(42, TERRACE, 20))
	for i in 6:  # steps up to the door
		_add(club, box, slab, Vector3(5, TERRACE - 0.6 - i * 1.1, 6.6 + i), Vector3.ZERO, Vector3(8, 1.1, 1.2))
	# The door, and the light that shows who is waiting
	_add(club, box, dark, Vector3(5, TERRACE + 2.9, 0.1), Vector3.ZERO, Vector3(5.2, 5.8, 0.5))
	_add(club, box, _far(Color(0.75, 0.05, 0.08), 1.6), Vector3(5, TERRACE + 2.4, 0.3), Vector3.ZERO, Vector3(3.6, 4.8, 0.3))
	var who := _far(Color(0.02, 0.02, 0.03), 0.0)
	var hats: Array[Material] = []
	for color: Color in [Color(0.3, 0.12, 0.42), Color(0.1, 0.3, 0.24), Color(0.36, 0.12, 0.12), Color(0.02, 0.02, 0.03), Color(0.02, 0.02, 0.03)]:
		hats.append(_far(color, 0.6))
	for i in 11:
		var tall := _rng.randf_range(1.3, 1.9)
		_guest(club, Vector3(0.4 - i * 1.8 + _rng.randf_range(-0.25, 0.25), TERRACE, 3.4 + _rng.randf_range(-0.4, 0.4)), tall, who, hats[i % hats.size()], _rng.randf_range(-9, 9))
	# He has never once smiled
	double = Node3D.new()
	double.position = Vector3(5, TERRACE, 2.6)
	club.add_child(double)
	_add(double, box, who, Vector3(0, 1.9, 0), Vector3.ZERO, Vector3(2.5, 2.4, 1.0))
	_add(double, box, who, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3(1.6, 1.0, 0.9))
	_add(double, _blob(), who, Vector3(0, 3.5, 0), Vector3.ZERO, Vector3.ONE * 1.15)
	_add(double, _cone(0.95, 0.95, 0.12, 12), who, Vector3(0, 3.85, 0))
	_add(double, _cone(0.05, 0.55, 1.2, 8), who, Vector3(0, 4.4, 0))
	_beam_light = ShaderMaterial.new()
	_beam_light.shader = preload("res://shaders/searchlight.gdshader")
	for i in 4:
		var pivot := Node3D.new()
		pivot.position = Vector3(-10.5 + i * 7.0, TERRACE + 24, -6)
		club.add_child(pivot)
		_add(pivot, _cone(3.0, 0.3, 60, 16), _beam_light, Vector3(0, 30, 0))
		_beams.append(pivot)


func _guest(root: Node3D, where: Vector3, tall: float, body: Material, hat: Material, lean: float) -> void:
	_add(root, _cone(0.42, 0.5, tall, 7), body, where + Vector3.UP * tall / 2.0)
	_add(root, _blob(), body, where + Vector3.UP * (tall + 0.3), Vector3.ZERO, Vector3.ONE * 0.75)
	_add(root, _cone(0.78, 0.78, 0.16, 8), hat, where + Vector3.UP * (tall + 0.62), Vector3(0, 0, lean))
	_add(root, _cone(0.05, 0.4, 0.85, 6), hat, where + Vector3(-lean * 0.008, tall + 1.05, 0), Vector3(0, 0, lean))


func _witch(root: Node3D, where: Vector3, metal: Material) -> void:
	var her := Node3D.new()
	her.position = where
	her.scale = Vector3.ONE * 1.5
	root.add_child(her)
	_add(her, _cone(0.35, 0.85, 2.0, 8), metal, Vector3(0, 0.2, 0))
	_add(her, _blob(), metal, Vector3(0, 1.5, 0), Vector3.ZERO, Vector3.ONE * 0.7)
	_add(her, _cone(0.75, 0.75, 0.1, 10), metal, Vector3(0, 1.8, 0))
	_add(her, _cone(0.0, 0.42, 1.2, 8), metal, Vector3(0, 2.4, 0))
	_add(her, _cone(0.08, 0.08, 4.4, 6), metal, Vector3(0, 0.2, 0.7), Vector3(0, 0, 74))
	_add(her, _cone(0.1, 0.45, 1.2, 7), metal, Vector3(-2.4, -0.5, 0.7), Vector3(0, 0, -106))


## Old houses along both sides, all the way to the horizon.
func _houses(root: Node3D) -> void:
	var paints: Array[Color] = [Color(0.5, 0.42, 0.3), Color(0.44, 0.3, 0.28), Color(0.34, 0.4, 0.38), Color(0.5, 0.46, 0.42), Color(0.4, 0.32, 0.42)]
	for row: Array in [[-19.6, -1.0], [21.8, 1.0]]:
		for i in 11:
			var long := 12.6
			var tall := 15.5 + 3.1 * _rng.randi_range(-1, 1)
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://shaders/facade.gdshader")
			paint.set_shader_parameter("color", paints[(i * 2 + (0 if row[1] < 0.0 else 3)) % 5])
			paint.set_shader_parameter("seed", float(i) + row[1] * 0.5)
			var z := (i - 5) * long
			_add(root, BoxMesh.new(), paint, Vector3(row[0] + row[1] * 4.0, tall / 2.0, z), Vector3.ZERO, Vector3(8, tall, long - 0.04))
			_add(root, BoxMesh.new(), _dark_wood, Vector3(row[0] + row[1] * 3.8, tall + 0.2, z), Vector3.ZERO, Vector3(8.4, 0.5, long))
			_add(root, PrismMesh.new(), _material(Color(0.3, 0.13, 0.11)), Vector3(row[0] + row[1] * 4.0, tall + 1.7, z), Vector3(0, 90, 0), Vector3(long, 2.6, 7.6))
			for k in 2:  # balconies
				var y := 3.1 * _rng.randi_range(2, 4) + 0.35
				var at := Vector3(row[0] - row[1] * 0.45, y, z + (k * 2 - 1) * 2.1 * _rng.randi_range(1, 2))
				_add(root, BoxMesh.new(), _iron, at, Vector3.ZERO, Vector3(0.9, 0.12, 1.9))
				_add(root, BoxMesh.new(), _iron, at + Vector3(-row[1] * 0.42, 0.45, 0), Vector3.ZERO, Vector3(0.05, 0.8, 1.9))


# --- The street ---

func _street(root: Node3D) -> void:
	var stones := ShaderMaterial.new()
	stones.shader = preload("res://shaders/street.gdshader")
	_solid_box(root, Vector3(180, 1, 200), stones, Vector3(0, -0.5, 0))
	for x: float in [-0.72, 0.72]:  # tram rails
		_add(root, BoxMesh.new(), _material(Color(0.4, 0.42, 0.46)), Vector3(x, 0.0, 0), Vector3.ZERO, Vector3(0.09, 0.03, 160))
	# Someone sprayed a magic circle on the crossing
	var pink := _material(Color(1.0, 0.25, 0.6), 1.5)
	var green := _material(HEX, 1.3)
	for size: float in [3.9, 3.6]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.08
		ring.rings = 64
		_add(root, ring, pink if size > 3.7 else green, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	for i in 7:
		var from := _on_circle(TAU * i / 7.0 + PI / 2.0, 3.5)
		var to := _on_circle(TAU * (i + 3) / 7.0 + PI / 2.0, 3.5)
		_stroke(root, green, from, to, 0.07)
	_glow_light(root, Vector3(0, 1.4, 0), Color(0.9, 0.5, 0.7), 1.6, 7.0)
	for side: float in [1.0, -1.0]:  # steam from below
		var steam := SpellLooks._spray(SpellLooks._ball(), STEAM, 14, 2.6, 0.42, 0.5, 0.9, Vector3.ZERO, true)
		SpellLooks._circle(steam, 0.25, 12.0)
		steam.preprocess = 2.6
		steam.position = Vector3(2.4, 0.1, 12.6 * side)
		root.add_child(steam)
		_add(root, _cone(0.42, 0.42, 0.03, 14), _iron, Vector3(2.4, 0.01, 12.6 * side))


func _stroke(root: Node3D, material: Material, from: Vector3, to: Vector3, wide: float) -> void:
	_add(root, BoxMesh.new(), material, (from + to) / 2.0 + Vector3.UP * 0.01, Vector3(0, rad_to_deg(atan2(to.x - from.x, to.z - from.z)), 0), Vector3(wide, 0.03, from.distance_to(to)))


## Slabs side by side with a pipe along the top.
func _the_wall(root: Node3D, side: float) -> void:
	var from := -19.6
	var slabs := 29
	for i in slabs:
		_add(root, BoxMesh.new(), _concrete, Vector3(from + 0.62 + i * 1.23, 1.65, WALL * side), Vector3.ZERO, Vector3(1.2, 3.3, 0.28))
	_add(root, BoxMesh.new(), _material(Color(0.1, 0.1, 0.12)), Vector3(-1.8, 1.6, (WALL + 0.02) * side), Vector3.ZERO, Vector3(35.6, 3.2, 0.2))
	_add(root, _cone(0.3, 0.3, 35.8, 10), _material(Color(0.42, 0.42, 0.45)), Vector3(-1.8, WALL_TOP - 0.3, WALL * side), Vector3(0, 0, 90))
	var shape := BoxShape3D.new()
	shape.size = Vector3(35.8, WALL_TOP, 0.55)
	_collider(root, shape, Vector3(-1.8, WALL_TOP / 2.0, WALL * side))


## The people's car, with a broom on the roof rack.
func _trabant(root: Node3D, where: Vector3, turn: float, color: Color) -> void:
	var car := Node3D.new()
	car.position = where
	car.rotation_degrees.y = turn
	root.add_child(car)
	var box := BoxMesh.new()
	var paint := _material(color)
	var chrome := _material(Color(0.5, 0.52, 0.55))
	var glass := _material(Color(0.05, 0.07, 0.1))
	_solid_box(car, Vector3(1.6, 0.62, 3.5), paint, Vector3(0, 0.66, 0))
	_solid_box(car, Vector3(1.36, 0.5, 1.7), paint, Vector3(0, 1.2, -0.15))
	var under := BoxShape3D.new()
	under.size = Vector3(1.6, 0.5, 3.5)
	_collider(car, under, Vector3(0, 0.25, 0))
	_add(car, box, glass, Vector3(0, 1.2, -0.15), Vector3.ZERO, Vector3(1.4, 0.34, 1.4))
	_add(car, box, glass, Vector3(0, 1.2, -0.15), Vector3.ZERO, Vector3(1.2, 0.34, 1.74))
	_add(car, box, _white, Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(1.64, 0.1, 3.3))
	for z: float in [-1.78, 1.78]:
		_add(car, box, chrome, Vector3(0, 0.42, z), Vector3.ZERO, Vector3(1.65, 0.14, 0.12))
		for x: float in [-0.58, 0.58]:
			_add(car, _cone(0.15, 0.15, 0.06, 10), _material(Color(1.0, 0.9, 0.6), 2.0) if z > 0.0 else _material(Color(0.8, 0.05, 0.03), 1.4), Vector3(x, 0.74, z * 0.99), Vector3(90, 0, 0))
	for x: float in [-0.74, 0.74]:
		for z: float in [-1.1, 1.1]:
			_add(car, _cone(0.33, 0.33, 0.2, 12), _material(Color(0.05, 0.05, 0.06)), Vector3(x, 0.33, z), Vector3(0, 0, 90))
			_add(car, _cone(0.17, 0.17, 0.22, 10), chrome, Vector3(x, 0.33, z), Vector3(0, 0, 90))
	_add(car, _cone(0.035, 0.035, 2.2, 6), _wood, Vector3(0.2, 1.55, -0.1), Vector3(90, 0, 0))
	_add(car, _cone(0.06, 0.2, 0.6, 7), _material(Color(0.7, 0.52, 0.25)), Vector3(0.2, 1.55, -1.4), Vector3(90, 0, 0))


## The round kind, plastered with posters. What is on them is anybody's guess.
func _poster_column(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.75, 0.75, 2.8, 16), _white, where + Vector3.UP * 1.4)
	_add(root, _cone(0.82, 0.82, 0.3, 16), _iron, where + Vector3.UP * 0.15)
	_add(root, _cone(0.9, 0.9, 0.22, 16), _iron, where + Vector3.UP * 2.9)
	_add(root, _cone(0.1, 0.85, 0.5, 16), _material(Color(0.2, 0.36, 0.3)), where + Vector3.UP * 3.25)
	_collider(root, _tube_shape(0.8, 3.1), where + Vector3.UP * 1.55)
	for i in 9:
		var angle := TAU * i / 9.0
		var out := _on_circle(angle, 0.73)
		var y := 0.95 + 0.85 * (i % 2) + _rng.randf_range(-0.08, 0.08)
		var turn := Vector3(0, rad_to_deg(angle), _rng.randf_range(-4, 4))
		_add(root, BoxMesh.new(), _material(Color.from_hsv(_rng.randf(), 0.65, 0.6)), where + out + Vector3.UP * y, turn, Vector3(0.6, 0.85, 0.06))
		var ink := _material(Color.from_hsv(_rng.randf(), 0.25, 0.95))
		match i % 3:
			0: _add(root, _cone(0.0, 0.17, 0.4, 3), ink, where + out * 1.05 + Vector3.UP * y, turn, Vector3(1, 1, 0.2))
			1: _add(root, _blob(), ink, where + out * 1.04 + Vector3.UP * (y + 0.08), turn, Vector3(0.34, 0.34, 0.08))
			2: _add(root, BoxMesh.new(), ink, where + out * 1.05 + Vector3.UP * y, turn + Vector3(0, 0, 45), Vector3(0.28, 0.28, 0.05))


func _beer_table(root: Node3D, where: Vector3) -> void:
	_solid_box(root, Vector3(0.7, 0.08, 2.3), _wood, where + Vector3.UP * 0.76)
	var under := BoxShape3D.new()
	under.size = Vector3(0.6, 0.75, 2.1)
	_collider(root, under, where + Vector3.UP * 0.37)
	var green := _material(Color(0.12, 0.3, 0.2))
	for x: float in [-0.72, 0.72]:
		_solid_box(root, Vector3(0.28, 0.45, 2.3), _wood, where + Vector3(x, 0.23, 0))
	for z: float in [-0.85, 0.85]:
		_add(root, BoxMesh.new(), green, where + Vector3(0, 0.38, z), Vector3.ZERO, Vector3(0.62, 0.72, 0.08))
	for i in 3:  # somebody left in a hurry
		var at := where + Vector3(_rng.randf_range(-0.2, 0.2), 0.8, -0.7 + i * 0.7)
		_add(root, _cone(0.05, 0.06, 0.26, 7), _material(Color(0.2, 0.7, 0.35), 0.9), at + Vector3.UP * 0.13)
		_add(root, _cone(0.03, 0.04, 0.1, 7), _material(Color(0.2, 0.7, 0.35), 0.9), at + Vector3.UP * 0.31)


## The little man on the light wears a pointed hat here.
func _traffic_light(root: Node3D, where: Vector3, side: float) -> void:
	_add(root, _cone(0.06, 0.08, 2.9, 8), _iron, where + Vector3.UP * 1.45)
	_collider(root, _tube_shape(0.12, 2.9), where + Vector3.UP * 1.45)
	var head := Node3D.new()
	head.position = where + Vector3(-0.05, 2.75, 0)
	head.rotation_degrees.y = -90.0 + 50.0 * side
	root.add_child(head)
	_add(head, BoxMesh.new(), _iron, Vector3.ZERO, Vector3.ZERO, Vector3(0.5, 1.05, 0.28))
	var go := _material(Color(0.15, 1.0, 0.45), 2.6)
	var stop := _material(Color(0.3, 0.03, 0.03), 0.4)
	for man: Array in [[-0.26, go], [0.26, stop]]:
		var y: float = man[0]
		_add(head, _blob(), man[1], Vector3(0, y + 0.07, 0.15), Vector3.ZERO, Vector3(0.11, 0.11, 0.04))
		_add(head, _cone(0.0, 0.08, 0.13, 6), man[1], Vector3(0, y + 0.17, 0.15), Vector3.ZERO, Vector3(1, 1, 0.3))
		_add(head, BoxMesh.new(), man[1], Vector3(0, y - 0.03, 0.15), Vector3.ZERO, Vector3(0.11, 0.13, 0.03))
		for x: float in [-1.0, 1.0]:
			_add(head, BoxMesh.new(), man[1], Vector3(0.05 * x, y - 0.14, 0.15), Vector3(0, 0, 20 * x), Vector3(0.04, 0.14, 0.03))
			_add(head, BoxMesh.new(), man[1], Vector3(0.09 * x, y - 0.01, 0.15), Vector3(0, 0, 50 * x), Vector3(0.03, 0.13, 0.03))


func _bin(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.34, 0.28, 0.9, 10), _material(Color(0.8, 0.32, 0.05)), where + Vector3.UP * 0.5)
	_add(root, _cone(0.36, 0.36, 0.1, 10), _iron, where + Vector3.UP * 0.98)
	_collider(root, _tube_shape(0.36, 1.05), where + Vector3.UP * 0.52)


func _street_lamp(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.05, 0.1, 3.6, 8), _iron, where + Vector3.UP * 1.8)
	_add(root, _cone(0.24, 0.16, 0.5, 6), _material(LAMP, 2.6), where + Vector3.UP * 3.85)
	_add(root, _cone(0.05, 0.34, 0.24, 6), _iron, where + Vector3.UP * 4.2)
	_collider(root, _tube_shape(0.12, 3.6), where + Vector3.UP * 1.8)
	_glow_light(root, where + Vector3.UP * 3.6, LAMP, 3.2, 10.0)


func _linden(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.16, 0.26, 3.4, 7), _dark_wood, where + Vector3.UP * 1.7)
	_collider(root, _tube_shape(0.3, 3.4), where + Vector3.UP * 1.7)
	var leaves := _material(Color(0.13, 0.22, 0.13))
	for i in 6:
		var at := _on_circle(TAU * i / 5.0, 0.0 if i == 5 else 0.95) + Vector3.UP * (5.2 if i == 5 else _rng.randf_range(3.9, 4.6))
		_add(root, _blob(), leaves, where + at, Vector3(0, _rng.randf_range(0, 90), 0), Vector3(2.1, 1.5, 2.1) * _rng.randf_range(0.8, 1.1))


## Every other corner in this town has a painted bear. This one can do magic.
func _bear(root: Node3D, where: Vector3) -> void:
	var bear := Node3D.new()
	bear.position = where
	bear.rotation_degrees.y = -90.0  # greets the street
	root.add_child(bear)
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/graffiti.gdshader")
	skin.set_shader_parameter("color", Color(0.35, 0.5, 0.7))
	_add(bear, _cone(0.95, 1.05, 0.3, 12), _iron, Vector3(0, 0.15, 0))
	for x: float in [-1.0, 1.0]:
		_add(bear, _cone(0.27, 0.32, 0.9, 9), skin, Vector3(0.33 * x, 0.75, 0))
		_add(bear, _blob(), skin, Vector3(0.33 * x, 0.38, 0.16), Vector3.ZERO, Vector3(0.6, 0.3, 0.8))
		_add(bear, _cone(0.16, 0.22, 1.1, 8), skin, Vector3(0.78 * x, 2.55, 0.05), Vector3(0, 0, -28 * x))
		_add(bear, _blob(), skin, Vector3(1.05 * x, 3.05, 0.05), Vector3.ZERO, Vector3.ONE * 0.42)
		_add(bear, _blob(), skin, Vector3(0.32 * x, 3.2, -0.05), Vector3.ZERO, Vector3(0.3, 0.3, 0.16))
		_add(bear, _blob(), _material(Color(0.05, 0.05, 0.06)), Vector3(0.17 * x, 2.98, 0.42), Vector3.ZERO, Vector3.ONE * 0.11)
	_add(bear, _blob(), skin, Vector3(0, 1.75, 0), Vector3.ZERO, Vector3(1.35, 1.7, 1.15))
	_add(bear, _blob(), skin, Vector3(0, 2.85, 0.05), Vector3.ZERO, Vector3(0.95, 0.9, 0.9))
	_add(bear, _blob(), skin, Vector3(0, 2.72, 0.48), Vector3.ZERO, Vector3(0.42, 0.34, 0.4))
	_add(bear, _blob(), _material(Color(0.05, 0.05, 0.06)), Vector3(0, 2.8, 0.67), Vector3.ZERO, Vector3(0.17, 0.12, 0.1))
	var felt := _material(Color(0.2, 0.08, 0.26))
	_add(bear, _cone(0.62, 0.62, 0.07, 14), felt, Vector3(0, 3.27, 0), Vector3(-6, 0, 0))
	_add(bear, _cone(0.0, 0.36, 0.95, 10), felt, Vector3(0, 3.72, -0.06), Vector3(-9, 0, 6))
	_add(bear, _blob(), _material(HEX, 2.4), Vector3(1.12, 3.42, 0.05), Vector3.ZERO, Vector3.ONE * 0.36)
	_glow_light(bear, Vector3(1.1, 3.4, 0.6), HEX, 1.6, 5.0)
	_collider(bear, _tube_shape(0.95, 0.3), Vector3(0, 0.15, 0))
	_collider(bear, _tube_shape(0.62, 3.3), Vector3(0, 1.65, 0))


# --- The kebab shop: a door at each end and one onto the street ---

func _shop(root: Node3D) -> void:
	var shop := Node3D.new()
	shop.position = SHOP
	root.add_child(shop)
	var box := BoxMesh.new()
	var half := Vector2(4.0, 4.5)
	var tall := 3.2
	for side: float in [1.0, -1.0]:
		# The ends, with a door each
		_solid_box(shop, Vector3(3.0, tall, 0.2), _tiles, Vector3(-2.5, tall / 2.0, half.y * side))
		_solid_box(shop, Vector3(3.0, tall, 0.2), _tiles, Vector3(2.5, tall / 2.0, half.y * side))
		_solid_box(shop, Vector3(2.0, 0.8, 0.2), _tiles, Vector3(0, 2.8, half.y * side))
		# The front: door in the middle and a wide open window on each side to be served through
		_solid_box(shop, Vector3(0.2, tall, 0.4), _red, Vector3(half.x, tall / 2.0, 1.2 * side))
		_solid_box(shop, Vector3(0.2, 0.8, 2.5), _tiles, Vector3(half.x, 0.4, 2.65 * side))
		_solid_box(shop, Vector3(0.2, 0.7, 2.5), _red, Vector3(half.x, 2.85, 2.65 * side))
		_solid_box(shop, Vector3(0.2, tall, 0.6), _red, Vector3(half.x, tall / 2.0, 4.2 * side))
		_solid_box(shop, Vector3(0.55, 0.08, 2.5), _material(Color(0.5, 0.52, 0.54)), Vector3(half.x + 0.1, 0.84, 2.65 * side))
		# Standing tables, with something half eaten on them
		var table := Vector3(2.0, 0, 2.9 * side)
		_add(shop, _cone(0.5, 0.5, 0.07, 14), _white, table + Vector3.UP * 1.05)
		_add(shop, _cone(0.05, 0.05, 1.05, 6), _iron, table + Vector3.UP * 0.52)
		_add(shop, _cone(0.1, 0.35, 0.08, 10), _iron, table + Vector3.UP * 0.04)
		_collider(shop, _tube_shape(0.45, 1.08), table + Vector3.UP * 0.54)
		var plate := Node3D.new()
		plate.position = table + Vector3(0, 1.22, 0)
		plate.rotation_degrees = Vector3(0, 70 * side, 80)
		shop.add_child(plate)
		Items.build(plate, "kebab", 2 if side > 0.0 else 4)
		_spit(shop, Vector3(-3.05, 0, 1.35 * side))
	_solid_box(shop, Vector3(0.2, 0.7, 2.0), _red, Vector3(half.x, 2.85, 0))
	_solid_box(shop, Vector3(0.2, tall, 9.2), _tiles, Vector3(-half.x, tall / 2.0, 0))
	_solid_box(shop, Vector3(8.3, 0.2, 9.4), _iron, Vector3(0, tall + 0.1, 0))
	_add(shop, box, _blocks(Color(0.5, 0.48, 0.44), Color(0.16, 0.15, 0.15), Vector2(0.5, 0.5)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(8.2, 0.03, 9.2))
	# A striped awning you can also stand on
	for i in 12:
		_add(shop, box, _red if i % 2 else _white, Vector3(half.x + 0.95, 2.98, -4.35 + i * 0.79), Vector3(0, 0, -9), Vector3(1.9, 0.07, 0.79))
		_add(shop, box, _red if i % 2 else _white, Vector3(half.x + 1.88, 2.7, -4.35 + i * 0.79), Vector3.ZERO, Vector3(0.05, 0.3, 0.79))
	var cloth := BoxShape3D.new()
	cloth.size = Vector3(1.9, 0.07, 9.5)
	_collider(shop, cloth, Vector3(half.x + 0.95, 2.98, 0), Vector3(0, 0, -9))
	_sign(shop, Vector3(half.x + 0.05, 3.3, 0))
	# The counter: glass, and behind it salad, onions, cabbage and things with eyes
	_solid_box(shop, Vector3(0.8, 0.85, 4.6), _white, Vector3(-1.5, 0.42, 0))
	_add(shop, box, _red, Vector3(-1.08, 0.45, 0), Vector3.ZERO, Vector3(0.04, 0.3, 4.6))
	var glass := _material(Color(0.6, 0.85, 0.9, 0.16))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add(shop, box, glass, Vector3(-1.5, 1.05, 0), Vector3.ZERO, Vector3(0.8, 0.4, 4.6))
	var case_ := BoxShape3D.new()
	case_.size = Vector3(0.8, 0.45, 4.6)
	_collider(shop, case_, Vector3(-1.5, 1.05, 0))
	var bowls: Array[Color] = [Color(0.3, 0.6, 0.15), Color(0.75, 0.12, 0.08), Color(0.45, 0.12, 0.4), Color(0.85, 0.8, 0.65), Color(0.85, 0.45, 0.08), Color(0.35, 0.9, 0.4)]
	for i in 6:
		var z := -1.9 + i * 0.76
		_add(shop, box, _iron, Vector3(-1.5, 0.89, z), Vector3.ZERO, Vector3(0.66, 0.1, 0.66))
		for k in 7:
			_add(shop, _blob(), _material(bowls[i], 0.35 if i < 5 else 1.2), Vector3(-1.5 + _rng.randf_range(-0.22, 0.22), 0.96 + _rng.randf_range(0.0, 0.08), z + _rng.randf_range(-0.22, 0.22)), Vector3.ZERO, Vector3.ONE * _rng.randf_range(0.14, 0.24))
	for x: float in [-0.13, 0.13]:  # the thing with eyes
		_add(shop, _blob(), _white, Vector3(-1.42, 1.12, 1.9 + x), Vector3.ZERO, Vector3.ONE * 0.13)
		_add(shop, _blob(), _material(Color(0.02, 0.02, 0.02)), Vector3(-1.365, 1.13, 1.9 + x), Vector3.ZERO, Vector3.ONE * 0.06)
	# Lit boards over the counter that show what there is
	for i in 3:
		var at := Vector3(-3.8, 2.6, (i - 1) * 2.6)
		_add(shop, box, _iron, at, Vector3.ZERO, Vector3(0.1, 0.9, 2.3))
		_add(shop, box, _material([Color(0.95, 0.75, 0.3), Color(0.9, 0.9, 0.8), Color(0.95, 0.75, 0.3)][i], 0.55), at + Vector3(0.05, 0, 0), Vector3.ZERO, Vector3(0.04, 0.78, 2.15))
		for k in 3:
			var dish := Node3D.new()
			dish.position = at + Vector3(0.12, -0.12, (k - 1) * 0.68)
			dish.rotation_degrees = Vector3(0, 90, 0)
			dish.scale = Vector3.ONE * 1.3
			shop.add_child(dish)
			Items.build(dish, ["kebab", "potion", "mushroom"][(i + k) % 3])
	# A fridge of cold brews by one wall, sauces by the other
	_solid_box(shop, Vector3(0.7, 2.0, 1.1), _white, Vector3(-3.5, 1.0, 3.7))
	_add(shop, box, _material(Color(0.5, 0.8, 0.95), 0.7), Vector3(-3.14, 1.1, 3.7), Vector3.ZERO, Vector3(0.04, 1.6, 0.9))
	_solid_box(shop, Vector3(0.7, 0.95, 1.1), _white, Vector3(-3.5, 0.47, -3.7))
	for i in 9:
		_add(shop, _cone(0.03, 0.07, 0.34, 7), _material(Color.from_hsv(_rng.randf(), 0.7, 1.0), 1.1), Vector3(-3.08, 0.62 + 0.5 * (i / 3), 3.4 + 0.3 * (i % 3)))
	for i in 3:
		_add(shop, _cone(0.03, 0.11, 0.42, 8), _material([Color(0.9, 0.12, 0.05), Color(0.92, 0.9, 0.8), Color(0.3, 0.75, 0.25)][i], 0.5), Vector3(-3.4, 1.16, -4.0 + i * 0.3))
	for z: float in [-2.4, 2.4]:
		_add(shop, box, _material(Color(0.9, 1.0, 0.95), 2.0), Vector3(0.4, tall - 0.05, z), Vector3.ZERO, Vector3(0.14, 0.06, 1.8))
	_glow_light(shop, Vector3(0.6, 2.7, 0), Color(1.0, 0.88, 0.7), 3.2, 9.0)


## A tower of meat, turning in front of the fire. The knife needs nobody to hold it.
func _spit(shop: Node3D, where: Vector3) -> void:
	_solid_box(shop, Vector3(1.0, 0.95, 1.1), _material(Color(0.42, 0.44, 0.46)), where + Vector3.UP * 0.47)
	_add(shop, BoxMesh.new(), _material(Color(0.42, 0.44, 0.46)), where + Vector3(-0.42, 1.65, 0), Vector3.ZERO, Vector3(0.12, 1.4, 1.1))
	for i in 4:
		_add(shop, BoxMesh.new(), _material(GRILL, 2.6), where + Vector3(-0.34, 1.2 + i * 0.29, 0), Vector3.ZERO, Vector3(0.05, 0.14, 0.95))
	var meat := Node3D.new()
	meat.position = where + Vector3(0.08, 1.02, 0)
	shop.add_child(meat)
	for i in 9:
		var wide := 0.2 + 0.024 * i + _rng.randf_range(-0.015, 0.03)
		var brown := Color(0.42, 0.2, 0.09).lerp(Color(0.62, 0.33, 0.14), _rng.randf())
		_add(meat, _cone(wide + 0.02, wide - 0.02, 0.15, 9), _material(brown), Vector3(_rng.randf_range(-0.02, 0.02), 0.1 + i * 0.14, _rng.randf_range(-0.02, 0.02)), Vector3(0, _rng.randf_range(0, 40), 0))
	_add(meat, _cone(0.02, 0.02, 1.6, 5), _iron, Vector3(0, 0.75, 0))
	_add(meat, _blob(), _material(Color(0.8, 0.15, 0.1)), Vector3(0, 1.4, 0), Vector3.ZERO, Vector3(0.2, 0.18, 0.2))
	_spits.append(meat)
	_carry_wear(meat)
	var knife := Node3D.new()
	knife.position = where + Vector3(0.58, 1.75, 0)
	knife.rotation_degrees = Vector3(0, 0, 8)
	shop.add_child(knife)
	_add(knife, BoxMesh.new(), _material(Color(0.8, 0.85, 0.9), 0.4), Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(0.015, 0.6, 0.07))
	_add(knife, _cone(0.03, 0.03, 0.2, 6), _dark_wood, Vector3(0, 0.25, 0))
	_knives.append(knife)
	_glow_light(shop, where + Vector3(0.4, 1.7, 0), GRILL, 1.8, 4.5)


## DÖNER in red neon, and a kebab as big as a mage.
func _sign(shop: Node3D, where: Vector3) -> void:
	var board := Node3D.new()
	board.position = where
	board.rotation_degrees.y = 90.0
	shop.add_child(board)
	_solid_box(board, Vector3(7.6, 1.9, 0.2), _iron, Vector3(0, 0.95, -0.15))
	var tube := _material(NEON, 3.0)
	var letters := {
		"D": [[0, 0, 0, 1], [0, 1, 0.45, 1], [0.45, 1, 0.7, 0.72], [0.7, 0.72, 0.7, 0.28], [0.7, 0.28, 0.45, 0], [0.45, 0, 0, 0]],
		"Ö": [[0, 0, 0, 0.78], [0, 0.78, 0.7, 0.78], [0.7, 0.78, 0.7, 0], [0.7, 0, 0, 0], [0.14, 0.98, 0.24, 0.98], [0.46, 0.98, 0.56, 0.98]],
		"N": [[0, 0, 0, 1], [0, 1, 0.7, 0], [0.7, 0, 0.7, 1]],
		"E": [[0, 0, 0, 1], [0, 1, 0.65, 1], [0, 0.5, 0.52, 0.5], [0, 0, 0.65, 0]],
		"R": [[0, 0, 0, 1], [0, 1, 0.65, 1], [0.65, 1, 0.65, 0.5], [0.65, 0.5, 0, 0.5], [0.25, 0.5, 0.7, 0]]}
	var x := -2.55
	for letter: String in ["D", "Ö", "N", "E", "R"]:
		for s: Array in letters[letter]:
			var from := Vector2(s[0], s[1]) * Vector2(1.0, 1.25)
			var to := Vector2(s[2], s[3]) * Vector2(1.0, 1.25)
			var middle := (from + to) / 2.0
			_add(board, BoxMesh.new(), tube, Vector3(x + middle.x, 0.33 + middle.y, 0.02), Vector3(0, 0, rad_to_deg((to - from).angle())), Vector3(from.distance_to(to) + 0.09, 0.09, 0.09))
		x += 1.14
	for side: float in [-1.0, 1.0]:  # a border of small lamps
		for i in 14:
			_add(board, _blob(), _material(LAMP if i % 2 else HEX, 2.0), Vector3(-3.6 + i * 0.554, 0.95 + 0.86 * side, 0.0), Vector3.ZERO, Vector3.ONE * 0.12)
	var big := Node3D.new()
	big.position = Vector3(0, 2.75, -0.1)
	big.rotation_degrees.z = -14.0
	big.scale = Vector3.ONE * 5.2
	board.add_child(big)
	Items.build(big, "kebab")
	_glow_light(board, Vector3(0, 1.0, 1.6), NEON, 3.4, 9.0)


# --- The station: walk under it, or up a ramp at either end ---

func _station(root: Node3D) -> void:
	var stop := Node3D.new()
	stop.position = STATION
	root.add_child(stop)
	var box := BoxMesh.new()
	var half := Vector2(2.7, 5.2)
	var steel := _material(Color(0.16, 0.32, 0.28))
	var slabs := _blocks(Color(0.4, 0.4, 0.43), Color(0.14, 0.14, 0.16), Vector2(0.9, 0.9))
	_solid_box(stop, Vector3(half.x * 2.0, 0.3, half.y * 2.0), slabs, Vector3(0, PLATFORM - 0.15, 0))
	_solid_box(stop, Vector3(0.6, 0.3, half.y * 2.0), slabs, Vector3(half.x + 0.3, PLATFORM - 0.15, 0))
	_add(stop, box, _white, Vector3(half.x - 0.55, PLATFORM + 0.004, 0), Vector3.ZERO, Vector3(0.14, 0.012, half.y * 2.0))
	_add(stop, box, steel, Vector3(-half.x + 0.05, PLATFORM - 0.3, 0), Vector3.ZERO, Vector3(0.12, 0.6, half.y * 2.0))
	for i in 4:  # riveted columns
		var at := Vector3(-half.x + 0.35, 0, -4.8 + i * 3.2)
		_add(stop, box, steel, at + Vector3.UP * (PLATFORM - 0.3) / 2.0, Vector3.ZERO, Vector3(0.36, PLATFORM - 0.3, 0.36))
		_add(stop, box, steel, at + Vector3.UP * 0.12, Vector3.ZERO, Vector3(0.6, 0.24, 0.6))
		_collider(stop, _tube_shape(0.28, PLATFORM - 0.3), at + Vector3.UP * (PLATFORM - 0.3) / 2.0)
		if i < 3:
			for lean: float in [-1.0, 1.0]:
				_add(stop, box, steel, at + Vector3(0, PLATFORM - 0.75, 1.6 + lean * 1.1), Vector3(35 * lean, 0, 0), Vector3(0.1, 0.12, 1.2))
	# Low in front, to shoot over
	_solid_box(stop, Vector3(0.16, 0.65, half.y * 2.0), steel, Vector3(-half.x + 0.08, PLATFORM + 0.32, 0))
	# A roof along the back edge
	_solid_box(stop, Vector3(2.5, 0.16, 8.4), steel, Vector3(half.x - 0.75, PLATFORM + 3.0, 0), Vector3(0, 0, 5))
	for z: float in [-3.4, 3.4]:
		_solid_box(stop, Vector3(0.2, 3.0, 0.2), steel, Vector3(half.x - 0.9, PLATFORM + 1.5, z))
		_add(stop, box, _material(Color(0.9, 1.0, 0.95), 1.8), Vector3(half.x - 1.0, PLATFORM + 2.86, z * 0.5), Vector3(0, 0, 5), Vector3(0.12, 0.05, 1.6))
		_solid_box(stop, Vector3(0.45, 0.45, 1.6), _wood, Vector3(half.x - 0.9, PLATFORM + 0.22, z * 0.62))
	_glow_light(stop, Vector3(0.8, PLATFORM + 2.5, 0), Color(0.85, 1.0, 0.95), 2.4, 8.0)
	_glow_light(stop, Vector3(0.4, 2.6, 0), LAMP, 1.8, 6.5)
	var run := 5.2
	var slope := atan2(PLATFORM, run)
	for side: float in [1.0, -1.0]:
		_solid_box(stop, Vector3(2.6, 0.65, 0.16), steel, Vector3(1.4, PLATFORM + 0.32, (half.y - 0.08) * side))
		var tilt := Vector3(rad_to_deg(slope) * side, 0, 0)
		var normal := Vector3(0, cos(slope), sin(slope) * side)
		var middle := Vector3(-1.3, PLATFORM / 2.0, (half.y + run / 2.0) * side)
		_solid_box(stop, Vector3(2.4, 0.3, Vector2(PLATFORM, run).length()), slabs, middle - normal * 0.15, tilt)
		for i in 12:
			var along := (i + 0.5) / 12.0 - 0.5
			_add(stop, box, _iron, middle + Vector3(0, -PLATFORM * along, run * along * side) + normal * 0.02, tilt, Vector3(2.4, 0.07, 0.1))
		for i in 3:  # what holds it up
			var tall := PLATFORM * (0.78 - i * 0.24)
			_solid_box(stop, Vector3(2.1, tall, 1.3), _brick, Vector3(-1.3, tall / 2.0 - 0.25, (half.y + 0.7 + i * 1.25) * side))
		# The blue cube
		var cube := Node3D.new()
		cube.position = Vector3(-half.x + 0.1, PLATFORM + 1.9, 4.9 * side)
		cube.rotation_degrees.y = -90.0
		stop.add_child(cube)
		_solid_box(stop, Vector3(0.12, 1.5, 0.12), steel, Vector3(-half.x + 0.1, PLATFORM + 0.75, 4.9 * side))
		_add(cube, box, _material(Color(0.05, 0.16, 0.75), 1.3), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.9)
		var ink := _material(Color(0.95, 0.97, 1.0), 1.8)
		for turn in 4:
			var face := Node3D.new()
			face.rotation_degrees.y = turn * 90.0
			cube.add_child(face)
			for x: float in [-0.19, 0.19]:
				_add(face, box, ink, Vector3(x, 0.04, 0.455), Vector3.ZERO, Vector3(0.12, 0.5, 0.02))
			_add(face, box, ink, Vector3(0, -0.22, 0.455), Vector3.ZERO, Vector3(0.4, 0.12, 0.02))


## The line runs on past the station in both directions.
func _viaduct(root: Node3D) -> void:
	var box := BoxMesh.new()
	_add(root, box, _brick, Vector3(18.0, 1.55, 0), Vector3.ZERO, Vector3(3.8, 3.1, 150))
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.8, 3.4, 60)
	_collider(root, shape, Vector3(18.0, 1.7, 0))
	_add(root, box, _iron, Vector3(18.0, 3.25, 0), Vector3.ZERO, Vector3(4.1, 0.3, 150))
	for x: float in [17.3, 18.7]:
		_add(root, box, _material(Color(0.45, 0.46, 0.5)), Vector3(x, 3.45, 0), Vector3.ZERO, Vector3(0.1, 0.12, 150))
	for i in 17:  # blind arches, some with a light behind them
		var z := (i - 8) * 6.4
		_add(root, box, _material(Color(0.05, 0.04, 0.06)), Vector3(16.1, 1.0, z), Vector3.ZERO, Vector3(0.06, 2.0, 3.2))
		_add(root, _cone(1.6, 1.6, 0.06, 18), _material(Color(0.05, 0.04, 0.06)), Vector3(16.1, 1.5, z), Vector3(0, 0, 90), Vector3(0.75, 1, 1))
		if i % 3 == 1:
			_add(root, box, _material([HEX, LAMP][i % 2], 1.1), Vector3(16.06, 1.3, z), Vector3.ZERO, Vector3(0.06, 0.8, 1.4))
	_train = Node3D.new()
	_train.position = Vector3(18.0, 3.5, -90)
	root.add_child(_train)
	var paint := _material(TRAIN, 0.12)
	for car in 3:
		var z := (car - 1) * 11.4
		_add(_train, box, paint, Vector3(0, 1.65, z), Vector3.ZERO, Vector3(2.7, 2.5, 11))
		_add(_train, box, _iron, Vector3(0, 0.3, z), Vector3.ZERO, Vector3(2.3, 0.5, 10.4))
		_add(_train, box, _material(Color(0.5, 0.5, 0.52)), Vector3(0, 2.98, z), Vector3.ZERO, Vector3(2.4, 0.2, 10.8))
		for i in 6:
			_add(_train, box, _material(Color(1.0, 0.92, 0.7), 1.5) if i % 3 else _iron, Vector3(0, 1.95 if i % 3 else 1.6, z - 4.4 + i * 1.76), Vector3.ZERO, Vector3(2.76, 0.95 if i % 3 else 2.0, 1.25 if i % 3 else 1.0))
		for i in 4:  # it did not stay clean either
			for k in 3:
				var size := _rng.randf_range(0.28, 0.5)
				_add(_train, _cone(size, size, 2.73 + 0.01 * k, 10), _material(Color.from_hsv(_rng.randf(), 0.75, 0.55)), Vector3(0, _rng.randf_range(0.8, 1.15), z - 4.0 + i * 2.5 + k * 0.5), Vector3(0, 0, 90))
	for x: float in [-0.8, 0.8]:
		_add(_train, _blob(), _material(Color(1.0, 0.95, 0.8), 3.0), Vector3(x, 0.9, 16.95), Vector3.ZERO, Vector3(0.35, 0.35, 0.1))
	_carry_wear(_train)
