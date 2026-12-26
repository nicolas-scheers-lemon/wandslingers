class_name Effects
## Small throwaway visuals, all made in code.

static func glow(color: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color * 1.6, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func _particles(color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = glow(color)
	p.mesh = mesh
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0))
	p.scale_amount_curve = shrink
	return p


static func trail(color: Color) -> CPUParticles3D:
	var p := _particles(color, 0.12)
	p.amount = 40
	p.lifetime = 0.4
	p.spread = 180.0
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	return p


## A little puff behind a running foot.
static func dust(parent: Node3D, where: Vector3, motion: Vector3, icy := false) -> void:
	var p := _particles(Color(0.45, 0.6, 0.65) if icy else Color(0.3, 0.26, 0.42), 0.05)
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 5
	p.lifetime = 0.35
	p.direction = Vector3.UP - motion * 0.12
	p.spread = 35.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0, -2, 0)
	parent.add_child(p)
	p.global_position = where + Vector3.UP * 0.05
	p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(0.6)


static func burst(parent: Node3D, where: Vector3, color: Color, radius: float) -> void:
	var p := _particles(color, 0.1)
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 40
	p.lifetime = 0.6
	p.spread = 180.0
	p.initial_velocity_min = radius * 1.5
	p.initial_velocity_max = radius * 4.0
	p.gravity = Vector3(0, -5, 0)
	parent.add_child(p)
	p.global_position = where
	p.emitting = true
	var flash := MeshInstance3D.new()
	flash.mesh = SphereMesh.new()
	var material := glow(color, 0.5)
	flash.material_override = material
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flash)
	flash.global_position = where
	flash.scale = Vector3.ONE * 0.2
	var tween := flash.create_tween().set_parallel()
	tween.tween_property(flash, "scale", Vector3.ONE * radius * 2.0, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.3)
	tween.chain().tween_callback(flash.queue_free)
	p.create_tween().tween_callback(p.queue_free).set_delay(1.0)


## Coins jump out of you, then drop into your purse.
static func coins(parent: Node3D, where: Vector3, count: int) -> void:
	var p := CPUParticles3D.new()
	var coin := CylinderMesh.new()
	coin.top_radius = 0.09
	coin.bottom_radius = 0.09
	coin.height = 0.03
	coin.radial_segments = 8
	coin.material = glow(Color(0.75, 0.5, 0.1))
	p.mesh = coin
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = clampi(count, 1, 24)
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 28.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 4.6
	p.angle_max = 360.0
	p.gravity = Vector3(0, -9, 0)
	parent.add_child(p)
	p.global_position = where
	p.emitting = true
	p.create_tween().tween_callback(p.queue_free).set_delay(1.4)


## A ring racing outwards along the ground.
static func shockwave(parent: Node3D, where: Vector3, color: Color, radius: float) -> void:
	for i in 3:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.9
		mesh.outer_radius = 1.0
		ring.mesh = mesh
		var material := glow(color, 0.8)
		ring.material_override = material
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(ring)
		ring.global_position = where + Vector3.UP * 0.12
		ring.scale = Vector3(0.1, 1.5, 0.1)
		var time := 0.4 + i * 0.12
		var tween := ring.create_tween().set_parallel()
		tween.tween_property(ring, "scale", Vector3(radius, 1.5, radius), time)
		tween.tween_property(material, "albedo_color:a", 0.0, time)
		tween.chain().tween_callback(ring.queue_free)
	for i in 10:
		dust(parent, where + Vector3(sin(i * 0.63), 0, cos(i * 0.63)) * radius * 0.5, Vector3.ZERO)


static func bolt(parent: Node3D, from: Vector3, to: Vector3, color: Color) -> void:
	var mesh := ImmediateMesh.new()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := glow(color, 0.95)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	node.material_override = material
	parent.add_child(node)
	var points: Array[Vector3] = [from]
	var steps := maxi(4, int(from.distance_to(to)))
	for i in range(1, steps):
		points.append(from.lerp(to, float(i) / steps) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.3)
	points.append(to)
	# Two crossed ribbons, so the bolt has width from any angle.
	for side: Vector3 in [Vector3.UP * 0.06, (to - from).cross(Vector3.UP).normalized() * 0.06]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in points:
			mesh.surface_add_vertex(p + side)
			mesh.surface_add_vertex(p - side)
		mesh.surface_end()
	var tween := node.create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.35)
	tween.tween_callback(node.queue_free)


## A flat ribbon along the shape, readable from the side it faces (+Z).
static func glyph(points: PackedVector2Array, color: Color, size: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var ink := glow(color)
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ink)
	for i in range(1, points.size()):
		var a := Vector3(points[i - 1].x - 0.5, 0.5 - points[i - 1].y, 0) * size
		var b := Vector3(points[i].x - 0.5, 0.5 - points[i].y, 0) * size
		var along := (b - a).normalized() * 0.037 * size
		var side := Vector3(-along.y, along.x, 0)
		a -= along
		b += along
		for corner: Vector3 in [a + side, b + side, b - side, a + side, b - side, a - side]:
			mesh.surface_add_vertex(corner)
	mesh.surface_end()
	return mesh
