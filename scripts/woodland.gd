class_name Woodland
extends Node3D
## What moves in the forest: mushrooms that bounce you, eyes in the dark, an owl you hear, and a
## will-o'-the-wisp. Follow the wisp from hiding place to hiding place and it bursts into coins.

const HOPS := 5
const WISP_COINS := 12
const WISP_AWAY := 200.0  # seconds before it is back at the gate
const BOUNCE := 11.5
const HIDEOUTS: Array[Vector3] = [Vector3(-11, 0, -29.6), Vector3(-17.0, 0, -36.2), Vector3(-25.5, 0, -47.6), Vector3(-20.5, 0, -53.6), Vector3(-11.0, 0, -57.2), Vector3(-1.6, 0, -51.6), Vector3(-13.5, 0, -41.7), Vector3(-3.2, 0, -37.2), Vector3(-6.5, 0, -48.8)]

static var spot := 0
static var hops := HOPS
static var back_at := 0

var game: Game

var _wisp := Node3D.new()
var _core: MeshInstance3D
var _asked := 0
var _air: AStarGrid2D  # where the wisp fits between the trees
var _route := PackedVector3Array()  # still to fly
var _eyes: Array[Node3D] = []
var _next_hoot := 9.0
var _next_bounce := 0


func _ready() -> void:
	add_child(_wisp)
	_core = MeshInstance3D.new()
	_core.mesh = SphereMesh.new()
	_core.mesh.radial_segments = 10
	_core.mesh.rings = 6
	_core.material_override = Effects.glow(Color(0.75, 1.0, 0.95))
	_core.scale = Vector3.ONE * 0.3
	_wisp.add_child(_core)
	var halo := MeshInstance3D.new()
	halo.mesh = _core.mesh
	halo.material_override = Effects.glow(Color(0.3, 0.9, 1.0), 0.25)
	halo.scale = Vector3.ONE * 0.75
	_wisp.add_child(halo)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.95, 1.0)
	light.light_energy = 2.4
	light.omni_range = 7.0
	_wisp.add_child(light)
	var sparks := Effects.trail(Color(0.5, 1.0, 0.95))
	_wisp.add_child(sparks)
	_wisp.position = HIDEOUTS[spot] + Vector3.UP * 1.3
	for where: Vector3 in (game.arena as Lair).eye_spots:
		_eyes.append(_make_eyes(where))


func _process(delta: float) -> void:
	var me := game.local_player()
	var now := Time.get_ticks_msec()
	_wisp.visible = now > back_at
	var goal := HIDEOUTS[spot] + Vector3(sin(now / 900.0) * 0.4, 1.3 + sin(now / 520.0) * 0.25, cos(now / 1100.0) * 0.4)
	_fly(goal, delta)
	if me == null:
		return
	var at := me.global_position
	var in_woods := at.z < LairForest.WOODS.end.y
	if _wisp.visible and _route.is_empty() and now - _asked > 500 and _flat(at, HIDEOUTS[spot]) < 2.8 and _flat(_wisp.position, HIDEOUTS[spot]) < 1.5:
		_asked = now
		game.ask_garden("lead", spot)
	for i in _eyes.size():
		var away := at.distance_to(_eyes[i].position)
		# They shut as you come close, and are somewhere else when you look again.
		var open := in_woods and away > 6.0 and away < 21.0 and fmod(now / 1000.0 + i * 1.7, 5.3) > 0.16 and fmod(now / 1000.0 + i * 7.3, 31.0) < 19.0
		_eyes[i].scale.y = move_toward(_eyes[i].scale.y, 1.0 if open else 0.02, delta * 9.0)
		_eyes[i].visible = _eyes[i].scale.y > 0.05
		if _eyes[i].visible and away > 1.0:
			_eyes[i].look_at(me.camera.global_position, Vector3.UP, true)
			_eyes[i].scale.y = maxf(0.05, _eyes[i].scale.y)
	if in_woods:
		_next_hoot -= delta
		if _next_hoot < 0.0:
			hoot()


func _physics_process(_delta: float) -> void:
	var me := game.local_player()
	if me == null or not me.is_on_floor() or Time.get_ticks_msec() < _next_bounce:
		return
	for cap in LairForest.BOUNCERS:
		if absf(me.global_position.y - cap[1]) < 0.2 and _flat(me.global_position, cap[0]) < cap[2] + 0.2:
			_next_bounce = Time.get_ticks_msec() + 150
			me.velocity.y = BOUNCE
			game.bounced(cap[0] + Vector3.UP * cap[1])


func hoot() -> void:
	_next_hoot = randf_range(16.0, 38.0)
	game.sounds.play_at("hoot", LairForest.HOLLOW + Vector3.UP * 6.0, 3.0)


func allows(which: int) -> bool:
	return which == spot and Time.get_ticks_msec() > back_at


## Somebody reached the wisp. The luck is the same on every machine.
func lead(luck: RandomNumberGenerator) -> void:
	var here := HIDEOUTS[spot]
	hops -= 1
	if hops <= 0:
		Effects.burst(game.effects, _wisp.position, Color(0.5, 1.0, 0.95), 2.2)
		Effects.shockwave(game.effects, here, Color(0.4, 0.95, 1.0), 3.0)
		game.sounds.play_at("potion", here)
		game.keeper.spill(here + Vector3.UP * 1.3, WISP_COINS)
		back_at = Time.get_ticks_msec() + int(WISP_AWAY * 1000.0)
		hops = HOPS
		spot = 0
		_wisp.position = HIDEOUTS[0] + Vector3.UP * 1.3
		_route.clear()
		return
	var choices := range(1, HIDEOUTS.size()).filter(func(i: int) -> bool: return i != spot and HIDEOUTS[i].distance_to(here) < 21.0)
	spot = choices[luck.randi_range(0, choices.size() - 1)]
	_route = route(_wisp.position, HIDEOUTS[spot])
	game.sounds.play_at("chime", _wisp.position)


## Along its route first, then it hovers round its hiding place.
func _fly(goal: Vector3, delta: float) -> void:
	if _route.is_empty():
		_wisp.position = _wisp.position.move_toward(goal, delta * clampf(_wisp.position.distance_to(goal) * 2.0, 0.6, 3.0))
		return
	var left := _wisp.position.distance_to(_route[0])
	for i in _route.size() - 1:
		left += _route[i].distance_to(_route[i + 1])
	var step := delta * clampf(left * 2.0, 1.5, 8.0)
	while step > 0.0 and not _route.is_empty():
		var away := _wisp.position.distance_to(_route[0])
		_wisp.position = _wisp.position.move_toward(_route[0], step)
		step -= away
		if step >= 0.0:
			_route.remove_at(0)


## A way between the trees, with the corners rounded off.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	if _air == null:
		_map_air()
	var way := PackedVector3Array()
	for point in _air.get_point_path(_free_cell(from), _free_cell(to)):
		way.append(Vector3(point.x, 1.3, point.y))
	for turn in 2:
		var smooth := way.duplicate()
		for i in range(1, way.size() - 1):
			smooth[i] = (way[i - 1] + way[i] * 2.0 + way[i + 1]) / 4.0
		way = smooth
	return way


## Feels out the whole forest once, with a ball a bit bigger than the wisp.
func _map_air() -> void:
	const CELL := 0.6
	_air = AStarGrid2D.new()
	_air.region = Rect2i(Vector2i.ZERO, Vector2i((LairForest.WOODS.size + Vector2(0, 2)) / CELL))
	_air.offset = LairForest.WOODS.position
	_air.cell_size = Vector2.ONE * CELL
	_air.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_air.update()
	var ball := SphereShape3D.new()
	ball.radius = 0.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = 1
	var space := get_world_3d().direct_space_state
	for x in _air.region.size.x:
		for y in _air.region.size.y:
			var at := _air.get_point_position(Vector2i(x, y))
			query.transform.origin = Vector3(at.x, 1.35, at.y)
			_air.set_point_solid(Vector2i(x, y), not space.intersect_shape(query, 1).is_empty())


func _free_cell(where: Vector3) -> Vector2i:
	var near := Vector2i(((Vector2(where.x, where.z) - _air.offset) / _air.cell_size).round())
	var best := near.clamp(Vector2i.ZERO, _air.region.size - Vector2i.ONE)
	var nearest := INF
	for x in range(-5, 6):
		for y in range(-5, 6):
			var cell := near + Vector2i(x, y)
			if _air.is_in_boundsv(cell) and not _air.is_point_solid(cell) and Vector2(x, y).length() < nearest:
				nearest = Vector2(x, y).length()
				best = cell
	return best


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _make_eyes(where: Vector3) -> Node3D:
	var pair := Node3D.new()
	pair.position = where
	add_child(pair)
	var shine := Effects.glow([Color(1.0, 0.85, 0.3), Color(0.6, 1.0, 0.45), Color(1.0, 0.45, 0.3)][_eyes.size() % 3])
	var dark := Effects.glow(Color(0.02, 0.02, 0.03))
	var size := 0.13 + 0.05 * (_eyes.size() % 3)
	for side: float in [-1.0, 1.0]:
		for part: Array in [[shine, 1.0, 0.0], [dark, 0.4, 0.42]]:
			var ball := MeshInstance3D.new()
			ball.mesh = _core.mesh
			ball.material_override = part[0]
			ball.scale = Vector3.ONE * size * part[1]
			ball.position = Vector3(side * size * 0.75, 0, size * part[2])
			pair.add_child(ball)
	pair.scale.y = 0.02
	return pair
