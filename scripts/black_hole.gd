class_name BlackHole
extends Node3D
## Looks only: a ball of nothing with light spiralling into it. What it does is in item_rules.gd.

const GLOW := Color(0.62, 0.3, 1.0)

var _rings: Array[MeshInstance3D] = []


func _ready() -> void:
	var core := _add(_ball(), Vector3.ONE)
	core.material_override = Effects.glow(Color.BLACK)
	var rim := _add(_ball(), Vector3.ONE * 1.1)
	var halo := Effects.glow(Color(1.0, 0.6, 0.25))
	halo.cull_mode = BaseMaterial3D.CULL_FRONT  # only the edge shows from behind the ball
	rim.material_override = halo
	for i in 2:
		var disc := _add(PlaneMesh.new(), Vector3.ONE * (2.6 - i * 0.5))
		var swirl := ShaderMaterial.new()
		swirl.shader = preload("res://shaders/accretion.gdshader")
		swirl.set_shader_parameter("color", GLOW if i == 0 else Color(1.0, 0.45, 0.2))
		disc.material_override = swirl
		disc.rotation_degrees = Vector3(14 + i * 9, 0, 10 - i * 26)
		_rings.append(disc)


func _process(delta: float) -> void:
	for i in _rings.size():
		_rings[i].rotate_y(delta * (0.5 + i * 0.4))


func _add(mesh: Mesh, size: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.scale = size
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _ball() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 18
	mesh.rings = 9
	return mesh
