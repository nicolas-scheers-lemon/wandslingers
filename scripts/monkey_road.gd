@tool
class_name MonkeyRoad
extends Arena
## What the Monkey Road looks like, and the parts of it that move. What it is made of comes from monkey_route.gd, and what
## happens on it from climb.gd. Half of it is old Japan: rocks, gates and pagodas above the mist. The other half is
## Shibuya at night. Meshes and materials are shared all over, so the graphics card can draw them in one go.

const RED := Color(0.62, 0.13, 0.07)
const RISE := 12.0  # how deep in the mist a leg waits for its turn
const POOL := Vector3(-2.4, 0, -1.6)  # of a hot spring, from the middle of its deck
const POOL_HALF := 2.9
const POOL_DEEP := 0.8
const BAY := 3.2  # of the places to sit beside a spring
const KERB_HIGH := 0.13
const KERB_DEEP := 0.34
const KERB_OFFS: Array[float] = [-0.07, 0.3, 0.5, -0.04]  # how far in from the edge: the outside, the top, the foot, the worn outer edge
const WATER := -0.14
const SWAY := 1.15  # how far a trap swings, in radians
const LEAF_HOLDS := 1.2  # seconds before a leaf goes under
const LEAF_BACK := 2.6
const NEONS: Array[Color] = [Color(1.0, 0.2, 0.5), Color(0.15, 0.85, 1.0), Color(1.0, 0.6, 0.12), Color(0.6, 0.35, 1.0), Color(0.3, 1.0, 0.5)]
## Words for the signs, as lines from the lower left corner to the upper right one: ramen, karaoke, sushi, monkey, hot spring, sake.
const WORDS: Array[String] = ["ra - me n", "ka ra o ke", "su shi", "sa ru", "o n se n", "sa ke"]
const LINES := {
	"ra": [.2, .87, .8, .87, .1, .62, .86, .62, .86, .62, .72, .3, .72, .3, .35, .05],
	"-": [.5, .92, .5, .08],
	"me": [.8, .92, .15, .05, .25, .62, .8, .2],
	"n": [.14, .82, .36, .66, .1, .1, .5, .25, .5, .25, .9, .8],
	"ka": [.1, .7, .86, .7, .86, .7, .76, .1, .76, .1, .6, .16, .45, .95, .4, .5, .4, .5, .1, .05],
	"o": [.1, .7, .9, .7, .6, .95, .6, .05, .6, .66, .1, .15, .6, .05, .45, .1],
	"ke": [.3, .95, .1, .5, .24, .72, .92, .72, .65, .72, .56, .3, .56, .3, .3, .05],
	"su": [.15, .87, .8, .87, .8, .87, .15, .1, .5, .47, .9, .1],
	"shi": [.15, .87, .36, .73, .07, .6, .28, .46, .1, .1, .55, .25, .55, .25, .9, .75],
	"sa": [.05, .7, .95, .7, .3, .95, .3, .4, .7, .95, .7, .4, .7, .4, .4, .05],
	"ru": [.35, .87, .3, .35, .3, .35, .08, .05, .6, .92, .6, .1, .6, .1, .92, .4],
	"se": [.08, .55, .92, .7, .92, .7, .72, .45, .35, .95, .35, .2, .35, .2, .46, .1, .46, .1, .92, .1],
	"to": [.35, .95, .35, .05, .35, .6, .85, .4],
	"ma": [.08, .82, .92, .82, .92, .82, .5, .4, .32, .56, .64, .22],
	"re": [.28, .93, .28, .1, .28, .1, .92, .5],
	"3": [.2, .92, .8, .92, .8, .92, .48, .56, .48, .56, .8, .4, .8, .4, .72, .1, .72, .1, .2, .08],
	"0": [.3, .92, .7, .92, .7, .92, .84, .7, .84, .7, .84, .3, .84, .3, .7, .08, .7, .08, .3, .08, .3, .08, .16, .3, .16, .3, .16, .7, .16, .7, .3, .92],
	"yu": [.15, .87, .15, .35, .15, .35, .3, .6, .3, .6, .55, .74, .55, .74, .85, .6, .85, .6, .8, .35, .8, .35, .5, .3, .56, .95, .56, .42, .56, .42, .35, .05],
}

var neon := false  # what the air is like where you are
var road: MonkeyRoute

var _legs: Array[Node3D] = []
var _moving: Array[Array] = []  # leg -> what moves in it
var _traps: Array[Array] = []
var _yipped := {}  # which row of fox fires we last heard coming
var _drums: Array[Array] = []  # what throws you up
var _belts: Array[Array] = []  # the slats of a sushi belt
var _signals: Array[Array] = []  # traffic lights
var _camps: Array[Node3D] = []  # what appears on a deck once it is a camp, or null
var _from := 0
var _to := -1
var _game: Game
var _track := PackedVector3Array()  # all along the road, so no tower stands on it
var _mats := {}
var _shapes := {}
var _air: Environment
var _sky := Node3D.new()
var _city: Node3D
var _spine: Array[Vector3] = []  # where every piece of the road begins
var _hazy: Array[ShaderMaterial] = []
var _sun: MeshInstance3D
var _mist: Array[MeshInstance3D] = []
var _petals: CPUParticles3D
var _lights_up: CPUParticles3D
var _rain: CPUParticles3D
var _mood := 0.0
var _low := 0.0  # the height of the road where you are
var _dawn := 0.0
var _dawning := false
var _stone_floor: ShaderMaterial
var _wood_floor: ShaderMaterial
var _now: Dictionary = {}  # the piece being built, and what all of it has in common
var _neon := Color.WHITE
var _rock := Color.WHITE
var _canes: Array[ShaderMaterial] = []
var _cane_floors: Array[ShaderMaterial] = []
var _raft_floor: ShaderMaterial
var _paving: Array[ShaderMaterial] = []  # the old yards, the rocks
var _streets: Array[ShaderMaterial] = []
var _asphalt: ShaderMaterial
var rides := RoadRides.new(self)
var ground := RoadGround.new(self)
var _tiles: ShaderMaterial
var _glass: ShaderMaterial
var _round_glass: ShaderMaterial


func _init() -> void:
	tune = "shrine"
	hunter = ""
	prize = ""
	item_pairs = []
	floor_y = -400.0
	ceiling = 400.0
	stands = []
	corners = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for leg in _legs:
			if is_instance_valid(leg) and not leg.is_inside_tree():
				leg.free()


func off_ride(id: int, where: Vector3) -> Vector3:
	return rides.off_ride(id, where)


func on_ride(where: Vector3) -> Vector3:
	return rides.on_ride(where)


func ride_speed(id: int, clock: float) -> Vector3:
	return rides.speed(id, clock)


func lifts(where: Vector3, clock: float) -> bool:
	return rides.lifts(where, clock)


func in_the_draught(where: Vector3) -> bool:
	return rides.in_the_draught(where)


func confine(where: Vector3) -> Vector3:
	return where


func looks_from(spot: Vector3) -> float:
	var best := 0.0
	var least := INF
	if road:
		for leg in road.legs:
			var away: float = leg.deck.middle.distance_to(spot)
			if away < least:
				least = away
				best = leg.deck.yaw
	return best


# --- Building ---

func _build(root: Node3D) -> void:
	var scene_air: WorldEnvironment = $Environment
	_air = scene_air.environment.duplicate(true)
	scene_air.environment = _air
	_stone_floor = _blocks(Color(0.34, 0.35, 0.38), Color(0.12, 0.15, 0.13), Vector2(1.3, 0.9))
	_wood_floor = _blocks(Color(0.36, 0.21, 0.13), Color(0.09, 0.05, 0.04), Vector2(3.0, 0.3))
	_asphalt = _blocks(Color(0.21, 0.21, 0.27), Color(0.13, 0.13, 0.18), Vector2(2.4, 2.4))
	_raft_floor = _blocks(Color(0.36, 0.21, 0.13), Color(0.09, 0.05, 0.04), Vector2(3.0, 0.3))
	_raft_floor.set_shader_parameter("own", true)
	_paving = [_stone_floor]
	for how: Array in [[1, Vector2(0.95, 0.5), Color(0.33, 0.35, 0.4)], [2, Vector2(1.25, 0.8), Color(0.36, 0.35, 0.34)], [3, Vector2(1.0, 0.62), Color(0.35, 0.35, 0.37)], [5, Vector2(1.7, 0.6), Color(0.3, 0.34, 0.38)]]:
		_paving.append(_blocks(how[2], Color(0.12, 0.15, 0.13), how[1]))
		_paving[-1].set_shader_parameter("laid", how[0])
	_streets = [_asphalt]
	for how: Array in [[1, Vector2(1.3, 1.0), Color(0.23, 0.22, 0.3)], [4, Vector2(1.1, 1.1), Color(0.25, 0.23, 0.29)], [3, Vector2(1.6, 1.0), Color(0.21, 0.23, 0.3)], [4, Vector2(1.6, 0.4), Color(0.24, 0.2, 0.25)]]:
		_streets.append(_blocks(how[2], Color(0.11, 0.11, 0.16), how[1]))
		_streets[-1].set_shader_parameter("laid", how[0])
	for color: Color in [Color(0.62, 0.5, 0.2), Color(0.4, 0.5, 0.17), Color(0.55, 0.36, 0.17), Color(0.66, 0.6, 0.36), Color(0.28, 0.42, 0.2)]:
		var cane := ShaderMaterial.new()
		cane.shader = preload("res://shaders/bamboo.gdshader")
		cane.set_shader_parameter("color", color)
		_canes.append(cane)
		_cane_floors.append(_blocks(color * 0.95, color * 0.25, Vector2(1.1, 0.15)))
		_cane_floors[-1].set_shader_parameter("own", true)
	_tiles = ShaderMaterial.new()
	_tiles.shader = preload("res://shaders/shingles.gdshader")
	_tiles.set_shader_parameter("color", Color(0.13, 0.18, 0.24))
	_tiles.set_shader_parameter("moss", Color(0.17, 0.27, 0.2))
	_tiles.set_shader_parameter("size", Vector2(0.4, 0.36))
	_glass = ShaderMaterial.new()
	_glass.shader = preload("res://shaders/tower.gdshader")
	_round_glass = _glass.duplicate()
	_round_glass.set_shader_parameter("bend", 1.0)
	($Moon as DirectionalLight3D).sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY  # there is a rounder one
	_make_sky(root)


func _blocks(color: Color, gap: Color, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blocks.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", gap)
	m.set_shader_parameter("size", size)
	return m


func _paint(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [color, glow]
	if not _mats.has(key):
		var m := _material(color, glow)
		if m.uv1_world_triplanar:  # half of the road moves, and its wear has to come along
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3.ONE
			if color.get_luminance() > 0.6:  # plates, rice and paper stay clean
				m.albedo_texture = null
				m.albedo_color = color
		_mats[key] = m
	return _mats[key]


## How a mesh is made only once, however often it is used.
func _tube(top: float, bottom: float, height: float, sides := 8) -> Mesh:
	var key := [top, bottom, height, sides]
	if not _shapes.has(key):
		_shapes[key] = _cone(top, bottom, height, sides)
	return _shapes[key]


func _box() -> Mesh:
	if not _shapes.has("box"):
		_shapes["box"] = BoxMesh.new()
	return _shapes["box"]


func _ball() -> Mesh:
	if not _shapes.has("ball"):
		_shapes["ball"] = _blob()
	return _shapes["ball"]


func _stonework(which: int) -> Mesh:
	var key := "rock%d" % which
	if not _shapes.has(key):
		_shapes[key] = SpellLooks.rock(which + 1)
	return _shapes[key]


## The whole road from this seed. Legs that are not there yet wait outside the scene.
func build(route: MonkeyRoute, game: Game) -> void:
	_game = game
	road = route
	for leg in _legs:
		leg.free()
	for list: Array in [_legs, _moving, _traps, _signals, _camps, _drums, _belts]:
		list.clear()
	_track.clear()
	rides.clear()
	_to = -1
	_dawning = false
	_dawn = 0.0
	for leg in road.legs:
		for piece: Dictionary in leg.pieces:
			var many := maxi(4, ceili(piece.at.distance_to(piece.tip) / 9.0))
			for k in many + 1:
				_track.append(piece.at.lerp(piece.tip, float(k) / many))
			if piece.has("hub"):
				_track.append(MonkeyRoute.at(piece, piece.hub))
			for bend: Dictionary in piece.get("line", []):
				_track.append(MonkeyRoute.at(piece, bend.at))
			for wind: Dictionary in piece.get("winds", []):
				_track.append(MonkeyRoute.at(piece, wind.at))
	for i in road.legs.size():
		var node := Node3D.new()
		node.name = "Leg%d" % i
		_legs.append(node)
		_moving.append([])
		_traps.append([])
		_signals.append([])
		_drums.append([])
		_belts.append([])
		_camps.append(null)
		for piece: Dictionary in road.legs[i].pieces:
			_make_piece(node, piece, i)
	_make_tokyo(road.legs[0].pieces[0].luck)
	neon = road.legs[0].deck.neon
	_mood = 1.0 if neon else 0.0


# --- Tokyo ---

const BLOCK := 15.0  # one building
const OUT := 420.0  # how far the city goes on past the road; by then the haze has it
const PART := 14  # blocks in a part, so what is behind you is not drawn


## How high the road is at this depth, and where: x, y.
func _road_at(z: float) -> Vector2:
	for i in _spine.size() - 1:
		if z <= _spine[i].z and z >= _spine[i + 1].z:
			var part := inverse_lerp(_spine[i].z, _spine[i + 1].z, z)
			return Vector2(lerpf(_spine[i].x, _spine[i + 1].x, part), lerpf(_spine[i].y, _spine[i + 1].y, part))
	var end := _spine[0] if z > _spine[0].z else _spine[-1]
	return Vector2(end.x, end.y)


## The city stands under the road and all around it. Close by you look down on its roofs; further off it grows.
func _make_tokyo(luck: int) -> void:
	if is_instance_valid(_city):
		_city.free()
	_city = Node3D.new()
	_city.name = "Tokyo"
	add_child(_city)
	_spine.clear()
	for leg in road.legs:
		for piece: Dictionary in leg.pieces:
			_spine.append(piece.at)
	_spine.append(road.legs[-1].deck.tip)
	var dice := RandomNumberGenerator.new()
	dice.seed = luck
	var hills := FastNoiseLite.new()  # Shinjuku here, Shibuya there
	hills.seed = luck
	hills.frequency = 0.006
	var skin := _skin("skyline")
	var from_z := _spine[0].z + OUT
	var rows := int((from_z - _spine[-1].z + OUT) / BLOCK)
	var cols := int(OUT * 2.0 / BLOCK)
	var parts := {}
	var lamps: Array[Transform3D] = []
	for row in rows:
		var z := from_z - row * BLOCK
		var here := _road_at(z)
		var near: Array[Vector3] = []
		for point in _track:
			if absf(point.z - z) < 75.0:
				near.append(point)
		var old := 0.0 if _neon_at_depth(z) else 1.0
		for col in cols:
			var x := roundf(here.x / BLOCK) * BLOCK + (col - cols / 2.0) * BLOCK
			var off := absf(x - here.x)
			if near and off < 90.0:
				off = 90.0
				for point in near:
					off = minf(off, Vector2(point.x - x, point.z - z).length())
			if dice.randf() < 0.06:
				continue
			var grown := smoothstep(58.0, 170.0, off)
			var town := clampf(hills.get_noise_2d(x, z) * 1.6 + 0.35, 0.0, 1.0)
			var top := lerpf(here.y - dice.randf_range(13.0, 21.0), here.y * 0.7 - 16.0 + 12.0 * dice.randf() + 22.0 * town + 62.0 * town * pow(dice.randf(), 2.5), grown)
			var size := Vector3(dice.randf_range(8.0, 13.5), 85.0, dice.randf_range(8.0, 13.5))
			var at := Vector3(x + dice.randf_range(-1.5, 1.5), top - size.y / 2.0, z + dice.randf_range(-1.5, 1.5))
			var key := Vector2i(row / PART, col / PART)
			var some: Array = parts.get_or_add(key, [])
			var awake := Color(old * (1.0 - grown), lerpf(0.42, 0.2, old * (1.0 - grown * 0.7)) * dice.randf_range(0.6, 1.2), 0, 0)
			some.append([Transform3D(Basis.from_scale(size), at), awake])
			if dice.randf() < 0.3:  # a narrower piece on top
				var more := dice.randf_range(2.0, 5.0 + 12.0 * town * grown)
				some.append([Transform3D(Basis.from_scale(Vector3(size.x * 0.6, more, size.z * 0.6)), Vector3(at.x, top + more / 2.0, at.z)), awake])
				top += more
			if top > here.y + 14.0 and dice.randf() < 0.5:
				lamps.append(Transform3D(Basis.IDENTITY, Vector3(at.x, top + 1.0, at.z)))
	var box := BoxMesh.new()
	for some: Array in parts.values():
		_crowd(some, box, skin)
	var red := _paint(Color(1.0, 0.1, 0.08), 2.0).duplicate() as StandardMaterial3D  # for the helicopters
	red.disable_fog = true
	var bulb := BoxMesh.new()
	bulb.size = Vector3.ONE * 1.3
	_crowd(lamps.map(func(t: Transform3D) -> Array: return [t, Color.WHITE]), bulb, red)
	_expressway(46.0, -10.0, 0.0)
	_expressway(-50.0, -12.0, 1.7)
	var long := _spine[0].z - _spine[-1].z
	var side := 1.0 if luck % 2 else -1.0
	for part: float in [0.22, 0.8]:
		_tokyo_tower(_beside(long * part, 175.0 * side))
	_skytree(_beside(long * 0.5, -230.0 * side))
	_hazy = [skin, _skin("traffic"), _steel(true), _steel(false)]


func _beside(far: float, off: float) -> Vector3:
	var z := _spine[0].z - far
	var here := _road_at(z)
	return Vector3(here.x + off, here.y * 0.7 - 22.0, z)


func _neon_at_depth(z: float) -> bool:
	for leg in road.legs:
		for piece: Dictionary in leg.pieces:
			if z > piece.tip.z:
				return piece.neon
	return road.legs[-1].deck.neon


## Many of the same thing for the price of one.
func _crowd(some: Array, mesh: Mesh, skin: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = some.size()
	for i in some.size():
		many.set_instance_transform(i, some[i][0])
		many.set_instance_custom_data(i, some[i][1])
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = many
	crowd.material_override = skin
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_city.add_child(crowd)


## A road for everybody else, beside and below this one.
func _expressway(off: float, deep: float, wave: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var z := _spine[0].z + OUT
	var end := _spine[-1].z - OUT
	var smooth := _road_at(z)
	var gone := 0.0
	while z > end:
		smooth = smooth.lerp(_road_at(z - 25.0), 0.25)
		var at := Vector3(smooth.x + off + 5.0 * sin(z * 0.02 + wave), smooth.y + deep, z)
		for side: float in [0.0, 1.0]:
			tool.set_uv(Vector2(side, gone))
			tool.add_vertex(at + Vector3((side - 0.5) * 9.0, 0, 0))
		z -= 10.0
		gone += 10.0
	var road_ := _add(_city, tool.commit(), _skin("traffic"), Vector3.ZERO)
	road_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _steel(red: bool) -> ShaderMaterial:
	var key := "steel %s" % red
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/lattice.gdshader")
		m.set_shader_parameter("color", Color(1.0, 0.32, 0.08) if red else Color(0.5, 0.7, 1.0))
		m.set_shader_parameter("other", Color(1.0, 0.8, 0.6))
		m.set_shader_parameter("bands", 1.0 if red else 0.0)
		_mats[key] = m
	return _mats[key]


## Piece by piece upwards: how wide it is below and above, how tall, and whether you see through it.
func _stack(foot: Vector3, parts: Array, sides: int, steel: ShaderMaterial, glow: Color) -> void:
	var y := 0.0
	var bright := _paint(glow, 1.3).duplicate() as StandardMaterial3D
	bright.disable_fog = true
	for part: Array in parts:
		var mesh := _cone(part[1], part[0], part[2], sides)
		var m := _add(_city, mesh, steel if part[3] else bright, foot + Vector3.UP * (y + part[2] / 2.0), Vector3(0, 45, 0))
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		y += part[2]


func _tokyo_tower(foot: Vector3) -> void:
	_stack(foot, [[17.0, 8.5, 22.0, true], [8.5, 5.0, 24.0, true], [6.2, 6.2, 4.0, false], [4.4, 2.6, 26.0, true], [3.3, 3.3, 2.5, false], [2.2, 1.0, 18.0, true], [0.5, 0.2, 16.0, false]], 4, _steel(true), Color(1.0, 0.75, 0.45))


func _skytree(foot: Vector3) -> void:
	_stack(foot, [[10.0, 6.0, 45.0, true], [6.0, 4.6, 50.0, true], [5.0, 8.5, 5.0, false], [8.5, 7.0, 3.0, false], [4.0, 3.4, 16.0, true], [4.0, 5.6, 3.5, false], [2.4, 1.4, 14.0, true], [0.8, 0.3, 24.0, false]], 8, _steel(false), Color(0.6, 0.8, 1.0))


## Everyone starts on this deck, with three wands beside it.
func start_from(leg: int) -> void:
	spawns = [spot_on(leg, 1), spot_on(leg, 3)]
	corners = [spot_on(leg, 0), spot_on(leg, 1), spot_on(leg, 3), spot_on(leg, 4)]
	var deck: Dictionary = road.legs[leg].deck
	stands.clear()
	for i in 3:
		stands.append(MonkeyRoute.at(deck, deck.plats[0].at + Vector3(deck.plats[0].size.x * 0.37, 0, (i - 1) * 2.1)))
	_low = deck.middle.y


## Five places in a row where you come onto a deck.
func spot_on(leg: int, i: int) -> Vector3:
	var deck: Dictionary = road.legs[leg].deck
	return MonkeyRoute.at(deck, deck.plats[0].at + Vector3((i % 5 - 2) * 1.4, 0.05, deck.plats[0].size.x * 0.34))


func show_legs(from: int, to: int, rising: bool) -> void:
	_from = from
	_to = to
	for i in _legs.size():
		var leg := _legs[i]
		var there := i >= from and i <= to
		if there and not leg.is_inside_tree():
			leg.position.y = 0.0
			add_child(leg)
			if not leg.has_meta("thrifty"):
				leg.set_meta("thrifty", true)
				Thrift.apply(leg)
			if rising:
				leg.position.y = -RISE
				leg.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(leg, "position:y", 0.0, 1.6)
		elif not there and leg.is_inside_tree():
			remove_child(leg)


func is_on_deck(leg: int, where: Vector3) -> bool:
	var deck: Dictionary = road.legs[leg].deck
	var at: Vector3 = Basis(Vector3.UP, -deck.yaw) * (where - deck.middle)
	return MonkeyRoute.outside(deck.plats[0], at) < 0.0 and at.y > -1.5 and at.y < 2.5


func in_the_bath(where: Vector3) -> bool:
	for i in range(_from, _to + 1):
		var deck: Dictionary = road.legs[i].deck
		if deck.kind == "spring":
			var at: Vector3 = Basis(Vector3.UP, -deck.yaw) * (where - deck.middle) - POOL
			if absf(at.x) < POOL_HALF and absf(at.z) < POOL_HALF and at.y < -0.25 and at.y > -1.5:
				return true
	return false


func neon_at(where: Vector3) -> bool:
	var best := false
	var least := INF
	for i in range(_from, _to + 1):
		for piece: Dictionary in road.legs[i].pieces:
			var away := Geometry3D.get_closest_point_to_segment(where, piece.at, piece.tip).distance_to(where)
			if away < least:
				least = away
				best = piece.neon
	return best


func _make_piece(root: Node3D, piece: Dictionary, leg: int) -> void:
	_rng.seed = piece.luck
	_now = piece
	_neon = NEONS[piece.tint % NEONS.size()]
	_rock = [Color(0.25, 0.27, 0.31), Color(0.31, 0.27, 0.25), Color(0.22, 0.28, 0.27), Color(0.3, 0.25, 0.3), Color(0.33, 0.32, 0.29)][piece.tint]
	var node := Node3D.new()
	node.position = piece.at
	node.rotation.y = piece.yaw
	root.add_child(node)
	if piece.has("rides"):
		rides.add_trains(piece)
	for plat: Dictionary in piece.plats:
		_make_plat(node, piece, plat, leg)
	for trap: Dictionary in piece.traps:
		if trap.has("stab"):
			_make_sticks(node, piece, trap, leg)
		elif trap.has("rolls"):
			_make_fires(node, piece, trap, leg)
		elif trap.has("flyers"):
			rides.make_flyers(node, piece, trap, leg)
		elif trap.has("signs"):
			_traps[leg].append({"trap": trap, "piece": piece, "node": node})
		elif not trap.has("balls"):
			_make_trap(node, piece, trap, leg)
	if not piece.neon:
		_make_streams(node, piece)
	match piece.kind:
		"tower": _make_tower(node, piece)
		"scaffold": _make_scaffold(node, piece)
		"torii": _make_gates(node, piece)
		"train": rides.make_line(node, piece)
		"updraft": rides.make_winds(node, piece, leg)
		"pachinko": rides.make_machine(node, piece, leg)
		"koi": rides.make_fall(node, piece)
		"ring": _make_hub(node, piece, leg)
		"movers":
			for plat: Dictionary in piece.plats:
				if piece.neon and plat.has("way"):
					ground.shunting_track(node, plat)
		"vanish":
			if piece.neon:
				for spot: Vector3 in [Vector3(3.3, 0.0, -0.9), piece.plats[piece.second].at + Vector3(2.9, 0, 0.8)]:
					ground.foot(node, spot, Vector2(1.2, 1.2))
					_make_signal(node, spot, piece.plats[0 if spot.z == -0.9 else piece.second].phase, leg)
		"start", "yard", "spring", "boss": _dress_deck(node, piece, leg)
	if piece.kind in ["steps", "movers", "beam", "drums", "scaffold", "pachinko", "updraft"]:
		_gate(node, piece)
	_line_the_road(node, piece)


# --- What you stand on ---

func _make_plat(node: Node3D, piece: Dictionary, plat: Dictionary, leg: int) -> void:
	var look: String = plat.look
	var moves: bool = plat.has("moves") or plat.has("sinks") or plat.has("blinks") or plat.has("oneway")
	var body: PhysicsBody3D = AnimatableBody3D.new() if moves else StaticBody3D.new()
	if moves:
		(body as AnimatableBody3D).sync_to_physics = false  # or it would stay behind when its leg comes up
	body.collision_mask = 0
	body.position = MonkeyRoute.where(plat, 0.0)
	body.rotation.y = plat.get("turn", 0.0)
	node.add_child(body)
	var size: Vector2 = plat.size
	if look in MonkeyRoute.DECKS:
		_make_deck(body, piece, plat, size.x)
		body.set_meta("safe", MonkeyRoute.at(piece, plat.at + Vector3(0, 0.05, size.x * 0.34)))
		return
	var round_ := look in ["leaf", "plate", "drum", "vent"]
	var thick := 0.5 if look not in ["leaf", "plate", "stripe"] else 0.24
	var shape: String = plat.get("shape", "")
	var solid := CollisionShape3D.new()
	if shape:
		_solid(body, shape, size, thick)
	elif round_:
		solid.shape = _tube_shape(size.x / 2.0, thick)
	else:
		solid.shape = BoxShape3D.new()
		(solid.shape as BoxShape3D).size = Vector3(RoadGround.VERGE * 2.0 if look == "path" else size.x, thick, size.y)
	solid.position.y = -thick / 2.0
	if shape:
		solid.free()
		solid = null
	else:
		body.add_child(solid)
	if plat.has("throws"):
		body.set_meta("throws", plat.throws)
	elif not moves:
		body.set_meta("safe", MonkeyRoute.at(piece, plat.at + Vector3(0, 0.05, size.y / 2.0 - 0.8 if look == "plank" else 0.0)))
	match look:
		"step": _look_step(body, piece.neon, size, shape)
		"stripe": _add(body, _box(), _skin("crossing"), Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(size.x, 0.16, size.y)).name = "Light"
		"leaf": _look_leaf(body, size.x)
		"raft": _look_raft(body, piece.neon, size, shape)
		"plate": _look_plate(body, size.x, plat.has("throws"))
		"paddle":
			_add(body, _box(), _raft_floor, Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(size.x, 0.2, size.y))
			_add(body, _box(), _paint(Color(0.2, 0.12, 0.08)), Vector3(0, -0.36, 0), Vector3.ZERO, Vector3(size.x * 0.9, 0.35, size.y * 0.7))
		"plank": _look_plank(body, piece.neon, size)
		"drum":
			_look_drum(body, piece.neon, size.x, plat.throws, moves)
			_drums[leg].append({"body": body, "skin": body.get_node("Skin"), "push": plat.throws, "hit": 9.0})
		"eave": _look_eave(body, piece.neon, size.x, shape)
		"board": _look_board(body, plat, moves)
		"path": _look_path(body, piece.neon, size)
		"stop": rides.look_stop(body, piece.neon, size)
		"car":
			rides.look_car(body, piece.neon, size, plat)
			body.set_meta("ride", rides.trains.size() - 2 + int(plat.track))
		"vent": rides.look_vent(body, piece.neon, size)
		"tray": rides.look_tray(body, piece.neon, size)
		"pin":
			rides.look_pin(body, piece.neon, size)
			body.set_meta("safe", MonkeyRoute.at(piece, plat.at + Vector3(0, 0.05, 0)))
		"koi": rides.look_koi(body, piece.neon, size, plat)
	if moves:
		_moving[leg].append({"body": body, "plat": plat, "solid": solid, "sunk": 0.0, "back": 0.0, "parts": body.get_node("Leaf").get_children() if look == "leaf" else [], "light": body.get_node_or_null("Light"), "flower": body.get_node_or_null("Flower"), "rope": body.get_node_or_null("Rope")})


## A platform of any shape, one wide and one high, with its top at 0.
func _prism(shape: String) -> Mesh:
	var key := "prism " + shape
	if not _shapes.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var points := MonkeyRoute.corners(shape)
		for i in points.size():
			var a := Vector3(points[i].x, 0, points[i].y) / 2.0
			var b := Vector3(points[(i + 1) % points.size()].x, 0, points[(i + 1) % points.size()].y) / 2.0
			if a.cross(b).y < 0.0:
				var held := a
				a = b
				b = held
			for corner: Vector3 in [Vector3.ZERO, b, a,  a, b, a + Vector3.DOWN,  b, b + Vector3.DOWN, a + Vector3.DOWN]:
				tool.add_vertex(corner)
		tool.generate_normals()
		_shapes[key] = tool.commit()
	return _shapes[key]


## What you feel of it under your feet.
func _solid(body: Node3D, shape: String, size: Vector2, thick: float) -> void:
	var parts: Array[PackedVector2Array] = []
	match shape:
		"cross":
			for long in 2:
				var a := Vector2(1, 0.62) if long else Vector2(0.62, 1)
				parts.append(PackedVector2Array([a, a * Vector2(1, -1), -a, a * Vector2(-1, 1)]))
		"flower":  # a slice for every petal
			for i in 5:
				var slice := PackedVector2Array([Vector2.ZERO])
				for k in 9:
					var angle := TAU * (i + k / 8.0) / 5.0 + TAU / 10.0
					slice.append(Vector2(sin(angle), cos(angle)) * MonkeyRoute.rim(shape, angle))
				parts.append(slice)
		_: parts.append(MonkeyRoute.corners(shape))
	for part in parts:
		var points := PackedVector3Array()
		for p in part:
			for y: float in [0.0, -thick]:
				points.append(Vector3(p.x * size.x / 2.0, y, p.y * size.y / 2.0))
		var solid := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = points
		solid.shape = hull
		body.add_child(solid)


func _look_step(body: Node3D, city: bool, size: Vector2, shape: String) -> void:
	if city:  # a roof
		var tall := 17.0
		_add(body, _prism(shape), _streets[_now.floor], Vector3.ZERO, Vector3.ZERO, Vector3(size.x, 0.3, size.y))
		_add(body, _prism(shape), _round_glass if shape else _glass, Vector3(0, -0.3, 0), Vector3.ZERO, Vector3(size.x * 0.94, tall, size.y * 0.94))
		var tin := _paint(Color(0.42, 0.43, 0.48))
		var nook := Vector3(size.x * (0.36 if int(_now.luck) % 2 else -0.36), 0, -size.y * 0.34)
		if shape:
			nook = Vector3(nook.x * 0.72, 0, -size.y * 0.27)
		if _now.tint % 2 and shape == "":  # cooling for somebody's kitchen, hung on the wall where you cannot trip over it
			_add(body, _box(), tin, Vector3(nook.x, -1.1, size.y * 0.55), Vector3.ZERO, Vector3(0.66, 0.5, 0.36))
			_add(body, _tube(0.2, 0.2, 0.05, 10), _paint(Color(0.1, 0.1, 0.12)), Vector3(nook.x, -1.1, size.y * 0.55 + 0.19), Vector3(90, 0, 0))
			_add(body, _tube(0.04, 0.04, 6.0, 5), tin, Vector3(nook.x + 0.24, -4.2, size.y * 0.5))
		else:
			_add(body, _tube(0.02, 0.03, 1.5, 4), tin, nook + Vector3.UP * 0.75)
			_add(body, _box(), tin, nook + Vector3.UP * 1.35, Vector3.ZERO, Vector3(0.7, 0.03, 0.03))
			_add(body, _box(), tin, nook + Vector3.UP * 1.1, Vector3.ZERO, Vector3(0.45, 0.03, 0.03))
		var trim := _paint(_neon, 1.6)
		_add(body, _prism(shape), trim, Vector3(0, -0.085, 0), Vector3.ZERO, Vector3(size.x + 0.07, 0.07, size.y + 0.07))
		return
	var rock := _paint(_rock)
	_add(body, _prism(shape), _paving[_now.floor], Vector3.ZERO, Vector3.ZERO, Vector3(size.x, 0.28, size.y))
	var least := 1.0  # where the shape is narrowest
	for i in 40:
		least = minf(least, MonkeyRoute.rim(shape, TAU * i / 40.0) if shape else 1.0)
	for i in 5:  # stacked by somebody very strong
		var thin := (0.93 - i * 0.1) * least
		_add(body, _tube(0.52, 0.46, 1.0, 7), rock, Vector3(_rng.randf_range(-0.12, 0.12), -1.9 - i * 3.0, _rng.randf_range(-0.12, 0.12)), Vector3(_rng.randf_range(-4, 4), _rng.randf() * 90.0, _rng.randf_range(-4, 4)), Vector3(size.x * thin, 3.2, size.y * thin))
	if _now.tint in [0, 3]:  # a rope that says this rock is holy
		var straw := _paint(Color(0.7, 0.6, 0.36))
		_add(body, _tube(0.56, 0.56, 0.16, 9), straw, Vector3(0, -0.75, 0), Vector3(3, 0, -3), Vector3(size.x * 0.92 * least, 1.0, size.y * 0.92 * least))
		for i in 4:
			var slip := Vector3((i - 1.5) * size.x * 0.24, -1.0, size.y * 0.53 * least)
			for k in 3:
				_add(body, _box(), _paint(Color(0.92, 0.92, 0.96), 0.25), slip + Vector3(0.06 * (k % 2), -0.17 * k, 0), Vector3(0, 0, 14 if k % 2 else -14), Vector3(0.14, 0.2, 0.02))
	for i in 5:
		var edge := Vector3(_rng.randf_range(-0.5, 0.5) * size.x, 0.02, (0.5 if i % 2 else -0.5) * size.y)
		if shape:
			var round_ := _rng.randf() * TAU
			edge = Vector3(sin(round_) * size.x, 0.04, cos(round_) * size.y) * 0.48 * MonkeyRoute.rim(shape, round_)
		_add(body, _tube(0.0, 0.035, 0.34, 3), _paint(Color(0.24, 0.42, 0.2)), edge + Vector3.UP * 0.12, Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25)))
	for i in 3:
		var turn := _rng.randf() * TAU
		_add(body, _stonework(i), rock, Vector3(sin(turn) * size.x * 0.38 * least, -1.0 - i * 0.9, cos(turn) * size.y * 0.38 * least), Vector3(0, _rng.randf() * 360.0, 0), Vector3.ONE * _rng.randf_range(0.35, 0.6))
	if _now.tint in [1, 2]:
		_add(body, _ball(), _paint(Color(0.2, 0.33, 0.17)), Vector3(size.x, 0, size.y) * 0.24 + Vector3.DOWN * 0.04, Vector3.ZERO, Vector3(0.8, 0.2, 0.6))


## A lotus leaf, wide as a table.
const SLICES := 8
const SLICE := 42.5  # degrees; the last bit stays open, as in every lily pad


func _slice() -> Mesh:
	if not _shapes.has("slice"):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var corners: Array[Vector3] = []
		for i in 4:
			var turn := deg_to_rad(SLICE * i / 3.0)
			corners.append(Vector3(sin(turn), 0, cos(turn)) * 0.5)
		for i in 3:
			var a := corners[i]
			var b := corners[i + 1]
			var under := Vector3(0.94, 1, 0.94)
			for corner: Vector3 in [Vector3.ZERO, b, a,  a + Vector3.UP * 0.07, a, b,  a + Vector3.UP * 0.07, b, b + Vector3.UP * 0.07,  # a rim that curls up
					a, b, a * under + Vector3.DOWN * 0.12,  b, b * under + Vector3.DOWN * 0.12, a * under + Vector3.DOWN * 0.12]:
				tool.add_vertex(corner)
		tool.generate_normals()
		_shapes["slice"] = tool.commit()
	return _shapes["slice"]


## A shader that is one of a kind.
func _skin(what: String) -> ShaderMaterial:
	if not _mats.has(what):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % what)
		_mats[what] = m
	return _mats[what]


func _look_leaf(body: Node3D, wide: float) -> void:
	var leaf := Node3D.new()  # in slices, so it can come apart
	leaf.name = "Leaf"
	leaf.rotation.y = _rng.randf() * TAU
	leaf.scale = Vector3(wide, 1.0, wide)
	body.add_child(leaf)
	for i in SLICES:
		_add(leaf, _slice(), _skin("leaf"), Vector3.ZERO, Vector3(0, i * SLICE, 0))
	if _rng.randf() < 0.5:
		var flower := Node3D.new()
		flower.name = "Flower"
		flower.position = Vector3(wide * 0.36, 0, -wide * 0.28)
		body.add_child(flower)
		for i in 7:
			var turn := TAU * i / 7.0
			_add(flower, _tube(0.0, 0.09, 0.34, 5), _paint(Color(1.0, 0.5, 0.65), 0.35), Vector3(sin(turn) * 0.11, 0.14, cos(turn) * 0.11), Vector3(cos(turn) * 30, 0, -sin(turn) * 30))
		_add(flower, _ball(), _paint(Color(1.0, 0.85, 0.4), 0.8), Vector3.UP * 0.1, Vector3.ZERO, Vector3.ONE * 0.14)


## Old: a carp of planks. Neon: a carriage of the last train.
func _look_raft(body: Node3D, city: bool, size: Vector2, shape: String) -> void:
	if city:
		var tin := _paint(Color(0.6, 0.63, 0.68))
		var stripe := _paint(Color(0.35, 0.85, 0.3), 0.8)
		_add(body, _box(), _paint(Color(0.35, 0.37, 0.42)), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(size.x, 0.24, size.y))
		_add(body, _box(), tin, Vector3(0, -1.35, 0), Vector3.ZERO, Vector3(size.x * 0.96, 2.3, size.y * 0.97))
		_add(body, _box(), stripe, Vector3(0, -1.85, 0), Vector3.ZERO, Vector3(size.x * 0.97, 0.22, size.y * 0.98))
		_add(body, _box(), _paint(Color(1.0, 0.92, 0.7), 0.9), Vector3(0, -1.05, 0), Vector3.ZERO, Vector3(size.x * 0.965, 0.62, size.y * 0.9))
		_add(body, _box(), _paint(Color(1.0, 0.92, 0.7), 0.9), Vector3(0, -1.05, 0), Vector3.ZERO, Vector3(size.x * 0.88, 0.62, size.y * 0.975))
		for i in 3:
			_add(body, _box(), _paint(Color(0.2, 0.2, 0.24)), Vector3((i - 1) * size.x * 0.3, 0.01, 0), Vector3.ZERO, Vector3(size.x * 0.16, 0.04, size.y * 0.5))
		return
	_add(body, _prism(shape), _raft_floor, Vector3.ZERO, Vector3.ZERO, Vector3(size.x, 0.24, size.y))
	if shape:  # somebody's bath tub, on its way somewhere
		_add(body, _tube(0.5, 0.42, 1.0, 18), _wood, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(size.x * 1.03, 0.9, size.y * 1.03))
		for high: float in [-0.2, -0.7]:
			_add(body, _tube(0.5, 0.49, 1.0, 18), _paint(Color(0.75, 0.6, 0.25)), Vector3(0, high, 0), Vector3.ZERO, Vector3(size.x * (1.09 + high * 0.1), 0.1, size.y * (1.09 + high * 0.1)))
	for i in 0 if shape else 5:
		_add(body, _tube(0.17, 0.17, 1.0, 7), _wood, Vector3((i - 2) * size.x * 0.22, -0.36, 0), Vector3(90, 0, 0), Vector3(1, size.y * 1.12, 1))
	# Two carp pull it along
	for side: float in [-1.0, 1.0]:
		var skin := _paint(Color(0.9, 0.35, 0.12) if side > 0.0 else Color(0.88, 0.85, 0.8))
		_add(body, _ball(), skin, Vector3(size.x * 0.62 * side, -0.55, 0), Vector3.ZERO, Vector3(0.6, 0.6, 1.9))
		_add(body, _tube(0.0, 0.3, 0.7, 4), skin, Vector3(size.x * 0.62 * side, -0.5, 1.15), Vector3(-90, 0, 0), Vector3(0.4, 1, 1.4))
		_add(body, _ball(), _paint(Color(0.02, 0.02, 0.02)), Vector3((size.x * 0.62 + 0.24) * side, -0.45, -0.62), Vector3.ZERO, Vector3.ONE * 0.12)


func _look_plate(body: Node3D, wide: float, hot: bool) -> void:
	var rim := _paint(Color(0.35, 1.0, 0.2) if hot else _neon if _now.tint < 4 else NEONS[0], 1.2)
	_add(body, _tube(0.5, 0.36, 1.0, 16), _paint(Color(0.86, 0.86, 0.9)), Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(wide, 0.2, wide))
	_add(body, _tube(0.5, 0.5, 1.0, 16), rim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(wide * 1.02, 0.06, wide * 1.02))
	if hot:  # wasabi, and it throws you up
		var green := _paint(Color(0.3, 0.75, 0.15), 0.35)
		for i in 3:
			_add(body, _ball(), green, Vector3(0, 0.02 + i * 0.09, 0), Vector3(0, i * 40, 0), Vector3(1.5 - i * 0.45, 0.24, 1.4 - i * 0.42))
		_add(body, _tube(0.0, 0.12, 0.22, 6), green, Vector3(0.05, 0.33, 0), Vector3(0, 0, -20))
		return
	# A bite each, out of the way at the edge
	var bite := Node3D.new()
	bite.position = Vector3(wide * 0.3, 0, -wide * 0.18)
	bite.rotation.y = _rng.randf() * TAU
	body.add_child(bite)
	var rice := _paint(Color(0.95, 0.94, 0.88))
	var weed := _paint(Color(0.03, 0.07, 0.05))
	match _rng.randi() % 4:
		0:
			_add(bite, _box(), rice, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.72, 0.24, 0.36))
			_add(bite, _box(), _paint([Color(1.0, 0.42, 0.25), Color(0.8, 0.12, 0.18)][_rng.randi() % 2]), Vector3(0, 0.29, 0), Vector3.ZERO, Vector3(0.84, 0.12, 0.4))
			for i in 3:
				_add(bite, _box(), rice, Vector3(-0.22 + i * 0.22, 0.355, 0), Vector3(0, 25, 0), Vector3(0.04, 0.01, 0.36))
		1:
			for i in 3:
				var at := Vector3(-0.3 + i * 0.3, 0.13, 0.16 * (i % 2))
				_add(bite, _tube(0.17, 0.17, 0.26, 10), weed, at)
				_add(bite, _tube(0.14, 0.14, 0.27, 10), rice, at)
				_add(bite, _tube(0.06, 0.06, 0.28, 6), _paint([Color(1.0, 0.42, 0.25), Color(0.4, 0.75, 0.25), Color(1.0, 0.8, 0.25)][i]), at)
		2:
			_add(bite, _tube(0.3, 0.3, 0.3, 10), weed, Vector3(0, 0.15, 0))
			for i in 7:
				_add(bite, _ball(), _paint(Color(1.0, 0.35, 0.08), 0.5), Vector3(sin(i * 1.05), 0, cos(i * 1.05)) * (0.18 if i else 0.0) + Vector3.UP * 0.33, Vector3.ZERO, Vector3.ONE * 0.17)
		3:
			_add(bite, _box(), rice, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.7, 0.24, 0.34))
			for i in 4:
				_add(bite, _ball(), _paint(Color(1.0, 0.5, 0.35) if i % 2 else Color(1.0, 0.85, 0.75)), Vector3(-0.26 + i * 0.17, 0.3, 0), Vector3.ZERO, Vector3(0.24, 0.2, 0.36))
			_add(bite, _tube(0.02, 0.16, 0.3, 4), _paint(Color(0.95, 0.25, 0.12)), Vector3(0.5, 0.36, 0), Vector3(0, 0, 70), Vector3(1, 1, 0.4))


func _look_plank(body: Node3D, city: bool, size: Vector2) -> void:
	if city:  # a girder between two cranes
		var steel := _paint(Color(0.75, 0.42, 0.08))
		_add(body, _box(), _paint(Color(0.2, 0.2, 0.25)), Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(size.x, 0.12, size.y))
		for side: float in [-1.0, 1.0]:
			_add(body, _box(), steel, Vector3(size.x / 2.0 * side, -0.2, 0), Vector3.ZERO, Vector3(0.12, 0.34, size.y))
		for i in 7:
			_add(body, _box(), steel, Vector3(0, -0.42, (i - 3) * size.y / 7.0), Vector3(0, 45 if i % 2 else -45, 0), Vector3(0.1, 0.1, size.x * 1.3))
		for side: float in [-1.0, 1.0]:
			_add(body, _box(), _paint(Color(1.0, 0.25, 0.2), 1.8), Vector3(size.x * 0.46 * side, 0.05, size.y * 0.47), Vector3.ZERO, Vector3(0.12, 0.12, 0.12))
			ground.foot(body, Vector3(0, -0.5, (size.y / 2.0 - 1.0) * side), Vector2(size.x * 0.9, 1.7))
		return
	_add(body, _box(), _wood_floor, Vector3(0, -0.09, 0), Vector3.ZERO, Vector3(size.x, 0.18, size.y))
	var red := _paint(RED)
	for side: float in [-1.0, 1.0]:
		_add(body, _box(), red, Vector3(size.x / 2.0 * side, -0.2, 0), Vector3.ZERO, Vector3(0.14, 0.26, size.y))
		for end: float in [-1.0, 1.0]:
			_add(body, _tube(0.09, 0.09, 1.0, 7), red, Vector3((size.x / 2.0 + 0.08) * side, 0.24, size.y * 0.48 * end))
			_add(body, _ball(), _paint(Color(0.85, 0.6, 0.2)), Vector3((size.x / 2.0 + 0.08) * side, 0.8, size.y * 0.48 * end), Vector3.ZERO, Vector3.ONE * 0.24)
	for i in 6:  # a feast, once
		var part := (i + 0.5) / 6.0
		var sag := 1.9 - 1.3 * sin(PI * part)
		var side := size.x / 2.0 + 0.75
		_add(body, _box(), _paint(Color(0.1, 0.08, 0.08)), Vector3(side, 1.55 + sag * 0.6, (part - 0.5) * size.y), Vector3(rad_to_deg(atan(1.3 * 0.6 * PI * cos(PI * part) / size.y)), 0, 0), Vector3(0.025, 0.025, size.y / 6.0 + 0.1))
		_paper_lantern(body, Vector3(side, 1.53 + sag * 0.6, (part - 0.5) * size.y), 0.55, false)
	for end: float in [-1.0, 1.0]:
		_add(body, _tube(0.05, 0.07, 3.6, 5), red, Vector3(size.x / 2.0 + 0.75, 1.1, size.y * 0.5 * end))
	for end: float in [-1.0, 1.0]:
		_add(body, _box(), red, Vector3(size.x / 4.0 + 0.42, -0.42, size.y * 0.5 * end), Vector3.ZERO, Vector3(size.x / 2.0 + 0.9, 0.16, 0.16))  # holds up the lanterns
		ground.foot(body, Vector3(0, -0.3, (size.y / 2.0 - 0.95) * end), Vector2(size.x * 0.95, 1.7))


func _look_drum(body: Node3D, city: bool, wide: float, push: float, flies: bool) -> void:
	var strong := inverse_lerp(9.0, 13.2, push)
	var skin := Node3D.new()  # what gives when you land on it
	skin.name = "Skin"
	body.add_child(skin)
	if city:  # a loudspeaker on its back; the redder, the harder
		var glow := Color(0.15, 0.75, 1.0).lerp(Color(1.0, 0.12, 0.45), strong)
		var tall := 1.1 + 1.5 * strong
		_add(body, _box(), _paint(Color(0.07, 0.07, 0.09)), Vector3(0, -0.05 - tall / 2.0, 0), Vector3.ZERO, Vector3(wide * 1.05, tall, wide * 1.05))
		_add(body, _tube(0.5, 0.5, 1.0, 18), _paint(glow, 1.4), Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(wide, 0.06, wide))
		_add(skin, _tube(0.46, 0.46, 1.0, 18), _paint(Color(0.16, 0.16, 0.2)), Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(wide, 0.07, wide))
		_add(skin, _tube(0.33, 0.33, 1.0, 18), _paint(Color(0.09, 0.09, 0.12)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(wide, 0.06, wide))
		_add(skin, _ball(), _paint(Color(0.3, 0.3, 0.36)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(wide * 0.36, 0.3, wide * 0.36))
		for side: float in [-1.0, 1.0]:  # little ones in front, for the high notes
			_add(body, _tube(0.5, 0.5, 1.0, 12), _paint(glow, 1.0), Vector3(wide * 0.27 * side, -0.05 - tall * 0.5, wide * 0.53), Vector3(90, 0, 0), Vector3(wide * 0.36, 0.05, wide * 0.36))
			_add(body, _tube(0.5, 0.5, 1.0, 12), _paint(Color(0.16, 0.16, 0.2)), Vector3(wide * 0.27 * side, -0.05 - tall * 0.5, wide * 0.54), Vector3(90, 0, 0), Vector3(wide * 0.3, 0.06, wide * 0.3))
		if flies:  # four propellers hold it up
			var lamp := _paint(Color(0.4, 1.0, 0.35), 2.0)
			for i in 4:
				var corner := Vector3(wide * (0.86 if i % 2 else -0.86), -0.45, wide * (0.86 if i < 2 else -0.86))
				_add(body, _tube(0.05, 0.05, 1.0, 5), _paint(Color(0.5, 0.52, 0.58)), corner * Vector3(0.75, 1, 0.75), Vector3(0, rad_to_deg(atan2(corner.x, corner.z)), 0) + Vector3(90, 0, 0), Vector3(1, wide * 0.62, 1))
				_add(body, _tube(0.11, 0.14, 0.3, 7), _paint(Color(0.16, 0.16, 0.2)), corner)
				_add(body, _ball(), lamp, corner + Vector3.DOWN * 0.2, Vector3.ZERO, Vector3.ONE * 0.14)
				var blades := Propeller.new()
				blades.position = corner + Vector3.UP * 0.2
				body.add_child(blades)
				for k in 2:
					_add(blades, _box(), _paint(Color(0.7, 0.72, 0.8)), Vector3.ZERO, Vector3(8 if k else -8, 0, 0), Vector3(1.15, 0.025, 0.1))
			_add(body, _tube(0.5, 0.2, 1.0, 14), _paint(glow, 0.7), Vector3(0, -0.2 - tall, 0), Vector3.ZERO, Vector3(wide * 0.6, 0.25, wide * 0.6))
			return
		_add(body, _box(), _glass, Vector3(0, -tall - 8.0, 0), Vector3.ZERO, Vector3(wide * 0.9, 16.0, wide * 0.9))
		return
	var barrel := _paint(Color(0.42, 0.13, 0.07).lerp(Color(0.1, 0.09, 0.1), strong))
	var deep := 0.7 + 0.7 * strong
	_add(skin, _tube(0.5, 0.5, 1.0, 16), _paint(Color(0.85, 0.76, 0.58)), Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(wide, 0.08, wide))
	_add(body, _tube(0.53, 0.6, 1.0, 16), barrel, Vector3(0, -0.08 - deep / 2.0, 0), Vector3.ZERO, Vector3(wide, deep, wide))
	_add(body, _tube(0.6, 0.5, 1.0, 16), barrel, Vector3(0, -0.08 - deep * 1.5, 0), Vector3.ZERO, Vector3(wide, deep, wide))
	for i in 12:
		var turn := TAU * i / 12.0
		_add(body, _ball(), _paint(Color(0.7, 0.55, 0.25)), Vector3(sin(turn), -0.14 / (wide * 0.53), cos(turn)) * wide * 0.53, Vector3.ZERO, Vector3.ONE * 0.13)
	for i in 3:  # three swirls, as on every one of them
		var turn := TAU * i / 3.0
		_add(skin, _ball(), _paint(Color(0.1, 0.08, 0.08).lerp(Color(0.65, 0.08, 0.05), strong)), Vector3(sin(turn), 0.0, cos(turn)) * wide * 0.125, Vector3(0, rad_to_deg(turn) + 60, 0), Vector3(wide * 0.26, 0.02, wide * 0.14))
	if flies:  # on a little cloud of its own
		for i in 9:
			var turn := TAU * i / 8.0
			var out := Vector3(sin(turn), 0, cos(turn)) * wide * 0.42 if i < 8 else Vector3.DOWN * 0.2
			var puff := wide * _rng.randf_range(0.5, 0.72)
			_add(body, _ball(), _paint(Color(0.78, 0.82, 0.95) if i % 2 else Color(0.62, 0.66, 0.85), 0.18), out + Vector3.DOWN * (deep * 2.0 + 0.1), Vector3.ZERO, Vector3(puff, puff * 0.62, puff))
		for i in 3:  # with a tail
			_add(body, _ball(), _paint(Color(0.62, 0.66, 0.85), 0.18), Vector3(0.12 * i, -deep * 2.0 - 0.1, wide * (0.75 + i * 0.24)), Vector3.ZERO, Vector3(0.9, 0.55, 0.8) * (1.0 - i * 0.27))
		return
	_add(body, _tube(0.5, 0.35, 1.0, 7), _paint(Color(0.25, 0.27, 0.31)), Vector3(0, -deep * 2.0 - 7.5, 0), Vector3.ZERO, Vector3(wide * 1.1, 15.0, wide * 1.1))


class Propeller extends Node3D:
	func _process(delta: float) -> void:
		rotation.y += delta * 31.0


## Somebody landed on the drum here. One that moves may be a little further on by now.
func thump(where: Vector3) -> void:
	for i in range(_from, _to + 1):
		for one: Dictionary in _drums[i]:
			if one.body.global_position.distance_to(where) < 1.3:
				one.hit = 0.0


func _look_eave(body: Node3D, city: bool, wide: float, shape: String) -> void:
	ground.bracket(body, city, 1.75)
	if city:  # an advertisement, seen from above
		var color := _neon
		if shape:  # a bottle cap, or a badge
			_add(body, _prism(shape), _paint(Color(0.12, 0.12, 0.16)), Vector3.ZERO, Vector3.ZERO, Vector3(wide, 0.24, wide))
			_add(body, _prism(shape), _paint(color, 1.5), Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(wide * 1.05, 0.1, wide * 1.05))
			_add(body, _prism(shape), _paint(color, 0.5), Vector3(0, 0.012, 0), Vector3.ZERO, Vector3(wide * 0.78, 0.02, wide * 0.78))
			_add(body, _prism(shape), _paint(Color(0.12, 0.12, 0.16)), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(wide * 0.68, 0.02, wide * 0.68))
			return
		_add(body, _box(), _paint(Color(0.12, 0.12, 0.16)), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(wide, 0.24, wide))
		_add(body, _box(), _paint(color, 1.5), Vector3(0, -0.12, wide / 2.0), Vector3.ZERO, Vector3(wide * 1.02, 0.12, 0.08))
		for side: float in [-1.0, 1.0]:  # so you see where it ends
			_add(body, _box(), _paint(color, 1.5), Vector3((wide / 2.0 - 0.06) * side, 0.0, 0), Vector3.ZERO, Vector3(0.07, 0.03, wide))
		_add(body, _box(), _paint(color, 1.5), Vector3(0, 0.0, 0.06 - wide / 2.0), Vector3.ZERO, Vector3(wide, 0.03, 0.07))
		if _rng.randf() < 0.55:
			_sign(body, Vector3(0, -0.3, wide / 2.0 - 0.12), 0.0, WORDS[_rng.randi() % WORDS.size()], color, 0.5)
		return
	_add(body, _prism(shape), _tiles, Vector3.ZERO, Vector3.ZERO, Vector3(wide, 0.18, wide))
	_add(body, _box(), _paint(RED), Vector3(0, -0.27, 0), Vector3.ZERO, Vector3(wide * 0.8, 0.2, wide * 0.9))
	for side: float in ([] if shape else [-1.0, 1.0]):
		_add(body, _tube(0.0, 0.12, 0.42, 4), _tiles, Vector3(wide * 0.46 * side, 0.06, wide * 0.46), Vector3(40, 0, -25 * side))
	if _rng.randf() < 0.4:
		_paper_lantern(body, Vector3(wide * 0.34, -0.4, wide * 0.36), 0.8, false)


const HOIST := 3.4  # how far above its highest point a hoist hangs


## A cane from here to there.
func _cane(parent: Node3D, from: Vector3, to: Vector3, thick := 1.0) -> void:
	var m := _add(parent, _tube(0.065, 0.075, 1.0, 6), _canes[_now.tint], Vector3.ZERO)
	var up := (to - from).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	m.transform = Transform3D(Basis(side * thick, up * from.distance_to(to), side.cross(up) * thick), (from + to) / 2.0)


## Where two canes cross somebody tied them together.
func _knot(parent: Node3D, at: Vector3) -> void:
	_add(parent, _tube(0.12, 0.12, 0.16, 6), _paint(Color(0.12, 0.1, 0.1)), at, Vector3(0, 0, 45))


func _look_board(body: Node3D, plat: Dictionary, hoist: bool) -> void:
	var size: Vector2 = plat.size
	var half := size / 2.0
	_add(body, _box(), _cane_floors[_now.tint], Vector3(0, -0.07, 0), Vector3.ZERO, Vector3(size.x, 0.14, size.y))
	for end: float in [-1.0, 1.0]:
		_cane(body, Vector3(-half.x - 0.3, -0.2, half.y * 0.8 * end), Vector3(half.x + 0.3, -0.2, half.y * 0.8 * end), 1.1)
		_cane(body, Vector3(half.x * end, -0.12, -half.y - 0.25), Vector3(half.x * end, -0.12, half.y + 0.25), 1.1)
	var twine := _paint(Color(0.5, 0.42, 0.26))
	if hoist:
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				var foot := Vector3(half.x * x, -0.1, half.y * z)
				var top := Vector3(0, 2.3, 0)
				var way := top - foot
				var line := _add(body, _tube(0.022, 0.022, 1.0, 4), twine, (foot + top) / 2.0)
				line.basis = Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3(1, way.length(), 1))
				_knot(body, foot)
		_add(body, _tube(0.03, 0.03, 1.0, 5), twine, Vector3.UP * 2.5).name = "Rope"
		return
	for x: float in [-1.0, 1.0]:  # what it stands on; on the outside it goes on up
		for z: float in [-1.0, 1.0]:
			var foot := Vector3((half.x + 0.12) * x, 0, half.y * 0.8 * z)
			var up: bool = signf(plat.at.x) == x or absf(plat.at.x) < 0.1 and size.x > 4.0
			_cane(body, Vector3(foot.x, ground.roof_at(_now, plat.at.z + foot.z) - plat.at.y - 0.1, foot.z), foot + Vector3.UP * (2.6 if up else -0.05), 1.15)
			_knot(body, foot + Vector3.DOWN * 0.2)
	for y: float in [-2.2, -4.6]:
		_cane(body, Vector3(-half.x - 0.4, y, half.y * 0.8), Vector3(half.x + 0.4, y, half.y * 0.8))
		_cane(body, Vector3(-half.x - 0.12, y, -half.y - 0.1), Vector3(-half.x - 0.12, y, half.y + 0.1))
	_cane(body, Vector3(-half.x - 0.12, -4.6, half.y * 0.8 + 0.1), Vector3(half.x + 0.12, -0.3, half.y * 0.8 + 0.1), 0.8)
	if absf(plat.at.x) > 0.1:  # a rail on the outside
		var out := (half.x + 0.12) * signf(plat.at.x)
		_cane(body, Vector3(out, 1.05, -half.y - 0.2), Vector3(out, 1.05, half.y + 0.2), 0.9)
		for z: float in [-1.0, 1.0]:
			_knot(body, Vector3(out, 1.05, half.y * 0.8 * z))


## The frame round it all, with cloth on it against the dust, and the pulleys.
func _make_scaffold(node: Node3D, piece: Dictionary) -> void:
	var plats: Array = piece.plats
	var frame := ground.roofs(piece)
	var bays: int = frame.bays
	var step: float = frame.step
	var heights: Array[float] = frame.heights
	ground.under_scaffold(node, piece)
	var cloth_side := 1.0 if int(piece.luck) % 2 else -1.0
	var cloth := _paint(Color(0.1, 0.5, 0.28) if piece.neon else Color(0.72, 0.64, 0.46), 0.12 if piece.neon else 0.03)
	for side: float in [-1.0, 1.0]:
		for i in bays + 1:
			var foot := Vector3(3.7 * side, heights[i], step * i)
			_cane(node, foot + Vector3.DOWN * (RoadGround.ROOF + 0.1), foot + Vector3.UP * _rng.randf_range(3.6, 4.6), 1.35)
			if i == bays:
				break
			var next := Vector3(3.7 * side, heights[i], step * (i + 1))
			for y: float in [2.6, -0.4, -3.4]:
				_cane(node, foot + Vector3(0, y, 0.35), next + Vector3(0, y, -0.35), 1.1)
				_knot(node, foot + Vector3.UP * y)
				_knot(node, next + Vector3.UP * y)
			_cane(node, foot + Vector3(0.1 * side, -3.4, 0), next + Vector3(0.1 * side, 2.6, 0) if i % 2 else next + Vector3(0.1 * side, -0.4, 0), 0.9)
			if side == cloth_side and _rng.randf() < 0.75:
				_add(node, _box(), cloth, (foot + next) / 2.0 + Vector3(0.16 * side, 1.05, 0), Vector3(0, 0, _rng.randf_range(-3, 3)), Vector3(0.03, 3.0, absf(step) * 0.94))
			elif _rng.randf() < 0.5:
				if piece.neon:  # a lamp for the night shift
					_add(node, _ball(), _paint(Color(1.0, 0.9, 0.65), 2.2), foot + Vector3(-0.2 * side, 2.3, 0), Vector3.ZERO, Vector3.ONE * 0.26)
					_add(node, _tube(0.05, 0.2, 0.18, 8), _paint(Color(0.9, 0.5, 0.1)), foot + Vector3(-0.2 * side, 2.48, 0))
				else:
					_paper_lantern(node, foot + Vector3(-0.25 * side, 2.0, 0), 0.7, false)
	for i in range(1, bays + 1, 2):  # and across, high over your head
		_cane(node, Vector3(-4.1, heights[i] + 4.2, step * i), Vector3(4.1, heights[i] + 4.2, step * i), 1.2)
	_glow_light(node, Vector3(0, heights[bays / 2] + 3.4, step * (bays / 2)), Color(1.0, 0.75, 0.45), 2.6, 11.0)
	for plat: Dictionary in plats:
		if plat.has("moves"):
			var top: Vector3 = plat.at + Vector3.UP * (plat.high + HOIST)
			_cane(node, top + Vector3(-4.1, 0.12, 0), top + Vector3(4.1, 0.12, 0), 1.6)
			_add(node, _tube(0.26, 0.26, 0.14, 12), _paint(Color(0.3, 0.2, 0.12)), top + Vector3.DOWN * 0.1, Vector3(90, 0, 0))
			for side: float in [-1.0, 1.0]:
				_cane(node, top + Vector3(3.7 * side, 0.6, 0), top + Vector3(3.7 * side, -20.0, 0), 1.35)
				_knot(node, top + Vector3(3.7 * side, 0.12, 0))


# --- Decks ---

func _make_deck(body: Node3D, piece: Dictionary, plat: Dictionary, wide: float) -> void:
	var kind: String = plat.look
	var shape: String = plat.get("shape", "")
	var skin: Material = _tarmac(kind != "boss") if piece.neon and kind != "spring" else _wood_floor if kind == "start" else _paving[piece.floor]
	var thick := 1.2
	var bays: Array[Vector2] = []
	var parts: Array[Rect2] = [Rect2(-wide / 2.0, -wide / 2.0, wide, wide)]
	if kind == "spring":  # all round the pool
		var a := Vector2(POOL.x - POOL_HALF, POOL.z - POOL_HALF)
		var b := Vector2(POOL.x + POOL_HALF, POOL.z + POOL_HALF)
		var h := wide / 2.0
		parts = [Rect2(-h, -h, wide, a.y + h), Rect2(-h, b.y, wide, h - b.y), Rect2(-h, a.y, a.x + h, b.y - a.y), Rect2(b.x, a.y, h - b.x, b.y - a.y)]
		_slab(body, _paint(Color(0.2, 0.22, 0.25)), Vector3(POOL.x, -POOL_DEEP, POOL.z), Vector3(POOL_HALF * 2.0, 0.3, POOL_HALF * 2.0))
		for side: float in [-1.0, 1.0]:  # a place to sit on both sides
			var bay := StaticBody3D.new()
			bay.collision_mask = 0
			bay.position = Vector3((h + 1.4) * side, -0.01, _rng.randf_range(-2.5, 2.5))
			body.add_child(bay)
			bays.append(Vector2(bay.position.x, bay.position.z))
			_solid(bay, "round", Vector2(6.4, 6.4), thick)
			_add(bay, _prism("round"), skin, Vector3.ZERO, Vector3.ZERO, Vector3(6.4, thick, 6.4))
			bay.set_meta("safe", MonkeyRoute.at(piece, plat.at + Vector3(0, 0.05, wide * 0.34)))
	if shape:
		_solid(body, shape, plat.size, thick)
		_add(body, _prism(shape), skin, Vector3.ZERO, Vector3.ZERO, Vector3(wide, thick, wide))
		parts.clear()
	for part in parts:
		var centre := part.get_center()
		_slab(body, skin, Vector3(centre.x, 0, centre.y), Vector3(part.size.x, thick, part.size.y))
	_kerb(body, _outline(shape, wide, bays), "wood" if skin == _wood_floor else "city" if piece.neon and kind != "spring" else "stone")
	if piece.neon:
		_add(body, _prism(shape), _round_glass if shape else _glass, Vector3(0, -thick, 0), Vector3.ZERO, Vector3(wide * 0.95, 22.0, wide * 0.95))
	else:
		var rock := _paint(Color(0.23, 0.25, 0.29))
		var down := -thick
		for i in 6:  # a cliff that gets thinner; never wider than the floor, or it looks like you can stand on it
			var tall := 1.6 + i * 0.9
			var part := 0.94 - i * 0.1 - 0.05 * (i % 2)
			_add(body, _prism(shape), rock, Vector3(0, down, 0), Vector3.ZERO, Vector3(wide * part, tall + 0.4, wide * part))
			down -= tall
		for i in 14:
			var turn := TAU * i / 14.0
			var out := Vector3(sin(turn), 0, cos(turn)) * (MonkeyRoute.rim(shape, turn) * wide * 0.47 - 0.8)
			_add(body, _stonework(i % 3), rock, out + Vector3.DOWN * _rng.randf_range(2.0, 3.4), Vector3(_rng.randf() * 90, _rng.randf() * 360, 0), Vector3.ONE * _rng.randf_range(0.8, 1.4))


func _tarmac(lanes: bool) -> ShaderMaterial:
	var key := "tarmac %s" % lanes
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/asphalt.gdshader")
		m.set_shader_parameter("lanes", lanes)
		_mats[key] = m
	return _mats[key]


## Once round a deck, and round the bays at the sides of it.
func _outline(shape: String, wide: float, bays: Array[Vector2]) -> PackedVector2Array:
	var out := PackedVector2Array()
	var h := wide / 2.0
	if shape:
		for p in MonkeyRoute.corners(shape):
			out.append(p * h)
		return out
	for side: float in [1.0, -1.0]:
		out.append(Vector2(h, -h) * side)
		for bay in bays:
			if signf(bay.x) == side:
				var from := acos((h - absf(bay.x)) / BAY)  # where the circle leaves the edge
				for i in 17:
					var turn := lerpf(-from, from, i / 16.0)
					out.append(bay + Vector2(cos(turn), sin(turn)) * BAY * side)
		out.append(Vector2(h, h) * side)
	return out


## A border of separate stones: you see where the floor ends, and it is as solid as it looks. Low on the inside, so you can
## walk up on it from anywhere.
func _kerb(body: Node3D, line: PackedVector2Array, kind: String) -> void:
	var many := line.size()
	var area := 0.0
	for i in many:
		area += line[i].cross(line[(i + 1) % many])
	if area > 0.0:  # always the same way round, or the stones are inside out
		line.reverse()
		area = -area
	# Four lines round the deck: outside, the top from there to there, and where it meets the floor
	var rails: Array[PackedVector2Array] = []
	for off: float in KERB_OFFS:
		var rail := PackedVector2Array()
		for i in many:
			var a := (line[i] - line[(i - 1 + many) % many]).normalized()
			var b := (line[(i + 1) % many] - line[i]).normalized()
			var out_ := (a + b).normalized().orthogonal() * signf(area)  # away from the middle
			if out_.dot(b.orthogonal() * signf(area)) < 0.0:
				out_ = -out_
			rail.append(line[i] - out_ * off / maxf(0.45, out_.dot(b.orthogonal() * signf(area))))
		rails.append(rail)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var count := 0
	for i in many:
		var next := (i + 1) % many
		var long := line[i].distance_to(line[next])
		var hull := PackedVector3Array()
		for end: int in [i, next]:
			hull.append_array([_up(rails[0][end], -KERB_DEEP), _up(rails[0][end], KERB_HIGH), _up(rails[1][end], KERB_HIGH), _up(rails[2][end], 0.0), _up(rails[2][end], -KERB_DEEP)])
		var solid := CollisionShape3D.new()
		var stone := ConvexPolygonShape3D.new()
		stone.points = hull
		solid.shape = stone
		body.add_child(solid)
		var stones := maxi(1, roundi(long / (1.15 if kind == "city" else 2.6 if kind == "wood" else 0.95)))
		for k in stones:
			count += 1
			var from := (k + 0.014) / stones
			var to := (k + 0.986) / stones
			var middle := line[i].lerp(line[next], (k + 0.5) / stones)
			var color := Color(0.4, 0.41, 0.46)
			var rough := 0.0
			match kind:
				"city":
					if absf(middle.x) < 2.3 and absf(middle.y) > absf(middle.x):  # mind the step
						color = Color(0.78, 0.58, 0.08)
				"wood":
					color = Color(0.27, 0.12, 0.08)
				_:
					color = Color(0.45, 0.46, 0.47)
					rough = 0.022
					if _rng.randf() < 0.22:
						color = Color(0.3, 0.38, 0.27)
			color *= _rng.randf_range(0.86, 1.12)
			var top := KERB_HIGH + _rng.randf_range(-rough, rough)
			var ends: Array[PackedVector3Array] = []
			for part: float in [from, to]:
				var ring := PackedVector3Array()
				for spot: Array in [[0, -KERB_DEEP], [0, top - 0.03], [3, top], [1, top], [2, -0.01]]:
					ring.append(_up(rails[spot[0]][i].lerp(rails[spot[0]][next], part), spot[1]))
				ends.append(ring)
			tool.set_color(color)
			for q in 4:
				_quad(tool, ends[0][q], ends[0][q + 1], ends[1][q + 1], ends[1][q])
			for e in 2:  # its ends
				var ring := ends[e]
				_quad(tool, ring[0], ring[1], ring[2], ring[3], e == 0)
				_quad(tool, ring[0], ring[3], ring[4], ring[4], e == 0)
			_quad(tool, ends[1][0], ends[0][0], ends[0][0] - (ends[0][0] - ends[0][4]) * Vector3(1, 0, 1), ends[1][0] - (ends[1][0] - ends[1][4]) * Vector3(1, 0, 1))  # and under it
	tool.generate_normals()
	_add(body, tool.commit(), _skin("kerb"), Vector3.ZERO).name = "Kerb"


func _up(at: Vector2, y: float) -> Vector3:
	return Vector3(at.x, y, at.y)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, turned := false) -> void:
	for corner: Vector3 in ([a, c, b, a, d, c] if turned else [a, b, c, a, c, d]):
		tool.add_vertex(corner)


## "top" is the middle of the top of it.
func _slab(body: Node3D, skin: Material, top: Vector3, size: Vector3) -> void:
	_add(body, _box(), skin, top + Vector3.DOWN * size.y / 2.0, Vector3.ZERO, size)
	var solid := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	solid.shape = box
	solid.position = top + Vector3.DOWN * size.y / 2.0
	body.add_child(solid)


## Somewhere near a corner of a deck, or where the corner would have been.
func _corner(plat: Dictionary, x: float, z: float, inset: float) -> Vector3:
	return Vector3(x, 0, z) * (MonkeyRoute.rim(plat.get("shape", ""), atan2(x, z)) * plat.size.x / 2.0 / sqrt(2.0) - inset)


## How far to the side a deck goes at this depth.
func _side(plat: Dictionary, z: float) -> float:
	var x: float = plat.size.x * 0.6
	while x > 0.0 and MonkeyRoute.outside(plat, Vector3(x, 0, z)) > 0.0:
		x -= 0.05
	return x


func _dress_deck(node: Node3D, piece: Dictionary, leg: int) -> void:
	var deck := Node3D.new()
	deck.position = piece.plats[0].at
	node.add_child(deck)
	var plat: Dictionary = piece.plats[0]
	var half: float = plat.size.x / 2.0
	var camp := Node3D.new()  # what a camp adds
	match piece.kind:
		"spring":
			_make_spring(deck, half)
			_light_up(camp, Vector3(half - 1.0, 0, -half + 1.0))
		"start":
			_torii(deck, Vector3(0, 0, -half + 0.7), 1.0)
			if piece.neon:
				_zebra(deck, Vector3(0, 0, half * 0.2), 0.0, 8)
				ground.cover(deck, Vector3(1.5, 0, -half * 0.3), 1, true)
				ground.road_sign(deck, Vector3(-half + 0.8, 0, half * 0.55), 0.4, ["walk"])
				_glow_light(deck, Vector3(-half * 0.4, 3.5, 0), Color(1.0, 0.5, 0.75), 2.4, 9.0)
			_ornament(deck, piece.neon, _corner(plat, -1, -1, 1.1), 0)
			_monkey(deck, Vector3(-half + 1.1, 0.42, 0.6), "sit", "hat", -70.0, 1.25, true)
		"yard":
			for i in 4:
				_ornament(deck, piece.neon, _corner(plat, 1 if i % 2 else -1, 1 if i < 2 else -1, 1.2), i)
			if piece.neon:
				_zebra(deck, Vector3(0, 0, half - 2.4), 0.0, 6)
				ground.street(deck, plat, half, leg)
		"boss":
			_boss_deck(deck, piece.neon, half, plat, road.bosses[leg] != "gasha")
			if piece.neon:
				ground.scramble(deck, plat, half, leg)
			_monkey(camp, _corner(plat, -1, -1, 1.4) + Vector3(0, 0.45, 0.6), "sit", "hat", -120.0, 1.3, true)
			_monkey(camp, _corner(plat, -1, -1, 1.4) + Vector3(1.3, 0.45, 0), "groom", "", -200.0, 1.0, true)
			_light_up(camp, _corner(plat, 1, -1, 1.5))
	if leg == road.legs.size() - 1:  # the top: everyone comes to see the sun rise
		for i in 6:
			_monkey(camp, Vector3(-4.6 + i * 1.75, 0.4, -half + 1.0), ["sit", "groom", "sit", "sit", "groom", "sit"][i], ["", "snow", "towel", "", "hat", ""][i], 0.0, [1.2, 1.0, 1.4, 0.7, 1.1, 1.0][i], true)
	deck.add_child(camp)
	camp.visible = false
	_camps[leg] = camp


## A camp from now on: its fire burns, and the monkeys have moved in.
func make_camp(leg: int) -> void:
	var camp := _camps[leg]
	if camp and not camp.visible:
		camp.visible = true
		camp.scale = Vector3(1, 0.05, 1)
		if camp.is_inside_tree():
			camp.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(camp, "scale", Vector3.ONE, 0.6)
		else:
			camp.scale = Vector3.ONE


func _light_up(camp: Node3D, at: Vector3) -> void:
	for i in 5:
		_add(camp, _stonework(i % 3), _paint(Color(0.3, 0.3, 0.34)), at + Vector3(sin(i * 1.26) * 0.5, 0.1, cos(i * 1.26) * 0.5), Vector3(0, i * 70, 0), Vector3.ONE * 0.34)
	var fire := SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), SpellLooks.FIRE, 26, 0.6, 0.3, 0.6, 1.8, Vector3(0, 2.0, 0)), 0.3, 20.0)
	fire.position = at + Vector3.UP * 0.2
	camp.add_child(fire)
	_glow_light(camp, at + Vector3.UP * 1.0, Color(1.0, 0.6, 0.25), 3.0, 8.0)


## Jigokudani: snow, steam, and monkeys who were here first.
func _make_spring(deck: Node3D, half: float) -> void:
	var snow := _paint(Color(0.8, 0.87, 0.96))
	var rock := _paint(Color(0.24, 0.25, 0.29))
	for i in 22:  # drifts, off the ways you walk
		var turn := TAU * i / 22.0
		var out := Vector3(clampf(sin(turn) * 1.4, -1, 1), 0, clampf(cos(turn) * 1.4, -1, 1)) * (half - 0.5)
		if absf(out.x) > 2.2:
			_add(deck, _ball(), snow, out + Vector3.DOWN * 0.08, Vector3(0, _rng.randf() * 360, 0), Vector3(_rng.randf_range(1.6, 2.8), _rng.randf_range(0.4, 0.8), _rng.randf_range(1.2, 2.0)))
	var water := _add(deck, _box(), _pool_water(), Vector3(POOL.x, WATER - 0.05, POOL.z), Vector3.ZERO, Vector3(POOL_HALF * 2.0, 0.1, POOL_HALF * 2.0))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 26:  # its rim
		var turn := TAU * i / 26.0
		var out := Vector3(clampf(sin(turn) * 1.42, -1, 1), 0, clampf(cos(turn) * 1.42, -1, 1)) * (POOL_HALF + 0.12)
		var size := _rng.randf_range(0.3, 0.52)
		_add(deck, _stonework(i % 3), rock, POOL + out + Vector3.DOWN * 0.06, Vector3(_rng.randf() * 60, _rng.randf() * 360, 0), Vector3(size, size * 0.55, size))
		if i % 2:
			_add(deck, _ball(), snow, POOL + out + Vector3.UP * size * 0.14, Vector3.ZERO, Vector3(size * 1.5, 0.16, size * 1.3))
	# The rock the water comes out of, and a pipe
	var back := POOL + Vector3(-POOL_HALF - 0.9, 0, -0.6)
	for i in 5:
		var at := back + Vector3(_rng.randf_range(-0.3, 0.4), 0.3 + i * 0.28, (i - 2) * 0.8)
		_add(deck, _stonework(i % 3), rock, at, Vector3(_rng.randf() * 40, _rng.randf() * 360, 0), Vector3.ONE * _rng.randf_range(0.6, 0.9))
		_add(deck, _ball(), snow, at + Vector3.UP * 0.55, Vector3.ZERO, Vector3(1.0, 0.3, 0.9))
	_collider(deck, _tube_shape(0.9, 2.4), back + Vector3(0, 0.6, 0))
	_add(deck, _tube(0.09, 0.09, 1.7, 7), _paint(Color(0.42, 0.45, 0.2)), POOL + Vector3(-POOL_HALF - 0.1, 0.62, -0.6), Vector3(0, 0, 75))
	var spout := SpellLooks._spray(SpellLooks._ball(), [Color(0.8, 0.95, 1.0), Color(0.5, 0.75, 0.9)], 24, 0.4, 0.07, 0.5, 0.8, Vector3(0, -8, 0))
	spout.position = POOL + Vector3(-POOL_HALF + 0.72, 0.42, -0.6)
	spout.direction = Vector3.RIGHT
	spout.spread = 6.0
	deck.add_child(spout)
	var steam := SpellLooks._spray(SpellLooks._ball(), [Color(0.85, 0.92, 1.0, 0.0), Color(0.85, 0.92, 1.0, 0.045), Color(0.85, 0.92, 1.0, 0.0)], 40, 3.4, 0.55, 0.2, 0.6, Vector3(0.05, 0.12, 0), true)
	steam.direction = Vector3.UP
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(POOL_HALF * 0.9, 0.05, POOL_HALF * 0.9)
	steam.position = POOL + Vector3.UP * 0.1
	steam.preprocess = 3.0
	deck.add_child(steam)
	var flakes := SpellLooks._spray(SpellLooks._ball(), [Color(0.95, 0.98, 1.05), Color(0.85, 0.92, 1.0)], 110, 6.0, 0.045, 0.1, 0.4, Vector3(0.05, -0.1, 0.02))
	flakes.direction = Vector3.DOWN
	flakes.initial_velocity_min = 0.9
	flakes.initial_velocity_max = 1.4
	flakes.spread = 14.0
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(half + 3.0, 0.2, half + 3.0)
	flakes.position.y = 7.0
	flakes.preprocess = 6.0
	deck.add_child(flakes)
	# The bathers. Seats are half a metre under water.
	var deep := WATER - 0.5
	for bather: Array in [[Vector3(-2.2, deep, -1.9), "soak", "towel", 215.0, 1.15], [Vector3(-0.9, deep, -2.3), "soak", "snow", 185.0, 1.0], [Vector3(2.2, deep, -1.7), "soak", "", 130.0, 1.2],
			[Vector3(2.3, deep, -0.6), "soak", "snow", 95.0, 0.75], [Vector3(-2.2, deep, 1.6), "soak", "", -40.0, 0.95]]:
		_monkey(deck, POOL + bather[0], bather[1], bather[2], bather[3], bather[4], false)
	_monkey(deck, POOL + Vector3(0.7, 0.34, -POOL_HALF - 0.35), "sit", "snow", 180.0, 1.1, true)
	_monkey(deck, POOL + Vector3(1.5, 0.34, -POOL_HALF - 0.95), "groom", "", 65.0, 0.95, true)
	_monkey(deck, Vector3(half - 1.5, 0.45, half - 1.9), "sit", "towel", 40.0, 1.3, true)
	for side: float in [-1.0, 1.0]:  # the curtain says: hot water
		_add(deck, _tube(0.09, 0.11, 2.9, 7), _wood, Vector3(1.9 * side, 1.45, -half + 0.6))
		_add(deck, _box(), _paint(Color(0.12, 0.2, 0.42)), Vector3(0.88 * side, 2.32, -half + 0.6), Vector3.ZERO, Vector3(1.62, 0.8, 0.05))
	_add(deck, _box(), _dark_wood, Vector3(0, 2.8, -half + 0.6), Vector3.ZERO, Vector3(4.5, 0.16, 0.16))
	_add(deck, _letter("yu"), _paint(Color(0.92, 0.92, 0.88), 0.3), Vector3(-1.2, 1.99, -half + 0.64), Vector3.ZERO, Vector3.ONE * 0.62)
	_add(deck, _letter("yu"), _paint(Color(0.92, 0.92, 0.88), 0.3), Vector3(0.56, 1.99, -half + 0.64), Vector3.ZERO, Vector3.ONE * 0.62)
	_stone_lantern(deck, Vector3(-half + 1.3, 0, half - 1.6), true)
	_stone_lantern(deck, Vector3(half - 1.2, 0, -half + 2.6), true)
	_pine(deck, Vector3(-half + 1.2, 0, -half + 1.4), 0.9, true)
	_glow_light(deck, POOL + Vector3(0, 1.4, 0), Color(0.55, 0.85, 1.0), 1.8, 7.0)


func _pool_water() -> StandardMaterial3D:
	if not _mats.has("water"):
		var m := _material(Color(0.35, 0.7, 0.78, 0.72), 0.12)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.55
		_mats["water"] = m
	return _mats["water"]


## yaw in degrees; 0 looks up the road. With a stone or a crate to sit on, if it needs one.
func _monkey(parent: Node3D, at: Vector3, how: String, wears: String, yaw: float, size: float, seat: bool) -> void:
	size *= 1.3
	var monkey := SnowMonkey.new(how, wears, size)
	monkey.position = at
	monkey.rotation_degrees.y = yaw
	parent.add_child(monkey)
	if seat:
		var rock := _add(parent, _stonework(1), _paint(Color(0.3, 0.31, 0.35)), at + Vector3.DOWN * 0.2, Vector3(0, yaw, 0), Vector3(0.5, 0.36, 0.48) * size)
		rock.position.y = at.y - 0.3 * size


func _boss_deck(deck: Node3D, city: bool, half: float, plat: Dictionary, gate: bool) -> void:
	if not city:
		if gate:  # nothing in front of the skeleton
			_torii(deck, Vector3(0, 0, -half + 0.8), 1.7)
		for i in 4:
			var at := _corner(plat, 1 if i % 2 else -1, 1 if i < 2 else -1, 1.1)
			_add(deck, _tube(0.5, 0.3, 0.9, 8), _paint(Color(0.12, 0.12, 0.14)), at + Vector3.UP * 0.45)
			_collider(deck, _tube_shape(0.45, 1.0), at + Vector3.UP * 0.5)
			var fire := SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), SpellLooks.FIRE, 22, 0.6, 0.3, 0.6, 1.8, Vector3(0, 2.0, 0)), 0.3, 20.0)
			fire.position = at + Vector3.UP * 0.95
			deck.add_child(fire)
			_glow_light(deck, at + Vector3.UP * 1.9, Color(1.0, 0.5, 0.2), 3.0, 9.0)
		for i in 8:  # rake marks round the middle
			_add(deck, _ring(1.2 + i * 0.9), _paint(Color(0.42, 0.42, 0.44)), Vector3(0, 0.0, 0))
		return
	# The scramble crossing, at an hour when nobody crosses
	for i in 4:
		_zebra(deck, Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * (half - 2.6), i * 90.0, 9)
	_zebra(deck, Vector3.ZERO, 45.0, 13, true)
	for side: float in [-1.0, 1.0]:
		var screen := _screen(deck, Vector3((half + 3.0) * side, 4.5, -half * 0.55), -58.0 * side, 1.0 + side)
		screen.scale = Vector3.ONE * 1.35
		_add(screen, _box(), _glass, Vector3(0, -8.6, -2.1), Vector3.ZERO, Vector3(6.4, 22.0, 3.8))  # the shop it hangs on
		_add(screen, _box(), _paint(Color(0.14, 0.14, 0.18)), Vector3(0, 2.5, -2.1), Vector3.ZERO, Vector3(6.6, 0.3, 4.0))
		_sign(deck, Vector3((_side(plat, half * 0.1) - 0.4) * side, 4.6, half * 0.1), -90.0 * side, WORDS[_rng.randi() % WORDS.size()], NEONS[_rng.randi() % 5], 0.85)
		_add(deck, _tube(0.07, 0.09, 4.8, 6), _paint(Color(0.2, 0.2, 0.25)), Vector3((_side(plat, half * 0.1) - 0.25) * side, 2.4, half * 0.1))
		_glow_light(deck, Vector3((half - 2.0) * side, 3.5, -half * 0.5), Color(1.0, 0.4, 0.75) if side < 0.0 else Color(0.35, 0.8, 1.0), 2.6, 10.0)
		_glow_light(deck, Vector3((half - 1.0) * side, 3.0, half * 0.6), Color(1.0, 0.75, 0.45), 2.0, 9.0)
	for i in 2:
		_machine(deck, Vector3(0.9 - _side(plat, half * 0.5 + i * 1.3), 0, half * 0.5 + i * 1.3 - 0.5), -90.0 - (0.0 if plat.get("shape", "") == "" else 28.0), i)


## Stripes across the way you walk. "way" turns the whole crossing.
func _zebra(parent: Node3D, at: Vector3, way: float, count: int, thin := false) -> void:
	var paint := _skin("road_paint")
	var turn := Basis(Vector3.UP, deg_to_rad(way))
	for i in count:
		_add(parent, _box(), paint, at + turn * Vector3((i - (count - 1) / 2.0) * 1.05, 0.008, 0), Vector3(0, way, 0), Vector3(0.5, 0.02, 1.9 if thin else 2.6))


func _ring(radius_: float) -> Mesh:
	var key := "ring%.1f" % radius_
	if not _shapes.has(key):
		var m := TorusMesh.new()
		m.inner_radius = radius_ - 0.03
		m.outer_radius = radius_ + 0.03
		m.rings = 28
		m.ring_segments = 4
		_shapes[key] = m
	return _shapes[key]


# --- Things that swing and turn ---

func _make_trap(node: Node3D, piece: Dictionary, trap: Dictionary, leg: int) -> void:
	var pivot := Node3D.new()
	pivot.position = trap.at
	node.add_child(pivot)
	var iron := _paint(Color(0.16, 0.16, 0.19))
	ground.gallows(node, trap.at)
	if piece.neon:  # a wrecking ball
		_add(pivot, _tube(0.05, 0.05, 1.0, 5), iron, Vector3(0, -trap.long / 2.0, 0), Vector3.ZERO, Vector3(1, trap.long, 1))
		_add(pivot, _ball(), _paint(Color(0.2, 0.2, 0.24)), Vector3(0, -trap.long, 0), Vector3.ZERO, Vector3.ONE * trap.wide * 1.5)
		_add(pivot, _tube(0.5, 0.5, 1.0, 14), _paint(Color(1.0, 0.75, 0.1), 0.7), Vector3(0, -trap.long, 0), Vector3.ZERO, Vector3(1.62, 0.16, 1.62))
	else:  # the log that rings the temple bell
		for z: float in [-0.5, 0.5]:
			_add(pivot, _tube(0.03, 0.03, 1.0, 4), _paint(Color(0.6, 0.5, 0.32)), Vector3(0, -trap.long / 2.0, z), Vector3.ZERO, Vector3(1, trap.long, 1))
		_add(pivot, _tube(0.4, 0.4, 2.0, 10), _wood, Vector3(0, -trap.long, 0), Vector3(0, 0, 90))
		for x: float in [-0.9, 0.9]:
			_add(pivot, _tube(0.44, 0.44, 0.22, 10), iron, Vector3(x, -trap.long, 0), Vector3(0, 0, 90))
	_traps[leg].append({"node": pivot, "trap": trap, "piece": piece})


static func swings(trap: Dictionary, clock: float) -> float:
	return SWAY * sin(TAU * (clock / trap.every + trap.phase))


## What hits a mage here, as a shove. Zero if nothing does.
func struck(chest: Vector3, clock: float) -> Vector3:
	for i in range(_from, _to + 1):
		for one: Dictionary in _traps[i]:
			var trap: Dictionary = one.trap
			if trap.has("flyers"):
				var hit := rides.hit_by_flyer(one, chest, clock)
				if hit != Vector3.ZERO:
					return hit
				continue
			if trap.has("signs") or trap.has("balls"):
				var there := Basis(Vector3.UP, one.piece.yaw)
				var spot: Vector3 = (chest - one.piece.at) * there
				var force := rides.hit_by_sign(trap, spot, clock) if trap.has("signs") else rides.hit_by_ball(trap, spot, clock)
				if force != Vector3.ZERO:
					return there * force
				continue
			if trap.has("rolls"):
				for row in MonkeyRoute.rolls(trap, clock):
					if row.along < 0.6 or row.along > trap.long - 1.5:
						continue
					var here := MonkeyRoute.on_line(one.piece.line, row.along)
					var turned := Basis(Vector3.UP, one.piece.yaw + here.turn)
					var off: Vector3 = (chest - MonkeyRoute.at(one.piece, here.at)) * turned
					if absf(off.z) < 0.5 and off.y > 0.0 and off.y < 1.6 and row.lanes.any(func(lane: int) -> bool: return absf(off.x - lane * LANE) < 0.6 or off.x * lane > LANE):
						return turned * Vector3(0, 4.5, 7.0)
				continue
			if trap.has("stab"):
				var now := MonkeyRoute.stab(trap, clock)
				var gap: Vector3 = (chest - MonkeyRoute.at(one.piece, now.at))
				var flat := gap * Vector3(1, 0, 1)
				if now.high < 0.6 and flat.length() < 0.8 and gap.y > 0.0 and gap.y < 2.2:
					return flat.normalized() * 8.0 + Vector3.UP * 5.5
				continue
			var lean := swings(trap, clock)
			var bob := MonkeyRoute.at(one.piece, trap.at + Vector3(sin(lean), -cos(lean), 0) * trap.long)
			if bob.distance_to(chest) < trap.wide + 0.1:
				var way := signf(swings(trap, clock + 0.05) - lean)
				return Basis(Vector3.UP, one.piece.yaw) * Vector3(way * 13.0, 5.0, 0)
	return Vector3.ZERO


## Everything goes by the same clock, on every machine.
func move(clock: float, delta: float) -> void:
	rides.move(clock)
	for i in range(_from, _to + 1):
		for one: Dictionary in _moving[i]:
			var plat: Dictionary = one.plat
			if plat.has("oneway"):
				rides.let_through(one)
			elif plat.has("blinks"):
				var there := MonkeyRoute.there(plat, clock)
				one.solid.disabled = there == 0.0
				var state := 2.0 if there == 0.0 else 0.0
				if there == 0.5:
					state = clampf(MonkeyRoute.fading(plat, clock), 0.05, 1.0)
				if state != one.sunk:
					one.sunk = state
					(one.light as GeometryInstance3D).set_instance_shader_parameter("gone", state)
			elif plat.has("sinks"):
				_sink(one, delta)
			else:
				one.body.position = MonkeyRoute.where(plat, clock)
				if plat.has("lift"):
					rides.swim(one, clock)
				if one.rope:  # as long as it has to be to reach the pulley
					var reach: float = plat.at.y + plat.high + HOIST - one.body.position.y - 2.3
					one.rope.scale.y = reach
					one.rope.position.y = 2.3 + reach / 2.0
		for one: Dictionary in _traps[i]:
			if one.trap.has("rolls"):
				_roll(one, clock)
			elif one.trap.has("flyers"):
				rides.fly(one, clock)
			elif one.trap.has("balls"):
				rides.roll_balls(one, clock)
			elif one.trap.has("signs"):
				pass  # those hang still; it is you that moves
			elif one.trap.has("stab"):
				_poke(one, clock)
			else:
				one.node.rotation.z = swings(one.trap, clock)
		for one: Dictionary in _belts[i]:
			one.node.rotation.y = MonkeyRoute.beat(one.plat, clock)
		for one: Dictionary in _drums[i]:
			one.hit += delta
			var deep: float = 0.5 * exp(-one.hit * 5.0) * cos(one.hit * 26.0) if one.hit < 1.2 else 0.0
			var beat := pow(maxf(0.0, sin(clock * TAU * 1.1)), 4.0) * 0.09 if neon else 0.0  # they have been playing all night
			one.skin.position.y = -deep * 0.35 + beat
			one.skin.scale = Vector3(1.0 + deep * 0.12, 1.0 + deep, 1.0 + deep * 0.12)
		for one: Dictionary in _signals[i]:
			var go := MonkeyRoute.there(one, clock) == 1.0
			one.go.visible = go
			one.stop.visible = not go


## A leaf carries you for a moment: it browns, tears open and shakes, loses its slices one by one, and then you are in
## the water. After a while it grows again.
func _sink(one: Dictionary, delta: float) -> void:
	var body: Node3D = one.body
	var before: float = one.sunk
	var holds: float = one.plat.get("holds", LEAF_HOLDS)  # a big one takes longer
	if one.back > 0.0:
		one.back -= delta
		if one.back <= 0.0:
			one.sunk = 0.0
			one.solid.disabled = false
	else:
		var loaded := false
		for p: Player in _game.players.values():
			var gap := p.global_position - body.global_position
			if not p is Pest and not p.down and Vector2(gap.x, gap.z).length() < one.plat.size.x / 2.0 + 0.2 and gap.y > -0.3 and gap.y < 0.35:
				loaded = true
		one.sunk = one.sunk + delta if loaded else maxf(0.0, one.sunk - delta * 0.7)
		if before <= holds * 0.3 and one.sunk > holds * 0.3:
			_game.sounds.play_at("scratch", body.global_position, 3.0)
		if one.sunk > holds:
			one.back = LEAF_BACK
			one.solid.disabled = true
			_game.sounds.play_at("splash", body.global_position, -2.0)
			SpellLooks._once(_game.effects, body.global_position, SpellLooks._circle(SpellLooks._spray(_ball(), [Color(0.7, 0.95, 1.0), Color(0.2, 0.6, 0.8)], 30, 0.8, 0.11, 2.0, 4.5, Vector3(0, -11, 0)), one.plat.size.x * 0.4, 24.0))
	var worn: float = one.sunk / holds
	var bob: float = 0.03 * sin(_game.climb.clock * 1.6 + one.plat.at.z)
	body.position.y = move_toward(body.position.y, one.plat.at.y + (bob if one.back <= 0.0 else 0.0) - 0.08 * minf(worn, 1.0), delta * 3.0)
	if worn == 0.0 and before == 0.0 and one.back <= 0.0:
		return
	var fallen: float = LEAF_BACK - one.back if one.back > 0.0 else 0.0
	var grown := clampf((0.5 - one.back) / 0.5, 0.0, 1.0) if one.back > 0.0 else 1.0
	if one.flower:  # it goes down with its leaf
		var gone: bool = fallen > 0.0 and one.back >= 0.5
		one.flower.visible = not gone or fallen < 0.6
		one.flower.position.y = -2.5 * fallen * fallen if gone else 0.0
		one.flower.scale = Vector3.ONE * maxf(0.01, grown if not gone else 1.0)
	for i in one.parts.size():
		var slice: GeometryInstance3D = one.parts[i]
		var turn := deg_to_rad(SLICE * i)
		var out := Vector3(sin(turn + 0.37), 0, cos(turn + 0.37))
		var order := float(i * 5 % SLICES) / SLICES  # not one after the other
		if one.back > 0.0 and one.back < 0.5:  # a new one
			slice.visible = true
			slice.transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(grown, 1, grown)), Vector3.ZERO)
			slice.set_instance_shader_parameter("worn", 0.0)
			continue
		var shake := smoothstep(0.35, 1.0, worn) * 0.02
		var drop := maxf(0.0, worn - 0.55 - order * 0.45) * 0.5  # hangs loose before it goes
		var fall := maxf(0.0, fallen - order * 0.18)
		slice.visible = fall < 0.75
		slice.position = out * (0.05 * smoothstep(0.25, 1.0, worn) + 0.25 * fall) + Vector3(randf_range(-shake, shake), -drop - 5.0 * fall * fall, randf_range(-shake, shake))
		slice.basis = Basis(out.cross(Vector3.UP), -drop * 1.6 - fall * 4.0) * Basis(Vector3.UP, turn)
		slice.set_instance_shader_parameter("worn", worn)


# --- Water that is not quite there ---

## A band of it through these points: [where, half its width, how much of it there is].
func _ribbon(node: Node3D, points: Array, speed: float) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var widest := 0.0
	var rows := []
	for i in points.size():
		var here: Vector3 = points[i][0]
		var way: Vector3 = (points[mini(i + 1, points.size() - 1)][0] - points[maxi(i - 1, 0)][0]) * Vector3(1, 0, 1)
		var across: Vector3 = way.normalized().cross(Vector3.UP) if way.length() > 0.05 else (rows[-1][3] if not rows.is_empty() else Vector3.RIGHT)
		if i:
			along += here.distance_to(points[i - 1][0])
		widest = maxf(widest, points[i][1])
		rows.append([here, points[i][1], along, across, points[i][2]])
	for i in rows.size() - 1:
		for k in 4:
			for corner: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i, k + 1]]:
				var row: Array = rows[corner[0]]
				var u: float = corner[1] / 4.0
				tool.set_uv(Vector2(u, row[2]))
				tool.set_color(Color(1, 1, 1, row[4]))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(row[0] + row[3] * (u - 0.5) * 2.0 * row[1])
	var key := ["stream", snappedf(widest, 0.25), speed]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/stream.gdshader")
		m.set_shader_parameter("wide", key[1] * 2.0)
		m.set_shader_parameter("speed", speed)
		_mats[key] = m
	var band := _add(node, tool.commit(), _mats[key], Vector3.ZERO)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return band


## The leaves drift on a stream that comes out of the rock behind them and pours off the end. Rafts cross one.
func _make_streams(node: Node3D, piece: Dictionary) -> void:
	match piece.kind:
		"vanish":
			var bed := []
			var from := Vector3.ZERO
			for plat: Dictionary in piece.plats:
				if plat.look == "leaf":
					bed.append(plat.at + Vector3.DOWN * 0.17)
				else:
					_leaf_stream(node, from, bed, plat.at + Vector3(0, -0.4, plat.size.y / 2.0 - 0.4))
					from = plat.at + Vector3(0, 0, -plat.size.y / 2.0)
					bed = []
		"movers":
			for plat: Dictionary in piece.plats:
				if plat.look != "raft":
					continue
				var middle: Vector3 = plat.at + Vector3.DOWN * 0.42
				var way: Vector3 = plat.way.normalized()
				var points := []
				for i in 9:
					var part := i / 4.0 - 1.0
					points.append([middle + way * part * (plat.way.length() + 5.5) + Vector3.DOWN * maxf(0.0, absf(part) - 0.7) * 1.6, 2.5 if absf(way.x) > 0.5 else 2.9, 1.0 - smoothstep(0.55, 1.0, absf(part))])
				_ribbon(node, points, 1.1)
		"ring":  # what drives the wheel
			var hub: Vector3 = piece.plats[0].hub
			for side: float in [-1.0, 1.0]:
				var top := hub + Vector3(3.1 * side, piece.plats[0].reach + 0.6, -2.2)
				_add(node, _box(), _wood, top + Vector3(0, -0.12, -1.6), Vector3(4, 0, 0), Vector3(1.1, 0.12, 4.2))
				for edge: float in [-0.5, 0.5]:
					_add(node, _box(), _dark_wood, top + Vector3(edge, 0.08, -1.6), Vector3(4, 0, 0), Vector3(0.1, 0.32, 4.2))
				for z: float in [-3.2, 0.2]:  # braced against the bearing of the wheel
					ground.strut(node, hub + Vector3(2.7 * side, 0.6, -0.5), top + Vector3(0, -0.15, z), 0.11, _paint(RED))
				_add(node, _box(), _paint(RED), top + Vector3(0, -0.22, -3.2), Vector3(4, 0, 0), Vector3(1.4, 0.14, 0.2))
				_waterfall(node, top + Vector3(0, 0.05, -3.4), top + Vector3(0, -0.02, 0.5), 0.42, 13.0)


func _leaf_stream(node: Node3D, from: Vector3, bed: Array, source: Vector3) -> void:
	if bed.is_empty():
		return
	var line: Array[Vector3] = [from + Vector3(0, -0.45, -0.35)]
	for spot: Vector3 in bed:
		line.append(Vector3(spot.x * 0.6, spot.y, spot.z))
	line.append(source)
	line[0].y = line[1].y - 0.12
	var points := []
	for k in 6:  # over the edge
		var part := 1.0 - k / 6.0
		points.append([line[0] + Vector3(0, -8.0 * part * part, 1.1 * part - 0.4 * part * part), 2.4, 1.0 - part])
	for i in line.size() - 1:
		for k in 4:
			var spot := line[i].cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], k / 4.0)
			points.append([spot, 2.55 + 0.35 * sin(points.size() * 0.9), 1.0])
	points.append([line[-1], 1.6, 1.0])
	points.reverse()  # it runs towards you
	_ribbon(node, points, 1.6)
	for i in 3:
		var fish := Koi.new()
		fish.game = _game
		fish.line = line
		fish.part = i / 3.0 + _rng.randf() * 0.2
		fish.side = [-1.0, 0.9, 0.2][i]
		var skin := _paint([Color(1.0, 0.5, 0.2), Color(0.85, 0.95, 1.0), Color(1.0, 0.75, 0.35)][i], 1.0)
		_add(fish, _ball(), skin, Vector3.ZERO, Vector3.ZERO, Vector3(0.2, 0.12, 0.62))
		fish.tail = _add(fish, _tube(0.0, 0.16, 0.34, 4), skin, Vector3(0, 0, 0.42), Vector3(-90, 0, 0), Vector3(1, 1, 0.3))
		node.add_child(fish)


func _waterfall(node: Node3D, from: Vector3, over: Vector3, half: float, deep: float) -> void:
	var way: Vector3 = (over - from) * Vector3(1, 0, 1)
	var points := [[from, half, 0.8], [from.lerp(over, 0.5), half, 1.0], [over, half, 1.0]]
	for k in range(1, 8):
		var part := k / 7.0
		points.append([over + way.normalized() * 0.9 * sqrt(part) + Vector3.DOWN * deep * part * part, half * (1.0 + part * 0.7), 1.0 - part * part])
	_ribbon(node, points, 4.0)


## Goes up the stream and down again. It has been dead for some time.
class Koi extends Node3D:
	var game: Game
	var line: Array[Vector3] = []
	var part := 0.0
	var side := 0.0
	var tail: Node3D

	func _process(_delta: float) -> void:
		if game == null or not is_visible_in_tree():
			return
		var now := game.climb.clock
		var turn := TAU * (now / 19.0 + part)
		var here := _at(turn)
		var next := _at(turn + 0.03)
		position = here
		if here.distance_to(next) > 0.001:
			rotation.y = atan2(here.x - next.x, here.z - next.z) + 0.25 * sin(now * 5.0 + part * 9.0)
		tail.rotation.y = 0.6 * sin(now * 5.0 + part * 9.0 - 1.0)

	func _at(turn: float) -> Vector3:
		var far := (0.5 - 0.42 * cos(turn)) * (line.size() - 1)
		var i := mini(int(far), line.size() - 2)
		return line[i].lerp(line[i + 1], far - i) + Vector3(side + 0.7 * sin(turn), 0.05, 0)


## A paddle wheel, or the belt of a sushi bar.
func _make_hub(node: Node3D, piece: Dictionary, leg: int) -> void:
	if piece.neon:
		for belt: Dictionary in piece.belts:
			_make_belt(node, piece, belt, leg)
		return
	var hub: Vector3 = piece.plats[0].hub
	var reach: float = piece.plats[0].reach
	for side: float in [-1.0, 1.0]:  # two rims, with the paddles between them
		var rim := _spinner(node, hub + Vector3(1.95 * side, 0, 0), piece.plats[0])
		for i in 12:
			var turn := TAU * i / 12.0
			var out := Vector3(0, -cos(turn), sin(turn)) * reach
			_add(rim, _box(), _wood, out, Vector3(-rad_to_deg(turn), 0, 0), Vector3(0.16, 0.3, reach * 0.54))
			if i % 2 == 0:
				_add(rim, _box(), _dark_wood, out / 2.0, Vector3(-rad_to_deg(turn) + 90.0, 0, 0), Vector3(0.12, 0.2, reach))
		ground.bearing(node, hub, side)
	_add(node, _tube(0.26, 0.26, 5.2, 9), _dark_wood, hub, Vector3(0, 0, 90))
	_glow_light(node, hub + Vector3(0, 1.0, 5.6), Color(1.0, 0.65, 0.35), 2.4, 9.0)


## A belt of a sushi bar, with a cook in the middle or just a pillar of adverts.
func _make_belt(node: Node3D, piece: Dictionary, belt: Dictionary, leg: int) -> void:
	var hub: Vector3 = belt.hub
	var wide: float = belt.reach * 2.0 + 2.6
	var base := hub + Vector3.DOWN * 0.5
	var glow := Color(1.0, 0.3, 0.2) if belt.cook else Color(0.15, 0.85, 1.0)
	# Only light, so nobody thinks it would hold them. What is real is the middle, where the cook sits.
	_add(node, _tube(0.5, 0.42, 1.0, 14), _paint(Color(0.11, 0.11, 0.15)), base + Vector3.DOWN * 0.1, Vector3.ZERO, Vector3(4.4, 0.5, 4.4))
	_add(node, _tube(0.5, 0.5, 1.0, 14), _paint(glow, 1.2), base + Vector3.DOWN * 0.02, Vector3.ZERO, Vector3(4.55, 0.1, 4.55))
	var slats := Node3D.new()
	slats.position = base + Vector3.UP * 0.16
	node.add_child(slats)
	var light := _add(slats, _sheet(), _skin("belt"), Vector3.ZERO, Vector3.ZERO, Vector3(wide, 1, wide))
	light.set_instance_shader_parameter("glow", glow)
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var first: Dictionary = piece.plats.filter(func(plat: Dictionary) -> bool: return plat.get("hub", Vector3.INF) == hub)[0]
	_belts[leg].append({"node": slats, "plat": first})
	_add(node, _tube(1.7, 1.9, 1.0, 14), _round_glass, base + Vector3.DOWN * 10.0, Vector3.ZERO, Vector3(1, 20.0, 1))
	_collider(node, _tube_shape(1.6, 24.0), base + Vector3.DOWN * 8.6)
	_glow_light(node, base + Vector3(0, 3.4, 3.4), Color(1.0, 0.6, 0.35) if belt.cook else Color(0.4, 0.8, 1.0), 3.0, 9.0)
	if belt.cook:
		var cook := Cook.new()
		cook.position = base + Vector3.UP * 0.1
		cook.game = _game
		cook.road = self
		for one: Dictionary in _traps[leg]:
			if one.piece == piece and one.trap.has("stab") and one.trap.belt == piece.belts.find(belt):
				cook.sticks.append(one.node)
		node.add_child(cook)
		cook.build(_rng.randi() % 3)
		return
	_add(node, _tube(1.7, 1.7, 1.0, 14), _round_glass, base + Vector3.UP * 1.9, Vector3.ZERO, Vector3(1, 3.8, 1))
	_add(node, _tube(0.0, 3.0, 1.2, 14), _paint(Color(0.45, 0.08, 0.08)), base + Vector3.UP * 4.4)
	for i in 4:
		_sign(node, base + Vector3(sin(i * PI / 2.0), 0, cos(i * PI / 2.0)) * 1.98 + Vector3.UP * 3.6, i * 90.0, "su shi", Color(1.0, 0.45, 0.15), 0.6)


func _sheet() -> Mesh:
	if not _shapes.has("sheet"):
		_shapes["sheet"] = PlaneMesh.new()
		(_shapes["sheet"] as PlaneMesh).size = Vector2.ONE
	return _shapes["sheet"]


## Two sticks that come down on whatever passes, and a ring on the belt that says where.
func _make_sticks(node: Node3D, piece: Dictionary, trap: Dictionary, leg: int) -> void:
	var hand := Node3D.new()
	node.add_child(hand)
	var pair: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var stick := Node3D.new()
		stick.position.y = 3.6
		hand.add_child(stick)
		pair.append(stick)
		_add(stick, _tube(0.13, 0.05, 1.0, 6), _paint(Color(0.6, 0.12, 0.07)), Vector3(0, -1.8, 0), Vector3.ZERO, Vector3(1, 3.6, 1))
		_add(stick, _tube(0.14, 0.135, 0.5, 6), _paint(Color(0.9, 0.7, 0.25)), Vector3(0, -0.3, 0))
	var loot := Node3D.new()
	hand.add_child(loot)
	_add(loot, _box(), _paint(Color(0.95, 0.94, 0.88)), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.5, 0.2, 0.3))
	_add(loot, _box(), _paint(Color(1.0, 0.42, 0.25)), Vector3(0, 0.24, 0), Vector3.ZERO, Vector3(0.58, 0.1, 0.32))
	var ring := MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.74
	hoop.outer_radius = 0.86
	hoop.rings = 20
	hoop.ring_segments = 4
	ring.mesh = hoop
	ring.material_override = _paint(Color(1.0, 0.1, 0.05), 2.2)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ring)
	_traps[leg].append({"node": hand, "trap": trap, "piece": piece, "pair": pair, "loot": loot, "ring": ring, "was": 9.0})


func _poke(one: Dictionary, clock: float) -> void:
	var now := MonkeyRoute.stab(one.trap, clock)
	var hand: Node3D = one.node
	var sure: float = now.sure
	var down: bool = now.high < 0.3
	var shake := 0.05 * sure if not down else 0.0
	hand.position = now.at + Vector3(sin(clock * 41.0) * shake, now.high + 0.05, cos(clock * 37.0) * shake)
	hand.rotation.y = atan2(now.at.x - one.trap.at.x, now.at.z - one.trap.at.z)
	var open := 0.06 if down or sure == 0.0 else 0.06 + 0.13 * sure
	for i in 2:
		one.pair[i].rotation.z = (open if i else -open)
		one.pair[i].position.x = (0.09 if i else -0.09)
	one.loot.visible = sure == 0.0 and now.high > 0.05
	one.ring.visible = sure > 0.0
	one.ring.position = now.at + Vector3.UP * 0.07
	one.ring.scale = Vector3.ONE * lerpf(1.7, 1.0, sure)
	if down and one.was >= 0.3:
		var spot: Vector3 = MonkeyRoute.at(one.piece, now.at)
		_game.sounds.play_at("clunk", spot, 2.0)
		Effects.sparks(_game.effects, spot + Vector3.UP * 0.1, Color(1.0, 0.8, 0.5), Color(1.0, 0.4, 0.2), 8)
	one.was = now.high


## An octopus with a sushi bar. It has not decided yet whether you are a customer or an ingredient.
class Cook extends Node3D:
	const BEADS := 11
	var game: Game
	var road: MonkeyRoad
	var sticks: Array[Node3D] = []
	var _arms: Array[Array] = []
	var _pupils: Array[Node3D] = []
	var _head := Node3D.new()

	func build(which: int) -> void:
		var color: Color = [Color(0.85, 0.2, 0.12), Color(0.55, 0.16, 0.6), Color(0.9, 0.45, 0.12)][which]
		var skin := road._paint(color, 0.15)
		var pale := road._paint(color.lerp(Color(1.0, 0.85, 0.75), 0.6))
		add_child(_head)
		road._add(_head, road._ball(), skin, Vector3(0, 1.0, 0), Vector3.ZERO, Vector3(3.1, 2.2, 3.1))
		road._add(_head, road._ball(), skin, Vector3(0, 2.4, 0), Vector3.ZERO, Vector3(3.3, 3.3, 3.3))
		for i in 7:
			road._add(_head, road._ball(), pale, Vector3(0, 2.6, 0) + Vector3(sin(i * 2.4), 0.55 + 0.1 * (i % 4), cos(i * 2.4)).normalized() * 1.6, Vector3.ZERO, Vector3.ONE * (0.3 + 0.12 * (i % 3)))
		# The band round its head, with a knot and a red sun
		road._add(_head, road._tube(1.6, 1.68, 0.42, 16), road._paint(Color(0.93, 0.93, 0.95), 0.15), Vector3(0, 2.95, 0), Vector3(-5, 0, 0))
		road._add(_head, road._ball(), road._paint(Color(0.85, 0.05, 0.05), 0.4), Vector3(0, 3.02, 1.6), Vector3.ZERO, Vector3(0.36, 0.36, 0.12))
		for side: float in [-1.0, 1.0]:
			road._add(_head, road._tube(0.05, 0.24, 0.8, 4), road._paint(Color(0.93, 0.93, 0.95), 0.15), Vector3(0.32 * side, 2.95, -1.75), Vector3(0, 0, 70 * side), Vector3(1, 1, 0.4))
			var eye := Node3D.new()
			eye.position = Vector3(0.62 * side, 2.2, 1.35)
			_head.add_child(eye)
			road._add(eye, road._ball(), road._paint(Color(0.98, 0.95, 0.85), 0.35), Vector3.ZERO, Vector3.ZERO, Vector3(0.85, 0.95 if side > 0.0 else 0.8, 0.6))
			var pupil := Node3D.new()
			eye.add_child(pupil)
			road._add(pupil, road._ball(), road._paint(Color(0.02, 0.02, 0.03)), Vector3(0, 0, 0.27), Vector3.ZERO, Vector3(0.5, 0.42, 0.14))
			_pupils.append(pupil)
			road._add(_head, road._box(), road._paint(color.darkened(0.6)), Vector3(0.62 * side, 2.72, 1.55), Vector3(0, 0, 18 * side), Vector3(0.8, 0.13, 0.2))
		road._add(_head, road._tube(0.3, 0.2, 0.55, 8), pale, Vector3(0, 1.45, 1.6), Vector3(80, 0, 0))
		for i in 6:  # arms that have the evening off
			var turn := TAU * (i + 0.5) / 6.0
			for k in 5:
				var out := 1.4 + k * 0.33
				road._add(self, road._ball(), skin, Vector3(sin(turn + k * 0.13) * out, 0.34 - k * 0.045 + (0.22 if k == 4 else 0.0), cos(turn + k * 0.13) * out), Vector3.ZERO, Vector3.ONE * (0.7 - k * 0.11))
		for hand in sticks:
			var arm: Array[Node3D] = []
			for k in BEADS:
				arm.append(road._add(self, road._ball(), skin if k % 2 else pale, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * lerpf(0.85, 0.36, float(k) / BEADS)))
			_arms.append(arm)

	func _process(delta: float) -> void:
		if game == null or not is_visible_in_tree():
			return
		var me := game.local_player()
		var now := game.climb.clock
		if me:
			var gap := to_local(me.chest_position()) - _head.position
			if gap.length() < 30.0:
				_head.rotation.y = lerp_angle(_head.rotation.y, atan2(gap.x, gap.z), 1.0 - exp(-delta * 3.0))
			for pupil in _pupils:
				var way := pupil.get_parent_node_3d().to_local(me.chest_position()).normalized()
				pupil.position = pupil.position.lerp(Vector3(way.x * 0.24, way.y * 0.2, 0.0), 1.0 - exp(-delta * 9.0))
		_head.scale = Vector3(1.0 - 0.02 * sin(now * 2.0), 1.0 + 0.03 * sin(now * 2.0), 1.0 - 0.02 * sin(now * 2.0))
		for i in _arms.size():
			var to: Vector3 = sticks[i].position - position + Vector3.UP * 3.35
			var side := (to * Vector3(1, 0, 1)).normalized()
			var from := side * 1.3 + Vector3.UP * 0.9
			var bend := from.lerp(to, 0.45) + side * 0.9 + Vector3.UP * (2.2 + 0.2 * sin(now * 1.7 + i))
			for k in BEADS:
				var part := (k + 0.5) / BEADS
				_arms[i][k].position = from.lerp(bend, part).lerp(bend.lerp(to, part), part)


## Turns by itself, as fast as the platforms on it.
func _spinner(node: Node3D, at: Vector3, plat: Dictionary) -> Node3D:
	var wheel := Wheel.new()
	wheel.position = at
	wheel.plat = plat
	wheel.game = _game
	node.add_child(wheel)
	return wheel


class Wheel extends Node3D:
	var plat := {}
	var game: Game

	func _process(_delta: float) -> void:
		if game:
			rotation.x = -MonkeyRoute.beat(plat, game.climb.clock)


func _make_tower(node: Node3D, piece: Dictionary) -> void:
	var hub: Vector3 = piece.hub
	var tall: float = piece.tall
	_collider(node, _tube_shape(2.75, tall + 16.0), hub + Vector3.UP * (tall - 8.0) / 2.0)
	if piece.neon:
		_add(node, _tube(2.75, 2.75, 1.0, 18), _round_glass, hub + Vector3.UP * (tall - 10.0) / 2.0, Vector3.ZERO, Vector3(1, tall + 14.0, 1))
		_add(node, _tube(3.0, 3.0, 2.2, 18), _paint(Color(0.1, 0.09, 0.14)), hub + Vector3.UP * (tall + 3.2))
		for i in 4:
			_add(node, _tube(3.12, 3.12, 0.12, 18), _paint(NEONS[i], 1.9), hub + Vector3.UP * (tall + 2.15 + i * 0.7))
		_add(node, _tube(0.06, 0.12, 5.0, 6), _paint(Color(0.3, 0.3, 0.34)), hub + Vector3.UP * (tall + 6.8))
		_add(node, _ball(), _paint(Color(1.0, 0.15, 0.1), 2.4), hub + Vector3.UP * (tall + 9.4), Vector3.ZERO, Vector3.ONE * 0.4)
		for i in 3:
			_sign(node, hub + Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * 3.12 + Vector3.UP * (tall + 4.0), i * 120.0, "sa ru", NEONS[i], 0.9)
		_glow_light(node, hub + Vector3(0, tall * 0.35, 6.0), Color(1.0, 0.35, 0.65), 3.0, 10.0)
		_glow_light(node, hub + Vector3(0, tall * 0.8, -6.0), Color(0.3, 0.8, 1.0), 3.0, 10.0)
		return
	var wall := _paint(Color(0.72, 0.68, 0.58))
	var red := _paint(RED)
	var floors := 4
	_add(node, _tube(2.9, 2.2, 14.0, 8), _paint(Color(0.24, 0.26, 0.3)), hub + Vector3.DOWN * 7.0, Vector3(0, 22.5, 0))
	for i in floors:
		var y := tall * i / floors
		var high := tall / floors
		_add(node, _tube(2.45, 2.45, 1.0, 8), wall, hub + Vector3.UP * (y + high / 2.0), Vector3(0, 22.5, 0), Vector3(1, high, 1))
		_add(node, _tube(2.3, 3.05, 0.55, 8), _tiles, hub + Vector3.UP * (y + high - 0.1), Vector3(0, 22.5, 0))
		for k in 8:
			var turn := TAU * (k + 0.5) / 8.0
			_add(node, _tube(0.12, 0.12, 1.0, 6), red, hub + Vector3(sin(turn) * 2.45, y + high / 2.0, cos(turn) * 2.45), Vector3.ZERO, Vector3(1, high, 1))
			if k % 2 == i % 2:
				var face := TAU * k / 8.0
				_add(node, _box(), _paint(Color(1.0, 0.72, 0.38), 0.9), hub + Vector3(sin(face) * 2.27, y + high * 0.5, cos(face) * 2.27), Vector3(0, rad_to_deg(face), 0), Vector3(0.9, high * 0.42, 0.06))
	_add(node, _tube(0.4, 4.6, 2.2, 8), _tiles, hub + Vector3.UP * (tall + 3.6), Vector3(0, 22.5, 0))
	_add(node, _tube(4.1, 2.5, 0.5, 8), red, hub + Vector3.UP * (tall + 2.3), Vector3(0, 22.5, 0))
	_add(node, _tube(2.45, 2.45, 3.0, 8), wall, hub + Vector3.UP * (tall + 1.2), Vector3(0, 22.5, 0))
	_add(node, _tube(0.05, 0.14, 2.6, 6), _paint(Color(0.85, 0.62, 0.22)), hub + Vector3.UP * (tall + 5.9))
	for i in 4:
		_add(node, _tube(0.34 - i * 0.05, 0.34 - i * 0.05, 0.07, 8), _paint(Color(0.85, 0.62, 0.22)), hub + Vector3.UP * (tall + 5.3 + i * 0.4))
	_glow_light(node, hub + Vector3(0, tall * 0.3, 5.6), Color(1.0, 0.62, 0.3), 3.0, 10.0)
	_glow_light(node, hub + Vector3(0, tall * 0.8, -5.6), Color(1.0, 0.62, 0.3), 3.0, 10.0)


# --- Along the way ---

## Where a stretch begins.
func _gate(node: Node3D, piece: Dictionary) -> void:
	var first: Dictionary = piece.plats[0]
	var wide: float = maxf(3.4, first.size.x + 1.4)
	if piece.neon:
		var color: Color = NEONS[_rng.randi() % NEONS.size()]
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var at := Vector3((wide / 2.0 + 0.7) * side, 0, -0.9)
		ground.foot(node, at + Vector3.DOWN * 0.3, Vector2(1.2, 1.2))
		_add(node, _tube(0.09, 0.12, 4.6, 6), _paint(Color(0.2, 0.2, 0.25)), at + Vector3.UP * 1.95)
		_sign(node, at + Vector3(0, 4.3, 0.15), 0.0, WORDS[_rng.randi() % WORDS.size()], color, 0.8)
		_glow_light(node, at + Vector3(-side, 2.6, 1.2), color, 2.2, 8.0)
		return
	var at := Vector3(wide / 2.0 + 0.4, -0.4, -0.9)
	_add(node, _tube(0.75, 0.45, 9.0, 7), _paint(Color(0.24, 0.26, 0.3)), at + Vector3.DOWN * 4.5)
	_stone_lantern(node, at, true)


# --- A thousand gates ---

const GATES := 1000  # really
const LANE := 0.92  # between two fox fires in a row
const DEPTH := 0.6  # how far their posts are in the ground


## One gate, all in one, so a thousand of them cost next to nothing.
func _gate_mesh(neon_: bool, deep: float) -> Mesh:
	var key := "gate %s %s" % [_now.tint if neon_ else -1, deep]
	if _shapes.has(key):
		return _shapes[key]
	var red := ShaderMaterial.new()
	red.shader = preload("res://shaders/gates.gdshader")
	if neon_:
		red.set_shader_parameter("neon", 1.0)
		red.set_shader_parameter("color", _neon)
		red.set_shader_parameter("other", NEONS[(_now.tint + 1) % NEONS.size()])
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink := SurfaceTool.new()
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(tool: SurfaceTool, mesh: Mesh, at: Vector3, tilt: float, size: Vector3) -> void:
		tool.append_from(mesh, 0, Transform3D(Basis(Vector3.BACK, deg_to_rad(tilt)).scaled_local(size), at))
	for side: float in [-1.0, 1.0]:
		put.call(paint, _tube(0.13, 0.16, 3.6, 6), Vector3(1.75 * side, 1.8, 0), 1.5 * side, Vector3.ONE)
		put.call(paint, _tube(0.16, 0.2, deep, 5), Vector3(1.8 * side, -deep / 2.0, 0), 0.0, Vector3.ONE)
		put.call(ink, _tube(0.21, 0.23, 0.45, 6), Vector3(1.79 * side, 0.1, 0), 0.0, Vector3.ONE)
		put.call(paint, _box(), Vector3(1.15 * side, 3.68, 0), 4.0 * side, Vector3(2.35, 0.2, 0.26))
		put.call(ink, _box(), Vector3(1.18 * side, 3.84, 0), 4.0 * side, Vector3(2.5, 0.13, 0.36))
	put.call(paint, _box(), Vector3(0, 3.05, 0), 0.0, Vector3(3.9, 0.18, 0.15))
	put.call(ink, _box(), Vector3(0, 3.36, 0), 0.0, Vector3(0.24, 0.45, 0.17))
	var mesh := paint.commit()
	ink.commit(mesh)
	mesh.surface_set_material(0, red)
	mesh.surface_set_material(1, _paint(Color(0.07, 0.06, 0.08)))
	_shapes[key] = mesh
	return mesh


func _make_gates(node: Node3D, piece: Dictionary) -> void:
	var dense := _rng.randf_range(0.5, 0.72)
	var long: float = piece.line[-1].along
	var left := GATES
	# where somebody took a few away and you can look out over the city
	var holes: Array[float] = [long * _rng.randf_range(0.22, 0.42), long * _rng.randf_range(0.58, 0.8)]
	var some := []
	var along := 0.3
	while along < long - 0.2:
		var firm := false  # nothing stands in the gaps
		for i in range(0, piece.line.size(), 2):
			firm = firm or along > piece.line[i].along + 0.3 and along < piece.line[i + 1].along - 0.3
		if firm and absf(along - holes[0]) > 1.7 and absf(along - holes[1]) > 1.7:
			var here := MonkeyRoute.on_line(piece.line, along)
			some.append(_one_gate(here.at + Vector3.DOWN * 0.05, here.turn, _rng.randf_range(0.97, 1.09), along))
		along += dense * _rng.randf_range(0.9, 1.1)
	_row_of_gates(node, some, piece.neon)
	left -= some.size()
	# the rest of them go round and round the hills of the foxes, one on each side
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var first := roundi(left * _rng.randf_range(0.42, 0.58))
	for many: int in [first, left - first]:
		_fox_hill(node, piece, side, many)
		side = -side
	for x: float in [-1.0, 1.0]:  # they sit there and judge you
		_kitsune(node, Vector3(2.75 * x, 0.0, -1.1), -0.35 * x, piece.neon)
	for part: float in [0.2, 0.5, 0.8]:
		var here := MonkeyRoute.on_line(piece.line, long * part)
		_glow_light(node, here.at + Vector3.UP * 2.7, _neon if piece.neon else Color(1.0, 0.6, 0.28), 2.2, 8.0)


func _one_gate(at: Vector3, turn: float, size: float, along: float) -> Array:
	var basis_ := Basis(Vector3.UP, turn) * Basis(Vector3.BACK, _rng.randf_range(-0.02, 0.02))
	return [Transform3D(basis_.scaled_local(Vector3.ONE * size), at), Color(along, _rng.randf(), 0, 0)]


func _row_of_gates(node: Node3D, some: Array, neon_: bool, deep := DEPTH) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _gate_mesh(neon_, deep)
	many.instance_count = some.size()
	for i in some.size():
		many.set_instance_transform(i, some[i][0])
		many.set_instance_custom_data(i, some[i][1])
	var row := MultiMeshInstance3D.new()
	row.name = "Gates"
	row.multimesh = many
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(row, true)


## A hill (or something an architect dreamt) with a path of gates winding up to the shrine on top.
func _fox_hill(node: Node3D, piece: Dictionary, side: float, many: int) -> void:
	var tall := many * 0.045
	var foot := 14.5
	var top := 4.0
	var spot := Vector3.ZERO
	for tries in 14:
		spot = Vector3(side * (32.0 + tries * 5.0), -9.0, piece.line[-1].at.z * _rng.randf_range(0.35, 0.75))
		var there := MonkeyRoute.at(piece, spot)
		var least := INF
		for point in _track:
			least = minf(least, Vector2(point.x - there.x, point.z - there.z).length())
		if least > foot + 11.0:
			break
	var skin: Material = _round_glass if piece.neon else _paint(Color(0.1, 0.17, 0.15))
	_add(node, _tube(top, foot, tall, 13), skin, spot + Vector3.UP * tall / 2.0)
	_add(node, _tube(foot, foot * 1.5, 26.0, 13), skin, spot + Vector3.DOWN * 13.0)
	var some := []
	var angle := _rng.randf() * TAU
	var way := 1.0 if _rng.randf() < 0.5 else -1.0
	for i in many:
		var part := float(i) / many
		var out := lerpf(foot, top, part) + 0.4
		angle += way * _stride(foot, top, many) / out
		some.append(_one_gate(spot + Vector3(sin(angle) * out, tall * part, cos(angle) * out), angle + PI / 2.0, 0.8, i * 0.5))
	_row_of_gates(node, some, piece.neon, 1.4)
	var peak := spot + Vector3.UP * tall
	if piece.neon:
		_add(node, _tube(1.4, 1.4, 4.0, 8), _paint(_neon, 1.4), peak + Vector3.UP * 2.0)
		return
	_add(node, _box(), _paint(Color(0.85, 0.8, 0.7)), peak + Vector3.UP * 1.3, Vector3.ZERO, Vector3(3.6, 2.6, 3.0))
	_add(node, _box(), _paint(Color(1.0, 0.68, 0.32), 1.5), peak + Vector3.UP * 1.3, Vector3.ZERO, Vector3(1.4, 1.5, 3.1))
	_add(node, _tube(0.3, 3.7, 1.7, 4), _paint(Color(0.12, 0.13, 0.18)), peak + Vector3.UP * 3.4, Vector3(0, 45, 0))
	for i in 26:  # cedars between the turns of the path
		var part := _rng.randf_range(0.0, 0.85)
		var around := _rng.randf() * TAU
		var out := lerpf(foot, top, part) - 0.4
		var big := _rng.randf_range(0.8, 1.5)
		_add(node, _tube(0.0, 1.1, 4.0, 6), _paint(Color(0.09, 0.2, 0.15)), spot + Vector3(sin(around) * out, tall * part + 1.7 * big, cos(around) * out), Vector3.ZERO, Vector3.ONE * big)


## How far apart they stand on a hill, so that they go round five times.
func _stride(foot: float, top: float, many: int) -> float:
	return TAU * 5.0 * (foot + top) / 2.0 / many


func _look_path(body: Node3D, city: bool, size: Vector2) -> void:
	_add(body, _box(), _streets[_now.floor] if city else _paving[_now.floor], Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(size.x, 0.3, size.y))
	ground.causeway(body, size)
	for side: float in [-1.0, 1.0]:
		if city:
			_add(body, _box(), _paint(_neon, 1.5), Vector3(size.x / 2.0 * side, -0.02, 0), Vector3.ZERO, Vector3(0.05, 0.07, size.y))
		if not city:  # what is left of a step, and what grows there
			for i in 3:
				_add(body, _tube(0.0, 0.04, 0.4, 3), _paint(Color(0.24, 0.42, 0.2)), Vector3(_rng.randf_range(-0.5, 0.5) * size.x, 0.15, size.y / 2.0 * side), Vector3(_rng.randf_range(-25, 25), 0, _rng.randf_range(-25, 25)))
				_add(body, _box(), _paint(_rock), Vector3(_rng.randf_range(-0.45, 0.45) * size.x, -0.4, size.y / 2.0 * side), Vector3(_rng.randf_range(-9, 9), _rng.randf_range(-30, 30), 0), Vector3(0.5, 0.4, 0.4))


## A stone fox with a red bib, on its own pillar.
func _kitsune(node: Node3D, at: Vector3, turn: float, city: bool) -> void:
	var stone := _paint(_neon, 0.9) if city else _paint(Color(0.62, 0.62, 0.6))
	var dark := _paint(Color(0.12, 0.12, 0.17)) if city else _paint(Color(0.32, 0.33, 0.36))
	ground.foot(node, at, Vector2(1.35, 1.35))
	var fox := Node3D.new()
	fox.position = at
	fox.rotation.y = turn
	node.add_child(fox)
	_add(fox, _box(), dark, Vector3(0, 0.25, 0), Vector3.ZERO, Vector3(0.8, 0.5, 1.0))
	_add(fox, _tube(0.15, 0.34, 0.95, 7), stone, Vector3(0, 0.95, 0.05), Vector3(8, 0, 0))
	for side: float in [-1.0, 1.0]:
		_add(fox, _tube(0.07, 0.08, 0.7, 5), stone, Vector3(0.13 * side, 0.82, 0.3))
		_add(fox, _tube(0.0, 0.1, 0.34, 4), stone, Vector3(0.14 * side, 1.86, 0.08), Vector3(0, 0, -8 * side))
		_add(fox, _box(), _paint(Color(0.05, 0.04, 0.05)), Vector3(0.1 * side, 1.6, 0.31), Vector3(0, 0, 24 * side), Vector3(0.1, 0.03, 0.03))
	_add(fox, _ball(), stone, Vector3(0, 1.57, 0.14), Vector3.ZERO, Vector3(0.42, 0.38, 0.4))
	_add(fox, _tube(0.03, 0.12, 0.34, 6), stone, Vector3(0, 1.5, 0.42), Vector3(90, 0, 0))
	_add(fox, _tube(0.24, 0.3, 0.3, 8), _paint(Color(0.7, 0.07, 0.06)), Vector3(0, 1.25, 0.12), Vector3(10, 0, 0))
	_add(fox, _tube(0.05, 0.2, 1.2, 6), stone, Vector3(0, 1.15, -0.42), Vector3(-14, 0, 0))
	_collider(node, _tube_shape(0.45, 2.0), at + Vector3.UP * 1.0)


## Rows of little fire foxes, as many as can be under way at once.
func _make_fires(node: Node3D, piece: Dictionary, trap: Dictionary, leg: int) -> void:
	var rows := []
	var cold := SpellLooks._flame(0.8)
	cold.set_shader_parameter("fox", 1.0)
	var glow := Color(0.35, 0.65, 1.0)
	var bone := _paint(Color(0.95, 0.95, 1.0), 0.7)
	var ink := _paint(Color(0.6, 0.03, 0.05))
	for i in ceili(trap.long / (trap.speed * trap.every)) + 1:
		var row := Node3D.new()
		node.add_child(row)
		var foxes := []
		for lane in 3:
			var fox := Node3D.new()
			fox.position = Vector3((lane - 1) * LANE, 0.42, 0)
			row.add_child(fox)
			var fire := _add(fox, _ball(), cold, Vector3.ZERO, Vector3(0, 180, 0), Vector3.ONE * 0.82)
			fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_add(fox, _ball(), bone, Vector3(0, 0.02, 0.24), Vector3.ZERO, Vector3(0.44, 0.4, 0.26))  # the mask
			_add(fox, _tube(0.02, 0.1, 0.24, 6), bone, Vector3(0, -0.05, 0.42), Vector3(90, 0, 0))
			for side: float in [-1.0, 1.0]:
				_add(fox, _tube(0.0, 0.1, 0.32, 4), bone, Vector3(0.14 * side, 0.27, 0.2), Vector3(0, 0, -14 * side))
				_add(fox, _box(), ink, Vector3(0.1 * side, 0.06, 0.37), Vector3(0, 0, 26 * side), Vector3(0.12, 0.035, 0.04))
			foxes.append(fox)
		var lamp := _glow_light(row, Vector3(0, 0.9, 0.3), glow, 2.6, 6.5)
		rows.append({"node": row, "foxes": foxes, "lamp": lamp})
	_traps[leg].append({"node": node, "trap": trap, "piece": piece, "rows": rows})


func _roll(one: Dictionary, clock: float) -> void:
	var now := MonkeyRoute.rolls(one.trap, clock)
	var camera := get_viewport().get_camera_3d()
	for i in one.rows.size():
		var row: Dictionary = one.rows[i]
		row.node.visible = i < now.size()
		if i >= now.size():
			continue
		var n: float = now[i].n
		var along: float = now[i].along
		var here := MonkeyRoute.on_line(one.piece.line, along)
		row.node.position = here.at
		row.node.rotation.y = here.turn
		row.node.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 2.0, one.trap.long - along) * smoothstep(0.0, 1.2, along))
		for lane in 3:
			var fox: Node3D = row.foxes[lane]
			fox.visible = lane - 1 in now[i].lanes
			fox.position.y = 0.42 + 0.1 * absf(sin(along * 2.1 + lane))
			fox.rotation.z = 0.16 * sin(along * 2.1 + lane)
		if camera and along > 2.0 and one.trap.long - along > 2.0 and row.node.global_position.distance_to(camera.global_position) < 11.0 and _yipped.get(one.trap.phase, -1.0) < n:
			_yipped[one.trap.phase] = n
			_game.sounds.play_at("yip", row.node.global_position, -8.0)


## The world on both sides, wherever the road does not come.
func _line_the_road(node: Node3D, piece: Dictionary) -> void:
	var long: float = piece.at.distance_to(piece.tip)
	for i in 5:
		for tries in 6:
			var side := 1.0 if (i + tries) % 2 else -1.0
			var spot := Vector3(side * _rng.randf_range(10.0, 26.0), _rng.randf_range(-7.0, 1.0), -_rng.randf() * long)
			var there := MonkeyRoute.at(piece, spot)
			var free := true
			for point in _track:
				if Vector2(point.x - there.x, point.z - there.z).length() < 12.5:
					free = false
					break
			if free:
				if piece.neon:
					_building(node, spot, absf(spot.x), -side)
				else:
					_crag(node, spot)
				break


func _building(node: Node3D, at: Vector3, away: float, inwards: float) -> void:
	var size := Vector3(_rng.randf_range(4.0, 7.5), _rng.randf_range(20.0, 34.0) + away * 0.5, _rng.randf_range(4.0, 7.5))
	var top := at.y + _rng.randf_range(2.0, 9.0) + away * 0.25
	_add(node, _box(), _glass, Vector3(at.x, top - size.y / 2.0, at.z), Vector3.ZERO, size)
	_add(node, _box(), _paint(Color(0.14, 0.14, 0.18)), Vector3(at.x, top + 0.1, at.z), Vector3.ZERO, Vector3(size.x + 0.3, 0.4, size.z + 0.3))
	var front := Vector3(at.x + inwards * (size.x / 2.0 + 0.3), top - 1.2, at.z)
	match _rng.randi() % 4:
		0: _screen(node, front + Vector3.DOWN * 2.4, 90.0 * inwards, _rng.randf_range(0, 6))
		1, 2:
			var color: Color = NEONS[_rng.randi() % NEONS.size()]
			_sign(node, front + Vector3(inwards * 0.2, 0, size.z * 0.3), 35.0 * inwards, WORDS[_rng.randi() % WORDS.size()], color, 1.5)
		3:  # a water tank, and a red lamp for the helicopters
			_add(node, _tube(0.9, 0.9, 1.5, 10), _paint(Color(0.3, 0.28, 0.27)), Vector3(at.x, top + 1.1, at.z))
			_add(node, _tube(0.05, 0.08, 4.0, 5), _paint(Color(0.3, 0.3, 0.34)), Vector3(at.x + 1.3, top + 2.0, at.z))
			_add(node, _ball(), _paint(Color(1.0, 0.15, 0.1), 2.4), Vector3(at.x + 1.3, top + 4.1, at.z), Vector3.ZERO, Vector3.ONE * 0.3)


## A finger of rock with something growing or standing on it.
func _crag(node: Node3D, at: Vector3) -> void:
	var wide := _rng.randf_range(2.2, 4.2)
	var rock := _paint(Color(0.21, 0.23, 0.28))
	_add(node, _tube(0.45, 0.85, 1.0, 7), rock, at + Vector3.DOWN * 13.0, Vector3(_rng.randf_range(-3, 3), _rng.randf() * 360.0, _rng.randf_range(-3, 3)), Vector3(wide * 1.6, 26.0, wide * 1.6))
	for i in 3:
		_add(node, _stonework(i), rock, at + Vector3(_rng.randf_range(-1, 1) * wide * 0.7, -0.6 - i * 2.0, _rng.randf_range(-1, 1) * wide * 0.7), Vector3(0, _rng.randf() * 360, 0), Vector3.ONE * wide * _rng.randf_range(0.6, 1.0))
	_add(node, _ball(), _paint(Color(0.16, 0.27, 0.16)), at + Vector3.DOWN * 0.1, Vector3.ZERO, Vector3(wide * 1.3, 0.7, wide * 1.3))
	if _rng.randf() < 0.45:
		var inwards := Vector3(-signf(at.x), 0, 0)
		_waterfall(node, at + inwards * wide * 0.2 + Vector3.UP * 0.32, at + inwards * wide * 1.15 + Vector3.UP * 0.2, 0.6, 11.0)
	match _rng.randi() % 5:
		0, 1: _cherry(node, at, _rng.randf_range(1.0, 1.6))
		2: _pine(node, at, _rng.randf_range(1.2, 1.9), false)
		3: _shrine(node, at)
		4:
			for i in 9:
				var spot := at + Vector3(_rng.randf_range(-1, 1) * wide * 0.5, 0, _rng.randf_range(-1, 1) * wide * 0.5)
				var tall := _rng.randf_range(5.0, 8.0)
				var tilt := Vector3(_rng.randf_range(-6, 6), 0, _rng.randf_range(-6, 6))
				_add(node, _tube(0.07, 0.09, 1.0, 6), _paint(Color(0.3, 0.44, 0.18)), spot + Vector3.UP * tall / 2.0, tilt, Vector3(1, tall, 1))
				_add(node, _ball(), _paint(Color(0.17, 0.33, 0.15)), spot + Vector3.UP * tall * 0.92, tilt, Vector3(1.0, 2.2, 1.0))


func _cherry(node: Node3D, at: Vector3, size: float) -> void:
	var bark := _paint(Color(0.17, 0.11, 0.12))
	var lean := _rng.randf_range(-14, 14)
	_add(node, _tube(0.16, 0.3, 2.8, 7), bark, at + Vector3.UP * 1.3 * size, Vector3(0, 0, lean), Vector3.ONE * size)
	for side: float in [-1.0, 1.0]:
		_add(node, _tube(0.06, 0.15, 2.0, 6), bark, at + Vector3(0.7 * side, 3.0, 0) * size, Vector3(0, 0, -48 * side), Vector3.ONE * size)
	for i in 7:
		var turn := TAU * i / 7.0
		var out := 1.5 if i else 0.0
		_add(node, _ball(), _paint(Color(0.86, 0.45, 0.57) if i % 2 else Color(0.95, 0.62, 0.7), 0.12), at + Vector3(sin(turn) * out, 3.6 + 0.5 * sin(i * 2.4), cos(turn) * out) * size, Vector3(0, i * 40, 0), Vector3(2.1, 1.2, 1.9) * size)


func _pine(node: Node3D, at: Vector3, size: float, snowy: bool) -> void:
	_add(node, _tube(0.1, 0.22, 3.4, 6), _paint(Color(0.2, 0.13, 0.1)), at + Vector3.UP * 1.7 * size, Vector3(0, 0, 7), Vector3.ONE * size)
	for i in 4:
		var where := at + Vector3((0.7 if i % 2 else -0.6) * (1.0 - i * 0.2), 1.7 + i * 0.62, 0.25 * sin(i * 2.0)) * size
		_add(node, _ball(), _paint(Color(0.1, 0.24, 0.17)), where, Vector3.ZERO, Vector3(2.0 - i * 0.3, 0.6, 1.7 - i * 0.25) * size)
		if snowy:
			_add(node, _ball(), _paint(Color(0.8, 0.87, 0.96)), where + Vector3.UP * 0.17 * size, Vector3.ZERO, Vector3(1.7 - i * 0.26, 0.38, 1.4 - i * 0.2) * size)


func _shrine(node: Node3D, at: Vector3) -> void:
	for i in 3:
		var size := 1.0 - i * 0.24
		var y := i * 2.1
		_add(node, _box(), _paint(Color(0.66, 0.6, 0.5)), at + Vector3.UP * (y + 0.8), Vector3.ZERO, Vector3(2.4 * size, 1.7, 2.4 * size))
		_add(node, _box(), _paint(Color(1.0, 0.72, 0.38), 0.9), at + Vector3.UP * (y + 0.85), Vector3.ZERO, Vector3(1.0 * size, 0.7, 2.44 * size))
		_add(node, _box(), _paint(Color(1.0, 0.72, 0.38), 0.9), at + Vector3.UP * (y + 0.85), Vector3.ZERO, Vector3(2.44 * size, 0.7, 1.0 * size))
		_add(node, _tube(0.5, 2.7, 0.9, 4), _tiles, at + Vector3.UP * (y + 2.0), Vector3(0, 45, 0), Vector3(size, 1, size))
	_add(node, _tube(0.03, 0.09, 1.6, 5), _paint(Color(0.85, 0.62, 0.22)), at + Vector3.UP * 7.2)


func _torii(node: Node3D, at: Vector3, size: float) -> void:
	torii(node, at, 0.0, size, _paint(RED), _paint(Color(0.09, 0.08, 0.1)))
	for side: float in [-1.0, 1.0]:
		_collider(node, _tube_shape(0.24 * size, 4.0 * size), at + Vector3(1.75 * side, 2.0, 0) * size)


## A gate between this world and the next. "turn" in degrees.
static func torii(node: Node3D, at: Vector3, turn: float, size: float, red: Material, black: Material) -> Node3D:
	var gate := Node3D.new()
	gate.position = at
	gate.rotation_degrees.y = turn
	gate.scale = Vector3.ONE * size
	node.add_child(gate)
	var parts := []
	for side: float in [-1.0, 1.0]:
		parts.append([PestLook._cone(0.17, 0.21, 3.9, 9), red, Vector3(1.75 * side, 1.95, 0), Vector3(0, 0, 3 * side), Vector3.ONE])
		parts.append([PestLook._cone(0.27, 0.29, 0.5, 9), black, Vector3(1.86 * side, 0.25, 0), Vector3.ZERO, Vector3.ONE])
		parts.append([BoxMesh.new(), red, Vector3(1.35 * side, 4.02, 0), Vector3(0, 0, 5 * side), Vector3(2.75, 0.26, 0.36)])  # it curls up at the ends
		parts.append([BoxMesh.new(), black, Vector3(1.38 * side, 4.22, 0), Vector3(0, 0, 5 * side), Vector3(2.9, 0.16, 0.5)])
	parts.append([BoxMesh.new(), red, Vector3(0, 3.1, 0), Vector3.ZERO, Vector3(4.3, 0.24, 0.22)])
	parts.append([BoxMesh.new(), black, Vector3(0, 3.55, 0.02), Vector3.ZERO, Vector3(0.44, 0.66, 0.26)])
	for part: Array in parts:
		var m := MeshInstance3D.new()
		m.mesh = part[0]
		m.material_override = part[1]
		m.position = part[2]
		m.rotation_degrees = part[3]
		m.scale = part[4]
		gate.add_child(m)
	return gate


func _ornament(deck: Node3D, city: bool, at: Vector3, which: int) -> void:
	if city:
		if which % 2:
			_machine(deck, at, -90.0 * signf(at.x), which)
			return
		_add(deck, _tube(0.07, 0.1, 5.2, 6), _paint(Color(0.2, 0.2, 0.25)), at + Vector3.UP * 2.6)
		_collider(deck, _tube_shape(0.15, 5.0), at + Vector3.UP * 2.5)
		var color: Color = NEONS[(which + _rng.randi()) % NEONS.size()]
		_sign(deck, at + Vector3(0, 5.0, 0.15), 0.0, WORDS[_rng.randi() % WORDS.size()], color, 0.7)
		_glow_light(deck, at + Vector3(-signf(at.x), 3.4, 0.8), color, 2.6, 9.0)
	elif which % 2:
		_cherry(deck, at, 1.0)
		_collider(deck, _tube_shape(0.3, 2.6), at + Vector3.UP * 1.3)
	else:
		_stone_lantern(deck, at, true)


## A real one: it only sells drinks. The other kind is in yokai.gd.
func _machine(parent: Node3D, at: Vector3, turn: float, which: int) -> void:
	var tins: Array[Color] = [Color(0.62, 0.1, 0.12), Color(0.12, 0.25, 0.6), Color(0.75, 0.75, 0.78)]
	var holder := Node3D.new()
	holder.position = at
	holder.rotation_degrees.y = turn
	parent.add_child(holder)
	var maker := PestLook.new("", 0)
	YokaiLook.vending(holder, maker, tins[which % 3])
	maker.free()
	var box := BoxShape3D.new()
	box.size = Vector3(1.12, 2.1, 0.8)
	_collider(holder, box, Vector3.UP * 1.05)
	_glow_light(holder, Vector3(0, 1.4, -1.1), Color(0.6, 0.85, 1.0), 1.6, 5.0)


func _stone_lantern(parent: Node3D, at: Vector3, lit: bool) -> void:
	var stone := _paint(Color(0.36, 0.37, 0.4))
	_add(parent, _tube(0.34, 0.42, 0.22, 6), stone, at + Vector3.UP * 0.11)
	_add(parent, _tube(0.13, 0.16, 0.9, 8), stone, at + Vector3.UP * 0.65)
	_add(parent, _tube(0.36, 0.24, 0.16, 6), stone, at + Vector3.UP * 1.16)
	_add(parent, _tube(0.22, 0.22, 0.36, 6), _paint(Color(1.0, 0.68, 0.32), 1.5), at + Vector3.UP * 1.4)
	for i in 3:
		var turn := TAU * i / 3.0
		_add(parent, _box(), stone, at + Vector3(sin(turn) * 0.2, 1.4, cos(turn) * 0.2), Vector3(0, rad_to_deg(turn), 0), Vector3(0.12, 0.38, 0.1))
	_add(parent, _tube(0.08, 0.5, 0.3, 6), stone, at + Vector3.UP * 1.72)
	_add(parent, _ball(), stone, at + Vector3.UP * 1.93, Vector3.ZERO, Vector3.ONE * 0.18)
	_collider(parent, _tube_shape(0.32, 1.9), at + Vector3.UP * 0.95)
	if lit:
		_glow_light(parent, at + Vector3(0, 1.7, 0.7), Color(1.0, 0.64, 0.32), 2.4, 8.0)


func _paper_lantern(parent: Node3D, at: Vector3, size: float, lit: bool) -> void:
	_add(parent, _ball(), _paint(Color(1.0, 0.36, 0.16), 1.0), at + Vector3.DOWN * 0.25 * size, Vector3.ZERO, Vector3(0.36, 0.46, 0.36) * size)
	for y: float in [0.0, -0.5]:
		_add(parent, _tube(0.09, 0.09, 0.05, 8), _dark_wood, at + Vector3.UP * y * size, Vector3.ZERO, Vector3.ONE * size)
	if lit:
		_glow_light(parent, at + Vector3.DOWN * 0.4, Color(1.0, 0.45, 0.2), 1.6, 5.0)


# --- Signs ---

## One letter, one unit high, with its lower left corner at the origin, facing +Z.
func _letter(which: String) -> Mesh:
	var key := "letter " + which
	if _shapes.has(key):
		return _shapes[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lines: Array = LINES[which]
	for i in range(0, lines.size(), 4):
		var a := Vector3(lines[i], lines[i + 1], 0)
		var b := Vector3(lines[i + 2], lines[i + 3], 0)
		var way := (b - a).normalized()
		var side := Vector3(-way.y, way.x, 0) * 0.055
		a -= way * 0.05
		b += way * 0.05
		for flip: float in [1.0, -1.0]:  # readable from the front; the back is there too
			tool.set_normal(Vector3(0, 0, flip))
			var corners_ := [a - side, a + side, b + side, b - side] if flip < 0.0 else [a + side, a - side, b - side, b + side]
			for k: int in [0, 2, 1, 0, 3, 2]:
				tool.add_vertex(corners_[k])
	_shapes[key] = tool.commit()
	return _shapes[key]


## Reads from the top down. "at" is the middle of its upper edge, and it faces +Z before it is turned.
func _sign(parent: Node3D, at: Vector3, turn: float, word: String, color: Color, size: float) -> void:
	var board := Node3D.new()
	board.position = at
	board.rotation_degrees.y = turn
	board.scale = Vector3.ONE * size
	parent.add_child(board)
	var letters := word.split(" ")
	var tall := letters.size() * 1.0 + 0.3
	var tube := _paint(color, 2.0)
	_add(board, _box(), _paint(Color(0.05, 0.04, 0.08)), Vector3(0, -tall / 2.0, -0.08), Vector3.ZERO, Vector3(1.3, tall, 0.14))
	for side: float in [-1.0, 1.0]:
		_add(board, _box(), tube, Vector3(0.65 * side, -tall / 2.0, -0.02), Vector3.ZERO, Vector3(0.06, tall, 0.1))
		_add(board, _box(), tube, Vector3(0, -tall / 2.0 + tall / 2.0 * side, -0.02), Vector3.ZERO, Vector3(1.36, 0.06, 0.1))
	var ink := _paint(color.lerp(Color.WHITE, 0.55), 2.0)
	for i in letters.size():
		_add(board, _letter(letters[i]), ink, Vector3(-0.42, -1.02 - i, 0.04), Vector3.ZERO, Vector3(0.84, 0.84, 1))


func _screen(parent: Node3D, at: Vector3, turn: float, channel: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = at
	holder.rotation_degrees.y = turn
	parent.add_child(holder)
	var picture := ShaderMaterial.new()
	picture.shader = preload("res://shaders/screen.gdshader")
	picture.set_shader_parameter("channel", channel)
	if not _shapes.has("quad"):
		_shapes["quad"] = QuadMesh.new()
	_add(holder, _shapes["quad"], picture, Vector3(0, 0, 0.12), Vector3.ZERO, Vector3(5.4, 3.3, 1))
	_add(holder, _box(), _paint(Color(0.05, 0.05, 0.07)), Vector3.ZERO, Vector3.ZERO, Vector3(5.8, 3.7, 0.2))
	return holder


func _make_signal(node: Node3D, at: Vector3, phase: float, leg: int) -> void:
	var iron := _paint(Color(0.16, 0.16, 0.2))
	_add(node, _tube(0.07, 0.09, 3.5, 6), iron, at + Vector3.UP * 1.7)
	_add(node, _box(), iron, at + Vector3(0, 2.9, 0), Vector3.ZERO, Vector3(0.5, 1.0, 0.3))
	var one := {"phase": phase}
	for lamp: Array in [["stop", 3.13, Color(1.0, 0.12, 0.08)], ["go", 2.67, Color(0.1, 1.0, 0.55)]]:
		var light := Node3D.new()
		light.position = at + Vector3(0, lamp[1], 0.17)
		node.add_child(light)
		var ink := _paint(lamp[2], 2.4)
		_add(light, _ball(), ink, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.1, 0.1, 0.04))  # a little man
		_add(light, _box(), ink, Vector3(0, 0, 0), Vector3.ZERO, Vector3(0.12, 0.14, 0.03))
		for side: float in [-1.0, 1.0]:
			_add(light, _box(), ink, Vector3(0.04 * side, -0.12, 0), Vector3(0, 0, 22 * side if lamp[0] == "go" else 0.0), Vector3(0.04, 0.14, 0.03))
		_glow_light(light, Vector3(-0.4, 0, 0.6), lamp[2], 1.8, 6.0)
		one[lamp[0]] = light
	_signals[leg].append(one)


# --- Air, mist and what is far away ---

func _make_sky(root: Node3D) -> void:
	root.add_child(_sky)
	var far := func(color: Color, glow := 0.0) -> StandardMaterial3D:
		var m := _material(color, glow)
		m.disable_fog = true
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		return m
	var moon := _add(_sky, _cone(11.0, 11.0, 0.2, 26), far.call(Color(0.95, 0.9, 0.76)), Vector3(72, 78, -168), Vector3(90, 0, 0))
	moon.look_at_from_position(moon.position, Vector3.ZERO)
	moon.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	var fuji: Color = Color(0.15, 0.2, 0.36)
	_add(_sky, _cone(9.0, 85.0, 62.0, 15), far.call(fuji), Vector3(-30, -8, -205))
	_add(_sky, _cone(8.6, 24.0, 14.6, 15), far.call(Color(0.62, 0.7, 0.86)), Vector3(-30, 16.6, -205), Vector3.ZERO, Vector3(1.03, 1, 1.03))
	_sun = _add(_sky, _cone(15.0, 15.0, 0.2, 28), far.call(Color(1.3, 0.35, 0.14)), Vector3(26, -30, -190), Vector3(90, 0, 0))
	_sky.scale = Vector3.ONE * 5.0  # behind the last of the city
	for i in 3:
		var layer := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(420, 420)
		layer.mesh = sheet
		var haze := ShaderMaterial.new()
		haze.shader = preload("res://shaders/mist.gdshader")
		haze.set_shader_parameter("thick", [0.9, 0.45, 0.2][i])
		haze.set_shader_parameter("drift", [Vector2(0.3, 0.1), Vector2(-0.2, 0.25), Vector2(0.35, -0.2)][i])
		haze.render_priority = i - 3
		layer.material_override = haze
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(layer)
		_mist.append(layer)
	_petals = SpellLooks._spray(SpellLooks._petal(), [Color(1.0, 0.75, 0.82), Color(0.95, 0.55, 0.66)], 70, 7.0, 0.09, 0.3, 0.8, Vector3(0.1, -0.12, 0.05))
	_petals.direction = Vector3(0.5, -1, 0.2)
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_petals.emission_box_extents = Vector3(16, 0.5, 16)
	_petals.preprocess = 7.0
	root.add_child(_petals)
	_lights_up = SpellLooks._spray(_tube(0.36, 0.26, 0.8, 7), [Color(1.0, 0.5, 0.15, 0.0), Color(1.0, 0.62, 0.25, 0.95), Color(1.0, 0.55, 0.2, 0.9), Color(0.9, 0.35, 0.1, 0.0)], 40, 26.0, 1.9, 0.3, 0.8, Vector3(0.02, 0.0, 0.01), true)
	(_lights_up.material_override as StandardMaterial3D).disable_fog = true
	_lights_up.direction = Vector3(0.2, 1, 0.1)  # paper lanterns that somebody let go
	_lights_up.spread = 12.0
	_lights_up.angle_max = 0.0
	_lights_up.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_lights_up.emission_ring_axis = Vector3.UP
	_lights_up.emission_ring_radius = 75.0
	_lights_up.emission_ring_inner_radius = 34.0
	_lights_up.emission_ring_height = 16.0
	_lights_up.preprocess = 26.0
	root.add_child(_lights_up)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.018, 0.75, 0.018)
	_rain = SpellLooks._spray(drop, [Color(0.75, 0.7, 1.0, 0.4), Color(0.75, 0.7, 1.0, 0.4)], 190, 0.75, 1.0, 17.0, 20.0, Vector3.ZERO)
	_rain.direction = Vector3(0.06, -1, 0.03)
	_rain.spread = 0.0
	_rain.angle_max = 0.0
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(15, 2, 15)
	_rain.preprocess = 0.7
	root.add_child(_rain)


## The sun comes up over the last deck.
func sunrise() -> void:
	_dawning = true


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if Engine.is_editor_hint() or camera == null or _game == null or road == null:
		return
	_mood = move_toward(_mood, 1.0 if neon else 0.0, delta * 0.6)
	_dawn = move_toward(_dawn, 1.0 if _dawning else 0.0, delta * 0.16)
	_low = lerpf(_low, _game.climb.foothold.y, 1.0 - exp(-delta * 1.2))
	var at := camera.global_position
	_sky.global_position = Vector3(at.x, _low, at.z)
	_sun.position.y = lerpf(-34.0, 24.0, _dawn)
	_petals.global_position = Vector3(at.x, _low + 8.0, at.z)
	_petals.emitting = not neon
	_lights_up.global_position = Vector3(_lights_up.global_position.x, _low - 3.0, _lights_up.global_position.z) if Vector2(at.x - _lights_up.global_position.x, at.z - _lights_up.global_position.z).length() < 12.0 else Vector3(at.x, _low - 3.0, at.z)
	_lights_up.emitting = not neon
	_rain.global_position = Vector3(at.x, at.y + 7.0, at.z)
	_rain.emitting = neon and not _dawning
	var night := Color(0.09, 0.12, 0.25).lerp(Color(0.2, 0.08, 0.27), _mood)
	var rim := Color(0.2, 0.25, 0.43).lerp(Color(0.42, 0.14, 0.4), _mood)
	var skies: ProceduralSkyMaterial = _air.sky.sky_material
	skies.sky_top_color = Color(0.03, 0.05, 0.14).lerp(Color(0.05, 0.02, 0.12), _mood).lerp(Color(0.3, 0.38, 0.62), _dawn)
	skies.sky_horizon_color = rim.lerp(Color(1.0, 0.5, 0.28), _dawn)
	skies.ground_horizon_color = skies.sky_horizon_color
	_air.fog_light_color = night.lerp(Color(0.8, 0.42, 0.32), _dawn)
	_air.ambient_light_color = Color(0.5, 0.58, 0.95).lerp(Color(0.72, 0.5, 0.95), _mood).lerp(Color(1.0, 0.75, 0.6), _dawn)
	_air.ambient_light_energy = lerpf(0.8, 0.6, _mood) + 0.3 * _dawn
	var sun: DirectionalLight3D = $Moon
	sun.light_color = Color(0.62, 0.74, 1.0).lerp(Color(0.72, 0.6, 1.0), _mood).lerp(Color(1.0, 0.68, 0.42), _dawn)
	sun.light_energy = lerpf(1.05, 0.6, _mood) + 0.8 * _dawn
	for skin: ShaderMaterial in _hazy:
		skin.set_shader_parameter("haze", rim.lerp(Color(1.0, 0.5, 0.28), _dawn))
	for i in _mist.size():
		_mist[i].global_position = Vector3(at.x, _low - [21.0, 15.5, 10.0][i], at.z)
		(_mist[i].material_override as ShaderMaterial).set_shader_parameter("color", rim.lerp(Color(1.0, 0.6, 0.45), _dawn) * (0.75 + i * 0.15))
