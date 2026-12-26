class_name Pot
extends StaticBody3D
## A clay pot, or a pumpkin. Any attack that lands on it, or close by, breaks it.

const COLORS: Array[Color] = [Color(0.62, 0.34, 0.22), Color(0.3, 0.42, 0.5), Color(0.55, 0.45, 0.28)]

const ORANGE := Color(0.95, 0.45, 0.1)

var kind := 0
var pumpkin := false


func _ready() -> void:
	collision_mask = 0
	add_to_group("pots")
	var size := 0.85 + 0.15 * (kind % 3)
	rotation.y = kind
	var clay := StandardMaterial3D.new()
	clay.albedo_color = COLORS[kind % COLORS.size()]
	clay.roughness = 0.8
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.85, 0.75, 0.5)
	if pumpkin:
		_grow(size)
		return
	# bottom radius, top radius, height, middle
	for part: Array in [[0.2, 0.36, 0.3, 0.15, clay], [0.36, 0.36, 0.1, 0.35, band], [0.36, 0.18, 0.24, 0.52, clay], [0.18, 0.25, 0.12, 0.7, clay]]:
		var m := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = part[0] * size
		mesh.top_radius = part[1] * size
		mesh.height = part[2] * size
		mesh.radial_segments = 9
		m.mesh = mesh
		m.material_override = part[4]
		m.position.y = part[3] * size
		add_child(m)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.34 * size
	shape.shape.height = 0.76 * size
	shape.position.y = 0.38 * size
	add_child(shape)


func _grow(size: float) -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = ORANGE
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.2, 0.4, 0.18)
	for i in 7:
		var rib := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radial_segments = 8
		ball.rings = 5
		rib.mesh = ball
		rib.material_override = skin
		rib.scale = Vector3(0.44, 0.62, 0.44) * size
		rib.position = Vector3(sin(TAU * i / 7.0) * 0.23, 0.3, cos(TAU * i / 7.0) * 0.23) * size
		add_child(rib)
	var stalk := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.04
	stick.bottom_radius = 0.08
	stick.height = 0.25
	stick.radial_segments = 5
	stalk.mesh = stick
	stalk.material_override = green
	stalk.position.y = 0.66 * size
	stalk.rotation.z = 0.3
	add_child(stalk)
	var shape := CollisionShape3D.new()
	shape.shape = CylinderShape3D.new()
	shape.shape.radius = 0.4 * size
	shape.shape.height = 0.6 * size
	shape.position.y = 0.3 * size
	add_child(shape)


## Leaves shards behind that roll away and shrink.
func shatter(parent: Node3D) -> void:
	for i in 9:
		var shard := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.24, 0.2, 0.05) * randf_range(0.6, 1.2)
		shard.mesh = mesh
		var clay := StandardMaterial3D.new()
		clay.albedo_color = (ORANGE if pumpkin else COLORS[kind % COLORS.size()]).darkened(randf() * 0.3)
		shard.material_override = clay
		parent.add_child(shard)
		var angle := TAU * i / 9.0
		var from := global_position + Vector3(sin(angle) * 0.2, randf_range(0.2, 0.6), cos(angle) * 0.2)
		var to := global_position + Vector3(sin(angle), 0, cos(angle)) * randf_range(0.6, 1.3) + Vector3.UP * 0.04
		shard.global_position = from
		var tween := shard.create_tween()
		tween.set_parallel()
		tween.tween_property(shard, "global_position:x", to.x, 0.4)
		tween.tween_property(shard, "global_position:z", to.z, 0.4)
		tween.tween_property(shard, "global_position:y", to.y, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(shard, "rotation", Vector3(PI / 2.0, randf() * TAU, 0), 0.4)
		tween.chain().tween_property(shard, "scale", Vector3.ONE * 0.01, 0.5).set_delay(2.5)
		tween.chain().tween_callback(shard.queue_free)
