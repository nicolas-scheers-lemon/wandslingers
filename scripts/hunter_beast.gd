extends Hunter
## What hunts on four legs: the wolf of Witchwood, with half the wood in its coat, and the lion of the Spellosseum.

const EMBER := Color(1.0, 0.45, 0.14)

var _jaw: Node3D
var _neck: Node3D
var _tail: Array[Node3D] = []


func _prepare() -> void:
	voice = "howl" if kind == "wolf" else "lion"
	tread = "stomp"
	tread_loud = -9.0 if kind == "wolf" else -1.0
	stride = 2.5 if kind == "wolf" else 2.7


func _build() -> void:
	var wolf := kind == "wolf"
	var fur := _hide(Color(0.12, 0.12, 0.15) if wolf else Color(0.6, 0.41, 0.22), 0)
	var shade := _hide(Color(0.07, 0.07, 0.09) if wolf else Color(0.36, 0.22, 0.13), 0)
	var bone := _hide(Color(0.8, 0.74, 0.58), 2)
	var black := _plain(Color(0.03, 0.025, 0.03))
	var look := _plain(Color(1.0, 0.5, 0.08) if wolf else Color(1.0, 0.2, 0.06), 3.5)
	var wide := 0.27 if wolf else 0.34
	for at: Vector2 in [Vector2(-wide, -0.62), Vector2(wide, -0.62), Vector2(-wide, 0.68), Vector2(wide, 0.68)]:
		var hip := _pivot(_body, Vector3(at.x, 1.0, at.y))
		var thick := (0.13 if wolf else 0.17) * (1.0 if at.y < 0.0 else 1.25)
		var inward := -signf(at.x) * 0.1
		_part(hip, Hull.loft([Vector3(inward, 0.2, 0), Vector3(inward * 0.3, 0.02, 0), Vector3(0, -0.22, 0), Vector3(0, -0.5, 0)],
			[Vector2(thick * 0.8, thick * 1.2), Vector2(thick * 1.1, thick * 1.6), Vector2(thick * 0.95, thick * 1.15), Vector2(thick * 0.74, thick * 0.74)], 12), fur, Vector3.ZERO)
		var knee := _pivot(hip, Vector3(0, -0.48, 0))
		_part(knee, _cone(thick * 0.72, thick * 0.55, 0.46), shade, Vector3(0, -0.2, 0))
		_part(knee, _ball(), shade, Vector3(0, -0.45, -0.07), Vector3.ZERO, Vector3(thick * 2.1, 0.17, 0.36))
		for claw in 3:
			_part(knee, _cone(0.0, 0.022, 0.1, 5), bone, Vector3((claw - 1) * thick * 0.55, -0.47, -0.26), Vector3(-100, 0, 0))
		_legs.append(hip)
		_knees.append(knee)
	_chest = _pivot(_body, Vector3(0, 1.12, 0))
	# A deep chest, a waist, and haunches
	_part(_chest, Hull.loft([Vector3(0, 0.1, 0.92), Vector3(0, 0.06, 0.66), Vector3(0, 0.07, 0.2), Vector3(0, 0.03, -0.3), Vector3(0, 0.05, -0.62), Vector3(0, 0.12, -0.88)],
		[Vector2(0.2, 0.2), Vector2(0.32, 0.34), Vector2(0.28, 0.29), Vector2(0.38, 0.43), Vector2(0.39, 0.43), Vector2(0.28, 0.32)] if wolf else
		[Vector2(0.25, 0.24), Vector2(0.39, 0.38), Vector2(0.365, 0.35), Vector2(0.44, 0.45), Vector2(0.46, 0.46), Vector2(0.35, 0.36)], 18), fur, Vector3.ZERO)
	for side: float in [-1.0, 1.0]:  # too thin
		for i in 4:
			_part(_chest, BoxMesh.new(), shade, Vector3((0.29 if wolf else 0.375) * side, 0.02, -0.08 + i * 0.13), Vector3(12, 0, -12 * side), Vector3(0.03, 0.34, 0.05))
	_neck = _pivot(_chest, Vector3(0, 0.24, -0.82))
	_part(_neck, _cone(0.25, 0.38, 0.5), fur, Vector3(0, 0.06, -0.12), Vector3(-58, 0, 0))
	_part(_neck, _ball(), shade, Vector3(0, 0.12, -0.02), Vector3(-30, 0, 0), Vector3(0.66, 0.7, 0.6))
	_head = _pivot(_neck, Vector3(0, 0.24, -0.42))
	var size := 1.0 if wolf else 1.18
	_part(_head, _ball(), fur, Vector3.ZERO, Vector3.ZERO, Vector3(0.48, 0.46, 0.52) * size)
	_part(_head, _ball(), fur, Vector3(0, -0.03, -0.32) * size, Vector3(6, 0, 0), Vector3(0.29, 0.25, 0.64) if wolf else Vector3(0.44, 0.34, 0.5))
	_part(_head, _ball(), black, Vector3(0, 0.03, -0.58 if wolf else -0.52), Vector3.ZERO, Vector3(0.13, 0.1, 0.09) * size)
	_part(_head, BoxMesh.new(), shade, Vector3(0, 0.12, -0.22) * size, Vector3(14, 0, 0), Vector3(0.4, 0.07, 0.16))  # a brow
	_jaw = _pivot(_head, Vector3(0, -0.13, -0.12) * size)
	_part(_jaw, BoxMesh.new(), shade, Vector3(0, -0.02, -0.22), Vector3.ZERO, Vector3(0.19 if wolf else 0.3, 0.09, 0.4))
	_part(_jaw, BoxMesh.new(), _plain(Color(0.4, 0.04, 0.05)), Vector3(0, 0.03, -0.2), Vector3.ZERO, Vector3(0.13, 0.02, 0.32))
	for side: float in [-1.0, 1.0]:
		_part(_head, _ball(), look, Vector3(0.13 * side, 0.07, -0.21) * size, Vector3(0, 0, 18 * side), Vector3(0.12, 0.07, 0.07) * size)
		for i in 3:
			_part(_head, _cone(0.026, 0.0, 0.13 - 0.03 * i, 5), bone, Vector3((0.085 if wolf else 0.13) * side, -0.16, (-0.52 if wolf else -0.5) + i * 0.11))
			_part(_jaw, _cone(0.0, 0.024, 0.11 - 0.02 * i, 5), bone, Vector3((0.075 if wolf else 0.115) * side, 0.06, -0.38 + i * 0.1))
		if wolf:
			_part(_head, _cone(0.0, 0.12, 0.34, 5), fur, Vector3(0.17 * side, 0.3, 0.05), Vector3(14, 0, -14 * side))
		else:
			_part(_head, _ball(), fur, Vector3(0.25 * side, 0.24, 0.02), Vector3.ZERO, Vector3(0.17, 0.2, 0.09))
	if wolf:
		_wild(fur, shade)
	else:
		_royal(shade)
	var on: Node3D = _chest
	for i in 4:
		var bit := _pivot(on, Vector3(0, 0.12, 0.95) if i == 0 else Vector3(0, 0, 0.3), Vector3(38 if i == 0 else -8, 0, 0))
		var fat: Array = [[0.09, 0.115, 0.135], [0.135, 0.15, 0.155], [0.155, 0.145, 0.12], [0.12, 0.08, 0.015]][i] if wolf else [0.05 - 0.004 * i, 0.046 - 0.004 * i]
		_part(bit, Hull.limb(Vector3.ZERO, Vector3(0, 0, 0.31 if i < 3 else 0.36), fat, 9, true), fur, Vector3.ZERO)
		if not wolf and i == 3:
			_part(bit, _ball(), shade, Vector3(0, 0, 0.36), Vector3.ZERO, Vector3(0.2, 0.2, 0.36))
		_tail.append(bit)
		on = bit
	_body.scale = Vector3.ONE * (1.12 if wolf else 1.2)
	_shine(Color(1.0, 0.55, 0.25) if wolf else RED, 1.5 if wolf else 1.7)


## Bristles, moss and branches.
func _wild(fur: Material, shade: Material) -> void:
	var moss := _hide(Color(0.16, 0.27, 0.12), 0)
	var bark := _hide(Color(0.25, 0.17, 0.12), 3)
	for i in 9:
		_part(_chest, _cone(0.0, 0.1, 0.34 + 0.08 * (i % 2), 5), fur if i % 2 else shade, Vector3(0.05 * (i % 3 - 1), 0.42 - 0.012 * i, -0.8 + i * 0.19), Vector3(52, 0, 9 * (i % 3 - 1)))
	for i in 11:  # a ruff
		var turn := TAU * i / 11.0
		var tuft := _pivot(_neck, Vector3(sin(turn) * 0.26, 0.12 + cos(turn) * 0.28, -0.08), Vector3(0, 0, -rad_to_deg(turn)))
		_part(tuft, _cone(0.0, 0.13, 0.42, 5), fur if i % 2 else shade, Vector3(0, 0.02, 0.16), Vector3(66, 0, 0))
	for spot: Vector4 in [Vector4(0.12, 0.42, -0.55, 0.34), Vector4(-0.14, 0.36, -0.1, 0.3), Vector4(0.08, 0.36, 0.45, 0.32)]:
		_part(_chest, _ball(), moss, Vector3(spot.x, spot.y, spot.z), Vector3.ZERO, Vector3(1.2, 0.4, 1.3) * spot.w)
	for side: float in [-1.0, 1.0]:  # what it ran through is still there
		var twig := _pivot(_head, Vector3(0.1 * side, 0.2, 0.08), Vector3(24, 0, -28 * side))
		_part(twig, _cone(0.02, 0.04, 0.55, 5), bark, Vector3(0, 0.26, 0))
		_part(twig, _cone(0.01, 0.025, 0.32, 5), bark, Vector3(0.08 * side, 0.4, 0), Vector3(0, 0, -48 * side))
		_part(twig, _cone(0.01, 0.022, 0.26, 5), bark, Vector3(-0.05 * side, 0.52, 0.03), Vector3(20, 0, 36 * side))


## A mane that has been on fire for eighteen hundred years, and the chain he took with him.
func _royal(shade: Material) -> void:
	var hot := _plain(EMBER, 1.6)
	var iron := _plain(Color(0.4, 0.33, 0.3))
	for ring in 3:
		var many := 19 - ring * 2
		for i in many:
			var turn := TAU * (i + ring * 0.5) / many
			var out := Vector3(sin(turn), cos(turn), 0)
			var tuft := _pivot(_neck, Vector3(0, 0.2 - ring * 0.06, -0.24 + ring * 0.16) + out * 0.24, Vector3(0, 0, -rad_to_deg(turn)))
			tuft.rotation.x = 0.0
			var spike := _pivot(tuft, Vector3.ZERO, Vector3(20 + ring * 18, 0, 0))
			var long := 0.36 + 0.07 * (i % 3)
			_part(spike, _cone(0.05, 0.17, long, 5), shade, Vector3(0, long / 2, 0))
			_part(spike, _cone(0.0, 0.05, 0.12, 5), hot, Vector3(0, long + 0.05, 0))
	_part(_neck, _ball(), shade, Vector3(0, 0.15, -0.1), Vector3(-20, 0, 0), Vector3(0.95, 1.0, 0.7))
	for i in 5:
		_part(_neck, BoxMesh.new(), iron, Vector3(0.02 * (i % 2), -0.22 - i * 0.11, -0.12), Vector3(0, 90 * (i % 2), 8), Vector3(0.1, 0.13, 0.03))


func act(what: String) -> void:
	super(what)
	match what:
		"crouch", "rear": game.sounds.play_at("snarl", chest(), 3.0)
		"roar":
			game.sounds.play_at("lion", chest(), 6.0)
			_ring()
			if game.arena is Spellosseum:
				(game.arena as Spellosseum).cheer(1.0)


## The roar runs over the ground, exactly as fast as it hurts; see hunt.gd.
func _ring() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.outer_radius = 1.0
	mesh.inner_radius = 0.94
	mesh.rings = 48
	mesh.ring_segments = 6
	ring.mesh = mesh
	ring.material_override = _plain(EMBER, 2.2)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(ring)
	ring.global_position = global_position + Vector3.UP * 0.15
	var far: float = Hunt.ROAR.reach
	ring.scale = Vector3(0.1, 5.0, 0.1)
	var tween := ring.create_tween()
	tween.tween_property(ring, "scale", Vector3(far, 5.0, far), Hunt.ROAR.lasts)
	tween.tween_callback(ring.queue_free)
	SpellLooks.erupt(game.effects, global_position, 1.6)


## The wolf leaves smoke, the lion fire.
func _tread(which: int) -> void:
	for front: float in [-0.95, 0.5]:
		var side := (0.3 if which else -0.3) * (1.0 if front < 0.0 else -1.0)
		var where := global_position + global_basis * Vector3(side, 0.0, front)
		if kind == "lion":
			_mark(where, Color(1.0, 0.32, 0.05, 0.85), 0.2, 2.4, 0.5)
			SpellLooks._once(game.effects, where, SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), SpellLooks.FIRE, 6, 0.6, 0.11, 0.4, 1.1, Vector3(0, 1.4, 0)), 0.12, 20.0))
		else:
			SpellLooks._once(game.effects, where, SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), SpellLooks.SMOKE, 5, 1.1, 0.34, 0.2, 0.7, Vector3(0, 0.3, 0), true), 0.15, 70.0))
	if kind == "lion":
		_tremble(0.045)


## Walking, the head hangs low and still while the shoulders roll past it; in a hurry it becomes a gallop.
func _stalk(moving: float, ease_: float) -> void:
	var wolf := kind == "wolf"
	var gallop := smoothstep(4.2, 5.6, _speed)
	var turn := _phase * TAU
	var quick := minf(1.0, ease_ * 2.6)
	var bound := sin(turn + 0.6)
	var high := lerpf(1.0, 0.82 if wolf else 0.9, moving) + lerpf(0.025 * sin(turn * 2.0), 0.1 * bound, gallop) * moving
	_body.position.y = lerpf(_body.position.y, (high - 1.0) * _body.scale.y, quick)
	_body.rotation.x = lerpf(_body.rotation.x, 0.17 * cos(turn + 0.6) * gallop * moving + _hit * 0.2, quick)
	_body.rotation.z = 0.0
	for i in 4:
		var front := i < 2
		var walk: float = [0.25, 0.75, 0.0, 0.5][i]
		var run: float = [0.48, 0.6, 0.0, 0.12][i]
		var part := _phase + lerpf(walk, run, gallop)
		var stands := lerpf(0.62, 0.36, gallop)
		var to := foot(part, stands, lerpf(1.0, 1.25, gallop) * moving, lerpf(0.2 if wolf else 0.26, 0.36, gallop) * moving, 1.15)
		var blade := maxf(0.0, sin(PI * clampf(fposmod(part, 1.0) / stands, 0.0, 1.0)))  # the shoulder of the leg that carries it stands up
		_legs[i].position.y = lerpf(_legs[i].position.y, 1.0 + (0.1 if front else 0.05) * blade * moving * (1.0 - gallop), quick)
		_reach(i, Vector2(to.x + (0.05 if front else -0.08), to.y), high, quick)
	var side := sin(turn + 0.9)
	_chest.rotation.z = lerpf(_chest.rotation.z, side * (0.1 if wolf else 0.12) * moving * (1.0 - gallop), ease_)
	_chest.rotation.y = lerpf(_chest.rotation.y, side * 0.09 * moving * (1.0 - gallop), ease_)
	var neck := lerpf(-0.12, -0.5 if wolf else -0.3, moving) + 0.3 * gallop
	_neck.rotation = Vector3(lerpf(_neck.rotation.x, neck, ease_), _gaze.y * 0.55 - _chest.rotation.y, -_chest.rotation.z * 0.7)
	_head.rotation = Vector3(lerpf(_head.rotation.x, -neck * 0.85 + _gaze.x * 0.6 - _body.rotation.x * 0.7 + _hit * 0.4, ease_), _gaze.y * 0.45, 0.0)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -(0.16 + 0.05 * sin(_since * 4.0) + 0.45 * gallop), ease_)
	for i in _tail.size():
		_tail[i].rotation.y = 0.2 * sin(turn * 0.5 - i * 0.9)
		_tail[i].rotation.x = lerpf(_tail[i].rotation.x, (0.35 if i == 0 else 0.0) * gallop + deg_to_rad(38.0 if i == 0 else -8.0), ease_)


func _move(_delta: float, moving: float, ease_: float, turn: float) -> void:
	if _doing in ["walk", "emerge"]:
		_stalk(moving, ease_)
		return
	_chest.rotation.z = lerpf(_chest.rotation.z, 0.0, ease_)
	var gallop := clampf((_speed - 4.0) / 2.5, 0.0, 1.0)  # from a trot to a run
	var pitch := 0.06 * sin(turn * 1.0) * gallop
	var drop := absf(sin(turn)) * 0.09 * moving - 0.05 * moving
	var neck := -0.12 * moving
	var jaw := 0.12 + 0.05 * sin(_since * 5.0)
	var shake := 0.0
	var legs: Array[Vector2] = []  # hip, knee
	for i in 4:
		var front := i < 2
		var step := (0.0 if i in [0, 3] else PI)
		step = lerpf(step, (0.0 if front else 2.4) + (0.35 if i % 2 else 0.0), gallop)
		legs.append(Vector2(sin(turn + step) * 0.62 * moving + (0.0 if front else 0.08), -maxf(0.0, cos(turn + step)) * 0.95 * moving - (0.0 if front else 0.12)))
	match _doing:
		"crouch":
			drop = -0.38
			pitch = -0.08
			neck = -0.35
			jaw = 0.4
			for i in 4:
				legs[i] = Vector2(0.75, -1.5) if i < 2 else Vector2(0.9, -1.6)
		"leap":
			var part := clampf(_since / Hunt.LEAP_TIME, 0.0, 1.0)
			pitch = lerpf(0.5, -0.45, part)
			jaw = 0.75
			for i in 4:
				legs[i] = Vector2(1.25, -0.35) if i < 2 else Vector2(-0.95, -0.2)
		"land":
			drop = -0.22 * maxf(0.0, 1.0 - _since * 2.0)
			for i in 2:
				legs[i] = Vector2(0.45, -0.7)
		"swing":
			pitch = 0.3
			neck = 0.2
			jaw = 0.8
			legs[1] = Vector2(1.7, -0.7)
		"gloat":
			var out := maxf(0.0, 1.0 - _since * 2.4)
			pitch = -0.2 * out
			neck = -0.5 * out
			jaw = 0.5 * out + 0.12
			shake = 0.35 * sin(_since * 22.0) * smoothstep(0.35, 0.5, _since) * (1.0 - smoothstep(0.8, 1.1, _since))
		"draw":
			if kind == "wolf":  # shakes itself, like a wet dog
				drop = -0.15
				neck = -0.3
				shake = 0.3 * sin(_since * 24.0)
				_body.rotation.z = 0.12 * sin(_since * 24.0 + 1.0)
			else:  # a deep breath
				pitch = 0.2
				neck = 0.45
				jaw = 0.1 + 0.5 * _since
		"throw":
			_body.rotation.z = 0.0
			pitch = -0.1
			neck = -0.3
			jaw = 1.0
			for i in 2:
				legs[i] = Vector2(0.45, -0.3)
		"rear":
			pitch = 0.42 * smoothstep(0.0, 0.7, _since)
			drop = 0.12
			neck = 0.4
			jaw = 0.3
			for i in 4:
				legs[i] = Vector2(1.1 + 0.2 * sin(_since * 9.0 + i), -1.3) if i < 2 else Vector2(-0.35, -0.1)
		"roar":
			pitch = -0.12
			drop = -0.12
			neck = -0.08
			jaw = 1.0
			shake = 0.05 * sin(_since * 38.0)
			for i in 4:
				legs[i] = Vector2(0.4, -0.2) if i < 2 else Vector2(-0.15, -0.3)
	if _doing != "leave":
		_body.position.y = lerpf(_body.position.y, drop, ease_)
	_body.rotation.x = lerpf(_body.rotation.x, pitch + _hit * 0.2, ease_)
	for i in 4:
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, legs[i].x, ease_)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, legs[i].y, ease_)
	_neck.rotation.x = lerpf(_neck.rotation.x, neck + 0.05 * sin(turn * 2.0) * moving, ease_)
	_neck.rotation.y = shake
	_head.rotation.x = lerpf(_head.rotation.x, -neck * 0.6 + _hit * 0.4 + (0.25 if _doing == "roar" else 0.0), ease_)
	_jaw.rotation.x = lerpf(_jaw.rotation.x, -jaw, ease_)
	for i in _tail.size():
		_tail[i].rotation.y = 0.16 * sin(Time.get_ticks_msec() / 260.0 - i * 0.8)
