@tool
class_name Witchwood
extends Arena
## A forest arena: a witch circle in the middle, a hut you can run through on one side and a
## treehouse you can climb on the other. Everything is mirrored along Z, so it is fair.

const HUT := Vector3(-13, 0, 0)
const TREE := Vector3(13.5, 0, 0)
const DECK := 3.4  # treehouse floor height
## Trees with solid trunks; each also appears at -Z.
const TREES: Array[Vector2] = [
	Vector2(6.5, 9.5), Vector2(-5.5, 10.5), Vector2(-11, 9), Vector2(-18, 7), Vector2(19.5, 6),
	Vector2(5, 18.5), Vector2(-7, 17.5), Vector2(-14, 14.5), Vector2(12.5, 15)]

var _watchers: Array[Node3D] = []  # eyes between the trees, before the wolf comes
var _thatch: StandardMaterial3D
var _bark: StandardMaterial3D
var _leaves: StandardMaterial3D


func _init() -> void:
	radius = 22.0
	hunter = "wolf"
	hunter_doors = [Vector3(0, 0, 20.0), Vector3(0, 0, -20.0)]
	spawns = [Vector3(0, 0, 15), Vector3(0, 0, -15)]
	# In the hut, over the cauldron and up in the treehouse.
	stands = [HUT, Vector3.ZERO, Vector3(10.9, DECK, 0)]
	item_pairs = [Vector3(17, 0, 10.5), Vector3(-17.5, 0, 10.8)]
	prize = "mushroom"
	prize_spot = Vector3(-19.5, 0, 0)  # behind the hut
	corners = [Vector3(-10, 0, 13), Vector3(9, 0, -13), Vector3(9, 0, 13), Vector3(-10, 0, -13)]
	test_stands = []
	for i in 7:
		test_stands.append(_on_circle(TAU * (i + 0.5) / 7.0, 3.2))


## The trees hold on to each other round the clearing.
func _roots(root: Node3D) -> void:
	var before := _rng.state
	var loops: Array[Transform3D] = []
	var moss: Array[Transform3D] = []
	for i in 96:
		var angle := TAU * i / 96.0
		var size := _rng.randf_range(1.0, 1.55)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), angle + _rng.randf_range(-0.5, 0.5), 0)) * Basis.from_euler(Vector3(PI / 2.0, 0, 0))
		var at := _on_circle(angle, radius + _rng.randf_range(0.6, 1.15))
		loops.append(Transform3D(turn.scaled_local(Vector3(size, 1.0 + 0.5 * (i % 3), size * 1.15)), at + Vector3.UP * _rng.randf_range(-0.1, 0.3)))
		moss.append(Transform3D(Basis.from_euler(Vector3(0, angle, 0)).scaled_local(Vector3(_rng.randf_range(0.7, 1.2), 0.35, 0.5)), at + Vector3.UP * size * 1.1))
		moss.append(Transform3D(Basis.from_scale(Vector3(1.6, 1.0, 1.2)), _on_circle(angle, radius + 2.3)))
	var loop := TorusMesh.new()
	loop.inner_radius = 0.86
	loop.outer_radius = 1.12
	loop.rings = 11
	loop.ring_segments = 5
	_scatter(root, loop, _bark, loops)
	_scatter(root, _blob(), _material(Color(0.13, 0.27, 0.2)), moss)
	_rng.state = before


func _build(root: Node3D) -> void:
	_thatch = _material(Color(0.42, 0.34, 0.22))
	_bark = _material(Color(0.2, 0.14, 0.13))
	_leaves = _material(Color(0.12, 0.24, 0.2))
	for i in 60:
		_tree(root, _on_circle(TAU * i / 60.0 + _rng.randf_range(-0.04, 0.04), _rng.randf_range(radius + 2.5, radius + 15.0)), _bark, _leaves)
	for spot in TREES:
		for side: float in [1.0, -1.0]:
			var where := Vector3(spot.x, 0, spot.y * side)
			_tree(root, where, _bark, _leaves)
			_collider(root, _tube_shape(0.55, 5.0), where + Vector3.UP * 2.5)
	for side: float in [1.0, -1.0]:
		_log(root, Vector3(-2.8, 0.3, 8.3 * side), 70.0 * side)
		_log(root, Vector3(3.4, 0.3, 11.8 * side), -35.0 * side)
		for x: float in [-9.0, 8.0]:
			_lantern(root, Vector3(x, 0, 6.3 * side), _dark_wood)
		_lantern(root, Vector3(-3.0, 0, 18.0 * side), _dark_wood)
	_grass(root)
	_mushrooms(root)
	_roots(root)
	_edge(root, 1.5)
	thrower = Color(0.3, 0.2, 0.15)
	_witch_circle(root)
	_build_hut(root)
	_build_treehouse(root)
	_fireflies(root)
	_watching(root)


# --- Witch circle ---

func _witch_circle(root: Node3D) -> void:
	var rune := _material(Color(0.35, 1.0, 0.55), 1.8)
	for size: float in [4.6, 4.2, 2.1]:
		var ring := TorusMesh.new()
		ring.outer_radius = size
		ring.inner_radius = size - 0.08
		ring.rings = 64
		_add(root, ring, rune, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1, 0.4, 1))
	# A five-pointed star, with a candle at each tip.
	var line := BoxMesh.new()
	for i in 5:
		var from := _on_circle(TAU * i / 5.0, 4.2)
		var to := _on_circle(TAU * (i + 2) / 5.0, 4.2)
		var length := from.distance_to(to)
		var turn := rad_to_deg(atan2(to.x - from.x, to.z - from.z))
		_add(root, line, rune, (from + to) / 2.0 + Vector3.UP * 0.01, Vector3(0, turn, 0), Vector3(0.07, 0.03, length))
		var tip := _on_circle(TAU * i / 5.0, 4.4)
		_add(root, _cone(0.06, 0.08, 0.3), _material(Color(0.9, 0.85, 0.7)), tip + Vector3.UP * 0.15)
		_add(root, _blob(), _material(Color(1.0, 0.7, 0.3), 3.5), tip + Vector3.UP * 0.38, Vector3.ZERO, Vector3(0.09, 0.17, 0.09))
	# Standing stones, leaving the lines between the mages, hut and treehouse open.
	for i in 8:
		var angle := TAU * (i + 0.5) / 8.0
		var tall := 3.0 if i % 2 == 0 else 2.3
		var where := _on_circle(angle, 6.0)
		_solid_box(root, Vector3(1.25, tall, 0.65), _stone, where + Vector3.UP * (tall / 2.0 - 0.1),
			Vector3(_rng.randf_range(-4, 4), rad_to_deg(angle), _rng.randf_range(-4, 4)))
		_add(root, line, rune, where * 0.942 + Vector3.UP * tall * 0.62, Vector3(0, rad_to_deg(angle), 45), Vector3(0.24, 0.24, 0.05))
	_cauldron(root, Vector3.ZERO)


# --- Hut: doors facing both mages, a window onto the circle ---

func _build_hut(root: Node3D) -> void:
	var hut := Node3D.new()
	hut.position = HUT
	root.add_child(hut)
	var half := Vector2(3.0, 2.8)
	for side: float in [1.0, -1.0]:
		var z := half.y * side
		_planks(hut, Vector3(-1.875, 1.4, z), Vector3(2.25, 2.8, 0.2))
		_planks(hut, Vector3(1.875, 1.4, z), Vector3(2.25, 2.8, 0.2))
		_planks(hut, Vector3(0, 2.5, z), Vector3(1.5, 0.6, 0.2))
		_planks(hut, Vector3(half.x, 1.4, 1.9 * side), Vector3(0.2, 2.8, 1.8))
		for x: float in [-1.0, 1.0]:
			_add(hut, _cone(0.13, 0.15, 2.9), _dark_wood, Vector3(half.x * x, 1.45, z))
			_add(hut, _cone(0.08, 0.08, 2.2), _dark_wood, Vector3(0.78 * x, 1.1, z))
		# Gable ends fill the triangle under the roof.
		var gable := PrismMesh.new()
		gable.size = Vector3(6.2, 1.72, 0.16)
		_add(hut, gable, _wood, Vector3(0, 3.62, z))
		_collider(hut, gable.create_convex_shape(), Vector3(0, 3.62, z))
		# The roof slopes are shallow enough to stand on.
		_solid_box(hut, Vector3(4.3, 0.2, 7.0), _thatch, Vector3(1.86 * side, 3.6, 0), Vector3(0, 0, -29.0 * side))
	_planks(hut, Vector3(-half.x, 1.4, 0), Vector3(0.2, 2.8, 5.6))
	_planks(hut, Vector3(half.x, 0.5, 0), Vector3(0.2, 1.0, 2.0))
	_planks(hut, Vector3(half.x, 2.45, 0), Vector3(0.2, 0.7, 2.0))
	_solid_box(hut, Vector3(0.8, 2.4, 0.8), _stone, Vector3(-2.0, 4.6, 1.3))
	# Inside: a hearth, a potion shelf and rugs of moss.
	var box := BoxMesh.new()
	_solid_box(hut, Vector3(0.6, 1.1, 1.6), _stone, Vector3(-2.6, 0.55, 0))
	_add(hut, box, _material(Color(1.0, 0.5, 0.15), 3.0), Vector3(-2.28, 0.4, 0), Vector3.ZERO, Vector3(0.05, 0.5, 0.8))
	_glow_light(hut, Vector3(-1.4, 1.5, 0), Color(1.0, 0.55, 0.25), 3.0, 7.0)
	_add(hut, box, _dark_wood, Vector3(-2.75, 1.7, 0), Vector3.ZERO, Vector3(0.3, 0.06, 2.4))
	for i in 6:
		var brew := Color.from_hsv(_rng.randf(), 0.7, 1.0)
		_add(hut, _blob(), _material(brew, 1.4), Vector3(-2.72, 1.83, -1.0 + i * 0.4), Vector3.ZERO, Vector3(0.17, 0.24, 0.17))


# --- Treehouse: a ramp from each side, or a whirlwind leap straight onto the deck ---

func _build_treehouse(root: Node3D) -> void:
	var tree := Node3D.new()
	tree.position = TREE
	root.add_child(tree)
	_add(tree, _cone(0.8, 1.5, 10.0, 10), _bark, Vector3(0, 5, 0))
	_collider(tree, _tube_shape(1.15, 10.0), Vector3(0, 5, 0))
	for i in 6:  # roots
		var angle := TAU * i / 6.0
		_add(tree, _cone(0.08, 0.4, 2.2), _bark, _on_circle(angle, 1.5) + Vector3.UP * 0.25, Vector3(-68, rad_to_deg(angle) + 180.0, 0))
	for i in 9:
		var spot := _on_circle(TAU * i / 9.0, _rng.randf_range(1.5, 4.5)) + Vector3.UP * _rng.randf_range(9.5, 12.0)
		_add(tree, _blob(), _leaves, spot, Vector3.ZERO, Vector3(5.0, 2.6, 4.6) * _rng.randf_range(0.8, 1.2))

	# Deck, x from -4 to 3.5
	_solid_box(tree, Vector3(7.5, 0.25, 7.0), _wood, Vector3(-0.25, DECK - 0.125, 0))
	for i in 12:
		_add(tree, BoxMesh.new(), _dark_wood, Vector3(-3.7 + i * 0.63, DECK + 0.002, 0), Vector3.ZERO, Vector3(0.04, 0.012, 7.0))
	# Low rails you can shoot over, with gaps where the ramps arrive.
	_planks(tree, Vector3(-3.95, DECK + 0.3, 0), Vector3(0.12, 0.6, 7.0))
	_planks(tree, Vector3(3.45, DECK + 1.3, 0), Vector3(0.15, 2.6, 7.0))
	for side: float in [1.0, -1.0]:
		var z := 3.45 * side
		_planks(tree, Vector3(1.45, DECK + 0.3, z), Vector3(4.1, 0.6, 0.12))
		_planks(tree, Vector3(-3.55, DECK + 0.3, z), Vector3(0.8, 0.6, 0.12))
		# Ramp: 5.2 m along the ground, up to the deck.
		var slope := atan2(DECK, 5.2)
		var length := Vector2(DECK, 5.2).length()
		var middle := Vector3(-1.9, DECK / 2.0, (3.5 + 2.6) * side)
		var tilt := Vector3(rad_to_deg(slope) * side, 0, 0)
		var normal := Vector3(0, cos(slope), sin(slope) * side)
		_solid_box(tree, Vector3(2.4, 0.2, length), _wood, middle - normal * 0.1, tilt)
		for i in 11:
			var along := (i + 0.5) / 11.0 - 0.5
			_add(tree, BoxMesh.new(), _dark_wood, middle + Vector3(0, -DECK * along, 5.2 * along * side) + normal * 0.03, tilt, Vector3(2.4, 0.07, 0.1))
		for x: float in [-3.8, 3.2]:
			_add(tree, _cone(0.1, 0.12, 2.9), _dark_wood, Vector3(x, DECK + 1.45, 3.3 * side))
			_add(tree, _cone(0.12, 0.17, DECK), _dark_wood, Vector3(x, DECK / 2.0, 3.0 * side))
			_collider(tree, _tube_shape(0.17, DECK), Vector3(x, DECK / 2.0, 3.0 * side))
		# Two thatched slopes, meeting at the trunk.
		_solid_box(tree, Vector3(8.3, 0.2, 4.5), _thatch, Vector3(-0.25, DECK + 3.5, 1.95 * side), Vector3(24.0 * side, 0, 0))
	for x: float in [-3.4, 2.6]:
		_add(tree, _blob(), _material(Color(1.0, 0.62, 0.25), 3.0), Vector3(x, DECK + 2.2, 0), Vector3.ZERO, Vector3.ONE * 0.3)
	_glow_light(tree, Vector3(-2.6, DECK + 2.0, 0), Color(1.0, 0.62, 0.3), 3.0, 8.0)


## They open one after another when the bell tolls. Only one of them comes out.
func witching(on: bool, _door_: Vector3) -> void:
	for i in _watchers.size():
		var look := _watchers[i]
		if not on:
			look.visible = false
			continue
		var tween := look.create_tween()
		tween.tween_interval(1.0 + 0.55 * i)
		tween.tween_callback(look.show)
		tween.tween_property(look, "scale:y", 1.0, 0.5).from(0.05)


func _watching(root: Node3D) -> void:
	var amber := _material(Color(1.0, 0.5, 0.08), 3.0)
	amber.disable_fog = true
	for i in 14:
		var look := Node3D.new()
		var where := _on_circle(TAU * (i * 5 % 14 + 0.3) / 14.0, radius + 1.2 + 0.5 * (i % 3))
		look.position = where + Vector3.UP * (0.8 + 0.25 * (i % 4))
		look.rotation.y = atan2(where.x, where.z)
		look.visible = false
		root.add_child(look)
		for side: float in [-1.0, 1.0]:
			_add(look, _blob(), amber, Vector3(0.14 * side, 0, 0), Vector3(0, 0, 16 * side), Vector3(0.17, 0.09, 0.05))
		_watchers.append(look)


func _fireflies(root: Node3D) -> void:
	var flies := Effects._particles(Color(0.8, 1.0, 0.4), 0.035)
	flies.amount = 70
	flies.lifetime = 6.0
	flies.preprocess = 6.0
	flies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flies.emission_box_extents = Vector3(radius, 1.4, radius)
	flies.position.y = 1.8
	flies.gravity = Vector3.ZERO
	flies.spread = 180.0
	flies.initial_velocity_min = 0.1
	flies.initial_velocity_max = 0.5
	root.add_child(flies)


func _log(root: Node3D, where: Vector3, turn: float) -> void:
	_add(root, _cone(0.32, 0.38, 3.0, 9), _bark, where, Vector3(90, turn, 0))
	_collider(root, _tube_shape(0.35, 3.0), where, Vector3(90, turn, 0))
