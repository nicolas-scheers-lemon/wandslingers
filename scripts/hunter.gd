class_name Hunter
extends Node3D
## The body of what comes at the Witching Hour, and how it moves. Feet at the origin, facing -Z. The rules are in hunt.gd.
## Here are the bouncer and the gunslinger; the others are in hunter_shade.gd, hunter_wraith.gd and hunter_beast.gd.

const RED := Color(1.0, 0.12, 0.08)
const HEX := Color(0.55, 1.0, 0.45)

const BODIES := {"shade": "res://scripts/hunter_shade.gd", "wraith": "res://scripts/hunter_wraith.gd",
	"wolf": "res://scripts/hunter_beast.gd", "lion": "res://scripts/hunter_beast.gd"}

var kind := "bouncer"
var voice := "grunt"  # what you hear when it comes
var tread := "stomp"  # its footsteps; "" for none
var tread_loud := 3.0
var stride := 2.8  # metres in two steps
var game: Game

var _doing := "walk"
var _since := 0.0
var _phase := 0.0
var _speed := 0.0
var _was := Vector3.INF
var _hit := 0.0
var _smoke: CPUParticles3D
var _body := Node3D.new()  # all of it, so it can rise, squash and sink
var _chest: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []  # left, right
var _elbows: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _muzzle: Node3D
var _tails: Array[Node3D] = []  # of a coat
var _stars: Node3D
var _gaze := Vector2.ZERO  # where its head points: up, and to the side
var _board: Node3D  # the bouncer's list


func _ready() -> void:
	add_child(_body)
	_build()


static func make(what: String) -> Hunter:
	var h: Hunter = load(BODIES[what]).new() if BODIES.has(what) else Hunter.new()
	h.kind = what
	h._prepare()
	return h


## Its voice and its step, before it is anywhere.
func _prepare() -> void:
	if kind == "gunslinger":
		voice = "rattle"
		tread = "spur"
		tread_loud = 1.0
		stride = 2.9


func _build() -> void:
	if kind == "bouncer":
		_build_bouncer()
		_shine(RED, 1.7)
	else:
		_build_gunslinger()
		_shine(HEX, 1.5)
		_body.position.y = -2.6


func _shine(color: Color, energy: float) -> void:
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = energy
	glow.omni_range = 5.5
	glow.position = Vector3(0, 1.0, -1.3)
	_body.add_child(glow)


func chest() -> Vector3:
	return global_position + Vector3.UP * 1.35


func muzzle() -> Vector3:
	if _muzzle:
		return _muzzle.global_position
	if _board:  # from his hand, but not from behind his back
		return chest() + global_basis * Vector3(-0.6, 0.75, -0.7)
	return (_head.global_position if _head else chest()) - global_basis.z * 0.6


func go_to(where: Vector3, yaw: float, _delta: float) -> void:
	global_position = where
	rotation.y = yaw


func act(what: String) -> void:
	_doing = what
	_since = 0.0
	if _stars:
		_stars.visible = what == "dazed"
	if _board:
		_board.visible = what != "throw"
	match what:
		"wind": game.sounds.play_at("grunt", chest(), 3.0)
		"aim": game.sounds.play_at("rattle", chest(), 0.0)
		"draw": game.sounds.play_at({"wolf": "snarl", "lion": "snarl"}.get(kind, voice), chest(), 3.0)
		"shoot":
			game.sounds.play_at("gunshot", muzzle())
			Effects.burst(game.effects, muzzle(), Color(1.0, 0.7, 0.3), 0.4)
		"swing": game.sounds.play_at("throw", chest(), 2.0)


func flinch() -> void:
	_hit = 1.0


## Only the one at the end of the Night Shift can be hurt. It smokes, and then it smokes more. part goes from 0 to 1.
func wound(part: float) -> void:
	if part < 0.3:
		return
	if _smoke == null:
		_smoke = SpellLooks._spray(SpellLooks._ball(), SpellLooks.SMOKE, 30, 1.1, 0.4, 0.4, 1.2, Vector3(0, 2.0, 0), true)
		_smoke.position.y = 1.4
		add_child(_smoke)
	_smoke.scale_amount_max = lerpf(0.3, 0.95, part)


## Gone, in smoke.
func leave() -> void:
	_doing = "leave"
	_since = 0.0
	SpellLooks.impact(game.effects, chest(), "cloak", 1.4)
	var tween := create_tween()
	tween.tween_property(_body, "position:y", -3.2, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_since += delta
	_hit = maxf(0.0, _hit - delta * 2.6)
	if _was != Vector3.INF and delta > 0.0:
		_speed = lerpf(_speed, ((global_position - _was) * Vector3(1, 0, 1)).length() / delta, minf(1.0, delta * 9.0))
	_was = global_position
	var before := _phase
	var hurry := clampf((_speed - 3.6) / 3.4, 0.0, 1.0)
	_phase += delta * minf(_speed, 14.0) / (stride * (1.0 + 0.35 * hurry)) * (0.55 if _doing == "charge" else 1.0)
	if tread != "" and _doing in ["walk", "charge", "emerge"] and floorf(before * 2.0) != floorf(_phase * 2.0) and _speed > 0.6:
		game.sounds.play_at(tread, global_position, tread_loud)
		_tread(int(floorf(_phase * 2.0)) % 2)
	_look(delta)
	if _doing not in ["walk", "emerge"]:  # what only a walk does
		var back := 1.0 - exp(-delta * 9.0)
		_body.position.x = lerpf(_body.position.x, 0.0, back)
		_body.position.z = lerpf(_body.position.z, 0.0, back)
		_body.rotation.y = lerpf(_body.rotation.y, 0.0, back)
		if _chest:
			_chest.rotation.y = lerpf(_chest.rotation.y, 0.0, back)
	_move(delta, clampf(_speed / 2.5, 0.0, 1.0), 1.0 - exp(-delta * 11.0), _phase * TAU)


## Its eyes never leave you.
func _look(delta: float) -> void:
	var want := Vector2.ZERO
	var prey: Player = game.players.get(game.hunt.quarry) if game else null
	if prey and _doing != "leave":
		var way := global_basis.inverse() * (prey.chest_position() - chest())
		want = Vector2(clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.6, 0.6), clampf(atan2(-way.x, -way.z), -1.1, 1.1))
	_gaze = _gaze.lerp(want, 1.0 - exp(-delta * 7.0))


## Where a foot is at this part of its step, from 0 to 1: x ahead of the hip, y above the ground. It stands still on the
## ground for "stands" of the time and then swings to the front; a late one comes down hard.
static func foot(part: float, stands: float, span: float, lift: float, late := 1.0) -> Vector2:
	part = fposmod(part, 1.0)
	if part < stands:
		return Vector2(lerpf(0.5, -0.5, part / stands) * span, 0.0)
	var t := (part - stands) / (1.0 - stands)
	return Vector2(lerpf(-0.5, 0.5, smoothstep(0.0, 0.85, t)) * span, sin(PI * pow(t, late)) * lift)


## Bends hip and knee so the foot gets to that spot. high is how far the hip is above the ground.
func _reach(i: int, to: Vector2, high: float, ease_: float) -> void:
	var thigh := 0.48
	var shin := 0.52
	var down := maxf(0.2, high - to.y)
	var far := clampf(Vector2(to.x, down).length(), 0.25, thigh + shin - 0.002)
	var hip := atan2(to.x, down) + acos(clampf((thigh * thigh + far * far - shin * shin) / (2.0 * thigh * far), -1.0, 1.0))
	var knee := acos(clampf((thigh * thigh + shin * shin - far * far) / (2.0 * thigh * shin), -1.0, 1.0)) - PI
	_legs[i].rotation.x = lerp_angle(_legs[i].rotation.x, hip, ease_)
	_knees[i].rotation.x = lerp_angle(_knees[i].rotation.x, knee, ease_)


## A foot came down.
func _tread(which: int) -> void:
	var where := global_position + global_basis * Vector3(0.33 if which else -0.33, 0.0, -0.45)
	if kind == "bouncer":
		_mark(where, Color(0.02, 0.01, 0.015, 0.8), 0.5, 2.2)
		SpellLooks._once(game.effects, where, SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), SpellLooks.DUST, 12, 0.7, 0.28, 0.8, 2.0, Vector3(0, -0.4, 0), true), 0.3, 75.0))
		_tremble(0.075)
	else:
		SpellLooks._once(game.effects, where, SpellLooks._circle(SpellLooks._spray(SpellLooks._tongue(), SpellLooks.GREEN_FIRE, 7, 0.55, 0.09, 0.5, 1.2, Vector3(0, 0.8, 0)), 0.12, 20.0))
		SpellLooks._once(game.effects, where, SpellLooks._circle(SpellLooks._spray(SpellLooks._ball(), SpellLooks.DUST, 6, 0.8, 0.2, 0.3, 0.9, Vector3(0, 0.1, 0), true), 0.15, 70.0))


## Something that stays on the ground for a while.
func _mark(where: Vector3, color: Color, size: float, lasts: float, glow := 0.0) -> void:
	var spot := MeshInstance3D.new()
	spot.mesh = _cone(1.0, 1.0, 0.02, 7)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.albedo_color = Color(color * (1.0 + glow), color.a)
	spot.material_override = ink
	spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	game.effects.add_child(spot)
	spot.global_position = where + Vector3.UP * randf_range(0.03, 0.05)
	spot.rotation.y = randf() * TAU
	spot.scale = Vector3(size * randf_range(0.8, 1.1), 1.0, size)
	var tween := spot.create_tween()
	tween.tween_property(ink, "albedo_color:a", 0.0, lasts).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(spot.queue_free)


## You feel it before you see it.
func _tremble(most: float) -> void:
	var me := game.local_player()
	if me == null or me.camera == null:
		return
	var near := 1.0 - clampf(me.global_position.distance_to(global_position) / 16.0, 0.0, 1.0)
	if near > 0.0:
		var shiver := me.camera.create_tween()
		shiver.tween_property(me.camera, "v_offset", -most * near, 0.05)
		shiver.tween_property(me.camera, "v_offset", most * near * 0.4, 0.09)
		shiver.tween_property(me.camera, "v_offset", 0.0, 0.14)


## Two ways to come for you: the bouncer plants every step like a pile driver, the gunslinger has all the time in the world.
func _stalk(moving: float, ease_: float) -> void:
	var heavy := kind == "bouncer"
	var hurry := clampf((_speed - 3.6) / 3.4, 0.0, 1.0)
	var turn := _phase * TAU
	var beat := fposmod(_phase * 2.0, 1.0)  # since the last foot came down
	var thump := exp(-beat * 6.0)
	var quick := minf(1.0, ease_ * 2.6)
	var side := sin(turn + 0.5)  # which leg carries it: 1 is the left
	var high := (0.86 if heavy else 0.9) - 0.05 * hurry
	high += (-0.09 * thump + 0.06 * sin(PI * beat)) * moving if heavy else 0.035 * sin(TAU * beat - 0.6) * moving
	high = lerpf(1.0, high, moving)
	_body.position.y = lerpf(_body.position.y, high - 1.0, quick)
	_body.position.x = lerpf(_body.position.x, -side * (0.13 if heavy else 0.07) * moving, quick)
	_body.position.z = lerpf(_body.position.z, -sin(TAU * (beat - 0.12)) * (0.13 if heavy else 0.03) * moving, quick)  # it lurches
	for i in 2:
		var to := foot(_phase + 0.5 * i, 0.5, (1.15 if heavy else 1.25) * moving, (0.42 if heavy else 0.17) * moving, 1.7 if heavy else 0.8)
		_reach(i, Vector2(to.x + _body.position.z, to.y), high + (0.0 if heavy else 0.02), quick)
	var left: Vector3
	var right: Vector3
	var bend: Vector2
	var lean: float
	if heavy:  # fists low, shoulders like doors
		left = Vector3(-side * 0.75 * moving + 0.2, 0, -0.3)
		right = Vector3(side * 0.75 * moving + 0.2, 0, 0.3)
		bend = Vector2(0.55 + 0.3 * maxf(0.0, -side), 0.55 + 0.3 * maxf(0.0, side))
		lean = 0.22 + 0.2 * hurry + 0.09 * thump * moving
	else:  # hands beside the holsters, and they stay there
		left = Vector3(-0.1 - side * 0.1 * moving, 0, -0.62)
		right = Vector3(-0.1 + side * 0.1 * moving, 0, 0.62)
		bend = Vector2(0.75, 0.75 + 0.12 * sin(_since * 7.0))
		lean = -0.1 + 0.45 * hurry
	_arms[0].rotation = _arms[0].rotation.lerp(left, ease_)
	_arms[1].rotation = _arms[1].rotation.lerp(right, ease_)
	_elbows[0].rotation.x = lerpf(_elbows[0].rotation.x, bend.x, ease_)
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, bend.y, ease_)
	var roll := side * (0.1 if heavy else -0.075) * moving
	var twist := side * (0.26 if heavy else 0.13) * moving
	_body.rotation.y = lerpf(_body.rotation.y, -twist * 0.4, ease_)
	_chest.rotation = _chest.rotation.lerp(Vector3(-lean + _hit * 0.4, twist, roll), ease_)
	# The rest of him moves; his face does not
	_head.rotation = Vector3(lean + _gaze.x - _hit * 0.35 - (0.0 if heavy else 0.2), _gaze.y - twist * 0.6, -roll + (0.0 if heavy else 0.1 * sin(_since * 0.9)))
	for i in _tails.size():
		var out: float
		if heavy:
			var ahead := cos(_tails[i].rotation.y)
			var leg := _legs[0 if sin(_tails[i].rotation.y) > 0.0 else 1].rotation.x
			out = 0.05 + maxf(0.0, leg * ahead) * 0.9 + (0.22 * thump + 0.25 * hurry * maxf(0.0, -ahead)) * moving
		else:  # streams out behind him, whatever the wind does
			out = -(0.15 + (0.62 + 0.35 * hurry) * moving + (0.16 + 0.1 * hurry) * sin(Time.get_ticks_msec() / 170.0 + i * 1.1))
		_tails[i].rotation.x = lerpf(_tails[i].rotation.x, out, ease_ * (1.0 if heavy else 0.6))


## moving goes from 0 to 1, ease_ is how much of the way to a new pose this frame may go, turn is where the legs are.
func _move(delta: float, moving: float, ease_: float, turn: float) -> void:
	if _doing in ["walk", "emerge"]:
		_stalk(moving, ease_)
		return
	var heavy := kind == "bouncer"
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var swing := sin(turn) * side
		var lift := maxf(0.0, cos(turn) * side)
		_legs[i].rotation.x = lerpf(_legs[i].rotation.x, swing * (0.55 if heavy else 0.7) * moving, ease_)
		_knees[i].rotation.x = lerpf(_knees[i].rotation.x, -lift * (0.7 if heavy else 1.0) * moving, ease_)
	# What the arms do: x lifts them to the front, z out to the side
	var left := Vector3(-sin(turn) * 0.45 * moving + 0.12, 0, -0.14)
	var right := Vector3(sin(turn) * 0.45 * moving + 0.12, 0, 0.14)
	var bend := Vector2(0.35, 0.35)
	var lean := 0.12 * moving
	var nod := 0.0
	var drop := absf(sin(turn)) * 0.07 * moving
	if heavy:
		left = Vector3(0.55, 0, -0.1)  # the list
		bend.x = 1.35
	match _doing:
		"swing":
			right = Vector3(2.7, 0, 0.35) if heavy else Vector3(-0.9, 0, 0.6)
			lean = -0.16
		"gloat", "land":
			var out := maxf(0.0, 1.0 - _since * 2.4)
			right = Vector3(1.15, 0, 0).lerp(right, 1.0 - out)
			lean = 0.45 * out
			drop -= 0.15 * out if _doing == "land" else 0.0
			nod = 0.18 * sin(_since * 9.0) if _doing == "gloat" and _since > 0.45 else 0.0  # no, no, no
		"wind":
			lean = 0.55
			drop -= 0.1
			left = Vector3(-0.9, 0, -0.5)
			right = Vector3(-0.9, 0, 0.5)
			_legs[1].rotation.x = 0.5 * sin(_since * 16.0)  # pawing the ground
		"charge":
			lean = 0.85
			left = Vector3(-1.1, 0, -0.45)
			right = Vector3(-1.1, 0, 0.45)
		"dazed":
			lean = 0.25 * sin(_since * 5.0)
			left = Vector3(0.1, 0, -0.2)
			bend = Vector2(0.2, 0.2)
		"leap":
			lean = 0.25
			left = Vector3(2.4, 0, -0.5)
			right = Vector3(2.4, 0, 0.5)
			for i in 2:
				_legs[i].rotation.x = 0.8
				_knees[i].rotation.x = -1.3
		"aim":
			right = Vector3(1.5, 0, 0.0)
			bend.y = 0.05
			lean = -0.06
		"shoot":
			right = Vector3(1.5 + 0.9 * maxf(0.0, 1.0 - _since * 3.0), 0, 0)
			bend.y = 0.05
		"draw":
			if heavy:  # way back with the list
				left = Vector3(3.0, 0, -0.35)
				bend.x = 0.9
				lean = -0.3
			else:  # the other hand over the hammer
				right = Vector3(1.35, 0, 0.1)
				left = Vector3(1.2, 0, 0.45)
				bend = Vector2(0.7, 0.15)
				lean = 0.15
		"throw":
			if heavy:
				left = Vector3(0.9, 0, 0.25)
				bend.x = 0.05
				lean = 0.5
			else:
				var kick := absf(sin(_since * PI / 0.3))
				right = Vector3(1.4 + 0.35 * (1.0 - kick), 0, 0.1)
				left = Vector3(1.2 + 0.5 * kick, 0, 0.45)
				bend = Vector2(0.7, 0.15)
		"rise":
			_body.position.y = lerpf(-2.6, 0.0, smoothstep(0.0, 1.4, _since))
			left = Vector3(2.6 - 1.6 * _since, 0, -0.3)
			right = Vector3(2.6 - 1.6 * _since, 0, 0.3)
	if _doing not in ["rise", "leave"]:
		_body.position.y = lerpf(_body.position.y, drop, ease_)
	_arms[0].rotation = _arms[0].rotation.lerp(left, ease_)
	_arms[1].rotation = _arms[1].rotation.lerp(right, ease_)
	_elbows[0].rotation.x = lerpf(_elbows[0].rotation.x, bend.x, ease_)
	_elbows[1].rotation.x = lerpf(_elbows[1].rotation.x, bend.y, ease_)
	_chest.rotation.x = lerpf(_chest.rotation.x, -lean + _hit * 0.4, ease_)
	_chest.rotation.z = lerpf(_chest.rotation.z, sin(turn) * (0.07 if heavy else 0.03) * moving, ease_)
	_head.rotation = Vector3(lean * 0.8 - _hit * 0.35, nod * 2.0, 0.12 * sin(_since * 1.3) if not heavy else 0.0)
	for i in _tails.size():
		var out := -(0.12 + 0.4 * moving + 0.1 * sin(turn * 2.0 + i * 1.7))
		if heavy:  # each panel makes way for the leg behind it
			var ahead := cos(_tails[i].rotation.y)
			var leg := _legs[0 if sin(_tails[i].rotation.y) > 0.0 else 1].rotation.x
			out = 0.03 + maxf(0.0, leg * ahead) * 0.95 + 0.04 * moving * (1.0 + sin(turn * 2.0 + i))
		_tails[i].rotation.x = lerpf(_tails[i].rotation.x, out, ease_)
	if _stars and _stars.visible:
		_stars.rotation.y += delta * 5.0


# --- Building ---

## Two metres sixty of no.
func _build_bouncer() -> void:
	var coat := _hide(Color(0.15, 0.14, 0.19), 3)
	var seam := _hide(Color(0.09, 0.08, 0.12), 3)
	var skin := _hide(Color(0.45, 0.5, 0.42), 1)
	var iron := _plain(Color(0.5, 0.48, 0.52))
	var gold := _plain(Color(0.85, 0.6, 0.15), 0.25)
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.33 * side, 1.0, 0))
		_part(hip, _cone(0.27, 0.22, 0.55), seam, Vector3(0, -0.24, 0))
		var knee := _pivot(hip, Vector3(0, -0.48, 0))
		_part(knee, _cone(0.22, 0.18, 0.5), seam, Vector3(0, -0.2, 0))
		_part(knee, BoxMesh.new(), _hide(Color(0.06, 0.055, 0.07), 3), Vector3(0, -0.43, -0.1), Vector3.ZERO, Vector3(0.36, 0.19, 0.62))
		_legs.append(hip)
		_knees.append(knee)
	_chest = _pivot(_body, Vector3(0, 1.0, 0))
	# A long straight coat, buttoned all the way up
	_part(_chest, _cone(0.7, 0.56, 1.22, 12), coat, Vector3(0, 0.6, 0), Vector3.ZERO, Vector3(1.0, 1, 0.68))
	_part(_chest, BoxMesh.new(), coat, Vector3(0, 1.17, 0.0), Vector3.ZERO, Vector3(1.62, 0.2, 0.66))
	_part(_chest, BoxMesh.new(), seam, Vector3(0.1, 0.6, -0.41), Vector3(4, 0, 0), Vector3(0.025, 1.15, 0.05))
	for row in 4:
		for side: float in [-1.0, 1.0]:
			_part(_chest, _ball(), iron, Vector3(0.17 * side, 0.2 + row * 0.24, -0.385 - row * 0.022), Vector3.ZERO, Vector3(0.08, 0.08, 0.05))
	_part(_chest, _cone(0.585, 0.585, 0.11, 12), seam, Vector3(0, 0.13, 0), Vector3.ZERO, Vector3(1.0, 1, 0.69))  # a belt
	_part(_chest, BoxMesh.new(), iron, Vector3(0, 0.13, -0.41), Vector3.ZERO, Vector3(0.17, 0.14, 0.04))
	for i in 10:
		var turn := TAU * (i + 0.5) / 10.0
		var tail := _pivot(_body, Vector3(sin(turn) * 0.52, 1.12, -cos(turn) * 0.35), Vector3(0, -rad_to_deg(turn), 0))
		_part(tail, BoxMesh.new(), coat, Vector3(0, -0.43, 0), Vector3.ZERO, Vector3(0.36 if absf(sin(turn)) < 0.9 else 0.3, 0.92, 0.05))
		_tails.append(tail)
	for side: float in [-1.0, 1.0]:  # a collar, turned up
		_part(_chest, BoxMesh.new(), coat, Vector3(0.24 * side, 1.4, -0.04), Vector3(-8, 24 * side, -12 * side), Vector3(0.07, 0.36, 0.44))
		_part(_chest, BoxMesh.new(), seam, Vector3(0.21 * side, 1.02, -0.45), Vector3(4, 0, 20 * side), Vector3(0.2, 0.42, 0.04))
	_part(_chest, BoxMesh.new(), coat, Vector3(0, 1.4, 0.2), Vector3(8, 0, 0), Vector3(0.46, 0.36, 0.07))
	_part(_chest, _cone(0.2, 0.26, 0.3), skin, Vector3(0, 1.38, 0))
	for i in 7:  # a chain
		var a := lerpf(-1.1, 1.1, i / 6.0)
		_part(_chest, _ball(), gold, Vector3(sin(a) * 0.24, 1.27 - cos(a) * 0.2, -0.5), Vector3.ZERO, Vector3.ONE * 0.1)
	_head = _pivot(_chest, Vector3(0, 1.58, -0.04))
	_part(_head, _ball(), skin, Vector3(0, 0.12, 0), Vector3.ZERO, Vector3(0.52, 0.56, 0.52))
	_part(_head, BoxMesh.new(), skin, Vector3(0, -0.05, -0.12), Vector3(-6, 0, 0), Vector3(0.44, 0.2, 0.32))  # a jaw
	_part(_head, BoxMesh.new(), _plain(Color(0.12, 0.07, 0.08)), Vector3(0, 0.0, -0.285), Vector3(0, 0, 3), Vector3(0.24, 0.035, 0.02))
	_part(_head, BoxMesh.new(), skin, Vector3(0, 0.245, -0.22), Vector3(12, 0, 0), Vector3(0.46, 0.08, 0.14))  # a brow
	for side: float in [-1.0, 1.0]:
		_part(_head, BoxMesh.new(), _plain(RED, 3.5), Vector3(0.115 * side, 0.18, -0.25), Vector3(0, 0, -14 * side), Vector3(0.13, 0.05, 0.05))
		_part(_head, _ball(), skin, Vector3(0.27 * side, 0.1, 0), Vector3.ZERO, Vector3(0.1, 0.18, 0.13))
		_part(_head, _cone(0.0, 0.035, 0.13), _plain(Color(0.9, 0.85, 0.7)), Vector3(0.13 * side, 0.07, -0.28))
	for i in 3:  # an earpiece
		_part(_head, _ball(), _plain(Color(0.9, 0.9, 0.85), 0.3), Vector3(0.3, 0.02 - i * 0.07, 0.03 + i * 0.03), Vector3.ZERO, Vector3.ONE * 0.05)
	_part(_head, _cone(0.42, 0.42, 0.05, 12), seam, Vector3(0, 0.36, 0), Vector3(3, 0, 4))
	_part(_head, _cone(0.04, 0.25, 0.55, 9), seam, Vector3(-0.02, 0.62, 0.02), Vector3(6, 0, 8))
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_chest, Vector3(0.86 * side, 1.12, 0))
		_part(arm, _ball(), coat, Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(0.46, 0.44, 0.48))
		_part(arm, _cone(0.21, 0.18, 0.62), coat, Vector3(0, -0.28, 0))
		var elbow := _pivot(arm, Vector3(0, -0.58, 0))
		_part(elbow, _cone(0.18, 0.2, 0.44), coat, Vector3(0, -0.14, 0))
		_part(elbow, _cone(0.22, 0.22, 0.1), seam, Vector3(0, -0.32, 0))
		_part(elbow, _ball(), skin, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(0.44, 0.42, 0.42))
		for k in 3:
			_part(elbow, _ball(), skin, Vector3(-0.12 + k * 0.12, -0.63, -0.12), Vector3.ZERO, Vector3(0.14, 0.18, 0.16))
		if side < 0.0:  # the list. You are not on it
			_board = _pivot(elbow, Vector3(0.05, -0.62, -0.2), Vector3(-70, 0, 8))
			_part(_board, BoxMesh.new(), _hide(Color(0.4, 0.26, 0.15), 3), Vector3.ZERO, Vector3.ZERO, Vector3(0.44, 0.6, 0.03))
			_part(_board, BoxMesh.new(), _plain(Color(0.86, 0.8, 0.66), 0.15), Vector3(0, -0.02, 0.022), Vector3.ZERO, Vector3(0.37, 0.5, 0.012))
			for line in 6:
				_part(_board, BoxMesh.new(), _plain(Color(0.7, 0.05, 0.05) if line % 2 else Color(0.15, 0.12, 0.12)), Vector3(-0.02, 0.17 - line * 0.075, 0.03), Vector3.ZERO, Vector3(0.27 - 0.05 * (line % 3), 0.022, 0.01))
		_arms.append(arm)
		_elbows.append(elbow)
	_stars = _pivot(_head, Vector3(0, 0.75, 0))
	for i in 5:
		_part(_stars, BoxMesh.new(), _plain(Color(1.0, 0.8, 0.3), 2.0), Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0)) * 0.6, Vector3(45, i * 40, 45), Vector3.ONE * 0.11)
	_stars.visible = false


## Quicker on the draw than when he was alive.
func _build_gunslinger() -> void:
	var bone := _hide(Color(0.86, 0.79, 0.63), 2)
	var duster := _hide(Color(0.36, 0.25, 0.19), 3)
	var lining := _hide(Color(0.2, 0.13, 0.12), 3)
	var black := _hide(Color(0.11, 0.09, 0.1), 3)
	var iron := _plain(Color(0.55, 0.5, 0.45))
	for side: float in [-1.0, 1.0]:
		var hip := _pivot(_body, Vector3(0.15 * side, 1.12, 0))
		_part(hip, _cone(0.07, 0.05, 0.56), bone, Vector3(0, -0.27, 0))
		var knee := _pivot(hip, Vector3(0, -0.55, 0))
		_part(knee, _ball(), bone, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.15)
		_part(knee, _cone(0.05, 0.05, 0.3), bone, Vector3(0, -0.14, 0))
		_part(knee, _cone(0.13, 0.1, 0.34), black, Vector3(0, -0.37, 0))
		_part(knee, BoxMesh.new(), black, Vector3(0, -0.52, -0.09), Vector3.ZERO, Vector3(0.17, 0.1, 0.38))
		_part(knee, _cone(0.1, 0.1, 0.02, 6), iron, Vector3(0, -0.48, 0.18), Vector3(0, 0, 90))  # a spur
		_legs.append(hip)
		_knees.append(knee)
	_chest = _pivot(_body, Vector3(0, 1.12, 0))
	_part(_chest, _ball(), bone, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(0.42, 0.2, 0.26))
	_part(_chest, _cone(0.05, 0.05, 0.85), bone, Vector3(0, 0.42, 0.06))
	for i in 4:
		var rib := TorusMesh.new()
		rib.outer_radius = 0.25 - absf(i - 1.6) * 0.022
		rib.inner_radius = rib.outer_radius - 0.055
		rib.rings = 10
		rib.ring_segments = 5
		_part(_chest, rib, bone, Vector3(0, 0.36 + i * 0.125, -0.02), Vector3(8, 0, 0), Vector3(1, 1.15, 0.78))
	_part(_chest, _cone(0.31, 0.31, 0.07, 10), black, Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(0.85, 1, 0.65))  # a gun belt
	_part(_chest, BoxMesh.new(), _plain(Color(0.9, 0.65, 0.2), 0.3), Vector3(0, 0.05, -0.2), Vector3.ZERO, Vector3(0.13, 0.1, 0.04))
	# A long coat, open at the front
	for side: float in [-1.0, 1.0]:
		_part(_chest, BoxMesh.new(), duster, Vector3(0.29 * side, 0.48, 0.03), Vector3(0, -12 * side, -4 * side), Vector3(0.13, 0.86, 0.42))
		_part(_chest, BoxMesh.new(), lining, Vector3(0.2 * side, 0.62, -0.2), Vector3(0, 0, 16 * side), Vector3(0.12, 0.6, 0.04))
		_part(_chest, _ball(), duster, Vector3(0.36 * side, 0.86, 0.02), Vector3.ZERO, Vector3(0.32, 0.24, 0.34))
	_part(_chest, BoxMesh.new(), duster, Vector3(0, 0.48, 0.21), Vector3.ZERO, Vector3(0.6, 0.9, 0.08))
	for i in 5:
		var tail := _pivot(_chest, Vector3(-0.32 + i * 0.16, 0.08, 0.18 - 0.05 * absf(i - 2.0)), Vector3(0, (2 - i) * -13.0, 0))
		_part(tail, BoxMesh.new(), duster if i % 2 else lining, Vector3(0, -0.42 + 0.04 * (i % 3), 0.02), Vector3(0, 0, (i - 2) * 3.0), Vector3(0.19, 0.95, 0.04))
		_tails.append(tail)
	_part(_chest, _cone(0.1, 0.24, 0.2, 8), _hide(Color(0.62, 0.1, 0.1), 3), Vector3(0, 0.94, -0.04))  # a bandana
	_head = _pivot(_chest, Vector3(0, 1.08, -0.02))
	_part(_head, _ball(), bone, Vector3(0, 0.17, 0), Vector3.ZERO, Vector3(0.42, 0.42, 0.46))
	_part(_head, BoxMesh.new(), bone, Vector3(0, 0.0, -0.09), Vector3(-6, 0, 0), Vector3(0.24, 0.17, 0.24))
	for i in 5:
		_part(_head, BoxMesh.new(), black, Vector3(-0.088 + i * 0.044, 0.0, -0.212), Vector3.ZERO, Vector3(0.012, 0.09, 0.012))
	_part(_head, BoxMesh.new(), black, Vector3(0, 0.09, -0.225), Vector3(0, 0, 45), Vector3(0.05, 0.05, 0.02))
	for side: float in [-1.0, 1.0]:
		_part(_head, _ball(), black, Vector3(0.095 * side, 0.18, -0.18), Vector3.ZERO, Vector3(0.14, 0.14, 0.1))
		_part(_head, _ball(), _plain(HEX, 3.5), Vector3(0.095 * side, 0.175, -0.215), Vector3.ZERO, Vector3.ONE * 0.065)
	_part(_head, _cone(0.55, 0.55, 0.04, 14), black, Vector3(0, 0.31, 0), Vector3(-5, 0, 5), Vector3(1.0, 1, 0.85))
	_part(_head, _cone(0.2, 0.25, 0.32, 10), black, Vector3(-0.015, 0.47, 0.01), Vector3(-5, 0, 5))
	_part(_head, _cone(0.258, 0.262, 0.06, 10), _hide(Color(0.62, 0.1, 0.1), 3), Vector3(0, 0.36, 0), Vector3(-5, 0, 5))
	for side: float in [-1.0, 1.0]:
		var arm := _pivot(_chest, Vector3(0.4 * side, 0.84, 0))
		_part(arm, _cone(0.13, 0.11, 0.42), duster, Vector3(0, -0.2, 0))
		var elbow := _pivot(arm, Vector3(0, -0.4, 0))
		_part(elbow, _cone(0.11, 0.14, 0.32), duster, Vector3(0, -0.13, 0))
		_part(elbow, _cone(0.035, 0.035, 0.24), bone, Vector3(0, -0.36, 0))
		_part(elbow, _ball(), bone, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(0.13, 0.17, 0.13))
		if side > 0.0:
			var iron_ := _pivot(elbow, Vector3(0, -0.53, 0), Vector3(-90, 0, 0))
			var gun := Node3D.new()
			gun.scale = Vector3.ONE * 1.25
			iron_.add_child(gun)
			Items.build(gun, "pistol")
			_muzzle = _pivot(elbow, Vector3(0, -1.25, 0))
		else:
			for i in 4:
				_part(elbow, _cone(0.015, 0.022, 0.16, 5), bone, Vector3(-0.05 + i * 0.034, -0.62, 0), Vector3(0, 0, (i - 1.5) * 9.0))
		_arms.append(arm)
		_elbows.append(elbow)


## The ground smokes where it will come from.
static func seep() -> CPUParticles3D:
	var p := SpellLooks._spray(SpellLooks._ball(), [Color(0.5, 0.04, 0.03, 0.0), Color(0.45, 0.04, 0.04, 0.5), Color(0.1, 0.02, 0.03, 0.0)] as Array[Color], 44, 2.2, 0.42, 0.4, 1.5, Vector3.ZERO, true)
	SpellLooks._circle(p, 1.3, 20.0)
	p.preprocess = 0.0
	return p


func _pivot(parent: Node, where: Vector3, degrees := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = where
	n.rotation_degrees = degrees
	parent.add_child(n)
	return n


func _part(parent: Node, mesh: Mesh, material: Material, where: Vector3, degrees := Vector3.ZERO, size := Vector3.ONE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = where
	m.rotation_degrees = degrees
	m.scale = size
	parent.add_child(m)


func _ball() -> SphereMesh:
	var m := SphereMesh.new()
	m.radial_segments = 10
	m.rings = 6
	return m


func _cone(top: float, bottom: float, height: float, sides := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


func _hide(color: Color, how: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hide.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("kind", how)
	return m


func _plain(color: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	return m
