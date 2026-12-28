class_name RoadRides
extends RefCounted
## The parts of the Monkey Road that take you somewhere: the loop line, hot air with an umbrella, the pachinko machine and
## the carp that leap up a waterfall. Where they are comes from monkey_route.gd; monkey_road.gd owns one of these.

const HOLDS := 2300.0  # above this a height is no height, see on_ride
const STEP := 4096.0
const BASIN := 1.95  # how wide the pools under the hot winds are, from the middle
const WADE := 0.5  # and how deep
const UNDER := 3.5  # how far below the lifting part of a wind its pool is

var r: MonkeyRoad
var trains: Array[Dictionary] = []  # every line of every train: "piece", "ride"
var _cars: Array = []
var _winds: Array[Dictionary] = []
var _umbrellas := {}


func _init(road: MonkeyRoad) -> void:
	r = road


func clear() -> void:
	trains.clear()
	_winds.clear()
	for one: Node3D in _umbrellas.values():
		if is_instance_valid(one):
			one.queue_free()
	_umbrellas.clear()


# --- Trains ---

## Where a train is now, seen from where it started.
func offset(id: int) -> Vector3:
	var one := trains[id]
	return Basis(Vector3.UP, one.piece.yaw) * Vector3.FORWARD * MonkeyRoute.ride_at(one.ride, r._game.climb.clock)


func speed(id: int, clock: float) -> Vector3:
	if id < 0 or id >= trains.size():
		return Vector3.ZERO
	var one := trains[id]
	return Basis(Vector3.UP, one.piece.yaw) * Vector3.FORWARD * MonkeyRoute.ride_speed(one.ride, clock)


## A place on the train for the others: every machine then puts it on its own train. Which train is hidden in the height.
func off_ride(id: int, where: Vector3) -> Vector3:
	return where - offset(id) + Vector3.UP * STEP * (id + 1) if id < trains.size() else where


func on_ride(where: Vector3) -> Vector3:
	var id := roundi(where.y / STEP) - 1
	return where - Vector3.UP * STEP * (id + 1) + offset(id) if id >= 0 and id < trains.size() else where


func add_trains(piece: Dictionary) -> void:
	for ride: Dictionary in piece.rides:
		trains.append({"piece": piece, "ride": ride})


func look_stop(body: Node3D, city: bool, size: Vector2) -> void:
	var floor_: Material = r._streets[r._now.floor] if city else r._paving[r._now.floor]
	r._add(body, r._box(), floor_, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(size.x, 0.3, size.y))
	r._add(body, r._box(), r._paint(Color(0.16, 0.16, 0.2)) if city else r._paint(r._rock), Vector3(0, -8.0, 0), Vector3.ZERO, Vector3(size.x * 0.86, 15.4, size.y * 0.8))
	r._add(body, r._box(), r._paint(Color(1.0, 0.8, 0.1), 0.35) if city else r._paint(MonkeyRoad.RED), Vector3(0, 0.005, 0), Vector3.ZERO, Vector3(size.x * 0.98, 0.02, 0.24))
	for side: float in [-1.0, 1.0]:
		if city:
			r._add(body, r._tube(0.05, 0.05, 2.9, 5), r._paint(Color(0.3, 0.3, 0.35)), Vector3(size.x * 0.46 * side, 1.45, 0))
			r._add(body, r._box(), r._paint(Color(0.35, 0.85, 0.3), 1.1), Vector3(size.x * 0.46 * side, 2.7, 0), Vector3.ZERO, Vector3(1.0, 0.42, 0.1))
			r._add(body, r._box(), r._paint(Color(0.95, 0.95, 0.95), 0.9), Vector3(size.x * 0.46 * side, 2.7, 0), Vector3.ZERO, Vector3(1.02, 0.13, 0.12))
		else:
			r._stone_lantern(body, Vector3(size.x * 0.45 * side, 0, 0), side > 0.0)


func look_car(body: Node3D, city: bool, size: Vector2, plat: Dictionary) -> void:
	if city:
		r._look_raft(body, true, size, "")
		r._add(body, r._box(), r._paint(Color(0.12, 0.12, 0.15)), Vector3(0, -2.6, 0), Vector3.ZERO, Vector3(size.x * 0.7, 0.4, size.y * 0.8))
		for k in 2:  # doors
			for side: float in [-1.0, 1.0]:
				r._add(body, r._box(), r._paint(Color(0.45, 0.48, 0.53)), Vector3(size.x * 0.488 * side, -1.3, size.y * (0.22 if k else -0.22)), Vector3.ZERO, Vector3(0.05, 1.9, 1.1))
		if plat.car == 2 or plat.car == 0:
			for side: float in [-1.0, 1.0]:
				r._add(body, r._ball(), r._paint(Color(1.0, 0.95, 0.8), 2.0) if plat.car == 2 else r._paint(Color(1.0, 0.1, 0.1), 2.0), Vector3(size.x * 0.36 * side, -2.0, size.y * (-0.485 if plat.car == 2 else 0.485)), Vector3.ZERO, Vector3(0.36, 0.28, 0.1))
		return
	r._add(body, r._box(), r._raft_floor, Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(size.x, 0.24, size.y))
	r._add(body, r._box(), r._paint(MonkeyRoad.RED), Vector3(0, -0.32, 0), Vector3.ZERO, Vector3(size.x * 1.04, 0.18, size.y * 1.02))
	r._add(body, r._box(), r._wood, Vector3(0, -1.5, 0), Vector3.ZERO, Vector3(size.x * 0.72, 2.0, size.y * 0.84))
	r._add(body, r._box(), r._paint(Color(1.0, 0.6, 0.25), 0.8), Vector3(0, -1.4, 0), Vector3.ZERO, Vector3(size.x * 0.73, 0.9, size.y * 0.6))
	for side: float in [-1.0, 1.0]:
		for i in 5:
			r._add(body, r._ball(), r._paint(Color(1.0, 0.45, 0.16) if i % 2 else Color(1.0, 0.8, 0.55), 1.1), Vector3(size.x * 0.5 * side, -0.72, (i - 2) * size.y * 0.2), Vector3.ZERO, Vector3(0.44, 0.56, 0.44))
		for k: float in [-1.0, 1.0]:
			r._add(body, r._tube(0.75, 0.75, 0.22, 12), r._dark_wood, Vector3(size.x * 0.4 * side, -2.3, size.y * 0.3 * k), Vector3(0, 0, 90))
			r._add(body, r._tube(0.2, 0.2, 0.3, 8), r._paint(Color(0.85, 0.65, 0.2)), Vector3(size.x * 0.4 * side, -2.3, size.y * 0.3 * k), Vector3(0, 0, 90))


func make_line(node: Node3D, piece: Dictionary) -> void:
	var from: float = -4.8
	var to: float = piece.plats[-1].at.z + piece.plats[-1].size.y / 2.0
	var long := from - to
	var steel := r._paint(Color(0.45, 0.46, 0.5)) if piece.neon else r._dark_wood
	var deck := r._paint(Color(0.17, 0.17, 0.21)) if piece.neon else r._paint(Color(0.2, 0.13, 0.1))
	var sleepers: Array = []
	for side: float in [-1.0, 1.0]:
		var x := MonkeyRoute.TRACK * side
		r._add(node, r._box(), deck, Vector3(x, -3.25, (from + to) / 2.0), Vector3.ZERO, Vector3(3.2, 0.5, long))
		for rail: float in [-0.7, 0.7]:
			r._add(node, r._box(), steel, Vector3(x + rail, -2.85, (from + to) / 2.0), Vector3.ZERO, Vector3(0.12, 0.14, long))
		if piece.neon:
			r._add(node, r._box(), r._paint(r._neon, 1.2), Vector3(x + 1.62 * side, -3.05, (from + to) / 2.0), Vector3.ZERO, Vector3(0.06, 0.08, long))
		for i in int(long / 1.1):
			sleepers.append([Transform3D(Basis.from_scale(Vector3(2.2, 0.1, 0.32)), Vector3(x, -2.95, from - 0.5 - i * 1.1)), Color.WHITE])
	var row := MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = r._box()
	many.instance_count = sleepers.size()
	for i in sleepers.size():
		many.set_instance_transform(i, sleepers[i][0])
	row.multimesh = many
	row.material_override = r._paint(Color(0.3, 0.3, 0.34)) if piece.neon else r._wood
	row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(row)
	r.ground.viaduct(node, piece, from, to)
	for sign_: Dictionary in piece.traps[0].signs:
		_make_sign(node, piece, sign_)


## What hangs in the way, on one side or right across.
func _make_sign(node: Node3D, piece: Dictionary, sign_: Dictionary) -> void:
	var side := 1.0 if sign_.track else -1.0
	var x := MonkeyRoute.TRACK * side
	var z: float = sign_.z
	var iron := r._paint(Color(0.3, 0.31, 0.36)) if piece.neon else r._paint(MonkeyRoad.RED)
	var post := x + 2.5 * side
	r._add(node, r._tube(0.14, 0.18, 9.5, 7), iron, Vector3(post, 1.4, z))
	r._add(node, r._box(), iron, Vector3(x + 1.9 * side, -3.2, z), Vector3.ZERO, Vector3(1.7, 0.36, 0.5))  # bolted to the line
	var yellow := r._paint(Color(1.0, 0.75, 0.05), 0.75)
	var black := r._paint(Color(0.04, 0.04, 0.05))
	if sign_.how == "low":
		if piece.neon:
			r._add(node, r._box(), yellow, Vector3(x + 0.4 * side, 0.58, z), Vector3.ZERO, Vector3(4.2, 0.3, 0.3))
			for i in 6:
				r._add(node, r._box(), black, Vector3(x + 0.4 * side + (i - 2.5) * 0.68, 0.58, z), Vector3(0, 0, 32), Vector3(0.17, 0.35, 0.32))
		else:  # a rope as thick as you are
			r._add(node, r._tube(0.19, 0.19, 1.0, 8), r._paint(Color(0.75, 0.63, 0.36), 0.25), Vector3(x + 0.4 * side, 0.6, z), Vector3(0, 0, 90), Vector3(1, 4.2, 1))
			for i in 5:
				r._add(node, r._box(), r._paint(Color(0.95, 0.95, 1.0), 0.6), Vector3(x + 0.4 * side + (i - 2) * 0.75, 0.32, z + 0.1), Vector3(0, 0, 12 if i % 2 else -12), Vector3(0.2, 0.42, 0.03))
		return
	var way := -1.0 if sign_.how == "left" else 1.0
	var at := Vector3(x + 0.8 * way, 1.75, z)
	r._add(node, r._box(), iron, Vector3((post + x - 1.6 * side) / 2.0, 5.6, z), Vector3.ZERO, Vector3(absf(post - x + 1.6 * side), 0.24, 0.24))
	for rod: float in [-0.5, 0.5]:
		r._add(node, r._tube(0.03, 0.03, 2.7, 4), iron, Vector3(at.x + rod, 4.3, z))
	if piece.neon:
		r._add(node, r._box(), yellow, at, Vector3.ZERO, Vector3(1.55, 2.5, 0.16))
		for i in 4:
			r._add(node, r._box(), black, at + Vector3(0, (i - 1.5) * 0.66, 0), Vector3(0, 0, 32), Vector3(1.55, 0.24, 0.18))
		return
	var paper := r._paint(Color(0.95, 0.2, 0.1), 0.7)
	r._add(node, r._ball(), paper, at, Vector3.ZERO, Vector3(1.6, 2.4, 1.6))
	for high: float in [-1.1, 1.1]:
		r._add(node, r._tube(0.42, 0.42, 0.24, 10), black, at + Vector3.UP * high)
	for i in 3:
		r._add(node, r._tube(0.5, 0.5, 0.05, 14), r._paint(Color(0.6, 0.08, 0.05)), at + Vector3.UP * (i - 1) * 0.55, Vector3.ZERO, Vector3(1.62, 1, 1.62))


func hit_by_sign(trap: Dictionary, spot: Vector3, clock: float) -> Vector3:
	var fast: Array[float] = []
	for t in 2:
		var ride: Dictionary = trap.ride.duplicate()
		ride.phase += 0.5 * t
		fast.append(MonkeyRoute.ride_speed(ride, clock))
	for sign_: Dictionary in trap.signs:
		if absf(spot.z - sign_.z) > 0.55 or absf(fast[sign_.track]) < 2.0:
			continue
		var x := spot.x - MonkeyRoute.TRACK * (1.0 if sign_.track else -1.0)
		var feet: float = spot.y - 1.0 - trap.roof
		if absf(x) > 1.9 or feet < -0.4 or feet > 2.2:
			continue
		if sign_.how == "low" and feet < 0.42 or sign_.how == "left" and x < 0.2 or sign_.how == "right" and x > -0.2:
			return Vector3(0, 4.0, 7.5 * signf(fast[sign_.track]))
	return Vector3.ZERO


# --- Hot air ---

func look_vent(body: Node3D, city: bool, size: Vector2) -> void:
	var half := size.x / 2.0
	if city:
		r._add(body, r._tube(0.5, 0.5, 1.0, 16), r._paint(Color(0.13, 0.13, 0.16)), Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(size.x, 0.4, size.y))
		for i in 7:
			var x := (i - 3) * size.x * 0.13
			r._add(body, r._box(), r._paint(Color(0.45, 0.46, 0.5)), Vector3(x, 0.0, 0), Vector3.ZERO, Vector3(0.09, 0.05, 2.0 * sqrt(maxf(0.1, half * half - x * x)) * 0.96))
		r._add(body, r._tube(0.5, 0.5, 1.0, 16), r._paint(r._neon, 1.3), Vector3(0, -0.1, 0), Vector3.ZERO, Vector3(size.x * 1.04, 0.07, size.y * 1.04))
		r._add(body, r._tube(0.5, 0.5, 1.0, 14), r._round_glass, Vector3(0, -8.4, 0), Vector3.ZERO, Vector3(size.x * 0.94, 16.0, size.y * 0.94))
		return
	r._add(body, r._tube(0.5, 0.42, 1.0, 9), r._paint(r._rock), Vector3(0, -6.0, 0), Vector3.ZERO, Vector3(size.x, 12.0, size.y))
	r._add(body, r._tube(0.42, 0.42, 1.0, 12), r._paint(Color(0.16, 0.3, 0.34)), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(size.x, 0.03, size.y))
	r._add(body, r._tube(0.47, 0.47, 1.0, 12), r._pool_water(), Vector3(0, 0.26, 0), Vector3.ZERO, Vector3(size.x, 0.02, size.y)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 9:
		var turn := TAU * i / 9.0
		r._add(body, r._ball(), r._paint(r._rock * 1.15), Vector3(sin(turn), 0.0, cos(turn)) * half * 0.96 + Vector3.UP * 0.1, Vector3(0, i * 50.0, 0), Vector3(1.1, 0.56 + 0.1 * (i % 3), 0.55))


func make_winds(node: Node3D, piece: Dictionary, leg: int) -> void:
	for wind: Dictionary in piece.winds:
		var free: bool = wind.has("free")
		var deep: float = wind.tall + (8.0 if free else 0.0)
		var tube := CylinderMesh.new()
		tube.top_radius = wind.wide * 1.1
		tube.bottom_radius = wind.wide * 0.9
		tube.height = deep
		tube.radial_segments = 14
		tube.rings = 14
		tube.cap_top = false
		tube.cap_bottom = false
		var skin := ShaderMaterial.new()
		skin.shader = preload("res://shaders/updraft.gdshader")
		skin.set_shader_parameter("tall", deep)
		skin.set_shader_parameter("color", r._neon.lerp(Color.WHITE, 0.45) if piece.neon else Color(0.85, 0.92, 1.0))
		var column := r._add(node, tube, skin, wind.at + Vector3.DOWN * deep / 2.0)
		column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bits := SpellLooks._spray(SpellLooks._petal(), [Color(1.0, 0.8, 0.86), Color(0.95, 0.95, 1.0)] if not piece.neon else [r._neon, Color(0.95, 0.95, 1.0)], 12, 1.7, 0.13, 4.5, 6.0, Vector3(0, 1.0, 0))
		bits.direction = Vector3.UP
		bits.spread = 5.0
		bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		bits.emission_sphere_radius = wind.wide * 0.8
		bits.position.y = -deep / 2.0 + (8.0 if free else 0.5)
		column.add_child(bits)
		_winds.append({"wind": wind, "piece": piece, "node": column, "bits": bits, "leg": leg})
		if not free:
			continue
		var foot: Vector3 = wind.at + Vector3.DOWN * (wind.tall + UNDER)
		_pool(node, foot, piece.neon)


## What the wind comes out of: a hot spring on a rock, or a tank on a roof. When the wind drops you fall into it and not
## through it, and you stand in the water until it blows again.
func _pool(node: Node3D, foot: Vector3, city: bool) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = foot
	body.set_meta("pool", foot.y)
	node.add_child(body)
	var solid := func(shape: Shape3D, at: Vector3, turn := 0.0) -> void:
		var it := CollisionShape3D.new()
		it.shape = shape
		it.position = at
		it.rotation.y = turn
		body.add_child(it)
	var bed := -WADE
	solid.call(r._tube_shape(BASIN, 0.6), Vector3(0, bed - 0.3, 0))
	var stone := r._paint(Color(0.2, 0.2, 0.25)) if city else r._paint(r._rock)
	for i in 12:  # the rim
		var turn := TAU * i / 12.0
		var rim := BoxShape3D.new()
		rim.size = Vector3(1.2, WADE + 0.12, 0.45)
		solid.call(rim, Vector3(sin(turn), 0, cos(turn)) * BASIN + Vector3.UP * (0.12 + bed) / 2.0, turn)
		if city:
			r._add(body, r._box(), stone, Vector3(sin(turn), 0, cos(turn)) * BASIN + Vector3.UP * (0.12 + bed) / 2.0, Vector3(0, rad_to_deg(turn), 0), rim.size)
			r._add(body, r._box(), r._paint(r._neon, 1.3), Vector3(sin(turn), 0, cos(turn)) * (BASIN + 0.23) + Vector3.UP * 0.02, Vector3(0, rad_to_deg(turn), 0), Vector3(1.24, 0.08, 0.05))
		else:
			r._add(body, r._ball(), stone, Vector3(sin(turn), 0, cos(turn)) * BASIN + Vector3.DOWN * 0.12, Vector3(0, i * 50.0, 0), Vector3(1.25, 0.6 + 0.1 * (i % 3), 0.75))
	r._add(body, r._tube(0.5, 0.5, 1.0, 14), r._paint(Color(0.16, 0.3, 0.34)), Vector3(0, bed - 0.05, 0), Vector3.ZERO, Vector3(BASIN * 2.0, 0.1, BASIN * 2.0))
	var water := r._add(body, r._tube(0.5, 0.5, 1.0, 14), r._pool_water(), Vector3.ZERO, Vector3.ZERO, Vector3(BASIN * 1.98, 0.02, BASIN * 1.98))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r._add(body, r._ball(), r._paint(Color(0.8, 0.95, 0.95), 0.5), Vector3(0, 0, 0), Vector3.ZERO, Vector3(0.9, 0.12, 0.9))  # where it bubbles
	if city:
		var roof := BoxShape3D.new()
		roof.size = Vector3(6.0, 0.6, 6.0)
		solid.call(roof, Vector3(0, bed - 0.6, 0))
		r._add(body, r._box(), r._streets[r._now.floor], Vector3(0, bed - 0.45, 0), Vector3.ZERO, Vector3(6.0, 0.3, 6.0))
		r._add(body, r._box(), r._glass, Vector3(0, bed - 8.6, 0), Vector3.ZERO, Vector3(5.8, 16.0, 5.8))
	else:
		r._add(body, r._tube(BASIN + 0.1, BASIN * 1.7, 14.0, 9), stone, Vector3(0, bed - 7.1, 0))


## Crows over the mountain; over the city it is somebody's parcel.
func make_flyers(node: Node3D, piece: Dictionary, trap: Dictionary, leg: int) -> void:
	for it: Dictionary in trap.flyers:
		var root := Node3D.new()
		node.add_child(root)
		var wings: Array[Node3D] = []
		if piece.neon:
			var body := r._paint(Color(0.16, 0.17, 0.22))
			r._add(root, r._box(), body, Vector3.ZERO, Vector3.ZERO, Vector3(0.75, 0.24, 0.6))
			r._add(root, r._box(), r._paint(Color(0.62, 0.44, 0.24)), Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(0.72, 0.6, 0.62))
			r._add(root, r._box(), r._paint(Color(0.9, 0.85, 0.7)), Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(0.14, 0.62, 0.64))
			r._add(root, r._ball(), r._paint(Color(1.0, 0.15, 0.1), 2.4), Vector3(0, 0.02, -0.34), Vector3.ZERO, Vector3.ONE * 0.2)
			for corner in 4:
				var out := Vector3(-0.72 if corner % 2 else 0.72, 0.12, -0.55 if corner < 2 else 0.55)
				r._add(root, r._tube(0.05, 0.05, 1.0, 5), body, out * 0.5 + Vector3.UP * 0.04, Vector3(90, rad_to_deg(atan2(out.x, out.z)), 0), Vector3(1, out.length(), 1))
				r._add(root, r._tube(0.5, 0.5, 1.0, 12), r._paint(r._neon, 1.4), out, Vector3.ZERO, Vector3(0.24, 0.1, 0.24))
				var blade := Node3D.new()
				blade.position = out + Vector3.UP * 0.1
				root.add_child(blade)
				r._add(blade, r._box(), r._paint(Color(0.75, 0.78, 0.85)), Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.02, 0.1))
				wings.append(blade)
		else:
			var black := r._paint(Color(0.05, 0.05, 0.08))
			r._add(root, r._ball(), black, Vector3.ZERO, Vector3.ZERO, Vector3(0.46, 0.44, 1.05))
			r._add(root, r._ball(), black, Vector3(0, 0.16, -0.55), Vector3.ZERO, Vector3.ONE * 0.4)
			r._add(root, r._tube(0.0, 0.1, 0.42, 5), r._paint(Color(0.9, 0.6, 0.15), 0.3), Vector3(0, 0.12, -0.86), Vector3(-90, 0, 0))
			r._add(root, r._box(), black, Vector3(0, 0, 0.68), Vector3(8, 0, 0), Vector3(0.36, 0.05, 0.6))
			for side: float in [-1.0, 1.0]:
				r._add(root, r._ball(), r._paint(Color(1.0, 0.25, 0.1), 1.6), Vector3(0.14 * side, 0.22, -0.68), Vector3.ZERO, Vector3.ONE * 0.11)
				var wing := Node3D.new()
				wing.position = Vector3(0.14 * side, 0.1, -0.08)
				root.add_child(wing)
				r._add(wing, r._box(), black, Vector3(0.48 * side, 0, 0), Vector3(0, -8 * side, 0), Vector3(0.95, 0.05, 0.62))
				r._add(wing, r._box(), black, Vector3(1.12 * side, 0, 0.14), Vector3(0, -24 * side, 0), Vector3(0.6, 0.04, 0.4))
				wing.set_meta("side", side)
				wings.append(wing)
		r._traps[leg].append({"trap": trap, "piece": piece, "node": root, "flyer": it, "wings": wings})


## It folds your umbrella and takes you along a bit.
func hit_by_flyer(one: Dictionary, chest: Vector3, clock: float) -> Vector3:
	var gap := chest - MonkeyRoute.at(one.piece, MonkeyRoute.flyer(one.flyer, clock))
	if absf(gap.y) > 1.15 or Vector2(gap.x, gap.z).length() > 0.95:
		return Vector3.ZERO
	return Basis(Vector3.UP, one.piece.yaw) * MonkeyRoute.flies(one.flyer, clock) * 5.0


func fly(one: Dictionary, clock: float) -> void:
	var node: Node3D = one.node
	var way := MonkeyRoute.flies(one.flyer, clock)
	node.position = MonkeyRoute.flyer(one.flyer, clock)
	node.rotation.y = lerp_angle(node.rotation.y, atan2(-way.x, -way.z), 0.12)
	for wing: Node3D in one.wings:
		if one.piece.neon:
			wing.rotation.y = clock * 31.0
		else:
			wing.rotation.z = (0.15 + 0.75 * sin(clock * 11.0 + one.flyer.phase * 9.0)) * wing.get_meta("side")


func _in(one: Dictionary, where: Vector3, clock: float) -> bool:
	var wind: Dictionary = one.wind
	var gap := where - MonkeyRoute.at(one.piece, MonkeyRoute.wind_at(wind, clock))
	return gap.y < 0.0 and gap.y > -wind.tall - (UNDER + WADE + 0.1 if wind.has("free") else 0.0) and Vector2(gap.x, gap.z).length() < wind.wide + 0.2


func lifts(where: Vector3, clock: float) -> bool:
	for one in _winds:
		if one.leg >= r._from and one.leg <= r._to and MonkeyRoute.blows(one.wind, clock) > 0.0 and _in(one, where, clock):
			return true
	return false


## Near enough to a hot wind for an umbrella to hold you.
func in_the_draught(where: Vector3) -> bool:
	for one in _winds:
		if one.leg >= r._from and one.leg <= r._to:
			var gap: Vector3 = where - MonkeyRoute.at(one.piece, one.wind.at)
			if Vector2(gap.x, gap.z).length() < 13.0 and gap.y < 4.0 and gap.y > -11.0:
				return true
	return false


func _hold_umbrellas() -> void:
	for p: Player in r._game.players.values():
		var up := not p is Pest and not p.down and p.is_inside_tree() and in_the_draught(p.global_position) and p.is_airborne() and not (p == r._game.local_player() and r._game.climb.shut > 0.0)
		if up and not is_instance_valid(_umbrellas.get(p.peer_id)):
			var root := Node3D.new()
			var color: Color = [Color(0.85, 0.1, 0.07), Color(0.1, 0.45, 0.8), Color(0.95, 0.6, 0.1), Color(0.35, 0.7, 0.3)][absi(p.peer_id) % 4]
			r._add(root, r._tube(0.02, 1.0, 0.5, 12), r._paint(color, 0.2), Vector3(0, 0.2, 0))
			r._add(root, r._tube(0.4, 0.62, 0.115, 12), r._paint(Color(0.96, 0.88, 0.68), 0.2), Vector3(0, 0.215, 0))
			r._add(root, r._tube(0.03, 0.03, 1.7, 6), r._paint(Color(0.72, 0.55, 0.28)), Vector3(0, -0.45, 0))
			root.position = Vector3(0.42, 2.45, -0.1)
			root.scale = Vector3.ONE * 0.01
			p.add_child(root)
			_umbrellas[p.peer_id] = root
		var one: Node3D = _umbrellas.get(p.peer_id) if is_instance_valid(_umbrellas.get(p.peer_id)) else null
		if one:
			var now := Time.get_ticks_msec() / 1000.0
			one.scale = one.scale.lerp(Vector3.ONE * (1.0 if up else 0.01), 0.2)
			one.visible = one.scale.x > 0.05
			one.rotation = Vector3(0.12 * sin(now * 2.3), 0, 0.14 * sin(now * 1.7))


# --- Pachinko ---

func look_pin(body: Node3D, city: bool, size: Vector2) -> void:
	if city:
		var glow: Color = MonkeyRoad.NEONS[(r._now.tint + r._rng.randi() % 2) % 5]
		r._add(body, r._box(), r._paint(Color(0.8, 0.82, 0.88)), Vector3(0, -0.08, 0), Vector3.ZERO, Vector3(size.x, 0.16, size.y))
		r._add(body, r._box(), r._paint(glow, 1.5), Vector3(0, -0.23, 0), Vector3.ZERO, Vector3(size.x * 1.03, 0.16, size.y * 1.02))
		r._add(body, r._box(), r._paint(Color(0.12, 0.12, 0.16)), Vector3(0, -0.4, 0), Vector3.ZERO, Vector3(size.x * 0.8, 0.2, size.y * 0.96))
		return
	r._add(body, r._box(), r._raft_floor, Vector3(0, -0.06, 0), Vector3.ZERO, Vector3(size.x, 0.12, size.y))
	r._add(body, r._tube(0.5, 0.5, 1.0, 10), r._wood, Vector3(0, -0.2, 0), Vector3(90, 0, 0), Vector3(size.x * 0.96, size.y * 0.98, 0.5))
	r._add(body, r._tube(0.5, 0.5, 1.0, 10), r._paint(MonkeyRoad.RED), Vector3(0, -0.2, size.y * 0.47), Vector3(90, 0, 0), Vector3(size.x, 0.14, 0.56))


func look_tray(body: Node3D, city: bool, size: Vector2) -> void:
	r._add(body, r._box(), r._paint(Color(0.13, 0.13, 0.17)) if city else r._raft_floor, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3(size.x, 0.3, size.y))
	r._add(body, r._box(), r._paint(r._neon, 1.4) if city else r._paint(MonkeyRoad.RED), Vector3(0, -0.2, 0), Vector3.ZERO, Vector3(size.x * 1.015, 0.16, size.y * 1.03))
	r._add(body, r._box(), r._paint(Color(0.1, 0.1, 0.13)) if city else r._dark_wood, Vector3(0, -4.0, 0), Vector3.ZERO, Vector3(size.x * 0.9, 7.6, size.y * 0.8))
	for side: float in [-1.0, 1.0]:  # what others won
		for i in 9:
			var skin: Material = _chrome() if city else r._paint([Color(0.85, 0.12, 0.2), Color(0.2, 0.35, 0.8), Color(0.95, 0.6, 0.15)][i % 3], 0.2)
			r._add(body, r._ball(), skin, Vector3((size.x * 0.47 - 0.34 * (i % 3)) * side, 0.15 + (0.25 if i == 4 else 0.0), size.y * 0.42 - 0.34 * (i / 3)), Vector3.ZERO, Vector3.ONE * 0.36)


func make_machine(node: Node3D, piece: Dictionary, leg: int) -> void:
	var face := MonkeyRoute.FACE
	var tall: float = piece.tall + 8.0
	var wide := 13.6
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/pachinko.gdshader")
	skin.set_shader_parameter("size", Vector2(wide, tall))
	skin.set_shader_parameter("old", 0.0 if piece.neon else 1.0)
	skin.set_shader_parameter("one", r._neon)
	skin.set_shader_parameter("two", MonkeyRoad.NEONS[(piece.tint + 1) % 5])
	var middle := Vector3(0, piece.tall - 0.35 - tall / 2.0, face - 0.3)
	r._add(node, r._box(), skin, middle, Vector3.ZERO, Vector3(wide, tall, 0.6))
	var board := BoxShape3D.new()
	board.size = Vector3(wide, tall, 0.6)
	r._collider(node, board, middle)
	var brass := r._paint(Color(0.95, 0.75, 0.3), 0.3)
	var steel := r._paint(Color(0.1, 0.1, 0.13)) if piece.neon else r._dark_wood
	for side: float in [-1.0, 1.0]:
		r._add(node, r._box(), steel, middle + Vector3(side * (wide / 2.0 + 0.3), 0.6, 0.1), Vector3.ZERO, Vector3(0.7, tall + 1.6, 1.2))
		if piece.neon:
			r._add(node, r._box(), r._paint(r._neon, 1.5), middle + Vector3(side * (wide / 2.0 + 0.3), 0.6, 0.75), Vector3.ZERO, Vector3(0.12, tall + 1.4, 0.06))
			r._sign(node, Vector3(side * (wide / 2.0 + 1.5), piece.tall + 0.6, face + 0.2), 0.0, MonkeyRoad.WORDS[r._rng.randi() % 6], r._neon, 1.1)
		else:
			r._add(node, r._ball(), r._paint(Color(1.0, 0.5, 0.2), 1.0), middle + Vector3(side * (wide / 2.0 + 0.3), tall / 2.0 + 1.9, 0.1), Vector3.ZERO, Vector3(1.0, 1.2, 1.0))
	r._glow_light(node, Vector3(0, 3.0, face + 5.0), r._neon if piece.neon else Color(1.0, 0.65, 0.35), 2.4, 9.0)
	for i in int(tall) * 4:  # nails, wherever nobody has to climb
		var spot := Vector3(r._rng.randf_range(-6.0, 6.0), r._rng.randf_range(-3.0, piece.tall - 0.8), face + 0.2)
		if piece.plats.all(func(p: Dictionary) -> bool: return p.look != "pin" or absf(p.at.x - spot.x) > p.size.x / 2.0 + 0.3 or absf(p.at.y - spot.y) > 0.5):
			r._add(node, r._tube(0.05, 0.05, 0.5, 5), brass, spot, Vector3(90, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pools := []
	for chute: Dictionary in piece.traps[0].balls:
		var pool := []
		for i in ceili((chute.path.size() - 1) * chute.step / chute.every) + 1:
			var ball := Node3D.new()
			node.add_child(ball)
			if piece.neon:
				r._add(ball, r._ball(), _chrome(), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.9)
			else:  # wound out of silk
				var silk: Color = [Color(0.85, 0.12, 0.2), Color(0.2, 0.35, 0.8), Color(0.95, 0.6, 0.15)][i % 3]
				r._add(ball, r._ball(), r._paint(silk, 0.25), Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.88)
				for k in 3:
					r._add(ball, r._tube(0.5, 0.5, 1.0, 16), r._paint(Color(0.98, 0.93, 0.8), 0.25), Vector3.ZERO, Vector3(k * 60.0, 0, 90), Vector3(0.93, 0.07, 0.93))
			pool.append(ball)
		pools.append({"chute": chute, "balls": pool, "bounce": -1})
		for i in range(1, chute.path.size() - 1):
			var at: Vector3 = chute.path[i]
			r._add(node, r._tube(0.08, 0.08, 1.7, 6), brass, Vector3(at.x, at.y - 0.52, face + 0.85), Vector3(90, 0, 0))
	r._traps[leg].append({"trap": piece.traps[0], "piece": piece, "node": node, "pools": pools})


func _chrome() -> StandardMaterial3D:
	if not r._mats.has("chrome"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.96, 1.0)
		m.metallic = 0.2
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = Color(0.6, 0.63, 0.72)
		r._mats["chrome"] = m
	return r._mats["chrome"]


func roll_balls(one: Dictionary, clock: float) -> void:
	var camera := r.get_viewport().get_camera_3d()
	for pool: Dictionary in one.pools:
		var now := MonkeyRoute.balls(pool.chute, clock)
		for i in pool.balls.size():
			var ball: Node3D = pool.balls[i]
			ball.visible = i < now.size()
			if ball.visible:
				ball.position = now[i]
				ball.rotation = Vector3(now[i].y * 0.8, 0, -now[i].x * 1.6)
		var bounce := int(clock / pool.chute.step + pool.chute.phase * pool.chute.every / pool.chute.step)
		if bounce != pool.bounce and not now.is_empty():
			pool.bounce = bounce
			if camera and pool.balls[0].global_position.distance_to(camera.global_position) < 10.0:
				r._game.sounds.play_at("pachin", pool.balls[0].global_position, -9.0)


func hit_by_ball(trap: Dictionary, spot: Vector3, clock: float) -> Vector3:
	for chute: Dictionary in trap.balls:
		for ball in MonkeyRoute.balls(chute, clock):
			var gap := spot - ball
			if absf(gap.x) < 0.7 and absf(gap.z) < 1.0 and gap.y < 1.1 and gap.y > -0.9:
				return Vector3((1.0 if gap.x > 0.0 else -1.0) * 4.6, 3.0, 0.0)
	return Vector3.ZERO


## You may come up through these.
func let_through(one: Dictionary) -> void:
	var me := r._game.local_player()
	if me:
		one.solid.disabled = me.global_position.y < one.body.global_position.y - (0.02 if me.velocity.y > 0.5 else 0.15)


# --- Carp ---

func look_koi(body: Node3D, city: bool, size: Vector2, plat: Dictionary) -> void:
	var fish := Node3D.new()
	fish.name = "Fish"
	body.add_child(fish)
	var skin := _koi_skin(city, plat.lift)
	var parts: Array[MeshInstance3D] = [
		r._add(fish, r._ball(), skin, Vector3(0, -0.52, 0), Vector3.ZERO, Vector3(size.x * 0.92, 1.06, size.y * 1.12)),
		r._add(fish, r._ball(), skin, Vector3(0, -0.6, size.y * 0.52), Vector3.ZERO, Vector3(0.6, 0.62, 1.2)),
		r._add(fish, r._tube(0.05, 0.75, 1.0, 5), skin, Vector3(0, -0.55, size.y * 0.52 + 0.95), Vector3(-90, 0, 0), Vector3(0.22, 1.0, 1.0))]
	for side: float in [-1.0, 1.0]:
		parts.append(r._add(fish, r._tube(0.08, 0.5, 0.95, 5), skin, Vector3(size.x * 0.55 * side, -0.78, -size.y * 0.16), Vector3(-30, 0, 62 * side), Vector3(1, 1, 0.16)))
		r._add(fish, r._ball(), r._paint(Color(0.98, 0.98, 0.95), 0.25), Vector3(size.x * 0.33 * side, -0.3, -size.y * 0.44), Vector3.ZERO, Vector3.ONE * 0.34)
		r._add(fish, r._ball(), r._paint(Color(0.02, 0.02, 0.03)), Vector3(size.x * 0.37 * side, -0.28, -size.y * 0.44 - 0.08), Vector3.ZERO, Vector3.ONE * 0.24)
		r._add(fish, r._tube(0.015, 0.035, 0.5, 4), r._paint(Color(0.9, 0.6, 0.35)), Vector3(size.x * 0.2 * side, -0.66, -size.y * 0.58), Vector3(60, 0, 40 * side))
	for part in parts:
		part.set_instance_shader_parameter("luck", plat.skin)


## The ones that take you up are golden.
func _koi_skin(city: bool, golden: bool) -> ShaderMaterial:
	var key := "koi %s %s" % [city, golden]
	if not r._mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/koi.gdshader")
		m.set_shader_parameter("holo", 1.0 if city else 0.0)
		m.set_shader_parameter("patch_color", Color(1.0, 0.7, 0.1) if golden else Color(1.0, 0.25, 0.45) if city else Color(0.95, 0.3, 0.05))
		r._mats[key] = m
	return r._mats[key]


func make_fall(node: Node3D, piece: Dictionary) -> void:
	var points := []
	for i in range(piece.plats.size() - 1, -1, -1):
		var plat: Dictionary = piece.plats[i]
		var low := _rests(plat)
		if plat.get("lift", false):  # it waits in a pool, and behind that the water comes straight down
			var back: float = plat.at.z - plat.size.y / 2.0
			points.append([Vector3(plat.at.x * 0.5, plat.at.y - 1.25, back - 0.75), 3.3, 1.0])
			points.append([Vector3(plat.at.x * 0.5, low - 1.0, back - 0.45), 3.3, 1.0])
			points.append([Vector3(plat.at.x * 0.5, low - 1.05, plat.at.z + 1.2), 3.3, 1.0])
			continue
		points.append([Vector3(plat.at.x * 0.5, plat.at.y - (1.25 if plat.look == "koi" else 0.9), plat.at.z), 3.3, 1.0])
	var foot: Vector3 = points[-1][0] + Vector3(0, -0.5, 1.6)
	points.append([foot, 3.3, 1.0])
	r._ribbon(node, points, 3.4)
	r._waterfall(node, foot + Vector3(0, 0, -0.8), foot + Vector3(0, 0, 0.1), 3.2, 13.0)
	for i in piece.plats.size():
		var plat: Dictionary = piece.plats[i]
		if plat.look != "koi":
			continue
		var bed := Vector3(plat.at.x * 0.5, _rests(plat) - (1.75 if plat.lift else 1.9), plat.at.z)
		var deep := 5.4
		var before: Dictionary = piece.plats[i - 1] if i else plat
		if before.get("lift", false):  # not over the head of the golden one
			deep = clampf(2.0 * (before.at.z - before.size.y / 2.0 - 0.6 - plat.at.z), 1.6, 5.4)
		if piece.neon:  # down the front of a building that somebody turned into a screen
			r._add(node, r._box(), r._glass, bed + Vector3.DOWN * 8.0, Vector3.ZERO, Vector3(7.2, 16.0, minf(deep, 3.6)))
			for side: float in [-1.0, 1.0]:
				r._add(node, r._box(), r._paint(r._neon, 1.4), bed + Vector3(3.62 * side, 0.15, 0), Vector3.ZERO, Vector3(0.08, 0.3, minf(deep, 3.6)))
		else:
			r._add(node, r._tube(0.5, 0.4, 1.0, 8), r._paint(r._rock), bed + Vector3.DOWN * 7.0, Vector3(0, i * 40.0 if deep == 5.4 else 0.0, 0), Vector3(8.0, 14.0, deep))
			for side: float in [-1.0, 1.0]:
				r._add(node, r._ball(), r._paint(r._rock * (0.9 + 0.1 * (i % 3))), bed + Vector3((3.6 + 0.3 * (i % 2)) * side, 0.7, 0.5), Vector3(0, i * 70.0, 0), Vector3(1.6, 1.7, 2.2))
	var last: Dictionary = piece.plats[-1]  # the dragon gate: whoever gets through it is no fish any more
	r._torii(node, last.at + Vector3(0, 0, -0.6), 1.15)


## Where the top of a carp is when it is down.
func _rests(plat: Dictionary) -> float:
	return plat.at.y - (plat.high if plat.get("lift", false) else 0.0)


func swim(one: Dictionary, clock: float) -> void:
	var up := MonkeyRoute.leap(one.plat, clock)
	var soon := MonkeyRoute.leap(one.plat, clock + 0.12)
	var fish: Node3D = one.body.get_node("Fish")
	fish.rotation.x = lerpf(fish.rotation.x, clampf((soon - up) * 2.4, -0.6, 0.7), 0.2)
	fish.rotation.z = 0.05 * sin(clock * 6.0 + one.plat.skin * 9.0)
	if one.plat.lift and up == 0.0 and MonkeyRoute.leap(one.plat, clock + 0.8) > 0.0:  # here we go
		fish.rotation.z = 0.16 * sin(clock * 34.0)
	one.solid.disabled = up < 0.12 and not one.plat.lift
	var was: float = one.sunk
	one.sunk = up
	var camera := r.get_viewport().get_camera_3d()
	if was < 0.3 and up >= 0.3 and camera and one.body.global_position.distance_to(camera.global_position) < 16.0:
		var where: Vector3 = one.body.global_position
		r._game.sounds.play_at("splash", where, -7.0)
		SpellLooks._once(r._game.effects, where, SpellLooks._circle(SpellLooks._spray(r._ball(), [Color(0.8, 0.97, 1.0), Color(0.3, 0.7, 0.9)], 18, 0.7, 0.12, 2.5, 5.0, Vector3(0, -11, 0)), 0.7, 28.0))


# --- Every frame ---

func move(clock: float) -> void:
	for one in _winds:
		if one.leg < r._from or one.leg > r._to:
			continue
		var node: MeshInstance3D = one.node
		var on := MonkeyRoute.blows(one.wind, clock)
		var was: float = node.get_meta("on", 1.0)
		was = move_toward(was, 1.0 if on == 1.0 else 0.4 if on == 0.5 else 0.0, 0.05)
		node.set_meta("on", was)
		node.set_instance_shader_parameter("blows", was)
		one.bits.emitting = on > 0.0
		node.position.x = MonkeyRoute.wind_at(one.wind, clock).x
	if not _winds.is_empty():
		_hold_umbrellas()
	for i in trains.size():
		var one := trains[i]
		var fast := absf(MonkeyRoute.ride_speed(one.ride, clock))
		if fast > 0.5 and one.get("still", false):  # off it goes
			var me := r._game.local_player()
			var tail := MonkeyRoute.at(one.piece, Vector3(0, 0, -5)) + offset(i)
			if me and me.global_position.distance_to(tail) < 45.0:
				r._game.sounds.play_at("horn" if one.piece.neon else "taiko", tail, 2.0)
		one.still = fast <= 0.5
