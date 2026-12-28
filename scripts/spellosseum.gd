@tool
class_name Spellosseum
extends Arena
## An old arena under an eclipse, where the dead still have season tickets. Sand to fight on, columns to hide
## behind, and on one side a balcony under the emperor's nose, with a ramp at each end. From there you can
## walk all the way round on top of the wall. The other side has fallen down. Mirrored along Z, so it is fair.

const SAND := 21.0  # how far from the middle you can walk
const WALL := 3.2  # height of the wall round the sand, of the walk on top of it, and of the balcony
const RIM := 24.3  # how far you can go up there
const BALCONY := Vector3(-18.4, WALL, 0)
const HALF := Vector2(2.2, 3.4)  # half the size of the balcony
const RUN := 6.4  # length of a ramp along the ground
const ROWS := 8  # of seats
const STEP := Vector2(1.25, 0.85)  # how deep and how high each is
const SEATS := Vector2(25.0, 3.9)  # radius and height of the first
const GAP := 0.72  # radians to either side of +X where the seats fell down
const BLOOD := Color(0.5, 0.05, 0.08)
const EMBER := Color(1.0, 0.45, 0.14)
const GHOSTS: Array[Color] = [Color(0.45, 0.85, 0.95), Color(0.55, 0.7, 1.0), Color(0.7, 0.62, 1.0), Color(0.55, 0.95, 0.8)]

var excited := 0.0  # how wild the crowd is, fading
var verdict := 90.0  # which way the emperor's thumb points: 0 is up
var emperor: MageModel
var _crowd: ShaderMaterial
var _thrown: Array[CPUParticles3D] = []  # roses, and whatever else they had with them
var _thumb: Node3D
var _bars := {}  # the gates that open, by side
var _eyes: Array[Node3D] = []  # behind the gates
var _travertine: ShaderMaterial
var _marble: ShaderMaterial
var _iron: StandardMaterial3D
var _cloth: StandardMaterial3D
var _seen := {}  # who -> the health they had
var _fighting := false
var _quiet_until := 0
var _roar: AudioStreamPlayer


func _init() -> void:
	tune = "gladiators"
	radius = SAND
	hunter = "lion"
	hunter_doors = [Vector3(0, 0, 19.6), Vector3(0, 0, -19.6)]
	spawns = [Vector3(0, 0, 16.5), Vector3(0, 0, -16.5)]
	# On the balcony, on the grate in the middle, and by the rubble.
	stands = [BALCONY, Vector3.ZERO, Vector3(12.0, 0, 0)]
	item_pairs = [Vector3(13.5, 0, 14.0), Vector3(-12.0, 0, 15.2)]
	prize = "trident"
	prize_spot = Vector3(18.6, 0, 0)
	corners = [Vector3(-8, 0, 15), Vector3(8, 0, -15), Vector3(8, 0, 15), Vector3(-8, 0, -15)]
	test_stands = []
	for i in 7:
		test_stands.append(_on_circle(TAU * (i + 0.5) / 7.0, 3.6))


## Up on the wall there is more room than down on the sand.
func confine(where: Vector3) -> Vector3:
	var flat := Vector2(where.x, where.z).limit_length(SAND if where.y < WALL - 0.3 else RIM)
	return Vector3(flat.x, where.y, flat.y)


func _build(root: Node3D) -> void:
	thrower = BLOOD  # the crowd wants you down there
	_travertine = _masonry(Color(0.5, 0.4, 0.3), 0.32, Vector2(1.5, 0.64))
	_marble = _masonry(Color(0.62, 0.54, 0.46), 0.2, Vector2(3.0, 1.1))
	_iron = _material(Color(0.2, 0.15, 0.13))
	_cloth = _material(BLOOD, 0.12)
	_far_away(root)
	_ring_wall(root)
	_seating(root)
	_arcade(root)
	_audience(root)
	_balcony(root)
	_imperial_box(root)
	_grate(root)
	_rubble(root)
	for side: float in [1.0, -1.0]:
		_gate(root, side)
		_column(root, Vector3(-7.4, 0, 6.2 * side), 4.6)
		_column(root, Vector3(6.6, 0, 8.6 * side), 2.2)
		_column(root, Vector3(-2.6, 0, 11.4 * side), 1.1)
		_fallen_column(root, Vector3(1.6, 0, 7.2 * side), 24.0 * side)
		_fallen_column(root, Vector3(-11.2, 0, 11.2 * side), -48.0 * side)
		_rack(root, Vector3(11.6, 0, 6.4 * side), 35.0 * side)
	for i in 10:
		var angle := TAU * i / 10.0 + PI / 2.0  # one by the hole, and one on either side of the emperor
		if i != 5:
			_brazier(root, _on_circle(angle, 23.9) + Vector3.UP * WALL)
	for side: float in [1.0, -1.0]:
		_brazier(root, Vector3(-23.2, WALL, 4.2 * side))


## The gate sinks into the sand. The crowd knows what that means.
func witching(on: bool, door: Vector3) -> void:
	for side: float in _bars:
		var up := not on or signf(door.z) != side
		if up and is_zero_approx(_bars[side].position.y):
			continue
		_bars[side].create_tween().tween_property(_bars[side], "position:y", 0.0 if up else -2.75, 1.0 if up else 5.0)
	if on:
		cheer(1.0)


## The crowd watches the duel itself: every machine works out for itself what there is to cheer for.
func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	excited = move_toward(excited, 0.0, delta * 0.18)  # about as long as the roar
	var game := get_parent() as Game
	if game and game.is_node_ready():
		_watch(game)
	if _crowd:
		_crowd.set_shader_parameter("cheer", smoothstep(0.0, 0.6, excited))
	for shower in _thrown:
		shower.emitting = excited > 0.35
	if _thumb:
		_thumb.rotation_degrees.x = lerpf(_thumb.rotation_degrees.x, verdict + 7.0 * sin(time * 1.4), 1.0 - exp(-delta * 7.0))
		_thumb.position.y = WALL + 8.4 + 0.12 * sin(time * 1.1)
	if emperor:
		emperor.animate(delta, Vector3.ZERO, false, excited > 0.5)
	for i in _eyes.size():
		_eyes[i].visible = fmod(time + i * 1.7, 4.3) > 0.16  # they blink


func _watch(game: Game) -> void:
	var lost := 0.0
	for p: Player in game.players.values():
		lost += maxf(0.0, _seen.get(p.peer_id, p.health) - p.health)
		_seen[p.peer_id] = p.health
	if game.round_active and not _fighting:
		verdict = 90.0
		_seen.clear()
	elif _fighting and not game.round_active:  # somebody is down
		verdict = 180.0
		cheer(1.0)
	elif game.round_active and lost >= 11.0:
		cheer(clampf(lost / 30.0, 0.5, 0.95))
	_fighting = game.round_active


func cheer(much: float) -> void:
	excited = maxf(excited, much)
	var game := get_parent() as Game
	if game and (Time.get_ticks_msec() > _quiet_until or much >= 1.0):
		_quiet_until = Time.get_ticks_msec() + 3500
		_hush()
		_roar = game.sounds.play("cheer", lerpf(-17.0, -6.0, much))


## The roar is long, so a new one takes over from the last, and it does not follow you home.
func _hush() -> void:
	if is_instance_valid(_roar) and _roar.is_inside_tree():
		var fade := _roar.create_tween()
		fade.tween_property(_roar, "volume_db", -50.0, 0.7)
		fade.tween_callback(_roar.queue_free)
	_roar = null


func _exit_tree() -> void:
	_hush()


func _masonry(color: Color, sand: float, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rime.gdshader")  # sand settles just like snow
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("gap", Color(0.16, 0.1, 0.08))
	m.set_shader_parameter("snow_color", Color(0.6, 0.5, 0.38))
	m.set_shader_parameter("snow", sand)
	m.set_shader_parameter("size", size)
	return m


## A profile (radius, height), seen from the middle and from above, swept round from one angle to another.
func _sweep(profile: Array[Vector2], from := 0.0, to := TAU, steps := 72) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		for k in profile.size() - 1:
			var p := profile[k]
			var q := profile[k + 1]
			var corners_: Array[Vector3] = [_on_circle(a, p.x) + Vector3.UP * p.y, _on_circle(b, p.x) + Vector3.UP * p.y, _on_circle(b, q.x) + Vector3.UP * q.y, _on_circle(a, q.x) + Vector3.UP * q.y]
			for n: int in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(corners_[n])
	st.generate_normals()
	return st.commit()


# --- Far away ---

func _far_away(root: Node3D) -> void:
	var sky := MeshInstance3D.new()
	sky.mesh = QuadMesh.new()
	sky.mesh.size = Vector2.ONE * 62.0
	sky.material_override = ShaderMaterial.new()
	sky.material_override.shader = preload("res://shaders/eclipse.gdshader")
	sky.position = Vector3(112, 50, 22)
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sky)
	sky.look_at_from_position(sky.position, Vector3.ZERO)
	var hill := _material(Color(0.24, 0.15, 0.11))
	for i in 13:
		var angle := PI / 2.0 + (i - 6) * 0.17
		_add(root, _blob(), hill, _on_circle(angle, _rng.randf_range(92, 104)), Vector3.ZERO, Vector3(44, _rng.randf_range(14, 26), 40))
	# An aqueduct that no longer goes anywhere
	var piers: Array[Transform3D] = []
	for i in 17:
		if i in [6, 7, 12]:
			continue
		piers.append(Transform3D(Basis.from_scale(Vector3(2.0, 13.0, 1.5)), Vector3(66, 6.5, -44 + i * 5.4)))
		if not i in [5, 11]:
			piers.append(Transform3D(Basis.from_scale(Vector3(2.0, 2.0, 5.5)), Vector3(66, 13.6, -41.3 + i * 5.4)))
			for side: float in [-1.0, 1.0]:
				piers.append(Transform3D(Basis.from_euler(Vector3(0.75 * side, 0, 0)).scaled_local(Vector3(1.9, 0.8, 2.6)), Vector3(66, 11.9, -41.3 + i * 5.4 + side * 1.5)))
	_scatter(root, BoxMesh.new(), _travertine, piers)
	var cypress: Array[Transform3D] = []
	for i in 26:
		var tall := _rng.randf_range(5.0, 9.0)
		cypress.append(Transform3D(Basis.from_scale(Vector3(tall * 0.3, tall, tall * 0.3)), _on_circle(PI / 2.0 + _rng.randf_range(-0.75, 0.75), _rng.randf_range(46, 82)) + Vector3.UP * tall / 2.0))
	_scatter(root, _cone(0.04, 0.5, 1.0, 6), _material(Color(0.07, 0.09, 0.07)), cypress)


# --- The building ---

func _ring_wall(root: Node3D) -> void:
	var inner := SAND + 0.4
	_add(root, _sweep([Vector2(inner, 0), Vector2(inner, WALL - 0.35)]), _travertine, Vector3.ZERO)
	_add(root, _sweep([Vector2(inner - 0.12, WALL - 0.35), Vector2(inner - 0.12, WALL), Vector2(SEATS.x, WALL), Vector2(SEATS.x, SEATS.y)]), _marble, Vector3.ZERO)
	_add(root, _sweep([Vector2(inner - 0.04, 0), Vector2(inner - 0.04, 0.5)]), _cloth, Vector3.ZERO)
	var pieces := 36
	for i in pieces:
		var angle := TAU * i / pieces
		var shape := BoxShape3D.new()
		shape.size = Vector3(4.4, WALL, SEATS.x - inner)
		_collider(root, shape, _on_circle(angle, (SEATS.x + inner) / 2.0) + Vector3.UP * WALL / 2.0, Vector3(0, rad_to_deg(angle), 0))
		var back := BoxShape3D.new()
		back.size = Vector3(4.6, 3.0, 0.4)
		_collider(root, back, _on_circle(angle, SEATS.x + 0.2) + Vector3.UP * (WALL + 1.5), Vector3(0, rad_to_deg(angle), 0))
	for i in 14:  # banners, with a gold wand on each
		var angle := TAU * (i + 0.5) / 14.0
		if absf(angle_difference(angle, -PI / 2.0)) < 0.5 or absf(sin(angle)) < 0.2:
			continue
		var hung := Node3D.new()
		hung.position = _on_circle(angle, inner - 0.14)
		hung.rotation.y = angle + PI
		root.add_child(hung)
		_add(hung, BoxMesh.new(), _cloth, Vector3(0, 1.75, 0), Vector3(0, 0, _rng.randf_range(-3, 3)), Vector3(1.3, 2.1, 0.05))
		_add(hung, _cone(0.0, 0.46, 0.5, 4), _cloth, Vector3(0, 0.5, 0), Vector3(180, 45, 0), Vector3(1.4, 1, 0.1))
		var gold := _material(Color(0.85, 0.6, 0.2), 0.3)
		_add(hung, _cone(0.03, 0.05, 1.1, 5), gold, Vector3(0, 1.65, 0.05), Vector3(0, 0, -20))
		_add(hung, _blob(), gold, Vector3(0.21, 2.22, 0.05), Vector3.ZERO, Vector3(0.24, 0.24, 0.08))


func _seating(root: Node3D) -> void:
	var steps: Array[Vector2] = [SEATS]
	for i in ROWS:
		steps.append(SEATS + Vector2(STEP.x * (i + 1), STEP.y * i))
		steps.append(SEATS + Vector2(STEP.x * (i + 1), STEP.y * (i + 1)))
	_add(root, _sweep(steps, PI / 2.0 + GAP, PI / 2.0 - GAP + TAU, 60), _travertine, Vector3.ZERO)
	# What is left in between: two rows, and the rough ends of the others
	_add(root, _sweep(steps.slice(0, 5), PI / 2.0 - GAP, PI / 2.0 + GAP, 14), _travertine, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		for i in ROWS:
			var tall := SEATS.y + STEP.y * i
			for k in 2:
				var angle := PI / 2.0 + side * (GAP - 0.012 * k - _rng.randf_range(0.0, 0.075))
				_add(root, BoxMesh.new(), _travertine, _on_circle(angle, SEATS.x + STEP.x * (i + 0.5)) + Vector3.UP * (tall / 2.0 - 0.06 - k * 0.5), Vector3(0, rad_to_deg(angle) + _rng.randf_range(-6, 6), 0), Vector3(2.6 + k, tall - k, STEP.x + 0.15))
	# Stairs between the blocks of seats
	for i in 9:
		var angle := PI / 2.0 + GAP + (TAU - 2.0 * GAP) * (i + 0.5) / 9.0
		if absf(angle_difference(angle, -PI / 2.0)) < 0.1:
			continue
		for k in ROWS * 2:
			_add(root, BoxMesh.new(), _marble, _on_circle(angle, SEATS.x + STEP.x * (k * 0.5 + 0.25)) + Vector3.UP * (SEATS.y + STEP.y * k * 0.5 - 0.4), Vector3(0, rad_to_deg(angle), 0), Vector3(1.1, 0.9, STEP.x * 0.5))


## Round the top, arches with the sky in them. It gets lower and more ragged towards the hole.
func _arcade(root: Node3D) -> void:
	var foot := SEATS.y + STEP.y * ROWS
	var ring := SEATS.x + STEP.x * ROWS + 0.6
	_add(root, _sweep([Vector2(ring - 0.7, foot), Vector2(ring + 0.9, foot)], PI / 2.0 + GAP, PI / 2.0 - GAP + TAU, 60), _marble, Vector3.ZERO)
	var parts: Array[Transform3D] = []
	var count := 52
	for i in count:
		var angle := TAU * i / count
		var broken := absf(angle_difference(angle, PI / 2.0)) - GAP
		if broken < 0.05:
			continue
		var tall := 5.0 if broken > 0.5 else _rng.randf_range(1.0, 3.6)
		var turn := Basis.from_euler(Vector3(0, angle, 0))
		parts.append(Transform3D(turn.scaled_local(Vector3(1.0, tall, 1.2)), _on_circle(angle, ring) + Vector3.UP * (foot + tall / 2.0)))
		var next := angle + TAU / count
		if tall < 5.0 or absf(angle_difference(next, PI / 2.0)) - GAP <= 0.5:
			continue
		var middle := angle + PI / count
		var across := Basis.from_euler(Vector3(0, middle, 0))
		parts.append(Transform3D(across.scaled_local(Vector3(4.7, 1.6, 1.4)), _on_circle(middle, ring) + Vector3.UP * (foot + 5.6)))
		for side: float in [-1.0, 1.0]:
			parts.append(Transform3D((across * Basis.from_euler(Vector3(0, 0, 0.72 * side))).scaled_local(Vector3(2.0, 0.8, 1.1)), _on_circle(middle, ring) + across.x * 1.35 * side + Vector3.UP * (foot + 4.55)))
		if i % 2 == 0:  # a ragged crown on top
			parts.append(Transform3D(turn.scaled_local(Vector3(1.8, 0.9, 1.0)), _on_circle(angle, ring) + Vector3.UP * (foot + 6.8)))
	_scatter(root, BoxMesh.new(), _travertine, parts)
	# Masts that once held up an awning; a few still have a strip of it
	for i in 13:
		var angle := PI / 2.0 + GAP + 0.55 + (TAU - 2.0 * GAP - 1.1) * i / 12.0
		var mast := Node3D.new()
		mast.position = _on_circle(angle, ring) + Vector3.UP * (foot + 6.0)
		mast.rotation.y = angle
		root.add_child(mast)
		_add(mast, _cone(0.12, 0.18, 6.4, 5), _marble, Vector3(0, 3.0, 0), Vector3(-9, 0, _rng.randf_range(-4, 4)))
		if i % 3 == 1:
			_add(mast, BoxMesh.new(), _cloth, Vector3(0, 4.2, -5.0), Vector3(-12, 0, _rng.randf_range(-6, 6)), Vector3(2.0, 0.05, 9.5))
		else:
			_add(mast, BoxMesh.new(), _cloth, Vector3(0.75, 5.0, -0.8), Vector3(0, 0, _rng.randf_range(-12, -3)), Vector3(1.5, 0.8, 0.04))


func _audience(root: Node3D) -> void:
	var places: Array[Transform3D] = []
	var tints: Array[Color] = []
	for row in ROWS:
		var out := SEATS.x + STEP.x * (row + 0.55)
		var seats := int(TAU * out / 1.0)
		for i in seats:
			var angle := TAU * i / seats
			if absf(angle_difference(angle, PI / 2.0)) < GAP + 0.1 or _rng.randf() < 0.3:
				continue
			if row < 5 and absf(angle_difference(angle, -PI / 2.0)) < 0.17:
				continue  # not in front of, or behind, the emperor
			var size := _rng.randf_range(0.85, 1.15)
			places.append(Transform3D(Basis.from_euler(Vector3(0, angle, 0)).scaled_local(Vector3.ONE * size), _on_circle(angle + _rng.randf_range(-0.006, 0.006), out) + Vector3.UP * (SEATS.y + STEP.y * row)))
			tints.append(GHOSTS[_rng.randi() % GHOSTS.size()].darkened(_rng.randf_range(0.0, 0.35)))
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = _ghost()
	crowd.instance_count = places.size()
	for i in places.size():
		crowd.set_instance_transform(i, places[i])
		crowd.set_instance_color(i, tints[i])
	_crowd = ShaderMaterial.new()
	_crowd.shader = preload("res://shaders/crowd.gdshader")
	var node := MultiMeshInstance3D.new()
	node.name = "Crowd"
	node.multimesh = crowd
	node.material_override = _crowd
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	var crowded := PI / 2.0 + GAP
	for i in 10:
		var angle := crowded + (TAU - 2.0 * GAP) * (i + 0.5) / 10.0
		var shower := SpellLooks._spray(SpellLooks._petal(), [Color(1.1, 0.12, 0.2), Color(0.9, 0.1, 0.18), Color(0.5, 0.04, 0.1)], 26, 2.4, 0.3, 5.0, 9.5, Vector3(0, -7.5, 0))
		shower.color = Color.WHITE
		shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		shower.emission_box_extents = Vector3(7.0, 0.5, 2.5)
		shower.direction = Vector3(0, 1.0, -1.0)  # over the heads in front, onto the sand
		shower.spread = 24.0
		shower.position = _on_circle(angle, SEATS.x + 3.0) + Vector3.UP * (SEATS.y + 3.0)
		shower.rotation.y = angle
		shower.emitting = false
		root.add_child(shower)
		_thrown.append(shower)


## One spectator: a sheet, two arms, two ears and two dark eyes, looking towards -Z.
func _ghost() -> ArrayMesh:
	var head := SphereMesh.new()
	head.radial_segments = 7
	head.rings = 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pale := Color.WHITE
	var hole := Color(0.02, 0.02, 0.04)
	for part: Array in [
			[_cone(0.2, 0.36, 0.85, 7), pale, Vector3(0, 0.42, 0), Vector3.ONE],
			[_cone(0.05, 0.085, 0.75, 5), Color(1, 1, 1, 0.5), Vector3(-0.2, 0.98, 0), Vector3.ONE],
			[_cone(0.05, 0.085, 0.75, 5), Color(1, 1, 1, 0.5), Vector3(0.2, 0.98, 0), Vector3.ONE],
			[head, pale, Vector3(0, 0.95, 0), Vector3(0.6, 0.55, 0.55)],
			[_cone(0.0, 0.1, 0.28, 4), pale, Vector3(-0.17, 1.27, 0), Vector3.ONE],
			[_cone(0.0, 0.1, 0.28, 4), pale, Vector3(0.17, 1.27, 0), Vector3.ONE],
			[BoxMesh.new(), hole, Vector3(-0.12, 0.98, -0.26), Vector3(0.11, 0.16, 0.06)],
			[BoxMesh.new(), hole, Vector3(0.12, 0.98, -0.26), Vector3(0.11, 0.16, 0.06)]]:
		var arrays: Array = part[0].get_mesh_arrays()
		for n: int in arrays[Mesh.ARRAY_INDEX]:
			st.set_color(part[1])
			st.set_normal(arrays[Mesh.ARRAY_NORMAL][n])
			st.add_vertex(arrays[Mesh.ARRAY_VERTEX][n] * part[3] + part[2])
	return st.commit()


# --- The emperor's side ---

func _balcony(root: Node3D) -> void:
	var size := Vector3(HALF.x * 2.0 + 1.0, WALL, HALF.y * 2.0)
	_solid_box(root, size, _marble, Vector3(BALCONY.x - 0.5, WALL / 2.0, 0))
	var front := BALCONY.x + HALF.x
	_add(root, BoxMesh.new(), _cloth, Vector3(front + 0.02, 1.9, 0), Vector3.ZERO, Vector3(0.05, 1.9, 2.6))
	var gold := _material(Color(0.85, 0.6, 0.2), 0.35)
	_add(root, _cone(0.55, 0.55, 0.08, 14), gold, Vector3(front + 0.06, 2.0, 0), Vector3(0, 0, 90))
	_add(root, _cone(0.42, 0.42, 0.09, 14), _cloth, Vector3(front + 0.07, 2.0, 0), Vector3(0, 0, 90))
	for i in 3:
		_add(root, _cone(0.0, 0.13, 0.42, 4), gold, Vector3(front + 0.12, 2.02, (i - 1) * 0.2), Vector3((i - 1) * 24, 0, 0), Vector3(0.5, 1, 1))
	# A parapet in front, low enough to shoot over, with a gap to jump through
	for side: float in [-1.0, 1.0]:
		_solid_box(root, Vector3(0.35, 0.65, 2.3), _marble, Vector3(front - 0.18, WALL + 0.32, 2.2 * side))
		_add(root, _blob(), gold, Vector3(front - 0.18, WALL + 0.85, 1.2 * side), Vector3.ZERO, Vector3.ONE * 0.42)
		var tilt := Vector3(rad_to_deg(atan2(WALL, RUN)) * side, 0, 0)
		var slope := atan2(WALL, RUN)
		var normal := Vector3(0, cos(slope), sin(slope) * side)
		var middle := Vector3(BALCONY.x + 0.6, WALL / 2.0, (HALF.y + RUN / 2.0) * side)
		_solid_box(root, Vector3(2.6, 0.3, Vector2(WALL, RUN).length()), _marble, middle - normal * 0.15, tilt)
		for i in 14:
			var along := (i + 0.5) / 14.0 - 0.5
			_add(root, BoxMesh.new(), _travertine, middle + Vector3(0, -WALL * along, RUN * along * side) + normal * 0.02, tilt, Vector3(2.6, 0.08, 0.1))
		for i in 3:  # what holds it up, well below where you walk
			var tall := WALL * (1.0 - (1.53 + i * 1.5) / RUN) - 0.15
			_solid_box(root, Vector3(2.4, tall, 1.55), _travertine, Vector3(middle.x, tall / 2.0 - 0.2, (HALF.y + 0.75 + i * 1.5) * side))


func _imperial_box(root: Node3D) -> void:
	var box := Node3D.new()
	box.position = Vector3(-SEATS.x + 0.2, WALL, 0)
	box.rotation.y = -PI / 2.0  # looks at the sand
	root.add_child(box)
	var gold := _material(Color(0.85, 0.6, 0.2), 0.3)
	_solid_box(box, Vector3(4.6, 0.7, 2.6), _marble, Vector3(0, 0.35, 0.9))
	# The throne
	_add(box, BoxMesh.new(), gold, Vector3(0, 2.0, 1.5), Vector3.ZERO, Vector3(1.9, 2.8, 0.25))
	_add(box, BoxMesh.new(), _cloth, Vector3(0, 2.0, 1.36), Vector3.ZERO, Vector3(1.5, 2.4, 0.1))
	for x: float in [-1.0, 1.0]:
		_add(box, _blob(), gold, Vector3(0.95 * x, 3.5, 1.5), Vector3.ZERO, Vector3.ONE * 0.4)
		_add(box, BoxMesh.new(), gold, Vector3(0.95 * x, 1.2, 0.95), Vector3.ZERO, Vector3(0.25, 1.0, 1.1))
		# and the canopy
		for z: float in [-0.1, 2.1]:
			_add(box, _cone(0.08, 0.1, 4.6, 6), gold, Vector3(2.1 * x, 3.0, z))
	_add(box, PrismMesh.new(), _cloth, Vector3(0, 5.8, 1.0), Vector3.ZERO, Vector3(5.0, 1.1, 2.9))
	for i in 7:
		_add(box, _cone(0.36, 0.0, 0.45, 4), _cloth if i % 2 else gold, Vector3(-2.1 + i * 0.7, 5.05, -0.42), Vector3.ZERO, Vector3(1, 1, 0.15))
	emperor = MageModel.new()
	emperor.build(6, {"hat": "crown", "cape": "royal_cape", "robe": "golden_robe"})
	emperor.position = Vector3(0, 0.7, 0.2)
	emperor.scale = Vector3.ONE * 1.9
	box.add_child(emperor)
	_glow_light(box, Vector3(0, 3.6, -1.0), Color(1.0, 0.7, 0.4), 2.6, 6.0)
	# His verdict, in a hand big enough to see from the cheap seats. It turns round X, and points up at 0.
	_thumb = Node3D.new()
	_thumb.position = Vector3(-SEATS.x + 2.4, WALL + 8.4, 0)
	_thumb.scale = Vector3.ONE * 1.6
	_thumb.rotation_degrees.x = 90.0
	root.add_child(_thumb)
	var pale := _material(Color(0.55, 0.85, 0.9), 0.4)
	_add(_thumb, BoxMesh.new(), pale, Vector3.ZERO, Vector3.ZERO, Vector3(0.75, 1.15, 0.95))
	for i in 4:
		_add(_thumb, _blob(), pale, Vector3(0.38, 0.42 - i * 0.28, 0.02), Vector3.ZERO, Vector3(0.42, 0.34, 1.02))
	_add(_thumb, _cone(0.2, 0.25, 0.85, 7), pale, Vector3(0.05, 0.92, -0.25), Vector3(8, 0, 0))
	_add(_thumb, _blob(), pale, Vector3(0.05, 1.36, -0.19), Vector3.ZERO, Vector3.ONE * 0.44)
	_add(_thumb, _cone(0.42, 0.52, 0.5, 9), _cloth, Vector3(0, -0.05, 0.75), Vector3(90, 0, 0))
	for part: MeshInstance3D in _thumb.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- On the sand ---

## Where the beasts come from. Not today: it is only a door in the wall.
func _gate(root: Node3D, side: float) -> void:
	var gate := Node3D.new()
	gate.position = Vector3(0, 0, (SAND + 0.4) * side)
	gate.rotation.y = 0.0 if side > 0.0 else PI
	root.add_child(gate)
	var dark := _material(Color(0.015, 0.01, 0.015))
	_add(gate, BoxMesh.new(), dark, Vector3(0, 1.2, 0), Vector3.ZERO, Vector3(3.2, 2.4, 0.12))
	for x: float in [-1.0, 1.0]:
		_solid_box(gate, Vector3(0.7, 2.6, 0.7), _marble, Vector3(1.9 * x, 1.3, -0.1))
	_solid_box(gate, Vector3(5.0, 0.6, 0.8), _marble, Vector3(0, 2.75, -0.1))
	_add(gate, _cone(0.0, 0.5, 0.6, 4), _marble, Vector3(0, 3.25, -0.1), Vector3(0, 45, 0))
	var bars := Node3D.new()
	gate.add_child(bars)
	_bars[side] = bars
	for i in 7:
		_add(bars, _cone(0.05, 0.05, 2.5, 5), _iron, Vector3(-1.35 + i * 0.45, 1.25, -0.18))
	for y: float in [0.6, 1.4, 2.1]:
		_add(bars, BoxMesh.new(), _iron, Vector3(0, y, -0.18), Vector3.ZERO, Vector3(3.1, 0.09, 0.07))
	for beast: Array in [[Vector2(-0.75, 1.1), 0.17, Color(1.0, 0.75, 0.1)], [Vector2(0.7, 1.55), 0.24, Color(1.0, 0.25, 0.08)], [Vector2(0.25, 0.75), 0.1, Color(0.5, 1.0, 0.3)]]:
		var look := Node3D.new()
		look.position = Vector3(beast[0].x, beast[0].y, -0.09)
		gate.add_child(look)
		_eyes.append(look)
		for x: float in [-1.0, 1.0]:
			_add(look, _blob(), _material(beast[2], 2.4), Vector3(beast[1] * x, 0, 0), Vector3(0, 0, 18 * x), Vector3(1.0, 0.6, 0.2) * beast[1])


## Something glows under the sand.
func _grate(root: Node3D) -> void:
	var glow := _material(EMBER, 1.5)
	_add(root, _cone(2.1, 2.1, 0.03, 20), _material(Color(0.32, 0.07, 0.02), 1.2), Vector3(0, 0.012, 0))
	for i in 9:
		var x := -1.8 + i * 0.45
		var long := 2.0 * sqrt(2.15 * 2.15 - x * x)
		_add(root, BoxMesh.new(), _iron, Vector3(x, 0.03, 0), Vector3.ZERO, Vector3(0.16, 0.05, long))
		_add(root, BoxMesh.new(), _iron, Vector3(0, 0.035, x), Vector3.ZERO, Vector3(long, 0.05, 0.1))
	var rim := TorusMesh.new()
	rim.outer_radius = 2.55
	rim.inner_radius = 2.1
	rim.rings = 28
	_add(root, rim, _marble, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	for i in 12:  # numerals round it
		var way := _on_circle(TAU * i / 12.0, 3.0)
		_add(root, BoxMesh.new(), glow, way + Vector3.UP * 0.01, Vector3(0, i * 30, 0), Vector3(0.08, 0.02, 0.5 if i % 3 else 0.85))
	_glow_light(root, Vector3(0, 1.0, 0), EMBER, 2.4, 7.5)
	var sparks := Effects._particles(Color(1.3, 0.6, 0.2), 0.035)
	sparks.amount = 18
	sparks.lifetime = 2.6
	sparks.preprocess = 2.6
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 1.5
	sparks.direction = Vector3.UP
	sparks.spread = 12.0
	sparks.gravity = Vector3.ZERO
	sparks.initial_velocity_min = 0.4
	sparks.initial_velocity_max = 1.2
	root.add_child(sparks)


func _column(root: Node3D, where: Vector3, tall: float) -> void:
	_solid_box(root, Vector3(1.5, 0.35, 1.5), _marble, where + Vector3.UP * 0.17, Vector3(0, _rng.randf_range(-8, 8), 0))
	_add(root, _cone(0.5, 0.56, tall, 10), _marble, where + Vector3.UP * tall / 2.0)
	_collider(root, _tube_shape(0.55, tall), where + Vector3.UP * tall / 2.0)
	if tall > 4.0:  # still has its head
		_solid_box(root, Vector3(1.5, 0.4, 1.5), _marble, where + Vector3.UP * (tall + 0.2))
	else:
		_add(root, _cone(0.12, 0.46, 0.4, 5), _marble, where + Vector3(0.08, tall + 0.12, 0.05), Vector3(14, 30, 10))


func _fallen_column(root: Node3D, where: Vector3, turn: float) -> void:
	var lying := Node3D.new()
	lying.position = where + Vector3.UP * 0.42
	lying.rotation_degrees.y = turn
	root.add_child(lying)
	for i in 3:
		_add(lying, _cone(0.52, 0.52, 1.25, 10), _marble, Vector3(-1.4 + i * 1.4, 0, 0.09 * (i - 1)), Vector3(0, 7 * (i - 1), 90))
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.1, 0.9, 1.0)
	_collider(lying, shape, Vector3.ZERO)


## Shields and spears nobody came back for.
func _rack(root: Node3D, where: Vector3, turn: float) -> void:
	var rack := Node3D.new()
	rack.position = where
	rack.rotation_degrees.y = turn
	root.add_child(rack)
	_solid_box(rack, Vector3(2.4, 0.9, 0.3), _dark_wood, Vector3(0, 0.45, 0))
	var gold := _material(Color(0.7, 0.46, 0.18), 0.12)
	for i in 3:
		var x := -0.8 + i * 0.8
		_add(rack, _cone(0.03, 0.03, 2.3, 5), _wood, Vector3(x + 0.35, 1.1, 0.02), Vector3(9, 0, _rng.randf_range(-7, 7)))
		_add(rack, _cone(0.0, 0.08, 0.32, 4), _iron, Vector3(x + 0.35, 2.3, 0.2), Vector3(9, 0, 0))
		for face: float in [-1.0, 1.0]:
			_add(rack, _cone(0.38, 0.38, 0.08, 12), [_cloth, gold, _cloth][i], Vector3(x, 0.65, 0.2 * face), Vector3(90, 0, 0))
			_add(rack, _blob(), [gold, _iron, gold][i], Vector3(x, 0.65, 0.25 * face), Vector3.ZERO, Vector3(0.24, 0.24, 0.14))


## The side that came down. The prize lies in the middle of it.
func _rubble(root: Node3D) -> void:
	for side: float in [-1.0, 1.0]:
		for part: Array in [[Vector3(16.6, 0.7, 3.1), Vector3(1.9, 1.5, 1.5), 24.0], [Vector3(18.6, 1.1, 4.4), Vector3(2.4, 2.4, 1.9), -12.0], [Vector3(15.0, 0.4, 4.4), Vector3(1.2, 0.9, 1.1), 50.0], [Vector3(18.0, 0.5, 6.9), Vector3(1.7, 1.2, 1.4), 38.0]]:
			_solid_box(root, part[1], _travertine, part[0] * Vector3(1, 1, side), Vector3(_rng.randf_range(-7, 7), part[2] * side, _rng.randf_range(-7, 7)))
	var bits: Array[Transform3D] = []
	for i in 90:
		var size := _rng.randf_range(0.12, 0.42)
		var spot := Vector3(_rng.randf_range(12.5, 20.5), size * 0.3, _rng.randf_range(-9.0, 9.0))
		if Vector2(spot.x, spot.z).length() < SAND:
			bits.append(Transform3D(Basis.from_euler(Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf())).scaled_local(Vector3.ONE * size), spot))
	_scatter(root, BoxMesh.new(), _travertine, bits)
	for i in 16:  # and up on the seats
		var angle := PI / 2.0 + _rng.randf_range(-GAP, GAP)
		_add(root, BoxMesh.new(), _travertine, _on_circle(angle, _rng.randf_range(26.0, 33.0)) + Vector3.UP * _rng.randf_range(4.2, 5.4), Vector3(_rng.randf_range(-30, 30), _rng.randf_range(0, 90), _rng.randf_range(-30, 30)), Vector3(_rng.randf_range(1.2, 3.2), _rng.randf_range(0.9, 1.6), _rng.randf_range(1.0, 1.8)))


func _brazier(root: Node3D, where: Vector3) -> void:
	_add(root, _cone(0.1, 0.24, 1.1, 5), _iron, where + Vector3.UP * 0.55)
	_add(root, _cone(0.48, 0.22, 0.34, 8), _iron, where + Vector3.UP * 1.2)
	_collider(root, _tube_shape(0.35, 1.3), where + Vector3.UP * 0.65)
	var flames := SpellLooks._spray(SpellLooks._tongue(), SpellLooks.FIRE, 12, 0.6, 0.2, 0.7, 1.7, Vector3(0, 0.8, 0))
	SpellLooks._circle(flames, 0.22, 10.0)
	flames.preprocess = 0.6
	flames.position = where + Vector3.UP * 1.35
	root.add_child(flames)
	_glow_light(root, where + Vector3.UP * 1.9 - where.normalized() * 0.6, EMBER, 2.2, 8.0)
