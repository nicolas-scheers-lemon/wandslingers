@tool
class_name NightBell
extends Node3D
## A bell on a crooked post. At home it starts the Night Shift; out there it means you are ready for the next wave.

const CLAPPER := Vector3(0.62, 2.02, 0)  # where it hangs
const BEAT := 1.4  # seconds there and back, for a bell of this size; it tolls to the same beat
const PULL := 2.9  # how hard the rope is pulled

var _bell := Node3D.new()
var _clapper := Node3D.new()
var _rope: Array[Node3D] = []  # each hangs from the one before
var _bends: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _angle := 0.0
var _speed := 0.0


func _ready() -> void:
	var wood := _skin(Color(0.24, 0.16, 0.14))
	var iron := _skin(Color(0.12, 0.11, 0.15))
	var brass := _skin(Color(0.62, 0.42, 0.16))
	_put(self, _cone(0.09, 0.14, 2.6), wood, Vector3(0, 1.3, 0), Vector3(0, 0, 3))
	_put(self, _cone(0.07, 0.08, 1.1), wood, Vector3(0.36, 2.52, 0), Vector3(0, 0, 84))
	_put(self, _cone(0.04, 0.05, 0.7), wood, Vector3(0.22, 2.2, 0), Vector3(0, 0, -42))
	for i in 5:
		var stone := SphereMesh.new()
		stone.radial_segments = 6
		stone.rings = 3
		_put(self, stone, _skin(Color(0.3, 0.32, 0.36)), Vector3(sin(i * 1.26) * 0.22, 0.05, cos(i * 1.26) * 0.22), Vector3(0, i * 50, 0), Vector3(0.34, 0.26, 0.3))
	_bell.position = Vector3(CLAPPER.x, 2.5, 0)
	add_child(_bell)
	_put(_bell, _cone(0.015, 0.015, 0.2, 4), iron, Vector3(0, -0.08, 0))
	_put(_bell, _cone(0.07, 0.17, 0.2, 10), brass, Vector3(0, -0.24, 0))
	_put(_bell, _cone(0.17, 0.2, 0.2, 10), brass, Vector3(0, -0.43, 0))
	_put(_bell, _cone(0.2, 0.3, 0.1, 10), brass, Vector3(0, -0.57, 0))
	var ball := SphereMesh.new()
	ball.radial_segments = 8
	ball.rings = 4
	_clapper.position.y = -0.3
	_bell.add_child(_clapper)
	_put(_clapper, _cone(0.015, 0.015, 0.34, 4), iron, Vector3(0, -0.17, 0))
	_put(_clapper, ball, iron, Vector3(0, -0.36, 0), Vector3.ZERO, Vector3.ONE * 0.13)
	var from := _clapper
	for i in 4:
		var piece := Node3D.new()
		piece.position.y = -0.2 if i else -0.38
		from.add_child(piece)
		_put(piece, _cone(0.012, 0.012, 0.21, 4), _skin(Color(0.55, 0.42, 0.25)), Vector3(0, -0.1, 0))
		_rope.append(piece)
		from = piece
	_put(from, ball, _skin(Color(0.6, 0.15, 0.15)), Vector3(0, -0.24, 0), Vector3.ZERO, Vector3(0.12, 0.17, 0.12))
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.16
	shape.shape.height = 2.6
	shape.position.y = 1.3
	body.add_child(shape)
	add_child(body)


## Swings; the sound is up to whoever rang it.
func ring() -> void:
	_speed = -PULL if _speed < 0.0 else PULL  # along with the swing it has


func _process(delta: float) -> void:
	if absf(_speed) + absf(_angle) < 0.002:
		return
	# A pendulum, across the beam it hangs from. The clapper and the rope come after.
	delta = minf(delta, 0.05)
	_speed -= (_angle * pow(TAU / BEAT, 2.0) + _speed * 0.55) * delta
	_angle += _speed * delta
	_bell.rotation.x = _angle
	_clapper.rotation.x = clampf(-_speed * 0.16, -0.34, 0.34)
	var above := _angle + _clapper.rotation.x
	for i in _rope.size():
		_bends[i] = lerpf(_bends[i], above * 0.7, minf(1.0, delta * 9.0))
		_rope[i].rotation.x = _bends[i] - above
		above = _bends[i]


func _skin(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m


func _cone(top: float, bottom: float, height: float, sides := 7) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


func _put(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
