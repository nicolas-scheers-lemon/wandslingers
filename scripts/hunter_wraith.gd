extends Hunter
## Rimehold's hunter: a professor who froze to death and has not noticed. It floats, and its breath is cold.

const FROST := Color(0.5, 0.85, 1.0)
const HIGH := 6.0  # it comes down with the snow

var _breath: CPUParticles3D
var _mist: CPUParticles3D
var _frosted := 0.0  # metres since the ground last froze
var _heart: StandardMaterial3D  # what shines in the hood; it fills before the breath


func _prepare() -> void:
	voice = "moan"
	tread = ""
	stride = 4.6  # from one pull to the next


func _build() -> void:
	var cloth := _hide(Color(0.17, 0.24, 0.34), 3)
	var worn := _hide(Color(0.1, 0.14, 0.22), 3)
	var ice := _plain(Color(0.55, 0.85, 1.0), 0.55)
	ice.roughness = 0.2
	var bone := _hide(Color(0.62, 0.74, 0.82), 2)
	_chest = _pivot(_body, Vector3(0, 1.45, 0))
	_part(_chest, _cone(0.26, 0.5, 1.0, 9), cloth, Vector3(0, -0.05, 0), Vector3.ZERO, Vector3(1, 1, 0.8))
	_part(_chest, _ball(), cloth, Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(0.95, 0.42, 0.58))
	for i in 12:  # rags for a hem
		var turn := TAU * i / 12.0
		var rag := _pivot(_chest, Vector3(sin(turn) * 0.42, -0.35, cos(turn) * 0.33), Vector3(0, rad_to_deg(turn), 0))
		var long := 0.75 + 0.28 * ((i * 5) % 4) / 3.0
		_part(rag, _cone(0.17, 0.03, long, 4), cloth if i % 2 else worn, Vector3(0, -long / 2, 0), Vector3.ZERO, Vector3(1.1, 1, 0.28))
		_tails.append(rag)
	for i in 5:  # a chain of office, iced over
		var a := lerpf(-1.0, 1.0, i / 4.0)
		_part(_chest, _ball(), ice, Vector3(sin(a) * 0.27, 0.42 - cos(a) * 0.3, -0.34), Vector3.ZERO, Vector3.ONE * (0.13 if i == 2 else 0.08))
	_head = _pivot(_chest, Vector3(0, 0.68, -0.08))
	_part(_head, _ball(), cloth, Vector3(0, 0.12, 0.08), Vector3.ZERO, Vector3(0.62, 0.68, 0.62))
	_part(_head, _cone(0.02, 0.24, 0.5, 8), cloth, Vector3(0, 0.34, 0.33), Vector3(62, 0, 0))
	_part(_head, _ball(), _plain(Color(0.01, 0.015, 0.03)), Vector3(0, 0.1, -0.09), Vector3.ZERO, Vector3(0.47, 0.54, 0.42))
	_part(_head, _ball(), bone, Vector3(0, 0.12, -0.15), Vector3.ZERO, Vector3(0.34, 0.38, 0.34))
	_part(_head, BoxMesh.new(), bone, Vector3(0, -0.11, -0.19), Vector3(10, 0, 0), Vector3(0.2, 0.2, 0.2))
	_heart = _plain(FROST, 0.6)
	_part(_head, _ball(), _heart, Vector3(0, -0.04, -0.29), Vector3.ZERO, Vector3(0.12, 0.17, 0.08))  # a mouth
	for side: float in [-1.0, 1.0]:
		_part(_head, _ball(), _plain(Color(0.02, 0.03, 0.06)), Vector3(0.08 * side, 0.15, -0.28), Vector3.ZERO, Vector3(0.14, 0.13, 0.1))
		_part(_head, _ball(), _plain(FROST, 3.5), Vector3(0.08 * side, 0.145, -0.32), Vector3.ZERO, Vector3.ONE * 0.06)
	for i in 7:  # a crown of icicles
		var a := lerpf(-1.25, 1.25, i / 6.0)
		_part(_head, _cone(0.0, 0.06, 0.5 - 0.09 * absf(i - 3.0), 5), ice, Vector3(sin(a) * 0.29, 0.46 - 0.05 * absf(i - 3.0), -cos(a) * 0.1), Vector3(-8, 0, -a * 28.0))
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_chest, Vector3(0.44 * side, 0.4, 0))
		_part(arm, _cone(0.17, 0.2, 0.6, 8), cloth, Vector3(0, -0.28, 0))
		var elbow := _pivot(arm, Vector3(0, -0.55, 0))
		_part(elbow, _cone(0.19, 0.3, 0.5, 8), cloth, Vector3(0, -0.2, 0))
		_part(elbow, _cone(0.045, 0.04, 0.5, 6), bone, Vector3(0, -0.42, 0))
		for i in 4:  # fingers
			_part(elbow, _cone(0.03, 0.0, 0.42 - 0.06 * absf(i - 1.0), 5), ice, Vector3(-0.09 + i * 0.06, -0.83, 0), Vector3(0, 0, (i - 1.5) * 10.0))
		_arms.append(arm)
		_elbows.append(elbow)
	_shine(FROST, 1.6)
	_body.position.y = HIGH
	var snow: Array[Color] = [Color(0.9, 0.97, 1.0, 0.0), Color(0.75, 0.92, 1.0, 0.55), Color(0.5, 0.75, 1.0, 0.0)]
	var ice_air: Array[Color] = [Color(0.9, 0.98, 1.0, 1.0), Color(0.5, 0.82, 1.0, 0.9), Color(0.3, 0.55, 0.95, 0.0)]
	_breath = SpellLooks._spray(BoxMesh.new(), ice_air, 240, 0.75, 0.13, 8.5, 10.5, Vector3.ZERO)  # splinters
	_breath.particle_flag_rotate_y = false
	_breath.angle_min = -180.0
	_breath.angle_max = 180.0
	SpellLooks._round(_breath, 0.12, Vector3(0, -0.06, -1), 24.0)
	_breath.emitting = false
	_breath.position = Vector3(0, 1.6, -0.6)
	add_child(_breath)
	var fog: Array[Color] = [Color(0.6, 0.85, 1.0, 0.16), Color(0.45, 0.7, 1.0, 0.1), Color(0.3, 0.5, 0.9, 0.0)]
	_mist = SpellLooks._spray(SpellLooks._ball(), fog, 50, 0.8, 0.8, 8.0, 9.5, Vector3.ZERO, true)
	SpellLooks._round(_mist, 0.15, Vector3(0, -0.04, -1), 16.0)
	_mist.emitting = false
	_mist.position = _breath.position
	add_child(_mist)
	var flakes := SpellLooks._spray(SpellLooks._ball(), snow, 26, 1.6, 0.16, 0.1, 0.5, Vector3(0, -0.8, 0), true)
	SpellLooks._round(flakes, 0.7)
	flakes.position.y = 1.2
	_body.add_child(flakes)


func act(what: String) -> void:
	super(what)
	_breath.emitting = what == "breath"
	_mist.emitting = _breath.emitting
	match what:
		"inhale": game.sounds.play_at("moan", chest(), 3.0)
		"breath": game.sounds.play_at("skate", chest(), 4.0)


## It does not walk: it drifts, in long slow pulls, bent over you, with everything it wears streaming behind.
func _stalk(moving: float, ease_: float) -> void:
	var hurry := clampf((_speed - 3.6) / 3.4, 0.0, 1.0)
	var pull := sin(_phase * TAU)
	var now := Time.get_ticks_msec() / 1000.0
	_body.position.y = lerpf(_body.position.y, 0.28 + (0.2 * pull + 0.05) * moving + 0.08 * sin(now * 1.9), ease_)
	_body.position.z = lerpf(_body.position.z, -0.3 * cos(_phase * TAU) * moving, ease_)
	_body.position.x = lerpf(_body.position.x, 0.16 * sin(_phase * PI) * moving, ease_)
	var lean := (0.5 + 0.12 * pull + 0.2 * hurry) * moving
	_chest.rotation = _chest.rotation.lerp(Vector3(-lean + _hit * 0.5, 0.12 * sin(_phase * PI) * moving, 0.09 * sin(_phase * PI + 0.8) * moving), ease_)
	# Arms that sweep back with every pull and come round to the front again
	for i in 2:
		var out := -1.0 if i == 0 else 1.0
		var sweep := lerpf(0.35, 0.1 - 0.85 * pull, moving)
		_arms[i].rotation = _arms[i].rotation.lerp(Vector3(sweep, 0, out * (0.45 + 0.35 * moving + 0.15 * pull)), ease_)
		_elbows[i].rotation.x = lerpf(_elbows[i].rotation.x, 0.45 + 0.3 * pull, ease_)
	_head.rotation = Vector3(lean * 0.95 + _gaze.x, _gaze.y - _chest.rotation.y, 0.3 * sin(now * 0.8) * (0.4 + 0.6 * moving))
	_heart.emission_energy_multiplier = lerpf(_heart.emission_energy_multiplier, 1.3 + 0.7 * pull, ease_)
	for i in _tails.size():
		var back := cos(_tails[i].rotation.y)
		_tails[i].rotation.x = lerpf(_tails[i].rotation.x, -0.16 * back - (1.0 + 0.3 * hurry - 0.25 * pull) * moving * back * (1.0 if back > 0.0 else 0.45) + 0.17 * sin(now * 5.0 + i * 1.9), ease_)


## And the ground freezes where it was.
func _process(delta: float) -> void:
	super(delta)
	_frosted += _speed * delta
	if _frosted > 0.7 and _doing == "walk":
		_frosted = 0.0
		_mark(global_position + global_basis * Vector3(randf_range(-0.35, 0.35), 0, 0.3), Color(0.4, 0.68, 0.85, 0.22), randf_range(0.3, 0.6), 2.6)


func _move(_delta: float, moving: float, ease_: float, _turn: float) -> void:
	if _doing in ["walk", "emerge"]:
		_stalk(moving, ease_)
		return
	var left := Vector3(0.5 + 0.12 * sin(_since * 2.1), 0, -0.3)
	var right := Vector3(0.5 + 0.12 * sin(_since * 2.1 + 1.0), 0, 0.3)
	var bend := 0.5
	var lean := 0.28 * moving
	var glow := 0.6
	match _doing:
		"swing":
			right = Vector3(2.6, 0, 0.4)
			lean = -0.2
		"gloat", "land":
			var out := maxf(0.0, 1.0 - _since * 2.0)
			right = Vector3(1.2, 0, -0.3).lerp(right, 1.0 - out)
			lean = 0.4 * out
		"inhale":
			left = Vector3(-0.3, 0, -1.3)
			right = Vector3(-0.3, 0, 1.3)
			lean = -0.4
			glow = 0.6 + 5.0 * minf(1.0, _since / 0.8)
		"breath":
			left = Vector3(1.4, 0, -0.5)
			right = Vector3(1.4, 0, 0.5)
			lean = 0.3
			glow = 5.0
		"draw":
			left = Vector3(2.9, 0, -0.5)
			right = Vector3(2.9, 0, 0.5)
			lean = -0.25
			glow = 0.6 + 3.0 * minf(1.0, _since / 0.8)
		"throw":
			var fling := absf(sin(_since * PI / 0.3))
			left = Vector3(1.5 + 0.8 * fling, 0, -0.2)
			right = Vector3(2.3 - 0.8 * fling, 0, 0.2)
			lean = 0.25
			glow = 3.0
		"rise":
			_body.position.y = lerpf(HIGH, 0.0, smoothstep(0.0, 1.7, _since))
			left = Vector3(0.2, 0, -1.2)
			right = Vector3(0.2, 0, 1.2)
		"leap":
			lean = 0.5
			left = Vector3(1.8, 0, -0.6)
			right = Vector3(1.8, 0, 0.6)
	if _doing not in ["rise", "leave"]:
		_body.position.y = lerpf(_body.position.y, 0.1 + 0.09 * sin(Time.get_ticks_msec() / 520.0), ease_)
	_heart.emission_energy_multiplier = lerpf(_heart.emission_energy_multiplier, glow, ease_)
	_arms[0].rotation = _arms[0].rotation.lerp(left, ease_)
	_arms[1].rotation = _arms[1].rotation.lerp(right, ease_)
	for elbow in _elbows:
		elbow.rotation.x = lerpf(elbow.rotation.x, bend, ease_)
	_chest.rotation.x = lerpf(_chest.rotation.x, -lean + _hit * 0.5, ease_)
	_head.rotation = Vector3(lean * 0.7, 0, 0.16 * sin(_since * 1.1))
	for i in _tails.size():  # the hem trails behind
		var back := cos(_tails[i].rotation.y)
		_tails[i].rotation.x = lerpf(_tails[i].rotation.x, -0.16 * back - 0.75 * moving * back * (1.0 if back > 0.0 else 0.6) + 0.12 * sin(Time.get_ticks_msec() / 230.0 + i * 1.9), ease_)
