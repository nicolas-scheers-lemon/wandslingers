class_name ShoreLife
extends Node3D
## What moves by the sea and on the way to it: sheep on the downs, gulls that fly up when you come near, crabs that would
## rather not, the lighthouse's beam and the fire on the cliff. Only to look at, so every machine minds its own.

const SHEEP: Array[Vector2] = [Vector2(-5.2, -87.4), Vector2(-7.6, -84.2), Vector2(4.9, -82.6), Vector2(7.6, -84.0), Vector2(9.4, -87.6), Vector2(-12.5, -88.5)]
const PERCHES: Array[Vector3] = [Vector3(6.4, 14.62, -91.6), Vector3(-1.4, 15.75, -92.2), Vector3(17.05, 1.32, -114.2), Vector3(14.95, 1.32, -121.4), Vector3(1.6, 0.75, -110.2), Vector3(29.0, 2.25, -105.6), Vector3(-5.4, 0.35, -109.0), Vector3(21.4, 0.1, -107.8)]
const ROUND := 9.0  # seconds, for the lighthouse

var game: Game
var _sheep: Array[Dictionary] = []
var _gulls: Array[Dictionary] = []
var _crabs: Array[Dictionary] = []
var _lamp := Node3D.new()
var _flames: Array[MeshInstance3D] = []
var _next_cry := 6.0
var _time := 0.0


func _ready() -> void:
	for i in SHEEP.size():
		_sheep.append(_make_sheep(i))
	for i in PERCHES.size() + 2:
		_gulls.append(_make_gull(i))
	for i in 9:
		_crabs.append(_make_crab(i))
	LairShore.thin_out(self)
	_make_beam()
	_make_fire()


func _process(delta: float) -> void:
	_time += delta
	var eye := get_viewport().get_camera_3d()
	visible = eye != null and eye.global_position.z < -48.0
	if not visible:
		return
	var near: Array[Vector3] = []
	for p: Player in game.players.values():
		if not p.is_bot:
			near.append(p.global_position)
	_lamp.rotation.y = fmod(Time.get_ticks_msec() / 1000.0 / ROUND, 1.0) * TAU
	for i in _flames.size():
		_flames[i].scale = Vector3.ONE * (1.0 + 0.1 * sin(_time * 7.0 + i * 2.0))
	for s in _sheep:
		_graze(s, near, delta)
	for g in _gulls:
		_fly(g, near, delta)
	for c in _crabs:
		_scuttle(c, near, delta)
	_next_cry -= delta
	if _next_cry < 0.0:
		_next_cry = randf_range(7.0, 16.0)
		if eye.global_position.z < -80.0:
			game.sounds.play_at("gull", (_gulls.pick_random().node as Node3D).global_position, -8.0)


static func _closest(where: Vector3, near: Array[Vector3]) -> Vector3:
	var best := Vector3.INF
	for n in near:
		if best == Vector3.INF or n.distance_squared_to(where) < best.distance_squared_to(where):
			best = n
	return best


static func _skin(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := LairPlace.paint(color, glow)
	if glow == 0.0:
		Arena.wear(m)
		m.uv1_world_triplanar = false
		m.uv1_scale = Vector3.ONE * 1.5
	return m


# --- Sheep ---

func _make_sheep(i: int) -> Dictionary:
	var it := Node3D.new()
	add_child(it)
	it.position = Vector3(SHEEP[i].x, LairShore.downs(SHEEP[i].y), SHEEP[i].y)
	it.rotation.y = i * 2.3
	var wool := _skin(Color(0.8, 0.77, 0.7) if i != 3 else Color(0.2, 0.18, 0.2))
	var dark := _skin(Color(0.13, 0.11, 0.12))
	for tuft: Array in [[Vector3(0, 0.62, 0), 0.82], [Vector3(0, 0.66, 0.38), 0.68], [Vector3(0, 0.68, -0.34), 0.66], [Vector3(0.2, 0.72, 0.1), 0.55], [Vector3(-0.2, 0.7, 0.16), 0.55], [Vector3(0.12, 0.8, -0.2), 0.45], [Vector3(-0.1, 0.84, 0.3), 0.42], [Vector3(0, 0.72, 0.68), 0.24]]:
		LairPlace.part(it, LairPlace.ball(7), wool, tuft[0], Vector3(0, i * 40 + tuft[1] * 200, 0), Vector3(1.0, 0.86, 1.0) * float(tuft[1]))
	for leg in 4:
		LairPlace.part(it, LairPlace.cone(0.05, 0.045, 0.4, 5), dark, Vector3(0.18 if leg % 2 else -0.18, 0.18, 0.32 if leg < 2 else -0.28))
	var neck := Node3D.new()
	neck.position = Vector3(0, 0.8, -0.55)
	it.add_child(neck)
	LairPlace.part(neck, LairPlace.ball(8), dark, Vector3(0, 0.02, -0.17), Vector3(28, 0, 0), Vector3(0.26, 0.28, 0.46))
	LairPlace.part(neck, LairPlace.ball(7), wool, Vector3(0, 0.17, -0.03), Vector3.ZERO, Vector3(0.3, 0.2, 0.26))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(neck, LairPlace.ball(6), dark, Vector3(0.19 * side, 0.1, -0.06), Vector3(0, 0, -24 * side), Vector3(0.22, 0.07, 0.11))
		LairPlace.part(neck, LairPlace.ball(8), LairPlace.paint(Color(0.95, 0.93, 0.8), 0.35), Vector3(0.105 * side, 0.09, -0.24), Vector3.ZERO, Vector3.ONE * 0.12)
		LairPlace.part(neck, LairPlace.ball(7), LairPlace.paint(Color(0.02, 0.02, 0.03)), Vector3(0.12 * side, 0.09, -0.285), Vector3.ZERO, Vector3.ONE * 0.075)
	if i == 2:  # it found this
		var felt := _skin(Color(0.3, 0.18, 0.45))
		LairPlace.part(neck, LairPlace.cone(0.27, 0.28, 0.03, 10), felt, Vector3(0, 0.27, -0.02), Vector3(6, 0, 9))
		LairPlace.part(neck, LairPlace.cone(0.02, 0.16, 0.4, 8), felt, Vector3(-0.04, 0.46, -0.02), Vector3(6, 0, 14))
	return {"node": it, "neck": neck, "luck": i * 1.7, "hop": -1.0, "from": it.position, "to": it.position, "home": it.position}


func _graze(s: Dictionary, near: Array[Vector3], delta: float) -> void:
	var it: Node3D = s.node
	var who := _closest(it.position, near)
	var away := it.position.distance_to(who) if who != Vector3.INF else INF
	var neck: Node3D = s.neck
	var down := -0.95 + 0.12 * sin(_time * 6.0 + s.luck) if sin(_time * 0.35 + s.luck) > -0.35 else 0.1
	var look := 0.25 * sin(_time * 0.5 + s.luck)
	if away < 6.5:  # it looks at you, and goes on chewing
		var to := it.to_local(who + Vector3.UP)
		down = 0.12 + 0.04 * sin(_time * 8.0)
		look = clampf(atan2(-to.x, -to.z), -1.25, 1.25)
	neck.rotation.x = lerpf(neck.rotation.x, down, minf(1.0, delta * 4.0))
	neck.rotation.y = lerp_angle(neck.rotation.y, look, minf(1.0, delta * 4.0))
	if s.hop < 0.0:
		if away < 1.9:
			var way := (it.position - who) * Vector3(1, 0, 1)
			way = way.normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 2.6
			var to := it.position + way
			if absf(to.x) > 24.0 or to.z > -81.5 or to.z < -91.0 or absf(to.x - LairShore.way_x(to.z)) < 2.2:
				to = s.home
			s.from = it.position
			s.to = Vector3(to.x, LairShore.downs(to.z), to.z)
			s.hop = 0.0
			game.sounds.play_at("baa", it.position, -3.0)
		return
	s.hop = minf(1.0, s.hop + delta / 0.8)
	var way: Vector3 = s.to - s.from
	if way.length() > 0.1:
		it.rotation.y = lerp_angle(it.rotation.y, atan2(-way.x, -way.z), minf(1.0, delta * 9.0))
	it.position = (s.from as Vector3).lerp(s.to, s.hop)
	it.position.y = LairShore.downs(it.position.z) + absf(sin(s.hop * TAU)) * 0.38
	if s.hop >= 1.0:
		s.hop = -1.0


# --- Gulls ---

func _make_gull(i: int) -> Dictionary:
	var it := Node3D.new()
	add_child(it)
	var white := _skin(Color(0.85, 0.85, 0.83))
	var grey := _skin(Color(0.45, 0.48, 0.54))
	var beak := _skin(Color(0.95, 0.65, 0.15))
	LairPlace.part(it, LairPlace.ball(8), white, Vector3(0, 0.2, 0.02), Vector3(-10, 0, 0), Vector3(0.24, 0.23, 0.48))
	LairPlace.part(it, LairPlace.ball(8), white, Vector3(0, 0.37, -0.2), Vector3.ZERO, Vector3(0.2, 0.19, 0.21))
	LairPlace.part(it, LairPlace.cone(0.0, 0.045, 0.17, 5), beak, Vector3(0, 0.35, -0.36), Vector3(-96, 0, 0))
	LairPlace.part(it, LairPlace.box(), grey, Vector3(0, 0.22, 0.31), Vector3(8, 0, 0), Vector3(0.13, 0.03, 0.2))
	for side: float in [-1.0, 1.0]:
		LairPlace.part(it, LairPlace.ball(6), LairPlace.paint(Color(0.02, 0.02, 0.03)), Vector3(0.085 * side, 0.4, -0.25), Vector3.ZERO, Vector3.ONE * 0.05)
	var legs := Node3D.new()
	it.add_child(legs)
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		LairPlace.part(legs, LairPlace.cone(0.012, 0.012, 0.14, 4), beak, Vector3(0.06 * side, 0.05, 0))
		var wing := Node3D.new()
		wing.position = Vector3(0.09 * side, 0.26, -0.02)
		it.add_child(wing)
		LairPlace.part(wing, LairPlace.box(), grey, Vector3(0.24 * side, 0, 0), Vector3(0, -8 * side, 0), Vector3(0.48, 0.025, 0.2))
		LairPlace.part(wing, LairPlace.box(), white, Vector3(0.24 * side, -0.005, 0.1), Vector3(0, -8 * side, 0), Vector3(0.46, 0.02, 0.06))
		var end := Node3D.new()
		end.position = Vector3(0.47 * side, 0, 0.03)
		wing.add_child(end)
		LairPlace.part(end, LairPlace.box(), grey, Vector3(0.19 * side, 0, 0.03), Vector3(0, -20 * side, 0), Vector3(0.42, 0.02, 0.15))
		LairPlace.part(end, LairPlace.box(), LairPlace.paint(Color(0.05, 0.05, 0.07)), Vector3(0.41 * side, 0, 0.12), Vector3(0, -30 * side, 0), Vector3(0.14, 0.018, 0.1))
		wings.append(wing)
		wings.append(end)
	var home: Vector3 = PERCHES[i] if i < PERCHES.size() else Vector3.INF  # two never sit
	it.position = home if i < PERCHES.size() else Vector3(0, 12, -115)
	it.rotation.y = i * 1.9
	return {"node": it, "wings": wings, "legs": legs, "home": home, "luck": i * 2.1, "up": 0.0 if i < PERCHES.size() else 1.0, "left": 0.0, "speed": Vector3.ZERO}


func _fly(g: Dictionary, near: Array[Vector3], delta: float) -> void:
	var it: Node3D = g.node
	var home: Vector3 = g.home
	var sits: bool = g.up == 0.0
	if home != Vector3.INF:
		var who := _closest(home, near)
		var away := home.distance_to(who) if who != Vector3.INF else INF
		if sits and away < 4.2:
			g.up = 1.0
			g.left = randf_range(9.0, 16.0)
			g.speed = ((home - who) * Vector3(1, 0, 1)).normalized() * 3.0 + Vector3.UP * 3.5
			game.sounds.play_at("gull", home, -4.0)
		elif not sits:
			g.left -= delta
			if g.left < 0.0 and away < 8.0:
				g.left = 3.0
	var wings: Array[Node3D] = g.wings
	(g.legs as Node3D).visible = sits
	for i in 4:
		wings[i].scale = Vector3(0.62, 1, 1) if sits else Vector3.ONE
	if sits:
		wings[0].rotation = Vector3(1.5, 1.42, 0)  # folded along its back
		wings[2].rotation = Vector3(1.5, -1.42, 0)
		wings[1].rotation = Vector3(0, 0.12, 0)
		wings[3].rotation = Vector3(0, -0.12, 0)
		it.rotation = Vector3(0.05 * maxf(0.0, sin(_time * 1.1 + g.luck * 3.0)), it.rotation.y + delta * 0.6 * signf(sin(_time * 0.3 + g.luck)) * float(sin(_time * 0.9 + g.luck) > 0.93), 0)
		return
	var goal := Vector3(6.0 * sin(g.luck) + (9.0 + g.luck * 0.5) * sin(_time * 0.36 + g.luck), 9.5 + 3.0 * sin(_time * 0.23 + g.luck * 2.0) + g.luck * 0.35, -117.0 + 8.0 * cos(_time * 0.36 + g.luck))
	var landing: bool = home != Vector3.INF and g.left < 0.0
	if landing:
		goal = home
	var to := goal - it.position
	var pace := clampf(to.length() * 1.6, 0.8, 6.5) if landing else 5.5
	g.speed = (g.speed as Vector3).lerp(to.normalized() * pace, minf(1.0, delta * (2.6 if landing else 1.1)))
	it.position += g.speed * delta
	if landing and to.length() < 0.16:
		it.position = home
		it.rotation = Vector3(0, it.rotation.y, 0)
		g.up = 0.0
		return
	var way: Vector3 = g.speed
	var was := it.rotation.y
	it.rotation.y = lerp_angle(was, atan2(-way.x, -way.z), minf(1.0, delta * 3.0))
	it.rotation.z = lerpf(it.rotation.z, clampf(angle_difference(was, it.rotation.y) / maxf(delta, 0.001) * 0.5, -0.6, 0.6), minf(1.0, delta * 3.0))
	it.rotation.x = clampf(way.y * 0.08, -0.4, 0.4)
	# It beats its wings to climb, and otherwise lets the wind do it
	var beats := 1.0 if way.y > 0.4 or landing and to.length() < 2.5 else 0.12
	var beat := sin(_time * 11.0 + g.luck) * beats
	wings[0].rotation = Vector3(0, 0, -0.16 + 0.55 * beat)
	wings[2].rotation = Vector3(0, 0, 0.16 - 0.55 * beat)
	wings[1].rotation = Vector3(0, 0, 0.22 + 0.4 * sin(_time * 11.0 + g.luck - 0.8) * beats)
	wings[3].rotation = Vector3(0, 0, -0.22 - 0.4 * sin(_time * 11.0 + g.luck - 0.8) * beats)


# --- Crabs ---

func _make_crab(i: int) -> Dictionary:
	var it := Node3D.new()
	add_child(it)
	it.position = Vector3([-20.0, -15.0, -9.0, -2.0, 2.2, 7.0, 12.0, 19.0, 26.0][i], 0, -107.0 - fmod(i * 1.7, 2.0))
	it.scale = Vector3.ONE * (0.8 + 0.11 * (i * 5 % 7))
	var shell := _skin([Color(0.85, 0.3, 0.18), Color(0.8, 0.42, 0.2), Color(0.35, 0.42, 0.62)][i % 3])
	LairPlace.part(it, LairPlace.ball(8), shell, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(0.36, 0.16, 0.26))
	var legs: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		LairPlace.part(it, LairPlace.cone(0.012, 0.012, 0.1, 4), shell, Vector3(0.06 * side, 0.23, -0.09))
		LairPlace.part(it, LairPlace.ball(7), LairPlace.paint(Color(0.96, 0.94, 0.85), 0.3), Vector3(0.06 * side, 0.3, -0.09), Vector3.ZERO, Vector3.ONE * 0.085)
		LairPlace.part(it, LairPlace.ball(6), LairPlace.paint(Color(0.02, 0.02, 0.03)), Vector3(0.06 * side, 0.3, -0.125), Vector3.ZERO, Vector3.ONE * 0.05)
		for k in 3:
			var leg := Node3D.new()
			leg.position = Vector3(0.15 * side, 0.12, -0.04 + 0.08 * k)
			it.add_child(leg)
			LairPlace.part(leg, LairPlace.cone(0.012, 0.02, 0.17, 4), shell, Vector3(0.07 * side, 0.02, 0), Vector3(0, 0, -70 * side))
			LairPlace.part(leg, LairPlace.cone(0.005, 0.015, 0.16, 4), shell, Vector3(0.16 * side, -0.04, 0), Vector3(0, 0, -160 * side))
			legs.append(leg)
		var claw := Node3D.new()
		claw.position = Vector3(0.15 * side, 0.15, -0.13)
		it.add_child(claw)
		var big := 1.5 if side > 0.0 else 1.0
		LairPlace.part(claw, LairPlace.ball(7), shell, Vector3(0.06 * side, 0.03, -0.08), Vector3(0, 20 * side, 0), Vector3(0.11, 0.08, 0.17) * big)
		LairPlace.part(claw, LairPlace.cone(0.0, 0.03, 0.12, 4), shell, Vector3(0.03 * side, 0.05, -0.19 * big), Vector3(-90, 0, 0), Vector3.ONE * big)
		LairPlace.part(claw, LairPlace.cone(0.0, 0.03, 0.12, 4), shell, Vector3(0.09 * side, 0.03, -0.19 * big), Vector3(-90, 0, 0), Vector3.ONE * big)
		legs.append(claw)
	return {"node": it, "legs": legs, "home": it.position.x, "goal": it.position.x, "wait": randf() * 4.0, "luck": i * 1.3}


func _scuttle(c: Dictionary, near: Array[Vector3], delta: float) -> void:
	var it: Node3D = c.node
	var who := _closest(it.position, near)
	var away := it.position.distance_to(who) if who != Vector3.INF else INF
	c.wait -= delta
	var fright := away < 2.4
	if fright:
		c.goal = it.position.x + (2.5 if it.position.x > who.x else -2.5)
		c.wait = 3.0
	elif c.wait < 0.0:
		c.wait = randf_range(2.0, 6.0)
		c.goal = c.home + randf_range(-1.8, 1.8)
	c.goal = clampf(c.goal, c.home - 5.0, c.home + 5.0)
	var step: float = c.goal - it.position.x
	var going := absf(step) > 0.05
	it.position.x = move_toward(it.position.x, c.goal, delta * (3.4 if fright or absf(step) > 2.2 else 0.9))
	it.position.y = LairCliffs.sand(it.position.z) + 0.02 + (0.02 * absf(sin(_time * 22.0)) if going else 0.0)
	it.rotation.y = 0.25 * sin(c.luck)
	var legs: Array[Node3D] = c.legs
	for i in legs.size():
		if i % 4 == 3:  # its claws, up when you are near
			legs[i].rotation.x = lerpf(legs[i].rotation.x, 0.75 + 0.2 * sin(_time * 12.0 + i) if away < 3.4 else 0.1 * sin(_time * 1.5 + c.luck), minf(1.0, delta * 9.0))
		else:
			legs[i].rotation.z = 0.35 * sin(_time * 24.0 + i * 2.2) if going else 0.0


# --- Lights ---

func _make_beam() -> void:
	add_child(_lamp)
	_lamp.position = LairShore.LIGHTHOUSE + Vector3(0.6, 8.55, 0.3)
	var glare := ShaderMaterial.new()
	glare.shader = preload("res://shaders/searchlight.gdshader")
	glare.set_shader_parameter("color", Color(1.0, 0.92, 0.72))
	glare.set_shader_parameter("strength", 0.13)
	for side: float in [0.0, PI]:
		var arm := Node3D.new()
		arm.rotation = Vector3(-0.13, side, 0)
		_lamp.add_child(arm)
		var beam := LairPlace.part(arm, LairPlace.cone(4.2, 0.35, 60.0, 14), glare, Vector3(0, 0, -30.3), Vector3(-90, 0, 0))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(beam.mesh as CylinderMesh).cap_top = false
		(beam.mesh as CylinderMesh).cap_bottom = false
		var spot := SpotLight3D.new()
		spot.light_color = Color(1.0, 0.86, 0.6)
		spot.light_energy = 9.0
		spot.spot_range = 80.0
		spot.spot_angle = 9.0
		spot.spot_attenuation = 0.5
		spot.position.z = -2.0
		arm.add_child(spot)


func _make_fire() -> void:
	var blaze := ShaderMaterial.new()
	blaze.shader = preload("res://shaders/flame.gdshader")
	blaze.set_shader_parameter("tail", 0.8)
	for i in 3:
		var hold := Node3D.new()
		hold.position = LairShore.BEACON + Vector3([0.0, 0.2, -0.18][i], [1.75, 1.6, 1.6][i], [0.0, 0.12, -0.1][i])
		hold.rotation_degrees.x = -90.0  # its tongues go up
		add_child(hold)
		_flames.append(LairPlace.part(hold, LairPlace.ball(14), blaze, Vector3.ZERO, Vector3.ZERO, Vector3.ONE))
		(_flames[i].mesh as SphereMesh).radius = [0.55, 0.38, 0.36][i]
		(_flames[i].mesh as SphereMesh).height = [1.1, 0.76, 0.72][i]
