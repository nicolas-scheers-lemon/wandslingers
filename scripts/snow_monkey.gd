@tool
class_name SnowMonkey
extends Node3D
## A macaque from the hot springs. It has nowhere to be. Origin at the seat, facing -Z.

var pose := "soak"  # up to its chest in the water, or "sit" on the edge, or "groom" the one next to it
var wears := ""  # "towel", "snow" or "hat"

var _body := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _late := 0.0
var _look := Vector2.ZERO


func _init(how := "soak", on_its_head := "", size := 1.0) -> void:
	pose = how
	wears = on_its_head
	scale = Vector3.ONE * size


func _ready() -> void:
	_late = fposmod(position.x * 3.7 + position.z * 1.9, 9.0)
	var fur := Outfits._hide(Color(0.56, 0.48, 0.38), 0.95, 0)
	var pale := Outfits._hide(Color(0.74, 0.68, 0.58), 0.95, 0)
	var face := Outfits._hide(Color(0.78, 0.26, 0.2), 0.8, 1)
	add_child(_body)
	var spine := [Vector3(0, 0.08, 0.02), Vector3(0, 0.26, 0.03), Vector3(0, 0.48, 0.02), Vector3(0, 0.68, -0.02)]
	var sizes := [Vector2(0.23, 0.2), Vector2(0.295, 0.265), Vector2(0.285, 0.225), Vector2(0.17, 0.15)]
	_put(_body, Hull.loft(spine, sizes, 14), fur, Vector3.ZERO)
	_put(_body, _ball(), pale, Vector3(0, 0.3, -0.06), Vector3.ZERO, Vector3(0.4, 0.5, 0.42))
	_head.position = Vector3(0, 0.78, -0.04)
	_body.add_child(_head)
	_put(_head, _ball(), fur, Vector3(0, 0.03, 0.04), Vector3.ZERO, Vector3(0.46, 0.44, 0.42))
	for i in 11:  # a mane like a dandelion
		var angle := TAU * i / 11.0
		_put(_head, _cone(0.0, 0.08, 0.2), pale if i % 2 else fur, Vector3(sin(angle) * 0.2, 0.02 + cos(angle) * 0.19, -0.02), Vector3(0, 0, -rad_to_deg(angle)))
	_put(_head, _ball(), face, Vector3(0, 0.02, -0.12), Vector3.ZERO, Vector3(0.31, 0.32, 0.22))
	_put(_head, _ball(), face, Vector3(0, -0.07, -0.2), Vector3.ZERO, Vector3(0.19, 0.14, 0.14))
	_put(_head, BoxMesh.new(), Outfits._hide(Color(0.32, 0.08, 0.08), 0.9, 1), Vector3(0, -0.095, -0.265), Vector3(0, 0, 3), Vector3(0.1, 0.012, 0.02))
	for side: float in [-1.0, 1.0]:
		_put(_head, _ball(), _ink(Color(0.92, 0.66, 0.3)), Vector3(0.068 * side, 0.055, -0.2), Vector3.ZERO, Vector3(0.085, 0.08, 0.06))
		_put(_head, _ball(), _ink(Color(0.03, 0.02, 0.02)), Vector3(0.066 * side, 0.055, -0.228), Vector3.ZERO, Vector3(0.045, 0.05, 0.02))
		_lids.append(_put(_head, _ball(), face, Vector3(0.068 * side, 0.058, -0.202), Vector3.ZERO, Vector3(0.1, 0.095, 0.075)))
		_put(_head, _ball(), face, Vector3(0.21 * side, 0.02, 0.0), Vector3.ZERO, Vector3(0.06, 0.12, 0.09))
		_put(_head, BoxMesh.new(), pale, Vector3(0.07 * side, 0.12, -0.205), Vector3(0, 0, 8 * side), Vector3(0.11, 0.03, 0.04))
		var arm := Node3D.new()
		arm.position = Vector3(0.27 * side, 0.55, -0.02)
		_body.add_child(arm)
		_arms.append(arm)
		_put(arm, _cone(0.075, 0.06, 0.42), fur, Vector3(0, -0.19, 0))
		_put(arm, _ball(), Outfits._hide(Color(0.35, 0.2, 0.17), 0.9, 1), Vector3(0, -0.42, 0), Vector3.ZERO, Vector3(0.12, 0.15, 0.1))
		if pose != "soak":
			_put(_body, Hull.loft([Vector3(0.13 * side, 0.12, -0.02), Vector3(0.18 * side, 0.14, -0.24), Vector3(0.215 * side, 0.11, -0.43), Vector3(0.22 * side, -0.02, -0.5), Vector3(0.22 * side, -0.18, -0.52)],
				[Vector2(0.12, 0.13), Vector2(0.115, 0.12), Vector2(0.085, 0.085), Vector2(0.068, 0.07), Vector2(0.05, 0.05)], 10), fur, Vector3.ZERO)
			_put(_body, _ball(), Outfits._hide(Color(0.35, 0.2, 0.17), 0.9, 1), Vector3(0.22 * side, -0.2, -0.54), Vector3.ZERO, Vector3(0.13, 0.09, 0.24))
	match wears:
		"towel":
			for i in 3:
				_put(_head, BoxMesh.new(), Outfits._hide(Color(0.85, 0.88, 0.92), 1.0, 3), Vector3(0, 0.25 + i * 0.045, 0.02), Vector3(0, 4 - i * 6, 2), Vector3(0.3, 0.045, 0.2))
			_put(_head, BoxMesh.new(), Outfits._hide(Color(0.25, 0.4, 0.65), 1.0, 3), Vector3(0, 0.345, 0.02), Vector3(0, -8, 2), Vector3(0.31, 0.015, 0.05))
		"snow":
			_put(_head, _ball(), _ink(Color(0.88, 0.94, 1.0), 0.1), Vector3(0, 0.2, 0.03), Vector3.ZERO, Vector3(0.4, 0.18, 0.36))
			for side: float in [-1.0, 1.0]:
				_put(_body, _ball(), _ink(Color(0.88, 0.94, 1.0), 0.1), Vector3(0.22 * side, 0.66, 0.05), Vector3.ZERO, Vector3(0.24, 0.1, 0.24))
		"hat":  # a straw one
			_put(_head, _cone(0.02, 0.42, 0.24, 10), Outfits._hide(Color(0.72, 0.56, 0.28), 1.0, 0), Vector3(0, 0.27, 0.02), Vector3(-5, 0, 4))


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_visible_in_tree():
		return
	var now := Time.get_ticks_msec() / 1000.0 + _late
	_body.position.y = 0.02 * sin(now * 1.1)
	_body.rotation.x = 0.03 * sin(now * 1.1)
	var eye := get_viewport().get_camera_3d()
	var want := Vector2(0.3 * sin(now * 0.31), 0.12 * sin(now * 0.23))
	var shut := fmod(now, 11.0) < 7.5
	if eye:  # it looks up when somebody comes by, for as long as that is interesting
		var way := global_transform.affine_inverse() * eye.global_position
		if way.length() < 7.0 / scale.x and fmod(now, 17.0) < 6.0:
			want = Vector2(clampf(atan2(-way.x, -way.z), -1.2, 1.2), 0.0)
			shut = fmod(now, 3.7) < 0.2
	_look = _look.lerp(want, minf(1.0, delta * 2.0))
	_head.rotation = Vector3(_look.y - (0.12 if shut else 0.0), _look.x, 0.07 * sin(now * 0.4))
	for lid in _lids:
		lid.scale.y = lerpf(lid.scale.y, 0.095 if shut else 0.02, minf(1.0, delta * 7.0))
		lid.position.y = 0.058 if shut else 0.09
	match pose:
		"soak":
			for i in 2:
				_arms[i].rotation = Vector3(0.75 + 0.08 * sin(now * 0.8 + i), 0, (0.35 if i else -0.35))
		"sit":
			for i in 2:
				_arms[i].rotation = Vector3(0.55, 0, (-0.12 if i else 0.12))
			if fmod(now, 13.0) < 2.2:  # an itch
				_arms[1].rotation = Vector3(2.3 + 0.2 * sin(now * 22.0), 0, -0.4)
		"groom":
			for i in 2:
				_arms[i].rotation = Vector3(1.45 + 0.16 * sin(now * 7.0 + i * 2.0), 0, (-0.2 if i else 0.2))


func _ball() -> SphereMesh:
	return PestLook._ball()


func _cone(top: float, bottom: float, height: float, sides := 7) -> CylinderMesh:
	return PestLook._cone(top, bottom, height, sides)


func _ink(color: Color, glow := 0.0) -> StandardMaterial3D:
	return PestLook._plain(color, glow)


func _put(parent: Node3D, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)
	return m
