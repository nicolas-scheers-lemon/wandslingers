@tool
class_name Arena
extends Node3D
## Scenery around the duelling ring: trees, grass, mushrooms, lanterns and a hut.
## Uses a fixed seed, so both players see the same forest. Nothing here has collision.

## How far from the centre a mage can go.
var radius := 18.3
## The lowest place a mage can stand.
var floor_y := 0.0
var spawns: Array[Vector3] = [Vector3(0, 0, 8.5), Vector3(0, 0, -8.5)]
## Where the wands wait in a duel: equally far from both mages.
var stands: Array[Vector3] = [Vector3(-7, 0, 0), Vector3(0, 0, 0), Vector3(7, 0, 0)]
## Room for all six wands, for the wand testing mode.
var test_stands: Array[Vector3] = [Vector3(-7, 0, 0), Vector3(-4.2, 0, 0), Vector3(-1.4, 0, 0), Vector3(1.4, 0, 0), Vector3(4.2, 0, 0), Vector3(7, 0, 0)]

var _rng := RandomNumberGenerator.new()
var _wood := _material(Color(0.42, 0.28, 0.2))
var _dark_wood := _material(Color(0.24, 0.16, 0.14))
var _stone := _material(Color(0.36, 0.38, 0.42))


func _ready() -> void:
	_rng.seed = 42
	var root := Node3D.new()
	root.name = "Scenery"
	add_child(root)
	_build(root)


func _build(root: Node3D) -> void:
	var bark := _material(Color(0.2, 0.13, 0.17))
	var leaves := _material(Color(0.16, 0.2, 0.26))
	for i in 46:
		var angle := TAU * i / 46.0 + _rng.randf_range(-0.05, 0.05)
		# Leave a gap for the hut.
		if absf(angle_difference(angle, PI * 0.75)) < 0.3:
			continue
		_tree(root, _on_circle(angle, _rng.randf_range(22.0, 36.0)), bark, leaves)
	_grass(root)
	_mushrooms(root)
	for i in 8:
		_lantern(root, _on_circle(TAU * (i + 0.5) / 8.0, 19.8), bark)
	_hut(root, _on_circle(PI * 0.75, 25.0))


func _on_circle(angle: float, radius: float) -> Vector3:
	return Vector3(sin(angle) * radius, 0, cos(angle) * radius)


func _material(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m


func _add(parent: Node, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m


func _cone(top: float, bottom: float, height: float, sides := 7) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


func _blob() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 8
	m.rings = 4
	return m


func _tree(parent: Node, where: Vector3, bark: Material, leaves: Material) -> void:
	var tree := Node3D.new()
	tree.position = where
	tree.rotation_degrees = Vector3(_rng.randf_range(-9, 9), _rng.randf_range(0, 360), _rng.randf_range(-9, 9))
	tree.scale = Vector3.ONE * _rng.randf_range(0.8, 1.5)
	parent.add_child(tree)
	_add(tree, _cone(0.28, 0.6, 4.0), bark, Vector3(0, 2, 0))
	_add(tree, _cone(0.12, 0.28, 3.0), bark, Vector3(0.35, 5.3, 0), Vector3(0, 0, -14))
	_add(tree, _cone(0.06, 0.18, 2.6), bark, Vector3(-0.9, 4.6, 0), Vector3(0, 0, 48))
	for i in 5:
		var spot := Vector3(_rng.randf_range(-2, 2), _rng.randf_range(5.5, 7.8), _rng.randf_range(-2, 2))
		_add(tree, _blob(), leaves, spot, Vector3(0, _rng.randf_range(0, 90), 0), Vector3(3.2, 1.7, 3.0) * _rng.randf_range(0.7, 1.2))


func _scatter(parent: Node, mesh: Mesh, material: Material, places: Array[Transform3D]) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = places.size()
	for i in places.size():
		multi.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _grass(parent: Node) -> void:
	var places: Array[Transform3D] = []
	for i in 5000:
		# Sparse and short inside the ring so it never hides the fight.
		var outside := i > 900
		var distance := _rng.randf_range(radius + 0.9, radius + 15.7) if outside else sqrt(_rng.randf()) * (radius - 0.3)
		var tall := _rng.randf_range(0.5, 1.2) if outside else _rng.randf_range(0.12, 0.28)
		var tilt := Basis.from_euler(Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf() * TAU, _rng.randf_range(-0.4, 0.4)))
		var where := _on_circle(_rng.randf() * TAU, distance) + Vector3.UP * tall * 0.45
		places.append(Transform3D(tilt.scaled_local(Vector3(1, tall, 1)), where))
	_scatter(parent, _cone(0.0, 0.05, 1.0, 3), _material(Color(0.27, 0.27, 0.42)), places)


## A fairy ring of glowing mushrooms marks the edge of the arena.
func _mushrooms(parent: Node) -> void:
	var caps: Array[Transform3D] = []
	var stems: Array[Transform3D] = []
	for i in 90:
		var size := _rng.randf_range(0.6, 1.5)
		var where := _on_circle(TAU * i / 90.0 + _rng.randf_range(-0.02, 0.02), radius + 0.4 + _rng.randf_range(-0.15, 0.3))
		stems.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.12 * size))
		caps.append(Transform3D(Basis.from_scale(Vector3.ONE * size), where + Vector3.UP * 0.28 * size))
	_scatter(parent, _cone(0.03, 0.05, 0.26, 6), _material(Color(0.7, 0.65, 0.8)), stems)
	_scatter(parent, _cone(0.02, 0.17, 0.14, 8), _material(Color(0.2, 0.85, 0.8), 1.4), caps)


func _lantern(parent: Node, where: Vector3, wood: Material) -> void:
	var post := Node3D.new()
	post.position = where
	parent.add_child(post)
	post.rotation.y = atan2(where.x, where.z)
	_add(post, _cone(0.07, 0.11, 3.4), wood, Vector3(0, 1.7, 0), Vector3(4, 0, 3))
	_add(post, _cone(0.04, 0.06, 1.1), wood, Vector3(0, 3.3, -0.45), Vector3(80, 0, 0))
	_add(post, _cone(0.01, 0.01, 0.5), wood, Vector3(0, 3.1, -0.9))
	_add(post, _blob(), _material(Color(1.0, 0.62, 0.25), 3.0), Vector3(0, 2.7, -0.9), Vector3.ZERO, Vector3.ONE * 0.42)
	_add(post, _cone(0.05, 0.2, 0.14), wood, Vector3(0, 2.93, -0.9))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2.6, -1.0)
	light.light_color = Color(1.0, 0.6, 0.28)
	light.light_energy = 3.0
	light.omni_range = 10.0
	post.add_child(light)


func _hut(parent: Node, where: Vector3) -> void:
	var hut := Node3D.new()
	hut.position = where
	hut.rotation.y = atan2(where.x, where.z)
	parent.add_child(hut)
	var plank := _material(Color(0.33, 0.22, 0.24))
	var glow := _material(Color(1.0, 0.6, 0.25), 2.2)
	var box := BoxMesh.new()
	_add(hut, box, plank, Vector3(0, 1.6, 0), Vector3(0, 0, 2), Vector3(5.5, 3.2, 4))
	var roof := PrismMesh.new()
	_add(hut, roof, _material(Color(0.36, 0.2, 0.38)), Vector3(0.1, 4.3, 0), Vector3(0, 0, -4), Vector3(7.2, 2.6, 5.4))
	_add(hut, box, _material(Color(0.12, 0.08, 0.12)), Vector3(0, 1.1, -2.0), Vector3.ZERO, Vector3(1.1, 2.2, 0.15))
	for side: float in [-1.0, 1.0]:
		_add(hut, box, glow, Vector3(side * 1.75, 1.8, -2.0), Vector3(0, 0, side * 4), Vector3(0.9, 0.9, 0.15))
	_add(hut, box, plank, Vector3(1.7, 5.0, 0.6), Vector3(0, 0, -6), Vector3(0.7, 2.4, 0.7))


# --- Building blocks ---

## One solid wall, drawn as uneven boards.
func _planks(parent: Node3D, where: Vector3, size: Vector3) -> void:
	var rows := maxi(1, roundi(size.y / 0.33))
	var board := BoxMesh.new()
	for i in rows:
		var y := where.y - size.y / 2.0 + size.y * (i + 0.5) / rows
		var jitter := _rng.randf_range(-0.02, 0.02)
		_add(parent, board, _wood if (i + rows) % 2 == 0 else _dark_wood, Vector3(where.x + (jitter if size.x < size.z else 0.0), y, where.z + (jitter if size.z < size.x else 0.0)),
			Vector3.ZERO, Vector3(size.x, size.y / rows - 0.02, size.z))
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(parent, shape, where)


func _solid_box(parent: Node3D, size: Vector3, material: Material, where: Vector3, degrees := Vector3.ZERO) -> void:
	_add(parent, BoxMesh.new(), material, where, degrees, size)
	var shape := BoxShape3D.new()
	shape.size = size
	_collider(parent, shape, where, degrees)


func _tube_shape(size: float, height: float) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = size
	shape.height = height
	return shape


func _collider(parent: Node3D, shape: Shape3D, where: Vector3, degrees := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	body.position = where
	body.rotation_degrees = degrees
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
	parent.add_child(body)


func _glow_light(parent: Node3D, where: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = where
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	return light


## Returns the liquid's material and the light over it, so both can change colour.
func _cauldron(root: Node3D, where: Vector3) -> Array:
	var pot := Node3D.new()
	pot.position = where
	root.add_child(pot)
	var liquid := _material(Color(0.3, 1.0, 0.4), 2.2)
	var iron := _material(Color(0.1, 0.1, 0.13))
	_add(pot, _blob(), iron, Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.35, 1.0, 1.35))
	_add(pot, _cone(0.66, 0.56, 0.2, 12), iron, Vector3(0, 0.86, 0))
	_add(pot, _cone(0.55, 0.55, 0.04, 12), liquid, Vector3(0, 0.96, 0))
	_collider(pot, _tube_shape(0.62, 1.0), Vector3(0, 0.5, 0))
	var bubbles := Effects._particles(Color(0.35, 1.0, 0.45), 0.07)
	bubbles.amount = 14
	bubbles.lifetime = 1.1
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.35
	bubbles.direction = Vector3.UP
	bubbles.spread = 15.0
	bubbles.gravity = Vector3.ZERO
	bubbles.initial_velocity_min = 0.3
	bubbles.initial_velocity_max = 0.8
	bubbles.position.y = 0.95
	pot.add_child(bubbles)
	var light := _glow_light(pot, Vector3(0, 1.6, 0), Color(0.35, 1.0, 0.5), 3.0, 9.0)
	return [liquid, light]
