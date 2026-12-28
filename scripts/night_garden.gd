@tool
class_name NightGarden
extends LairGrounds
## Where the Night Shift is worked: a witch garden like the one at home, with the cauldron out in the middle and forest on
## three sides. Paths come out of the trees, and so does everything else. The rules are in night_shift.gd.

const LANES: Array[float] = [0.0, 52.0, -52.0, 100.0, -100.0]  # degrees from north, where the forest is open
const LANE_WIDE := 2.6
const FENCE := 21.3  # how far from the cauldron
const DOOR_FAR := 27.0
const WARES: Array[Vector3] = [Vector3(5.1, 1.02, 11.4), Vector3(6.3, 1.02, 11.1), Vector3(7.5, 1.02, 10.8), Vector3(8.7, 1.02, 10.5)]
const BELL_POST := Vector3(-4.6, 0, 12.2)
const POT_SIZE := 1.55

var doors: Array[Vector3] = []  # where they come from, among the trees
var brew: Array = []  # the liquid's material and the light over it
var bell: NightBell
var _leaves: Array[Array] = []  # of the gates: hinge, which way it opens, where
var cart_lamp: OmniLight3D
var _cart_glass: StandardMaterial3D
var _cracks: Array[MeshInstance3D] = []
var _bricks: ShaderMaterial
var _dawn: Tween
var _boil: Array[CPUParticles3D] = []
var _boiling := 0.0  # from 0 to 1
var _heat := 3.0  # of the light, when it does not boil


func _init() -> void:
	radius = 20.6
	walkable = AABB(Vector3(-31, -0.5, -31), Vector3(62, 5, 62))
	spawns = [Vector3(-1.5, 0, 6.5), Vector3(1.5, 0, 6.5)]
	corners = [Vector3(-3.0, 0, 6.5), Vector3(-1.0, 0, 7.2), Vector3(1.0, 0, 7.2), Vector3(3.0, 0, 6.5)]
	stands = []
	item_pairs = []
	prize = ""
	hunter = "wolf"  # the fifth wave picks another; see night_shift.gd
	hunter_doors = []
	for lane in LANES:
		doors.append(_way(lane) * DOOR_FAR)
		hunter_doors.append(_way(lane) * 17.5)


## Degrees from north to a direction.
static func _way(degrees: float) -> Vector3:
	return Vector3(sin(deg_to_rad(degrees)), 0, -cos(deg_to_rad(degrees)))


func _build(root: Node3D) -> void:
	_bricks = _blocks(Color(0.36, 0.31, 0.42), Color(0.13, 0.1, 0.17), Vector2(0.95, 0.42))
	root.add_child(_outdoors)
	_soil(_outdoors)
	_woods(_outdoors)
	_night(_outdoors)
	moons.append((_sky.get_child(0) as MeshInstance3D).material_override)
	_paths(_outdoors)
	_broken_fence(_outdoors)
	_gates(_outdoors)
	_edge(_outdoors, 1.5)
	thrower = Color(0.2, 0.3, 0.16)
	_beds(_moved(Vector3(27.8, 0, 11.2)))
	_well(_moved(Vector3(5.8, 0, -12.6) - WELL))
	_pond(_moved(Vector3(-5.6, 0, -13.2) - POND))
	_crooked_tree(_moved(Vector3(-15.2, 0, 9.4) - CROOKED))
	_graves(_outdoors)
	_the_house(_moved(Vector3(5.4, 0, 25.0)))
	_cart(_outdoors)
	_pot(_outdoors)
	bell = NightBell.new()
	bell.position = BELL_POST
	bell.rotation_degrees.y = 25.0
	_outdoors.add_child(bell)


## The things from the garden at home stand somewhere else here.
func _moved(by: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = by
	_outdoors.add_child(node)
	return node


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		_sky.global_position = camera.global_position * Vector3(1, 0, 1)
	_boiling = move_toward(_boiling, 0.0 if _boil.is_empty() else 1.0, delta * 1.5)
	brew[1].light_energy = _heat * (1.0 + _boiling * (1.1 + 0.35 * sin(Time.get_ticks_msec() / 260.0)))
	brew[1].omni_range = lerpf(9.0, 15.0, _boiling)
	for leaf in _leaves:  # they fly open for whatever comes out of the forest
		var near := get_tree().get_nodes_in_group("pests").any(func(p: Node3D) -> bool: return p.is_visible_in_tree() and p.global_position.distance_to(leaf[2]) < 3.6)
		leaf[0].rotation.y = lerp_angle(leaf[0].rotation.y, 1.9 * leaf[1] if near else 0.0, minf(1.0, delta * (9.0 if near else 2.5)))


func _soil(root: Node3D) -> void:
	_solid_box(root, Vector3(130, 0.4, 130), _blocks(Color(0.13, 0.19, 0.15), Color(0.1, 0.15, 0.13), Vector2(1.7, 1.3)), Vector3(0, -0.25, 0))
	var blades: Array[Transform3D] = []
	for i in 3600:
		var far := sqrt(_rng.randf()) * 34.0
		var where := _on_circle(_rng.randf() * TAU, far)
		if far < 3.4 or _off_lane(where) < 1.1 and far < 32.0 or where.distance_to(Vector3(-5.6, 0, -13.2)) < 2.9:
			continue
		var tall := _rng.randf_range(0.12, 0.3) if far < 18.0 else _rng.randf_range(0.3, 0.9)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
		blades.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), where + Vector3.UP * tall * 0.4))
	_scatter(root, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.17, 0.3, 0.24)), blades)


## How far a spot is from the middle of the nearest path. The house door has one too.
func _off_lane(where: Vector3) -> float:
	var best := INF
	for lane: float in LANES + [180.0]:
		var end := _way(lane) * (34.0 if lane != 180.0 else 16.0)
		best = minf(best, Geometry3D.get_closest_point_to_segment(where, Vector3.ZERO, end).distance_to(where))
	return best


func _woods(root: Node3D) -> void:
	var trunk: Array[Transform3D] = []
	var crook: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var needles: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	var spots: Array[Vector3] = []
	var eyes := _material(Color(1.0, 0.75, 0.2), 1.6)
	for i in 1500:
		var far := _rng.randf_range(23.6, 50.0)
		var where := _on_circle(_rng.randf() * TAU, far)
		if (where.z > 13.0 and where.x > -9.0 and where.x < 18.5) or _off_lane(where) < LANE_WIDE + 0.8 and far < 33.0:
			continue
		if spots.any(func(s: Vector3) -> bool: return s.distance_squared_to(where) < 3.0 * 3.0):
			continue
		spots.append(where)
		var size := _grow_tree(where, trunk, crook, leaves, needles)
		if far < 30.0:
			_collider(root, _tube_shape(0.48 * size, 5.0), where + Vector3.UP * 2.5)
			if spots.size() % 4 == 0:  # you are being watched
				var side := where.cross(Vector3.UP).normalized()
				var at := where - where.normalized() * 0.3 + side * 0.75 * size + Vector3.UP * _rng.randf_range(0.6, 2.2)
				for k: float in [-0.09, 0.09]:
					_add(root, _blob(), eyes, at + side * k, Vector3.ZERO, Vector3(0.07, 0.1, 0.07))
		if i % 2:
			for k in 6:
				var turn := Basis.from_euler(Vector3(0, TAU * k / 6.0 + i, 0)) * Basis.from_euler(Vector3(0.95, 0, 0))
				ferns.append(Transform3D(turn.scaled_local(Vector3(1.0, _rng.randf_range(0.6, 1.1), 0.25)), where * 0.96 + turn.y * 0.35))
	_draw_trees(root, trunk, crook, leaves, needles)
	_scatter(root, _cone(0.0, 0.17, 1.0, 4), _material(Color(0.11, 0.3, 0.2)), ferns)


func _paths(root: Node3D) -> void:
	var dirt: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	var caps: Array[Transform3D] = []
	for lane: float in LANES + [180.0]:
		var way := _way(lane)
		var side := way.cross(Vector3.UP)
		for k in 44 if lane != 180.0 else 19:
			var at := way * (2.6 + k * 0.7) + side * _rng.randf_range(-0.25, 0.25)
			var wide := _rng.randf_range(0.85, 1.2)
			dirt.append(Transform3D(Basis.from_euler(Vector3(0, _rng.randf() * TAU, 0)).scaled_local(Vector3(wide, 1, wide * 0.85)), at + Vector3.DOWN * 0.03))
			if k % 4 == 1 and k > 4:
				var size := _rng.randf_range(0.6, 1.3)
				var spot := at + side * (1.5 if k % 8 == 1 else -1.5)
				stems.append(Transform3D(Basis.from_scale(Vector3.ONE * size), spot + Vector3.UP * 0.1 * size))
				caps.append(Transform3D(Basis.from_scale(Vector3.ONE * size), spot + Vector3.UP * 0.26 * size))
	_scatter(root, _cone(1.0, 1.1, 0.04, 8), _material(Color(0.19, 0.15, 0.17)), dirt)
	_scatter(root, _cone(0.03, 0.05, 0.26, 6), _material(Color(0.7, 0.65, 0.8)), stems)
	_scatter(root, _cone(0.02, 0.17, 0.14, 8), _material(Color(0.75, 0.35, 1.0), 1.4), caps)
	for ring in 3:  # cobbles round the pot
		for i in 9 + ring * 6:
			var at := _on_circle(TAU * i / (9 + ring * 6) + ring * 0.3, 1.35 + ring * 0.62)
			_add(root, _cone(0.27, 0.32, 0.1, 6), _stone, at + Vector3.DOWN * 0.02, Vector3(0, _rng.randf() * 60.0, 0), Vector3(_rng.randf_range(0.9, 1.15), 1, _rng.randf_range(0.8, 1.1)))
	for lane in [LANES[0] + 9.0, LANES[1] + 9.0, LANES[2] - 9.0]:
		_lantern(root, _way(lane) * 18.6, _dark_wood)
		_collider(root, _tube_shape(0.13, 3.4), _way(lane) * 18.6 + Vector3.UP * 1.7)


## It kept something out, once. Open where the paths go through.
func _broken_fence(root: Node3D) -> void:
	for i in 300:
		var angle := 360.0 * i / 300.0
		var at := _way(angle) * FENCE
		if _off_lane(at) < LANE_WIDE + 0.2 or at.z > 13.5 and at.x > -10.0 or _rng.randf() < 0.22:
			continue
		var tall := _rng.randf_range(0.5, 1.5)
		_add(root, BoxMesh.new(), _dark_wood if i % 3 else _wood, at + Vector3.UP * tall / 2.0, Vector3(_rng.randf_range(-9, 9), -angle, _rng.randf_range(-12, 12)), Vector3(0.2, tall, 0.06))
	# What is left of it still hangs together, also where boards are gone
	for i in 96:
		var angle := 360.0 * (i + 0.5) / 96.0
		var at := _way(angle) * (FENCE - 0.05)
		if _off_lane(at) < LANE_WIDE + 0.6 or at.z > 17.2 and at.x > -4.0 and at.x < 16.0:
			continue
		for y: float in [0.42, 0.98]:
			_add(root, BoxMesh.new(), _dark_wood, at + Vector3.UP * (y + 0.05 * sin(i * 2.7 + y)), Vector3(0, -angle, 2.5 * sin(i * 1.9 + y)), Vector3(TAU * FENCE / 96.0 + 0.08, 0.1, 0.07))
	for lane in LANES:  # posts with a skull on them
		for side: float in [-1.0, 1.0]:
			var post := _way(lane) * FENCE + _way(lane).cross(Vector3.UP) * side * (LANE_WIDE + 0.1)
			_add(root, _cone(0.1, 0.15, 2.0, 6), _dark_wood, post + Vector3.UP, Vector3(0, 0, 4 * side))
			var bone := _material(Color(0.75, 0.7, 0.58))
			_add(root, _blob(), bone, post + Vector3.UP * 2.15, Vector3.ZERO, Vector3(0.36, 0.36, 0.4))
			for eye: float in [-0.08, 0.08]:
				_add(root, _blob(), _material(Color(0.02, 0.01, 0.02)), post + Vector3.UP * 2.17 - _way(lane) * 0.16 + _way(lane).cross(Vector3.UP) * eye, Vector3.ZERO, Vector3.ONE * 0.11)


## In every opening, two crooked leaves between the skulls. Pests can open them; you have a cauldron to guard.
func _gates(root: Node3D) -> void:
	var before := _rng.state
	for lane in LANES:
		var out := _way(lane)
		for side: float in [-1.0, 1.0]:
			var hinge := Node3D.new()
			var frame := Node3D.new()
			frame.position = out * FENCE + out.cross(Vector3.UP) * side * LANE_WIDE
			frame.rotation_degrees.y = -lane
			root.add_child(frame)
			frame.add_child(hinge)
			for k in 6:
				var tall := 1.15 + 0.1 * k + _rng.randf_range(-0.1, 0.1)
				_add(hinge, BoxMesh.new(), _dark_wood if k % 3 else _wood, Vector3(-side * (0.25 + k * 0.42), tall / 2.0 + 0.08, 0), Vector3(0, 0, _rng.randf_range(-4, 4)), Vector3(0.24, tall, 0.06))
			for y: float in [0.4, 1.0]:
				_add(hinge, BoxMesh.new(), _dark_wood, Vector3(-side * 1.28, y, 0.06), Vector3.ZERO, Vector3(2.5, 0.11, 0.08))
			_add(hinge, BoxMesh.new(), _wood, Vector3(-side * 1.28, 0.7, 0.07), Vector3(0, 0, -14 * side), Vector3(2.5, 0.1, 0.06))
			_leaves.append([hinge, side, out * FENCE])
	_rng.state = before


func _graves(root: Node3D) -> void:
	for i in 7:
		var at := Vector3(-15.6 + (i % 4) * 1.7, 0, -4.6 + (i / 4) * 2.6 + 0.3 * (i % 2))
		var lean := _rng.randf_range(-9, 9)
		_solid_box(root, Vector3(0.75, 0.95, 0.2), _stone, at + Vector3.UP * 0.42, Vector3(4, 0, lean))
		_add(root, _cone(0.37, 0.37, 0.2, 12), _stone, at + Vector3(-0.015 * lean, 0.9, 0.03), Vector3(94, 0, lean))
		_add(root, _blob(), _material(Color(0.12, 0.08, 0.08)), at + Vector3(0, 0, 0.9), Vector3.ZERO, Vector3(0.9, 0.24, 1.5))


func _the_house(root: Node3D) -> void:
	_solid_box(root, Vector3(20.4, 9.0, 16.0), _bricks, Vector3(0, 4.4, 0))
	_house(root, _bricks)
	var middle := (GATE.x + GATE.y) / 2.0
	_add(root, BoxMesh.new(), _wood, Vector3(middle, GATE_TOP / 2.0, -8.06), Vector3.ZERO, Vector3(GATE.y - GATE.x, GATE_TOP, 0.12))
	for i in 4:
		_add(root, BoxMesh.new(), _dark_wood, Vector3(middle - 0.75 + i * 0.5, GATE_TOP / 2.0, -8.13), Vector3.ZERO, Vector3(0.05, GATE_TOP, 0.05))
	_add(root, _blob(), _material(Color(0.8, 0.6, 0.25), 0.4), Vector3(GATE.y - 0.3, 1.2, -8.2), Vector3.ZERO, Vector3.ONE * 0.16)


## Someone sells useful things here, but not while there is trouble.
func _cart(root: Node3D) -> void:
	var cart := Node3D.new()
	cart.position = Vector3(6.9, 0, 11.6)
	cart.rotation_degrees.y = 14.0
	root.add_child(cart)
	_solid_box(cart, Vector3(5.0, 0.16, 1.1), _wood, Vector3(0, 0.88, -0.35))
	_solid_box(cart, Vector3(4.8, 0.5, 0.9), _dark_wood, Vector3(0, 0.58, -0.3))
	for side: float in [-1.0, 1.0]:
		var wheel := TorusMesh.new()
		wheel.outer_radius = 0.62
		wheel.inner_radius = 0.5
		wheel.rings = 14
		wheel.ring_segments = 5
		_add(cart, wheel, _dark_wood, Vector3(2.56 * side, 0.6, -0.1), Vector3(0, 0, 90))
		for i in 3:
			_add(cart, BoxMesh.new(), _wood, Vector3(2.56 * side, 0.6, -0.1), Vector3(i * 60, 0, 0), Vector3(0.06, 1.1, 0.06))
		_add(cart, _cone(0.05, 0.06, 2.7, 6), _dark_wood, Vector3(2.35 * side, 1.35, -0.8))
		_add(cart, _cone(0.05, 0.06, 3.0, 6), _dark_wood, Vector3(2.35 * side, 1.5, 0.3))
	for i in 8:  # an awning, striped
		_add(cart, BoxMesh.new(), _material(Color(0.42, 0.12, 0.2) if i % 2 else Color(0.62, 0.55, 0.42)), Vector3(-2.1 + i * 0.6, 2.84 - 0.03 * (i % 3), -0.3), Vector3(-16, 0, _rng.randf_range(-3, 3)), Vector3(0.6, 0.05, 1.7))
	_cart_glass = _material(Color(1.0, 0.65, 0.28), 3.0)
	_add(cart, _blob(), _cart_glass, Vector3(0, 2.3, -0.75), Vector3.ZERO, Vector3.ONE * 0.34)
	_add(cart, _cone(0.05, 0.22, 0.14, 6), _dark_wood, Vector3(0, 2.5, -0.75))
	cart_lamp = _glow_light(cart, Vector3(0, 2.1, -1.2), Color(1.0, 0.65, 0.32), 4.0, 6.5)
	open_cart(false)


func open_cart(on: bool) -> void:
	cart_lamp.visible = on
	_cart_glass.emission_energy_multiplier = 3.0 if on else 0.05
	_cart_glass.albedo_color = Color(1.0, 0.65, 0.28) if on else Color(0.2, 0.15, 0.12)


func _pot(root: Node3D) -> void:
	var stand := Node3D.new()
	stand.scale = Vector3.ONE * POT_SIZE
	root.add_child(stand)
	brew = _cauldron(stand, Vector3.ZERO)
	for i in 3:  # legs
		_add(stand, _cone(0.09, 0.05, 0.35, 5), _material(Color(0.1, 0.1, 0.13)), _on_circle(TAU * i / 3.0, 0.5) + Vector3.UP * 0.05, Vector3(cos(TAU * i / 3.0) * -14, 0, sin(TAU * i / 3.0) * 14))
	var hot := _material(Color(1.0, 0.3, 0.1), 2.4)
	for i in 9:  # these open when it has had too much
		var angle := TAU * (i / 3) / 3.0 + 0.5 + (i % 3) * 0.13
		var line := _add(stand, BoxMesh.new(), hot, Vector3(sin(angle) * 0.665, 0.28 + (i % 3) * 0.17, cos(angle) * 0.665), Vector3(0, rad_to_deg(angle), 38 if i % 2 else -38), Vector3(0.035, 0.24, 0.05))
		line.visible = false
		_cracks.append(line)


## The wave is over: the pot seethes, slops over and steams until the next one comes.
func boil(on: bool) -> void:
	for p in _boil:  # what is in the air may finish
		p.emitting = false
		p.create_tween().tween_callback(p.queue_free).set_delay(3.5)
	_boil.clear()
	if not on:
		return
	var color: Color = brew[0].albedo_color
	var bubbles := SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), [color * 1.1, color, color.lightened(0.4)], 34, 0.75, 0.19, 0.5, 1.3, Vector3.ZERO, true), 0.6, 12.0)
	var drops := SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), [color.lightened(0.3), color], 46, 1.0, 0.075, 2.2, 4.6, Vector3(0, -9, 0)), 0.55, 26.0)
	var steam := SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), [Color(color.lightened(0.55), 0.0), Color(color.lightened(0.5), 0.2), Color(color, 0.0)], 26, 3.2, 0.75, 1.3, 2.2, Vector3(0.15, 0.3, 0), true), 0.4, 9.0)
	for p: CPUParticles3D in [bubbles, drops, steam]:
		p.position.y = 0.97 * POT_SIZE
		add_child(p)
		_boil.append(p)


## And it starts with a bang.
func erupt(parent: Node3D) -> void:
	var color: Color = brew[0].albedo_color
	var top := Vector3.UP * 1.0 * POT_SIZE
	SpellLooks._once(parent, top, SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), [color.lightened(0.5), color, color], 90, 1.7, 0.17, 6.0, 11.0, Vector3(0, -10, 0)), 0.45, 13.0))
	Effects.shockwave(parent, Vector3.ZERO, color, 7.0)


## How the pot is doing, from 0 to 1: green and bright, or sour, dim and cracked.
func show_brew(full: float) -> void:
	var color := Color(1.0, 0.22, 0.1).lerp(Color(0.95, 0.8, 0.2), clampf(full * 2.0, 0.0, 1.0)).lerp(Color(0.3, 1.0, 0.4), clampf(full * 2.0 - 1.0, 0.0, 1.0))
	brew[0].albedo_color = color
	brew[0].emission = color
	brew[1].light_color = color
	_heat = lerpf(1.6, 3.4, full)
	brew[1].light_energy = _heat
	for i in _cracks.size():
		_cracks[i].visible = full < 0.75 - 0.075 * i


## The sun comes up, for whoever lasted; or it is night again.
func daybreak(on: bool) -> void:
	var world: WorldEnvironment = $Environment
	var sun: DirectionalLight3D = $Moon
	if _dawn:
		_dawn.kill()
		_dawn = null
	if not on:
		if has_meta("night"):
			world.environment = get_meta("night")
			sun.light_color = Color(0.6, 0.72, 1.0)
			sun.light_energy = 0.8
		return
	if not has_meta("night"):
		set_meta("night", world.environment)
	var air: Environment = world.environment.duplicate(true)
	world.environment = air
	var sky: ProceduralSkyMaterial = air.sky.sky_material
	_dawn = create_tween().set_parallel()
	_dawn.tween_property(sky, "sky_top_color", Color(0.3, 0.42, 0.68), 7.0)
	_dawn.tween_property(sky, "sky_horizon_color", Color(1.0, 0.56, 0.3), 5.0)
	_dawn.tween_property(sky, "ground_horizon_color", Color(1.0, 0.56, 0.3), 5.0)
	_dawn.tween_property(air, "fog_light_color", Color(0.75, 0.46, 0.34), 6.0)
	_dawn.tween_property(air, "fog_density", 0.012, 6.0)
	_dawn.tween_property(air, "ambient_light_energy", air.ambient_light_energy * 1.5, 6.0)
	_dawn.tween_property(sun, "light_color", Color(1.0, 0.72, 0.45), 6.0)
	_dawn.tween_property(sun, "light_energy", 1.5, 6.0)
