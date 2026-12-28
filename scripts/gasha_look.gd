class_name GashaLook
extends PestLook
## The Gashadokuro to look at: a skull like a house, a cage of ribs down into the mist, and two loose hands. The origin is its
## chin, and it looks along -Z, at you. Where its hands are comes from gasha.gd. When they are gone the skull sheds the
## rest and goes on alone.

const BONE := Color(0.84, 0.78, 0.64)
const BIG := 1.9
const ALONE := 1.3  # the skull when it comes to you
const DEEP := 44.0  # it climbs up from there

var _jaw: Node3D
var _fires: Array[StandardMaterial3D] = []
var _sockets: Array[OmniLight3D] = []
var _limbs: Array[Dictionary] = []
var _cracks: Array[MeshInstance3D] = []
var _age := 0.0
var _alone := false
var _soul := _plain(Color(0.35, 0.75, 1.0), 1.5)  # what holds a hand together
var _bone := _hide(BONE, 2)
var _old := _hide(BONE.darkened(0.35), 2)
var _gristle := _hide(BONE.darkened(0.12), 2)
var _dark := _plain(Color(0.02, 0.02, 0.04))


func _init(what: String, luck: int) -> void:
	kind = what
	_luck.seed = luck
	add_child(_body)
	_body.position.y = -DEEP
	_body.scale = Vector3.ONE * BIG
	_head = _pivot(_body, Vector3(0, 1.4, 0.4))
	_part(_head, _smooth(), _bone, Vector3(0, 2.05, 0.35), Vector3.ZERO, Vector3(5.1, 4.5, 5.5))
	_part(_head, _smooth(), _bone, Vector3(0, 0.75, -1.2), Vector3.ZERO, Vector3(3.5, 2.5, 2.7))
	for side: float in [-1.0, 1.0]:
		_part(_head, _smooth(), _bone, Vector3(1.0 * side, 2.2, -1.75), Vector3(0, 0, -10 * side), Vector3(2.0, 0.8, 1.3))  # brows
		_part(_head, _smooth(), _bone, Vector3(1.6 * side, 0.6, -1.35), Vector3(0, 24 * side, 0), Vector3(1.1, 0.85, 1.7))
		_part(_head, _smooth(), _dark, Vector3(0.98 * side, 1.42, -1.9), Vector3(0, 0, -14 * side), Vector3(1.45, 1.35, 1.3))
		var fire := _plain(Color(0.35, 0.7, 1.0), 2.4)
		_eyes.append(_part(_head, _ball(), fire, Vector3(0.95 * side, 1.4, -2.46), Vector3.ZERO, Vector3.ONE * 0.5))
		_fires.append(fire)
		_part(_head, _cone(0.0, 0.2, 0.55, 4), _dark, Vector3(0.17 * side, 0.55, -2.5), Vector3(-6, 0, 12 * side))
		_part(_head, _smooth(), _old, Vector3(2.25 * side, 1.3, 0.3), Vector3.ZERO, Vector3(0.7, 1.7, 1.9))
		var light := OmniLight3D.new()
		light.light_color = Color(0.4, 0.7, 1.0)
		light.light_energy = 2.5
		light.omni_range = 11.0
		light.position = Vector3(1.0 * side, 1.4, -3.4)
		_head.add_child(light)
		_sockets.append(light)
	_teeth(_head, -0.42, 1.0)
	_jaw = _pivot(_head, Vector3(0, -0.1, 0.4))
	_part(_jaw, BoxMesh.new(), _bone, Vector3(0, -1.0, -2.1), Vector3(8, 0, 0), Vector3(2.2, 0.7, 0.9))
	for side: float in [-1.0, 1.0]:
		_part(_jaw, BoxMesh.new(), _bone, Vector3(1.35 * side, -0.85, -1.0), Vector3(14, 20 * side, 0), Vector3(0.45, 0.65, 2.4))
		_part(_jaw, BoxMesh.new(), _old, Vector3(1.75 * side, -0.1, 0.1), Vector3(0, 0, 4 * side), Vector3(0.4, 1.9, 0.75))
	_teeth(_jaw, -0.5, -1.0)
	for i in 14:  # shows how much of it is left
		var turn := _luck.randf_range(-1.9, 1.9)
		var up := _luck.randf_range(0.15, 1.2)
		var way := Vector3(sin(turn) * cos(up), sin(up), -cos(turn) * cos(up))
		var crack := _part(_head, BoxMesh.new(), _plain(Color(0.35, 0.75, 1.0), 2.0), Vector3(0, 2.05, 0.35) + way * Vector3(2.53, 2.23, 2.73), Vector3.ZERO)
		crack.basis = Basis.looking_at(way, Vector3(0.2, 1, 0.1).normalized()) * Basis(Vector3.BACK, _luck.randf() * TAU) * Basis.from_scale(Vector3(0.09, _luck.randf_range(0.7, 1.7), 0.12))
		crack.hide()
		_cracks.append(crack)
	_build_chest()
	_light = OmniLight3D.new()  # the towers shine on it from below
	_light.light_color = Color(0.75, 0.8, 1.0)
	_light.light_energy = 3.0
	_light.omni_range = 17.0
	_light.position = Vector3(0, 1.2, -7.0)
	_body.add_child(_light)
	for i in 2:
		_limbs.append(_build_hand(-1.0 if i == 0 else 1.0))


## Spine, breastbone, and between them ten pairs of ribs: out from the spine, down as they come round, and up again to the
## front where they are gristle. The lowest two pairs never get there. A fire burns where the heart was.
func _build_chest() -> void:
	const BACK := 2.3
	const FRONT := -2.5
	for i in 19:  # bent as a back is: in at the neck, out behind the ribs, in again below
		var y := 0.9 - i * 0.78
		var z := BACK - 0.9 * exp(-pow((y - 0.6) / 1.6, 2.0)) - 0.8 * smoothstep(-9.0, -13.5, y)
		var size := 0.75 + 0.025 * i
		_part(_body, _cone(0.42 * size, 0.5 * size, 0.6, 8), _bone, Vector3(0, y, z))
		_part(_body, _cone(0.3 * size, 0.3 * size, 0.2, 8), _dark, Vector3(0, y - 0.39, z))
		_part(_body, _cone(0.05, 0.17, 1.0, 5), _old, Vector3(0, y - 0.2, z + 0.65), Vector3(118, 0, 0))
		for side: float in [-1.0, 1.0]:
			_part(_body, _cone(0.05, 0.13, 0.75, 5), _old, Vector3(0.55 * side * size, y, z + 0.2), Vector3(0, -25 * side, -84 * side))
	var wide: Array[float] = [2.0, 2.85, 3.4, 3.75, 3.95, 4.05, 4.0, 3.8, 3.4, 2.9]
	for i in 10:
		var top := -0.75 - i * 0.92
		var ends := 1.0 if i < 8 else 0.72 if i == 8 else 0.55
		var sinks := 1.5 + 0.13 * i  # how much lower it is at its lowest
		var meets := -1.35 - 0.62 * minf(i, 6.0)  # where it reaches the breastbone
		for side: float in [-1.0, 1.0]:
			var rib := PackedVector3Array()
			var gristle := PackedVector3Array()
			for k in 23:
				var u: float = k / 22.0 * ends
				var turn := lerpf(0.1, PI - 0.12, u)
				var way := Vector3(side * wide[i] * pow(sin(turn), 0.72), 0.0, (BACK + FRONT) * 0.5 + 0.15 + cos(turn) * (BACK - FRONT) * 0.5)
				var y := top - sinks * smoothstep(0.0, 0.74, u)
				if u > 0.74:
					y = lerpf(y, meets, smoothstep(0.74, 1.0, u))
				way.y = y
				if u <= 0.78:
					rib.append(way)
				if u >= 0.74:
					gristle.append(way)
			_part(_body, _bent(rib, 0.19 - 0.004 * i, 0.3, ends < 1.0), _bone, Vector3.ZERO)
			if gristle.size() > 1:
				_part(_body, _bent(gristle, 0.14, 0.23, false), _gristle, Vector3.ZERO)
	# The breastbone: a shield, a sword and its point
	_part(_body, _cone(0.62, 0.42, 1.1, 6), _bone, Vector3(0, -0.95, FRONT - 0.02), Vector3(-6, 0, 0), Vector3(1.25, 1, 0.42))
	_part(_body, _cone(0.4, 0.5, 3.5, 6), _bone, Vector3(0, -3.2, FRONT + 0.05), Vector3(-2, 0, 0), Vector3(1, 1, 0.42))
	_part(_body, _cone(0.3, 0.03, 1.0, 5), _old, Vector3(0, -5.4, FRONT + 0.1), Vector3(4, 0, 0), Vector3(1, 1, 0.5))
	for side: float in [-1.0, 1.0]:
		var collar := PackedVector3Array()
		for k in 13:
			var u := k / 12.0
			collar.append(Vector3(side * lerpf(0.4, 4.75, u), -0.55 + 0.75 * u + 0.12 * sin(u * PI), FRONT - 0.1 + 2.3 * u * u - 0.55 * sin(u * TAU) * 0.6))
		_part(_body, _bent(collar, 0.24, 0.24, false), _bone, Vector3.ZERO)
		# Shoulder: a blade behind the ribs, its ridge, and an arm that ends in a splinter
		var blade := PrismMesh.new()
		_part(_body, blade, _old, Vector3(3.55 * side, -2.1, 1.95), Vector3(8, 32 * side, 180 - 12 * side), Vector3(2.7, 3.9, 0.22))
		_part(_body, _cone(0.14, 0.24, 3.0, 5), _bone, Vector3(3.7 * side, -0.55, 1.6), Vector3(0, 40 * side, 72 * side))
		_part(_body, _smooth(), _bone, Vector3(4.95 * side, 0.0, -0.2), Vector3.ZERO, Vector3(1.45, 1.35, 1.45))
		_part(_body, _cone(0.42, 0.3, 1.9, 7), _bone, Vector3(5.35 * side, -1.15, -0.2), Vector3(0, 0, 14 * side))
		for k in 3:
			_part(_body, _cone(0.16, 0.0, 0.8, 4), _bone, Vector3(5.6 * side + (k - 1) * 0.16, -2.3, -0.2 + 0.14 * (k % 2)), Vector3(8 * (k - 1), 0, (10 + 9 * (k - 1)) * side))
	var heart := SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), [Color(0.8, 0.95, 1.0), Color(0.3, 0.65, 1.0), Color(0.1, 0.2, 0.7)], 40, 1.0, 1.0, 1.0, 2.6, Vector3(0, 3.0, 0)), 0.7, 20.0)
	heart.position = Vector3(0, -4.6, 0)
	_body.add_child(heart)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.35, 0.65, 1.0)
	glow.light_energy = 3.0
	glow.omni_range = 11.0
	glow.position = Vector3(0, -3.6, 0)
	_body.add_child(glow)


## A bone along a line, flat like a rib: "thin" one way and "tall" the other. It ends in a point if you like.
static func _bent(line: PackedVector3Array, thin: float, tall: float, pointed: bool) -> ArrayMesh:
	const SIDES := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in line.size():
		var along := (line[mini(k + 1, line.size() - 1)] - line[maxi(k - 1, 0)]).normalized()
		var out := along.cross(Vector3.UP).normalized()
		var up := out.cross(along)
		var size := 1.0 - (0.85 * pow(k / float(line.size() - 1), 4.0) if pointed else 0.0)
		for s in SIDES:
			var turn := TAU * s / SIDES
			var way := out * cos(turn) * thin + up * sin(turn) * tall
			st.set_normal((out * cos(turn) / thin + up * sin(turn) / tall).normalized())
			st.set_uv(Vector2(s / float(SIDES), k * 0.2))
			st.add_vertex(line[k] + way * size)
	for k in line.size() - 1:
		for s in SIDES:
			var a := k * SIDES + s
			var b := k * SIDES + (s + 1) % SIDES
			for v: int in [a, b, a + SIDES, b, b + SIDES, a + SIDES]:
				st.add_index(v)
	return st.commit()


static func _smooth() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 14
	m.rings = 8
	return m


func _teeth(parent: Node3D, high: float, way: float) -> void:
	for i in 9:
		var x := (i - 4) * 0.31
		if i == 6 and way < 0.0:
			continue  # lost that one in some war
		_part(parent, _cone(0.1, 0.16, 0.62, 5) if way > 0.0 else _cone(0.16, 0.1, 0.56, 5), _plain(Color(0.9, 0.85, 0.68), 0.12), Vector3(x, high, -2.5 + 0.085 * (i - 4) * (i - 4) * 0.8), Vector3(180 if way > 0.0 else 0, 0, 0), Vector3(1.15, 1, 0.9))


func _build_hand(side: float) -> Dictionary:
	var root := _pivot(self, Vector3.ZERO)
	root.top_level = true
	var it := {"root": root, "fingers": [], "cracks": [], "shake": 0.0}
	_part(root, _smooth(), _bone, Vector3(0, 0, 0.95), Vector3.ZERO, Vector3(1.9, 0.75, 1.25))
	for i in 4:  # the palm
		_part(root, _cone(0.16, 0.2, 1.0, 6), _bone, Vector3((i - 1.5) * 0.44, 0, 0.55), Vector3(-90, (i - 1.5) * -9.0, 0))
	for k: float in [-1.0, 1.0]:  # broken off below the elbow
		_part(root, _cone(0.2, 0.26, 0.9 + 0.25 * k, 6), _bone, Vector3(0.34 * k, 0.05, 1.85 + 0.1 * k), Vector3(90, 0, 0))
	var fire := SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), [Color(0.8, 0.95, 1.0), Color(0.3, 0.65, 1.0), Color(0.1, 0.2, 0.7)], 26, 0.7, 0.34, 0.6, 1.8, Vector3(0, 2.2, 0)), 0.35, 20.0)
	fire.position = Vector3(0, 0, 2.3)
	root.add_child(fire)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 0.7, 1.0)
	light.light_energy = 2.2
	light.omni_range = 5.0
	light.position = Vector3(0, 1.0, 1.4)
	root.add_child(light)
	for i in 5:
		var thumb := i == 4
		var spread := (i - 1.5) * 0.5
		var last := _pivot(root, Vector3(spread, 0, 0.1) if not thumb else Vector3(-1.0 * side, 0, 0.8), Vector3(0, -spread * 18.0 if not thumb else 55.0 * side, 0))
		var bones := []
		for k in 4 if not thumb else 3:
			var long: float = [1.05, 0.95, 0.72, 0.55][k] * (0.88 if i in [0, 3] else 1.0)
			var joint := last if k == 0 else _pivot(last, Vector3(0, 0, -bones[-1][1]))
			_part(joint, _cone(0.05 if k == (2 if thumb else 3) else 0.14, 0.19, long, 6), _bone, Vector3(0, 0, -long / 2.0), Vector3(-90, 0, 0))
			_part(joint, _ball(), _soul, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.4)
			bones.append([joint, long])
			last = joint
		it.fingers.append(bones)
	for i in 9:
		var crack := _part(root, BoxMesh.new(), _plain(Color(0.35, 0.75, 1.0), 2.2), Vector3(_luck.randf_range(-0.75, 0.75), 0.33, _luck.randf_range(0.3, 1.5)), Vector3(0, _luck.randf() * 180.0, 0), Vector3(0.08, 0.16, _luck.randf_range(0.4, 0.9)))
		crack.hide()
		it.cracks.append(crack)
	return it


## Every frame, from gasha.gd.
func hand(i: int, palm: Vector3, what: String, turned: Basis) -> void:
	var it := _limbs[i]
	var root: Node3D = it.root
	var side := -1.0 if i == 0 else 1.0
	var t := _age + i * 1.7
	var face := turned * Basis(Vector3.UP, PI)  # the fingers point at you
	var curl := 0.35
	var each := 0.0
	match what:
		"hover":
			face = face * Basis(Vector3.RIGHT, 0.45)
			curl = -0.2 + 0.1 * sin(_age * 9.0)
		"slam": curl = -0.1
		"stuck": curl = 0.16
		"reach", "sweep":
			face = face * Basis(Vector3.BACK, 0.12 * side)
			curl = 0.24
			each = 0.12
		_:  # it cannot wait
			face = face * Basis(Vector3.RIGHT, 0.5 + 0.12 * sin(t * 1.1)) * Basis(Vector3.BACK, 0.25 * side + 0.15 * sin(t * 0.9))
			curl = 0.3
			each = 0.28
	it.shake = maxf(0.0, it.shake - 0.05)
	palm += Vector3.UP * _body.position.y * float(not _alone) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.18 * float(it.shake)
	root.global_transform = Transform3D(root.global_basis.orthonormalized().slerp(face.orthonormalized(), 0.2) * Basis.from_scale(Vector3.ONE * 1.5), palm)
	for f in 5:
		var bones: Array = it.fingers[f]
		for k in bones.size():
			var joint: Node3D = bones[k][0]
			joint.rotation.x = lerpf(joint.rotation.x, -(curl + each * sin(t * 3.0 - f * 0.8)) * (0.6 if k == 0 else 1.0), 0.2)


func wound_hand(i: int, left: float) -> void:
	var it := _limbs[i]
	it.shake = 1.0
	for k in it.cracks.size():
		it.cracks[k].visible = (1.0 - left) * it.cracks.size() > k + 0.3


## All its bones go their own way.
func break_hand(i: int) -> void:
	var root: Node3D = _limbs[i].root
	var parts := root.get_children()
	for bones: Array in _limbs[i].fingers:
		for k in range(1, bones.size()):
			parts.append(bones[k][0])
	_scatter(parts, 7.0)
	get_tree().create_timer(2.2).timeout.connect(root.queue_free)


## Up and out a little, and then down into the mist.
func _scatter(parts: Array, wide: float) -> void:
	for part: Node3D in parts:
		var from := part.global_position
		part.top_level = true
		var way := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * wide
		var up := randf_range(1.0, 4.5)
		var spin := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized()
		var stood := part.global_basis
		var tween := part.create_tween()
		tween.tween_method(func(t: float) -> void: part.global_transform = Transform3D(Basis(spin, t * 4.0) * stood, from + way * t + Vector3.UP * (up * 4.0 * t - 14.0 * t * t)), 0.0, 2.0, 2.0)


## Off with the neck and everything below it.
func shed() -> void:
	_alone = true
	for part: Node3D in _body.get_children():
		if part != _head and part != _light:
			var tween := part.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			part.top_level = true
			tween.tween_interval(_luck.randf_range(0.2, 0.9))
			tween.tween_property(part, "global_position", part.global_position + Vector3(_luck.randf_range(-3, 3), -DEEP, _luck.randf_range(-3, 3)), 2.0)
			tween.tween_callback(part.queue_free)


func move(delta: float, _speed: float) -> void:
	_since += delta
	_age += delta
	_flinch = maxf(0.0, _flinch - delta * 4.0)
	var quick := 1.0 - exp(-delta * 9.0)
	_body.position.y = 0.0 if _alone else -DEEP * (1.0 - smoothstep(0.0, 2.6, _age)) + 0.18 * sin(_age * 0.9)
	if _alone:
		_body.scale = _body.scale.lerp(Vector3.ONE * ALONE, 1.0 - exp(-delta * 1.6))
	var wound := clampf((hurt - 0.5) * 2.0, 0.0, 1.0)  # the first half was its hands
	var open := 0.08 + 0.05 * sin(_age * 1.7)
	var tilt := Vector3(0.05 * sin(_age * 0.7), 0.14 * sin(_age * 0.53), 0.06 * sin(_age * 0.9))
	match doing:
		"raise": tilt.x -= 0.2
		"fall", "stuck": tilt.x += 0.22 * exp(-_since * 1.4)
		"reach", "sweep": tilt.y += 0.3 * sin(_since * 2.0)
		"breath":
			open = 0.62 + 0.05 * sin(_age * 21.0)
			tilt.x -= 0.12
		"rage", "loose":
			open = 0.7 + 0.06 * sin(_age * 26.0)
			tilt = Vector3(0.3, 0.16 * sin(_since * 9.0), 0.1 * sin(_since * 13.0))
		"loom":  # look up: teeth
			open = 0.8
			tilt.x = -0.45
		"dive":
			open = 0.9
			tilt.x = -0.2
			quick = 1.0 - exp(-delta * 20.0)
		"dazed":
			open = 0.05
			tilt = Vector3(-0.16 + 0.5 * exp(-_since * 7.0), 0.1 * sin(_since * 2.6), 0.16 * sin(_since * 3.3))
			quick = 1.0 - exp(-delta * 24.0)
		"stare":
			open = 0.2
			tilt = Vector3(0.12, 0, 0)
		"bones":
			open = 0.25 + 0.25 * absf(sin(_since * 11.0))
			tilt.x = 0.3
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -open, quick)
	_head.rotation = _head.rotation.lerp(tilt, quick)
	_head.position.z = 0.4 + 0.25 * _flinch
	var angry := wound > 0.5
	var color := Color(1.0, 0.3, 0.12) if angry else Color(0.35, 0.7, 1.0)
	for i in _fires.size():
		_fires[i].albedo_color = _fires[i].albedo_color.lerp(color, 0.05)
		_fires[i].emission = _fires[i].albedo_color
		_eyes[i].scale = Vector3.ONE * ((0.5 if _alone else 0.32) + 0.06 * sin(_age * 13.0 + i) + (0.18 if doing in ["breath", "stare", "loose", "rage"] else 0.0))
		_sockets[i].light_color = _fires[i].albedo_color
		_sockets[i].light_energy = lerpf(_sockets[i].light_energy, 5.0 if doing in ["breath", "stare", "loose", "rage"] else 2.5, quick)
	for i in _cracks.size():
		_cracks[i].visible = wound * _cracks.size() > i + 0.5


## The end of it: over backwards, off the rim and into the mist.
func fall() -> void:
	set_process(false)
	if not _alone:
		shed()
	for i in 2:
		if is_instance_valid(_limbs[i].root) and not (_limbs[i].root as Node).is_queued_for_deletion():
			break_hand(i)
	var tween := create_tween().set_parallel()
	tween.tween_property(_head, "position:z", _head.position.z + 11.0, 2.6)
	tween.tween_property(_head, "position:y", _head.position.y + 2.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_head, "position:y", -DEEP, 1.9).set_delay(0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_head, "rotation", Vector3(3.4, 0.4, 0.7), 2.6)
	tween.tween_property(_jaw, "rotation:x", -0.95, 0.5)
	for light in _sockets:
		tween.tween_property(light, "light_energy", 0.0, 1.2)
	tween.chain().tween_callback(queue_free)
