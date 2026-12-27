class_name Plants
## What the Bramble Wand grows. Looks only.

const STALK := Color(0.2, 0.36, 0.13)
const PRICKLE := Color(0.62, 0.36, 0.24)
const SHUT := 1.2  # how far a jaw swings up to close, in radians
const AJAR := 0.12


## One hooked thorn shoots up, leaning the way it was sent, stands a moment and sinks back.
static func thorn(parent: Node3D, where: Vector3, way: Vector3, size := 1.0) -> void:
	var tall := randf_range(0.8, 1.25) * size
	var lean := way.normalized() * randf_range(0.2, 0.5) + Vector3(randf_range(-0.3, 0.3), 1.0, randf_range(-0.3, 0.3))
	_rise(parent, where + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), lean, tall, 0.45)
	_rise(parent, where + Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35)), Vector3(randf_range(-0.8, 0.8), 1.0, randf_range(-0.8, 0.8)), tall * 0.5, 0.35)


## A ring of them closes over whoever was hit, with a rose in the middle.
static func thicket(parent: Node3D, where: Vector3, radius: float) -> void:
	for i in 9:
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9.0 + randf_range(-0.2, 0.2))
		_rise(parent, where + side * radius * 0.75, Vector3.UP - side * randf_range(0.2, 0.55), randf_range(1.1, 1.8), 0.7)


## Hoops of bramble to circle a mage.
static func coat(root: Node3D) -> void:
	for i in 3:
		var hoop := Node3D.new()
		hoop.position.y = 0.45 + i * 0.45
		hoop.rotation = Vector3(0.22 - 0.2 * i, i * 1.3, 0.14 * (i - 1))
		root.add_child(hoop)
		var wide := 0.72 + 0.08 * (i % 2)
		var vine := TorusMesh.new()
		vine.inner_radius = wide - 0.035
		vine.outer_radius = wide + 0.035
		vine.rings = 14
		vine.ring_segments = 5
		SpellLooks._part(hoop, vine, _skin(STALK), Vector3.ZERO, Vector3.ONE)
		for k in 11:
			var out := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 11.0)
			if k == i * 4:
				_rose(hoop, out * (wide + 0.03), 0.1)
				continue
			var hook := SpellLooks._part(hoop, SpellLooks._spike(), _skin(PRICKLE), out * (wide + 0.1), Vector3(0.035, 0.2, 0.035))
			hook.quaternion = Quaternion(Vector3.UP, (out + Vector3.UP * (0.5 if k % 2 else -0.5)).normalized())


## A flytrap with its mouth open. Returns the two jaws, which close by turning about z.
static func snapjaw(root: Node3D) -> Array[Node3D]:
	var plant := Node3D.new()
	root.add_child(plant)
	for i in 6:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0 + 0.5)
		var leaf := SpellLooks._part(plant, SpellLooks._ball(), _skin(Color(0.24, 0.44, 0.15)), out * 0.62 + Vector3.UP * 0.04, Vector3(0.42, 0.03, 0.15))
		leaf.rotation = Vector3(0, i * TAU / 6.0 + 0.5, 0.15)
	var jaws: Array[Node3D] = []
	for side in 2:
		var turned := Node3D.new()
		turned.rotation.y = PI * side
		plant.add_child(turned)
		var jaw := Node3D.new()
		jaw.position.y = 0.08
		jaw.rotation.z = AJAR
		turned.add_child(jaw)
		SpellLooks._part(jaw, SpellLooks._ball(1.0, 12, 6), _skin(Color(0.36, 0.6, 0.2)), Vector3(0.46, 0.0, 0), Vector3(0.48, 0.09, 0.52))
		SpellLooks._part(jaw, SpellLooks._ball(1.0, 12, 6), _skin(Color(0.9, 0.25, 0.42)), Vector3(0.45, 0.05, 0), Vector3(0.39, 0.07, 0.42))
		for i in 7:
			var angle := (i - 3) * 0.42
			var tooth := SpellLooks._part(jaw, SpellLooks._spike(), _skin(Color(0.92, 0.88, 0.7)), Vector3(0.46 + 0.46 * cos(angle), 0.14, 0.5 * sin(angle)), Vector3(0.035, 0.26, 0.035))
			tooth.rotation.z = -0.35
		jaws.append(jaw)
	plant.scale = Vector3.ONE * 0.05
	plant.create_tween().tween_property(plant, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	return jaws


static func _rise(parent: Node3D, where: Vector3, way: Vector3, tall: float, stay: float) -> void:
	var root := Node3D.new()
	root.position = where
	root.quaternion = Quaternion(Vector3.UP, way.normalized())
	root.scale = Vector3(1, 0.02, 1)
	parent.add_child(root)
	SpellLooks._part(root, SpellLooks._spike(), _skin(STALK), Vector3.UP * tall / 2.0, Vector3(0.11, tall, 0.11))
	for i in 3:
		var side := Vector3.RIGHT.rotated(Vector3.UP, i * 2.3)
		var hook := SpellLooks._part(root, SpellLooks._spike(), _skin(PRICKLE), Vector3.UP * tall * (0.25 + 0.2 * i) + side * 0.1, Vector3(0.035, 0.2, 0.035))
		hook.quaternion = Quaternion(Vector3.UP, (side + Vector3.UP * 0.5).normalized())
	if tall > 1.45:
		_rose(root, Vector3.UP * tall * 0.93, 0.13)
	var tween := root.create_tween()
	tween.tween_property(root, "scale:y", 1.0, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(stay)
	tween.tween_property(root, "scale", Vector3(0.4, 0.02, 0.4), 0.25)
	tween.tween_callback(root.queue_free)


static func _rose(root: Node3D, where: Vector3, size: float) -> void:
	SpellLooks._part(root, SpellLooks._ball(), _skin(Color(0.75, 0.08, 0.2)), where, Vector3.ONE * size)
	SpellLooks._part(root, SpellLooks._ball(), _skin(Color(1.0, 0.3, 0.42)), where + Vector3.UP * size * 0.5, Vector3.ONE * size * 0.6)


static func _skin(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.emission_enabled = true  # so it keeps its colour in purple light
	m.emission = color * 0.25
	return m
